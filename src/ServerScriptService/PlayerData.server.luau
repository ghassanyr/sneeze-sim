--!strict
-- Coins and upgrades. Only this server script can change them.
-- They are stored as attributes on the player, which everyone can read. If a cheater edits
-- the copy on their own device, the server never sees it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript)
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas") :: ModuleScript)

local UPGRADES: { [string]: any } = {}
for _, upgrade in Config.Upgrades do
	UPGRADES[upgrade.Id] = upgrade
end

local buyRemote = Instance.new("RemoteEvent")
buyRemote.Name = "BuyUpgrade"
buyRemote.Parent = ReplicatedStorage

local function get(player: Player, name: string): number
	return (player:GetAttribute(name) :: number?) or 0
end

-- The gameplay code reads levels from the character, so copy them there.
local function copyLevels(player: Player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		for id in UPGRADES do
			root:SetAttribute(id .. "Level", get(player, id .. "Level"))
		end
	end
end

local function setUp(player: Player)
	player:SetAttribute("Coins", 0)
	player:SetAttribute("BestDistance", 0)
	for id in UPGRADES do
		player:SetAttribute(id .. "Level", 0)
	end
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		copyLevels(player)
	end)
	copyLevels(player)
end

---------------------------------------------------------------- earning

local lastPaid: { [Player]: number } = {}

-- Pays once per landing. The moment of landing is used as that sneeze's ID.
RunService.PostSimulation:Connect(function()
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or root:GetAttribute("SneezePhase") ~= "Landed" then
			continue
		end
		local landedAt = root:GetAttribute("SneezePhaseStartedAt") :: number
		if lastPaid[player] == landedAt then
			continue
		end
		lastPaid[player] = landedAt

		local distance = (root:GetAttribute("SneezeLastDistance") :: number?) or 0
		local coins = Formulas.CoinsEarned(distance, UPGRADES.Bonus.PerLevel, get(player, "BonusLevel"))
		player:SetAttribute("Coins", get(player, "Coins") + coins)
		player:SetAttribute("BestDistance", math.max(get(player, "BestDistance"), distance))
	end
end)

---------------------------------------------------------------- spending

buyRemote.OnServerEvent:Connect(function(player: Player, id: unknown)
	-- The device only names an upgrade. The server looks up the price and checks everything.
	local upgrade = if type(id) == "string" then UPGRADES[id] else nil
	if not upgrade then
		return
	end
	local level = get(player, upgrade.Id .. "Level")
	local price = Formulas.UpgradePrice(upgrade.BasePrice, upgrade.PriceGrowth, level)
	local coins = get(player, "Coins")
	if level >= upgrade.MaxLevel or coins < price then
		return
	end
	player:SetAttribute("Coins", coins - price)
	player:SetAttribute(upgrade.Id .. "Level", level + 1)
	copyLevels(player)
end)

Players.PlayerAdded:Connect(setUp)
for _, player in Players:GetPlayers() do
	setUp(player)
end
Players.PlayerRemoving:Connect(function(player)
	lastPaid[player] = nil
end)
