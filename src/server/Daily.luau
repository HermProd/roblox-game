-- Daily rewards: one claim per day (days change at midnight UTC), on a 7-day streak (Config.DailyRewards).
-- Claim on back-to-back days to move along; miss a day and it starts over at day 1.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local Daily = {}

local freeRollHandler = nil -- set by Main (RollMachine.FreeRoll)
function Daily.SetFreeRollHandler(handler)
	freeRollHandler = handler
end

local function today()
	return os.time() // 86400
end

local function formatNumber(n)
	local withCommas = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return withCommas
end

-- Which day of the streak (1-7) the next claim is, and whether it can be claimed now.
-- (If today's is already claimed, the day returned is tomorrow's.)
local function status(data)
	local daily = data.Daily
	local day = today()
	local count = #Config.DailyRewards
	if daily.LastDay >= day then
		return daily.Streak % count + 1, false -- already claimed today
	end
	if daily.LastDay == day - 1 then
		return daily.Streak % count + 1, true -- claimed yesterday: the streak goes on
	end
	return 1, true -- first time, or missed a day: start over
end

-- What a reward is worth for this player right now, as text
local function rewardText(player, reward)
	local parts = {}
	if reward.Coins then
		table.insert(parts, formatNumber(PlayerData.ScaledReward(player, reward.Coins, reward.IncomeSeconds)) .. " coins")
	end
	if reward.FreeRoll then
		table.insert(parts, "Free " .. Config.Rollers[reward.FreeRoll].Name .. " roll")
	end
	return table.concat(parts, " + ")
end

local function describe(player, data)
	local nextDay, canClaim = status(data)
	local rewards = {}
	for i, reward in Config.DailyRewards do
		rewards[i] = rewardText(player, reward)
	end
	return {
		Day = nextDay,
		CanClaim = canClaim,
		Streak = data.Daily.Streak,
		NextClaimTime = (today() + 1) * 86400, -- when tomorrow starts (server clock, seconds)
		Rewards = rewards,
	}
end

Remotes.GetDaily.OnServerInvoke = function(player)
	local data = PlayerData.WaitFor(player)
	return data and describe(player, data) or nil
end

Remotes.ClaimDaily.OnServerInvoke = function(player)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	local nextDay, canClaim = status(data)
	if not canClaim then
		return describe(player, data)
	end
	local reward = Config.DailyRewards[nextDay]
	data.Daily.Streak = nextDay
	data.Daily.LastDay = today()
	if reward.Coins then
		PlayerData.AddCoins(player, PlayerData.ScaledReward(player, reward.Coins, reward.IncomeSeconds))
	end
	if reward.FreeRoll and freeRollHandler then
		task.spawn(freeRollHandler, player, reward.FreeRoll)
	end
	Remotes.Toast:FireClient(player, "Day " .. nextDay .. " reward: " .. rewardText(player, reward) .. "!", Color3.fromRGB(255, 215, 90))
	PlayerData.Save(player)
	return describe(player, data)
end

return Daily
