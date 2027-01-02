-- Co z batohu si který kupec vezme a za kolik. Server podle toho prodává, klient podle toho ukazuje ceny.
local Homes = require(script.Parent:WaitForChild("Homes"))
local Items = require(script.Parent:WaitForChild("Items"))
local Quests = require(script.Parent:WaitForChild("Quests"))
local Traders = require(script.Parent:WaitForChild("Traders"))

local Sale = {}

-- kind: "Mushrooms" (stánek v zóně zoneId), "Goods" (šnek Shelby) nebo "Fish" (rybář Finn). quest = právě přijatý úkol.
-- hot = kradené kusy (viz Homes), ty obchodník nevezme.
-- picks = { [id] = kolik kusů hráč označil }, nil = všechno. keep = { [id] = true }, co si hráč zamkl a nikdy neprodá.
-- Vrací počet kusů, cenu bez bonusů hráče, seznam { Id, Count, Value }, kolik kusů zůstalo pro Barkleyho, kolik zamčených
-- a o kolik by místní obchodníci dali víc.
function Sale.Of(inventory, quest, kind, zoneId, picks, keep, hot)
	local sale = { Count = 0, Value = 0, Lines = {}, Kept = 0, Locked = 0, Missed = 0, Stolen = 0 }
	for id, entry in pairs(inventory) do
		local rate = nil
		if kind == "Mushrooms" then
			rate = Items.IsMushroom(id) and Traders.Rate(zoneId or Traders.Village, id) or nil
		elseif kind == "Goods" then
			-- Shelbyho ztracené věci se s ostatními neprodávají, aby je hráč nestřelil omylem.
			rate = (Items.Category(id) == "Fruit" or Items.Get(id).Household) and 1 or nil
		elseif kind == "Fish" then
			rate = Items.Category(id) == "Fish" and 1 or nil
		end
		if rate and keep and keep[id] then
			sale.Locked += entry.Count
		elseif rate and (not picks or picks[id]) then
			local kept = quest and quest.Target == id and Quests.Reserved(quest, inventory) or 0
			local stolen = math.min(entry.Count - kept, Homes.Stolen(hot, id))
			local count = entry.Count - kept - stolen
			sale.Stolen += stolen
			if picks then
				count = math.min(count, picks[id])
			end
			sale.Kept += kept
			if count > 0 then
				local full = entry.Value * count / entry.Count
				sale.Count += count
				sale.Value += full * rate
				sale.Missed += full * (1 - rate)
				table.insert(sale.Lines, { Id = id, Count = count, Value = full })
			end
		end
	end
	return sale
end

-- Ze zprávy od klienta udělá { [id] = celé kladné číslo }. Nil = zpráva nedává smysl.
function Sale.Picks(list)
	if type(list) ~= "table" then
		return nil
	end
	local picks, kinds = {}, 0
	for id, count in pairs(list) do
		kinds += 1
		if kinds > 400 or type(id) ~= "string" or type(count) ~= "number" or count ~= count or count < 1 or count > 1e6 then
			return nil
		end
		picks[id] = math.floor(count)
	end
	return kinds > 0 and picks or nil
end

return Sale
