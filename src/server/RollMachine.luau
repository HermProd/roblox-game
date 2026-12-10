-- The Rock Rollers: walk up, press E (or X on a controller), pay coins, get a random rock.
-- Pricier rollers have better odds. Their prices and odds live in Config.Rollers.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local RockModel = require(script.Parent.RockModel)
local Celebrate = require(script.Parent.Celebrate)
local Quests = require(script.Parent.Quests)
local Weather = require(script.Parent.Weather)
local Hub = require(script.Parent.Hub)
local Shop = require(script.Parent.Shop)

local RollMachine = {}

-- Rollers stand in a row in front of spawn, cheapest on the left

local rng = Random.new()

local function formatNumber(n)
	local withCommas = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return withCommas
end

local function formatPercent(p)
	if p == math.floor(p) then
		return string.format("%d%%", p)
	end
	return string.format("%.1f%%", p)
end

local emitters = {} -- [rollerIndex] = sparkle emitter in that roller's dome

-- Picks a rock and gives it to the player, with the reveal, effects and quest progress.
-- Rolls `count` rocks from roller number `index` and shows them all in one reveal.
local function giveRolls(player, index, count)
	local roller = Config.Rollers[index]
	local delay = Celebrate.RevealDelay + (Config.RevealExtraTime[index] or 0)
	local keys = {}
	-- Lucky pass: Rare and rarer rocks are more likely
	local weights = roller.Weights
	if player:GetAttribute("Lucky") then
		weights = {}
		for _, rarity in RockData.Rarities do
			local weight = roller.Weights[rarity.Name] or 0
			local lucky = rarity.Order >= RockData.RarityByName.Rare.Order
			weights[rarity.Name] = lucky and weight * Config.LuckyMultiplier or weight
		end
	end
	for _ = 1, count do
		local rock = RockData.RollRandom(rng, weights, index)
		local key = Weather.MaybeMutate(rock.Id) -- during weather, rolls can get its mutation
		PlayerData.AddRock(player, key, delay)
		table.insert(keys, key)
		if emitters[index] then
			Celebrate.Burst(emitters[index], key, delay, index)
		end
		Celebrate.AnnounceBigPull(player, key, "rolled", delay)

		Quests.Increment(player, "Roll", 1)
		if RockData.GetRarity(key).Order >= RockData.RarityByName.Rare.Order then
			Quests.Increment(player, "RollRare", 1)
		end
	end
	Remotes.RollResult:FireClient(player, keys, index)
end

-- A free roll from a reward (quests, gifts). Works even if a reveal is playing; it waits its turn.
function RollMachine.FreeRoll(player, rollerIndex)
	if not Config.Rollers[rollerIndex] then
		return
	end
	PlayerData.TryStartReveal(player, Config.RevealExtraTime[rollerIndex]) -- restart the lock so they can't roll during this reveal
	giveRolls(player, rollerIndex, 1)
end

-- Several free rolls at once, in one reveal (Starter Bundle)
function RollMachine.FreeRolls(player, rollerIndex, count)
	if not Config.Rollers[rollerIndex] or not player.Parent then
		return
	end
	PlayerData.TryStartReveal(player, Config.RevealExtraTime[rollerIndex])
	giveRolls(player, rollerIndex, count)
end

-- Returns "rolled", "busy" (a reveal is still playing) or "poor" (not enough coins)
local function roll(player, index, count, quiet)
	local roller = Config.Rollers[index]
	if not PlayerData.TryStartReveal(player, Config.RevealExtraTime[index]) then
		return "busy" -- still watching the last roll
	end

	local cost = roller.Cost * count
	if not PlayerData.SpendCoins(player, cost) then
		PlayerData.CancelReveal(player)
		if not quiet then
			Remotes.Announce:FireClient(player, "Not enough coins! " .. (count > 1 and (count .. " rolls") or "The " .. roller.Name) .. " costs " .. formatNumber(cost) .. ".", 2)
		end
		return "poor"
	end

	giveRolls(player, index, count)
	return "rolled"
end

