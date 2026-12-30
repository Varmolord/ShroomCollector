-- Trasa šneka Shelbyho: z vesnice po každé lesní cestě tam a zpátky, mezi cestami kolem návsi.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local TraderRoute = {}

local RING = 34 -- poloměr obchůzky kolem návsi, mezi stánkem a rozcestníky
local STEP = 6
local LONGEST = 330 -- dál od vesnice nechodí, ať ho hráči potkávají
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

-- Cesty, které z vesnice opravdu vycházejí. Do víc zón se začíná stejnou cestou, tu Shelby projde jen jednou.
function TraderRoute.Exits()
	local exits = {}
	for _, path in ipairs(WorldMap.Paths) do
		local x, z = WorldMap.PathPoint(path, RING + 40)
		local known = nil
		for _, exit in ipairs(exits) do
			if (exit.X - x) ^ 2 + (exit.Z - z) ^ 2 < 400 then
				known = exit
			end
		end
		if known then
			table.insert(known.Names, path.Name)
			if path.Leaves > known.Path.Leaves then
				known.Path = path
			end
		else
			table.insert(exits, { Path = path, X = x, Z = z, Names = { path.Name } })
		end
	end
	table.sort(exits, function(a, b)
		return angleOf(a.Path) < angleOf(b.Path)
	end)
	return exits
end

-- Body jedné obchůzky: { X, Z, Rest }, Rest = tady si odpočine.
function TraderRoute.Create()
	local exits = TraderRoute.Exits()
	local points = {}
	local function add(x, z, rest)
		local last = points[#points]
		if last then
			-- Tam, kde cesta navazuje na obchůzku kolem návsi, se mezera doplní.
			local gap = math.sqrt((last.X - x) ^ 2 + (last.Z - z) ^ 2)
			for piece = 1, math.ceil(gap / STEP) - 1 do
				local share = piece / math.ceil(gap / STEP)
				table.insert(points, { X = last.X + (x - last.X) * share, Z = last.Z + (z - last.Z) * share, Rest = false })
			end
		end
		table.insert(points, { X = x, Z = z, Rest = rest or false })
	end
	for index, exit in ipairs(exits) do
		local path = exit.Path
		local last = math.min(path.Leaves - BEFORE_GATE, LONGEST)
		local steps = math.max(1, math.floor((last - RING) / STEP))
		for step = 0, steps do
			add(WorldMap.PathPoint(path, RING + step * STEP))
		end
		points[#points].Rest = true
		for step = steps - 1, 0, -1 do
			add(WorldMap.PathPoint(path, RING + step * STEP))
		end
		local from = angleOf(path)
		local to = angleOf(exits[index % #exits + 1].Path)
		if to <= from then
			to += math.pi * 2
		end
		local arc = math.floor((to - from) * RING / STEP)
		for step = 1, arc - 1 do
			local angle = from + (to - from) * step / arc
			add(math.cos(angle) * RING, math.sin(angle) * RING, step == math.floor(arc / 2) and index % 2 == 0)
		end
	end
	return points
end

return TraderRoute
