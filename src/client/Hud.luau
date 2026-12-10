-- Everything on the player's screen: coins, rolls, rock collection, race timer, announcements.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RockData = require(Shared:WaitForChild("RockData"))
local Config = require(Shared:WaitForChild("Config"))

local Hud = {}

local player = Players.LocalPlayer
local FONT = Enum.Font.FredokaOne
local DARK = Color3.fromRGB(30, 30, 45)
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 210, 70)

-- Small helper: new("Frame", { props }, { children })
local function new(className, props, children)
	local inst = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			inst[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = props.Parent
	return inst
end

local function rounded(radius)
	return new("UICorner", { CornerRadius = radius or UDim.new(0, 12) })
end

local function outline(thickness)
	return new("UIStroke", { Thickness = thickness or 3, Color = DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function text(props)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = true
	return new("TextLabel", props, { new("UIStroke", { Thickness = 2, Color = DARK }) })
end

local function formatNumber(n)
	local s = tostring(math.floor(n))
	local withCommas = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return withCommas
end

-- A little rock face made of UI circles. Returns the body frame.
local function rockFace(size, parent)
	local circle = UDim.new(0.5, 0)
	local body = new("Frame", {
		Name = "Face",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Color3.fromRGB(140, 140, 145),
		Parent = parent,
	}, { rounded(circle), outline(2) })
	for _, x in { 0.32, 0.68 } do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.42),
			Size = UDim2.fromScale(0.17, 0.17),
			BackgroundColor3 = Color3.fromRGB(20, 20, 25),
			Parent = body,
		}, { rounded(circle) })
	end
	for _, x in { 0.2, 0.8 } do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.62),
			Size = UDim2.fromScale(0.15, 0.1),
			BackgroundColor3 = Color3.fromRGB(255, 140, 170),
			BackgroundTransparency = 0.2,
			Parent = body,
		}, { rounded(circle) })
	end
	return body
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 80)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(100, 230, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 170, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 110, 255)),
})

-- Colors a rock face for a rock key, including Golden/Rainbow mutations.
local function paintFace(face, key)
	local rock, mutation = RockData.Parse(key)
	local old = face:FindFirstChild("Rainbow")
	if old then
		old:Destroy()
	end
	if not rock then
		return
	end
	if mutation and mutation.Name == "Rainbow" then
		face.BackgroundColor3 = WHITE
		new("UIGradient", { Name = "Rainbow", Color = RAINBOW, Rotation = 45, Parent = face })
	elseif mutation then
		face.BackgroundColor3 = rock.Color:Lerp(mutation.Color, 0.75)
	else
		face.BackgroundColor3 = rock.Color
	end
end

