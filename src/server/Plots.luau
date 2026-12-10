-- Player plots: each player gets a plot with mine slots.
--  * Put a rock in a mine slot and it mines coins nonstop: its coins/sec x the Drill Speed.
--  * Coins pile up in the plot. Walk onto the glowing Collect pad to grab them.
--  * Unlock more slots and upgrade Drill Speed with coins.
-- Rocks ONLY earn coins while they're mining. You spawn at your own plot.
-- Settings are in Config.Plots. The mining animation is on players' screens (client/PlotClient.luau).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local RockModel = require(script.Parent.RockModel)

local Plots = {}

local settings = Config.Plots
local SLOT_COUNT = #settings.SlotUnlockCosts
local PLOT_SIZE = 56

-- Where the plots are: a ring around the rollers and Mutation Station in the middle,
-- each plot's entrance facing the middle.
Plots.Hub = Vector3.new(0, 0, -20)
local RING_RADIUS = 118
local PLOT_SPOTS = {}
for i = 1, 8 do
	local angle = math.rad(22.5 + (i - 1) * 45)
	local position = Plots.Hub + Vector3.new(math.cos(angle) * RING_RADIUS, 0, math.sin(angle) * RING_RADIUS)
	-- the plot's front (-Z) looks at the hub
	table.insert(PLOT_SPOTS, { cframe = CFrame.lookAt(position, Plots.Hub), number = i })
end

-- Mine slots on the plot (relative to it: -Z is the entrance side). Front row first.
local SLOT_SPOTS = {}
for _, z in { 6, 19 } do
	for _, x in { -20, -10, 0, 10, 20 } do
		table.insert(SLOT_SPOTS, Vector3.new(x, 0, z))
	end
end

local PLOT_COLORS = {
	Color3.fromRGB(255, 120, 120), Color3.fromRGB(255, 180, 80), Color3.fromRGB(255, 225, 90), Color3.fromRGB(120, 220, 120),
	Color3.fromRGB(90, 200, 255), Color3.fromRGB(150, 130, 255), Color3.fromRGB(255, 130, 210), Color3.fromRGB(120, 230, 210),
}

local plots = {} -- list of { model, number, center, owner, slots = { {pedestal, label, prompt, rock} }, ... }
local plotOf = {} -- [player] = plot

local function formatNumber(n)
	n = math.floor(n)
	local withCommas = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return withCommas
end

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

-- How much faster mining is at a Drill Speed level (level 1 = x1)
function Plots.SpeedMultiplier(level)
	return 1 + (level - 1) * settings.SpeedPerLevel
end

function Plots.UpgradeCost(level)
	return math.floor(settings.SpeedBaseCost * settings.SpeedCostGrowth ^ (level - 1))
end

