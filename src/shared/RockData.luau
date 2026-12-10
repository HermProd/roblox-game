-- Every rarity and every rock character in the game.
-- To add a new rock, add a line to RockData.Rocks with a unique Id.
local RockData = {}

-- Weight = how likely it is (they add up to 100, so Weight is the % chance).
-- Income = coins per second for a rock of this rarity (times its roller's multiplier, below).
RockData.Rarities = {
	{ Name = "Common", Weight = 60, Income = 1, Color = Color3.fromRGB(190, 190, 190) },
	{ Name = "Uncommon", Weight = 25, Income = 3, Color = Color3.fromRGB(90, 210, 90) },
	{ Name = "Rare", Weight = 10, Income = 8, Color = Color3.fromRGB(70, 150, 255) },
	{ Name = "Epic", Weight = 4, Income = 25, Color = Color3.fromRGB(180, 90, 255) },
	{ Name = "Legendary", Weight = 0.9, Income = 80, Color = Color3.fromRGB(255, 195, 40) },
	{ Name = "Mythic", Weight = 0.1, Income = 300, Color = Color3.fromRGB(255, 70, 150) },
}

-- Every roller has its own rocks: Roller = which roller (1 = Rock Roller ... 4 = Cosmic Roller,
-- same order as Config.Rollers). No rock comes from two rollers.
-- A rock earns its rarity's Income times its roller's multiplier below, so a Common from
-- a fancier roller earns more than a Common from a cheaper one.
RockData.RollerMultipliers = { 1, 5, 25, 125 }

-- Accessory = the little extra each character wears (built in server/RockModel.luau)
RockData.Rocks = {
	------------------------------------------------ Rock Roller
	{ Id = "PebblePete", Name = "Pebble Pete", Roller = 1, Rarity = "Common", Color = Color3.fromRGB(140, 140, 145), Material = Enum.Material.Slate, Accessory = "Sprout" },
	{ Id = "GravelGary", Name = "Gravel Gary", Roller = 1, Rarity = "Common", Color = Color3.fromRGB(125, 112, 100), Material = Enum.Material.Pebble, Accessory = "Mustache" },
	{ Id = "CobbleCarl", Name = "Cobble Carl", Roller = 1, Rarity = "Uncommon", Color = Color3.fromRGB(165, 160, 150), Material = Enum.Material.Cobblestone, Accessory = "Cap" },
	{ Id = "ClayClaire", Name = "Clay Claire", Roller = 1, Rarity = "Uncommon", Color = Color3.fromRGB(200, 120, 85), Material = Enum.Material.Sandstone, Accessory = "Leaf" },
	{ Id = "ChalkyCharlie", Name = "Chalky Charlie", Roller = 1, Rarity = "Rare", Color = Color3.fromRGB(235, 232, 220), Material = Enum.Material.Limestone, Accessory = "Glasses" },
	{ Id = "MossyMo", Name = "Mossy Mo", Roller = 1, Rarity = "Rare", Color = Color3.fromRGB(95, 140, 80), Material = Enum.Material.Slate, Accessory = "Moss" },
	{ Id = "TopHatTed", Name = "Top Hat Ted", Roller = 1, Rarity = "Epic", Color = Color3.fromRGB(95, 95, 105), Material = Enum.Material.Basalt, Accessory = "TopHat" },

	------------------------------------------------ Shiny Roller
	{ Id = "SandySue", Name = "Sandy Sue", Roller = 2, Rarity = "Common", Color = Color3.fromRGB(225, 200, 145), Material = Enum.Material.Sandstone, Accessory = "Bow" },
	{ Id = "SnowySam", Name = "Snowy Sam", Roller = 2, Rarity = "Common", Color = Color3.fromRGB(175, 185, 200), Material = Enum.Material.Slate, Accessory = "Snowcap" },
	{ Id = "RiverRex", Name = "River Rex", Roller = 2, Rarity = "Uncommon", Color = Color3.fromRGB(85, 120, 150), Material = Enum.Material.Slate, Accessory = "Fin" },
	{ Id = "CoralCora", Name = "Coral Cora", Roller = 2, Rarity = "Uncommon", Color = Color3.fromRGB(255, 140, 130), Material = Enum.Material.Pebble, Accessory = "Coral" },
	{ Id = "JadeJun", Name = "Jade Jun", Roller = 2, Rarity = "Rare", Color = Color3.fromRGB(80, 190, 130), Material = Enum.Material.Glass, Transparency = 0.1, Reflectance = 0.15, Accessory = "Leaf" },
	{ Id = "GoldieNugget", Name = "Goldie Nugget", Roller = 2, Rarity = "Epic", Color = Color3.fromRGB(255, 200, 50), Material = Enum.Material.Foil, Reflectance = 0.2, Accessory = "Crown" },

	------------------------------------------------ Crystal Roller
	{ Id = "CrystalCleo", Name = "Crystal Cleo", Roller = 3, Rarity = "Common", Color = Color3.fromRGB(140, 210, 255), Material = Enum.Material.Ice, Accessory = "Crystals", AccessoryColor = Color3.fromRGB(170, 230, 255) },
	{ Id = "AmethystAmy", Name = "Amethyst Amy", Roller = 3, Rarity = "Uncommon", Color = Color3.fromRGB(155, 90, 215), Material = Enum.Material.Marble, Accessory = "Crystals", AccessoryColor = Color3.fromRGB(200, 140, 255) },
	{ Id = "FrostFiona", Name = "Frost Fiona", Roller = 3, Rarity = "Rare", Color = Color3.fromRGB(185, 230, 255), Material = Enum.Material.Ice, Accessory = "Crystals", AccessoryColor = Color3.fromRGB(235, 250, 255) },
	{ Id = "ThunderTom", Name = "Thunder Tom", Roller = 3, Rarity = "Epic", Color = Color3.fromRGB(55, 70, 125), Material = Enum.Material.Slate, Accessory = "Antenna" },
	{ Id = "DiamondDuke", Name = "Diamond Duke", Roller = 3, Rarity = "Legendary", Color = Color3.fromRGB(200, 240, 255), Material = Enum.Material.Glass, Transparency = 0.25, Reflectance = 0.3, Accessory = "Crown", AccessoryColor = Color3.fromRGB(200, 240, 255) },

	------------------------------------------------ Cosmic Roller
	{ Id = "LavaLarry", Name = "Lava Larry", Roller = 4, Rarity = "Common", Color = Color3.fromRGB(255, 105, 30), Material = Enum.Material.CrackedLava, Accessory = "Flame" },
	{ Id = "MeteorMax", Name = "Meteor Max", Roller = 4, Rarity = "Uncommon", Color = Color3.fromRGB(70, 45, 75), Material = Enum.Material.Basalt, Accessory = "Meteor" },
	{ Id = "SunnySol", Name = "Sunny Sol", Roller = 4, Rarity = "Rare", Color = Color3.fromRGB(255, 165, 40), Material = Enum.Material.SmoothPlastic, Accessory = "Halo" },
	{ Id = "GalaxyGus", Name = "Galaxy Gus", Roller = 4, Rarity = "Epic", Color = Color3.fromRGB(60, 35, 110), Material = Enum.Material.Glass, Reflectance = 0.2, Accessory = "Wings" },
	{ Id = "NebulaNell", Name = "Nebula Nell", Roller = 4, Rarity = "Legendary", Color = Color3.fromRGB(230, 110, 200), Material = Enum.Material.Glass, Transparency = 0.1, Reflectance = 0.2, Accessory = "Crystals", AccessoryColor = Color3.fromRGB(255, 170, 240) },
	{ Id = "OrbitOllie", Name = "Orbit Ollie", Roller = 4, Rarity = "Mythic", Color = Color3.fromRGB(90, 140, 255), Material = Enum.Material.Marble, Accessory = "Rings" },
}

-- Mutations from the Mutation Station. Chance is the % chance of getting that mutation;
-- whatever is left over is the chance of no mutation.
RockData.Mutations = {
	{ Name = "Golden", Chance = 35, Multiplier = 3, Color = Color3.fromRGB(255, 205, 50) },
	{ Name = "Rainbow", Chance = 10, Multiplier = 10, Color = Color3.fromRGB(255, 120, 220) },
}

-- Weather mutations: only from rolling while that weather is happening (see Config.Weather).
-- They can't come from the Mutation Station.
RockData.WeatherMutations = {
	{ Name = "Dewdrop", Multiplier = 2, Color = Color3.fromRGB(110, 200, 255) },
	{ Name = "Frosty", Multiplier = 3, Color = Color3.fromRGB(200, 240, 255) },
	{ Name = "Electric", Multiplier = 5, Color = Color3.fromRGB(255, 230, 60) },
	{ Name = "Starstruck", Multiplier = 12, Color = Color3.fromRGB(170, 120, 255) },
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
for _, mutation in ipairs(RockData.WeatherMutations) do
	mutation.Weather = true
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
	local rollerMultiplier = RockData.RollerMultipliers[rock.Roller] or 1
	return RockData.RarityByName[rock.Rarity].Income * rollerMultiplier * (mutation and mutation.Multiplier or 1)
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

-- Rock Index: the variants shown as tabs, in order
RockData.IndexVariants = { "Normal", "Golden", "Rainbow" }

-- Which Index rows are complete, and the total coin bonus (%) they give.
-- `discovered` is { [key] = true }. Returns bonusPercent, { ["Variant:Rarity"] = true }.
function RockData.GetIndexBonus(discovered, percentPerRow)
	local complete = {}
	local bonus = 0
	for _, variant in RockData.IndexVariants do
		for _, rarity in RockData.Rarities do
			local all = true
			for _, rock in RockData.Rocks do
				if rock.Rarity == rarity.Name then
					local key = RockData.MakeKey(rock.Id, variant ~= "Normal" and variant or nil)
					if not discovered[key] then
						all = false
						break
					end
				end
			end
			if all then
				complete[variant .. ":" .. rarity.Name] = true
				bonus += percentPerRow
			end
		end
	end
	return bonus, complete
end

-- Picks a rarity by weight, then a random rock of that rarity.
-- `weights` is optional: { Common = 60, Rare = 10, ... }. Without it, each rarity's own Weight is used.
-- `roller` (optional) only picks from that roller's rocks.
function RockData.RollRandom(rng, weights, roller)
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
		if rock.Rarity == chosen.Name and (roller == nil or rock.Roller == roller) then
			table.insert(options, rock)
		end
	end
	return options[rng:NextInteger(1, #options)]
end

return RockData
