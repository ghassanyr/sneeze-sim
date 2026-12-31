-- Draws the mess: things break, tumble away and come back a few seconds later.
-- It is only for show. Nothing here can slow you down or change your score.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Crash = require(ReplicatedStorage:WaitForChild("Crash"))
local Effects = require(ReplicatedStorage:WaitForChild("Effects"))
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas"))

local localPlayer = Players.LocalPlayer

local GRAVITY = 130
local VIEW_DISTANCE = 700 -- farther away than this, nobody would see it
local FADE_AFTER = 2.5
local FADE_SECONDS = 0.5
local GHOSTLY = { Sniffed = true, Inside = true, Popped = true } -- the trip back smashes nothing

---------------------------------------------------------------- the word that pops up

local gui = Instance.new("ScreenGui")
gui.Name = "CrashGui"
gui.ResetOnSpawn = false
gui.Parent = localPlayer:WaitForChild("PlayerGui")

local popup = Instance.new("TextLabel")
popup.Name = "Smashed"
popup.AnchorPoint = Vector2.new(0.5, 0.5)
popup.Position = UDim2.fromScale(0.5, 0.45)
popup.Size = UDim2.fromScale(0.5, 0.08)
popup.BackgroundTransparency = 1
popup.Font = Enum.Font.FredokaOne
popup.TextScaled = true
popup.TextColor3 = Color3.fromRGB(255, 235, 120)
popup.TextTransparency = 1
popup.TextStrokeTransparency = 1
popup.Parent = gui
local popupScale = Instance.new("UIScale")
popupScale.Parent = popup

-- The same sum the server does, so the number shown is what you get.
local function coinsFor(bonus: number): number
	local perLevel = 0
	for _, upgrade in Config.Upgrades do
		if upgrade.Id == "Bonus" then
			perLevel = upgrade.PerLevel
		end
	end
	local coins = Formulas.CoinsEarned(bonus, perLevel, localPlayer:GetAttribute("BonusLevel") or 0)
	return if localPlayer:GetAttribute("OwnsDoubleCoins") then coins * Config.Specials.DoubleCoins.Multiplier else coins
end

local function showWord(item)
	popup.Text = `{Config.Smash.Kinds[item.Kind].Word} +{coinsFor(item.Bonus)}`
	popup.Rotation = math.random(-6, 6)
	popup.TextTransparency = 0
	popup.TextStrokeTransparency = 0.3
	popupScale.Scale = 0.4
	TweenService:Create(popupScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(popup, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
end

---------------------------------------------------------------- breaking and mending

local broken = {} -- things lying around in pieces right now

local function fade(target: Instance, amount: number)
	if target:IsA("BasePart") then
		target.LocalTransparencyModifier = amount
	end
	for _, piece in target:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.LocalTransparencyModifier = amount
		end
	end
end

local function smash(item, velocity: Vector3)
	local kind = Config.Smash.Kinds[item.Kind]
	local loose = {}
	if item.Kind == "Ring" then
		Effects.Burst(CFrame.new(item.Middle), 30, {
			Color = Color3.fromRGB(255, 215, 80), StartSize = 1.2, EndSize = 0.2,
			Life = 0.8, Speed = 40, Spread = 180, Drag = 3,
		})
		fade(item.Model, 1)
	else
		local pushed = velocity * 0.35
		if pushed.Magnitude > 90 then
			pushed = pushed.Unit * 90
		end
		for _, target in if kind.Whole then { item.Model } else item.Model:GetChildren() do
			local home = target:GetPivot()
			local out = (home.Position - item.Middle) * Vector3.new(1, 0, 1)
			table.insert(loose, {
				Target = target,
				Home = home,
				Position = home.Position,
				Turn = CFrame.identity,
				Spin = Vector3.new(math.random(-9, 9), math.random(-9, 9), math.random(-9, 9)),
				Speed = pushed + out * 5 + Vector3.new(math.random(-12, 12), math.random(28, 55), math.random(-12, 12)),
			})
		end
		Effects.Burst(CFrame.new(item.Middle), 12, {
			Color = Color3.fromRGB(240, 240, 235), StartSize = 1.5, EndSize = 5,
			Life = 0.7, Speed = 22, Spread = 180, Drag = 4,
		})
	end
	broken[item] = { Loose = loose, Age = 0 }
end

local function drawBroken(deltaTime: number)
	for item, state in broken do
		state.Age += deltaTime
		if state.Age >= Config.Smash.BackAfterSeconds then
			for _, piece in state.Loose do
				piece.Target:PivotTo(piece.Home)
			end
			fade(item.Model, 0)
			broken[item] = nil
			continue
		end
		if #state.Loose == 0 or state.Age > FADE_AFTER + FADE_SECONDS then
			continue
		end
		for _, piece in state.Loose do
			piece.Speed -= Vector3.new(0, GRAVITY * deltaTime, 0)
			piece.Position += piece.Speed * deltaTime
			if piece.Position.Y < 1 and piece.Speed.Y < 0 then
				piece.Position = Vector3.new(piece.Position.X, 1, piece.Position.Z)
				piece.Speed = Vector3.new(piece.Speed.X * 0.6, -piece.Speed.Y * 0.45, piece.Speed.Z * 0.6)
				piece.Spin *= 0.5
			end
			local spin = piece.Spin * deltaTime
			piece.Turn = CFrame.Angles(spin.X, spin.Y, spin.Z) * piece.Turn
			piece.Target:PivotTo(CFrame.new(piece.Position) * piece.Turn * piece.Home.Rotation)
		end
		fade(item.Model, math.clamp((state.Age - FADE_AFTER) / FADE_SECONDS, 0, 1))
	end
end

---------------------------------------------------------------- watch every player

local watched = {}

RunService.RenderStepped:Connect(function(deltaTime)
	local camera = Workspace.CurrentCamera
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			watched[player] = nil
			continue
		end
		local phase = root:GetAttribute("SneezePhase") or "Ready"
		local startedAt = root:GetAttribute("SneezePhaseStartedAt") or 0
		local last = watched[player]
		if not last or last.Root ~= root then
			last = { Root = root, Position = root.Position, StartedAt = startedAt, Counted = {} }
			watched[player] = last
		end
		if last.StartedAt ~= startedAt then
			last.StartedAt = startedAt
			last.Counted = {}
		end
		if not GHOSTLY[phase] then
			for _, item in Crash.Touched(last.Position, root.Position) do
				-- Rings only react to a sneeze. Anything else can be kicked over on foot.
				local paid = phase == "Flying" and not last.Counted[item]
				if paid then
					last.Counted[item] = true
					if player == localPlayer then
						showWord(item)
					end
				end
				local near = camera and (camera.CFrame.Position - item.Middle).Magnitude < VIEW_DISTANCE
				if not broken[item] and near and (paid or item.Kind ~= "Ring") then
					smash(item, root.AssemblyLinearVelocity)
					Effects.PlayFrom(root, Config.Sounds[Config.Smash.Kinds[item.Kind].Sound], 0.9 + math.random() * 0.2)
				end
			end
		end
		last.Position = root.Position
	end
	drawBroken(deltaTime)
end)

Players.PlayerRemoving:Connect(function(player)
	watched[player] = nil
end)
