-- Everything loud and silly: sounds, spray, dust, screen shake and swelling noses.
-- It only watches what the simulation says. Turning this script off changes no scores.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local localPlayer = Players.LocalPlayer
local NORMAL_VIEW = 70 -- Roblox's default camera zoom angle

---------------------------------------------------------------- sounds

local function makePlayer(sound): AudioPlayer
	local source = Instance.new("AudioPlayer")
	source.Asset = "rbxassetid://" .. sound.Id
	source.Volume = sound.Volume
	source.PlaybackSpeed = sound.Speed
	if sound.Start then
		source.PlaybackRegion = NumberRange.new(sound.Start, sound.Stop)
	end
	return source
end

-- Load every sound early, so the first sneeze isn't silent.
task.spawn(function()
	local all = {}
	for name, sound in Config.Sounds do
		local source = makePlayer(sound)
		source.Name = name .. "Preload"
		source.Parent = SoundService
		table.insert(all, source)
	end
	ContentProvider:PreloadAsync(all)
end)

-- Plays a sound that comes from a part, getting quieter with distance.
-- Pitch and loudness are optional: 1 is normal, lower is deeper or quieter.
local function playFrom(part: BasePart, sound, pitch: number?, loudness: number?)
	local source = makePlayer(sound)
	source.PlaybackSpeed *= pitch or 1
	source.Volume *= loudness or 1
	local emitter = Instance.new("AudioEmitter")
	emitter.DistanceAttenuationMode = Enum.DistanceAttenuationMode.InverseTapered
	emitter.DistanceAttenuationBounds = NumberRange.new(25, 350)
	local wire = Instance.new("Wire")
	wire.SourceInstance = source
	wire.TargetInstance = emitter
	wire.Parent = source
	source.Parent = emitter
	emitter.Parent = part
	source:Play()
	Debris:AddItem(emitter, 5)
end

---------------------------------------------------------------- particles

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function burst(frame: CFrame, amount: number, options)
	local holder = Instance.new("Part")
	holder.Name = "Puff"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = options.Area or Vector3.new(1, 1, 1)
	holder.CFrame = frame

	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = SMOKE
	emitter.EmissionDirection = options.Direction or Enum.NormalId.Front
	emitter.Color = ColorSequence.new(options.Color)
	emitter.Size = NumberSequence.new(options.StartSize, options.EndSize)
	emitter.Transparency = NumberSequence.new(0.2, 1)
	emitter.Lifetime = NumberRange.new(options.Life * 0.5, options.Life)
	emitter.Speed = NumberRange.new(options.Speed * 0.4, options.Speed)
	emitter.SpreadAngle = Vector2.new(options.Spread, options.Spread)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-90, 90)
	emitter.Drag = options.Drag or 2
	emitter.Acceleration = options.Pull or Vector3.zero
	emitter.Parent = holder

	holder.Parent = Workspace
	emitter:Emit(math.max(1, math.floor(amount)))
	Debris:AddItem(holder, options.Life + 0.5)
end

local function spray(root: BasePart, power: number)
	local direction = root.AssemblyLinearVelocity
	if direction.Magnitude < 1 then
		direction = root.CFrame.LookVector
	end
	local frame = CFrame.lookAlong(root.Position + Vector3.new(0, 1.5, 0), direction)
	-- Green droplets that fall, then a soft white cloud.
	burst(frame, 20 + 50 * power, {
		Color = Color3.fromRGB(150, 225, 90), StartSize = 0.5, EndSize = 0.15,
		Life = 1.1, Speed = 45 + 45 * power, Spread = 22, Drag = 1, Pull = Vector3.new(0, -60, 0),
	})
	burst(frame, 10 + 15 * power, {
		Color = Color3.fromRGB(245, 250, 240), StartSize = 1.5, EndSize = 6,
		Life = 0.9, Speed = 30 + 25 * power, Spread = 28, Drag = 4,
	})
end

local function dust(root: BasePart, power: number)
	local floor = Vector3.new(root.Position.X, 0.5, root.Position.Z)
	burst(CFrame.new(floor), 8 + 16 * power, {
		Color = Color3.fromRGB(205, 200, 190), StartSize = 1.5, EndSize = 5, Life = 0.9,
		Speed = 16, Spread = 80, Drag = 4, Direction = Enum.NormalId.Top, Area = Vector3.new(4, 0.2, 4),
	})
