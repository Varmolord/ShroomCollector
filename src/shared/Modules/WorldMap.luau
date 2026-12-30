-- Tvar světa a zóny. Používá ho stavitel světa, spawner, stánky i UI.
-- Souřadnice jsou X a Z ve studech, střed vesnice je 0, 0.
local WorldMap = {}

WorldMap.Seed = 41.7
WorldMap.HalfSize = 896
WorldMap.WaterLevel = -4
WorldMap.HubRadius = 46
WorldMap.EdgeStart = 765 -- odsud ven rostou hory, které svět uzavírají

-- Mushrooms: chance = váha při losování, max = kolik jich smí být v zóně najednou.
WorldMap.Zones = {
	{
		Id = "Forest",
		Name = "Mosswood Forest",
		Level = 1,
		X = 0,
		Z = 0,
		Radius = 380,
		Elevation = 8,
		Limit = 170, -- velká zóna uživí víc hub najednou
		ValueMultiplier = 1,
		Color = Color3.fromRGB(62, 140, 78),
		Mushrooms = {
			{ id = "Button", chance = 60, max = 60 },
			{ id = "Red", chance = 45, max = 60 },
			{ id = "Honey", chance = 38, max = 45 },
			{ id = "Morel", chance = 5, max = 8 },
			{ id = "Moss", chance = 18, max = 35 },
			{ id = "Iced", chance = 6, max = 8 },
			{ id = "Click", chance = 5, max = 6 },
			{ id = "Rainbow", chance = 1.5, max = 2 },
			{ id = "Golden", chance = 0.4, max = 2 },
		},
	},
	{
		Id = "Frost",
		Name = "Frost Ridge",
		Level = 3,
		X = 0,
		Z = -600,
		Radius = 140,
		Elevation = 38,
		ValueMultiplier = 1.5,
		Color = Color3.fromRGB(58, 125, 181),
		Mushrooms = {
			{ id = "Iced", chance = 50, max = 25 },
			{ id = "Snowcap", chance = 45, max = 25 },
			{ id = "Igloo", chance = 34, max = 20 },
			{ id = "Frostbell", chance = 14, max = 8 },
			{ id = "Yeti", chance = 7, max = 2 },
			{ id = "Moss", chance = 10, max = 6 },
			{ id = "Sun", chance = 6, max = 3 },
			{ id = "Click", chance = 12, max = 3 },
			{ id = "Golden", chance = 0.5, max = 1 },
		},
	},
	{
		Id = "Canyon",
		Name = "Sun Canyon",
		Level = 6,
		X = 469,
		Z = -374,
		Radius = 140,
		Elevation = 14,
		ValueMultiplier = 2,
		Color = Color3.fromRGB(201, 116, 38),
		Mushrooms = {
			{ id = "Sun", chance = 45, max = 20 },
			{ id = "Cactus", chance = 50, max = 25 },
			{ id = "Dune", chance = 38, max = 20 },
			{ id = "Fossil", chance = 14, max = 8 },
			{ id = "Red", chance = 8, max = 6 },
			{ id = "Click", chance = 12, max = 3 },
			{ id = "Rainbow", chance = 2, max = 1 },
			{ id = "Golden", chance = 0.6, max = 1 },
		},
	},
	{
		Id = "Grove",
		Name = "Rainbow Grove",
		Level = 10,
		X = 585,
		Z = 134,
		Radius = 140,
		Elevation = 26,
		ValueMultiplier = 2.5,
		Color = Color3.fromRGB(140, 74, 170),
		Mushrooms = {
			{ id = "Crystal", chance = 50, max = 25 },
			{ id = "Sun", chance = 30, max = 15 },
			{ id = "Candy", chance = 40, max = 20 },
			{ id = "Lantern", chance = 9, max = 4 },
			{ id = "Snowcap", chance = 10, max = 6 },
			{ id = "Click", chance = 10, max = 3 },
			{ id = "Rainbow", chance = 9, max = 3 },
			{ id = "Golden", chance = 0.7, max = 1 },
		},
	},
	{
		Id = "Swamp",
		Name = "Murky Swamp",
		Level = 15,
		X = 260,
		Z = 541,
		Radius = 140,
		Elevation = -1,
		MinHeight = -9, -- pod hladinou vzniknou tůně
		ValueMultiplier = 3,
		Color = Color3.fromRGB(92, 112, 46),
		Mushrooms = {
			{ id = "Bog", chance = 55, max = 25 },
			{ id = "Toxic", chance = 40, max = 20 },
			{ id = "Jelly", chance = 30, max = 15 },
			{ id = "Eyeball", chance = 10, max = 5 },
			{ id = "Witch", chance = 4, max = 1 },
			{ id = "Moss", chance = 8, max = 6 },
			{ id = "King", chance = 7, max = 2 },
			{ id = "Rainbow", chance = 3, max = 1 },
			{ id = "Golden", chance = 0.8, max = 1 },
		},
	},
	{
		Id = "Blossom",
		Name = "Blossom Hills",
		Level = 20,
		X = -260,
		Z = 541,
		Radius = 140,
		Elevation = 20,
		ValueMultiplier = 3.5,
		Color = Color3.fromRGB(214, 98, 146),
		Mushrooms = {
			{ id = "Blossom", chance = 60, max = 30 },
			{ id = "Crystal", chance = 22, max = 12 },
			{ id = "Heart", chance = 34, max = 18 },
			{ id = "Butterfly", chance = 11, max = 5 },
			{ id = "Button", chance = 8, max = 6 },
			{ id = "King", chance = 8, max = 2 },
			{ id = "Rainbow", chance = 4, max = 2 },
			{ id = "Golden", chance = 1, max = 1 },
		},
	},
	{
		Id = "Volcano",
		Name = "Ember Volcano",
		Level = 26,
		X = -585,
		Z = 134,
		Radius = 140,
		Elevation = 16,
		ValueMultiplier = 4,
		Color = Color3.fromRGB(196, 62, 34),
		Mushrooms = {
			{ id = "Ash", chance = 50, max = 25 },
			{ id = "Lava", chance = 42, max = 22 },
			{ id = "Obsidian", chance = 38, max = 20 },
			{ id = "Phoenix", chance = 5, max = 2 },
			{ id = "Sun", chance = 6, max = 5 },
			{ id = "King", chance = 10, max = 3 },
			{ id = "Golden", chance = 1.2, max = 1 },
		},
	},
	{
		Id = "Starfall",
		Name = "Starfall Peak",
		Level = 33,
		X = -469,
		Z = -374,
		Radius = 140,
		Elevation = 48,
		ValueMultiplier = 5,
		Color = Color3.fromRGB(88, 76, 176),
		Mushrooms = {
			{ id = "Void", chance = 50, max = 25 },
			{ id = "Star", chance = 38, max = 20 },
			{ id = "Moon", chance = 32, max = 16 },
			{ id = "Planet", chance = 6, max = 3 },
			{ id = "Crystal", chance = 10, max = 8 },
			{ id = "King", chance = 10, max = 3 },
			{ id = "Rainbow", chance = 6, max = 2 },
			{ id = "Golden", chance = 1.5, max = 1 },
		},
	},
}

