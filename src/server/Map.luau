-- Builds the world when the game starts: grassy valley, spawn plaza, lake,
-- paths, trees, boulders, a mountain under the race hill, and mountains around the edge.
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

-- Bright, sunny, colorful lighting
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
			if hit and hit.Material ~= M.Water and hit.Position.Y < 15 then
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

	-- Trees and boulders scattered around
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = workspace

	local trees, boulders = 0, 0
	for _ = 1, 600 do
		if trees >= 70 and boulders >= 35 then
			break
		end
		local x = rng:NextNumber(MIN_X, MAX_X)
		local z = rng:NextNumber(MIN_Z, MAX_Z)
		if isClear(x, z, track.Top.X) then
			if trees < 70 then
				buildTree(scenery, Vector3.new(x, 0, z))
				trees += 1
			else
				local radius = rng:NextNumber(3, 8)
				Terrain:FillBall(Vector3.new(x, radius * 0.2, z), radius, rng:NextNumber() < 0.5 and M.Rock or M.Slate)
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
			buildFlowerPatch(scenery, Vector3.new(x, 0, z))
			patches += 1
		end
	end

	-- Bushes around the edge of the spawn plaza, with gaps to walk through
	for i = 0, 23 do
		if i % 3 ~= 0 then -- every third spot is left open
			local angle = (i / 24) * math.pi * 2
			buildBush(scenery, Vector3.new(math.cos(angle) * 60, 0, -10 + math.sin(angle) * 60))
		end
	end

end

return Map
