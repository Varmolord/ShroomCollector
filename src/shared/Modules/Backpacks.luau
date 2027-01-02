-- Batohy na zádech hráče. Jaký nosí, určuje úroveň vylepšení Backpack, Shelbyho Trail pack k němu přidá srolovanou deku.
local Book = require(script.Parent:WaitForChild("Book"))

local Backpacks = {}

Backpacks.List = {
	{ Level = 0, Model = "PackSatchel" },
	{ Level = 2, Model = "PackLeaf" },
	{ Level = 5, Model = "PackCap" },
	{ Level = 9, Model = "PackBasket" },
	{ Level = 14, Model = "PackExplorer" },
	{ Level = 20, Model = "PackRoyal" },
}
for _, item in ipairs(Backpacks.List) do
	Book.Fill(item, item.Model)
end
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
