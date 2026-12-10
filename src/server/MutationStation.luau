-- The Mutation Station: a bubbling cauldron on a glowing rune platform, in the circle of
-- stations around the fountain in the middle. Press E (or X) to open the mutation screen.
-- The actual mutating happens in PlayerData.Mutate; this file handles the request and effects.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Celebrate = require(script.Parent.Celebrate)
local Quests = require(script.Parent.Quests)
local Hub = require(script.Parent.Hub)

local MutationStation = {}

-- In the circle with the rollers around the fountain, facing out (see server/Hub.luau)
local POSITION = Hub.StationCFrame()
local GREEN = Color3.fromRGB(120, 255, 140)
local PINK = Color3.fromRGB(255, 120, 220)
local PURPLE = Color3.fromRGB(170, 110, 255)

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

function MutationStation.Build()
	local model = Instance.new("Model")
	model.Name = "MutationStation"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local upright = CFrame.Angles(0, 0, math.rad(90)) -- cylinders lie on their side by default

	-- Round stone platform with glowing rune rings
	part(model, { Name = "Platform", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 24, 24), CFrame = POSITION * CFrame.new(0, 0.4, 0) * upright, Color = Color3.fromRGB(80, 70, 105), Material = Enum.Material.Slate })
	for _, ring in { { 23, PURPLE }, { 15, GREEN } } do
		part(model, { Name = "RuneRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, ring[1], ring[1]), CFrame = POSITION * CFrame.new(0, 1.02, 0) * upright, Color = ring[2], Material = Enum.Material.Neon, CanCollide = false })
		part(model, { Name = "RuneGap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, ring[1] - 1, ring[1] - 1), CFrame = POSITION * CFrame.new(0, 1.03, 0) * upright, Color = Color3.fromRGB(80, 70, 105), Material = Enum.Material.Slate, CanCollide = false })
	end
	-- little glowing rune stones around the edge
	for i = 1, 12 do
		local angle = (i / 12) * math.pi * 2
		part(model, {
			Name = "Rune",
			Size = Vector3.new(0.8, 0.15, 1.4),
			CFrame = POSITION * CFrame.Angles(0, -angle, 0) * CFrame.new(9.5, 1.05, 0),
			Color = i % 2 == 0 and PINK or GREEN,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end

	-- The cauldron, on three stubby legs
	for i = 1, 3 do
		local angle = i * (math.pi * 2 / 3)
		part(model, { Name = "Leg", Size = Vector3.new(1.2, 2, 1.2), CFrame = POSITION * CFrame.new(math.cos(angle) * 4, 2, math.sin(angle) * 4), Color = Color3.fromRGB(45, 40, 60) })
	end
	local pot = part(model, {
		Name = "Cauldron",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(12, 12, 12),
		CFrame = POSITION * CFrame.new(0, 6, 0),
		Color = Color3.fromRGB(55, 48, 80),
		Material = Enum.Material.Metal,
	})
	part(model, {
		Name = "Rim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.2, 10.5, 10.5),
		CFrame = POSITION * CFrame.new(0, 10.6, 0) * upright,
		Color = PINK,
		Material = Enum.Material.Neon,
	})
	local goo = part(model, {
		Name = "Goo",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 9.6, 9.6),
		CFrame = POSITION * CFrame.new(0, 10.9, 0) * upright,
		Color = GREEN,
		Material = Enum.Material.Neon,
	})

	-- bubbles, and green mist spilling over the top
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bubbles.Color = ColorSequence.new(Color3.fromRGB(150, 255, 170), Color3.fromRGB(255, 150, 230))
	bubbles.Size = NumberSequence.new(0.9, 0)
	bubbles.Lifetime = NumberRange.new(1, 2)
	bubbles.Rate = 25
	bubbles.Speed = NumberRange.new(4, 7)
	bubbles.SpreadAngle = Vector2.new(25, 25)
	bubbles.LightEmission = 0.7
	bubbles.EmissionDirection = Enum.NormalId.Right -- the goo is on its side, so "Right" points up
	bubbles.Parent = goo
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(Color3.fromRGB(140, 255, 160), Color3.fromRGB(200, 140, 255))
	mist.Size = NumberSequence.new(3, 7)
	mist.Transparency = NumberSequence.new(0.6, 1)
	mist.Lifetime = NumberRange.new(2, 3)
	mist.Rate = 6
	mist.Speed = NumberRange.new(1, 2.5)
	mist.SpreadAngle = Vector2.new(40, 40)
	mist.LightEmission = 0.4
	mist.EmissionDirection = Enum.NormalId.Right
	mist.Parent = goo

	-- a beam of light shooting up out of the goo
	local beamBottom = Instance.new("Attachment")
	beamBottom.Parent = goo
	local beamTop = Instance.new("Attachment")
	beamTop.Position = Vector3.new(16, 0, 0) -- "up" for the sideways goo
	beamTop.Parent = goo
	local beam = Instance.new("Beam")
	beam.Attachment0 = beamBottom
	beam.Attachment1 = beamTop
	beam.Color = ColorSequence.new(GREEN, PURPLE)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	beam.Width0 = 6
	beam.Width1 = 1
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.FaceCamera = true
	beam.Parent = goo

	local light = Instance.new("PointLight")
	light.Color = GREEN
	light.Range = 22
	light.Brightness = 2
	light.Parent = goo

	-- Four pillars with floating, spinning crystals on top
	for i = 1, 4 do
		local angle = (i / 4) * math.pi * 2 + math.pi / 4
		local spot = POSITION * CFrame.new(math.cos(angle) * 9.5, 0, math.sin(angle) * 9.5)
		part(model, { Name = "Pillar", Size = Vector3.new(1.6, 7, 1.6), CFrame = spot * CFrame.new(0, 4.4, 0), Color = Color3.fromRGB(95, 85, 125), Material = Enum.Material.Slate })
		part(model, { Name = "PillarCap", Size = Vector3.new(2.2, 0.6, 2.2), CFrame = spot * CFrame.new(0, 8.1, 0), Color = PINK, Material = Enum.Material.Neon })
		local color = i % 2 == 0 and PURPLE or GREEN
		local crystal = part(model, {
			Name = "FloatingCrystal",
			Size = Vector3.new(1.3, 2.6, 1.3),
			CFrame = spot * CFrame.new(0, 10.5, 0) * CFrame.Angles(0, 0, math.rad(45)),
			Color = color,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		crystal:SetAttribute("BaseY", crystal.Position.Y)
		CollectionService:AddTag(crystal, "SpinCrystal") -- players' screens make it bob and spin
		local glow = Instance.new("PointLight")
		glow.Color = color
		glow.Range = 10
		glow.Parent = crystal
	end

	-- Glowing orbs circling above the cauldron
	for i = 1, 3 do
		local orb = part(model, {
			Name = "Orb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 1.2,
			CFrame = POSITION * CFrame.new(0, 14, 0),
			Color = ({ GREEN, PINK, PURPLE })[i],
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		orb:SetAttribute("OrbitCenter", (POSITION * CFrame.new(0, 14, 0)).Position)
		orb:SetAttribute("OrbitAngle", i * (math.pi * 2 / 3))
		CollectionService:AddTag(orb, "OrbitOrb") -- players' screens make them circle
	end

	-- Arch with the station's name, on the outside
	local archSpot = POSITION * CFrame.new(0, 0, -13)
	for _, side in { -1, 1 } do
		part(model, { Name = "ArchPost", Size = Vector3.new(1.4, 14, 1.4), CFrame = archSpot * CFrame.new(side * 9, 7, 0), Color = Color3.fromRGB(95, 85, 125), Material = Enum.Material.Slate })
		part(model, { Name = "ArchGlow", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = archSpot * CFrame.new(side * 9, 14.5, 0), Color = GREEN, Material = Enum.Material.Neon, CanCollide = false })
	end
	local archSign = part(model, { Name = "ArchSign", Size = Vector3.new(19, 4, 0.6), CFrame = archSpot * CFrame.new(0, 12.5, 0), Color = Color3.fromRGB(60, 45, 90) })
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = archSign
		for row, info in { { "MUTATION STATION", GREEN, 0, 0.62 }, { Config.MutationCost .. " rocks in, 1 maybe-mutated rock out", Color3.new(1, 1, 1), 0.62, 0.34 } } do
			local label = Instance.new("TextLabel")
			label.Position = UDim2.fromScale(0.14, info[3]) -- clear of the arch posts on each side
			label.Size = UDim2.fromScale(0.72, info[4])
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.FredokaOne
			label.TextScaled = true
			label.TextColor3 = info[2]
			label.TextStrokeTransparency = 0.2
			label.Text = info[1]
			label.Name = row == 1 and "Title" or "Subtitle"
			label.Parent = gui
		end
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Mutate rocks"
	prompt.ObjectText = "Mutation Station"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = pot
	CollectionService:AddTag(prompt, "RollPrompt") -- players' screens hide it during a reveal
	prompt.Triggered:Connect(function(player)
		Remotes.OpenMutation:FireClient(player)
	end)

	local emitter = Celebrate.MakeEmitter(goo)
	Remotes.Mutate.OnServerInvoke = function(player, rockId)
		if not PlayerData.TryStartReveal(player) then
			return nil -- still watching the last reveal
		end
		local key, mutationName = PlayerData.Mutate(player, rockId, Celebrate.RevealDelay)
		if not key then
			PlayerData.CancelReveal(player)
			return nil
		end
		Celebrate.Burst(emitter, key)
		Celebrate.AnnounceBigPull(player, key, "mutated")
		Quests.Increment(player, "Mutate", 1)
		return key, mutationName
	end

	model.PrimaryPart = pot
	model.Parent = workspace
end

return MutationStation
