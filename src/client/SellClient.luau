-- The Sell Station screen: a list of your rocks (not the ones mining on your plot),
-- each with "Sell 1" and "Sell All" buttons. A rock sells for half its roller's roll price.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local RockData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RockData"))
local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local SellClient = {}

local player = Players.LocalPlayer

local function priceOf(key)
	local rock = RockData.Parse(key)
	local roller = rock and Config.Rollers[rock.Roller]
	return roller and math.floor(roller.Cost * Config.SellFraction) or 0
end

function SellClient.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = new("ScreenGui", { Name = "Sell", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })

	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(520, 460),
		BackgroundColor3 = Color3.fromRGB(80, 62, 40),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4), new("UISizeConstraint", { MaxSize = Vector2.new(520, 460) }) })
	text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "Sell Station", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	text({
		Position = UDim2.fromOffset(16, 44),
		Size = UDim2.new(1, -32, 0, 20),
		Text = "Get half the roll price back. Rocks mining on your plot aren't listed.",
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
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 72),
		Size = UDim2.new(1, -24, 1, -84),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local busy = false
	local fill

	local function setOpen(open)
		panel.Visible = open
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

	fill = function(rocks)
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local owned = {}
		for key, count in rocks do
			if count > 0 and RockData.Parse(key) then
				table.insert(owned, { key = key, count = count, price = priceOf(key), income = RockData.GetIncome(key) })
			end
		end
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

	remotes:WaitForChild("OpenSell").OnClientEvent:Connect(function()
		local rocks = remotes.GetInventory:InvokeServer()
		local first = fill(rocks or {})
		setOpen(true)
		if first and GuiService:IsTenFootInterface() then
			GuiService.SelectedObject = first -- controller: start on the first button
		end
	end)
end

return SellClient
