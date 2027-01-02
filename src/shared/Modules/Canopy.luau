-- Vesnička v korunách: plošiny kolem kmenů, lanové mosty mezi nimi, liány, po kterých se leze nahoru, a osamělé vyhlídky v lese.
-- Souřadnice sdílí stavitel světa, mapa i odměny.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Canopy = {}

Canopy.Village = { X = -232, Z = 68, Space = 76 }
Canopy.Ring = 52 -- jak daleko od středu stojí ostatní stromy
Canopy.Deck, Canopy.MiddleDeck = 12.5, 16 -- poloměr plošiny
Canopy.TreeScale = 1.05

-- Stromy vesničky. Height = výška plošiny ve světě, Yaw = směr od středu, Vine = vede k ní liána, Hut = barva střechy.
local ground = -math.huge
for step = 0, 11 do
	local angle = step / 12 * math.pi * 2
	ground = math.max(ground, WorldMap.Height(Canopy.Village.X + math.cos(angle) * Canopy.Ring, Canopy.Village.Z + math.sin(angle) * Canopy.Ring))
end
Canopy.Trees = { { X = Canopy.Village.X, Z = Canopy.Village.Z, Height = ground + 36, Deck = Canopy.MiddleDeck } }
for index, info in ipairs({ { 0, true }, { 4.5 }, { -3, true }, { 3 }, { 6, true }, { -1.5 } }) do
	local yaw = (index - 1) / 6 * math.pi * 2 + 0.35
	table.insert(Canopy.Trees, { X = Canopy.Village.X + math.cos(yaw) * Canopy.Ring, Z = Canopy.Village.Z + math.sin(yaw) * Canopy.Ring, Height = ground + 36 + info[1], Deck = Canopy.Deck, Yaw = yaw, Vine = info[2], Hut = index })
end
-- Mosty: od středu ke všem a mezi některými sousedy.
Canopy.Bridges = { { 1, 2 }, { 1, 3 }, { 1, 4 }, { 1, 5 }, { 1, 6 }, { 1, 7 }, { 2, 3 }, { 4, 5 }, { 6, 7 } }

-- Vyhlídky: jeden strom s domkem a hnízdem, ve kterém občas leží vejce.
Canopy.Lookouts = {}
for index, spot in ipairs({ { 196, 250 }, { -120, -480 }, { -470, 310 }, { 370, -140 }, { 140, 460 }, { -30, -190 } }) do
	table.insert(Canopy.Lookouts, { Id = "Nest" .. index, X = spot[1], Z = spot[2], Height = WorldMap.Height(spot[1], spot[2]) + 34, Deck = Canopy.Deck, Yaw = index * 1.3, Vine = true, Hut = index })
end
Canopy.NestSeconds = 20 * 60 * 60 -- jak často v hnízdě přibude vejce

-- Kde visí liána: kousek za okrajem plošiny, mimo domek i mosty.
function Canopy.VineSpot(tree)
	local angle = tree.Yaw + 1.25
	local reach = tree.Deck + 1.3
	return tree.X + math.cos(angle) * reach, tree.Z + math.sin(angle) * reach, angle
end

-- Kolik místa si kolem sebe stavby berou, aby jim tam nerostly obří stromy.
function Canopy.IsFree(x, z, space)
	local village = Canopy.Village
	if (x - village.X) ^ 2 + (z - village.Z) ^ 2 < (village.Space + space) ^ 2 then
		return false
	end
	for _, spot in ipairs(Canopy.Lookouts) do
		if (x - spot.X) ^ 2 + (z - spot.Z) ^ 2 < (26 + space) ^ 2 then
			return false
		end
	end
	return true
end

return Canopy
