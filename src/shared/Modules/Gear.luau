-- Klobouky od brašnářky Nettie. Pomáhají, jen když je má hráč na hlavě: Kind = proti čemu, Factor = kolikrát déle s ní hráč vydrží.
local Book = require(script.Parent:WaitForChild("Book"))

local Gear = {}

Gear.List = {
	{ Id = "Scarf", Kind = "Cold", Factor = 2.5 },
	{ Id = "FurHat", Kind = "Cold", Factor = 7 },
	{ Id = "StrawHat", Kind = "Heat", Factor = 2.5 },
	{ Id = "IceCrown", Kind = "Heat", Factor = 7 },
	{ Id = "Goggles", Kind = "Fog", Factor = 1 },
	{ Id = "Firefly", Kind = "Fog", Factor = 2 },
	{ Id = "Veil", Kind = "Bees", Factor = 4 },
}
for _, item in ipairs(Gear.List) do
	Book.Fill(item, "Gear" .. item.Id, "Cost")
end

function Gear.Get(id)
	for _, item in ipairs(Gear.List) do
		if item.Id == id then
			return item
		end
	end
	return nil
end

-- Klíč, pod kterým se koupená výbava ukládá mezi věcmi hráče.
function Gear.Key(id)
	return "Gear" .. id
end

-- Nejlepší výbava hráče proti danému nebezpečí, nebo nil.
function Gear.Best(owned, kind)
	local best = nil
	for _, item in ipairs(Gear.List) do
		if item.Kind == kind and owned and owned[Gear.Key(item.Id)] and (not best or item.Factor > best.Factor) then
			best = item
		end
	end
	return best
end

return Gear
