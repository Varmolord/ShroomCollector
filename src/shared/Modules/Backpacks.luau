-- Batoh na zádech hráče je kus výbavy od brašnářky Nettie. Kdo žádný nemá, nosí jen pár věcí v kapsách.
local Equipment = require(script.Parent:WaitForChild("Equipment"))

local Backpacks = {}

Backpacks.First = "Satchel" -- první batoh, ten dá Nettie nováčkovi zadarmo
Backpacks.Fallback = "PackSatchel"

-- Všechny batohy od nejlevnějšího: { Base, Level, Model, Name }.
Backpacks.List = {}
for id, base in pairs(Equipment.Bases) do
	if base.Kind == "Pack" then
		table.insert(Backpacks.List, { Base = id, Level = base.Level, Model = base.Icon, Name = base.Name })
	end
end
table.sort(Backpacks.List, function(a, b)
	return a.Level < b.Level
end)

-- Co má hráč na zádech, nebo nil. data = data hráče nebo jejich přehled.
function Backpacks.For(data)
	local item = Equipment.Worn(data, "Pack")
	local base = item and Equipment.Bases[item.Base]
	return base and { Base = item.Base, Level = base.Level, Model = base.Icon, Name = base.Name } or nil
end

-- Plný batoh je vidět: 0 = prázdný, 3 = nacpaný.
function Backpacks.Fullness(count, capacity)
	return math.clamp(math.floor(count / math.max(1, capacity) * 3 + 0.001), 0, 3)
end

return Backpacks
