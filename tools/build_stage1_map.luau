-- Run once in Studio (Edit mode) to build the plain Stage 1 map.
-- It only ever replaces Workspace.Map, so it is safe to run again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Config)
local runway = Config.Runway

local old = Workspace:FindFirstChild("Map")
if old then
	old:Destroy()
end

-- "Persistent" keeps the whole runway loaded, so nobody flies off the visible part.
local map = Instance.new("Model")
map.Name = "Map"
map.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

local function part(name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material): Part
	local new = Instance.new("Part")
	new.Name = name
	new.Anchored = true
	new.Size = size
	new.Position = position
	new.Color = color
	new.Material = material
	new.TopSurface = Enum.SurfaceType.Smooth
	new.BottomSurface = Enum.SurfaceType.Smooth
	new.Parent = map
	return new
end

-- A single part can't be longer than 2048 studs, so the runway is several pieces.
local back = 60
local pieces = math.ceil((runway.Length + back) / 2000)
local pieceLength = (runway.Length + back) / pieces
for index = 1, pieces do
	local z = back - pieceLength * (index - 0.5)
	part("Runway" .. index, Vector3.new(runway.Width, 4, pieceLength), Vector3.new(0, -2, z), Color3.fromRGB(125, 135, 150), Enum.Material.SmoothPlastic)
end
-- Grass, wide on both sides, slightly lower so the two surfaces don't flicker.
for index = 1, pieces do
	local z = back - pieceLength * (index - 0.5)
	part("Grass" .. index, Vector3.new(1200, 4, pieceLength), Vector3.new(0, -2.2, z), Color3.fromRGB(95, 160, 80), Enum.Material.Grass)
end

part("StartLine", Vector3.new(runway.Width, 0.1, 2), runway.StartLine + Vector3.new(0, 0.05, 0), Color3.new(1, 1, 1), Enum.Material.Neon).CanCollide = false

for distance = runway.MarkerSpacing, runway.Length, runway.MarkerSpacing do
	local major = distance % 100 == 0
	local line = part("Marker" .. distance, Vector3.new(runway.Width, 0.1, if major then 1.5 else 0.6), runway.StartLine + runway.Forward * distance + Vector3.new(0, 0.05, 0), Color3.fromRGB(255, 225, 90), Enum.Material.SmoothPlastic)
	line.CanCollide = false
	if major then
		local sign = part("Sign" .. distance, Vector3.new(14, 7, 0.5), runway.StartLine + runway.Forward * distance + Vector3.new(runway.Width / 2 + 9, 6, 0), Color3.fromRGB(40, 45, 60), Enum.Material.SmoothPlastic)
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Back -- faces the start line
		surface.CanvasSize = Vector2.new(200, 100) -- small canvas = big text
		surface.Parent = sign
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Text = tostring(distance)
		label.Parent = surface
	end
end

local pepper = part("Pepper", Vector3.new(7, 7, 7), runway.PepperPosition + Vector3.new(0, 0.5, 0), Color3.fromRGB(45, 38, 35), Enum.Material.Slate)
pepper.Shape = Enum.PartType.Ball

local spawnPad = Instance.new("SpawnLocation")
spawnPad.Name = "Spawn"
spawnPad.Anchored = true
spawnPad.Size = Vector3.new(12, 1, 12)
spawnPad.CFrame = CFrame.lookAlong(runway.SpawnPosition, runway.Forward)
spawnPad.Color = Color3.fromRGB(110, 190, 240)
spawnPad.Duration = 0
spawnPad.Parent = map

map.Parent = Workspace
return `Built map with {#map:GetChildren()} pieces`
