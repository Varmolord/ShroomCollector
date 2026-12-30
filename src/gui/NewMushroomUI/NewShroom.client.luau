-- Oznámení o nově objevené houbě. Když jich přijde víc najednou, ukážou se postupně.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local event = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NotifyNewMushroom")
local MushroomData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MushroomData"))

local gui = script.Parent
local sound = gui:WaitForChild("NewShroomSound")
local frame = gui:WaitForChild("NotificationFrame")
local textFrame = frame:WaitForChild("TextFrame")
local nameLabel = textFrame:WaitForChild("NameLabel")
local rewardLabel = textFrame:WaitForChild("RewardLabel")
local imageLabel = frame:WaitForChild("ImageFrame"):WaitForChild("ImageLabel")

local SHOW_SECONDS = 3
local fadeInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local queue = {}
local showing = false

local function fade(hidden)
	TweenService:Create(frame, fadeInfo, { BackgroundTransparency = hidden and 1 or 0.2 }):Play()
	TweenService:Create(imageLabel, fadeInfo, { ImageTransparency = hidden and 1 or 0 }):Play()
	for _, label in ipairs({ nameLabel, rewardLabel }) do
		TweenService:Create(label, fadeInfo, { TextTransparency = hidden and 1 or 0 }):Play()
	end
end

local function show(item)
	nameLabel.Text = item.Data.Name
	nameLabel.TextColor3 = item.Data.CapColor or Color3.new(1, 1, 1)
	rewardLabel.Text = "+" .. item.XP .. " XP | +" .. item.Coins .. " coins"
	imageLabel.Image = item.Data.Image or ""

	frame.BackgroundTransparency = 1
	imageLabel.ImageTransparency = 1
	nameLabel.TextTransparency = 1
	rewardLabel.TextTransparency = 1
	frame.Visible = true
	sound:Play()
	fade(false)
	task.wait(SHOW_SECONDS)
	fade(true)
	task.wait(0.5)
	frame.Visible = false
end

frame.Visible = false

event.OnClientEvent:Connect(function(mushroomId, coins, xp)
	local data = MushroomData[mushroomId]
	if not data then
		return
	end
	table.insert(queue, { Data = data, Coins = coins, XP = xp })
	if showing then
		return
	end
	showing = true
	while #queue > 0 do
		show(table.remove(queue, 1))
	end
	showing = false
end)
