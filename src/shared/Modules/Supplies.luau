-- Zásoby od Shelbyho a z beden: lepidlo, provázky a hřebíky na výrobu, mapa k truhle. Sliz se počítá zvlášť (data.Slime).
local Book = require(script.Parent:WaitForChild("Book"))

local Tack = require(script.Parent:WaitForChild("Tack"))

local Supplies = {}

Supplies.Max = 99
Supplies.Order = { "Slime", "Rope", "Nails", "Gem", "Map", "Jar", "Pot", "Mat", "StarPowder", "Lockpick" }
Supplies.List = {
	Slime = { Color = Color3.fromRGB(126, 217, 87) },
	Rope = { Color = Color3.fromRGB(214, 180, 120) },
	Nails = { Color = Color3.fromRGB(160, 172, 184) },
	Gem = { Color = Color3.fromRGB(170, 140, 255) },
	Jar = { Color = Color3.fromRGB(200, 232, 240) },
	Pot = { Color = Color3.fromRGB(96, 92, 104) },
	Mat = { Color = Color3.fromRGB(92, 128, 168) },
	StarPowder = { Color = Color3.fromRGB(190, 160, 255) },
	Lockpick = { Color = Color3.fromRGB(150, 160, 172) },
	Map = { Color = Color3.fromRGB(240, 220, 170) },
}

for id, info in pairs(Supplies.List) do
	Book.Fill(info, id, "Cost")
end
-- Výstroj pro koně leží v batohu mezi zásobami.
for _, id in ipairs(Tack.Order) do
	table.insert(Supplies.Order, id)
	Supplies.List[id] = Book.Fill({ Tack = true, Color = Color3.fromRGB(150, 92, 54) }, "Tack" .. id, "Cost")
end

-- Kolik jich hráč má. data = data hráče nebo přehled u klienta.
function Supplies.Count(data, id)
	if id == "Slime" then
		return data.Slime or 0
	end
	return data.Supplies and data.Supplies[id] or 0
end

return Supplies
