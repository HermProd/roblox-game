-- Plot customization: themes, skins, colors, decorations and plot levels.
-- Change prices, levels and unlocks here. (The decoration models are in shared/DecorModels.luau,
-- the theme extras in server/PlotCustom.luau.)
local Customize = {}

local rgb = Color3.fromRGB

-- Plot size in studs (the plot is square). Everything on the plot is laid out from this.
Customize.PlotSize = 76

---------------------------------------------------------------- Plot levels
-- Level up your plot with coins: more decoration slots, a small mining bonus, and new themes.
-- Bonus = % more coins from mining.
Customize.Levels = {
	{ Cost = 0, DecorSlots = 10, Bonus = 0 },
	{ Cost = 25000, DecorSlots = 12, Bonus = 3 },
	{ Cost = 150000, DecorSlots = 14, Bonus = 6 },
	{ Cost = 750000, DecorSlots = 16, Bonus = 10 },
	{ Cost = 3000000, DecorSlots = 18, Bonus = 15 },
	{ Cost = 15000000, DecorSlots = 20, Bonus = 20 },
	{ Cost = 75000000, DecorSlots = 22, Bonus = 26 },
	{ Cost = 300000000, DecorSlots = 24, Bonus = 33 },
	{ Cost = 1500000000, DecorSlots = 26, Bonus = 41 },
	{ Cost = 10000000000, DecorSlots = 28, Bonus = 50 },
}

---------------------------------------------------------------- Themes
-- Changes the whole plot: floor, walls, wood, ore colors, plus extra props (built in server/PlotCustom.luau).
-- Leave a field out to keep the Classic look for it.
Customize.Themes = {
	{ Id = "Classic", Name = "Classic Mine", Price = 0, Level = 1, Color = rgb(205, 150, 90), Description = "The good old mineshaft." },
	{
		Id = "Crystal",
		Name = "Crystal Cavern",
		Price = 25000,
		Level = 2,
		Color = rgb(170, 110, 255),
		Description = "Glowing crystals everywhere.",
		Floor = rgb(70, 60, 95),
		FloorMaterial = Enum.Material.Slate,
		Trim = rgb(55, 45, 80),
		Walkway = rgb(110, 90, 150),
		Cliff = { rgb(80, 60, 120), rgb(45, 35, 75) },
		Wood = rgb(90, 70, 120),
		Ore = { rgb(190, 120, 255), rgb(120, 200, 255), rgb(255, 130, 230) },
	},
	{
		Id = "Frozen",
		Name = "Frozen Mine",
		Price = 100000,
		Level = 3,
		Color = rgb(150, 220, 255),
		Description = "Ice floors, icicles and its own snow.",
		Floor = rgb(200, 230, 245),
		FloorMaterial = Enum.Material.Ice,
		Trim = rgb(160, 200, 225),
		Walkway = rgb(235, 245, 255),
		WalkwayMaterial = Enum.Material.Snow,
		Cliff = { rgb(190, 215, 235), rgb(130, 165, 195) },
		CliffMaterial = Enum.Material.Glacier,
		Wood = rgb(120, 140, 160),
		Ore = { rgb(130, 220, 255), rgb(200, 245, 255), rgb(90, 160, 255) },
	},
	{
		Id = "Lava",
		Name = "Lava Forge",
		Price = 500000,
		Level = 4,
		Color = rgb(255, 110, 40),
		Description = "Black rock, lava cracks and embers.",
		Floor = rgb(45, 40, 40),
		FloorMaterial = Enum.Material.Basalt,
		Trim = rgb(30, 25, 25),
		Walkway = rgb(70, 55, 50),
		WalkwayMaterial = Enum.Material.Basalt,
		Cliff = { rgb(50, 40, 38), rgb(25, 20, 20) },
		CliffMaterial = Enum.Material.Basalt,
		Wood = rgb(60, 40, 30),
		Ore = { rgb(255, 120, 30), rgb(255, 60, 30), rgb(255, 200, 60) },
	},
	{
		Id = "Haunted",
		Name = "Haunted Mine",
		Price = 2000000,
		Level = 5,
		Color = rgb(120, 255, 140),
		Description = "Cobwebs, ghostly green fog and graves.",
		Floor = rgb(75, 80, 75),
		FloorMaterial = Enum.Material.Slate,
		Trim = rgb(50, 55, 50),
		Walkway = rgb(95, 100, 90),
		Cliff = { rgb(70, 75, 70), rgb(40, 45, 42) },
		Wood = rgb(70, 60, 55),
		Ore = { rgb(120, 255, 140), rgb(180, 255, 100), rgb(90, 220, 200) },
	},
	{
		Id = "GoldRush",
		Name = "Gold Rush",
		Price = 50000000,
		Level = 7,
		Color = rgb(255, 205, 60),
		Description = "Gold trim, gold piles, gold everything.",
		Floor = rgb(240, 225, 180),
		FloorMaterial = Enum.Material.Marble,
		Trim = rgb(255, 200, 60),
		TrimMaterial = Enum.Material.Foil,
		Walkway = rgb(255, 215, 100),
		WalkwayMaterial = Enum.Material.Foil,
		Cliff = { rgb(200, 160, 90), rgb(150, 115, 60) },
		CliffMaterial = Enum.Material.Sandstone,
		Wood = rgb(220, 170, 60),
		WoodMaterial = Enum.Material.Foil,
		Ore = { rgb(255, 215, 60), rgb(255, 240, 150), rgb(255, 180, 40) },
	},
	{
		Id = "Space",
		Name = "Space Mine",
		Price = 500000000,
		Level = 9,
		Color = rgb(140, 120, 255),
		Description = "Moon rock, floating rocks and planets.",
		Floor = rgb(150, 150, 160),
		FloorMaterial = Enum.Material.Concrete,
		Trim = rgb(60, 60, 80),
		TrimMaterial = Enum.Material.Metal,
		Walkway = rgb(90, 90, 110),
		WalkwayMaterial = Enum.Material.DiamondPlate,
		Cliff = { rgb(130, 130, 145), rgb(80, 80, 95) },
		CliffMaterial = Enum.Material.Concrete,
		Wood = rgb(110, 110, 130),
		WoodMaterial = Enum.Material.Metal,
		Ore = { rgb(140, 120, 255), rgb(90, 220, 255), rgb(255, 120, 220) },
	},
}

