-- The center hub: a round stone plaza with a fountain and a golden rock statue in the middle.
-- Eight stations stand in a circle around the fountain, facing it. Going around:
-- 4 Rock Rollers, the Mutation Station, 2 Pet Rollers, the Sell Station.
-- Flower planters sit between them, and walkways lead to every plot.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockModel = require(script.Parent.RockModel)
local applyStuds = require(script.Parent.Studs)

local Hub = {}

local CENTER = Config.HubCenter
local PLAZA_RADIUS = 62
local STATION_COUNT = 8

-- The circle of stations, in order (each one 45 degrees apart, starting on the north side).
-- They sit between the walkways (walkways are at 22.5 + 45n degrees).
local SLOTS = {
	Roller1 = 0,
	Roller2 = 1,
	Roller3 = 2,
	Roller4 = 3,
	Mutation = 4,
	Pet1 = 5,
	Pet2 = 6,
	Sell = 7,
}

-- Direction (flat) from the center to a slot in the circle
local function slotDirection(slot)
	local angle = math.rad(-90 + slot * 45)
	return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

-- Where a roller stands. Rollers are built with their front (+Z), so it faces the fountain.
function Hub.RollerCFrame(index)
	local direction = slotDirection(SLOTS["Roller" .. index] or (index - 1))
	local position = CENTER + direction * 34
	return CFrame.lookAt(position, position + direction) -- so +Z points at the middle
end

-- Where a Pet Roller stands (1 or 2), built the same way as the rock rollers (+Z faces the fountain)
function Hub.PetRollerCFrame(index)
	local direction = slotDirection(SLOTS["Pet" .. index])
	local position = CENTER + direction * 34
	return CFrame.lookAt(position, position + direction)
end

-- Where the Mutation Station stands. Its front (-Z, the arch) faces the fountain.
function Hub.StationCFrame()
	local direction = slotDirection(SLOTS.Mutation)
	local position = CENTER + direction * 38
	return CFrame.lookAt(position, position - direction)
end

-- Where the Sell Station stands, with its front (-Z, the counter) facing the fountain
function Hub.SellCFrame()
	local direction = slotDirection(SLOTS.Sell)
	local position = CENTER + direction * 40
	return CFrame.lookAt(position, position - direction)
end

-- Where the Top Plots leaderboard stands: near the edge of the plaza beside the walkway between
-- the Sell Station and the first roller, facing the fountain
function Hub.LeaderboardCFrame()
	local angle = math.rad(-124)
	local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local position = CENTER + direction * 57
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
	local base = CENTER + direction * 22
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


	-- Plaza floor: light stone with darker rings
	disc(model, "PlazaTrim", PLAZA_RADIUS + 1.5, 1, 0, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic) -- white edge
	disc(model, "Plaza", PLAZA_RADIUS, 1.1, 0.02, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
	disc(model, "PlazaRing", 46, 1.12, 0.03, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
	disc(model, "PlazaInner", 44, 1.14, 0.04, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
	disc(model, "PlazaCenter", 16, 1.16, 0.05, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)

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
					Color = Color3.fromRGB(255, 255, 255), -- all white and smooth
					Material = Enum.Material.SmoothPlastic,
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

	-- Spots for the two Pet Rollers (coming soon): a round pad with a sign for now
	for index = 1, 2 do
		local cf = Hub.PetRollerCFrame(index)
		part(model, {
			Name = "PetPad",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.6, 10, 10),
			CFrame = cf * CFrame.new(0, 0.85, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(255, 170, 220),
		})
		local marker = part(model, {
			Name = "PetPadMarker",
			Size = Vector3.new(1, 1, 1),
			CFrame = cf * CFrame.new(0, 1.2, 0),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
		})
		RockModel.AddLabel(marker, "PET ROLLER\nComing soon!", Color3.fromRGB(255, 170, 220), 5)
	end

	-- Planters between the stations (closer to the fountain, so they don't crowd the stations)
	for i = 1, STATION_COUNT do
		local angle = math.rad(-90 + (i - 0.5) * 45)
		buildPlanter(model, Vector3.new(math.cos(angle), 0, math.sin(angle)))
	end

	-- Walkways from the plaza out to each plot's entrance (plots are at 22.5 + 45n degrees)
	for i = 0, 7 do
		local angle = math.rad(22.5 + i * 45)
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local from = CENTER + direction * (PLAZA_RADIUS - 1)
		local to = CENTER + direction * 114 -- the plots' entrances (server/Plots.luau: ring radius 150 - half a plot 38 + 2)
		local middle = (from + to) / 2
		applyStuds(part(model, {
			Name = "Walkway",
			Size = Vector3.new(9, 0.4, (to - from).Magnitude),
			CFrame = CFrame.lookAt(middle + Vector3.new(0, 0.2, 0), to + Vector3.new(0, 0.2, 0)),
			Color = Color3.fromRGB(255, 150, 45), -- bright orange path with white edges
			Material = Enum.Material.Plastic,
		}), 4 / 3)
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
