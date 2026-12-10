-- Player plots: each player gets a mineshaft plot with mine slots.
--  * Put a rock in a mine slot and it mines coins nonstop: its coins/sec x the Mining Speed.
--  * Coins pile up in the minecart. Walk into it to grab them.
--  * Unlock more slots and upgrade Mining Speed with coins.
-- Rocks ONLY earn coins while they're mining. You spawn at your own plot.
-- Settings are in Config.Plots. The mining animation is on players' screens (client/PlotClient.luau).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Shop = require(script.Parent.Shop)
local RockModel = require(script.Parent.RockModel)
local PlotCustom = require(script.Parent.PlotCustom)
local applyStuds = require(script.Parent.Studs)
local Customize = require(ReplicatedStorage.Shared.Customize)

local Plots = {}

local settings = Config.Plots
local SLOT_COUNT = settings.SlotCount -- normal mine slots; your plot level = how many are unlocked
local GOLDEN_SLOT = SLOT_COUNT + 1 -- the Golden Mine Slot (Extra Slot game pass), by the entrance
local PLOT_SIZE = Customize.PlotSize -- (change it in shared/Customize.luau)

-- Where the plots are: a ring around the rollers and Mutation Station in the middle,
-- each plot's entrance facing the middle.
Plots.Hub = Config.HubCenter
local RING_RADIUS = 150 -- (server/Map.luau and server/Hub.luau are built to match this)
local PLOT_SPOTS = {}
for i = 1, 8 do
	local angle = math.rad(22.5 + (i - 1) * 45)
	local position = Plots.Hub + Vector3.new(math.cos(angle) * RING_RADIUS, 0, math.sin(angle) * RING_RADIUS)
	-- the plot's front (-Z) looks at the hub
	table.insert(PLOT_SPOTS, { cframe = CFrame.lookAt(position, Plots.Hub), number = i })
end

-- Mine slots on the plot (relative to it: -Z is the entrance side), in the order they unlock.
-- The last one is the Golden Mine Slot, right inside the entrance. (see shared/Customize.luau)
local SLOT_SPOTS = Customize.SlotSpots

local PLOT_COLORS = {
	Color3.fromRGB(255, 120, 120), Color3.fromRGB(255, 180, 80), Color3.fromRGB(255, 225, 90), Color3.fromRGB(120, 220, 120),
	Color3.fromRGB(90, 200, 255), Color3.fromRGB(150, 130, 255), Color3.fromRGB(255, 130, 210), Color3.fromRGB(120, 230, 210),
}

local plots = {} -- list of { model, number, center, owner, slots = { {pedestal, label, prompt, rock} }, ... }
local plotOf = {} -- [player] = plot
local addPickaxe -- defined further down
local lantern, decorate -- defined further down (plot decorations)
local stationCFrame, placeStations -- defined further down (the Mining Speed board and minecart move as the plot grows)

local Format = require(ReplicatedStorage.Shared.Format)
local formatNumber = Format.Number -- 1.5K, 25M, 3.2B... (shared/Format.luau)

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

-- A sign's text, drawn on a side of a part
local function surfaceText(target, face, height)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = target
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, height or 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = ""
	label.Parent = gui
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.06, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.PaddingTop = UDim.new(0.08, 0)
	padding.PaddingBottom = UDim.new(0.08, 0)
	padding.Parent = label
	return label
end

local function makePrompt(parent, objectText)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = objectText
	prompt.ActionText = ""
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Enabled = false
	CollectionService:AddTag(prompt, "PlotPrompt") -- players' screens only show prompts on their own plot
	prompt.Parent = parent
	return prompt
end

-- How much faster mining is at a Mining Speed level (level 1 = x1)
function Plots.SpeedMultiplier(level)
	return 1 + (level - 1) * settings.SpeedPerLevel
end

function Plots.UpgradeCost(level)
	return Format.RoundPrice(settings.SpeedBaseCost * settings.SpeedCostGrowth ^ (level - 1)) -- a flat number, like 19,000
end

-- Coins per second one rock makes in a mine slot (speed, Rock Index bonus and Double Coins included)
local function mineRate(player, key, index)
	return PlayerData.MineRate(player, key, index)
end

-- How many normal mine slots the owner has: one per plot level
local function slotsUnlocked(player)
	local data = PlayerData.Get(player)
	return data and data.Custom and data.Custom.Level or 1
end

-- Can the owner use this slot? (normal slots: plot level; Golden slot: owns the pass)
local function isUnlocked(player, _plotData, index)
	if index == GOLDEN_SLOT then
		return player:GetAttribute("ExtraSlot") == true
	end
	return index <= slotsUnlocked(player)
end

-- Gives a mining rock a pickaxe to swing (players' screens do the swinging, in client/PlotClient.luau)
addPickaxe = function(rock, skin)
	local function stick(p)
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		local weld = Instance.new("Weld")
		weld.Part0 = rock
		weld.Part1 = p
		weld.C0 = rock.CFrame:ToObjectSpace(p.CFrame)
		weld.Parent = p
		p.Parent = rock
	end
	local radius = rock.Size.X / 2
	-- held at the right side, tipped forward so the head is out in front, ready to strike
	local handleCFrame = rock.CFrame * CFrame.new(radius * 1.1, radius * 0.35, -radius * 0.25) * CFrame.Angles(-0.8, 0, 0)
	local handle = Instance.new("Part")
	handle.Name = "PickaxeHandle"
	handle.Size = Vector3.new(0.3, radius * 2, 0.3)
	handle.Color = Color3.fromRGB(140, 95, 55)
	handle.Material = Enum.Material.Wood
	handle.CFrame = handleCFrame
	stick(handle)
	local headCFrame = handleCFrame * CFrame.new(0, radius, 0)
	for _, side in { -1, 1 } do
		local half = Instance.new("Part")
		half.Name = "PickaxeHead"
		half.Size = Vector3.new(0.32, 0.32, radius * 0.95)
		half.Color = skin and skin.Color or Color3.fromRGB(165, 170, 180)
		half.Material = skin and skin.Material or Enum.Material.Metal
		half.CFrame = headCFrame * CFrame.new(0, -0.08, side * radius * 0.42) * CFrame.Angles(side * 0.28, 0, 0) -- slightly curved
		stick(half)
	end
	-- sparks fly from the tip of the pick when it hits
	local tip = Instance.new("Attachment")
	tip.Name = "PickTip"
	tip.CFrame = rock.CFrame:ToObjectSpace(headCFrame * CFrame.new(0, 0, -radius * 0.9))
	tip.Parent = rock
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Rate = 0
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 150, 60))
	sparks.Size = NumberSequence.new(0.5, 0)
	sparks.Lifetime = NumberRange.new(0.25, 0.5)
	sparks.Speed = NumberRange.new(6, 12)
	sparks.SpreadAngle = Vector2.new(80, 80)
	sparks.Acceleration = Vector3.new(0, -30, 0)
	sparks.LightEmission = 1
	sparks.Parent = tip
	if skin and skin.Glow then
		local glow = Instance.new("PointLight")
		glow.Color = skin.Color
		glow.Range = 6
		glow.Parent = rock:FindFirstChild("PickaxeHead") or rock
	end
