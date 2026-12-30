--!strict
-- Longest sneezes: the all-time board beside the runway, and "Best" in Roblox's player list.
-- It only reads the BestDistance that the server's PlayerData script worked out.
-- Each player has one number in the saved list, under their user ID. That is also the format
-- Roblox's own "Global" leaderboard tab needs.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript)
local Formulas = require(ReplicatedStorage:WaitForChild("Formulas") :: ModuleScript)

local ROWS = Config.Leaderboard.Rows
local LOADING = "Loading the all-time list..."
local OFFLINE = "Can't reach the all-time list. Trying again soon."

-- Playtests in Studio use their own list, so testing never puts anyone on the real one.
local storeName = if RunService:IsStudio() then "BestDistance_Studio" else "BestDistance"
local store: OrderedDataStore? = nil

local screen = Workspace:WaitForChild("Map"):WaitForChild("BestBoard"):WaitForChild("Screen")
local footer = screen:WaitForChild("Footer") :: TextLabel

local allTime: { any } = {} -- the latest copy of the saved list
local names: { [number]: string } = {}
local sent: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local sending = 0

---------------------------------------------------------------- drawing

local function bestOf(player: Player): number
	return (player:GetAttribute("BestDistance") :: number?) or 0
end

local function draw()
	local here = {}
	for _, player in Players:GetPlayers() do
		names[player.UserId] = player.DisplayName
		table.insert(here, { Id = player.UserId, Best = bestOf(player) })
	end
	local top = Formulas.TopList(allTime, here, ROWS)
	for index = 1, ROWS do
		local row = screen:FindFirstChild("Row" .. index)
		local entry = top[index]
		if row then
			local name, distance = row:FindFirstChild("PlayerName") :: TextLabel, row:FindFirstChild("Distance") :: TextLabel
			name.Text = if entry then names[entry.Id] or "Mystery sneezer" else "-"
			distance.Text = if entry then tostring(entry.Best) else ""
		end
	end
end

---------------------------------------------------------------- the saved list

-- Sends a player's best if it is new. The saved number can only ever go up.
local function send(player: Player)
	local best = bestOf(player)
	local saves = player.UserId > 0 and player:GetAttribute("SaveStatus") == "Ready"
	if not store or not saves or best <= (sent[player] or 0) then
		return
	end
	sending += 1
	local ok, problem = pcall(function()
		(store :: OrderedDataStore):UpdateAsync(tostring(player.UserId), function(old: number?): number?
			return if old and old >= best then nil else best
		end)
	end)
	sending -= 1
	if ok then
		sent[player] = best
	else
		warn("Could not send a best distance, will try again:", problem)
	end
end

local function fetch()
	local ok, problem = pcall(function()
		local current = store or DataStoreService:GetOrderedDataStore(storeName)
		store = current
		local list = {}
		for _, item in current:GetSortedAsync(false, ROWS, 1):GetCurrentPage() do
			local id = tonumber(item.key)
			if id then
				table.insert(list, { Id = id, Best = item.value })
			end
		end
		allTime = list
	end)
	footer.Text = if ok then "" else OFFLINE
	if not ok then
		warn("Could not read the all-time list, will try again:", problem)
	end
end

-- The list only holds user IDs, so ask Roblox for the names we don't know yet.
local function lookUpNames()
	local unknown = {}
	for _, entry in allTime do
		if not names[entry.Id] then
			table.insert(unknown, entry.Id)
		end
	end
	if #unknown == 0 then
		return
	end
	local ok, problem = pcall(function()
		for _, info in UserService:GetUserInfosByUserIdsAsync(unknown) do
			names[info.Id] = info.DisplayName
		end
	end)
	if not ok then
		warn("Could not look up names, will try again:", problem)
	end
end

---------------------------------------------------------------- players

local function onPlayer(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats" -- Roblox's player list looks for exactly this name
	local best = Instance.new("IntValue")
	best.Name = "Best"
	best.Value = bestOf(player)
	best.Parent = stats
	stats.Parent = player

	player:GetAttributeChangedSignal("BestDistance"):Connect(function()
		best.Value = bestOf(player)
		draw()
	end)
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(send)

-- When the server closes, wait for the last records to arrive.
game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		task.spawn(send, player)
	end
	local started = os.clock()
	repeat
		task.wait()
	until sending == 0 or os.clock() - started > 20
end)

footer.Text = LOADING
draw()
while true do
	fetch()
	lookUpNames()
	draw()
	task.wait(Config.Leaderboard.RefreshSeconds)
	for _, player in Players:GetPlayers() do
		send(player)
	end
end
