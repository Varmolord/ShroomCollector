-- Vykrádání domů: kde co v domě leží, co se tam dá najít, za jak dlouho se to vrátí a co s kradenou věcí udělá její majitel.
-- Každý hráč má svůj vlastní stav domů, takže mu kořist nikdo nevybere před nosem.
local Interiors = require(script.Parent:WaitForChild("Interiors"))
local Items = require(script.Parent:WaitForChild("Items"))

local Homes = {}

Homes.OpenFor = 600 -- jak dlouho zůstane vylomený nebo odemčený dům hráči otevřený
Homes.Most = 7 -- nejvíc míst s kořistí v jednom domě
Homes.Recipe = { Gives = 2, Items = { { "Branch", 1 } }, Supplies = { { "Nails", 2 } } } -- šperháky

---------------------------------------------------------------- kde co leží
-- Kousky nábytku, na kterých nebo ve kterých něco bývá: posun od středu kusu. Look = zavřené, hráč v tom musí hledat.
local PLACES = {
	Table = { At = Vector3.new(1.1, 3.1, 1.2) },
	LongTable = { At = Vector3.new(-2.4, 3.1, 0.6) },
	Counter = { At = Vector3.new(2.4, 3.4, 0) },
	Workbench = { At = Vector3.new(-2.2, 3.3, 0.4) },
	Dresser = { At = Vector3.new(0, 3, 1.4), Look = "Search the dresser" },
	Shelf = { At = Vector3.new(0, 4, 1.1), Look = "Search the shelf" },
	Barrel = { At = Vector3.new(0, 2.4, 0), Look = "Search the barrel" },
	Potions = { At = Vector3.new(0, 4.4, 1), Look = "Search the bottles" },
	Trunk = { At = Vector3.new(0, 1.8, 1), Look = "Search the chest" },
	Wardrobe = { At = Vector3.new(0, 4, 1.6), Look = "Search the wardrobe" },
	Hides = { At = Vector3.new(0, 3, 1), Look = "Search the hides" },
	Armor = { At = Vector3.new(0, 3.4, 1), Look = "Search the armor" },
	Rack = { At = Vector3.new(0, 3.4, 1), Look = "Search the rack" },
}

-- Místa s kořistí v místnosti: { At = CFrame vůči středu místnosti, Look }.
local spots = {}
function Homes.Spots(room)
	if spots[room] then
		return spots[room]
	end
	local list = {}
	for _, item in ipairs(Interiors.Rooms[room].Items) do
		local place = PLACES[item[1]]
		if place and #list < Homes.Most then
			local size = item[5] or 1
			table.insert(list, { At = CFrame.new(item[2], item[6] or 0, item[3]) * CFrame.Angles(0, math.rad(item[4] or 0), 0) * CFrame.new(place.At * size), Look = place.Look })
		end
	end
	spots[room] = list
	return list
end

-- Dá se do domu vloupat? Kdo má uvnitř pult, má přes den otevřeno.
function Homes.CanRob(room)
	local info = Interiors.Rooms[room]
	return info ~= nil and not info.Keeper and not info.Key and #Homes.Spots(room) > 0
end

---------------------------------------------------------------- čí věci to jsou
-- Obchodníci, kteří svoje věci poznají. Goods = co se u nich dá ukrást (k tomu i obyčejné věci z domácnosti).
Homes.Merchants = {
	Porcini = { Name = "Mr. Porcini", Goods = { "Honey", "Golden", "Morel", "Trumpet", "Bracket" }, Line = "I planted that one myself! Hands off my mushrooms" },
	Nettie = { Name = "Nettie", Goods = { "LeatherRoll", "SilkThread", "LeatherRoll" }, Line = "I know every stitch I ever made. That is mine" },
	Finn = { Name = "Finn", Goods = { "FishTrout", "FishPerch", "FishBoot", "FishGolden" }, Line = "Funny. My fish wave at me from your bag" },
	Bram = { Name = "Bram", Goods = { "Copper", "Coal", "Iron", "Silver" }, Line = "My hammer never forgets a piece of metal. Give it back" },
	Mabel = { Name = "Mabel", Goods = { "BerryTea", "CandyPotion", "MusicBox" }, Line = "Stolen things bring bad luck. I am doing you a favour" },
	Velvet = { Name = "Velvet", Goods = { "CrystalShard", "IceShard", "StarShard", "Hourglass" }, Line = "It whispered to me that it wants to go home" },
	Barnaby = { Name = "Barnaby", Goods = { "Goblet", "LostMug", "CheeseWheel", "BreadLoaf", "Candlestick" }, Line = "You woke a bear. You really woke a bear", Closed = "You are not welcome in the tavern for" },
	Shelby = { Name = "Shelby", Goods = {}, Line = "That. Is. Mine. I would have caught you sooner, but I am a snail" },
}
-- Komu patří který dům. Ostatní patří vesničanům, ti nikoho nechytají.
Homes.Owners = { PorciniHouse = "Porcini", Tannery = "Nettie", Fishery = "Finn", Smithy = "Bram", Store = "Mabel", EnchanterHouse = "Velvet", Tavern = "Barnaby", Cottage = "Shelby" }

