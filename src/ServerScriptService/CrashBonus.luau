--!strict
-- Adds up what a player smashes during one sneeze. PlayerData pays it out at the landing.
-- Only the server's own view of the flight counts, so a device can't claim things it never hit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Crash = require(ReplicatedStorage:WaitForChild("Crash") :: ModuleScript) :: any

type Trip = { startedAt: number, last: Vector3, hit: { [any]: boolean }, bonus: number }

local CrashBonus = {}

local trips: { [Player]: Trip } = {}

-- Called every step for every player.
function CrashBonus.Track(player: Player, root: BasePart)
	if root:GetAttribute("SneezePhase") ~= "Flying" then
		return
	end
	local startedAt = root:GetAttribute("SneezePhaseStartedAt") :: number
	local trip = trips[player]
	if not trip or trip.startedAt ~= startedAt then
		trip = { startedAt = startedAt, last = root.Position, hit = {}, bonus = 0 }
		trips[player] = trip
	end
	for _, item in Crash.Touched(trip.last, root.Position) do
		if not trip.hit[item] then
			trip.hit[item] = true -- each thing pays once per sneeze
			trip.bonus += item.Bonus
		end
	end
	trip.last = root.Position
end

-- What the latest sneeze smashed, in studs' worth of coins.
function CrashBonus.Collected(player: Player): number
	local trip = trips[player]
	return if trip then trip.bonus else 0
end

function CrashBonus.Forget(player: Player)
	trips[player] = nil
end

return CrashBonus
