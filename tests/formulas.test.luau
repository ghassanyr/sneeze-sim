-- Checks the maths. Run with the Luau command line tool: luau tests/formulas.test.luau
local Formulas = require("../src/ReplicatedStorage/Formulas")

local passed = 0
local function near(name, actual, expected, tolerance)
	assert(math.abs(actual - expected) <= (tolerance or 1e-6), `{name}: expected {expected}, got {actual}`)
	passed += 1
end
local function yes(name, value)
	assert(value, name)
	passed += 1
end

-- Fly a sneeze by simple physics and see where it lands.
local g = 196.2
local function range(meter, angle, full)
	local v = Formulas.LaunchSpeed(meter, full, 1.3, g)
	local _, y, z = Formulas.LaunchDirection(angle, 0)
	return -z * v * (2 * y * v / g)
end

near("full meter, best angle", range(1, 45, 100), 100, 0.001)
near("full upgrades", range(1, 45, 5000), 5000, 0.01)
near("empty meter", range(0, 45, 100), 0)
near("overfull meter is capped", range(9, 45, 100), 100, 0.001)
yes("half meter flies less than half", range(0.5, 45, 100) < 50)
yes("45 beats 30 and 60", range(1, 45, 100) > range(1, 30, 100) and range(1, 45, 100) > range(1, 60, 100))

local x, y, z = Formulas.LaunchDirection(37, 1.2)
near("direction has length 1", x * x + y * y + z * z, 1)

-- Flight plus the slide afterwards: the best angle must stay near the green 45 degree aim.
local function totalDistance(angle, full)
	local v = Formulas.LaunchSpeed(1, full, 1.3, g)
	local slide, speed = 0, v * math.cos(math.rad(angle))
	for _ = 1, 180 do
		slide += speed / 60
		speed *= Formulas.SlideKept(1 / 60, 4)
	end
	return range(1, angle, full) + slide
end
for _, full in { 100, 1000, 5000 } do
	local best = 10
	for angle = 10, 80 do
		if totalDistance(angle, full) > totalDistance(best, full) then
			best = angle
		end
	end
	yes(`best angle for {full} studs is near 45 (got {best})`, best >= 38 and best <= 47)
	yes(`slide stays small for {full} studs`, totalDistance(45, full) < full * 1.3)
end

near("arrow starts low", Formulas.ArrowAngle(0, 10, 80, 1.4), 10)
near("arrow reaches the top", Formulas.ArrowAngle(0.7, 10, 80, 1.4), 80)
near("arrow comes back down", Formulas.ArrowAngle(1.4, 10, 80, 1.4), 10)

near("normal distance", Formulas.ScoredDistance(-7, 95.9), 95)
near("backwards scores 0", Formulas.ScoredDistance(-7, -40), 0)
near("no head start", Formulas.ScoredDistance(500, 560), 60)

near("tap allowance is capped", Formulas.RefillTaps(0, 100, 12, 3), 3)
near("clock going backwards", Formulas.RefillTaps(1, -5, 12, 3), 1)

-- An auto-clicker at 100 taps per second for 10 seconds gets about 12 per second.
local tokens, counted = 3, 0
for _ = 1, 1000 do
	tokens = Formulas.RefillTaps(tokens, 0.01, 12, 3)
	if tokens >= 1 then
		tokens -= 1
		counted += 1
	end
end
yes(`auto-clicker limited (counted {counted})`, counted >= 118 and counted <= 124)

for name, bad in { text = "45", infinity = math.huge, minusInfinity = -math.huge, notANumber = 0 / 0, tbl = {} } do
	yes(`rejects {name}`, not Formulas.IsRealNumber(bad))
end
yes("rejects nil", not Formulas.IsRealNumber(nil))
yes("accepts 45", Formulas.IsRealNumber(45))

-- Coins and upgrades. These numbers are copied from Config, which only loads inside Roblox.
-- If you change an upgrade there, change it here too.
local lungs = { Id = "Lungs", MaxLevel = 25, BasePrice = 75, PriceGrowth = 1.45, PerLevel = 1.165 }
local sniff = { Id = "Sniff", MaxLevel = 10, BasePrice = 100, PriceGrowth = 2.5, PerLevel = 1 }
local bonus = { Id = "Bonus", MaxLevel = 20, BasePrice = 125, PriceGrowth = 1.5, PerLevel = 0.1 }
local full, runwayLength = 100, 5000
for _, upgrade in { lungs, sniff, bonus } do
	local previous = 0
	for level = 0, upgrade.MaxLevel - 1 do
		local price = Formulas.UpgradePrice(upgrade.BasePrice, upgrade.PriceGrowth, level)
		assert(price > previous and price % 5 == 0, `{upgrade.Id} level {level} costs {price}`)
		previous = price
	end
	yes(`{upgrade.Id} prices always rise`, previous > 0)
