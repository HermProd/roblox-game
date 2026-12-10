-- Loads, saves and changes each player's coins, rocks and race wins.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Customize = require(ReplicatedStorage.Shared.Customize)
local PetData = require(ReplicatedStorage.Shared.PetData)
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
local offlineReports = {} -- [player] = { coins, seconds, capped } (what they earned while away)

local function newData()
	return { Coins = Config.StartingCoins, Wins = 0, Rocks = {}, Discovered = {}, TutorialDone = false }
end

-- The equipped pet's boost (% more coins), or 0
local function petBoost(data)
	for _, pet in data.Pets or {} do
		if pet.Uid == data.EquippedPet then
			local info = PetData.ById[pet.Id]
			return info and info.Boost or 0
		end
	end
	return 0
end

-- How much more everything mines: Rock Index bonus, friends in the server, plot level, your pet,
-- and x2 with Double Coins
local function getMultiplier(player, data)
	local plotLevel = Customize.GetLevel(data.Custom and data.Custom.Level).Bonus
	local bonus = RockData.GetIndexBonus(data.Discovered, Config.IndexBonusPerRow)
	local doubled = player:GetAttribute("DoubleCoins") and 2 or 1
	local friends = player:GetAttribute("FriendCount") or 0
	local friendBonus = math.min(friends * Config.FriendBoost.PerFriend, Config.FriendBoost.Max)
	return (1 + bonus / 100) * (1 + friendBonus / 100) * (1 + plotLevel / 100) * (1 + petBoost(data) / 100) * doubled
end

-- The Golden Mine Slot (Extra Slot game pass) comes after all the normal slots
local GOLDEN_SLOT = Config.Plots.SlotCount + 1

-- Coins per second one rock makes in mine slot `index` (rocks only earn while mining)
local function mineRate(player, data, key, index)
	local speed = 1 + (data.Plot.SpeedLevel - 1) * Config.Plots.SpeedPerLevel
	local golden = index == GOLDEN_SLOT and Config.ExtraSlotBonus or 1
	return RockData.GetIncome(key) * speed * golden * getMultiplier(player, data)
end

-- Is this slot mining? (the Golden slot only works while you own the pass)
local function slotActive(player, index)
	return index ~= GOLDEN_SLOT or player:GetAttribute("ExtraSlot") == true
end

-- Total coins per second from all your mine slots
local function getIncome(player, data)
	local total = 0
	for index, key in data.Plot.Slots do
		if key ~= "" and slotActive(player, index) then
			total += mineRate(player, data, key, index)
		end
	end
	return total
end

-- Every rock you own: in your inventory plus the ones mining on your plot
local function allRocks(data)
	local all = table.clone(data.Rocks)
	for _, key in data.Plot.Slots do
		if key ~= "" then
			all[key] = (all[key] or 0) + 1
		end
	end
	return all
end

-- The rock that earns the most (this one follows you around and races for you)
local function getBestRock(data)
	local bestKey, bestIncome = nil, 0
	for key, count in allRocks(data) do
		local income = RockData.GetIncome(key)
		if count > 0 and income > bestIncome then
			bestKey, bestIncome = key, income
		end
	end
	return bestKey
end

