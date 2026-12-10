-- Game settings. Change these numbers to tune the game.
return {
	GameName = "Roll a Rock",

	-- Coins
	StartingCoins = 250, -- enough for a few rolls and the 2nd mine slot right away

	-- The big stud look on the grass and floors: upload assets/StudTile.png to Roblox and put its
	-- image ID number here (0 = Roblox's small built-in studs instead)
	StudTexture = 104937861276089,

	-- The middle of the map: a plaza with the rollers and Mutation Station in a circle around a
	-- fountain, and the player plots in a ring around that.
	HubCenter = Vector3.new(0, 0, -20),

	-- Sell Station: you get back this much of what the rock's roller costs per roll (0.5 = half)
	SellFraction = 0.3,
	MutatedSellFraction = 0.45, -- mutated rocks (Golden, weather mutations...) get back more

	-- Rock Rollers, cheapest first. Weights are the % chance of each rarity (leave a rarity out for 0%).
	Rollers = {
		-- Each roller has its own rocks (see RockData.Rocks). Weights are the % chance of each rarity.
		{
			Name = "Rock Roller",
			Cost = 50,
			Color = Color3.fromRGB(255, 195, 40),
			Weights = { Common = 65, Uncommon = 25, Rare = 8, Epic = 2 },
		},
		{
			Name = "Shiny Roller",
			Cost = 5000,
			Color = Color3.fromRGB(70, 200, 255),
			Weights = { Common = 55, Uncommon = 28, Rare = 12, Epic = 5 },
		},
		{
			Name = "Crystal Roller",
			Cost = 200000,
			Color = Color3.fromRGB(180, 90, 255),
			Weights = { Common = 50, Uncommon = 28, Rare = 13, Epic = 6, Legendary = 3 },
		},
		{
			Name = "Cosmic Roller",
			Cost = 10000000,
			Color = Color3.fromRGB(255, 70, 150),
			Weights = { Common = 45, Uncommon = 28, Rare = 15, Epic = 8, Legendary = 3.5, Mythic = 0.5 },
		},
	},

	-- Race
	RaceInterval = 15 * 60, -- seconds between races (15 minutes)
	FirstRaceDelay = 15 * 60, -- seconds until the first race after the server starts (15 minutes)
	RaceCountdown = 5, -- "5, 4, 3, 2, 1, GO!"
	RaceTimeLimit = 20, -- seconds to reach the bottom; anyone who hasn't finished by then gets no coins
	RaceRewards = { 500, 250, 100 }, -- coins for 1st, 2nd, 3rd
	FinishReward = 25, -- coins for everyone else who reaches the bottom

	-- Roll / mutation reveal animation
	RevealShakeTime = 1.5, -- seconds of suspense before the rock is revealed
	RevealLockTime = 3.5, -- seconds before you can roll or mutate again (about as long as the whole animation)
	RevealExtraTime = { 0, 0.4, 0.8, 1.3 }, -- extra suspense for each roller (pricier = longer, fancier reveal)

	-- Mutation Station: how many of the same rock you put in to get one back
	-- (the mutation chances are in RockData.Mutations)
	MutationCost = 5,

	-- Rewards below that say "or N seconds of income" give whichever is bigger, so they stay
	-- worth grabbing as you get richer.

	-- Night event: every so often the sky goes dark and shiny pebbles come out
	Night = {
		Interval = 10 * 60, -- seconds from one nightfall to the next (10 minutes)
		Duration = 3 * 60, -- how long each night lasts (3 minutes)
		FirstDelay = 90, -- seconds until the first night after the server starts
		FadeTime = 5, -- seconds for the sky to go dark / light again
	},

	-- Plots: every player gets their own plot (and spawns there). Rocks ONLY earn coins while
	-- they're mining in a mine slot: its coins/sec x the drill speed. Walk onto the Collect pad
	-- to grab the coins. The first slot is free; each one after that costs more.
	Plots = {
		Count = 8, -- how many plots are on the map (set the game's Max Players to this)
		SlotUnlockCosts = { 0, 50, 250, 1500, 10000, 75000, 500000, 3000000, 20000000, 150000000 }, -- slot 1 is free
		SpeedPerLevel = 0.2, -- each Drill Speed level mines 20% more
		MaxSpeedLevel = 30,
		SpeedBaseCost = 1000, -- cost of the first Drill Speed upgrade
		SpeedCostGrowth = 1.85, -- each upgrade costs this many times more than the last
	},

	-- Weather sounds: paste Roblox audio IDs here (from the Creator Store) to hear rain and thunder.
	-- 0 = no sound.
	WeatherSounds = { Rain = 1516791621, Thunder = 130457325001606, Wind = 93035214379043 },

	-- Weather: every so often it rains, snows, storms or (rarely) stars fall from the sky.
	-- While it's happening, every roll has MutationChance % to come out with that
	-- weather's exclusive mutation (multipliers are in RockData.WeatherMutations).
	Weather = {
		Interval = 8 * 60, -- seconds from the start of one weather to the next (8 minutes)
		Duration = 60, -- how long each weather lasts (1 minute)
		FirstDelay = 5 * 60, -- seconds until the first weather after the server starts
		Kinds = {
			{ Name = "Rain", Chance = 40, Mutation = "Dewdrop", MutationChance = 1 },
			{ Name = "Snow", Chance = 30, Mutation = "Frosty", MutationChance = 1 },
			{ Name = "Thunderstorm", Chance = 20, Mutation = "Electric", MutationChance = 1 },
			{ Name = "Starfall", Chance = 10, Mutation = "Starstruck", MutationChance = 1 },
		},
	},

	-- Shiny pebble hunt (pebbles only appear at night, and fade away at sunrise)
	Pebbles = {
		MaxOnMap = 15,
		SpawnEvery = 4, -- seconds
		Lifetime = 120, -- seconds before an uncollected pebble vanishes
		Kinds = {
			{ Name = "Shiny Pebble", Chance = 80, Coins = 15, IncomeSeconds = 4, Color = Color3.fromRGB(120, 220, 255), Size = 2 },
			{ Name = "Shiny Gem", Chance = 17, Coins = 60, IncomeSeconds = 15, Color = Color3.fromRGB(255, 110, 200), Size = 2.4 },
			{ Name = "Golden Nugget", Chance = 3, Coins = 300, IncomeSeconds = 60, Color = Color3.fromRGB(255, 205, 50), Size = 2.8 },
		},
	},

	-- Playtime gifts: unlock after this many minutes in the game (resets when you rejoin).
	-- A gift gives coins, or a free roll from Config.Rollers[FreeRoll].
	PlaytimeGifts = {
		{ Minutes = 5, Coins = 200, IncomeSeconds = 60 },
		{ Minutes = 15, Coins = 600, IncomeSeconds = 180 },
		{ Minutes = 30, FreeRoll = 2 },
		{ Minutes = 60, FreeRoll = 3 },
	},

	-- Daily quests: 3 new ones every day
	QuestReward = { Coins = 300, IncomeSeconds = 120 },
	QuestBonusFreeRoll = 3, -- finishing all 3 gives a free roll from this roller (3 = Crystal Roller)

	-- Rock Index: every complete row (all rocks of one rarity, in Normal, Golden or Rainbow)
	-- adds this % to your coins per second, forever
	IndexBonusPerRow = 5,

	-- Game passes. Create each pass on the Roblox website (Creator Hub > your game > Monetization > Passes),
	-- then paste its ID here. While an ID is 0, that pass shows "Coming soon".
	-- Prices are set on the website; the shop shows the real price automatically.
	Passes = {
		DoubleCoins = { Id = 2117052512, Name = "Double Coins", Icon = "x2", Color = Color3.fromRGB(255, 195, 50), Description = "Earn 2x coins from mining. Forever!", Tag = "MOST POPULAR" },
		AutoRoll = { Id = 2118012674, Name = "Auto Roll", Icon = "AUTO", Color = Color3.fromRGB(90, 170, 255), Description = "Press T at any roller and it keeps rolling for you." },
		Lucky = { Id = 2117064747, Name = "Lucky", Icon = "LUCK", Color = Color3.fromRGB(90, 210, 100), Description = "Rare, Epic, Legendary and Mythic rocks are 1.5x as likely.", Tag = "RARE ROCKS" },
		ExtraSlot = { Id = 2118450682, Name = "Golden Mine Slot", Icon = "+1", Color = Color3.fromRGB(255, 170, 60), Description = "An extra mine slot on your plot that mines 25% faster." },
		StarterBundle = { Id = 2117538715, Name = "Starter Bundle", Icon = "GIFT", Color = Color3.fromRGB(255, 110, 170), Description = "15,000 coins and 3 free Shiny Roller rolls. One time!", Tag = "STARTER DEAL" },
	},
	-- Tag = a ribbon on the shop card (like "BEST VALUE"); leave it out for none
	PassOrder = { "StarterBundle", "DoubleCoins", "AutoRoll", "Lucky", "ExtraSlot" }, -- order in the shop

	LuckyMultiplier = 1.5, -- Lucky pass: Rare and rarer rocks are this many times as likely
	ExtraSlotBonus = 1.25, -- Golden Mine Slot mines this much faster than a normal slot
	StarterBundle = { Coins = 15000, FreeRolls = 3, Roller = 2 }, -- what the Starter Bundle gives (once)

	-- Daily rewards: claim one a day. Claim on back-to-back days to move along the streak;
	-- miss a day and it starts over at day 1. After day 7 it loops back to day 1.
	-- Coins = at least this many, or IncomeSeconds worth of your mining if that's more.
	-- FreeRoll = a free roll from that roller (1 = Rock, 2 = Shiny, 3 = Crystal, 4 = Cosmic).
	DailyRewards = {
		{ Coins = 500, IncomeSeconds = 300 },
		{ Coins = 1000, IncomeSeconds = 600 },
		{ FreeRoll = 2 },
		{ Coins = 3000, IncomeSeconds = 1800 },
		{ FreeRoll = 3 },
		{ Coins = 10000, IncomeSeconds = 3600 },
		{ FreeRoll = 4, Coins = 20000, IncomeSeconds = 7200 },
	},

	-- Coin packs (Developer Products: can be bought again and again). Create each one on the Roblox website
	-- (Creator Hub > your game > Monetization > Developer Products) and paste its ID here.
	-- A pack gives Minutes worth of your current mining income, or Min coins if that's more,
	-- so packs stay worth buying as you get richer.
	CoinPacks = {
		{ Id = 3742305333, Name = "Pouch of Coins", Minutes = 10, Min = 1000 },
		{ Id = 3742413778, Name = "Bag of Coins", Minutes = 30, Min = 4000 },
		{ Id = 3742413970, Name = "Chest of Coins", Minutes = 90, Min = 15000, Tag = "POPULAR" },
		{ Id = 3742414320, Name = "Minecart of Coins", Minutes = 240, Min = 50000 },
		{ Id = 3742414534, Name = "Vault of Coins", Minutes = 720, Min = 200000, Tag = "BEST VALUE" },
	},

	-- Offline earnings: while you're away your rocks keep mining at this fraction of their normal speed,
	-- for up to MaxHours. The coins wait in your minecart when you come back.
	OfflineEarnings = { Rate = 0.5, MaxHours = 8 },

	-- Friend boost: +PerFriend % coins for each friend in the same server, up to Max %
	-- People who can use the /coins, /roll and /rock chat commands (the game's creator always can).
	-- Add UserIds here, e.g. { 12345678 }
	Admins = {},

	FriendBoost = { PerFriend = 5, Max = 50 },

	-- Music: Roblox audio IDs, played in order on repeat. Leave empty for no music.
	-- Find calm tracks in Studio: Toolbox > Audio, search "calm" or "peaceful".
	MusicIds = { 123478815876484, 9046864489, 92558930509566 },
	MusicVolume = 0.3,

	-- Map: builds the terrain, trees and mountains when the game starts (and removes the gray Baseplate)
	BuildMap = true,

	-- Saving (change the name to wipe everyone's saves)
	SaveKey = "RollARock_v2",
}
