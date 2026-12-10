-- Builds the world when the game starts: grassy valley, spawn plaza, lake, river,
-- paths, trees, crystals, mountains around the edge, and the race hill (far away from
-- the main map, so it's only seen during races).
local Lighting = game:GetService("Lighting")

local Map = {}

local Terrain = workspace.Terrain
local M = Enum.Material

-- Size of the playable area (ground goes a bit past this)
local MIN_X, MAX_X = -320, 320
local MIN_Z, MAX_Z = -380, 440

local LAKE_CENTER = Vector3.new(-235, 0, 150)
local LAKE_SIZE = Vector3.new(120, 0, 160)

-- The middle of the map: rollers and Mutation Station, with the player plots in a ring around it
-- (plots are built by server/Plots.luau; this must match Plots.Hub)
local HUB = Vector3.new(0, 0, -20) -- must match Config.HubCenter (server/Hub.luau builds the plaza)
local PLOT_RING_OUTER = 170 -- keep trees and scenery inside this distance clear

local rng = Random.new(7) -- same map every time

-- The lake is rounded: a long oval made of circles along this line
local LAKE_RADIUS = LAKE_SIZE.X / 2
local LAKE_HALF_LENGTH = (LAKE_SIZE.Z - LAKE_SIZE.X) / 2

-- A river runs from the southern mountains down into the lake
local RIVER = { Vector3.new(-110, 0, 475), Vector3.new(-120, 0, 380), Vector3.new(-160, 0, 300), Vector3.new(-215, 0, 215) }
local RIVER_WIDTH = 16

local CRYSTAL_GROVE = Vector3.new(-180, 0, -280)
local ROCK_ARCH = Vector3.new(-240, 0, -40)
local AUTUMN_GROVE = { MinX = 180, MaxX = 280, MinZ = 240, MaxZ = 400 }
local FAIRY_RING = Vector3.new(40, 0, 300)
local function fromHub(x, z)
	return Vector2.new(x - HUB.X, z - HUB.Z).Magnitude
end

local function distanceToSegment(p, a, b)
	local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local ap = Vector3.new(p.X - a.X, 0, p.Z - a.Z)
	local t = math.clamp(ap:Dot(ab) / ab:Dot(ab), 0, 1)
	return (ap - ab * t).Magnitude
end

local function inLake(x, z, margin)
	local p = Vector3.new(x, 0, z)
	local a = Vector3.new(LAKE_CENTER.X, 0, LAKE_CENTER.Z - LAKE_HALF_LENGTH)
	local b = Vector3.new(LAKE_CENTER.X, 0, LAKE_CENTER.Z + LAKE_HALF_LENGTH)
	return distanceToSegment(p, a, b) < LAKE_RADIUS - (margin or 0)
end

local function distanceToRiver(x, z)
	local best = math.huge
	for i = 1, #RIVER - 1 do
		best = math.min(best, distanceToSegment(Vector3.new(x, 0, z), RIVER[i], RIVER[i + 1]))
	end
	return best
end

-- Fills a solid column of terrain from underground up to `top`.
local function column(x, z, width, depth, top, material)
	local bottom = -12
	if top <= bottom + 1 then
		return
	end
	Terrain:FillBlock(CFrame.new(x, (top + bottom) / 2, z), Vector3.new(width, top - bottom, depth), material)
end

-- A flat strip of path from a to b.
-- A stone path from a to b, with rounded ends (no square corners sticking out).
local function path(a, b, width)
	a = Vector3.new(a.X, -1, a.Z)
	b = Vector3.new(b.X, -1, b.Z)
	local length = (b - a).Magnitude
	Terrain:FillBlock(CFrame.lookAt((a + b) / 2, b), Vector3.new(width, 2, length), M.Cobblestone)
	for _, point in { a, b } do
		Terrain:FillCylinder(CFrame.new(point), 2, width / 2, M.Cobblestone)
	end
end

local function buildMountainUnderHill(track)
	local top, bottom, width = track.Top, track.Bottom, track.Width
	local length = (bottom - top).Magnitude
	local slope = CFrame.lookAt((top + bottom) / 2, bottom) -- same as the ramp

	local function rampHeightAt(z)
		local t = math.clamp((z - top.Z) / (bottom.Z - top.Z), 0, 1)
		return top.Y + t * (bottom.Y - top.Y)
	end

	-- Bands of terrain running down the hill. `height` is measured from the ramp's surface line.
	local bands = {
		{ offset = 0, width = width + 6, height = -3, material = M.Rock }, -- right under the track
		{ offset = width / 2 + 3 + 15, width = 30, height = 7, material = M.Rock }, -- cliffs beside the walls
		{ offset = width / 2 + 3 + 30 + 20, width = 40, height = -12, material = M.Grass }, -- grassy slopes outside
	}

	for _, band in bands do
		local sides = band.offset == 0 and { 0 } or { -1, 1 }
		for _, side in sides do
			local x = side * band.offset
			-- smooth sloped surface
			Terrain:FillBlock(slope * CFrame.new(x, band.height - 4, 0), Vector3.new(band.width, 8, length), band.material)
			-- solid underneath it, in slices
			local step = 16
			for z = top.Z, bottom.Z - step, step do
				column(top.X + x, z + step / 2, band.width, step, rampHeightAt(z + step) + band.height - 3, band.material)
			end
		end
	end

	-- flat rocky top behind the start
	column(top.X, top.Z - 20, (width / 2 + 3 + 30) * 2, 40, top.Y - 3, M.Rock)

	-- grassy ground around the hill (it's far away from the main map)
	Terrain:FillBlock(CFrame.new(top.X, -6, (top.Z + bottom.Z) / 2 + 60), Vector3.new(420, 12, length + 260), M.Grass)
end

local function isClear(x, z, hillX)
	if x < MIN_X or x > MAX_X or z < MIN_Z or z > MAX_Z then
		return false
	end
	if fromHub(x, z) < PLOT_RING_OUTER then
		return false -- rollers, Mutation Station and the ring of player plots
	end
	if math.abs(x - hillX) < 125 then
		return false -- race hill
	end
	if math.abs(x - LAKE_CENTER.X) < LAKE_SIZE.X / 2 + 20 and math.abs(z - LAKE_CENTER.Z) < LAKE_SIZE.Z / 2 + 20 then
		return false -- lake
	end
	if distanceToRiver(x, z) < RIVER_WIDTH then
		return false -- river
	end
	local spot = Vector3.new(x, 0, z)
	if (spot - CRYSTAL_GROVE).Magnitude < 48 or (spot - ROCK_ARCH).Magnitude < 30 or (spot - FAIRY_RING).Magnitude < 14 then
		return false -- special areas have their own decorations
	end
	if x > AUTUMN_GROVE.MinX - 5 and x < AUTUMN_GROVE.MaxX + 5 and z > AUTUMN_GROVE.MinZ - 5 and z < AUTUMN_GROVE.MaxZ + 5 then
		return false
	end
	return true
end

local TREE_KINDS = {
	{ Color3.fromRGB(110, 210, 80), Color3.fromRGB(85, 190, 70), Color3.fromRGB(135, 225, 95) }, -- green
	{ Color3.fromRGB(90, 195, 95), Color3.fromRGB(70, 175, 85), Color3.fromRGB(120, 215, 110) }, -- deep green
	{ Color3.fromRGB(255, 175, 210), Color3.fromRGB(255, 150, 195), Color3.fromRGB(255, 205, 225) }, -- pink blossom
}

local function smoothPart(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = M.SmoothPlastic
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local AUTUMN_KINDS = {
	{ Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 170, 60), Color3.fromRGB(240, 110, 35) }, -- orange
	{ Color3.fromRGB(230, 70, 50), Color3.fromRGB(250, 100, 70), Color3.fromRGB(210, 55, 45) }, -- red
	{ Color3.fromRGB(255, 205, 60), Color3.fromRGB(250, 225, 90), Color3.fromRGB(240, 185, 45) }, -- yellow
}

local function buildTree(parent, position, colors)
	local tree = Instance.new("Model")
	tree.Name = "Tree"

	local height = rng:NextNumber(9, 15)
	local lean = CFrame.Angles(rng:NextNumber(-0.06, 0.06), 0, rng:NextNumber(-0.06, 0.06))
	local base = CFrame.new(position) * lean
	smoothPart(tree, {
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, 2.4, 2.4),
		CFrame = base * CFrame.new(0, height / 2 - 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(150, 100, 65),
	})

	local kind = colors or TREE_KINDS[rng:NextNumber() < 0.25 and 3 or rng:NextInteger(1, 2)]
	local top = base * CFrame.new(0, height, 0)
	local puffs = {
		{ Vector3.new(0, 1, 0), 10 },
		{ Vector3.new(3, -0.5, 1), 7.5 },
		{ Vector3.new(-3, -0.5, -1), 7.5 },
		{ Vector3.new(0.5, -0.5, 3), 7 },
		{ Vector3.new(-0.5, 3.5, -0.5), 6.5 },
	}
	for i, puff in puffs do
		smoothPart(tree, {
			Name = "Leaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * puff[2] * rng:NextNumber(0.9, 1.1),
			CFrame = top * CFrame.new(puff[1]),
			Color = kind[(i - 1) % #kind + 1],
			CanCollide = false,
		})
	end

	tree.Parent = parent
end

local FLOWER_COLORS = {
	Color3.fromRGB(255, 120, 170),
	Color3.fromRGB(255, 225, 80),
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(190, 130, 255),
	Color3.fromRGB(255, 140, 90),
	Color3.fromRGB(120, 200, 255),
}

-- A little patch of flowers around a spot
local function buildFlowerPatch(parent, center)
	local color = FLOWER_COLORS[rng:NextInteger(1, #FLOWER_COLORS)]
	for _ = 1, rng:NextInteger(4, 7) do
		local spot = center + Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4))
		local stemHeight = rng:NextNumber(1.2, 2)
		smoothPart(parent, {
			Name = "Stem",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(stemHeight, 0.25, 0.25),
			CFrame = CFrame.new(spot + Vector3.new(0, stemHeight / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(80, 170, 70),
			CanCollide = false,
			CanQuery = false,
		})
		smoothPart(parent, {
			Name = "Flower",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * rng:NextNumber(0.8, 1.2),
			Position = spot + Vector3.new(0, stemHeight, 0),
			Color = color,
			CanCollide = false,
			CanQuery = false,
		})
	end
end

local function buildBush(parent, position)
	local green = Color3.fromRGB(95, 195 + rng:NextInteger(-15, 15), 80)
	for i = 1, 3 do
		smoothPart(parent, {
			Name = "Bush",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * rng:NextNumber(3.5, 5),
			Position = position + Vector3.new((i - 2) * 2.2, 1.2, rng:NextNumber(-0.8, 0.8)),
			Color = green,
		})
	end
end

-- Daytime lighting. At night, players' screens fade to a moonlit sky (client/DayNight.luau).
local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 3
	Lighting.Ambient = Color3.fromRGB(110, 110, 125)
	Lighting.OutdoorAmbient = Color3.fromRGB(165, 165, 180)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3

	local function effect(className)
		local existing = Lighting:FindFirstChildOfClass(className)
		if existing then
			return existing
		end
		local new = Instance.new(className)
		new.Parent = Lighting
		return new
	end

	local sky = effect("Sky")
	sky.StarCount = 5000 -- only visible at night
	sky.MoonAngularSize = 18
	sky.CelestialBodiesShown = true

	local atmosphere = effect("Atmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.25
	atmosphere.Color = Color3.fromRGB(205, 230, 255)
	atmosphere.Decay = Color3.fromRGB(130, 160, 210)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1

	local color = effect("ColorCorrectionEffect")
	color.Saturation = 0.25
	color.Contrast = 0.08
	color.Brightness = 0.02
	color.TintColor = Color3.fromRGB(255, 250, 240)

	local bloom = effect("BloomEffect")
	bloom.Intensity = 0.4
	bloom.Size = 24
	bloom.Threshold = 1.2

	local rays = effect("SunRaysEffect")
	rays.Intensity = 0.06
	rays.Spread = 0.8
end

-- Brighter, more cartoony colors for every terrain material we use
local function setupTerrainColors()
	Terrain:SetMaterialColor(M.Grass, Color3.fromRGB(105, 205, 80))
	Terrain:SetMaterialColor(M.Ground, Color3.fromRGB(220, 170, 110))
	Terrain:SetMaterialColor(M.Cobblestone, Color3.fromRGB(230, 220, 205))
	Terrain:SetMaterialColor(M.Mud, Color3.fromRGB(70, 60, 50)) -- dark lake and river beds
	Terrain:SetMaterialColor(M.Rock, Color3.fromRGB(170, 160, 180))
	Terrain:SetMaterialColor(M.Slate, Color3.fromRGB(150, 145, 165))
	Terrain:SetMaterialColor(M.Snow, Color3.fromRGB(250, 252, 255))
	Terrain.WaterColor = Color3.fromRGB(60, 200, 255)
	Terrain.WaterTransparency = 0.5
	Terrain.WaterReflectance = 0.4
	Terrain.WaterWaveSize = 0.1
	Terrain.WaterWaveSpeed = 6
	pcall(function()
		Terrain.Decoration = true -- little grass blades (only works on some settings)
	end)
	pcall(function()
		Terrain.GrassLength = 0.1 -- short grass blades (Roblox's default is 0.7). Players' screens set this too.
	end)
end

-- Height of the terrain at (x, z), so things sit on hills instead of floating or sinking.
local function groundAt(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Terrain }
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), params)
	return hit and hit.Position.Y or 0
end

-- Gentle grassy hills: big balls of grass mostly buried in the ground
local HILLS = {
	{ -250, -300, 34 }, { -130, -330, 28 }, { -270, -150, 30 }, { -110, -230, 24 }, { 40, -260, 26 }, { 160, -250, 26 },
	{ 260, -300, 26 }, { -260, 330, 34 }, { -40, 400, 28 }, { -80, 260, 24 }, { 250, 170, 26 }, { 120, 380, 24 },
}

-- Tall rock pillars with grassy tops
local SPIRES = { { -290, 30, 7, 40 }, { -80, -345, 6, 32 }, { 285, 60, 8, 46 }, { -200, -200, 5, 26 }, { 270, -120, 6, 34 } }

local function buildHills()
	for _, hill in HILLS do
		local x, z, radius = hill[1], hill[2], hill[3]
		Terrain:FillBall(Vector3.new(x, -radius * 0.6, z), radius, M.Grass)
	end
	for _, spire in SPIRES do
		local x, z, radius, height = spire[1], spire[2], spire[3], spire[4]
		Terrain:FillCylinder(CFrame.new(x, height / 2 - 4, z), height, radius, M.Rock)
		Terrain:FillCylinder(CFrame.new(x, height - 3, z), 3, radius + 1, M.Grass)
		-- a few rocks around the bottom
		for i = 1, 3 do
			local angle = i * 2.1
			Terrain:FillBall(Vector3.new(x + math.cos(angle) * radius, 1, z + math.sin(angle) * radius), radius * 0.5, M.Slate)
		end
	end
end

-- Low wooden fence along both sides of a path (low enough to jump over)
local function fenceAlong(parent, a, b, width)
	local direction = (Vector3.new(b.X, 0, b.Z) - Vector3.new(a.X, 0, a.Z))
	local length = direction.Magnitude
	local forward = direction.Unit
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local wood = Color3.fromRGB(205, 150, 100)
	for _, side in { -1, 1 } do
		local offset = right * side * (width / 2 + 1.5)
		for d = 6, length - 2, 10 do
			local spot = Vector3.new(a.X, 0, a.Z) + forward * d + offset
			smoothPart(parent, { Name = "FencePost", Size = Vector3.new(0.8, 2.6, 0.8), Position = Vector3.new(spot.X, groundAt(spot.X, spot.Z) + 1.3, spot.Z), Color = wood })
		end
		local startSpot = Vector3.new(a.X, 0, a.Z) + forward * 6 + offset
		local endSpot = Vector3.new(a.X, 0, a.Z) + forward * (length - 2) + offset
		local railLength = (endSpot - startSpot).Magnitude
		for _, height in { 1, 2 } do
			smoothPart(parent, {
				Name = "FenceRail",
				Size = Vector3.new(0.4, 0.35, railLength),
				CFrame = CFrame.lookAt((startSpot + endSpot) / 2 + Vector3.new(0, height, 0), endSpot + Vector3.new(0, height, 0)),
				Color = wood,
			})
		end
	end
end

-- Mushrooms: red caps with white spots. `scale` 1 = small, 4+ = giant
local function buildMushroom(parent, position, scale)
	local stemHeight = 1.6 * scale
	smoothPart(parent, {
		Name = "MushroomStem",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(stemHeight, 0.8 * scale, 0.8 * scale),
		CFrame = CFrame.new(position + Vector3.new(0, stemHeight / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(250, 240, 225),
		CanCollide = scale > 2,
	})
	local capPosition = position + Vector3.new(0, stemHeight, 0)
	local cap = smoothPart(parent, {
		Name = "MushroomCap",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2.4 * scale,
		Position = capPosition,
		Color = Color3.fromRGB(235, 70, 80),
		CanCollide = scale > 2,
	})
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, 0.55, 1)
	mesh.Parent = cap
	for i = 1, 5 do
		local angle = i * 1.26
		smoothPart(parent, {
			Name = "MushroomSpot",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 0.45 * scale,
			Position = capPosition + Vector3.new(math.cos(angle) * 0.75 * scale, 0.42 * scale, math.sin(angle) * 0.75 * scale),
			Color = Color3.new(1, 1, 1),
			CanCollide = false,
		})
	end
end

-- Puffy white clouds floating high above
local function buildClouds(parent)
	for _ = 1, 12 do
		local center = Vector3.new(rng:NextNumber(-400, 400), rng:NextNumber(170, 240), rng:NextNumber(-450, 520))
		for i = 1, rng:NextInteger(4, 6) do
			smoothPart(parent, {
				Name = "Cloud",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * rng:NextNumber(18, 30),
				Position = center + Vector3.new((i - 3) * 12 + rng:NextNumber(-4, 4), rng:NextNumber(-4, 5), rng:NextNumber(-8, 8)),
				Color = Color3.new(1, 1, 1), -- tinted blue at night by client/DayNight.luau
				Transparency = 0.1,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
			})
		end
	end
end

-- A little island in the lake, plus lily pads on the water
local function buildLakeDetails(parent)
	local island = Vector3.new(LAKE_CENTER.X + 15, 0, LAKE_CENTER.Z + 10)
	Terrain:FillCylinder(CFrame.new(island.X, -3, island.Z), 6, 16, M.Rock)
	Terrain:FillCylinder(CFrame.new(island.X, -0.5, island.Z), 2, 12, M.Grass)

	for _ = 1, 24 do
		local x = LAKE_CENTER.X + rng:NextNumber(-LAKE_SIZE.X / 2 + 8, LAKE_SIZE.X / 2 - 8)
		local z = LAKE_CENTER.Z + rng:NextNumber(-LAKE_SIZE.Z / 2 + 8, LAKE_SIZE.Z / 2 - 8)
		if (Vector3.new(x, 0, z) - island).Magnitude > 22 and inLake(x, z, 8) then
			local size = rng:NextNumber(3, 5)
			smoothPart(parent, {
				Name = "LilyPad",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.2, size, size),
				CFrame = CFrame.new(x, -0.4, z) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(90, 190, 80),
				CanCollide = false,
			})
			if rng:NextNumber() < 0.4 then
				smoothPart(parent, { Name = "LilyFlower", Shape = Enum.PartType.Ball, Size = Vector3.one * 1, Position = Vector3.new(x, 0, z), Color = Color3.fromRGB(255, 160, 200), CanCollide = false })
			end
		end
	end
	return island
end

-- River: a channel of water with a sandy bed, plus a wooden bridge over it
local function buildRiver(parent)
	for i = 1, #RIVER - 1 do
		local a, b = RIVER[i], RIVER[i + 1]
		local length = (b - a).Magnitude
		local middle = (a + b) / 2
		local along = CFrame.lookAt(middle, b)
		Terrain:FillBlock(along * CFrame.new(0, -1, 0), Vector3.new(RIVER_WIDTH, 6, length + 6), M.Air)
		Terrain:FillBlock(along * CFrame.new(0, -6, 0), Vector3.new(RIVER_WIDTH, 4, length + 6), M.Mud)
		Terrain:FillBlock(along * CFrame.new(0, -2.5, 0), Vector3.new(RIVER_WIDTH, 4, length + 6), M.Water)
	end
	-- round off the bends
	for i = 2, #RIVER - 1 do
		local p = RIVER[i]
		Terrain:FillCylinder(CFrame.new(p.X, -2.5, p.Z), 4, RIVER_WIDTH / 2, M.Water)
	end

	-- Bridge halfway down the river
	local a, b = RIVER[2], RIVER[3]
	local center = (a + b) / 2
	local flow = (b - a).Unit
	local across = Vector3.new(-flow.Z, 0, flow.X)
	local wood = Color3.fromRGB(190, 135, 85)
	local dark = Color3.fromRGB(140, 95, 60)
	local base = CFrame.lookAt(center, center + across)
	local deckLength = RIVER_WIDTH + 8
	smoothPart(parent, { Name = "BridgeDeck", Size = Vector3.new(8, 0.6, deckLength), CFrame = base * CFrame.new(0, 1, 0), Color = wood })
	for _, side in { -1, 1 } do
		-- ramps up onto the bridge at each end
		local ramp = Instance.new("WedgePart")
		ramp.Name = "BridgeRamp"
		ramp.Anchored = true
		ramp.Material = M.SmoothPlastic
		ramp.Color = wood
		ramp.Size = Vector3.new(8, 1.3, 5)
		ramp.CFrame = base * CFrame.new(0, 0.65, side * (deckLength / 2 + 2.5)) * CFrame.Angles(0, side == 1 and 0 or math.pi, 0)
		ramp.Parent = parent
		-- railings
		smoothPart(parent, { Name = "BridgeRail", Size = Vector3.new(0.4, 0.4, deckLength), CFrame = base * CFrame.new(side * 3.8, 3.4, 0), Color = dark })
		for z = -deckLength / 2, deckLength / 2, deckLength / 4 do
			smoothPart(parent, { Name = "BridgePost", Size = Vector3.new(0.5, 2.6, 0.5), CFrame = base * CFrame.new(side * 3.8, 2.3, z), Color = dark })
		end
	end
end

-- Crystal grove: big glowing crystals poking out of the ground (extra pretty at night)
local function buildCrystalGrove(parent)
	Terrain:FillCylinder(CFrame.new(CRYSTAL_GROVE.X, -1.5, CRYSTAL_GROVE.Z), 3, 42, M.Slate)
	local colors = { Color3.fromRGB(180, 120, 255), Color3.fromRGB(110, 220, 255), Color3.fromRGB(255, 130, 220) }
	for i = 1, 16 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local distance = i == 1 and 0 or rng:NextNumber(8, 36)
		local x = CRYSTAL_GROVE.X + math.cos(angle) * distance
		local z = CRYSTAL_GROVE.Z + math.sin(angle) * distance
		local y = groundAt(x, z)
		local color = colors[rng:NextInteger(1, #colors)]
		local scale = i == 1 and 2.2 or rng:NextNumber(0.7, 1.4)
		local cluster = Instance.new("Model")
		cluster.Name = "Crystals"
		for j = 1, rng:NextInteger(3, 5) do
			local height = rng:NextNumber(4, 9) * scale * (j == 1 and 1.4 or 1)
			local width = height * 0.28
			local tilt = CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6.28), rng:NextNumber(-0.5, 0.5))
			local crystal = smoothPart(cluster, {
				Name = "Crystal",
				Size = Vector3.new(width, height, width),
				CFrame = CFrame.new(x, y, z) * tilt * CFrame.new(0, height * 0.35, 0) * CFrame.Angles(0, math.rad(45), 0),
				Color = color,
				Material = Enum.Material.Glass,
				Transparency = 0.2,
				Reflectance = 0.2,
			})
			if j == 1 then
				local light = Instance.new("PointLight")
				light.Color = color
				light.Range = 12 * scale
				light.Brightness = 1.5
				light.Parent = crystal
			end
		end
		cluster.Parent = parent
	end
end

-- A big natural rock arch you can walk under
local function buildRockArch()
	local x, z = ROCK_ARCH.X, ROCK_ARCH.Z
	for _, side in { -1, 1 } do
		Terrain:FillCylinder(CFrame.new(x + side * 17, 12, z), 28, 5.5, M.Rock)
		Terrain:FillBall(Vector3.new(x + side * 17, 1, z), 8, M.Slate)
	end
	Terrain:FillBlock(CFrame.new(x, 27, z), Vector3.new(46, 8, 11), M.Rock)
	Terrain:FillBlock(CFrame.new(x, 31.5, z), Vector3.new(44, 2, 10), M.Grass)
end

-- Autumn grove: orange, red and yellow trees with piles of fallen leaves
local function buildAutumnGrove(parent)
	local leafColors = { Color3.fromRGB(255, 140, 40), Color3.fromRGB(230, 70, 50), Color3.fromRGB(255, 205, 60) }
	for _ = 1, 22 do
		local x = rng:NextNumber(AUTUMN_GROVE.MinX, AUTUMN_GROVE.MaxX)
		local z = rng:NextNumber(AUTUMN_GROVE.MinZ, AUTUMN_GROVE.MaxZ)
		buildTree(parent, Vector3.new(x, groundAt(x, z), z), AUTUMN_KINDS[rng:NextInteger(1, #AUTUMN_KINDS)])
	end
	for _ = 1, 30 do
		local x = rng:NextNumber(AUTUMN_GROVE.MinX - 10, AUTUMN_GROVE.MaxX + 5)
		local z = rng:NextNumber(AUTUMN_GROVE.MinZ - 10, AUTUMN_GROVE.MaxZ + 10)
		local pile = smoothPart(parent, {
			Name = "LeafPile",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * rng:NextNumber(2.5, 4.5),
			Position = Vector3.new(x, groundAt(x, z), z),
			Color = leafColors[rng:NextInteger(1, #leafColors)],
			CanCollide = false,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(1, 0.3, 1)
		mesh.Parent = pile
	end
end

local hillX = 200 -- set properly by Map.Build

-- A random spot on open ground (not in the lake, on the race hill, or inside the plaza),
-- used for spawning pebbles. Returns a Vector3 just above the ground, or nil.
local spotRng = Random.new()
function Map.RandomSpot(ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore or {}
	for _ = 1, 30 do
		local x = spotRng:NextNumber(MIN_X + 20, MAX_X - 20)
		local z = spotRng:NextNumber(MIN_Z + 20, MAX_Z - 20)
		local fromPlaza = fromHub(x, z)
		local nearSpawn = fromPlaza > 64 and fromPlaza < 150 and math.abs(x - hillX) >= 125
		if isClear(x, z, hillX) or nearSpawn then
			local hit = workspace:Raycast(Vector3.new(x, 150, z), Vector3.new(0, -300, 0), params)
			if hit and hit.Material ~= M.Water and hit.Position.Y < 30 then
				return hit.Position
			end
		end
	end
	return nil
end

function Map.Build(track)
	hillX = track.Top.X
	-- The default gray baseplate would cover the grass
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

	setupLighting()
	setupTerrainColors()

	-- Ground (top at y = 0)
	Terrain:FillBlock(CFrame.new(0, -6, 30), Vector3.new(900, 12, 1050), M.Grass)

	-- Spawn plaza

	-- Move the default spawn point (if there is one) out of the middle; players get sent
	-- to their own plot when they spawn anyway (server/Plots.luau)
	for _, spawnPoint in workspace:GetDescendants() do
		if spawnPoint:IsA("SpawnLocation") then
			spawnPoint.CFrame = CFrame.new(HUB + Vector3.new(0, 0.5, 45))
		end
	end

	-- Lake with a sandy beach
	-- (a long rounded oval, built from circles, so there are no square corners)
	for dz = -LAKE_HALF_LENGTH, LAKE_HALF_LENGTH, 4 do
		-- dig out the lake and give it a dark muddy bottom (no sand, grass right up to the water)
		Terrain:FillCylinder(CFrame.new(LAKE_CENTER.X, -5, LAKE_CENTER.Z + dz), 10, LAKE_RADIUS, M.Air)
		Terrain:FillCylinder(CFrame.new(LAKE_CENTER.X, -10, LAKE_CENTER.Z + dz), 3, LAKE_RADIUS, M.Mud)
	end
	for dz = -LAKE_HALF_LENGTH, LAKE_HALF_LENGTH, 4 do
		Terrain:FillCylinder(CFrame.new(LAKE_CENTER.X, -4.5, LAKE_CENTER.Z + dz), 8, LAKE_RADIUS, M.Water)
	end

	-- Paths from the middle out through gaps between the plots: to the lake, and to the autumn grove
	local function gapPoint(degrees, distance)
		local angle = math.rad(degrees)
		return HUB + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
	end
	local lakeNorth = Vector3.new(LAKE_CENTER.X, 0, LAKE_CENTER.Z - (LAKE_SIZE.Z - LAKE_SIZE.X) / 2)
	local lakeTurn = gapPoint(135, 180)
	local lakeShore = lakeNorth + (lakeTurn - lakeNorth).Unit * (LAKE_SIZE.X / 2 + 14)
	local groveTurn = gapPoint(45, 180)
	local groveEnd = Vector3.new(AUTUMN_GROVE.MinX + 10, 0, AUTUMN_GROVE.MinZ - 10)
	local paths = {
		{ gapPoint(135, 56), lakeTurn, false },
		{ lakeTurn, lakeShore, true },
		{ gapPoint(45, 56), groveTurn, false },
		{ groveTurn, groveEnd, true },
	}
	for _, segment in paths do
		path(segment[1], segment[2], 10)
	end

	-- Mountain under the race hill
	buildMountainUnderHill(track)

	-- Mountains all around the edge, with snowy tops
	local function edgeMountain(x, z)
		local radius = rng:NextNumber(55, 85)
		local center = Vector3.new(x, -radius * 0.25, z)
		Terrain:FillBall(center, radius, M.Rock)
		Terrain:FillBall(center + Vector3.new(0, radius * 0.72, 0), radius * 0.38, M.Snow)
	end
	for x = MIN_X - 60, MAX_X + 60, 75 do
		edgeMountain(x + rng:NextNumber(-15, 15), MIN_Z - 70)
		edgeMountain(x + rng:NextNumber(-15, 15), MAX_Z + 70)
	end
	for z = MIN_Z - 60, MAX_Z + 60, 75 do
		edgeMountain(MIN_X - 70, z + rng:NextNumber(-15, 15))
		edgeMountain(MAX_X + 70, z + rng:NextNumber(-15, 15))
	end

	-- Rolling hills and rock spires
	buildHills()

	-- Trees and boulders scattered around
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = workspace

	-- River with a bridge, crystal grove, rock arch, autumn grove
	buildRiver(scenery)
	buildCrystalGrove(scenery)
	buildRockArch()
	buildAutumnGrove(scenery)

	-- Island and lily pads, with a pink tree on the island
	local island = buildLakeDetails(scenery)
	buildTree(scenery, Vector3.new(island.X, groundAt(island.X, island.Z), island.Z))

	-- Trees, boulders, flowers and mushrooms are spread out evenly: the map is split into
	-- a grid and each square gets one thing at a random spot inside it.
	-- (Purely random spots end up in clumps with big empty gaps.)
	local function scatter(cellSize, shift, place)
		for gx = MIN_X - shift, MAX_X, cellSize do
			for gz = MIN_Z - shift, MAX_Z, cellSize do
				local x = gx + cellSize * rng:NextNumber(0.15, 0.85)
				local z = gz + cellSize * rng:NextNumber(0.15, 0.85)
				place(x, z)
			end
		end
	end
	local raceX = track.Top.X

	-- Trees
	scatter(58, 0, function(x, z)
		if isClear(x, z, raceX) then
			buildTree(scenery, Vector3.new(x, groundAt(x, z), z))
		end
	end)

	-- Boulders (in between the trees)
	scatter(116, 29, function(x, z)
		if isClear(x, z, raceX) then
			local radius = rng:NextNumber(3, 7)
			Terrain:FillBall(Vector3.new(x, groundAt(x, z) + radius * 0.2, z), radius, rng:NextNumber() < 0.5 and M.Rock or M.Slate)
		end
	end)

	-- Flower patches (allowed closer to spawn than trees)
	scatter(52, 26, function(x, z)
		if isClear(x, z, raceX) then
			buildFlowerPatch(scenery, Vector3.new(x, groundAt(x, z), z))
		end
	end)

	-- Mushrooms: little clusters, and every few squares a giant one
	local mushroomCount = 0
	scatter(70, 47, function(x, z)
		if not isClear(x, z, raceX) then
			return
		end
		mushroomCount += 1
		if mushroomCount % 4 == 0 then
			buildMushroom(scenery, Vector3.new(x, groundAt(x, z) - 0.3, z), rng:NextNumber(4, 6))
		else
			for _ = 1, rng:NextInteger(2, 4) do
				local mx, mz = x + rng:NextNumber(-3, 3), z + rng:NextNumber(-3, 3)
				buildMushroom(scenery, Vector3.new(mx, groundAt(mx, mz) - 0.1, mz), rng:NextNumber(0.7, 1.3))
			end
		end
	end)

	-- A fairy ring: a circle of little mushrooms
	for i = 1, 14 do
		local angle = (i / 14) * math.pi * 2
		local x, z = FAIRY_RING.X + math.cos(angle) * 8, FAIRY_RING.Z + math.sin(angle) * 8
		buildMushroom(scenery, Vector3.new(x, groundAt(x, z) - 0.1, z), rng:NextNumber(0.8, 1.2))
	end
	buildMushroom(scenery, Vector3.new(FAIRY_RING.X, groundAt(FAIRY_RING.X, FAIRY_RING.Z) - 0.3, FAIRY_RING.Z), 3)

	-- Fences along the paths outside the plot ring (between the plots there isn't room)
	for _, segment in paths do
		if segment[3] then
			fenceAlong(scenery, segment[1], segment[2], 10)
		end
	end

	-- Clouds
	buildClouds(scenery)

	-- Bushes around the edge of the plaza, leaving room for the walkways out to the plots
	for i = 0, 35 do
		local degrees = i * 10
		local nearWalkway = math.abs(((degrees - 22.5) % 45 + 45) % 45 - 22.5) > 13 -- walkways are at 22.5 + 45n
		if not nearWalkway then
			local angle = math.rad(degrees)
			buildBush(scenery, HUB + Vector3.new(math.cos(angle) * 69, 0, math.sin(angle) * 69))
		end
	end

end

return Map
