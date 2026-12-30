-- Kdo v které zóně vykupuje houby a za kolik. Místní obchodník bere jen houby své zóny a platí plnou cenu,
-- Mr. Porcini ve vesnici bere všechny, za cizí ale platí méně.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Traders = {}

Traders.Village = "Forest"
Traders.AwayRate = 0.7

local v = Vector3.new

-- Height = jak vysoko visí jmenovka, Counter = kam na pult dopadají mince,
-- Solid = neviditelné kvádry { velikost, střed }, přes které se neprojde.
Traders.List = {
	Forest = { Name = "Mr. Porcini", Set = "Gold", Icon = "Merchant", Model = "Merchant" },
	Frost = { Name = "Brumbold", Set = "Blue", Height = 14.2, Counter = v(0, 2.95, 3.5), Solid = { { v(12.6, 2.9, 7), v(-0.2, 1.45, 0.9) } } },
	Canyon = { Name = "Sahra", Set = "Gold", Height = 19.4, Counter = v(0, 2.85, 3.5), Solid = { { v(12, 2.8, 2.6), v(0, 1.4, 3.2) } } },
	Beach = { Name = "Inka", Set = "Teal", Height = 14.6, Counter = v(0, 2.85, 3.5), Solid = { { v(12, 2.8, 3), v(0, 1.4, 3.2) } } },
	Kingdom = { Name = "Baron Plume", Set = "Purple", Height = 19.4, Counter = v(0, 2.9, 3.7), Solid = { { v(11.6, 2.8, 3), v(0, 1.4, 3.4) }, { v(11.4, 8, 0.5), v(0, 4.6, -3.6) }, { v(16, 0.5, 16), v(0, 0.2, 0) } } },
	Grove = { Name = "Prisma", Set = "Purple", Height = 17.6, Counter = v(0, 2.9, 4), Solid = { { v(10.4, 2.9, 5.4), v(0, 1.45, 2.2) }, { v(10.6, 0.5, 14.6), v(0, 0.2, 0) }, { v(14.6, 0.5, 10.6), v(0, 0.2, 0) } } },
	Swamp = { Name = "Old Croak", Set = "Green", Height = 15.6, Counter = v(0, 2.8, 3.5), Solid = { { v(12.8, 2.8, 2.6), v(0, 1.4, 3.35) }, { v(15, 1.1, 10.6), v(0, 0.55, 1.3) } } },
	Blossom = { Name = "Clover", Set = "Red", Height = 15.4, Counter = v(0, 2.85, 3.6), Solid = { { v(12.2, 2.8, 3), v(0, 1.4, 3.2) } } },
	Volcano = { Name = "Magnus", Set = "Crimson", Height = 14.8, Counter = v(0, 2.9, 3.6), Solid = { { v(12, 2.8, 2.8), v(0, 1.4, 3.2) }, { v(3.4, 9, 6.5), v(7.4, 4.5, 1) }, { v(3.4, 9, 6.5), v(-7.4, 4.5, 1) } } },
	Starfall = { Name = "Professor Nox", Set = "Purple", Height = 16.2, Counter = v(0, 2.85, 4.1), Solid = { { v(12, 2.8, 5.4), v(0, 1.4, 2.2) }, { v(10.8, 0.5, 15), v(0, 0.2, 0) }, { v(15, 0.5, 10.8), v(0, 0.2, 0) } } },
}

local home = {} -- [zóna][houba] = true
for _, zone in ipairs(WorldMap.Zones) do
	home[zone.Id] = {}
	if not zone.NoTrader then
		for _, entry in ipairs(zone.Mushrooms) do
			home[zone.Id][entry.id] = true
		end
	end
end
-- Co roste jen v zónách, které ještě nemají svůj trh, vykoupí za plnou cenu Porcini.
for _, zone in ipairs(WorldMap.Zones) do
	for _, entry in ipairs(zone.Mushrooms) do
		local sold = false
		for _, list in pairs(home) do
			sold = sold or list[entry.id]
		end
		if not sold then
			home[Traders.Village][entry.id] = true
		end
	end
end

function Traders.ZoneName(zoneId)
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Id == zoneId then
			return zone.Name
		end
	end
	return nil
end

-- Jaký podíl ceny obchodník za houbu dá. nil = nechce ji.
function Traders.Rate(zoneId, mushroomId)
	if home[zoneId] and home[zoneId][mushroomId] then
		return 1
	end
	return zoneId == Traders.Village and Traders.AwayRate or nil
end

-- Obchodníci, kteří za houbu dají plnou cenu, v pořadí zón. Kde je víc možností, bere se nejbližší k začátku hry.
function Traders.Best(mushroomId)
	local result = {}
	for _, zone in ipairs(WorldMap.Zones) do
		if home[zone.Id][mushroomId] then
			table.insert(result, zone.Id)
		end
	end
	return result
end

-- Drobnosti, které animace teprve rozmisťuje. Bez ní leží všechny v počátku modelu, proto začínají neviditelné.
local LOOSE = {}
for name in ("Coin Puff Conf Tongue Tip Fly Snack Drop Petal Bouquet Spark Hammer FistR FistL Book Page Planet Star Cane Fresh Piece Ladle Bowl Cloth Steam Shine Shell Plume Scroll Nut"):gmatch("%S+") do
	LOOSE[name] = true
end
function Traders.IsLoose(joint)
	if joint == "Shell" then
		return false -- Shelbyho ulita. Inčiny mušle mají číslo.
	end
	return joint ~= nil and LOOSE[(joint:gsub("%d+$", ""))] == true
end

return Traders