end
near("no lung upgrades", Formulas.FullDistance(full, lungs.PerLevel, 0), full)
yes("max lungs stay on the runway", Formulas.FullDistance(full, lungs.PerLevel, lungs.MaxLevel) < runwayLength - 200)
yes("max lungs nearly clear it", Formulas.FullDistance(full, lungs.PerLevel, lungs.MaxLevel) > runwayLength * 0.85)
near("first sniff", Formulas.TapsToFill(15, 1, 0), 15)
near("max sniff", Formulas.TapsToFill(15, 1, sniff.MaxLevel), 5)
near("never below one tap", Formulas.TapsToFill(15, 1, 99), 1)
near("zero distance pays nothing", Formulas.CoinsEarned(0, 0.1, 20), 0)
near("no bonus", Formulas.CoinsEarned(115, 0.1, 0), 115)
near("10% bonus", Formulas.CoinsEarned(100, 0.1, 1), 110)
near("max bonus", Formulas.CoinsEarned(100, 0.1, 20), 300)
yes("one good sneeze buys the first lungs", Formulas.CoinsEarned(80, 0.1, 0) >= Formulas.UpgradePrice(lungs.BasePrice, lungs.PriceGrowth, 0))

-- Shoving: numbers copied from Config.Knockback.
near("weakest shove", Formulas.ShoveSpeed(45, 100, 0, 0), 45)
near("strongest shove", Formulas.ShoveSpeed(45, 100, 1, 1), 100)
yes("more power shoves harder", Formulas.ShoveSpeed(45, 100, 1, 0.5) > Formulas.ShoveSpeed(45, 100, 0.2, 0.5))
yes("closer shoves harder", Formulas.ShoveSpeed(45, 100, 1, 0.9) > Formulas.ShoveSpeed(45, 100, 1, 0.1))

-- The leaderboard list.
local function listed(saved, here, rows)
	local text = {}
	for _, entry in Formulas.TopList(saved, here, rows) do
		table.insert(text, `{entry.Id}:{entry.Best}`)
	end
	return table.concat(text, " ")
end
yes("empty list", listed({}, {}, 10) == "")
yes("sorted far to near", listed({ { Id = 1, Best = 50 }, { Id = 2, Best = 90 } }, { { Id = 3, Best = 70 } }, 10) == "2:90 3:70 1:50")
yes("a new record beats the saved one", listed({ { Id = 1, Best = 50 } }, { { Id = 1, Best = 80 } }, 10) == "1:80")
yes("an old local number never hides a saved record", listed({ { Id = 1, Best = 80 } }, { { Id = 1, Best = 50 } }, 10) == "1:80")
yes("players without a score are left out", listed({}, { { Id = 1, Best = 0 } }, 10) == "")
yes("only the top rows", listed({ { Id = 1, Best = 1 }, { Id = 2, Best = 2 }, { Id = 3, Best = 3 } }, {}, 2) == "3:3 2:2")
yes("ties keep a steady order", listed({ { Id = 9, Best = 5 }, { Id = 4, Best = 5 } }, {}, 10) == "4:5 9:5")

-- Smashing things: a step from a to b, and a spot with some reach.
yes("a fast step can't skip past something", Formulas.PassesNear(0, 5, 0, 0, 5, -60, 3, 5, -30, 4))
yes("passing too far to the side misses", not Formulas.PassesNear(0, 5, 0, 0, 5, -60, 5, 5, -30, 4))
yes("something ahead isn't hit yet", not Formulas.PassesNear(0, 5, 0, 0, 5, -10, 0, 5, -20, 4))
yes("standing still inside it counts", Formulas.PassesNear(1, 1, 1, 1, 1, 1, 2, 1, 1, 4))

local places = { { From = 0 }, { From = 130 }, { From = 400 } }
near("before the start is the first place", Formulas.PlaceAt(places, -50), 1)
near("a place begins at its first stud", Formulas.PlaceAt(places, 130), 2)
near("far away is the last place", Formulas.PlaceAt(places, 9999), 3)

print(`All {passed} checks passed`)
