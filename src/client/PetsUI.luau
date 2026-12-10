-- The Pets menu (Pets button): your pets (up to 10), with Equip buttons. Only one pet can be
-- equipped; it follows you and boosts your coins. Also the "You got a pet!" popup after a
-- Pet Roller roll. Pets are sold at the Sell Station (client/SellClient.luau).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local UIKit = require(script.Parent.UIKit)
local PetView = require(script.Parent.PetView)
local new, rounded, outline, text = UIKit.new, UIKit.rounded, UIKit.outline, UIKit.text
local FONT, WHITE, GOLD = UIKit.FONT, UIKit.WHITE, UIKit.GOLD

local PetsUI = {}

local player = Players.LocalPlayer
local GREEN = Color3.fromRGB(80, 200, 90)
local RED = Color3.fromRGB(225, 75, 70)
local GRAY = Color3.fromRGB(120, 115, 135)

function PetsUI.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local gui = new("ScreenGui", { Name = "Pets", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
	local openButton = UIKit.dockButton("Pets", "🐾", Color3.fromRGB(255, 130, 200), 4.5)

	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 600, 0.85, 0),
		BackgroundColor3 = Color3.fromRGB(70, 55, 100),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 16)), outline(4), new("UISizeConstraint", { MaxSize = Vector2.new(600, 560) }) })
	local title = text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 34), Text = "My Pets", TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local info = text({ Position = UDim2.fromOffset(16, 44), Size = UDim2.new(1, -32, 0, 22), Text = "", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = RED,
		Font = FONT,
		Text = "X",
		TextColor3 = WHITE,
		TextScaled = true,
		Parent = panel,
	}, { rounded(), outline(2) })
	UIKit.skinPanel(panel, { title = title, close = close, color = Color3.fromRGB(255, 130, 200), icon = "🐾" })
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 74),
		Size = UDim2.new(1, -24, 1, -86),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, {
		new("UIGridLayout", { CellSize = UDim2.fromOffset(170, 200), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
		new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }),
	})

	local current = nil
	local busy = false

	local function button(props, label, color, onClick)
		local b = new("TextButton", {
			Font = FONT,
			Text = label,
			TextColor3 = WHITE,
			TextScaled = true,
			BackgroundColor3 = color,
		}, { rounded(), outline(2), new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }) })
		for key, value in props do
			b[key] = value
		end
		b.Activated:Connect(onClick)
		return b
	end

	local render

	local function act(action, uid)
		if busy then
			return
		end
		busy = true
		local result = remotes.Pets:InvokeServer(action, uid)
		busy = false
		if result then
			current = result
			render()
		end
	end

	render = function()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		if not current then
			return nil
		end
		local equippedBoost = 0
		for _, pet in current.Pets do
			if pet.Uid == current.Equipped then
				equippedBoost = PetData.ById[pet.Id].Boost
			end
		end
		info.Text = "Pets: " .. #current.Pets .. "/" .. current.Max .. "   ·   Equipped boost: +" .. equippedBoost .. "% coins   ·   Sell pets at the Sell Station"
		if #current.Pets == 0 then
			text({ Size = UDim2.fromOffset(500, 60), Text = "No pets yet! Roll one at the Pet Rollers on the plaza.", TextWrapped = true, Parent = list })
			return nil
		end
		-- best first
		local sorted = table.clone(current.Pets)
		table.sort(sorted, function(a, b)
			local pa, pb = PetData.ById[a.Id], PetData.ById[b.Id]
			if pa.Boost ~= pb.Boost then
				return pa.Boost > pb.Boost
			end
			return a.Uid < b.Uid
		end)
		local first = nil
		for i, pet in sorted do
			local petInfo = PetData.ById[pet.Id]
			local rarity = PetData.GetRarity(pet.Id)
			local equipped = pet.Uid == current.Equipped
			local card = new("Frame", {
				LayoutOrder = i,
				BackgroundColor3 = Color3.fromRGB(95, 80, 130),
				Parent = list,
			}, { rounded(UDim.new(0, 12)), new("UIStroke", { Thickness = equipped and 4 or 2.5, Color = equipped and GOLD or rarity.Color }) })
			PetView.Make(pet.Id, { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 92), Parent = card }, false)
			text({ Position = UDim2.fromOffset(6, 96), Size = UDim2.new(1, -12, 0, 22), Text = petInfo.Name, Parent = card })
			text({ Position = UDim2.fromOffset(6, 118), Size = UDim2.new(1, -12, 0, 18), Text = rarity.Name .. "  ·  +" .. petInfo.Boost .. "% coins", TextColor3 = rarity.Color, Parent = card })
			local b = button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -20, 0, 44), Parent = card }, equipped and "Unequip" or "Equip", equipped and GRAY or GREEN, function()
				act(equipped and "Unequip" or "Equip", pet.Uid)
			end)
			if equipped then
				UIKit.ribbon(card, "EQUIPPED", Color3.fromRGB(255, 190, 40))
			end
			first = first or b
		end
		return first
	end

	local function setOpen(open)
		panel.Visible = open
		if open then
			UIKit.MenuOpened("Pets")
			current = remotes.Pets:InvokeServer("Get") or current
			local first = render()
			if first and GuiService:IsTenFootInterface() then
				GuiService.SelectedObject = first
			end
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	UIKit.RegisterMenu("Pets", function()
		setOpen(false)
	end)
	openButton.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	ContextActionService:BindAction("ClosePets", function(_, state)
		if state == Enum.UserInputState.Begin and panel.Visible then
			setOpen(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonB)

	---------------------------------------------------------------- "You got a pet!" popup

	local popup = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(360, 380),
		BackgroundColor3 = Color3.fromRGB(70, 55, 100),
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	}, { rounded(UDim.new(0, 18)), outline(4) })
	local popupTitle = text({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 30), Text = "You got a pet!", ZIndex = 21, Parent = popup })
	local popupView = nil
	local popupName = text({ Position = UDim2.fromOffset(12, 236), Size = UDim2.new(1, -24, 0, 34), Text = "", ZIndex = 21, Parent = popup })
	local popupRarity = text({ Position = UDim2.fromOffset(12, 270), Size = UDim2.new(1, -24, 0, 24), Text = "", ZIndex = 21, Parent = popup })
	local popupUid = nil
	local popupToken = 0
	local equipNow = button({ Position = UDim2.new(0, 14, 1, -60), Size = UDim2.new(0.5, -20, 0, 46), ZIndex = 21, Parent = popup }, "Equip", GREEN, function()
		if popupUid then
			act("Equip", popupUid)
		end
		popup.Visible = false
	end)
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 1, -60), Size = UDim2.new(0.5, -20, 0, 46), ZIndex = 21, Parent = popup }, "Nice!", Color3.fromRGB(90, 150, 255), function()
		popup.Visible = false
	end)

	remotes:WaitForChild("PetResult").OnClientEvent:Connect(function(id, uid)
		local petInfo = PetData.ById[id]
		local rarity = PetData.GetRarity(id)
		if not petInfo then
			return
		end
		popupToken += 1
		local token = popupToken
		popupUid = uid
		if popupView then
			popupView:Destroy()
		end
		popupView = PetView.Make(id, { Position = UDim2.fromOffset(30, 44), Size = UDim2.new(1, -60, 0, 190), ZIndex = 21, Parent = popup }, true)
		popupTitle.Text = rarity.Name:upper() .. " PET!"
		popupTitle.TextColor3 = rarity.Color
		popupName.Text = petInfo.Name
		popupRarity.Text = "+" .. petInfo.Boost .. "% coins when equipped"
		popupRarity.TextColor3 = GOLD
		popup:FindFirstChildOfClass("UIStroke").Color = rarity.Color
		current = remotes.Pets:InvokeServer("Get") or current
		equipNow.Visible = current ~= nil and current.Equipped ~= uid
		popup.Visible = true
		if panel.Visible then
			render()
		end
		task.delay(8, function()
			if popupToken == token then
				popup.Visible = false
			end
		end)
	end)
end

return PetsUI
