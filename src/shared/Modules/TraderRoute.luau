-- Trasa šneka Shelbyho: z vesnice po každé lesní cestě tam a zpátky, mezi cestami kolem návsi.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local TraderRoute = {}

local RING = 34 -- poloměr obchůzky kolem návsi, mezi stánkem a rozcestníky
local STEP = 6
local BEFORE_GATE = 34 -- před bránou zóny se otočí, aby na něj dosáhli i hráči na levelu 1

local function angleOf(path)
	return math.atan2(path.DirZ, path.DirX)
end

-- Výška, po které se jde: terén, a přes řeku mostovka.
function TraderRoute.Height(x, z)
	for _, bridge in ipairs(WorldMap.Bridges) do
		local from, to = bridge.From, bridge.To
		local dx, dz = to.X - from.X, to.Z - from.Z
		local lengthSquared = dx * dx + dz * dz
		local along = ((x - from.X) * dx + (z - from.Z) * dz) / lengthSquared
		if along >= 0 and along <= 1 then
			local px, pz = from.X + dx * along - x, from.Z + dz * along - z
			if px * px + pz * pz < 64 then
				return math.max(WorldMap.Height(x, z), from.Height + (to.Height - from.Height) * along + 0.5)
			end
		end
	end
	return WorldMap.Height(x, z)
end

-- Body jedné obchůzky: { X, Z, Rest }, Rest = tady si odpočine.
function TraderRoute.Create()
	local paths = table.clone(WorldMap.Paths)
	table.sort(paths, function(a, b)
		return angleOf(a) < angleOf(b)
	end)
	local points = {}
	local function add(x, z, rest)
		table.insert(points, { X = x, Z = z, Rest = rest or false })
	end
	for index, path in ipairs(paths) do
		local last = path.Stop - BEFORE_GATE
		local steps = math.max(1, math.floor((last - RING) / STEP))
		for step = 0, steps do
			add(WorldMap.PathPoint(path, RING + step * STEP))
		end
		points[#points].Rest = true
		for step = steps - 1, 0, -1 do
			add(WorldMap.PathPoint(path, RING + step * STEP))
		end
		local from = angleOf(path)
		local to = angleOf(paths[index % #paths + 1])
		if to <= from then
			to += math.pi * 2
		end
		local arc = math.floor((to - from) * RING / STEP)
		for step = 1, arc - 1 do
			local angle = from + (to - from) * step / arc
			add(math.cos(angle) * RING, math.sin(angle) * RING, step == math.floor(arc / 2) and index % 3 == 0)
		end
	end
	return points
end

return TraderRoute
