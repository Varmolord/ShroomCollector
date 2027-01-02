-- Tvar světa a zóny. Používá ho stavitel světa, spawner, stánky i UI.
-- Každý kraj (zóna) je samostatný svět uzavřený horami, leží daleko od ostatních a chodí se do něj tunelem (WorldMap.Portals).
-- Kraje jsou vypečené v MapData a MapHeights (kreslí je assets/source/map), tady se z nich počítají výšky, cesty a mosty.
-- Souřadnice jsou X a Z ve studech, střed vesnice je 0, 0, sever je -Z.
local Data = require(script.Parent:WaitForChild("MapData"))
local Heights = { require(script.Parent:WaitForChild("MapHeights1")), require(script.Parent:WaitForChild("MapHeights2")) }

local Wonders = require(script.Parent:WaitForChild("Wonders"))

local WorldMap = {}

WorldMap.Seed = 41.7
WorldMap.WaterLevel = Data.WaterLevel
WorldMap.HubRadius = 46

-- Každá houba roste jen v jedné zóně.
-- Mushrooms: chance = váha při losování, max = kolik jich smí být v zóně najednou.
WorldMap.Zones = {
	{
		Id = "Forest",
		Name = "Mosswood Forest",
		Level = 1,
		ValueMultiplier = 1,
		Color = Color3.fromRGB(62, 140, 78),
		Mushrooms = {
			{ id = "Button", chance = 60, max = 60 },
			{ id = "Red", chance = 45, max = 60 },
			{ id = "Honey", chance = 38, max = 45 },
			{ id = "Morel", chance = 9, max = 10 },
			{ id = "Moss", chance = 18, max = 35 },
			{ id = "Click", chance = 5, max = 6 },
			{ id = "Golden", chance = 1, max = 2 },
			{ id = "Puffball", chance = 34, max = 17 },
			{ id = "Trumpet", chance = 30, max = 15 },
			{ id = "Bracket", chance = 30, max = 15 },
			{ id = "Acorncap", chance = 16, max = 8 },
		},
	},
	{
		Id = "Frost",
		Name = "Frost Ridge",
		Level = 3,
		ValueMultiplier = 1.2,
		Color = Color3.fromRGB(58, 125, 181),
		Mushrooms = {
			{ id = "Iced", chance = 50, max = 25 },
			{ id = "Snowcap", chance = 45, max = 25 },
			{ id = "Igloo", chance = 34, max = 20 },
			{ id = "Frostbell", chance = 14, max = 8 },
			{ id = "Yeti", chance = 7, max = 2 },
			{ id = "Snowman", chance = 30, max = 15 },
			{ id = "Snowflake", chance = 16, max = 8 },
			{ id = "Frozen", chance = 16, max = 8 },
			{ id = "Pinecap", chance = 30, max = 15 },
			{ id = "Aurora", chance = 8, max = 4 },
		},
	},
	{
		Id = "Canyon",
		Name = "Sun Canyon",
		Level = 6,
		ValueMultiplier = 1.35,
		Color = Color3.fromRGB(201, 116, 38),
		Mushrooms = {
			{ id = "Sun", chance = 45, max = 20 },
			{ id = "Cactus", chance = 50, max = 25 },
			{ id = "Dune", chance = 38, max = 20 },
			{ id = "Fossil", chance = 14, max = 8 },
			{ id = "Wheel", chance = 30, max = 15 },
			{ id = "Skullcap", chance = 16, max = 8 },
			{ id = "Mesa", chance = 30, max = 15 },
			{ id = "Tumble", chance = 34, max = 17 },
			{ id = "Sombrero", chance = 16, max = 8 },
			{ id = "Rattler", chance = 8, max = 4 },
		},
	},
	{
		Id = "Beach",
		Name = "Sunny Beach",
		Level = 8,
		ValueMultiplier = 1.45,
		Color = Color3.fromRGB(62, 176, 200),
		Mushrooms = {
			{ id = "Coral", chance = 50, max = 25 },
			{ id = "Shell", chance = 42, max = 22 },
			{ id = "Coconut", chance = 34, max = 18 },
			{ id = "Jelly", chance = 22, max = 12 },
			{ id = "Pearl", chance = 8, max = 4 },
			{ id = "Starfish", chance = 30, max = 15 },
			{ id = "Urchin", chance = 16, max = 8 },
			{ id = "Anemone", chance = 16, max = 8 },
			{ id = "Crabcap", chance = 30, max = 15 },
			{ id = "Parasol", chance = 34, max = 17 },
			{ id = "Reefback", chance = 7, max = 1 },
		},
	},
	{
		Id = "Grove",
		Name = "Rainbow Grove",
		Level = 10,
		ValueMultiplier = 1.6,
		Color = Color3.fromRGB(140, 74, 170),
		Mushrooms = {
			{ id = "Crystal", chance = 50, max = 25 },
			{ id = "Candy", chance = 40, max = 20 },
			{ id = "Lantern", chance = 9, max = 4 },
			{ id = "Rainbow", chance = 7, max = 2 },
			{ id = "Prism", chance = 16, max = 8 },
			{ id = "Pinwheel", chance = 30, max = 15 },
			{ id = "Bubbles", chance = 34, max = 17 },
			{ id = "Unicorn", chance = 8, max = 4 },
			{ id = "Cloud", chance = 16, max = 8 },
			{ id = "Lollipop", chance = 30, max = 15 },
		},
	},
	{
		Id = "Swamp",
		Name = "Murky Swamp",
		Level = 15,
		ValueMultiplier = 1.8,
		Color = Color3.fromRGB(92, 112, 46),
		Mushrooms = {
			{ id = "Bog", chance = 55, max = 25 },
			{ id = "Toxic", chance = 40, max = 20 },
			{ id = "Eyeball", chance = 10, max = 5 },
			{ id = "Witch", chance = 4, max = 1 },
			{ id = "Flytrap", chance = 16, max = 8 },
			{ id = "Cauldron", chance = 8, max = 4 },
			{ id = "Tentacle", chance = 16, max = 8 },
			{ id = "Lilypad", chance = 30, max = 15 },
			{ id = "Ribs", chance = 16, max = 8 },
			{ id = "Wisp", chance = 8, max = 4 },
		},
	},
	{
		Id = "Blossom",
		Name = "Blossom Hills",
		Level = 20,
		ValueMultiplier = 2,
		Color = Color3.fromRGB(214, 98, 146),
		Mushrooms = {
			{ id = "Blossom", chance = 60, max = 30 },
			{ id = "Heart", chance = 34, max = 18 },
			{ id = "Butterfly", chance = 11, max = 5 },
			{ id = "Tulip", chance = 30, max = 15 },
			{ id = "Sakura", chance = 8, max = 4 },
			{ id = "Teapot", chance = 16, max = 8 },
			{ id = "Fan", chance = 30, max = 15 },
			{ id = "Rose", chance = 16, max = 8 },
			{ id = "Lotus", chance = 8, max = 4 },
			{ id = "Daisy", chance = 34, max = 17 },
		},
	},
	{
		Id = "Kingdom",
		Name = "Mushroom Kingdom",
		Level = 24,
		ValueMultiplier = 2.15,
		Color = Color3.fromRGB(122, 44, 160),
		Mushrooms = {
			{ id = "Squire", chance = 50, max = 25 },
			{ id = "Tower", chance = 40, max = 20 },
			{ id = "Jewel", chance = 12, max = 6 },
			{ id = "King", chance = 6, max = 2 },
			{ id = "Crown", chance = 8, max = 4 },
			{ id = "Chalice", chance = 16, max = 8 },
			{ id = "Shield", chance = 16, max = 8 },
			{ id = "Jester", chance = 30, max = 15 },
			{ id = "Chest", chance = 8, max = 4 },
			{ id = "Scepter", chance = 30, max = 15 },
		},
	},
	{
		Id = "Volcano",
		Name = "Ember Volcano",
		Level = 28,
		ValueMultiplier = 2.35,
		Color = Color3.fromRGB(196, 62, 34),
		Mushrooms = {
			{ id = "Ash", chance = 50, max = 25 },
			{ id = "Lava", chance = 42, max = 22 },
			{ id = "Obsidian", chance = 38, max = 20 },
			{ id = "Phoenix", chance = 5, max = 2 },
			{ id = "Geyser", chance = 30, max = 15 },
			{ id = "Ember", chance = 34, max = 17 },
			{ id = "Dragon", chance = 8, max = 4 },
			{ id = "Furnace", chance = 16, max = 8 },
			{ id = "Torch", chance = 30, max = 15 },
			{ id = "Basalt", chance = 16, max = 8 },
		},
	},
	{
		Id = "Starfall",
		Name = "Starfall Peak",
		Level = 33,
		ValueMultiplier = 2.6,
		Color = Color3.fromRGB(88, 76, 176),
		Mushrooms = {
			{ id = "Void", chance = 50, max = 25 },
			{ id = "Star", chance = 38, max = 20 },
			{ id = "Moon", chance = 32, max = 16 },
			{ id = "Planet", chance = 6, max = 3 },
			{ id = "Comet", chance = 30, max = 15 },
			{ id = "Rocket", chance = 16, max = 8 },
			{ id = "Ufo", chance = 8, max = 4 },
			{ id = "Dish", chance = 30, max = 15 },
			{ id = "Galaxy", chance = 4, max = 3 },
			{ id = "Alien", chance = 16, max = 8 },
		},
	},
}


