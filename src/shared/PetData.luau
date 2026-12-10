-- Pets: little cave and gem creatures from the two Pet Rollers on the plaza.
-- You can carry up to MaxPets; sell extras at the Sell Station. One pet can be equipped:
-- it follows you around and boosts all your coin income by its Boost %.
local PetData = {}

PetData.MaxPets = 10

-- Sell = coins you get back at the Sell Station
PetData.Rarities = {
	{ Name = "Common", Color = Color3.fromRGB(200, 200, 205), Sell = 2000 },
	{ Name = "Rare", Color = Color3.fromRGB(70, 160, 255), Sell = 6000 },
	{ Name = "Epic", Color = Color3.fromRGB(185, 90, 255), Sell = 20000 },
	{ Name = "Legendary", Color = Color3.fromRGB(255, 195, 40), Sell = 80000 },
	{ Name = "Mythic", Color = Color3.fromRGB(255, 70, 140), Sell = 300000 },
}
PetData.RarityByName = {}
for order, rarity in PetData.Rarities do
	rarity.Order = order
	PetData.RarityByName[rarity.Name] = rarity
end

-- The two Pet Rollers. Weights are the % chance of each rarity.
PetData.Rollers = {
	{
		Name = "Pet Roller",
		Cost = 10000,
		Color = Color3.fromRGB(255, 140, 200),
		Weights = { Common = 62, Rare = 27, Epic = 8, Legendary = 2.5, Mythic = 0.5 },
	},
	{
		Name = "Gem Pet Roller",
		Cost = 200000,
		Color = Color3.fromRGB(120, 230, 255),
		Weights = { Common = 20, Rare = 35, Epic = 28, Legendary = 13, Mythic = 4 },
	},
}

