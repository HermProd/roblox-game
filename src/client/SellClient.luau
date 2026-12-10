-- The Sell Station screen, with two tabs:
--   Rocks: your rocks (not the ones mining on your plot), each with "Sell 1" and "Sell All"
--          buttons, plus "Sell All Rocks" (asks to confirm first). A rock sells for 30% of its
--          roller's roll price, or 45% if it's mutated.
--   Pets:  your pets, each with a Sell button, plus "Sell All Pets" (keeps the equipped one).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local RockData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RockData"))
local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local UIKit = require(script.Parent.UIKit)
local PetView = require(script.Parent.PetView)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local SellClient = {}

local player = Players.LocalPlayer

local function priceOf(key)
	local rock, mutation = RockData.Parse(key)
	local roller = rock and Config.Rollers[rock.Roller]
	local fraction = mutation and Config.MutatedSellFraction or Config.SellFraction
	return roller and math.floor(roller.Cost * fraction) or 0
end

function SellClient.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = new("ScreenGui", { Name = "Sell", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })

	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(520, 520),
		BackgroundColor3 = Color3.fromRGB(80, 62, 40),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4), new("UISizeConstraint", { MaxSize = Vector2.new(520, 520) }) })
	local windowTitle = text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "Sell Station", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local ROCKS_HINT = "30% of the roll price back (45% if mutated). Mining rocks are kept."
	local PETS_HINT = "Pets sell by rarity. Your equipped pet is kept by Sell All."
	local hint = text({
		Position = UDim2.fromOffset(16, 44),
		Size = UDim2.new(1, -32, 0, 20),
		Text = ROCKS_HINT,
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = Color3.fromRGB(230, 80, 80),
		Font = FONT,
		Text = "X",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = panel,
	}, { rounded(), outline(2) })
	UIKit.skinPanel(panel, { title = windowTitle, close = close, color = Color3.fromRGB(70, 200, 90), icon = "💰" })
	-- Rocks / Pets tabs
	local mode = "Rocks"
	local tabs = {}
	for i, name in { "Rocks", "Pets" } do
		tabs[name] = new("TextButton", {
			Position = UDim2.new((i - 1) / 2, i == 1 and 12 or 4, 0, 72),
			Size = UDim2.new(0.5, -16, 0, 38),
			BackgroundColor3 = Color3.fromRGB(70, 72, 88),
			Font = FONT,
			Text = name,
			TextColor3 = WHITE,
			TextScaled = true,
			Parent = panel,
		}, { rounded(), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
	end
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 118),
		Size = UDim2.new(1, -24, 1, -192),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	-- "Sell All Rocks" button along the bottom
	local sellAllButton = new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -24, 0, 50),
		BackgroundColor3 = Color3.fromRGB(215, 75, 60),
		Font = FONT,
		Text = "Sell All Rocks",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = panel,
	}, { rounded(), outline(3), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })

	-- "Are you sure?" box, shown on top of the list
	local confirm = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(400, 210),
		BackgroundColor3 = Color3.fromRGB(60, 45, 30),
		Visible = false,
		Active = true, -- blocks clicks from going through to the list underneath
		ZIndex = 10,
		Parent = panel,
	}, { rounded(UDim.new(0, 14)), outline(4) })
	local confirmText = text({
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.new(1, -32, 0, 110),
		Text = "",
		TextWrapped = true,
		ZIndex = 11,
		Parent = confirm,
	})
	local yes = new("TextButton", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.new(0.5, -24, 0, 50),
		BackgroundColor3 = Color3.fromRGB(215, 75, 60),
		Font = FONT,
		Text = "Yes, sell all",
		TextColor3 = WHITE,
		TextScaled = true,
		ZIndex = 11,
		Parent = confirm,
	}, { rounded(), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })
	local no = new("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0.5, -24, 0, 50),
		BackgroundColor3 = Color3.fromRGB(110, 110, 120),
		Font = FONT,
		Text = "Cancel",
		TextColor3 = WHITE,
		TextScaled = true,
		ZIndex = 11,
		Parent = confirm,
	}, { rounded(), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })

	local busy = false
	local fill, fillPets, refresh
	local totalCount, totalCoins = 0, 0
	local petState = nil

	local function setOpen(open)
		panel.Visible = open
		confirm.Visible = false
		if open then
			UIKit.MenuOpened("Sell")
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	UIKit.RegisterMenu("Sell", function()
		setOpen(false)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	ContextActionService:BindAction("CloseSell", function(_, state)
		if state == Enum.UserInputState.Begin and panel.Visible then
			if confirm.Visible then
				confirm.Visible = false -- B on a controller backs out of the "are you sure?" box first
				return Enum.ContextActionResult.Sink
			end
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)

	local function sellButton(row, label, color, x, onClick)
		local button = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, x, 0.5, 0),
			Size = UDim2.fromOffset(92, 40),
			BackgroundColor3 = color,
			Font = FONT,
			Text = label,
			TextColor3 = WHITE,
			TextScaled = true,
			Parent = row,
		}, { rounded(), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
		button.Activated:Connect(onClick)
		return button
	end

	local function sell(key, amount)
		if busy then
			return
		end
		busy = true
		remotes.SellRock:InvokeServer(key, amount)
		local rocks = remotes.GetInventory:InvokeServer()
		busy = false
		fill(rocks or {})
	end

	local function sellPet(uid)
		if busy then
			return
		end
		busy = true
		petState = remotes.Pets:InvokeServer("Sell", uid) or petState
		busy = false
		fillPets()
	end

	local function clearList()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
	end

	-- the Pets tab
	fillPets = function()
		clearList()
		totalCount, totalCoins = 0, 0
		local pets = petState and petState.Pets or {}
		for _, pet in pets do
			if pet.Uid ~= petState.Equipped then
				totalCount += 1
				totalCoins += PetData.SellPrice(pet.Id)
			end
		end
		sellAllButton.Text = totalCount > 0 and ("Sell All Pets  (+" .. UIKit.formatNumber(totalCoins) .. ")") or "Sell All Pets"
		UIKit.setColor(sellAllButton, totalCount > 0 and Color3.fromRGB(215, 75, 60) or Color3.fromRGB(110, 100, 95))
		if #pets == 0 then
			text({ Size = UDim2.new(1, -10, 0, 40), Text = "You don't have any pets to sell!", Parent = list })
			return nil
		end
		local sorted = table.clone(pets)
		table.sort(sorted, function(a, b) -- cheapest first
			local pa, pb = PetData.ById[a.Id], PetData.ById[b.Id]
			if pa.Boost ~= pb.Boost then
				return pa.Boost < pb.Boost
			end
			return a.Uid < b.Uid
		end)
		local first = nil
		for i, pet in sorted do
			local info = PetData.ById[pet.Id]
			local rarity = PetData.GetRarity(pet.Id)
			local equipped = pet.Uid == petState.Equipped
			local row = new("Frame", {
				LayoutOrder = i,
				Size = UDim2.new(1, -10, 0, 60),
				BackgroundColor3 = Color3.fromRGB(115, 92, 62),
				Parent = list,
			}, { rounded(), new("UIStroke", { Thickness = 2, Color = rarity.Color }) })
			PetView.Make(pet.Id, { Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(52, 52), Parent = row }, false)
			text({
				Position = UDim2.fromOffset(64, 6),
				Size = UDim2.new(1, -180, 0, 26),
				Text = info.Name .. (equipped and "  (equipped)" or ""),
				TextColor3 = rarity.Color,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			text({
				Position = UDim2.fromOffset(64, 32),
				Size = UDim2.new(1, -180, 0, 20),
				Text = rarity.Name .. "  ·  " .. UIKit.formatNumber(PetData.SellPrice(pet.Id)) .. " coins",
				TextColor3 = GOLD,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			local b = sellButton(row, "Sell", Color3.fromRGB(215, 120, 60), -8, function()
				sellPet(pet.Uid)
			end)
			first = first or b
		end
		return first
	end

	-- switches tabs and fills the list. Returns the first button (for controllers).
	refresh = function(newMode)
		mode = newMode or mode
		for name, tab in tabs do
			UIKit.setTab(tab, name == mode)
		end
		hint.Text = mode == "Pets" and PETS_HINT or ROCKS_HINT
		confirm.Visible = false
		if mode == "Pets" then
			petState = remotes.Pets:InvokeServer("Get") or petState
			return fillPets()
		end
		local rocks = remotes.GetInventory:InvokeServer()
		return fill(rocks or {})
	end
	for name, tab in tabs do
		tab.Activated:Connect(function()
			refresh(name)
		end)
	end

	fill = function(rocks)
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local owned = {}
		totalCount, totalCoins = 0, 0
		for key, count in rocks do
			if count > 0 and RockData.Parse(key) then
				table.insert(owned, { key = key, count = count, price = priceOf(key), income = RockData.GetIncome(key) })
				totalCount += count
				totalCoins += priceOf(key) * count
			end
		end
		sellAllButton.Text = totalCount > 0 and ("Sell All Rocks  (+" .. UIKit.formatNumber(totalCoins) .. ")") or "Sell All Rocks"
		sellAllButton.AutoButtonColor = totalCount > 0
		UIKit.setColor(sellAllButton, totalCount > 0 and Color3.fromRGB(215, 75, 60) or Color3.fromRGB(110, 100, 95))
		-- cheapest first: those are the ones you'll usually want to get rid of
		table.sort(owned, function(a, b)
			if a.income ~= b.income then
				return a.income < b.income
			end
			return a.key < b.key
		end)
		if #owned == 0 then
			text({ Size = UDim2.new(1, -10, 0, 40), Text = "You don't have any rocks to sell!", Parent = list })
			return nil
		end
		local first = nil
		for i, entry in owned do
			local rarity = RockData.GetRarity(entry.key)
			local _, mutation = RockData.Parse(entry.key)
			local row = new("Frame", {
				LayoutOrder = i,
				Size = UDim2.new(1, -10, 0, 60),
				BackgroundColor3 = Color3.fromRGB(115, 92, 62),
				Parent = list,
			}, { rounded(), new("UIStroke", { Thickness = 2, Color = rarity.Color }) })
			local face = UIKit.rockFace(44, row)
			face.Position = UDim2.fromOffset(8, 8)
			UIKit.paintFace(face, entry.key)
			text({
				Position = UDim2.fromOffset(62, 6),
				Size = UDim2.new(1, -270, 0, 26),
				Text = RockData.GetDisplayName(entry.key),
				TextColor3 = mutation and mutation.Color or WHITE,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			text({
				Position = UDim2.fromOffset(62, 32),
				Size = UDim2.new(1, -270, 0, 20),
				Text = "x" .. entry.count .. "  ·  " .. UIKit.formatNumber(entry.price) .. " coins each",
				TextColor3 = GOLD,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			local one = sellButton(row, "Sell 1", Color3.fromRGB(90, 175, 90), -106, function()
				sell(entry.key, 1)
			end)
			sellButton(row, "Sell All", Color3.fromRGB(215, 120, 60), -8, function()
				sell(entry.key, entry.count)
			end)
			first = first or one
		end
		return first
	end

	sellAllButton.Activated:Connect(function()
		if busy or totalCount == 0 then
			return
		end
		if mode == "Pets" then
			confirmText.Text = "Sell " .. totalCount .. " pets for " .. UIKit.formatNumber(totalCoins) .. " coins?\nYour equipped pet is kept."
		else
			confirmText.Text = "Sell ALL " .. totalCount .. " of your rocks for " .. UIKit.formatNumber(totalCoins) .. " coins?\nRocks mining on your plot are kept."
		end
		confirm.Visible = true
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = no -- controller: start on Cancel, to be safe
		end
	end)
	no.Activated:Connect(function()
		confirm.Visible = false
	end)
	yes.Activated:Connect(function()
		if busy then
			return
		end
		confirm.Visible = false
		busy = true
		if mode == "Pets" then
			petState = remotes.Pets:InvokeServer("SellAll") or petState
			busy = false
			fillPets()
			return
		end
		remotes.SellAll:InvokeServer()
		local rocks = remotes.GetInventory:InvokeServer()
		busy = false
		fill(rocks or {})
	end)

	remotes:WaitForChild("OpenSell").OnClientEvent:Connect(function()
		local first = refresh("Rocks")
		setOpen(true)
		if first and GuiService:IsTenFootInterface() then
			GuiService.SelectedObject = first -- controller: start on the first button
		end
	end)
end

return SellClient
