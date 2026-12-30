-- Co z batohu si který kupec vezme a za kolik. Server podle toho prodává, klient podle toho ukazuje ceny.
local Items = require(script.Parent:WaitForChild("Items"))
local Quests = require(script.Parent:WaitForChild("Quests"))
local Traders = require(script.Parent:WaitForChild("Traders"))

local Sale = {}

-- kind: "Mushrooms" (stánek v zóně zoneId), "Goods" (šnek Shelby) nebo "Fish" (rybář Finn). quest = právě přijatý úkol.
-- Vrací počet kusů, cenu bez bonusů hráče, seznam { Id, Count, Value }, kolik kusů zůstalo pro Barkleyho
-- a o kolik by místní obchodníci dali víc.
function Sale.Of(inventory, quest, kind, zoneId)
	local sale = { Count = 0, Value = 0, Lines = {}, Kept = 0, Missed = 0 }
	for id, entry in pairs(inventory) do
		local rate = nil
		if kind == "Mushrooms" then
			rate = Items.IsMushroom(id) and Traders.Rate(zoneId or Traders.Village, id) or nil
		elseif kind == "Goods" then
			-- Shelbyho ztracené věci se s ostatními neprodávají, aby je hráč nestřelil omylem.
			rate = Items.Category(id) == "Fruit" and 1 or nil
		elseif kind == "Fish" then
			rate = Items.Category(id) == "Fish" and 1 or nil
		end
		if rate then
			local kept = quest and quest.Target == id and Quests.Reserved(quest, inventory) or 0
			local count = entry.Count - kept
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

return Sale