-- Every pet: Boost = % more coins while equipped. Look = how shared/PetModels.luau builds it.
--   Body / Belly / Accent colors, plus features: Ears, Tail, Wings, Horn, Shell, Back, Extra, Glow
local rgb = Color3.fromRGB
PetData.Pets = {
	-- Common
	{ Id = "CaveMole", Name = "Cave Mole", Rarity = "Common", Boost = 3, Look = { Body = rgb(120, 85, 65), Belly = rgb(240, 175, 175), Accent = rgb(255, 140, 160), Ears = "None", Tail = "Short", Extra = "Nose", Shape = "Round" } },
	{ Id = "DustBunny", Name = "Dust Bunny", Rarity = "Common", Boost = 4, Look = { Body = rgb(210, 200, 185), Belly = rgb(250, 245, 235), Accent = rgb(255, 170, 190), Ears = "Long", Tail = "Puff" } },
	{ Id = "TunnelMouse", Name = "Tunnel Mouse", Rarity = "Common", Boost = 5, Look = { Body = rgb(160, 160, 170), Belly = rgb(235, 225, 225), Accent = rgb(255, 160, 180), Ears = "Round", Tail = "Thin" } },
	{ Id = "GlowWorm", Name = "Glow Worm", Rarity = "Common", Boost = 6, Look = { Body = rgb(140, 225, 90), Belly = rgb(210, 255, 160), Accent = rgb(220, 255, 120), Ears = "None", Tail = "None", Shape = "Worm", Glow = true } },
	{ Id = "DigBeetle", Name = "Dig Beetle", Rarity = "Common", Boost = 7, Look = { Body = rgb(60, 90, 170), Belly = rgb(40, 50, 80), Accent = rgb(120, 170, 255), Ears = "Antennae", Tail = "None", Shape = "Beetle" } },
	-- Rare
	{ Id = "CaveBat", Name = "Cave Bat", Rarity = "Rare", Boost = 10, Look = { Body = rgb(110, 80, 150), Belly = rgb(170, 140, 200), Accent = rgb(80, 55, 110), Ears = "Pointy", Tail = "None", Wings = "Bat", Float = true } },
	{ Id = "CrystalSnail", Name = "Crystal Snail", Rarity = "Rare", Boost = 11, Look = { Body = rgb(150, 220, 200), Belly = rgb(200, 245, 230), Accent = rgb(130, 200, 255), Ears = "Antennae", Tail = "None", Shell = "Crystal" } },
	{ Id = "OreCrab", Name = "Ore Crab", Rarity = "Rare", Boost = 13, Look = { Body = rgb(240, 120, 60), Belly = rgb(255, 190, 140), Accent = rgb(200, 90, 40), Ears = "None", Tail = "None", Extra = "Claws", Shape = "Wide" } },
	{ Id = "LanternFirefly", Name = "Lantern Firefly", Rarity = "Rare", Boost = 14, Look = { Body = rgb(70, 60, 50), Belly = rgb(255, 230, 90), Accent = rgb(255, 240, 120), Ears = "Antennae", Tail = "Glowbulb", Wings = "Bug", Float = true, Glow = true } },
	{ Id = "CopperHedgehog", Name = "Copper Hedgehog", Rarity = "Rare", Boost = 16, Look = { Body = rgb(200, 120, 70), Belly = rgb(245, 215, 180), Accent = rgb(170, 90, 50), Ears = "Round", Tail = "None", Back = "Quills" } },
	-- Epic
	{ Id = "AmethystOwl", Name = "Amethyst Owl", Rarity = "Epic", Boost = 20, Look = { Body = rgb(150, 90, 210), Belly = rgb(220, 190, 250), Accent = rgb(255, 200, 60), Ears = "Tufts", Tail = "None", Wings = "Feather", Extra = "Beak", Float = true } },
	{ Id = "GemFox", Name = "Gem Fox", Rarity = "Epic", Boost = 22, Look = { Body = rgb(255, 130, 60), Belly = rgb(255, 240, 225), Accent = rgb(80, 220, 255), Ears = "Pointy", Tail = "Fluffy", Extra = "Gem" } },
	{ Id = "LavaSalamander", Name = "Lava Salamander", Rarity = "Epic", Boost = 25, Look = { Body = rgb(220, 60, 40), Belly = rgb(255, 170, 60), Accent = rgb(255, 220, 60), Ears = "None", Tail = "Long", Back = "Spots", Shape = "Long", Glow = true } },
	{ Id = "FrostPenguin", Name = "Frost Penguin", Rarity = "Epic", Boost = 27, Look = { Body = rgb(60, 90, 150), Belly = rgb(240, 250, 255), Accent = rgb(255, 180, 60), Ears = "None", Tail = "None", Extra = "Beak", Back = "Icicles", Shape = "Tall" } },
	{ Id = "GeodeTurtle", Name = "Geode Turtle", Rarity = "Epic", Boost = 30, Look = { Body = rgb(120, 190, 110), Belly = rgb(220, 230, 170), Accent = rgb(200, 120, 255), Ears = "None", Tail = "Short", Shell = "Geode" } },
	-- Legendary
	{ Id = "MagmaDragon", Name = "Magma Dragon", Rarity = "Legendary", Boost = 40, Look = { Body = rgb(200, 40, 40), Belly = rgb(255, 170, 60), Accent = rgb(255, 120, 30), Ears = "None", Tail = "Flame", Wings = "Bat", Horn = "Two", Back = "Spikes", Float = true, Glow = true } },
	{ Id = "CrystalWolf", Name = "Crystal Wolf", Rarity = "Legendary", Boost = 45, Look = { Body = rgb(190, 220, 255), Belly = rgb(250, 252, 255), Accent = rgb(120, 200, 255), Ears = "Pointy", Tail = "Fluffy", Back = "Crystals", Glow = true } },
	{ Id = "GoldenMoleKing", Name = "Golden Mole King", Rarity = "Legendary", Boost = 50, Look = { Body = rgb(255, 200, 60), Belly = rgb(255, 235, 160), Accent = rgb(255, 80, 80), Ears = "None", Tail = "Short", Extra = "Nose", Horn = "Crown", Shape = "Round", Shiny = true } },
	{ Id = "EmeraldPhoenix", Name = "Emerald Phoenix", Rarity = "Legendary", Boost = 55, Look = { Body = rgb(60, 210, 120), Belly = rgb(200, 255, 200), Accent = rgb(255, 220, 80), Ears = "Tufts", Tail = "Flame", Wings = "Feather", Extra = "Beak", Float = true, Glow = true } },
	{ Id = "DiamondPanda", Name = "Diamond Panda", Rarity = "Legendary", Boost = 60, Look = { Body = rgb(250, 250, 255), Belly = rgb(250, 250, 255), Accent = rgb(40, 40, 50), Ears = "Round", Tail = "Short", Extra = "Gem", Shape = "Round", Patches = true, Shiny = true } },
	-- Mythic
	{ Id = "CosmicDragon", Name = "Cosmic Dragon", Rarity = "Mythic", Boost = 80, Look = { Body = rgb(60, 40, 140), Belly = rgb(150, 120, 255), Accent = rgb(255, 120, 230), Ears = "None", Tail = "Flame", Wings = "Bat", Horn = "Two", Back = "Crystals", Float = true, Glow = true, Sparkle = true } },
	{ Id = "VoidKitsune", Name = "Void Kitsune", Rarity = "Mythic", Boost = 90, Look = { Body = rgb(35, 30, 50), Belly = rgb(120, 90, 200), Accent = rgb(170, 90, 255), Ears = "Pointy", Tail = "Nine", Extra = "Gem", Glow = true, Sparkle = true } },
	{ Id = "PrismUnicorn", Name = "Prism Unicorn", Rarity = "Mythic", Boost = 100, Look = { Body = rgb(255, 245, 255), Belly = rgb(255, 255, 255), Accent = rgb(255, 120, 220), Ears = "Pointy", Tail = "Rainbow", Horn = "One", Back = "Mane", Glow = true, Sparkle = true } },
	{ Id = "StarGriffin", Name = "Starlight Griffin", Rarity = "Mythic", Boost = 110, Look = { Body = rgb(255, 215, 90), Belly = rgb(255, 250, 220), Accent = rgb(120, 200, 255), Ears = "Tufts", Tail = "Fluffy", Wings = "Feather", Extra = "Beak", Float = true, Glow = true, Sparkle = true } },
	{ Id = "GemSerpent", Name = "Ancient Gem Serpent", Rarity = "Mythic", Boost = 125, Look = { Body = rgb(40, 200, 170), Belly = rgb(200, 255, 240), Accent = rgb(255, 80, 120), Ears = "None", Tail = "None", Horn = "Two", Shape = "Worm", Back = "Crystals", Float = true, Glow = true, Sparkle = true } },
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
	local rarity = PetData.GetRarity(id)
	return rarity and rarity.Sell or 0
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
		if pet.Rarity == rarityName then
			table.insert(choices, pet)
		end
	end
	return choices[rng:NextInteger(1, #choices)]
end

return PetData
