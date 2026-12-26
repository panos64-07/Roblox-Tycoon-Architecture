local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local playSoundEvent = ReplicatedStorage:WaitForChild("PlaySound")

local bgMusic = SoundService:FindFirstChild("BGMusic")
if bgMusic and bgMusic:IsA("Sound") and not bgMusic.IsPlaying then
	bgMusic:Play()
end

playSoundEvent.OnClientEvent:Connect(function(soundName)
	local sound = SoundService:FindFirstChild(soundName)
	if sound and sound:IsA("Sound") then
		SoundService:PlayLocalSound(sound)
	end
end)
