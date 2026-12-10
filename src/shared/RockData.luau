-- Every rarity and every rock character in the game.
-- To add a new rock, add a line to RockData.Rocks with a unique Id.
local RockData = {}

-- Weight = how likely it is (they add up to 100, so Weight is the % chance).
-- Income = coins per second for each rock of this rarity you own.
RockData.Rarities = {
	{ Name = "Common", Weight = 60, Income = 1, Color = Color3.fromRGB(190, 190, 190) },
	{ Name = "Uncommon", Weight = 25, Income = 3, Color = Color3.fromRGB(90, 210, 90) },
	{ Name = "Rare", Weight = 10, Income = 8, Color = Color3.fromRGB(70, 150, 255) },
	{ Name = "Epic", Weight = 4, Income = 25, Color = Color3.fromRGB(180, 90, 255) },
	{ Name = "Legendary", Weight = 0.9, Income = 80, Color = Color3.fromRGB(255, 195, 40) },
	{ Name = "Mythic", Weight = 0.1, Income = 300, Color = Color3.fromRGB(255, 70, 150) },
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

-- Mutations from the Mutation Station. Chance is the % chance of getting that mutation;
-- whatever is left over is the chance of no mutation.
RockData.Mutations = {
	{ Name = "Golden", Chance = 35, Multiplier = 3, Color = Color3.fromRGB(255, 205, 50) },
	{ Name = "Rainbow", Chance = 10, Multiplier = 10, Color = Color3.fromRGB(255, 120, 220) },
}

-- Lookup tables, built from the lists above
RockData.ById = {}
RockData.RarityByName = {}
RockData.MutationByName = {}

for order, rarity in ipairs(RockData.Rarities) do
	rarity.Order = order -- higher = rarer
	RockData.RarityByName[rarity.Name] = rarity
end
for _, rock in ipairs(RockData.Rocks) do
	RockData.ById[rock.Id] = rock
end
for _, mutation in ipairs(RockData.Mutations) do
	RockData.MutationByName[mutation.Name] = mutation
end

-- Inventory keys are a rock Id, plus "@Mutation" for mutated rocks: "MossyMo" or "MossyMo@Golden".
function RockData.MakeKey(rockId, mutationName)
	if mutationName then
		return rockId .. "@" .. mutationName
	end
	return rockId
end

-- Returns rock info, mutation info (or nil) for an inventory key.
function RockData.Parse(key)
	local rockId, mutationName = string.match(key, "^([^@]+)@?(.*)$")
	local rock = RockData.ById[rockId or key]
	local mutation = mutationName ~= "" and RockData.MutationByName[mutationName] or nil
	return rock, mutation
end

function RockData.GetRarity(key)
	local rock = RockData.Parse(key)
	return rock and RockData.RarityByName[rock.Rarity]
end

-- Coins per second for one rock with this key.
function RockData.GetIncome(key)
	local rock, mutation = RockData.Parse(key)
	if not rock then
		return 0
	end
	return RockData.RarityByName[rock.Rarity].Income * (mutation and mutation.Multiplier or 1)
end

-- "Golden Mossy Mo"
function RockData.GetDisplayName(key)
	local rock, mutation = RockData.Parse(key)
	if not rock then
		return "???"
	end
	return mutation and (mutation.Name .. " " .. rock.Name) or rock.Name
end

-- Which rocks earn coins: only your best `slots` rocks count.
-- Returns total income and a table of { [key] = how many of that key are earning }.
function RockData.GetEarning(rocks, slots)
	local units = {}
	for key, count in rocks do
		local income = RockData.GetIncome(key)
		if income > 0 then
			for _ = 1, math.min(count, slots) do
				table.insert(units, { key = key, income = income })
			end
		end
	end
	table.sort(units, function(a, b)
		return a.income > b.income
	end)

	local total, earning = 0, {}
	for i = 1, math.min(slots, #units) do
		local unit = units[i]
		total += unit.income
		earning[unit.key] = (earning[unit.key] or 0) + 1
	end
	return total, earning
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
