--!strict
-- Sniffing, aiming, launching, flying, landing and the trip back through the Giant Nose.
-- The same code runs on the player's device (as a guess) and on the server (as the truth).
-- The device only reports buttons and camera direction, so distance and power can't be faked.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript)
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas") :: ModuleScript)

local NORMAL_JOINT_STRENGTH = 3000 -- Roblox's default for character joints

local SOLID_WHEN_LIMP = {}
for _, side in { "Left", "Right" } do
	for _, limb in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
		SOLID_WHEN_LIMP[side .. limb] = true
	end
end

local UPGRADES = {}
for _, upgrade in Config.Upgrades do
	UPGRADES[upgrade.Id] = upgrade
end

local group = {}

group.Actions = {
	{ Name = "SniffAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.E, Enum.KeyCode.ButtonX } },
	{ Name = "SneezeAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.F, Enum.KeyCode.ButtonR2 } },
}

-- The order of one round:
--   Ready   -> sniff and aim
--   Flying  -> in the air, bouncing or sliding
--   Landed  -> showing the distance
--   Sniffed -> being sucked back by the Giant Nose
--   Inside  -> up the nose
--   Popped  -> flying out to the pepper, then Ready again
-- And if somebody sneezes on you:
--   Shoved  -> tumbling away, then Ready again where you stopped
--   Blasted -> launched by a Mega Sneeze, then the Giant Nose brings you back

-- Everything that changes during play is stored on the character as attributes,
-- because the engine can rewind attributes when a guess turns out wrong.
-- For times, 0 means "not happening".
local DEFAULTS = {
	SneezePhase = "Ready",
	SneezePhaseStartedAt = 0,
	SneezeMeter = 0,
	SneezePower = 0, -- the meter used for the latest sneeze
	SneezeTapTokens = Config.Sniff.TapBurst,
	SneezeSniffHeld = false,
	SneezeAimHeld = false,
	SneezeAimStartedAt = 0,
	SneezeLaunchForward = 0,
	SneezeTouchedAt = 0,
	SneezeRestingAt = 0,
	SneezeBounces = 0, -- trampolines used in this flight
	SneezeBouncedAt = 0,
	SneezePathFrom = Vector3.zero,
	SneezeLastDistance = 0,
	SneezeSafeUntil = 0, -- can't be shoved before this time
}

local function load(root: BasePart): any
	local state: any = {}
	for name, default in DEFAULTS :: any do
		local value = root:GetAttribute(name)
		state[name] = if value == nil then default else value
	end
	return state
end

local function save(root: BasePart, state: any)
	for name in DEFAULTS :: any do
		if root:GetAttribute(name) ~= state[name] then
			root:SetAttribute(name, state[name])
		end
	end
end

-- Upgrade levels are written on the character by the server's PlayerData script.
local function levelOf(root: BasePart, id: string): number
	return (root:GetAttribute(id .. "Level") :: number?) or 0
end

local function setPhase(state: any, phase: string, now: number)
	state.SneezePhase = phase
	state.SneezePhaseStartedAt = now
	state.SneezeBounces = 0
end

local function isHeld(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

local function forwardPosition(position: Vector3): number
	return (position - Config.Runway.StartLine):Dot(Config.Runway.Forward)
end

---------------------------------------------------------------- floppy body

-- Arms, legs and head go limp. The torso stays in one piece so the body has a solid core.
local function setLimp(character: Model, limp: boolean)
	for _, part in character:GetChildren() do
		local joint = part:FindFirstChildOfClass("AnimationConstraint")
		if joint and joint.Name ~= "Root" and joint.Name ~= "Waist" and joint.IsKinematic == limp then
			joint.IsKinematic = not limp
			joint.MaxTorque = if limp then Config.Flight.LimbStrength else NORMAL_JOINT_STRENGTH
		end
		-- Arms and legs normally pass through things. While floppy they must rest on the floor.
		if joint and SOLID_WHEN_LIMP[part.Name] and part:IsA("BasePart") and part.CanCollide ~= limp then
			part.CanCollide = limp
		end
	end
end

-- A ghost passes through everything, so nothing can block the trip through the nose.
local function setGhost(character: Model, ghost: boolean)
	local name = if ghost then "Ghosts" else "Characters"
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and part.CollisionGroup ~= name then
			part.CollisionGroup = name
		end
	end
end

local function keepFloppy(humanoid: Humanoid, character: Model)
	if humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end
	setLimp(character, true)
	-- Roblox's own animation script leaves the run animation playing here, so stop it.
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in animator:GetPlayingAnimationTracks() do
			track:Stop(0)
		end
	end
end

-- Moves every body part. Pushing only the torso would lose speed, because it would have to
-- drag the loose arms, legs and head along.
local function push(character: Model, velocity: Vector3, spin: Vector3)
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") then
			part.AssemblyLinearVelocity = velocity
			part.AssemblyAngularVelocity = spin
		end
	end
end

-- Goes floppy first, then flies.
local function throw(humanoid: Humanoid, root: BasePart, velocity: Vector3, spin: Vector3)
	local character = root.Parent :: Model
	keepFloppy(humanoid, character)
	push(character, velocity, spin)
end

-- Looks straight down for something solid. Players don't count as ground.
local function findGround(root: BasePart, from: Vector3, depth: number): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	params.CollisionGroup = "Characters"
	params.RespectCanCollide = true
	return Workspace:Raycast(from, Vector3.new(0, -depth, 0), params)
end

-- Short and tall avatars stand at different heights.
local function standingHeight(humanoid: Humanoid, root: BasePart): number
	return humanoid.HipHeight + root.Size.Y / 2
end

local function standUp(humanoid: Humanoid, root: BasePart, state: any, floor: Vector3, facing: Vector3, now: number)
	local character = root.Parent :: Model
	local position = floor + Vector3.new(0, standingHeight(humanoid, root), 0)
	setLimp(character, false)
	setGhost(character, false)
	character:PivotTo(CFrame.lookAlong(position, facing))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	setPhase(state, "Ready", now)
	state.SneezeSafeUntil = now + Config.Knockback.SafeSeconds
end

---------------------------------------------------------------- shoving other players

local function isInSafeArea(position: Vector3): boolean
	local area = Config.SafeArea
	return position.X >= area.MinX and position.X <= area.MaxX and position.Z >= area.MinZ and position.Z <= area.MaxZ
end

-- Gives what is needed to knock a player over, or nothing if that isn't allowed right now.
local function findVictim(other: Player, now: number): (Humanoid?, BasePart?, any)
	local character = other.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or isInSafeArea(root.Position) then
		return nil, nil, nil
	end
	local state = load(root)
	if state.SneezePhase ~= "Ready" or now < state.SneezeSafeUntil then
		return nil, nil, nil
	end
	return humanoid, root, state
end

-- They keep their meter, but lose their aim.
local function knock(humanoid: Humanoid, root: BasePart, state: any, phase: string, velocity: Vector3, now: number)
	setPhase(state, phase, now)
	state.SneezeAimStartedAt = 0
	state.SneezeTouchedAt = 0
	state.SneezeRestingAt = 0
	save(root, state)
	local sideways = velocity * Vector3.new(1, 0, 1)
	local direction = if sideways.Magnitude > 0.1 then sideways.Unit else Config.Runway.Forward
	throw(humanoid, root, velocity, direction:Cross(Vector3.yAxis) * -Config.Flight.TumbleSpeed)
end

local function flatDirection(from: Vector3, to: Vector3): (Vector3, number)
	local away = (to - from) * Vector3.new(1, 0, 1)
	return if away.Magnitude > 0.1 then away.Unit else Config.Runway.Forward, away.Magnitude
end

-- Server only: a device can't predict other players, so it waits to be told.
local function shoveOthers(sneezer: Player, root: BasePart, power: number, now: number)
	if not RunService:IsServer() or isInSafeArea(root.Position) then
		return
	end
	local knockback = Config.Knockback
	for _, other in Players:GetPlayers() do
		local humanoid, otherRoot, state = findVictim(other, now)
		if other == sneezer or not humanoid or not otherRoot then
			continue
		end
		local direction, distance = flatDirection(root.Position, otherRoot.Position)
		if distance > knockback.Radius then
			continue
		end
		local closeness = 1 - distance / knockback.Radius
		local speed = Formulas.ShoveSpeed(knockback.MinSpeed, knockback.MaxSpeed, power, closeness)
		local velocity = (direction + Vector3.new(0, knockback.Lift, 0)).Unit * speed
		knock(humanoid, otherRoot, state, "Shoved", velocity, now)
	end
end

-- For the server's Purchases script.
function group.IsOutsideSafeArea(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and not isInSafeArea(root.Position)
end

function group.CanBlast(player: Player): boolean
	return findVictim(player, time()) ~= nil
end

-- A Mega Sneeze hits one player. Returns false if they can't be launched right now.
function group.Blast(player: Player, from: Vector3): boolean
	local now = time()
	local humanoid, root, state = findVictim(player, now)
	if not humanoid or not root then
		return false
	end
	local direction = flatDirection(from, root.Position)
	local velocity = (direction + Vector3.new(0, Config.MegaSneeze.Lift, 0)).Unit * Config.MegaSneeze.Speed
	knock(humanoid, root, state, "Blasted", velocity, now)
	return true
end

---------------------------------------------------------------- sniffing and launching

local function sniff(root: BasePart, state: any)
	if state.SneezeTapTokens < 1 then
		return
	end
	state.SneezeTapTokens -= 1
	if (root.Position - Config.Runway.PepperPosition).Magnitude <= Config.Sniff.Range then
		local taps = Formulas.TapsToFill(Config.Sniff.TapsToFill, UPGRADES.Sniff.PerLevel, levelOf(root, "Sniff"))
		local meter = state.SneezeMeter + 1 / taps
		state.SneezeMeter = if meter > 0.999 then 1 else meter
	end
end

local function launch(player: Player, humanoid: Humanoid, root: BasePart, state: any, now: number)
	-- Both sides share a clock, so the server works out the arrow's angle by itself.
	local angle = Formulas.ArrowAngle(
		now - state.SneezeAimStartedAt,
		Config.Sneeze.MinAngle,
		Config.Sneeze.MaxAngle,
		Config.Sneeze.ArrowSwingSeconds
	)
	local look = player:GetCameraState().CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	if not Formulas.IsRealNumber(yaw) then
		yaw = 0
	end
	local speed = Formulas.LaunchSpeed(
		state.SneezeMeter,
		Formulas.FullDistance(Config.Sneeze.FullMeterDistance, UPGRADES.Lungs.PerLevel, levelOf(root, "Lungs")),
		Config.Sneeze.MeterExponent,
		Workspace.Gravity
	)

	setPhase(state, "Flying", now)
	state.SneezePower = state.SneezeMeter
	state.SneezeMeter = 0
	state.SneezeLaunchForward = forwardPosition(root.Position)
	state.SneezeTouchedAt = 0
	state.SneezeRestingAt = 0

	local right = Vector3.new(math.cos(yaw), 0, -math.sin(yaw))
	local velocity = Vector3.new(Formulas.LaunchDirection(angle, yaw)) * speed
	shoveOthers(player, root, state.SneezePower, now)
	throw(humanoid, root, velocity, right * -Config.Flight.TumbleSpeed)
end

---------------------------------------------------------------- flying and landing

-- Trampolines only exist as numbers in Config, so the device and the server always agree.
local function tryTrampoline(root: BasePart, state: any, now: number): boolean
	local settings = Config.Trampolines
	if state.SneezeBounces >= settings.MaxBounces then
		return false
	end
	local side, forward = root.Position.X - Config.Runway.StartLine.X, forwardPosition(root.Position)
	for _, spot in settings.Spots do
		local dx, dz = side - spot.X, forward - spot.Distance
		if dx * dx + dz * dz <= settings.Radius * settings.Radius then
			local sideways = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
			local direction = if sideways.Magnitude > 0.1 then sideways.Unit else Config.Runway.Forward
			local speed = math.clamp(sideways.Magnitude, settings.MinForward, settings.MaxForward)
			local spin = direction:Cross(Vector3.yAxis) * -Config.Flight.TumbleSpeed
			push(root.Parent :: Model, direction * speed + Vector3.new(0, settings.UpSpeed, 0), spin)
			state.SneezeBounces += 1
			state.SneezeBouncedAt = now
			state.SneezeTouchedAt = 0
			state.SneezeRestingAt = 0
			return true
		end
	end
	return false
end

-- One step of tumbling, bouncing and sliding. Returns true once the body has come to rest.
local function tumble(root: BasePart, state: any, now: number, deltaTime: number): boolean
	local flightTime = now - state.SneezePhaseStartedAt
	-- Ignore the first moment, while the character is still leaving the ground.
	local airTime = now - math.max(state.SneezePhaseStartedAt, state.SneezeBouncedAt)
	local touching = airTime > 0.25 and findGround(root, root.Position, 4.5) ~= nil
	if touching and tryTrampoline(root, state, now) then
		return false
	end
	if touching and state.SneezeTouchedAt == 0 then
		state.SneezeTouchedAt = now
	end
	if state.SneezeTouchedAt > 0 then
		-- From the first touchdown on, slow down and keep bounces small. Otherwise a low flat
		-- sneeze slides forever, and a huge one bounces right over the end of the runway.
		local keep = Formulas.SlideKept(deltaTime, Config.Flight.GroundDrag)
		local velocity = root.AssemblyLinearVelocity
		local up = math.min(velocity.Y, Config.Flight.MaxBounceSpeed)
		root.AssemblyLinearVelocity = Vector3.new(velocity.X * keep, up, velocity.Z * keep)
	end

	-- Only sideways speed counts: floppy limbs keep wobbling up and down after a landing.
	local sideways = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	if touching and sideways.Magnitude < Config.Flight.RestSpeed then
		if state.SneezeRestingAt == 0 then
			state.SneezeRestingAt = now
		end
	else
		state.SneezeRestingAt = 0
	end

	local rested = state.SneezeRestingAt > 0 and now - state.SneezeRestingAt >= Config.Flight.RestSeconds
	local slidTooLong = state.SneezeTouchedAt > 0 and now - state.SneezeTouchedAt >= Config.Flight.MaxSlideSeconds
	return rested or slidTooLong or flightTime >= Config.Flight.MaxSeconds or root.Position.Y < -50
end

local function fly(root: BasePart, state: any, now: number, deltaTime: number)
	if tumble(root, state, now, deltaTime) then
		setPhase(state, "Landed", now)
		state.SneezeLastDistance = Formulas.ScoredDistance(state.SneezeLaunchForward, forwardPosition(root.Position))
	end
end

local function callTheNose(root: BasePart, state: any, now: number)
	setGhost(root.Parent :: Model, true)
	state.SneezePathFrom = root.Position
	setPhase(state, "Sniffed", now)
end

-- Being shoved scores nothing and earns nothing. You get up where you stopped.
local function beShoved(humanoid: Humanoid, root: BasePart, state: any, now: number, deltaTime: number)
	if not tumble(root, state, now, deltaTime) then
		return
	end
	local ground = findGround(root, root.Position + Vector3.new(0, 3, 0), 30)
	if ground then
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		standUp(humanoid, root, state, ground.Position, if look.Magnitude > 0.1 then look.Unit else Config.Runway.Forward, now)
	else
		callTheNose(root, state, now) -- fell off the map
	end
end

---------------------------------------------------------------- the Giant Nose

-- Steers the body to where it should be at the end of this step, so the limbs trail behind.
local function steerTo(root: BasePart, target: Vector3, deltaTime: number)
	root.AssemblyLinearVelocity = (target - root.Position) / deltaTime
end

local function arc(from: Vector3, to: Vector3, progress: number, height: number): Vector3
	return from:Lerp(to, progress) + Vector3.new(0, 4 * height * progress * (1 - progress), 0)
end

local function rideTheNose(humanoid: Humanoid, root: BasePart, state: any, now: number, deltaTime: number)
	local nose = Config.GiantNose
	local elapsed = now - state.SneezePhaseStartedAt
	local phase = state.SneezePhase

	if phase == "Sniffed" then
		local progress = math.min(1, (elapsed + deltaTime) / nose.SniffSeconds)
		local from = state.SneezePathFrom
		local height = math.clamp((nose.NostrilPosition - from).Magnitude * 0.08, 5, 60)
		-- Squared: starts as a tug, ends as a rocket.
		steerTo(root, arc(from, nose.NostrilPosition, progress * progress, height), deltaTime)
		root.AssemblyAngularVelocity = Vector3.new(nose.SpinSpeed, 0, nose.SpinSpeed * 0.4)
		if elapsed >= nose.SniffSeconds then
			setPhase(state, "Inside", now)
		end
	elseif phase == "Inside" then
		steerTo(root, nose.NostrilPosition, deltaTime)
		if elapsed >= nose.InsideSeconds then
			setPhase(state, "Popped", now)
		end
	elseif phase == "Popped" then
		local progress = math.min(1, (elapsed + deltaTime) / nose.PopSeconds)
		local home = Config.Runway.ReturnPosition + Vector3.new(0, standingHeight(humanoid, root), 0)
		steerTo(root, arc(nose.NostrilPosition, home, progress, nose.PopHeight), deltaTime)
		if elapsed >= nose.PopSeconds then
			standUp(humanoid, root, state, Config.Runway.ReturnPosition, Config.Runway.Forward, now)
		end
	end
end

---------------------------------------------------------------- one step, 60 times a second

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, context: Instance, deltaTime: number)
	-- A device only guesses for its own player. The server runs everyone.
	if RunService:IsClient() and player ~= Players.LocalPlayer then
		return
	end
	if humanoid.Health <= 0 then
		return
	end

	local now = time()
	local state = load(root)
	local character = root.Parent :: Model
	local sniffHeld = isHeld(context, "SniffAction")
	local aimHeld = isHeld(context, "SneezeAction")

	state.SneezeTapTokens = Formulas.RefillTaps(
		state.SneezeTapTokens,
		deltaTime,
		Config.Sniff.MaxTapsPerSecond,
		Config.Sniff.TapBurst
	)

	if state.SneezePhase == "Ready" then
		if sniffHeld and not state.SneezeSniffHeld then
			sniff(root, state)
		end
		if aimHeld and not state.SneezeAimHeld and state.SneezeMeter >= Config.Sneeze.MinMeter then
			state.SneezeAimStartedAt = now
		elseif not aimHeld and state.SneezeAimStartedAt > 0 then
			launch(player, humanoid, root, state, now)
			state.SneezeAimStartedAt = 0
		end
	else
		keepFloppy(humanoid, character)
		if state.SneezePhase == "Flying" then
			fly(root, state, now, deltaTime)
		elseif state.SneezePhase == "Landed" then
			if now - state.SneezePhaseStartedAt >= Config.Flight.ShowResultSeconds then
				callTheNose(root, state, now)
			end
		elseif state.SneezePhase == "Shoved" then
			beShoved(humanoid, root, state, now, deltaTime)
		elseif state.SneezePhase == "Blasted" then
			if tumble(root, state, now, deltaTime) then
				callTheNose(root, state, now) -- too far to walk back
			end
		else
			rideTheNose(humanoid, root, state, now, deltaTime)
		end
	end

	state.SneezeSniffHeld = sniffHeld
	state.SneezeAimHeld = aimHeld
	save(root, state)
end

return group
