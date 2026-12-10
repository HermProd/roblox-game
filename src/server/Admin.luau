-- Owner-only chat commands for giving players stuff. Type them in the chat box.
--   /coins <player> <amount>          e.g.  /coins bob 50000
--   /roll <player> <roller 1-4> [n]   e.g.  /roll bob 4 3   (3 free Cosmic Roller rolls)
--   /rock <player> <rock> [mutation]  e.g.  /rock bob mossy mo golden
--   /pet <player> <pet>               e.g.  /pet bob cosmic dragon
--   /reset <player>                   wipes ALL their progress (coins, rocks, pets, plot) and kicks them
--   /adminhelp                         lists the commands
-- <player> can be part of a username or display name, "me" or "all".
-- Admins also get an "Admin" button (client/AdminUI.luau) with all of these, since typing
-- commands in chat doesn't always work on Xbox.
-- The game's creator can always use them; add more people's UserIds to Config.Admins.
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RockData = require(ReplicatedStorage.Shared.RockData)
local Server = script.Parent
local PlayerData = require(Server.PlayerData)
local Remotes = require(Server.Remotes)
local Pets = require(Server.Pets)
local PetData = require(ReplicatedStorage.Shared.PetData)
local formatNumber = require(ReplicatedStorage.Shared.Format).Number

local Admin = {}

local freeRollsHandler = nil
function Admin.SetFreeRollsHandler(handler)
	freeRollsHandler = handler
end

local GREEN = Color3.fromRGB(120, 230, 120)
local RED = Color3.fromRGB(255, 110, 110)

local function isAdmin(player)
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
		return true
	end
	if game.CreatorType == Enum.CreatorType.Group and player:GetRankInGroup(game.CreatorId) == 255 then
		return true
	end
	return table.find(Config.Admins or {}, player.UserId) ~= nil
end

local function tell(player, text, color)
	Remotes.Toast:FireClient(player, text, color or GREEN)
end

local function findPlayers(caller, name)
	if not name then
		return {}
	end
	name = string.lower((string.gsub(name, "^@", "")))
	if name == "me" then
		return { caller }
	elseif name == "all" then
		return Players:GetPlayers()
	end
	for _, p in Players:GetPlayers() do -- exact match first
		if string.lower(p.Name) == name or string.lower(p.DisplayName) == name then
			return { p }
		end
	end
	for _, p in Players:GetPlayers() do
		if string.find(string.lower(p.Name), name, 1, true) or string.find(string.lower(p.DisplayName), name, 1, true) then
			return { p }
		end
	end
	return {}
end

local function squash(s)
	return string.lower((string.gsub(s, "[%s_%-]", "")))
end

