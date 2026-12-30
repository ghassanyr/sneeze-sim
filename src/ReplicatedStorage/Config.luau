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
-- An Id of 0 means "not created yet", and the shop then says it isn't for sale.
Config.Specials = {
	DoubleCoins = { Id = 0, Multiplier = 2 }, -- a pass: bought once, kept forever
	MegaSneeze = { Id = 0 }, -- a product: can be bought again and again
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
}

return Config
