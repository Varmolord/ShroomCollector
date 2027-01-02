-- Kraje rozdělené do samostatných places jedné hry. Všude běží stejný kód a mapa má stejné souřadnice,
-- jen je postavený jediný kraj. Který to je, zapíše stavitel světa do atributu Region ve Workspace.
-- Bez atributu stojí celý svět v jednom place a tunely hráče jen přenášejí po mapě.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Places = {}

Places.Start = "Forest" -- kraj startovního place, sem se hráč připojí a sem se vrací
-- Cílový place se pozná podle jména (Places.Match). Kdyby to nestačilo, dá se sem napsat jeho PlaceId.
Places.Ids = {}

-- Kraj, který v tomhle place stojí, nebo nil, když je tu celý svět.
function Places.Here()
	local id = workspace:GetAttribute("Region")
	return id and WorldMap.Zone(id) and id or nil
end

function Places.Has(zoneId)
	local here = Places.Here()
	return here == nil or here == zoneId
end

-- Kterému kraji patří place s tímhle jménem ("Frost Ridge" i "Forest Exploration - Frost Ridge").
function Places.Match(name)
	local lower = tostring(name):lower()
	for _, zone in ipairs(WorldMap.Zones) do
		if lower:find(zone.Name:lower(), 1, true) then
			return zone.Id
		end
	end
	return nil
end

-- Z výpisu places hry { Name, PlaceId } udělá { [kraj] = PlaceId }. Startovní place se může jmenovat jakkoli:
-- když jeho jméno nic neřekne a je takový jediný, patří mu startovní kraj.
function Places.Sort(list)
	local result, rest = {}, {}
	for _, item in ipairs(list) do
		local id = Places.Match(item.Name)
		if id then
			result[id] = result[id] or item.PlaceId
		else
			table.insert(rest, item.PlaceId)
		end
	end
	if not result[Places.Start] and #rest == 1 then
		result[Places.Start] = rest[1]
	end
	for id, placeId in pairs(Places.Ids) do
		result[id] = placeId
	end
	return result
end

-- Tunel, kterým se do kraje chodí ze strany vesnice: od souseda s nejnižším levelem.
function Places.Entry(zoneId)
	local best = nil
	for _, portal in ipairs(WorldMap.Portals) do
		if portal.From == zoneId and (not best or portal.Level < best.Level) then
			best = portal
		end
	end
	return best
end

-- Kde v tomhle place hráč začíná a kam se vrací: vesnice, nebo vyústění tunelu. Vrací X, Z a směr pohledu.
function Places.Home()
	local here = Places.Here()
	if here == nil or here == Places.Start then
		return WorldMap.Spawn.X, WorldMap.Spawn.Z, 0, -1
	end
	local portal = Places.Entry(here)
	return portal.Out.X, portal.Out.Z, portal.Nx, portal.Nz
end

function Places.HomeFrame()
	local x, z, dx, dz = Places.Home()
	local at = Vector3.new(x, WorldMap.Height(x, z) + 4, z)
	return CFrame.lookAt(at, at + Vector3.new(dx, 0, dz))
end

return Places
