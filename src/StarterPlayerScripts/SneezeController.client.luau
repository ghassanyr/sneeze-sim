-- What the player sees and presses. It asks the server to do things and shows the result.
-- PC keys: tap E to sniff, hold F to aim, let go of F to sneeze.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local sniffRemote = remotes:WaitForChild("Sniff") :: RemoteEvent
local sneezeRemote = remotes:WaitForChild("Sneeze") :: RemoteEvent

local player = Players.LocalPlayer

---------------------------------------------------------------- screen layout

local gui = Instance.new("ScreenGui")
gui.Name = "SneezeGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function roundCorners(target: GuiObject, scale: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(scale, 0)
	corner.Parent = target
end

local function makeButton(name: string, text: string, color: Color3): (TextButton, UIScale)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = text
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = color
	button.AutoButtonColor = false
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	roundCorners(button, 0.5)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.1, 0)
	padding.PaddingRight = UDim.new(0.1, 0)
	padding.Parent = button
	local squish = Instance.new("UIScale")
	squish.Parent = button
	button.Parent = gui
	return button, squish
end

local sniffButton, sniffSquish = makeButton("SniffButton", "SNIFF", Color3.fromRGB(230, 126, 34))
local sneezeButton, sneezeSquish = makeButton("SneezeButton", "SNEEZE", Color3.fromRGB(46, 174, 96))

local meterFrame = Instance.new("Frame")
meterFrame.Name = "Meter"
meterFrame.AnchorPoint = Vector2.new(0.5, 1)
meterFrame.Position = UDim2.new(0.5, 0, 1, -24)
meterFrame.Size = UDim2.new(0.34, 0, 0, 26)
meterFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
roundCorners(meterFrame, 0.5)
meterFrame.Parent = gui

local meterFill = Instance.new("Frame")
meterFill.Name = "Fill"
meterFill.Size = UDim2.fromScale(0, 1)
meterFill.BackgroundColor3 = Color3.fromRGB(255, 205, 60)
roundCorners(meterFill, 0.5)
meterFill.Parent = meterFrame

local function makeLabel(name: string, position: UDim2, size: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = ""
	label.Parent = gui
	return label
end

local bigLabel = makeLabel("BigText", UDim2.fromScale(0.5, 0.2), UDim2.fromScale(0.6, 0.15))
local hintLabel = makeLabel("Hint", UDim2.new(0.5, 0, 1, -74), UDim2.new(0.5, 0, 0, 24))

-- Roblox's jump button sits in the bottom right on phones, so stay above it.
local function layoutButtons()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local screen = camera.ViewportSize
	local size = math.clamp(math.min(screen.X, screen.Y) * 0.24, 78, 140)
	local jumpSpace = 20
	if UserInputService.TouchEnabled then
		jumpSpace = if math.min(screen.X, screen.Y) <= 500 then 100 else 220
	end
	for index, button in { sneezeButton, sniffButton } do
		button.Size = UDim2.fromOffset(size, size)
		button.Position = UDim2.new(1, -size / 2 - 20, 1, -jumpSpace - size / 2 - (index - 1) * (size + 10))
	end
end

local function watchCamera()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutButtons)
	end
	layoutButtons()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()

local function squash(scale: UIScale)
	scale.Scale = 0.85
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

---------------------------------------------------------------- aim arrow

local arrow = Instance.new("Part")
arrow.Name = "AimArrow"
arrow.Anchored = true
arrow.CanCollide = false
arrow.CanQuery = false
arrow.CanTouch = false
arrow.CastShadow = false
arrow.Material = Enum.Material.Neon
arrow.Size = Vector3.new(0.6, 0.6, 9)

local aimStartedAt: number? = nil

