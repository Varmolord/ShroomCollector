-- Digbyho vozík: zelenina se bere rovnou z bedýnek, peníze zmizí v kasičce. Pole kreslí klient (Ui/FarmFx).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Farm = require(Modules:WaitForChild("Farm"))
local Items = require(Modules:WaitForChild("Items"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local FarmService = {}

function FarmService.Buy(player, id)
	local cost, data = Farm.Costs[id], PlayerData.Get(player)
	if not cost or not data then
		return false
	end
	if data.Coins < cost then
		Economy.Popup(player, "You need " .. (cost - data.Coins) .. " more coins", "warn")
		return false
	end
	if not Economy.Put(player, id, 1, math.floor(cost / 2)) then
		Economy.Popup(player, "Your backpack is full. Make some room first", "warn")
		return false
	end
	data.Coins -= cost
	Economy.MarkDirty(player)
	Economy.Popup(player, "You bought a fresh " .. Items.Get(id).Name:lower(), "good")
	return true
end

function FarmService.Start()
	for _, prompt in ipairs(CollectionService:GetTagged("FarmPrompt")) do
		prompt.Triggered:Connect(function(player)
			FarmService.Buy(player, prompt:GetAttribute("Good"))
		end)
	end
end

return FarmService
