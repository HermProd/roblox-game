-- Effects everyone can see when someone rolls or mutates a rock.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Remotes = require(script.Parent.Remotes)

local Celebrate = {}

-- When the rock pops out on the player's screen (after the suspense part)
Celebrate.RevealDelay = Config.RevealShakeTime + 0.3

-- Adds a sparkle emitter to a part, used for bursts later.
function Celebrate.MakeEmitter(part)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Burst"
	emitter.Enabled = false
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
	emitter.Lifetime = NumberRange.new(0.8, 1.4)
	emitter.Speed = NumberRange.new(12, 22)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 3
	emitter.LightEmission = 0.6
	emitter.Parent = part
	return emitter
end

-- A burst of sparkles in the rock's color, timed with the reveal.
-- Rarer rocks make a bigger burst.
function Celebrate.Burst(emitter, key)
	local _, mutation = RockData.Parse(key)
	local rarity = RockData.GetRarity(key)
	task.delay(Celebrate.RevealDelay, function()
		emitter.Color = ColorSequence.new(mutation and mutation.Color or rarity.Color)
		emitter:Emit(10 + rarity.Order * 10 + (mutation and 30 or 0))
	end)
end

-- Tells everyone else about Legendary, Mythic and Rainbow pulls.
function Celebrate.AnnounceBigPull(player, key, verb)
	local _, mutation = RockData.Parse(key)
	local rarity = RockData.GetRarity(key)
	local isBig = rarity.Order >= RockData.RarityByName.Legendary.Order or (mutation and mutation.Name == "Rainbow")
	if not isBig then
		return
	end
	local article = rarity.Name == "Uncommon" and "an" or "a"
	local message = player.DisplayName .. " " .. verb .. " " .. article .. " " .. rarity.Name:upper() .. " " .. RockData.GetDisplayName(key) .. "!"
	task.delay(Celebrate.RevealDelay, function()
		for _, other in Players:GetPlayers() do
			if other ~= player then
				Remotes.Announce:FireClient(other, message, 4)
			end
		end
	end)
end

return Celebrate
