-- The Rock Roller: walk up, press E, pay coins, get a random rock.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local RockModel = require(script.Parent.RockModel)

local RollMachine = {}

local POSITION = CFrame.new(0, 0, -30)

local rng = Random.new()
local lastRoll = setmetatable({}, { __mode = "k" })

local function roll(player)
	local now = os.clock()
	if lastRoll[player] and now - lastRoll[player] < 0.4 then
		return -- stop button-mashing from rolling twice
	end
	lastRoll[player] = now

	if not PlayerData.SpendCoins(player, Config.RollCost) then
		Remotes.Announce:FireClient(player, "Not enough coins! A roll costs " .. Config.RollCost .. ".", 2)
		return
	end

	local rock = RockData.RollRandom(rng)
	PlayerData.AddRock(player, rock.Id)
	Remotes.RollResult:FireClient(player, rock.Id)
end

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

function RollMachine.Build()
	local model = Instance.new("Model")
	model.Name = "RockRoller"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local base = part(model, {
		Name = "Base",
		Size = Vector3.new(8, 5, 8),
		CFrame = POSITION * CFrame.new(0, 2.5, 0),
		Color = Color3.fromRGB(60, 60, 85),
		Material = Enum.Material.Metal,
	})
	part(model, {
		Name = "Trim",
		Size = Vector3.new(8.6, 0.6, 8.6),
		CFrame = POSITION * CFrame.new(0, 5.3, 0),
		Color = Color3.fromRGB(255, 195, 40),
		Material = Enum.Material.Neon,
	})
	part(model, {
		Name = "Dome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 7,
		CFrame = POSITION * CFrame.new(0, 8.8, 0),
		Color = Color3.fromRGB(180, 230, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.6,
		CanCollide = false,
	})

	-- a few rocks sitting inside the dome as decoration
	local display = { "PebblePete", "MossyMo", "CrystalCleo", "LavaLarry", "GoldieNugget" }
	for i, rockId in display do
		local angle = (i / #display) * math.pi * 2
		local rock = RockModel.Create(rockId, 1.5)
		rock.Anchored = true
		rock.CanCollide = false
		local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local spot = (POSITION * CFrame.new(outward * 1.6 + Vector3.new(0, 6.6, 0))).Position
		rock.CFrame = CFrame.lookAt(spot, spot + outward) -- face looking out of the dome
		rock.Parent = model
	end

	local sign = RockModel.AddLabel(base, "ROCK ROLLER\n" .. Config.RollCost .. " coins per roll", Color3.fromRGB(255, 220, 90), 11)
	sign.Size = UDim2.fromOffset(260, 70)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Roll (" .. Config.RollCost .. " coins)"
	prompt.ObjectText = "Rock Roller"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	prompt.Triggered:Connect(roll)

	model.PrimaryPart = base
	model.Parent = workspace
end

return RollMachine
