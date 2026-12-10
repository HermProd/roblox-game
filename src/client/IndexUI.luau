-- The Index: every rock in Normal, Golden and Rainbow, plus a Pets page with every pet from
-- both Pet Rollers. Things you've never had show as "?". Each complete rock row gives a
-- permanent coin bonus.
-- Open with the Index button, G on keyboard, or RB on a controller.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RockData = require(Shared:WaitForChild("RockData"))
local Config = require(Shared:WaitForChild("Config"))
local PetData = require(Shared:WaitForChild("PetData"))
local UIKit = require(script.Parent.UIKit)
local PetView = require(script.Parent.PetView)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local IndexUI = {}

local discovered = {}
local render = nil

function IndexUI.SetDiscovered(newDiscovered)
	discovered = newDiscovered or {}
	if render then
		render()
	end
end

function IndexUI.Start(button)
	local currentVariant = "Normal"
	local openedWithGamepad = false

	local gui = new("ScreenGui", { Name = "RockIndex", ResetOnSpawn = false, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 540, 0.85, 0),
		BackgroundColor3 = Color3.fromRGB(55, 70, 100),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4), new("UISizeConstraint", { MaxSize = Vector2.new(540, 560) }) })
	local windowTitle = text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "Index", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local bonusLabel = text({ Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -80, 0, 20), Text = "", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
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
	UIKit.skinPanel(panel, { title = windowTitle, close = close, color = Color3.fromRGB(60, 150, 255), icon = "📖" })

	-- Tabs
	local tabs = {}
	local tabColors = { Normal = Color3.fromRGB(120, 110, 200), Golden = Color3.fromRGB(230, 175, 40), Rainbow = Color3.fromRGB(235, 100, 200), Pets = Color3.fromRGB(255, 130, 200) }
	local tabNames = table.clone(RockData.IndexVariants)
	table.insert(tabNames, "Pets")
	for i, variant in tabNames do
		tabs[variant] = new("TextButton", {
			Position = UDim2.new((i - 1) / #tabNames, i == 1 and 16 or 6, 0, 70),
			Size = UDim2.new(1 / #tabNames, -16, 0, 36),
			BackgroundColor3 = tabColors[variant],
			Font = FONT,
			Text = variant,
			TextColor3 = WHITE,
			TextScaled = true,
			Parent = panel,
		}, { rounded(), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
	end

	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 116),
		Size = UDim2.new(1, -24, 1, -128),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local petsSeen = {}

	-- the Pets page: one box per roller and rarity
	local function renderPets()
		local found = 0
		for _ in petsSeen do
			found += 1
		end
		bonusLabel.Text = "Pets found: " .. found .. " / " .. #PetData.Pets .. "   ·   Roll them at the Pet Rollers"
		local order = 0
		for rollerIndex, roller in PetData.Rollers do
			order += 1
			text({ LayoutOrder = order, Size = UDim2.new(1, -10, 0, 30), Text = roller.Name, TextColor3 = roller.Color, Parent = list })
			for _, rarity in PetData.Rarities do
				order += 1
				local box = new("Frame", {
					LayoutOrder = order,
					Size = UDim2.new(1, -10, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Color3.fromRGB(75, 90, 125),
					Selectable = true,
					Parent = list,
				}, { rounded(), new("UIStroke", { Thickness = 2, Color = rarity.Color }) })
				text({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.6, 0, 0, 24), Text = rarity.Name .. "  (" .. (roller.Weights[rarity.Name] or 0) .. "%)", TextColor3 = rarity.Color, TextXAlignment = Enum.TextXAlignment.Left, Parent = box })
				local cells = new("Frame", { Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = box }, {
					new("UIGridLayout", { CellSize = UDim2.fromOffset(100, 104), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
					new("UIPadding", { PaddingBottom = UDim.new(0, 8) }),
				})
				for i, pet in PetData.Pets do
					if pet.Roller == rollerIndex and pet.Rarity == rarity.Name then
						local seen = petsSeen[pet.Id] == true
						local cell = new("Frame", { LayoutOrder = i, BackgroundTransparency = 1, Selectable = true, Parent = cells })
						if seen then
							PetView.Make(pet.Id, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(64, 64), Parent = cell }, false)
						else
							new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = Color3.fromRGB(40, 40, 55), Parent = cell }, {
								new("UICorner", { CornerRadius = UDim.new(1, 0) }),
							})
							text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(56, 56), Text = "?", TextColor3 = Color3.fromRGB(150, 150, 170), Parent = cell })
						end
						text({ Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 20), Text = seen and pet.Name or "???", TextColor3 = seen and WHITE or Color3.fromRGB(150, 150, 170), Parent = cell })
						text({ Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 0, 18), Text = PetData.BoostText(pet.Id), TextColor3 = GOLD, Parent = cell })
					end
				end
			end
		end
	end

	render = function()
		for variant, tab in tabs do
			local stroke = tab:FindFirstChildOfClass("UIStroke")
			stroke.Color = variant == currentVariant and WHITE or UIKit.DARK
			stroke.Thickness = variant == currentVariant and 4 or 2
		end

		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end

		if currentVariant == "Pets" then
			renderPets()
			return
		end
		local bonus, complete = RockData.GetIndexBonus(discovered, Config.IndexBonusPerRow)
		bonusLabel.Text = "Index bonus: +" .. bonus .. "% coins  (each full row = +" .. Config.IndexBonusPerRow .. "%)"

		for order, rarity in RockData.Rarities do
			local rowDone = complete[currentVariant .. ":" .. rarity.Name]
			local row = new("Frame", {
				LayoutOrder = order,
				Size = UDim2.new(1, -10, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y, -- grows to fit however many rows of rocks it has
				BackgroundColor3 = Color3.fromRGB(75, 90, 125),
				Selectable = true,
				Parent = list,
			}, { rounded(), new("UIStroke", { Thickness = rowDone and 3 or 2, Color = rowDone and GOLD or rarity.Color }) })
			text({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.6, 0, 0, 24), Text = rarity.Name, TextColor3 = rarity.Color, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
			text({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -12, 0, 8),
				Size = UDim2.new(0.4, 0, 0, 20),
				Text = rowDone and ("Complete! +" .. Config.IndexBonusPerRow .. "%") or "",
				TextColor3 = GOLD,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = row,
			})

			-- the rocks wrap onto more lines instead of running off the side, so every one is visible
			local cells = new("Frame", { Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = row }, {
				new("UIGridLayout", { CellSize = UDim2.fromOffset(100, 84), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
				new("UIPadding", { PaddingBottom = UDim.new(0, 8) }),
			})
			for i, rock in RockData.Rocks do
				if rock.Rarity == rarity.Name then
					local key = RockData.MakeKey(rock.Id, currentVariant ~= "Normal" and currentVariant or nil)
					local found = discovered[key] == true
					local cell = new("Frame", { LayoutOrder = i, Size = UDim2.fromOffset(100, 84), BackgroundTransparency = 1, Selectable = true, Parent = cells })
					local face = UIKit.rockFace(56, cell)
					face.AnchorPoint = Vector2.new(0.5, 0)
					face.Position = UDim2.new(0.5, 0, 0, 0)
					if found then
						UIKit.paintFace(face, key)
					else
						face.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
						for _, bit in face:GetChildren() do
							if bit:IsA("Frame") then
								bit.Visible = false
							end
						end
						text({ Size = UDim2.fromScale(1, 1), Text = "?", TextColor3 = Color3.fromRGB(150, 150, 170), Parent = face })
					end
					text({
						Position = UDim2.fromOffset(0, 60),
						Size = UDim2.new(1, 0, 0, 22),
						Text = found and RockData.GetDisplayName(key) or "???",
						TextColor3 = found and WHITE or Color3.fromRGB(150, 150, 170),
						Parent = cell,
					})
				end
			end
		end
	end

	for variant, tab in tabs do
		tab.Activated:Connect(function()
			currentVariant = variant
			if variant == "Pets" then
				local state = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Pets"):InvokeServer("Get")
				petsSeen = state and state.Seen or petsSeen
			end
			render()
		end)
	end

	local function setOpen(open, fromGamepad)
		panel.Visible = open
		openedWithGamepad = open and fromGamepad or false
		if open then
			UIKit.MenuOpened("Index")
			render()
			if openedWithGamepad then
				GuiService.SelectedObject = tabs.Normal
			end
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	UIKit.RegisterMenu("Index", function()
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
	ContextActionService:BindAction("ToggleIndex", function(_, inputState, input)
		if inputState ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		setOpen(not panel.Visible, input.KeyCode == Enum.KeyCode.ButtonR1)
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.G, Enum.KeyCode.ButtonR1)
	ContextActionService:BindAction("CloseIndex", function(_, inputState)
		if inputState == Enum.UserInputState.Begin and panel.Visible then
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)

	local function refreshHint()
		button:SetAttribute("Label", UserInputService.GamepadEnabled and "Index (RB)" or "Index (G)")
	end
	UserInputService.GamepadConnected:Connect(refreshHint)
	UserInputService.GamepadDisconnected:Connect(refreshHint)
	refreshHint()
end

return IndexUI
