-- Every rarity and every rock character in the game.
-- To add a new rock, add a line to RockData.Rocks with a unique Id.
local RockData = {}

-- Weight = how likely it is (they add up to 100, so Weight is the % chance).
-- Income = coins per second for each rock of this rarity you own.
RockData.Rarities = {
	{ Name = "Common", Weight = 60, Income = 1, Color = Color3.fromRGB(190, 190, 190) },
	{ Name = "Uncommon", Weight = 25, Income = 4, Color = Color3.fromRGB(90, 210, 90) },
	{ Name = "Rare", Weight = 10, Income = 15, Color = Color3.fromRGB(70, 150, 255) },
	{ Name = "Epic", Weight = 4, Income = 50, Color = Color3.fromRGB(180, 90, 255) },
	{ Name = "Legendary", Weight = 0.9, Income = 200, Color = Color3.fromRGB(255, 195, 40) },
	{ Name = "Mythic", Weight = 0.1, Income = 1000, Color = Color3.fromRGB(255, 70, 150) },
}

RockData.Rocks = {
	-- Common
	{ Id = "PebblePete", Name = "Pebble Pete", Rarity = "Common", Color = Color3.fromRGB(140, 140, 145), Material = Enum.Material.Slate },
	{ Id = "GravelGary", Name = "Gravel Gary", Rarity = "Common", Color = Color3.fromRGB(125, 112, 100), Material = Enum.Material.Pebble },
	{ Id = "CobbleCarl", Name = "Cobble Carl", Rarity = "Common", Color = Color3.fromRGB(165, 160, 150), Material = Enum.Material.Cobblestone },
	-- Uncommon
	{ Id = "MossyMo", Name = "Mossy Mo", Rarity = "Uncommon", Color = Color3.fromRGB(95, 140, 80), Material = Enum.Material.Slate },
	{ Id = "SandySue", Name = "Sandy Sue", Rarity = "Uncommon", Color = Color3.fromRGB(225, 200, 145), Material = Enum.Material.Sandstone },
	-- Rare
	{ Id = "RiverRex", Name = "River Rex", Rarity = "Rare", Color = Color3.fromRGB(85, 120, 150), Material = Enum.Material.Slate },
	{ Id = "CrystalCleo", Name = "Crystal Cleo", Rarity = "Rare", Color = Color3.fromRGB(140, 210, 255), Material = Enum.Material.Ice },
	-- Epic
	{ Id = "AmethystAmy", Name = "Amethyst Amy", Rarity = "Epic", Color = Color3.fromRGB(155, 90, 215), Material = Enum.Material.Marble },
	{ Id = "LavaLarry", Name = "Lava Larry", Rarity = "Epic", Color = Color3.fromRGB(255, 105, 30), Material = Enum.Material.CrackedLava },
	-- Legendary
	{ Id = "GoldieNugget", Name = "Goldie Nugget", Rarity = "Legendary", Color = Color3.fromRGB(255, 200, 50), Material = Enum.Material.Foil, Reflectance = 0.2 },
	{ Id = "MeteorMax", Name = "Meteor Max", Rarity = "Legendary", Color = Color3.fromRGB(70, 45, 75), Material = Enum.Material.Basalt },
	-- Mythic
	{ Id = "DiamondDuke", Name = "Diamond Duke", Rarity = "Mythic", Color = Color3.fromRGB(200, 240, 255), Material = Enum.Material.Glass, Transparency = 0.25, Reflectance = 0.3 },
}

-- Lookup tables, built from the lists above
RockData.ById = {}
RockData.RarityByName = {}

for order, rarity in ipairs(RockData.Rarities) do
	rarity.Order = order -- higher = rarer
	RockData.RarityByName[rarity.Name] = rarity
end
for _, rock in ipairs(RockData.Rocks) do
	RockData.ById[rock.Id] = rock
end

function RockData.GetRarity(rockId)
	local rock = RockData.ById[rockId]
	return rock and RockData.RarityByName[rock.Rarity]
end

function RockData.GetIncome(rockId)
	local rarity = RockData.GetRarity(rockId)
	return rarity and rarity.Income or 0
end

-- Picks a rarity by weight, then a random rock of that rarity.
-- `weights` is optional: { Common = 60, Rare = 10, ... }. Without it, each rarity's own Weight is used.
function RockData.RollRandom(rng, weights)
	local function weightOf(rarity)
		if weights then
			return weights[rarity.Name] or 0
		end
		return rarity.Weight
	end

	local total = 0
	for _, rarity in ipairs(RockData.Rarities) do
		total += weightOf(rarity)
	end

	local pick = rng:NextNumber() * total
	local chosen = nil
	for _, rarity in ipairs(RockData.Rarities) do
		local weight = weightOf(rarity)
		if weight > 0 then
			chosen = rarity -- remembers the last possible rarity, in case of rounding
			pick -= weight
			if pick <= 0 then
				break
			end
		end
	end

	local options = {}
	for _, rock in ipairs(RockData.Rocks) do
		if rock.Rarity == chosen.Name then
			table.insert(options, rock)
		end
	end
	return options[rng:NextInteger(1, #options)]
end

return RockData
