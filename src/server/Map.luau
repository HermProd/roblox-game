-- Builds the world when the game starts: grassy valley, spawn plaza, lake,
-- paths, trees, boulders, a mountain under the race hill, and mountains around the edge.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Map = {}

local Terrain = workspace.Terrain
local M = Enum.Material

-- Size of the playable area (ground goes a bit past this)
local MIN_X, MAX_X = -400, 400
local MIN_Z, MAX_Z = -480, 600

local LAKE_CENTER = Vector3.new(-220, 0, 140)
local LAKE_SIZE = Vector3.new(140, 0, 180)

local rng = Random.new(7) -- same map every time

-- Fills a solid column of terrain from underground up to `top`.
local function column(x, z, width, depth, top, material)
	local bottom = -12
	if top <= bottom + 1 then
		return
	end
	Terrain:FillBlock(CFrame.new(x, (top + bottom) / 2, z), Vector3.new(width, top - bottom, depth), material)
end

-- A flat strip of path from a to b.
local function path(a, b, width)
	a = Vector3.new(a.X, -1, a.Z)
	b = Vector3.new(b.X, -1, b.Z)
	Terrain:FillBlock(CFrame.lookAt((a + b) / 2, b), Vector3.new(width, 2, (b - a).Magnitude + width), M.Ground)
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
end

local function isClear(x, z, hillX)
	if x < MIN_X or x > MAX_X or z < MIN_Z or z > MAX_Z then
		return false
	end
	if Vector2.new(x, z).Magnitude < 75 then
		return false -- spawn plaza and rollers
	end
	if math.abs(x - hillX) < 125 then
		return false -- race hill
	end
	if math.abs(x - LAKE_CENTER.X) < LAKE_SIZE.X / 2 + 20 and math.abs(z - LAKE_CENTER.Z) < LAKE_SIZE.Z / 2 + 20 then
		return false -- lake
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

local function buildTree(parent, position)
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

	local kind = TREE_KINDS[rng:NextNumber() < 0.25 and 3 or rng:NextInteger(1, 2)]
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
	Terrain:SetMaterialColor(M.Sand, Color3.fromRGB(255, 230, 165))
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
	{ -300, -350, 40 }, { -170, -420, 35 }, { -330, -150, 35 }, { -120, -250, 30 }, { 20, -260, 28 },
	{ -330, 330, 40 }, { -200, 430, 38 }, { -60, 480, 32 }, { -80, 260, 26 }, { 365, -300, 24 }, { 365, 250, 24 },
}

-- Tall rock pillars with grassy tops
local SPIRES = { { -385, 40, 7, 40 }, { -110, -440, 6, 32 }, { 370, 80, 8, 46 }, { -250, -230, 5, 26 }, { 360, -120, 6, 34 } }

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

