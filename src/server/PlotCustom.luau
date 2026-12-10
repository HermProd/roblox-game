-- Plot customization on the server:
--  * Themes, minecart / pickaxe / nugget skins, plot color, banner icon and lantern color
--  * Decorations players buy and place anywhere on their plot
--  * Plot levels (more decoration slots, a small mining bonus, new themes)
--  * Likes: visitors like your plot, a Top Plots board in the middle, and a "Plot of the Hour"
-- Prices and lists are in shared/Customize.luau. The menus are in client/CustomizeUI.luau.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Customize = require(ReplicatedStorage.Shared.Customize)
local DecorModels = require(ReplicatedStorage.Shared.DecorModels)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Server = script.Parent
local PlayerData = require(Server.PlayerData)
local Remotes = require(Server.Remotes)
local Hub = require(Server.Hub)

local PlotCustom = {}

local rgb = Color3.fromRGB
local GREEN, RED, GOLD = rgb(140, 255, 150), rgb(255, 130, 120), rgb(255, 215, 90)
local FLOOR_TOP = 0.55 -- the plot floor's top, above the plot's center

local getPlotOf = function(_)
	return nil
end
local refreshPlot = function(_) end

-- Plots.luau hands over how to find a player's plot and how to redraw it
function PlotCustom.Setup(lookup, refresh)
	getPlotOf = lookup
	refreshPlot = refresh
end

local formatNumber = require(ReplicatedStorage.Shared.Format).Number -- 1.5K, 25M, 3.2B... (shared/Format.luau)

local function custom(player)
	local data = player and PlayerData.Get(player)
	return data and data.Custom, data
end

local function tell(player, message, color)
	Remotes.Toast:FireClient(player, message, color or GREEN)
end

-- The skin/theme a player has equipped (or the free one)
function PlotCustom.GetSkin(player, kind)
	local c = custom(player)
	local list = Customize.Kinds[kind]
	local id = c and c[kind]
	if id and list[id] then
		return list[id]
	end
	for _, item in list do
		if item.Order == 1 then
			return item
		end
	end
	return nil
end

---------------------------------------------------------------- Remembering the normal look

-- Which parts each part of the theme changes (by part name)
local ROLE = {
	Floor = "Floor",
	FloorTrim = "Trim",
	Walkway = "Walkway",
	Cliff = "Cliff",
	WallOre = "Ore",
	Crystal = "Ore",
	Ore = "Ore",
	OrePile = "Ore",
	ColorStrip = "Accent",
	SignTrim = "Accent",
	BoardTrim = "Accent",
	CartTrim = "Accent",
	Banner = "Accent",
	BannerTip = "Accent",
	LanternGlow = "Lantern",
	CartBottom = "Cart",
	CartSide = "Cart",
}
for _, name in { "Timber", "Brace", "Beam", "Support", "SupportBeam", "EdgeBeam", "BoardPost", "SignPost", "WinchLeg", "BufferPost", "RailTie", "BoardRoof", "SignRoof", "WarnPost" } do
	ROLE[name] = "Wood"
end

-- Called once per plot when it's built: remembers every part's normal color and material
function PlotCustom.Prepare(plot)
	local oreCount = 0
	plot.roles = {}
	for _, p in plot.model:GetDescendants() do
		if p:IsA("BasePart") then
			local role = ROLE[p.Name]
			-- the Golden slot's gold crystals and plain pile rocks stay as they are
			if role == "Ore" and (p.Material ~= Enum.Material.Neon or p.Color == rgb(255, 215, 70)) then
				role = nil
			end
			if role then
				p:SetAttribute("OrigColor", p.Color)
				p:SetAttribute("OrigMaterial", p.Material.Name)
				if role == "Ore" then
					oreCount += 1
					p:SetAttribute("OreIndex", oreCount)
				end
				plot.roles[role] = plot.roles[role] or {}
				table.insert(plot.roles[role], p)
			end
		end
	end
	-- the icon on the banners
	plot.icons = {}
	for _, banner in plot.roles.Accent or {} do
		if banner.Name == "Banner" then
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local gui = Instance.new("SurfaceGui")
				gui.Face = face
				gui.LightInfluence = 0
				gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud = 50
				gui.Parent = banner
				local label = Instance.new("TextLabel")
				label.BackgroundTransparency = 1
				label.Size = UDim2.fromScale(1, 0.6)
				label.Position = UDim2.fromScale(0, 0.2)
				label.TextScaled = true
				label.Text = ""
				label.Parent = gui
				table.insert(plot.icons, label)
			end
		end
	end
	for _, name in { "ThemeExtras", "Decor", "DigRocks", "LevelProps" } do
		local folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = plot.model
	end
end

---------------------------------------------------------------- Theme extras

local accentColor -- defined further down

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

