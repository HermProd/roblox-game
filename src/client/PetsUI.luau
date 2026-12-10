-- The Pets menu (Pets button): your pets (up to 10), with Equip buttons. Only one pet can be
-- equipped; it follows you and boosts your coins. Also the capsule-opening animation after a
-- Pet Roller roll. Pets are sold at the Sell Station (client/SellClient.luau).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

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

	---------------------------------------------------------------- Pet reveal animation
	-- A capsule in the roller's color drops in, wobbles harder and harder while glowing the
	-- rarity's color, then pops open with a flash to show the pet. Roll x3 shows three side by side.

	local overlay = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		Active = true,
		ZIndex = 50,
		Parent = gui,
	})
	local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 70, Parent = overlay })
	local row = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(720, 330),
		BackgroundTransparency = 1,
		ZIndex = 51,
		Parent = overlay,
	}, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 16) }),
		new("UIScale", { Name = "Fit" }),
	})
	local buttons = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.45, 180),
		Size = UDim2.fromOffset(380, 52),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 60,
		Parent = overlay,
	})
	local revealUids = {}
	local revealToken = 0
	local function closeReveal()
		revealToken += 1
		overlay.Visible = false
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(overlay) then
			GuiService.SelectedObject = nil
		end
	end
	local equipBest = button({ Position = UDim2.fromOffset(0, 0), Size = UDim2.new(0.5, -8, 1, 0), ZIndex = 61, Parent = buttons }, "Equip", GREEN, function()
		local bestUid, bestBoost = nil, -1
		for uid, id in revealUids do
			if PetData.ById[id].Boost > bestBoost then
				bestUid, bestBoost = uid, PetData.ById[id].Boost
			end
		end
		if bestUid then
			act("Equip", bestUid)
		end
		closeReveal()
	end)
	local nice = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.5, -8, 1, 0), ZIndex = 61, Parent = buttons }, "Nice!", Color3.fromRGB(90, 150, 255), closeReveal)

	local function fitRow()
		local camera = workspace.CurrentCamera
		local width = camera and camera.ViewportSize.X or 1000
		row.Fit.Scale = math.clamp((width - 40) / 720, 0.45, 1)
	end

	local function tween(object, time, goal, style, direction)
		local t = TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
		t:Play()
		return t
	end

	-- builds one capsule slot and returns a function that plays its animation
	local function makeSlot(id, rollerIndex, order)
		local petInfo = PetData.ById[id]
		local rarity = PetData.GetRarity(id)
		local roller = PetData.Rollers[rollerIndex] or PetData.Rollers[1]
		local slot = new("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(220, 330), BackgroundTransparency = 1, ZIndex = 52, Parent = row })
		-- glow behind the capsule (turns the rarity's color while it shakes)
		local glow = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 120),
			Size = UDim2.fromOffset(200, 200),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			ZIndex = 52,
			Parent = slot,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		-- light rays for Legendary and Mythic
		local rays = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.fromOffset(260, 260), BackgroundTransparency = 1, Visible = false, ZIndex = 52, Parent = slot })
		for k = 0, 5 do
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(0, 22, 1, 0),
				Rotation = k * 30,
				BackgroundColor3 = rarity.Color,
				BackgroundTransparency = 0.45,
				BorderSizePixel = 0,
				ZIndex = 52,
				Parent = rays,
			}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		-- the capsule: top half the roller's color, bottom half white, a band and a button
		local capsule = new("CanvasGroup", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, -200),
			Size = UDim2.fromOffset(140, 140),
			BackgroundColor3 = Color3.fromRGB(250, 250, 255),
			ZIndex = 53,
			Parent = slot,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		new("Frame", { Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = roller.Color, BorderSizePixel = 0, ZIndex = 53, Parent = capsule })
		new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = UIKit.DARK, BorderSizePixel = 0, ZIndex = 54, Parent = capsule })
		new("Frame", { Position = UDim2.fromScale(0.18, 0.1), Size = UDim2.fromScale(0.3, 0.16), BackgroundColor3 = WHITE, BackgroundTransparency = 0.5, ZIndex = 54, Parent = capsule }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(38, 38),
			BackgroundColor3 = WHITE,
			ZIndex = 55,
			Parent = capsule,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), new("UIStroke", { Thickness = 6, Color = UIKit.DARK }) })
		new("UIStroke", { Thickness = 5, Color = UIKit.DARK, Parent = capsule })
		-- the pet (hidden until it pops out)
		local petHolder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.fromOffset(210, 210), BackgroundTransparency = 1, Visible = false, ZIndex = 56, Parent = slot })
		local petScale = new("UIScale", { Scale = 0, Parent = petHolder })
		PetView.Make(id, { Size = UDim2.fromScale(1, 1), ZIndex = 56, Parent = petHolder }, true)
		local rarityLabel = text({ Position = UDim2.fromOffset(0, 230), Size = UDim2.new(1, 0, 0, 30), Text = rarity.Name:upper() .. "!", TextColor3 = rarity.Color, ZIndex = 57, Visible = false, Parent = slot })
		local nameLabel = text({ Position = UDim2.fromOffset(0, 262), Size = UDim2.new(1, 0, 0, 30), Text = petInfo.Name, ZIndex = 57, Visible = false, Parent = slot })
		local boostLabel = text({ Position = UDim2.fromOffset(0, 294), Size = UDim2.new(1, 0, 0, 24), Text = PetData.BoostText(id) .. " coins", TextColor3 = GOLD, ZIndex = 57, Visible = false, Parent = slot })

		return function(token)
			local alive = function()
				return revealToken == token
			end
			-- drop in
			tween(capsule, 0.45, { Position = UDim2.new(0.5, 0, 0, 120) }, Enum.EasingStyle.Back)
			task.wait(0.5)
			-- wobble, harder and faster, while the glow fades in
			glow.BackgroundColor3 = rarity.Color
			tween(glow, 1.3, { BackgroundTransparency = 0.35, Size = UDim2.fromOffset(230, 230) })
			local steps = 12
			for k = 1, steps do
				if not alive() then
					return
				end
				local strength = 6 + k * 2
				local stepTime = 0.13 - k * 0.006
				tween(capsule, stepTime, { Rotation = (k % 2 == 0 and 1 or -1) * strength })
				task.wait(stepTime)
			end
			tween(capsule, 0.15, { Rotation = 0, Size = UDim2.fromOffset(165, 165) })
			task.wait(0.15)
			if not alive() then
				return
			end
			-- pop!
			flash.BackgroundTransparency = 0.25
			tween(flash, 0.5, { BackgroundTransparency = 1 })
			tween(capsule, 0.25, { GroupTransparency = 1, Size = UDim2.fromOffset(240, 240) })
			petHolder.Visible = true
			tween(petScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(glow, 0.3, { BackgroundTransparency = 0.6 })
			if rarity.Order >= PetData.RarityByName.Legendary.Order then
				rays.Visible = true
				task.spawn(function()
					while alive() and rays.Parent do
						rays.Rotation += 1.5
						task.wait()
					end
				end)
			end
			rarityLabel.Visible = true
			nameLabel.Visible = true
			boostLabel.Visible = true
		end
	end

	remotes:WaitForChild("PetResult").OnClientEvent:Connect(function(results, rollerIndex)
		if type(results) ~= "table" or #results == 0 then
			return
		end
		revealToken += 1
		local token = revealToken
		for _, child in row:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(revealUids)
		local players = {}
		for order, result in results do
			if PetData.ById[result.Id] then
				revealUids[result.Uid] = result.Id
				table.insert(players, makeSlot(result.Id, rollerIndex, order))
			end
		end
		fitRow()
		buttons.Visible = false
		overlay.BackgroundTransparency = 1
		overlay.Visible = true
		tween(overlay, 0.3, { BackgroundTransparency = 0.45 })
		for k, play in players do
			task.spawn(function()
				task.wait((k - 1) * 0.12) -- slightly out of step, so three feel lively
				play(token)
			end)
		end
		current = remotes.Pets:InvokeServer("Get") or current
		task.wait(2.5)
		if revealToken ~= token then
			return
		end
		-- show Equip only if one of these is better than what you have on
		local equippedBoost = 0
		for _, pet in current and current.Pets or {} do
			if pet.Uid == current.Equipped then
				equippedBoost = PetData.ById[pet.Id].Boost
			end
		end
		local better = false
		for uid, id in revealUids do
			if current and uid ~= current.Equipped and PetData.ById[id].Boost > equippedBoost then
				better = true
			end
		end
		equipBest.Visible = better
		equipBest.Text = #players > 1 and "Equip Best" or "Equip"
		buttons.Visible = true
		if GuiService:IsTenFootInterface() then
			GuiService.SelectedObject = better and equipBest or nice
		end
		if panel.Visible then
			render()
		end
		task.wait(6)
		if revealToken == token then
			closeReveal()
		end
	end)
end

return PetsUI
