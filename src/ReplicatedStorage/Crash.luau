-- The list of things you can smash or fly through, and the test for hitting one.
-- The server uses it to add coins. Each device uses it to draw the mess.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas"))

local BIGGEST_STEP = 120 -- longer than this in one look is a respawn, not a flight

local Crash = {}

local items: { [Instance]: any } = {}

-- BuildMap writes these attributes on everything it puts in the folder.
local function add(model: Instance)
	items[model] = {
		Model = model,
		Kind = model:GetAttribute("Kind"),
		Bonus = model:GetAttribute("Bonus"),
		Middle = model:GetAttribute("Middle"),
		Reach = model:GetAttribute("Radius") + Config.Smash.BodySize,
	}
end

task.spawn(function()
	local folder = Workspace:WaitForChild("Map"):WaitForChild("Crash")
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(function(model)
		items[model] = nil
	end)
	for _, model in folder:GetChildren() do
		add(model)
	end
end)

-- Everything touched while moving from one spot to another.
function Crash.Touched(from: Vector3, to: Vector3): { any }
	local touched = {}
	if (to - from).Magnitude > BIGGEST_STEP then
		return touched
	end
	for _, item in items do
		local spot = item.Middle
		if Formulas.PassesNear(from.X, from.Y, from.Z, to.X, to.Y, to.Z, spot.X, spot.Y, spot.Z, item.Reach) then
			table.insert(touched, item)
		end
	end
	return touched
end

return Crash
