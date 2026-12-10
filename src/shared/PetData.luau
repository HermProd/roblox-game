-- Pets: cave critters from the Pet Roller and jewel creatures from the Gem Pet Roller.
-- You can carry up to MaxPets; sell extras at the Sell Station. One pet can be equipped:
-- it follows you around and boosts all your coin income by its Boost %.
local PetData = {}

PetData.MaxPets = 10

PetData.Rarities = {
	{ Name = "Common", Color = Color3.fromRGB(200, 200, 205) },
	{ Name = "Rare", Color = Color3.fromRGB(70, 160, 255) },
	{ Name = "Epic", Color = Color3.fromRGB(185, 90, 255) },
	{ Name = "Legendary", Color = Color3.fromRGB(255, 195, 40) },
	{ Name = "Mythic", Color = Color3.fromRGB(255, 70, 140) },
}
PetData.RarityByName = {}
for order, rarity in PetData.Rarities do
	rarity.Order = order
	PetData.RarityByName[rarity.Name] = rarity
end

-- The two Pet Rollers, each with its own 25 pets (below). Weights are the % chance of each
-- rarity. Sell = coins a pet from this roller sells for at the Sell Station.
PetData.Rollers = {
	{
		Name = "Pet Roller",
		Cost = 10000,
		Color = Color3.fromRGB(255, 140, 200),
		Weights = { Common = 62, Rare = 27, Epic = 8, Legendary = 2.5, Mythic = 0.5 },
		Sell = { Common = 1000, Rare = 2500, Epic = 8000, Legendary = 30000, Mythic = 100000 },
		Display = { "CaveBat", "GemFox", "GoldenMoleKing" }, -- shown inside its dome
	},
	{
		Name = "Gem Pet Roller",
		Cost = 200000,
		Color = Color3.fromRGB(120, 230, 255),
		Weights = { Common = 20, Rare = 35, Epic = 28, Legendary = 13, Mythic = 4 },
		Sell = { Common = 15000, Rare = 30000, Epic = 80000, Legendary = 250000, Mythic = 1000000 },
		Display = { "RubyFox", "DiamondDragon", "PrismDragon" },
	},
}

