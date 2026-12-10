-- Builds the world when the game starts: a grassy valley around the plaza and the ring of
-- player plots, closed in by rocky mountains just behind the plots, and the race hill
-- (far away from the main map, so it's only seen during races).
local Lighting = game:GetService("Lighting")

local Map = {}

local Terrain = workspace.Terrain
local M = Enum.Material

-- The middle of the map: rollers and Mutation Station, with the player plots in a ring around it
-- (plots are built by server/Plots.luau; this must match Plots.Hub)
local HUB = Vector3.new(0, 0, -20) -- must match Config.HubCenter (server/Hub.luau builds the plaza)
local BORDER = 166 -- the edge of the map: just behind the plots (their back corners are ~158 from the middle)

local rng = Random.new(7) -- same map every time

-- Fills a solid column of terrain from underground up to `top`.
local function column(x, z, width, depth, top, material)
	local bottom = -12
	if top <= bottom + 1 then
		return
	end
	Terrain:FillBlock(CFrame.new(x, (top + bottom) / 2, z), Vector3.new(width, top - bottom, depth), material)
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

-- A random spot on open ground inside the border (not in the plaza), used for spawning pebbles.
-- Returns a Vector3 just above the ground, or nil.
local spotRng = Random.new()
function Map.RandomSpot(ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore or {}
	for _ = 1, 30 do
		local angle = spotRng:NextNumber(0, math.pi * 2)
		local distance = math.sqrt(spotRng:NextNumber(66 ^ 2, (BORDER - 8) ^ 2)) -- spread evenly over the area
		local x, z = HUB.X + math.cos(angle) * distance, HUB.Z + math.sin(angle) * distance
		local hit = workspace:Raycast(Vector3.new(x, 150, z), Vector3.new(0, -300, 0), params)
		if hit and hit.Instance == Terrain and hit.Material ~= M.Water and hit.Position.Y < 30 then -- open ground only (not on plots)
			return hit.Position
		end
	end
	return nil
end

function Map.Build(track)
	-- The default gray baseplate would cover the grass
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

	setupLighting()
	setupTerrainColors()

	-- Ground (top at y = 0)
	Terrain:FillBlock(CFrame.new(HUB.X, -6, HUB.Z), Vector3.new(700, 12, 700), M.Grass)

	-- Move the default spawn point (if there is one) out of the middle; players get sent
	-- to their own plot when they spawn anyway (server/Plots.luau)
	for _, spawnPoint in workspace:GetDescendants() do
		if spawnPoint:IsA("SpawnLocation") then
			spawnPoint.CFrame = CFrame.new(HUB + Vector3.new(0, 0.5, 45))
		end
	end

	-- Mountain under the race hill
	buildMountainUnderHill(track)

	-- The border: rocky cliffs right behind the plots, with big snowy mountains behind them
	for degrees = 0, 357, 5 do
		local angle = math.rad(degrees + rng:NextNumber(-1.5, 1.5))
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local radius = rng:NextNumber(20, 30)
		local cliff = HUB + out * (BORDER + radius - 2)
		Terrain:FillBall(cliff + Vector3.new(0, radius * 0.25, 0), radius, rng:NextNumber() < 0.6 and M.Rock or M.Slate)
	end
	for degrees = 0, 350, 12 do
		local angle = math.rad(degrees + rng:NextNumber(-4, 4))
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local radius = rng:NextNumber(50, 70)
		local center = HUB + out * (BORDER + 30 + radius * 0.8) + Vector3.new(0, -radius * 0.2, 0)
		Terrain:FillBall(center, radius, M.Rock)
		Terrain:FillBall(center + Vector3.new(0, radius * 0.72, 0), radius * 0.38, M.Snow)
	end
	-- an invisible wall so nobody climbs out
	local walls = Instance.new("Folder")
	walls.Name = "Border"
	walls.Parent = workspace
	local sides = 48
	local wallLength = 2 * (BORDER + 2) * math.sin(math.pi / sides) + 2
	for i = 1, sides do
		local angle = (i / sides) * math.pi * 2
		local spot = HUB + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (BORDER + 2)
		local wall = Instance.new("Part")
		wall.Name = "BorderWall"
		wall.Anchored = true
		wall.Transparency = 1
		wall.CanQuery = false
		wall.CanTouch = false
		wall.Size = Vector3.new(wallLength, 400, 2)
		wall.CFrame = CFrame.lookAt(spot + Vector3.new(0, 190, 0), HUB + Vector3.new(0, 190, 0))
		wall.Parent = walls
	end

	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = workspace

	-- Trees, flowers and mushrooms in the gaps between the plots (plots are at 22.5 + 45n degrees,
	-- so the gaps are at 0, 45, 90... degrees)
	for i = 0, 7 do
		local angle = math.rad(i * 45)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local side = Vector3.new(-out.Z, 0, out.X)
		local function spot(distance, sideways)
			local p = HUB + out * distance + side * sideways
			return Vector3.new(p.X, groundAt(p.X, p.Z), p.Z)
		end
		buildTree(scenery, spot(128, rng:NextNumber(-3, 3)))
		buildTree(scenery, spot(150, rng:NextNumber(-4, 4)))
		buildFlowerPatch(scenery, spot(100, rng:NextNumber(-4, 4)))
		if i % 2 == 0 then
			buildMushroom(scenery, spot(112, 6) - Vector3.new(0, 0.3, 0), rng:NextNumber(3.5, 5))
		else
			for _ = 1, rng:NextInteger(3, 5) do
				buildMushroom(scenery, spot(112 + rng:NextNumber(-3, 3), rng:NextNumber(-5, 5)) - Vector3.new(0, 0.1, 0), rng:NextNumber(0.7, 1.3))
			end
		end
		buildFlowerPatch(scenery, spot(140, rng:NextNumber(-6, 6)))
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
