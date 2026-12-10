-- Builds the decoration models players place on their plots (the list and prices are in shared/Customize.luau).
-- Each model is built standing on the ground at (0, 0, 0); move it with model:PivotTo().
-- Used by the server (the real ones) and by players' screens (the see-through preview while placing).
local DecorModels = {}

local rgb = Color3.fromRGB
local M = Enum.Material
local WOOD, DARK_WOOD, METAL, STONE = rgb(150, 105, 65), rgb(100, 68, 45), rgb(80, 80, 88), rgb(150, 145, 140)
local GOLD = rgb(255, 205, 60)
local CYL = CFrame.Angles(0, 0, math.pi / 2) -- cylinders lie on their side; this stands them up

local function p(model, size, cf, color, material, extra)
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material or M.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in extra or {} do
		part[key] = value
	end
	part.Parent = model
	return part
end

local function cyl(model, height, diameter, cf, color, material, extra)
	extra = extra or {}
	extra.Shape = Enum.PartType.Cylinder
	return p(model, Vector3.new(height, diameter, diameter), cf * CYL, color, material, extra)
end

local function ball(model, diameter, cf, color, material, extra)
	extra = extra or {}
	extra.Shape = Enum.PartType.Ball
	return p(model, Vector3.one * diameter, cf, color, material, extra)
end

local function light(part, color, range)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 12
	l.Brightness = 1.3
	l.Shadows = false
	l.Parent = part
end

local function fire(part, size)
	local f = Instance.new("Fire")
	f.Size = size or 3
	f.Heat = 6
	f.Parent = part
end

local NO = { CanCollide = false }

-- A cute rock face on a ball (for statues)
local function rockStatue(model, at, size, color, material, glow)
	local body = ball(model, size, at, color, material)
	for _, side in { -1, 1 } do
		ball(model, size * 0.16, at * CFrame.new(side * size * 0.17, size * 0.08, -size * 0.45), rgb(20, 20, 25), M.SmoothPlastic, NO)
	end
	p(model, Vector3.new(size * 0.22, size * 0.06, size * 0.05), at * CFrame.new(0, -size * 0.12, -size * 0.48), rgb(70, 30, 40), M.SmoothPlastic, NO)
	if glow then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = glow
		sparkles.Parent = body
	end
	return body
end

local builders = {}

builders.Torch = function(m)
	p(m, Vector3.new(0.5, 4, 0.5), CFrame.new(0, 2, 0), DARK_WOOD, M.Wood)
	local head = p(m, Vector3.new(0.9, 0.7, 0.9), CFrame.new(0, 4.3, 0), rgb(255, 160, 60), M.Neon, NO)
	fire(head, 2)
	light(head, rgb(255, 170, 90), 14)
end

builders.Barrels = function(m)
	for i, at in { Vector3.new(-1.3, 0, 0), Vector3.new(1.3, 0, 0), Vector3.new(0, 3, 0) } do
		local c = CFrame.new(at + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, i, 0)
		cyl(m, 3, 2.4, c, WOOD, M.Wood)
		for _, y in { -1.05, 1.05 } do
			cyl(m, 0.25, 2.55, c * CFrame.new(0, y, 0), METAL, M.Metal, NO)
		end
	end
end

builders.Crates = function(m)
	for _, c in { { -1.4, 1.5, 0, 3 }, { 1.5, 1.3, 0.3, 2.6 }, { -0.3, 4.1, 0.1, 2.2 } } do
		local at = CFrame.new(c[1], c[2], c[3]) * CFrame.Angles(0, c[1] * 0.2, 0)
		p(m, Vector3.one * c[4], at, rgb(175, 130, 80), M.WoodPlanks)
		for _, y in { -c[4] / 2 + 0.25, c[4] / 2 - 0.25 } do
			p(m, Vector3.new(c[4] + 0.1, 0.3, c[4] + 0.1), at * CFrame.new(0, y, 0), DARK_WOOD, M.Wood, NO)
		end
	end
end

builders.LanternPost = function(m)
	p(m, Vector3.new(0.6, 8, 0.6), CFrame.new(0, 4, 0), METAL, M.Metal)
	p(m, Vector3.new(2.6, 0.3, 0.3), CFrame.new(1, 7.8, 0), METAL, M.Metal, NO)
	local glow = p(m, Vector3.new(0.9, 1.2, 0.9), CFrame.new(2, 6.9, 0), rgb(255, 200, 110), M.Neon, NO)
	p(m, Vector3.new(1.2, 0.3, 1.2), CFrame.new(2, 7.6, 0), rgb(45, 45, 50), M.Metal, NO)
	light(glow, rgb(255, 200, 120), 16)
