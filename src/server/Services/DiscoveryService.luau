-- Objevování: kam hráč dojde a koho potká, to se mu uloží a ukáže na mapě.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Landmarks = require(Modules:WaitForChild("Landmarks"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local DiscoveryService = {}

local TICK = 1
local INDOORS = 900 -- výš jsou jen vnitřky domů
local XP = { Zone = 60, Landmark = 15 }

local function nameOf(id)
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Id == id then
			return zone.Name, true
		end
	end
	return Landmarks.Get(id).Name, false
end

-- Podívá se kolem hráče stojícího na daném místě.
function DiscoveryService.Look(player, position, moving)
	local data = PlayerData.Get(player)
	if not data or position.Y > INDOORS then
		return
	end
	for _, id in ipairs(Landmarks.Discover(data.Seen, position.X, position.Z, data.Level, moving)) do
		data.Seen[id] = true
		local name, isZone = nameOf(id)
		-- Domovský les zná každý, ten se neoslavuje.
		if id ~= "Forest" then
			local xp = (isZone and XP.Zone or XP.Landmark) * math.max(1, data.Level)
			Economy.AddXP(player, xp)
			Economy.Popup(player, "Added to your map: " .. name .. "  +" .. xp .. " XP", "good")
		end
		Economy.MarkDirty(player)
	end
end

function DiscoveryService.Run()
	while true do
		task.wait(TICK)
		local shelby = CollectionService:GetTagged("Trader")[1]
		local moving = { Shelby = shelby and shelby.Position }
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				DiscoveryService.Look(player, root.Position, moving)
			end
		end
	end
end

return DiscoveryService
