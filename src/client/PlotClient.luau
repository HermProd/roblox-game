-- Your plot, on your screen:
--  * Only the prompts on YOUR plot show up (so you don't see buttons on other people's plots).
--  * The rock picker that opens when you use an empty mine slot.
--  * Rocks in mine slots hop up and slam down, puffing gold dust (faster with more Drill Speed).
--  * The "My Plot" button teleports you to your plot, and "Go to Rollers" back to the middle.
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local RockData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RockData"))
local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local PlotClient = {}

local player = Players.LocalPlayer
local ROLLERS = Vector3.new(0, 5, 14) -- in front of the rollers, in the middle of the map

local function findMyPlot()
	local folder = workspace:FindFirstChild("Plots")
	if not folder then
		return nil
	end
	for _, plot in folder:GetChildren() do
		if plot:GetAttribute("OwnerUserId") == player.UserId then
			return plot
		end
	end
	return nil
end

local function plotOf(instance)
	local current = instance
	while current and current ~= workspace do
		if current:GetAttribute("PlotIndex") then
			return current
		end
		current = current.Parent
	end
	return nil
end

function PlotClient.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = new("ScreenGui", { Name = "Plot", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })

	---------------------------------------------------------------- Only show prompts on my plot
	task.spawn(function()
		while true do
			for _, prompt in CollectionService:GetTagged("PlotPrompt") do
				local plot = plotOf(prompt)
				prompt.Enabled = plot ~= nil and plot:GetAttribute("OwnerUserId") == player.UserId
			end
			task.wait(0.5)
		end
	end)

	---------------------------------------------------------------- Rock picker
	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(460, 440),
		BackgroundColor3 = Color3.fromRGB(70, 60, 45),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4), new("UISizeConstraint", { MaxSize = Vector2.new(460, 440) }) })
	local title = text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "Pick a rock to mine", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	text({
		Position = UDim2.fromOffset(16, 44),
		Size = UDim2.new(1, -32, 0, 20),
		Text = "It mines its coins/sec nonstop. Take it back anytime.",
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

	local pickingSlot = nil
	local busy = false

	local function setOpen(open)
		panel.Visible = open
		if open then
			UIKit.MenuOpened("Plot")
		else
			pickingSlot = nil
			if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
				GuiService.SelectedObject = nil
			end
		end
	end
	UIKit.RegisterMenu("Plot", function()
		setOpen(false)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	ContextActionService:BindAction("ClosePlotPicker", function(_, state)
		if state == Enum.UserInputState.Begin and panel.Visible then
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)

	local function fill(rocks)
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local owned = {}
		for key, count in rocks do
			if count > 0 and RockData.Parse(key) then
				table.insert(owned, { key = key, count = count, income = RockData.GetIncome(key) })
			end
		end
		table.sort(owned, function(a, b)
			return a.income > b.income
		end)
		if #owned == 0 then
			text({ Size = UDim2.new(1, -10, 0, 40), Text = "You don't have any rocks yet!", Parent = list })
			return nil
		end
		local first = nil
		for i, entry in owned do
			local rarity = RockData.GetRarity(entry.key)
			local _, mutation = RockData.Parse(entry.key)
			local row = new("TextButton", {
				LayoutOrder = i,
				Size = UDim2.new(1, -10, 0, 60),
				BackgroundColor3 = Color3.fromRGB(110, 95, 70),
				Text = "",
				AutoButtonColor = true,
				Parent = list,
			}, { rounded(), new("UIStroke", { Thickness = 2, Color = rarity.Color }) })
			local face = UIKit.rockFace(44, row)
			face.Position = UDim2.fromOffset(8, 8)
			UIKit.paintFace(face, entry.key)
			text({
				Position = UDim2.fromOffset(62, 6),
				Size = UDim2.new(1, -170, 0, 26),
				Text = RockData.GetDisplayName(entry.key),
				TextColor3 = mutation and mutation.Color or WHITE,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			text({ Position = UDim2.fromOffset(62, 32), Size = UDim2.new(1, -170, 0, 20), Text = rarity.Name .. "  ·  you have " .. entry.count, TextColor3 = rarity.Color, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
			text({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.fromOffset(100, 28),
				Text = "+" .. UIKit.formatNumber(entry.income) .. "/s",
				TextColor3 = GOLD,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = row,
			})
			row.Activated:Connect(function()
				if busy or not pickingSlot then
					return
				end
				busy = true
				local ok = remotes.PlotPlace:InvokeServer(pickingSlot, entry.key)
				busy = false
				if ok then
					setOpen(false)
				end
			end)
			first = first or row
		end
		return first
	end

	remotes:WaitForChild("OpenSlotPicker").OnClientEvent:Connect(function(slotIndex)
		pickingSlot = slotIndex
		title.Text = "Pick a rock for slot " .. slotIndex
		local rocks = remotes.GetInventory:InvokeServer()
		local first = fill(rocks or {})
		setOpen(true)
		pickingSlot = slotIndex
		if first and UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
			GuiService.SelectedObject = first -- controller: start with the best rock selected
		end
	end)

	---------------------------------------------------------------- Mining animation
	local lastPhase = {}
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, rock in CollectionService:GetTagged("MinerRock") do
			local baseY = rock:GetAttribute("BaseY")
			local cycle = rock:GetAttribute("CycleTime")
			if baseY and cycle then
				local progress = ((t + rock.Position.X * 0.13 + rock.Position.Z * 0.07) / cycle) % 1
				-- quick hop up, then slam down
				local height = progress < 0.75 and math.sin(progress / 0.75 * math.pi) * 1.6 or 0
				local squish = progress >= 0.75 and (1 - (progress - 0.75) / 0.25) * 0.25 or 0
				local position = rock.Position
				local facing = rock.CFrame - position
				rock.CFrame = CFrame.new(position.X, baseY + height - squish, position.Z) * facing
				local phase = progress >= 0.75
				if phase and not lastPhase[rock] then
					local dust = rock:FindFirstChild("Dust")
					if dust then
						dust:Emit(6) -- thump! gold dust
					end
				end
				lastPhase[rock] = phase
			end
		end
	end)

	---------------------------------------------------------------- Plot / Spawn button
	local button = new("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.42, 228),
		Size = UDim2.fromOffset(210, 44),
		BackgroundColor3 = Color3.fromRGB(205, 140, 70),
		Font = FONT,
		Text = "My Plot",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = gui,
	}, { rounded(), outline(), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })

	local function nearMyPlot()
		local plot = findMyPlot()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local entrance = plot and plot:GetAttribute("Entrance")
		return root and entrance and (root.Position - entrance).Magnitude < 45
	end

	task.spawn(function()
		while true do
			button.Text = nearMyPlot() and "Go to Rollers" or "My Plot"
			task.wait(0.5)
		end
	end)

	button.Activated:Connect(function()
		if workspace:GetAttribute("RaceActive") then
			return -- stay put during the race
		end
		local character = player.Character
		if not (character and character:FindFirstChild("HumanoidRootPart")) then
			return
		end
		if nearMyPlot() then
			character:PivotTo(CFrame.lookAt(ROLLERS, ROLLERS + Vector3.new(0, 0, -1)))
			return
		end
		local plot = findMyPlot()
		local entrance = plot and plot:GetAttribute("Entrance")
		if entrance then
			character:PivotTo(CFrame.lookAt(entrance, entrance + Vector3.new(1, 0, 0)))
		end
	end)
end

return PlotClient
