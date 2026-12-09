-- Game settings. Change these numbers to tune the game.
return {
	GameName = "Roll a Rock",

	-- Coins
	StartingCoins = 25,
	RollCost = 10,

	-- Race
	RaceInterval = 15 * 60, -- seconds between races (15 minutes)
	FirstRaceDelay = 60, -- seconds until the first race after the server starts (short so you can test it)
	RaceCountdown = 5, -- "5, 4, 3, 2, 1, GO!"
	RaceTimeLimit = 60, -- seconds before the race ends even if not everyone finished
	RaceRewards = { 1000, 500, 250 }, -- coins for 1st, 2nd, 3rd
	FinishReward = 50, -- coins for everyone else who reaches the bottom

	-- Saving (change the name to wipe everyone's saves)
	SaveKey = "RollARock_v1",
}
