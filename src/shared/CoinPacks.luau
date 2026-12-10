-- How many coins a coin pack gives (used by the server when you buy, and the shop to show the amount).
-- A pack is Minutes worth of your mining income (the "Income" attribute), or its Min, whichever is more.
local CoinPacks = {}

function CoinPacks.Amount(pack, income)
	return math.max(pack.Min, math.floor((income or 0) * pack.Minutes * 60))
end

return CoinPacks