end

---------------------------------------------------------------- Showing a plot's state

local function refreshSlot(plot, index)
	local slot = plot.slots[index]
	local player = plot.owner
	local plotData = player and PlayerData.GetPlot(player)

	if slot.rock then
		slot.rock:Destroy()
		slot.rock = nil
	end

	if not plotData then
		slot.label.Text = ""
		slot.prompt.ActionText = ""
		return
	end

	local key = plotData.Slots[index]
	if index == GOLDEN_SLOT and not isUnlocked(player, plotData, index) and key == "" then
		slot.label.Text = "GOLDEN SLOT\n+" .. math.floor((Config.ExtraSlotBonus - 1) * 100 + 0.5) .. "% mining"
		slot.label.TextColor3 = Color3.fromRGB(255, 215, 90)
		slot.prompt.ActionText = "Get the Golden Slot"
	elseif index ~= GOLDEN_SLOT and index > slotsUnlocked(player) then
		-- (it's still under rock, so this only shows for a moment while the rock blows up)
		slot.label.Text = "PLOT LEVEL " .. index .. "\nto unlock"
		slot.label.TextColor3 = Color3.fromRGB(255, 200, 120)
		slot.prompt.ActionText = "Needs plot level " .. index
		slot.pedestal.Color = Color3.fromRGB(120, 115, 130)
	elseif key == "" then
		slot.label.Text = index == GOLDEN_SLOT and "GOLDEN SLOT\nPut a rock here" or "EMPTY\nPut a rock here"
		slot.label.TextColor3 = index == GOLDEN_SLOT and Color3.fromRGB(255, 215, 90) or Color3.new(1, 1, 1)
		slot.prompt.ActionText = "Put a rock in"
		if index ~= GOLDEN_SLOT then
			slot.pedestal.Color = Color3.fromRGB(170, 160, 150)
		end
	else
		local rate = mineRate(player, key, index)
		local active = isUnlocked(player, plotData, index)
		slot.label.Text = active and ("MINING\n+" .. formatNumber(rate) .. "/sec") or "NOT MINING\n(needs the pass)"
		slot.label.TextColor3 = active and Color3.fromRGB(140, 255, 150) or Color3.fromRGB(255, 160, 120)
		slot.prompt.ActionText = "Take " .. RockData.GetDisplayName(key) .. " back"
		if index ~= GOLDEN_SLOT then
			slot.pedestal.Color = Color3.fromRGB(170, 160, 150)
		end

		local rock = RockModel.Create(key, 2.8)
		rock.Anchored = true
		rock.CanCollide = false
		rock.CanQuery = false
		local top = slot.pedestal.Position + Vector3.new(0, slot.pedestal.Size.Y / 2 + 1.4, 0)
		rock.CFrame = CFrame.lookAt(top, top + plot.cframe.LookVector) -- facing the plot's entrance
		rock:SetAttribute("BaseCFrame", rock.CFrame)
		rock:SetAttribute("CycleTime", 1.4 / Plots.SpeedMultiplier(plotData.SpeedLevel))
		addPickaxe(rock, PlotCustom.GetSkin(player, "Pickaxe"))
		CollectionService:AddTag(rock, "MinerRock")
		rock.Parent = plot.model
		slot.rock = rock
	end
end

local function refreshBoard(plot)
	local player = plot.owner
	local plotData = player and PlayerData.GetPlot(player)
	if not plotData then
		plot.board.Text = ""
		plot.upgradePrompt.ActionText = ""
		plot.levelPrompt.ActionText = ""
		return
	end
	local plotLevel = slotsUnlocked(player)
	if plotLevel >= #Customize.Levels then
		plot.levelPrompt.ActionText = "Plot is max level"
	else
		plot.levelPrompt.ActionText = "Level Up Plot (" .. formatNumber(Customize.Levels[plotLevel + 1].Cost) .. " coins)"
	end
	local level = plotData.SpeedLevel
	local lines = { "MINING SPEED", "Level " .. level .. "  (x" .. string.format("%.2f", Plots.SpeedMultiplier(level)):gsub("%.?0+$", "") .. ")" }
	if level >= settings.MaxSpeedLevel then
		table.insert(lines, "MAX LEVEL!")
		plot.upgradePrompt.ActionText = "Max level"
	else
		table.insert(lines, "Next: " .. formatNumber(Plots.UpgradeCost(level)) .. " coins")
		plot.upgradePrompt.ActionText = "Upgrade (" .. formatNumber(Plots.UpgradeCost(level)) .. " coins)"
	end
	plot.board.Text = table.concat(lines, "\n")
end

local function refreshStored(plot)
	local plotData = plot.owner and PlayerData.GetPlot(plot.owner)
	if not plotData then
		plot.storedLabel.Text = ""
		plot.gold.Transparency = 1
		return
	end
	local total = 0
	for index, key in plotData.Slots do
		if key ~= "" and isUnlocked(plot.owner, plotData, index) then
			total += mineRate(plot.owner, key, index)
		end
	end
	plot.storedLabel.Text = "COLLECT\n" .. formatNumber(plotData.Stored) .. " coins\n+" .. formatNumber(total) .. "/sec"
	-- the minecart fills up with gold as coins pile up
	local fill = math.clamp(math.log10(plotData.Stored + 1) / 6, 0, 1)
	plot.gold.Transparency = plotData.Stored >= 1 and 0 or 1
	plot.gold.Size = Vector3.new(5.6, 0.6 + fill * 2.2, 3.6)
	plot.gold.CFrame = plot.cartCFrame * CFrame.new(0, 1.2 + plot.gold.Size.Y / 2, 0)
end

local function refreshAll(plot)
	for i = 1, #plot.slots do
		refreshSlot(plot, i)
	end
	refreshBoard(plot)
	refreshStored(plot)
	if plot.owner then
		plot.signLabels[1].Text = PlotCustom.SignText(plot)
	else
		plot.signLabels[1].Text = "Free Plot"
	end
	plot.signLabels[2].Text = plot.signLabels[1].Text
	plot.model:SetAttribute("OwnerUserId", plot.owner and plot.owner.UserId or 0)
end
Plots.Refresh = refreshAll

---------------------------------------------------------------- Actions

local function onSlotPrompt(plot, index, player)
	if plot.owner ~= player then
		return
	end
	local plotData = PlayerData.GetPlot(player)
	if not plotData then
		return
	end

	if index == GOLDEN_SLOT and not isUnlocked(player, plotData, index) and plotData.Slots[index] == "" then
		Shop.Prompt(player, "ExtraSlot")
		return
	end
	if index ~= GOLDEN_SLOT and index > slotsUnlocked(player) then
		Remotes.Announce:FireClient(player, "Level up your plot to unlock this slot!\n(Customize > Plot Level)", 2.5)
		return
	end

	local key = plotData.Slots[index]
	if key == "" then
		Remotes.OpenSlotPicker:FireClient(player, index)
	else
		plotData.Slots[index] = ""
		PlayerData.ReturnRock(player, key) -- also updates their coins/sec
		Remotes.Toast:FireClient(player, RockData.GetDisplayName(key) .. " is back in your rocks", Color3.new(1, 1, 1))
		refreshSlot(plot, index)
		refreshStored(plot)
	end
end

local function onUpgradePrompt(plot, player)
	if plot.owner ~= player then
		return
	end
	local plotData = PlayerData.GetPlot(player)
	if not plotData or plotData.SpeedLevel >= settings.MaxSpeedLevel then
		return
	end
	local cost = Plots.UpgradeCost(plotData.SpeedLevel)
	if not PlayerData.SpendCoins(player, cost) then
		Remotes.Announce:FireClient(player, "Not enough coins! The upgrade costs " .. formatNumber(cost) .. ".", 2)
		return
	end
	plotData.SpeedLevel += 1
	PlayerData.RefreshIncome(player)
	Remotes.Toast:FireClient(player, "Mining Speed is now level " .. plotData.SpeedLevel .. "!", Color3.fromRGB(255, 210, 70))
	refreshAll(plot)
end

-- From the slot picker on the player's screen: put this rock in that slot
Remotes.PlotPlace.OnServerInvoke = function(player, index, key)
	local plot = plotOf[player]
	local plotData = PlayerData.GetPlot(player)
	if not plot or not plotData or type(index) ~= "number" or type(key) ~= "string" then
		return false
	end
	index = math.floor(index)
	if index < 1 or index > GOLDEN_SLOT or not isUnlocked(player, plotData, index) or plotData.Slots[index] ~= "" or not RockData.Parse(key) then
		return false
	end
	if not PlayerData.TakeRock(player, key) then
		return false
	end
	plotData.Slots[index] = key
	PlayerData.RefreshIncome(player)
	refreshSlot(plot, index)
	refreshStored(plot)
	return true
end

---------------------------------------------------------------- Building

local WOOD = Color3.fromRGB(140, 95, 60)
local DARK_WOOD = Color3.fromRGB(100, 68, 45)
local ROCK = Color3.fromRGB(95, 85, 80)
local ORE_COLORS = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(120, 210, 255), Color3.fromRGB(200, 120, 255), Color3.fromRGB(255, 140, 90) }

