-- Shelbyho věci, jejichž účinek hlídá server: čaj zahřeje, lucerna svítí ostatním na očích a mince rozhodne o štěstí.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hotbar = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Hotbar"))
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local SlimeService = require(script.Parent:WaitForChild("SlimeService"))

local ToolService = {}

local ready = setmetatable({}, { __mode = "k" }) -- [hráč][věc] = kdy půjde znovu použít

local effects = {
	LostMug = function(player)
		AuraService.Give(player, "Pinecap")
		Economy.Popup(player, "Ahh, hot tea. The cold can't touch you for a while", "good")
	end,
	LostLantern = function(player)
		player:SetAttribute("Lantern", not player:GetAttribute("Lantern") or nil)
	end,
	StolenRecipe = function(player)
		SlimeService.Learn(player)
	end,
	LostCoin = function(player, random)
		if random < 0.5 then
			AuraService.Give(player, "Golden")
			Economy.Popup(player, "Heads! Your mushrooms are worth more for a while", "good")
		else
			Economy.Popup(player, "Tails. The coin looks sorry", "info")
		end
	end,
}

function ToolService.Use(player, id, random)
	local data = PlayerData.Get(player)
	local tool = type(id) == "string" and Hotbar.Tools[id]
	if not data or not tool or not tool.Server or not data.Inventory[id] then
		return false
	end
	local now = workspace:GetServerTimeNow()
	local times = ready[player] or {}
	ready[player] = times
	if now < (times[id] or 0) then
		return false
	end
	times[id] = now + tool.Wait
	player:SetAttribute("Wait" .. id, times[id]) -- podle toho lišta ukazuje, jak dlouho ještě počkat
	effects[id](player, random or math.random())
	return true
end

return ToolService
