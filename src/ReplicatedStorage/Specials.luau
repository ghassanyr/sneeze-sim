-- What the Robux specials cost and whether this player can buy one right now.
-- Only used on the player's device. The server checks everything again before selling.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local buyRemote = ReplicatedStorage:WaitForChild("BuySpecial")
local megaRemote = ReplicatedStorage:WaitForChild("MegaSneeze")

local player = Players.LocalPlayer
local ROBUX = utf8.char(0xE002) -- Roblox's own Robux symbol

local Specials = {}

-- In Studio you may own the pass or be alone, and then you would never see an offer.
Specials.Preview = Config.Offers.PreviewInStudio and RunService:IsStudio()

local prices: { [string]: number } = {}

-- Asks Roblox for the real price, so the game can never show a wrong one.
local function findPrice(id: string, kind: Enum.InfoType)
	local assetId = Config.Specials[id].Id
	while assetId ~= 0 do
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(assetId, kind)
		end)
		if ok then
			prices[id] = if info.IsForSale then info.PriceInRobux else nil
			return
		end
		task.wait(10)
	end
end
task.spawn(findPrice, "DoubleCoins", Enum.InfoType.GamePass)
task.spawn(findPrice, "MegaSneeze", Enum.InfoType.Product)

local function priceTag(id: string): string
	return `{ROBUX} {Interface.Commas(prices[id])}`
end

-- What the buy button says, and whether pressing it can work.
function Specials.State(id: string): (string, boolean)
	if id == "DoubleCoins" then
		if player:GetAttribute("OwnsDoubleCoins") then
			return "OWNED", false
		elseif not prices[id] then
			return "Not for sale yet", false
		end
		return priceTag(id), true
	end

	local wait = math.ceil(megaRemote:GetAttribute("ReadyAt") - Workspace:GetServerTimeNow())
	if (player:GetAttribute("MegaCredits") or 0) > 0 then
		return if wait > 0 then `Yours in {wait}s` else "Yours is next!", false
	elseif not prices[id] then
		return "Not for sale yet", false
	elseif wait > 0 then
		return `Wait {wait}s`, false
	elseif megaRemote:GetAttribute("Waiting") > 0 then
		return "Someone is next", false
	elseif #Players:GetPlayers() < 2 then
		return "Nobody to launch", false
	end
	return priceTag(id), true
end

-- Whether to suggest it. An offer that can't be bought right now is never shown to real players.
function Specials.CanOffer(id: string): boolean
	local _, canBuy = Specials.State(id)
	return canBuy or (Specials.Preview and prices[id] ~= nil)
end

-- The words for an offer's button.
function Specials.OfferTag(id: string): string
	local text, canBuy = Specials.State(id)
	return if not canBuy and Specials.Preview and prices[id] then priceTag(id) else text
end

function Specials.Buy(id: string)
	buyRemote:FireServer(id)
end

return Specials
