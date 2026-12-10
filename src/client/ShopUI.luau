-- The shop: buy Double Coins (a game pass) with Robux.
-- Open with the Shop button (or RT on a controller).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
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
		Size = UDim2.fromOffset(400, 280),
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

	-- Double Coins card
	local card = new("Frame", {
		Position = UDim2.fromOffset(16, 60),
		Size = UDim2.new(1, -32, 1, -76),
		BackgroundColor3 = Color3.fromRGB(70, 130, 95),
	}, { rounded(), new("UIStroke", { Thickness = 3, Color = GOLD }) })
	card.Parent = panel
	local icon = new("Frame", {
		Position = UDim2.fromOffset(16, 20),
		Size = UDim2.fromOffset(90, 90),
		BackgroundColor3 = Color3.fromRGB(255, 195, 50),
		Parent = card,
	}, { rounded(UDim.new(0.5, 0)), outline(3) })
	text({ Size = UDim2.fromScale(1, 1), Text = "x2", Parent = icon })
	text({ Position = UDim2.fromOffset(120, 16), Size = UDim2.new(1, -136, 0, 34), Text = "Double Coins", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
	text({
		Position = UDim2.fromOffset(120, 54),
		Size = UDim2.new(1, -136, 0, 44),
		Text = "Earn 2x coins per second.\nForever!",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	local buy = new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.new(1, -32, 0, 48),
		BackgroundColor3 = Color3.fromRGB(90, 220, 120),
		Font = FONT,
		Text = "",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = card,
	}, { rounded(), outline(3), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })

	local function refresh()
		if player:GetAttribute("DoubleCoins") then
			buy.Text = "Owned!"
			buy.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
			buy.AutoButtonColor = false
		elseif Config.DoubleCoinsPassId == 0 then
			buy.Text = "Coming soon"
			buy.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
			buy.AutoButtonColor = false
		else
			buy.Text = "Buy for R$ " .. Config.DoubleCoinsPrice
			buy.BackgroundColor3 = Color3.fromRGB(90, 220, 120)
			buy.AutoButtonColor = true
		end
	end
	player:GetAttributeChangedSignal("DoubleCoins"):Connect(refresh)
	refresh()

	buy.Activated:Connect(function()
		if player:GetAttribute("DoubleCoins") or Config.DoubleCoinsPassId == 0 then
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, Config.DoubleCoinsPassId)
	end)

	local function setOpen(open, fromGamepad)
		panel.Visible = open
		if open then
			UIKit.MenuOpened("Shop")
			if fromGamepad then
				GuiService.SelectedObject = buy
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
