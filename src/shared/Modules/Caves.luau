-- Jeskyně. Vchody stojí na mapě (WorldMap.Caves), samotné chodby jsou vytesané v terénu vysoko nad ní.
-- Souřadnice uvnitř jsou od středu vstupní síně: +Z ke vchodu, do hloubky se jde na -Z. Podlaha je v y = 0.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Caves = {}

local v = Vector3.new
local rgb = Color3.fromRGB

-- Halls = { x, z, poloměr, výška }, Tunnels = { ze síně, do síně, poloměr }. Guardian = kde stojí strážce.
-- Kinds = kdo tu žije a jak často, PerPlayer = kolik jich smí být kolem hráče.
Caves.List = {
	WebCave = {
		Name = "Webbed Hollow", Level = 4, Zone = "Forest", Icon = "CaveSpider", Set = "Green", Mouth = "CaveMouth",
		Text = "A dark hole full of webs. Something with eight legs guards a chest at the far end.",
		Origin = v(0, 2600, 0),
		Halls = { { 0, 0, 24, 22 }, { -12, -78, 38, 30 }, { 52, -70, 20, 20 }, { 6, -172, 50, 38 }, { 8, -240, 18, 18 } },
		Tunnels = { { 1, 2, 9 }, { 2, 3, 8 }, { 2, 4, 9 }, { 4, 5, 8 } },
		Kinds = { "CaveSpider", "CaveSpider", "CaveBat" }, PerPlayer = 4, Every = 7,
		Guardian = { Kind = "BroodMother", Hall = 4, Again = 480 },
		Air = rgb(58, 82, 60), Far = rgb(20, 32, 30), Shade = rgb(74, 92, 74), Density = 0.5, Haze = 2.4,
	},
	FrostCave = {
		Name = "Frozen Halls", Level = 8, Zone = "Frost", Icon = "IceTroll", Set = "Blue", Mouth = "IceMouth",
		Text = "Slippery ice, grumpy bears and a troll who sleeps next to his treasure.",
		Origin = v(0, 3100, 0),
		Halls = { { 0, 0, 24, 22 }, { 14, -84, 42, 32 }, { -52, -104, 20, 20 }, { 0, -190, 52, 44 }, { -4, -260, 18, 18 } },
		Tunnels = { { 1, 2, 9 }, { 2, 3, 8 }, { 2, 4, 10 }, { 4, 5, 8 } },
		Kinds = { "CaveBear", "CaveBear", "IceBat" }, PerPlayer = 3, Every = 9,
		Guardian = { Kind = "IceTroll", Hall = 4, Again = 480 },
		Ice = { 2, 4 }, -- síně s kluzkou podlahou
		Air = rgb(120, 176, 210), Far = rgb(28, 70, 104), Shade = rgb(104, 142, 172), Density = 0.44, Haze = 2,
	},
}
Caves.Order = { "WebCave", "FrostCave" }

-- Pavučiny na zemi zpomalují: { jeskyně = { { x, z, poloměr } } }.
Caves.Webs = { WebCave = { { -26, -66, 8 }, { 6, -98, 7 }, { 50, -72, 7 }, { -18, -160, 9 }, { 30, -186, 9 }, { 10, -146, 7 } } }
Caves.WebSlow = 0.55
-- Kokony, ve kterých je někdo nebo něco zamotané.
Caves.Cocoons = { WebCave = { { -38, -92 }, { 60, -62 }, { 44, -158 }, { -32, -192 } } }
-- Žíly s drahokamy.
Caves.Veins = { WebCave = { { -42, -62 }, { 62, -80 }, { -36, -156 } }, FrostCave = { { -64, -112 }, { 46, -100 }, { -42, -172 }, { 44, -206 } } }
Caves.HALF_WIDTH = 72

-- Střed síně ve světě.
function Caves.Hall(id, index)
	local cave = Caves.List[id]
	local hall = cave.Halls[index]
	return cave.Origin + v(hall[1], 0, hall[2])
end

function Caves.Point(id, spot)
	return Caves.List[id].Origin + v(spot[1], 0, spot[2])