-- Every pet: Roller = which Pet Roller it comes from, Boost = % more coins while equipped.
-- Look = how shared/PetModels.luau builds it:
--   Body / Belly / Accent colors, plus features: Ears, Tail, Wings, Horn, Shell, Back, Extra,
--   Shape, Float, Glow, Sparkle, Shiny, Patches
local rgb = Color3.fromRGB
PetData.Pets = {
	------------------------------------------------ Pet Roller: cave critters
	-- Common
	{ Id = "CaveMole", Name = "Cave Mole", Roller = 1, Rarity = "Common", Boost = 2, Look = { Body = rgb(120, 85, 65), Belly = rgb(240, 175, 175), Accent = rgb(255, 140, 160), Ears = "None", Tail = "Short", Extra = "Nose", Shape = "Round" } },
	{ Id = "DustBunny", Name = "Dust Bunny", Roller = 1, Rarity = "Common", Boost = 2.5, Look = { Body = rgb(210, 200, 185), Belly = rgb(250, 245, 235), Accent = rgb(255, 170, 190), Ears = "Long", Tail = "Puff" } },
	{ Id = "TunnelMouse", Name = "Tunnel Mouse", Roller = 1, Rarity = "Common", Boost = 3, Look = { Body = rgb(160, 160, 170), Belly = rgb(235, 225, 225), Accent = rgb(255, 160, 180), Ears = "Round", Tail = "Thin" } },
	{ Id = "GlowWorm", Name = "Glow Worm", Roller = 1, Rarity = "Common", Boost = 3.5, Look = { Body = rgb(140, 225, 90), Belly = rgb(210, 255, 160), Accent = rgb(220, 255, 120), Ears = "None", Tail = "None", Shape = "Worm", Glow = true } },
	{ Id = "DigBeetle", Name = "Dig Beetle", Roller = 1, Rarity = "Common", Boost = 4, Look = { Body = rgb(60, 90, 170), Belly = rgb(40, 50, 80), Accent = rgb(120, 170, 255), Ears = "Antennae", Tail = "None", Shape = "Beetle" } },
	-- Rare
	{ Id = "CaveBat", Name = "Cave Bat", Roller = 1, Rarity = "Rare", Boost = 6, Look = { Body = rgb(110, 80, 150), Belly = rgb(170, 140, 200), Accent = rgb(80, 55, 110), Ears = "Pointy", Tail = "None", Wings = "Bat", Float = true } },
	{ Id = "CrystalSnail", Name = "Crystal Snail", Roller = 1, Rarity = "Rare", Boost = 7, Look = { Body = rgb(150, 220, 200), Belly = rgb(200, 245, 230), Accent = rgb(130, 200, 255), Ears = "Antennae", Tail = "None", Shell = "Crystal" } },
	{ Id = "OreCrab", Name = "Ore Crab", Roller = 1, Rarity = "Rare", Boost = 7.5, Look = { Body = rgb(240, 120, 60), Belly = rgb(255, 190, 140), Accent = rgb(200, 90, 40), Ears = "None", Tail = "None", Extra = "Claws", Shape = "Wide" } },
	{ Id = "LanternFirefly", Name = "Lantern Firefly", Roller = 1, Rarity = "Rare", Boost = 8, Look = { Body = rgb(70, 60, 50), Belly = rgb(255, 230, 90), Accent = rgb(255, 240, 120), Ears = "Antennae", Tail = "Glowbulb", Wings = "Bug", Float = true, Glow = true } },
	{ Id = "CopperHedgehog", Name = "Copper Hedgehog", Roller = 1, Rarity = "Rare", Boost = 9, Look = { Body = rgb(200, 120, 70), Belly = rgb(245, 215, 180), Accent = rgb(170, 90, 50), Ears = "Round", Tail = "None", Back = "Quills" } },
	-- Epic
	{ Id = "AmethystOwl", Name = "Amethyst Owl", Roller = 1, Rarity = "Epic", Boost = 12, Look = { Body = rgb(150, 90, 210), Belly = rgb(220, 190, 250), Accent = rgb(255, 200, 60), Ears = "Tufts", Tail = "None", Wings = "Feather", Extra = "Beak", Float = true } },
	{ Id = "GemFox", Name = "Gem Fox", Roller = 1, Rarity = "Epic", Boost = 13, Look = { Body = rgb(255, 130, 60), Belly = rgb(255, 240, 225), Accent = rgb(80, 220, 255), Ears = "Pointy", Tail = "Fluffy", Extra = "Gem" } },
	{ Id = "LavaSalamander", Name = "Lava Salamander", Roller = 1, Rarity = "Epic", Boost = 15, Look = { Body = rgb(220, 60, 40), Belly = rgb(255, 170, 60), Accent = rgb(255, 220, 60), Ears = "None", Tail = "Long", Back = "Spots", Shape = "Long", Glow = true } },
	{ Id = "FrostPenguin", Name = "Frost Penguin", Roller = 1, Rarity = "Epic", Boost = 16, Look = { Body = rgb(60, 90, 150), Belly = rgb(240, 250, 255), Accent = rgb(255, 180, 60), Ears = "None", Tail = "None", Extra = "Beak", Back = "Icicles", Shape = "Tall" } },
	{ Id = "GeodeTurtle", Name = "Geode Turtle", Roller = 1, Rarity = "Epic", Boost = 18, Look = { Body = rgb(120, 190, 110), Belly = rgb(220, 230, 170), Accent = rgb(200, 120, 255), Ears = "None", Tail = "Short", Shell = "Geode" } },
	-- Legendary
	{ Id = "MagmaDragon", Name = "Magma Dragon", Roller = 1, Rarity = "Legendary", Boost = 25, Look = { Body = rgb(200, 40, 40), Belly = rgb(255, 170, 60), Accent = rgb(255, 120, 30), Ears = "None", Tail = "Flame", Wings = "Bat", Horn = "Two", Back = "Spikes", Float = true, Glow = true } },
	{ Id = "CrystalWolf", Name = "Crystal Wolf", Roller = 1, Rarity = "Legendary", Boost = 27, Look = { Body = rgb(190, 220, 255), Belly = rgb(250, 252, 255), Accent = rgb(120, 200, 255), Ears = "Pointy", Tail = "Fluffy", Back = "Crystals", Glow = true } },
	{ Id = "GoldenMoleKing", Name = "Golden Mole King", Roller = 1, Rarity = "Legendary", Boost = 30, Look = { Body = rgb(255, 200, 60), Belly = rgb(255, 235, 160), Accent = rgb(255, 80, 80), Ears = "None", Tail = "Short", Extra = "Nose", Horn = "Crown", Shape = "Round", Shiny = true } },
	{ Id = "EmeraldPhoenix", Name = "Emerald Phoenix", Roller = 1, Rarity = "Legendary", Boost = 32, Look = { Body = rgb(60, 210, 120), Belly = rgb(200, 255, 200), Accent = rgb(255, 220, 80), Ears = "Tufts", Tail = "Flame", Wings = "Feather", Extra = "Beak", Float = true, Glow = true } },
	{ Id = "DiamondPanda", Name = "Diamond Panda", Roller = 1, Rarity = "Legendary", Boost = 35, Look = { Body = rgb(250, 250, 255), Belly = rgb(250, 250, 255), Accent = rgb(40, 40, 50), Ears = "Round", Tail = "Short", Extra = "Gem", Shape = "Round", Patches = true, Shiny = true } },
	-- Mythic
	{ Id = "CosmicDragon", Name = "Cosmic Dragon", Roller = 1, Rarity = "Mythic", Boost = 50, Look = { Body = rgb(60, 40, 140), Belly = rgb(150, 120, 255), Accent = rgb(255, 120, 230), Ears = "None", Tail = "Flame", Wings = "Bat", Horn = "Two", Back = "Crystals", Float = true, Glow = true, Sparkle = true } },
	{ Id = "VoidKitsune", Name = "Void Kitsune", Roller = 1, Rarity = "Mythic", Boost = 55, Look = { Body = rgb(35, 30, 50), Belly = rgb(120, 90, 200), Accent = rgb(170, 90, 255), Ears = "Pointy", Tail = "Nine", Extra = "Gem", Glow = true, Sparkle = true } },
	{ Id = "PrismUnicorn", Name = "Prism Unicorn", Roller = 1, Rarity = "Mythic", Boost = 60, Look = { Body = rgb(255, 245, 255), Belly = rgb(255, 255, 255), Accent = rgb(255, 120, 220), Ears = "Pointy", Tail = "Rainbow", Horn = "One", Back = "Mane", Glow = true, Sparkle = true } },
	{ Id = "StarGriffin", Name = "Starlight Griffin", Roller = 1, Rarity = "Mythic", Boost = 65, Look = { Body = rgb(255, 215, 90), Belly = rgb(255, 250, 220), Accent = rgb(120, 200, 255), Ears = "Tufts", Tail = "Fluffy", Wings = "Feather", Extra = "Beak", Float = true, Glow = true, Sparkle = true } },
	{ Id = "GemSerpent", Name = "Ancient Gem Serpent", Roller = 1, Rarity = "Mythic", Boost = 70, Look = { Body = rgb(40, 200, 170), Belly = rgb(200, 255, 240), Accent = rgb(255, 80, 120), Ears = "None", Tail = "None", Horn = "Two", Shape = "Worm", Back = "Crystals", Float = true, Glow = true, Sparkle = true } },

	------------------------------------------------ Gem Pet Roller: jewel creatures (stronger)
	-- Common
	{ Id = "QuartzBunny", Name = "Quartz Bunny", Roller = 2, Rarity = "Common", Boost = 8, Look = { Body = rgb(255, 225, 235), Belly = rgb(255, 255, 255), Accent = rgb(255, 150, 200), Ears = "Long", Tail = "Puff", Extra = "Gem", Shiny = true } },
	{ Id = "OpalMouse", Name = "Opal Mouse", Roller = 2, Rarity = "Common", Boost = 9, Look = { Body = rgb(210, 235, 255), Belly = rgb(255, 240, 250), Accent = rgb(255, 170, 220), Ears = "Round", Tail = "Thin", Extra = "Gem" } },
	{ Id = "TopazChick", Name = "Topaz Chick", Roller = 2, Rarity = "Common", Boost = 10, Look = { Body = rgb(255, 210, 60), Belly = rgb(255, 240, 170), Accent = rgb(255, 140, 40), Ears = "Tufts", Tail = "None", Extra = "Beak", Shape = "Round" } },
	{ Id = "JadeToad", Name = "Jade Toad", Roller = 2, Rarity = "Common", Boost = 11, Look = { Body = rgb(70, 190, 120), Belly = rgb(200, 245, 190), Accent = rgb(30, 130, 80), Ears = "None", Tail = "None", Shape = "Wide", Back = "Spots" } },
	{ Id = "GarnetLadybug", Name = "Garnet Ladybug", Roller = 2, Rarity = "Common", Boost = 12, Look = { Body = rgb(200, 30, 50), Belly = rgb(40, 30, 40), Accent = rgb(30, 25, 35), Ears = "Antennae", Tail = "None", Shape = "Beetle", Back = "Spots" } },
	-- Rare
	{ Id = "SapphireBat", Name = "Sapphire Bat", Roller = 2, Rarity = "Rare", Boost = 15, Look = { Body = rgb(40, 80, 200), Belly = rgb(130, 170, 255), Accent = rgb(80, 140, 255), Ears = "Pointy", Tail = "None", Wings = "Bat", Extra = "Gem", Float = true, Glow = true } },
	{ Id = "RubyFox", Name = "Ruby Fox", Roller = 2, Rarity = "Rare", Boost = 16, Look = { Body = rgb(215, 30, 60), Belly = rgb(255, 225, 230), Accent = rgb(255, 80, 110), Ears = "Pointy", Tail = "Fluffy", Extra = "Gem" } },
	{ Id = "PeridotTurtle", Name = "Peridot Turtle", Roller = 2, Rarity = "Rare", Boost = 18, Look = { Body = rgb(150, 220, 80), Belly = rgb(235, 250, 190), Accent = rgb(180, 255, 80), Ears = "None", Tail = "Short", Shell = "Geode" } },
	{ Id = "CitrineBee", Name = "Citrine Bee", Roller = 2, Rarity = "Rare", Boost = 20, Look = { Body = rgb(255, 190, 40), Belly = rgb(60, 45, 30), Accent = rgb(255, 230, 120), Ears = "Antennae", Tail = "Glowbulb", Wings = "Bug", Float = true, Glow = true } },
	{ Id = "AquamarineOtter", Name = "Aquamarine Otter", Roller = 2, Rarity = "Rare", Boost = 22, Look = { Body = rgb(90, 200, 220), Belly = rgb(220, 250, 255), Accent = rgb(40, 140, 180), Ears = "Round", Tail = "Long", Shape = "Long", Extra = "Nose" } },
	-- Epic
	{ Id = "OnyxPanther", Name = "Onyx Panther", Roller = 2, Rarity = "Epic", Boost = 30, Look = { Body = rgb(35, 35, 45), Belly = rgb(70, 65, 90), Accent = rgb(190, 90, 255), Ears = "Pointy", Tail = "Long", Extra = "Gem", Glow = true } },
	{ Id = "PearlSwan", Name = "Pearl Swan", Roller = 2, Rarity = "Epic", Boost = 32, Look = { Body = rgb(250, 248, 245), Belly = rgb(255, 255, 255), Accent = rgb(255, 170, 80), Ears = "None", Tail = "None", Wings = "Feather", Extra = "Beak", Shape = "Tall", Shiny = true } },
	{ Id = "AmberBear", Name = "Amber Bear", Roller = 2, Rarity = "Epic", Boost = 35, Look = { Body = rgb(230, 140, 40), Belly = rgb(255, 210, 140), Accent = rgb(255, 200, 60), Ears = "Round", Tail = "Short", Shape = "Round", Extra = "Gem", Shiny = true } },
	{ Id = "TourmalineChameleon", Name = "Tourmaline Chameleon", Roller = 2, Rarity = "Epic", Boost = 37, Look = { Body = rgb(255, 90, 160), Belly = rgb(120, 230, 160), Accent = rgb(100, 220, 140), Ears = "None", Tail = "Long", Shape = "Long", Back = "Spikes" } },
	{ Id = "CrystalDeer", Name = "Crystal Deer", Roller = 2, Rarity = "Epic", Boost = 40, Look = { Body = rgb(200, 160, 120), Belly = rgb(250, 235, 215), Accent = rgb(140, 220, 255), Ears = "Pointy", Tail = "Puff", Horn = "Two", Back = "Crystals", Glow = true } },
	-- Legendary
	{ Id = "DiamondDragon", Name = "Diamond Dragon", Roller = 2, Rarity = "Legendary", Boost = 55, Look = { Body = rgb(220, 245, 255), Belly = rgb(255, 255, 255), Accent = rgb(110, 220, 255), Ears = "None", Tail = "Flame", Wings = "Bat", Horn = "Two", Back = "Crystals", Float = true, Glow = true, Shiny = true } },
	{ Id = "RubyPhoenix", Name = "Ruby Phoenix", Roller = 2, Rarity = "Legendary", Boost = 60, Look = { Body = rgb(220, 30, 50), Belly = rgb(255, 180, 120), Accent = rgb(255, 160, 40), Ears = "Tufts", Tail = "Flame", Wings = "Feather", Extra = "Beak", Float = true, Glow = true } },
	{ Id = "SapphireWolf", Name = "Sapphire Wolf", Roller = 2, Rarity = "Legendary", Boost = 65, Look = { Body = rgb(40, 70, 190), Belly = rgb(170, 200, 255), Accent = rgb(90, 160, 255), Ears = "Pointy", Tail = "Fluffy", Back = "Crystals", Extra = "Gem", Glow = true } },
	{ Id = "EmeraldStag", Name = "Emerald Stag", Roller = 2, Rarity = "Legendary", Boost = 70, Look = { Body = rgb(40, 160, 90), Belly = rgb(200, 255, 210), Accent = rgb(90, 255, 150), Ears = "Pointy", Tail = "Puff", Horn = "Two", Back = "Crystals", Glow = true, Shiny = true } },
	{ Id = "OpalTiger", Name = "Opal Tiger", Roller = 2, Rarity = "Legendary", Boost = 75, Look = { Body = rgb(255, 235, 245), Belly = rgb(255, 255, 255), Accent = rgb(120, 200, 255), Ears = "Round", Tail = "Long", Back = "Spots", Extra = "Gem", Shiny = true, Glow = true } },
	-- Mythic
	{ Id = "PrismDragon", Name = "Prism Dragon", Roller = 2, Rarity = "Mythic", Boost = 100, Look = { Body = rgb(255, 255, 255), Belly = rgb(220, 240, 255), Accent = rgb(255, 100, 220), Ears = "None", Tail = "Rainbow", Wings = "Bat", Horn = "Two", Back = "Mane", Float = true, Glow = true, Sparkle = true, Shiny = true } },
	{ Id = "CelestialPhoenix", Name = "Celestial Phoenix", Roller = 2, Rarity = "Mythic", Boost = 110, Look = { Body = rgb(80, 60, 200), Belly = rgb(255, 230, 120), Accent = rgb(255, 210, 60), Ears = "Tufts", Tail = "Flame", Wings = "Feather", Extra = "Beak", Horn = "Crown", Float = true, Glow = true, Sparkle = true } },
	{ Id = "GalaxyWhale", Name = "Galaxy Whale", Roller = 2, Rarity = "Mythic", Boost = 120, Look = { Body = rgb(40, 30, 110), Belly = rgb(140, 120, 255), Accent = rgb(255, 150, 240), Ears = "None", Tail = "Fluffy", Shape = "Round", Back = "Spots", Float = true, Glow = true, Sparkle = true } },
	{ Id = "DiamondKitsune", Name = "Diamond Kitsune", Roller = 2, Rarity = "Mythic", Boost = 135, Look = { Body = rgb(235, 250, 255), Belly = rgb(255, 255, 255), Accent = rgb(100, 230, 255), Ears = "Pointy", Tail = "Nine", Extra = "Gem", Horn = "Crown", Glow = true, Sparkle = true, Shiny = true } },
	{ Id = "AuroraSerpent", Name = "Aurora Serpent", Roller = 2, Rarity = "Mythic", Boost = 150, Look = { Body = rgb(90, 255, 200), Belly = rgb(200, 150, 255), Accent = rgb(255, 120, 200), Ears = "None", Tail = "None", Horn = "Two", Shape = "Worm", Back = "Mane", Float = true, Glow = true, Sparkle = true } },
}

