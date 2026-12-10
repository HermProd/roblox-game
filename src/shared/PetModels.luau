-- Builds a pet's 3D model from its Look in shared/PetData.luau: a cute chibi creature made
-- of rounded parts. The front (face) points toward -Z. Used on the server (pets that follow you,
-- the Pet Roller displays) and on players' screens (pet pictures in menus).
-- Everything comes back anchored, with an invisible "Root" part as the PrimaryPart.
local PetData = require(script.Parent.PetData)

local PetModels = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.fromRGB(25, 25, 35)
local GOLD = Color3.fromRGB(255, 205, 60)
local M = Enum.Material

local function basePart(model, className, size, cf, color, material)
	local p = Instance.new(className)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.Parent = model
	return p
end

-- a stretched ball (ellipsoid)
local function ell(model, size, cf, color, material)
	local p = basePart(model, "Part", size, cf, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function box(model, size, cf, color, material)
	return basePart(model, "Part", size, cf, color, material)
end

local function wedge(model, size, cf, color, material)
	return basePart(model, "WedgePart", size, cf, color, material)
end

local function at(x, y, z)
	return CFrame.new(x, y, z)
end

local RAINBOW = {
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 180, 60),
	Color3.fromRGB(255, 240, 90),
	Color3.fromRGB(100, 230, 120),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(190, 110, 255),
}

-- a pointy crystal (a stretched box turned on its edge)
local function crystal(model, cf, height, color)
	box(model, Vector3.new(0.35, height, 0.35), cf * CFrame.Angles(0, math.rad(45), 0), color, M.Neon)
end

local function addEyes(model, headCF, headSize, look)
	local frontZ = -headSize.Z / 2 + 0.05
	for _, side in { -1, 1 } do
		local eye = headCF * at(side * headSize.X * 0.22, headSize.Y * 0.08, frontZ)
		ell(model, Vector3.new(0.3, 0.42, 0.16), eye, BLACK)
		ell(model, Vector3.new(0.11, 0.13, 0.06), eye * at(-side * 0.04, 0.1, -0.07), WHITE, M.Neon)
		if look.Patches then -- panda eye patches
			ell(model, Vector3.new(0.48, 0.58, 0.1), eye * at(0, 0, 0.04) * CFrame.Angles(0, 0, side * 0.4), look.Accent)
		end
	end
	-- rosy cheeks
	for _, side in { -1, 1 } do
		ell(model, Vector3.new(0.26, 0.14, 0.06), headCF * at(side * headSize.X * 0.33, -headSize.Y * 0.12, frontZ + 0.08), Color3.fromRGB(255, 150, 170))
	end
end

local function addEars(model, headCF, headSize, look)
	local kind = look.Ears
	local top = headSize.Y / 2
	local color = look.Patches and look.Accent or look.Body
	for _, side in { -1, 1 } do
		local x = side * headSize.X * 0.3
		if kind == "Round" then
			ell(model, Vector3.new(0.5, 0.5, 0.2), headCF * at(x, top - 0.05, 0.05), color)
			ell(model, Vector3.new(0.3, 0.3, 0.1), headCF * at(x, top - 0.05, -0.04), look.Belly)
		elseif kind == "Long" then
			ell(model, Vector3.new(0.34, 1.2, 0.2), headCF * at(x * 0.8, top + 0.45, 0.05) * CFrame.Angles(0, 0, -side * 0.15), color)
			ell(model, Vector3.new(0.18, 0.9, 0.1), headCF * at(x * 0.8, top + 0.45, -0.04) * CFrame.Angles(0, 0, -side * 0.15), look.Accent)
		elseif kind == "Pointy" then
			wedge(model, Vector3.new(0.12, 0.7, 0.5), headCF * at(x * 1.1, top + 0.2, 0) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, -side * 0.25), color)
			wedge(model, Vector3.new(0.13, 0.45, 0.3), headCF * at(x * 1.1, top + 0.13, -0.04) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, -side * 0.25), look.Belly)
		elseif kind == "Tufts" then
			ell(model, Vector3.new(0.2, 0.55, 0.2), headCF * at(x * 1.2, top + 0.1, 0) * CFrame.Angles(0, 0, -side * 0.5), look.Accent)
		elseif kind == "Antennae" then
			local base = headCF * at(x * 0.6, top - 0.1, 0)
			box(model, Vector3.new(0.08, 0.7, 0.08), base * at(side * 0.12, 0.35, 0) * CFrame.Angles(0, 0, -side * 0.3), BLACK)
			ell(model, Vector3.new(0.22, 0.22, 0.22), base * at(side * 0.25, 0.7, 0), look.Accent, M.Neon)
		end
	end
