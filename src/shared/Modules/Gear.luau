-- Klobouky od brašnářky Nettie. Pomáhají, jen když je má hráč na hlavě: Kind = proti čemu, Factor = kolikrát déle s ní hráč vydrží.
local Gear = {}

Gear.List = {
	{ Id = "Scarf", Name = "Woolly scarf", Kind = "Cold", Factor = 2.5, Cost = 350, Description = "Stay 2.5x longer in the cold" },
	{ Id = "FurHat", Name = "Fur hat", Kind = "Cold", Factor = 7, Cost = 4000, Description = "Stay 7x longer in the cold" },
	{ Id = "StrawHat", Name = "Straw hat", Kind = "Heat", Factor = 2.5, Cost = 900, Description = "Stay 2.5x longer in the heat" },
	{ Id = "IceCrown", Name = "Ice crown", Kind = "Heat", Factor = 7, Cost = 12000, Description = "Never melts. Stay 7x longer in the heat" },
	{ Id = "Goggles", Name = "Fog goggles", Kind = "Fog", Factor = 1, Cost = 6000, Description = "See further through the swamp fog" },
	{ Id = "Firefly", Name = "Firefly helmet", Kind = "Fog", Factor = 2, Cost = 20000, Description = "The fireflies know the way. Almost no fog" },
	{ Id = "Veil", Name = "Beekeeper hat", Kind = "Bees", Factor = 4, Cost = 700, Description = "Bee stings hurt 4x less" },
}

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