-- A see-through part high over the plot that particles (snow, embers, fog) come out of
local function particleSky(folder, cf, half, height, props)
	local sky = part(folder, { Name = "ParticleSky", Size = Vector3.new(half * 2 - 4, 1, half * 2 - 4), CFrame = cf * CFrame.new(0, height, 0), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local emitter = Instance.new("ParticleEmitter")
	for key, value in props do
		emitter[key] = value
	end
	emitter.Parent = sky
	return emitter
end

local extras = {}

extras.Crystal = function(folder, cf, half, r)
	local colors = { rgb(190, 120, 255), rgb(120, 200, 255), rgb(255, 130, 230) }
	for i = 1, 16 do
		local side = i % 3
		local x, z
		if side == 0 then
			x, z = r:NextNumber(-half + 6, half - 10), half - 5
		elseif side == 1 then
			x, z = -half + 2.5, r:NextNumber(4, half - 6)
		else
			x, z = r:NextNumber(-half + 4, -half + 12) * (r:NextNumber() < 0.5 and 1 or -1), -half + 3
			if math.abs(x) < 9 then
				x = -half + 4
			end
		end
		local height = r:NextNumber(3, 8)
		local crystal = part(folder, {
			Name = "BigCrystal",
			Size = Vector3.new(r:NextNumber(1, 1.8), height, r:NextNumber(1, 1.8)),
			CFrame = cf * CFrame.new(x, FLOOR_TOP + height / 2 - 0.5, z) * CFrame.Angles(r:NextNumber(-0.4, 0.4), r:NextNumber(0, 3), r:NextNumber(-0.4, 0.4)),
			Color = colors[i % 3 + 1],
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		if i % 4 == 0 then
			local light = Instance.new("PointLight")
			light.Color = crystal.Color
			light.Range = 14
			light.Parent = crystal
		end
	end
	particleSky(folder, cf, half, 6, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(200, 150, 255)),
		Size = NumberSequence.new(0.3, 0),
		Lifetime = NumberRange.new(2, 4),
		Rate = 12,
		Speed = NumberRange.new(0.5, 1),
		LightEmission = 1,
	})
end

extras.Frozen = function(folder, cf, half, r)
	for i = 1, 22 do -- icicles hanging off the back wall
		local length = r:NextNumber(1.5, 4)
		part(folder, {
			Name = "Icicle",
			Size = Vector3.new(0.5, length, 0.5),
			CFrame = cf * CFrame.new(-half + 3 + i * (half * 2 - 12) / 22, 9 - length / 2, half - 5.8),
			Color = rgb(200, 240, 255),
			Material = Enum.Material.Ice,
			Transparency = 0.2,
			CanCollide = false,
		})
	end
	for _, corner in { Vector3.new(-half + 4, 0, -half + 12), Vector3.new(half - 12, 0, half - 9), Vector3.new(-half + 6, 0, half - 9) } do
		for i = 1, 4 do
			part(folder, { Name = "SnowPile", Shape = Enum.PartType.Ball, Size = Vector3.one * r:NextNumber(2, 3.5), CFrame = cf * CFrame.new(corner + Vector3.new(r:NextNumber(-2, 2), FLOOR_TOP, r:NextNumber(-2, 2))), Color = rgb(245, 250, 255), Material = Enum.Material.Snow, CanCollide = false })
		end
	end
	particleSky(folder, cf, half, 30, {
		Color = ColorSequence.new(rgb(255, 255, 255)),
		Size = NumberSequence.new(0.35),
		Lifetime = NumberRange.new(6, 8),
		Rate = 60,
		Speed = NumberRange.new(4, 5),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(10, 10),
	})
end

extras.Lava = function(folder, cf, half, r)
	-- glowing lava cracks across the floor
	for i = 1, 14 do
		local x = r:NextNumber(-half + 4, half - 9)
		local z = r:NextNumber(-half + 4, half - 8)
		if not (math.abs(x) < 26 and z > 0 and z < 24) and not (math.abs(x) < 6) then
			part(folder, {
				Name = "LavaCrack",
				Size = Vector3.new(0.5, 0.1, r:NextNumber(3, 7)),
				CFrame = cf * CFrame.new(x, FLOOR_TOP + 0.03, z) * CFrame.Angles(0, r:NextNumber(0, math.pi), 0),
				Color = rgb(255, 110, 30),
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
			})
		end
	end
	for _, x in { -half + 4, half - 11 } do -- fire at the back corners
		local brazier = part(folder, { Name = "Brazier", Size = Vector3.new(2.4, 2.4, 2.4), CFrame = cf * CFrame.new(x, FLOOR_TOP + 1.2, half - 9), Color = rgb(40, 35, 35), Material = Enum.Material.Basalt })
		local fire = Instance.new("Fire")
		fire.Size = 6
		fire.Parent = brazier
		local light = Instance.new("PointLight")
		light.Color = rgb(255, 120, 50)
		light.Range = 20
		light.Parent = brazier
	end
	particleSky(folder, cf, half, 1, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(255, 160, 60), rgb(255, 60, 30)),
		Size = NumberSequence.new(0.3, 0),
		Lifetime = NumberRange.new(2, 4),
		Rate = 25,
		Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Top,
		LightEmission = 1,
	})
end

extras.Haunted = function(folder, cf, half, r)
	for i = 1, 5 do -- graves along the left side
		local grave = cf * CFrame.new(-half + 6, FLOOR_TOP, -half + 12 + i * 3.4) * CFrame.Angles(0, math.pi / 2 + r:NextNumber(-0.2, 0.2), r:NextNumber(-0.1, 0.1))
		part(folder, { Name = "Grave", Size = Vector3.new(2, 2.6, 0.5), CFrame = grave * CFrame.new(0, 1.3, 0), Color = rgb(120, 125, 120), Material = Enum.Material.Slate })
		part(folder, { Name = "GraveTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 2, 2), CFrame = grave * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(120, 125, 120), Material = Enum.Material.Slate })
	end
	for _, at in { Vector3.new(-half + 3, 9, half - 6), Vector3.new(half - 6, 9, half - 6), Vector3.new(-6.5, 10, -half + 1.2), Vector3.new(6.5, 10, -half + 1.2) } do
		for i = 1, 3 do -- cobwebs in the corners
			part(folder, { Name = "Cobweb", Size = Vector3.new(3.4, 0.05, 3.4), CFrame = cf * CFrame.new(at) * CFrame.Angles(math.rad(70), i * 0.5, 0), Color = rgb(235, 235, 235), Material = Enum.Material.Fabric, Transparency = 0.55, CanCollide = false, CanQuery = false })
		end
	end
	particleSky(folder, cf, half, 1, {
		Color = ColorSequence.new(rgb(120, 255, 150)),
		Size = NumberSequence.new(4, 7),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.85), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(5, 8),
		Rate = 10,
		Speed = NumberRange.new(0.5, 1),
		LightEmission = 0.4,
	})
end

extras.GoldRush = function(folder, cf, half, r)
	for _, center in { Vector3.new(-half + 7, 0, half - 10), Vector3.new(half - 13, 0, half - 10), Vector3.new(-half + 9, 0, -half + 14), Vector3.new(half - 14, 0, -half + 12) } do
		for i = 1, 10 do
			part(folder, {
				Name = "GoldNugget",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * r:NextNumber(0.8, 1.4),
				CFrame = cf * CFrame.new(center + Vector3.new(r:NextNumber(-2, 2), FLOOR_TOP + (i > 6 and 1.2 or 0.4), r:NextNumber(-2, 2))),
				Color = rgb(255, 205, 60),
				Material = i % 3 == 0 and Enum.Material.Neon or Enum.Material.Foil,
				CanCollide = false,
			})
		end
		for row = 0, 1 do -- stacked gold bars
			for b = 0, 2 - row do
				part(folder, { Name = "GoldBar", Size = Vector3.new(1.6, 0.6, 0.8), CFrame = cf * CFrame.new(center + Vector3.new(2.5 + b * 1.7 + row * 0.85, FLOOR_TOP + 0.3 + row * 0.6, 2.5)), Color = rgb(255, 210, 70), Material = Enum.Material.Foil })
			end
		end
	end
	particleSky(folder, cf, half, 4, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(255, 225, 100)),
		Size = NumberSequence.new(0.35, 0),
		Lifetime = NumberRange.new(1.5, 3),
		Rate = 18,
		Speed = NumberRange.new(0.3, 1),
		LightEmission = 1,
	})
