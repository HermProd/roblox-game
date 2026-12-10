-- The center hub: a round stone plaza with a fountain and a golden rock statue in the middle.
-- The 4 rollers and the Mutation Station stand in a circle around the fountain, facing out
-- toward the player plots. Flower planters sit between them, and walkways lead to every plot.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockModel = require(script.Parent.RockModel)

local Hub = {}

local CENTER = Config.HubCenter
local PLAZA_RADIUS = 62
local STATION_COUNT = 5 -- 4 rollers + the Mutation Station

-- Direction (flat) from the center to station number `i` (1-4 = rollers, 5 = Mutation Station).
-- The Mutation Station is on the north side; the rollers go around from there.
local function stationDirection(i)
	local step = (i % STATION_COUNT) -- station 5 -> 0 (north)
	local angle = math.rad(-90 + step * 72)
	return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

-- Where a roller stands. Rollers are built with their front (+Z), so it faces the fountain.
function Hub.RollerCFrame(index)
	local direction = stationDirection(index)
	local position = CENTER + direction * 29
	return CFrame.lookAt(position, position + direction) -- so +Z points at the middle
end

-- Where the Mutation Station stands. Its front (-Z, the arch) faces the fountain.
function Hub.StationCFrame()
	local direction = stationDirection(STATION_COUNT)
	local position = CENTER + direction * 38
	return CFrame.lookAt(position, position - direction)
end

-- Where the Sell Station stands: on the plaza between the first roller and the Mutation Station,
-- with its front (-Z, the counter) facing the fountain.
-- Where the Top Plots leaderboard stands: across from the Sell Station, facing the fountain
function Hub.LeaderboardCFrame()
	local angle = math.rad(-126)
	local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local position = CENTER + direction * 50
	return CFrame.lookAt(position, position - direction)
end

function Hub.SellCFrame()
	local angle = math.rad(-54)
	local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local position = CENTER + direction * 50
	return CFrame.lookAt(position, position - direction)
end

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- cylinders lie on their side by default

