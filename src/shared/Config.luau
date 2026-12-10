-- Game settings. Change these numbers to tune the game.
return {
	GameName = "Roll a Rock",

	-- Coins
	StartingCoins = 50,

	-- Only your best rocks earn coins. This keeps progress from speeding up out of control.
	EarningSlots = 8,

	-- Rock Rollers, cheapest first. Weights are the % chance of each rarity (leave a rarity out for 0%).
	Rollers = {
		{
			Name = "Rock Roller",
			Cost = 50,
			Color = Color3.fromRGB(255, 195, 40),
			Weights = { Common = 60, Uncommon = 25, Rare = 10, Epic = 4, Legendary = 0.9, Mythic = 0.1 },
		},
		{
			Name = "Shiny Roller",
			Cost = 2000,
			Color = Color3.fromRGB(70, 200, 255),
			Weights = { Uncommon = 55, Rare = 30, Epic = 11, Legendary = 3.5, Mythic = 0.5 },
		},
		{
			Name = "Crystal Roller",
			Cost = 40000,
			Color = Color3.fromRGB(180, 90, 255),
			Weights = { Rare = 55, Epic = 32, Legendary = 11, Mythic = 2 },
		},
		{
			Name = "Cosmic Roller",
			Cost = 500000,
			Color = Color3.fromRGB(255, 70, 150),
			Weights = { Epic = 55, Legendary = 38, Mythic = 7 },
		},
	},

	-- Race
	RaceInterval = 15 * 60, -- seconds between races (15 minutes)
	FirstRaceDelay = 60, -- seconds until the first race after the server starts (short so you can test it)
	RaceCountdown = 5, -- "5, 4, 3, 2, 1, GO!"
	RaceTimeLimit = 60, -- seconds before the race ends even if not everyone finished
	RaceRewards = { 500, 250, 100 }, -- coins for 1st, 2nd, 3rd
	FinishReward = 25, -- coins for everyone else who reaches the bottom

	-- Roll / mutation reveal animation
	RevealShakeTime = 1.5, -- seconds of suspense before the rock is revealed
	RevealLockTime = 3.5, -- seconds before you can roll or mutate again (about as long as the whole animation)

	-- Mutation Station: how many of the same rock you put in to get one back
	-- (the mutation chances are in RockData.Mutations)
	MutationCost = 5,

	-- Music: Roblox audio IDs, played in order on repeat. Leave empty for no music.
	-- Find calm tracks in Studio: Toolbox > Audio, search "calm" or "peaceful".
	MusicIds = {},
	MusicVolume = 0.3,

	-- Map: builds the terrain, trees and mountains when the game starts (and removes the gray Baseplate)
	BuildMap = true,

	-- Saving (change the name to wipe everyone's saves)
	SaveKey = "RollARock_v2",
}