---------------------------------------------------------------- Skins
Customize.CartSkins = {
	{ Id = "Iron", Name = "Iron Cart", Price = 0, Color = rgb(85, 80, 90), Material = Enum.Material.Metal },
	{ Id = "Wood", Name = "Wooden Cart", Price = 5000, Color = rgb(150, 105, 65), Material = Enum.Material.WoodPlanks },
	{ Id = "Gold", Name = "Gold Cart", Price = 100000, Color = rgb(255, 200, 60), Material = Enum.Material.Foil },
	{ Id = "Diamond", Name = "Diamond Cart", Price = 5000000, Color = rgb(150, 230, 255), Material = Enum.Material.Glass },
	{ Id = "Rainbow", Name = "Rainbow Cart", Price = 50000000, Color = rgb(255, 120, 200), Material = Enum.Material.Neon, Rainbow = true },
}

Customize.PickaxeSkins = {
	{ Id = "Iron", Name = "Iron Pickaxe", Price = 0, Color = rgb(165, 170, 180), Material = Enum.Material.Metal },
	{ Id = "Stone", Name = "Stone Pickaxe", Price = 2000, Color = rgb(120, 115, 110), Material = Enum.Material.Slate },
	{ Id = "Gold", Name = "Gold Pickaxe", Price = 75000, Color = rgb(255, 200, 60), Material = Enum.Material.Foil },
	{ Id = "Crystal", Name = "Crystal Pickaxe", Price = 5000000, Color = rgb(140, 220, 255), Material = Enum.Material.Neon },
	{ Id = "Laser", Name = "Laser Pickaxe", Price = 40000000, Color = rgb(255, 50, 80), Material = Enum.Material.Neon, Glow = true },
}

-- What flies from your rocks into the minecart
Customize.Nuggets = {
	{ Id = "Gold", Name = "Gold Nuggets", Price = 0, Color = rgb(255, 205, 60), Shape = "Ball" },
	{ Id = "Coins", Name = "Coins", Price = 20000, Color = rgb(255, 215, 70), Shape = "Coin" },
	{ Id = "Gems", Name = "Gems", Price = 2000000, Color = rgb(120, 200, 255), Shape = "Gem" },
	{ Id = "Stars", Name = "Stars", Price = 25000000, Color = rgb(255, 245, 150), Shape = "Star" },
}

