-- Trasa po cestách z místa, kde hráč stojí, do vesnice nebo ke vstupu do zóny.
local Landmarks = require(script.Parent:WaitForChild("Landmarks"))
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Route = {}

local STEP = 7
local PLAZA = 24 -- jak blízko ke studni trasa do vesnice končí
local NEAR = 95 -- na tuhle vzdálenost se k postavě jde rovně
local BESIDE = 7 -- jak daleko před postavou trasa končí
local INSIDE = 16 -- jak hluboko za vstupem do zóny trasa končí
Route.Lost = 38 -- když se hráč vzdálí víc, hledá se nová trasa

local function distance(ax, az, bx, bz)
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- id = biom, "Village", nebo místo z mapy (viz Landmarks). target = kde právě je postava, která se hýbe.
-- Když cíl leží v jiném kraji, trasa končí v tunelu, který k němu vede (points.Portal). Za tunelem se hledá nová.
-- Vrací body { X, Z } po zhruba sedmi studech, nebo nil, když takové místo není.
function Route.Create(x, z, id, target)
	local goal, spot = nil, target or Landmarks.Get(id)
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Id == id and zone.Distance > 0 then
			goal = zone
		end
	end
	if not goal and not spot and id ~= "Village" then
		return nil
	end
	local goalX, goalZ = 0, 0
	if goal then
		goalX, goalZ = WorldMap.Entrance(goal, INSIDE)
	elseif spot then
		goalX, goalZ = spot.X, spot.Z
	end

	local points = { { X = x, Z = z } }
	local function add(px, pz)
		-- Dlouhé skoky se rozdělí na kousky.
		local last = points[#points]
		local pieces = math.max(1, math.ceil(distance(last.X, last.Z, px, pz) / STEP))
		for piece = 1, pieces do
			table.insert(points, { X = last.X + (px - last.X) * piece / pieces, Z = last.Z + (pz - last.Z) * piece / pieces })
		end
	end
	local direct = distance(x, z, goalX, goalZ)
	-- Postava kousek od hráče: rovně, po cestách by to byla zacházka.
	local here = WorldMap.ZoneAt(x, z)
	local other = WorldMap.ZoneAt(goalX, goalZ) ~= here
	for index, node in ipairs(spot and direct < NEAR and {} or WorldMap.FindRoute(x, z, goalX, goalZ)) do
		if other and WorldMap.ZoneAt(node.X, node.Z) ~= here then
			points.Portal = points.Last
			points.Last = nil
			return points
		end
		points.Last = node.Portal or points.Last
		if goal and distance(node.X, node.Z, goalX, goalZ) < 14 then
			break
		elseif spot and distance(node.X, node.Z, goalX, goalZ) < 20 then
			break
		elseif not goal and not spot and distance(node.X, node.Z, 0, 0) < PLAZA then
			break
		end
		add(node.X, node.Z)
	end
	points.Last = nil
	if goal then
		add(goalX, goalZ)
	elseif spot then
		-- Zbytek cesty rovně, zastaví se kousek před postavou.
		local last = points[#points]
		local away = distance(last.X, last.Z, goalX, goalZ)
		local share = math.max(0, 1 - BESIDE / math.max(away, 0.01))
		add(last.X + (goalX - last.X) * share, last.Z + (goalZ - last.Z) * share)
	else
		local last = points[#points]
		local size = math.max(1, distance(last.X, last.Z, 0, 0))
		add(last.X / size * PLAZA, last.Z / size * PLAZA)
	end
	return points
end

-- Kde na trase hráč je: číslo nejbližšího bodu, vzdálenost od něj a kolik studů zbývá do cíle.
function Route.Locate(points, x, z, from)
	local best, bestDistance = from or 1, math.huge
	for index = math.max(1, (from or 1) - 6), math.min(#points, (from or 1) + 40) do
		local away = distance(x, z, points[index].X, points[index].Z)
		if away < bestDistance then
			best, bestDistance = index, away
		end
	end
	local left = bestDistance
	for index = best, #points - 1 do
		left += distance(points[index].X, points[index].Z, points[index + 1].X, points[index + 1].Z)
	end
	return best, bestDistance, left
end

return Route
