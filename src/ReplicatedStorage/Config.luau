-- Every balance number lives here. Change a number, press Play, feel the difference.
-- "Studs" are Roblox's unit of length. A character is about 5 studs tall.

local Config = {}

Config.Sniff = {
	MeterPerTap = 0.04, -- 0.04 = 25 taps to fill the meter
	MaxTapsPerSecond = 12, -- the server ignores taps faster than this
	TapBurst = 3, -- small allowance for taps that arrive bunched together
	Range = 16, -- how close to the pepper you must stand, in studs
}

Config.Sneeze = {
	FullMeterDistance = 100, -- studs flown by a perfect full-meter sneeze
	MeterExponent = 1.3, -- above 1 rewards waiting for a fuller meter
	MinMeter = 0.2, -- smallest meter that can sneeze (0.2 = 20%)
	MinAngle = 10, -- lowest point of the arrow's swing, in degrees
	MaxAngle = 80, -- highest point of the arrow's swing (45 flies farthest)
	ArrowSwingSeconds = 1.4, -- time for one full swing up and back down
}

Config.Flight = {
	GroundDrag = 4, -- how quickly sliding stops after landing (higher = shorter slides)
	RestSpeed = 3, -- slower than this counts as stopped
	RestSeconds = 0.35, -- must stay that slow for this long
	MaxSlideSeconds = 3, -- longest bounce and slide after first touching down
	MaxSeconds = 15, -- safety limit for a whole flight
	ShowResultSeconds = 1.5, -- pause on the result before going back
}

-- The runway points along negative Z. The start line is at Z = 0, the floor at Y = 0.
Config.Runway = {
	Length = 5000,
	Width = 60,
	StartLine = Vector3.new(0, 0, 0),
	Forward = Vector3.new(0, 0, -1),
	PepperPosition = Vector3.new(-9, 0, 8),
	ReturnPosition = Vector3.new(0, 3.5, 7),
	SpawnPosition = Vector3.new(0, 0.5, 30),
	MarkerSpacing = 50,
}

return Config
