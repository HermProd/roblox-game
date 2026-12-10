-- The Rock Rollers: walk up, press E (or X on a controller), pay coins, get a random rock.
-- Pricier rollers have better odds. Their prices and odds live in Config.Rollers.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local RockModel = require(script.Parent.RockModel)
local Celebrate = require(script.Parent.Celebrate)
local Quests = require(script.Parent.Quests)

local RollMachine = {}

-- Rollers stand in a row in front of spawn, cheapest on the left
local ROW_Z = -40
local SPACING = 24

local rng = Random.new()

local function formatNumber(n)
	local withCommas = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return withCommas
end

local function formatPercent(p)
	if p == math.floor(p) then
		return string.format("%d%%", p)
	end
	return string.format("%.1f%%", p)
end

local emitters = {} -- [rollerIndex] = sparkle emitter in that roller's dome

-- Picks a rock and gives it to the player, with the reveal, effects and quest progress.
local function giveRoll(player, roller, emitter)
	local rock = RockData.RollRandom(rng, roller.Weights)
	PlayerData.AddRock(player, rock.Id, Celebrate.RevealDelay)
	Remotes.RollResult:FireClient(player, rock.Id)
	if emitter then
		Celebrate.Burst(emitter, rock.Id)
	end
	Celebrate.AnnounceBigPull(player, rock.Id, "rolled")

	Quests.Increment(player, "Roll", 1)
	if RockData.GetRarity(rock.Id).Order >= RockData.RarityByName.Rare.Order then
		Quests.Increment(player, "RollRare", 1)
	end
end

-- A free roll from a reward (quests, gifts). Works even if a reveal is playing; it waits its turn.
function RollMachine.FreeRoll(player, rollerIndex)
	local roller = Config.Rollers[rollerIndex]
	if not roller then
		return
	end
	PlayerData.TryStartReveal(player) -- restart the lock so they can't roll during this reveal
	giveRoll(player, roller, emitters[rollerIndex])
end

local function roll(player, roller, emitter)
	if not PlayerData.TryStartReveal(player) then
		return -- still watching the last roll
	end

	if not PlayerData.SpendCoins(player, roller.Cost) then
		PlayerData.CancelReveal(player)
		Remotes.Announce:FireClient(player, "Not enough coins! The " .. roller.Name .. " costs " .. formatNumber(roller.Cost) .. ".", 2)
		return
	end

	giveRoll(player, roller, emitter)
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

local function buildRoller(roller, origin, index)
	local model = Instance.new("Model")
	model.Name = roller.Name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local base = part(model, {
		Name = "Base",
		Size = Vector3.new(8, 5, 8),
		CFrame = origin * CFrame.new(0, 2.5, 0),
		Color = Color3.fromRGB(250, 248, 255),
		Material = Enum.Material.SmoothPlastic,
	})
	part(model, {
		Name = "Trim",
		Size = Vector3.new(8.6, 0.6, 8.6),
		CFrame = origin * CFrame.new(0, 5.3, 0),
		Color = roller.Color,
		Material = Enum.Material.Neon,
	})
	local dome = part(model, {
		Name = "Dome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 7,
		CFrame = origin * CFrame.new(0, 8.8, 0),
		Color = roller.Color:Lerp(Color3.new(1, 1, 1), 0.6),
		Material = Enum.Material.Glass,
		Transparency = 0.6,
		CanCollide = false,
	})

	-- Show off the kinds of rocks this roller can give, rarest first
	local display = {}
	for i = #RockData.Rarities, 1, -1 do
		local rarity = RockData.Rarities[i]
		if (roller.Weights[rarity.Name] or 0) > 0 then
			for _, rock in RockData.Rocks do
				if rock.Rarity == rarity.Name and #display < 5 then
					table.insert(display, rock.Id)
				end
			end
		end
	end
	for i, rockId in display do
		local angle = (i / #display) * math.pi * 2
		local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local spot = (origin * CFrame.new(outward * 1.6 + Vector3.new(0, 6.6, 0))).Position
		local rock = RockModel.Create(rockId, 1.5)
		rock.Anchored = true
		rock.CanCollide = false
		rock.CFrame = CFrame.lookAt(spot, spot + outward) -- face looking out of the dome
		-- players' screens make these circle around inside the dome (client/PetAnimator.luau)
		rock:SetAttribute("OrbitCenter", (origin * CFrame.new(0, 6.6, 0)).Position)
		rock:SetAttribute("OrbitAngle", angle)
		CollectionService:AddTag(rock, "DisplayRock")
		rock.Parent = model
	end

	-- Name and price
	local sign = RockModel.AddLabel(base, roller.Name:upper() .. "\n" .. formatNumber(roller.Cost) .. " coins", roller.Color:Lerp(Color3.new(1, 1, 1), 0.3), 12.5)
	sign.Size = UDim2.fromOffset(240, 64)

	-- Odds, printed on the front of the machine (the side facing spawn)
	local lines = {}
	for _, rarity in RockData.Rarities do
		local weight = roller.Weights[rarity.Name] or 0
		if weight > 0 then
			table.insert(lines, string.format('<font color="#%s">%s %s</font>', rarity.Color:ToHex(), rarity.Name, formatPercent(weight)))
		end
	end
	local screen = Instance.new("SurfaceGui")
	screen.Face = Enum.NormalId.Back -- +Z side, toward spawn
	screen.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	screen.PixelsPerStud = 40
	screen.Parent = base
	local oddsLabel = Instance.new("TextLabel")
	oddsLabel.Size = UDim2.fromScale(0.9, 0.85)
	oddsLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	oddsLabel.Position = UDim2.fromScale(0.5, 0.5)
	oddsLabel.BackgroundTransparency = 1
	oddsLabel.Font = Enum.Font.FredokaOne
	oddsLabel.RichText = true
	oddsLabel.TextScaled = true
	oddsLabel.TextStrokeTransparency = 0
	oddsLabel.Text = table.concat(lines, "\n")
	oddsLabel.Parent = screen

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Roll (" .. formatNumber(roller.Cost) .. " coins)"
	prompt.ObjectText = roller.Name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = base
	CollectionService:AddTag(prompt, "RollPrompt") -- players' screens hide it during a reveal
	local emitter = Celebrate.MakeEmitter(dome)
	emitters[index] = emitter
	prompt.Triggered:Connect(function(player)
		roll(player, roller, emitter)
	end)

	model.PrimaryPart = base
	model.Parent = workspace
end

function RollMachine.Build()
	local count = #Config.Rollers
	for i, roller in Config.Rollers do
		local x = (i - (count + 1) / 2) * SPACING
		buildRoller(roller, CFrame.new(x, 0, ROW_Z), i)
	end
end

return RollMachine