-- Auto Roll (game pass): keeps rolling at one roller until you walk away, run out of coins,
-- press T again, or a race starts
local autoRolling = {} -- [player] = roller index
local function startAutoRoll(player, index, base)
	if autoRolling[player] == index then
		autoRolling[player] = nil
		Remotes.Toast:FireClient(player, "Auto Roll stopped.", Color3.fromRGB(200, 200, 210))
		return
	end
	autoRolling[player] = index
	local roller = Config.Rollers[index]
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
			local data = PlayerData.Get(player)
			local count = data and data.Coins >= roller.Cost * 3 and 3 or 1 -- rolls 3 at a time when you can afford it
			if roll(player, index, count, true) == "poor" then
				autoRolling[player] = nil
				Remotes.Announce:FireClient(player, "Auto Roll stopped: not enough coins for the " .. roller.Name .. ".", 2.5)
				break
			end
			task.wait(0.5)
		end
	end)
end
Players.PlayerRemoving:Connect(function(player)
	autoRolling[player] = nil
end)

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local function buildRoller(roller, origin, index)
	local model = Instance.new("Model")
	model.Name = roller.Name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local base = part(model, {
		Name = "Base",
		Size = Vector3.new(8, 5, 8),
		CFrame = origin * CFrame.new(0, 2.5, 0),
		Color = Color3.fromRGB(250, 248, 255),
		Material = Enum.Material.SmoothPlastic,
	})
	part(model, {
		Name = "Trim",
		Size = Vector3.new(8.6, 0.6, 8.6),
		CFrame = origin * CFrame.new(0, 5.3, 0),
		Color = roller.Color,
		Material = Enum.Material.Neon,
	})
	local dome = part(model, {
		Name = "Dome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 7,
		CFrame = origin * CFrame.new(0, 8.8, 0),
		Color = roller.Color:Lerp(Color3.new(1, 1, 1), 0.6),
		Material = Enum.Material.Glass,
		Transparency = 0.6,
		CanCollide = false,
	})

	-- Show off the kinds of rocks this roller can give, rarest first
	local display = {}
	for i = #RockData.Rarities, 1, -1 do
		local rarity = RockData.Rarities[i]
		if (roller.Weights[rarity.Name] or 0) > 0 then
			for _, rock in RockData.Rocks do
				if rock.Rarity == rarity.Name and rock.Roller == index and #display < 5 then
					table.insert(display, rock.Id)
				end
			end
		end
	end
	for i, rockId in display do
		local angle = (i / #display) * math.pi * 2
		local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local spot = (origin * CFrame.new(outward * 1.6 + Vector3.new(0, 6.6, 0))).Position
		local rock = RockModel.Create(rockId, 1.5)
		rock.Anchored = true
		rock.CanCollide = false
		rock.CFrame = CFrame.lookAt(spot, spot + outward) -- face looking out of the dome
		-- players' screens make these circle around inside the dome (client/PetAnimator.luau)
		rock:SetAttribute("OrbitCenter", (origin * CFrame.new(0, 6.6, 0)).Position)
		rock:SetAttribute("OrbitAngle", angle)
		CollectionService:AddTag(rock, "DisplayRock")
		rock.Parent = model
	end

	-- Name and price
	local sign = RockModel.AddLabel(base, roller.Name:upper() .. "\n" .. formatNumber(roller.Cost) .. " coins", roller.Color:Lerp(Color3.new(1, 1, 1), 0.3), 12.5)
	sign.Size = UDim2.fromOffset(240, 64)
	sign.AlwaysOnTop = true -- never hidden behind the dome, trees or other machines
	sign.LightInfluence = 0
	sign.MaxDistance = 200
	CollectionService:AddTag(sign, "RollerName") -- hidden on your screen while you're out at the plots (client/PlotClient.luau)

	-- The name is also printed on the front of the machine (the side facing the fountain)
	local plate = Instance.new("SurfaceGui")
	plate.Name = "NamePlate"
	plate.Face = Enum.NormalId.Back -- +Z, the front
	plate.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	plate.PixelsPerStud = 40
	plate.LightInfluence = 0
	local plateText = Instance.new("TextLabel")
	plateText.BackgroundTransparency = 1
	plateText.AnchorPoint = Vector2.new(0.5, 0.5)
	plateText.Size = UDim2.fromScale(0.9, 0.42)
	plateText.Position = UDim2.fromScale(0.5, 0.36) -- a bit above the middle (the bottom sits behind the plaza tiles)
	plateText.Font = Enum.Font.FredokaOne
	plateText.TextScaled = true
	plateText.Text = roller.Name:upper()
	plateText.TextColor3 = roller.Color
	plateText.TextStrokeTransparency = 0
	plateText.Parent = plate
	plate.Parent = base

	-- Odds, on a raised sign on a post beside the machine, facing spawn.
	-- Each line is its own label so none of them get squeezed or cut off.
	local odds = {}
	for _, rarity in RockData.Rarities do
		local weight = roller.Weights[rarity.Name] or 0
		if weight > 0 then
			table.insert(odds, { rarity = rarity, weight = weight })
		end
	end

	part(model, {
		Name = "OddsPost",
		Size = Vector3.new(0.6, 9, 0.6),
		CFrame = origin * CFrame.new(7.5, 1.5, -0.3),
		Color = Color3.fromRGB(70, 60, 95),
		Material = Enum.Material.SmoothPlastic,
	})
	local oddsSign = part(model, {
		Name = "OddsSign",
		Size = Vector3.new(5.5, 6, 0.3),
		CFrame = origin * CFrame.new(7.5, 6.5, 0),
		Color = Color3.fromRGB(35, 30, 55),
		Material = Enum.Material.SmoothPlastic,
	})

	local screen = Instance.new("SurfaceGui")
	screen.Face = Enum.NormalId.Back -- +Z side, toward spawn
	screen.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	screen.PixelsPerStud = 50
	screen.LightInfluence = 0 -- always bright, even in shadow
	screen.Parent = oddsSign

	local board = Instance.new("Frame")
	board.AnchorPoint = Vector2.new(0.5, 0.5)
	board.Position = UDim2.fromScale(0.5, 0.5)
	board.Size = UDim2.fromScale(0.94, 0.92)
	board.BackgroundColor3 = Color3.fromRGB(35, 30, 55)
	board.BackgroundTransparency = 0.1
	board.Parent = screen
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = board
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 14)
	padding.PaddingRight = UDim.new(0, 14)
	padding.Parent = board
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = board

	local rows = #odds + 1 -- +1 for the "ODDS" title
	local function row(order, leftText, rightText, color)
		local holder = Instance.new("Frame")
		holder.LayoutOrder = order
		holder.Size = UDim2.new(1, 0, 1 / rows, 0)
		holder.BackgroundTransparency = 1
		holder.Parent = board
		for i, value in { leftText, rightText } do
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(i == 1 and 0.62 or 0.38, 0.9)
			label.Position = UDim2.fromScale(i == 1 and 0 or 0.62, 0.05)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.FredokaOne
			label.Text = value
			label.TextColor3 = color
			label.TextScaled = true
			label.TextXAlignment = i == 1 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
			label.TextStrokeTransparency = 0.3
			label.Parent = holder
			local maxSize = Instance.new("UITextSizeConstraint")
			maxSize.MaxTextSize = 34 -- keeps every line the same size
			maxSize.Parent = label
		end
	end
	row(0, "ODDS", "", Color3.fromRGB(255, 255, 255))
	for i, entry in odds do
		row(i, entry.rarity.Name, formatPercent(entry.weight), entry.rarity.Color)
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Roll (" .. formatNumber(roller.Cost) .. " coins)"
	prompt.ObjectText = roller.Name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = base
	CollectionService:AddTag(prompt, "RollPrompt") -- players' screens hide it during a reveal
	emitters[index] = Celebrate.MakeEmitter(dome)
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
	prompt3.UIOffset = Vector2.new(0, 80) -- sits just below the normal Roll prompt
	prompt3.Parent = base
	CollectionService:AddTag(prompt3, "RollPrompt")
	prompt3.Triggered:Connect(function(player)
		roll(player, index, 3)
	end)

	-- Auto Roll (T, or Y on a controller): turns it on/off if you own the pass, otherwise offers to buy it
	local autoPrompt = Instance.new("ProximityPrompt")
	autoPrompt.ActionText = "Auto Roll"
	autoPrompt.ObjectText = roller.Name
	autoPrompt.HoldDuration = 0
	autoPrompt.MaxActivationDistance = 10
	autoPrompt.RequiresLineOfSight = false
	autoPrompt.KeyboardKeyCode = Enum.KeyCode.T
	autoPrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	autoPrompt.UIOffset = Vector2.new(0, 160) -- below the Roll x3 prompt
	autoPrompt.Parent = base
	autoPrompt.Triggered:Connect(function(player)
		if player:GetAttribute("AutoRoll") then
			startAutoRoll(player, index, base)
		else
			Shop.Prompt(player, "AutoRoll")
		end
	end)

	model.PrimaryPart = base
	model.Parent = workspace
end

function RollMachine.Build()
	-- in a circle around the fountain in the middle (see server/Hub.luau)
	for i, roller in Config.Rollers do
		buildRoller(roller, Hub.RollerCFrame(i), i)
	end
end

return RollMachine
