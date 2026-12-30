-- Trasa po cestách z místa, kde hráč stojí, do vesnice nebo ke vstupu do zóny.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Route = {}

local STEP = 7
local PLAZA = 24 -- jak blízko ke studni trasa do vesnice končí
local INSIDE = 16 -- jak hluboko za vstupem do zóny trasa končí
Route.Lost = 38 -- když se hráč vzdálí víc, hledá se nová trasa

local function distance(ax, az, bx, bz)
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- id = biom, "Village" nebo "Barkley". Vrací body { X, Z } po zhruba sedmi studech, nebo nil, když takové místo není.
function Route.Create(x, z, id)
	local goal = nil
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Id == id and zone.Distance > 0 then
			goal = zone
		end
	end
	local camp = id == "Barkley" and WorldMap.QuestCamp or nil
	if not goal and not camp and id ~= "Village" then
		return nil
	end
	local goalX, goalZ = 0, 0
	if goal then
		goalX, goalZ = WorldMap.Entrance(goal, INSIDE)
	elseif camp then
		-- K Barkleymu vede vlastní cesta, poslední ve WorldMap.Paths.
		local path = WorldMap.Paths[#WorldMap.Paths]
		goalX, goalZ = WorldMap.PathPoint(path, path.Stop)
		goal = camp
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
	for _, node in ipairs(WorldMap.FindRoute(x, z, goalX, goalZ)) do
		if goal and distance(node.X, node.Z, goalX, goalZ) < 14 then
			break
		elseif not goal and distance(node.X, node.Z, 0, 0) < PLAZA then
			break
		end
		add(node.X, node.Z)
	end
	if camp then
		-- Cesta končí kousek před táborem, zbytek je rovně přes mýtinu.
		add(goalX, goalZ)
		local away = distance(goalX, goalZ, camp.X, camp.Z)
		local share = math.max(0, 1 - INSIDE / away)
		add(goalX + (camp.X - goalX) * share, goalZ + (camp.Z - goalZ) * share)
	elseif goal then
		add(goalX, goalZ)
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
