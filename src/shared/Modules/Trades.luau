-- Pravidla výměny mezi dvěma hráči. Nabídka je { Coins, Items = { [id] = počet }, Gears = { [uid] = true }, Pets = { [uid] = true } }.
-- Obě strany musí potvrdit a každá změna obě potvrzení zruší, aby nikdo nešel obelstít na poslední chvíli.
local Equipment = require(script.Parent:WaitForChild("Equipment"))
local Items = require(script.Parent:WaitForChild("Items"))
local Pets = require(script.Parent:WaitForChild("Pets"))

local Trades = {}

Trades.Reach = 16 -- na tuhle dálku jde hráče oslovit
Trades.Leave = 45 -- dál od sebe se výměna zruší
Trades.Answer = 20 -- kolik sekund má druhý na odpověď
Trades.Again = 8
Trades.Most = 8 -- kolik různých věcí jde dát na jednu stranu
Trades.Think = 3 -- kolik sekund po změně nejde potvrdit
Trades.MaxCoins = 5e8

function Trades.Empty()
	return { Coins = 0, Items = {}, Gears = {}, Pets = {} }
end

local function whole(value, high)
	return type(value) == "number" and value == value and math.clamp(math.floor(value), 0, high) or 0
end

-- Z přání hráče udělá platnou nabídku: jen to, co opravdu má a smí dát. paid = smí vyměňovat pety koupené za Robux.
function Trades.Clean(data, wish, paid)
	local offer, count = Trades.Empty(), 0
	if type(wish) ~= "table" then
		return offer
	end
	offer.Coins = whole(wish.Coins, math.min(data.Coins, Trades.MaxCoins))
	for id, wanted in pairs(type(wish.Items) == "table" and wish.Items or {}) do
		local entry = type(id) == "string" and Items.Get(id) and data.Inventory[id]
		local number = entry and not (data.Keep and data.Keep[id]) and whole(wanted, entry.Count) or 0
		if number > 0 and count < Trades.Most then
			offer.Items[id] = number
			count += 1
		end
	end
	local worn = {}
	for _, uid in pairs(data.Worn) do
		worn[uid] = true
	end
	for uid in pairs(type(wish.Gears) == "table" and wish.Gears or {}) do
		-- Nasazené věci se nevyměňují, hráč by zůstal uprostřed lesa bez zbraně.
		if type(uid) == "string" and data.Gears[uid] and Equipment.Valid(data.Gears[uid]) and not worn[uid] and count < Trades.Most then
			offer.Gears[uid] = true
			count += 1
		end
	end
	for uid in pairs(type(wish.Pets) == "table" and wish.Pets or {}) do
		local pet = type(uid) == "string" and data.Pets[uid]
		if Pets.Valid(pet) and (paid or not pet.Paid) and count < Trades.Most then
			offer.Pets[uid] = true
			count += 1
		end
	end
	return offer
end

local function size(list)
	local count = 0
	for _ in pairs(list) do
		count += 1
	end
	return count
end

function Trades.IsEmpty(offer)
	return offer.Coins == 0 and next(offer.Items) == nil and next(offer.Gears) == nil and next(offer.Pets) == nil
end

-- Jsou dvě nabídky úplně stejné? Před předáním se ověří, že hráč pořád má, co slíbil.
function Trades.Same(a, b)
	if a.Coins ~= b.Coins or size(a.Items) ~= size(b.Items) or size(a.Gears) ~= size(b.Gears) or size(a.Pets) ~= size(b.Pets) then
		return false
	end
	for id, count in pairs(a.Items) do
		if b.Items[id] ~= count then
			return false
		end
	end
	for _, name in ipairs({ "Gears", "Pets" }) do
		for uid in pairs(a[name]) do
			if not b[name][uid] then
				return false
			end
		end
	end
	return true
end

-- Vejde se hráči, co dostane, když zároveň odevzdá svoje? room = { Bag, Gear } volná místa teď. Vrací důvod, proč ne, nebo nil.
function Trades.Problem(data, give, get, room)
	local bag = 0
	for _, count in pairs(get.Items) do
		bag += count
	end
	for _, count in pairs(give.Items) do
		bag -= count
	end
	if bag > math.max(0, room.Bag) then
		return "bag"
	elseif size(get.Gears) - size(give.Gears) > math.max(0, room.Gear) then
		return "gear"
	elseif size(get.Pets) > size(give.Pets) and Pets.Count(data) + size(get.Pets) - size(give.Pets) > Pets.Max then
		return "pets"
	end
	return nil
end

-- Nabídka tak, jak ji vidí druhý hráč: seznam { Kind, Key, Id, Count, Item, Pet }.
function Trades.Show(data, offer)
	local list = {}
	for uid in pairs(offer.Pets) do
		table.insert(list, { Kind = "Pet", Key = uid, Pet = data.Pets[uid] })
	end
	for uid in pairs(offer.Gears) do
		table.insert(list, { Kind = "Gear", Key = uid, Item = data.Gears[uid] })
	end
	for id, count in pairs(offer.Items) do
		table.insert(list, { Kind = "Item", Key = id, Id = id, Count = count })
	end
	table.sort(list, function(a, b)
		if a.Kind ~= b.Kind then
			return a.Kind > b.Kind
		end
		return a.Key < b.Key
	end)
	return list
end

return Trades
