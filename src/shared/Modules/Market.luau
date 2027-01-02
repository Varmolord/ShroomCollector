-- Pravidla tržiště ve vesnici. Prodávají a kupují jen hráči: prodávající si řekne o mince, o věci, nebo o obojí.
local Equipment = require(script.Parent:WaitForChild("Equipment"))
local Items = require(script.Parent:WaitForChild("Items"))
local Progression = require(script.Parent:WaitForChild("Progression"))

local Market = {}

Market.Slots = 8 -- kolik nabídek může mít hráč najednou
Market.Fee = 0.05 -- kolik mincí si tržiště nechá z prodeje
Market.MaxPrice = 5e8
Market.MaxWant = 99
Market.Days = 7 -- jak dlouho nabídka na tržišti leží
Market.Seconds = Market.Days * 86400

-- Kolik by za kusy dal obchodník. entry = { Count, Value } z batohu.
function Market.Worth(entry, count, upgrades, level, gear)
	return math.max(1, math.floor(entry.Value * count / entry.Count * Progression.SellMultiplier(upgrades, level, gear) + 0.5))
end

-- Kolik sekund nabídka ještě platí. 0 = vypršela, nikdo ji už nevidí a prodávající si ji musí vyzvednout.
function Market.Left(offer, now)
	return math.max(0, (offer.At or now) + Market.Seconds - now)
end

-- "6 days", "5 hours", "12 min"
function Market.Time(seconds)
	if seconds >= 86400 then
		local days = math.ceil(seconds / 86400)
		return days .. (days == 1 and " day" or " days")
	elseif seconds >= 3600 then
		local hours = math.floor(seconds / 3600)
		return hours .. (hours == 1 and " hour" or " hours")
	end
	return math.max(1, math.ceil(seconds / 60)) .. " min"
end

local function whole(value, low, high)
	return type(value) == "number" and value == value and value >= low and value <= high and math.floor(value) or nil
end

-- Upraví přání hráče na nabídku, která se smí vystavit, nebo vrátí nil.
-- info = { Id, Count } věc z batohu nebo { Uid } kus výbavy, k tomu Price = mince a Want = { Id, Count } co za to chce.
function Market.Clean(inventory, gears, info)
	if type(info) ~= "table" then
		return nil
	end
	local offer = { Price = whole(info.Price or 0, 0, Market.MaxPrice) }
	if not offer.Price then
		return nil
	end
	if info.Want ~= nil then
		local want = info.Want
		local count = type(want) == "table" and whole(want.Count, 1, Market.MaxWant)
		if not count or type(want.Id) ~= "string" or not Items.Get(want.Id) then
			return nil
		end
		offer.Want = { Id = want.Id, Count = count }
	elseif offer.Price < 1 then
		return nil
	end
	if info.Uid ~= nil then
		local item = type(info.Uid) == "string" and gears[info.Uid]
		if not item or not Equipment.Valid(item) then
			return nil
		end
		offer.Uid = info.Uid
		return offer
	end
	local entry = type(info.Id) == "string" and Items.Get(info.Id) and inventory[info.Id]
	local count = entry and whole(info.Count, 1, entry.Count)
	if not count then
		return nil
	end
	offer.Id, offer.Count = info.Id, count
	return offer
end

-- Jméno nabízené věci.
function Market.Name(offer)
	return offer.Gear and Equipment.Name(offer.Gear) or Items.Get(offer.Id).Name
end

return Market