WorldMap.Lakes = {}
for _, lake in ipairs(Data.Lakes) do
	table.insert(WorldMap.Lakes, { X = lake[1], Z = lake[2], Radius = lake[3] })
end
WorldMap.Crater = { X = Data.Crater[1], Z = Data.Crater[2] }

-- Tábor zadavatele úkolů, vede k němu vlastní pěšina.
WorldMap.QuestCamp = { X = Data.Places.Quest[1], Z = Data.Places.Quest[2], Height = 2 }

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

---------------------------------------------------------------- vypečená mřížka
local STEP = Data.Step
local heights = {} -- výšky všech krajů za sebou, kraj začíná na region.First
do
	local digit = {}
	for index = 1, #Data.Alphabet do
		digit[Data.Alphabet:byte(index)] = index - 1
	end
	local base = #Data.Alphabet
	for _, text in ipairs(Heights) do
		for line in text:gmatch("[^\n]+") do
			for column = 1, #line, 2 do
				local high, low = line:byte(column, column + 1)
				table.insert(heights, Data.Low + (digit[high] * base + digit[low]) * Data.Scale)
			end
		end
	end
end

-- Kraj je čtverec se středem CX, CZ a polovinou strany Half. X, Z = nejprostornější místo, PlaceX a PlaceZ = kam vede cesta.
local SPACING = 3200
local zoneById, cellOwner = {}, {}
for _, zone in ipairs(WorldMap.Zones) do
	zoneById[zone.Id] = zone
