--!strict
-- The one starting point for all gameplay. Its Client and Server child scripts both run it,
-- so your screen reacts instantly while the server keeps the final say.
-- Game mechanics do NOT go here: they go in the group modules listed in GROUPS.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CONTEXT_NAME = "GameplayContext"

-- Every group module, in the order they run each step.
local GROUPS: { any } = {
	require(script.Sneeze),
}

local module = {}

-- Input: one shared set of actions per player. Runs on the server, outside the simulation.
local function ensureInputContext(player: Player)
	local context = player:FindFirstChild(CONTEXT_NAME)
	local isNew = context == nil
	if context == nil then
		context = Instance.new("InputContext")
		context.Name = CONTEXT_NAME
	end
	assert(context ~= nil)
	for _, group in GROUPS do
		for _, spec in group.Actions or {} do
			if context:FindFirstChild(spec.Name) == nil then
				local action = Instance.new("InputAction")
				action.Name = spec.Name
				action.Type = spec.Type
				for _, key in spec.Keys do
					local binding = Instance.new("InputBinding")
					binding.KeyCode = key
					binding.Parent = action
				end
				action.Parent = context
			end
		end
	end
	if isNew then
		context.Parent = player
	end
end

local function checkActionNames()
	local seen = {}
	for _, group in GROUPS do
		for _, spec in group.Actions or {} do
			assert(not seen[spec.Name], "Two groups declare the action " .. spec.Name .. ": names must be unique")
			assert(spec.Name ~= "JumpAction", "JumpAction is a built-in action name: pick another")
			seen[spec.Name] = true
		end
	end
end

-- Runs on the player's device and the server, and again whenever a prediction is corrected.
function module.Simulate(deltaTime: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character == nil then
			continue
		end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local context = player:FindFirstChild(CONTEXT_NAME)
		if root == nil or humanoid == nil or context == nil then
			continue
		end
		if RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None then
			continue
		end
		for _, group in GROUPS do
			if group.SimulatePlayer then
				group.SimulatePlayer(player, humanoid, root, context, deltaTime)
			end
		end
	end
	for _, group in GROUPS do
		if group.Simulate then
			group.Simulate(deltaTime)
		end
	end
end

function module.Start()
	checkActionNames()
	for _, group in GROUPS do
		if group.Start then
			group.Start()
		end
	end
	if RunService:IsServer() then
		Players.PlayerAdded:Connect(ensureInputContext)
		for _, player in Players:GetPlayers() do
			ensureInputContext(player)
		end
	end
	RunService:BindToSimulation(module.Simulate)
end

return module
