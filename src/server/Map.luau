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

local function buildTree(parent, position)
	local tree = Instance.new("Model")
	tree.Name = "Tree"

	local height = rng:NextNumber(10, 16)
	local trunk = Instance.new("Part")
	trunk.Name = "Trunk"
	trunk.Anchored = true
	trunk.Shape = Enum.PartType.Cylinder
	trunk.Size = Vector3.new(height, 2.2, 2.2)
	trunk.CFrame = CFrame.new(position + Vector3.new(0, height / 2 - 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	trunk.Color = Color3.fromRGB(110, 75, 50)
	trunk.Material = M.Wood
	trunk.Parent = tree

	local green = Color3.fromRGB(70, 150 + rng:NextInteger(-20, 25), 60)
	for i = 1, 3 do
		local leaves = Instance.new("Part")
		leaves.Name = "Leaves"
		leaves.Anchored = true
		leaves.Shape = Enum.PartType.Ball
		leaves.Size = Vector3.one * rng:NextNumber(7, 11)
		local spread = i == 1 and Vector3.zero or Vector3.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(-2, 1), rng:NextNumber(-2.5, 2.5))
		leaves.Position = position + Vector3.new(0, height, 0) + spread
		leaves.Color = green
		leaves.Material = M.Grass
		leaves.Parent = tree
	end

	tree.Parent = parent
end

function Map.Build(track)
	-- The default gray baseplate would cover the grass
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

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

	-- A little haze so the far mountains fade nicely
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.3
		atmosphere.Offset = 0.2
		atmosphere.Parent = Lighting
	end
end

return Map