-- Krajina mezi zónami. Rostou tu běžné houby, jen řidčeji.
WorldMap.Wilds = {
	Id = "Wilds",
	Name = "Wilds",
	Level = 1,
	ValueMultiplier = 1,
	NearbyTarget = 12,
	Mushrooms = {
		{ id = "Button", chance = 55, max = 40 },
		{ id = "Red", chance = 30, max = 25 },
		{ id = "Honey", chance = 24, max = 22 },
		{ id = "Moss", chance = 25, max = 25 },
		{ id = "Click", chance = 2, max = 2 },
		{ id = "Golden", chance = 0.5, max = 1 },
	},
}

WorldMap.Lakes = {
	{ X = 197, Z = -410, Radius = 48 },
	{ X = 356, Z = 284, Radius = 50 },
	{ X = -444, Z = -102, Radius = 46 },
}

-- Řeky tečou lesem mezi jezery. Body se proloží hladkou křivkou.
local RIVER_POINTS = {
	{ { -444, -102 }, { -300, -60 }, { -215, 40 }, { -110, 130 }, { 20, 165 }, { 130, 150 }, { 235, 205 }, { 356, 284 } },
	{ { 197, -410 }, { 150, -290 }, { 60, -215 }, { -60, -190 }, { -160, -120 }, { -240, -90 }, { -300, -60 } },
}
WorldMap.RiverWidth = 11 -- od středu k břehu