-- Your 3 best-earning rocks (copies count), best first. These follow you around as pets.
local function getTopRocks(data, howMany)
	local list = {}
	for key, count in allRocks(data) do
		for _ = 1, math.min(count, howMany) do
			table.insert(list, key)
		end
	end
	table.sort(list, function(a, b)
		local incomeA, incomeB = RockData.GetIncome(a), RockData.GetIncome(b)
		if incomeA ~= incomeB then
			return incomeA > incomeB
		end
		return a < b
	end)
	local top = {}
	for i = 1, math.min(howMany, #list) do
		top[i] = list[i]
	end
	return top
end

local function updateStats(player, data)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Coins.Value = data.Coins
		stats["Race Wins"].Value = data.Wins
	end
end

local function updateRocks(player, data)
	player:SetAttribute("Income", getIncome(player, data)) -- shown on screen as "+X / sec"
	player:SetAttribute("BestRock", getBestRock(data))
	player:SetAttribute("PetRocks", table.concat(getTopRocks(data, 3), ","))
	Remotes.InventoryUpdate:FireClient(player, data.Rocks, data.Discovered)
end

-- Returns true if saved (or saving is off, like in a Studio test without API access)
local function save(player)
	local data = profiles[player]
	if not data or not canSave[player] then
		return false
	end
	if not store then
		return true
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, {
			Coins = data.Coins,
			Wins = data.Wins,
			Rocks = data.Rocks,
			Discovered = data.Discovered,
			Quests = data.Quests,
			Plot = data.Plot,
			LastOnline = os.time(), -- for offline earnings
			StarterClaimed = data.StarterClaimed, -- got the Starter Bundle's coins and rolls
			Receipts = data.Receipts, -- coin pack purchases already given (so none is given twice)
			Daily = data.Daily, -- daily reward streak
			Custom = data.Custom, -- plot customization: theme, skins, decorations, level, likes
			Pets = data.Pets, -- { { Id, Uid } }
			EquippedPet = data.EquippedPet, -- Uid of the pet following you (0 = none)
			NextPetUid = data.NextPetUid,
			PetsSeen = data.PetsSeen, -- every pet you've ever rolled: [id] = true
			TutorialDone = data.TutorialDone, -- finished or skipped the new-player tutorial
		})
	end)
	if not ok then
		warn("[Roll a Rock] Could not save " .. player.Name .. ": " .. tostring(err))
	end
	return ok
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
	if type(data.Daily) ~= "table" then
		data.Daily = { Streak = 0, LastDay = -1 } -- LastDay = the day number they last claimed on
	end
	-- Plot customization (see shared/Customize.luau)
	if type(data.Custom) ~= "table" then
		data.Custom = {}
	end
	local custom = data.Custom
	custom.Level = math.clamp(tonumber(custom.Level) or 1, 1, #Customize.Levels)
	for kind, list in Customize.Kinds do
		if not list[custom[kind]] then
			custom[kind] = nil -- nil = the free default
		end
	end
	custom.Color = math.clamp(math.floor(tonumber(custom.Color) or 0), 0, #Customize.Colors) -- 0 = the plot's normal color
	custom.Icon = math.clamp(math.floor(tonumber(custom.Icon) or 1), 1, #Customize.Icons)
	custom.Lantern = math.clamp(math.floor(tonumber(custom.Lantern) or 1), 1, #Customize.LanternColors)
	if type(custom.Owned) ~= "table" then
		custom.Owned = {} -- ["Theme:Crystal"] = true
	end
	if type(custom.Inv) ~= "table" then
		custom.Inv = {} -- decorations bought but not placed: [id] = count
	end
	if type(custom.Decor) ~= "table" then
		custom.Decor = {} -- placed: { Id, X, Z, R } (plot-local position, R = turns of 45 degrees)
	end
	for i = #custom.Decor, 1, -1 do
		local d = custom.Decor[i]
		if type(d) ~= "table" or not Customize.DecorById[d.Id] or type(d.X) ~= "number" or type(d.Z) ~= "number" then
			table.remove(custom.Decor, i)
		end
	end
	custom.Likes = math.max(0, math.floor(tonumber(custom.Likes) or 0))
	if type(custom.Liked) ~= "table" or type(custom.Liked.Ids) ~= "table" then
		custom.Liked = { Day = -1, Ids = {} } -- who you liked today (one like per plot per day)
	end

	-- Pets (see shared/PetData.luau)
	if type(data.Pets) ~= "table" then
		data.Pets = {}
	end
	for i = #data.Pets, 1, -1 do
		local pet = data.Pets[i]
		if type(pet) ~= "table" or not PetData.ById[pet.Id] or type(pet.Uid) ~= "number" then
			table.remove(data.Pets, i)
		end
	end
	data.NextPetUid = math.max(tonumber(data.NextPetUid) or 1, 1)
	for _, pet in data.Pets do
		data.NextPetUid = math.max(data.NextPetUid, pet.Uid + 1)
	end
	data.EquippedPet = tonumber(data.EquippedPet) or 0
	if type(data.PetsSeen) ~= "table" then
		data.PetsSeen = {}
	end
	for _, pet in data.Pets do
		data.PetsSeen[pet.Id] = true -- anything you own counts as seen
	end

	if type(data.Receipts) ~= "table" then
		data.Receipts = {}
	end
	if type(data.Discovered) ~= "table" then
		data.Discovered = {}
	end
	for key in data.Rocks do
		data.Discovered[key] = true -- anything you own counts as discovered
	end
	if type(data.TutorialDone) ~= "boolean" then
		data.TutorialDone = next(data.Discovered) ~= nil -- saves from before the tutorial existed: skip it if they've played
	end
	-- Plot: which rock is in each mine slot ("" = empty), unlocked slots, drill speed, unclaimed coins
	if type(data.Plot) ~= "table" then
		data.Plot = {}
	end
	local plot = data.Plot
	if type(plot.Slots) ~= "table" then
		plot.Slots = {}
	end
	for i = 1, Config.Plots.SlotCount + 1 do -- +1: the Golden Mine Slot
		if type(plot.Slots[i]) ~= "string" or (plot.Slots[i] ~= "" and not RockData.Parse(plot.Slots[i])) then
			plot.Slots[i] = ""
		end
	end
	-- Mine slots used to be bought one by one; now your plot level is how many you have.
	-- Older saves get their plot level raised to match the slots they'd bought.
	plot.Unlocked = math.clamp(tonumber(plot.Unlocked) or 1, 1, Config.Plots.SlotCount)
	custom.Level = math.max(custom.Level, plot.Unlocked)
	plot.Unlocked = custom.Level
	for i = custom.Level + 1, Config.Plots.SlotCount do -- a rock in a slot you don't have goes back to your rocks
		if plot.Slots[i] ~= "" then
			data.Rocks[plot.Slots[i]] = (data.Rocks[plot.Slots[i]] or 0) + 1
			plot.Slots[i] = ""
		end
	end
	plot.SpeedLevel = math.clamp(tonumber(plot.SpeedLevel) or 1, 1, Config.Plots.MaxSpeedLevel)
	plot.Stored = tonumber(plot.Stored) or 0

	-- Offline earnings: your rocks kept mining (slower) while you were away
	local away = os.time() - (tonumber(data.LastOnline) or os.time())
	if away >= 60 then
		local seconds = math.min(away, Config.OfflineEarnings.MaxHours * 3600)
		local earned = math.floor(getIncome(player, data) * seconds * Config.OfflineEarnings.Rate)
		if earned > 0 then
			plot.Stored += earned
			offlineReports[player] = { coins = earned, seconds = seconds, capped = away > seconds }
		end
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

-- What the player's rocks mined while they were away (only returned once), or nil
function PlayerData.TakeOfflineReport(player)
	local report = offlineReports[player]
	offlineReports[player] = nil
	return report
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

-- The rock is saved right away. If `revealDelay` is given, the pet, income and
-- inventory screen only update after that many seconds, so the reveal animation isn't spoiled.
local function updateRocksLater(player, data, revealDelay)
	if not revealDelay then
		updateRocks(player, data)
		return
	end
	task.delay(revealDelay, function()
		if profiles[player] == data then
			updateRocks(player, data)
		end
	end)
end

function PlayerData.AddRock(player, key, revealDelay)
	local data = profiles[player]
	if not data then
		return
	end
	data.Rocks[key] = (data.Rocks[key] or 0) + 1
	data.Discovered[key] = true
	updateRocksLater(player, data, revealDelay)
end

-- Only one roll or mutation at a time: returns false if the player's last reveal
-- animation is still playing.
local revealStarted = setmetatable({}, { __mode = "k" })
-- `extraTime` makes the lock longer for fancier (longer) reveals
function PlayerData.TryStartReveal(player, extraTime)
	local now = os.clock()
	if revealStarted[player] and now < revealStarted[player] then
		return false
	end
	revealStarted[player] = now + Config.RevealLockTime + (extraTime or 0) -- locked until then
	return true
end

function PlayerData.CancelReveal(player)
	revealStarted[player] = nil
end

-- Mutation Station: takes Config.MutationCost of a (non-mutated) rock and gives one back,
-- maybe mutated. Returns the key of the rock you got and the mutation (or nil), or nil if not allowed.
local mutationRng = Random.new()
function PlayerData.Mutate(player, rockId, revealDelay)
	local data = profiles[player]
	if not data or type(rockId) ~= "string" then
		return nil
	end
	local rock, mutation = RockData.Parse(rockId)
	if not rock or mutation or rockId ~= rock.Id then
		return nil -- only plain rocks can be mutated
	end
	if (data.Rocks[rockId] or 0) < Config.MutationCost then
		return nil
	end

	data.Rocks[rockId] -= Config.MutationCost

	local roll = mutationRng:NextNumber() * 100
	local result = nil
	for _, option in RockData.Mutations do
		roll -= option.Chance
		if roll <= 0 then
			result = option
			break
		end
	end

	local key = RockData.MakeKey(rockId, result and result.Name)
	data.Rocks[key] = (data.Rocks[key] or 0) + 1
	data.Discovered[key] = true
	if data.Rocks[rockId] <= 0 then
		data.Rocks[rockId] = nil
	end
	updateRocksLater(player, data, revealDelay)
	return key, result and result.Name
end

-- Takes one rock out of your inventory (to put it in a mine slot). Returns true if it worked.
function PlayerData.TakeRock(player, key)
	local data = profiles[player]
	if not data or (data.Rocks[key] or 0) < 1 then
		return false
	end
	data.Rocks[key] -= 1
	if data.Rocks[key] <= 0 then
		data.Rocks[key] = nil
	end
	updateRocks(player, data)
	return true
end

-- Puts a rock back into your inventory (taken out of a mine slot)
function PlayerData.ReturnRock(player, key)
	local data = profiles[player]
	if not data then
		return
	end
	data.Rocks[key] = (data.Rocks[key] or 0) + 1
	updateRocks(player, data)
end

-- Coins per second this rock would make in one of the player's mine slots
function PlayerData.MineRate(player, key, index)
	local data = profiles[player]
	return data and mineRate(player, data, key, index) or 0
end

PlayerData.GoldenSlot = GOLDEN_SLOT
PlayerData.SlotActive = slotActive

-- Your plot's saved info: { Slots, Unlocked, SpeedLevel, Stored }
function PlayerData.GetPlot(player)
	local data = profiles[player]
	return data and data.Plot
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

-- Gives coins for a Robux purchase exactly once, and saves right away.
-- Returns true when the purchase has been given (now or before), false to have Roblox try again later.
function PlayerData.GrantPurchase(player, receiptId, coins)
	local data = profiles[player]
	if not data then
		return false
	end
	if data.Receipts[receiptId] then
		return true -- already given
	end
	data.Receipts[receiptId] = os.time()
	-- keep only recent receipts so the save doesn't grow forever
	local count, oldestId, oldestTime = 0, nil, math.huge
	for id, time in data.Receipts do
		count += 1
		if time < oldestTime then
			oldestId, oldestTime = id, time
		end
	end
	if count > 50 and oldestId then
		data.Receipts[oldestId] = nil
	end
	data.Coins += coins
	updateStats(player, data)
	if save(player) then
		return true
	end
	if not canSave[player] and RunService:IsStudio() then
		return true -- a Studio test with saving off: give the coins anyway so you can try it
	end
	-- couldn't save: undo, and Roblox will try again later
	data.Coins -= coins
	data.Receipts[receiptId] = nil
	updateStats(player, data)
	return false
end

function PlayerData.Save(player)
	save(player)
end

-- Admin /reset: wipes everything back to a brand-new save and saves it. Keeps the list of Robux
-- purchases already given, and the Starter Bundle claim, so those can't be handed out twice.
-- The caller kicks the player afterwards so the plot, pets and menus rebuild from scratch.
function PlayerData.Reset(player)
	local old = profiles[player]
	if not old then
		return false
	end
	local fresh = newData()
	fresh.Receipts = old.Receipts
	fresh.StarterClaimed = old.StarterClaimed
	fresh.LastOnline = os.time() -- no offline earnings on the fresh save
	profiles[player] = fresh
	canSave[player] = true
	offlineReports[player] = nil
	return save(player)
end

function PlayerData.SaveAndRelease(player)
	save(player)
	profiles[player] = nil
	canSave[player] = nil
	offlineReports[player] = nil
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

-- Recalculates coins per second (e.g. after buying Double Coins).
-- Gives a pet. Returns its Uid, or nil if they already have PetData.MaxPets.
function PlayerData.AddPet(player, id)
	local data = profiles[player]
	if not data or not PetData.ById[id] or #data.Pets >= PetData.MaxPets then
		return nil
	end
	local uid = data.NextPetUid
	data.NextPetUid += 1
	table.insert(data.Pets, { Id = id, Uid = uid })
	data.PetsSeen[id] = true
	return uid
end

-- Takes a pet away (sold). Returns its id, or nil.
function PlayerData.RemovePet(player, uid)
	local data = profiles[player]
	if not data then
		return nil
	end
	for i, pet in data.Pets do
		if pet.Uid == uid then
			table.remove(data.Pets, i)
			if data.EquippedPet == uid then
				data.EquippedPet = 0
				updateRocks(player, data)
			end
			return pet.Id
		end
	end
	return nil
end

-- Equips a pet (0 = unequip). Returns true if it worked.
function PlayerData.EquipPet(player, uid)
	local data = profiles[player]
	if not data then
		return false
	end
	if uid ~= 0 then
		local found = false
		for _, pet in data.Pets do
			found = found or pet.Uid == uid
		end
		if not found then
			return false
		end
	end
	data.EquippedPet = uid
	updateRocks(player, data)
	return true
end

-- The id of the equipped pet, or nil
function PlayerData.EquippedPetId(player)
	local data = profiles[player]
	if not data then
		return nil
	end
	for _, pet in data.Pets do
		if pet.Uid == data.EquippedPet then
			return pet.Id
		end
	end
	return nil
end

function PlayerData.RefreshIncome(player)
	local data = profiles[player]
	if data then
		updateRocks(player, data)
	end
end

-- Coins for a reward: `coins`, or `incomeSeconds` worth of the player's income if that's more.
function PlayerData.ScaledReward(player, coins, incomeSeconds)
	local income = player:GetAttribute("Income") or 0
	return math.max(coins or 0, math.floor(income * (incomeSeconds or 0)))
end

-- The new-player tutorial (client/Tutorial.luau): "Get" -> true if they should see it; "Done" when finished or skipped
Remotes.Tutorial.OnServerInvoke = function(player, action)
	local data = PlayerData.WaitFor(player)
	if not data then
		return false
	end
	if action == "Done" then
		data.TutorialDone = true
		return true
	end
	return not data.TutorialDone
end

Remotes.GetInventory.OnServerInvoke = function(player)
	local data = PlayerData.WaitFor(player)
	if not data then
		return {}, {}
	end
	return data.Rocks, data.Discovered
end

return PlayerData
