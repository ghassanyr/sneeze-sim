-- Builds the five places along the runway: ground, scenery, things to smash, rings and trampolines.
-- BuildMap runs this and lends it a few building tools.

local rgb = Color3.fromRGB
local M = Enum.Material

local WHITE, BLACK = Color3.new(1, 1, 1), rgb(30, 30, 35)
local RED, YELLOW, BLUE = rgb(225, 65, 60), rgb(255, 205, 60), rgb(70, 140, 235)
local GREEN, PINK, ORANGE = rgb(90, 190, 95), rgb(245, 150, 170), rgb(245, 135, 45)
local WOOD, STEEL, CREAM = rgb(190, 135, 85), rgb(165, 170, 180), rgb(250, 240, 215)

-- Two runway shades take turns, so you can feel your speed.
local GROUND = {
	Bathroom = { rgb(150, 215, 235), rgb(125, 200, 228), rgb(105, 180, 195), M.CeramicTiles, M.SmoothPlastic },
	Kitchen = { rgb(255, 225, 175), rgb(250, 205, 150), rgb(225, 165, 110), M.WoodPlanks, M.SmoothPlastic },
	School = { rgb(250, 160, 140), rgb(240, 140, 120), rgb(110, 185, 95), M.Grass, M.SmoothPlastic },
	City = { rgb(110, 115, 128), rgb(95, 100, 112), rgb(165, 168, 175), M.Concrete, M.Asphalt },
	Moon = { rgb(205, 205, 220), rgb(185, 185, 203), rgb(150, 150, 165), M.Slate, M.SmoothPlastic },
}

