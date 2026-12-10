-- Weather events: every so often it rains, snows, storms, or (rarely) stars fall.
-- While a weather is happening, rolls can come out with its exclusive mutation.
-- Settings are in Config.Weather. Players' screens show the rain, snow etc. (client/Weather.luau)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Remotes = require(script.Parent.Remotes)

local Weather = {}

local settings = Config.Weather
local rng = Random.new()
local current = nil

local function pickKind()
	local total = 0
	for _, kind in settings.Kinds do
		total += kind.Chance
	end
	local roll = rng:NextNumber() * total
	for _, kind in settings.Kinds do
		roll -= kind.Chance
		if roll <= 0 then
			return kind
		end
	end
	return settings.Kinds[1]
end

-- The weather happening right now (an entry from Config.Weather.Kinds), or nil
function Weather.Current()
	return current
end

-- Called for every roll: maybe turns a plain rock into this weather's mutation.
function Weather.MaybeMutate(rockId)
	if current and rng:NextNumber() * 100 < current.MutationChance then
		return RockData.MakeKey(rockId, current.Mutation)
	end
	return rockId
end

function Weather.Start()
	workspace:SetAttribute("Weather", "")
	task.spawn(function()
		local nextWeather = workspace:GetServerTimeNow() + settings.FirstDelay
		workspace:SetAttribute("NextWeatherTime", nextWeather)
		while true do
			task.wait(1)
			if workspace:GetServerTimeNow() >= nextWeather then
				local kind = pickKind()
				local endTime = nextWeather + settings.Duration
				current = kind
				workspace:SetAttribute("WeatherEndTime", endTime)
				workspace:SetAttribute("WeatherMutation", kind.Mutation)
				workspace:SetAttribute("Weather", kind.Name)
				Remotes.Announce:FireAllClients(kind.Name:upper() .. "!\nRolls can give " .. kind.Mutation:upper() .. " rocks!", 4)
				task.wait(math.max(0, endTime - workspace:GetServerTimeNow()))

				current = nil
				workspace:SetAttribute("Weather", "")
				Remotes.Announce:FireAllClients("The " .. kind.Name:lower() .. " is over.", 2)
				nextWeather += settings.Interval
				workspace:SetAttribute("NextWeatherTime", nextWeather)
			end
		end
	end)
end

return Weather
