-- The Customize menu: decorate your plot and make it look different from everyone else's.
--  * Decor:  buy decorations, then place them anywhere on your plot (build mode), or pick them back up
--  * Themes: change the whole look of your plot
--  * Skins:  minecart, pickaxe and nugget skins
--  * Style:  plot color, banner icon and lantern color (free)
--  * Plot:   level up your plot, see your likes
-- Prices and lists are in shared/Customize.luau; the server side is server/PlotCustom.luau.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Customize = require(Shared:WaitForChild("Customize"))
local DecorModels = require(Shared:WaitForChild("DecorModels"))
local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local CustomizeUI = {}

local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local GREEN, GREY, BLUE, RED = rgb(90, 200, 100), rgb(120, 120, 130), rgb(80, 160, 255), rgb(230, 80, 80)
local FLOOR_TOP = 0.55

local function myPlot()
	local folder = workspace:FindFirstChild("Plots")
	for _, plot in folder and folder:GetChildren() or {} do
		if plot:GetAttribute("OwnerUserId") == player.UserId then
			return plot
		end
	end
	return nil
end

local function button(props, label, color, onClick)
	local b = new("TextButton", {
		Size = props.Size or UDim2.fromOffset(110, 36),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		LayoutOrder = props.LayoutOrder or 0,
		BackgroundColor3 = color,
		Font = FONT,
		Text = label,
		TextColor3 = WHITE,
		TextScaled = true,
		AutoButtonColor = color ~= GREY,
		Parent = props.Parent,
	}, { rounded(UDim.new(0, 10)), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }) })
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

-- A little 3D picture of a decoration
local function decorIcon(id, parent, size)
	local viewport = new("ViewportFrame", { Size = size, BackgroundColor3 = rgb(50, 42, 35), Ambient = rgb(200, 200, 200), LightColor = rgb(255, 245, 230), Parent = parent }, { rounded(UDim.new(0, 8)) })
	local model = DecorModels.Build(id)
	if not model then
		return viewport
	end
	model.Parent = viewport
	local cf, extents = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	local distance = extents.Magnitude * 1.3
	camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(distance * 0.55, distance * 0.45, -distance * 0.75), cf.Position)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	return viewport
end

local function unlockText(unlock)
	if unlock.Wins then
		return "Win " .. unlock.Wins .. " races"
	elseif unlock.Discovered then
		return "Discover " .. unlock.Discovered .. " rocks"
	elseif unlock.Discover then
		return "Find a " .. unlock.Discover .. " rock"
	end
	return "Locked"
end