end

local function addTail(model, backCF, look)
	local kind = look.Tail
	if kind == "Short" then
		ell(model, Vector3.new(0.4, 0.4, 0.4), backCF, look.Body)
	elseif kind == "Puff" then
		ell(model, Vector3.new(0.6, 0.6, 0.6), backCF, WHITE)
	elseif kind == "Thin" then
		box(model, Vector3.new(0.1, 0.1, 1.2), backCF * at(0, 0.25, 0.5) * CFrame.Angles(0.5, 0, 0), look.Accent)
	elseif kind == "Fluffy" then
		ell(model, Vector3.new(0.6, 0.6, 1.4), backCF * at(0, 0.45, 0.45) * CFrame.Angles(0.7, 0, 0), look.Body)
		ell(model, Vector3.new(0.45, 0.45, 0.5), backCF * at(0, 0.95, 0.95) * CFrame.Angles(0.7, 0, 0), look.Belly)
	elseif kind == "Long" then
		for i = 1, 4 do
			local s = 0.55 - i * 0.1
			ell(model, Vector3.new(s, s, 0.6), backCF * at(0, -0.05 * i, i * 0.4), look.Body)
		end
	elseif kind == "Flame" then
		ell(model, Vector3.new(0.4, 0.4, 1.1), backCF * at(0, 0.2, 0.45) * CFrame.Angles(0.4, 0, 0), look.Body)
		ell(model, Vector3.new(0.6, 0.8, 0.6), backCF * at(0, 0.55, 1.0), look.Accent, M.Neon)
		ell(model, Vector3.new(0.35, 0.5, 0.35), backCF * at(0, 0.8, 1.05), GOLD, M.Neon)
	elseif kind == "Glowbulb" then
		ell(model, Vector3.new(0.8, 0.7, 0.8), backCF * at(0, 0, 0.2), look.Belly, M.Neon)
	elseif kind == "Nine" then
		for i = -2, 2 do
			local tilt = CFrame.Angles(0.7, i * 0.35, 0)
			ell(model, Vector3.new(0.4, 0.4, 1.3), backCF * tilt * at(0, 0, 0.6), look.Body)
			ell(model, Vector3.new(0.3, 0.3, 0.45), backCF * tilt * at(0, 0, 1.2), look.Accent, M.Neon)
		end
	elseif kind == "Rainbow" then
		for i, color in RAINBOW do
			ell(model, Vector3.new(0.16, 0.25, 1.2), backCF * at((i - 3.5) * 0.1, 0.25, 0.5) * CFrame.Angles(0.6, 0, 0), color)
		end
	end
end

