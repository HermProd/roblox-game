-- Daily quests (3 a day, plus a bonus for finishing all 3) and playtime gifts.
-- Other scripts report progress with Quests.Increment(player, "Roll", 1) etc.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local Quests = {}

local function plural(n, one, many)
	return n == 1 and one or (n .. " " .. many)
end

-- Every kind of quest. Each day, 3 different ones are picked for each player.
local QUEST_TYPES = {
	{ Id = "Roll", Goals = { 10, 15, 20 }, Text = function(n) return "Roll " .. n .. " rocks" end },
	{ Id = "RollRare", Goals = { 1, 2 }, Text = function(n) return "Roll " .. plural(n, "a Rare or better rock", "Rare or better rocks") end },
	{ Id = "Mutate", Goals = { 1, 2, 3 }, Text = function(n) return "Mutate " .. plural(n, "a rock", "rocks") end },
	{ Id = "Pebble", Goals = { 15, 25, 40 }, Text = function(n) return "Collect " .. n .. " shiny pebbles" end },
	{ Id = "RaceFinish", Goals = { 1 }, Text = function() return "Finish a Rock Race" end },
	{ Id = "RaceTop3", Goals = { 1 }, Text = function() return "Place top 3 in a Rock Race" end },
}
local TYPE_BY_ID = {}
for _, questType in QUEST_TYPES do
	TYPE_BY_ID[questType.Id] = questType
end

local sessionStart = {} -- [player] = os.time() when they joined
local giftsClaimed = {} -- [player] = { [giftIndex] = true }
local freeRollHandler = nil

local function formatNumber(n)
	local withCommas = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return withCommas
end

local function today()
	return math.floor(os.time() / 86400) -- changes at midnight UTC
end

-- Makes sure the player has today's quests, picking new ones if the day changed.
local function getToday(player, data)
	local q = data.Quests
	if type(q) == "table" and q.Day == today() and type(q.List) == "table" then
		return q
	end
	local rng = Random.new(today() * 7919 + player.UserId % 100000)
	local pool = table.clone(QUEST_TYPES)
	local list = {}
	for _ = 1, 3 do
		local questType = table.remove(pool, rng:NextInteger(1, #pool))
		table.insert(list, {
			Type = questType.Id,
			Goal = questType.Goals[rng:NextInteger(1, #questType.Goals)],
			Progress = 0,
			Claimed = false,
		})
	end
	data.Quests = { Day = today(), List = list, BonusClaimed = false }
	return data.Quests
end

local function giftText(gift)
	if gift.FreeRoll then
		return "Free " .. Config.Rollers[gift.FreeRoll].Name .. " roll"
	end
	return nil -- coins: filled in per player
end

-- Everything the sidebar needs to show
local function buildState(player)
	local data = PlayerData.Get(player)
	if not data or not sessionStart[player] then
		return nil
	end
	local q = getToday(player, data)
	local questReward = PlayerData.ScaledReward(player, Config.QuestReward.Coins, Config.QuestReward.IncomeSeconds)

	local quests = {}
	for _, quest in q.List do
		local questType = TYPE_BY_ID[quest.Type]
		table.insert(quests, {
			Text = questType and questType.Text(quest.Goal) or "?",
			Progress = math.min(quest.Progress, quest.Goal),
			Goal = quest.Goal,
			Claimed = quest.Claimed,
			Reward = "+" .. formatNumber(questReward) .. " coins",
		})
	end

	local gifts = {}
	for i, gift in Config.PlaytimeGifts do
		table.insert(gifts, {
			UnlockAt = sessionStart[player] + gift.Minutes * 60,
			Claimed = giftsClaimed[player][i] == true,
			Reward = giftText(gift) or ("+" .. formatNumber(PlayerData.ScaledReward(player, gift.Coins, gift.IncomeSeconds)) .. " coins"),
		})
	end

	return {
		Quests = quests,
		BonusClaimed = q.BonusClaimed,
		BonusReward = "Free " .. Config.Rollers[Config.QuestBonusFreeRoll].Name .. " roll",
		ResetAt = (today() + 1) * 86400,
		Gifts = gifts,
	}
end

function Quests.Sync(player)
	local state = buildState(player)
	if state then
		Remotes.SidebarUpdate:FireClient(player, state)
	end
end

-- RollMachine gives us a function that does a free roll (avoids the two files requiring each other).
function Quests.SetFreeRollHandler(handler)
	freeRollHandler = handler
end

function Quests.Init(player)
	sessionStart[player] = os.time()
	giftsClaimed[player] = {}
	Quests.Sync(player)
end

function Quests.Increment(player, questTypeId, amount)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local changed = false
	for _, quest in getToday(player, data).List do
		if quest.Type == questTypeId and not quest.Claimed and quest.Progress < quest.Goal then
			quest.Progress = math.min(quest.Goal, quest.Progress + (amount or 1))
			changed = true
		end
	end
	if changed then
		Quests.Sync(player)
	end
end

local function giveCoins(player, amount)
	PlayerData.AddCoins(player, amount)
	Remotes.Toast:FireClient(player, "+" .. formatNumber(amount) .. " coins!", Color3.fromRGB(255, 210, 70))
end

local function claim(player, kind, index)
	local data = PlayerData.Get(player)
	if not data or not sessionStart[player] then
		return false
	end
	local q = getToday(player, data)

	if kind == "Quest" then
		local quest = q.List[index]
		if not quest or quest.Claimed or quest.Progress < quest.Goal then
			return false
		end
		quest.Claimed = true
		giveCoins(player, PlayerData.ScaledReward(player, Config.QuestReward.Coins, Config.QuestReward.IncomeSeconds))
		return true
	elseif kind == "Bonus" then
		if q.BonusClaimed then
			return false
		end
		for _, quest in q.List do
			if not quest.Claimed then
				return false
			end
		end
		q.BonusClaimed = true
		if freeRollHandler then
			freeRollHandler(player, Config.QuestBonusFreeRoll)
		end
		return true
	elseif kind == "Gift" then
		local gift = Config.PlaytimeGifts[index]
		if not gift or giftsClaimed[player][index] or os.time() < sessionStart[player] + gift.Minutes * 60 then
			return false
		end
		giftsClaimed[player][index] = true
		if gift.FreeRoll then
			if freeRollHandler then
				freeRollHandler(player, gift.FreeRoll)
			end
		else
			giveCoins(player, PlayerData.ScaledReward(player, gift.Coins, gift.IncomeSeconds))
		end
		return true
	end
	return false
end

Remotes.Claim.OnServerInvoke = function(player, kind, index)
	if type(kind) ~= "string" or type(index) ~= "number" then
		return false
	end
	local ok = claim(player, kind, index)
	Quests.Sync(player)
	return ok
end

Remotes.GetSidebar.OnServerInvoke = function(player)
	PlayerData.WaitFor(player)
	local waited = 0
	while not sessionStart[player] and player.Parent and waited < 10 do
		waited += task.wait(0.2)
	end
	return buildState(player)
end

Players.PlayerRemoving:Connect(function(player)
	sessionStart[player] = nil
	giftsClaimed[player] = nil
end)

return Quests
