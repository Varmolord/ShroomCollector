-- Výstroj pro koně: co která část umí, z čeho se vyrábí a jak se na koni jezdí. Jména, popisy a ceny jsou v Catalog.json.
-- V batohu je to zásoba (Supplies), na koni pet.Tack = { [část] = true }.
local Book = require(script.Parent:WaitForChild("Book"))

local Tack = {}

-- At = kdo ji umí vyrobit (Nettie šije, Bram kove), Sold = Nettie ji i prodává hotovou. Coins = co si mistr vezme za práci.
Tack.Order = { "Blanket", "Saddle", "Stirrups", "Bridle", "Horseshoes" }
Tack.List = {
	Blanket = { At = "Nettie", Sold = true, Level = 1, Coins = 300, Items = { { "Wheat", 8 }, { "DaisyFlower", 6 } }, Supplies = { { "Rope", 2 } } },
	Saddle = { At = "Nettie", Sold = true, Level = 1, Coins = 900, Items = { { "LeatherRoll", 4 }, { "OakLog", 3 } }, Supplies = { { "Nails", 6 } } },
	Bridle = { At = "Nettie", Sold = true, Level = 1, Coins = 600, Items = { { "LeatherRoll", 2 }, { "Copper", 2 } }, Supplies = { { "Rope", 4 } } },
	Stirrups = { At = "Bram", Sold = true, Level = 1, Coins = 500, Items = { { "Copper", 6 }, { "Coal", 2 } }, Supplies = { { "Nails", 2 } } },
	Horseshoes = { At = "Bram", Level = 1, Coins = 700, Items = { { "Copper", 8 }, { "Coal", 3 } }, Supplies = { { "Nails", 8 } } },
}
for id, info in pairs(Tack.List) do
	local item = Book.Get("Tack" .. id)
	info.Title, info.Text, info.Cost, info.Icon = item.Name, item.Text, item.Price, item.Image
	info.Name = Book.Lower("Tack" .. id)
end

-- Řízení: bez téhle výstroje si jde na koně jen sednout a kůň si chodí, kam chce.
Tack.Steer = { "Blanket", "Saddle", "Stirrups", "Bridle" }
Tack.Walk, Tack.Gallop, Tack.Stroll = 26, 42, 9 -- rychlost koně krokem, tryskem a když si jde, kam chce
Tack.Shoes = 1.15 -- podkovy
Tack.Seat = 4.5 -- jak vysoko je sedlo v měřítku modelu

function Tack.Has(pet, id)
	return type(pet) == "table" and type(pet.Tack) == "table" and pet.Tack[id] == true
end

-- Co má kůň na sobě, v pevném pořadí.
function Tack.Of(pet)
	local list = {}
	for _, id in ipairs(Tack.Order) do
		if Tack.Has(pet, id) then
			table.insert(list, id)
		end
	end
	return list
end

function Tack.CanSit(pet)
	return Tack.Has(pet, "Saddle")
end

function Tack.CanSteer(pet)
	for _, id in ipairs(Tack.Steer) do
		if not Tack.Has(pet, id) then
			return false
		end
	end
	return true
end

-- Co ještě chybí k řízení: seznam částí.
function Tack.Missing(pet)
	local list = {}
	for _, id in ipairs(Tack.Steer) do
		if not Tack.Has(pet, id) then
			table.insert(list, id)
		end
	end
	return list
end

-- O kolik výš sedí jezdec než stojí: sedlo nese boky, ty jsou dva studs nad zemí.
function Tack.Lift(scale)
	return Tack.Seat * scale - 2
end

return Tack
