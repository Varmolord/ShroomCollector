-- Tunely mezi kraji: kdo vejde do otvoru, vyjde na druhém konci. Do kraje nad jeho level hráče tunel nepustí.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Places = require(Modules:WaitForChild("Places"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local HouseService = require(script.Parent:WaitForChild("HouseService"))
local PartyService = require(script.Parent:WaitForChild("PartyService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local TravelService = require(script.Parent:WaitForChild("TravelService"))

local TunnelService = {}

local REACH = 7.5 -- jak blízko ke středu otvoru se musí dojít
local TICK = 0.15
local AGAIN = 3 -- po odmítnutí se hláška hned neopakuje

local waiting = setmetatable({}, { __mode = "k" }) -- [hráč] = dokdy ho tunely nechají být

-- Tunel, ve kterém místo leží, nebo nil.
function TunnelService.At(position)
	for _, portal in ipairs(WorldMap.Portals) do
		local dx, dz = position.X - portal.X, position.Z - portal.Z
		if dx * dx + dz * dz < REACH * REACH and math.abs(position.Y - portal.Height) < 16 then
			return portal
		end
	end
	return nil
end

-- Kde stojí ten, kdo vyšel z tunelu: zády k otvoru.
function TunnelService.Exit(portal)
	local out = portal.Out
	local at = Vector3.new(out.X, WorldMap.Height(out.X, out.Z) + 4, out.Z)
	return CFrame.lookAt(at, at + Vector3.new(portal.Nx, 0, portal.Nz))
end

function TunnelService.Enter(player, portal)
	local data = PlayerData.Get(player)
	if not data or os.clock() < (waiting[player] or 0) then
		return false
	end
	waiting[player] = os.clock() + AGAIN
	local zone = WorldMap.Zone(portal.To)
	if data.Level < zone.Level then
		Economy.MeetsZone(player, zone)
		return false
	end
	if not Places.Has(portal.To) then
		return TravelService.Go(player, portal.To, TunnelService.Exit(portal))
	end
	PartyService.Call(player, zone.Name, zone.Level, function(other)
		waiting[other] = os.clock() + AGAIN
		HouseService.Move(other, TunnelService.Exit(portal.Pair), zone.Name)
	end)
	return HouseService.Move(player, TunnelService.Exit(portal.Pair), zone.Name)
end

function TunnelService.Run()
	while true do
		task.wait(TICK)
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local portal = root and TunnelService.At(root.Position)
			if portal then
				TunnelService.Enter(player, portal)
			end
		end
	end
end

return TunnelService
