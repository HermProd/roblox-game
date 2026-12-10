-- Your plot, on your screen:
--  * Only the prompts on YOUR plot show up (so you don't see buttons on other people's plots).
--  * The rock picker that opens when you use an empty mine slot.
--  * Rocks in mine slots swing their pickaxes: sparks fly, and gold nuggets hop into the minecart
--    (faster with more Mining Speed).
--  * The "My Plot" button teleports you to your plot, and "Go to Rollers" back to the middle.
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local RockData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RockData"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Customize = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Customize"))
local ROLLERS = Config.HubCenter + Vector3.new(0, 5, 48) -- the south edge of the plaza in the middle
local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local PlotClient = {}

local player = Players.LocalPlayer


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
			-- the Like button only shows on other people's plots
			for _, prompt in CollectionService:GetTagged("LikePrompt") do
				local plot = plotOf(prompt)
				local owner = plot and plot:GetAttribute("OwnerUserId") or 0
				prompt.Enabled = owner ~= 0 and owner ~= player.UserId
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
	-- A little gold nugget that flies in an arc from a rock into its plot's minecart (only on your screen).
	-- Its look depends on the plot's Nugget skin (shared/Customize.luau).
	local GEM_COLORS = { Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 110, 200), Color3.fromRGB(170, 110, 255), Color3.fromRGB(110, 255, 160) }
	local function flyNugget(from, to, style)
		local skin = Customize.NuggetById[style or "Gold"] or Customize.Nuggets[1]
		local nugget = Instance.new("Part")
		nugget.Name = "Nugget"
		nugget.Shape = Enum.PartType.Ball
		nugget.Size = Vector3.new(0.7, 0.7, 0.7)
		nugget.Color = skin.Color
		nugget.Material = Enum.Material.Neon
		local spin = 0
		if skin.Shape == "Coin" then
			nugget.Shape = Enum.PartType.Cylinder
			nugget.Size = Vector3.new(0.15, 0.9, 0.9)
			nugget.Material = Enum.Material.Foil
			spin = 12
		elseif skin.Shape == "Gem" then
			nugget.Shape = Enum.PartType.Block
			nugget.Size = Vector3.new(0.55, 0.55, 0.55)
			nugget.Color = GEM_COLORS[math.random(1, #GEM_COLORS)]
			spin = 6
		elseif skin.Shape == "Star" then
			nugget.Size = Vector3.new(0.5, 0.5, 0.5)
			local sparkle = Instance.new("ParticleEmitter")
			sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			sparkle.Color = ColorSequence.new(skin.Color)
			sparkle.Size = NumberSequence.new(0.5, 0)
			sparkle.Lifetime = NumberRange.new(0.3, 0.5)
			sparkle.Rate = 40
			sparkle.Speed = NumberRange.new(0.5, 1)
			sparkle.LightEmission = 1
			sparkle.Parent = nugget
		end
		nugget.Anchored = true
		nugget.CanCollide = false
		nugget.CanQuery = false
		nugget.CanTouch = false
		nugget.CastShadow = false
		nugget.Position = from
		nugget.Parent = workspace
		local start = os.clock()
		local duration = 0.7
		local peak = math.max(from.Y, to.Y) + 5
		local connection
		connection = RunService.RenderStepped:Connect(function()
			local a = math.min((os.clock() - start) / duration, 1)
			local flat = from:Lerp(to, a)
			-- up and over: a simple curve through the peak
			local y = (1 - a) * (1 - a) * from.Y + 2 * (1 - a) * a * peak + a * a * to.Y
			nugget.CFrame = CFrame.new(flat.X, y, flat.Z) * CFrame.Angles(0, a * spin, a * spin * 0.5)
			if a >= 1 then
				connection:Disconnect()
				nugget:Destroy()
			end
		end)
	end

	local lastPhase = {}
	local strikes = {}
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, rock in CollectionService:GetTagged("MinerRock") do
			local base = rock:GetAttribute("BaseCFrame")
			local cycle = rock:GetAttribute("CycleTime")
			if base and cycle then
				local offset = base.Position.X * 0.13 + base.Position.Z * 0.07 -- so they don't all swing in sync
				local progress = ((t + offset) / cycle) % 1
				-- lean back slowly (wind up), then chop forward fast, then recover
				local pitch
				if progress < 0.6 then
					pitch = math.sin(progress / 0.6 * math.pi / 2) * 0.35
				elseif progress < 0.72 then
					pitch = 0.35 - (progress - 0.6) / 0.12 * 0.85
				else
					pitch = -0.5 + (progress - 0.72) / 0.28 * 0.5
				end
				local hop = progress < 0.6 and math.sin(progress / 0.6 * math.pi) * 0.3 or 0
				rock.CFrame = base * CFrame.new(0, hop, 0) * CFrame.Angles(pitch, 0, 0)
				local phase = progress >= 0.72
				if phase and not lastPhase[rock] then
					-- CLINK! the pickaxe hits the ore
					local tip = rock:FindFirstChild("PickTip")
					local sparks = tip and tip:FindFirstChild("Sparks")
					if sparks then
						sparks:Emit(10)
					end
					strikes[rock] = (strikes[rock] or 0) + 1
					local plot = rock.Parent
					local cart = plot and plot:GetAttribute("CartPosition")
					if cart and tip and strikes[rock] % 3 == 0 then
						flyNugget(tip.WorldPosition, cart, plot:GetAttribute("Nugget"))
					end
				end
				lastPhase[rock] = phase
			end
		end
	end)
	-- Rainbow minecarts slowly cycle through every color
	task.spawn(function()
		while true do
			local color = Color3.fromHSV((os.clock() * 0.15) % 1, 0.75, 1)
			for _, p in CollectionService:GetTagged("RainbowPart") do
				p.Color = color
			end
			task.wait(0.05)
		end
	end)

	CollectionService:GetInstanceRemovedSignal("MinerRock"):Connect(function(rock)
		lastPhase[rock] = nil
		strikes[rock] = nil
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
		local plotCFrame = plot and plot:GetAttribute("PlotCFrame")
		if not (root and plotCFrame) then
			return false
		end
		-- standing on (or right next to) your plot
		local offset = plotCFrame:PointToObjectSpace(root.Position)
		local reach = Customize.PlotSize / 2 + 8
		return math.abs(offset.X) < reach and math.abs(offset.Z) < reach
	end

	-- Roller names show through walls, so hide them while you're out at the plots
	local function awayFromRollers()
		local camera = workspace.CurrentCamera
		if not camera then
			return false
		end
		local offset = camera.Focus.Position - Config.HubCenter
		return Vector3.new(offset.X, 0, offset.Z).Magnitude > 80
	end

	task.spawn(function()
		while true do
			local hideNames = awayFromRollers()
			for _, nameTag in CollectionService:GetTagged("RollerName") do
				nameTag.Enabled = not hideNames
			end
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
			character:PivotTo(CFrame.lookAt(ROLLERS, Vector3.new(Config.HubCenter.X, ROLLERS.Y, Config.HubCenter.Z)))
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
