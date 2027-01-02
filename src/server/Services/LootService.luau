-- Věci v Shelbyho domečku. Každý hráč si každou může vzít jednou za pár hodin, je z ní pak kradené zboží.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Homes = require(Modules:WaitForChild("Homes"))
local Items = require(Modules:WaitForChild("Items"))
local Progression = require(Modules:WaitForChild("Progression"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local LootService = {}

LootService.Again = 4 * 3600 -- za kolik sekund Shelby koupí novou

function LootService.Steal(player, id, random)
	local data = PlayerData.Get(player)
	local item = Items.Goods[id]
	if not data or not item or not item.Stolen then
		return false
	end
	if os.time() - (data.Loot[id] or 0) < LootService.Again then
		Economy.Popup(player, "You already took that one. Shelby has not bought a new one yet", "warn")
		return false
	end
	local value = math.floor((item.MinValue + (item.MaxValue - item.MinValue) * (random or math.random())) * Progression.LostScale(data.Level) + 0.5)
	if not Economy.Collect(player, id, value) then
		return false
	end
	data.Loot[id] = os.time()
	Homes.Mark(data.Hot, "Shelby", id, 1)
	Economy.Popup(player, "Stolen! No trader will touch it", "info")
	return true
end

function LootService.Start()
	for _, prompt in ipairs(CollectionService:GetTagged("LootPrompt")) do
		prompt.Triggered:Connect(function(player)
			if LootService.Steal(player, prompt:GetAttribute("Item")) then
				Remotes.Effect:FireClient(player, "Collect", { Position = prompt.Parent.Position, Value = 0, Id = prompt:GetAttribute("Item") })
			end
		end)
	end
end

return LootService
