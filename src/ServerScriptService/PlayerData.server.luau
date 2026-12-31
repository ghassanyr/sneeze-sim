--!strict
-- Coins, upgrades and saving. Only this server script can change them.
-- The saved copy is each player's profile, looked after by the ProfileStore module.
-- It is also shown as attributes on the player, which everyone can read. If a cheater edits
-- the attributes on their own device, the server never sees it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript)
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas") :: ModuleScript)
local ProfileStore = require(ServerScriptService:WaitForChild("ProfileStore") :: ModuleScript) :: any
local Purchases = require(ServerScriptService:WaitForChild("Purchases") :: ModuleScript)
local CrashBonus = require(ServerScriptService:WaitForChild("CrashBonus") :: ModuleScript)

local UPGRADES: { [string]: any } = {}
local NEW_PLAYER = {
	Coins = 0,
	BestDistance = 0,
	Levels = {} :: { [string]: number },
	MegaCredits = 0, -- Mega Sneezes paid for but not used yet
	Receipts = {} :: { string }, -- purchases already granted, so none is ever granted twice
}
for _, upgrade in Config.Upgrades do
	UPGRADES[upgrade.Id] = upgrade
	NEW_PLAYER.Levels[upgrade.Id] = 0
end

-- Playtests in Studio use their own save files, so testing can never damage real players' progress.
local store = ProfileStore.New(if RunService:IsStudio() then "PlayerData_Studio" else "PlayerData", NEW_PLAYER)

local profiles: { [Player]: any } = {}

local buyRemote = Instance.new("RemoteEvent")
buyRemote.Name = "BuyUpgrade"
buyRemote.Parent = ReplicatedStorage

local function profileOf(player: Player): any
	local profile = profiles[player]
	return if profile and profile:IsActive() then profile else nil
end

-- Returns the player's saved data, or nothing if it isn't safe to change right now.
local function dataOf(player: Player): any
	local profile = profileOf(player)
	return if profile then profile.Data else nil
end

-- The gameplay code reads levels from the character, so copy them there.
local function copyLevels(player: Player)
	local data = dataOf(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if data and root then
		for id in UPGRADES do
			root:SetAttribute(id .. "Level", data.Levels[id])
		end
	end
end

local function show(player: Player)
	local data = dataOf(player)
	if data then
		player:SetAttribute("Coins", data.Coins)
		player:SetAttribute("BestDistance", data.BestDistance)
		player:SetAttribute("MegaCredits", data.MegaCredits)
		for id in UPGRADES do
			player:SetAttribute(id .. "Level", data.Levels[id])
		end
		copyLevels(player)
	end
end

---------------------------------------------------------------- loading and saving

local function onJoin(player: Player)
	-- Until this says "Ready" or "NotSaving", the player can sneeze but earns and spends nothing.
	-- That way a failed load can never be mistaken for a new player and saved over.
	player:SetAttribute("SaveStatus", "Loading")
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		copyLevels(player)
	end)
	task.delay(8, function()
		if player:GetAttribute("SaveStatus") == "Loading" then
			player:SetAttribute("SaveStatus", "Slow")
		end
	end)

	-- This keeps trying until it works or the player leaves.
	local profile = store:StartSessionAsync("User_" .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		player:Kick("Your progress could not be loaded, so nothing was changed. Please rejoin.")
		return
	end

	profile:AddUserId(player.UserId) -- lets Roblox find this data if the player asks to delete it
	profile:Reconcile() -- fills in anything added to the game since their last visit
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick("Your progress was saved and closed on this server. Please rejoin.")
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	profiles[player] = profile
	show(player)
	player:SetAttribute("SaveStatus", if ProfileStore.DataStoreState == "Access" then "Ready" else "NotSaving")
	Purchases.OnLoaded(player)
end

---------------------------------------------------------------- earning

local lastPaid: { [Player]: number } = {}

-- Things smashed on the way count like extra studs, so the coin bonus and 2x Coins apply to them too.
local function pay(player: Player, distance: number, smashed: number)
	local multiplier = Purchases.CoinMultiplier(player) -- may take a moment, so read the data after it
	local data = dataOf(player)
	if data then
		data.Coins += Formulas.CoinsEarned(distance + smashed, UPGRADES.Bonus.PerLevel, data.Levels.Bonus) * multiplier
		show(player)
	end
end

-- Pays once per landing. The moment of landing is used as that sneeze's ID.
RunService.PostSimulation:Connect(function()
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then
			continue
		end
		CrashBonus.Track(player, root)
		if root:GetAttribute("SneezePhase") ~= "Landed" then
			continue
		end
		local landedAt = root:GetAttribute("SneezePhaseStartedAt") :: number
		local data = dataOf(player)
		if not data or lastPaid[player] == landedAt then
			continue
		end
		lastPaid[player] = landedAt

		local distance = (root:GetAttribute("SneezeLastDistance") :: number?) or 0
		data.BestDistance = math.max(data.BestDistance, distance)
		show(player)
		task.spawn(pay, player, distance, CrashBonus.Collected(player))
	end
end)

---------------------------------------------------------------- spending

buyRemote.OnServerEvent:Connect(function(player: Player, id: unknown)
	-- The device only names an upgrade. The server looks up the price and checks everything.
	local upgrade = if type(id) == "string" then UPGRADES[id] else nil
	local data = dataOf(player)
	if not upgrade or not data then
		return
	end
	local level = data.Levels[upgrade.Id]
	local price = Formulas.UpgradePrice(upgrade.BasePrice, upgrade.PriceGrowth, level)
	if level >= upgrade.MaxLevel or data.Coins < price then
		return
	end
	data.Coins -= price
	data.Levels[upgrade.Id] = level + 1
	show(player)
end)

Purchases.Start(profileOf, show)

Players.PlayerRemoving:Connect(function(player)
	lastPaid[player] = nil
	CrashBonus.Forget(player)
	local profile = profiles[player]
	if profile then
		profile:EndSession() -- saves one last time
	end
end)
Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end