-- Coins per second one rock makes in a mine slot (speed, Rock Index bonus and Double Coins included)
local function mineRate(player, key)
	return PlayerData.MineRate(player, key)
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
	if index > plotData.Unlocked then
		local cost = settings.SlotUnlockCosts[index]
		slot.label.Text = "LOCKED\n" .. formatNumber(cost) .. " coins"
		slot.label.TextColor3 = Color3.fromRGB(255, 200, 120)
		slot.prompt.ActionText = index == plotData.Unlocked + 1 and ("Unlock (" .. formatNumber(cost) .. " coins)") or ("Unlock slot " .. (plotData.Unlocked + 1) .. " first")
		slot.pedestal.Color = Color3.fromRGB(120, 115, 130)
	elseif key == "" then
		slot.label.Text = "EMPTY\nPut a rock here"
		slot.label.TextColor3 = Color3.new(1, 1, 1)
		slot.prompt.ActionText = "Put a rock in"
		slot.pedestal.Color = Color3.fromRGB(170, 160, 150)
	else
		local rate = mineRate(player, key)
		slot.label.Text = "MINING\n+" .. formatNumber(rate) .. "/sec"
		slot.label.TextColor3 = Color3.fromRGB(140, 255, 150)
		slot.prompt.ActionText = "Take " .. RockData.GetDisplayName(key) .. " back"
		slot.pedestal.Color = Color3.fromRGB(170, 160, 150)

		local rock = RockModel.Create(key, 2.8)
		rock.Anchored = true
		rock.CanCollide = false
		rock.CanQuery = false
		local top = slot.pedestal.Position + Vector3.new(0, slot.pedestal.Size.Y / 2 + 1.4, 0)
		rock.CFrame = CFrame.lookAt(top, top + plot.cframe.LookVector) -- facing the plot's entrance
		rock:SetAttribute("BaseY", top.Y)
		rock:SetAttribute("CycleTime", 1.6 / Plots.SpeedMultiplier(plotData.SpeedLevel))
		-- dust puff when it hits the ground (players' screens make it hop and puff)
		local dust = Instance.new("ParticleEmitter")
		dust.Name = "Dust"
		dust.Rate = 0
		dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		dust.Color = ColorSequence.new(Color3.fromRGB(255, 215, 90))
		dust.Size = NumberSequence.new(0.6, 0)
		dust.Lifetime = NumberRange.new(0.4, 0.7)
		dust.Speed = NumberRange.new(4, 8)
		dust.SpreadAngle = Vector2.new(70, 70)
		dust.EmissionDirection = Enum.NormalId.Top
		dust.LightEmission = 0.6
		dust.Parent = rock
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
		return
	end
	local level = plotData.SpeedLevel
	local lines = { "DRILL SPEED", "Level " .. level .. "  (x" .. string.format("%.2f", Plots.SpeedMultiplier(level)):gsub("%.?0+$", "") .. ")" }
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
		return
	end
	local total = 0
	for _, key in plotData.Slots do
		if key ~= "" then
			total += mineRate(plot.owner, key)
		end
	end
	plot.storedLabel.Text = "COLLECT\n" .. formatNumber(plotData.Stored) .. " coins\n+" .. formatNumber(total) .. "/sec"
end

local function refreshAll(plot)
	for i = 1, SLOT_COUNT do
		refreshSlot(plot, i)
	end
	refreshBoard(plot)
	refreshStored(plot)
	if plot.owner then
		plot.signLabels[1].Text = plot.owner.DisplayName .. "'s Plot"
	else
		plot.signLabels[1].Text = "Free Plot"
	end
	plot.signLabels[2].Text = plot.signLabels[1].Text
	plot.model:SetAttribute("OwnerUserId", plot.owner and plot.owner.UserId or 0)
end

---------------------------------------------------------------- Actions

local function onSlotPrompt(plot, index, player)
	if plot.owner ~= player then
		return
	end
	local plotData = PlayerData.GetPlot(player)
	if not plotData then
		return
	end

	if index > plotData.Unlocked then
		if index ~= plotData.Unlocked + 1 then
			Remotes.Announce:FireClient(player, "Unlock slot " .. (plotData.Unlocked + 1) .. " first!", 2)
			return
		end
		local cost = settings.SlotUnlockCosts[index]
		if not PlayerData.SpendCoins(player, cost) then
			Remotes.Announce:FireClient(player, "Not enough coins! This slot costs " .. formatNumber(cost) .. ".", 2)
			return
		end
		plotData.Unlocked = index
		Remotes.Toast:FireClient(player, "Mine slot " .. index .. " unlocked!", Color3.fromRGB(140, 255, 150))
		refreshSlot(plot, index)
		if index < SLOT_COUNT then
			refreshSlot(plot, index + 1)
		end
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
	Remotes.Toast:FireClient(player, "Drill Speed is now level " .. plotData.SpeedLevel .. "!", Color3.fromRGB(255, 210, 70))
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
	if index < 1 or index > plotData.Unlocked or plotData.Slots[index] ~= "" or not RockData.Parse(key) then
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

	local plot = { model = model, number = spot.number, cframe = cf, owner = nil, slots = {}, signLabels = {} }

	part(model, { Name = "Floor", Size = Vector3.new(PLOT_SIZE, 1, PLOT_SIZE), CFrame = cf, Color = Color3.fromRGB(130, 205, 100) })
	-- colored border lines on the floor
	for _, z in { PLOT_SIZE / 2 - 0.5, -PLOT_SIZE / 2 + 0.5 } do
		part(model, { Name = "Border", Size = Vector3.new(PLOT_SIZE, 0.2, 1), CFrame = cf * CFrame.new(0, 0.55, z), Color = color, Material = Enum.Material.Neon, CanCollide = false })
	end
	for _, x in { PLOT_SIZE / 2 - 0.5, -PLOT_SIZE / 2 + 0.5 } do
		part(model, { Name = "Border", Size = Vector3.new(1, 0.2, PLOT_SIZE), CFrame = cf * CFrame.new(x, 0.55, 0), Color = color, Material = Enum.Material.Neon, CanCollide = false })
	end

	-- Owner sign at the entrance, facing the middle
	local signSpot = cf * CFrame.new(0, 0, -PLOT_SIZE / 2 + 1)
	for _, side in { -1, 1 } do
		part(model, { Name = "SignPost", Size = Vector3.new(0.6, 9, 0.6), CFrame = signSpot * CFrame.new(side * 6.5, 4.5, 0), Color = Color3.fromRGB(150, 105, 70) })
	end
	local sign = part(model, { Name = "Sign", Size = Vector3.new(13, 3, 0.4), CFrame = signSpot * CFrame.new(0, 8, 0), Color = color })
	plot.signLabels[1] = surfaceText(sign, Enum.NormalId.Front)
	plot.signLabels[2] = surfaceText(sign, Enum.NormalId.Back)

	-- Mine slots
	local oreColors = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(120, 210, 255), Color3.fromRGB(200, 120, 255), Color3.fromRGB(255, 140, 90) }
	for index, offset in SLOT_SPOTS do
		local base = cf * CFrame.new(offset)
		-- a few colorful ore chunks beside each slot
		for i, ore in { Vector3.new(-3.6, 0.5, 2.6), Vector3.new(3.6, 0.6, 2.4) } do
			part(model, {
				Name = "Ore",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * (1 + i * 0.3),
				CFrame = base * CFrame.new(ore),
				Color = oreColors[(index + i) % #oreColors + 1],
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
		end
		local pedestal = part(model, { Name = "MineSlot" .. index, Size = Vector3.new(6, 2.4, 6), CFrame = base * CFrame.new(0, 1.7, 0), Color = Color3.fromRGB(170, 160, 150), Material = Enum.Material.Cobblestone })
		local label = surfaceText(pedestal, Enum.NormalId.Front)
		local prompt = makePrompt(pedestal, "Mine Slot " .. index)
		local slot = { pedestal = pedestal, label = label, prompt = prompt, rock = nil }
		plot.slots[index] = slot
		prompt.Triggered:Connect(function(player)
			onSlotPrompt(plot, index, player)
		end)
	end

	-- Drill Speed upgrade board (left of the entrance)
	local board = part(model, { Name = "UpgradeBoard", Size = Vector3.new(9, 5, 0.5), CFrame = cf * CFrame.new(-15, 3.5, -10), Color = Color3.fromRGB(60, 55, 90) })
	plot.board = surfaceText(board, Enum.NormalId.Front)
	plot.upgradePrompt = makePrompt(board, "Drill Speed")
	plot.upgradePrompt.Triggered:Connect(function(player)
		onUpgradePrompt(plot, player)
	end)

	-- Collect pad (right of the entrance), with a sign behind it
	local pad = part(model, { Name = "CollectPad", Size = Vector3.new(9, 0.4, 9), CFrame = cf * CFrame.new(15, 0.7, -13), Color = Color3.fromRGB(255, 205, 60), Material = Enum.Material.Neon, CanCollide = false })
	local padLight = Instance.new("PointLight")
	padLight.Color = Color3.fromRGB(255, 205, 60)
	padLight.Range = 12
	padLight.Parent = pad
	local padSign = part(model, { Name = "CollectSign", Size = Vector3.new(9, 4, 0.4), CFrame = cf * CFrame.new(15, 2.5, -7.5), Color = Color3.fromRGB(60, 55, 90) })
	plot.storedLabel = surfaceText(padSign, Enum.NormalId.Front)
	plot.storedLabel.TextColor3 = Color3.fromRGB(255, 215, 90)

	local lastCollect = {}
	pad.Touched:Connect(function(hit)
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
		Remotes.Toast:FireClient(player, "+" .. formatNumber(amount) .. " coins from your mines!", Color3.fromRGB(255, 215, 90))
		refreshStored(plot)
	end)

	model.Parent = workspace:FindFirstChild("Plots")
	table.insert(plots, plot)
	refreshAll(plot)
end

function Plots.Build()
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
					for _, key in plotData.Slots do
						if key ~= "" then
							plotData.Stored += mineRate(plot.owner, key)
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
			refreshAll(plot)
			Remotes.Toast:FireClient(player, "Welcome to your plot! Put a rock in a mine slot to start earning.", Color3.fromRGB(140, 255, 150))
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
			player:GetAttributeChangedSignal("DoubleCoins"):Connect(function()
				if plotOf[player] == plot then
					refreshAll(plot)
				end
			end)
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
	refreshAll(plot)
end

return Plots
