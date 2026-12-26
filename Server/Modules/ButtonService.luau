local ButtonService = {}
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RebirthService = require(script.Parent.RebirthService)

local playSoundEvent = ReplicatedStorage:WaitForChild("PlaySound")

local BUILDING_ANIMATION_POSITION_OFFSET_AMOUNT = 2
local BUILDING_ANIMATION_PART_DELAY = 0.01

-- Tracks Gamepasses purchased during the current session to bypass Roblox's ownership cache
local sessionOwnedPasses = {}

Players.PlayerRemoving:Connect(function(leavingPlayer)
	sessionOwnedPasses[leavingPlayer.UserId] = nil
end)

local function animateBuildingIn(buildingModel)
	local partsInfo = {}
	local tweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

	for _, part in buildingModel:GetDescendants() do
		if part:IsA("BasePart") and part.Anchored then
			partsInfo[part] = {
				CFrame = part.CFrame,
				Transparency = part.Transparency,
				CanCollide = part.CanCollide
			}

			local dropDepth = math.clamp(part.Size.Y, 3, 12)
			part.CFrame *= CFrame.new(0, -dropDepth, 0)
			part.Transparency = 1
			part.CanCollide = false
		end
	end

	for part, original in partsInfo do
		local tween = TweenService:Create(part, tweenInfo, {
			CFrame = original.CFrame,
			Transparency = original.Transparency
		})

		tween.Completed:Connect(function()
			part.Transparency = original.Transparency
			part.CFrame = original.CFrame
			part.CanCollide = original.CanCollide
		end)

		tween:Play()
		task.wait(BUILDING_ANIMATION_PART_DELAY)
	end
end

local function playButtonSound(targetPlayer, soundName)
	if targetPlayer and soundName then
		playSoundEvent:FireClient(targetPlayer, soundName)
	end
end

local function formatPrice(amount)
	if amount >= 1000000 then
		return string.format("%.2fM", amount / 1000000):gsub("%.?0+M$", "M")
	elseif amount >= 1000 then
		return string.format("%.1fK", amount / 1000):gsub("%.0K$", "K")
	end
	return tostring(amount)
end

