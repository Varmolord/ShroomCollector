-- Vylepšení v obchodě. Cena úrovně = BaseCost * Growth ^ (aktuální úroveň).
local Upgrades = {}

Upgrades.Order = { "Click", "Backpack", "Merchant", "Speed", "Luck" }

Upgrades.List = {
	Click = {
		Name = "Strong Hands",
		Description = "+1 damage to boss mushrooms",
		BaseCost = 60,
		Growth = 1.45,
		MaxLevel = 25,
	},
	Backpack = {
		Name = "Bigger Backpack",
		Description = "+10 backpack space",
		BaseCost = 80,
		Growth = 1.4,
		MaxLevel = 20,
	},
	Merchant = {
		Name = "Sharp Trader",
		Description = "+10% sell price",
		BaseCost = 150,
		Growth = 1.5,
		MaxLevel = 20,
	},
	Speed = {
		Name = "Quick Boots",
		Description = "+1 walking and running speed",
		BaseCost = 100,
		Growth = 1.5,
		MaxLevel = 12,
	},
	Luck = {
		Name = "Lucky Clover",
		Description = "Rare mushrooms grow more often",
		BaseCost = 200,
		Growth = 1.55,
		MaxLevel = 15,
	},
}

-- Vrátí cenu další úrovně, nebo nil, když je vylepšení na maximu.
function Upgrades.Cost(id, level)
	local upgrade = Upgrades.List[id]
	if not upgrade or level >= upgrade.MaxLevel then
		return nil
	end
	return math.floor(upgrade.BaseCost * upgrade.Growth ^ level / 5 + 0.5) * 5
end

return Upgrades