---------------------------------------------------------------- Free style choices
-- Plot color: the banners, trims and glowing strips. 0 = your plot's normal color.
Customize.Colors = {
	rgb(255, 90, 90), rgb(255, 160, 60), rgb(255, 225, 80), rgb(120, 220, 100), rgb(60, 200, 170), rgb(80, 180, 255),
	rgb(90, 110, 255), rgb(170, 100, 255), rgb(255, 110, 210), rgb(255, 255, 255), rgb(60, 60, 70), rgb(140, 90, 50),
}

-- The icon on your banners
Customize.Icons = { "⛏️", "💎", "⭐", "👑", "🔥", "⚡", "❤️", "💀", "🍀", "🌙", "🍄", "🎯", "🐉", "🚀", "🌈", "👻" }

-- Lantern light colors
Customize.LanternColors = {
	rgb(255, 190, 90), rgb(255, 255, 230), rgb(255, 90, 80), rgb(120, 255, 130), rgb(100, 190, 255), rgb(190, 120, 255), rgb(255, 120, 220), rgb(255, 230, 60),
}

---------------------------------------------------------------- Decorations
-- Buy them, then place them anywhere on your plot. Unlock = something you have to do first.
--   Wins = race wins, Discover = discover a rock of this rarity, Discovered = discover this many rocks
Customize.Decor = {
	{ Id = "Torch", Name = "Torch", Price = 500 },
	{ Id = "Barrels", Name = "Barrel Stack", Price = 1000 },
	{ Id = "Crates", Name = "Crate Stack", Price = 1000 },
	{ Id = "LanternPost", Name = "Lantern Post", Price = 1500 },
	{ Id = "Bench", Name = "Bench", Price = 2000 },
	{ Id = "Crystals", Name = "Crystal Cluster", Price = 2500 },
	{ Id = "Flag", Name = "Flag", Price = 2500 },
	{ Id = "Mushroom", Name = "Glow Mushroom", Price = 3000 },
	{ Id = "PickRack", Name = "Pickaxe Rack", Price = 3500 },
	{ Id = "Campfire", Name = "Campfire", Price = 4000 },
	{ Id = "OreCart", Name = "Ore Cart", Price = 5000 },
	{ Id = "Trophy", Name = "Race Trophy", Price = 10000, Unlock = { Wins = 10 } },
	{ Id = "GoldPile", Name = "Gold Pile", Price = 15000 },
	{ Id = "Fountain", Name = "Fountain", Price = 25000 },
	{ Id = "GemTree", Name = "Gem Tree", Price = 50000 },
	{ Id = "Shelf", Name = "Collector's Shelf", Price = 50000, Unlock = { Discovered = 25 } },
	{ Id = "RockStatue", Name = "Rock Statue", Price = 100000 },
	{ Id = "GoldTrophy", Name = "Golden Trophy", Price = 100000, Unlock = { Wins = 50 } },
	{ Id = "Geode", Name = "Giant Geode", Price = 250000 },
	{ Id = "LegendStatue", Name = "Legendary Statue", Price = 500000, Unlock = { Discover = "Legendary" } },
	{ Id = "MythicStatue", Name = "Mythic Statue", Price = 2000000, Unlock = { Discover = "Mythic" } },
}

---------------------------------------------------------------- Likes
Customize.Likes = {
	PlotOfTheHourEvery = 60 * 60, -- seconds between "Plot of the Hour" picks
	-- Plot of the Hour reward: these coins, or this many seconds of the winner's income if that's more
	RewardCoins = 5000,
	RewardIncomeSeconds = 600,
}

---------------------------------------------------------------- Lookups and helpers
local function index(list)
	local byId = {}
	for i, item in list do
		item.Order = i
		byId[item.Id] = item
	end
	return byId
end
Customize.ThemeById = index(Customize.Themes)
Customize.CartById = index(Customize.CartSkins)
Customize.PickaxeById = index(Customize.PickaxeSkins)
Customize.NuggetById = index(Customize.Nuggets)
Customize.DecorById = index(Customize.Decor)

-- The kinds of things you can buy and equip, and their lists
Customize.Kinds = {
	Theme = Customize.ThemeById,
	Cart = Customize.CartById,
	Pickaxe = Customize.PickaxeById,
	Nugget = Customize.NuggetById,
}