-- Tábor zadavatele úkolů, vede k němu vlastní pěšina.
WorldMap.QuestCamp = { X = 195, Z = -45, Height = 5 }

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

local function catmull(a, b, c, d, t)
	return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
end

WorldMap.Rivers = {}
for index, points in ipairs(RIVER_POINTS) do
	local line = {}
	for i = 1, #points - 1 do
		local a, b, c, d = points[math.max(1, i - 1)], points[i], points[i + 1], points[math.min(#points, i + 2)]
		for step = 0, 11 do
			local t = step / 12
			table.insert(line, { catmull(a[1], b[1], c[1], d[1], t), catmull(a[2], b[2], c[2], d[2], t) })
		end
	end
	table.insert(line, points[#points])
	WorldMap.Rivers[index] = line
end

-- Vzdálenost od středu nejbližší řeky.
function WorldMap.RiverDistance(x, z)
	local best = math.huge
	if x * x + z * z > 520 * 520 then
		return best
	end
	for _, line in ipairs(WorldMap.Rivers) do
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			local px, pz = x - a[1], z - a[2]
			-- Úseky mají do 20 studů, vzdálené se dají rychle přeskočit.
			if px * px + pz * pz < 6400 then
				local dx, dz = b[1] - a[1], b[2] - a[2]
				local t = math.clamp((px * dx + pz * dz) / (dx * dx + dz * dz), 0, 1)
				local ox, oz = px - dx * t, pz - dz * t
				best = math.min(best, ox * ox + oz * oz)
			end
		end
	end
	return math.sqrt(best)
end

-- Cesty vedou z vesnice do každé zóny a do tábora s úkoly.
WorldMap.Paths = {}
WorldMap.Stands = { { Zone = "Forest", X = 26, Z = -6, Height = 0, Yaw = 90 } }
for _, zone in ipairs(WorldMap.Zones) do
	local distance = length(zone.X, zone.Z)
	zone.Distance = distance
	zone.DirX, zone.DirZ = 0, -1
	if distance > 0 then
		zone.DirX, zone.DirZ = zone.X / distance, zone.Z / distance
		local stop = distance - zone.Radius
		table.insert(WorldMap.Paths, { Name = zone.Name, DirX = zone.DirX, DirZ = zone.DirZ, Stop = stop, Height = zone.Elevation, Phase = zone.Level })
		-- Stánek stojí kousek za vstupem, čelem k cestě.
		table.insert(WorldMap.Stands, {
			Zone = zone.Id,
			X = zone.DirX * (stop + 12) - zone.DirZ * 24,
			Z = zone.DirZ * (stop + 12) + zone.DirX * 24,
			Height = zone.Elevation,
			Yaw = math.deg(math.atan2(-zone.DirZ, zone.DirX)),
		})
	end
end
do
	local camp = WorldMap.QuestCamp
	local distance = length(camp.X, camp.Z)
	table.insert(WorldMap.Paths, { Name = "Barkley", DirX = camp.X / distance, DirZ = camp.Z / distance, Stop = distance - 30, Height = camp.Height, Phase = 0 })
end

-- O kolik se cesta v dané vzdálenosti od vesnice stáčí do strany.
local function bendAt(path, along)
	return math.sin(along / 46 + path.Phase) * 15 * smooth((along - 50) / 60) * smooth((path.Stop - along) / 60)
end

function WorldMap.PathPoint(path, along)
	local bend = bendAt(path, along)
	return path.DirX * along - path.DirZ * bend, path.DirZ * along + path.DirX * bend
end

-- Vzdálenost od nejbližší cesty a výška, kterou v tom místě cesta má.
function WorldMap.Path(x, z)
	local best, height = math.huge, 0
	for _, path in ipairs(WorldMap.Paths) do
		local along = x * path.DirX + z * path.DirZ
		local clamped = math.clamp(along, 0, path.Stop + 35)
		local side = x * -path.DirZ + z * path.DirX
		local distance = length(along - clamped, side - bendAt(path, clamped))
		if distance < best then
			best = distance
			height = path.Height * smooth((clamped - WorldMap.HubRadius) / math.max(1, path.Stop - WorldMap.HubRadius))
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

-- Kde houby rostou: v zóně, v krajině kolem, nebo (ve vesnici a v horách) nikde.
function WorldMap.GrowingAreaAt(x, z)
	local radius = length(x, z)
	if radius < WorldMap.HubRadius + 5 then
		return nil
	end
	return WorldMap.ZoneAt(x, z) or (radius < WorldMap.EdgeStart and WorldMap.Wilds or nil)
end

-- Zóna, ve které místo leží, nebo která začíná nejvýš margin studů od něj.
function WorldMap.ZoneNear(x, z, margin)
	local best, bestDistance = nil, margin
	for _, zone in ipairs(WorldMap.Zones) do
		local distance = length(x - zone.X, z - zone.Z) - zone.Radius
		if distance <= bestDistance then
			best, bestDistance = zone, distance
		end
	end
	return best
end

-- Místo na cestě kousek před vstupem do zóny (offset ve studech, záporný = před zónou).
function WorldMap.Entrance(zone, offset)
	local along = zone.Distance - zone.Radius + offset
	return zone.DirX * along, zone.DirZ * along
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

-- Jak moc je místo součástí jezera (0 až 1).
function WorldMap.LakeInfluence(x, z)
	local strongest = 0
	for _, lake in ipairs(WorldMap.Lakes) do
		local distance = length(x - lake.X, z - lake.Z)
		if distance < lake.Radius * 1.4 then
			local wobble = noise(x, z, 18, 7.5) * 8
			strongest = math.max(strongest, smooth(1 - (distance + wobble - lake.Radius * 0.5) / (lake.Radius * 0.5)))
		end
	end
	return strongest
end

-- Jak moc je místo součástí koryta řeky (0 až 1). Šířka se mírně mění.
function WorldMap.RiverInfluence(x, z)
	local distance = WorldMap.RiverDistance(x, z)
	if distance > 40 then
		return 0
	end
	local width = WorldMap.RiverWidth + noise(x, z, 30, 21.5) * 5
	return smooth(1 - (distance - width * 0.45) / (width * 0.55 + 9))
end

local relief = {}
function relief.Forest(x, z)
	return noise(x, z, 62) * 24 + noise(x, z, 24) * 5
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

function relief.Swamp(x, z)
	return noise(x, z, 34, 13.5) * 20 + noise(x, z, 15) * 3
end
function relief.Blossom(x, z)
	return noise(x, z, 48, 15.5) * 30 + noise(x, z, 20) * 3
end
function relief.Volcano(x, z, zone)
	-- Kužel s kráterem uprostřed zóny.
	local distance = length(x - zone.X, z - zone.Z)
	local cone = smooth(1 - (distance - 16) / 80) * 46
	local crater = smooth(1 - (distance - 6) / 16) * 22
	return cone - crater + noise(x, z, 24, 17.5) * 9
end
function relief.Starfall(x, z)
	-- Krátery po dopadech: mělké mísy s vyvýšeným okrajem.
	local ring = math.abs(noise(x, z, 42, 19.5))
	return smooth(ring / 0.35) * 14 + noise(x, z, 18) * 4
end

function WorldMap.Height(x, z)
	local height = math.max(1.5, 8 + noise(x, z, 75) * 20 + noise(x, z, 28) * 5)
	local zone, strength = WorldMap.Influence(x, z)
	if zone then
		height = lerp(height, math.max(zone.MinHeight or 1.5, zone.Elevation + relief[zone.Id](x, z, zone)), strength)
	end

	local radius = length(x, z)
	local edge = smooth((radius - WorldMap.EdgeStart) / 80)
	height += edge * (85 + noise(x, z, 40, 11.5) * 60)

	local pathDistance, pathHeight = WorldMap.Path(x, z)
	height = lerp(height, pathHeight, smooth(1 - (pathDistance - 6) / 24))
	for _, stand in ipairs(WorldMap.Stands) do
		height = lerp(height, stand.Height, smooth(1 - (length(x - stand.X, z - stand.Z) - 17) / 14))
	end
	local camp = WorldMap.QuestCamp
	height = lerp(height, camp.Height, smooth(1 - (length(x - camp.X, z - camp.Z) - 20) / 18))
	height = lerp(height, 0, smooth(1 - (radius - WorldMap.HubRadius) / 40))

	height = lerp(height, -15, WorldMap.LakeInfluence(x, z))
	return lerp(height, -11, WorldMap.RiverInfluence(x, z))
end

-- Mosty: všude, kde cesta kříží řeku.
WorldMap.Bridges = {}
WorldMap.BridgeLength = 46
for _, path in ipairs(WorldMap.Paths) do
	local previous = math.huge
	local falling = false
	for along = WorldMap.HubRadius, path.Stop do
		local x, z = WorldMap.PathPoint(path, along)
		local distance = WorldMap.RiverDistance(x, z)
		if falling and distance > previous and previous < WorldMap.RiverWidth then
			local half = WorldMap.BridgeLength / 2 - 1
			local ax, az = WorldMap.PathPoint(path, along - half)
			local bx, bz = WorldMap.PathPoint(path, along + half)
			table.insert(WorldMap.Bridges, {
				From = { X = ax, Z = az, Height = WorldMap.Height(ax, az) },
				To = { X = bx, Z = bz, Height = WorldMap.Height(bx, bz) },
			})
			falling = false
		elseif distance < previous then
			falling = true
		end
		previous = distance
	end
end

-- Je místo volné? Vynechá cesty, vesnici, stánky, tábor a mosty. Space = kolik místa věc kolem sebe potřebuje.
-- Řídí se tím kulisy i rostoucí houby.
WorldMap.PathClearance = 7
function WorldMap.IsClear(x, z, space)
	if length(x, z) < WorldMap.HubRadius + space + 2 or WorldMap.Path(x, z) < WorldMap.PathClearance + space then
		return false
	end
	for _, stand in ipairs(WorldMap.Stands) do
		if length(x - stand.X, z - stand.Z) < 18 + space then
			return false
		end
	end
	for _, bridge in ipairs(WorldMap.Bridges) do
		if length(x - bridge.From.X, z - bridge.From.Z) < 9 + space or length(x - bridge.To.X, z - bridge.To.Z) < 9 + space then
			return false
		end
	end
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Distance > 0 then
			local gateX, gateZ = WorldMap.Entrance(zone, -10)
			if length(x - gateX, z - gateZ) < 13 + space then
				return false -- brána do zóny
			end
		end
	end
	return length(x - WorldMap.QuestCamp.X, z - WorldMap.QuestCamp.Z) >= 20 + space
end

return WorldMap
