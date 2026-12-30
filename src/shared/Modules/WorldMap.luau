-- Tvar světa a zóny. Používá ho stavitel světa, spawner, stánky i UI.
-- Souřadnice jsou X a Z ve studech, střed vesnice je 0, 0.
local WorldMap = {}

WorldMap.Seed = 41.7
WorldMap.HalfSize = 512
WorldMap.WaterLevel = -4
WorldMap.HubRadius = 55
WorldMap.EdgeStart = 432 -- odsud ven rostou hory, které svět uzavírají

-- Mushrooms: chance = váha při losování, max = kolik jich smí být v zóně najednou.
WorldMap.Zones = {
	{
		Id = "Meadow",
		Name = "Sunny Meadow",
		Level = 1,
		X = 0,
		Z = -200,
		Radius = 130,
		Elevation = 6,
		ValueMultiplier = 1,
		Color = Color3.fromRGB(62, 140, 78),
		Mushrooms = {
			{ id = "Red", chance = 80, max = 40 },
			{ id = "Iced", chance = 12, max = 6 },
			{ id = "Click", chance = 6, max = 2 },
			{ id = "Rainbow", chance = 2, max = 1 },
		},
	},
	{
		Id = "Frost",
		Name = "Frost Ridge",
		Level = 3,
		X = -295,
		Z = 60,
		Radius = 125,
		Elevation = 38,
		ValueMultiplier = 1.5,
		Color = Color3.fromRGB(58, 125, 181),
		Mushrooms = {
			{ id = "Iced", chance = 70, max = 30 },
			{ id = "Red", chance = 15, max = 10 },
			{ id = "Click", chance = 15, max = 3 },
		},
	},
	{
		Id = "Canyon",
		Name = "Sun Canyon",
		Level = 5,
		X = 295,
		Z = 60,
		Radius = 125,
		Elevation = 14,
		ValueMultiplier = 2.5,
		Color = Color3.fromRGB(201, 116, 38),
		Mushrooms = {
			{ id = "Sun", chance = 70, max = 25 },
			{ id = "Red", chance = 12, max = 10 },
			{ id = "Click", chance = 18, max = 3 },
		},
	},
	{
		Id = "Grove",
		Name = "Rainbow Grove",
		Level = 8,
		X = 0,
		Z = 305,
		Radius = 115,
		Elevation = 26,
		ValueMultiplier = 4,
		Color = Color3.fromRGB(140, 74, 170),
		Mushrooms = {
			{ id = "Sun", chance = 35, max = 15 },
			{ id = "Iced", chance = 35, max = 15 },
			{ id = "Click", chance = 15, max = 3 },
			{ id = "Rainbow", chance = 15, max = 3 },
		},
	},
}

WorldMap.Pond = { X = 160, Z = -90, Radius = 40 }

local function smooth(value)
	value = math.clamp(value, 0, 1)
	return value * value * (3 - 2 * value)
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function length(x, z)
	return math.sqrt(x * x + z * z)
end

local function noise(x, z, size, offset)
	return math.noise(x / size + WorldMap.Seed, z / size - WorldMap.Seed, offset or 0.5)
end

-- Místa pro výkupní stánky: jeden ve vesnici a jeden u vstupu do každé vzdálenější zóny.
-- Yaw otáčí pult směrem k cestě.
WorldMap.Stands = { { X = 24, Z = -8, Height = 0, Yaw = 90 } }
for _, zone in ipairs(WorldMap.Zones) do
	local distance = length(zone.X, zone.Z)
	zone.DirX, zone.DirZ, zone.Distance = zone.X / distance, zone.Z / distance, distance
	if zone.Level > 1 then
		local along = distance - zone.Radius + 12
		table.insert(WorldMap.Stands, {
			X = zone.DirX * along - zone.DirZ * 24,
			Z = zone.DirZ * along + zone.DirX * 24,
			Height = zone.Elevation,
			Yaw = math.deg(math.atan2(-zone.DirZ, zone.DirX)),
		})
	end
end

