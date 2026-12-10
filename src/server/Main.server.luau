-- Starts everything on the server.
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Server = script.Parent
local PlayerData = require(Server.PlayerData)
local RollMachine = require(Server.RollMachine)
local Race = require(Server.Race)
local Map = require(Server.Map)
local MutationStation = require(Server.MutationStation)
local Quests = require(Server.Quests)
local Pebbles = require(Server.Pebbles)
local Shop = require(Server.Shop)
local Weather = require(Server.Weather)
local Plots = require(Server.Plots)
local Hub = require(Server.Hub)
local SellStation = require(Server.SellStation)
local Friends = require(Server.Friends)
local Products = require(Server.Products)
local Daily = require(Server.Daily)
local Admin = require(Server.Admin)
local PlotCustom = require(Server.PlotCustom)
local Pets = require(Server.Pets)

if Config.BuildMap then
	Map.Build(Race.Track)
end
Hub.Build()
RollMachine.Build()
MutationStation.Build()
SellStation.Build()
Pets.Build()
Plots.Build()
Race.BuildTrack()
Quests.SetFreeRollHandler(RollMachine.FreeRoll)
Shop.SetFreeRollHandler(RollMachine.FreeRolls)
Daily.SetFreeRollHandler(RollMachine.FreeRoll)
Admin.SetFreeRollsHandler(RollMachine.FreeRolls)
Pebbles.Start()
Weather.Start()
Friends.Start()
Products.Start()
Admin.Start()
PlotCustom.Start()
Pets.Start()

local function onPlayerAdded(player)
	PlayerData.Load(player)
	if player.Parent then
		Quests.Init(player)
		task.spawn(Shop.Init, player)
		Plots.Assign(player)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
Players.PlayerRemoving:Connect(Plots.Release)
Players.PlayerRemoving:Connect(PlayerData.SaveAndRelease)
game:BindToClose(PlayerData.SaveAll)

-- Save everyone every 2 minutes, in case the server crashes
task.spawn(function()
	while true do
		task.wait(120)
		for _, player in Players:GetPlayers() do
			if PlayerData.Get(player) then
				task.spawn(PlayerData.Save, player)
			end
		end
	end
end)

-- Race timer
task.spawn(function()
	local nextRace = workspace:GetServerTimeNow() + Config.FirstRaceDelay
	workspace:SetAttribute("NextRaceTime", nextRace)
	while true do
		task.wait(1)
		if workspace:GetServerTimeNow() >= nextRace then
			Race.Run()
			nextRace = workspace:GetServerTimeNow() + Config.RaceInterval
			workspace:SetAttribute("NextRaceTime", nextRace)
		end
	end
end)

-- Night event timer. Players' screens fade the sky using these attributes (client/DayNight.luau)
task.spawn(function()
	local night = Config.Night
	local Remotes = require(Server.Remotes)
	local nextNight = workspace:GetServerTimeNow() + night.FirstDelay
	workspace:SetAttribute("Night", false)
	workspace:SetAttribute("NextNightTime", nextNight)
	while true do
		task.wait(1)
		if workspace:GetServerTimeNow() >= nextNight then
			local nightEnd = nextNight + night.Duration
			workspace:SetAttribute("NightEndTime", nightEnd)
			workspace:SetAttribute("Night", true)
			Remotes.Announce:FireAllClients("NIGHT FALLS!\nShiny pebbles are appearing!", 4)
			task.wait(math.max(0, nightEnd - workspace:GetServerTimeNow()))

			workspace:SetAttribute("Night", false)
			Pebbles.ClearAll()
			Remotes.Announce:FireAllClients("The sun is rising...\nthe pebbles fade away.", 3)
			nextNight += night.Interval
			workspace:SetAttribute("NextNightTime", nextNight)
		end
	end
end)

print("Roll a Rock: server started")
