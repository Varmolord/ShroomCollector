-- Vzorce pro postup hráče. Sdílí je server (výpočty) i klient (zobrazení).
local Equipment = require(script.Parent:WaitForChild("Equipment"))

local Progression = {}

Progression.BaseBackpack = 20
Progression.BaseDamage = 1
Progression.CritChance = 0.05
Progression.CritMultiplier = 2

-- Rychlost celé hry: jak strmě roste XP na další level a jaký díl ceny obchodníci platí.
Progression.LevelGrowth = 2.4
Progression.CoinScale = 0.35

-- XP potřebné k přechodu z dané úrovně na další.
function Progression.XPForLevel(level)
	return math.floor(100 * level ^ Progression.LevelGrowth / 10 + 0.5) * 10
end

-- gear = data hráče nebo jejich přehled (Gears a Worn), kvůli statům nasazené výbavy. Může chybět.
function Progression.BackpackSize(upgrades, gear)
	return Progression.BaseBackpack + 10 * (upgrades.Backpack or 0) + math.floor(Equipment.Stat(gear, "Space") + 0.5)
end

function Progression.ClickDamage(upgrades, gear)
	return Progression.BaseDamage + (upgrades.Click or 0) + math.floor(Equipment.Stat(gear, "Damage") + 0.5)
end

function Progression.Crit(gear)
	return Progression.CritChance + Equipment.Stat(gear, "Crit")
end

-- Každá úroveň hráče přidává k ceně 2 %, každá úroveň vylepšení 10 %.
function Progression.SellMultiplier(upgrades, level, gear)
	return Progression.CoinScale * (1 + 0.1 * (upgrades.Merchant or 0) + 0.02 * (level - 1) + Equipment.Stat(gear, "Value"))
end

-- O kolik víc stojí Shelbyho ztracené věci s levelem hráče.
function Progression.LostScale(level)
	return 1 + (level - 1) * 0.25
end

function Progression.SpeedBonus(upgrades, gear)
	return (upgrades.Speed or 0) + Equipment.Stat(gear, "Speed")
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
	return math.floor(20 * scale), math.floor(40 * scale)
end

return Progression
