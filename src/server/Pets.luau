-- Pets: the two Pet Rollers on the plaza, your pet list (up to PetData.MaxPets), the one pet
-- you have equipped following you around (it boosts your coins), and selling pets.
-- The equipped pet's hopping and tricks run on the owner's screen (client/PetAnimator.luau),
-- which moves the RockPetAttachment the pet follows.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetData = require(ReplicatedStorage.Shared.PetData)
local PetModels = require(ReplicatedStorage.Shared.PetModels)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local RockModel = require(script.Parent.RockModel)
local Hub = require(script.Parent.Hub)
local Shop = require(script.Parent.Shop)

local Pets = {}

local PET_SCALE = 0.85
local rng = Random.new()
local lastRoll = {} -- [player] = os.clock() of their last pet roll
local lastRollTime = {} -- [player] = how long that roll's reveal lasts

local function formatNumber(n)
	local s = tostring(math.floor(n))
	while true do
		local replaced, count = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		s = replaced
		if count == 0 then
			return s
		end
	end
end

---------------------------------------------------------------- The pet that follows you

-- Every kind of pet always has the same personality (see client/PetAnimator.luau)
local PERSONALITIES = {
	{ Name = "Bouncy", Speed = 35 },
	{ Name = "Sleepy", Speed = 18 },
	{ Name = "Zoomy", Speed = 60 },
	{ Name = "Curious", Speed = 30 },
	{ Name = "Shy", Speed = 25 },
	{ Name = "Show-off", Speed = 40 },
}
local function personalityFor(id)
	local hash = 0
	for i = 1, #id do
		hash = (hash * 31 + string.byte(id, i)) % 1000003
	end
	return PERSONALITIES[hash % #PERSONALITIES + 1]
end

local function clearFollower(character)
	for _, child in character:GetChildren() do
		if child.Name == "RockPet" then
			child:Destroy()
		end
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		for _, child in root:GetChildren() do
			if string.match(child.Name, "^RockPetAttachment") then
				child:Destroy()
			end
		end
	end
end

function Pets.Refresh(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	clearFollower(character)
	local id = PlayerData.EquippedPetId(player)
	local model = id and PetModels.Build(id, PET_SCALE)
	if not model then
		return
	end
	local info = PetData.ById[id]
	local personality = personalityFor(id)
	local offset = Vector3.new(3, info.Look.Float and -0.4 or -1.6, 2.5) -- beside and a bit behind you
	model.Name = "RockPet"
	model:SetAttribute("Slot", 1)
	model:SetAttribute("Personality", personality.Name)
	model:SetAttribute("OffsetY", offset.Y)
	model:SetAttribute("PetId", id)

	local petRoot = model.PrimaryPart
	model:PivotTo(root.CFrame * CFrame.new(offset))
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			if p ~= petRoot then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = petRoot
				weld.Part1 = p
				weld.Parent = p
			end
		end
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end

	local petAttachment = Instance.new("Attachment")
	petAttachment.Parent = petRoot
	local target = Instance.new("Attachment")
	target.Name = "RockPetAttachment1"
	target.Position = offset
	target.Parent = root
	local align = Instance.new("AlignPosition")
	align.Attachment0 = petAttachment
	align.Attachment1 = target
	align.MaxForce = 100000
	align.Responsiveness = personality.Speed
	align.Parent = petRoot
	local turn = Instance.new("AlignOrientation")
	turn.Attachment0 = petAttachment
	turn.Attachment1 = target
	turn.MaxTorque = 100000
	turn.Responsiveness = 30
	turn.Parent = petRoot

	-- a name tag in the rarity's color
	local rarity = PetData.GetRarity(id)
	local tag = RockModel.AddLabel(petRoot, info.Name, rarity.Color, 2.2)
	tag.Size = UDim2.fromOffset(150, 26)
	tag.MaxDistance = 60

	model.Parent = character
	pcall(function()
		petRoot:SetNetworkOwner(player) -- smoother movement
	end)
end

local function watch(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		PlayerData.WaitFor(player)
		Pets.Refresh(player)
	end)
	if player.Character then
		task.spawn(function()
			PlayerData.WaitFor(player)
			Pets.Refresh(player)
		end)
	end
end

---------------------------------------------------------------- Your pets (menu)

local function state(player)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	return { Pets = data.Pets, Equipped = data.EquippedPet, Max = PetData.MaxPets, Seen = data.PetsSeen }
end

Remotes.Pets.OnServerInvoke = function(player, action, uid)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	if action == "Equip" and type(uid) == "number" then
		if PlayerData.EquipPet(player, uid) then
			Pets.Refresh(player)
		end
	elseif action == "Unequip" then
		PlayerData.EquipPet(player, 0)
		Pets.Refresh(player)
	elseif action == "Sell" and type(uid) == "number" then
		local wasEquipped = data.EquippedPet == uid
		local id = PlayerData.RemovePet(player, uid)
		if id then
			local price = PetData.SellPrice(id)
			PlayerData.AddCoins(player, price)
			Remotes.Toast:FireClient(player, "Sold " .. PetData.ById[id].Name .. " for " .. formatNumber(price) .. " coins!", Color3.fromRGB(255, 215, 90))
			if wasEquipped then
				Pets.Refresh(player)
			end
		end
	elseif action == "SellAll" then -- every pet except the equipped one
		local coins, sold = 0, 0
		for _, pet in table.clone(data.Pets) do
			if pet.Uid ~= data.EquippedPet and PlayerData.RemovePet(player, pet.Uid) then
				coins += PetData.SellPrice(pet.Id)
				sold += 1
			end
		end
		if sold > 0 then
			PlayerData.AddCoins(player, coins)
			Remotes.Toast:FireClient(player, "Sold " .. sold .. " pets for " .. formatNumber(coins) .. " coins!", Color3.fromRGB(255, 215, 90))
		end
	end
	return state(player)
end

---------------------------------------------------------------- Pet Rollers

-- How long the pet reveal plays on the player's screen (client/PetsUI.luau). They can't roll
-- again until it's done, and big announcements wait for it so they don't spoil the surprise.
local REVEAL_TIMES = { 4.3, 4.7 } -- Pet Roller, Gem Pet Roller (the Gem one's suspense is longer)
local function revealTime(rollerIndex)
	return REVEAL_TIMES[rollerIndex] or REVEAL_TIMES[1]
end

-- Gives pets (from a roll or an admin) and plays the reveal. Returns how many were given
-- (fewer if their pets filled up).
function Pets.GiveMany(player, ids, rollerIndex)
	local results = {}
	for _, id in ids do
		local uid = PlayerData.AddPet(player, id)
		if uid then
			table.insert(results, { Id = id, Uid = uid })
		end
	end
	if #results == 0 then
		return 0
	end
	local data = PlayerData.Get(player)
	local autoEquip = data and data.EquippedPet == 0
	if autoEquip then -- nothing equipped yet: put on the best new one
		local best = results[1]
		for _, result in results do
			if PetData.ById[result.Id].Boost > PetData.ById[best.Id].Boost then
				best = result
			end
		end
		PlayerData.EquipPet(player, best.Uid)
	end
	Remotes.PetResult:FireClient(player, results, rollerIndex or 0)
	task.delay(revealTime(rollerIndex), function()
		if autoEquip and player.Parent then
			Pets.Refresh(player)
		end
		for _, result in results do
			local rarity = PetData.GetRarity(result.Id)
			if rarity.Order >= PetData.RarityByName.Legendary.Order then
				Remotes.Announce:FireAllClients(player.DisplayName .. " got a " .. rarity.Name:upper() .. " " .. PetData.ById[result.Id].Name .. "!", 3)
			end
		end
	end)
	return #results
end

function Pets.Give(player, id, rollerIndex)
	return Pets.GiveMany(player, { id }, rollerIndex) > 0
end

local emitters = {}

-- Rolls `count` pets at roller `index`. Returns "rolled", "busy", "full" or "poor".
local function roll(player, index, count, quiet)
	local roller = PetData.Rollers[index]
	local data = PlayerData.Get(player)
	if not data then
		return "busy"
	end
	if os.clock() - (lastRoll[player] or 0) < (lastRollTime[player] or 0) then
		return "busy" -- still watching the last one
	end
	local space = PetData.MaxPets - #data.Pets
	if space < count then
		if not quiet then
			local message = space <= 0 and ("Your pets are full (" .. PetData.MaxPets .. "/" .. PetData.MaxPets .. ")! Sell some at the Sell Station.")
				or ("You only have room for " .. space .. " more pet" .. (space == 1 and "" or "s") .. ". Sell some at the Sell Station.")
			Remotes.Announce:FireClient(player, message, 3)
		end
		return "full"
	end
	local cost = roller.Cost * count
	if not PlayerData.SpendCoins(player, cost) then
		if not quiet then
			Remotes.Announce:FireClient(player, "Not enough coins! " .. (count > 1 and (count .. " rolls") or ("The " .. roller.Name)) .. " costs " .. formatNumber(cost) .. ".", 2)
		end
		return "poor"
	end
	lastRoll[player] = os.clock()
	lastRollTime[player] = revealTime(index)
	local ids = {}
	local best = nil
	for _ = 1, count do
		local pet = PetData.Roll(rng, index)
		table.insert(ids, pet.Id)
		if not best or PetData.GetRarity(pet.Id).Order > PetData.GetRarity(best).Order then
			best = pet.Id
		end
	end
	Pets.GiveMany(player, ids, index)
	local emitter = emitters[index]
	if emitter then
		task.delay(revealTime(index) - 2.2, function() -- when the pet pops out on their screen
			emitter.Color = ColorSequence.new(PetData.GetRarity(best).Color)
			emitter:Emit(30)
		end)
	end
	return "rolled"
end

-- Auto Roll (game pass): keeps rolling until you walk away, run out of coins or space,
-- press T again, or a race starts
local autoRolling = {} -- [player] = roller index
local function startAutoRoll(player, index, base)
	local roller = PetData.Rollers[index]
	if autoRolling[player] == index then
		autoRolling[player] = nil
		Remotes.Toast:FireClient(player, "Auto Roll stopped.", Color3.fromRGB(200, 200, 210))
		return
	end
	autoRolling[player] = index
	Remotes.Toast:FireClient(player, "Auto Roll ON at the " .. roller.Name .. ". Press T again or walk away to stop.", Color3.fromRGB(140, 200, 255))
	task.spawn(function()
		while autoRolling[player] == index and player.Parent do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root or (root.Position - base.Position).Magnitude > 16 or workspace:GetAttribute("RaceActive") then
				autoRolling[player] = nil
				Remotes.Toast:FireClient(player, "Auto Roll stopped.", Color3.fromRGB(200, 200, 210))
				break
			end
			local result = roll(player, index, 1, true)
			if result == "poor" or result == "full" then
				autoRolling[player] = nil
				Remotes.Announce:FireClient(player, result == "full" and "Auto Roll stopped: your pets are full! Sell some at the Sell Station." or ("Auto Roll stopped: not enough coins for the " .. roller.Name .. "."), 2.5)
				break
			end
			task.wait(0.3)
		end
	end)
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

local function buildRoller(index, origin)
	local roller = PetData.Rollers[index]
	local model = Instance.new("Model")
	model.Name = roller.Name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	-- a round pink/blue stand with a glass dome full of pets
	local base = part(model, {
		Name = "Base",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(5, 8.5, 8.5),
		CFrame = origin * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(255, 255, 255),
	})
	part(model, {
		Name = "Trim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 9.1, 9.1),
		CFrame = origin * CFrame.new(0, 5.3, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = roller.Color,
		Material = Enum.Material.Neon,
	})
	part(model, {
		Name = "Stripe",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 8.7, 8.7),
		CFrame = origin * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = roller.Color,
	})
	local dome = part(model, {
		Name = "Dome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 7.5,
		CFrame = origin * CFrame.new(0, 8.8, 0),
		Color = roller.Color:Lerp(Color3.new(1, 1, 1), 0.6),
		Material = Enum.Material.Glass,
		Transparency = 0.6,
		CanCollide = false,
	})
	-- show off 3 of its pets inside: the rarest it can give
	local shown = roller.Display
	for i, id in shown do
		local angle = (i / #shown) * math.pi * 2 + math.pi / 2
		local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local display = PetModels.Build(id, 0.6)
		if display then
			local spot = (origin * CFrame.new(outward * 1.5 + Vector3.new(0, 6.6, 0))).Position
			display:PivotTo(CFrame.lookAt(spot, spot - outward)) -- faces out of the dome (front is -Z)
			for _, p in display:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide = false
				end
			end
			display.Parent = model
		end
	end

	-- name and price above
	local sign = RockModel.AddLabel(base, roller.Name:upper() .. "\n" .. formatNumber(roller.Cost) .. " coins", roller.Color:Lerp(Color3.new(1, 1, 1), 0.3), 12.5)
	sign.Size = UDim2.fromOffset(240, 64)
	sign.AlwaysOnTop = true
	sign.LightInfluence = 0
	sign.MaxDistance = 200
	CollectionService:AddTag(sign, "RollerName")

	-- odds on a sign beside it
	part(model, { Name = "OddsPost", Size = Vector3.new(0.6, 9, 0.6), CFrame = origin * CFrame.new(7.5, 1.5, -0.3), Color = Color3.fromRGB(70, 60, 95) })
	local oddsSign = part(model, { Name = "OddsSign", Size = Vector3.new(5.5, 6.5, 0.3), CFrame = origin * CFrame.new(7.5, 6.6, 0), Color = Color3.fromRGB(35, 30, 55) })
	local screen = Instance.new("SurfaceGui")
	screen.Face = Enum.NormalId.Back
	screen.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	screen.PixelsPerStud = 50
	screen.LightInfluence = 0
	screen.Parent = oddsSign
	local board = Instance.new("Frame")
	board.AnchorPoint = Vector2.new(0.5, 0.5)
	board.Position = UDim2.fromScale(0.5, 0.5)
	board.Size = UDim2.fromScale(0.9, 0.9)
	board.BackgroundTransparency = 1
	board.Parent = screen
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = board
	local rows = { { "PET ODDS", "", Color3.new(1, 1, 1) } }
	for _, rarity in PetData.Rarities do
		local weight = roller.Weights[rarity.Name] or 0
		if weight > 0 then
			table.insert(rows, { rarity.Name, (weight == math.floor(weight) and string.format("%d%%", weight) or string.format("%.1f%%", weight)), rarity.Color })
		end
	end
	for order, info in rows do
		local holder = Instance.new("Frame")
		holder.LayoutOrder = order
		holder.Size = UDim2.new(1, 0, 1 / #rows, 0)
		holder.BackgroundTransparency = 1
		holder.Parent = board
		for i = 1, 2 do
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(i == 1 and 0.64 or 0.36, 0.9)
			label.Position = UDim2.fromScale(i == 1 and 0 or 0.64, 0.05)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.FredokaOne
			label.Text = info[i]
			label.TextColor3 = info[3]
			label.TextScaled = true
			label.TextXAlignment = i == 1 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
			label.TextStrokeTransparency = 0.3
			label.Parent = holder
			local maxSize = Instance.new("UITextSizeConstraint")
			maxSize.MaxTextSize = 34
			maxSize.Parent = label
		end
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Roll a pet (" .. formatNumber(roller.Cost) .. " coins)"
	prompt.ObjectText = roller.Name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = base
	CollectionService:AddTag(prompt, "RollPrompt") -- players' screens hide it during a reveal
	prompt.Triggered:Connect(function(player)
		roll(player, index, 1)
	end)

	-- Roll 3 at once (R, or D-pad up on a controller)
	local prompt3 = Instance.new("ProximityPrompt")
	prompt3.ActionText = "Roll x3 (" .. formatNumber(roller.Cost * 3) .. " coins)"
	prompt3.ObjectText = roller.Name
	prompt3.HoldDuration = 0
	prompt3.MaxActivationDistance = 10
	prompt3.RequiresLineOfSight = false
	prompt3.KeyboardKeyCode = Enum.KeyCode.R
	prompt3.GamepadKeyCode = Enum.KeyCode.DPadUp
	prompt3.UIOffset = Vector2.new(0, 80) -- just below the normal Roll prompt
	prompt3.Parent = base
	CollectionService:AddTag(prompt3, "RollPrompt") -- players' screens hide it during a reveal
	prompt3.Triggered:Connect(function(player)
		roll(player, index, 3)
	end)

	-- Auto Roll (T, or Y on a controller): on/off if you own the pass, otherwise offers to buy it
	local autoPrompt = Instance.new("ProximityPrompt")
	autoPrompt.ActionText = "Auto Roll"
	autoPrompt.ObjectText = roller.Name
	autoPrompt.HoldDuration = 0
	autoPrompt.MaxActivationDistance = 10
	autoPrompt.RequiresLineOfSight = false
	autoPrompt.KeyboardKeyCode = Enum.KeyCode.T
	autoPrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	autoPrompt.UIOffset = Vector2.new(0, 160)
	autoPrompt.Parent = base
	CollectionService:AddTag(autoPrompt, "RollPrompt") -- players' screens hide it during a reveal
	autoPrompt.Triggered:Connect(function(player)
		if player:GetAttribute("AutoRoll") then
			startAutoRoll(player, index, base)
		else
			Shop.Prompt(player, "AutoRoll")
		end
	end)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
	emitter.Lifetime = NumberRange.new(0.8, 1.4)
	emitter.Speed = NumberRange.new(12, 22)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 3
	emitter.LightEmission = 0.6
	emitter.Parent = dome
	emitters[index] = emitter

	model.PrimaryPart = base
	model.Parent = workspace
end

function Pets.Build()
	for index in PetData.Rollers do
		buildRoller(index, Hub.PetRollerCFrame(index))
	end
end

function Pets.Start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastRoll[player] = nil
		lastRollTime[player] = nil
		autoRolling[player] = nil
	end)
end

return Pets