-- A rail track from a to b (relative to the plot), with wooden ties
-- Where the Mining Speed board / minecart stand at a plot level (world CFrame). Both face the walkway.
stationCFrame = function(cf, level, which)
	local board, cart = Customize.StationSpots(level)
	if which == "Board" then
		return cf * CFrame.new(board + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, -math.pi / 2, 0)
	end
	return cf * CFrame.new(cart + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, math.pi / 2, 0)
end

-- Slides the board and the minecart out to the edge of the dug-out area for this level
placeStations = function(plot, level)
	if plot.stationLevel == level then
		return
	end
	plot.stationLevel = level
	local boardFrom, boardTo = plot.boardModel:GetPivot(), stationCFrame(plot.cframe, level, "Board")
	local cartFrom, cartTo = plot.cartModel:GetPivot(), stationCFrame(plot.cframe, level, "Cart")
	plot.cartCFrame = cartTo
	plot.model:SetAttribute("CartPosition", (cartTo * CFrame.new(0, 3, 0)).Position)
	task.spawn(function()
		local started = os.clock()
		while plot.stationLevel == level do
			local t = math.min((os.clock() - started) / 1.2, 1)
			local eased = 1 - (1 - t) ^ 3
			plot.boardModel:PivotTo(boardFrom:Lerp(boardTo, eased))
			plot.cartModel:PivotTo(cartFrom:Lerp(cartTo, eased))
			if t >= 1 then
				break
			end
			task.wait()
		end
	end)
end

local function railTrack(model, cf, a, b)
	local length = (b - a).Magnitude
	local track = cf * CFrame.lookAt((a + b) / 2, b)
	for _, x in { -1.2, 1.2 } do
		part(model, { Name = "Rail", Size = Vector3.new(0.3, 0.3, length), CFrame = track * CFrame.new(x, 0.8, 0), Color = Color3.fromRGB(120, 120, 130), Material = Enum.Material.Metal })
	end
	for z = -length / 2 + 1, length / 2 - 1, 2.5 do
		part(model, { Name = "RailTie", Size = Vector3.new(3.6, 0.25, 0.7), CFrame = track * CFrame.new(0, 0.6, z), Color = DARK_WOOD, Material = Enum.Material.Wood })
	end
end

-- A wooden mine frame: two posts and a beam across the top
local function mineFrame(model, cf, width, height, thickness)
	for _, side in { -1, 1 } do
		part(model, { Name = "Timber", Size = Vector3.new(thickness, height, thickness), CFrame = cf * CFrame.new(side * width / 2, height / 2, 0), Color = WOOD, Material = Enum.Material.Wood })
		-- little corner braces
		part(model, {
			Name = "Brace",
			Size = Vector3.new(thickness * 0.6, 3, thickness * 0.6),
			CFrame = cf * CFrame.new(side * (width / 2 - 1.2), height - 1.6, 0) * CFrame.Angles(0, 0, side * math.rad(45)),
			Color = DARK_WOOD,
			Material = Enum.Material.Wood,
		})
	end
	part(model, { Name = "Beam", Size = Vector3.new(width + thickness * 2, thickness, thickness * 1.2), CFrame = cf * CFrame.new(0, height, 0), Color = WOOD, Material = Enum.Material.Wood })
end

-- A small hanging mine lantern (a metal cage with a warm glow)
lantern = function(model, at)
	part(model, { Name = "LanternHook", Size = Vector3.new(0.15, 0.6, 0.15), CFrame = at * CFrame.new(0, 0.3, 0), Color = Color3.fromRGB(60, 60, 65), Material = Enum.Material.Metal, CanCollide = false })
	part(model, { Name = "LanternCap", Size = Vector3.new(0.9, 0.25, 0.9), CFrame = at * CFrame.new(0, -0.1, 0), Color = Color3.fromRGB(45, 45, 50), Material = Enum.Material.Metal, CanCollide = false })
	local glow = part(model, { Name = "LanternGlow", Size = Vector3.new(0.6, 0.8, 0.6), CFrame = at * CFrame.new(0, -0.65, 0), Color = Color3.fromRGB(255, 190, 90), Material = Enum.Material.Neon, CanCollide = false })
	part(model, { Name = "LanternBase", Size = Vector3.new(0.9, 0.2, 0.9), CFrame = at * CFrame.new(0, -1.15, 0), Color = Color3.fromRGB(45, 45, 50), Material = Enum.Material.Metal, CanCollide = false })
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 190, 110)
	light.Range = 12
	light.Brightness = 1.2
	light.Shadows = false
	light.Parent = glow