local function addWings(model, bodyCF, bodySize, look)
	local kind = look.Wings
	if not kind then
		return
	end
	for _, side in { -1, 1 } do
		local root = bodyCF * at(side * bodySize.X * 0.45, bodySize.Y * 0.2, 0.1)
		if kind == "Bat" then
			wedge(model, Vector3.new(0.1, 0.9, 1.4), root * at(side * 0.6, 0.25, 0) * CFrame.Angles(0, 0, side * 1.1), look.Accent)
			wedge(model, Vector3.new(0.1, 0.7, 1.0), root * at(side * 1.0, 0.0, 0.2) * CFrame.Angles(math.pi, 0, side * 1.4), look.Accent)
		elseif kind == "Feather" then
			for i = 0, 2 do
				ell(model, Vector3.new(0.18, 0.5, 1.2 - i * 0.2), root * at(side * (0.35 + i * 0.3), 0.15 + i * 0.12, 0.05 * i) * CFrame.Angles(0, 0, side * (0.9 + i * 0.25)), i == 2 and look.Accent or look.Body)
			end
		elseif kind == "Bug" then
			local wing = ell(model, Vector3.new(0.08, 0.55, 1.1), root * at(side * 0.45, 0.35, 0.2) * CFrame.Angles(0.3, 0, side * 0.9), Color3.fromRGB(220, 240, 255), M.Glass)
			wing.Transparency = 0.4
		end
	end
end

local function addHorn(model, headCF, headSize, look)
	local kind = look.Horn
	local top = headSize.Y / 2
	if kind == "One" then
		wedge(model, Vector3.new(0.18, 0.9, 0.3), headCF * at(0, top + 0.35, -0.25) * CFrame.Angles(0, math.rad(90), 0), GOLD, M.Neon)
		wedge(model, Vector3.new(0.18, 0.9, 0.3), headCF * at(0, top + 0.35, -0.25) * CFrame.Angles(0, math.rad(-90), 0), GOLD, M.Neon)
	elseif kind == "Two" then
		for _, side in { -1, 1 } do
			ell(model, Vector3.new(0.18, 0.6, 0.18), headCF * at(side * 0.3, top + 0.15, 0.15) * CFrame.Angles(-0.4, 0, -side * 0.3), look.Belly)
		end
	elseif kind == "Crown" then
		box(model, Vector3.new(0.9, 0.3, 0.9), headCF * at(0, top + 0.05, 0), GOLD, M.Foil)
		for i = 0, 3 do
			local angle = i * math.pi / 2 + math.pi / 4
			wedge(model, Vector3.new(0.12, 0.35, 0.2), headCF * at(math.cos(angle) * 0.38, top + 0.35, math.sin(angle) * 0.38) * CFrame.Angles(0, -angle, 0), GOLD, M.Foil)
		end
		ell(model, Vector3.new(0.2, 0.2, 0.1), headCF * at(0, top + 0.05, -0.46), Color3.fromRGB(255, 60, 80), M.Neon)
	end
end

local function addBack(model, bodyCF, bodySize, look)
	local kind = look.Back
	local top = bodySize.Y / 2
	if kind == "Quills" then
		for i = -2, 2 do
			for row = 0, 1 do
				ell(model, Vector3.new(0.12, 0.7, 0.12), bodyCF * at(i * 0.3, top - 0.05 - row * 0.15, 0.1 + row * 0.4) * CFrame.Angles(0.9, 0, i * 0.25), look.Accent)
			end
		end
	elseif kind == "Spots" then
		for i, offset in { Vector3.new(-0.35, 0, -0.2), Vector3.new(0.3, 0, 0.1), Vector3.new(-0.1, 0, 0.6), Vector3.new(0.4, 0, -0.6) } do
			ell(model, Vector3.new(0.3, 0.1, 0.3), bodyCF * at(offset.X, top - 0.03 - (i % 2) * 0.02, offset.Z), look.Accent, M.Neon)
		end
	elseif kind == "Icicles" or kind == "Spikes" or kind == "Crystals" then
		local color = kind == "Icicles" and Color3.fromRGB(190, 235, 255) or look.Accent
		for i = 0, 2 do
			local z = -0.4 + i * 0.5
			if kind == "Crystals" then
				crystal(model, bodyCF * at(0, top + 0.15, z) * CFrame.Angles(0.3, 0, 0), 0.8 - i * 0.12, color)
			else
				wedge(model, Vector3.new(0.1, 0.45, 0.45), bodyCF * at(0, top + 0.12, z), color, kind == "Icicles" and M.Ice or M.SmoothPlastic)
			end
		end
	elseif kind == "Mane" then
		for i, color in RAINBOW do
			ell(model, Vector3.new(0.18, 0.35, 0.45), bodyCF * at(0, top + 0.6 - i * 0.05, -0.85 + i * 0.12), color)
		end
	end
