-- Shop: the Double Coins game pass doubles your coins per second, forever.
-- The pass ID is Config.DoubleCoinsPassId.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)

local Shop = {}

local function grantDoubleCoins(player)
	if player:GetAttribute("DoubleCoins") then
		return
	end
	player:SetAttribute("DoubleCoins", true) -- the shop screen reads this to show "Owned"
	PlayerData.RefreshIncome(player)
end

-- Called when a player joins: do they already own the pass?
function Shop.Init(player)
	local passId = Config.DoubleCoinsPassId
	if passId == 0 then
		return
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	if ok and owns then
		grantDoubleCoins(player)
	elseif not ok then
		warn("[Roll a Rock] Couldn't check Double Coins for " .. player.Name .. ": " .. tostring(owns))
	end
end

-- Right after someone buys it in-game
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if purchased and passId == Config.DoubleCoinsPassId then
		grantDoubleCoins(player)
	end
end)

return Shop
