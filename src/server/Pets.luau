-- Your best rock follows you around.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RockData = require(ReplicatedStorage.Shared.RockData)
local RockModel = require(script.Parent.RockModel)

local Pets = {}

local PET_SIZE = 1.8
local PET_OFFSET = Vector3.new(2.5, 0.5, 2.5) -- right, up, behind

local function update(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	local old = character:FindFirstChild("RockPet")
	if old then
		old:Destroy()
	end
	local oldAttachment = root:FindFirstChild("RockPetAttachment")
	if oldAttachment then
		oldAttachment:Destroy()
	end

	local rockId = player:GetAttribute("BestRock")
	if not rockId then
		return
	end

	local pet = RockModel.Create(rockId, PET_SIZE)
	pet.Name = "RockPet"
	pet.CanCollide = false
	pet.CanQuery = false
	pet.CanTouch = false
	pet.Massless = true
	pet.CFrame = root.CFrame * CFrame.new(PET_OFFSET)

	local petAttachment = Instance.new("Attachment")
	petAttachment.Parent = pet

	local target = Instance.new("Attachment")
	target.Name = "RockPetAttachment"
	target.Position = PET_OFFSET
	target.Parent = root

	local align = Instance.new("AlignPosition")
	align.Attachment0 = petAttachment
	align.Attachment1 = target
	align.MaxForce = 100000
	align.Responsiveness = 20
	align.Parent = pet

	local turn = Instance.new("AlignOrientation")
	turn.Attachment0 = petAttachment
	turn.Attachment1 = target
	turn.MaxTorque = 100000
	turn.Responsiveness = 20
	turn.Parent = pet

	local info = RockData.ById[rockId]
	local rarity = RockData.GetRarity(rockId)
	RockModel.AddLabel(pet, info.Name, rarity.Color, 1.8).MaxDistance = 50

	pet.Parent = character
	pcall(function()
		pet:SetNetworkOwner(player) -- smoother movement
	end)
end

-- Keeps the pet up to date when the player respawns or gets a better rock.
function Pets.Track(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		update(player)
	end)
	player:GetAttributeChangedSignal("BestRock"):Connect(function()
		update(player)
	end)
	if player.Character then
		update(player)
	end
end

return Pets