end

local function addShell(model, bodyCF, bodySize, look)
	if look.Shell == "Crystal" then
		ell(model, Vector3.new(1.5, 1.6, 1.6), bodyCF * at(0, bodySize.Y * 0.55, 0.35), look.Accent:Lerp(WHITE, 0.4))
		for i = 0, 4 do
			local angle = i * math.pi * 2 / 5
			crystal(model, bodyCF * at(math.cos(angle) * 0.45, bodySize.Y * 0.55 + 0.75, 0.35 + math.sin(angle) * 0.45) * CFrame.Angles(math.sin(angle) * 0.5, 0, -math.cos(angle) * 0.5), 0.6, look.Accent)
		end
	elseif look.Shell == "Geode" then
		ell(model, Vector3.new(2.1, 1.3, 2.3), bodyCF * at(0, bodySize.Y * 0.35, 0.1), Color3.fromRGB(150, 130, 120), M.Slate)
		for i = 0, 5 do
			local angle = i * math.pi / 3
			crystal(model, bodyCF * at(math.cos(angle) * 0.55, bodySize.Y * 0.35 + 0.55, 0.1 + math.sin(angle) * 0.55), 0.5, look.Accent)
		end
	end
end

local function addExtra(model, headCF, headSize, look)
	local frontZ = -headSize.Z / 2
	if look.Extra == "Nose" then
		ell(model, Vector3.new(0.35, 0.28, 0.3), headCF * at(0, -headSize.Y * 0.15, frontZ), look.Accent)
	elseif look.Extra == "Beak" then
		wedge(model, Vector3.new(0.3, 0.3, 0.35), headCF * at(0, -headSize.Y * 0.12, frontZ - 0.1) * CFrame.Angles(math.pi, 0, 0), look.Accent)
	elseif look.Extra == "Gem" then
		box(model, Vector3.new(0.3, 0.3, 0.12), headCF * at(0, headSize.Y * 0.32, frontZ + 0.12) * CFrame.Angles(0, 0, math.rad(45)), look.Accent, M.Neon)
	end
end

