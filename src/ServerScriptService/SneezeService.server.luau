-- The server's side of sniffing and sneezing. The player's device only says
-- "I tapped" or "I let go at this aim". Everything that matters is decided here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas"))

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local sniffRemote = Instance.new("RemoteEvent")
sniffRemote.Name = "Sniff"
sniffRemote.Parent = remotes
local sneezeRemote = Instance.new("RemoteEvent")
sneezeRemote.Name = "Sneeze"
sneezeRemote.Parent = remotes
remotes.Parent = ReplicatedStorage

type State = {
	meter: number,
	phase: string, -- "Ready", "Flying" or "Landed"
	tapTokens: number,
	lastTapAt: number,
}

local states: { [Player]: State } = {}

-- Attributes set by the server are copied to the player's screen automatically.
local function setMeter(player: Player, state: State, meter: number)
	state.meter = math.clamp(meter, 0, 1)
	player:SetAttribute("Meter", state.meter)
end

local function setPhase(player: Player, state: State, phase: string)
	state.phase = phase
	player:SetAttribute("Phase", phase)
end

local function getLivingCharacter(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return character, humanoid, root
	end
	return nil, nil, nil
end

local function forwardPosition(position: Vector3): number
	return (position - Config.Runway.StartLine):Dot(Config.Runway.Forward)
end

local function onSniff(player: Player)
	local state = states[player]
	if not state or state.phase ~= "Ready" then
		return
	end

	local now = os.clock()
	state.tapTokens = Formulas.RefillTaps(
		state.tapTokens,
		now - state.lastTapAt,
		Config.Sniff.MaxTapsPerSecond,
		Config.Sniff.TapBurst
	)
	state.lastTapAt = now
	if state.tapTokens < 1 then
		return
	end
	state.tapTokens -= 1

	local _, _, root = getLivingCharacter(player)
	if not root or (root.Position - Config.Runway.PepperPosition).Magnitude > Config.Sniff.Range then
		return
	end

	setMeter(player, state, state.meter + Config.Sniff.MeterPerTap)
end

-- Waits until the character stops moving, or a safety limit is reached.
local function waitForLanding(character: Model, humanoid: Humanoid, root: BasePart)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local flying, touching, resting = 0, 0, 0
	while character.Parent and humanoid.Health > 0 do
		local step = RunService.Heartbeat:Wait()
		flying += step

		-- Ignore the first moment, while the character is still leaving the ground.
		if flying > 0.25 and Workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), params) then
			touching += step
		elseif touching > 0 then
			touching += step -- bouncing still counts towards the slide limit
		end

		if touching > 0 and root.AssemblyLinearVelocity.Magnitude < Config.Flight.RestSpeed then
			resting += step
		else
			resting = 0
		end

		if
			resting >= Config.Flight.RestSeconds
			or touching >= Config.Flight.MaxSlideSeconds
			or flying >= Config.Flight.MaxSeconds
			or root.Position.Y < -50
		then
			return
		end
	end
end

local function fly(player: Player, state: State, character: Model, humanoid: Humanoid, root: BasePart, velocity: Vector3)
	local launchForward = forwardPosition(root.Position)

	-- The server takes over the physics, so a cheater can't fake the flight.
	humanoid.PlatformStand = true
	root:SetNetworkOwner(nil)
	root.AssemblyLinearVelocity = velocity

	waitForLanding(character, humanoid, root)

	-- They left, reset or died in mid-air. A new character starts fresh.
	if states[player] ~= state or player.Character ~= character or not character.Parent or humanoid.Health <= 0 then
		return
	end

	local distance = Formulas.ScoredDistance(launchForward, forwardPosition(root.Position))
	root.AssemblyLinearVelocity = Vector3.zero
	player:SetAttribute("LastDistance", distance)
	setPhase(player, state, "Landed")
	task.wait(Config.Flight.ShowResultSeconds)

	if states[player] ~= state or player.Character ~= character or not character.Parent or humanoid.Health <= 0 then
		return
	end

	-- Plain return for now. Stage 2 replaces this with the Giant Nose.
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	local home = Config.Runway.ReturnPosition
	character:PivotTo(CFrame.lookAt(home, home + Config.Runway.Forward))
	humanoid.PlatformStand = false
	root:SetNetworkOwner(player)
	setPhase(player, state, "Ready")
end

local function onSneeze(player: Player, angle: any, yaw: any)
	local state = states[player]
	if not state or state.phase ~= "Ready" or state.meter < Config.Sneeze.MinMeter then
		return
	end
	if not Formulas.IsRealNumber(angle) or not Formulas.IsRealNumber(yaw) or math.abs(yaw) > 100 then
		return
	end
	local character, humanoid, root = getLivingCharacter(player)
	if not character or not humanoid or not root or root.Anchored then
		return
	end

	local safeAngle = math.clamp(angle, Config.Sneeze.MinAngle, Config.Sneeze.MaxAngle)
	local speed = Formulas.LaunchSpeed(
		state.meter,
		Config.Sneeze.FullMeterDistance,
		Config.Sneeze.MeterExponent,
		Workspace.Gravity
	)
	local velocity = Vector3.new(Formulas.LaunchDirection(safeAngle, yaw)) * speed

	setMeter(player, state, 0)
	setPhase(player, state, "Flying")
	fly(player, state, character, humanoid, root, velocity)
end

local function onPlayerAdded(player: Player)
	if states[player] then
		return
	end
	local state: State = { meter = 0, phase = "Ready", tapTokens = Config.Sniff.TapBurst, lastTapAt = os.clock() }
	states[player] = state
	setMeter(player, state, 0)
	setPhase(player, state, "Ready")
	player:SetAttribute("LastDistance", 0)
	player.CharacterAdded:Connect(function()
		setPhase(player, state, "Ready")
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

sniffRemote.OnServerEvent:Connect(onSniff)
sneezeRemote.OnServerEvent:Connect(onSneeze)
