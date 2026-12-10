-- The Mutation Station: a bubbling cauldron. Press E (or X) to open the mutation screen.
-- The actual mutating happens in PlayerData.Mutate; this file handles the request and effects.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local RockModel = require(script.Parent.RockModel)
local PlayerData = require(script.Parent.PlayerData)
local Celebrate = require(script.Parent.Celebrate)
local Quests = require(script.Parent.Quests)

local MutationStation = {}

local POSITION = CFrame.new(-48, 0, 6)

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

	local pot = part(model, {
		Name = "Cauldron",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(6, 11, 11),
		CFrame = POSITION * CFrame.new(0, 3, 0) * upright,
		Color = Color3.fromRGB(70, 60, 100),
	})
	part(model, {
		Name = "Rim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 12, 12),
		CFrame = POSITION * CFrame.new(0, 6.2, 0) * upright,
		Color = Color3.fromRGB(255, 120, 220),
	})
	local goo = part(model, {
		Name = "Goo",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 10, 10),
		CFrame = POSITION * CFrame.new(0, 6.3, 0) * upright,
		Color = Color3.fromRGB(120, 255, 140),
		Material = Enum.Material.Neon,
	})

	-- bubbles
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bubbles.Color = ColorSequence.new(Color3.fromRGB(150, 255, 170), Color3.fromRGB(255, 150, 230))
	bubbles.Size = NumberSequence.new(0.6, 0)
	bubbles.Lifetime = NumberRange.new(1, 2)
	bubbles.Rate = 12
	bubbles.Speed = NumberRange.new(3, 5)
	bubbles.SpreadAngle = Vector2.new(20, 20)
	bubbles.EmissionDirection = Enum.NormalId.Right -- the goo is on its side, so "Right" points up
	bubbles.Parent = goo

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(150, 255, 170)
	light.Range = 14
	light.Brightness = 1.5
	light.Parent = goo

	local sign = RockModel.AddLabel(pot, "MUTATION STATION\n" .. Config.MutationCost .. " rocks in, 1 maybe-mutated rock out", Color3.fromRGB(150, 255, 170), 9)
	sign.Size = UDim2.fromOffset(300, 70)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Mutate rocks"
	prompt.ObjectText = "Mutation Station"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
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
