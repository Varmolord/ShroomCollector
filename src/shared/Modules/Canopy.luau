-- Vesnička v korunách: plošiny kolem kmenů, lanové mosty mezi nimi, liány, po kterých se leze nahoru, a osamělé vyhlídky v lese.
-- Souřadnice sdílí stavitel světa, mapa i odměny.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Canopy = {}

Canopy.Village = { X = -440, Z = -340, Space = 78 }
Canopy.Deck = 15 -- poloměr plošiny v měřítku 1, kmen má 5,5
Canopy.Trunk = 5.5

-- Stromy vesničky: { posun X, posun Z, plošina, výška plošiny nad průměrnou zemí }. První je prostřední a vede k němu schodiště.
-- Huts = domky na plošině: { úhel, model }, dveřmi ven. Úhel se měří od osy X k ose Z.
Canopy.Trees = {}
local base = 0
local plan = {
	{ 0, -6, 17, 30, { { 1.35, "TreeHutA" }, { -1.9, "TreeHutB" } } },
	{ -53, -31, 15.2, 34, { { 0.95 - math.pi, "TreeHutB" } } },
	{ 48, -36, 15.2, 26, { { -0.9, "TreeHutA" } } },
	{ -36, 32, 13.4, 24, { { 2.2, "TreeHutA" } } },
	{ 43, 22, 13.4, 32, { { 0.9, "TreeHutB" } } },
}
for _, info in ipairs(plan) do
	base += WorldMap.Height(Canopy.Village.X + info[1], Canopy.Village.Z + info[2]) / #plan
end
for _, info in ipairs(plan) do
	local x, z = Canopy.Village.X + info[1], Canopy.Village.Z + info[2]
	table.insert(Canopy.Trees, { X = x, Z = z, Deck = info[3], Scale = info[3] / Canopy.Deck, Height = base + info[4], Yaw = info[5][1][1], Huts = info[5] })
end
Canopy.Bridges = { { 1, 2 }, { 1, 3 }, { 1, 4 }, { 1, 5 }, { 3, 5 }, { 2, 4 } }
-- Schodiště obtáčí prostřední plošinu zvenku. From = úhel nahoře, Reach = jak daleko od kmene vede.
Canopy.Stairs = { Tree = 1, From = 3.1, Reach = 19.6, Wide = 4.4, Rise = 0.62, Run = 0.95 }
function Canopy.Step(index)
	local stairs = Canopy.Stairs
	local tree = Canopy.Trees[stairs.Tree]
	local angle = stairs.From + index * stairs.Run / stairs.Reach
	return Vector3.new(tree.X + math.cos(angle) * stairs.Reach, tree.Height - index * stairs.Rise, tree.Z + math.sin(angle) * stairs.Reach), angle
end
-- Kladkový výtah u třetího stromu: úhel, na kterém visí.
Canopy.Lift = { Tree = 3, Angle = 2.3 }

-- Vyhlídky: jeden strom s domkem a hnízdem, ve kterém občas leží vejce.
Canopy.Lookouts = {}
for index, spot in ipairs({ { 196, 250 }, { -120, -480 }, { -470, 310 }, { 370, -140 }, { 140, 460 }, { -30, -190 } }) do
	table.insert(Canopy.Lookouts, { Id = "Nest" .. index, X = spot[1], Z = spot[2], Height = WorldMap.Height(spot[1], spot[2]) + 34, Deck = 13.4, Scale = 13.4 / Canopy.Deck, Yaw = index * 1.3, Vine = true, Hut = index, Huts = { { index * 1.3, index % 2 == 0 and "TreeHutA" or "TreeHutB" } } })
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