local function disc(parent, name, radius, height, y, color, material)
	return part(parent, {
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = CFrame.new(CENTER + Vector3.new(0, y, 0)) * UPRIGHT,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

local function buildFountain(model)
	-- basin
	disc(model, "FountainBase", 11, 1.2, 1.1, Color3.fromRGB(190, 180, 170), Enum.Material.Cobblestone)
	disc(model, "FountainRim", 10, 2.2, 1.6, Color3.fromRGB(215, 205, 195), Enum.Material.Marble)
	local water = disc(model, "FountainWater", 9, 0.3, 2.5, Color3.fromRGB(90, 200, 255), Enum.Material.Glass)
	water.Transparency = 0.25
	water.CanCollide = false
	-- pillar
	disc(model, "FountainPillar", 2.2, 6, 5, Color3.fromRGB(215, 205, 195), Enum.Material.Marble)
	disc(model, "FountainTop", 3.2, 0.8, 8.3, Color3.fromRGB(255, 205, 70), Enum.Material.Neon)

	-- water spraying up and falling back into the basin
	local spray = Instance.new("ParticleEmitter")
	spray.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	spray.Color = ColorSequence.new(Color3.fromRGB(170, 230, 255))
	spray.Size = NumberSequence.new(0.5, 0.2)
	spray.Transparency = NumberSequence.new(0.2, 1)
	spray.Lifetime = NumberRange.new(1, 1.4)
	spray.Speed = NumberRange.new(10, 13)
	spray.SpreadAngle = Vector2.new(25, 25)
	spray.Acceleration = Vector3.new(0, -25, 0)
	spray.Rate = 60
	spray.EmissionDirection = Enum.NormalId.Right -- the cylinder is on its side, so "Right" is up
	spray.LightEmission = 0.4
	spray.Parent = water

	-- a big golden rock statue on top, slowly turning (players' screens spin it)
	local statue = RockModel.Create("PebblePete@Golden", 7)
	statue.Name = "RockStatue"
	statue.Anchored = true
	statue.CanCollide = false
	local spot = CENTER + Vector3.new(0, 12.4, 0)
	statue.CFrame = CFrame.new(spot)
	statue:SetAttribute("BaseCFrame", statue.CFrame)
	CollectionService:AddTag(statue, "SlowSpin")
	statue.Parent = model

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 120)
	light.Range = 26
	light.Brightness = 1.2
	light.Parent = statue
end

local function buildPlanter(model, direction)
	local base = CENTER + direction * 33
	part(model, {
		Name = "Planter",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 7, 7),
		CFrame = CFrame.new(base + Vector3.new(0, 1.3, 0)) * UPRIGHT,
		Color = Color3.fromRGB(200, 150, 110),
		Material = Enum.Material.Brick,
	})
	part(model, {
		Name = "PlanterSoil",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 6.2, 6.2),
		CFrame = CFrame.new(base + Vector3.new(0, 2.35, 0)) * UPRIGHT,
		Color = Color3.fromRGB(95, 70, 50),
	})
	part(model, { Name = "PlanterBush", Shape = Enum.PartType.Ball, Size = Vector3.one * 4, Position = base + Vector3.new(0, 3.6, 0), Color = Color3.fromRGB(90, 190, 80) })
	local colors = { Color3.fromRGB(255, 120, 160), Color3.fromRGB(255, 220, 90), Color3.fromRGB(180, 130, 255), Color3.fromRGB(255, 255, 255) }
	for i = 1, 6 do
		local angle = i * (math.pi / 3)
		part(model, {
			Name = "Flower",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 1,
			Position = base + Vector3.new(math.cos(angle) * 2.4, 3, math.sin(angle) * 2.4),
			Color = colors[(i - 1) % #colors + 1],
			CanCollide = false,
		})
	end
end

function Hub.Build()
	local model = Instance.new("Model")
	model.Name = "Hub"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	-- No grass poking through the plaza: swap the grass under it for stone
	workspace.Terrain:FillCylinder(CFrame.new(CENTER + Vector3.new(0, -2, 0)), 4, PLAZA_RADIUS + 4, Enum.Material.Cobblestone)

	-- Plaza floor: light stone with darker rings
	disc(model, "PlazaTrim", PLAZA_RADIUS + 1.5, 1, 0, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic) -- white edge
	disc(model, "Plaza", PLAZA_RADIUS, 1.1, 0.02, Color3.fromRGB(230, 222, 208), Enum.Material.SmoothPlastic)
	disc(model, "PlazaRing", 46, 1.12, 0.03, Color3.fromRGB(205, 190, 170), Enum.Material.SmoothPlastic)
	disc(model, "PlazaInner", 44, 1.14, 0.04, Color3.fromRGB(230, 222, 208), Enum.Material.SmoothPlastic)
	disc(model, "PlazaCenter", 16, 1.16, 0.05, Color3.fromRGB(255, 200, 90), Enum.Material.SmoothPlastic)

	-- Bright green checkerboard tiles with studs, like a classic cartoon floor
	local TILE = 6
	for ix = -11, 10 do
		for iz = -11, 10 do
			local x, z = (ix + 0.5) * TILE, (iz + 0.5) * TILE
			local far = math.sqrt((math.abs(x) + TILE / 2) ^ 2 + (math.abs(z) + TILE / 2) ^ 2)
			local near = math.sqrt(math.max(0, math.abs(x) - TILE / 2) ^ 2 + math.max(0, math.abs(z) - TILE / 2) ^ 2)
			if far <= PLAZA_RADIUS - 0.5 and near >= 16.5 then
				part(model, {
					Name = "PlazaTile",
					Size = Vector3.new(TILE, 0.2, TILE),
					CFrame = CFrame.new(CENTER + Vector3.new(x, 0.62, z)),
					Color = (ix + iz) % 2 == 0 and Color3.fromRGB(115, 225, 75) or Color3.fromRGB(90, 200, 60),
					Material = Enum.Material.Plastic,
					TopSurface = Enum.SurfaceType.Studs,
				})
			end
		end
	end

	-- a little glowing star pattern around the fountain
	for i = 1, 10 do
		local angle = (i / 10) * math.pi * 2
		part(model, {
			Name = "PlazaGem",
			Size = Vector3.new(1.2, 0.1, 1.2),
			CFrame = CFrame.new(CENTER + Vector3.new(math.cos(angle) * 14, 0.62, math.sin(angle) * 14)) * CFrame.Angles(0, angle + math.rad(45), 0),
			Color = i % 2 == 0 and Color3.fromRGB(255, 205, 70) or Color3.fromRGB(120, 210, 255),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end

	buildFountain(model)

	-- Planters between the stations
	for i = 1, STATION_COUNT do
		local angle = math.rad(-90 + (i - 0.5) * 72)
		buildPlanter(model, Vector3.new(math.cos(angle), 0, math.sin(angle)))
	end

	-- Walkways from the plaza out to each plot's entrance (plots are at 22.5 + 45n degrees)
	for i = 0, 7 do
		local angle = math.rad(22.5 + i * 45)
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local from = CENTER + direction * (PLAZA_RADIUS - 1)
		local to = CENTER + direction * 114 -- the plots' entrances (server/Plots.luau: ring radius 150 - half a plot 38 + 2)
		local middle = (from + to) / 2
		workspace.Terrain:FillBlock(CFrame.lookAt(middle, to) * CFrame.new(0, -2, 0), Vector3.new(13, 4, (to - from).Magnitude + 4), Enum.Material.Cobblestone)
		part(model, {
			Name = "Walkway",
			Size = Vector3.new(9, 0.4, (to - from).Magnitude),
			CFrame = CFrame.lookAt(middle + Vector3.new(0, 0.2, 0), to + Vector3.new(0, 0.2, 0)),
			Color = Color3.fromRGB(255, 150, 45), -- bright orange path with white edges
			Material = Enum.Material.Plastic,
			TopSurface = Enum.SurfaceType.Studs,
		})
		for _, side in { -1, 1 } do
			part(model, {
				Name = "WalkwayEdge",
				Size = Vector3.new(0.8, 0.5, (to - from).Magnitude),
				CFrame = CFrame.lookAt(middle + Vector3.new(0, 0.25, 0), to + Vector3.new(0, 0.25, 0)) * CFrame.new(side * 4.9, 0, 0),
				Color = Color3.fromRGB(255, 255, 255),
			})
		end
	end

	model.Parent = workspace
end

return Hub
