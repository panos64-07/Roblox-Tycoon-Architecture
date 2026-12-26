local RebirthService = {}
local ServerStorage = game:GetService("ServerStorage")

local BASE_REBIRTH_COST = 200000
local REBIRTH_COST_MULTIPLIER = 1.5

local REBIRTH_REWARD = 0.2

function RebirthService.GetCost(player)
	local leaderstats = player and player:FindFirstChild("leaderstats")
	local rebirths = leaderstats and leaderstats:FindFirstChild("Rebirths")
	local count = rebirths and rebirths.Value or 0
	return math.floor(BASE_REBIRTH_COST * (REBIRTH_COST_MULTIPLIER ^ count))
end

function RebirthService.Start()
	local rebirthEvent = ServerStorage:WaitForChild("RebirthTycoon")
	local claimEvent = ServerStorage:WaitForChild("ClaimTycoon")
	
	rebirthEvent.Event:Connect(function(player, tycoon)
		if not player or not tycoon then return end
		
		local leaderstats = player:FindFirstChild("leaderstats")
		local cash = leaderstats and leaderstats:FindFirstChild("Cash")
		local rebirths = leaderstats and leaderstats:FindFirstChild("Rebirths")
		local multiplier = player:FindFirstChild("RebirthMultiplier")
		
		if not cash or not rebirths or not multiplier then return end
		
		local currentCost = RebirthService.GetCost(player)
		
		if cash.Value >= currentCost then
			cash.Value = 0
			rebirths.Value += 1
			multiplier.Value += REBIRTH_REWARD
			
			print("🌟 " .. player.Name .. " REBIRTHED! (" .. rebirths.Value .. ")")
			
			local spawnLoc = tycoon:FindFirstChild("MainItems") and tycoon.MainItems:FindFirstChild("Spawn")
			if spawnLoc and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
				player.Character.HumanoidRootPart.CFrame = spawnLoc.CFrame + Vector3.new(0, 5, 0)
			end

			claimEvent:Fire(tycoon, player, true)
		else
			warn(player.Name .. " doesn't have enough Cash for rebirth.")
		end
	end)
end

return RebirthService
