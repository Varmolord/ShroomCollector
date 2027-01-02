-- Co prodává šnek Shelby. Nabídka se každých pár minut vymění a jinde se tyhle věci koupit nedají.
local Equipment = require(script.Parent:WaitForChild("Equipment"))
local Supplies = require(script.Parent:WaitForChild("Supplies"))

local TraderGoods = {}

TraderGoods.MaxSlime = 99
TraderGoods.Restock = 600 -- po kolika sekundách má Shelby nové zboží
TraderGoods.Offers = 8

function TraderGoods.Window(now)
	return math.floor(now / TraderGoods.Restock)
end

-- Kolik sekund zbývá do nového zboží.
function TraderGoods.Left(now)
	return TraderGoods.Restock - now % TraderGoods.Restock
end

-- Zbývající čas jako 7:05.
function TraderGoods.Clock(now)
	local left = TraderGoods.Left(now)
	return string.format("%d:%02d", left // 60, left % 60)
end

-- Vylosuje nabídku pro hráče daného levelu: { Kind = "Supply", Id, Cost, Left } nebo { Kind = "Gear", Item, Cost, Left }.
-- Sliz a základní prut jsou v ní vždycky, ať má každý s čím začít.
function TraderGoods.Roll(level, random)
	random = random or math.random
	local offers = {
		{ Kind = "Supply", Id = "Slime", Cost = Supplies.List.Slime.Cost, Left = 8 },
		{ Kind = "Gear", Item = Equipment.Roll({ Base = "WillowRod", Rarity = 1, Level = 1 }, random), Cost = 300, Left = 1 },
		{ Kind = "Supply", Id = random() < 0.5 and "Rope" or "Nails", Cost = 0, Left = 6 },
	}
	if random() < 0.22 then
		table.insert(offers, { Kind = "Supply", Id = "Gem", Cost = 0, Left = 1 })
	end
	if random() < 0.25 then
		table.insert(offers, { Kind = "Supply", Id = "Map", Cost = 0, Left = 1 })
	end
	while #offers < TraderGoods.Offers do
		if random() < 0.22 then
			local id = ({ "Rope", "Nails", "Pot", "Mat" })[math.min(4, math.floor(random() * 4) + 1)]
			local known = false
			for _, offer in ipairs(offers) do
				known = known or offer.Id == id
			end
			if not known then
				table.insert(offers, { Kind = "Supply", Id = id, Cost = 0, Left = id == "Mat" and 1 or 6 })
			end
		else
			local item = Equipment.Roll({ Level = level, Luck = 1.5 }, random)
			-- Každý kus má trochu jinou cenu, občas je to výhodná koupě.
			local cost = Equipment.Worth(item) * (0.8 + random() * 0.6)
			table.insert(offers, { Kind = "Gear", Item = item, Cost = math.floor(cost / 10 + 0.5) * 10, Left = 1 })
		end
	end
	for _, offer in ipairs(offers) do
		if offer.Kind == "Supply" and offer.Cost == 0 then
			offer.Cost = math.floor(Supplies.List[offer.Id].Cost * (0.85 + random() * 0.4) / 5 + 0.5) * 5
		end
	end
	return offers
end

-- Co o nabídce ví klient. Staty kusu se neposílají, hráč je uvidí až po koupi.
function TraderGoods.Show(shelby)
	local offers = {}
	for index, offer in ipairs(shelby.Offers) do
		local copy = table.clone(offer)
		if offer.Item then
			copy.Item = { Base = offer.Item.Base, Rarity = offer.Item.Rarity, Level = offer.Item.Level }
		end
		offers[index] = copy
	end
	return { Window = shelby.Window, Offers = offers }
end

return TraderGoods
