-- Every balance number lives here. Change a number, press Play, feel the difference.
-- "Studs" are Roblox's unit of length. A character is about 5 studs tall.

local Config = {}

Config.Sniff = {
	TapsToFill = 15, -- taps needed to fill the meter, before upgrades
	MaxTapsPerSecond = 12, -- the server ignores taps faster than this
	TapBurst = 3, -- small allowance for taps that arrive bunched together
	Range = 16, -- how close to the pepper you must stand, in studs
}

Config.Sneeze = {
	FullMeterDistance = 100, -- studs flown by a perfect full-meter sneeze, before upgrades
	MeterExponent = 1.3, -- above 1 rewards waiting for a fuller meter
	MinMeter = 0.2, -- smallest meter that can sneeze (0.2 = 20%)
	MinAngle = 10, -- lowest point of the arrow's swing, in degrees
	MaxAngle = 80, -- highest point of the arrow's swing (45 flies farthest)
	ArrowSwingSeconds = 1.4, -- time for one full swing up and back down
}

Config.Flight = {
	GroundDrag = 4, -- how quickly sliding stops after landing (higher = shorter slides)
	MaxBounceSpeed = 70, -- fastest you can bounce back up (70 reaches about 12 studs)
	TumbleSpeed = 7, -- how fast you somersault through the air
	LimbStrength = 2, -- 0 = completely limp, higher = stiffer arms and legs
	RestSpeed = 3, -- slower than this counts as stopped
	RestSeconds = 0.35, -- must stay that slow for this long
	MaxSlideSeconds = 3, -- longest bounce and slide after first touching down
	MaxSeconds = 15, -- safety limit for a whole flight
	ShowResultSeconds = 1, -- pause on the result before the Giant Nose sniffs
}

-- The Giant Nose sniffs you back to the start, then pops you out beside the pepper.
Config.GiantNose = {
	NostrilPosition = Vector3.new(6, 15, 50),
	SniffSeconds = 1.3, -- time to be sucked back, from any distance
	InsideSeconds = 0.35, -- time spent up the nose
	PopSeconds = 0.8, -- time flying from the nose to the pepper
	PopHeight = 12, -- how high the pop arcs, in studs
	SpinSpeed = 14, -- how fast you tumble while being sucked in
}

-- What your sneeze does to players near you.
Config.Knockback = {
	Radius = 20, -- how close they must be, in studs
	MinSpeed = 45, -- the weakest shove
	MaxSpeed = 100, -- the strongest: a full sneeze right next to them
	Lift = 0.8, -- how much of the shove goes upward
	SafeSeconds = 3, -- nobody can shove you for this long after you get back up
}

-- Inside this area nobody can be shoved, and sneezes shove nobody.
-- It ends where the pepper comes into reach, so you can't sniff in safety.
Config.SafeArea = { MinX = -30, MaxX = 30, MinZ = 24, MaxZ = 120 }

-- The runway points along negative Z. The start line is at Z = 0, the floor at Y = 0.
Config.Runway = {
	Length = 5000,
	Width = 60,
	StartLine = Vector3.new(0, 0, 0),
	Forward = Vector3.new(0, 0, -1),
	PepperPosition = Vector3.new(-9, 0, 8),
	ReturnPosition = Vector3.new(0, 0, 7), -- the spot on the floor where the nose drops you
	SpawnPosition = Vector3.new(0, 0.5, 30),
	MarkerSpacing = 50,
}

-- The places along the runway. From is where each one starts, in studs.
-- Bonus is what one smashed thing there pays, on top of the coins for distance.
-- Spacing is how far apart the things are, and Spread how far they stray from the middle.
Config.Places = {
	{ Name = "Bathroom", From = 0, Bonus = 5, Spacing = 16, Spread = 6, Smash = { "Rolls", "Duck" } },
	{ Name = "Kitchen", From = 130, Bonus = 10, Spacing = 20, Spread = 12, Smash = { "Plates", "Milk" } },
	{ Name = "School", From = 400, Bonus = 25, Spacing = 26, Spread = 20, Smash = { "Pins", "Desk" } },
	{ Name = "City", From = 1000, Bonus = 60, Spacing = 36, Spread = 22, Smash = { "Window", "Cones", "Trash" } },
	{ Name = "Moon", From = 2200, Bonus = 150, Spacing = 65, Spread = 22, Smash = { "Alien", "Cheese", "Crystals" } },
}

-- Things you can smash: the word that pops up and the sound they make.
-- Whole = true means it flies off in one piece instead of falling apart.
Config.Smash = {
	BodySize = 4, -- how close counts as a hit, added to the size of the thing
	BackAfterSeconds = 6, -- smashed things come back after this long
	CowBonus = 5, -- a cow pays this many times as much. There is one per place
	Kinds = {
		Rolls = { Word = "UNROLLED!", Sound = "Pop" },
		Duck = { Word = "QUACK!", Sound = "Squeak", Whole = true },
		Plates = { Word = "OOPS!", Sound = "Glass" },
		Milk = { Word = "SPILLED!", Sound = "Clatter" },
		Pins = { Word = "STRIKE!", Sound = "Pins" },
		Desk = { Word = "NO HOMEWORK!", Sound = "Clatter" },
		Window = { Word = "SMASH!", Sound = "Glass" },
		Cones = { Word = "CONED!", Sound = "Clatter" },
		Trash = { Word = "STINKY!", Sound = "Clatter" },
		Alien = { Word = "SORRY, ALIEN!", Sound = "Squeak", Whole = true },
		Cheese = { Word = "CHEESY!", Sound = "Pop" },
		Crystals = { Word = "SHINY!", Sound = "Glass" },
		Cow = { Word = "HOLY COW!", Sound = "Moo", Whole = true },
		Ring = { Word = "RING!", Sound = "Ding" },
	},
}

