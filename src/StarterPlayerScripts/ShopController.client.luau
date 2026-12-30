-- The coin counter and the shop, with one tab for upgrades and one for Robux specials.
-- It only asks the server to buy. The server decides whether you can.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas"))
local buyRemote = ReplicatedStorage:WaitForChild("BuyUpgrade")
local specialRemote = ReplicatedStorage:WaitForChild("BuySpecial")
local megaRemote = ReplicatedStorage:WaitForChild("MegaSneeze")

local player = Players.LocalPlayer

local GOLD = Color3.fromRGB(255, 205, 60)
local GREEN = Color3.fromRGB(46, 174, 96)
local GRAY = Color3.fromRGB(120, 124, 135)
local DARK = Color3.fromRGB(35, 35, 45)
local WHITE = Color3.new(1, 1, 1)

---------------------------------------------------------------- building blocks

local gui = Instance.new("ScreenGui")
gui.Name = "ShopGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local function round(target: GuiObject, pixels: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, pixels)
	corner.Parent = target
end

local function makeText(class: string, name: string, text: string, color: Color3, parent: Instance): any
	local new: any = Instance.new(class)
	new.Name = name
	new.Text = text
	new.TextColor3 = color
	new.Font = Enum.Font.FredokaOne
	new.TextScaled = true
	new.BorderSizePixel = 0
	new.BackgroundTransparency = if class == "TextLabel" then 1 else 0
	new.Parent = parent
	return new
end

local function pad(target: GuiObject, x: number, y: number)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, x), UDim.new(0, x)
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, y), UDim.new(0, y)
	padding.Parent = target
end

-- Tells the player about loading and saving. Empty when everything is fine.
local STATUS_TEXT = {
	Loading = "Loading your progress...",
	Slow = "Still loading your progress. You'll earn coins once it's ready.",
	NotSaving = "Test mode: progress is not being saved",
}
local status = makeText("TextLabel", "Status", "", WHITE, gui)
status.AnchorPoint = Vector2.new(0.5, 0)
status.Position = UDim2.new(0.5, 0, 0, 14)
status.Size = UDim2.new(0.4, 0, 0, 20)
status.TextStrokeTransparency = 0.3

