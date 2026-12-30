local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local event = Remotes:WaitForChild("NotifyNewMushroom")

local MushroomData = require(Modules:WaitForChild("MushroomData"))
local sound = game:GetService("StarterGui"):WaitForChild("NewMushroomUI"):WaitForChild("NewShroomSound")
local gui = script.Parent
local frame = gui:WaitForChild("NotificationFrame")
local textFrame = frame:WaitForChild("TextFrame")
local nameLabel = textFrame:WaitForChild("NameLabel")
local rewardLabel = textFrame:WaitForChild("RewardLabel")

local imageFrame = frame:WaitForChild("ImageFrame")
local imageLabel = imageFrame:WaitForChild("ImageLabel")

local TweenService = game:GetService("TweenService")
local fadeInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

frame.Visible = false

event.OnClientEvent:Connect(function(mushroomId, coinReward, xpReward)
	sound:play()
	-- 🧠 Získání dat o houbě
	local data = MushroomData[mushroomId]
	if not data then
		warn("❌ Chybí MushroomData pro:", mushroomId)
		return
	end

	-- 📝 Nastavení textu
	nameLabel.Text = data.Name or "Shroom"
	nameLabel.TextColor3 = data.CapColor or Color3.fromRGB(255, 255, 255)
	rewardLabel.Text = "Added +" .. xpReward .. " XP | " .. coinReward .. " coins"

	-- 🖼️ Nastavení obrázku
	imageLabel.Image = data.Image or ""

	-- ♻️ Reset stavu
	frame.Visible = true
	frame.BackgroundTransparency = 1
	imageLabel.ImageTransparency = 1

	for _, child in ipairs(textFrame:GetChildren()) do
		if child:IsA("TextLabel") then
			child.TextTransparency = 1
		end
	end

	-- 🔁 Fade In
	TweenService:Create(frame, fadeInfo, {BackgroundTransparency = 0.2}):Play()
	TweenService:Create(imageLabel, fadeInfo, {ImageTransparency = 0}):Play()
	for _, label in ipairs(textFrame:GetChildren()) do
		if label:IsA("TextLabel") then
			TweenService:Create(label, fadeInfo, {TextTransparency = 0}):Play()
		end
	end

	task.wait(3)

	-- 🔁 Fade Out
	TweenService:Create(frame, fadeInfo, {BackgroundTransparency = 1}):Play()
	TweenService:Create(imageLabel, fadeInfo, {ImageTransparency = 1}):Play()
	for _, label in ipairs(textFrame:GetChildren()) do
		if label:IsA("TextLabel") then
			TweenService:Create(label, fadeInfo, {TextTransparency = 1}):Play()
		end
	end

	task.wait(0.5)
	frame.Visible = false
end)
