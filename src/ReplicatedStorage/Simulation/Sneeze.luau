--!strict
-- Sniffing, aiming, launching, flying and landing.
-- The same code runs on the player's device (as a guess) and on the server (as the truth).
-- The device only reports buttons and camera direction, so distance and power can't be faked.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript)
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas") :: ModuleScript)

local group = {}

group.Actions = {
	{ Name = "SniffAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.E, Enum.KeyCode.ButtonX } },
	{ Name = "SneezeAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.F, Enum.KeyCode.ButtonR2 } },
}

-- Everything that changes during play is stored on the character as attributes,
-- because the engine can rewind attributes when a guess turns out wrong.
-- For times, 0 means "not happening".
local DEFAULTS = {
	SneezePhase = "Ready", -- "Ready", "Flying" or "Landed"
	SneezeMeter = 0,
	SneezeTapTokens = Config.Sniff.TapBurst,
	SneezeSniffHeld = false,
	SneezeAimHeld = false,
	SneezeAimStartedAt = 0,
	SneezeLaunchedAt = 0,
	SneezeLaunchForward = 0,
	SneezeTouchedAt = 0,
	SneezeRestingAt = 0,
	SneezePhaseEndsAt = 0,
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

local function isHeld(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

local function forwardPosition(position: Vector3): number
	return (position - Config.Runway.StartLine):Dot(Config.Runway.Forward)
end

local function sniff(root: BasePart, state: any)
	if state.SneezeTapTokens < 1 then
		return
	end
	state.SneezeTapTokens -= 1
	if (root.Position - Config.Runway.PepperPosition).Magnitude <= Config.Sniff.Range then
		state.SneezeMeter = math.min(1, state.SneezeMeter + Config.Sniff.MeterPerTap)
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
		Config.Sneeze.FullMeterDistance,
		Config.Sneeze.MeterExponent,
		Workspace.Gravity
	)

	state.SneezePhase = "Flying"
	state.SneezeMeter = 0
	state.SneezeLaunchedAt = now
	state.SneezeLaunchForward = forwardPosition(root.Position)
	state.SneezeTouchedAt = 0
	state.SneezeRestingAt = 0

	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	root.AssemblyLinearVelocity = Vector3.new(Formulas.LaunchDirection(angle, yaw)) * speed
end

local function isTouchingGround(root: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	return Workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), params) ~= nil
end

local function fly(humanoid: Humanoid, root: BasePart, state: any, now: number, deltaTime: number)
	if humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end

	local flightTime = now - state.SneezeLaunchedAt
	-- Ignore the first moment, while the character is still leaving the ground.
	local touching = flightTime > 0.25 and isTouchingGround(root)
	if touching then
		if state.SneezeTouchedAt == 0 then
			state.SneezeTouchedAt = now
		end
		-- Without this, a low flat sneeze slides so far that aiming well stops mattering.
		local keep = Formulas.SlideKept(deltaTime, Config.Flight.GroundDrag)
		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(velocity.X * keep, velocity.Y, velocity.Z * keep)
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
		state.SneezePhase = "Landed"
		state.SneezeLastDistance = Formulas.ScoredDistance(state.SneezeLaunchForward, forwardPosition(root.Position))
		state.SneezePhaseEndsAt = now + Config.Flight.ShowResultSeconds
	end
end

-- Plain return for now. Stage 2 replaces this with the Giant Nose.
local function returnToStart(humanoid: Humanoid, root: BasePart, state: any)
	local home = Config.Runway.ReturnPosition
	local character = root.Parent :: Model
	character:PivotTo(CFrame.lookAt(home, home + Config.Runway.Forward))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	state.SneezePhase = "Ready"
end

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
	elseif state.SneezePhase == "Flying" then
		fly(humanoid, root, state, now, deltaTime)
	elseif state.SneezePhase == "Landed" and now >= state.SneezePhaseEndsAt then
		returnToStart(humanoid, root, state)
	end

	state.SneezeSniffHeld = sniffHeld
	state.SneezeAimHeld = aimHeld
	save(root, state)
end

return group
