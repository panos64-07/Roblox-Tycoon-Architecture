local TycoonService = {}
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local playSoundEvent = ReplicatedStorage:WaitForChild("PlaySound")

local PLOT_COLORS = {
	BrickColor.new("Bright red"),
	BrickColor.new("Bright blue"),
	BrickColor.new("Bright green"),
	BrickColor.new("Bright yellow"),
	BrickColor.new("Bright violet"),
	BrickColor.new("Neon orange"),
	BrickColor.new("Cyan"),
	BrickColor.new("Hot pink"),
}

local emptyPlotsFolder
local activeTycoonsFolder

local function applyAccentColor(model, brickColor)
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") and desc.Name == "ColorAccent" then
			desc.BrickColor = brickColor
		end
	end
end

function TycoonService.InitializeCollector(tycoon)
	local mainItems = tycoon:WaitForChild("MainItems", 5)
	if not mainItems then return end

	local cashCollector = mainItems:WaitForChild("CashCollector", 5)
	if not cashCollector then return end

	local collectorBtn = cashCollector:WaitForChild("Button", 5)
	if not collectorBtn then return end

	local debounce = false

	collectorBtn.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		local ownerId = tycoon:GetAttribute("Owner")

		if player and ownerId == player.UserId and not debounce then
			debounce = true
			local uncollected = tycoon:GetAttribute("UncollectedCash") or 0

			if uncollected > 0 then
				collectorBtn.BrickColor = BrickColor.new("Really red")

				local leaderstats = player:FindFirstChild("leaderstats")
				local cash = leaderstats and leaderstats:FindFirstChild("Cash")
				local multiplierValue = player:FindFirstChild("RebirthMultiplier") and player.RebirthMultiplier.Value or 1

				local MonetizationService = require(ServerScriptService.Modules.MonetizationService)
				local hasDouble = MonetizationService.HasDoubleCash and MonetizationService.HasDoubleCash(player) or false

				local finalCash = math.round(uncollected * multiplierValue * (hasDouble and 2 or 1))

				if cash then cash.Value += finalCash end
				tycoon:SetAttribute("UncollectedCash", 0)

				playSoundEvent:FireClient(player, "CashSound")

				task.wait(1)
				collectorBtn.BrickColor = BrickColor.new("Lime green")
			end
			debounce = false
		end
	end)
end

function TycoonService.InitializeSingleDoor(tycoon)
	local claimEvent = ServerStorage:WaitForChild("ClaimTycoon")
	local ownerDoor = tycoon:FindFirstChild("MainItems") and tycoon.MainItems:FindFirstChild("OwnerDoor")

	if not (ownerDoor and ownerDoor:FindFirstChild("Door")) then return end

	local touchPart = ownerDoor.Door
	local titlePart = ownerDoor:FindFirstChild("Title")

	touchPart.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player then return end

		local hasTycoon = player:FindFirstChild("HasTycoon")
		if tycoon:GetAttribute("Owner") == nil and hasTycoon and not hasTycoon.Value then
			hasTycoon.Value = true
			tycoon:SetAttribute("Owner", player.UserId)

			if titlePart and titlePart:FindFirstChild("SurfaceGui") then
				titlePart.SurfaceGui.TextLabel.Text = player.Name .. "'s Tycoon"
			end

			if touchPart:FindFirstChild("SurfaceGui") then
				touchPart.SurfaceGui.Enabled = false
			end

			playSoundEvent:FireClient(player, "ClaimSound")
			print("🎉 💸 " .. player.Name .. " claimed " .. tycoon.Name .. "!")

			claimEvent:Fire(tycoon, player)
		end
	end)
end

function TycoonService.InitializeDoors(tycoonsFolder)
	activeTycoonsFolder = tycoonsFolder

	emptyPlotsFolder = ServerStorage:FindFirstChild("EmptyPlots")
	if not emptyPlotsFolder then
		emptyPlotsFolder = Instance.new("Folder")
		emptyPlotsFolder.Name = "EmptyPlots"
		emptyPlotsFolder.Parent = ServerStorage
	end

	local masterTemplate = ServerStorage:WaitForChild("Tycoon")
	local masterFloor = masterTemplate:FindFirstChild("MainItems") and masterTemplate.MainItems:FindFirstChild("Floor")
	if masterFloor then
		masterTemplate.PrimaryPart = masterFloor
	end

	local plots = tycoonsFolder:GetChildren()
	table.sort(plots, function(a, b) return a.Name < b.Name end)

	for i, plot in ipairs(plots) do
		local color = PLOT_COLORS[((i - 1) % #PLOT_COLORS) + 1]
		applyAccentColor(plot, color)

		local emptyCopy = plot:Clone()
		emptyCopy.Parent = emptyPlotsFolder

		local tycoonTemplate = masterTemplate
		if plot.Name ~= masterTemplate.Name then
			tycoonTemplate = masterTemplate:Clone()
			tycoonTemplate.Name = plot.Name
			tycoonTemplate.Parent = ServerStorage
		end

		local plotFloor = plot:FindFirstChild("MainItems") and plot.MainItems:FindFirstChild("Floor")
		local templateFloor = tycoonTemplate:FindFirstChild("MainItems") and tycoonTemplate.MainItems:FindFirstChild("Floor")
		if plotFloor and templateFloor then
			tycoonTemplate.PrimaryPart = templateFloor
			tycoonTemplate:PivotTo(plotFloor.CFrame)
		end

		-- Disables default auto-spawn so other players cannot spawn inside another owner's plot
		local spawnLoc = tycoonTemplate:FindFirstChild("MainItems") and tycoonTemplate.MainItems:FindFirstChild("Spawn")
		if spawnLoc then
			spawnLoc.Enabled = false
			spawnLoc.BrickColor = color
		end

		applyAccentColor(tycoonTemplate, color)
		TycoonService.InitializeSingleDoor(plot)
	end
end

function TycoonService.ReleaseTycoon(player)
	local tycoonOwned = player:FindFirstChild("TycoonOwned")
	local tycoon = tycoonOwned and tycoonOwned.Value
	if not tycoon then return end

	local plotName = tycoon.Name
	tycoon:Destroy()
	tycoonOwned.Value = nil

	local hasTycoon = player:FindFirstChild("HasTycoon")
	if hasTycoon then
		hasTycoon.Value = false
	end

	if emptyPlotsFolder and activeTycoonsFolder then
		local emptyTemplate = emptyPlotsFolder:FindFirstChild(plotName)
		if emptyTemplate then
			local restoredPlot = emptyTemplate:Clone()
			restoredPlot.Parent = activeTycoonsFolder
			TycoonService.InitializeSingleDoor(restoredPlot)
			print("🧹 Released " .. plotName .. " after " .. player.Name .. " left.")
		end
	end
end

return TycoonService
