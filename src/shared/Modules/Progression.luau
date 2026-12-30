-- Vzorce pro postup hráče. Sdílí je server (výpočty) i klient (zobrazení).
local Progression = {}

Progression.BaseBackpack = 20
Progression.BaseDamage = 1
Progression.CritChance = 0.05
Progression.CritMultiplier = 2

-- XP potřebné k přechodu z dané úrovně na další.
function Progression.XPForLevel(level)
	return math.floor(100 * level ^ 1.4 / 10 + 0.5) * 10
end

function Progression.BackpackSize(upgrades)
	return Progression.BaseBackpack + 10 * (upgrades.Backpack or 0)
end

function Progression.ClickDamage(upgrades)
	return Progression.BaseDamage + (upgrades.Click or 0)
end

-- Každá úroveň hráče přidává k ceně 2 %, každá úroveň vylepšení 10 %.
function Progression.SellMultiplier(upgrades, level)
	return 1 + 0.1 * (upgrades.Merchant or 0) + 0.02 * (level - 1)
end

function Progression.SpeedBonus(upgrades)
	return upgrades.Speed or 0
end

-- Násobič váhy při výběru houby. Nejběžnější houby (RarityLevel 1) se nemění.
function Progression.RarityWeight(rarityLevel, upgrades, hasRarityPass)
	local weight = 1 + 0.08 * (upgrades.Luck or 0) * (rarityLevel - 1)
	if hasRarityPass then
		weight *= 1 + 0.25 * rarityLevel
	end
	return weight
end

-- Odměna za první nález druhu: mince a XP. Roste se vzácností i s levelem houby.
function Progression.DiscoveryReward(rarityLevel, level)
	local scale = rarityLevel * (1 + (level - 1) / 5)
	return math.floor(50 * scale), math.floor(40 * scale)
end

return Progression
