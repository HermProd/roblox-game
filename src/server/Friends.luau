-- Friend boost: +10% coins for each of your Roblox friends in the same server (up to +50%).
-- Sets each player's "FriendCount" attribute; PlayerData uses it when working out mining speed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local Friends = {}

local friendsWith = {} -- [player] = { [otherPlayer] = true }

local function areFriends(a, b)
	local ok, result = pcall(function()
		return a:IsFriendsWith(b.UserId)
	end)
	return ok and result
end

local function boostPercent(count)
	return math.min(count * Config.FriendBoost.PerFriend, Config.FriendBoost.Max)
end

local function update(player)
	local list = friendsWith[player]
	if not list or not player.Parent then
		return
	end
	local count = 0
	for other in list do
		if other.Parent then
			count += 1
		end
	end
	local before = player:GetAttribute("FriendCount") or 0
	if count == before then
		return
	end
	player:SetAttribute("FriendCount", count)
	PlayerData.RefreshIncome(player)
	if count > before then
		Remotes.Toast:FireClient(player, "Friend boost: +" .. boostPercent(count) .. "% coins with " .. count .. (count == 1 and " friend" or " friends") .. " here!", Color3.fromRGB(140, 220, 255))
	elseif count > 0 then
		Remotes.Toast:FireClient(player, "Friend boost is now +" .. boostPercent(count) .. "%", Color3.fromRGB(140, 220, 255))
	else
		Remotes.Toast:FireClient(player, "Your friend left, so the friend boost is off. Invite friends for +" .. Config.FriendBoost.PerFriend .. "% each!", Color3.fromRGB(200, 200, 210))
	end
end

local function onPlayerAdded(player)
	friendsWith[player] = {}
	player:SetAttribute("FriendCount", 0)
	for _, other in Players:GetPlayers() do
		if other ~= player and friendsWith[other] and areFriends(player, other) then
			friendsWith[player][other] = true
			friendsWith[other][player] = true
			update(other)
		end
	end
	update(player)
end

local function onPlayerRemoving(player)
	friendsWith[player] = nil
	for other, list in friendsWith do
		if list[player] then
			list[player] = nil
			update(other)
		end
	end
end

function Friends.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return Friends