end

builders.Bench = function(m)
	p(m, Vector3.new(6, 0.4, 2), CFrame.new(0, 1.8, 0), WOOD, M.WoodPlanks)
	p(m, Vector3.new(6, 1.6, 0.3), CFrame.new(0, 2.9, 0.9), WOOD, M.WoodPlanks)
	for _, x in { -2.6, 2.6 } do
		p(m, Vector3.new(0.4, 1.6, 1.8), CFrame.new(x, 0.8, 0), METAL, M.Metal)
	end
end

builders.Crystals = function(m, accent)
	local colors = { rgb(190, 120, 255), rgb(120, 210, 255), accent }
	for i = 1, 7 do
		local angle = i * 0.9
		local h = 2 + (i % 3) * 1.3
		p(m, Vector3.new(0.9, h, 0.9), CFrame.new(math.cos(angle) * (i % 2) * 1.2, h / 2, math.sin(angle) * (i % 2) * 1.2) * CFrame.Angles(math.sin(i) * 0.4, angle, math.cos(i) * 0.4), colors[i % 3 + 1], M.Neon)
	end
	light(m:GetChildren()[1], rgb(170, 140, 255), 12)
end

builders.Flag = function(m, accent)
	p(m, Vector3.new(0.4, 10, 0.4), CFrame.new(0, 5, 0), METAL, M.Metal)
	ball(m, 0.8, CFrame.new(0, 10.2, 0), GOLD, M.Foil, NO)
	p(m, Vector3.new(4, 2.6, 0.1), CFrame.new(2.2, 8.4, 0), accent, M.Fabric, NO)
end

builders.Mushroom = function(m, accent)
	cyl(m, 3, 1.2, CFrame.new(0, 1.5, 0), rgb(240, 230, 210), M.SmoothPlastic)
	local cap = ball(m, 4, CFrame.new(0, 3, 0), accent, M.Neon)
	cap.Size = Vector3.new(4, 2, 4)
	light(cap, accent, 12)
	for i = 1, 3 do
		ball(m, 0.6, CFrame.new(math.cos(i * 2) * 1.2, 3.8, math.sin(i * 2) * 1.2), rgb(255, 255, 255), M.SmoothPlastic, NO)
	end
end

builders.PickRack = function(m)
	for _, x in { -2, 2 } do
		p(m, Vector3.new(0.4, 4, 0.4), CFrame.new(x, 2, 0), DARK_WOOD, M.Wood)
	end
	p(m, Vector3.new(4.8, 0.3, 0.4), CFrame.new(0, 3.6, 0), DARK_WOOD, M.Wood)
	for i, x in { -1.2, 0, 1.2 } do
		local tool = CFrame.new(x, 1.9, -0.4) * CFrame.Angles(0, 0, (i - 2) * 0.12)
		p(m, Vector3.new(0.25, 3.4, 0.25), tool, rgb(140, 95, 55), M.Wood, NO)
		p(m, Vector3.new(0.3, 0.3, 2), tool * CFrame.new(0, 1.7, 0), rgb(165, 170, 180), M.Metal, NO)
	end
end

builders.Campfire = function(m)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		ball(m, 0.9, CFrame.new(math.cos(a) * 1.6, 0.4, math.sin(a) * 1.6), STONE, M.Slate)
	end
	for i = 1, 3 do
		p(m, Vector3.new(0.4, 0.4, 2.6), CFrame.new(0, 0.5, 0) * CFrame.Angles(0, i * 1.05, 0.2), DARK_WOOD, M.Wood, NO)
	end
	local flame = p(m, Vector3.new(0.8, 0.6, 0.8), CFrame.new(0, 0.8, 0), rgb(255, 140, 40), M.Neon, NO)
	fire(flame, 4)
	light(flame, rgb(255, 150, 70), 16)
end

