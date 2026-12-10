-- The Admin menu: only admins see its button (the server sets the IsAdmin attribute, see
-- server/Admin.luau). Every button just sends an admin command, like typing it in chat,
-- so it works on Xbox where chat commands are hard to type.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local AdminUI = {}

local player = Players.LocalPlayer
local GREEN = Color3.fromRGB(80, 200, 90)
local BLUE = Color3.fromRGB(60, 150, 255)
local PURPLE = Color3.fromRGB(150, 100, 230)
local RED = Color3.fromRGB(225, 75, 70)
local GRAY = Color3.fromRGB(110, 110, 130)

local function build()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = new("ScreenGui", { Name = "Admin", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
	local openButton = UIKit.dockButton("Admin", "🔧", Color3.fromRGB(90, 90, 110), 10)

	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.94, 0, 0.9, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 18)), outline(4), new("UISizeConstraint", { MaxSize = Vector2.new(640, 470) }) })
	local title = text({ Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -90, 0, 42), Text = "ADMIN", Parent = panel })
	local close = new("TextButton", { Size = UDim2.fromOffset(40, 40), Font = FONT, Text = "X", TextScaled = true, Parent = panel }, { rounded(), outline(2) })
	UIKit.skinPanel(panel, { title = title, close = close, color = Color3.fromRGB(90, 90, 120), icon = "🔧" })

	local body = new("ScrollingFrame", {
		Position = UDim2.fromOffset(14, 66),
		Size = UDim2.new(1, -28, 1, -80),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Selectable = false,
		Parent = panel,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local order = 0
	local function row(label)
		order += 1
		local frame = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, -10, 0, 46), BackgroundTransparency = 1, Parent = body })
		text({ Size = UDim2.new(0.22, 0, 1, -10), Position = UDim2.fromOffset(0, 5), Text = label, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
		local buttons = new("Frame", { Position = UDim2.fromScale(0.23, 0), Size = UDim2.fromScale(0.77, 1), BackgroundTransparency = 1, Parent = frame }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		return buttons
	end
	local function button(parent, label, color, widthScale, onClick)
		local b = new("TextButton", {
			Size = UDim2.new(widthScale, -6, 1, 0),
			BackgroundColor3 = color,
			Font = FONT,
			Text = label,
			TextColor3 = WHITE,
			TextScaled = true,
			Parent = parent,
		}, { rounded(UDim.new(0, 10)), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }) })
		b.Activated:Connect(onClick)
		return b
	end
	local function send(command)
		task.spawn(function()
			remotes.AdminCommand:InvokeServer(command)
		end)
	end

	-- Who the buttons affect: Me, anyone in the server, or All
	local targetIndex = 1
	local function targets()
		local list = { { label = "Me", arg = "me" } }
		for _, p in Players:GetPlayers() do
			if p ~= player then
				table.insert(list, { label = p.DisplayName, arg = p.Name })
			end
		end
		table.insert(list, { label = "Everyone", arg = "all" })
		return list
	end
	local function target()
		local list = targets()
		targetIndex = (targetIndex - 1) % #list + 1
		return list[targetIndex]
	end
	local targetRow = row("Player")
	local targetLabel
	button(targetRow, "<", GRAY, 0.15, function()
		targetIndex -= 1
		targetLabel.Text = target().label
	end)
	targetLabel = text({ Size = UDim2.new(0.5, -6, 1, 0), Text = "Me", Parent = targetRow })
	button(targetRow, ">", GRAY, 0.15, function()
		targetIndex += 1
		targetLabel.Text = target().label
	end)
	Players.PlayerRemoving:Connect(function()
		targetIndex = 1
		targetLabel.Text = "Me"
	end)

	-- Coins
	local coinRow = row("Coins")
	for _, amount in { { "+1K", 1e3 }, { "+100K", 1e5 }, { "+10M", 1e7 }, { "+1B", 1e9 }, { "+1T", 1e12 } } do
		button(coinRow, amount[1], GREEN, 0.2, function()
			send(string.format("/coins %s %d", target().arg, amount[2]))
		end)
	end

	-- 10 free rolls on any Rock Roller
	local rollRow = row("10 Rolls")
	for index, roller in Config.Rollers do
		button(rollRow, (string.gsub(roller.Name, " Roller", "")), roller.Color or BLUE, 1 / #Config.Rollers, function()
			send(string.format("/roll %s %d 10", target().arg, index))
		end)
	end

	-- Give a rock or pet by name (or run any command)
	local nameRow = row("Name")
	local box = new("TextBox", {
		Size = UDim2.new(1, -6, 1, 0),
		BackgroundColor3 = Color3.fromRGB(25, 25, 35),
		Font = FONT,
		PlaceholderText = "rock or pet name, e.g. cosmic dragon",
		PlaceholderColor3 = Color3.fromRGB(150, 150, 170),
		Text = "",
		TextColor3 = WHITE,
		TextScaled = true,
		ClearTextOnFocus = false,
		Parent = nameRow,
	}, { rounded(UDim.new(0, 10)), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
	local giveRow = row("Give")
	button(giveRow, "Give Rock", BLUE, 0.34, function()
		send("/rock " .. target().arg .. " " .. box.Text)
	end)
	button(giveRow, "Give Pet", Color3.fromRGB(255, 130, 200), 0.33, function()
		send("/pet " .. target().arg .. " " .. box.Text)
	end)
	button(giveRow, "Run Command", PURPLE, 0.33, function()
		local command = box.Text
		if not string.match(command, "^%s*[/!]") then
			command = "/" .. command
		end
		send(command)
	end)
	text({
		LayoutOrder = 99,
		Size = UDim2.new(1, -10, 0, 22),
		Text = "Run Command: type any command in the box, like \"coins me 500\"",
		TextColor3 = Color3.fromRGB(190, 190, 210),
		Parent = body,
	})

	-- Reset: press twice to be sure
	local resetRow = row("Reset")
	local armed = false
	local resetButton
	resetButton = button(resetRow, "Reset ALL progress", RED, 1, function()
		local t = target()
		if t.arg == "all" then
			resetButton.Text = "Pick one player first"
			task.delay(2, function()
				resetButton.Text = "Reset ALL progress"
			end)
			return
		end
		if not armed then
			armed = true
			resetButton.Text = "Press again to wipe " .. t.label .. "!"
			task.delay(3, function()
				armed = false
				resetButton.Text = "Reset ALL progress"
			end)
			return
		end
		armed = false
		send("/reset " .. t.arg)
	end)

	local function setOpen(open)
		panel.Visible = open
		if open then
			UIKit.MenuOpened("Admin")
			targetLabel.Text = target().label
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	UIKit.RegisterMenu("Admin", function()
		if panel.Visible then
			setOpen(false)
		end
	end)
	openButton.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	ContextActionService:BindAction("CloseAdmin", function(_, state)
		if state == Enum.UserInputState.Begin and panel.Visible then
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)
end

function AdminUI.Start()
	task.spawn(function()
		if not player:GetAttribute("IsAdmin") then
			player:GetAttributeChangedSignal("IsAdmin"):Wait()
		end
		build()
	end)
end

return AdminUI
