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
	SneezePathFrom = Vector3.zero,
	SneezeLastDistance = 0,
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
	-- Go floppy first, then throw every body part. Throwing only the torso would lose speed,
	-- because it would have to drag the loose arms, legs and head along.
	local character = root.Parent :: Model
	keepFloppy(humanoid, character)
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") then
			part.AssemblyLinearVelocity = velocity
			part.AssemblyAngularVelocity = right * -Config.Flight.TumbleSpeed
		end
	end
end

---------------------------------------------------------------- flying and landing

local function isTouchingGround(root: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	return Workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), params) ~= nil
end

local function fly(root: BasePart, state: any, now: number, deltaTime: number)
	local flightTime = now - state.SneezePhaseStartedAt
	-- Ignore the first moment, while the character is still leaving the ground.
	local touching = flightTime > 0.25 and isTouchingGround(root)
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
	if rested or slidTooLong or flightTime >= Config.Flight.MaxSeconds or root.Position.Y < -50 then
		setPhase(state, "Landed", now)
		state.SneezeLastDistance = Formulas.ScoredDistance(state.SneezeLaunchForward, forwardPosition(root.Position))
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
		-- Short and tall avatars stand at different heights.
		local standing = humanoid.HipHeight + root.Size.Y / 2
		local home = Config.Runway.ReturnPosition + Vector3.new(0, standing, 0)
		steerTo(root, arc(nose.NostrilPosition, home, progress, nose.PopHeight), deltaTime)
		if elapsed >= nose.PopSeconds then
			local character = root.Parent :: Model
			setLimp(character, false)
			setGhost(character, false)
			character:PivotTo(CFrame.lookAt(home, home + Config.Runway.Forward))
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			setPhase(state, "Ready", now)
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
				setGhost(character, true)
				state.SneezePathFrom = root.Position
				setPhase(state, "Sniffed", now)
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