return function(map, Config, tools)
	local part, blob, write, along = tools.part, tools.blob, tools.write, tools.along
	local runway = Config.Runway
	local random = Random.new(11) -- the same map every time

	---------------------------------------------------------------- building blocks

	-- D is the distance along the runway, x the side, bottom the height it stands at.
	local function box(d, x, bottom, w, h, l, color, material, parent)
		return part("Scenery", Vector3.new(w, h, l), along(d, x, bottom + h / 2), color, material, parent)
	end

	-- A round pillar standing up.
	local function can(d, x, bottom, wide, tall, color, material, parent)
		local new = part("Scenery", Vector3.new(tall, wide, wide), along(d, x, bottom + tall / 2), color, material, parent)
		new.Shape = Enum.PartType.Cylinder
		new.Orientation = Vector3.new(0, 0, 90)
		return new
	end

	-- A round thing lying down, like a wheel or a toilet roll. It faces the runway.
	local function wheel(d, x, bottom, wide, thick, color, material, parent)
		local new = part("Scenery", Vector3.new(thick, wide, wide), along(d, x, bottom + wide / 2), color, material, parent)
		new.Shape = Enum.PartType.Cylinder
		return new
	end

	local function egg(d, x, bottom, w, h, l, color, parent)
		return blob("Scenery", Vector3.new(w, h, l), along(d, x, bottom + h / 2), color, parent)
	end

	-- A board that players see while flying toward it.
	local function sign(d, x, bottom, w, h, text, back, front)
		local new = box(d, x, bottom, w, h, 1, back)
		write(new, Enum.NormalId.Back, text, front)
		return new
	end

	---------------------------------------------------------------- ground and gates

	local BACK, BEYOND = 120, 200
	local THICK = 60 -- a thin floor lets very fast landings punch an arm or leg through
	for index, place in Config.Places do
		local look = GROUND[place.Name]
		local nextPlace = Config.Places[index + 1]
		local from = if index == 1 then -BACK else place.From
		local to = if nextPlace then nextPlace.From else runway.Length
		local stripes = math.max(1, math.floor((to - from) / 125 + 0.5))
		local stripe = (to - from) / stripes
		for number = 1, stripes do
			local color = look[(number - 1) % 2 + 1]
			part("Runway", Vector3.new(runway.Width, THICK, stripe), along(from + stripe * (number - 0.5), 0, -THICK / 2), color, look[5])
		end
		-- The sides sit slightly lower, so the two surfaces don't flicker.
		local sideTo = if nextPlace then to else to + BEYOND
		local slabs = math.ceil((sideTo - from) / 1500)
		local slab = (sideTo - from) / slabs
		for number = 1, slabs do
			part("Ground", Vector3.new(1200, THICK, slab), along(from + slab * (number - 0.5), 0, -THICK / 2 - 0.2), look[3], look[4])
		end

		-- A gate you fly through. It isn't solid.
		if index > 1 then
			for _, x in { -runway.Width / 2 - 2, runway.Width / 2 + 2 } do
				can(place.From, x, 0, 4, 44, YELLOW).CanCollide = false
			end
			local banner = sign(place.From, 0, 32, runway.Width + 8, 12, place.Name:upper(), rgb(125, 85, 215), WHITE)
			banner.CanCollide = false
		end
	end

	---------------------------------------------------------------- Bathroom

	-- A toilet as big as a house.
	can(62, -80, 0, 26, 16, WHITE)
	can(62, -80, 16, 38, 6, WHITE)
	can(62, -80, 21.6, 28, 0.6, rgb(120, 200, 235))
	box(62, -108, 0, 14, 48, 36, WHITE)
	egg(46, -100, 40, 5, 5, 8, STEEL)
	-- A bath full of bubbles.
	box(84, 84, 0, 44, 20, 74, WHITE)
	box(84, 84, 20, 36, 0.6, 66, rgb(150, 215, 240))
	for _ = 1, 16 do
		local size = random:NextNumber(7, 16)
		egg(84 + random:NextNumber(-26, 26), 84 + random:NextNumber(-12, 12), 18, size, size, size, WHITE).Transparency = 0.15
	end
	egg(100, 80, 20, 16, 13, 20, YELLOW)
	egg(108, 80, 30, 11, 11, 11, YELLOW)
	egg(114, 80, 33, 5, 3, 5, ORANGE)
	-- Toothbrush, toilet rolls and a tissue box.
	box(18, -58, 0, 5, 52, 4, BLUE)
	box(18, -53, 38, 6, 13, 4, WHITE)
	for level = 0, 2 do
		can(112, -58, level * 11, 15, 10.5, WHITE)
		can(112, -58, level * 11 + 10.2, 6, 0.6, WOOD)
	end
	box(-12, -58, 0, 22, 14, 34, BLUE)
	egg(-12, -58, 10, 9, 18, 15, WHITE)

	---------------------------------------------------------------- Kitchen

	-- Fridge with magnets.
	box(180, -78, 0, 38, 82, 40, rgb(235, 240, 245))
	box(180, -58.8, 50, 0.6, 1.5, 40, STEEL)
	box(166, -57.5, 20, 3, 24, 3, STEEL)
	box(166, -57.5, 56, 3, 16, 3, STEEL)
	for index, color in { RED, YELLOW, GREEN, BLUE } do
		box(180 + index * 4, -58.6, 30 + index % 3 * 7, 1, 4, 3, color)
	end
	-- Stove with a pan and a fried egg.
	box(205, 80, 0, 44, 32, 52, STEEL)
	box(205, 57.6, 6, 1, 18, 38, BLACK, M.Glass)
	can(205, 78, 32, 34, 5, BLACK)
	can(205, 78, 36.8, 26, 0.8, WHITE)
	egg(205, 78, 35, 11, 6, 11, YELLOW)
	box(205, 108, 34, 30, 3, 5, WOOD)
	-- Milk, a burger, cheese and a cooking pot.
	box(262, -66, 0, 22, 34, 22, WHITE)
	box(262, -66, 34, 22, 6, 22, BLUE)
	sign(250.5, -66, 10, 18, 12, "MILK", BLUE, WHITE)
	can(292, 74, 0, 42, 8, rgb(225, 160, 85))
	can(292, 74, 8, 46, 3, GREEN)
	can(292, 74, 11, 43, 7, rgb(120, 70, 45))
	box(292, 74, 18, 34, 1.5, 34, YELLOW)
	egg(292, 74, 12, 44, 26, 44, rgb(225, 160, 85))
	box(340, -72, 0, 34, 18, 40, YELLOW)
	for _ = 1, 7 do
		egg(340 + random:NextNumber(-16, 16), -55.5, random:NextNumber(1, 12), 3, 5, 5, rgb(225, 170, 40))
	end
	can(368, 78, 0, 44, 32, RED, M.Metal)
	can(368, 78, 32, 47, 3, STEEL, M.Metal)
	egg(368, 78, 34, 7, 6, 7, BLACK)

	---------------------------------------------------------------- School

	-- The school itself, with a clock.
	box(560, 110, 0, 70, 46, 150, rgb(205, 95, 75), M.Brick)
	box(560, 104, 46, 40, 24, 40, rgb(205, 95, 75), M.Brick)
	wheel(560, 83.6, 49, 18, 1, WHITE)
	box(560, 83, 57, 1, 8, 1.2, BLACK)
	box(557.5, 83, 57, 1, 1.2, 6, BLACK)
	box(560, 74.6, 0, 1, 18, 16, WOOD)
	for index = -3, 3 do
		if index ~= 0 then
			box(560 + index * 20, 74.6, 26, 1, 11, 12, rgb(170, 220, 245), M.Glass)
			box(560 + index * 20, 74.6, 6, 1, 11, 12, rgb(170, 220, 245), M.Glass)
		end
	end
	-- School bus.
	box(490, -66, 4, 20, 20, 60, YELLOW)
	box(490, -55.8, 14, 0.8, 7, 50, rgb(60, 70, 90), M.Glass)
	box(490, -55.6, 9, 0.8, 1.5, 58, BLACK)
	for _, d in { 470, 510 } do
		wheel(d, -57, 0, 10, 3, BLACK)
	end
	-- Basketball hoops.
	for _, x in { -58, 58 } do
		box(660, x, 0, 2, 34, 2, STEEL)
		box(659, x, 30, 16, 11, 1, WHITE)
		box(658.4, x, 32, 7, 5, 0.4, RED)
		can(664, x, 31, 8, 0.8, ORANGE)
	end
	-- Pencil, books, blackboard and an apple.
	can(730, -64, 0, 9, 52, YELLOW)
	can(730, -64, 52, 9.2, 5, STEEL)
	can(730, -64, 57, 9, 7, PINK)
	for index, color in { RED, BLUE, GREEN, ORANGE } do
		box(790, 68, (index - 1) * 8, 34 - index * 2, 7, 46 - index * 3, color)
		box(790, 68, (index - 1) * 8 + 1, 34.6 - index * 2, 5, 44 - index * 3, CREAM)
	end
	box(870, -72, 6, 58, 34, 3, WOOD)
	sign(868, -72, 8, 54, 30, "1 + 1 = ACHOO", rgb(35, 85, 65), WHITE)
	egg(930, 66, 0, 30, 28, 30, RED)
	box(930, 66, 27, 2, 9, 2, WOOD)
	egg(927, 71, 32, 11, 3, 6, GREEN)

	---------------------------------------------------------------- City

	local walls = { rgb(235, 150, 120), rgb(140, 175, 225), rgb(245, 210, 140), rgb(175, 150, 215), rgb(150, 205, 180) }
	for index = 0, 13 do
		for side = -1, 1, 2 do
			local d = 1050 + index * 82
			local tall = random:NextInteger(6, 20) * 10
			local wide = random:NextInteger(44, 60)
			local x = side * (62 + wide / 2)
			box(d, x, 0, wide, tall, 58, walls[random:NextInteger(1, #walls)])
			-- Rows of windows on the front and on the side facing the runway.
			for level = 14, tall - 12, 22 do
				box(d, x, level, wide + 1, 8, 50, rgb(255, 240, 180), M.Glass)
				box(d, x, level, wide - 10, 8, 59, rgb(255, 240, 180), M.Glass)
			end
			box(d, x, tall, wide - 14, 5, 34, STEEL)
		end
	end
	for index, text in { "GOT TISSUES?", "ACHOO & SONS", "COVER YOUR NOSE", "BLESS YOU BANK", "SNOT SODA" } do
		local side = if index % 2 == 0 then 1 else -1
		sign(1010 + index * 205, side * 47, 14, 26, 14, text, if side > 0 then PINK else BLUE, WHITE)
		box(1011 + index * 205, side * 47, 0, 2, 14, 2, STEEL)
	end
	for index = 0, 7 do
		local side = if index % 2 == 0 then 1 else -1
		local d, x = 1060 + index * 140, side * 52
		box(d, x, 1.5, 9, 5, 20, YELLOW)
		box(d, x, 6.5, 8, 4, 10, BLACK, M.Glass)
		for _, spot in { -6, 6 } do
			wheel(d + spot, x, 0, 4, 10, BLACK)
		end
	end

	---------------------------------------------------------------- Moon

	for index = 0, 19 do
		for side = -1, 1, 2 do
			local d = 2250 + index * 140 + random:NextInteger(-30, 30)
			local x = side * random:NextInteger(75, 190)
			local wide = random:NextInteger(26, 70)
			can(d, x, -0.4, wide, 0.6, rgb(125, 125, 140), M.Slate) -- a crater
			can(d, x, -0.3, wide * 0.7, 0.6, rgb(105, 105, 120), M.Slate)
			local size = random:NextInteger(8, 26)
			egg(d + 60, side * random:NextInteger(50, 110), -size * 0.3, size * 1.3, size, size, rgb(170, 170, 185))
		end
	end
	-- A rocket, a flag, a flying saucer and the Earth.
	can(2330, 82, 8, 30, 80, WHITE)
	egg(2330, 82, 66, 30, 48, 30, RED)
	wheel(2330, 66.6, 54, 12, 2, BLUE, M.Glass)
	for _, spot in { { 0, -17 }, { 0, 17 }, { -17, 0 }, { 17, 0 } } do
		box(2330 + spot[1], 82 + spot[2], 0, 5 + math.abs(spot[2]) * 0.5, 26, 5 + math.abs(spot[1]) * 0.5, RED)
	end
	box(2560, -60, 0, 1.5, 44, 1.5, STEEL)
	sign(2560, -47, 26, 26, 16, "SNEEZE NATION", GREEN, WHITE)
	egg(3150, -90, 90, 90, 20, 90, STEEL)
	egg(3150, -90, 98, 44, 34, 44, rgb(130, 235, 190)).Transparency = 0.3
	for turn = 0, 315, 45 do
		local angle = math.rad(turn)
		egg(3150 + math.cos(angle) * 38, -90 + math.sin(angle) * 38, 91, 6, 6, 6, YELLOW).Material = M.Neon
	end
	egg(4700, 420, 180, 230, 230, 230, rgb(60, 130, 225))
	egg(4655, 365, 250, 120, 90, 120, rgb(95, 185, 100))
	egg(4640, 440, 195, 110, 70, 110, rgb(95, 185, 100))
	-- Locals with big noses, watching.
	for index = 0, 6 do
		local side = if index % 2 == 0 then 1 else -1
		local d, x = 2450 + index * 370, side * 52
		egg(d, x, 0, 13, 20, 12, GREEN)
		egg(d, x, 15, 18, 16, 16, GREEN)
		for _, eye in { -4, 4 } do
			egg(d - 7, x + eye, 23, 5, 6, 4, WHITE)
			egg(d - 9, x + eye, 24.5, 2, 3, 2, BLACK)
		end
		egg(d - 9, x, 18, 7, 6, 8, PINK)
	end

	---------------------------------------------------------------- things to smash

	local crash = Instance.new("Folder")
	crash.Name = "Crash"
	crash.Parent = map

	-- The server and every device read these four numbers. Nothing in the folder is solid.
	local function finish(model, kind, middle, radius, bonus)
		model.Name = kind
		model:SetAttribute("Kind", kind)
		model:SetAttribute("Middle", middle)
		model:SetAttribute("Radius", radius)
		model:SetAttribute("Bonus", math.floor(bonus + 0.5))
		for _, piece in model:GetDescendants() do
			if piece:IsA("BasePart") then
				piece.CanCollide = false
				piece.CanQuery = false
				piece.CanTouch = false
			end
		end
		model.Parent = crash
	end

	local builders = {}

	function builders.Rolls(d, x, model)
		for level, count in { 3, 2, 1 } do
			for index = 1, count do
				can(d, x + (index - (count + 1) / 2) * 3.4, (level - 1) * 3, 3.2, 2.9, WHITE, nil, model)
			end
		end
	end

	function builders.Duck(d, x, model)
		egg(d, x, 0, 6, 4.5, 7.5, YELLOW, model)
		egg(d - 2, x, 3.4, 4.2, 4.2, 4.2, YELLOW, model)
		egg(d - 4.3, x, 4.6, 2.2, 1.1, 2, ORANGE, model)
		for _, eye in { -1.2, 1.2 } do
			egg(d - 3.7, x + eye, 5.8, 0.7, 0.9, 0.6, BLACK, model)
		end
	end

	function builders.Plates(d, x, model)
		for level = 0, 6 do
			can(d, x + random:NextNumber(-0.6, 0.6), level * 0.9, 6, 0.7, if level % 2 == 0 then WHITE else BLUE, nil, model)
		end
	end

	function builders.Milk(d, x, model)
		for index = -1, 1 do
			box(d + math.abs(index) * 1.5, x + index * 3.4, 0, 2.8, 5, 2.8, WHITE, nil, model)
			box(d + math.abs(index) * 1.5, x + index * 3.4, 5, 2.8, 1.2, 2.8, if index == 0 then RED else BLUE, nil, model)
		end
	end

	function builders.Pins(d, x, model)
		for row = 0, 2 do
			for index = 0, row do
				local pinX = x + (index - row / 2) * 3
				egg(d + row * 2.6, pinX, 0, 1.9, 5.4, 1.9, WHITE, model)
				can(d + row * 2.6, pinX, 3.6, 1.5, 0.5, RED, nil, model)
			end
		end
	end

	function builders.Desk(d, x, model)
		box(d, x, 3.6, 7, 0.6, 4.5, WOOD, nil, model)
		for _, leg in { -3, 3 } do
			box(d, x + leg, 0, 0.6, 3.6, 4, STEEL, nil, model)
		end
		box(d, x - 1, 4.2, 2.4, 0.8, 3, RED, nil, model)
		box(d, x - 1, 5, 2.2, 0.7, 2.8, BLUE, nil, model)
		egg(d, x + 2, 4.2, 1.6, 1.6, 1.6, GREEN, model)
	end

	function builders.Window(d, x, model)
		for column = -1, 1 do
			for row = 0, 2 do
				local glass = box(d, x + column * 3.1, row * 3.1, 3, 3, 0.4, rgb(160, 220, 250), M.Glass, model)
				glass.Transparency = 0.35
			end
		end
		for _, edge in { -5, 5 } do
			box(d, x + edge, 0, 0.8, 9.6, 0.8, WOOD, nil, model)
		end
		box(d, x, 9.4, 10.8, 0.8, 0.8, WOOD, nil, model)
	end

	function builders.Cones(d, x, model)
		for index = -2, 2 do
			box(d + math.abs(index) * 2, x + index * 3, 0, 2.6, 0.4, 2.6, BLACK, nil, model)
			egg(d + math.abs(index) * 2, x + index * 3, -1, 2, 6, 2, ORANGE, model)
		end
	end

	function builders.Trash(d, x, model)
		can(d, x, 0, 4.4, 5.6, STEEL, M.Metal, model)
		can(d, x, 5.6, 5, 0.6, rgb(125, 130, 140), M.Metal, model)
		for _, spot in { { -3.6, 0 }, { 3.6, 0.5 }, { 1, 3 } } do
			egg(d + spot[2], x + spot[1], 0, 3.4, 3.4, 3.4, BLACK, model)
		end
		egg(d - 3, x - 1, 0, 3, 0.9, 1.4, YELLOW, model) -- a banana
	end

	function builders.Alien(d, x, model)
		egg(d, x, 0, 4, 5, 3.6, GREEN, model)
		egg(d, x, 3.8, 5.4, 4.6, 4.8, GREEN, model)
		for _, eye in { -1.2, 1.2 } do
			egg(d - 2, x + eye, 6, 1.5, 1.8, 1.2, WHITE, model)
			egg(d - 2.6, x + eye, 6.4, 0.6, 0.9, 0.6, BLACK, model)
		end
		egg(d - 2.8, x, 4.8, 2, 1.7, 2.2, PINK, model)
	end

	function builders.Cheese(d, x, model)
		for _, spot in { { 0, 0, 0 }, { 3.6, 0, 1 }, { -3.6, 0, 1 }, { 1.2, 3, 0 } } do
			box(d + spot[3], x + spot[1], spot[2], 3.4, 2.9, 3.4, YELLOW, nil, model)
			egg(d + spot[3] - 1.7, x + spot[1] + 0.5, spot[2] + 1, 1.1, 1.1, 0.6, rgb(225, 170, 40), model)
		end
	end

	function builders.Crystals(d, x, model)
		for index, tall in { 5, 8, 6, 4 } do
			local color = if index % 2 == 0 then rgb(190, 110, 255) else rgb(110, 220, 255)
			local shard = box(d + index % 2 * 1.5, x + (index - 2.5) * 2.2, 0, 1.6, tall, 1.6, color, M.Neon, model)
			shard.Orientation = Vector3.new(0, 45, (2.5 - index) * 9)
		end
	end

	-- The same cow turns up in every place.
	function builders.Cow(d, x, model)
		box(d, x, 3, 4.6, 4.6, 8, WHITE, nil, model)
		for _, legX in { -1.6, 1.6 } do
			for _, legD in { -3, 3 } do
				box(d + legD, x + legX, 0, 1.1, 3, 1.1, WHITE, nil, model)
			end
		end
		box(d - 5, x, 5.4, 3.4, 3.4, 3, WHITE, nil, model)
		egg(d - 6.8, x, 5, 3.6, 2.4, 2.4, PINK, model)
		for _, side in { -1, 1 } do
			egg(d - 6.6, x + side, 7.4, 0.7, 0.9, 0.5, BLACK, model)
			egg(d - 5, x + side * 2.4, 7.2, 1.8, 1, 0.8, BLACK, model)
			egg(d + side * 2, x + side * 2.2, 4.5, 0.8, 2.6, 3, BLACK, model)
		end
		egg(d + 1, x, 7.2, 3, 0.9, 3.4, BLACK, model)
		egg(d + 1.5, x, 2.3, 2.2, 1.6, 2.2, PINK, model)
	end

	-- Keeps things off the trampolines.
	local function isFree(d, x)
		for _, spot in Config.Trampolines.Spots do
			if math.abs(spot.Distance - d) < 17 and math.abs(spot.X - x) < 17 then
				return false
			end
		end
		return true
	end

	local function place(kind, d, x, bonus)
		local model = Instance.new("Model")
		builders[kind](d, x, model)
		finish(model, kind, along(d, x, 3), 4.5, bonus)
	end

	for index, info in Config.Places do
		local nextPlace = Config.Places[index + 1]
		local to = (if nextPlace then nextPlace.From else runway.Length) - 12
		local from = if index == 1 then 45 else info.From + 15 -- leave room at the pepper
		local cowAt = from + (to - from) * 0.6
		local cowDone = false
		local number = 0
		for d = from, to, info.Spacing do
			local x = random:NextInteger(-info.Spread, info.Spread)
			if not isFree(d, x) then
				x = if x > 0 then x - 24 else x + 24
			end
			if not isFree(d, x) then
				continue
			end
			if not cowDone and d >= cowAt then
				cowDone = true
				place("Cow", d, x, info.Bonus * Config.Smash.CowBonus)
			else
				number += 1
				place(info.Smash[(number - 1) % #info.Smash + 1], d, x, info.Bonus)
			end
		end
	end

	---------------------------------------------------------------- rings

	for _, spot in Config.Rings.Spots do
		-- A 45 degree sneeze that flies Range studs from the pepper passes here.
		local flown = spot.Range * spot.Along
		local d = flown - runway.ReturnPosition.Z
		local height = 5 + flown * (1 - spot.Along)
		local radius = 8 + spot.Range / 200 -- long sneezes are harder to aim, so their rings are bigger
		local model = Instance.new("Model")
		local pieces = 14
		for index = 1, pieces do
			local angle = index / pieces * 2 * math.pi
			local thick = radius / 6
			local size = Vector3.new(thick, 2 * math.pi * radius / pieces + thick * 0.4, thick)
			local piece = part("Piece", size, along(d, spot.X, height), YELLOW, M.Neon, model)
			piece.CFrame = piece.CFrame * CFrame.Angles(0, 0, angle) * CFrame.new(radius, 0, 0)
			piece.CastShadow = false
		end
		finish(model, "Ring", along(d, spot.X, height), radius, spot.Range * Config.Rings.BonusPerStud)
	end

	---------------------------------------------------------------- trampolines

	local wide = Config.Trampolines.Radius * 2
	for _, spot in Config.Trampolines.Spots do
		local model = Instance.new("Model")
		model.Name = "Trampoline"
		for _, piece in {
			can(spot.Distance, spot.X, 0, wide, 0.5, RED, nil, model),
			can(spot.Distance, spot.X, 0.1, wide - 3, 0.5, rgb(45, 60, 110), nil, model),
			can(spot.Distance, spot.X, 0.2, wide / 3, 0.5, YELLOW, nil, model),
		} do
			piece.CanCollide = false -- the bounce comes from the numbers in Config
			piece.CanQuery = false
			piece.CanTouch = false
		end
		model.Parent = map
	end
end
