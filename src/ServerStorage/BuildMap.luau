-- Builds the whole map. In Studio's Edit mode, run: require(game.ServerStorage.BuildMap)()
-- It only ever replaces Workspace.Map, so it is safe to run again.

return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Workspace = game:GetService("Workspace")
	-- A fresh copy, because Studio remembers the old numbers after Config is edited.
	local Config = require(ReplicatedStorage.Config:Clone())
	local runway = Config.Runway

	-- "Persistent" keeps the whole runway loaded, so nobody flies off the visible part.
	local map = Instance.new("Model")
	map.Name = "Map"
	map.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local function part(name, size, position, color, material, parent)
		local new = Instance.new("Part")
		new.Name = name
		new.Anchored = true
		new.Size = size
		new.Position = position
		new.Color = color
		new.Material = material or Enum.Material.SmoothPlastic
		new.TopSurface = Enum.SurfaceType.Smooth
		new.BottomSurface = Enum.SurfaceType.Smooth
		new.Parent = parent or map
		return new
	end

	-- An egg-shaped piece you can walk through.
	local function blob(name, size, position, color, parent)
		local new = part(name, size, position, color, nil, parent)
		new.CanCollide = false
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = new
		return new
	end

	local function write(target, face, text, color)
		local surface = Instance.new("SurfaceGui")
		surface.Face = face
		surface.CanvasSize = Vector2.new(200, 100) -- small canvas = big text
		surface.LightInfluence = 0 -- readable in the shade too
		surface.Parent = target
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		label.Parent = surface
	end

	local function along(distance, x, y)
		return runway.StartLine + runway.Forward * distance + Vector3.new(x, y, 0)
	end

	-- Ground: the runway changes color every 500 studs, so you can see how far you got.
	local back = 120
	local thick = 60 -- a thin floor lets very fast landings punch an arm or leg through
	local colors = {
		Color3.fromRGB(255, 173, 173), Color3.fromRGB(255, 214, 165), Color3.fromRGB(253, 255, 182),
		Color3.fromRGB(202, 255, 191), Color3.fromRGB(155, 246, 255), Color3.fromRGB(160, 196, 255),
		Color3.fromRGB(189, 178, 255), Color3.fromRGB(255, 198, 255),
	}
	part("RunwayStart", Vector3.new(runway.Width, thick, back), along(-back / 2, 0, -thick / 2), Color3.fromRGB(235, 235, 245))
	for index = 1, runway.Length / 500 do
		local color = colors[(index - 1) % #colors + 1]
		part("Runway" .. index, Vector3.new(runway.Width, thick, 500), along(index * 500 - 250, 0, -thick / 2), color)
	end
	-- Grass, wide on both sides, slightly lower so the two surfaces don't flicker.
	local total = runway.Length + back + 200
	for index = 1, 3 do
		local length = total / 3
		part("Grass" .. index, Vector3.new(1200, thick, length), along(-back + length * (index - 0.5), 0, -thick / 2 - 0.2), Color3.fromRGB(110, 185, 95), Enum.Material.Grass)
	end

	part("StartLine", Vector3.new(runway.Width, 0.1, 2), along(0, 0, 0.05), Color3.new(1, 1, 1), Enum.Material.Neon).CanCollide = false

	-- The safe area: a green floor, with a sign on each side of its edge.
	local safe = Config.SafeArea
	local safeColor = Color3.fromRGB(150, 230, 175)
	local safeWidth, safeLength = safe.MaxX - safe.MinX, safe.MaxZ - safe.MinZ
	local safeMiddle = Vector3.new((safe.MinX + safe.MaxX) / 2, 0.05, (safe.MinZ + safe.MaxZ) / 2)
	part("SafeFloor", Vector3.new(safeWidth, 0.1, safeLength), safeMiddle, safeColor).CanCollide = false
	for _, x in { safe.MinX + 8, safe.MaxX - 8 } do
		local sign = part("SafeSign", Vector3.new(12, 4, 0.5), Vector3.new(x, 2.2, safe.MinZ), Color3.fromRGB(35, 120, 75)) -- low, so you can see over it
		sign.CanCollide = false
		write(sign, Enum.NormalId.Front, "SAFE ZONE", Color3.new(1, 1, 1))
		write(sign, Enum.NormalId.Back, "SNEEZE ZONE", Color3.new(1, 1, 1))
	end

	-- Distance lines and signs.
	for distance = runway.MarkerSpacing, runway.Length, runway.MarkerSpacing do
		local major = distance % 100 == 0
		local line = part("Marker" .. distance, Vector3.new(runway.Width, 0.1, if major then 1.5 else 0.6), along(distance, 0, 0.05), Color3.new(1, 1, 1))
		line.CanCollide = false
		if major then
			local sign = part("Sign" .. distance, Vector3.new(14, 7, 0.5), along(distance, runway.Width / 2 + 9, 6), Color3.fromRGB(40, 45, 60))
			write(sign, Enum.NormalId.Back, tostring(distance), Color3.new(1, 1, 1))
		end
	end

	-- The all-time board. The Leaderboard script fills in the names and distances.
	local rows = Config.Leaderboard.Rows
	local navy = Color3.fromRGB(35, 40, 60)
	local boardSize = 22 -- it fits beside the runway without reaching over it
	local boardAt = Vector3.new(38, 3.5 + boardSize / 2, -10)
	local board = part("BestBoard", Vector3.new(boardSize, boardSize, 1), boardAt, navy)
	board.CFrame = CFrame.lookAt(boardAt, Vector3.new(0, boardAt.Y, 18))
	board.CanCollide = false
	for _, x in { -8, 8 } do
		local height = boardAt.Y + boardSize / 2
		local post = part("BoardPost", Vector3.new(1.4, height, 1.4), boardAt, Color3.fromRGB(240, 120, 160))
		post.CFrame = board.CFrame * CFrame.new(x, height / 2 - boardAt.Y, 1.2)
	end
	local screen = Instance.new("SurfaceGui")
	screen.Name = "Screen"
	screen.Face = Enum.NormalId.Front
	screen.CanvasSize = Vector2.new(1000, 1000)
	screen.LightInfluence = 0
	screen.Parent = board
	local function boardText(name, text, x, y, width, height, color, align, holder)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.Position = UDim2.fromOffset(x, y)
		label.Size = UDim2.fromOffset(width, height)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextSize = height * 0.8
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.TextXAlignment = align
		label.TextColor3 = color
		label.Text = text
		label.Parent = holder or screen
		return label
	end
	local medals = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(205, 215, 230), Color3.fromRGB(235, 160, 100) }
	local white = Color3.new(1, 1, 1)
	boardText("Title", "LONGEST SNEEZES", 0, 25, 1000, 110, medals[1], Enum.TextXAlignment.Center)
	local rowHeight = 780 / rows
	for index = 1, rows do
		local row = Instance.new("Frame")
		row.Name = "Row" .. index
		row.Position = UDim2.fromOffset(30, 150 + (index - 1) * rowHeight)
		row.Size = UDim2.fromOffset(940, rowHeight - 6)
		row.BackgroundColor3 = white
		row.BackgroundTransparency = if index % 2 == 1 then 0.9 else 1
		row.BorderSizePixel = 0
		row.Parent = screen
		local color = medals[index] or white
		boardText("Rank", tostring(index), 10, 0, 90, rowHeight - 6, color, Enum.TextXAlignment.Center, row)
		boardText("PlayerName", "-", 120, 0, 590, rowHeight - 6, color, Enum.TextXAlignment.Left, row)
		boardText("Distance", "", 720, 0, 200, rowHeight - 6, color, Enum.TextXAlignment.Right, row)
	end
	boardText("Footer", "", 0, 940, 1000, 45, Color3.fromRGB(190, 200, 220), Enum.TextXAlignment.Center)

	-- Giant tissue boxes down the left side.
	local boxColors = { Color3.fromRGB(90, 170, 240), Color3.fromRGB(240, 120, 160), Color3.fromRGB(130, 200, 120) }
	for index = 1, 24 do
		local distance = index * 200 - 60
		local x = -runway.Width / 2 - 16
		part("TissueBox", Vector3.new(12, 8, 16), along(distance, x, 4), boxColors[(index - 1) % 3 + 1])
		blob("Tissue", Vector3.new(5, 9, 8), along(distance, x, 10), Color3.new(1, 1, 1))
	end

	-- The pepper pile and its shaker.
	local at = runway.PepperPosition
	local dark = Color3.fromRGB(45, 38, 35)
	for _, spot in {
		{ 7, 0, 0.3, 0 }, { 4, 3, -0.2, 1.5 }, { 4, -3, -0.2, 1.8 }, { 3.6, 1.5, -0.2, -3 }, { 3.6, -2, -0.2, -2.8 }, { 2.4, 4.2, -0.3, -1.6 },
	} do
		local ball = part("Pepper", Vector3.one * spot[1], at + Vector3.new(spot[2], spot[3], spot[4]), dark, Enum.Material.Slate)
		ball.Shape = Enum.PartType.Ball
	end
	local tilt = CFrame.new(at + Vector3.new(-5.5, 11.5, 0)) * CFrame.Angles(0, 0, math.rad(-40))
	local body = part("Shaker", Vector3.new(9, 6, 6), at, Color3.fromRGB(245, 240, 230))
	body.Shape = Enum.PartType.Cylinder
	body.CFrame = tilt
	local cap = part("ShakerCap", Vector3.new(2, 6.4, 6.4), at, Color3.fromRGB(150, 155, 165), Enum.Material.Metal)
	cap.Shape = Enum.PartType.Cylinder
	cap.CFrame = tilt * CFrame.new(5, 0, 0)
	for _, piece in { body, cap } do
		piece.CanCollide = false
	end

	-- The Giant Nose behind the start, on a giant face so it clearly reads as a nose.
	-- Everything looks solid, but the real wall is invisible, so the camera doesn't
	-- jump around when you're up the nostril.
	local skin = Color3.fromRGB(245, 185, 155)
	local nostril = Config.GiantNose.NostrilPosition
	local function onFace(x, y, z)
		return Vector3.new(x, nostril.Y + y, nostril.Z + z)
	end

	local face = Instance.new("Model")
	face.Name = "GiantFace"
	blob("Head", Vector3.new(72, 62, 36), onFace(0, 8, 30), skin, face)
	for _, side in { -1, 1 } do
		blob("Ear", Vector3.new(12, 20, 10), onFace(37 * side, 8, 32), skin, face)
		blob("Eye", Vector3.new(16, 17, 10), onFace(15 * side, 20, 15), Color3.new(1, 1, 1), face)
		blob("Pupil", Vector3.new(6, 7, 4), onFace(13 * side, 18, 10.5), Color3.fromRGB(35, 30, 40), face)
		local brow = blob("Eyebrow", Vector3.new(17, 4, 5), onFace(16 * side, 32, 17), Color3.fromRGB(95, 60, 40), face)
		brow.Orientation = Vector3.new(0, 0, 14 * side)
	end
	blob("Mouth", Vector3.new(24, 7, 6), onFace(0, -10, 16), Color3.fromRGB(130, 40, 50), face)
	face.Parent = map

	-- Only these pieces swell when the nose sniffs.
	local nose = Instance.new("Model")
	nose.Name = "GiantNose"
	local pink = Color3.fromRGB(245, 150, 130)
	nose:SetAttribute("Middle", onFace(0, 4, 12))
	blob("Tip", Vector3.new(30, 18, 24), onFace(0, 4, 8), pink, nose)
	blob("LeftSide", Vector3.new(12, 11, 14), onFace(-13, 2, 11), pink, nose)
	blob("RightSide", Vector3.new(12, 11, 14), onFace(13, 2, 11), pink, nose)
	local hole = Color3.fromRGB(60, 22, 25)
	blob("RightNostril", Vector3.new(7, 6, 7), onFace(nostril.X, 0, 0), hole, nose)
	blob("LeftNostril", Vector3.new(7, 6, 7), onFace(-nostril.X, 0, 0), hole, nose)
	nose.Parent = map
	local wall = part("FaceWall", Vector3.new(60, 48, 20), onFace(0, 8, 28), skin)
	wall.Transparency = 1

	-- A giant pillow at the far end.
	local pillow = part("Pillow", Vector3.new(160, 70, 24), along(runway.Length + 30, 0, 33), Color3.fromRGB(250, 250, 255), Enum.Material.Fabric)
	write(pillow, Enum.NormalId.Back, "BLESS YOU!", Color3.fromRGB(25, 60, 150))

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "Spawn"
	spawnPad.Anchored = true
	spawnPad.Size = Vector3.new(12, 1, 12)
	spawnPad.CFrame = CFrame.lookAlong(runway.SpawnPosition, runway.Forward)
	spawnPad.Color = Color3.fromRGB(110, 190, 240)
	spawnPad.TopSurface = Enum.SurfaceType.Smooth
	spawnPad.Duration = 0
	spawnPad.Parent = map

	-- Swap the maps only once the new one is finished, so an error can't leave you with none.
	local old = Workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	map.Parent = Workspace
	return #map:GetDescendants()
end