-- Vzdálenost od nejbližší cesty a výška, kterou v tom místě cesta má.
function WorldMap.Path(x, z)
	local best, height = math.huge, 0
	for _, zone in ipairs(WorldMap.Zones) do
		local along = x * zone.DirX + z * zone.DirZ
		local stop = zone.Distance - zone.Radius
		local clamped = math.clamp(along, 0, stop + 35)
		local side = x * -zone.DirZ + z * zone.DirX
		-- Mírné zákruty, které se u vesnice a u zóny narovnají.
		local bend = math.sin(clamped / 28 + zone.Level) * 7 * smooth((clamped - 50) / 30) * smooth((stop - clamped) / 30)
		local distance = length(along - clamped, side - bend)
		if distance < best then
			best = distance
			height = zone.Elevation * smooth((clamped - WorldMap.HubRadius) / math.max(1, stop - WorldMap.HubRadius))
		end
	end
	return best, height
end

function WorldMap.ZoneAt(x, z)
	for _, zone in ipairs(WorldMap.Zones) do
		if length(x - zone.X, z - zone.Z) <= zone.Radius then
			return zone
		end
	end
	return nil
end

-- Zóna, která v daném místě určuje vzhled krajiny, a síla jejího vlivu (0 až 1).
function WorldMap.Influence(x, z)
	local best, strength = nil, 0
	for _, zone in ipairs(WorldMap.Zones) do
		local weight = smooth(1 - (length(x - zone.X, z - zone.Z) - zone.Radius) / 70)
		if weight > strength then
			best, strength = zone, weight
		end
	end
	return best, strength
end

function WorldMap.PondInfluence(x, z)
	local pond = WorldMap.Pond
	local wobble = noise(x, z, 18, 7.5) * 8
	return smooth(1 - (length(x - pond.X, z - pond.Z) + wobble - pond.Radius * 0.45) / (pond.Radius * 0.55))
end

local relief = {}
function relief.Meadow(x, z)
	return noise(x, z, 55) * 20 + noise(x, z, 22) * 4
end
function relief.Frost(x, z)
	-- Ostré hřebeny: čím blíž nule je šum, tím výš.
	local ridge = 1 - math.abs(noise(x, z, 60, 3.5)) * 2
	return ridge * 20 - 12 + noise(x, z, 20) * 5
end
function relief.Canyon(x, z)
	-- Stolové hory se strmými stěnami a písečné dno mezi nimi.
	local mesa = smooth((noise(x, z, 46, 5.5) - 0.12) / 0.1)
	local upper = smooth((noise(x, z, 46, 5.5) - 0.34) / 0.08)
	return mesa * 17 + upper * 13 + noise(x, z, 25) * 4
end
function relief.Grove(x, z)
	-- Terasy.
	local raw = noise(x, z, 65, 9.5) * 30
	local step = math.floor(raw / 7)
	return (step + smooth((raw / 7 - step - 0.55) / 0.45)) * 7 + noise(x, z, 20) * 2
end

function WorldMap.Height(x, z)
	local height = math.max(1.5, 8 + noise(x, z, 75) * 20 + noise(x, z, 28) * 5)
	local zone, strength = WorldMap.Influence(x, z)
	if zone then
		height = lerp(height, math.max(1.5, zone.Elevation + relief[zone.Id](x, z)), strength)
	end

	local radius = length(x, z)
	local edge = smooth((radius - WorldMap.EdgeStart) / 80)
	height += edge * (85 + noise(x, z, 40, 11.5) * 60)

	height = lerp(height, -15, WorldMap.PondInfluence(x, z))

	local pathDistance, pathHeight = WorldMap.Path(x, z)
	height = lerp(height, pathHeight, smooth(1 - (pathDistance - 6) / 24))
	for _, stand in ipairs(WorldMap.Stands) do
		height = lerp(height, stand.Height, smooth(1 - (length(x - stand.X, z - stand.Z) - 14) / 14))
	end
	return lerp(height, 0, smooth(1 - (radius - WorldMap.HubRadius) / 40))
end

return WorldMap
