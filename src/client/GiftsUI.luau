-- Playtime gifts panel: gifts unlock after 5, 15, 30 and 60 minutes in the game.
-- Open with the Gifts button (or LT on a controller). The button shows a red number when gifts are ready.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local GiftsUI = {}

local GREEN = Color3.fromRGB(90, 220, 120)
local MUTED = Color3.fromRGB(175, 170, 195)

local function formatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function GiftsUI.Start(button)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gifts = nil
	local claiming = false
	local openedWithGamepad = false

	local badge = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = Color3.fromRGB(235, 60, 70),
		Font = FONT,
		Text = "",
		TextColor3 = WHITE,
		TextScaled = true,
		Visible = false,
		ZIndex = 5,
		Parent = button,
	}, { rounded(UDim.new(0.5, 0)), outline(2) })

	local gui = new("ScreenGui", { Name = "Gifts", ResetOnSpawn = false, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(380, 330),
		BackgroundColor3 = Color3.fromRGB(95, 60, 110),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4) })
	local windowTitle = text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "Playtime Gifts", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	text({ Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -80, 0, 18), Text = "Keep playing to unlock gifts!", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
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
	UIKit.skinPanel(panel, { title = windowTitle, close = close, color = Color3.fromRGB(200, 100, 230), icon = "🎁" })
	local list = new("Frame", {
		Position = UDim2.fromOffset(12, 70),
		Size = UDim2.new(1, -24, 1, -82),
		BackgroundTransparency = 1,
		Parent = panel,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local timers = {}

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

	local function claimButton(parent, index)
		local claim = new("TextButton", {
			Name = "ClaimButton",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(90, 38),
			BackgroundColor3 = GREEN,
			Font = FONT,
			Text = "Claim!",
			TextColor3 = WHITE,
			TextScaled = true,
			Parent = parent,
		}, { rounded(), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
		claim.Activated:Connect(function()
			if claiming then
				return
			end
			claiming = true
			claim.Text = "..."
			remotes.Claim:InvokeServer("Gift", index)
			claiming = false
		end)
	end

	local function render()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(timers)
		if not gifts then
			return
		end
		for i, gift in gifts do
			local card = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = Color3.fromRGB(125, 85, 140), Parent = list }, { rounded() })
			text({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -120, 1, 0), Text = gift.Reward, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
			if gift.Claimed then
				text({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(90, 22), Text = "Claimed", TextColor3 = GREEN, Parent = card })
			else
				local waiting = text({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(90, 22), Text = "", TextColor3 = MUTED, Parent = card })
				local shown = false
				table.insert(timers, function(now)
					if now >= gift.UnlockAt then
						if not shown then
							shown = true
							waiting:Destroy()
							claimButton(card, i)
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
		local ready = 0
		for _, gift in gifts or {} do
			if not gift.Claimed and now >= gift.UnlockAt then
				ready += 1
			end
		end
		badge.Visible = ready > 0
		badge.Text = tostring(ready)
	end)

	local function setOpen(open, fromGamepad)
		panel.Visible = open
		openedWithGamepad = open and fromGamepad or false
		if open then
			UIKit.MenuOpened("Gifts")
			selectFirstClaim()
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	UIKit.RegisterMenu("Gifts", function()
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
	ContextActionService:BindAction("ToggleGifts", function(_, inputState)
		if inputState ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		setOpen(not panel.Visible, true)
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.ButtonL2)
	ContextActionService:BindAction("CloseGifts", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and panel.Visible then
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)

	remotes:WaitForChild("SidebarUpdate").OnClientEvent:Connect(function(state)
		gifts = state.Gifts
		render()
	end)
	task.spawn(function()
		local state = remotes:WaitForChild("GetSidebar"):InvokeServer()
		if state and not gifts then
			gifts = state.Gifts
			render()
		end
	end)
end

return GiftsUI
