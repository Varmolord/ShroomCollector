-- Hlídá zamčené zóny. Bariéru vidí jen klient, server je pojistka proti obejití.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local ZoneGuard = {}

local TOLERANCE = 5 -- o kolik studů smí být hráč za hranicí kvůli zpoždění sítě
local VILLAGE = CFrame.new(0, 5, 12)

local lastSafe = setmetatable({}, { __mode = "k" })

function ZoneGuard.Run()
	while true do
		task.wait(0.4)
		for _, player in ipairs(Players:GetPlayers()) do
			local data = PlayerData.Get(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if data and root then
				local position = root.Position
				local zone = WorldMap.ZoneNear(position.X, position.Z, 0)
				if not zone or data.Level >= zone.Level then
					lastSafe[player] = character:GetPivot()
				else
					local depth = zone.Radius - Vector3.new(position.X - zone.X, 0, position.Z - zone.Z).Magnitude
					if depth > TOLERANCE then
						character:PivotTo(lastSafe[player] or VILLAGE)
						Economy.MeetsZone(player, zone) -- ukáže, od jakého levelu se zóna otevře
					end
				end
			end
		end
	end
end

return ZoneGuard