end
do
	local first = 0
	for _, region in ipairs(Data.Regions) do
		local zone = zoneById[region.Id]
		zone.CX, zone.CZ, zone.Half, zone.Area = region.X, region.Z, region.Half, region.Area
		zone.X, zone.Z = region.Center[1], region.Center[2]
		zone.PlaceX, zone.PlaceZ = region.Place[1], region.Place[2]
		zone.First, zone.Count = first, region.Half * 2 / STEP + 1
		first += zone.Count * zone.Count
		cellOwner[region.X / SPACING * 100 + region.Z / SPACING] = zone
	end
end
WorldMap.Spacing = SPACING

function WorldMap.Zone(id)
	return zoneById[id]
end

-- Kraj, ve kterém místo leží. Mimo všechny kraje (nikdo se tam nedostane) vrací ten nejbližší.
function WorldMap.ZoneAt(x, z)
	local zone = cellOwner[math.floor(x / SPACING + 0.5) * 100 + math.floor(z / SPACING + 0.5)]
	if zone then
		return zone
	end
	local best, bestDistance = WorldMap.Zones[1], math.huge
	for _, other in ipairs(WorldMap.Zones) do
		local distance = (other.CX - x) ^ 2 + (other.CZ - z) ^ 2
		if distance < bestDistance then
			best, bestDistance = other, distance
		end
	end
	return best
end

-- Je místo aspoň margin studů od kraje čtverce zóny?
function WorldMap.IsInside(x, z, zone, margin)
	return math.abs(x - zone.CX) < zone.Half - margin and math.abs(z - zone.CZ) < zone.Half - margin
end

local function cubic(a, b, c, d, t)
	return b + 0.5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a)))
end

local function gridHeight(x, z)
	local zone = WorldMap.ZoneAt(x, z)
	local COUNT = zone.Count
	local gx, gz = math.clamp((x - zone.CX + zone.Half) / STEP, 1, COUNT - 3.001), math.clamp((z - zone.CZ + zone.Half) / STEP, 1, COUNT - 3.001)
	local column, row = math.floor(gx), math.floor(gz)
	local fx, fz = gx - column, gz - row
	local at = zone.First + (row - 1) * COUNT + column -- sloupec vlevo od místa, první řádek nad ním
	local h = heights
	local a = cubic(h[at], h[at + 1], h[at + 2], h[at + 3], fx)
	at += COUNT
	local b = cubic(h[at], h[at + 1], h[at + 2], h[at + 3], fx)
	at += COUNT
	local c = cubic(h[at], h[at + 1], h[at + 2], h[at + 3], fx)
	at += COUNT
	local d = cubic(h[at], h[at + 1], h[at + 2], h[at + 3], fx)
	return cubic(a, b, c, d, fz)
end

---------------------------------------------------------------- cesty a řeky
local REACH = 40 -- dál od čáry už na ní nezáleží
local CELL = 64