-- A wooden post with a warm glowing lantern on top
local function buildLantern(parent, x, z)
	local y = groundAt(x, z)
	smoothPart(parent, { Name = "LanternPost", Size = Vector3.new(0.6, 7, 0.6), Position = Vector3.new(x, y + 3.5, z), Color = Color3.fromRGB(120, 85, 60) })
	local lamp = smoothPart(parent, {
		Name = "Lantern",
		Size = Vector3.new(1.4, 1.6, 1.4),
		Position = Vector3.new(x, y + 7.6, z),
		Color = Color3.fromRGB(255, 225, 170),
		CanCollide = false,
	})
	smoothPart(parent, { Name = "LanternCap", Size = Vector3.new(1.8, 0.3, 1.8), Position = Vector3.new(x, y + 8.5, z), Color = Color3.fromRGB(70, 55, 45), CanCollide = false })
	CollectionService:AddTag(lamp, "Lantern") -- switched on at night by client/DayNight.luau
	local light = Instance.new("PointLight")
	light.Enabled = false
	light.Color = Color3.fromRGB(255, 190, 110)
	light.Range = 22
	light.Brightness = 1.6
	light.Shadows = false
	light.Parent = lamp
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
		for d = 20 + (side + 1) * 10, length - 10, 40 do
			local spot = Vector3.new(a.X, 0, a.Z) + forward * d + offset * 1.25
			buildLantern(parent, spot.X, spot.Z)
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
	for _ = 1, 18 do
		local center = Vector3.new(rng:NextNumber(-500, 500), rng:NextNumber(170, 240), rng:NextNumber(-550, 650))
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
	Terrain:FillCylinder(CFrame.new(island.X, -3, island.Z), 6, 16, M.Sand)
	Terrain:FillCylinder(CFrame.new(island.X, -0.5, island.Z), 2, 12, M.Grass)

	for _ = 1, 16 do
		local x = LAKE_CENTER.X + rng:NextNumber(-LAKE_SIZE.X / 2 + 8, LAKE_SIZE.X / 2 - 8)
		local z = LAKE_CENTER.Z + rng:NextNumber(-LAKE_SIZE.Z / 2 + 8, LAKE_SIZE.Z / 2 - 8)
		if (Vector3.new(x, 0, z) - island).Magnitude > 22 then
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
		local fromPlaza = Vector2.new(x, z + 10).Magnitude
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
	Terrain:FillBlock(CFrame.new(0, -6, 60), Vector3.new(1000, 12, 1300), M.Grass)

	-- Spawn plaza
	Terrain:FillCylinder(CFrame.new(0, -1, -10), 2, 55, M.Cobblestone)

	-- Lake with a sandy beach
	Terrain:FillBlock(CFrame.new(LAKE_CENTER.X, -5, LAKE_CENTER.Z), Vector3.new(LAKE_SIZE.X + 30, 10, LAKE_SIZE.Z + 30), M.Sand)
	Terrain:FillBlock(CFrame.new(LAKE_CENTER.X, -4.5, LAKE_CENTER.Z), Vector3.new(LAKE_SIZE.X, 8, LAKE_SIZE.Z), M.Water)

	-- Paths: spawn to the lake, and spawn to the bottom of the race hill
	path(Vector3.new(-40, 0, 20), Vector3.new(LAKE_CENTER.X + LAKE_SIZE.X / 2 + 10, 0, LAKE_CENTER.Z - 20), 12)
	path(Vector3.new(30, 0, 40), Vector3.new(track.Bottom.X - 50, 0, track.Bottom.Z + 60), 12)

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

	-- Island and lily pads, with a pink tree on the island
	local island = buildLakeDetails(scenery)
	buildTree(scenery, Vector3.new(island.X, groundAt(island.X, island.Z), island.Z))

	local trees, boulders = 0, 0
	for _ = 1, 600 do
		if trees >= 90 and boulders >= 35 then
			break
		end
		local x = rng:NextNumber(MIN_X, MAX_X)
		local z = rng:NextNumber(MIN_Z, MAX_Z)
		if isClear(x, z, track.Top.X) then
			if trees < 90 then
				buildTree(scenery, Vector3.new(x, groundAt(x, z), z))
				trees += 1
			else
				local radius = rng:NextNumber(3, 8)
				Terrain:FillBall(Vector3.new(x, groundAt(x, z) + radius * 0.2, z), radius, rng:NextNumber() < 0.5 and M.Rock or M.Slate)
				boulders += 1
			end
		end
	end

	-- Flower patches (allowed closer to spawn than trees)
	local patches = 0
	for _ = 1, 800 do
		if patches >= 90 then
			break
		end
		local x = rng:NextNumber(MIN_X, MAX_X)
		local z = rng:NextNumber(MIN_Z, MAX_Z)
		local nearPlaza = Vector2.new(x, z + 10).Magnitude < 62
		if not nearPlaza and (isClear(x, z, track.Top.X) or Vector2.new(x, z).Magnitude < 120) and math.abs(x - track.Top.X) >= 125 then
			buildFlowerPatch(scenery, Vector3.new(x, groundAt(x, z), z))
			patches += 1
		end
	end

	-- Mushrooms: little clusters, plus a few giant ones
	local mushrooms, giants = 0, 0
	for _ = 1, 400 do
		if mushrooms >= 25 and giants >= 6 then
			break
		end
		local x = rng:NextNumber(MIN_X, MAX_X)
		local z = rng:NextNumber(MIN_Z, MAX_Z)
		if isClear(x, z, track.Top.X) then
			if giants < 6 then
				buildMushroom(scenery, Vector3.new(x, groundAt(x, z) - 0.3, z), rng:NextNumber(4, 6))
				giants += 1
			else
				for _ = 1, rng:NextInteger(2, 4) do
					local mx, mz = x + rng:NextNumber(-3, 3), z + rng:NextNumber(-3, 3)
					buildMushroom(scenery, Vector3.new(mx, groundAt(mx, mz) - 0.1, mz), rng:NextNumber(0.7, 1.3))
				end
				mushrooms += 1
			end
		end
	end

	-- Fences along the paths
	fenceAlong(scenery, Vector3.new(-40, 0, 20), Vector3.new(LAKE_CENTER.X + LAKE_SIZE.X / 2 + 10, 0, LAKE_CENTER.Z - 20), 12)
	fenceAlong(scenery, Vector3.new(30, 0, 40), Vector3.new(track.Bottom.X - 50, 0, track.Bottom.Z + 60), 12)

	-- Lanterns around the spawn plaza (none on the roller side)
	for i = 0, 11 do
		local angle = math.rad(i * 30 + 15)
		local x, z = math.cos(angle) * 50, -10 + math.sin(angle) * 50
		if z > -30 then
			buildLantern(scenery, x, z)
		end
	end

	-- Clouds
	buildClouds(scenery)

	-- Bushes around the edge of the spawn plaza, with gaps to walk through
	for i = 0, 23 do
		if i % 3 ~= 0 then -- every third spot is left open
			local angle = (i / 24) * math.pi * 2
			buildBush(scenery, Vector3.new(math.cos(angle) * 60, 0, -10 + math.sin(angle) * 60))
		end
	end

end

return Map