end

---------------------------------------------------------------- camera

local shakeStrength = 0
local lastShake = CFrame.identity

local function addShake(strength: number)
	if not GuiService.ReducedMotionEnabled then
		shakeStrength = math.min(1, math.max(shakeStrength, strength))
	end
end

-- The shake is removed before Roblox moves the camera and added back afterwards,
-- so it can never slowly drag the view away from where the player is looking.
RunService:BindToRenderStep("SneezeShakeRemove", Enum.RenderPriority.Camera.Value - 1, function()
	local camera = Workspace.CurrentCamera
	if camera and lastShake ~= CFrame.identity then
		camera.CFrame *= lastShake:Inverse()
	end
	lastShake = CFrame.identity
end)

RunService:BindToRenderStep("SneezeShakeAdd", Enum.RenderPriority.Camera.Value + 1, function(deltaTime)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	if shakeStrength > 0.01 then
		local t = os.clock() * 28
		local amount = shakeStrength * shakeStrength
		lastShake = CFrame.new(math.noise(t, 0) * 2.4 * amount, math.noise(0, t) * 2.4 * amount, 0)
			* CFrame.Angles(0, 0, math.noise(t, t) * 0.14 * amount)
		camera.CFrame *= lastShake
		shakeStrength *= math.exp(-3.2 * deltaTime)
	end

	-- Widen the view with speed, so fast flights feel fast.
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	local phase = root and root:GetAttribute("SneezePhase")
	local extra = 0
	if root and phase and phase ~= "Ready" and not GuiService.ReducedMotionEnabled then
		extra = math.min(28, root.AssemblyLinearVelocity.Magnitude / 9)
	end
	local goal = NORMAL_VIEW + extra
	camera.FieldOfView += (goal - camera.FieldOfView) * math.min(1, deltaTime * 7)
end)

---------------------------------------------------------------- noses

local RED_NOSE = Color3.fromRGB(235, 60, 50)

-- Grows a nose from the middle of its face. Only the drawing changes, not the physics.
local function drawNose(character: Model, meter: number, aiming: boolean)
	local nose = character:FindFirstChild("BigNose")
	local head = character:FindFirstChild("Head")
	if not nose or not head then
		return
	end
	local grow = 1 + meter * 1.4
	if aiming then
		grow += math.sin(os.clock() * 45) * 0.12 * meter -- trembling before the sneeze
	end
	for _, part in nose:GetChildren() do
		local mesh = part:FindFirstChildOfClass("SpecialMesh")
		local offset = part:GetAttribute("Offset")
		if mesh and offset then
			mesh.Scale = Vector3.one * grow
			mesh.Offset = offset * (grow - 1)
			if not part.Name:find("Nostril") then
				part.Color = head.Color:Lerp(RED_NOSE, meter * 0.75)
			end
		end
	end
end

local giantNose = Workspace:WaitForChild("Map"):WaitForChild("GiantNose")
local giantGrow, giantGoal = 1, 1

local function drawGiantNose(deltaTime: number)
	giantGrow += (giantGoal - giantGrow) * math.min(1, deltaTime * 9)
	local grow = giantGrow + math.sin(os.clock() * 1.6) * 0.012 -- slow breathing
	local middle = giantNose:GetAttribute("Middle")
	for _, part in giantNose:GetChildren() do
		local mesh = part:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			mesh.Scale = Vector3.one * grow
			mesh.Offset = (part.Position - middle) * (grow - 1)
		end
	end
end

-- A white outline means "can't be shoved right now".
local function drawProtection(character: Model, protected: boolean)
	local outline = character:FindFirstChild("ProtectedOutline")
	if protected and not outline then
		outline = Instance.new("Highlight")
		outline.Name = "ProtectedOutline"
		outline.FillTransparency = 1
		outline.OutlineColor = Color3.new(1, 1, 1)
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
		outline.Parent = character
	end
	if outline then
		outline.Enabled = protected
	end
end

---------------------------------------------------------------- watch every player

local seen = {}

