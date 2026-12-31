-- Puts the Robux specials where players can't miss them: two buttons that are always on screen,
-- a card that pops up after a landing, and a billboard beside the start.
-- Every button only asks. Roblox's own window always comes next, to confirm or cancel.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Specials = require(ReplicatedStorage:WaitForChild("Specials"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local round, makeText, pad, commas = Interface.Round, Interface.Text, Interface.Pad, Interface.Commas
local WHITE, DARK, GOLD, GREEN, GRAY = Interface.White, Interface.Dark, Interface.Gold, Interface.Green, Interface.Gray

local LOOKS = {
	DoubleCoins = { Title = "2x COINS", Top = Color3.fromRGB(255, 190, 40), Bottom = Color3.fromRGB(240, 120, 20) },
	MegaSneeze = { Title = "MEGA SNEEZE", Top = Color3.fromRGB(130, 220, 90), Bottom = Color3.fromRGB(30, 140, 80) },
}

local gui = Instance.new("ScreenGui")
gui.Name = "OfferGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4 -- under the shop window
gui.Parent = playerGui

local function paint(target: GuiObject, look)
	target.BackgroundColor3 = WHITE
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(look.Top, look.Bottom)
	gradient.Rotation = 90
	gradient.Parent = target
end

local function outline(target: GuiObject, color: Color3, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = target
end

---------------------------------------------------------------- always on screen, under SHOP

local quick = {}
for _, id in { "DoubleCoins", "MegaSneeze" } do
	local button = makeText("TextButton", id, "", WHITE, gui)
	button.Size = UDim2.fromOffset(81, 58)
	round(button, 16)
	paint(button, LOOKS[id])
	outline(button, WHITE, 2)
	local title = makeText("TextLabel", "Title", LOOKS[id].Title, WHITE, button)
	title.Position = UDim2.fromScale(0.06, 0.08)
	title.Size = UDim2.fromScale(0.88, 0.48)
	title.TextStrokeTransparency = 0.4
	local price = makeText("TextLabel", "Price", "", WHITE, button)
	price.Position = UDim2.fromScale(0.06, 0.58)
	price.Size = UDim2.fromScale(0.88, 0.32)
	price.TextStrokeTransparency = 0.4
	button.Activated:Connect(function()
		Specials.Buy(id)
	end)
	quick[id] = { Button = button, Price = price }
end

local function drawQuick()
	local double, mega = quick.DoubleCoins, quick.MegaSneeze
	local owned = player:GetAttribute("OwnsDoubleCoins") == true and not Specials.Preview
	double.Button.Visible = not owned
	double.Button.Position = UDim2.fromOffset(16, 116)
	mega.Button.Position = UDim2.fromOffset(if owned then 16 else 105, 116)
	mega.Button.Size = UDim2.fromOffset(if owned then 170 else 81, 58)
	for id, item in quick do
		item.Price.Text = Specials.OfferTag(id)
	end
end

-- A little wiggle now and then catches the eye.
local function wiggle(target: GuiObject)
	if GuiService.ReducedMotionEnabled then
		return
	end
	for _, angle in { -7, 7, -5, 5, 0 } do
		local tween = TweenService:Create(target, TweenInfo.new(0.08), { Rotation = angle })
		tween:Play()
		tween.Completed:Wait()
	end
end

---------------------------------------------------------------- the card that pops up

local card = Instance.new("Frame")
card.Name = "Card"
card.Active = true
card.Visible = false
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.63)
card.Size = UDim2.new(0.56, 0, 0, 84)
card.BackgroundColor3 = DARK
round(card, 20)
outline(card, GOLD, 4)
local widest = Instance.new("UISizeConstraint")
widest.MaxSize = Vector2.new(440, 84)
widest.Parent = card
local cardScale = Instance.new("UIScale")
cardScale.Parent = card
card.Parent = gui

local cardTitle = makeText("TextLabel", "Title", "", GOLD, card)
cardTitle.Position = UDim2.new(0, 18, 0, 8)
cardTitle.Size = UDim2.new(0.62, -18, 0, 32)
cardTitle.TextXAlignment = Enum.TextXAlignment.Left
local cardText = makeText("TextLabel", "Reason", "", WHITE, card)
cardText.Position = UDim2.new(0, 18, 0, 42)
cardText.Size = UDim2.new(0.62, -18, 0, 34)
cardText.TextXAlignment = Enum.TextXAlignment.Left

local cardBuy = makeText("TextButton", "Buy", "", WHITE, card)
cardBuy.AnchorPoint = Vector2.new(1, 0.5)
cardBuy.Position = UDim2.new(1, -16, 0.5, 4)
cardBuy.Size = UDim2.new(0.32, -6, 0, 52)
cardBuy.BackgroundColor3 = GREEN
round(cardBuy, 16)
pad(cardBuy, 10, 10)

local cardClose = makeText("TextButton", "Close", "X", WHITE, card)
cardClose.AnchorPoint = Vector2.new(0.5, 0.5)
cardClose.Position = UDim2.new(1, -4, 0, 2)
cardClose.Size = UDim2.fromOffset(40, 40)
cardClose.BackgroundColor3 = Color3.fromRGB(220, 75, 70)
round(cardClose, 20)
pad(cardClose, 10, 10)

local showing: string? = nil
local cardNumber = 0
local lastShown = os.clock() - Config.Offers.EverySeconds + Config.Offers.FirstAfterSeconds

local function hideCard()
	showing = nil
	card.Visible = false
end

