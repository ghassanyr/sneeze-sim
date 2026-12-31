-- Pure maths, with no Roblox objects, so it can be tested on its own.

local Formulas = {}

-- True only for ordinary numbers. Rejects text, nothing, infinity and "not a number".
function Formulas.IsRealNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Launch speed needed so a 45 degree sneeze lands at the intended distance.
function Formulas.LaunchSpeed(meter: number, fullDistance: number, exponent: number, gravity: number): number
	local filled = math.clamp(meter, 0, 1)
	return math.sqrt(fullDistance * filled ^ exponent * gravity)
end

-- Direction as x, y, z. A yaw of 0 points along negative Z, the same as Roblox cameras.
function Formulas.LaunchDirection(angleDegrees: number, yaw: number): (number, number, number)
	local angle = math.rad(angleDegrees)
	local flat = math.cos(angle)
	return -math.sin(yaw) * flat, math.sin(angle), -math.cos(yaw) * flat
end

-- Where the swinging arrow points after being held for some seconds.
function Formulas.ArrowAngle(heldSeconds: number, minAngle: number, maxAngle: number, swingSeconds: number): number
	local progress = 0.5 - 0.5 * math.cos(2 * math.pi * heldSeconds / swingSeconds)
	return minAngle + (maxAngle - minAngle) * progress
end

-- Whole studs gained. Starting past the start line earns no head start.
function Formulas.ScoredDistance(launchForward: number, landForward: number): number
	return math.max(0, math.floor(landForward - math.max(0, launchForward)))
end

-- Share of sideways speed kept after sliding on the ground for some seconds.
function Formulas.SlideKept(elapsed: number, drag: number): number
	return math.exp(-drag * elapsed)
end

-- Tap allowance: refills steadily over time and never exceeds the burst size.
function Formulas.RefillTaps(tokens: number, elapsed: number, perSecond: number, burst: number): number
	return math.min(burst, tokens + math.max(0, elapsed) * perSecond)
end

-- How fast a sneeze shoves someone. Closeness is 1 right next to you and 0 at the edge.
function Formulas.ShoveSpeed(minSpeed: number, maxSpeed: number, power: number, closeness: number): number
	local strength = math.clamp(power, 0, 1) * (0.5 + 0.5 * math.clamp(closeness, 0, 1))
	return minSpeed + (maxSpeed - minSpeed) * strength
end

-- Price of the next level, rounded to the nearest 5 coins.
function Formulas.UpgradePrice(basePrice: number, growth: number, level: number): number
	return math.floor(basePrice * growth ^ level / 5 + 0.5) * 5
end

-- Studs flown by a perfect full-meter sneeze at this lung level.
function Formulas.FullDistance(base: number, growth: number, level: number): number
	return base * growth ^ level
end

-- Taps needed to fill the meter at this sniff level. Never less than one.
function Formulas.TapsToFill(base: number, fewerPerLevel: number, level: number): number
	return math.max(1, base - fewerPerLevel * level)
end

-- Whole coins for a distance. The tiny extra stops 110 from turning into 109.99999.
function Formulas.CoinsEarned(distance: number, bonusPerLevel: number, level: number): number
	return math.floor(distance * (1 + bonusPerLevel * level) + 0.000001)
end

-- True if a straight step from a to b passes within some distance of a spot.
-- Checking the whole step matters: a fast sneeze moves 16 studs between two looks.
function Formulas.PassesNear(
	ax: number, ay: number, az: number,
	bx: number, by: number, bz: number,
	x: number, y: number, z: number,
	reach: number
): boolean
	local dx, dy, dz = bx - ax, by - ay, bz - az
	local length = dx * dx + dy * dy + dz * dz
	local along = 0
	if length > 0 then
		along = math.clamp(((x - ax) * dx + (y - ay) * dy + (z - az) * dz) / length, 0, 1)
	end
	local ex, ey, ez = ax + dx * along - x, ay + dy * along - y, az + dz * along - z
	return ex * ex + ey * ey + ez * ez <= reach * reach
end

-- Number of the place at this distance. Places are listed from near to far.
function Formulas.PlaceAt(places: { any }, distance: number): number
	local found = 1
	for index, place in places do
		if distance >= place.From then
			found = index
		end
	end
	return found
end

-- Joins the saved all-time list with the players here right now, so a new record shows at once.
-- Keeps each player's best, sorts from far to near and returns the top few.
function Formulas.TopList(saved: { any }, here: { any }, rows: number): { any }
	local best: { [number]: any } = {}
	for _, list in { saved, here } do
		for _, entry in list do
			local known = best[entry.Id]
			if entry.Best > 0 and (not known or entry.Best > known.Best) then
				best[entry.Id] = entry
			end
		end
	end
	local top = {}
	for _, entry in best do
		table.insert(top, entry)
	end
	table.sort(top, function(a, b)
		if a.Best ~= b.Best then
			return a.Best > b.Best
		end
		return a.Id < b.Id
	end)
	for index = #top, rows + 1, -1 do
		top[index] = nil
	end
	return top
end

return Formulas
