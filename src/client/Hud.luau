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
local UIKit = require(script.Parent.UIKit)
local Reveal = require(script.Parent.Reveal)
local IndexUI = require(script.Parent.IndexUI)
local GiftsUI = require(script.Parent.GiftsUI)
local ShopUI = require(script.Parent.ShopUI)
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local formatNumber, rockFace, paintFace = UIKit.formatNumber, UIKit.rockFace, UIKit.paintFace

function Hud.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	local gui = new("ScreenGui", {
		Name = "RollARockHud",
		ResetOnSpawn = false,
		Parent = player:WaitForChild("PlayerGui"),
	})

	---------------------------------------------------------------- Coins (bottom left; top left on phones, out of the way of the thumbstick)
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local coinPanel = new("Frame", {
		AnchorPoint = touch and Vector2.new(0, 0) or Vector2.new(0, 1),
		Position = touch and UDim2.new(0, 12, 0, 6) or UDim2.new(0, 14, 1, -12),
		Size = UDim2.fromOffset(300, 108),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	UIKit.coinIcon({ Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(36, 36), Rotation = -8, Parent = coinPanel })
	local coinLabel = text({ Position = UDim2.fromOffset(52, 0), Size = UDim2.new(1, -52, 0, 46), Text = "0", TextColor3 = Color3.fromRGB(255, 225, 90), TextXAlignment = Enum.TextXAlignment.Left, Parent = coinPanel })
	UIKit.strokeText(coinLabel, 3.5)
	text({ Position = UDim2.fromOffset(6, 50), Size = UDim2.fromOffset(32, 30), Text = "⛏️", Parent = coinPanel })
	local incomeLabel = text({
		Position = UDim2.fromOffset(44, 50),
		Size = UDim2.new(1, -44, 0, 30),
		Text = "+0 / sec",
		TextColor3 = Color3.fromRGB(140, 255, 150),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = coinPanel,
	})
	UIKit.strokeText(incomeLabel, 3)
	local boostLabel = text({ Position = UDim2.fromOffset(6, 84), Size = UDim2.new(1, -6, 0, 22), Text = "", TextXAlignment = Enum.TextXAlignment.Left, Parent = coinPanel })
	local function refreshBoost()
		local friends = player:GetAttribute("FriendCount") or 0
		local boost = math.min(friends * Config.FriendBoost.PerFriend, Config.FriendBoost.Max)
		boostLabel.Text = "🤝 Friend Boost +" .. boost .. "%" .. (player:GetAttribute("DoubleCoins") and "   ·   x2 Coins" or "")
	end
	refreshBoost()
	player:GetAttributeChangedSignal("FriendCount"):Connect(refreshBoost)
	player:GetAttributeChangedSignal("DoubleCoins"):Connect(refreshBoost)

	local function refreshCoins()
		local stats = player:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		coinLabel.Text = formatNumber(coins and coins.Value or 0)
		incomeLabel.Text = "+" .. formatNumber(player:GetAttribute("Income") or 0) .. " / sec"
	end
	task.spawn(function()
		local coins = player:WaitForChild("leaderstats"):WaitForChild("Coins")
		coins.Changed:Connect(refreshCoins)
		refreshCoins()
	end)
	player:GetAttributeChangedSignal("Income"):Connect(refreshCoins)

	---------------------------------------------------------------- Menu buttons (the column on the left)
	local shopButton = UIKit.dockButton("Shop", "🛒", Color3.fromRGB(240, 70, 110), 1)
	UIKit.ribbon(shopButton, "DEALS", Color3.fromRGB(110, 220, 70))
	local giftsButton = UIKit.dockButton("Gifts", "🎁", Color3.fromRGB(200, 100, 230), 2)
	GiftsUI.Start(giftsButton)
	local indexButton = UIKit.dockButton("Index", "📖", Color3.fromRGB(60, 150, 255), 3)
	local rocksButton = UIKit.dockButton("My Rocks", "ROCK", Color3.fromRGB(140, 120, 220), 4)
	ShopUI.Start(shopButton)

	IndexUI.Start(indexButton)

	local collection = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(440, 420),
		BackgroundColor3 = Color3.fromRGB(60, 55, 90),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4), new("UISizeConstraint", { MaxSize = Vector2.new(440, 420) }) })
	local collectionTitle = text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "My Rocks", TextXAlignment = Enum.TextXAlignment.Left, Parent = collection })
	text({
		Position = UDim2.fromOffset(16, 42),
		Size = UDim2.new(1, -80, 0, 18),
		Text = "Rocks only earn coins while mining on your plot",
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
	UIKit.skinPanel(collection, { title = collectionTitle, close = closeButton, color = Color3.fromRGB(140, 110, 230), icon = "⛏️" })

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
			UIKit.MenuOpened("MyRocks")
			selectFirstRow()
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(collection) then
			GuiService.SelectedObject = nil
		end
	end

	UIKit.RegisterMenu("MyRocks", function()
		if collection.Visible then
			setCollectionOpen(false)
		end
	end)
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
		rocksButton:SetAttribute("Label", gamepad and "Rocks (Y)" or "Rocks (Q)")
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
				Text = formatNumber(entry.income) .. "/s mining",
				TextColor3 = GOLD,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = row,
			})
		end
		selectFirstRow()
	end

	local renderMutation = nil -- filled in further down
	local function onInventory(rocks, discovered)
		inventory = rocks or {}
		IndexUI.SetDiscovered(discovered)
		renderInventory()
		if renderMutation then
			renderMutation()
		end
	end
	remotes:WaitForChild("InventoryUpdate").OnClientEvent:Connect(onInventory)
	task.spawn(function()
		onInventory(remotes:WaitForChild("GetInventory"):InvokeServer())
	end)

	---------------------------------------------------------------- Roll reveal
	local allRockIds = {}
	for _, rock in RockData.Rocks do
		table.insert(allRockIds, rock.Id)
	end
	remotes:WaitForChild("RollResult").OnClientEvent:Connect(function(keys, rollerIndex)
		if type(keys) ~= "table" then
			keys = { keys }
		end
		local first = keys[1] and RockData.Parse(keys[1])
		if not first then
			return
		end
		local title = #keys > 1 and ("You got " .. #keys .. " rocks!") or "You got..."
		for _, key in keys do
			local _, mutation = RockData.Parse(key)
			if mutation and mutation.Weather then
				title = mutation.Name:upper() .. " MUTATION!"
			end
		end
		-- the shuffle only shows rocks from the roller you used
		local pool = {}
		for _, rock in RockData.Rocks do
			if rock.Roller == (rollerIndex or first.Roller) then
				table.insert(pool, rock.Id)
			end
		end
		Reveal.Play(#keys > 1 and "Rolling x" .. #keys .. "..." or "Rolling...", #pool > 0 and pool or allRockIds, title, keys, rollerIndex or first.Roller)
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
	local mutateTitle = text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "Mutation Station", TextXAlignment = Enum.TextXAlignment.Left, Parent = mutatePanel })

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
	UIKit.skinPanel(mutatePanel, { title = mutateTitle, close = mutateClose, color = Color3.fromRGB(60, 200, 120), icon = "🧪" })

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
		if mutating or Reveal.IsPlaying() then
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
		Reveal.Play("Mutating...", pool, mutationName and (mutationName:upper() .. " MUTATION!") or "No mutation...", key)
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
			UIKit.MenuOpened("Mutation")
			renderMutation()
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(mutatePanel) then
			GuiService.SelectedObject = nil
		end
	end
	UIKit.RegisterMenu("Mutation", function()
		if mutatePanel.Visible then
			setMutateOpen(false)
		end
	end)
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

	---------------------------------------------------------------- Timers at the top (race, night, weather): glossy pill banners
	local timerStack = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(460, 120),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { new("UIListLayout", { Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
	local function pill(order, width, height, color, icon)
		local frame = new("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(width, height), Parent = timerStack }, { rounded(UDim.new(0.5, 0)), new("UIStroke", { Thickness = 3, Color = UIKit.DARK }) })
		UIKit.gloss(frame, color)
		text({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -10, 0.5, 0), Size = UDim2.fromOffset(height + 10, height + 10), Text = icon, Rotation = -10, ZIndex = 2, Parent = frame })
		local label = text({ Position = UDim2.fromOffset(height, 3), Size = UDim2.new(1, -height - 14, 1, -6), Text = "", Parent = frame })
		UIKit.strokeText(label, 2.5)
		label:GetPropertyChangedSignal("Text"):Connect(function()
			frame.Visible = label.Text ~= ""
		end)
		frame.Visible = false
		return label
	end
	local timerLabel = pill(1, 420, 40, Color3.fromRGB(215, 60, 70), "🏁")
	local nightLabel = pill(2, 360, 30, Color3.fromRGB(70, 80, 170), "🌙")
	local weatherLabel = pill(3, 400, 30, Color3.fromRGB(60, 140, 200), "🌦️")
	local function updateWeatherLabel()
		local now = workspace:GetServerTimeNow()
		local weather = workspace:GetAttribute("Weather") or ""
		if weather ~= "" then
			local seconds = math.max(0, math.floor((workspace:GetAttribute("WeatherEndTime") or now) - now))
			local mutationName = workspace:GetAttribute("WeatherMutation") or ""
			local mutation = RockData.MutationByName[mutationName]
			weatherLabel.Text = string.format("%s! Rolls can be %s  %d:%02d", weather, mutationName:upper(), seconds // 60, seconds % 60)
			weatherLabel.TextColor3 = mutation and mutation.Color or WHITE
		else
			local nextWeather = workspace:GetAttribute("NextWeatherTime")
			local seconds = nextWeather and math.max(0, math.floor(nextWeather - now)) or 0
			weatherLabel.Text = nextWeather and string.format("Next weather in %d:%02d", seconds // 60, seconds % 60) or ""
			weatherLabel.TextColor3 = WHITE
		end
	end
	local NIGHT_BLUE = Color3.fromRGB(170, 190, 255)
	local function updateNightLabel()
		local now = workspace:GetServerTimeNow()
		if workspace:GetAttribute("Night") then
			local seconds = math.max(0, math.floor((workspace:GetAttribute("NightEndTime") or now) - now))
			nightLabel.Text = string.format("Night! Find shiny pebbles! %d:%02d left", seconds // 60, seconds % 60)
			nightLabel.TextColor3 = NIGHT_BLUE
		else
			local nextNight = workspace:GetAttribute("NextNightTime")
			local seconds = nextNight and math.max(0, math.floor(nextNight - now)) or 0
			nightLabel.Text = nextNight and string.format("Night falls in %d:%02d", seconds // 60, seconds % 60) or ""
			nightLabel.TextColor3 = WHITE
		end
	end

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.2 then
			return
		end
		elapsed = 0
		updateNightLabel()
		updateWeatherLabel()
		if workspace:GetAttribute("RaceActive") then
			local raceEnd = workspace:GetAttribute("RaceEndTime")
			if raceEnd then
				local left = math.max(0, math.ceil(raceEnd - workspace:GetServerTimeNow()))
				timerLabel.Text = "Race ends in " .. left .. "s!"
				timerLabel.TextColor3 = left <= 5 and Color3.fromRGB(255, 90, 90) or GOLD
			else
				timerLabel.Text = "RACE IN PROGRESS!"
				timerLabel.TextColor3 = GOLD
			end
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
	banner:FindFirstChildOfClass("UIStroke").Thickness = 5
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
