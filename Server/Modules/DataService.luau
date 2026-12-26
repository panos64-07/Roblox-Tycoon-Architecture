local DataService = {}
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")
local ButtonService = require(script.Parent.ButtonService)
local TycoonService = require(script.Parent.TycoonService)

local dataStore = DataStoreService:GetDataStore("TycoonData_V1")
local TycoonsFolder = workspace:WaitForChild("Tycoons")

local cachedItems = {}
local isSaving = {}

local function setupLeaderstats(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Parent = leaderstats

	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = leaderstats

	local hasTycoon = Instance.new("BoolValue")
	hasTycoon.Name = "HasTycoon"
	hasTycoon.Value = false
	hasTycoon.Parent = player

	local tycoonOwned = Instance.new("ObjectValue")
	tycoonOwned.Name = "TycoonOwned"
	tycoonOwned.Parent = player

	local rebirthMultiplier = Instance.new("NumberValue")
	rebirthMultiplier.Name = "RebirthMultiplier"
	rebirthMultiplier.Parent = player

	-- Respawns the player at their owned plot without requiring Teams
	player.CharacterAdded:Connect(function(character)
		local tycoon = tycoonOwned.Value
		if tycoon then
			local spawnLoc = tycoon:FindFirstChild("MainItems") and tycoon.MainItems:FindFirstChild("Spawn")
			if spawnLoc then
				local hrp = character:WaitForChild("HumanoidRootPart", 5)
				if hrp then
					task.wait()
					character:PivotTo(spawnLoc.CFrame + Vector3.new(0, 4, 0))
				end
			end
		end
	end)

	local success, data = pcall(function()
		return dataStore:GetAsync(tostring(player.UserId))
	end)

	if success then
		if data then
			cash.Value = data.Cash or 0
			rebirths.Value = data.Rebirths or 0
			rebirthMultiplier.Value = 1 + (rebirths.Value * 0.2)
			cachedItems[player.UserId] = data.Items or {}
		else
			cash.Value = 0
			rebirths.Value = 0
			rebirthMultiplier.Value = 1
			cachedItems[player.UserId] = {}
		end
		player:SetAttribute("DataLoaded", true)
	else
		warn("Failed to load data for " .. player.Name .. " - saving disabled for safety.")
		cash.Value = 0
		rebirths.Value = 0
		rebirthMultiplier.Value = 1
		cachedItems[player.UserId] = {}
	end
end

function DataService.SaveData(player)
	if player:GetAttribute("DoNotSave") or not player:GetAttribute("DataLoaded") then return end

	if isSaving[player.UserId] then return end
	isSaving[player.UserId] = true

	local tycoonOwned = player:FindFirstChild("TycoonOwned")
	local tycoon = tycoonOwned and tycoonOwned.Value

	local dataToSave = {
		Cash = player.leaderstats.Cash.Value,
		Rebirths = player.leaderstats.Rebirths.Value,
		Multiplier = player.RebirthMultiplier.Value,
		Items = {}
	}

	if tycoon and tycoon:FindFirstChild("Purchases") then
		for _, child in ipairs(tycoon.Purchases:GetChildren()) do
			if child:IsA("Folder") then
				for _, item in ipairs(child:GetChildren()) do
					table.insert(dataToSave.Items, item.Name)
				end
			else
				table.insert(dataToSave.Items, child.Name)
			end
		end
	else
		dataToSave.Items = cachedItems[player.UserId] or {}
	end

	local success, errorMessage = pcall(function()
		dataStore:SetAsync(tostring(player.UserId), dataToSave)
	end)

	if not success then
		warn("Failed to save data for " .. player.Name .. ": " .. errorMessage)
	end

	isSaving[player.UserId] = nil
end

local function autoSaveLoop()
	while task.wait(300) do
		for _, player in ipairs(Players:GetPlayers()) do
			DataService.SaveData(player)
		end
	end
end

function DataService.Start()
	Players.PlayerAdded:Connect(setupLeaderstats)

	Players.PlayerRemoving:Connect(function(player)
		DataService.SaveData(player)
		TycoonService.ReleaseTycoon(player)
		cachedItems[player.UserId] = nil
	end)

	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(DataService.SaveData, player)
		end

		local startTime = os.clock()
		while next(isSaving) ~= nil and os.clock() - startTime < 5 do
			task.wait(0.1)
		end
	end)

	task.spawn(autoSaveLoop)

	local claimEvent = ServerStorage:WaitForChild("ClaimTycoon")

	claimEvent.Event:Connect(function(unclaimedTycoon, player, isRebirth)
		if not player then return end

		if isRebirth then
			cachedItems[player.UserId] = {}
		end

		local tycoonClone = ServerStorage[unclaimedTycoon.Name]:Clone()

		tycoonClone:SetAttribute("Owner", player.UserId)
		player.TycoonOwned.Value = tycoonClone
		player.HasTycoon.Value = true

		local titleGui = tycoonClone.MainItems.OwnerDoor.Title:FindFirstChild("SurfaceGui")
		if titleGui then
			titleGui.TextLabel.Text = player.Name .. "'s Tycoon"
			titleGui.Enabled = true
		end

		local doorGui = tycoonClone.MainItems.OwnerDoor.Door:FindFirstChild("SurfaceGui")
		if doorGui then
			doorGui.Enabled = false
		end

		unclaimedTycoon:Destroy()

		local pItems = cachedItems[player.UserId] or {}
		local purchases = tycoonClone:FindFirstChild("Purchases")
		local purchasedItems = tycoonClone:FindFirstChild("PurchasedItems")
		local buttons = tycoonClone:FindFirstChild("Buttons")

		if buttons and purchasedItems and purchases then
			for _, button in ipairs(buttons:GetDescendants()) do
				if not button:IsA("Model") then continue end

				local objectName = button:GetAttribute("Object")

				if objectName then
					local object = purchasedItems:FindFirstChild(objectName, true)
					if object and table.find(pItems, objectName) then
						local folderName = object.Parent.Name
						if folderName ~= "PurchasedItems" then
							local targetFolder = purchases:FindFirstChild(folderName)
							if not targetFolder then
								targetFolder = Instance.new("Folder")
								targetFolder.Name = folderName
								targetFolder.Parent = purchases
							end
							object.Parent = targetFolder
						else
							object.Parent = purchases
						end
						button:Destroy()
					end
				end
			end

			purchasedItems:Destroy()
		end

		tycoonClone.Parent = TycoonsFolder
		TycoonService.InitializeCollector(tycoonClone)
		ButtonService.InitializeButtons(tycoonClone, player)

		if isRebirth then
			task.spawn(DataService.SaveData, player)
		end
	end)
end

return DataService
