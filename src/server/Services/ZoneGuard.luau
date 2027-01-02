-- Hlídá zamčené zóny. Dovnitř nepustí už tunel, tohle je pojistka proti obejití.
-- Když je v place jen jeden kraj, není mezi čím hlídat a hráče bez levelu vrací TravelService.Arrive.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Places = require(Modules:WaitForChild("Places"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local ZoneGuard = {}

local TOLERANCE = 5 -- o kolik studů smí být hráč za hranicí kvůli zpoždění sítě
local VILLAGE = CFrame.new(6, 5, 27)

local lastSafe = setmetatable({}, { __mode = "k" })

function ZoneGuard.Run()
	if Places.Here() then
		return
	end
	while true do
		task.wait(0.4)
		for _, player in ipairs(Players:GetPlayers()) do
			local data = PlayerData.Get(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if data and root then
				local position = root.Position
				local zone = WorldMap.ZoneAt(position.X, position.Z)
				if data.Level >= zone.Level then
					lastSafe[player] = character:GetPivot()
				else
					if WorldMap.IsInside(position.X, position.Z, zone, TOLERANCE) then
						character:PivotTo(lastSafe[player] or VILLAGE)
						Economy.MeetsZone(player, zone) -- ukáže, od jakého levelu se zóna otevře
					end
				end
			end
		end
	end
end

return ZoneGuard
