-- Nálada krajiny: střídání dne a noci a vzduch, který má v každé zóně jinou barvu a hustotu.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Caves = require(Modules:WaitForChild("Caves"))
local DayCycle = require(Modules:WaitForChild("DayCycle"))
local Auras = require(Modules:WaitForChild("Auras"))
local Gear = require(Modules:WaitForChild("Gear"))
local Weather = require(Modules:WaitForChild("Weather"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))

local Mood = {}

local rgb = Color3.fromRGB
local STEP = 0.1
local FOLLOW = 0.05 -- jak rychle se vzduch po přechodu do jiné zóny změní

-- Air = barva vzduchu, Far = barva dálky, Density = hustota mlhy, Shade = barva stínů.
Mood.Zones = {
	Forest = { Air = rgb(150, 206, 178), Far = rgb(70, 128, 112), Density = 0.42, Haze = 2.2, Shade = rgb(112, 140, 122) },
	Frost = { Air = rgb(222, 238, 250), Far = rgb(150, 188, 220), Density = 0.44, Haze = 2.6, Shade = rgb(142, 160, 184) },
	Canyon = { Air = rgb(255, 224, 176), Far = rgb(222, 150, 96), Density = 0.3, Haze = 1.8, Shade = rgb(160, 136, 116) },
	Beach = { Air = rgb(206, 238, 250), Far = rgb(120, 190, 220), Density = 0.24, Haze = 1, Shade = rgb(150, 156, 156) },
	Grove = { Air = rgb(206, 188, 240), Far = rgb(132, 120, 200), Density = 0.36, Haze = 1.9, Shade = rgb(136, 128, 160) },
	Swamp = { Air = rgb(166, 178, 128), Far = rgb(94, 108, 66), Density = 0.5, Haze = 3, Shade = rgb(112, 122, 94) },
	Blossom = { Air = rgb(255, 220, 232), Far = rgb(232, 160, 190), Density = 0.3, Haze = 1.6, Shade = rgb(160, 138, 146) },
	Kingdom = { Air = rgb(220, 232, 214), Far = rgb(150, 178, 190), Density = 0.26, Haze = 1.2, Shade = rgb(142, 146, 138) },
	Volcano = { Air = rgb(208, 142, 116), Far = rgb(112, 52, 42), Density = 0.46, Haze = 2.8, Shade = rgb(142, 104, 98) },
	Starfall = { Air = rgb(176, 160, 240), Far = rgb(84, 70, 160), Density = 0.36, Haze = 1.9, Shade = rgb(120, 112, 162) },
}
local NIGHT_AIR, NIGHT_FAR, NIGHT_SHADE = rgb(40, 92, 104), rgb(14, 40, 58), rgb(58, 88, 100)

-- Bažina je zahalená hustou mlhou. S brýlemi od Nettie hráč vidí dál: 0 = bez výbavy, 1 = brýle, 2 = světlušky.
Mood.Fog = { [0] = { Density = 0.8, Haze = 8 }, [1] = { Density = 0.56, Haze = 4 }, [2] = { Density = 0.36, Haze = 1.8 } }
Mood.Owned = nil
Mood.Dark = 0 -- tma u stromu z plamene (Ui/FlameTree): 0 = nic, 1 = hluboká noc

-- Hodiny posunuté k nejbližší půlnoci.
function Mood.Dusk(clock, dark)
	return (clock + ((clock > 12 and 24 or 0) - clock) * dark) % 24
end

-- Hodnoty osvětlení pro zónu a míru noci (0 až 1).
function Mood.Mix(zoneId, night, owned)
	local zone = Mood.Zones[zoneId] or Mood.Zones.Forest
	local density, haze = zone.Density, zone.Haze
	if zoneId == "Swamp" then
		local item = Gear.Best(owned, "Fog")
		density, haze = Mood.Fog[item and item.Factor or 0].Density, Mood.Fog[item and item.Factor or 0].Haze
	end
	return {
		Air = zone.Air:Lerp(NIGHT_AIR, night * 0.8),
		Far = zone.Far:Lerp(NIGHT_FAR, night * 0.85),
		Shade = zone.Shade:Lerp(NIGHT_SHADE, night * 0.75),
		Density = density + night * 0.04,
		Haze = haze * (1 - night * 0.35),
	}
end

-- Bouře vzduch zahustí a přebarví.
Mood.Storms = {
	Blizzard = { Air = rgb(236, 244, 252), Far = rgb(206, 222, 238), Density = 0.74, Haze = 7 },
	Sandstorm = { Air = rgb(232, 186, 118), Far = rgb(206, 146, 82), Density = 0.8, Haze = 8 },
	Eruption = { Air = rgb(214, 96, 62), Far = rgb(120, 34, 24), Density = 0.52, Haze = 3.6 },
	["Star shower"] = { Air = rgb(150, 140, 250), Far = rgb(64, 50, 150), Density = 0.34, Haze = 1.6 },
}

-- V jeskyni je pořád stejně, ať je venku den nebo noc.
function Mood.Cave(id)
	local cave = Caves.List[id]
	return { Air = cave.Air, Far = cave.Far, Shade = cave.Shade, Density = cave.Density, Haze = cave.Haze }
end

function Mood.Start()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Offset = 0.15
	atmosphere.Glare = 0.2
	atmosphere.Parent = Lighting
	local now, before = nil, nil
	while true do
		local clock = Mood.Dusk(DayCycle.Clock(workspace:GetServerTimeNow()), Mood.Dark)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local zone = root and WorldMap.ZoneAt(root.Position.X, root.Position.Z)
		local cave = root and Caves.At(root.Position)
		local goal = cave and Mood.Cave(cave) or Mood.Mix(zone and zone.Id or "Forest", DayCycle.Night(clock), Auras.Resists(Players.LocalPlayer, "Fog") and { GearFirefly = true } or Mood.Owned)
		if zone and not cave and Weather.Active(zone.Id, workspace:GetServerTimeNow()) then
			for name, value in pairs(Mood.Storms[Weather.List[zone.Id].Kind]) do
				goal[name] = value
			end
		end
		-- Do jeskyně a z ní se světlo mění naráz, hráč se tam přenáší za zatmívačkou.
		if not now or cave ~= before then
			now = table.clone(goal)
		end
		before = cave
		for name, value in pairs(goal) do
			now[name] = type(value) == "number" and now[name] + (value - now[name]) * FOLLOW or now[name]:Lerp(value, FOLLOW)
		end
		Lighting.ClockTime = clock
		Lighting.OutdoorAmbient = now.Shade
		Lighting.Ambient = now.Shade:Lerp(Color3.new(), 0.25)
		atmosphere.Color, atmosphere.Decay = now.Air, now.Far
		atmosphere.Density, atmosphere.Haze = now.Density, now.Haze
		task.wait(Mood.Dark > 0 and Mood.Dark < 0.99 and 0.03 or STEP) -- stmívání má být plynulé
	end
end

return Mood
