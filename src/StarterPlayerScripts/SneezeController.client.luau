-- What the player sees: buttons, meter, aim arrow and messages.
-- It never decides anything. It only shows what the simulation says.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas"))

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

local function makeButton(name: string, text: string, color: Color3): TextButton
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
	squish.Name = "Squish"
	squish.Parent = button
	button.Parent = gui
	return button
end

local sniffButton = makeButton("SniffButton", "SNIFF", Color3.fromRGB(230, 126, 34))
local sneezeButton = makeButton("SneezeButton", "SNEEZE", Color3.fromRGB(46, 174, 96))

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
local bigScale = Instance.new("UIScale")
bigScale.Parent = bigLabel
local newsLabel = makeLabel("News", UDim2.fromScale(0.5, 0.09), UDim2.fromScale(0.5, 0.07))
newsLabel.TextColor3 = Color3.fromRGB(255, 205, 60)
local hintLabel = makeLabel("Hint", UDim2.new(0.5, 0, 1, -74), UDim2.new(0.4, 0, 0, 24))

-- On touch screens Roblox puts a jump button in the bottom right corner. SNEEZE goes above it
-- and SNIFF beside it, because that is the easiest place to tap fast with a thumb.
local function layoutButtons()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local shortSide = math.min(camera.ViewportSize.X, camera.ViewportSize.Y)
	local size = math.clamp(shortSide * 0.24, 78, 140)
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local small = shortSide <= 500 -- Roblox uses a smaller jump button on these screens
	local above = if not touch then 20 elseif small then 100 else 220

	sneezeButton.Size = UDim2.fromOffset(size, size)
	sneezeButton.Position = UDim2.new(1, -size / 2 - 20, 1, -above - size / 2)
	if touch and camera.ViewportSize.X > camera.ViewportSize.Y then
		local sniffSize = size * 1.15
		local beside = if small then 110 else 186
		local bottom = if small then 16 else 80
		sniffButton.Size = UDim2.fromOffset(sniffSize, sniffSize)
		sniffButton.Position = UDim2.new(1, -beside - sniffSize / 2, 1, -bottom - sniffSize / 2)
	else
		-- With a keyboard, or a phone held upright, there is only room for a stack.
		sniffButton.Size = UDim2.fromOffset(size, size)
		sniffButton.Position = UDim2.new(1, -size / 2 - 20, 1, -above - size * 1.5 - 10)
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
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layoutButtons)
watchCamera()

---------------------------------------------------------------- connect the on-screen buttons

-- The server creates the actions with their keys. The buttons only exist on this device,
-- so they are attached here.
local function connectButton(actionName: string, button: TextButton)
	local context = player:WaitForChild("GameplayContext")
	local action = context:WaitForChild(actionName) :: InputAction
	local binding = Instance.new("InputBinding")
	binding.Name = "TouchBinding"
	binding.UIButton = button
	binding.Parent = action

	local squish = button:FindFirstChild("Squish") :: UIScale
	action.Pressed:Connect(function()
		squish.Scale = 0.85
		TweenService:Create(squish, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
end
task.spawn(connectButton, "SniffAction", sniffButton)
task.spawn(connectButton, "SneezeAction", sneezeButton)

---------------------------------------------------------------- draw the current state every frame

local arrow = Instance.new("Part")
arrow.Name = "AimArrow"
arrow.Anchored = true
arrow.CanCollide = false
arrow.CanQuery = false
arrow.CanTouch = false
arrow.CastShadow = false
arrow.Material = Enum.Material.Neon
arrow.Size = Vector3.new(0.6, 0.6, 9)

local function drawArrow(root: BasePart, aimStartedAt: number)
	local camera = Workspace.CurrentCamera
	if aimStartedAt <= 0 or not camera then
		arrow.Parent = nil
		return
	end
	local angle = Formulas.ArrowAngle(
		time() - aimStartedAt,
		Config.Sneeze.MinAngle,
		Config.Sneeze.MaxAngle,
		Config.Sneeze.ArrowSwingSeconds
	)
	local look = camera.CFrame.LookVector
	local direction = Vector3.new(Formulas.LaunchDirection(angle, math.atan2(-look.X, -look.Z)))
	local base = root.Position + Vector3.new(0, 1.5, 0)
	arrow.CFrame = CFrame.lookAt(base + direction * 6.5, base + direction * 20)
	-- Green near the best angle, red far from it.
	local closeness = 1 - math.clamp(math.abs(angle - 45) / 30, 0, 1)
	arrow.Color = Color3.fromRGB(235, 70, 60):Lerp(Color3.fromRGB(80, 230, 100), closeness)
	arrow.Parent = Workspace
end

local function hintText(meter: number, aiming: boolean, nearPepper: boolean): string
	local onKeyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	local sneezeKey = if onKeyboard then "F" else "SNEEZE"
	if aiming then
		return "Let go to sneeze!"
	elseif meter >= 1 then
		return `Meter full! Hold {sneezeKey}`
	elseif nearPepper then
		return `Tap {if onKeyboard then "E" else "SNIFF"} fast!`
	elseif meter >= Config.Sneeze.MinMeter then
		return `Hold {sneezeKey} to aim`
	end
	return "Go to the pepper"
end

-- Everyone hears who did a Mega Sneeze.
local newsNumber = 0
ReplicatedStorage:WaitForChild("MegaSneeze").OnClientEvent:Connect(function(sneezer: Player)
	newsNumber += 1
	local mine = newsNumber
	newsLabel.Text = `{if sneezer == player then "You" else sneezer.DisplayName} did a MEGA SNEEZE!`
	task.wait(4)
	if mine == newsNumber then
		newsLabel.Text = ""
	end
end)

local showingScore = false

RunService.RenderStepped:Connect(function(deltaTime)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		arrow.Parent = nil
		return
	end

	local phase = root:GetAttribute("SneezePhase") or "Ready"
	local meter = root:GetAttribute("SneezeMeter") or 0
	local aimStartedAt = root:GetAttribute("SneezeAimStartedAt") or 0
	local ready = phase == "Ready"
	local nearPepper = (root.Position - Config.Runway.PepperPosition).Magnitude <= Config.Sniff.Range

	local shown = meterFill.Size.X.Scale
	meterFill.Size = UDim2.fromScale(shown + (meter - shown) * math.min(1, deltaTime * 20), 1)

	-- The nose also fetches players who were shoved off the map, and they have no score to show.
	showingScore = phase == "Landed" or (phase == "Sniffed" and showingScore)
	local message = ""
	if phase == "Flying" then
		message = "ACHOO!"
	elseif phase == "Landed" or (phase == "Sniffed" and showingScore) then
		message = `{root:GetAttribute("SneezeLastDistance") or 0} studs!`
	elseif phase == "Popped" then
		message = "POP!"
	elseif phase == "Shoved" then
		message = "SNEEZED ON!"
	elseif phase == "Blasted" then
		message = "MEGA SNEEZED!"
	end
	if message ~= bigLabel.Text then
		bigLabel.Text = message
		bigScale.Scale = 0.3
		TweenService:Create(bigScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	hintLabel.Text = if ready then hintText(meter, aimStartedAt > 0, nearPepper) else ""
	sniffButton.BackgroundTransparency = if ready and nearPepper then 0 else 0.6
	sneezeButton.BackgroundTransparency = if ready and meter >= Config.Sneeze.MinMeter then 0 else 0.6
	drawArrow(root, aimStartedAt)
end)
