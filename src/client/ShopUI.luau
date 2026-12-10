-- The shop: buy game passes (Config.Passes) with Robux.
-- Open with the Shop button (or RT on a controller).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local CoinPacks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CoinPacks"))
local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local ShopUI = {}

function ShopUI.Start(button)
	local player = Players.LocalPlayer

	local gui = new("ScreenGui", { Name = "Shop", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(520, 470),
		BackgroundColor3 = Color3.fromRGB(45, 95, 70),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4) })
	text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "Shop", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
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

	-- One card per game pass (Config.Passes), in Config.PassOrder
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 56),
		Size = UDim2.new(1, -24, 1, -68),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local firstButton = nil
	for order, passName in Config.PassOrder do
		local pass = Config.Passes[passName]
		local card = new("Frame", {
			LayoutOrder = order,
			Size = UDim2.new(1, -12, 0, 104),
			BackgroundColor3 = Color3.fromRGB(70, 130, 95),
			Parent = list,
		}, { rounded(), new("UIStroke", { Thickness = 3, Color = pass.Color }) })
		local icon = new("Frame", {
			Position = UDim2.fromOffset(10, 12),
			Size = UDim2.fromOffset(80, 80),
			BackgroundColor3 = pass.Color,
			Parent = card,
		}, { rounded(UDim.new(0.5, 0)), outline(3), new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
		text({ Size = UDim2.fromScale(1, 1), Text = pass.Icon, Parent = icon })
		text({ Position = UDim2.fromOffset(102, 8), Size = UDim2.new(1, -244, 0, 30), Text = pass.Name, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		text({
			Position = UDim2.fromOffset(102, 40),
			Size = UDim2.new(1, -244, 0, 54),
			Text = pass.Description,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = card,
		})
		local buy = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(124, 50),
			BackgroundColor3 = Color3.fromRGB(90, 220, 120),
			Font = FONT,
			Text = "",
			TextColor3 = WHITE,
			TextScaled = true,
			Parent = card,
		}, { rounded(), outline(3), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }) })
		firstButton = firstButton or buy

		local price = nil
		local function refresh()
			if player:GetAttribute(passName) then
				buy.Text = "Owned!"
				buy.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
				buy.AutoButtonColor = false
			elseif pass.Id == 0 then
				buy.Text = "Coming soon"
				buy.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
				buy.AutoButtonColor = false
			else
				buy.Text = price and ("R$ " .. price) or "Buy"
				buy.BackgroundColor3 = Color3.fromRGB(90, 220, 120)
				buy.AutoButtonColor = true
			end
		end
		player:GetAttributeChangedSignal(passName):Connect(refresh)
		refresh()
		-- the real price, straight from Roblox
		if pass.Id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(pass.Id, Enum.InfoType.GamePass)
				end)
				if ok and info and info.PriceInRobux then
					price = info.PriceInRobux
					refresh()
				end
			end)
		end

		buy.Activated:Connect(function()
			if player:GetAttribute(passName) or pass.Id == 0 then
				return
			end
			MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		end)
	end

	-- Coin packs: the amount grows with how much your rocks mine per second
	local packsTitle = text({
		LayoutOrder = 100,
		Size = UDim2.new(1, -12, 0, 36),
		Text = "Coin Packs",
		TextColor3 = GOLD,
		Parent = list,
	})
	packsTitle.TextXAlignment = Enum.TextXAlignment.Left
	text({
		LayoutOrder = 101,
		Size = UDim2.new(1, -12, 0, 22),
		Text = "Bigger when your rocks mine more!",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = list,
	})
	for i, pack in Config.CoinPacks do
		local card = new("Frame", {
			LayoutOrder = 101 + i,
			Size = UDim2.new(1, -12, 0, 80),
			BackgroundColor3 = Color3.fromRGB(85, 120, 70),
			Parent = list,
		}, { rounded(), new("UIStroke", { Thickness = 3, Color = Color3.fromRGB(255, 205, 60) }) })
		local icon = new("Frame", {
			Position = UDim2.fromOffset(10, 10),
			Size = UDim2.fromOffset(60, 60),
			BackgroundColor3 = Color3.fromRGB(255, 200, 50),
			Parent = card,
		}, { rounded(UDim.new(0.5, 0)), outline(3), new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
		text({ Size = UDim2.fromScale(1, 1), Text = string.rep("$", math.min(i, 3)), Parent = icon })
		text({ Position = UDim2.fromOffset(82, 8), Size = UDim2.new(1, -224, 0, 28), Text = pack.Name, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		local amountLabel = text({ Position = UDim2.fromOffset(82, 40), Size = UDim2.new(1, -224, 0, 28), Text = "", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		local buy = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(124, 50),
			BackgroundColor3 = pack.Id == 0 and Color3.fromRGB(110, 110, 120) or Color3.fromRGB(90, 220, 120),
			AutoButtonColor = pack.Id ~= 0,
			Font = FONT,
			Text = pack.Id == 0 and "Coming soon" or "Buy",
			TextColor3 = WHITE,
			TextScaled = true,
			Parent = card,
		}, { rounded(), outline(3), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }) })
		local function updateAmount()
			amountLabel.Text = "+" .. UIKit.formatNumber(CoinPacks.Amount(pack, player:GetAttribute("Income"))) .. " coins"
		end
		player:GetAttributeChangedSignal("Income"):Connect(updateAmount)
		updateAmount()
		if pack.Id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(pack.Id, Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					buy.Text = "R$ " .. info.PriceInRobux
				end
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
