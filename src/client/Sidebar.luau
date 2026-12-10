-- The closeable sidebar on the right: daily quests, the all-3 bonus, and playtime gifts.
-- Open/close with the Quests button, F on keyboard, or LB on a controller.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local Sidebar = {}

local PANEL_COLOR = Color3.fromRGB(60, 55, 90)
local CARD_COLOR = Color3.fromRGB(85, 80, 120)
local GREEN = Color3.fromRGB(90, 220, 120)
local MUTED = Color3.fromRGB(175, 170, 195)

local function formatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	if seconds >= 3600 then
		return string.format("%dh %02dm", seconds // 3600, (seconds % 3600) // 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function Sidebar.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local state = nil
	local claiming = false
	local openedWithGamepad = false

	local gui = new("ScreenGui", { Name = "Sidebar", ResetOnSpawn = false, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })

	-- The tab you click to open it
	local toggle = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(130, 48),
		BackgroundColor3 = Color3.fromRGB(255, 150, 60),
		Font = FONT,
		Text = "Quests",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = gui,
	}, { rounded(), outline(), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })
	local badge = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = Color3.fromRGB(235, 60, 70),
		Font = FONT,
		Text = "",
		TextColor3 = WHITE,
		TextScaled = true,
		Visible = false,
		Parent = toggle,
	}, { rounded(UDim.new(0.5, 0)), outline(2) })

	local panel = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 320, 0.8, 0),
		BackgroundColor3 = PANEL_COLOR,
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4), new("UISizeConstraint", { MaxSize = Vector2.new(320, 560) }) })
	text({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -70, 0, 32), Text = "Quests & Gifts", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = Color3.fromRGB(230, 80, 80),
		Font = FONT,
		Text = "X",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = panel,
	}, { rounded(), outline(2) })
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 50),
		Size = UDim2.new(1, -20, 1, -60),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local timers = {} -- labels that count down, updated every half second
	local order = 0

	local function nextOrder()
		order += 1
		return order
	end

	local function sectionTitle(title)
		local holder = new("Frame", { LayoutOrder = nextOrder(), Size = UDim2.new(1, -8, 0, 28), BackgroundTransparency = 1, Parent = list })
		text({ Size = UDim2.new(0.55, 0, 1, 0), Text = title, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = holder })
		return text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0.15), Size = UDim2.new(0.45, 0, 0.7, 0), Text = "", TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right, Parent = holder })
	end

	local function card(height)
		return new("Frame", { LayoutOrder = nextOrder(), Size = UDim2.new(1, -8, 0, height), BackgroundColor3 = CARD_COLOR, Parent = list }, { rounded() })
	end

	local function claimButton(parent, kind, index)
		local button = new("TextButton", {
			Name = "ClaimButton",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(80, 36),
			BackgroundColor3 = GREEN,
			Font = FONT,
			Text = "Claim!",
			TextColor3 = WHITE,
			TextScaled = true,
			Parent = parent,
		}, { rounded(), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
		button.Activated:Connect(function()
			if claiming then
				return
			end
			claiming = true
			button.Text = "..."
			remotes.Claim:InvokeServer(kind, index)
			claiming = false
		end)
		return button
	end

	local function statusLabel(parent, message, color)
		return text({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(84, 22),
			Text = message,
			TextColor3 = color or MUTED,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = parent,
		})
	end

	local function selectFirstClaim()
		if not (openedWithGamepad and panel.Visible) then
			return
		end
		for _, child in list:GetDescendants() do
			if child.Name == "ClaimButton" then
				GuiService.SelectedObject = child
				return
			end
		end
		GuiService.SelectedObject = close
	end

	local function render()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(timers)
		order = 0
		if not state then
			return
		end

		-- Daily quests
		local resetLabel = sectionTitle("Daily Quests")
		table.insert(timers, function(now)
			resetLabel.Text = "New in " .. formatTime(state.ResetAt - now)
			if now >= state.ResetAt then
				task.spawn(function()
					state = remotes.GetSidebar:InvokeServer()
					render()
				end)
				return true -- stop updating this label
			end
		end)

		local allClaimed = true
		for i, quest in state.Quests do
			local done = quest.Progress >= quest.Goal
			allClaimed = allClaimed and quest.Claimed
			local c = card(76)
			text({ Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -110, 0, 24), Text = quest.Text, TextXAlignment = Enum.TextXAlignment.Left, Parent = c })
			local bar = new("Frame", { Position = UDim2.fromOffset(10, 36), Size = UDim2.new(1, -110, 0, 14), BackgroundColor3 = Color3.fromRGB(45, 40, 70), Parent = c }, { rounded(UDim.new(0.5, 0)) })
			new("Frame", { Size = UDim2.fromScale(quest.Progress / quest.Goal, 1), BackgroundColor3 = done and GREEN or GOLD, Parent = bar }, { rounded(UDim.new(0.5, 0)) })
			text({
				Position = UDim2.fromOffset(10, 52),
				Size = UDim2.new(1, -110, 0, 18),
				Text = quest.Progress .. " / " .. quest.Goal .. "   " .. quest.Reward,
				TextColor3 = MUTED,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = c,
			})
			if quest.Claimed then
				statusLabel(c, "Done!", GREEN)
			elseif done then
				claimButton(c, "Quest", i)
			end
		end

		local bonus = card(60)
		text({ Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -110, 0, 22), Text = "Finish all 3 quests:", TextXAlignment = Enum.TextXAlignment.Left, Parent = bonus })
		text({ Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -110, 0, 22), Text = state.BonusReward, TextColor3 = Color3.fromRGB(200, 140, 255), TextXAlignment = Enum.TextXAlignment.Left, Parent = bonus })
		if state.BonusClaimed then
			statusLabel(bonus, "Done!", GREEN)
		elseif allClaimed then
			claimButton(bonus, "Bonus", 1)
		else
			statusLabel(bonus, "Locked")
		end

		-- Playtime gifts
		sectionTitle("Playtime Gifts")
		for i, gift in state.Gifts do
			local c = card(50)
			text({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -110, 1, 0), Text = gift.Reward, TextXAlignment = Enum.TextXAlignment.Left, Parent = c })
			if gift.Claimed then
				statusLabel(c, "Claimed", GREEN)
			else
				local waiting = statusLabel(c, "")
				local shownButton = false
				table.insert(timers, function(now)
					if now >= gift.UnlockAt then
						if not shownButton then
							shownButton = true
							waiting:Destroy()
							claimButton(c, "Gift", i)
							selectFirstClaim()
						end
						return true
					end
					waiting.Text = formatTime(gift.UnlockAt - now)
				end)
			end
		end

		selectFirstClaim()
	end

	-- Red number on the tab: how many rewards are ready
	local function readyCount(now)
		if not state then
			return 0
		end
		local count, allClaimed = 0, true
		for _, quest in state.Quests do
			if not quest.Claimed and quest.Progress >= quest.Goal then
				count += 1
			end
			allClaimed = allClaimed and quest.Claimed
		end
		if allClaimed and not state.BonusClaimed then
			count += 1
		end
		for _, gift in state.Gifts do
			if not gift.Claimed and now >= gift.UnlockAt then
				count += 1
			end
		end
		return count
	end

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.5 then
			return
		end
		elapsed = 0
		local now = workspace:GetServerTimeNow()
		for i = #timers, 1, -1 do
			if timers[i](now) then
				table.remove(timers, i)
			end
		end
		local ready = readyCount(now)
		badge.Visible = ready > 0
		badge.Text = tostring(ready)
	end)

	local function setOpen(open, fromGamepad)
		panel.Visible = open
		toggle.Visible = not open
		openedWithGamepad = open and fromGamepad or false
		if open then
			selectFirstClaim()
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	toggle.Activated:Connect(function()
		setOpen(true, false)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	ContextActionService:BindAction("ToggleSidebar", function(_, inputState, input)
		if inputState ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		setOpen(not panel.Visible, input.KeyCode == Enum.KeyCode.ButtonL1)
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonL1)

	ContextActionService:BindAction("CloseSidebar", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and panel.Visible then
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)

	local function refreshHint()
		toggle.Text = UserInputService.GamepadEnabled and "Quests (LB)" or "Quests (F)"
	end
	UserInputService.GamepadConnected:Connect(refreshHint)
	UserInputService.GamepadDisconnected:Connect(refreshHint)
	refreshHint()

	remotes:WaitForChild("SidebarUpdate").OnClientEvent:Connect(function(newState)
		state = newState
		render()
	end)
	task.spawn(function()
		local first = remotes:WaitForChild("GetSidebar"):InvokeServer()
		if first and not state then
			state = first
			render()
		end
	end)
end

return Sidebar
