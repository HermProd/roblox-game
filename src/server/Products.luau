-- Robux purchases of coin packs (Config.CoinPacks, Developer Products).
-- Roblox calls ProcessReceipt for every purchase; we give the coins once and save before saying "done".
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CoinPacks = require(ReplicatedStorage.Shared.CoinPacks)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local Products = {}

local function formatNumber(n)
	local withCommas = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return withCommas
end

local function findPack(productId)
	for _, pack in Config.CoinPacks do
		if pack.Id ~= 0 and pack.Id == productId then
			return pack
		end
	end
	return nil
end

function Products.Start()
	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local pack = findPack(receipt.ProductId)
		if not player or not pack then
			return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox tries again when they're back
		end
		local coins = CoinPacks.Amount(pack, player:GetAttribute("Income"))
		if not PlayerData.GrantPurchase(player, receipt.PurchaseId, coins) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		Remotes.Toast:FireClient(player, pack.Name .. ": +" .. formatNumber(coins) .. " coins! Thank you!", Color3.fromRGB(255, 215, 90))
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return Products