builders.OreCart = function(m)
	p(m, Vector3.new(4, 0.4, 2.8), CFrame.new(0, 1, 0), METAL, M.Metal)
	for _, x in { -1.9, 1.9 } do
		p(m, Vector3.new(0.3, 1.8, 2.8), CFrame.new(x, 1.9, 0), METAL, M.Metal)
	end
	for _, z in { -1.3, 1.3 } do
		p(m, Vector3.new(4, 1.8, 0.3), CFrame.new(0, 1.9, z), METAL, M.Metal)
	end
	for _, x in { -1.3, 1.3 } do
		for _, z in { -1.1, 1.1 } do
			cyl(m, 0.3, 1, CFrame.new(x, 0.5, z) * CFrame.Angles(0, 0, -math.pi / 2) * CFrame.Angles(0, math.pi / 2, 0), rgb(35, 35, 40), M.Metal)
		end
	end
	for i = 1, 6 do
		ball(m, 0.9, CFrame.new((i % 3 - 1) * 1, 2.7 + (i > 3 and 0.4 or 0), (i > 3 and 0.5 or -0.5)), i % 2 == 0 and GOLD or rgb(120, 110, 105), i % 2 == 0 and M.Neon or M.Slate, NO)
	end
end

builders.Trophy = function(m)
	p(m, Vector3.new(2.4, 1, 2.4), CFrame.new(0, 0.5, 0), rgb(60, 60, 70), M.Marble)
	cyl(m, 1.4, 0.5, CFrame.new(0, 1.7, 0), rgb(200, 205, 215), M.Metal)
	local cup = cyl(m, 1.8, 1.8, CFrame.new(0, 3.3, 0), rgb(200, 205, 215), M.Metal)
	for _, side in { -1, 1 } do
		p(m, Vector3.new(0.3, 1.2, 0.3), CFrame.new(side * 1.1, 3.4, 0), rgb(200, 205, 215), M.Metal, NO)
	end
	return cup
end

builders.GoldTrophy = function(m)
	p(m, Vector3.new(3.4, 1.4, 3.4), CFrame.new(0, 0.7, 0), rgb(40, 40, 50), M.Marble)
	cyl(m, 2, 0.8, CFrame.new(0, 2.4, 0), GOLD, M.Foil)
	local cup = cyl(m, 2.6, 2.8, CFrame.new(0, 4.7, 0), GOLD, M.Foil)
	for _, side in { -1, 1 } do
		p(m, Vector3.new(0.4, 1.8, 0.4), CFrame.new(side * 1.7, 4.8, 0), GOLD, M.Foil, NO)
	end
	ball(m, 0.9, CFrame.new(0, 6.5, 0), rgb(255, 240, 150), M.Neon, NO)
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = GOLD
	sparkles.Parent = cup
end

builders.GoldPile = function(m)
	local r = Random.new(5)
	for i = 1, 22 do
		local layer = i <= 12 and 0 or (i <= 19 and 1 or 2)
		local spread = 2.4 - layer * 0.8
		ball(m, r:NextNumber(0.8, 1.3), CFrame.new(r:NextNumber(-spread, spread), 0.5 + layer * 0.8, r:NextNumber(-spread, spread)), GOLD, i % 4 == 0 and M.Neon or M.Foil, NO)
	end
	p(m, Vector3.new(5, 0.4, 5), CFrame.new(0, 0.2, 0), GOLD, M.Foil, { Transparency = 1 })
end

builders.Fountain = function(m)
	cyl(m, 1.4, 9, CFrame.new(0, 0.7, 0), STONE, M.Cobblestone)
	cyl(m, 0.3, 7.6, CFrame.new(0, 1.3, 0), rgb(90, 200, 255), M.Glass, { Transparency = 0.2, CanCollide = false })
	cyl(m, 3, 1.2, CFrame.new(0, 2.6, 0), STONE, M.Marble)
	cyl(m, 0.6, 3.4, CFrame.new(0, 4.2, 0), STONE, M.Marble)
	local top = ball(m, 1, CFrame.new(0, 4.8, 0), rgb(120, 210, 255), M.Neon, NO)
	local water = Instance.new("ParticleEmitter")
	water.Color = ColorSequence.new(rgb(170, 230, 255))
	water.Size = NumberSequence.new(0.4, 0.1)
	water.Transparency = NumberSequence.new(0.2, 1)
	water.Lifetime = NumberRange.new(0.8, 1)
	water.Speed = NumberRange.new(6, 8)
	water.SpreadAngle = Vector2.new(25, 25)
	water.Acceleration = Vector3.new(0, -25, 0)
	water.Rate = 40
	water.Parent = top
end

