-- The Sell Station on the plaza: a market stall where you sell rocks and pets you don't want
-- anymore (selling pets is handled in server/Pets.luau).
-- Each rock sells for half of what its roller costs per roll (Config.SellFraction),
-- or 3/4 if it's mutated (Config.MutatedSellFraction). Rocks mining on your plot can't be sold.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Hub = require(script.Parent.Hub)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local SellStation = {}

-- How many coins one of this rock sells for
function SellStation.Price(key)
	local rock, mutation = RockData.Parse(key)
	local roller = rock and Config.Rollers[rock.Roller]
	local fraction = mutation and Config.MutatedSellFraction or Config.SellFraction
	return roller and math.floor(roller.Cost * fraction) or 0
end

local function formatNumber(n)
	local s = tostring(math.floor(n))
	while true do
		local replaced, count = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		s = replaced
		if count == 0 then
			return s
		end
	end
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

local function signText(target, face, lines)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = target
	for i, line in lines do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.05, line.y)
		label.Size = UDim2.fromScale(0.9, line.height)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.Text = line.text
		label.TextColor3 = line.color
		label.TextStrokeTransparency = 0.2
		label.LayoutOrder = i
		label.Parent = gui
	end
end

function SellStation.Build()
	local cf = Hub.SellCFrame() -- -Z = the front, facing the fountain
	local model = Instance.new("Model")
	model.Name = "SellStation"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local wood = Color3.fromRGB(165, 115, 70)
	local darkWood = Color3.fromRGB(110, 75, 45)
	local gold = Color3.fromRGB(255, 205, 60)

	-- Wooden deck
	part(model, { Name = "Deck", Size = Vector3.new(16, 0.8, 11), CFrame = cf * CFrame.new(0, 0.5, 0), Color = darkWood, Material = Enum.Material.WoodPlanks })

	-- Counter across the front, with a gold trim
	local counter = part(model, { Name = "Counter", Size = Vector3.new(13, 3.4, 2.4), CFrame = cf * CFrame.new(0, 2.6, -3.4), Color = wood, Material = Enum.Material.WoodPlanks })
	part(model, { Name = "CounterTop", Size = Vector3.new(13.6, 0.4, 3), CFrame = cf * CFrame.new(0, 4.5, -3.4), Color = darkWood, Material = Enum.Material.Wood })
	part(model, { Name = "CounterTrim", Size = Vector3.new(13.2, 0.4, 0.2), CFrame = cf * CFrame.new(0, 3.6, -4.65), Color = gold, Material = Enum.Material.Neon, CanCollide = false })

	-- Four posts holding up a striped awning
	for _, x in { -7.2, 7.2 } do
		for _, z in { -4.8, 4.8 } do
			part(model, { Name = "Post", Size = Vector3.new(0.8, 10, 0.8), CFrame = cf * CFrame.new(x, 5.4, z), Color = darkWood, Material = Enum.Material.Wood })
		end
	end
	local stripes = 8
	for i = 1, stripes do
		local x = -8 + (i - 0.5) * (16 / stripes)
		part(model, {
			Name = "Awning",
			Size = Vector3.new(16 / stripes, 0.3, 12.5),
			CFrame = cf * CFrame.new(x, 10.6, -0.4) * CFrame.Angles(math.rad(12), 0, 0),
			Color = i % 2 == 0 and Color3.new(1, 1, 1) or Color3.fromRGB(240, 175, 40),
			Material = Enum.Material.Fabric,
		})
		-- scalloped edge hanging down at the front
		part(model, {
			Name = "AwningFlap",
			Size = Vector3.new(16 / stripes, 1, 0.2),
			CFrame = cf * CFrame.new(x, 9.4, -6.6),
			Color = i % 2 == 0 and Color3.new(1, 1, 1) or Color3.fromRGB(240, 175, 40),
			Material = Enum.Material.Fabric,
			CanCollide = false,
		})
	end

	-- Big sign on top
	local sign = part(model, { Name = "Sign", Size = Vector3.new(12, 3.4, 0.4), CFrame = cf * CFrame.new(0, 13.4, -3), Color = darkWood, Material = Enum.Material.WoodPlanks })
	part(model, { Name = "SignTrim", Size = Vector3.new(12.6, 4, 0.3), CFrame = cf * CFrame.new(0, 13.4, -2.85), Color = gold, Material = Enum.Material.Neon, CanCollide = false })
	local lines = {
		{ text = "SELL STATION", y = 0.05, height = 0.55, color = gold },
		{ text = "Sell rocks and pets", y = 0.62, height = 0.3, color = Color3.new(1, 1, 1) },
	}
	signText(sign, Enum.NormalId.Front, lines)
	signText(sign, Enum.NormalId.Back, lines)

	-- On the counter: piles of coins and a balance scale
	for i, spot in { Vector3.new(-4.5, 0, 0), Vector3.new(-3.2, 0, 0.5), Vector3.new(4.2, 0, 0.2) } do
		for level = 1, 4 - i do
			part(model, {
				Name = "Coins",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.3, 1.2 - level * 0.12, 1.2 - level * 0.12),
				CFrame = cf * CFrame.new(spot + Vector3.new(0, 4.6 + level * 0.3, -3.4)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = gold,
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
		end
	end
	local scale = cf * CFrame.new(0.5, 4.7, -3.4)
	local brass = Color3.fromRGB(205, 160, 70)
	part(model, { Name = "ScalePole", Size = Vector3.new(0.25, 2.4, 0.25), CFrame = scale * CFrame.new(0, 1.2, 0), Color = brass, Material = Enum.Material.Metal, CanCollide = false })
	part(model, { Name = "ScaleBar", Size = Vector3.new(3.2, 0.2, 0.2), CFrame = scale * CFrame.new(0, 2.4, 0), Color = brass, Material = Enum.Material.Metal, CanCollide = false })
	for _, x in { -1.5, 1.5 } do
		part(model, { Name = "ScaleString", Size = Vector3.new(0.08, 1.2, 0.08), CFrame = scale * CFrame.new(x, 1.8, 0), Color = brass, CanCollide = false })
		part(model, { Name = "ScalePan", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 1.3, 1.3), CFrame = scale * CFrame.new(x, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = brass, Material = Enum.Material.Metal, CanCollide = false })
	end

	-- Crates of rocks and a barrel behind the counter
	for i, spot in { Vector3.new(-4.5, 0, 2.5), Vector3.new(4.5, 0, 2.8) } do
		part(model, { Name = "Crate", Size = Vector3.new(3, 2.6, 3), CFrame = cf * CFrame.new(spot + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, i * 0.3, 0), Color = wood, Material = Enum.Material.WoodPlanks })
		for j = 1, 3 do
			part(model, {
				Name = "CrateRock",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 1.1,
				CFrame = cf * CFrame.new(spot + Vector3.new((j - 2) * 0.8, 3.7, (j % 2) * 0.5)),
				Color = Color3.fromRGB(130 + j * 20, 125 + j * 15, 120),
				Material = Enum.Material.Slate,
				CanCollide = false,
			})
		end
	end

	-- a warm light under the awning
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 215, 140)
	light.Range = 18
	light.Brightness = 1
	light.Parent = sign

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Sell rocks & pets"
	prompt.ObjectText = "Sell Station"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = counter
	CollectionService:AddTag(prompt, "RollPrompt") -- players' screens hide it during a reveal
	prompt.Triggered:Connect(function(player)
		Remotes.OpenSell:FireClient(player)
	end)

	model.Parent = workspace
end

-- player -> server: sell `amount` of rock `key`. Returns how many coins they got (0 if nothing sold).
Remotes.SellRock.OnServerInvoke = function(player, key, amount)
	if type(key) ~= "string" or type(amount) ~= "number" or amount ~= amount then
		return 0
	end
	amount = math.clamp(math.floor(amount), 1, 1000000)
	local price = SellStation.Price(key)
	if price <= 0 then
		return 0
	end
	local sold = 0
	while sold < amount and PlayerData.TakeRock(player, key) do
		sold += 1
	end
	if sold == 0 then
		return 0
	end
	local coins = price * sold
	PlayerData.AddCoins(player, coins)
	Remotes.Toast:FireClient(player, "Sold " .. sold .. "x " .. RockData.GetDisplayName(key) .. " for " .. formatNumber(coins) .. " coins!", Color3.fromRGB(255, 215, 90))
	return coins
end

-- player -> server: sell every rock in your inventory (rocks mining on your plot aren't in it).
-- Returns how many coins they got.
Remotes.SellAll.OnServerInvoke = function(player)
	local data = PlayerData.Get(player)
	if not data then
		return 0
	end
	local coins, sold = 0, 0
	for key, count in table.clone(data.Rocks) do
		local price = SellStation.Price(key)
		if price > 0 then
			for _ = 1, count do
				if not PlayerData.TakeRock(player, key) then
					break
				end
				coins += price
				sold += 1
			end
		end
	end
	if sold == 0 then
		return 0
	end
	PlayerData.AddCoins(player, coins)
	Remotes.Toast:FireClient(player, "Sold " .. sold .. " rocks for " .. formatNumber(coins) .. " coins!", Color3.fromRGB(255, 215, 90))
	return coins
end

return SellStation
