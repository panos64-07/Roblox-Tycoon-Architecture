local MonetizationService = {}
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local playSoundEvent = ReplicatedStorage:WaitForChild("PlaySound")

local DOUBLE_CASH_PASS_ID = 2002988631
local AUTO_COLLECT_PASS_ID = 2118229107

local gamepassCache = {}

local CashProducts = {
	[3716748421] = 5000,
	[3716748725] = 10000,
	[3716748857] = 50000,
	[3716749073] = 100000,
}

local function checkPassWithRetry(userId, passId)
	local retries = 3
	local success, hasPass = false, false

	while retries > 0 and not success do
		success, hasPass = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
		end)

		if not success then
			retries -= 1
			task.wait(1)
		end
	end

	return success and hasPass or false
end

local function checkGamepassesOnJoin(player)
	local hasDouble = checkPassWithRetry(player.UserId, DOUBLE_CASH_PASS_ID)
	local hasAuto = checkPassWithRetry(player.UserId, AUTO_COLLECT_PASS_ID)

	if not player.Parent then return end

	gamepassCache[player.UserId] = {
		DoubleCash = hasDouble,
		AutoCollect = hasAuto,
	}

	player:SetAttribute("HasDoubleCash", hasDouble)
	player:SetAttribute("HasAutoCollect", hasAuto)
end

local function autoCollectLoop()
	while task.wait(3) do
		for _, player in ipairs(Players:GetPlayers()) do
			if MonetizationService.HasAutoCollect(player) then
				local tycoonOwned = player:FindFirstChild("TycoonOwned")
				local tycoon = tycoonOwned and tycoonOwned.Value
				if not tycoon then continue end

				local rawCash = tycoon:GetAttribute("UncollectedCash") or 0
				if rawCash > 0 then
					tycoon:SetAttribute("UncollectedCash", 0)

					local leaderstats = player:FindFirstChild("leaderstats")
					local cash = leaderstats and leaderstats:FindFirstChild("Cash")
					if cash then
						local mult = player:FindFirstChild("RebirthMultiplier") and player.RebirthMultiplier.Value or 1
						local hasDouble = MonetizationService.HasDoubleCash(player)
						local finalCash = math.round(rawCash * mult * (hasDouble and 2 or 1))
						cash.Value += finalCash
					end
				end
			end
		end
	end
end

function MonetizationService.Start()
	Players.PlayerAdded:Connect(checkGamepassesOnJoin)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(checkGamepassesOnJoin, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		gamepassCache[player.UserId] = nil
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if not wasPurchased then return end

		playSoundEvent:FireClient(player, "CashSound")
		
		local cache = gamepassCache[player.UserId]
		if not cache then
			cache = { DoubleCash = false, AutoCollect = false }
			gamepassCache[player.UserId] = cache
		end

		if passId == DOUBLE_CASH_PASS_ID then
			cache.DoubleCash = true
			player:SetAttribute("HasDoubleCash", true)
		elseif passId == AUTO_COLLECT_PASS_ID then
			cache.AutoCollect = true
			player:SetAttribute("HasAutoCollect", true)
		end
	end)

	MarketplaceService.ProcessReceipt = function(receiptInfo)
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local cashToGive = CashProducts[receiptInfo.ProductId]
		if cashToGive then
			local leaderstats = player:FindFirstChild("leaderstats")
			local cash = leaderstats and leaderstats:FindFirstChild("Cash")

			if cash then
				cash.Value += cashToGive
				playSoundEvent:FireClient(player, "CashSound")
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end

		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	task.spawn(autoCollectLoop)
end

function MonetizationService.HasDoubleCash(player)
	local cache = gamepassCache[player.UserId]
	return cache and cache.DoubleCash or false
end

function MonetizationService.HasAutoCollect(player)
	local cache = gamepassCache[player.UserId]
	return cache and cache.AutoCollect or false
end

return MonetizationService