end

-- Extra mine stuff: crates, barrels, TNT, tools, support beams, an ore pile and loose rocks
decorate = function(model, cf, half, color)
	local wood = Enum.Material.Wood
	local function crate(at, size)
		part(model, { Name = "Crate", Size = Vector3.one * size, CFrame = cf * at, Color = Color3.fromRGB(175, 130, 80), Material = Enum.Material.WoodPlanks })
		-- darker wooden bands around the crate
		for _, y in { -size / 2 + 0.25, size / 2 - 0.25 } do
			part(model, { Name = "CrateBand", Size = Vector3.new(size + 0.1, 0.35, size + 0.1), CFrame = cf * at * CFrame.new(0, y, 0), Color = DARK_WOOD, Material = wood, CanCollide = false })
		end
	end
	local function barrel(at)
		part(model, { Name = "Barrel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 2.4, 2.4), CFrame = cf * at * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(150, 100, 60), Material = wood })
		for _, y in { 0.45, 2.55 } do
			part(model, { Name = "BarrelHoop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 2.55, 2.55), CFrame = cf * at * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(70, 70, 75), Material = Enum.Material.Metal, CanCollide = false })
		end
	end

	-- Front-left corner: a stack of crates and some barrels
	crate(CFrame.new(-half + 5, 2, -half + 4.5), 3)
	crate(CFrame.new(-half + 8.4, 1.8, -half + 4), 2.6)
	crate(CFrame.new(-half + 6.2, 4.6, -half + 4.4) * CFrame.Angles(0, 0.3, 0), 2.4)
	barrel(CFrame.new(-half + 13, 0.5, -half + 3.5))
	barrel(CFrame.new(-half + 15.8, 0.5, -half + 3.2))
	-- a TNT crate (careful!)
	local tnt = cf * CFrame.new(-half + 14.5, 1.6, -half + 7) * CFrame.Angles(0, 0.4, 0)
	part(model, { Name = "TNT", Size = Vector3.new(2.6, 2.2, 2), CFrame = tnt, Color = Color3.fromRGB(205, 50, 45) })
	part(model, { Name = "TNTBand", Size = Vector3.new(2.7, 0.6, 2.1), CFrame = tnt, Color = Color3.fromRGB(240, 230, 210), CanCollide = false })
	for _, x in { -0.8, 0, 0.8 } do
		part(model, { Name = "TNTFuse", Size = Vector3.new(0.12, 0.7, 0.12), CFrame = tnt * CFrame.new(x, 1.4, 0), Color = Color3.fromRGB(40, 40, 40), CanCollide = false })
	end

	-- Shovel and pickaxe leaning on the left wall
	local function leaningTool(at, isPick)
		local tool = cf * at * CFrame.Angles(0, 0, math.rad(-18))
		part(model, { Name = "ToolHandle", Size = Vector3.new(0.3, 5, 0.3), CFrame = tool * CFrame.new(0, 2.5, 0), Color = Color3.fromRGB(140, 95, 55), Material = wood, CanCollide = false })
		if isPick then
			part(model, { Name = "ToolHead", Size = Vector3.new(0.35, 0.35, 3), CFrame = tool * CFrame.new(0, 5, 0), Color = Color3.fromRGB(165, 170, 180), Material = Enum.Material.Metal, CanCollide = false })
		else
			part(model, { Name = "ToolHead", Size = Vector3.new(0.15, 1.6, 1.2), CFrame = tool * CFrame.new(0, -0.2, 0), Color = Color3.fromRGB(165, 170, 180), Material = Enum.Material.Metal, CanCollide = false })
		end
	end
	leaningTool(CFrame.new(-half + 1.8, 0.5, -1), true)
	leaningTool(CFrame.new(-half + 1.8, 0.5, 1.2), false)

	-- Timber supports holding up the back wall, with lanterns hanging off them
	for _, x in { -15, -5, 5 } do
		part(model, { Name = "Support", Size = Vector3.new(1, 10, 1), CFrame = cf * CFrame.new(x, 5.5, half - 4.6), Color = WOOD, Material = wood })
		lantern(model, cf * CFrame.new(x, 8, half - 5.5))
	end
	part(model, { Name = "SupportBeam", Size = Vector3.new(34, 1, 1.2), CFrame = cf * CFrame.new(-7, 10.8, half - 4.6), Color = WOOD, Material = wood })
	-- and lanterns on the entrance posts
	for _, side in { -1, 1 } do
		lantern(model, cf * CFrame.new(side * 7.6, 8.5, -half + 0.6))
	end

	-- (the ore pile and rail stop by the minecart are built with it, so they move with it)
	local pile = Random.new(math.floor(cf.Position.X * 7 + cf.Position.Z))

	-- Front-right corner: a mine shaft going straight down, with a wooden winch over it
	local shaft = cf * CFrame.new(half - 8.5, 0.5, -half + 5.5)
	part(model, { Name = "ShaftRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 6, 6), CFrame = shaft * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(120, 110, 105), Material = Enum.Material.Cobblestone })
	part(model, { Name = "ShaftHole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.82, 4.4, 4.4), CFrame = shaft * CFrame.new(0, 0.41, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(10, 8, 8) })
	for _, side in { -1, 1 } do
		for _, lean in { -1, 1 } do
			part(model, { Name = "WinchLeg", Size = Vector3.new(0.6, 7, 0.6), CFrame = shaft * CFrame.new(side * 3, 3.6, lean * 0.9) * CFrame.Angles(lean * math.rad(-14), 0, 0), Color = WOOD, Material = wood })
		end
	end
	part(model, { Name = "WinchAxle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6.6, 0.4, 0.4), CFrame = shaft * CFrame.new(0, 6.9, 0), Color = Color3.fromRGB(70, 70, 75), Material = Enum.Material.Metal })
	part(model, { Name = "WinchDrum", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 1.4, 1.4), CFrame = shaft * CFrame.new(0, 6.9, 0), Color = Color3.fromRGB(150, 100, 60), Material = wood })
	part(model, { Name = "WinchWheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.8, 2.8), CFrame = shaft * CFrame.new(3.4, 6.9, 0), Color = DARK_WOOD, Material = wood })
	part(model, { Name = "WinchRope", Size = Vector3.new(0.15, 6, 0.15), CFrame = shaft * CFrame.new(0, 3.6, 0.6), Color = Color3.fromRGB(200, 175, 120), Material = Enum.Material.Fabric, CanCollide = false })
	part(model, { Name = "WinchBucket", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 1.3, 1.3), CFrame = shaft * CFrame.new(0, 1.6, 0.6) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(85, 80, 90), Material = Enum.Material.Metal, CanCollide = false })

	-- Banners in the plot's color hanging from the entrance frame
	for _, side in { -1, 1 } do
		part(model, { Name = "Banner", Size = Vector3.new(2, 4, 0.1), CFrame = cf * CFrame.new(side * 4.5, 8.4, -half + 1.4), Color = color, Material = Enum.Material.Fabric, CanCollide = false })
		part(model, { Name = "BannerTip", Size = Vector3.new(1.4, 1.4, 0.1), CFrame = cf * CFrame.new(side * 4.5, 6.4, -half + 1.4) * CFrame.Angles(0, 0, math.rad(45)), Color = color, Material = Enum.Material.Fabric, CanCollide = false })
		part(model, { Name = "BannerRod", Size = Vector3.new(2.6, 0.2, 0.2), CFrame = cf * CFrame.new(side * 4.5, 10.4, -half + 1.4), Color = Color3.fromRGB(70, 70, 75), Material = Enum.Material.Metal, CanCollide = false })
	end

	-- Glowing crystal clusters growing out of the base of the back wall
	for _, x in { -20, -10, 0, 10 } do
		for i = 1, 3 do
			part(model, {
				Name = "Crystal",
				Size = Vector3.new(0.7, pile:NextNumber(1.6, 2.8), 0.7),
				CFrame = cf * CFrame.new(x + (i - 2) * 0.8 + 5, 1.2, half - 4.3) * CFrame.Angles(pile:NextNumber(-0.5, 0.5), 0, (i - 2) * 0.45),
				Color = ORE_COLORS[(math.floor(x / 10) + 3) % #ORE_COLORS + 1],
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
		end
	end

	-- Sacks of ore by the crates
	for i, at in { Vector3.new(-half + 5, 0, -half + 8.5), Vector3.new(-half + 7.2, 0, -half + 8) } do
		part(model, { Name = "Sack", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), CFrame = cf * CFrame.new(at + Vector3.new(0, 1.5, 0)), Color = Color3.fromRGB(190, 165, 120), Material = Enum.Material.Fabric })
		part(model, { Name = "SackTie", Size = Vector3.new(0.7, 0.5, 0.7), CFrame = cf * CFrame.new(at + Vector3.new(0, 2.7, 0)) * CFrame.Angles(0, i, 0), Color = Color3.fromRGB(140, 115, 80), Material = Enum.Material.Fabric, CanCollide = false })
	end

	-- A "careful" sign by the tunnel
	local warnSpot = cf * CFrame.new(half - 8.5, 0.5, half - 7) * CFrame.Angles(0, math.pi, 0)
	part(model, { Name = "WarnPost", Size = Vector3.new(0.4, 3.6, 0.4), CFrame = warnSpot * CFrame.new(0, 1.8, 0), Color = DARK_WOOD, Material = wood })
	part(model, { Name = "WarnSign", Size = Vector3.new(2.2, 2.2, 0.2), CFrame = warnSpot * CFrame.new(0, 3.6, -0.25) * CFrame.Angles(0, 0, math.rad(45)), Color = Color3.fromRGB(255, 200, 40) })
	part(model, { Name = "WarnMark", Size = Vector3.new(0.35, 1, 0.22), CFrame = warnSpot * CFrame.new(0, 3.75, -0.3), Color = Color3.fromRGB(30, 30, 30), CanCollide = false })
	part(model, { Name = "WarnDot", Size = Vector3.new(0.35, 0.3, 0.22), CFrame = warnSpot * CFrame.new(0, 3, -0.3), Color = Color3.fromRGB(30, 30, 30), CanCollide = false })

	-- Loose rocks along the edges
	for _ = 1, 10 do
		local size = pile:NextNumber(0.5, 1.1)
		local x = pile:NextNumber() < 0.5 and pile:NextNumber(-22, -8) or pile:NextNumber(8, 19)
		part(model, {
			Name = "LooseRock",
			Size = Vector3.new(size * 1.3, size, size),
			CFrame = cf * CFrame.new(x, 0.55 + size / 2, pile:NextNumber(-17, -4)) * CFrame.Angles(0, pile:NextNumber(0, 3), 0),
			Color = Color3.fromRGB(120, 110, 105),
			Material = Enum.Material.Slate,
			CanCollide = false,
		})
	end
end

local function buildPlot(spot)
	local cf = spot.cframe -- -Z = entrance (toward the middle)
	local color = PLOT_COLORS[spot.number]
	local model = Instance.new("Model")
	model.Name = "Plot" .. spot.number
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model:SetAttribute("PlotIndex", spot.number)
	model:SetAttribute("OwnerUserId", 0)
	model:SetAttribute("Entrance", (cf * CFrame.new(0, 4, -PLOT_SIZE / 2 + 5)).Position)
	model:SetAttribute("Hub", Plots.Hub)
	model:SetAttribute("PlotCFrame", cf) -- players' screens use this to place decorations
	model:SetAttribute("Likes", 0)
	model:SetAttribute("PlotLevel", 1)

	local plot = { model = model, number = spot.number, cframe = cf, owner = nil, slots = {}, signLabels = {}, color = color, half = PLOT_SIZE / 2 }
	local half = PLOT_SIZE / 2

	-- Stone floor, the same as the plaza in the middle, with a cobblestone path in from the entrance
	part(model, { Name = "FloorTrim", Size = Vector3.new(PLOT_SIZE + 2, 1, PLOT_SIZE + 2), CFrame = cf * CFrame.new(0, -0.05, 0), Color = Color3.fromRGB(255, 255, 255) })
	local floor = part(model, { Name = "Floor", Size = Vector3.new(PLOT_SIZE, 1.1, PLOT_SIZE), CFrame = cf, Color = Color3.fromRGB(240, 220, 175), Material = Enum.Material.Plastic })
	local walkway = part(model, { Name = "Walkway", Size = Vector3.new(8, 0.2, 26), CFrame = cf * CFrame.new(0, 0.6, -half + 13), Color = Color3.fromRGB(255, 150, 45), Material = Enum.Material.Plastic })
	applyStuds(floor, 4 / 3)
	applyStuds(walkway, 4 / 3)

	-- Wooden beams around the edge (gap at the entrance), with a strip of the plot's color
	for _, x in { -half + 0.6, half - 0.6 } do
		part(model, { Name = "EdgeBeam", Size = Vector3.new(1.2, 1, PLOT_SIZE), CFrame = cf * CFrame.new(x, 0.9, 0), Color = WOOD, Material = Enum.Material.Wood })
	end
	for _, x in { -half / 2 - 4, half / 2 + 4 } do
		part(model, { Name = "EdgeBeam", Size = Vector3.new(half - 8, 1, 1.2), CFrame = cf * CFrame.new(x, 0.9, -half + 0.6), Color = WOOD, Material = Enum.Material.Wood })
		part(model, { Name = "ColorStrip", Size = Vector3.new(half - 8, 0.2, 0.6), CFrame = cf * CFrame.new(x, 1.45, -half + 0.6), Color = color, Material = Enum.Material.Neon, CanCollide = false })
	end

	-- Rocky cliff along the back and the back corners, with glowing ore in it
	local cliff = Random.new(spot.number * 7)
	for x = -half + 2, half - 2, 5 do
		local height = cliff:NextNumber(9, 15)
		part(model, {
			Name = "Cliff",
			Size = Vector3.new(cliff:NextNumber(6, 8), height, cliff:NextNumber(5, 7)),
			CFrame = cf * CFrame.new(x, height / 2 + 0.5, half - 2.5) * CFrame.Angles(0, cliff:NextNumber(-0.3, 0.3), cliff:NextNumber(-0.08, 0.08)),
			Color = ROCK:Lerp(Color3.fromRGB(70, 62, 58), cliff:NextNumber()),
			Material = Enum.Material.Slate,
		}):SetAttribute("Shade", cliff:NextNumber())
		if cliff:NextNumber() < 0.6 then
			part(model, {
				Name = "WallOre",
				Size = Vector3.new(1, 1.6, 1),
				CFrame = cf * CFrame.new(x + cliff:NextNumber(-2, 2), cliff:NextNumber(2, height - 2), half - 5.6) * CFrame.Angles(cliff:NextNumber(-0.6, 0.6), 0, cliff:NextNumber(-0.6, 0.6)),
				Color = ORE_COLORS[cliff:NextInteger(1, #ORE_COLORS)],
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
		end
	end
	for _, x in { -half + 1.8 } do -- (the right side has the rails)
		for z = 4, half - 6, 6 do
			local height = cliff:NextNumber(4, 8)
			part(model, {
				Name = "Cliff",
				Size = Vector3.new(cliff:NextNumber(2.5, 3.5), height, cliff:NextNumber(5, 7)),
				CFrame = cf * CFrame.new(x, height / 2 + 0.5, z) * CFrame.Angles(0, cliff:NextNumber(-0.3, 0.3), 0),
				Color = ROCK:Lerp(Color3.fromRGB(70, 62, 58), cliff:NextNumber()),
				Material = Enum.Material.Slate,
			}):SetAttribute("Shade", cliff:NextNumber())
		end
	end

	-- A mine tunnel in the back wall, with rails coming out of it to the minecart
	local tunnel = cf * CFrame.new(half - 3.5, 0.5, half - 5.4)
	part(model, { Name = "TunnelDark", Size = Vector3.new(5, 7, 0.4), CFrame = tunnel * CFrame.new(0, 4, 0.6), Color = Color3.fromRGB(15, 12, 12), CanCollide = false })
	mineFrame(model, tunnel, 6, 8, 1)
	railTrack(model, cf, Vector3.new(half - 3.5, 0, half - 6), Vector3.new(half - 3.5, 0, half - 14)) -- (buried until the back is dug out)

	-- Entrance: a big timber mine frame with the owner's sign hanging from it
	local entrance = cf * CFrame.new(0, 0.5, -half + 0.6)
	mineFrame(model, entrance, 13, 11, 1.4)
	for _, side in { -1, 1 } do
		part(model, { Name = "Chain", Size = Vector3.new(0.15, 1.4, 0.15), CFrame = entrance * CFrame.new(side * 4.5, 9.9, 0), Color = Color3.fromRGB(90, 90, 95), Material = Enum.Material.Metal })
	end
	local sign = part(model, { Name = "Sign", Size = Vector3.new(11, 2.6, 0.3), CFrame = entrance * CFrame.new(0, 8, 0), Color = Color3.fromRGB(170, 125, 85), Material = Enum.Material.WoodPlanks })
	part(model, { Name = "SignTrim", Size = Vector3.new(11.6, 0.3, 0.4), CFrame = entrance * CFrame.new(0, 6.6, 0), Color = color, Material = Enum.Material.Neon, CanCollide = false })
	plot.signLabels[1] = surfaceText(sign, Enum.NormalId.Front)
	plot.signLabels[2] = surfaceText(sign, Enum.NormalId.Back)
	-- Visitors can like the plot (players' screens hide this on your own plot)
	local likePrompt = Instance.new("ProximityPrompt")
	likePrompt.ObjectText = "Plot"
	likePrompt.ActionText = "Like"
	likePrompt.HoldDuration = 0.3
	likePrompt.MaxActivationDistance = 14
	likePrompt.RequiresLineOfSight = false
	likePrompt.KeyboardKeyCode = Enum.KeyCode.E
	likePrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	likePrompt.Enabled = false
	CollectionService:AddTag(likePrompt, "LikePrompt")
	likePrompt.Parent = part(model, { Name = "LikeSpot", Size = Vector3.new(1, 1, 1), CFrame = entrance * CFrame.new(0, 3, -2), Transparency = 1, CanCollide = false, CanQuery = false })
	likePrompt.Triggered:Connect(function(player)
		if plot.owner and plot.owner ~= player then
			PlotCustom.Like(player, plot.owner)
		end
	end)

	-- Mine slots: rocky ore deposits with glowing crystals poking out
	for index, offset in SLOT_SPOTS do
		local base = cf * CFrame.new(offset)
		local golden = index == GOLDEN_SLOT
		local pedestal = part(model, {
			Name = golden and "GoldenSlot" or ("MineSlot" .. index),
			Size = Vector3.new(6, 2.4, 6),
			CFrame = base * CFrame.new(0, 1.7, 0),
			Color = golden and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(150, 140, 135),
			Material = golden and Enum.Material.Foil or Enum.Material.Slate,
		})
		if golden then
			-- a glowing gold rim and sparkles so it stands out
			part(model, { Name = "GoldenRim", Size = Vector3.new(6.6, 0.4, 6.6), CFrame = base * CFrame.new(0, 0.7, 0), Color = Color3.fromRGB(255, 220, 90), Material = Enum.Material.Neon, CanCollide = false })
			local sparkles = Instance.new("Sparkles")
			sparkles.SparkleColor = Color3.fromRGB(255, 220, 90)
			sparkles.Parent = pedestal
		end
		for i, crystal in { { -2.3, 2.2, 0.5 }, { 2.4, 2.1, 0.9 }, { 2.1, -2.3, -0.4 } } do
			part(model, {
				Name = "Ore",
				Size = Vector3.new(0.8, 1.6, 0.8),
				CFrame = base * CFrame.new(crystal[1], 3, crystal[2]) * CFrame.Angles(crystal[3], 0, -crystal[3]),
				Color = golden and Color3.fromRGB(255, 215, 70) or ORE_COLORS[(index + i) % #ORE_COLORS + 1],
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
		end
		local label = surfaceText(pedestal, Enum.NormalId.Front)
		local prompt = makePrompt(pedestal, golden and "Golden Mine Slot" or ("Mine Slot " .. index))
		local slot = { pedestal = pedestal, label = label, prompt = prompt, rock = nil }
		plot.slots[index] = slot
		prompt.Triggered:Connect(function(player)
			onSlotPrompt(plot, index, player)
		end)
	end

	-- Mining Speed board: left of the walkway near the entrance, facing it, with a little roof and a lantern
	-- (it's its own model so it can move out as the plot grows: see placeStations)
	local boardModel = Instance.new("Model")
	boardModel.Name = "SpeedBoard"
	boardModel.Parent = model
	local boardSpot = stationCFrame(cf, 1, "Board")
	boardModel.WorldPivot = boardSpot
	for _, side in { -1, 1 } do
		part(boardModel, { Name = "BoardPost", Size = Vector3.new(0.7, 7.6, 0.7), CFrame = boardSpot * CFrame.new(side * 5, 3.8, 0.3), Color = DARK_WOOD, Material = Enum.Material.Wood })
	end
	part(boardModel, { Name = "BoardRoof", Size = Vector3.new(11.6, 0.4, 2.6), CFrame = boardSpot * CFrame.new(0, 7.7, -0.4) * CFrame.Angles(math.rad(-20), 0, 0), Color = DARK_WOOD, Material = Enum.Material.WoodPlanks })
	part(boardModel, { Name = "BoardTrim", Size = Vector3.new(9.4, 0.3, 0.5), CFrame = boardSpot * CFrame.new(0, 1.55, 0), Color = color, Material = Enum.Material.Neon, CanCollide = false })
	lantern(boardModel, boardSpot * CFrame.new(0, 7.1, -1.1))
	local board = part(boardModel, { Name = "UpgradeBoard", Size = Vector3.new(9, 4.6, 0.4), CFrame = boardSpot * CFrame.new(0, 4, 0), Color = Color3.fromRGB(160, 115, 75), Material = Enum.Material.WoodPlanks })
	plot.board = surfaceText(board, Enum.NormalId.Front)
	plot.upgradePrompt = makePrompt(board, "Mining Speed")
	plot.upgradePrompt.Triggered:Connect(function(player)
		onUpgradePrompt(plot, player)
	end)
	-- a second prompt: level up the plot (digs out more room and unlocks the next mine slot)
	plot.levelPrompt = makePrompt(board, "Plot Level")
	plot.levelPrompt.KeyboardKeyCode = Enum.KeyCode.R
	plot.levelPrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	plot.levelPrompt.UIOffset = Vector2.new(0, 80)
	plot.levelPrompt.Triggered:Connect(function(player)
		if plot.owner == player then
			PlotCustom.LevelUp(player)
		end
	end)

	-- Minecart on a short bit of track right of the walkway, opposite the Mining Speed board:
	-- walk into it to collect your coins. Its -Z faces the walkway.
	local cartModel = Instance.new("Model")
	cartModel.Name = "Minecart"
	cartModel.Parent = model
	local cartCFrame = stationCFrame(cf, 1, "Cart")
	cartModel.WorldPivot = cartCFrame
	local cartSpot = cf:Inverse() * cartCFrame.Position
	railTrack(cartModel, cf, Vector3.new(cartSpot.X, 0, cartSpot.Z - 5.5), Vector3.new(cartSpot.X, 0, cartSpot.Z + 5.5))
	plot.cartCFrame = cartCFrame
	model:SetAttribute("CartPosition", (cartCFrame * CFrame.new(0, 3, 0)).Position)
	local metal = Color3.fromRGB(85, 80, 90)
	part(cartModel, { Name = "CartBottom", Size = Vector3.new(6.4, 0.4, 4.4), CFrame = cartCFrame * CFrame.new(0, 1.2, 0), Color = metal, Material = Enum.Material.Metal })
	for _, x in { -3, 3 } do
		part(cartModel, { Name = "CartSide", Size = Vector3.new(0.4, 2.6, 4.4), CFrame = cartCFrame * CFrame.new(x, 2.3, 0), Color = metal, Material = Enum.Material.Metal })
	end
	for _, z in { -2, 2 } do
		part(cartModel, { Name = "CartSide", Size = Vector3.new(6.4, 2.6, 0.4), CFrame = cartCFrame * CFrame.new(0, 2.3, z), Color = metal, Material = Enum.Material.Metal })
		part(cartModel, { Name = "CartTrim", Size = Vector3.new(6.6, 0.35, 0.5), CFrame = cartCFrame * CFrame.new(0, 3.6, z), Color = color, Material = Enum.Material.Neon, CanCollide = false })
	end
	for _, x in { -2.2, 2.2 } do
		for _, z in { -1.2, 1.2 } do
			part(cartModel, {
				Name = "CartWheel",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.4, 1.3, 1.3),
				CFrame = cartCFrame * CFrame.new(x, 0.9, z) * CFrame.Angles(0, math.rad(90), 0),
				Color = Color3.fromRGB(35, 35, 40),
				Material = Enum.Material.Metal,
			})
		end
	end
	plot.gold = part(cartModel, { Name = "CartGold", Size = Vector3.new(5.6, 1, 3.6), CFrame = cartCFrame * CFrame.new(0, 1.9, 0), Color = Color3.fromRGB(255, 200, 50), Material = Enum.Material.Neon, CanCollide = false, Transparency = 1 })
	local goldLight = Instance.new("PointLight")
	goldLight.Color = Color3.fromRGB(255, 205, 60)
	goldLight.Range = 12
	goldLight.Parent = plot.gold
	local hitbox = part(cartModel, { Name = "CollectZone", Size = Vector3.new(8, 6, 7), CFrame = cartCFrame * CFrame.new(0, 3, 0), Transparency = 1, CanCollide = false })
	-- sign above the cart
	local padSign = part(cartModel, { Name = "CollectSign", Size = Vector3.new(9, 3.8, 0.4), CFrame = cartCFrame * CFrame.new(0, 6.9, 2.7), Color = Color3.fromRGB(160, 115, 75), Material = Enum.Material.WoodPlanks })
	for _, side in { -1, 1 } do
		part(cartModel, { Name = "SignPost", Size = Vector3.new(0.7, 9.4, 0.7), CFrame = cartCFrame * CFrame.new(side * 5, 4.7, 3), Color = DARK_WOOD, Material = Enum.Material.Wood })
	end
	part(cartModel, { Name = "SignRoof", Size = Vector3.new(11.6, 0.4, 2.6), CFrame = cartCFrame * CFrame.new(0, 9.5, 2.3) * CFrame.Angles(math.rad(-20), 0, 0), Color = DARK_WOOD, Material = Enum.Material.WoodPlanks })
	part(cartModel, { Name = "SignTrim", Size = Vector3.new(9.4, 0.3, 0.5), CFrame = cartCFrame * CFrame.new(0, 4.85, 2.7), Color = color, Material = Enum.Material.Neon, CanCollide = false })
	lantern(cartModel, cartCFrame * CFrame.new(0, 8.9, 1.6))
	plot.storedLabel = surfaceText(padSign, Enum.NormalId.Front)
	plot.storedLabel.TextColor3 = Color3.fromRGB(255, 225, 120)

	-- a pile of mined ore behind the minecart, and a stop block at the end of its rails
	local orePile = Random.new(plot.number)
	for i = 1, 9 do
		local size = orePile:NextNumber(0.9, 1.7)
		part(cartModel, {
			Name = "OrePile",
			Size = Vector3.one * size,
			CFrame = cartCFrame * CFrame.new(-8.5 + orePile:NextNumber(-1.6, 1.6), size / 2 + (i > 6 and 0.9 or 0), 0.5 + orePile:NextNumber(-1.4, 1.4)) * CFrame.Angles(orePile:NextNumber(0, 3), orePile:NextNumber(0, 3), 0),
			Color = i % 3 == 0 and ORE_COLORS[orePile:NextInteger(1, #ORE_COLORS)] or Color3.fromRGB(110, 100, 95),
			Material = i % 3 == 0 and Enum.Material.Neon or Enum.Material.Slate,
			CanCollide = false,
		})
	end
	for _, z in { -1.4, 1.4 } do
		part(cartModel, { Name = "BufferPost", Size = Vector3.new(0.6, 2.2, 0.6), CFrame = cartCFrame * CFrame.new(-5.8, 1.1, z), Color = DARK_WOOD, Material = Enum.Material.Wood })
	end
	part(cartModel, { Name = "Buffer", Size = Vector3.new(0.8, 0.8, 3.8), CFrame = cartCFrame * CFrame.new(-5.8, 1.9, 0), Color = Color3.fromRGB(205, 50, 45) })

	plot.boardModel = boardModel
	plot.cartModel = cartModel
	plot.stationLevel = 1
	-- move them out once the rock for a new level has been blasted away (server/PlotCustom.luau sets DugLevel)
	model:GetAttributeChangedSignal("DugLevel"):Connect(function()
		placeStations(plot, model:GetAttribute("DugLevel") or 1)
	end)

	local lastCollect = {}
	hitbox.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player or player ~= plot.owner then
			return
		end
		if lastCollect[player] and os.clock() - lastCollect[player] < 1 then
			return
		end
		lastCollect[player] = os.clock()
		local plotData = PlayerData.GetPlot(player)
		local amount = plotData and math.floor(plotData.Stored)
		if not amount or amount < 1 then
			return
		end
		plotData.Stored -= amount
		PlayerData.AddCoins(player, amount)
		Remotes.Toast:FireClient(player, "+" .. formatNumber(amount) .. " coins from your mine!", Color3.fromRGB(255, 215, 90))
		refreshStored(plot)
	end)

	decorate(model, cf, half, color)
	PlotCustom.Prepare(plot) -- remembers the normal look, so themes can change it and change it back

	model.Parent = workspace:FindFirstChild("Plots")
	table.insert(plots, plot)
	refreshAll(plot)
end

function Plots.Build()
	PlotCustom.Setup(function(player)
		return plotOf[player]
	end, refreshAll)
	local folder = Instance.new("Folder")
	folder.Name = "Plots"
	folder.Parent = workspace
	for i = 1, math.min(settings.Count, #PLOT_SPOTS) do
		buildPlot(PLOT_SPOTS[i])
	end

	-- Mining: every second, each plot's rocks add coins to its pile
	task.spawn(function()
		while true do
			task.wait(1)
			for _, plot in plots do
				local plotData = plot.owner and PlayerData.GetPlot(plot.owner)
				if plotData then
					for index, key in plotData.Slots do
						if key ~= "" and isUnlocked(plot.owner, plotData, index) then
							plotData.Stored += mineRate(plot.owner, key, index)
						end
					end
					refreshStored(plot)
				end
			end
		end
	end)
end

-- Puts the player's character at their plot's entrance, looking toward the middle
local function sendHome(player)
	local plot = plotOf[player]
	local character = player.Character
	if not plot or not character or not character:FindFirstChild("HumanoidRootPart") then
		return
	end
	local entrance = plot.model:GetAttribute("Entrance")
	local lookAt = Vector3.new(Plots.Hub.X, entrance.Y, Plots.Hub.Z)
	character:PivotTo(CFrame.lookAt(entrance, lookAt))
end

-- Gives a player a free plot (call after their data has loaded)
function Plots.Assign(player)
	if plotOf[player] or not PlayerData.GetPlot(player) then
		return
	end
	for _, plot in plots do
		if not plot.owner then
			plot.owner = player
			plotOf[player] = plot
			PlotCustom.Apply(plot)
			refreshAll(plot)
			local report = PlayerData.TakeOfflineReport(player)
			if report then
				local hours = report.seconds // 3600
				local minutes = (report.seconds % 3600) // 60
				local away = hours > 0 and (hours .. "h " .. minutes .. "m") or (minutes .. "m")
				Remotes.Announce:FireClient(
					player,
					"Welcome back! Your rocks mined " .. formatNumber(report.coins) .. " coins while you were away (" .. away .. ").\nGrab them from your minecart!",
					6
				)
				if report.capped then
					Remotes.Toast:FireClient(player, "Offline mining stops after " .. Config.OfflineEarnings.MaxHours .. " hours, so come back often!", Color3.fromRGB(255, 215, 90))
				end
			else
				Remotes.Toast:FireClient(player, "Welcome to your plot! Put a rock in a mine slot to start earning.", Color3.fromRGB(140, 255, 150))
			end
			-- you always spawn at your own plot
			sendHome(player)
			player.CharacterAdded:Connect(function(character)
				character:WaitForChild("HumanoidRootPart", 10)
				task.wait(0.1)
				if plotOf[player] == plot and not workspace:GetAttribute("RaceActive") then
					sendHome(player)
				end
			end)
			-- the "x2" from Double Coins changes the mining numbers
			for _, boost in { "DoubleCoins", "FriendCount", "ExtraSlot" } do
				player:GetAttributeChangedSignal(boost):Connect(function()
					if plotOf[player] == plot then
						refreshAll(plot)
					end
				end)
			end
			return
		end
	end
	Remotes.Toast:FireClient(player, "All plots are taken right now, sorry!", Color3.fromRGB(255, 160, 120))
end

function Plots.Release(player)
	local plot = plotOf[player]
	if not plot then
		return
	end
	plotOf[player] = nil
	plot.owner = nil
	PlotCustom.Apply(plot)
	refreshAll(plot)
end

return Plots
