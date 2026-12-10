-- Builds a cute rock character: a ball with eyes and rosy cheeks.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RockData = require(ReplicatedStorage.Shared.RockData)

local RockModel = {}

local BLACK = Color3.fromRGB(20, 20, 25)
local WHITE = Color3.new(1, 1, 1)
local PINK = Color3.fromRGB(255, 140, 170)

-- Glues a bit onto the rock at its current spot relative to the rock. A Weld remembers that
-- offset, so the face stays put even if the rock is moved before it goes into the world.
-- (A WeldConstraint doesn't, which left faces floating next to the rocks.)
local function stick(body, bit)
	local weld = Instance.new("Weld")
	weld.Part0 = body
	weld.Part1 = bit
	weld.C0 = body.CFrame:ToObjectSpace(bit.CFrame)
	weld.Parent = bit
end

-- Sticks a small ball onto the rock. `offset` is measured in rock-sizes from the center.
local function addBit(body, size, color, offset, scale)
	local bit = Instance.new("Part")
	bit.Name = "FaceBit"
	bit.Shape = Enum.PartType.Ball
	bit.Size = Vector3.one * size * scale
	bit.Color = color
	bit.Material = Enum.Material.SmoothPlastic
	bit.CanCollide = false
	bit.CanTouch = false
	bit.CanQuery = false
	bit.Massless = true
	bit.CFrame = body.CFrame * CFrame.new(offset * size)

	stick(body, bit)

	bit.Parent = body
end

-- Sticks any shaped bit onto the rock. Positions and sizes are in rock-sizes,
-- so accessories look the same on a tiny pet and a big race rock.
local function attach(body, size, opts)
	local bit = Instance.new("Part")
	bit.Name = opts.name or "Accessory"
	bit.Shape = opts.shape or Enum.PartType.Block
	bit.Size = (opts.size or Vector3.one * 0.1) * size
	bit.Color = opts.color or WHITE
	bit.Material = opts.material or Enum.Material.SmoothPlastic
	bit.Transparency = opts.transparency or 0
	bit.Reflectance = opts.reflectance or 0
	bit.CanCollide = false
	bit.CanTouch = false
	bit.CanQuery = false
	bit.Massless = true
	local placement = opts.cframe or CFrame.new(opts.offset or Vector3.zero)
	bit.CFrame = body.CFrame * (placement - placement.Position + placement.Position * size)
	if opts.squash then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = opts.squash
		mesh.Parent = bit
	end
	stick(body, bit)
	bit.Parent = body
	return bit
end

-- A flat patch lying on the rock's surface in direction `dir` (used for craters)
local function surfacePatch(body, size, dir, scale, color)
	local point = dir.Unit * 0.47
	attach(body, size, {
		shape = Enum.PartType.Ball,
		size = Vector3.one * scale,
		cframe = CFrame.lookAt(point, point * 2),
		squash = Vector3.new(1, 1, 0.3),
		color = color,
	})
end

local function addFire(body, size, color, secondary)
	local holder = attach(body, size, { offset = Vector3.new(0, 0.45, 0), size = Vector3.one * 0.05, transparency = 1 })
	local fire = Instance.new("Fire")
	fire.Size = math.max(size * 1.3, 2)
	fire.Heat = size * 3
	fire.Color = color
	fire.SecondaryColor = secondary
	fire.Parent = holder
end

local ACCESSORIES = {}

function ACCESSORIES.Sprout(body, size)
	local green = Color3.fromRGB(110, 200, 80)
	attach(body, size, { shape = Enum.PartType.Cylinder, size = Vector3.new(0.22, 0.05, 0.05), cframe = CFrame.new(0, 0.58, 0) * CFrame.Angles(0, 0, math.rad(90)), color = green })
	for _, side in { -1, 1 } do
		attach(body, size, {
			shape = Enum.PartType.Ball,
			size = Vector3.one * 0.18,
			cframe = CFrame.new(side * 0.08, 0.7, 0) * CFrame.Angles(0, 0, side * -0.6),
			squash = Vector3.new(1.4, 0.45, 0.9),
			color = green,
		})
	end
end

function ACCESSORIES.Mustache(body, size)
	for _, side in { -1, 1 } do
		attach(body, size, {
			shape = Enum.PartType.Ball,
			size = Vector3.one * 0.13,
			cframe = CFrame.new(side * 0.08, -0.04, -0.46) * CFrame.Angles(0, 0, side * 0.35),
			squash = Vector3.new(1.8, 0.7, 0.8),
			color = Color3.fromRGB(85, 55, 35),
		})
	end
end

function ACCESSORIES.Cap(body, size)
	local red = Color3.fromRGB(235, 75, 75)
	attach(body, size, { shape = Enum.PartType.Ball, size = Vector3.one * 0.66, offset = Vector3.new(0, 0.36, 0), squash = Vector3.new(1, 0.6, 1), color = red })
	attach(body, size, { size = Vector3.new(0.42, 0.04, 0.26), cframe = CFrame.new(0, 0.4, -0.32) * CFrame.Angles(-0.25, 0, 0), color = red })
end

function ACCESSORIES.Moss(body, size)
	local spots = { { 0, 0.45, 0, 0.3 }, { 0.17, 0.4, 0.1, 0.24 }, { -0.16, 0.41, -0.05, 0.22 }, { 0.04, 0.38, 0.22, 0.22 } }
	for _, spot in spots do
		attach(body, size, {
			shape = Enum.PartType.Ball,
			size = Vector3.one * spot[4],
			offset = Vector3.new(spot[1], spot[2], spot[3]),
			squash = Vector3.new(1, 0.5, 1),
			color = Color3.fromRGB(85, 175, 75),
			material = Enum.Material.Grass,
		})
	end
end

function ACCESSORIES.Bow(body, size)
	local pink = Color3.fromRGB(255, 120, 175)
	for _, x in { 0.04, 0.27 } do
		attach(body, size, { shape = Enum.PartType.Ball, size = Vector3.one * 0.19, offset = Vector3.new(x, 0.44, 0.05), squash = Vector3.new(1, 0.8, 0.5), color = pink })
	end
	attach(body, size, { shape = Enum.PartType.Ball, size = Vector3.one * 0.09, offset = Vector3.new(0.155, 0.46, 0.05), color = Color3.fromRGB(255, 80, 140) })
end

function ACCESSORIES.Fin(body, size)
	attach(body, size, {
		shape = Enum.PartType.Ball,
		size = Vector3.one * 0.34,
		cframe = CFrame.new(0, 0.52, 0.08) * CFrame.Angles(0.35, 0, 0),
		squash = Vector3.new(0.22, 1, 1),
		color = Color3.fromRGB(80, 160, 235),
	})
end

function ACCESSORIES.Crystals(body, size, info)
	local color = info.AccessoryColor or Color3.fromRGB(170, 230, 255)
	local spikes = {
		{ Vector3.new(0, 0.56, 0.04), Vector3.new(0.11, 0.32, 0.11), CFrame.Angles(0, 0.7, 0.12) },
		{ Vector3.new(0.14, 0.5, 0.08), Vector3.new(0.08, 0.24, 0.08), CFrame.Angles(0, 0.3, -0.55) },
		{ Vector3.new(-0.13, 0.5, 0.1), Vector3.new(0.08, 0.22, 0.08), CFrame.Angles(0.2, 0, 0.55) },
	}
	for _, spike in spikes do
		attach(body, size, { size = spike[2], cframe = CFrame.new(spike[1]) * spike[3], color = color, material = Enum.Material.Neon, transparency = 0.15 })
	end
end

function ACCESSORIES.Flame(body, size)
	addFire(body, size, Color3.fromRGB(255, 120, 30), Color3.fromRGB(255, 220, 80))
end

function ACCESSORIES.Crown(body, size, info)
	local color = info.AccessoryColor or Color3.fromRGB(255, 205, 50)
	attach(body, size, {
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.12, 0.38, 0.38),
		cframe = CFrame.new(0, 0.48, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color = color,
		reflectance = 0.3,
	})
	for i = 1, 5 do
		local angle = (i / 5) * math.pi * 2
		attach(body, size, { shape = Enum.PartType.Ball, size = Vector3.one * 0.09, offset = Vector3.new(math.cos(angle) * 0.17, 0.58, math.sin(angle) * 0.17), color = color, reflectance = 0.3 })
	end
	attach(body, size, { shape = Enum.PartType.Ball, size = Vector3.one * 0.08, offset = Vector3.new(0, 0.48, -0.19), color = Color3.fromRGB(255, 60, 100), material = Enum.Material.Neon })
end

function ACCESSORIES.Meteor(body, size)
	local dark = Color3.fromRGB(40, 25, 45)
	surfacePatch(body, size, Vector3.new(0.6, 0.5, 0.3), 0.16, dark)
	surfacePatch(body, size, Vector3.new(-0.5, 0.2, 0.6), 0.13, dark)
	surfacePatch(body, size, Vector3.new(0.3, -0.4, 0.7), 0.12, dark)
	addFire(body, size, Color3.fromRGB(180, 90, 255), Color3.fromRGB(255, 140, 60))
end

-- Returns a Part (not yet parented). The face looks toward the part's front (-Z).
-- `key` is a rock Id, or a mutated one like "MossyMo@Golden".
function RockModel.Create(key, size)
	local info, mutation = RockData.Parse(key)
	info = info or RockData.Rocks[1]

	local body = Instance.new("Part")
	body.Name = RockData.GetDisplayName(key)
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.one * size
	body.Color = info.Color
	body.Material = info.Material or Enum.Material.Slate
	body.Transparency = info.Transparency or 0
	body.Reflectance = info.Reflectance or 0

	if mutation and mutation.Name == "Golden" then
		body.Color = info.Color:Lerp(mutation.Color, 0.75)
		body.Material = Enum.Material.Foil
		body.Reflectance = 0.15
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = mutation.Color
		sparkles.Parent = body
	elseif mutation and mutation.Name == "Rainbow" then
		body.Material = Enum.Material.SmoothPlastic
		CollectionService:AddTag(body, "RainbowRock") -- players' screens cycle its color
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.new(1, 1, 1)
		sparkles.Parent = body
	end

	-- eyes
	addBit(body, size, BLACK, Vector3.new(-0.17, 0.1, -0.42), 0.18)
	addBit(body, size, BLACK, Vector3.new(0.17, 0.1, -0.42), 0.18)
	-- sparkle in the eyes
	addBit(body, size, WHITE, Vector3.new(-0.15, 0.14, -0.5), 0.06)
	addBit(body, size, WHITE, Vector3.new(0.19, 0.14, -0.5), 0.06)
	-- cheeks
	addBit(body, size, PINK, Vector3.new(-0.28, -0.05, -0.38), 0.12)
	addBit(body, size, PINK, Vector3.new(0.28, -0.05, -0.38), 0.12)
	-- little smile
	attach(body, size, {
		name = "Mouth",
		shape = Enum.PartType.Ball,
		size = Vector3.one * 0.1,
		offset = Vector3.new(0, -0.12, -0.465),
		squash = Vector3.new(1.8, 0.8, 0.6),
		color = Color3.fromRGB(70, 30, 40),
	})

	local accessory = info.Accessory and ACCESSORIES[info.Accessory]
	if accessory then
		accessory(body, size, info)
	end

	return body
end

-- Floating name tag above a part.
function RockModel.AddLabel(part, text, color, height)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(200, 36)
	-- StudsOffset is measured from the camera's view, so the label stays above the part
	-- even when the part is rotated or rolling.
	gui.StudsOffset = Vector3.new(0, height or (part.Size.Y / 2 + 1.5), 0)
	gui.MaxDistance = 120

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Parent = gui

	gui.Parent = part
	return gui
end

return RockModel