-- "mossy mo golden" -> rock key "MossyMo@Golden"
local function findRock(words)
	local mutation = nil
	local last = words[#words]
	if #words > 1 and last then
		for mutationName in RockData.MutationByName do
			if squash(mutationName) == squash(last) then
				mutation = mutationName
				table.remove(words)
				break
			end
		end
	end
	local wanted = squash(table.concat(words, ""))
	if wanted == "" then
		return nil
	end
	for _, rock in RockData.Rocks do
		if squash(rock.Id) == wanted or squash(rock.Name) == wanted then
			return RockData.MakeKey(rock.Id, mutation)
		end
	end
	for _, rock in RockData.Rocks do
		if string.find(squash(rock.Name), wanted, 1, true) then
			return RockData.MakeKey(rock.Id, mutation)
		end
	end
	return nil
end

local function split(text)
	local words = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(words, word)
	end
	table.remove(words, 1) -- the command itself
	return words
end

local commands = {}

commands.coins = function(caller, words)
	local targets = findPlayers(caller, words[1])
	local amount = tonumber(words[2])
	if #targets == 0 or not amount then
		return tell(caller, "Use: /coins <player> <amount>", RED)
	end
	amount = math.floor(amount)
	for _, p in targets do
		PlayerData.AddCoins(p, amount)
		PlayerData.Save(p)
		tell(p, "You got " .. formatNumber(amount) .. " coins from " .. caller.DisplayName .. "!")
	end
	if not table.find(targets, caller) then
		tell(caller, "Gave " .. formatNumber(amount) .. " coins to " .. #targets .. " player(s)")
	end
end

commands.roll = function(caller, words)
	local targets = findPlayers(caller, words[1])
	local index = tonumber(words[2])
	local count = math.clamp(math.floor(tonumber(words[3]) or 1), 1, 10)
	if #targets == 0 or not index or not Config.Rollers[index] then
		return tell(caller, "Use: /roll <player> <roller 1-" .. #Config.Rollers .. "> [count up to 10]", RED)
	end
	for _, p in targets do
		if freeRollsHandler then
			task.spawn(freeRollsHandler, p, index, count)
		end
		tell(p, caller.DisplayName .. " gave you " .. count .. " free " .. Config.Rollers[index].Name .. " roll(s)!")
	end
end

commands.rock = function(caller, words)
	local targets = findPlayers(caller, table.remove(words, 1))
	local key = findRock(words)
	if #targets == 0 or not key then
		return tell(caller, "Use: /rock <player> <rock name> [Golden/Rainbow/...]", RED)
	end
	for _, p in targets do
		PlayerData.AddRock(p, key)
		PlayerData.Save(p)
		tell(p, caller.DisplayName .. " gave you a " .. RockData.GetDisplayName(key) .. "!")
	end
	if not table.find(targets, caller) then
		tell(caller, "Gave " .. RockData.GetDisplayName(key) .. " to " .. #targets .. " player(s)")
	end
end

commands.pet = function(caller, words)
	local targets = findPlayers(caller, table.remove(words, 1))
	local wanted = squash(table.concat(words, ""))
	local found = nil
	if wanted ~= "" then
		for _, pet in PetData.Pets do
			if squash(pet.Name) == wanted or squash(pet.Id) == wanted then
				found = pet
				break
			end
		end
		for _, pet in PetData.Pets do
			if not found and string.find(squash(pet.Name), wanted, 1, true) then
				found = pet
			end
		end
	end
	if #targets == 0 or not found then
		return tell(caller, "Use: /pet <player> <pet name>  e.g. /pet me cosmic dragon", RED)
	end
	for _, p in targets do
		if Pets.Give(p, found.Id) then
			PlayerData.Save(p)
			tell(p, caller.DisplayName .. " gave you a " .. found.Name .. "!")
		else
			tell(caller, p.DisplayName .. "'s pets are full (" .. PetData.MaxPets .. "/" .. PetData.MaxPets .. ")", RED)
		end
	end
end

-- /reset wipes one player ("all" is not allowed, so you can't wipe the whole server by accident).
commands.reset = function(caller, words)
	local name = words[1]
	if not name or string.lower(name) == "all" then
		return tell(caller, "Use: /reset me   (or /reset <player>). Wipes ALL their progress!", RED)
	end
	local targets = findPlayers(caller, name)
	local p = targets[1]
	if not p then
		return tell(caller, "Couldn't find that player", RED)
	end
	if PlayerData.Reset(p) then
		p:Kick("Your Roll a Rock progress was reset by " .. caller.DisplayName .. ". Rejoin to start fresh!")
		if p ~= caller then
			tell(caller, "Reset " .. p.DisplayName .. "'s progress")
		end
	else
		tell(caller, "Couldn't save the reset, try again", RED)
	end
end

commands.adminhelp = function(caller)
	tell(caller, "/coins <player> <amount>  |  /roll <player> <1-4> [count]  |  /rock <player> <rock> [mutation]  |  /pet <player> <pet>  |  /reset <player>")
end

local function run(player, text, fromMenu)
	if not player or not isAdmin(player) or type(text) ~= "string" then
		return false
	end
	text = string.gsub(text, "^%s+", "") -- the Xbox keyboard can add a space at the start
	local name = string.match(string.lower(text), "^[/!](%a+)")
	local command = name and commands[name]
	if not command then
		if fromMenu then -- (in chat, normal messages also come through here)
			tell(player, "Unknown command. Try /adminhelp", RED)
		end
		return false
	end
	local ok, err = pcall(command, player, split(text))
	if not ok then
		warn("Admin command failed:", err)
		tell(player, "That command didn't work", RED)
	end
	return ok
end

function Admin.Start()
	-- Admins see the Admin button (client/AdminUI.luau), which sends commands here
	local function markAdmin(player)
		if isAdmin(player) then
			player:SetAttribute("IsAdmin", true)
		end
	end
	Players.PlayerAdded:Connect(markAdmin)
	for _, p in Players:GetPlayers() do
		task.spawn(markAdmin, p)
	end
	Remotes.AdminCommand.OnServerInvoke = function(player, text)
		return run(player, text, true)
	end

	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		-- Slash commands: only the server sees them, they don't show up in chat
		local folder = Instance.new("Folder")
		folder.Name = "AdminCommands"
		folder.Parent = TextChatService
		for name in commands do
			local cmd = Instance.new("TextChatCommand")
			cmd.Name = "Admin_" .. name
			cmd.PrimaryAlias = "/" .. name
			cmd.Parent = folder
			cmd.Triggered:Connect(function(textSource, text)
				run(Players:GetPlayerByUserId(textSource.UserId), text)
			end)
		end
	else
		local function hook(player)
			player.Chatted:Connect(function(text)
				run(player, text)
			end)
		end
		Players.PlayerAdded:Connect(hook)
		for _, p in Players:GetPlayers() do
			hook(p)
		end
	end
end

return Admin