-- Obyčejné věci z domácnosti a jak často se najdou.
local COMMON = { { "Plate", 22 }, { "BreadLoaf", 20 }, { "OldBook", 17 }, { "CheeseWheel", 14 }, { "Candlestick", 12 }, { "HandMirror", 7 }, { "Goblet", 5 }, { "Hourglass", 3.5 }, { "MusicBox", 1.6 }, { "JewelBox", 0.6 } }

-- Co se v domě na jednom místě objeví. Vrací id a cenu za hráčův level.
function Homes.Roll(room, scale, random)
	random = random or math.random
	local owner = Homes.Merchants[Homes.Owners[room]]
	local id = nil
	if owner and #owner.Goods > 0 and random() < 0.7 then
		id = owner.Goods[math.clamp(math.ceil(random() * #owner.Goods), 1, #owner.Goods)]
	else
		local total = 0
		for _, entry in ipairs(COMMON) do
			total += entry[2]
		end
		local pick = random() * total
		for _, entry in ipairs(COMMON) do
			pick -= entry[2]
			id = id or pick <= 0 and entry[1] or nil
		end
		id = id or COMMON[1][1]
	end
	local item = Items.Get(id)
	local value = item.MinValue + (item.MaxValue - item.MinValue) * random()
	return id, math.max(1, math.floor(value * (item.Household and scale or 1) + 0.5))
end

-- Za kolik sekund se na místě objeví něco nového: laciná věc za minutu, vzácná až za hodinu.
function Homes.Respawn(id)
	local worth = Items.Get(id).MinValue
	local share = math.clamp(math.log(math.max(worth, 1) / 20) / math.log(900 / 20), 0, 1)
	return math.floor(60 + 3540 * share)
end

---------------------------------------------------------------- stav domu u hráče
-- record = { Open = do kdy je otevřeno, Spots = { ["1"] = { Id, Value } nebo { Back } } }.
-- Doplní, co se mezitím vrátilo. Vrací počet věcí, které v domě právě jsou.
function Homes.Refill(record, room, now, scale, random)
	local count = 0
	for index in ipairs(Homes.Spots(room)) do
		local key = tostring(index)
		local entry = record.Spots[key]
		if not entry or entry.Back and now >= entry.Back then
			local id, value = Homes.Roll(room, scale, random)
			entry = { Id = id, Value = value }
			record.Spots[key] = entry
		end
		count += entry.Id and 1 or 0
	end
	return count
end

-- Vybraný dům je zavřený, dokud se v něm neobjeví první nová věc. Vrací kdy, nebo nil.
function Homes.ShutUntil(record)
	local first = nil
	for _, entry in pairs(record and record.Spots or {}) do
		if entry.Id then
			return nil
		end
		first = math.min(first or math.huge, entry.Back)
	end
	return first
end

---------------------------------------------------------------- kradené věci a tresty
-- hot = { [čí] = { [id] = počet } }. Kolik kusů jedné věci je kradených.
function Homes.Stolen(hot, id)
	local count = 0
	for _, list in pairs(hot or {}) do
		count += list[id] or 0
	end
	return count
end

function Homes.Mark(hot, owner, id, count)
	hot[owner] = hot[owner] or {}
	hot[owner][id] = (hot[owner][id] or 0) + count
end

-- Sundá značku z count kusů. Vrací { [čí] = počet }.
function Homes.Unmark(hot, id, count)
	local taken = {}
	for owner, list in pairs(hot) do
		local part = math.min(list[id] or 0, count)
		if part > 0 then
			taken[owner] = part
			count -= part
			list[id] = list[id] > part and list[id] - part or nil
			if not next(list) then
				hot[owner] = nil
			end
		end
	end
	return taken
end

-- Kolikáté chycení, tolikrát deset minut zavřený obchod. Nejvýš hodina.
function Homes.Minutes(times)
	return math.min(60, times * 10)
end

-- Kolik sekund ještě obchodník s hráčem nemluví (0 = je to v pořádku).
function Homes.Banned(data, merchant, now)
	local ban = data.Bans and data.Bans[merchant]
	return ban and math.max(0, ban.Until - now) or 0
end

function Homes.Clock(seconds)
	local left = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", left // 60, left % 60)
end

-- "Forest7" = dům číslo 7 ve vesnici, v jiném kraji je před číslem jeho jméno.
function Homes.KeyName(id)
	local region, number = id:match("^(%a+)(%d+)$")
	return "Key to house " .. number .. (region ~= "Forest" and " (" .. region .. ")" or "")
end

return Homes