function Customize.GetLevel(level)
	return Customize.Levels[math.clamp(level or 1, 1, #Customize.Levels)]
end

-- Parts of the plot that are always kept clear (no decorations, no rock to dig):
-- the walkway, mine slots, minecart, Mining Speed board, walls and the built-in props.
local blocked = nil
local function isBlocked(x, z)
	local half = Customize.PlotSize / 2
	if not blocked then
		blocked = {
			{ -5.5, 5.5, -half, -half + 27 }, -- walkway in from the entrance
			{ -24.5, 24.5, 1.5, 23.5 }, -- the mine slots
			{ -4.5, 4.5, -14.5, -5.5 }, -- the Golden Mine Slot
			{ half - 8, half, -18, half }, -- minecart, rails and tunnel (right side)
			{ half - 13, half, -24, -14 }, -- ore pile and rail buffer by the minecart
			{ -half, -half + 6, -18, -4 }, -- Mining Speed board (left side)
			{ -half, half, half - 7, half }, -- back wall
			{ -half, -half + 4.5, 1, half }, -- left wall rocks
			{ -half, -half + 18, -half, -half + 10.5 }, -- crates, barrels and TNT (front left)
			{ half - 13, half, -half, -half + 10 }, -- mine shaft and winch (front right)
		}
	end
	if math.abs(x) > half - 2.5 or math.abs(z) > half - 2.5 then
		return true
	end
	for _, box in blocked do
		if x > box[1] and x < box[2] and z > box[3] and z < box[4] then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- Digging out the plot
-- At level 1 most of the open floor is still solid rock. Every plot level digs out the next ring,
-- so your plot gets bigger as you level it up. (Rocks are built in server/PlotCustom.luau.)
Customize.DigTileSize = 4
Customize.OpenAtStart = 0.25 -- how much of the open floor is already dug out at level 1

local tiles, tileAt = nil, nil
-- Every tile of rock to dig: { X, Z, Level } (plot-local center, the plot level that digs it out)
function Customize.DigTiles()
	if tiles then
		return tiles
	end
	tiles, tileAt = {}, {}
	local half = Customize.PlotSize / 2
	local size = Customize.DigTileSize
	local count = math.floor((half * 2) / size)
	local start = -count * size / 2 + size / 2
	for ix = 0, count - 1 do
		for iz = 0, count - 1 do
			local x, z = start + ix * size, start + iz * size
			local clear = true
			for _, corner in { { 0, 0 }, { -1.3, -1.3 }, { 1.3, -1.3 }, { -1.3, 1.3 }, { 1.3, 1.3 } } do
				if isBlocked(x + corner[1], z + corner[2]) then
					clear = false
					break
				end
			end
			if clear then
				-- grows out from the middle of the plot like a square
				table.insert(tiles, { X = x, Z = z, Distance = math.max(math.abs(x), math.abs(z + 6) * 1.1) + (ix * 7 + iz * 13) % 5 * 0.01 })
			end
		end
	end
	table.sort(tiles, function(a, b)
		return a.Distance < b.Distance
	end)
	local maxLevel = #Customize.Levels
	for i, tile in tiles do
		local share = (i - 1) / #tiles
		if share < Customize.OpenAtStart then
			tile.Level = 1
		else
			tile.Level = math.min(maxLevel, 2 + math.floor((share - Customize.OpenAtStart) / (1 - Customize.OpenAtStart) * (maxLevel - 1)))
		end
		tileAt[math.floor((tile.X - start) / size + 0.5) .. "," .. math.floor((tile.Z - start) / size + 0.5)] = tile
	end
	Customize.TileStart = start
	return tiles
end

-- Has this spot been dug out at this plot level? (spots that never had rock count as dug)
function Customize.IsDug(x, z, level)
	Customize.DigTiles()
	local size = Customize.DigTileSize
	local tile = tileAt[math.floor((x - Customize.TileStart) / size + 0.5) .. "," .. math.floor((z - Customize.TileStart) / size + 0.5)]
	return tile == nil or tile.Level <= level
end

-- Can a decoration go here? x, z are plot-local (-Z is the entrance side); level = the plot's level.
function Customize.CanPlaceAt(x, z, level)
	if isBlocked(x, z) then
		return false
	end
	return level == nil or Customize.IsDug(x, z, level)
end

return Customize