builders.GemTree = function(m, accent)
	cyl(m, 6, 1, CFrame.new(0, 3, 0), rgb(110, 90, 80), M.Slate)
	for i = 1, 4 do
		local a = i * math.pi / 2
		p(m, Vector3.new(0.5, 3, 0.5), CFrame.new(math.cos(a) * 1, 5.4, math.sin(a) * 1) * CFrame.Angles(math.sin(a) * 0.7, 0, -math.cos(a) * 0.7), rgb(110, 90, 80), M.Slate, NO)
	end
	local colors = { rgb(255, 110, 200), rgb(110, 210, 255), rgb(190, 120, 255), accent }
	for i = 1, 12 do
		local a = i * 0.52
		local gem = p(m, Vector3.new(1, 1, 1), CFrame.new(math.cos(a) * (1.4 + i % 3 * 0.6), 6 + (i % 4) * 0.8, math.sin(a) * (1.4 + i % 3 * 0.6)) * CFrame.Angles(0.6, a, 0.6), colors[i % 4 + 1], M.Neon, NO)
		if i == 1 then
			light(gem, rgb(220, 160, 255), 16)
		end
	end
end

builders.Shelf = function(m)
	for _, x in { -3, 3 } do
		p(m, Vector3.new(0.4, 6, 1.6), CFrame.new(x, 3, 0), DARK_WOOD, M.WoodPlanks)
	end
	local colors = { rgb(140, 140, 145), rgb(90, 210, 90), rgb(70, 150, 255), rgb(180, 90, 255), rgb(255, 195, 40), rgb(255, 70, 150) }
	for row, y in { 0.2, 2.2, 4.2 } do
		p(m, Vector3.new(6.4, 0.3, 1.6), CFrame.new(0, y, 0), WOOD, M.WoodPlanks)
		for i = 1, 3 do
			ball(m, 1, CFrame.new(-3 + i * 1.5, y + 0.65, 0), colors[(row - 1) * 2 + (i % 2) + 1], M.Slate, NO)
		end
	end
	p(m, Vector3.new(6.4, 0.3, 1.6), CFrame.new(0, 6.1, 0), WOOD, M.WoodPlanks)
end

builders.RockStatue = function(m)
	p(m, Vector3.new(5, 1.6, 5), CFrame.new(0, 0.8, 0), STONE, M.Marble)
	rockStatue(m, CFrame.new(0, 4.4, 0), 5.5, rgb(160, 160, 165), M.Marble)
end

builders.Geode = function(m)
	local shell = ball(m, 7, CFrame.new(0, 3.2, 0), rgb(110, 95, 90), M.Slate)
	shell.Size = Vector3.new(7, 6.4, 7)
	local colors = { rgb(190, 110, 255), rgb(140, 80, 230), rgb(230, 160, 255) }
	for i = 1, 10 do
		local a = i * 0.63
		p(m, Vector3.new(0.8, 2 + i % 3, 0.8), CFrame.new(math.cos(a) * 1.8, 3.2 + math.sin(i) * 1.4, -3.1) * CFrame.Angles(math.pi / 2 + math.sin(a) * 0.5, 0, math.cos(a) * 0.5), colors[i % 3 + 1], M.Neon, NO)
	end
	p(m, Vector3.new(5, 4.6, 0.6), CFrame.new(0, 3.2, -3.3), rgb(60, 30, 90), M.Neon, NO)
	light(m:GetChildren()[#m:GetChildren()], rgb(190, 120, 255), 18)
end

builders.LegendStatue = function(m)
	p(m, Vector3.new(6, 2, 6), CFrame.new(0, 1, 0), rgb(50, 45, 55), M.Marble)
	p(m, Vector3.new(6.4, 0.4, 6.4), CFrame.new(0, 2.1, 0), GOLD, M.Foil)
	rockStatue(m, CFrame.new(0, 5.6, 0), 6.5, rgb(255, 195, 40), M.Foil, GOLD)
end

builders.MythicStatue = function(m)
	p(m, Vector3.new(7, 2.4, 7), CFrame.new(0, 1.2, 0), rgb(40, 30, 50), M.Marble)
	p(m, Vector3.new(7.4, 0.4, 7.4), CFrame.new(0, 2.5, 0), rgb(255, 70, 150), M.Neon)
	local body = rockStatue(m, CFrame.new(0, 7, 0), 7.5, rgb(255, 90, 170), M.Neon, rgb(255, 120, 200))
	light(body, rgb(255, 100, 180), 20)
	for i = 1, 4 do
		local a = i * math.pi / 2
		ball(m, 1.2, CFrame.new(math.cos(a) * 5, 8.5, math.sin(a) * 5), rgb(255, 200, 240), M.Neon, NO)
	end
end

-- Builds decoration `id`. `accent` colors the parts that use your plot color.
function DecorModels.Build(id, accent)
	local build = builders[id]
	if not build then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = id
	build(model, accent or rgb(255, 200, 80))
	model.WorldPivot = CFrame.new()
	return model
end

return DecorModels
