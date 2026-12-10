-- Shiny pebble hunt: at night, glowing pebbles appear around the map. Walk into one to collect it.
-- At sunrise the leftover pebbles fade away.
-- Settings are in Config.Pebbles.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Quests = require(script.Parent.Quests)
local Map = require(script.Parent.Map)

local Pebbles = {}

local settings = Config.Pebbles
local rng = Random.new()
local folder = nil
local count = 0

local function formatNumber(n)
	local withCommas = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return withCommas
end

local function pickKind()
	local total = 0
	for _, kind in settings.Kinds do
		total += kind.Chance
	end
	local roll = rng:NextNumber() * total
	for _, kind in settings.Kinds do
		roll -= kind.Chance
		if roll <= 0 then
			return kind
		end
	end
	return settings.Kinds[1]
end

local function spawnOne()
	local spot = Map.RandomSpot({ folder, workspace:FindFirstChild("Scenery") })
	if not spot then
		return
	end
	local kind = pickKind()

	local pebble = Instance.new("Part")
	pebble.Name = kind.Name
	pebble.Shape = Enum.PartType.Ball
	pebble.Size = Vector3.one * kind.Size
	pebble.Color = kind.Color
	pebble.Material = Enum.Material.Neon
	pebble.Anchored = true
	pebble.CanCollide = false
	pebble.CanQuery = false
	pebble.Position = spot + Vector3.new(0, 1.5, 0)
	pebble:SetAttribute("BaseY", pebble.Position.Y) -- players' screens make it bob (client/PetAnimator.luau)
	CollectionService:AddTag(pebble, "Pebble")

	local light = Instance.new("PointLight")
	light.Color = kind.Color
	light.Range = 14
	light.Brightness = 2.5
	light.Parent = pebble

	-- A glowing pillar of light above it, so you can spot it from far away
	local bottom = Instance.new("Attachment")
	bottom.Parent = pebble
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 18, 0)
	top.Parent = pebble
	local beam = Instance.new("Beam")
	beam.Attachment0 = bottom
	beam.Attachment1 = top
	beam.Color = ColorSequence.new(kind.Color)
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.FaceCamera = true
	beam.Width0 = kind.Size * 0.9
	beam.Width1 = kind.Size * 0.3
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Parent = pebble

	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(kind.Color)
	sparkle.Size = NumberSequence.new(0.8, 0)
	sparkle.Lifetime = NumberRange.new(0.6, 1)
	sparkle.Rate = 8
	sparkle.Speed = NumberRange.new(1, 2)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.LightEmission = 0.8
	sparkle.Parent = pebble

	local collected = false
	pebble.Touched:Connect(function(hit)
		if collected then
			return
		end
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player or not PlayerData.Get(player) then
			return
		end
		collected = true
		count -= 1
		local coins = PlayerData.ScaledReward(player, kind.Coins, kind.IncomeSeconds)
		PlayerData.AddCoins(player, coins)
		Quests.Increment(player, "Pebble", 1)
		Remotes.Toast:FireClient(player, kind.Name .. "  +" .. formatNumber(coins) .. " coins", kind.Color)
		pebble:Destroy()
	end)

	pebble.Parent = folder
	count += 1

	task.delay(settings.Lifetime, function()
		if not collected and pebble.Parent then
			collected = true
			count -= 1
			pebble:Destroy()
		end
	end)
end

-- Sunrise: every pebble still out there disappears
function Pebbles.ClearAll()
	if folder then
		folder:ClearAllChildren()
	end
	count = 0
end

function Pebbles.Start()
	folder = Instance.new("Folder")
	folder.Name = "Pebbles"
	folder.Parent = workspace

	task.spawn(function()
		while true do
			task.wait(settings.SpawnEvery)
			if workspace:GetAttribute("Night") and count < settings.MaxOnMap and #Players:GetPlayers() > 0 then
				spawnOne()
			end
		end
	end)
end

return Pebbles