-- 12345 becomes 12,345.
local function commas(number: number): string
	local text = tostring(math.floor(number))
	return (text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

---------------------------------------------------------------- coin counter

local counter = makeText("TextLabel", "Coins", "0 coins", GOLD, gui)
counter.BackgroundTransparency = 0.15
counter.BackgroundColor3 = DARK
counter.Position = UDim2.fromOffset(16, 10)
counter.Size = UDim2.fromOffset(170, 42)
round(counter, 21)
pad(counter, 16, 8)

local earned = makeText("TextLabel", "Earned", "", GOLD, gui)
earned.AnchorPoint = Vector2.new(0.5, 0.5)
earned.Size = UDim2.fromScale(0.4, 0.07)
earned.TextStrokeTransparency = 0.3
earned.TextTransparency = 1

local function showEarned(coins: number)
	earned.Text = `+{commas(coins)} coins`
	earned.Position = UDim2.fromScale(0.5, 0.36)
	earned.TextTransparency = 0
	earned.TextStrokeTransparency = 0.3
	TweenService:Create(earned, TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.fromScale(0.5, 0.29),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
end

---------------------------------------------------------------- shop window

local openButton = makeText("TextButton", "ShopButton", "SHOP", WHITE, gui)
openButton.BackgroundColor3 = Color3.fromRGB(125, 85, 215)
openButton.Position = UDim2.fromOffset(16, 60)
openButton.Size = UDim2.fromOffset(170, 48)
round(openButton, 24)
pad(openButton, 18, 10)

local window = Instance.new("Frame")
window.Name = "Window"
window.Active = true -- taps on the window don't reach the game behind it
window.Visible = false
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.fromScale(0.5, 0.5)
window.Size = UDim2.fromScale(0.92, 0.9)
window.BackgroundColor3 = DARK
round(window, 20)
pad(window, 16, 14)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(600, 380)
limit.Parent = window
window.Parent = gui

-- Two tabs, each with its own page of rows.
local PURPLE = Color3.fromRGB(125, 85, 215)
local pages, tabs = {}, {}
local function openPage(name: string)
	for pageName, page in pages do
		page.Visible = pageName == name
		tabs[pageName].BackgroundColor3 = if pageName == name then PURPLE else Color3.fromRGB(70, 71, 88)
	end
end
for index, name in { "Upgrades", "Specials" } do
	local page = Instance.new("Frame")
	page.Name = name
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.Parent = window
	pages[name] = page

	local tab = makeText("TextButton", name .. "Tab", name:upper(), WHITE, window)
	tab.Position = UDim2.new((index - 1) * 0.36, 0, 0, -4)
	tab.Size = UDim2.new(0.34, 0, 0.15, 0)
	round(tab, 12)
	pad(tab, 10, 6)
	tab.Activated:Connect(function()
		openPage(name)
	end)
	tabs[name] = tab
end
openPage("Upgrades")

local closeButton = makeText("TextButton", "Close", "X", WHITE, window)
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, 8, 0, -8) -- in the corner, clear of the first row on small screens
closeButton.Size = UDim2.fromOffset(46, 46)
closeButton.BackgroundColor3 = Color3.fromRGB(220, 75, 70)
round(closeButton, 14)
pad(closeButton, 10, 10)

openButton.Activated:Connect(function()
	window.Visible = not window.Visible
end)
closeButton.Activated:Connect(function()
	window.Visible = false
end)

-- What each upgrade does at a level, in the player's words.
local describe = {
	Lungs = function(upgrade, level)
		return commas(Formulas.FullDistance(Config.Sneeze.FullMeterDistance, upgrade.PerLevel, level)) .. " studs"
	end,
	Sniff = function(upgrade, level)
		return Formulas.TapsToFill(Config.Sniff.TapsToFill, upgrade.PerLevel, level) .. " taps"
	end,
	Bonus = function(upgrade, level)
		return `+{math.floor(upgrade.PerLevel * level * 100 + 0.5)}% coins`
	end,
}

local function get(name: string): number
	return player:GetAttribute(name) or 0
end

local function makeRow(id: string, title: string, index: number, page: Instance): (any, any, any)
	local row = Instance.new("Frame")
	row.Name = id
	row.Position = UDim2.fromScale(0, 0.17 + (index - 1) * 0.285)
	row.Size = UDim2.fromScale(1, 0.26)
	row.BackgroundColor3 = Color3.fromRGB(55, 56, 70)
	round(row, 14)
	pad(row, 14, 8)
	row.Parent = page

	local name = makeText("TextLabel", "Title", title, WHITE, row)
	name.Size = UDim2.fromScale(0.62, 0.5)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local effect = makeText("TextLabel", "Effect", "", GOLD, row)
	effect.Position = UDim2.fromScale(0, 0.56)
	effect.Size = UDim2.fromScale(0.62, 0.4)
	effect.TextXAlignment = Enum.TextXAlignment.Left

	local buy = makeText("TextButton", "Buy", "", WHITE, row)
	buy.AnchorPoint = Vector2.new(1, 0.5)
	buy.Position = UDim2.fromScale(1, 0.5)
	buy.Size = UDim2.fromScale(0.34, 0.9)
	round(buy, 14)
	pad(buy, 10, 10)
	return name, effect, buy
end

local refreshers = {}

for index, upgrade in Config.Upgrades do
	local name, effect, buy = makeRow(upgrade.Id, upgrade.Name, index, pages.Upgrades)
	local squish = Instance.new("UIScale")
	squish.Parent = buy

	buy.Activated:Connect(function()
		buyRemote:FireServer(upgrade.Id)
	end)

	local shownLevel = get(upgrade.Id .. "Level")
	table.insert(refreshers, function()
		local level = get(upgrade.Id .. "Level")
		local atMax = level >= upgrade.MaxLevel
		local price = Formulas.UpgradePrice(upgrade.BasePrice, upgrade.PriceGrowth, level)
		local now = describe[upgrade.Id](upgrade, level)
		name.Text = `{upgrade.Name} (level {level})`
		effect.Text = if atMax then now else `{now}  >  {describe[upgrade.Id](upgrade, level + 1)}`
		buy.Text = if atMax then "MAX" else `{commas(price)} coins`
		buy.BackgroundColor3 = if not atMax and get("Coins") >= price then GREEN else GRAY
		if level > shownLevel then
			squish.Scale = 1.25
			TweenService:Create(squish, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		shownLevel = level
	end)
end

---------------------------------------------------------------- Robux specials

local ROBUX = utf8.char(0xE002) -- Roblox's own Robux symbol

-- Asks Roblox for the real price, so the shop can never show a wrong one.
local function findPrice(special, kind: Enum.InfoType)
	while special.Id ~= 0 and not special.Price do
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(special.Id, kind)
		end)
		if ok then
			special.Price = if info.IsForSale then info.PriceInRobux else nil
			return
		end
		task.wait(10)
	end
end

local double = { Id = Config.Specials.DoubleCoins.Id, Price = nil :: number? }
local mega = { Id = Config.Specials.MegaSneeze.Id, Price = nil :: number? }
task.spawn(findPrice, double, Enum.InfoType.GamePass)
task.spawn(findPrice, mega, Enum.InfoType.Product)

local _, doubleEffect, doubleBuy = makeRow("DoubleCoins", "2x Coins", 1, pages.Specials)
doubleEffect.Text = "Every sneeze pays double, forever"
doubleBuy.Activated:Connect(function()
	specialRemote:FireServer("DoubleCoins")
end)
local _, megaEffect, megaBuy = makeRow("MegaSneeze", "Mega Sneeze", 2, pages.Specials)
megaEffect.Text = "Launches everyone outside the safe zone"
megaBuy.Activated:Connect(function()
	specialRemote:FireServer("MegaSneeze")
end)

local function setButton(button, text: string, canBuy: boolean)
	button.Text = text
	button.BackgroundColor3 = if canBuy then GREEN else GRAY
end

local function refreshSpecials()
	if player:GetAttribute("OwnsDoubleCoins") then
		setButton(doubleBuy, "OWNED", false)
	elseif double.Price then
		setButton(doubleBuy, `{ROBUX} {commas(double.Price)}`, true)
	else
		setButton(doubleBuy, "Not for sale yet", false)
	end

	local wait = math.ceil(megaRemote:GetAttribute("ReadyAt") - Workspace:GetServerTimeNow())
	if get("MegaCredits") > 0 then
		setButton(megaBuy, if wait > 0 then `Yours in {wait}s` else "Yours is next!", false)
	elseif not mega.Price then
		setButton(megaBuy, "Not for sale yet", false)
	elseif wait > 0 then
		setButton(megaBuy, `Wait {wait}s`, false)
	elseif megaRemote:GetAttribute("Waiting") > 0 then
		setButton(megaBuy, "Someone is next", false)
	elseif #Players:GetPlayers() < 2 then
		setButton(megaBuy, "Nobody to launch", false)
	else
		setButton(megaBuy, `{ROBUX} {commas(mega.Price)}`, true)
	end
end

task.spawn(function()
	while true do
		if window.Visible then
			refreshSpecials()
		end
		task.wait(0.2)
	end
end)

---------------------------------------------------------------- keep everything up to date

local function refresh()
	local loaded = player:GetAttribute("Coins") ~= nil
	counter.Text = if loaded then `{commas(get("Coins"))} coins` else "Loading..."
	status.Text = STATUS_TEXT[player:GetAttribute("SaveStatus")] or ""
	for _, refreshRow in refreshers do
		refreshRow()
	end
end

local shownCoins: number? = player:GetAttribute("Coins")
player:GetAttributeChangedSignal("SaveStatus"):Connect(refresh)
player:GetAttributeChangedSignal("Coins"):Connect(function()
	local coins = get("Coins")
	-- The first value is the saved total arriving, not coins just earned.
	if shownCoins and coins > shownCoins then
		showEarned(coins - shownCoins)
	end
	shownCoins = coins
	refresh()
end)
for _, upgrade in Config.Upgrades do
	player:GetAttributeChangedSignal(upgrade.Id .. "Level"):Connect(refresh)
end
refresh()