local function showCard(id: string, reason: string)
	cardNumber += 1
	local mine = cardNumber
	showing = id
	lastShown = os.clock()
	cardTitle.Text = `{LOOKS[id].Title}!`
	cardText.Text = reason
	cardBuy.Text = Specials.OfferTag(id)
	cardScale.Scale = 0.3
	card.Visible = true
	TweenService:Create(cardScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(0.6, wiggle, cardBuy)
	task.delay(Config.Offers.ShowSeconds, function()
		if mine == cardNumber then
			hideCard()
		end
	end)
end

cardClose.Activated:Connect(hideCard)
cardBuy.Activated:Connect(function()
	if showing then
		Specials.Buy(showing)
		hideCard()
	end
end)

---------------------------------------------------------------- when to pop up

local function shopIsOpen(): boolean
	local shop = playerGui:FindFirstChild("ShopGui")
	local window = shop and shop:FindFirstChild("Window")
	return window ~= nil and window.Visible
end

local nextOffer = "DoubleCoins"

-- Called when a sneeze has just paid. The two specials take turns.
local function offerAfterLanding(earned: number)
	if os.clock() - lastShown < Config.Offers.EverySeconds or shopIsOpen() then
		return
	end
	local id = nextOffer
	if not Specials.CanOffer(id) then
		id = if id == "DoubleCoins" then "MegaSneeze" else "DoubleCoins"
		if not Specials.CanOffer(id) then
			return
		end
	end
	nextOffer = if id == "DoubleCoins" then "MegaSneeze" else "DoubleCoins"
	if id == "DoubleCoins" then
		showCard(id, `You got {commas(earned)}. Could be {commas(earned * 2)}!`)
	else
		showCard(id, "Launch everyone outside the safe zone!")
	end
end

-- Somebody just sneezed on this player. Revenge is tempting, so it may come sooner.
local function offerRevenge()
	if os.clock() - lastShown >= Config.Offers.RevengeAfterSeconds and not shopIsOpen() and Specials.CanOffer("MegaSneeze") then
		showCard("MegaSneeze", "Sneezed on? Launch them ALL back!")
	end
end

local knownCoins: number? = player:GetAttribute("Coins")
player:GetAttributeChangedSignal("Coins"):Connect(function()
	local coins = player:GetAttribute("Coins") or 0
	if knownCoins and coins > knownCoins then
		offerAfterLanding(coins - knownCoins)
	end
	knownCoins = coins
end)

---------------------------------------------------------------- the billboard beside the start

local boardButtons = {}
task.spawn(function()
	local board = Workspace:WaitForChild("Map"):WaitForChild("OfferBoard")
	-- It lives on this device, because only then can its buttons be pressed.
	local screen = Instance.new("SurfaceGui")
	screen.Name = "OfferBoard"
	screen.Adornee = board
	screen.Face = Enum.NormalId.Front
	screen.CanvasSize = Vector2.new(1000, 1000)
	screen.LightInfluence = 0
	screen.ResetOnSpawn = false
	for index, id in { "DoubleCoins", "MegaSneeze" } do
		local half = Instance.new("Frame")
		half.Name = id
		half.Position = UDim2.fromOffset(30, 30 + (index - 1) * 480)
		half.Size = UDim2.fromOffset(940, 460)
		round(half, 50)
		paint(half, LOOKS[id])
		half.Parent = screen
		local title = makeText("TextLabel", "Title", LOOKS[id].Title, WHITE, half)
		title.Position = UDim2.fromOffset(40, 20)
		title.Size = UDim2.fromOffset(860, 170)
		title.TextStrokeTransparency = 0.3
		local text = makeText("TextLabel", "Text", if id == "DoubleCoins" then "Every sneeze pays double. Forever!" else "Launch everyone outside the safe zone!", WHITE, half)
		text.Position = UDim2.fromOffset(40, 195)
		text.Size = UDim2.fromOffset(860, 75)
		text.TextStrokeTransparency = 0.5
		local buy = makeText("TextButton", "Buy", "", WHITE, half)
		buy.Position = UDim2.fromOffset(220, 290)
		buy.Size = UDim2.fromOffset(500, 140)
		round(buy, 50)
		outline(buy, WHITE, 8)
		pad(buy, 30, 25)
		buy.Activated:Connect(function()
			Specials.Buy(id)
		end)
		boardButtons[id] = buy
	end
	screen.Parent = playerGui
end)

---------------------------------------------------------------- keep it all up to date

local lastPhase = "Ready"
local nextWiggle = os.clock() + Config.Offers.WiggleSeconds

while true do
	drawQuick()
	for id, button in boardButtons do
		button.Text = Specials.OfferTag(id)
		button.BackgroundColor3 = if Specials.CanOffer(id) then GREEN else GRAY
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		local phase = root:GetAttribute("SneezePhase") or "Ready"
		if phase ~= lastPhase and phase == "Shoved" then
			offerRevenge()
		end
		lastPhase = phase
		-- Never in the way of a sneeze.
		if showing and (root:GetAttribute("SneezeAimStartedAt") or 0) > 0 then
			hideCard()
		end
	end
	if showing and (shopIsOpen() or not Specials.CanOffer(showing)) then
		hideCard()
	end

	if os.clock() >= nextWiggle then
		nextWiggle = os.clock() + Config.Offers.WiggleSeconds
		for id, item in quick do
			if Specials.CanOffer(id) then
				task.spawn(wiggle, item.Button)
			end
		end
	end
	task.wait(0.1)
end