PetData.ById = {}
for order, pet in PetData.Pets do
	pet.Order = order
	PetData.ById[pet.Id] = pet
end

function PetData.GetRarity(id)
	local pet = PetData.ById[id]
	return pet and PetData.RarityByName[pet.Rarity]
end

function PetData.SellPrice(id)
	local pet = PetData.ById[id]
	local roller = pet and PetData.Rollers[pet.Roller]
	return roller and roller.Sell[pet.Rarity] or 0
end

-- "+2.5%" / "+150%"
function PetData.BoostText(id)
	local pet = PetData.ById[id]
	local boost = pet and pet.Boost or 0
	return "+" .. (boost == math.floor(boost) and string.format("%d", boost) or string.format("%.1f", boost)) .. "%"
end

-- Picks a random pet from a roller's odds
function PetData.Roll(rng, rollerIndex)
	local roller = PetData.Rollers[rollerIndex]
	local total = 0
	for _, weight in roller.Weights do
		total += weight
	end
	local pick = rng:NextNumber(0, total)
	local rarityName = "Common"
	for _, rarity in PetData.Rarities do
		local weight = roller.Weights[rarity.Name] or 0
		if pick < weight then
			rarityName = rarity.Name
			break
		end
		pick -= weight
	end
	local choices = {}
	for _, pet in PetData.Pets do
		if pet.Rarity == rarityName and pet.Roller == rollerIndex then
			table.insert(choices, pet)
		end
	end
	return choices[rng:NextInteger(1, #choices)]
end

return PetData