function CustomizeUI.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = new("ScreenGui", { Name = "Customize", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })

	local openButton = UIKit.dockButton("Customize", "🔨", Color3.fromRGB(150, 110, 255), 6)

	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.9, 0, 0.85, 0),
		BackgroundColor3 = WHITE,
		Visible = false,
		Parent = gui,
	}, {
		rounded(UDim.new(0, 18)),
		outline(4),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(120, 85, 200), rgb(60, 40, 110)) }),
		new("UISizeConstraint", { MaxSize = Vector2.new(720, 470) }),
	})
	local windowTitle = text({ Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -200, 0, 38), Text = "CUSTOMIZE YOUR PLOT", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local coinsLabel = text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -64, 0, 14), Size = UDim2.fromOffset(150, 26), Text = "", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, Parent = panel })
	local close = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(42, 42), Parent = panel }, "X", RED)
	UIKit.skinPanel(panel, { title = windowTitle, close = close, color = Color3.fromRGB(150, 110, 255), icon = "🔨" })
	windowTitle.Size = UDim2.new(1, -290, 0, 44)
	coinsLabel.Position = UDim2.new(1, -60, 0, 16)
	UIKit.strokeText(coinsLabel, 3)

	local tabBar = new("Frame", { Position = UDim2.fromOffset(14, 52), Size = UDim2.new(1, -28, 0, 38), BackgroundTransparency = 1, Parent = panel }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local content = new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 98),
		Size = UDim2.new(1, -24, 1, -110),
		BackgroundColor3 = rgb(40, 28, 70),
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, { rounded(), new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })

	local state = nil
	local currentTab = "Decor"
	local busy = false
	local render -- defined below
	local startPlacing, startPickUp -- build mode, defined below

	local function call(action, ...)
		if busy then
			return false
		end
		busy = true
		local ok, newState = remotes.Customize:InvokeServer(action, ...)
		busy = false
		if newState then
			state = newState
		end
		if panel.Visible then
			render()
		end
		return ok
	end

	local function clear()
		for _, child in content:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
	end

	local function heading(label, order)
		return text({ LayoutOrder = order, Size = UDim2.new(1, -24, 0, 28), Text = label, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = content })
	end

	local function infoLine(label, order, color)
		return text({ LayoutOrder = order, Size = UDim2.new(1, -24, 0, 22), Text = label, TextColor3 = color or WHITE, TextXAlignment = Enum.TextXAlignment.Left, Parent = content })
	end

	---------------------------------------------------------------- Tabs

	-- A row for a theme or skin: swatch, name, description, and Buy / Equip button
	local function itemRow(kind, item, order)
		local row = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, -24, 0, 62), BackgroundColor3 = rgb(80, 60, 130), Parent = content }, { rounded(), outline(2) })
		new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = item.Color, Parent = row }, { rounded(UDim.new(0.5, 0)), outline(2) })
		text({ Position = UDim2.fromOffset(62, 6), Size = UDim2.new(1, -210, 0, 28), Text = item.Name, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local sub = item.Description or (item.Price == 0 and "Free" or (UIKit.formatNumber(item.Price) .. " coins"))
		if item.Description and item.Price > 0 then
			sub = sub .. "  ·  " .. UIKit.formatNumber(item.Price) .. " coins"
		end
		text({ Position = UDim2.fromOffset(62, 34), Size = UDim2.new(1, -210, 0, 20), Text = sub, TextColor3 = rgb(220, 210, 255), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local key = kind .. ":" .. item.Id
		local label, color = "Buy", GOLD
		if state.Equipped[kind] == item.Id then
			label, color = "Equipped", GREY
		elseif state.Owned[key] then
			label, color = "Equip", GREEN
		elseif item.Level and state.Level < item.Level then
			label, color = "Plot Lv " .. item.Level, GREY
		else
			label, color = "Buy", rgb(230, 170, 40)
		end
		button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(120, 38), Parent = row }, label, color, function()
			if label == "Equip" then
				call("Equip", kind, item.Id)
			elseif label == "Buy" then
				call("Buy", kind, item.Id)
			end
		end)
	end

	local function sortedList(byId)
		local list = {}
		for _, item in byId do
			table.insert(list, item)
		end
		table.sort(list, function(a, b)
			return a.Order < b.Order
		end)
		return list
	end

	local tabs = {}

	tabs.Decor = function()
		local top = new("Frame", { LayoutOrder = 1, Size = UDim2.new(1, -24, 0, 40), BackgroundTransparency = 1, Parent = content })
		text({ Size = UDim2.new(1, -180, 1, 0), Text = "Decorations placed: " .. state.Placed .. " / " .. state.Slots, TextXAlignment = Enum.TextXAlignment.Left, Parent = top })
		button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(170, 40), Parent = top }, "Pick Up / Move", BLUE, function()
			startPickUp()
		end)
		local grid = new("Frame", { LayoutOrder = 2, Size = UDim2.new(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = content }, {
			new("UIGridLayout", { CellSize = UDim2.fromOffset(150, 200), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
		})
		for i, item in Customize.Decor do
			local have = state.Inv[item.Id] or 0
			local unlocked = state.Unlocked[item.Id]
			local card = new("Frame", { LayoutOrder = i, BackgroundColor3 = rgb(80, 60, 130), Parent = grid }, { rounded(), outline(2) })
			local icon = decorIcon(item.Id, card, UDim2.new(1, -12, 0, 88))
			icon.Position = UDim2.fromOffset(6, 6)
			text({ Position = UDim2.fromOffset(6, 96), Size = UDim2.new(1, -12, 0, 24), Text = item.Name, Parent = card })
			local sub = unlocked and (UIKit.formatNumber(item.Price) .. " coins") or ("🔒 " .. unlockText(item.Unlock))
			text({ Position = UDim2.fromOffset(6, 120), Size = UDim2.new(1, -12, 0, 18), Text = sub, TextColor3 = unlocked and GOLD or rgb(255, 160, 140), Parent = card })
			text({ Position = UDim2.fromOffset(6, 138), Size = UDim2.new(1, -12, 0, 16), Text = have > 0 and ("You have " .. have) or "", TextColor3 = rgb(170, 255, 170), Parent = card })
			if have > 0 then
				button({ Position = UDim2.new(0, 6, 1, -40), Size = UDim2.new(0.5, -9, 0, 34), Parent = card }, "Buy", unlocked and rgb(230, 170, 40) or GREY, function()
					if unlocked then
						call("BuyDecor", item.Id)
					end
				end)
				button({ Position = UDim2.new(0.5, 3, 1, -40), Size = UDim2.new(0.5, -9, 0, 34), Parent = card }, "Place", GREEN, function()
					startPlacing(item.Id)
				end)
			else
				button({ Position = UDim2.new(0, 6, 1, -40), Size = UDim2.new(1, -12, 0, 34), Parent = card }, unlocked and "Buy" or "Locked", unlocked and rgb(230, 170, 40) or GREY, function()
					if unlocked then
						call("BuyDecor", item.Id)
					end
				end)
			end
		end
	end

	tabs.Themes = function()
		infoLine("Change the whole look of your plot. Better themes need a higher plot level.", 0, rgb(220, 210, 255))
		for i, item in Customize.Themes do
			itemRow("Theme", item, i)
		end
	end

	tabs.Skins = function()
		local order = 0
		for _, section in { { "MINECART", "Cart" }, { "PICKAXE (your mining rocks use it)", "Pickaxe" }, { "NUGGETS (what flies into your minecart)", "Nugget" } } do
			order += 1
			heading(section[1], order)
			for _, item in sortedList(Customize.Kinds[section[2]]) do
				order += 1
				itemRow(section[2], item, order)
			end
		end
	end

	-- A row of round buttons to pick from (colors or icons)
	local function picker(order, count, selected, fill, onPick)
		local grid = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = content }, {
			new("UIGridLayout", { CellSize = UDim2.fromOffset(52, 52), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for i = count[1], count[2] do
			local b = new("TextButton", { LayoutOrder = i, BackgroundColor3 = rgb(80, 60, 130), Text = "", TextScaled = true, Font = FONT, TextColor3 = WHITE, Parent = grid }, {
				rounded(UDim.new(0.5, 0)),
				new("UIStroke", { Thickness = i == selected and 4 or 2, Color = i == selected and GOLD or UIKit.DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			})
			fill(b, i)
			b.Activated:Connect(function()
				onPick(i)
			end)
		end
	end

	tabs.Style = function()
		heading("PLOT COLOR (banners, trims and glowing strips)", 1)
		picker(2, { 0, #Customize.Colors }, state.Color, function(b, i)
			if i == 0 then
				b.Text = "Auto"
				b.BackgroundColor3 = rgb(90, 80, 110)
			else
				b.BackgroundColor3 = Customize.Colors[i]
			end
		end, function(i)
			call("Style", "Color", i)
		end)
		heading("BANNER ICON", 3)
		picker(4, { 1, #Customize.Icons }, state.Icon, function(b, i)
			b.Text = Customize.Icons[i]
		end, function(i)
			call("Style", "Icon", i)
		end)
		heading("LANTERN LIGHT", 5)
		picker(6, { 1, #Customize.LanternColors }, state.Lantern, function(b, i)
			b.BackgroundColor3 = Customize.LanternColors[i]
		end, function(i)
			call("Style", "Lantern", i)
		end)
		infoLine("All style choices are free!", 7, rgb(170, 255, 170))
	end

	tabs.Plot = function()
		local level = Customize.GetLevel(state.Level)
		heading("PLOT LEVEL " .. state.Level .. " / " .. #Customize.Levels, 1)
		infoLine("Mine slots: " .. math.min(state.Level, 10) .. " / 10   ·   Decorations: " .. level.DecorSlots .. "   ·   Mining bonus: +" .. level.Bonus .. "%", 2)
		local dug, total = 0, 0
		for _, tile in Customize.DigTiles() do
			total += 1
			if tile.Level <= state.Level then
				dug += 1
			end
		end
		infoLine("Plot dug out: " .. math.floor(dug / total * 100 + 0.5) .. "%   ·   Every level blasts away more rock and adds something new to your plot!", 3, rgb(255, 220, 150))
		if state.Level < #Customize.Levels then
			local nextLevel = Customize.Levels[state.Level + 1]
			infoLine("Next level: unlocks mine slot " .. (state.Level + 1) .. ", digs out more room, " .. nextLevel.DecorSlots .. " decorations, +" .. nextLevel.Bonus .. "% mining", 4, rgb(220, 210, 255))
			local unlocks = {}
			for _, theme in Customize.Themes do
				if theme.Level == state.Level + 1 then
					table.insert(unlocks, theme.Name)
				end
			end
			if #unlocks > 0 then
				infoLine("Unlocks the " .. table.concat(unlocks, ", ") .. " theme!", 5, rgb(255, 200, 255))
			end
			button({ LayoutOrder = 6, Size = UDim2.fromOffset(300, 50), Parent = content }, "Level Up (" .. UIKit.formatNumber(nextLevel.Cost) .. " coins)", rgb(230, 170, 40), function()
				call("LevelUp")
			end)
		else
			infoLine("MAX LEVEL! Your plot is fully upgraded.", 4, GOLD)
		end
		heading("LIKES 👍", 7)
		infoLine("Your plot has " .. UIKit.formatNumber(state.Likes) .. " likes.", 8)
		infoLine("Visitors press E at your plot's entrance to like it (once a day each).", 9, rgb(220, 210, 255))
		infoLine("The most-liked plot every hour wins Plot of the Hour and free coins!", 10, rgb(220, 210, 255))
		infoLine("Use the Visit button to check out other plots and like them.", 11, rgb(220, 210, 255))
	end

	local tabButtons = {}
	for i, name in { "Decor", "Themes", "Skins", "Style", "Plot" } do
		tabButtons[name] = button({ LayoutOrder = i, Size = UDim2.new(0.2, -7, 1, 0), Parent = tabBar }, name, BLUE, function()
			currentTab = name
			render()
		end)
	end

	render = function()
		clear()
		for name, b in tabButtons do
			UIKit.setTab(b, name == currentTab)
		end
		local stats = player:FindFirstChild("leaderstats")
		coinsLabel.Text = stats and (UIKit.formatNumber(stats.Coins.Value) .. " coins") or ""
		if not state then
			infoLine("Loading...", 1)
			return
		end
		tabs[currentTab]()
	end

	local function setOpen(open)
		panel.Visible = open
		if open then
			UIKit.MenuOpened("Customize")
			render()
			task.spawn(call, "Get")
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	UIKit.RegisterMenu("Customize", function()
		setOpen(false)
	end)
	openButton.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	ContextActionService:BindAction("CloseCustomize", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and panel.Visible then
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)

	---------------------------------------------------------------- Build mode

	local bar = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(560, 64),
		BackgroundColor3 = rgb(60, 40, 110),
		Visible = false,
		Parent = gui,
	}, { rounded(), outline(3) })
	local barText = text({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -300, 1, -12), Text = "", TextXAlignment = Enum.TextXAlignment.Left, Parent = bar })
	local barButtons = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(280, 44), BackgroundTransparency = 1, Parent = bar }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local mode = nil -- nil, "place" or "pickup"
	local placingId = nil
	local turns = 0
	local ghost, highlight = nil, nil
	local spot = nil -- { x, z, ok } where the decoration would go
	local hovered = nil -- the decoration under the mouse in pick up mode
	local touchPoint = nil -- where the screen was last tapped (phones / tablets)
	local touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	local usingGamepad = false -- controllers aim with the middle of the screen

	local GAMEPAD_INPUTS = {
		[Enum.UserInputType.Gamepad1] = true,
		[Enum.UserInputType.Gamepad2] = true,
		[Enum.UserInputType.Gamepad3] = true,
		[Enum.UserInputType.Gamepad4] = true,
	}

	-- a crosshair in the middle of the screen while building with a controller
	local crosshair = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = rgb(255, 255, 255),
		Visible = false,
		Parent = gui,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIStroke", { Thickness = 3, Color = rgb(30, 20, 50) }),
	})

	local placeButton = button({ LayoutOrder = 1, Size = UDim2.fromOffset(86, 44), Parent = barButtons }, "Place", GREEN)
	local rotateButton = button({ LayoutOrder = 2, Size = UDim2.fromOffset(86, 44), Parent = barButtons }, "Rotate", BLUE)
	local doneButton = button({ LayoutOrder = 3, Size = UDim2.fromOffset(86, 44), Parent = barButtons }, "Done", RED)

	local function clearGhost()
		if ghost then
			ghost:Destroy()
			ghost = nil
		end
		if highlight then
			highlight:Destroy()
			highlight = nil
		end
	end

	local function stopBuild(reopen)
		mode = nil
		placingId = nil
		spot = nil
		hovered = nil
		touchPoint = nil
		clearGhost()
		bar.Visible = false
		crosshair.Visible = false
		ContextActionService:UnbindAction("BuildRotate")
		ContextActionService:UnbindAction("BuildCancel")
		ContextActionService:UnbindAction("BuildUse")
		if reopen then
			currentTab = "Decor"
			setOpen(true)
		end
	end

	local tryPlace, tryPickUp -- defined below
	local HIGH = Enum.ContextActionPriority.High.Value -- beats the Shop (RT) and Index (RB) buttons

	local function bindKeys()
		ContextActionService:BindActionAtPriority("BuildRotate", function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				turns = (turns + 1) % 8
			end
			return Enum.ContextActionResult.Sink
		end, false, HIGH, Enum.KeyCode.R, Enum.KeyCode.ButtonR1)
		ContextActionService:BindActionAtPriority("BuildCancel", function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				stopBuild(true)
			end
			return Enum.ContextActionResult.Sink
		end, false, HIGH, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
		-- controller: RT places / picks up (instead of opening the Shop)
		ContextActionService:BindActionAtPriority("BuildUse", function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				usingGamepad = true
				if mode == "place" then
					tryPlace()
				elseif mode == "pickup" then
					tryPickUp(nil)
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, HIGH, Enum.KeyCode.ButtonR2)
	end

	local function refreshBarText()
		if not mode then
			return
		end
		local item = placingId and Customize.DecorById[placingId]
		if mode == "place" then
			if usingGamepad then
				barText.Text = "Placing " .. item.Name .. ": aim the dot · RT place · RB rotate · B done"
			elseif touchOnly then
				barText.Text = "Placing " .. item.Name .. ": tap your plot, then Place"
			else
				barText.Text = "Placing " .. item.Name .. ": click to place · R rotate · Q done"
			end
		else
			if usingGamepad then
				barText.Text = "Aim the dot at a decoration · RT pick up · B done"
			elseif touchOnly then
				barText.Text = "Tap a decoration to pick it up"
			else
				barText.Text = "Click a decoration to pick it up · Q done"
			end
		end
		crosshair.Visible = usingGamepad
	end

	usingGamepad = GAMEPAD_INPUTS[UserInputService:GetLastInputType()] == true
	UserInputService.LastInputTypeChanged:Connect(function(inputType)
		if GAMEPAD_INPUTS[inputType] then
			usingGamepad = true
		elseif inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.MouseMovement
			or inputType == Enum.UserInputType.Touch or inputType == Enum.UserInputType.Keyboard then
			usingGamepad = false
		end
		refreshBarText()
	end)

	local function makeGhost(id)
		clearGhost()
		ghost = DecorModels.Build(id)
		for _, p in ghost:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.Transparency = math.max(p.Transparency, 0.35)
			end
		end
		highlight = Instance.new("Highlight")
		highlight.FillTransparency = 0.6
		highlight.OutlineTransparency = 0
		highlight.Adornee = ghost
		highlight.Parent = ghost
		ghost.Parent = workspace
	end

	startPlacing = function(id)
		if not myPlot() then
			return
		end
		setOpen(false)
		stopBuild(false)
		mode = "place"
		placingId = id
		makeGhost(id)
		refreshBarText()
		placeButton.Visible = touchOnly
		rotateButton.Visible = true
		bar.Visible = true
		bindKeys()
	end

	startPickUp = function()
		if not myPlot() then
			return
		end
		setOpen(false)
		stopBuild(false)
		mode = "pickup"
		refreshBarText()
		placeButton.Visible = false
		rotateButton.Visible = false
		bar.Visible = true
		bindKeys()
		highlight = Instance.new("Highlight")
		highlight.FillColor = rgb(255, 120, 100)
		highlight.FillTransparency = 0.5
		highlight.Parent = workspace.CurrentCamera -- only on your screen
	end

	local function screenRay(point)
		local camera = workspace.CurrentCamera
		if usingGamepad and not point then
			local size = camera.ViewportSize
			return camera:ViewportPointToRay(size.X / 2, size.Y / 2)
		end
		if point then
			return camera:ScreenPointToRay(point.X, point.Y) -- touch positions don't include the top bar
		end
		local mouse = UserInputService:GetMouseLocation()
		return camera:ViewportPointToRay(mouse.X, mouse.Y)
	end

	local function castAt(point, targets)
		local ray = screenRay(point)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = targets
		return workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	end

	local function decorUnder(point)
		local plot = myPlot()
		local folder = plot and plot:FindFirstChild("Decor")
		if not folder then
			return nil
		end
		local hit = castAt(point, { folder })
		local current = hit and hit.Instance
		while current and current.Parent ~= folder do
			current = current.Parent
		end
		return current
	end

	tryPlace = function()
		if not (mode == "place" and spot and spot.ok) then
			return
		end
		local id = placingId
		local ok = call("Place", id, spot.x, spot.z, turns)
		if ok and state and (state.Inv[id] or 0) <= 0 then
			stopBuild(true) -- placed the last one
		end
	end

	tryPickUp = function(point)
		local target = decorUnder(point)
		local index = target and target:GetAttribute("DecorIndex")
		if index then
			call("PickUp", index)
			hovered = nil
		end
	end

	placeButton.Activated:Connect(tryPlace)
	rotateButton.Activated:Connect(function()
		turns = (turns + 1) % 8
	end)
	doneButton.Activated:Connect(function()
		stopBuild(true)
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not mode then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if mode == "place" then
				tryPlace()
			else
				tryPickUp(nil)
			end
		elseif input.UserInputType == Enum.UserInputType.Touch then
			touchPoint = Vector2.new(input.Position.X, input.Position.Y)
			if mode == "pickup" then
				tryPickUp(touchPoint)
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not mode then
			return
		end
		local plot = myPlot()
		if not plot then
			stopBuild(false)
			return
		end
		local aimTouch = touchOnly and not usingGamepad
		local point = aimTouch and touchPoint or nil
		if mode == "place" then
			local floor = plot:FindFirstChild("Floor")
			local plotCFrame = plot:GetAttribute("PlotCFrame")
			local hit = floor and plotCFrame and (not aimTouch or touchPoint) and castAt(point, { floor })
			if not hit then
				spot = nil
				ghost.Parent = nil
				return
			end
			local localPos = plotCFrame:PointToObjectSpace(hit.Position)
			local x = math.floor(localPos.X * 2 + 0.5) / 2
			local z = math.floor(localPos.Z * 2 + 0.5) / 2
			local ok = state ~= nil and Customize.CanPlaceAt(x, z, state.Level) and state.Placed < state.Slots
			spot = { x = x, z = z, ok = ok }
			ghost:PivotTo(plotCFrame * CFrame.new(x, FLOOR_TOP, z) * CFrame.Angles(0, turns * math.pi / 4, 0))
			ghost.Parent = workspace
			highlight.FillColor = ok and rgb(100, 255, 120) or rgb(255, 80, 80)
			highlight.OutlineColor = highlight.FillColor
		elseif mode == "pickup" and not aimTouch then
			hovered = decorUnder(nil)
			highlight.Adornee = hovered
		end
	end)

	-- leaving your plot (or a race starting) ends build mode
	workspace:GetAttributeChangedSignal("RaceActive"):Connect(function()
		if workspace:GetAttribute("RaceActive") and mode then
			stopBuild(false)
		end
	end)
end

return CustomizeUI
