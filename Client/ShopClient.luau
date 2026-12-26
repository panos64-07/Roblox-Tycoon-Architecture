local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local SoundService = game:GetService("SoundService")
local function playUiClick()
	local sound = SoundService:FindFirstChild("ClickSound")
	if sound then SoundService:PlayLocalSound(sound) end
end

local player = Players.LocalPlayer
local shopGui = script.Parent
local openBtn = shopGui:WaitForChild("OpenShopButton")
local shopFrame = shopGui:WaitForChild("ShopFrame")
local closeBtn = shopFrame:WaitForChild("CloseButton")
local container = shopFrame:WaitForChild("ItemsContainer")
local template = shopFrame:WaitForChild("ItemTemplate")

local PASS_COLOR = Color3.fromRGB(230, 165, 30)
local CASH_COLOR = Color3.fromRGB(46, 175, 96)
local OWNED_COLOR = Color3.fromRGB(85, 92, 110)

local SHOP_ITEMS = {
	{ Name = "2x Cash", Type = "GamePass", Id = 2002988631, Attribute = "HasDoubleCash", Color = PASS_COLOR },
	{ Name = "Auto-Collect", Type = "GamePass", Id = 2118229107, Attribute = "HasAutoCollect", Color = PASS_COLOR },
	{ Name = "$5K Cash", Type = "Product", Id = 3716748421, Color = CASH_COLOR },
	{ Name = "$10K Cash", Type = "Product", Id = 3716748725, Color = CASH_COLOR },
	{ Name = "$50K Cash", Type = "Product", Id = 3716748857, Color = CASH_COLOR },
	{ Name = "$100K Cash", Type = "Product", Id = 3716749073, Color = CASH_COLOR },
}

local tweenInfo = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function addButtonEffects(button, getBaseColor, isDisabled)
	local scale = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = button

	button.MouseEnter:Connect(function()
		if isDisabled and isDisabled() then return end
		TweenService:Create(scale, tweenInfo, { Scale = 1.05 }):Play()
		TweenService:Create(button, tweenInfo, {
			BackgroundColor3 = getBaseColor():Lerp(Color3.new(1, 1, 1), 0.15)
		}):Play()
	end)

	button.MouseLeave:Connect(function()
		TweenService:Create(scale, tweenInfo, { Scale = 1 }):Play()
		TweenService:Create(button, tweenInfo, {
			BackgroundColor3 = getBaseColor()
		}):Play()
	end)

	button.MouseButton1Down:Connect(function()
		if isDisabled and isDisabled() then return end
		TweenService:Create(scale, tweenInfo, { Scale = 0.95 }):Play()
		TweenService:Create(button, tweenInfo, {
			BackgroundColor3 = getBaseColor():Lerp(Color3.new(0, 0, 0), 0.15)
		}):Play()
	end)

	button.MouseButton1Up:Connect(function()
		if isDisabled and isDisabled() then return end
		TweenService:Create(scale, tweenInfo, { Scale = 1.05 }):Play()
		TweenService:Create(button, tweenInfo, {
			BackgroundColor3 = getBaseColor():Lerp(Color3.new(1, 1, 1), 0.15)
		}):Play()
	end)
end

local openBaseColor = openBtn.BackgroundColor3
local closeBaseColor = closeBtn.BackgroundColor3
addButtonEffects(openBtn, function() return openBaseColor end)
addButtonEffects(closeBtn, function() return closeBaseColor end)

local frameScale = shopFrame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
frameScale.Parent = shopFrame

local function toggleShop(show)
	if show then
		frameScale.Scale = 0.9
		shopFrame.Visible = true
		TweenService:Create(frameScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1
		}):Play()
	else
		shopFrame.Visible = false
	end
end

openBtn.MouseButton1Click:Connect(function()
	playUiClick()
	toggleShop(not shopFrame.Visible)
end)

closeBtn.MouseButton1Click:Connect(function()
	playUiClick()
	toggleShop(false)
end)

for index, item in ipairs(SHOP_ITEMS) do
	local card = template:Clone()
	card.Name = item.Name
	card.LayoutOrder = index
	card.BackgroundColor3 = item.Color
	card.Visible = true

	local titleLabel = card:WaitForChild("TitleLabel")
	local priceLabel = card:WaitForChild("PriceLabel")
	titleLabel.Text = item.Name
	priceLabel.Text = "..."

	local priceText = "Buy"
	local isOwned = false

	local function refreshOwnedState()
		if item.Attribute and player:GetAttribute(item.Attribute) then
			isOwned = true
			priceLabel.Text = "OWNED"
			card.BackgroundColor3 = OWNED_COLOR
		else
			isOwned = false
			priceLabel.Text = priceText
			card.BackgroundColor3 = item.Color
		end
	end

	task.spawn(function()
		local infoType = (item.Type == "GamePass") and Enum.InfoType.GamePass or Enum.InfoType.Product
		local success, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(item.Id, infoType)
		end)
		if success and info and info.PriceInRobux then
			priceText = "\u{E002}" .. info.PriceInRobux
			if not isOwned then
				priceLabel.Text = priceText
			end
		end
	end)

	if item.Attribute then
		player:GetAttributeChangedSignal(item.Attribute):Connect(refreshOwnedState)
		refreshOwnedState()
	end

	addButtonEffects(
		card,
		function() return isOwned and OWNED_COLOR or item.Color end,
		function() return isOwned end
	)

	card.MouseButton1Click:Connect(function()
		if isOwned then return end
		playUiClick()
		if item.Type == "GamePass" then
			MarketplaceService:PromptGamePassPurchase(player, item.Id)
		else
			MarketplaceService:PromptProductPurchase(player, item.Id)
		end
	end)

	card.Parent = container
end
