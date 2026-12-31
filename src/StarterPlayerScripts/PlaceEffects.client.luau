-- Announces each place as you fly into it, and turns the sky dark on the Moon.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas"))

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "PlaceGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local banner = Instance.new("TextLabel")
banner.Name = "Place"
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.fromScale(0.5, 0.33)
banner.Size = UDim2.fromScale(0.5, 0.07)
banner.BackgroundTransparency = 1
banner.Font = Enum.Font.FredokaOne
banner.TextScaled = true
banner.TextTransparency = 1
banner.TextStrokeTransparency = 1
banner.Parent = gui

local GOLD = Color3.fromRGB(255, 205, 60)
local WHITE = Color3.new(1, 1, 1)

local function announce(place, isNew: boolean)
	banner.Text = if isNew then `NEW PLACE: {place.Name:upper()}!` else place.Name:upper()
	banner.TextColor3 = if isNew then GOLD else WHITE
	banner.Position = UDim2.fromScale(0.5, 0.33)
	banner.TextTransparency = 0
	banner.TextStrokeTransparency = 0.3
	TweenService:Create(banner, TweenInfo.new(if isNew then 2.5 else 1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
end

---------------------------------------------------------------- the sky

local moon = Config.Places[#Config.Places]
local day = {
	ClockTime = Lighting.ClockTime,
	OutdoorAmbient = Lighting.OutdoorAmbient,
	Ambient = Lighting.Ambient,
}
local NIGHT_LIGHT = Color3.fromRGB(150, 155, 185) -- bright enough to see where you land
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local dayDensity = atmosphere and atmosphere.Density
local shownNight = 0

local function drawSky(distance: number)
	local night = math.clamp((distance - (moon.From - 250)) / 300, 0, 1)
	if math.abs(night - shownNight) < 0.002 and night ~= 0 and night ~= 1 or night == shownNight then
		return
	end
	shownNight = night
	Lighting.ClockTime = day.ClockTime + (24 - day.ClockTime) * night
	Lighting.OutdoorAmbient = day.OutdoorAmbient:Lerp(NIGHT_LIGHT, night)
	Lighting.Ambient = day.Ambient:Lerp(NIGHT_LIGHT, night)
	if atmosphere then
		atmosphere.Density = dayDensity * (1 - night)
	end
end

---------------------------------------------------------------- every frame

local lastPlace = 1
local seenBest = nil -- the record before this flight, so a landing can't hide a new place

RunService.RenderStepped:Connect(function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	if not root or not camera then
		return
	end
	local start, forward = Config.Runway.StartLine, Config.Runway.Forward
	drawSky((camera.CFrame.Position - start):Dot(forward))

	local phase = root:GetAttribute("SneezePhase") or "Ready"
	if phase ~= "Flying" then
		banner.Position = UDim2.fromScale(0.5, 0.43) -- make room for the coins you just earned
		lastPlace = 1
		seenBest = player:GetAttribute("BestDistance")
		return
	end
	local index = Formulas.PlaceAt(Config.Places, (root.Position - start):Dot(forward))
	if index > lastPlace then
		local place = Config.Places[index]
		announce(place, seenBest ~= nil and seenBest < place.From)
		lastPlace = index
	end
end)
