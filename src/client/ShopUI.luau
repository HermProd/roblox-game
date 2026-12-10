-- The shop: game passes (Config.Passes) and coin packs (Config.CoinPacks), bought with Robux.
-- Two tabs (Passes / Coins), ribbons like "BEST VALUE" (the Tag field in Config), and real prices from Roblox.
-- Open with the Shop button (or RT on a controller).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local CoinPacks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CoinPacks"))
local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local ShopUI = {}

local GREEN = Color3.fromRGB(90, 220, 120)
local GRAY = Color3.fromRGB(110, 110, 120)

local function darker(color, amount)
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

-- "12 hours of mining"
local function describeMinutes(minutes)
	if minutes < 60 then
		return minutes .. " minutes of mining"
	end
	local hours = minutes / 60
	local shown = hours == math.floor(hours) and tostring(hours) or string.format("%.1f", hours)
	return shown .. (hours == 1 and " hour" or " hours") .. " of mining"
end

function ShopUI.Start(button)
	local player = Players.LocalPlayer

	local gui = new("ScreenGui", { Name = "Shop", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(580, 520),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Visible = false,
		Parent = gui,
	}, {
		rounded(UDim.new(0, 18)),
		outline(4),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(60, 50, 120), Color3.fromRGB(30, 25, 65)) }),
		new("UISizeConstraint", { MaxSize = Vector2.new(580, 520) }),
	})

	-- Header
	local windowTitle = text({ Position = UDim2.fromOffset(18, 8), Size = UDim2.new(0, 160, 0, 44), Text = "SHOP", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = Color3.fromRGB(230, 80, 80),
		Font = FONT,
		Text = "X",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = panel,
	}, { rounded(), outline(2) })
	UIKit.skinPanel(panel, { title = windowTitle, close = close, color = Color3.fromRGB(255, 150, 40), icon = "🛒" })

	-- Tabs
	local tabs = {}
	local pages = {}
	local function makeTab(name, label, x)
		tabs[name] = new("TextButton", {
			Position = UDim2.new(x, x == 0 and 18 or 6, 0, 60),
			Size = UDim2.new(0.5, -24, 0, 42),
			BackgroundColor3 = GRAY,
			Font = FONT,
			Text = label,
			TextColor3 = WHITE,
			TextScaled = true,
			Parent = panel,
		}, { rounded(), outline(3), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })
		pages[name] = new("ScrollingFrame", {
			Position = UDim2.fromOffset(14, 112),
			Size = UDim2.new(1, -28, 1, -124),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 8,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			Visible = false,
			Parent = panel,
		}, {
			new("UIListLayout", { Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
			new("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 8) }), -- room for the ribbons
		})
	end
	makeTab("Passes", "Game Passes", 0)
	makeTab("Coins", "Coins", 0.5)
	local function showTab(name)
		for tabName, tab in tabs do
			local active = tabName == name
			UIKit.setTab(tab, active)
			pages[tabName].Visible = active
		end
	end
	for name, tab in tabs do
		tab.Activated:Connect(function()
			showTab(name)
		end)
	end
	showTab("Passes")

	-- A slanted ribbon in the card's top-right corner, like "BEST VALUE"
	local function ribbon(card, label, color)
		local tag = new("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 6, 0, -10),
			Size = UDim2.fromOffset(150, 30),
			BackgroundColor3 = color,
			Rotation = 4,
			ZIndex = 5,
			Parent = card,
		}, { rounded(UDim.new(0, 8)), outline(3), new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
		local label_ = text({ Size = UDim2.fromScale(1, 1), Text = label, ZIndex = 6, Parent = tag })
		-- a gentle pulse so it catches the eye
		TweenService:Create(tag, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = -2 }):Play()
		return label_
	end

	local function buyButton(card)
		return new("TextButton", {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -12, 1, -12),
			Size = UDim2.fromOffset(130, 48),
			BackgroundColor3 = GREEN,
			Font = FONT,
			Text = "",
			TextColor3 = WHITE,
			TextScaled = true,
			ZIndex = 2,
			Parent = card,
		}, { rounded(), outline(3), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }) })
	end

	local function card(page, order, height, color)
		return new("Frame", {
			LayoutOrder = order,
			Size = UDim2.new(1, -16, 0, height),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = page,
		}, {
			rounded(UDim.new(0, 14)),
			new("UIStroke", { Thickness = 3, Color = color }),
			new("UIGradient", { Rotation = 0, Color = ColorSequence.new(darker(color, 0.35), darker(color, 0.7)) }),
		})
	end

	local function iconCircle(parent, label, color, size, x)
		local icon = new("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, x or 12, 0.5, 0),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = color,
			Parent = parent,
		}, { rounded(UDim.new(0.5, 0)), outline(3), new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
		text({ Size = UDim2.fromScale(1, 1), Text = label, Parent = icon })
	end

	local function fetchPrice(id, infoType, callback)
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(id, infoType)
			end)
			if ok and info and info.PriceInRobux then
				callback(info.PriceInRobux)
			end
		end)
	end

	---------------------------------------------------------------- Game passes
	local firstButton = nil
	for order, passName in Config.PassOrder do
		local pass = Config.Passes[passName]
		local featured = order == 1 -- the first pass (Starter Bundle) gets a bigger card
		local height = featured and 130 or 110
		local box = card(pages.Passes, order, height, pass.Color)
		iconCircle(box, pass.Icon, pass.Color, featured and 96 or 80)
		local left = featured and 122 or 106
		text({ Position = UDim2.fromOffset(left, 10), Size = UDim2.new(1, -left - 20, 0, featured and 38 or 32), Text = pass.Name, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = box })
		text({
			Position = UDim2.fromOffset(left, featured and 52 or 46),
			Size = UDim2.new(1, -left - 160, 0, featured and 64 or 54),
			Text = pass.Description,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = box,
		})
		if pass.Tag then
			ribbon(box, pass.Tag, featured and Color3.fromRGB(255, 80, 140) or Color3.fromRGB(240, 70, 70))
		end
		local buy = buyButton(box)
		firstButton = firstButton or buy

		local price = nil
		local function refresh()
			if player:GetAttribute(passName) then
				buy.Text = "Owned!"
				buy.BackgroundColor3 = GRAY
				buy.AutoButtonColor = false
			elseif pass.Id == 0 then
				buy.Text = "Coming soon"
				buy.BackgroundColor3 = GRAY
				buy.AutoButtonColor = false
			else
				buy.Text = price and ("R$ " .. price) or "Buy"
				buy.BackgroundColor3 = GREEN
				buy.AutoButtonColor = true
			end
		end
		player:GetAttributeChangedSignal(passName):Connect(refresh)
		refresh()
		if pass.Id ~= 0 then
			fetchPrice(pass.Id, Enum.InfoType.GamePass, function(robux)
				price = robux
				refresh()
			end)
		end
		buy.Activated:Connect(function()
			if not player:GetAttribute(passName) and pass.Id ~= 0 then
				MarketplaceService:PromptGamePassPurchase(player, pass.Id)
			end
		end)
	end

	---------------------------------------------------------------- Coin packs
	text({
		LayoutOrder = 0,
		Size = UDim2.new(1, -16, 0, 24),
		Text = "Packs grow with how much your rocks mine!",
		TextColor3 = Color3.fromRGB(200, 230, 255),
		Parent = pages.Coins,
	})
	for i, pack in Config.CoinPacks do
		local color = Color3.fromRGB(255, 200, 50):Lerp(Color3.fromRGB(255, 120, 60), (i - 1) / math.max(#Config.CoinPacks - 1, 1))
		local box = card(pages.Coins, i, 100, color)
		iconCircle(box, string.rep("$", math.min(i, 3)), color, 72)
		text({ Position = UDim2.fromOffset(98, 8), Size = UDim2.new(1, -260, 0, 28), Text = pack.Name, TextXAlignment = Enum.TextXAlignment.Left, Parent = box })
		local amountLabel = text({ Position = UDim2.fromOffset(98, 38), Size = UDim2.new(1, -260, 0, 32), Text = "", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = box })
		text({ Position = UDim2.fromOffset(98, 72), Size = UDim2.new(1, -260, 0, 18), Text = describeMinutes(pack.Minutes), TextColor3 = Color3.fromRGB(210, 210, 225), TextXAlignment = Enum.TextXAlignment.Left, Parent = box })
		if pack.Tag then
			ribbon(box, pack.Tag, pack.Tag == "BEST VALUE" and Color3.fromRGB(70, 190, 90) or Color3.fromRGB(240, 70, 70))
		end
		local buy = buyButton(box)
		buy.Text = pack.Id == 0 and "Coming soon" or "Buy"
		buy.BackgroundColor3 = pack.Id == 0 and GRAY or GREEN
		buy.AutoButtonColor = pack.Id ~= 0
		local function updateAmount()
			amountLabel.Text = "+" .. UIKit.formatNumber(CoinPacks.Amount(pack, player:GetAttribute("Income"))) .. " coins"
		end
		player:GetAttributeChangedSignal("Income"):Connect(updateAmount)
		updateAmount()
		if pack.Id ~= 0 then
			fetchPrice(pack.Id, Enum.InfoType.Product, function(robux)
				buy.Text = "R$ " .. robux
			end)
		end
		buy.Activated:Connect(function()
			if pack.Id ~= 0 then
				MarketplaceService:PromptProductPurchase(player, pack.Id)
			end
		end)
	end

	local function setOpen(open, fromGamepad)
		panel.Visible = open
		if open then
			UIKit.MenuOpened("Shop")
			if fromGamepad then
				GuiService.SelectedObject = firstButton
			end
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	UIKit.RegisterMenu("Shop", function()
		if panel.Visible then
			setOpen(false)
		end
	end)
	button.Activated:Connect(function()
		setOpen(not panel.Visible, false)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	ContextActionService:BindAction("ToggleShop", function(_, inputState)
		if inputState ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		setOpen(not panel.Visible, true)
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.ButtonR2)
	ContextActionService:BindAction("CloseShop", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and panel.Visible then
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)
end

return ShopUI