local function getRoot(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function getMeter(): number
	return player:GetAttribute("Meter") or 0
end

local function isReady(): boolean
	return player:GetAttribute("Phase") == "Ready"
end

local function nearPepper(): boolean
	local root = getRoot()
	return root ~= nil and (root.Position - Config.Runway.PepperPosition).Magnitude <= Config.Sniff.Range
end

local function currentAim(startedAt: number): (number, number)
	local camera = Workspace.CurrentCamera
	local look = if camera then camera.CFrame.LookVector else Config.Runway.Forward
	local angle = Formulas.ArrowAngle(
		os.clock() - startedAt,
		Config.Sneeze.MinAngle,
		Config.Sneeze.MaxAngle,
		Config.Sneeze.ArrowSwingSeconds
	)
	return angle, math.atan2(-look.X, -look.Z)
end

---------------------------------------------------------------- actions

local function sniff()
	squash(sniffSquish)
	if isReady() then
		sniffRemote:FireServer()
	end
end

local function startAiming()
	squash(sneezeSquish)
	if isReady() and getMeter() >= Config.Sneeze.MinMeter then
		aimStartedAt = os.clock()
	end
end

local function releaseSneeze()
	local startedAt = aimStartedAt
	aimStartedAt = nil
	if startedAt and isReady() then
		sneezeRemote:FireServer(currentAim(startedAt))
	end
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- Remember which finger is aiming, so lifting a different finger doesn't fire.
local aimInput: InputObject? = nil

sniffButton.InputBegan:Connect(function(input)
	if isPress(input) then
		sniff()
	end
end)

sneezeButton.InputBegan:Connect(function(input)
	if isPress(input) and not aimInput then
		aimInput = input
		startAiming()
	end
end)

UserInputService.InputBegan:Connect(function(input, alreadyHandled)
	if alreadyHandled then
		return
	end
	if input.KeyCode == Enum.KeyCode.E then
		sniff()
	elseif input.KeyCode == Enum.KeyCode.F then
		startAiming()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input == aimInput then
		aimInput = nil
		releaseSneeze()
	elseif input.KeyCode == Enum.KeyCode.F then
		releaseSneeze()
	end
end)

-- Switching windows loses the "let go" event, so cancel the aim instead of sticking.
UserInputService.WindowFocusReleased:Connect(function()
	aimInput = nil
	aimStartedAt = nil
end)

---------------------------------------------------------------- showing the server's answers

player:GetAttributeChangedSignal("Meter"):Connect(function()
	TweenService:Create(meterFill, TweenInfo.new(0.1), { Size = UDim2.fromScale(getMeter(), 1) }):Play()
end)

local function onPhaseChanged()
	local phase = player:GetAttribute("Phase")
	if phase == "Flying" then
		bigLabel.Text = "ACHOO!"
	elseif phase == "Landed" then
		bigLabel.Text = `{player:GetAttribute("LastDistance") or 0} studs!`
	else
		bigLabel.Text = ""
	end
	if phase ~= "Ready" then
		aimStartedAt = nil
	end
end
player:GetAttributeChangedSignal("Phase"):Connect(onPhaseChanged)
onPhaseChanged()

local function hintText(): string
	if not isReady() then
		return ""
	elseif aimStartedAt then
		return "Let go to sneeze!"
	elseif getMeter() >= 1 then
		return "Meter full! Hold SNEEZE"
	elseif not nearPepper() then
		return if getMeter() >= Config.Sneeze.MinMeter then "Hold SNEEZE to aim" else "Go to the pepper"
	else
		return "Tap SNIFF fast!"
	end
end

RunService.RenderStepped:Connect(function()
	hintLabel.Text = hintText()
	sniffButton.BackgroundTransparency = if isReady() and nearPepper() then 0 else 0.6
	sneezeButton.BackgroundTransparency = if isReady() and getMeter() >= Config.Sneeze.MinMeter then 0 else 0.6

	local root = getRoot()
	local startedAt = aimStartedAt
	if not startedAt or not root then
		arrow.Parent = nil
		return
	end
	local angle, yaw = currentAim(startedAt)
	local direction = Vector3.new(Formulas.LaunchDirection(angle, yaw))
	local base = root.Position + Vector3.new(0, 1.5, 0)
	arrow.CFrame = CFrame.lookAt(base + direction * 6.5, base + direction * 20)
	-- Green near the best angle, red far from it.
	local closeness = 1 - math.clamp(math.abs(angle - 45) / 30, 0, 1)
	arrow.Color = Color3.fromRGB(235, 70, 60):Lerp(Color3.fromRGB(80, 230, 100), closeness)
	arrow.Parent = Workspace
end)
