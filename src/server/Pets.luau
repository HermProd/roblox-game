-- Your 3 best rocks follow you around, each with its own personality.
-- Their hopping, floating and silly tricks are done on the owner's screen in
-- client/PetAnimator.luau, by moving the RockPetAttachment that each pet follows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RockData = require(ReplicatedStorage.Shared.RockData)
local RockModel = require(script.Parent.RockModel)

local Pets = {}

local PET_SIZE = 1.8
local MAX_PETS = 3

-- Where each pet walks, relative to you: right, up, behind. Must match client/PetAnimator.luau
Pets.Offsets = {
	Vector3.new(2.8, 0.5, 2.5),
	Vector3.new(-2.8, 0.5, 2.5),
	Vector3.new(0, 0.5, 5),
}

-- Every kind of rock always has the same personality, so each one feels like a character.
-- (How fast it keeps up with you is part of its personality.)
local PERSONALITIES = {
	{ Name = "Bouncy", Speed = 35 },
	{ Name = "Sleepy", Speed = 14 },
	{ Name = "Zoomy", Speed = 60 },
	{ Name = "Curious", Speed = 30 },
	{ Name = "Shy", Speed = 25 },
	{ Name = "Show-off", Speed = 40 },
}

local function personalityFor(rockId)
	local baseId = string.match(rockId, "^[^@]+") or rockId -- same personality with or without a mutation
	local hash = 0
	for i = 1, #baseId do
		hash = (hash * 31 + string.byte(baseId, i)) % 1000003
	end
	return PERSONALITIES[hash % #PERSONALITIES + 1]
end

local function clear(character, root)
	for _, child in character:GetChildren() do
		if child.Name == "RockPet" then
			child:Destroy()
		end
	end
	for _, child in root:GetChildren() do
		if string.match(child.Name, "^RockPetAttachment") then
			child:Destroy()
		end
	end
end

local function makePet(player, character, root, rockId, slot)
	local offset = Pets.Offsets[slot]
	local personality = personalityFor(rockId)

	local pet = RockModel.Create(rockId, PET_SIZE)
	pet.Name = "RockPet"
	pet.CanCollide = false
	pet.CanQuery = false
	pet.CanTouch = false
	pet.Massless = true
	pet.CFrame = root.CFrame * CFrame.new(offset)
	pet:SetAttribute("Slot", slot)
	pet:SetAttribute("Personality", personality.Name)

	local petAttachment = Instance.new("Attachment")
	petAttachment.Parent = pet

	local target = Instance.new("Attachment")
	target.Name = "RockPetAttachment" .. slot
	target.Position = offset
	target.Parent = root

	local align = Instance.new("AlignPosition")
	align.Attachment0 = petAttachment
	align.Attachment1 = target
	align.MaxForce = 100000
	align.Responsiveness = personality.Speed
	align.Parent = pet

	local turn = Instance.new("AlignOrientation")
	turn.Attachment0 = petAttachment
	turn.Attachment1 = target
	turn.MaxTorque = 100000
	turn.Responsiveness = 30
	turn.Parent = pet

	local rarity = RockData.GetRarity(rockId)
	local _, mutation = RockData.Parse(rockId)
	RockModel.AddLabel(pet, RockData.GetDisplayName(rockId), rarity.Color, 1.8).MaxDistance = 40

	-- Sparkly trail in the rarity's color
	local trailTop = Instance.new("Attachment")
	trailTop.Position = Vector3.new(0, PET_SIZE * 0.3, 0)
	trailTop.Parent = pet
	local trailBottom = Instance.new("Attachment")
	trailBottom.Position = Vector3.new(0, -PET_SIZE * 0.3, 0)
	trailBottom.Parent = pet
	local trail = Instance.new("Trail")
	trail.Attachment0 = trailTop
	trail.Attachment1 = trailBottom
	trail.Color = ColorSequence.new(mutation and mutation.Color or rarity.Color)
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.Lifetime = 0.35
	trail.LightEmission = 0.5
	trail.Parent = pet

	-- Rare rocks glow
	if rarity.Order >= RockData.RarityByName.Epic.Order or mutation then
		local glow = Instance.new("PointLight")
		glow.Color = mutation and mutation.Color or rarity.Color
		glow.Range = 8
		glow.Brightness = 1.2
		glow.Parent = pet
	end

	pet.Parent = character
	pcall(function()
		pet:SetNetworkOwner(player) -- smoother movement
	end)
end

local function update(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	clear(character, root)

	local list = string.split(player:GetAttribute("PetRocks") or "", ",")
	for slot = 1, math.min(MAX_PETS, #list) do
		if list[slot] ~= "" then
			makePet(player, character, root, list[slot], slot)
		end
	end
end

-- Keeps the pets up to date when the player respawns or gets better rocks.
function Pets.Track(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		update(player)
	end)
	player:GetAttributeChangedSignal("PetRocks"):Connect(function()
		update(player)
	end)
	if player.Character then
		update(player)
	end
end

return Pets
