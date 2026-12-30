-- Trasa po cestách z místa, kde hráč stojí, do vesnice nebo ke vstupu do zóny.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Route = {}

local STEP = 5
local PLAZA = 24 -- na kterém kruhu kolem studny se přechází z jedné cesty na druhou
local INSIDE = 16 -- jak hluboko za vstupem do zóny trasa končí
Route.Lost = 38 -- když se hráč vzdálí víc, hledá se nová trasa

local function distance(ax, az, bx, bz)
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

local function pathTo(id)
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Id == id and zone.Distance > 0 then
			for _, path in ipairs(WorldMap.Paths) do
				if path.Name == zone.Name then
					return path, zone
				end
			end
		end
	end
	return nil
end

-- Nejbližší místo na síti cest.
local function nearest(x, z)
	local best, bestAlong, bestDistance = nil, 0, math.huge
	for _, path in ipairs(WorldMap.Paths) do
		for along = PLAZA, path.Stop + INSIDE, STEP do
			local px, pz = WorldMap.PathPoint(path, along)
			local away = distance(x, z, px, pz)
			if away < bestDistance then
				best, bestAlong, bestDistance = path, along, away
			end
		end
	end
	return best, bestAlong
end

-- Vrací body { X, Z } po zhruba pěti studech, nebo nil, když takové místo není.
function Route.Create(x, z, id)
	local goal = pathTo(id)
	if not goal and id ~= "Village" then
		return nil
	end
	local points = {}
	local function add(px, pz)
		local last = points[#points]
		if last then
			-- Dlouhé skoky se rozdělí na kousky.
			local pieces = math.max(1, math.ceil(distance(last.X, last.Z, px, pz) / (STEP * 1.5)))
			for piece = 1, pieces do
				table.insert(points, { X = last.X + (px - last.X) * piece / pieces, Z = last.Z + (pz - last.Z) * piece / pieces })
			end
		else
			table.insert(points, { X = px, Z = pz })
		end
	end
	local function walk(path, from, to)
		for along = from, to, from < to and STEP or -STEP do
			add(WorldMap.PathPoint(path, along))
		end
		add(WorldMap.PathPoint(path, to))
	end

	add(x, z)
	local path, along = nearest(x, z)
	local angle = math.atan2(z, x)
	if distance(x, z, 0, 0) > PLAZA + 4 then
		if path == goal then
			walk(path, along, goal.Stop + INSIDE)
			return points
		end
		walk(path, along, PLAZA)
		local px, pz = WorldMap.PathPoint(path, PLAZA)
		angle = math.atan2(pz, px)
	end
	if not goal then
		return points
	end
	-- Kolem studny kratší stranou.
	local gx, gz = WorldMap.PathPoint(goal, PLAZA)
	local turn = (math.atan2(gz, gx) - angle + math.pi) % (math.pi * 2) - math.pi
	local steps = math.max(1, math.ceil(math.abs(turn) * PLAZA / STEP))
	for step = 0, steps do
		local a = angle + turn * step / steps
		add(math.cos(a) * PLAZA, math.sin(a) * PLAZA)
	end
	walk(goal, PLAZA, goal.Stop + INSIDE)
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