end

extras.Space = function(folder, cf, half, r)
	for _, planet in { { -half + 10, 34, half + 10, 14, rgb(255, 150, 90) }, { half - 6, 40, half + 16, 9, rgb(120, 180, 255) } } do
		local ball = part(folder, { Name = "Planet", Shape = Enum.PartType.Ball, Size = Vector3.one * planet[4], CFrame = cf * CFrame.new(planet[1], planet[2], planet[3]), Color = planet[5], Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		if planet[4] > 10 then
			part(folder, { Name = "PlanetRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, planet[4] * 1.8, planet[4] * 1.8), CFrame = ball.CFrame * CFrame.Angles(0, 0, math.pi / 2 + 0.4), Color = rgb(255, 220, 180), Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false, CanQuery = false })
		end
	end
	for _ = 1, 10 do -- floating moon rocks
		local x = r:NextNumber(-half + 5, half - 10)
		local z = r:NextNumber(-half + 5, half - 8)
		part(folder, {
			Name = "FloatingRock",
			Size = Vector3.new(r:NextNumber(1, 2.5), r:NextNumber(1, 2), r:NextNumber(1, 2.5)),
			CFrame = cf * CFrame.new(x, r:NextNumber(10, 18), z) * CFrame.Angles(r:NextNumber(0, 3), r:NextNumber(0, 3), 0),
			Color = rgb(150, 150, 165),
			Material = Enum.Material.Concrete,
			CanCollide = false,
			CanQuery = false,
		})
	end
	for _ = 1, 6 do -- craters
		local x = r:NextNumber(-half + 5, half - 10)
		local z = r:NextNumber(-half + 5, -2)
		if math.abs(x) > 7 then
			part(folder, { Name = "Crater", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, r:NextNumber(2.5, 4.5), r:NextNumber(2.5, 4.5)), CFrame = cf * CFrame.new(x, FLOOR_TOP + 0.03, z) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(100, 100, 110), Material = Enum.Material.Concrete, CanCollide = false, CanQuery = false })
		end
	end
	particleSky(folder, cf, half, 20, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(rgb(255, 255, 255), rgb(170, 150, 255)),
		Size = NumberSequence.new(0.4, 0),
		Lifetime = NumberRange.new(3, 5),
		Rate = 20,
		Speed = NumberRange.new(0.2, 0.6),
		LightEmission = 1,
	})
end

---------------------------------------------------------------- Digging out the plot (plot levels)

-- Solid rock on every part of the plot that isn't dug out yet at this level
local function buildRocks(plot, level, theme)
	local folder = plot.model.DigRocks
	folder:ClearAllChildren()
	local size = Customize.DigTileSize
	local cliff = theme.Cliff or { rgb(110, 100, 95), rgb(70, 62, 58) }
	local ores = theme.Ore or { rgb(255, 205, 60), rgb(120, 210, 255), rgb(200, 120, 255) }
	for i, tile in Customize.DigTiles() do
		if tile.Level > level then
			local r = Random.new(plot.number * 1000 + i)
			local height = 2.5 + tile.Level * 0.45 + r:NextNumber(0, 2)
			local rock = part(folder, {
				Name = "DigRock",
				Size = Vector3.new(size + r:NextNumber(0.4, 1.2), height, size + r:NextNumber(0.4, 1.2)),
				CFrame = plot.cframe * CFrame.new(tile.X, FLOOR_TOP + height / 2 - 0.4, tile.Z) * CFrame.Angles(r:NextNumber(-0.06, 0.06), r:NextNumber(-0.25, 0.25), r:NextNumber(-0.06, 0.06)),
				Color = cliff[1]:Lerp(cliff[2], r:NextNumber()),
				Material = theme.CliffMaterial or Enum.Material.Slate,
			})
			rock:SetAttribute("TileLevel", tile.Level)
			if r:NextNumber() < 0.22 then
				local ore = part(folder, {
					Name = "DigOre",
					Size = Vector3.new(0.9, 1.6, 0.9),
					CFrame = rock.CFrame * CFrame.new(r:NextNumber(-1.2, 1.2), height / 2, r:NextNumber(-1.2, 1.2)) * CFrame.Angles(r:NextNumber(-0.5, 0.5), 0, r:NextNumber(-0.5, 0.5)),
					Color = ores[r:NextInteger(1, #ores)],
					Material = Enum.Material.Neon,
					CanCollide = false,
				})
				ore:SetAttribute("TileLevel", tile.Level)
			end
		end
	end
end

-- Hides the parts of the plot that are still buried under rock (mine slots, crates, the mine shaft...)
-- and brings back the ones that have been dug out. The floor and the edge beams always show.
local ALWAYS_SHOWN = { Floor = true, FloorTrim = true, Walkway = true, EdgeBeam = true, ColorStrip = true }
local SKIP_FOLDERS = { DigRocks = true, Decor = true, LevelProps = true }
local function setBuried(part, buried)
	if (part:GetAttribute("DigHidden") == true) == buried then
		return
	end
	if buried then
		part:SetAttribute("DigHidden", true)
		part:SetAttribute("DigTransparency", part.Transparency)
		part:SetAttribute("DigCollide", part.CanCollide)
		part.Transparency = 1
		part.CanCollide = false
	else
		part:SetAttribute("DigHidden", nil)
		part.Transparency = part:GetAttribute("DigTransparency") or 0
		part.CanCollide = part:GetAttribute("DigCollide") ~= false
	end
	-- lights, sparkles and signs on it
	for _, child in part:GetDescendants() do
		if child:IsA("Light") or child:IsA("ParticleEmitter") or child:IsA("Sparkles") or child:IsA("Fire") or child:IsA("SurfaceGui") or child:IsA("BillboardGui") then
			if buried then
				child:SetAttribute("DigWasEnabled", child.Enabled)
				child.Enabled = false
			elseif child:GetAttribute("DigWasEnabled") ~= nil then
				child.Enabled = child:GetAttribute("DigWasEnabled")
				child:SetAttribute("DigWasEnabled", nil)
			end
		end
	end
end
local function applyBuried(plot, level)
	local inverse = plot.cframe:Inverse()
	local function visit(container)
		for _, child in container:GetChildren() do
			if child:IsA("Folder") or child:IsA("Model") then
				if not SKIP_FOLDERS[child.Name] then
					visit(child)
				end
			elseif child:IsA("BasePart") then
				if not ALWAYS_SHOWN[child.Name] then
					local spot = inverse * child.Position
					setBuried(child, not Customize.IsDug(spot.X, spot.Z, level))
				end
				visit(child) -- (parts inside parts)
			end
		end
	end
	visit(plot.model)
end

-- Level up: the next ring of rock blows apart (explosions, flying rubble, dust), then confetti
local function excavate(plot, level, done)
	local rocks = {}
	for _, rock in plot.model.DigRocks:GetChildren() do
		if rock:GetAttribute("TileLevel") == level then
			table.insert(rocks, rock)
		end
	end
	local r = Random.new()
	for i = #rocks, 2, -1 do -- shuffle
		local j = r:NextInteger(1, i)
		rocks[i], rocks[j] = rocks[j], rocks[i]
	end
	for i, rock in rocks do
		task.delay(i * 0.07, function()
			if not rock.Parent then
				return
			end
			local position = rock.Position
			if rock.Name == "DigRock" then
				if i % 3 == 1 then
					local boom = Instance.new("Explosion")
					boom.Position = position
					boom.BlastPressure = 0 -- just the look and the sound, nobody gets hurt
					boom.BlastRadius = 3
					boom.DestroyJointRadiusPercent = 0
					boom.ExplosionType = Enum.ExplosionType.NoCraters
					boom.Parent = workspace
				end
				for _ = 1, 4 do
					local chunk = part(workspace, {
						Name = "Rubble",
						Anchored = false,
						Size = Vector3.one * r:NextNumber(0.7, 1.5),
						CFrame = CFrame.new(position + Vector3.new(r:NextNumber(-1.5, 1.5), r:NextNumber(0, 2), r:NextNumber(-1.5, 1.5))),
						Color = rock.Color,
						Material = rock.Material,
					})
					chunk.AssemblyLinearVelocity = Vector3.new(r:NextNumber(-18, 18), r:NextNumber(25, 45), r:NextNumber(-18, 18))
					Debris:AddItem(chunk, 2.5)
				end
				local dust = part(workspace, { Name = "Dust", Size = Vector3.one, CFrame = CFrame.new(position), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
				local puff = Instance.new("ParticleEmitter")
				puff.Color = ColorSequence.new(rgb(190, 175, 160))
				puff.Size = NumberSequence.new(2, 5)
				puff.Transparency = NumberSequence.new(0.3, 1)
				puff.Lifetime = NumberRange.new(1, 1.6)
				puff.Speed = NumberRange.new(4, 9)
				puff.SpreadAngle = Vector2.new(180, 180)
				puff.Rate = 0
				puff.Parent = dust
				puff:Emit(14)
				Debris:AddItem(dust, 2)
			end
			rock:Destroy()
		end)
	end
	task.delay(#rocks * 0.07 + 0.4, function()
		-- confetti at the entrance
		local entrance = plot.cframe * CFrame.new(0, 12, -plot.half + 0.6)
		local burst = part(workspace, { Name = "Confetti", Size = Vector3.one, CFrame = entrance, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
		local confetti = Instance.new("ParticleEmitter")
		confetti.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255, 90, 90)),
			ColorSequenceKeypoint.new(0.33, rgb(255, 220, 80)),
			ColorSequenceKeypoint.new(0.66, rgb(100, 220, 120)),
			ColorSequenceKeypoint.new(1, rgb(90, 170, 255)),
		})
		confetti.Size = NumberSequence.new(0.5)
		confetti.Lifetime = NumberRange.new(2, 3)
		confetti.Speed = NumberRange.new(20, 35)
		confetti.SpreadAngle = Vector2.new(60, 60)
		confetti.Acceleration = Vector3.new(0, -25, 0)
		confetti.Rotation = NumberRange.new(0, 360)
		confetti.RotSpeed = NumberRange.new(-200, 200)
		confetti.EmissionDirection = Enum.NormalId.Top
		confetti.Rate = 0
		confetti.Parent = burst
		confetti:Emit(200)
		Debris:AddItem(burst, 4)
		done()
	end)
end

-- Something new shows up on your plot at every level, so everyone can see how far you've come
local function buildLevelProps(plot, level)
	local folder = plot.model.LevelProps
	folder:ClearAllChildren()
	if not plot.owner then
		return
	end
	local cf, half = plot.cframe, plot.half
	local entrance = cf * CFrame.new(0, 0.5, -half + 0.6)
	local function place(id, at, scale)
		local model = DecorModels.Build(id, accentColor(plot))
		if model then
			if scale then
				model:ScaleTo(scale)
			end
			model:PivotTo(at)
			model.Parent = folder
		end
		return model
	end
	-- a gold star on the entrance beam for every level
	for i = 1, level do
		part(folder, { Name = "LevelStar", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.8, CFrame = entrance * CFrame.new((i - (level + 1) / 2) * 1.2, 11, -1), Color = rgb(255, 210, 60), Material = Enum.Material.Neon, CanCollide = false })
	end
	if level >= 2 then -- torches at the start of the walkway
		for _, side in { -1, 1 } do
			place("Torch", cf * CFrame.new(side * 5, FLOOR_TOP, -half + 3))
		end
	end
	if level >= 3 then -- party lights along the tops of the side beams (out of the way of everything)
		for _, x in { -half + 0.6, half - 0.6 } do
			for i = 0, 11 do
				local z = -half + 4 + i * ((plot.half * 2 - 8) / 11)
				part(folder, { Name = "PartyLight", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7, CFrame = cf * CFrame.new(x, 1.75, z), Color = Customize.Colors[i % 9 + 1], Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
			end
		end
	end
	if level >= 4 then -- crystals growing on top of the back wall
		for _, x in { -22, 0, 18 } do
			place("Crystals", cf * CFrame.new(x, 11, half - 3))
		end
	end
	if level >= 5 then -- a drilling rig against the back wall
		local rig = cf * CFrame.new(-13, FLOOR_TOP, half - 4.5)
		for _, x in { -2, 2 } do
			for _, z in { -1.5, 1.5 } do
				part(folder, { Name = "RigLeg", Size = Vector3.new(0.6, 16, 0.6), CFrame = rig * CFrame.new(x, 8, z), Color = rgb(90, 90, 100), Material = Enum.Material.Metal })
			end
		end
		part(folder, { Name = "RigTop", Size = Vector3.new(5, 1, 4), CFrame = rig * CFrame.new(0, 16, 0), Color = rgb(230, 170, 40), Material = Enum.Material.Metal })
		part(folder, { Name = "RigShaft", Shape = Enum.PartType.Cylinder, Size = Vector3.new(14, 1, 1), CFrame = rig * CFrame.new(0, 9, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(160, 160, 170), Material = Enum.Material.DiamondPlate })
		part(folder, { Name = "RigBit", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), CFrame = rig * CFrame.new(0, 1.6, 0), Color = rgb(255, 205, 60), Material = Enum.Material.Foil })
	end
	if level >= 6 then -- glowing ore veins in the walls
		local r = Random.new(plot.number)
		for i = 1, 14 do
			local onLeft = i % 2 == 0
			local at = onLeft and Vector3.new(-half + 4.2, r:NextNumber(2, 6), r:NextNumber(6, half - 7)) or Vector3.new(r:NextNumber(-half + 6, half - 12), r:NextNumber(3, 9), half - 5.5)
			part(folder, { Name = "OreVein", Size = Vector3.new(0.8, r:NextNumber(2, 4), 0.8), CFrame = cf * CFrame.new(at) * CFrame.Angles(r:NextNumber(-1, 1), 0, r:NextNumber(-1, 1)), Color = Customize.Colors[r:NextInteger(1, 9)], Material = Enum.Material.Neon, CanCollide = false })
		end
	end
	if level >= 7 then -- gold trim on the entrance
		for _, side in { -1, 1 } do
			part(folder, { Name = "GoldTrim", Size = Vector3.new(1.6, 11, 0.3), CFrame = entrance * CFrame.new(side * 6.5, 5.5, -0.75), Color = rgb(255, 205, 60), Material = Enum.Material.Foil, CanCollide = false })
		end
		part(folder, { Name = "GoldTrim", Size = Vector3.new(16.2, 1.6, 0.3), CFrame = entrance * CFrame.new(0, 11, -0.9), Color = rgb(255, 205, 60), Material = Enum.Material.Foil, CanCollide = false })
	end
	if level >= 8 then -- a giant crystal rising behind the plot
		local crystal = part(folder, { Name = "GiantCrystal", Size = Vector3.new(4, 22, 4), CFrame = cf * CFrame.new(6, 16, half - 1) * CFrame.Angles(0.15, 0.6, -0.1), Color = accentColor(plot), Material = Enum.Material.Neon, CanCollide = false })
		local light = Instance.new("PointLight")
		light.Color = crystal.Color
		light.Range = 30
		light.Brightness = 2
		light.Parent = crystal
	end
	if level >= 9 then -- a golden rock statue on top of the entrance
		place("LegendStatue", entrance * CFrame.new(0, 12.2, 0) * CFrame.Angles(0, math.pi, 0), 0.45)
	end
	if level >= 10 then -- max level: light beams into the sky and sparkles
		for _, side in { -1, 1 } do
			local beam = part(folder, { Name = "LightBeam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(80, 1.6, 1.6), CFrame = entrance * CFrame.new(side * 6.5, 52, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(255, 230, 120), Material = Enum.Material.Neon, Transparency = 0.5, CanCollide = false, CanQuery = false })
			local sparkles = Instance.new("Sparkles")
			sparkles.SparkleColor = rgb(255, 220, 90)
			sparkles.Parent = beam
		end
	end
end

---------------------------------------------------------------- Applying a player's look

local function restore(p)
	p.Color = p:GetAttribute("OrigColor")
	p.Material = Enum.Material[p:GetAttribute("OrigMaterial")]
end

local function each(plot, role, fn)
	for _, p in plot.roles[role] or {} do
		fn(p)
	end
end

-- The plot color the owner picked (or the plot's normal color)
accentColor = function(plot)
	local c = custom(plot.owner)
	if c and c.Color > 0 then
		return Customize.Colors[c.Color]
	end
	return plot.color
end

local likesThisHour = {} -- [userId] = likes received since the last Plot of the Hour
local plotOfTheHour = nil -- userId of the current winner (gets a crown on their sign)

function PlotCustom.SignText(plot)
	local c = custom(plot.owner)
	local name = plot.owner.DisplayName .. "'s Plot"
	if plotOfTheHour == plot.owner.UserId then
		name = "👑 " .. name
	end
	if not c then
		return name
	end
	return name .. "\n👍 " .. formatNumber(c.Likes) .. "   ·   Level " .. c.Level
end

local function applyDecor(plot)
	local folder = plot.model.Decor
	folder:ClearAllChildren()
	local c = custom(plot.owner)
	if not c then
		return
	end
	local accent = accentColor(plot)
	for i, d in c.Decor do
		local model = DecorModels.Build(d.Id, accent)
		if model then
			model:PivotTo(plot.cframe * CFrame.new(d.X, FLOOR_TOP, d.Z) * CFrame.Angles(0, (d.R or 0) * math.pi / 4, 0))
			model:SetAttribute("DecorIndex", i)
			model.Parent = folder
		end
	end
end

-- Redraws everything about a plot's look for its owner (or back to normal if nobody owns it)
function PlotCustom.Apply(plot)
	local owner = plot.owner
	local c = custom(owner)
	local theme = Customize.ThemeById[(c and c.Theme) or "Classic"] or Customize.Themes[1]

	local function paint(role, color, material)
		each(plot, role, function(p)
			if color then
				p.Color = color
				p.Material = material or Enum.Material[p:GetAttribute("OrigMaterial")]
			else
				restore(p)
				if material then
					p.Material = material
				end
			end
		end)
	end
	paint("Floor", theme.Floor, theme.FloorMaterial)
	paint("Trim", theme.Trim, theme.TrimMaterial)
	paint("Walkway", theme.Walkway, theme.WalkwayMaterial)
	each(plot, "Cliff", function(p)
		if theme.Cliff then
			p.Color = theme.Cliff[1]:Lerp(theme.Cliff[2], p:GetAttribute("Shade") or 0.5)
			p.Material = theme.CliffMaterial or Enum.Material.Slate
		else
			restore(p)
		end
	end)
	each(plot, "Wood", function(p)
		if theme.Wood then
			local dark = p:GetAttribute("OrigColor") == rgb(100, 68, 45)
			p.Color = dark and theme.Wood:Lerp(Color3.new(0, 0, 0), 0.3) or theme.Wood
			p.Material = theme.WoodMaterial or Enum.Material[p:GetAttribute("OrigMaterial")]
		else
			restore(p)
		end
	end)
	each(plot, "Ore", function(p)
		if theme.Ore then
			p.Color = theme.Ore[(p:GetAttribute("OreIndex") or 1) % #theme.Ore + 1]
		else
			restore(p)
		end
	end)

	-- plot color, lanterns, banner icon
	local accent = accentColor(plot)
	each(plot, "Accent", function(p)
		p.Color = accent
	end)
	local lantern = Customize.LanternColors[c and c.Lantern or 1]
	each(plot, "Lantern", function(p)
		p.Color = lantern
		local light = p:FindFirstChildOfClass("PointLight")
		if light then
			light.Color = lantern
		end
	end)
	for _, label in plot.icons do
		label.Text = owner and Customize.Icons[c and c.Icon or 1] or ""
	end

	-- minecart skin
	local cart = PlotCustom.GetSkin(owner, "Cart")
	each(plot, "Cart", function(p)
		p.Color = cart.Color
		p.Material = cart.Material
		if cart.Rainbow then
			CollectionService:AddTag(p, "RainbowPart") -- players' screens cycle its color
		else
			CollectionService:RemoveTag(p, "RainbowPart")
		end
	end)

	-- theme extras
	local folder = plot.model.ThemeExtras
	folder:ClearAllChildren()
	if owner and extras[theme.Id] then
		extras[theme.Id](folder, plot.cframe, plot.half, Random.new(plot.number * 31))
	end

	-- rock still to dig out, decorations stuck in it go back to your inventory, and the level props
	local level = c and c.Level or 1
	buildRocks(plot, level, theme)
	applyBuried(plot, level)
	plot.model:SetAttribute("DugLevel", level) -- the Mining Speed board and minecart move out to match (server/Plots.luau)
	if c then
		local moved = 0
		for i = #c.Decor, 1, -1 do
			local d = c.Decor[i]
			if not Customize.CanPlaceAt(d.X, d.Z, level) then
				table.remove(c.Decor, i)
				c.Inv[d.Id] = (c.Inv[d.Id] or 0) + 1
				moved += 1
			end
		end
		if moved > 0 then
			tell(owner, moved .. " decoration(s) were in rock you haven't dug out yet, so they're back in your inventory.", GOLD)
		end
	end
	buildLevelProps(plot, level)

	plot.model:SetAttribute("Nugget", PlotCustom.GetSkin(owner, "Nugget").Id)
	plot.model:SetAttribute("Likes", c and c.Likes or 0)
	plot.model:SetAttribute("PlotLevel", c and c.Level or 1)
	plot.model:SetAttribute("Theme", theme.Name)
	applyDecor(plot)
end

---------------------------------------------------------------- What the menus need

local function isUnlocked(data, unlock)
	if not unlock then
		return true
	end
	if unlock.Wins and data.Wins < unlock.Wins then
		return false
	end
	if unlock.Discovered then
		local count = 0
		for _ in data.Discovered do
			count += 1
		end
		if count < unlock.Discovered then
			return false
		end
	end
	if unlock.Discover then
		for key in data.Discovered do
			local rarity = RockData.GetRarity(key)
			if rarity and rarity.Name == unlock.Discover then
				return true
			end
		end
		return false
	end
	return true
end

local function owns(c, kind, item)
	return item.Price == 0 or c.Owned[kind .. ":" .. item.Id] == true
end

local function state(player)
	local c, data = custom(player)
	if not c then
		return nil
	end
	local unlocked = {}
	for _, item in Customize.Decor do
		unlocked[item.Id] = isUnlocked(data, item.Unlock)
	end
	local owned = {}
	for kind, list in Customize.Kinds do
		for id, item in list do
			if owns(c, kind, item) then
				owned[kind .. ":" .. id] = true
			end
		end
	end
	local equipped = {}
	for kind in Customize.Kinds do
		equipped[kind] = PlotCustom.GetSkin(player, kind).Id
	end
	return {
		Level = c.Level,
		Equipped = equipped,
		Owned = owned,
		Color = c.Color,
		Icon = c.Icon,
		Lantern = c.Lantern,
		Inv = c.Inv,
		Placed = #c.Decor,
		Slots = Customize.GetLevel(c.Level).DecorSlots,
		Likes = c.Likes,
		Unlocked = unlocked,
	}
end

local function redraw(player, full)
	local plot = getPlotOf(player)
	if not plot then
		return
	end
	if full then
		PlotCustom.Apply(plot)
	else
		applyDecor(plot)
	end
	refreshPlot(plot)
end

---------------------------------------------------------------- Likes

local orderedLikes = nil
pcall(function()
	orderedLikes = DataStoreService:GetOrderedDataStore("PlotLikes_v1")
end)
local likesToSave = {} -- [userId] = total likes (written to the Top Plots board every minute)

function PlotCustom.Like(player, owner)
	local c = custom(player)
	local ownerCustom = custom(owner)
	if not c or not ownerCustom or player == owner then
		return
	end
	local today = os.time() // 86400
	if c.Liked.Day ~= today then
		c.Liked = { Day = today, Ids = {} }
	end
	if table.find(c.Liked.Ids, owner.UserId) then
		tell(player, "You already liked " .. owner.DisplayName .. "'s plot today!", GOLD)
		return
	end
	table.insert(c.Liked.Ids, owner.UserId)
	ownerCustom.Likes += 1
	likesThisHour[owner.UserId] = (likesThisHour[owner.UserId] or 0) + 1
	likesToSave[owner.UserId] = ownerCustom.Likes
	tell(player, "You liked " .. owner.DisplayName .. "'s plot! 👍")
	tell(owner, player.DisplayName .. " liked your plot! 👍 (" .. formatNumber(ownerCustom.Likes) .. " likes)", GOLD)
	local plot = getPlotOf(owner)
	if plot then
		plot.model:SetAttribute("Likes", ownerCustom.Likes)
		refreshPlot(plot)
	end
end

---------------------------------------------------------------- Menu actions

local actions = {}

actions.Get = function()
	return true
end

actions.Buy = function(player, c, _, kind, id)
	local list = Customize.Kinds[kind]
	local item = list and list[id]
	if not item then
		return false
	end
	if owns(c, kind, item) then
		return actions.Equip(player, c, nil, kind, id)
	end
	if item.Level and c.Level < item.Level then
		tell(player, "Your plot needs to be Level " .. item.Level .. " for " .. item.Name .. "!", RED)
		return false
	end
	if not PlayerData.SpendCoins(player, item.Price) then
		tell(player, "Not enough coins! " .. item.Name .. " costs " .. formatNumber(item.Price) .. ".", RED)
		return false
	end
	c.Owned[kind .. ":" .. id] = true
	tell(player, "You got " .. item.Name .. "!", GOLD)
	return actions.Equip(player, c, nil, kind, id)
end

actions.Equip = function(player, c, _, kind, id)
	local list = Customize.Kinds[kind]
	local item = list and list[id]
	if not item or not owns(c, kind, item) then
		return false
	end
	c[kind] = if item.Order == 1 then nil else id -- nil = the free default
	redraw(player, true)
	return true
end

actions.Style = function(player, c, _, field, value)
	local lists = { Color = Customize.Colors, Icon = Customize.Icons, Lantern = Customize.LanternColors }
	local list = lists[field]
	value = tonumber(value)
	if not list or not value then
		return false
	end
	value = math.floor(value)
	local lowest = field == "Color" and 0 or 1
	if value < lowest or value > #list then
		return false
	end
	c[field] = value
	redraw(player, true)
	return true
end

actions.LevelUp = function(player, c)
	if c.Level >= #Customize.Levels then
		return false
	end
	local cost = Customize.Levels[c.Level + 1].Cost
	if not PlayerData.SpendCoins(player, cost) then
		tell(player, "Not enough coins! Level " .. (c.Level + 1) .. " costs " .. formatNumber(cost) .. ".", RED)
		return false
	end
	c.Level += 1
	PlayerData.RefreshIncome(player)
	Remotes.Announce:FireClient(player, "PLOT LEVEL " .. c.Level .. "!\nYour miners are digging out more room!", 3)
	local plot = getPlotOf(player)
	if plot then
		local level = c.Level
		plot.model:SetAttribute("PlotLevel", level)
		refreshPlot(plot)
		excavate(plot, level, function()
			if plot.owner == player then
				redraw(player, true)
			end
		end)
	end
	return true
end

actions.BuyDecor = function(player, c, data, id)
	local item = Customize.DecorById[id]
	if not item then
		return false
	end
	if not isUnlocked(data, item.Unlock) then
		tell(player, item.Name .. " is still locked!", RED)
		return false
	end
	if not PlayerData.SpendCoins(player, item.Price) then
		tell(player, "Not enough coins! " .. item.Name .. " costs " .. formatNumber(item.Price) .. ".", RED)
		return false
	end
	c.Inv[id] = (c.Inv[id] or 0) + 1
	tell(player, "Bought a " .. item.Name .. "! Press Place to put it on your plot.", GOLD)
	return true
end

actions.Place = function(player, c, _, id, x, z, turns)
	if not Customize.DecorById[id] or (c.Inv[id] or 0) < 1 or type(x) ~= "number" or type(z) ~= "number" or x ~= x or z ~= z then
		return false
	end
	if not getPlotOf(player) then
		return false
	end
	if #c.Decor >= Customize.GetLevel(c.Level).DecorSlots then
		tell(player, "Your plot is full! Level it up for more decoration slots.", RED)
		return false
	end
	x = math.floor(x * 2 + 0.5) / 2
	z = math.floor(z * 2 + 0.5) / 2
	if not Customize.CanPlaceAt(x, z, c.Level) then
		tell(player, "You can't put that there! (Level up your plot to dig out more room.)", RED)
		return false
	end
	c.Inv[id] -= 1
	if c.Inv[id] <= 0 then
		c.Inv[id] = nil
	end
	table.insert(c.Decor, { Id = id, X = x, Z = z, R = math.floor(tonumber(turns) or 0) % 8 })
	redraw(player, false)
	return true
end

actions.PickUp = function(player, c, _, index)
	local d = type(index) == "number" and c.Decor[index]
	if not d then
		return false
	end
	table.remove(c.Decor, index)
	c.Inv[d.Id] = (c.Inv[d.Id] or 0) + 1
	redraw(player, false)
	return true
end

actions.Like = function(player, _, _, userId)
	local owner = type(userId) == "number" and Players:GetPlayerByUserId(userId)
	if owner then
		PlotCustom.Like(player, owner)
	end
	return true
end

-- Level up from the prompt on the plot's Mining Speed board (server/Plots.luau)
function PlotCustom.LevelUp(player)
	local c, data = custom(player)
	return c ~= nil and actions.LevelUp(player, c, data) == true
end

-- One remote for every menu action. Returns ok, the player's customization state.
Remotes.Customize.OnServerInvoke = function(player, action, ...)
	local c, data = custom(player)
	local handler = type(action) == "string" and actions[action]
	if not c or not handler then
		return false, nil
	end
	local ok = handler(player, c, data, ...)
	return ok == true, state(player)
end

---------------------------------------------------------------- Top Plots board and Plot of the Hour

local function buildBoard()
	local cf = Hub.LeaderboardCFrame() -- -Z faces the fountain
	local model = Instance.new("Model")
	model.Name = "TopPlotsBoard"
	for _, side in { -1, 1 } do
		part(model, { Name = "Post", Size = Vector3.new(0.8, 12, 0.8), CFrame = cf * CFrame.new(side * 6, 6.5, 0.3), Color = rgb(100, 68, 45), Material = Enum.Material.Wood })
	end
	part(model, { Name = "Roof", Size = Vector3.new(14, 0.5, 3), CFrame = cf * CFrame.new(0, 12.6, -0.4) * CFrame.Angles(math.rad(-20), 0, 0), Color = rgb(100, 68, 45), Material = Enum.Material.WoodPlanks })
	local board = part(model, { Name = "Board", Size = Vector3.new(11, 10, 0.4), CFrame = cf * CFrame.new(0, 7, 0), Color = rgb(70, 50, 40), Material = Enum.Material.WoodPlanks })
	part(model, { Name = "Trim", Size = Vector3.new(11.4, 0.4, 0.5), CFrame = cf * CFrame.new(0, 2, 0), Color = rgb(255, 205, 60), Material = Enum.Material.Neon })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = gui
	local lines = {}
	for i = 0, 10 do
		local label = Instance.new("TextLabel")
		label.LayoutOrder = i
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, i == 0 and 0.16 or 0.084)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = i == 0 and rgb(255, 215, 90) or (i <= 3 and rgb(255, 240, 180) or rgb(255, 255, 255))
		label.TextStrokeTransparency = 0.3
		label.Text = i == 0 and "TOP PLOTS 👍" or ""
		label.Parent = gui
		lines[i] = label
	end
	model.Parent = workspace
	return lines
end

local names = {}
local function nameOf(userId)
	if names[userId] then
		return names[userId]
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	if ok then
		names[userId] = name
	end
	return ok and name or "???"
end

local function updateBoard(lines)
	local entries = nil
	if orderedLikes then
		local ok, pages = pcall(function()
			return orderedLikes:GetSortedAsync(false, 10)
		end)
		if ok then
			entries = {}
			for _, entry in pages:GetCurrentPage() do
				table.insert(entries, { name = nameOf(tonumber(entry.key)), likes = entry.value })
			end
		end
	end
	if not entries then -- no saving (like a Studio test): show this server's players
		entries = {}
		for _, player in Players:GetPlayers() do
			local c = custom(player)
			if c then
				table.insert(entries, { name = player.Name, likes = c.Likes })
			end
		end
		table.sort(entries, function(a, b)
			return a.likes > b.likes
		end)
	end
	for i = 1, 10 do
		local entry = entries[i]
		lines[i].Text = entry and (i .. ". " .. entry.name .. "  ·  " .. formatNumber(entry.likes)) or ""
	end
end

local function pickPlotOfTheHour()
	local bestId, bestLikes = nil, 0
	for userId, likes in likesThisHour do
		if likes > bestLikes and Players:GetPlayerByUserId(userId) then
			bestId, bestLikes = userId, likes
		end
	end
	likesThisHour = {}
	local oldWinner = plotOfTheHour and Players:GetPlayerByUserId(plotOfTheHour)
	plotOfTheHour = bestId
	if oldWinner and getPlotOf(oldWinner) then
		refreshPlot(getPlotOf(oldWinner))
	end
	local winner = bestId and Players:GetPlayerByUserId(bestId)
	if not winner then
		return
	end
	local settings = Customize.Likes
	local reward = PlayerData.ScaledReward(winner, settings.RewardCoins, settings.RewardIncomeSeconds)
	PlayerData.AddCoins(winner, reward)
	Remotes.Announce:FireAllClients("👑 PLOT OF THE HOUR: " .. winner.DisplayName .. "'s plot! (" .. bestLikes .. " likes)\nGo check it out!", 5)
	tell(winner, "Your plot won Plot of the Hour! +" .. formatNumber(reward) .. " coins", GOLD)
	if getPlotOf(winner) then
		refreshPlot(getPlotOf(winner))
	end
end

function PlotCustom.Start()
	local lines = buildBoard()
	task.spawn(function()
		while true do
			-- save new like totals for the Top Plots board
			for userId, likes in likesToSave do
				likesToSave[userId] = nil
				if orderedLikes then
					pcall(function()
						orderedLikes:SetAsync(tostring(userId), likes)
					end)
				end
			end
			updateBoard(lines)
			task.wait(60)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Customize.Likes.PlotOfTheHourEvery)
			pickPlotOfTheHour()
		end
	end)
end

return PlotCustom