-- Coin rings in the air. Each hangs on the path of a sneeze that flies Range studs,
-- Along of the way there (0.5 = the highest point), and X studs to the side.
Config.Rings = {
	BonusPerStud = 0.1, -- a ring on a 500 stud path pays 50
	Spots = {
		{ Range = 105, Along = 0.5, X = 0 },
		{ Range = 170, Along = 0.7, X = -8 },
		{ Range = 240, Along = 0.5, X = 10 },
		{ Range = 340, Along = 0.7, X = -10 },
		{ Range = 480, Along = 0.5, X = 0 },
		{ Range = 700, Along = 0.7, X = 14 },
		{ Range = 1000, Along = 0.5, X = -12 },
		{ Range = 1450, Along = 0.7, X = 10 },
		{ Range = 2100, Along = 0.5, X = -10 },
		{ Range = 3000, Along = 0.7, X = 0 },
		{ Range = 4400, Along = 0.6, X = 10 },
	},
}

-- Land on one and you go again.
Config.Trampolines = {
	Radius = 9,
	UpSpeed = 75, -- how hard it throws you up (75 reaches about 14 studs)
	MinForward = 60, -- slowest you leave it
	MaxForward = 220, -- fastest you leave it
	MaxBounces = 3, -- per sneeze
	Spots = {
		{ Distance = 105, X = 15 }, { Distance = 230, X = -14 }, { Distance = 330, X = 12 },
		{ Distance = 520, X = -16 }, { Distance = 700, X = 15 }, { Distance = 880, X = 0 },
		{ Distance = 1150, X = -15 }, { Distance = 1450, X = 14 }, { Distance = 1800, X = -10 },
		{ Distance = 2100, X = 16 }, { Distance = 2500, X = -14 }, { Distance = 3000, X = 12 },
		{ Distance = 3500, X = -12 }, { Distance = 4000, X = 14 },
	},
}

-- One stud flown earns one coin. Each level costs PriceGrowth times the one before.
-- PerLevel means something different for each upgrade: see its comment.
Config.Upgrades = {
	{
		Id = "Lungs",
		Name = "Bigger lungs",
		MaxLevel = 25,
		BasePrice = 75,
		PriceGrowth = 1.45,
		PerLevel = 1.165, -- each level flies 1.165 times as far
	},
	{
		Id = "Sniff",
		Name = "Stronger sniff",
		MaxLevel = 10,
		BasePrice = 100,
		PriceGrowth = 2.5,
		PerLevel = 1, -- each level needs this many fewer taps
	},
	{
		Id = "Bonus",
		Name = "Coin bonus",
		MaxLevel = 20,
		BasePrice = 125,
		PriceGrowth = 1.5,
		PerLevel = 0.1, -- each level adds 10% more coins
	},
}

-- Things sold for Robux. The prices are set on Roblox's website, not here.
-- With an Id of 0, the shop says the item isn't for sale.
Config.Specials = {
	DoubleCoins = { Id = 2136120378, Multiplier = 2 }, -- a pass: bought once, kept forever
	MegaSneeze = { Id = 3757068106 }, -- a product: can be bought again and again
}

-- How often the specials are suggested. Lower numbers = pushier.
Config.Offers = {
	EverySeconds = 60, -- at most one card this often, and only right after a landing
	FirstAfterSeconds = 30, -- new arrivals get to sneeze in peace this long
	RevengeAfterSeconds = 25, -- being sneezed on can bring a card this soon after the last one
	ShowSeconds = 8, -- a card leaves by itself after this
	WiggleSeconds = 12, -- how often the buttons under SHOP wiggle
	PreviewInStudio = true, -- in Studio, show offers even if you own them or play alone
}

-- Launches everyone in the server who is outside the safe area.
Config.MegaSneeze = {
	CooldownSeconds = 120, -- shared by the whole server
	WaveSeconds = 15, -- players in mid-flight are launched when they get back, within this time
	Speed = 260,
	Lift = 1.5, -- above 1 throws people more upward than sideways
}

-- The all-time board beside the runway.
Config.Leaderboard = {
	Rows = 10, -- how many players it shows
	RefreshSeconds = 60, -- how often records are sent and the list is fetched
}

-- Start and Stop pick out part of a longer clip, in seconds.
Config.Sounds = {
	Sneeze = { Id = 9119304618, Volume = 2.5, Speed = 1, Start = 0.05, Stop = 1 },
	Sniff = { Id = 9119305469, Volume = 0.6, Speed = 1.5, Start = 0, Stop = 0.5 },
	GiantSniff = { Id = 9119305469, Volume = 1.6, Speed = 0.55, Start = 0, Stop = 1 },
	Whoosh = { Id = 80984744279155, Volume = 0.5, Speed = 1 },
	Thud = { Id = 9113480917, Volume = 0.9, Speed = 1 },
	Pop = { Id = 106984966606682, Volume = 1, Speed = 0.8 },
	Boing = { Id = 111237552536869, Volume = 1.5, Speed = 1 },
	Ding = { Id = 93529351909119, Volume = 0.7, Speed = 1 },
	Pins = { Id = 9113559265, Volume = 1.6, Speed = 1.1, Start = 0, Stop = 2 },
	Glass = { Id = 9119913393, Volume = 1, Speed = 1.1, Start = 0, Stop = 2 },
	Clatter = { Id = 9126260819, Volume = 1, Speed = 1.1, Start = 0, Stop = 2 },
	Squeak = { Id = 9125994570, Volume = 1.2, Speed = 1 },
	Moo = { Id = 9113626093, Volume = 1.6, Speed = 1.2, Start = 0, Stop = 2.4 },
}

return Config
