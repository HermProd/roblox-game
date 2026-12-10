-- The Visit menu: every plot in the server, with buttons to go there and to like it.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(script.Parent.UIKit)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local VisitUI = {}

local player = Players.LocalPlayer
local rgb = Color3.fromRGB

local function smallButton(parent, label, color, position)
	return new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = position,
		Size = UDim2.fromOffset(90, 38),
		BackgroundColor3 = color,
		Font = FONT,
		Text = label,
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = parent,
	}, { rounded(UDim.new(0, 10)), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
end

function VisitUI.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = new("ScreenGui", { Name = "Visit", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })

	local openButton = new("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 230, 0.42, 228),
		Size = UDim2.fromOffset(90, 44),
		BackgroundColor3 = rgb(80, 170, 255),
		Font = FONT,
		Text = "Visit",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = gui,
	}, { rounded(), outline(), new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }) })

	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.9, 0, 0.8, 0),
		BackgroundColor3 = WHITE,
		Visible = false,
		Parent = gui,
	}, {
		rounded(UDim.new(0, 18)),
		outline(4),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(70, 150, 230), rgb(35, 70, 130)) }),
		new("UISizeConstraint", { MaxSize = Vector2.new(520, 440) }),
	})
	text({ Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -90, 0, 38), Text = "VISIT PLOTS", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	text({ Position = UDim2.fromOffset(18, 46), Size = UDim2.new(1, -36, 0, 20), Text = "Check out other plots and like your favorites (once a day each)!", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(42, 42),
		BackgroundColor3 = rgb(230, 80, 80),
		Font = FONT,
		Text = "X",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = panel,
	}, { rounded(), outline(2) })
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 74),
		Size = UDim2.new(1, -24, 1, -86),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local setOpen

	local function visit(plot)
		local character = player.Character
		local entrance = plot:GetAttribute("Entrance")
		local plotCFrame = plot:GetAttribute("PlotCFrame")
		if not (character and character:FindFirstChild("HumanoidRootPart") and entrance and plotCFrame) or workspace:GetAttribute("RaceActive") then
			return
		end
		-- stand just outside the entrance, looking in
		local back = (entrance - Vector3.new(plotCFrame.Position.X, entrance.Y, plotCFrame.Position.Z)).Unit
		local outside = entrance + back * 8
		character:PivotTo(CFrame.lookAt(outside, Vector3.new(plotCFrame.Position.X, outside.Y, plotCFrame.Position.Z)))
		setOpen(false)
	end

	local function fill()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local plots = {}
		local folder = workspace:FindFirstChild("Plots")
		for _, plot in folder and folder:GetChildren() or {} do
			local owner = Players:GetPlayerByUserId(plot:GetAttribute("OwnerUserId") or 0)
			if owner then
				table.insert(plots, { plot = plot, owner = owner, likes = plot:GetAttribute("Likes") or 0 })
			end
		end
		table.sort(plots, function(a, b)
			return a.likes > b.likes
		end)
		for i, entry in plots do
			local mine = entry.owner == player
			local row = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, -10, 0, 60), BackgroundColor3 = mine and rgb(70, 120, 90) or rgb(50, 95, 160), Parent = list }, { rounded(), outline(2) })
			text({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -230, 0, 26), Text = entry.owner.DisplayName .. (mine and " (you)" or ""), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
			text({
				Position = UDim2.fromOffset(12, 32),
				Size = UDim2.new(1, -230, 0, 20),
				Text = "👍 " .. UIKit.formatNumber(entry.likes) .. "  ·  Lv " .. (entry.plot:GetAttribute("PlotLevel") or 1) .. "  ·  " .. (entry.plot:GetAttribute("Theme") or "Classic Mine"),
				TextColor3 = GOLD,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			smallButton(row, "Visit", rgb(90, 200, 100), UDim2.new(1, mine and -10 or -106, 0.5, 0)).Activated:Connect(function()
				visit(entry.plot)
			end)
			if not mine then
				smallButton(row, "Like 👍", rgb(255, 140, 60), UDim2.new(1, -10, 0.5, 0)).Activated:Connect(function()
					remotes.Customize:InvokeServer("Like", entry.owner.UserId)
					task.wait(0.2)
					if panel.Visible then
						fill()
					end
				end)
			end
		end
	end

	setOpen = function(open)
		panel.Visible = open
		if open then
			UIKit.MenuOpened("Visit")
			fill()
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	UIKit.RegisterMenu("Visit", function()
		setOpen(false)
	end)
	openButton.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	ContextActionService:BindAction("CloseVisit", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and panel.Visible then
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)
end

return VisitUI