local function onPhase(player: Player, root: BasePart, phase: string)
	local mine = player == localPlayer
	local power = root:GetAttribute("SneezePower") or 0
	local tip = giantNose:FindFirstChild("Tip")
	if phase == "Flying" then
		-- Small sneezes are high and quiet, big ones deep and loud. The random part keeps
		-- the same sound from getting tiring.
		local pitch = 1.25 - 0.4 * power + (math.random() - 0.5) * 0.1
		playFrom(root, Config.Sounds.Sneeze, pitch, 0.5 + 0.5 * power)
		playFrom(root, Config.Sounds.Whoosh)
		spray(root, power)
		if mine then
			addShake(0.45 + 0.55 * power)
		end
	elseif phase == "Shoved" or phase == "Blasted" then
		playFrom(root, Config.Sounds.Whoosh)
		dust(root, 0.6)
		if mine then
			addShake(0.6)
		end
	elseif phase == "Sniffed" then
		playFrom(tip, Config.Sounds.GiantSniff)
		if mine then
			playFrom(root, Config.Sounds.GiantSniff) -- so it's heard from far down the runway
			addShake(0.3)
		end
	elseif phase == "Popped" then
		playFrom(tip, Config.Sounds.Pop)
		local mouth = Config.GiantNose.NostrilPosition
		burst(CFrame.lookAlong(mouth - Vector3.new(0, 0, 4), Config.Runway.Forward), 45, {
			Color = Color3.fromRGB(150, 225, 90), StartSize = 1, EndSize = 0.3,
			Life = 1, Speed = 60, Spread = 25, Drag = 1, Pull = Vector3.new(0, -60, 0),
		})
		if mine then
			addShake(0.5)
		end
	end
end

-- A Mega Sneeze is heard and felt by the whole server.
ReplicatedStorage:WaitForChild("MegaSneeze").OnClientEvent:Connect(function(sneezer: Player)
	local character = sneezer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local ear = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	if root then
		for turn = 0, 300, 60 do
			local frame = CFrame.new(root.Position + Vector3.new(0, 2, 0)) * CFrame.Angles(0, math.rad(turn), 0)
			burst(frame, 45, {
				Color = Color3.fromRGB(150, 225, 90), StartSize = 2, EndSize = 0.5,
				Life = 1.6, Speed = 130, Spread = 35, Drag = 1, Pull = Vector3.new(0, -50, 0),
			})
		end
	end
	if ear then
		playFrom(ear, Config.Sounds.Sneeze, 0.6, 1.3)
	end
	addShake(1)
end)

RunService.RenderStepped:Connect(function(deltaTime)
	local anyoneSniffed, anyoneInside = false, false

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			seen[player] = nil
			continue
		end
		local phase = root:GetAttribute("SneezePhase") or "Ready"
		local meter = root:GetAttribute("SneezeMeter") or 0
		local touched = (root:GetAttribute("SneezeTouchedAt") or 0) > 0
		local aiming = (root:GetAttribute("SneezeAimStartedAt") or 0) > 0

		local last = seen[player]
		if not last or last.root ~= root then
			last = { root = root, phase = phase, meter = meter, touched = touched }
			seen[player] = last
		end
		if phase ~= last.phase then
			onPhase(player, root, phase)
		end
		if touched and not last.touched and (phase == "Flying" or phase == "Shoved" or phase == "Blasted") then
			local power = root:GetAttribute("SneezePower") or 0
			playFrom(root, Config.Sounds.Thud)
			dust(root, power)
			if player == localPlayer then
				addShake(0.35 + 0.35 * power)
			end
		end
		if meter > last.meter then
			playFrom(root, Config.Sounds.Sniff)
		end
		last.phase, last.meter, last.touched = phase, meter, touched

		anyoneSniffed = anyoneSniffed or phase == "Sniffed"
		anyoneInside = anyoneInside or phase == "Inside"
		drawNose(character, meter, aiming)
		drawProtection(character, phase == "Ready" and time() < (root:GetAttribute("SneezeSafeUntil") or 0))
	end

	giantGoal = if anyoneInside then 1.22 elseif anyoneSniffed then 1.1 else 1
	drawGiantNose(deltaTime)
end)

Players.PlayerRemoving:Connect(function(player)
	seen[player] = nil
end)