function Hud.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	local gui = new("ScreenGui", {
		Name = "RollARockHud",
		ResetOnSpawn = false,
		Parent = player:WaitForChild("PlayerGui"),
	})

	---------------------------------------------------------------- Coins
	local coinPanel = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.42, 0),
		Size = UDim2.fromOffset(210, 78),
		BackgroundColor3 = Color3.fromRGB(255, 190, 50),
		Parent = gui,
	}, { rounded(), outline() })
	local coinLabel = text({ Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 40), Text = "0 coins", Parent = coinPanel })
	local incomeLabel = text({
		Position = UDim2.fromOffset(10, 46),
		Size = UDim2.new(1, -20, 0, 24),
		Text = "+0 / sec",
		TextColor3 = Color3.fromRGB(255, 250, 220),
		Parent = coinPanel,
	})

	local function refreshCoins()
		local stats = player:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		coinLabel.Text = formatNumber(coins and coins.Value or 0) .. " coins"
		incomeLabel.Text = "+" .. formatNumber(player:GetAttribute("Income") or 0) .. " / sec"
	end
	task.spawn(function()
		local coins = player:WaitForChild("leaderstats"):WaitForChild("Coins")
		coins.Changed:Connect(refreshCoins)
		refreshCoins()
	end)
	player:GetAttributeChangedSignal("Income"):Connect(refreshCoins)

	---------------------------------------------------------------- Rock collection
	local rocksButton = new("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.42, 72),
		Size = UDim2.fromOffset(210, 48),
		BackgroundColor3 = Color3.fromRGB(120, 110, 200),
		Font = FONT,
		Text = "My Rocks",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = gui,
	}, { rounded(), outline(), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })

	local collection = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(440, 420),
		BackgroundColor3 = Color3.fromRGB(60, 55, 90),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4), new("UISizeConstraint", { MaxSize = Vector2.new(440, 420) }) })
	text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "My Rocks", TextXAlignment = Enum.TextXAlignment.Left, Parent = collection })
	text({
		Position = UDim2.fromOffset(16, 42),
		Size = UDim2.new(1, -80, 0, 18),
		Text = "Your best " .. Config.EarningSlots .. " rocks earn coins",
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = collection,
	})
	local closeButton = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = Color3.fromRGB(230, 80, 80),
		Font = FONT,
		Text = "X",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = collection,
	}, { rounded(), outline(2) })
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 68),
		Size = UDim2.new(1, -24, 1, -80),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = collection,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local hint = text({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.new(0.8, 0, 0, 34),
		Text = "",
		TextColor3 = GOLD,
		Parent = gui,
	})

	-- Opening/closing the collection. With a controller, the D-pad / stick moves between rocks.
	local usingGamepad = false
	local function selectFirstRow()
		if not (usingGamepad and collection.Visible) then
			return
		end
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") and child.Selectable then
				GuiService.SelectedObject = child
				return
			end
		end
		GuiService.SelectedObject = closeButton
	end
	local function setCollectionOpen(open, fromGamepad)
		collection.Visible = open
		usingGamepad = open and fromGamepad or false
		if open then
			selectFirstRow()
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(collection) then
			GuiService.SelectedObject = nil
		end
	end

	rocksButton.Activated:Connect(function()
		setCollectionOpen(not collection.Visible, false)
	end)
	closeButton.Activated:Connect(function()
		setCollectionOpen(false)
	end)

	-- Y opens/closes My Rocks, B closes it (Q does the same on keyboard)
	ContextActionService:BindAction("ToggleMyRocks", function(_, state, input)
		if state ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		if input.KeyCode == Enum.KeyCode.ButtonB then
			if collection.Visible then
				setCollectionOpen(false)
				return Enum.ContextActionResult.Sink
			end
			return Enum.ContextActionResult.Pass
		end
		setCollectionOpen(not collection.Visible, input.KeyCode == Enum.KeyCode.ButtonY)
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonB, Enum.KeyCode.Q)

	-- Show the right button hint for keyboard or controller
	local function refreshButtonHints()
		local gamepad = UserInputService.GamepadEnabled
		rocksButton.Text = gamepad and "My Rocks (Y)" or "My Rocks (Q)"
		hint.Text = gamepad and "Walk to a Rock Roller and press X to roll your first rock!"
			or "Walk to a Rock Roller and press E to roll your first rock!"
	end
	UserInputService.GamepadConnected:Connect(refreshButtonHints)
	UserInputService.GamepadDisconnected:Connect(refreshButtonHints)

	refreshButtonHints()

	local inventory = {}
	local function renderInventory()
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		local _, earning = RockData.GetEarning(inventory, Config.EarningSlots)
		local owned = {}
		for key, count in inventory do
			local rock, mutation = RockData.Parse(key)
			if rock and count > 0 then
				table.insert(owned, {
					key = key,
					rock = rock,
					mutation = mutation,
					rarity = RockData.GetRarity(key),
					income = RockData.GetIncome(key),
					count = count,
					earning = earning[key] or 0,
				})
			end
		end
		table.sort(owned, function(a, b)
			if a.income ~= b.income then
				return a.income > b.income
			end
			return a.key < b.key
		end)

		hint.Visible = #owned == 0
		if #owned == 0 then
			text({ Size = UDim2.new(1, 0, 0, 30), Text = "No rocks yet. Go roll one!", Parent = new("Frame", { Size = UDim2.new(1, -10, 0, 30), BackgroundTransparency = 1, Parent = list }) })
			return
		end

		for i, entry in owned do
			local row = new("Frame", {
				LayoutOrder = i,
				Size = UDim2.new(1, -10, 0, 60),
				BackgroundColor3 = Color3.fromRGB(85, 80, 120),
				Selectable = true,
				Parent = list,
			}, { rounded(), new("UIStroke", { Thickness = 2, Color = entry.rarity.Color }) })
			local face = rockFace(44, row)
			face.Position = UDim2.fromOffset(8, 8)
			paintFace(face, entry.key)

			local subtitle = entry.rarity.Name
			if entry.mutation then
				subtitle ..= " · " .. entry.mutation.Name .. " x" .. entry.mutation.Multiplier
			end
			text({
				Position = UDim2.fromOffset(62, 6),
				Size = UDim2.new(1, -160, 0, 26),
				Text = RockData.GetDisplayName(entry.key),
				TextColor3 = entry.mutation and entry.mutation.Color or WHITE,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			text({ Position = UDim2.fromOffset(62, 32), Size = UDim2.new(1, -160, 0, 20), Text = subtitle, TextColor3 = entry.rarity.Color, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
			text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(90, 26), Text = "x" .. entry.count, TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
			text({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -10, 0, 32),
				Size = UDim2.fromOffset(90, 20),
				Text = entry.earning > 0 and ("+" .. formatNumber(entry.income * entry.earning) .. "/s") or "not earning",
				TextColor3 = entry.earning > 0 and GOLD or Color3.fromRGB(170, 165, 190),
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = row,
			})
		end
		selectFirstRow()
	end

	local renderMutation = nil -- filled in further down
	local function onInventory(rocks)
		inventory = rocks
		renderInventory()
		if renderMutation then
			renderMutation()
		end
	end
	remotes:WaitForChild("InventoryUpdate").OnClientEvent:Connect(onInventory)
	task.spawn(function()
		onInventory(remotes:WaitForChild("GetInventory"):InvokeServer())
	end)

	---------------------------------------------------------------- Result popup (rolls and mutations)
	local popup = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(300, 250),
		BackgroundColor3 = Color3.fromRGB(60, 55, 90),
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4) })
	local popupScale = new("UIScale", { Parent = popup })
	local popupStroke = popup:FindFirstChildOfClass("UIStroke")
	local popupTitle = text({ Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 32), Text = "", Parent = popup })
	local popupFace = rockFace(100, popup)
	popupFace.AnchorPoint = Vector2.new(0.5, 0)
	popupFace.Position = UDim2.new(0.5, 0, 0, 50)
	local popupName = text({ Position = UDim2.fromOffset(10, 158), Size = UDim2.new(1, -20, 0, 32), Text = "", Parent = popup })
	local popupRarity = text({ Position = UDim2.fromOffset(10, 190), Size = UDim2.new(1, -20, 0, 24), Text = "", Parent = popup })
	local popupIncome = text({ Position = UDim2.fromOffset(10, 216), Size = UDim2.new(1, -20, 0, 22), Text = "", TextColor3 = GOLD, Parent = popup })

	local function showRock(key, revealed)
		local _, mutation = RockData.Parse(key)
		local rarity = RockData.GetRarity(key)
		paintFace(popupFace, key)
		popupName.Text = RockData.GetDisplayName(key)
		popupName.TextColor3 = mutation and mutation.Color or WHITE
		popupRarity.Text = revealed and rarity.Name or "?"
		popupRarity.TextColor3 = rarity.Color
		popupIncome.Text = revealed and ("+" .. formatNumber(RockData.GetIncome(key)) .. " coins / sec") or ""
		popupStroke.Color = revealed and (mutation and mutation.Color or rarity.Color) or DARK
	end

	-- Flicks through `pool` (a list of rock keys) for suspense, then shows `key`.
	local revealToken = 0
	local function reveal(spinTitle, pool, finalTitle, key)
		revealToken += 1
		local token = revealToken

		popup.Visible = true
		popupTitle.Text = spinTitle
		for i = 1, 12 do
			if token ~= revealToken then
				return
			end
			showRock(pool[math.random(#pool)], false)
			task.wait(0.05 + i * 0.012)
		end
		if token ~= revealToken then
			return
		end

		popupTitle.Text = finalTitle
		showRock(key, true)
		popupScale.Scale = 0.6
		TweenService:Create(popupScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

		task.wait(2.5)
		if token == revealToken then
			popup.Visible = false
		end
	end

	local allRockIds = {}
	for _, rock in RockData.Rocks do
		table.insert(allRockIds, rock.Id)
	end
	remotes:WaitForChild("RollResult").OnClientEvent:Connect(function(key)
		if RockData.Parse(key) then
			reveal("Rolling...", allRockIds, "You got...", key)
		end
	end)

	---------------------------------------------------------------- Mutation Station screen
	local mutatePanel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(460, 440),
		BackgroundColor3 = Color3.fromRGB(45, 80, 70),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4), new("UISizeConstraint", { MaxSize = Vector2.new(460, 440) }) })
	text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "Mutation Station", TextColor3 = Color3.fromRGB(150, 255, 170), TextXAlignment = Enum.TextXAlignment.Left, Parent = mutatePanel })

	local chanceParts = {}
	local noMutation = 100
	for _, mutation in RockData.Mutations do
		noMutation -= mutation.Chance
		table.insert(chanceParts, string.format('<font color="#%s">%s %d%% (x%d coins)</font>', mutation.Color:ToHex(), mutation.Name, mutation.Chance, mutation.Multiplier))
	end
	table.insert(chanceParts, string.format("Nothing %d%%", noMutation))
	local chances = text({
		Position = UDim2.fromOffset(16, 44),
		Size = UDim2.new(1, -32, 0, 40),
		Text = "Put in " .. Config.MutationCost .. " of the same rock, get 1 back:\n" .. table.concat(chanceParts, "  ·  "),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = mutatePanel,
	})
	chances.RichText = true

	local mutateClose = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = Color3.fromRGB(230, 80, 80),
		Font = FONT,
		Text = "X",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = mutatePanel,
	}, { rounded(), outline(2) })
	local mutateList = new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 92),
		Size = UDim2.new(1, -24, 1, -104),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = mutatePanel,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local mutating = false
	local mutateWithGamepad = false

	local function selectFirstMutateButton()
		if not (mutateWithGamepad and mutatePanel.Visible) then
			return
		end
		for _, row in mutateList:GetChildren() do
			local button = row:FindFirstChild("MutateButton")
			if button and button.Active then
				GuiService.SelectedObject = button
				return
			end
		end
		GuiService.SelectedObject = mutateClose
	end

	local function mutate(rockId)
		if mutating then
			return
		end
		mutating = true
		local key, mutationName = remotes:WaitForChild("Mutate"):InvokeServer(rockId)
		mutating = false
		if not key then
			return
		end
		local pool = { rockId }
		for _, mutation in RockData.Mutations do
			table.insert(pool, RockData.MakeKey(rockId, mutation.Name))
		end
		task.spawn(reveal, "Mutating...", pool, mutationName and (mutationName:upper() .. " MUTATION!") or "No mutation...", key)
	end

	renderMutation = function()
		for _, child in mutateList:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		local plain = {}
		for key, count in inventory do
			local rock, mutation = RockData.Parse(key)
			if rock and not mutation and count > 0 then
				table.insert(plain, { rock = rock, count = count, rarity = RockData.GetRarity(key) })
			end
		end
		table.sort(plain, function(a, b)
			local aReady, bReady = a.count >= Config.MutationCost, b.count >= Config.MutationCost
			if aReady ~= bReady then
				return aReady
			end
			if a.rarity.Order ~= b.rarity.Order then
				return a.rarity.Order > b.rarity.Order
			end
			return a.rock.Name < b.rock.Name
		end)

		if #plain == 0 then
			text({ Size = UDim2.new(1, 0, 0, 30), Text = "Roll some rocks first!", Parent = new("Frame", { Size = UDim2.new(1, -10, 0, 30), BackgroundTransparency = 1, Parent = mutateList }) })
		end

		for i, entry in plain do
			local ready = entry.count >= Config.MutationCost
			local row = new("Frame", {
				LayoutOrder = i,
				Size = UDim2.new(1, -10, 0, 60),
				BackgroundColor3 = Color3.fromRGB(65, 105, 92),
				Parent = mutateList,
			}, { rounded(), new("UIStroke", { Thickness = 2, Color = entry.rarity.Color }) })
			local face = rockFace(44, row)
			face.Position = UDim2.fromOffset(8, 8)
			paintFace(face, entry.rock.Id)
			text({ Position = UDim2.fromOffset(62, 6), Size = UDim2.new(1, -200, 0, 26), Text = entry.rock.Name, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
			text({
				Position = UDim2.fromOffset(62, 32),
				Size = UDim2.new(1, -200, 0, 20),
				Text = "You have " .. entry.count .. " / " .. Config.MutationCost,
				TextColor3 = ready and Color3.fromRGB(150, 255, 170) or Color3.fromRGB(200, 200, 210),
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			local button = new("TextButton", {
				Name = "MutateButton",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.fromOffset(120, 40),
				BackgroundColor3 = ready and Color3.fromRGB(90, 220, 120) or Color3.fromRGB(110, 110, 120),
				AutoButtonColor = ready,
				Active = ready,
				Selectable = ready,
				Font = FONT,
				Text = ready and "Mutate!" or "Need " .. Config.MutationCost,
				TextColor3 = WHITE,
				TextScaled = true,
				Parent = row,
			}, { rounded(), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
			if ready then
				button.Activated:Connect(function()
					mutate(entry.rock.Id)
				end)
			end
		end
		selectFirstMutateButton()
	end
	renderMutation()

	local function setMutateOpen(open, fromGamepad)
		mutatePanel.Visible = open
		mutateWithGamepad = open and fromGamepad or false
		if open then
			collection.Visible = false
			renderMutation()
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(mutatePanel) then
			GuiService.SelectedObject = nil
		end
	end
	mutateClose.Activated:Connect(function()
		setMutateOpen(false)
	end)
	remotes:WaitForChild("OpenMutation").OnClientEvent:Connect(function()
		setMutateOpen(true, UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1)
	end)
	ContextActionService:BindAction("CloseMutation", function(_, state)
		if state == Enum.UserInputState.Begin and mutatePanel.Visible then
			setMutateOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)

	---------------------------------------------------------------- Race timer
	local timerLabel = text({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(360, 34),
		Text = "",
		Parent = gui,
	})
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.2 then
			return
		end
		elapsed = 0
		if workspace:GetAttribute("RaceActive") then
			timerLabel.Text = "RACE IN PROGRESS!"
			timerLabel.TextColor3 = GOLD
			return
		end
		local nextRace = workspace:GetAttribute("NextRaceTime")
		if not nextRace then
			timerLabel.Text = ""
			return
		end
		local seconds = math.max(0, math.floor(nextRace - workspace:GetServerTimeNow()))
		timerLabel.Text = string.format("Next Rock Race in %d:%02d", seconds // 60, seconds % 60)
		timerLabel.TextColor3 = seconds <= 10 and GOLD or WHITE
	end)

	---------------------------------------------------------------- Big announcements
	local banner = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.new(0.8, 0, 0, 130),
		Text = "",
		TextColor3 = GOLD,
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	})
	banner:FindFirstChildOfClass("UIStroke").Thickness = 3
	local bannerScale = new("UIScale", { Parent = banner })
	local bannerToken = 0
	remotes:WaitForChild("Announce").OnClientEvent:Connect(function(message, duration)
		bannerToken += 1
		local token = bannerToken
		banner.Text = message
		banner.Visible = true
		bannerScale.Scale = 0.7
		TweenService:Create(bannerScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.wait(duration or 3)
		if token == bannerToken then
			banner.Visible = false
		end
	end)
end

return Hud