end

-- Ve které jeskyni bod leží (podle výšky), nebo nil.
function Caves.At(position)
	for _, id in ipairs(Caves.Order) do
		local height = position.Y - Caves.List[id].Origin.Y
		if height > -30 and height < 90 then
			return id
		end
	end
	return nil
end

-- Vzdálenost od úsečky, kterou vede chodba.
local function fromLine(x, z, a, b)
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
	return math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2)
end

-- Kolik místa zbývá ke stěně. Záporné číslo = bod je ve skále.
function Caves.Room(id, x, z)
	local cave = Caves.List[id]
	local px, pz = x - cave.Origin.X, z - cave.Origin.Z
	local best = -math.huge
	for _, hall in ipairs(cave.Halls) do
		best = math.max(best, hall[3] - math.sqrt((px - hall[1]) ^ 2 + (pz - hall[2]) ^ 2))
	end
	for _, tunnel in ipairs(cave.Tunnels) do
		best = math.max(best, tunnel[3] - fromLine(px, pz, cave.Halls[tunnel[1]], cave.Halls[tunnel[2]]))
	end
	return best
end

-- Jak vysoko je nad podlahou strop. Nula = skála.
function Caves.Ceiling(id, x, z)
	local cave = Caves.List[id]
	local px, pz = x - cave.Origin.X, z - cave.Origin.Z
	-- Stěny jsou zvlněné, ať síně nevypadají jako kopule.
	local ripple = 1 + math.sin(px * 0.21 + pz * 0.13) * 0.05 + math.sin(pz * 0.31 - px * 0.17) * 0.05
	local best = 0
	local function dome(distance, radius, height)
		local share = distance / (radius + 2) * ripple
		if share < 1 then
			best = math.max(best, height * math.sqrt(1 - share * share))
		end
	end
	for _, hall in ipairs(cave.Halls) do
		dome(math.sqrt((px - hall[1]) ^ 2 + (pz - hall[2]) ^ 2), hall[3], hall[4])
	end
	for _, tunnel in ipairs(cave.Tunnels) do
		dome(fromLine(px, pz, cave.Halls[tunnel[1]], cave.Halls[tunnel[2]]), tunnel[3], 15)
	end
	return best
end

-- Je v bodě kluzký led?
function Caves.IsIce(id, x, z)
	local cave = Caves.List[id]
	for _, index in ipairs(cave.Ice or {}) do
		local hall = cave.Halls[index]
		if math.sqrt((x - cave.Origin.X - hall[1]) ^ 2 + (z - cave.Origin.Z - hall[2]) ^ 2) < hall[3] * 0.74 then
			return true
		end
	end
	return false
end

-- Podlaha pod bodem, nebo nil, když tam je stěna. Stejný tvar jako MushroomSpawner.GroundAt.
function Caves.Ground(id, x, z, margin)
	if Caves.Room(id, x, z) < (margin or 3) then
		return nil
	end
	return v(x, Caves.List[id].Origin.Y, z), v(0, 1, 0)
end

-- Kam se hráč postaví, když vejde: zády ke vchodu.
function Caves.Inside(id)
	local cave = Caves.List[id]
	return CFrame.new(cave.Origin + v(0, 3.4, cave.Halls[1][3] - 9))
end

-- Jak moc hráče brzdí pavučina, ve které stojí.
function Caves.Slow(position)
	local id = Caves.At(position)
	for _, web in ipairs(id and Caves.Webs[id] or {}) do
		local spot = Caves.Point(id, web)
		if (position.X - spot.X) ^ 2 + (position.Z - spot.Z) ^ 2 < web[3] ^ 2 and position.Y - spot.Y < 5 then
			return Caves.WebSlow
		end
	end
	return 0
end

-- Truhla stojí v poslední síni.
function Caves.Chest(id)
	local cave = Caves.List[id]
	return CFrame.new(Caves.Hall(id, #cave.Halls) + v(0, 0, -7))
end

function Caves.Entrance(id)
	return WorldMap.Caves[id]
end

return Caves