-- Builds the pet. Returns a Model (or nil for an unknown id).
function PetModels.Build(id, scale)
	local pet = PetData.ById[id]
	if not pet then
		return nil
	end
	local look = pet.Look
	local model = Instance.new("Model")
	model.Name = pet.Id
	local root = box(model, Vector3.new(1, 1, 1), at(0, 1, 0), WHITE)
	root.Name = "Root"
	root.Transparency = 1
	model.PrimaryPart = root

	local bodyMaterial = look.Shiny and M.Foil or M.SmoothPlastic
	local shape = look.Shape or "Normal"
	local lift = look.Float and 0.6 or 0 -- flying pets hover
	local bodySize, bodyCF, headSize, headCF, backCF

	if shape == "Worm" then
		bodySize = Vector3.new(1.1, 1.1, 1.1)
		for i = 3, 1, -1 do
			local s = 1.25 - i * 0.1
			ell(model, Vector3.new(s, s, s), at(0, 0.55 + lift + math.sin(i) * 0.15, i * 0.75 - 0.2), i % 2 == 0 and look.Belly or look.Body, bodyMaterial)
		end
		bodyCF = at(0, 0.6 + lift, 0.6)
		headSize = Vector3.new(1.4, 1.3, 1.3)
		headCF = at(0, 0.9 + lift, -0.5)
		backCF = at(0, 0.6 + lift, 2.6)
	else
		local sizes = {
			Normal = { Vector3.new(1.6, 1.3, 1.8), Vector3.new(1.6, 1.45, 1.45) },
			Round = { Vector3.new(2.0, 1.7, 2.0), Vector3.new(1.55, 1.4, 1.4) },
			Beetle = { Vector3.new(1.9, 1.1, 2.2), Vector3.new(1.1, 1.0, 1.0) },
			Wide = { Vector3.new(2.3, 1.1, 1.6), Vector3.new(1.4, 1.1, 1.1) },
			Long = { Vector3.new(1.3, 0.95, 2.5), Vector3.new(1.3, 1.15, 1.25) },
			Tall = { Vector3.new(1.5, 2.0, 1.4), Vector3.new(1.35, 1.25, 1.25) },
		}
		local pair = sizes[shape] or sizes.Normal
		bodySize, headSize = pair[1], pair[2]
		local feet = look.Float and 0 or 0.25
		bodyCF = at(0, feet + bodySize.Y / 2 + lift, 0.25)
		ell(model, bodySize, bodyCF, look.Body, bodyMaterial)
		-- belly patch
		ell(model, Vector3.new(bodySize.X * 0.65, bodySize.Y * 0.7, 0.3), bodyCF * at(0, -bodySize.Y * 0.05, -bodySize.Z / 2 + 0.12), look.Belly)
		if shape == "Beetle" then -- a line down the shell
			box(model, Vector3.new(0.06, 0.05, bodySize.Z * 0.9), bodyCF * at(0, bodySize.Y / 2 - 0.03, 0.05), look.Belly)
		end
		local headY = shape == "Tall" and bodySize.Y * 0.45 or bodySize.Y * 0.55
		headCF = bodyCF * at(0, headY, -bodySize.Z / 2 + headSize.Z * 0.15)
		backCF = bodyCF * at(0, -bodySize.Y * 0.1, bodySize.Z / 2)
		if not look.Float then -- little feet
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					ell(model, Vector3.new(0.45, 0.32, 0.55), bodyCF * at(x * bodySize.X * 0.28, -bodySize.Y / 2 - 0.05, z * bodySize.Z * 0.28), look.Patches and look.Accent or look.Body)
				end
			end
		end
		if look.Extra == "Claws" then
			for _, side in { -1, 1 } do
				local claw = bodyCF * at(side * (bodySize.X / 2 + 0.25), 0.1, -0.5)
				ell(model, Vector3.new(0.6, 0.5, 0.7), claw, look.Accent)
				wedge(model, Vector3.new(0.2, 0.35, 0.5), claw * at(side * 0.1, 0.28, -0.35), look.Accent)
			end
		end
	end

	ell(model, headSize, headCF, look.Body, bodyMaterial)
	if shape == "Wide" then -- eyes on stalks
		for _, side in { -1, 1 } do
			box(model, Vector3.new(0.12, 0.5, 0.12), headCF * at(side * 0.35, 0.7, -0.2), look.Body)
			ell(model, Vector3.new(0.36, 0.36, 0.36), headCF * at(side * 0.35, 1.0, -0.22), WHITE)
			ell(model, Vector3.new(0.2, 0.24, 0.1), headCF * at(side * 0.35, 1.0, -0.4), BLACK)
		end
	else
		addEyes(model, headCF, headSize, look)
	end
	addEars(model, headCF, headSize, look)
	addHorn(model, headCF, headSize, look)
	addExtra(model, headCF, headSize, look)
	addTail(model, backCF, look)
	addWings(model, bodyCF, bodySize, look)
	addBack(model, bodyCF, bodySize, look)
	addShell(model, bodyCF, bodySize, look)

	local rarity = PetData.GetRarity(id)
	if look.Glow then
		local light = Instance.new("PointLight")
		light.Color = look.Accent
		light.Range = 8
		light.Brightness = 1.2
		light.Parent = root
	end
	if look.Sparkle then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = rarity.Color
		sparkles.Parent = root
	end

	-- center the root on the pet so it turns around its middle
	local cf, size = model:GetBoundingBox()
	root.CFrame = CFrame.new(cf.Position)
	model:SetAttribute("Height", size.Y)
	if scale and scale ~= 1 then
		model:ScaleTo(scale)
	end
	return model
end

return PetModels
