-- Game passes (Config.Passes): checks who owns what, and gives the perks.
-- Owning a pass sets a player attribute with the pass's name (e.g. "DoubleCoins", "AutoRoll"),
-- which the rest of the game reads.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local Shop = {}

local freeRollHandler = nil -- set by Main (RollMachine.FreeRolls)
function Shop.SetFreeRollHandler(handler)
	freeRollHandler = handler
end

local function formatNumber(n)
	local withCommas = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return withCommas
end

function Shop.Owns(player, passName)
	return player:GetAttribute(passName) == true
end

-- Starter Bundle: coins and free rolls, given only once per player (even though they keep the pass)
local function giveStarterBundle(player)
	local data = PlayerData.WaitFor(player)
	if not data or data.StarterClaimed then
		return
	end
	data.StarterClaimed = true
	local bundle = Config.StarterBundle
	PlayerData.AddCoins(player, bundle.Coins)
	Remotes.Toast:FireClient(player, "Starter Bundle: +" .. formatNumber(bundle.Coins) .. " coins and " .. bundle.FreeRolls .. " free rolls!", Color3.fromRGB(255, 150, 200))
	if freeRollHandler then
		task.delay(1, freeRollHandler, player, bundle.Roller, bundle.FreeRolls)
	end
	PlayerData.Save(player)
end

local function grant(player, passName)
	if player:GetAttribute(passName) then
		return
	end
	player:SetAttribute(passName, true) -- the shop screen reads this to show "Owned"
	if passName == "DoubleCoins" or passName == "ExtraSlot" then
		PlayerData.RefreshIncome(player)
	elseif passName == "StarterBundle" then
		task.spawn(giveStarterBundle, player)
	end
end

-- Called when a player joins: which passes do they already own?
function Shop.Init(player)
	for passName, pass in Config.Passes do
		if pass.Id ~= 0 then
			task.spawn(function()
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
				end)
				if ok and owns and player.Parent then
					grant(player, passName)
				elseif not ok then
					warn("[Roll a Rock] Couldn't check " .. pass.Name .. " for " .. player.Name .. ": " .. tostring(owns))
				end
			end)
		end
	end
end

-- Opens Roblox's buy window for a pass (used by the roller's Auto Roll prompt and the Golden Mine Slot)
function Shop.Prompt(player, passName)
	local pass = Config.Passes[passName]
	if not pass or pass.Id == 0 then
		Remotes.Toast:FireClient(player, (pass and pass.Name or "That") .. " is coming soon!", Color3.fromRGB(200, 200, 210))
		return
	end
	MarketplaceService:PromptGamePassPurchase(player, pass.Id)
end

-- Right after someone buys a pass in-game
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	for passName, pass in Config.Passes do
		if pass.Id == passId and pass.Id ~= 0 then
			grant(player, passName)
			Remotes.Toast:FireClient(player, "Thanks for buying " .. pass.Name .. "!", Color3.fromRGB(255, 215, 90))
		end
	end
end)

return Shop
