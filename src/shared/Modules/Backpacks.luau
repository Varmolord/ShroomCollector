-- Batohy na zádech hráče. Jaký nosí, určuje úroveň vylepšení Backpack, Shelbyho Trail pack k němu přidá srolovanou deku.
local Backpacks = {}

Backpacks.List = {
	{ Level = 0, Model = "PackSatchel", Name = "Forager's satchel" },
	{ Level = 2, Model = "PackLeaf", Name = "Leaf pack" },
	{ Level = 5, Model = "PackCap", Name = "Mushroom cap pack" },
	{ Level = 9, Model = "PackBasket", Name = "Wicker basket" },
	{ Level = 14, Model = "PackExplorer", Name = "Explorer's pack" },
	{ Level = 20, Model = "PackRoyal", Name = "Royal pack" },
}
Backpacks.Trail = "PackRoll"

function Backpacks.For(upgrades)
	local level, best = upgrades.Backpack or 0, Backpacks.List[1]
	for _, item in ipairs(Backpacks.List) do
		if level >= item.Level then
			best = item
		end
	end
	return best
end

-- Který batoh přijde po tomhle a od jaké úrovně.
function Backpacks.Next(upgrades)
	local level = upgrades.Backpack or 0
	for _, item in ipairs(Backpacks.List) do
		if item.Level > level then
			return item
		end
	end
	return nil
end

-- Plný batoh je vidět: 0 = prázdný, 3 = nacpaný.
function Backpacks.Fullness(count, capacity)
	return math.clamp(math.floor(count / math.max(1, capacity) * 3 + 0.001), 0, 3)
end

return Backpacks
