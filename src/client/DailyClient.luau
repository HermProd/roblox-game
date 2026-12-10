-- Daily rewards screen: 7 days in a row, claim today's, and a countdown to the next one.
-- Pops up by itself when you join if there's a reward waiting. The "Daily" button on the left opens it too.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local DailyClient = {}

local player = Players.LocalPlayer

function DailyClient.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = new("ScreenGui", { Name = "Daily", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })

	-- Button on the left (under My Plot)
	local openButton = new("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.42, 280),
		Size = UDim2.fromOffset(150, 44),
		BackgroundColor3 = Color3.fromRGB(255, 120, 170),
		Font = FONT,
		Text = "Daily Reward",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = gui,
	}, { rounded(), outline(), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }) })
	local dot = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -2, 0, 4),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = Color3.fromRGB(240, 50, 50),
		Visible = false,
		ZIndex = 3,
		Parent = openButton,
	}, { rounded(UDim.new(0.5, 0)), outline(2) })
	text({ Size = UDim2.fromScale(1, 1), Text = "!", ZIndex = 4, Parent = dot })

	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(600, 360),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Visible = false,
		Parent = gui,
	}, {
		rounded(UDim.new(0, 18)),
		outline(4),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 130, 175), Color3.fromRGB(150, 60, 140)) }),
		new("UISizeConstraint", { MaxSize = Vector2.new(600, 360) }),
	})
	text({ Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -90, 0, 42), Text = "DAILY REWARDS", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local subtitle = text({ Position = UDim2.fromOffset(18, 54), Size = UDim2.new(1, -36, 0, 22), Text = "", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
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

	-- 7 day boxes in a row
	local row = new("Frame", {
		Position = UDim2.fromOffset(14, 88),
		Size = UDim2.new(1, -28, 0, 170),
		BackgroundTransparency = 1,
		Parent = panel,
	}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }) })
	local boxes = {}
	for i = 1, 7 do
		local box = new("Frame", {
			LayoutOrder = i,
			Size = UDim2.new(1 / 7, -6, 1, 0),
			BackgroundColor3 = Color3.fromRGB(90, 50, 110),
			Parent = row,
		}, { rounded(), new("UIStroke", { Thickness = 3, Color = Color3.fromRGB(40, 25, 55) }) })
		text({ Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.18), Text = "Day " .. i, Parent = box })
		local reward = text({
			Position = UDim2.fromScale(0.06, 0.24),
			Size = UDim2.fromScale(0.88, 0.5),
			Text = "",
			TextWrapped = true,
			TextColor3 = GOLD,
			Parent = box,
		})
		local mark = text({ Position = UDim2.fromScale(0.05, 0.76), Size = UDim2.fromScale(0.9, 0.2), Text = "", Parent = box })
		boxes[i] = { frame = box, reward = reward, mark = mark, stroke = box:FindFirstChildOfClass("UIStroke") }
	end

	local claim = new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(280, 56),
		BackgroundColor3 = Color3.fromRGB(90, 220, 120),
		Font = FONT,
		Text = "Claim!",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = panel,
	}, { rounded(), outline(3), new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }) })

	local info = nil
	local busy = false

	local function show(newInfo)
		info = newInfo
		if not info then
			return
		end
		dot.Visible = info.CanClaim
		subtitle.Text = info.CanClaim and "Come back every day to keep your streak going!" or "Miss a day and your streak starts over."
		for i, box in boxes do
			box.reward.Text = info.Rewards[i] or ""
			-- days already claimed in this round of 7
			local claimed = info.CanClaim and i < info.Day or (not info.CanClaim and i <= info.Streak)
			local isToday = info.CanClaim and i == info.Day
			local isTomorrow = not info.CanClaim and i == info.Day
			box.frame.BackgroundColor3 = isToday and Color3.fromRGB(255, 190, 60) or (claimed and Color3.fromRGB(70, 140, 90) or Color3.fromRGB(90, 50, 110))
			box.stroke.Color = (isToday or isTomorrow) and Color3.new(1, 1, 1) or Color3.fromRGB(40, 25, 55)
			box.mark.Text = claimed and "Claimed" or (isToday and "TODAY" or (isTomorrow and "Tomorrow" or ""))
		end
	end

	local function updateClaimButton()
		if not info then
			claim.Text = "..."
			return
		end
		if info.CanClaim then
			claim.Text = "Claim Day " .. info.Day .. "!"
			claim.BackgroundColor3 = Color3.fromRGB(90, 220, 120)
			claim.AutoButtonColor = true
		else
			local left = math.max(0, math.floor(info.NextClaimTime - workspace:GetServerTimeNow()))
			claim.Text = string.format("Next in %d:%02d:%02d", left // 3600, (left % 3600) // 60, left % 60)
			claim.BackgroundColor3 = Color3.fromRGB(120, 110, 130)
			claim.AutoButtonColor = false
			if left == 0 then
				task.spawn(function()
					show(remotes.GetDaily:InvokeServer()) -- a new day started
				end)
				info.NextClaimTime = math.huge
			end
		end
	end

	local function setOpen(open)
		panel.Visible = open
		if open then
			UIKit.MenuOpened("Daily")
			task.spawn(function()
				show(remotes.GetDaily:InvokeServer())
				updateClaimButton()
			end)
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	UIKit.RegisterMenu("Daily", function()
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
	ContextActionService:BindAction("CloseDaily", function(_, state)
		if state == Enum.UserInputState.Begin and panel.Visible then
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)

	claim.Activated:Connect(function()
		if busy or not info or not info.CanClaim then
			return
		end
		busy = true
		show(remotes.ClaimDaily:InvokeServer())
		busy = false
		updateClaimButton()
	end)

	task.spawn(function()
		while true do
			if panel.Visible then
				updateClaimButton()
			end
			task.wait(1)
		end
	end)

	-- On join: show the dot, and pop the screen open if today's reward is waiting
	task.spawn(function()
		task.wait(4)
		show(remotes.GetDaily:InvokeServer())
		if info and info.CanClaim then
			setOpen(true)
		end
	end)
end

return DailyClient