-- Rychlé hledání nejbližšího úseku: úseky jsou roztříděné do čtverců.
local function newIndex()
	local cells = {}
	local index = {}
	function index.Add(a, b)
		local x1, x2 = math.floor((math.min(a.X, b.X) - REACH) / CELL), math.floor((math.max(a.X, b.X) + REACH) / CELL)
		local z1, z2 = math.floor((math.min(a.Z, b.Z) - REACH) / CELL), math.floor((math.max(a.Z, b.Z) + REACH) / CELL)
		for cx = x1, x2 do
			for cz = z1, z2 do
				local key = cx * 4096 + cz
				cells[key] = cells[key] or {}
				table.insert(cells[key], { a, b, a.X, a.Z, b.X - a.X, b.Z - a.Z, math.max(0.001, (b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2) })
			end
		end
	end
	-- Vrací vzdálenost, úsek a kde na něm nejbližší místo leží (0 až 1).
	function index.Nearest(x, z)
		local list = cells[math.floor(x / CELL) * 4096 + math.floor(z / CELL)]
		if not list then
			return math.huge
		end
		local best, bestSegment, bestAlong = math.huge, nil, 0
		for _, s in ipairs(list) do
			local px, pz = x - s[3], z - s[4]
			local t = math.clamp((px * s[5] + pz * s[6]) / s[7], 0, 1)
			local ox, oz = px - s[5] * t, pz - s[6] * t
			local d = ox * ox + oz * oz
			if d < best then
				best, bestSegment, bestAlong = d, s, t
			end
		end
		best = math.sqrt(best)
		if best > REACH then
			return math.huge
		end
		return best, bestSegment, bestAlong
	end
	return index
end

WorldMap.Rivers = {}
local riverIndex = newIndex()
for number, line in ipairs(Data.Rivers) do
	local wide = line.Width -- od středu k břehu
	local points, along = {}, 0
	for index = 1, #line, 2 do
		local point = { line[index], line[index + 1], X = line[index], Z = line[index + 1] }
		local last = points[#points]
		along += last and length(point.X - last.X, point.Z - last.Z) or 0
		point.Width = wide * math.clamp(along / 420, 0.3, 1)
		if last then
			riverIndex.Add(last, point)
		end
		table.insert(points, point)
	end
	WorldMap.Rivers[number] = points
end

-- Vzdálenost od středu nejbližší řeky a její šířka v tom místě.
function WorldMap.RiverDistance(x, z)
	local distance, segment, along = riverIndex.Nearest(x, z)
	if not segment then
		return math.huge, 0
	end
	return distance, lerp(segment[1].Width, segment[2].Width, along), segment
end

-- Jak moc je místo součástí koryta řeky (0 až 1). Šířka se mírně mění.
function WorldMap.RiverInfluence(x, z)
	local distance, width = WorldMap.RiverDistance(x, z)
	if distance > 34 then
		return 0
	end
	width += noise(x, z, 30, 21.5) * 3
	return smooth(1 - (distance - width * 0.45) / (width * 0.55 + 9))
end

WorldMap.Roads = {}
WorldMap.Bridges = {}
WorldMap.BridgeLength = 46
do
	local half = WorldMap.BridgeLength / 2 - 1
	local shared = {} -- křižovatka je pro všechny cesty jeden a tentýž bod
	for number, line in ipairs(Data.Roads) do
		local points = {}
		for index = 1, #line, 2 do
			local x, z = line[index], line[index + 1]
			table.insert(points, { X = x, Z = z })
		end
		-- Přes řeku vede cesta kolmo po mostě.
		local index = 1
		while index < #points do
			local a, b = points[index], points[index + 1]
			local crossing = nil
			for step = 0, 15 do
				local x, z = lerp(a.X, b.X, step / 15), lerp(a.Z, b.Z, step / 15)
				local distance, _, river = WorldMap.RiverDistance(x, z)
				if distance < 1.2 and (not crossing or distance < crossing.Distance) then
					crossing = { X = x, Z = z, River = river, Distance = distance }
				end
			end
			if crossing then
				local river = crossing.River
				local nx, nz = -river[6], river[5]
				local size = length(nx, nz)
				nx, nz = nx / size, nz / size
				if nx * (b.X - a.X) + nz * (b.Z - a.Z) < 0 then
					nx, nz = -nx, -nz
				end
				local from = { X = crossing.X - nx * half, Z = crossing.Z - nz * half }
				local to = { X = crossing.X + nx * half, Z = crossing.Z + nz * half }
				local first, last = index, index + 1
				while first > 1 and length(points[first].X - crossing.X, points[first].Z - crossing.Z) < half + 12 do
					table.remove(points, first)
					first -= 1
					last -= 1
				end
				while last < #points and length(points[last].X - crossing.X, points[last].Z - crossing.Z) < half + 12 do
					table.remove(points, last)
				end
				table.insert(points, first + 1, from)
				table.insert(points, first + 2, to)
				table.insert(WorldMap.Bridges, { From = from, To = to })
				index = first + 2
			end
			index += 1
		end
		WorldMap.Roads[number] = points
	end
	-- Odbočky se napojí na nejbližší bod cesty, ze které vycházejí.
	for number, points in ipairs(WorldMap.Roads) do
		for _, at in ipairs({ 1, #points }) do
			local best, bestDistance = nil, 24
			for other = 1, number - 1 do
				for _, point in ipairs(WorldMap.Roads[other]) do
					local distance = length(point.X - points[at].X, point.Z - points[at].Z)
					if distance < bestDistance then
						best, bestDistance = point, distance
					end
				end
			end
			if best then
				points[at] = best
				shared[best] = true
			end
		end
	end

	-- Výška cesty: vyhlazená krajina, nikdy pod vodou.
	for _, points in ipairs(WorldMap.Roads) do
		for _, point in ipairs(points) do
			point.Links = point.Links or {}
			if not point.Height then
				local size = length(point.X, point.Z)
				point.Height = size < 110 and 0 or math.max(gridHeight(point.X, point.Z), WorldMap.WaterLevel + 5)
			end
		end
	end
	for _ = 1, 26 do
		for _, points in ipairs(WorldMap.Roads) do
			for index = 2, #points - 1 do
				local a, b, c = points[index - 1], points[index], points[index + 1]
				b.Height = length(b.X, b.Z) < 90 and 0 or (a.Height + b.Height * 2 + c.Height) / 4
			end
		end
	end
	for _, bridge in ipairs(WorldMap.Bridges) do
		local level = math.max((bridge.From.Height + bridge.To.Height) / 2, WorldMap.WaterLevel + 4)
		bridge.From.Height = math.max(lerp(level, bridge.From.Height, 0.6), WorldMap.WaterLevel + 4)
		bridge.To.Height = math.max(lerp(level, bridge.To.Height, 0.6), WorldMap.WaterLevel + 4)
	end
end

local roadIndex = newIndex()
local nodes = {}
for _, points in ipairs(WorldMap.Roads) do
	for index, point in ipairs(points) do
		if not point.Node then
			table.insert(nodes, point)
			point.Node = #nodes
		end
		local last = points[index - 1]
		if last and last ~= point then
			local distance = length(point.X - last.X, point.Z - last.Z)
			last.Links[point], point.Links[last] = distance, distance
			roadIndex.Add(last, point)
		end
	end
end

-- Tunely mezi kraji: From, To = kraje, Yaw = kam otvor míří, Out = kde stojí ten, kdo právě přišel, Pair = druhý konec.
-- Cesty na obou koncích na sebe navazují, takže se trasa najde i přes několik krajů.
WorldMap.Portals = {}
do
	local byKey = {}
	for _, info in ipairs(Data.Portals) do
		local node, best = nil, math.huge
		for _, other in ipairs(nodes) do
			local distance = length(other.X - info.X, other.Z - info.Z)
			if distance < best then
				node, best = other, distance
			end
		end
		local portal = {
			Id = info.From .. info.To, From = info.From, To = info.To, X = info.X, Z = info.Z, Nx = info.Nx, Nz = info.Nz,
			Yaw = math.deg(math.atan2(info.Nx, info.Nz)), Height = node.Height, Space = 15, Level = zoneById[info.To].Level, Node = node,
			Out = { X = info.X + info.Nx * 16, Z = info.Z + info.Nz * 16 },
		}
		byKey[portal.Id] = portal
		node.Portal = portal
		table.insert(WorldMap.Portals, portal)
	end
	for _, portal in ipairs(WorldMap.Portals) do
		portal.Pair = byKey[portal.To .. portal.From]
		portal.Node.Links[portal.Pair.Node] = 1
	end
end

-- Vzdálenost od nejbližší cesty a výška, kterou v tom místě cesta má. Daleko od cest je vzdálenost nekonečná.
function WorldMap.Path(x, z)
	local distance, segment, along = roadIndex.Nearest(x, z)
	if not segment then
		return math.huge, 0
	end
	return distance, lerp(segment[1].Height, segment[2].Height, along)
end

local function nearestNode(x, z)
	local best, bestDistance = nil, math.huge
	for _, node in ipairs(nodes) do
		local distance = (node.X - x) ^ 2 + (node.Z - z) ^ 2
		if distance < bestDistance then
			best, bestDistance = node, distance
		end
	end
	return best
end

-- Nejkratší trasa po cestách mezi dvěma místy, seznam bodů s X a Z.
function WorldMap.FindRoute(fromX, fromZ, toX, toZ)
	local start, goal = nearestNode(fromX, fromZ), nearestNode(toX, toZ)
	local cost, previous, done = { [goal] = 0 }, {}, {}
	local heap = { { goal, 0 } }
	local function push(node, value)
		table.insert(heap, { node, value })
		local at = #heap
		while at > 1 do
			local up = math.floor(at / 2)
			if heap[up][2] <= heap[at][2] then
				break
			end
			heap[up], heap[at] = heap[at], heap[up]
			at = up
		end
	end
	local function pop()
		local top = heap[1]
		local last = table.remove(heap)
		if #heap > 0 then
			heap[1] = last
			local at = 1
			while true do
				local small, left = at, at * 2
				if heap[left] and heap[left][2] < heap[small][2] then
					small = left
				end
				if heap[left + 1] and heap[left + 1][2] < heap[small][2] then
					small = left + 1
				end
				if small == at then
					break
				end
				heap[small], heap[at] = heap[at], heap[small]
				at = small
			end
		end
		return top[1]
	end
	-- Hledá se od cíle, takže předchůdce je rovnou další krok ze startu.
	while #heap > 0 do
		local node = pop()
		if node == start then
			break
		end
		if not done[node] then
			done[node] = true
			for other, distance in pairs(node.Links) do
				local value = cost[node] + distance
				if value < (cost[other] or math.huge) then
					cost[other], previous[other] = value, node
					push(other, value)
				end
			end
		end
	end
	local points, node = {}, start
	while node do
		table.insert(points, node)
		node = previous[node]
	end
	return points[#points] == goal and points or nil
end

WorldMap.Jump = 400 -- dva body trasy dál od sebe znamenají, že mezi nimi je tunel

-- Trasy z vesnice do zón a k Barkleymu. Along = kolik studů po cestě od středu vesnice.
local TRACE = 4
local function newPath(name, toX, toZ)
	local points = WorldMap.FindRoute(0, 0, toX, toZ)
	local path = { Name = name, Trace = {} }
	local rest = 0
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local size = length(b.X - a.X, b.Z - a.Z)
		if size > WorldMap.Jump then
			continue -- tunel do dalšího kraje
		end
		while rest < size do
			table.insert(path.Trace, { a.X + (b.X - a.X) * rest / size, a.Z + (b.Z - a.Z) * rest / size })
			rest += TRACE
		end
		rest -= size
	end
	path.Length = (#path.Trace - 1) * TRACE
	path.Stop = path.Length
	return path
end

function WorldMap.PathPoint(path, along)
	local at = math.clamp(along / TRACE, 0, #path.Trace - 1.001)
	local index = math.floor(at)
	local a, b = path.Trace[index + 1], path.Trace[index + 2]
	if math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) > WorldMap.Jump then
		a, b = at - index < 0.5 and a or b, at - index < 0.5 and a or b
	end
	return lerp(a[1], b[1], at - index), lerp(a[2], b[2], at - index)
end

local function direction(path, along)
	local x, z = WorldMap.PathPoint(path, along)
	local ax, az = WorldMap.PathPoint(path, along - 8)
	local bx, bz = WorldMap.PathPoint(path, along + 8)
	if math.abs(ax - x) + math.abs(az - z) > WorldMap.Jump then
		ax, az = x, z
	elseif math.abs(bx - x) + math.abs(bz - z) > WorldMap.Jump then
		bx, bz = x, z
	end
	local size = math.max(0.001, length(bx - ax, bz - az))
	return (bx - ax) / size, (bz - az) / size
end

WorldMap.Paths = {}
for _, zone in ipairs(WorldMap.Zones) do
	zone.Distance = 0
	zone.DirX, zone.DirZ = 0, -1
	if zone.Level > 1 then
		local path = newPath(zone.Name, zone.PlaceX, zone.PlaceZ)
		-- Hranice zóny: poslední místo, kde do ní cesta vstupuje.
		for along = path.Length, 0, -2 do
			local x, z = WorldMap.PathPoint(path, along)
			if WorldMap.ZoneAt(x, z) ~= zone then
				path.Stop = along + 4
				break
			end
		end
		zone.Path, zone.Distance = path, path.Stop
		zone.DirX, zone.DirZ = direction(path, path.Stop)
		table.insert(WorldMap.Paths, path)
	end
end
do
	local path = newPath("Barkley", WorldMap.QuestCamp.X, WorldMap.QuestCamp.Z)
	path.Stop = path.Length - 26
	table.insert(WorldMap.Paths, path)
end
for _, path in ipairs(WorldMap.Paths) do
	-- Směr, kterým cesta vychází z vesnice, a kde opouští první les.
	local x, z = WorldMap.PathPoint(path, WorldMap.HubRadius)
	path.DirX, path.DirZ = x / length(x, z), z / length(x, z)
	path.Leaves = path.Stop
	for along = 0, path.Stop, 4 do
		local px, pz = WorldMap.PathPoint(path, along)
		if WorldMap.ZoneAt(px, pz).Level > 1 then
			path.Leaves = along
			break
		end
	end
end

-- Místo na cestě kousek od vstupu do zóny (offset ve studech, záporný = před zónou).
function WorldMap.Entrance(zone, offset)
	return WorldMap.PathPoint(zone.Path, zone.Distance + offset)
end

-- Voda v zimním kraji je zamrzlá.
function WorldMap.IsFrozen(x, z)
	return WorldMap.ZoneAt(x, z).Id == "Frost"
end

---------------------------------------------------------------- výšky
-- Kde stojí zadavatelé úkolů: Barkley v prvním lese a po jednom v každém biomu. Space = srovnaný plácek kolem.
local camp = WorldMap.QuestCamp
WorldMap.Givers = { Forest = { Id = "Forest", X = camp.X, Z = camp.Z, Height = camp.Height, Space = 20, Yaw = math.deg(math.atan2(-camp.X, -camp.Z)) } }
-- Domy ve městě, na jejichž místě nic neroste. Uprostřed náměstí stojí přesně kašna, kolem ní mají domy mezi sebou ulice.
WorldMap.Buildings = {
	{ Model = "Tannery", X = -66, Z = 16, Yaw = 90, Radius = 20 },
	{ Model = "Smithy", X = 68, Z = 40, Yaw = -106, Radius = 22 },
	{ Model = "Store", X = 58, Z = -64, Yaw = -24, Radius = 17 },
	{ Model = "PorciniHouse", X = 60, Z = -12, Yaw = -90, Radius = 16 },
	{ Model = "EnchanterHouse", X = -71, Z = -60, Yaw = 50, Radius = 17 },
	{ Model = "Fishery", X = 14, Z = -84, Yaw = 180, Radius = 17 },
	{ Model = "Shrine", X = -54, Z = -28, Yaw = 62, Radius = 11 },
	{ Model = "Kitchen", X = 19, Z = -47, Yaw = -22, Radius = 9 },
	{ Model = "Market", X = 11, Z = 90, Yaw = 187, Radius = 17 },
	{ Model = "Fountain", X = 0, Z = 0, Yaw = 0, Radius = 10 },
}
local function spotOf(model)
	for _, building in ipairs(WorldMap.Buildings) do
		if building.Model == model then
			return { X = building.X, Z = building.Z, Yaw = building.Yaw }
		end
	end
end
-- Kotlík na vaření pod přístřeškem.
WorldMap.Kitchen = spotOf("Kitchen")
-- Velvet vylepšuje výbavu v kruhu z kamenů.
WorldMap.Velvet = spotOf("Shrine")
-- Kde hráči začínají a kam se vracejí: na náměstí, čelem ke kašně.
WorldMap.Spawn = { X = 6, Z = 27 }
-- Kdo kde stojí u svého domu. Dovnitř se k nim nechodí, domy jsou zamčené.
local function beside(model, x, z, turn)
	for _, building in ipairs(WorldMap.Buildings) do
		if building.Model == model then
			local yaw = math.rad(building.Yaw)
			return { X = building.X + math.cos(yaw) * x + math.sin(yaw) * z, Z = building.Z - math.sin(yaw) * x + math.cos(yaw) * z, Yaw = building.Yaw + (turn or 0) }
		end
	end
end
WorldMap.Nettie = beside("Tannery", -7, 15)
WorldMap.Keepers = { Bram = beside("Smithy", 17.6, 1.4), Mabel = beside("Store", -1, 15.4) }
-- Domy vesničanů. Radius = kolik místa dům zabere. Poslední dva stojí na farmě za městem.
WorldMap.Farm = { X = 86, Z = 222, Radius = 54 }
WorldMap.Houses = {
	{ Model = "Tavern", X = 106, Z = -14, Yaw = 180, Radius = 18 },
	{ Model = "Bakery", X = 106, Z = -64, Yaw = 0, Radius = 13 },
	{ Model = "Townhouse", X = 148, Z = -56, Yaw = 0, Radius = 12 },
	{ Model = "HomeCottage", X = 142, Z = -94, Yaw = -70, Radius = 14 },
	{ Model = "Manor", X = 152, Z = 34, Yaw = -90, Radius = 20 },
	{ Model = "Herbalist", X = -58, Z = 72, Yaw = 110, Radius = 15 },
	{ Model = "Watchtower", X = -60, Z = 114, Yaw = 120, Radius = 11 },
	{ Model = "Chapel", X = 50, Z = 128, Yaw = 176, Radius = 24 },
	{ Model = "Farmhouse", X = 118, Z = 204, Yaw = -90, Radius = 22 },
	{ Model = "Stable", X = 56, Z = 200, Yaw = 90, Radius = 17 },
	{ Model = "Stonehouse", X = 110, Z = 70, Yaw = -140, Radius = 14 },
	{ Model = "Townhouse", X = 84, Z = -98, Yaw = 0, Radius = 12 },
}
-- Uličky od náměstí a od cest k domům. Nic v nich neroste a jsou ušlapané.
WorldMap.Streets = {
	{ { 14, -6 }, { 34, -28 }, { 62, -38 }, { 106, -39 }, { 156, -34 } }, -- hlavní ulice kolem hospody
	{ { 82, -38 }, { 84, -82 } },
	{ { 125, -38 }, { 124, -74 }, { 130, -90 } },
	{ { 4, -8 }, { -1, -46 }, { -2, -72 }, { 6, -98 } }, -- k rybárně
	{ { -8, 2 }, { -42, 16 } },
	{ { -8, -6 }, { -40, -22 } },
	{ { -12, 52 }, { -42, 68 } },
	{ { -26, 92 }, { -48, 108 } },
	{ { 20, 8 }, { 46, 32 } }, -- ke kovárně
	{ { 110, 28 }, { 134, 34 } },
	{ { 50, 77 }, { 52, 100 }, { 68, 112 } },
	{ { 103, 95 }, { 98, 130 }, { 90, 168 }, { 87, 204 } }, -- na farmu
}
-- Vzdálenost k nejbližší uličce.
function WorldMap.Street(x, z)
	local best = math.huge
	for _, line in ipairs(WorldMap.Streets) do
		for index = 1, #line - 1 do
			local a, b = line[index], line[index + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
			best = math.min(best, length(x - a[1] - dx * t, z - a[2] - dz * t))
		end
	end
	return best
end
-- Je místo ve městě nebo na farmě? margin = o kolik studů dál se ještě počítá. Nerostou tu houby, keře ani ovocné stromy.
WorldMap.Town = { X = 40, Z = 20, Radius = 110 }
function WorldMap.InTown(x, z, margin)
	margin = margin or 0
	local town, farm = WorldMap.Town, WorldMap.Farm
	if length(x - town.X, z - town.Z) < town.Radius + margin or length(x, z) < WorldMap.HubRadius + margin or length(x - farm.X, z - farm.Z) < farm.Radius + margin then
		return true
	end
	for _, list in ipairs({ WorldMap.Houses, WorldMap.Buildings }) do
		for _, house in ipairs(list) do
			if length(x - house.X, z - house.Z) < house.Radius + 14 + margin then
				return true
			end
		end
	end
	return false
end

-- Kde houby rostou: všude kromě města, farmy a vody (vodu pozná spawner podle povrchu).
function WorldMap.GrowingAreaAt(x, z)
	if WorldMap.InTown(x, z, 8) then
		return nil
	end
	return WorldMap.ZoneAt(x, z)
end

-- Rybář Finn stojí na konci mola. Local = kde přesně vzhledem k rybárně.
WorldMap.Finn = { X = 17.8, Z = -110, Local = Vector3.new(-3.8, 1.18, 26) }
WorldMap.Stands = { { Zone = "Forest", X = 48.4, Z = -7.4, Height = 0, Yaw = 90 } }

-- Shelbyho domeček schovaný v lese. Yaw = dveřmi k nejbližší cestě, dopočítá se níž.
WorldMap.Cottage = { X = -284, Z = 308, Height = 10.5, Space = 21, Yaw = 0 }

-- Vchody do jeskyní (vnitřek popisuje Caves). Yaw = kam otvor míří, tedy k cestě. Space = srovnaný plácek.
WorldMap.Caves = {
	WebCave = { X = 216, Z = 24, Height = 12, Space = 17, Yaw = 195 },
	FrostCave = { X = -540, Z = -3340, Height = 55, Space = 15, Yaw = 240 },
}

-- Srovnané plácky podle krajů: { X, Z, Height, Inner, Outer }. Uvnitř Inner je rovina, do Outer přechází do krajiny.
local flats = {}
local function flatten(spot, inner, outer)
	local id = WorldMap.ZoneAt(spot.X, spot.Z).Id
	flats[id] = flats[id] or {}
	table.insert(flats[id], { spot.X, spot.Z, spot.Height, inner, outer })
end
flatten(WorldMap.Stands[1], 17, 31)
flatten(WorldMap.Givers.Forest, 20, 38)
flatten({ X = WorldMap.Farm.X, Z = WorldMap.Farm.Z, Height = 7 }, 52, 80)
flatten(WorldMap.Cottage, WorldMap.Cottage.Space, WorldMap.Cottage.Space + 20)
for _, cave in pairs(WorldMap.Caves) do
	flatten(cave, cave.Space, cave.Space + 16)
end
for _, spot in ipairs(Wonders.List) do
	if spot.Kind ~= "Castle" then -- hradní kopec je srovnaný už v mapě
		flatten(spot, spot.Radius, spot.Radius + 22)
	end
end
for _, portal in ipairs(WorldMap.Portals) do
	flatten(portal, portal.Space, portal.Space + 16)
end

function WorldMap.Height(x, z)
	local height = gridHeight(x, z)
	local radius = length(x, z)
	if height > WorldMap.WaterLevel + 2 then
		height += (noise(x, z, 24) * 2.4 + noise(x, z, 60, 3.5) * 3) * smooth((radius - 100) / 60)
	end
	local pathDistance, pathHeight = WorldMap.Path(x, z)
	if pathDistance < 32 then
		height = lerp(height, pathHeight, smooth(1 - (pathDistance - 7) / 22))
	end
	for _, flat in ipairs(flats[WorldMap.ZoneAt(x, z).Id] or {}) do
		local dx, dz = x - flat[1], z - flat[2]
		local far = dx * dx + dz * dz
		if far < flat[5] * flat[5] then
			height = lerp(height, flat[3], smooth(1 - (math.sqrt(far) - flat[4]) / (flat[5] - flat[4])))
		end
	end
	-- Město stojí na rovině, kolem dokola přechází do krajiny.
	height = lerp(height, 0, smooth(1 - (length(x - WorldMap.Town.X, z - WorldMap.Town.Z) - WorldMap.Town.Radius) / 40))
	return lerp(height, WorldMap.WaterLevel - 8, WorldMap.RiverInfluence(x, z))
end

-- Nejrovnější suché místo u cesty za vstupem do zóny, čelem k cestě. avoid = místa, od kterých se drží dál.
local function besideRoad(zone, from, to, side, space, avoid)
	local best, bestScore = nil, math.huge
	for along = from, to, 12 do
		local x, z = WorldMap.Entrance(zone, along)
		local dx, dz = direction(zone.Path, zone.Distance + along)
		local _, level = WorldMap.Path(x, z)
		for _, away in ipairs({ side, -side }) do
			local sx, sz = x - dz * away, z + dx * away
			local score = along * 0.03
			for _, offset in ipairs({ { 0, 0 }, { 14, 0 }, { -14, 0 }, { 0, 14 }, { 0, -14 } }) do
				local px, pz = sx + offset[1], sz + offset[2]
				local height = WorldMap.Height(px, pz)
				score += math.abs(height - level) + (height < WorldMap.WaterLevel + 1.5 and 40 or 0)
				score += WorldMap.RiverDistance(px, pz) < 30 and 60 or 0
			end
			if WorldMap.Path(sx, sz) < side - 5 or not WorldMap.IsInside(sx, sz, zone, 20) then
				score += 200
			end
			for _, other in ipairs(avoid) do
				score += length(sx - other.X, sz - other.Z) < 50 and 400 or 0
			end
			if score < bestScore then
				bestScore = score
				best = { X = sx, Z = sz, Height = level, Space = space, Yaw = math.deg(math.atan2(x - sx, z - sz)) }
			end
		end
	end
	return best
end

-- Obchodník stojí kousek za vstupem, zadavatel úkolů o kus dál.
for _, zone in ipairs(WorldMap.Zones) do
	if zone.Distance > 0 then
		local taken = {}
		for _, cave in pairs(WorldMap.Caves) do
			table.insert(taken, cave)
		end
		if not zone.NoTrader then
			local stand = besideRoad(zone, 26, 170, 24, 17, taken)
			stand.Zone, stand.Yaw = zone.Id, stand.Yaw - 180
			table.insert(WorldMap.Stands, stand)
			flatten(stand, 17, 31)
			table.insert(taken, stand)
		end
		local giver = besideRoad(zone, 50, 230, 17, 9, taken)
		giver.Id = zone.Id
		WorldMap.Givers[zone.Id] = giver
		flatten(giver, giver.Space, giver.Space + 18)
	end
end

-- Je místo volné? Vynechá cesty, vesnici, stánky, tábor a mosty. Space = kolik místa věc kolem sebe potřebuje.
-- Řídí se tím kulisy i rostoucí houby.
WorldMap.PathClearance = 7
function WorldMap.IsClear(x, z, space)
	if length(x, z) < WorldMap.HubRadius + space + 2 or WorldMap.Path(x, z) < WorldMap.PathClearance + space then
		return false
	end
	local farm = WorldMap.Farm
	if length(x - farm.X, z - farm.Z) < farm.Radius + space or WorldMap.InTown(x, z) and WorldMap.Street(x, z) < 6 + space then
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
	for _, portal in ipairs(WorldMap.Portals) do
		-- Vchod do tunelu a prostor před ním.
		if length(x - portal.X, z - portal.Z) < portal.Space + space or length(x - portal.Out.X, z - portal.Out.Z) < 13 + space then
			return false
		end
	end
	for _, giver in pairs(WorldMap.Givers) do
		if length(x - giver.X, z - giver.Z) < giver.Space + space then
			return false
		end
	end
	if length(x - WorldMap.Cottage.X, z - WorldMap.Cottage.Z) < WorldMap.Cottage.Space + space then
		return false
	end
	if Wonders.At(WorldMap.ZoneAt(x, z).Id, x, z, space) then
		return false
	end
	for _, cave in pairs(WorldMap.Caves) do
		-- I prostor před otvorem zůstává volný, ať je vchod vidět od cesty.
		local yaw = math.rad(cave.Yaw)
		if length(x - cave.X, z - cave.Z) < cave.Space + space or length(x - cave.X - math.sin(yaw) * 24, z - cave.Z - math.cos(yaw) * 24) < 13 + space then
			return false
		end
	end
	for _, building in ipairs(WorldMap.Houses) do
		if length(x - building.X, z - building.Z) < building.Radius + space then
			return false
		end
	end
	for _, building in ipairs(WorldMap.Buildings) do
		if length(x - building.X, z - building.Z) < building.Radius + space then
			return false
		end
	end
	return true
end

do
	local cottage, best = WorldMap.Cottage, math.huge
	for turn = 0, 345, 15 do
		local angle = math.rad(turn)
		local distance = WorldMap.Path(cottage.X + math.sin(angle) * 24, cottage.Z + math.cos(angle) * 24)
		if distance < best then
			best, cottage.Yaw = distance, turn
		end
	end
end

return WorldMap
