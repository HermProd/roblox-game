-- The Pets menu (Pets button): your pets (up to 10), with Equip buttons. Only one pet can be
-- equipped; it follows you and boosts your coins. After a Pet Roller roll, the same big reveal
-- as the Rock Rollers plays (client/Reveal.luau). Pets are sold at the Sell Station (client/SellClient.luau).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local UIKit = require(script.Parent.UIKit)
local PetView = require(script.Parent.PetView)
local Reveal = require(script.Parent.Reveal)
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
		local boostText = (equippedBoost == math.floor(equippedBoost) and string.format("%d", equippedBoost) or string.format("%.1f", equippedBoost))
		info.Text = "Pets: " .. #current.Pets .. "/" .. current.Max .. "   ·   Equipped boost: +" .. boostText .. "% coins   ·   Sell pets at the Sell Station"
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
			text({ Position = UDim2.fromOffset(6, 118), Size = UDim2.new(1, -12, 0, 18), Text = rarity.Name .. "  ·  " .. PetData.BoostText(pet.Id) .. " coins", TextColor3 = rarity.Color, Parent = card })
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

	---------------------------------------------------------------- Pet reveal
	-- The same big reveal as the Rock Rollers (client/Reveal.luau), with pets. The Gem Pet Roller
	-- gets the fancier version. Afterwards, an Equip button shows if a new pet beats yours.

	local equipBar = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Size = UDim2.fromOffset(420, 64),
		BackgroundColor3 = Color3.fromRGB(70, 55, 100),
		Visible = false,
		Parent = gui,
	}, { rounded(UDim.new(0, 14)), outline(3) })
	local equipUid = nil
	local barToken = 0
	local equipButton = button({ Position = UDim2.fromOffset(10, 10), Size = UDim2.new(0.68, -15, 1, -20), Parent = equipBar }, "Equip", GREEN, function()
		if equipUid then
			act("Equip", equipUid)
		end
		equipBar.Visible = false
	end)
	local keepButton = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.new(0.32, -5, 1, -20), Parent = equipBar }, "Keep", GRAY, function()
		equipBar.Visible = false
	end)

	local REVEAL_TIER = { 2, 3 } -- which Rock Roller's reveal style each Pet Roller uses

	remotes:WaitForChild("PetResult").OnClientEvent:Connect(function(results, rollerIndex)
		if type(results) ~= "table" or #results == 0 then
			return
		end
		local ids = {}
		for _, result in results do
			if PetData.ById[result.Id] then
				table.insert(ids, result.Id)
			end
		end
		if #ids == 0 then
			return
		end
		rollerIndex = PetData.Rollers[rollerIndex] and rollerIndex or PetData.ById[ids[1]].Roller
		-- the shuffle shows pets from the roller you used
		local pool = {}
		for _, pet in PetData.Pets do
			if pet.Roller == rollerIndex then
				table.insert(pool, pet.Id)
			end
		end
		Reveal.Play(#ids > 1 and ("Rolling x" .. #ids .. "...") or "Rolling...", pool, #ids > 1 and ("You got " .. #ids .. " pets!") or "You got...", ids, REVEAL_TIER[rollerIndex] or 2, rollerIndex)

		-- offer to equip the best new pet if it beats the one you have on
		current = remotes.Pets:InvokeServer("Get") or current
		if not current then
			return
		end
		if panel.Visible then
			render()
		end
		local equippedBoost = 0
		for _, pet in current.Pets do
			if pet.Uid == current.Equipped then
				equippedBoost = PetData.ById[pet.Id].Boost
			end
		end
		local best = nil
		for _, result in results do
			local info = PetData.ById[result.Id]
			if info and result.Uid ~= current.Equipped and info.Boost > equippedBoost and (not best or info.Boost > PetData.ById[best.Id].Boost) then
				best = result
			end
		end
		if not best then
			return
		end
		equipUid = best.Uid
		equipButton.Text = "Equip " .. PetData.ById[best.Id].Name .. " (" .. PetData.BoostText(best.Id) .. ")"
		equipBar.Visible = true
		if GuiService:IsTenFootInterface() then
			GuiService.SelectedObject = equipButton
		end
		barToken += 1
		local token = barToken
		task.delay(6, function()
			if barToken == token then
				equipBar.Visible = false
				if GuiService.SelectedObject == equipButton or GuiService.SelectedObject == keepButton then
					GuiService.SelectedObject = nil
				end
			end
		end)
	end)
end

return PetsUI
