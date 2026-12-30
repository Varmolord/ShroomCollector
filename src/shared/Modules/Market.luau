-- Pravidla tržiště ve vesnici: hráči tu nabízejí věci ostatním a občas něco koupí i kolemjdoucí.
local Items = require(script.Parent:WaitForChild("Items"))
local Progression = require(script.Parent:WaitForChild("Progression"))

local Market = {}

Market.Slots = 6 -- kolik nabídek může mít hráč najednou
Market.Fee = 0.05 -- kolik si tržiště nechá z prodeje
Market.MaxPrice = 5e8
Market.VisitorPays = 1.1 -- kolemjdoucí dá nejvýš tolikrát víc, než kolik věc stojí
Market.VisitorMin, Market.VisitorMax = 45, 95 -- jednou za tolik sekund si někdo něco koupí

-- Kolik by za kusy dal obchodník. entry = { Count, Value } z batohu.
function Market.Worth(entry, count, upgrades, level)
	return math.max(1, math.floor(entry.Value * count / entry.Count * Progression.SellMultiplier(upgrades, level) + 0.5))
end

-- Upraví přání hráče na nabídku, která se smí vystavit, nebo vrátí nil.
function Market.Clean(inventory, info)
	if type(info) ~= "table" or type(info.Id) ~= "string" or type(info.Count) ~= "number" or type(info.Price) ~= "number" then
		return nil
	end
	local entry = Items.Get(info.Id) and inventory[info.Id]
	local count, price = math.floor(info.Count), math.floor(info.Price)
	if not entry or count ~= count or price ~= price or count < 1 or count > entry.Count or price < 1 or price > Market.MaxPrice then
		return nil
	end
	return { Id = info.Id, Count = count, Price = price }
end

return Market
