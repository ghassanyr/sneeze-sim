--!strict
-- The two things sold for Robux: the 2x Coins pass and the Mega Sneeze.
-- PlayerData starts this script and lends it the players' save files.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript)
local Sneeze = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Sneeze") :: ModuleScript) :: any

local PASS_ID = Config.Specials.DoubleCoins.Id
local MEGA_ID = Config.Specials.MegaSneeze.Id
local RECEIPTS_KEPT = 100

local Purchases = {}

local profileOf: (Player) -> any
local show: (Player) -> ()

local buyRemote = Instance.new("RemoteEvent")
buyRemote.Name = "BuySpecial"
buyRemote.Parent = ReplicatedStorage

-- Tells every device about a Mega Sneeze. Its attributes tell the shop when the next one is allowed.
local megaRemote = Instance.new("RemoteEvent")
megaRemote.Name = "MegaSneeze"
megaRemote:SetAttribute("ReadyAt", 0)
megaRemote:SetAttribute("Waiting", 0)
megaRemote.Parent = ReplicatedStorage

---------------------------------------------------------------- 2x Coins

local ownsPass: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Asks Roblox every time, because ownership can change (Roblox remembers the answer, so it's quick).
-- If Roblox can't answer, the last answer counts, so a buyer doesn't lose out.
function Purchases.CoinMultiplier(player: Player): number
	if PASS_ID == 0 then
		return 1
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, PASS_ID)
	end)
	if ok then
		ownsPass[player] = owns
		player:SetAttribute("OwnsDoubleCoins", owns)
	end
	return if ownsPass[player] then Config.Specials.DoubleCoins.Multiplier else 1
end

---------------------------------------------------------------- Mega Sneeze

local readyAt = 0
local queue: { Player } = {} -- players with a paid Mega Sneeze, first come first served

local function joinQueue(player: Player)
	if not table.find(queue, player) then
		table.insert(queue, player)
		megaRemote:SetAttribute("Waiting", #queue)
	end
end

local function leaveQueue(player: Player)
	local index = table.find(queue, player)
	if index then
		table.remove(queue, index)
		megaRemote:SetAttribute("Waiting", #queue)
	end
end

local function othersThan(player: Player): { Player }
	local others = Players:GetPlayers()
	local index = table.find(others, player)
	if index then
		table.remove(others, index)
	end
	return others
end

-- Everyone who was outside the safe area gets launched once. Players in mid-flight keep their
-- distance: they are launched when they get back.
local function blast(from: Vector3, victims: { Player })
	local started = os.clock()
	while #victims > 0 and os.clock() - started < Config.MegaSneeze.WaveSeconds do
		for index = #victims, 1, -1 do
			if victims[index].Parent ~= Players or Sneeze.Blast(victims[index], from) then
				table.remove(victims, index)
			end
		end
		task.wait(0.1)
	end
end

-- Fires a paid Mega Sneeze, but only if it will launch somebody right away.
local function tryFire(player: Player): boolean
	local profile = profileOf(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not profile or not root then
		return false
	end
	local victims, canStart = {}, false
	for _, other in othersThan(player) do
		if Sneeze.IsOutsideSafeArea(other) then
			table.insert(victims, other)
			canStart = canStart or Sneeze.CanBlast(other)
		end
	end
	if not canStart then
		return false
	end

	profile.Data.MegaCredits -= 1
	show(player)
	profile:Save()
	readyAt = os.clock() + Config.MegaSneeze.CooldownSeconds
	megaRemote:SetAttribute("ReadyAt", Workspace:GetServerTimeNow() + Config.MegaSneeze.CooldownSeconds)
	megaRemote:FireAllClients(player)
	task.spawn(blast, root.Position, victims)
	return true
end

local function runQueue()
	while true do
		task.wait(0.25)
		if os.clock() < readyAt then
			continue
		end
		for _, player in table.clone(queue) do
			local profile = profileOf(player)
			if player.Parent ~= Players or (profile and profile.Data.MegaCredits <= 0) then
				leaveQueue(player)
			elseif tryFire(player) then
				leaveQueue(player)
				if profile.Data.MegaCredits > 0 then
					joinQueue(player) -- back of the line
				end
				break
			end
		end
	end
end

-- Roblox calls this for every paid Mega Sneeze, and again later if we don't confirm it.
-- The credit and the receipt number are saved together. Only then do we say "granted".
function Purchases.OnReceipt(receipt: any): Enum.ProductPurchaseDecision
	local notYet = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or receipt.ProductId ~= MEGA_ID then
		return notYet
	end
	while player.Parent == Players and player:GetAttribute("SaveStatus") ~= "Ready" do
		if player:GetAttribute("SaveStatus") == "NotSaving" then
			return notYet
		end
		task.wait(0.25)
	end
	local profile = profileOf(player)
	if not profile then
		return notYet
	end

	local data = profile.Data
	if not table.find(data.Receipts, receipt.PurchaseId) then
		table.insert(data.Receipts, receipt.PurchaseId)
		while #data.Receipts > RECEIPTS_KEPT do
			table.remove(data.Receipts, 1)
		end
		data.MegaCredits += 1
		show(player)
	end

	local nextSave = 0
	while profile:IsActive() do
		local saved = profile.LastSavedData.Receipts
		if saved and table.find(saved, receipt.PurchaseId) then
			joinQueue(player)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		if os.clock() >= nextSave then
			nextSave = os.clock() + 10
			profile:Save()
		end
		task.wait(0.1)
	end
	return notYet -- they left first. Roblox asks again next time, and the receipt number stops a double.
end

---------------------------------------------------------------- the shop's buy buttons

local lastAsked: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

-- The device only asks. The server decides whether the purchase window may open.
local function onBuy(player: Player, what: unknown)
	local now = os.clock()
	if now - (lastAsked[player] or 0) < 1 then
		return
	end
	lastAsked[player] = now
	if what == "DoubleCoins" and PASS_ID ~= 0 then
		if Purchases.CoinMultiplier(player) == 1 then
			MarketplaceService:PromptGamePassPurchase(player, PASS_ID)
		end
	elseif what == "MegaSneeze" and MEGA_ID ~= 0 then
		local free = now >= readyAt and #queue == 0
		if free and player:GetAttribute("SaveStatus") == "Ready" and #othersThan(player) > 0 then
			MarketplaceService:PromptProductPurchase(player, MEGA_ID)
		end
	end
end

-- PlayerData calls this once a player's save has loaded.
function Purchases.OnLoaded(player: Player)
	local profile = profileOf(player)
	if profile and profile.Data.MegaCredits > 0 then
		joinQueue(player) -- paid for on an earlier visit
	end
	Purchases.CoinMultiplier(player)
end

function Purchases.Start(getProfile: (Player) -> any, showPlayer: (Player) -> ())
	profileOf, show = getProfile, showPlayer
	MarketplaceService.ProcessReceipt = Purchases.OnReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
		if bought and passId == PASS_ID then
			Purchases.CoinMultiplier(player)
		end
	end)
	buyRemote.OnServerEvent:Connect(onBuy)
	Players.PlayerRemoving:Connect(leaveQueue)
	task.spawn(runQueue)
end

return Purchases