function ButtonService.InitializeButtons(tycoonModel, player)
	local buttonsFolder = tycoonModel:FindFirstChild("Buttons")
	local purchasesFolder = tycoonModel:FindFirstChild("Purchases")

	local tycoonTemplate = ServerStorage:FindFirstChild(tycoonModel.Name)
	local purchasedItemsTemplate = tycoonTemplate and tycoonTemplate:FindFirstChild("PurchasedItems")

	if not buttonsFolder or not purchasedItemsTemplate then return end

	local cash = player:WaitForChild("leaderstats"):WaitForChild("Cash")
	local gamepassButtons = {}

	local function spawnItem(objectName)
		if not objectName then return end
		local itemToClone = purchasedItemsTemplate:FindFirstChild(objectName, true)
		if not itemToClone then return end

		local newItem = itemToClone:Clone()
		local folderName = itemToClone.Parent.Name

		if folderName ~= "PurchasedItems" then
			local targetFolder = purchasesFolder:FindFirstChild(folderName)
			if not targetFolder then
				targetFolder = Instance.new("Folder")
				targetFolder.Name = folderName
				targetFolder.Parent = purchasesFolder
			end
			newItem.Parent = targetFolder
		else
			newItem.Parent = purchasesFolder
		end

		--task.spawn(function()
		--	animateBuildingIn(newItem)
		--end)
	end

	local function updateButtonColors()
		for _, buttonModel in ipairs(buttonsFolder:GetDescendants()) do
			if not buttonModel:IsA("Model") then continue end

			local btnPart = buttonModel:FindFirstChild("Button")
			if btnPart and btnPart.CanTouch then
				local buttonType = buttonModel:GetAttribute("ButtonType")
				if buttonType == "Gamepass" then continue end

				local price = (buttonType == "Rebirth") and RebirthService.GetCost(player) or (buttonModel:GetAttribute("Price") or 0)
				if buttonType == "Rebirth" then
					local billboard = btnPart:FindFirstChild("BillboardGui")
					local label = billboard and billboard:FindFirstChild("TextLabel")
					if label then
						label.Text = "Rebirth - $" .. formatPrice(price)
					end
				end
				if cash.Value >= price then
					btnPart.Color = Color3.fromRGB(0, 159, 0)
				else
					btnPart.Color = Color3.fromRGB(159, 0, 0)
				end
			end
		end
	end

	updateButtonColors()
	local cashConn = cash.Changed:Connect(updateButtonColors)

	-- Spawns the item immediately once the Gamepass purchase prompt succeeds
	local passConn = MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(purchasingPlayer, passId, wasPurchased)
		if purchasingPlayer ~= player or not wasPurchased then return end

		sessionOwnedPasses[player.UserId] = sessionOwnedPasses[player.UserId] or {}
		sessionOwnedPasses[player.UserId][passId] = true

		local entry = gamepassButtons[passId]
		if entry and entry.buttonModel and entry.buttonModel.Parent and entry.btnPart.CanTouch then
			entry.btnPart.CanTouch = false
			spawnItem(entry.objectName)
			entry.buttonModel:Destroy()
			gamepassButtons[passId] = nil
		end
	end)

	tycoonModel.Destroying:Connect(function()
		cashConn:Disconnect()
		passConn:Disconnect()
	end)

	for _, buttonModel in ipairs(buttonsFolder:GetDescendants()) do
		if not buttonModel:IsA("Model") then continue end

		local btnPart = buttonModel:FindFirstChild("Button")
		if not btnPart then continue end

		local price = buttonModel:GetAttribute("Price") or 0
		local objectName = buttonModel:GetAttribute("Object")
		local dependency = buttonModel:GetAttribute("Dependency")
		local basePart = buttonModel:FindFirstChild("Base")
		local buttonType = buttonModel:GetAttribute("ButtonType")
		local gamepassId = tonumber(buttonModel:GetAttribute("GamepassId"))

		if buttonType == "Gamepass" and gamepassId then
			gamepassButtons[gamepassId] = {
				buttonModel = buttonModel,
				btnPart = btnPart,
				objectName = objectName,
			}
		end

		if dependency and type(dependency) == "string" and dependency ~= "" then
			btnPart.Transparency = 1
			btnPart.CanCollide = false
			btnPart.CanTouch = false
			if btnPart:FindFirstChild("BillboardGui") then
				btnPart.BillboardGui.Enabled = false
			end

			if basePart then
				basePart.Transparency = 1
				basePart.CanCollide = false
			end

			local dependenciesList = string.split(dependency, ", ")
			local cleanDependencies = {}
			for _, dep in ipairs(dependenciesList) do
				table.insert(cleanDependencies, string.match(dep, "^%s*(.-)%s*$"))
			end

			task.spawn(function()
				local function allDependenciesExist()
					for _, depName in ipairs(cleanDependencies) do
						if not purchasesFolder:FindFirstChild(depName, true) then
							return false
						end
					end
					return true
				end

				while not allDependenciesExist() do
					purchasesFolder.DescendantAdded:Wait()
				end

				btnPart.Transparency = 0
				btnPart.CanCollide = true
				btnPart.CanTouch = true
				if btnPart:FindFirstChild("BillboardGui") then
					btnPart.BillboardGui.Enabled = true
				end

				if basePart then
					basePart.Transparency = 0
					basePart.CanCollide = true
				end

				updateButtonColors()
			end)
		end

		btnPart.Touched:Connect(function(hit)
			if not btnPart.CanTouch then return end
			if btnPart:GetAttribute("IsProcessing") then return end

			local hitPlayer = Players:GetPlayerFromCharacter(hit.Parent)

			if hitPlayer and hitPlayer == player then
				btnPart:SetAttribute("IsProcessing", true)

				if buttonType == "Rebirth" then
					local rebirthCost = RebirthService.GetCost(hitPlayer)
					if cash.Value >= rebirthCost then
						btnPart.CanTouch = false
						playButtonSound(hitPlayer, "RebirthSound")
						local rebirthEvent = ServerStorage:FindFirstChild("RebirthTycoon")
						if rebirthEvent then
							rebirthEvent:Fire(hitPlayer, tycoonModel)
						end
					else
						if not btnPart:GetAttribute("ErrorCooldown") then
							btnPart:SetAttribute("ErrorCooldown", true)
							playButtonSound(hitPlayer, "ErrorSound")
							task.delay(1, function()
								if btnPart then
									btnPart:SetAttribute("ErrorCooldown", false)
									btnPart:SetAttribute("IsProcessing", false)
								end
							end)
						else
							btnPart:SetAttribute("IsProcessing", false)
						end
					end
				elseif buttonType == "Gamepass" and gamepassId then
					local hasPass = sessionOwnedPasses[hitPlayer.UserId] and sessionOwnedPasses[hitPlayer.UserId][gamepassId]
					if not hasPass then
						pcall(function()
							hasPass = MarketplaceService:UserOwnsGamePassAsync(hitPlayer.UserId, gamepassId)
						end)
					end

					if hasPass then
						btnPart.CanTouch = false
						playButtonSound(hitPlayer, "ButtonSound")
						spawnItem(objectName)
						buttonModel:Destroy()
						gamepassButtons[gamepassId] = nil
					else
						MarketplaceService:PromptGamePassPurchase(hitPlayer, gamepassId)
						task.wait(1.5)
						if btnPart and btnPart.Parent then
							btnPart:SetAttribute("IsProcessing", false)
						end
					end
				else
					local playerCash = hitPlayer:FindFirstChild("leaderstats") and hitPlayer.leaderstats:FindFirstChild("Cash")

					if playerCash and playerCash.Value >= price then
						btnPart.CanTouch = false
						playerCash.Value -= price
						playButtonSound(hitPlayer, "ButtonSound")
						spawnItem(objectName)
						buttonModel:Destroy()
					else
						if not btnPart:GetAttribute("ErrorCooldown") then
							btnPart:SetAttribute("ErrorCooldown", true)
							playButtonSound(hitPlayer, "ErrorSound")
							task.delay(1, function()
								if btnPart then
									btnPart:SetAttribute("ErrorCooldown", false)
									btnPart:SetAttribute("IsProcessing", false)
								end
							end)
						else
							btnPart:SetAttribute("IsProcessing", false)
						end
					end
				end
			end
		end)
	end
end

return ButtonService
