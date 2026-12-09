-- Loads, saves and changes each player's coins, rocks and race wins.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Remotes = require(script.Parent.Remotes)

local PlayerData = {}

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.SaveKey)
	end)
	if ok then
		store = result
	end
end

local profiles = {} -- [player] = { Coins, Wins, Rocks = { [rockId] = count } }
local canSave = {} -- [player] = true if their data loaded fine (so we never overwrite a save we couldn't read)
local warnedAboutSaving = false

local function newData()
	return { Coins = Config.StartingCoins, Wins = 0, Rocks = {} }
end

local function getIncome(data)
	local total = 0
	for rockId, count in data.Rocks do
		total += RockData.GetIncome(rockId) * count
	end
	return total
end

local function getBestRock(data)
	local bestId, bestOrder = nil, 0
	for rockId, count in data.Rocks do
		local rarity = RockData.GetRarity(rockId)
		if rarity and count > 0 and rarity.Order > bestOrder then
			bestId, bestOrder = rockId, rarity.Order
		end
	end
	return bestId
end

local function updateStats(player, data)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Coins.Value = data.Coins
		stats["Race Wins"].Value = data.Wins
	end
end

local function updateRocks(player, data)
	player:SetAttribute("Income", getIncome(data))
	player:SetAttribute("BestRock", getBestRock(data))
	Remotes.InventoryUpdate:FireClient(player, data.Rocks)
end

local function save(player)
	local data = profiles[player]
	if not data or not canSave[player] or not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, {
			Coins = data.Coins,
			Wins = data.Wins,
			Rocks = data.Rocks,
		})
	end)
	if not ok then
		warn("[Roll a Rock] Could not save " .. player.Name .. ": " .. tostring(err))
	end
end

function PlayerData.Load(player)
	local data = nil
	local loadedOk = false

	if store then
		local ok, result = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok then
			data = result
			loadedOk = true
		elseif not warnedAboutSaving then
			warnedAboutSaving = true
			warn(
				"[Roll a Rock] Saving is OFF for this test, so progress resets each time. To turn it on: "
					.. "publish the game, then Home > Game Settings > Security > turn on 'Enable Studio Access to API Services'."
			)
		end
	end

	if type(data) ~= "table" then
		data = newData()
	end
	data.Coins = tonumber(data.Coins) or Config.StartingCoins
	data.Wins = tonumber(data.Wins) or 0
	if type(data.Rocks) ~= "table" then
		data.Rocks = {}
	end

	if not player.Parent then
		return -- they left while we were loading
	end

	profiles[player] = data
	canSave[player] = loadedOk

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats" -- this exact name makes Roblox show it on the player list
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = stats
	local wins = Instance.new("IntValue")
	wins.Name = "Race Wins"
	wins.Parent = stats
	stats.Parent = player

	updateStats(player, data)
	updateRocks(player, data)
end

function PlayerData.Get(player)
	return profiles[player]
end

-- Waits (up to a few seconds) for a player's data to finish loading.
function PlayerData.WaitFor(player)
	local waited = 0
	while not profiles[player] and player.Parent and waited < 15 do
		waited += task.wait(0.2)
	end
	return profiles[player]
end

function PlayerData.AddCoins(player, amount)
	local data = profiles[player]
	if not data then
		return
	end
	data.Coins += amount
	updateStats(player, data)
end

-- Returns true if the player could afford it.
function PlayerData.SpendCoins(player, amount)
	local data = profiles[player]
	if not data or data.Coins < amount then
		return false
	end
	data.Coins -= amount
	updateStats(player, data)
	return true
end

function PlayerData.AddRock(player, rockId)
	local data = profiles[player]
	if not data then
		return
	end
	data.Rocks[rockId] = (data.Rocks[rockId] or 0) + 1
	updateRocks(player, data)
end

function PlayerData.AddWin(player)
	local data = profiles[player]
	if not data then
		return
	end
	data.Wins += 1
	updateStats(player, data)
end

-- Called once a second: every rock earns its coins.
function PlayerData.PayIncome()
	for player, data in profiles do
		local income = getIncome(data)
		if income > 0 then
			data.Coins += income
			updateStats(player, data)
		end
	end
end

function PlayerData.Save(player)
	save(player)
end

function PlayerData.SaveAndRelease(player)
	save(player)
	profiles[player] = nil
	canSave[player] = nil
end

function PlayerData.SaveAll()
	local pending = 0
	for player in profiles do
		pending += 1
		task.spawn(function()
			save(player)
			pending -= 1
		end)
	end
	local started = os.clock()
	while pending > 0 and os.clock() - started < 25 do
		task.wait(0.1)
	end
end

Remotes.GetInventory.OnServerInvoke = function(player)
	local data = PlayerData.WaitFor(player)
	return data and data.Rocks or {}
end

return PlayerData
