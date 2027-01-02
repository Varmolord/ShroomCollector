-- Vzorce pro postup hráče. Sdílí je server (výpočty) i klient (zobrazení).
local Classes = require(script.Parent:WaitForChild("Classes"))
local Equipment = require(script.Parent:WaitForChild("Equipment"))
local Pets = require(script.Parent:WaitForChild("Pets"))
local Weapons = require(script.Parent:WaitForChild("Weapons"))

local Progression = {}

Progression.Pockets = 8 -- kolik věcí hráč unese bez batohu
Progression.BaseBackpack = 20 -- a kolik nejmíň s batohem
Progression.CritChance = 0.05

-- Rychlost celé hry: jak strmě roste XP na další level a jaký díl ceny obchodníci platí.
Progression.LevelGrowth = 2.4
Progression.CoinScale = 0.35

Progression.BossHealth = 3 -- kolikrát víc životů mají elity, než říká MushroomData

-- XP potřebné k přechodu z dané úrovně na další.
function Progression.XPForLevel(level)
	return math.floor(100 * level ^ Progression.LevelGrowth / 10 + 0.5) * 10
end

-- gear = data hráče nebo jejich přehled (Gears a Worn), kvůli statům nasazené výbavy. Může chybět.
function Progression.BackpackSize(upgrades, gear)
	local base = Equipment.Worn(gear, "Pack") and Progression.BaseBackpack or Progression.Pockets
	return base + 10 * (upgrades.Backpack or 0) + math.floor(Equipment.Stat(gear, "Space") + 0.5)
end

-- Síla jedné rány bez násobků zbraně a šance na kritický zásah.
function Progression.Attack(level, gear)
	return Weapons.Strength(level, Equipment.Stat(gear, "Power") + Equipment.Stat(gear, "Damage") + Pets.Stat(gear, "Damage"))
end

-- Totéž i s výhodou classy pro zbraň, kterou hráč právě drží.
function Progression.Damage(level, gear)
	return Progression.Attack(level, gear) * Classes.Damage(gear, (Equipment.Fighting(gear)))
end

function Progression.Crit(gear)
	return Progression.CritChance + Equipment.Stat(gear, "Crit") + Classes.Bonus(gear, "Crit")
end

function Progression.MaxHealth(level, gear)
	return math.floor((100 + (level - 1) * 4 + Equipment.Stat(gear, "Health") + Pets.Stat(gear, "Health")) * (1 + Classes.Bonus(gear, "Health")) + 0.5)
end

-- Mana pro hole: stejný základ jako energie, mág k ní má bonus ze své classy.
function Progression.MaxMana(gear)
	return Progression.MaxEnergy(gear)
end

function Progression.MaxEnergy(gear)
	return math.floor(Weapons.Energy.Most + Equipment.Stat(gear, "Energy") + Pets.Stat(gear, "Energy") + Classes.Bonus(gear, "Energy") + 0.5)
end

-- Každá úroveň hráče přidává k ceně 2 %, každá úroveň vylepšení 10 %.
function Progression.SellMultiplier(upgrades, level, gear)
	return Progression.CoinScale * (1 + 0.1 * (upgrades.Merchant or 0) + 0.02 * (level - 1) + Equipment.Stat(gear, "Value") + Pets.Stat(gear, "Value"))
end

-- O kolik víc stojí Shelbyho ztracené věci s levelem hráče.
function Progression.LostScale(level)
	return 1 + (level - 1) * 0.25
end

function Progression.SpeedBonus(upgrades, gear)
	return (upgrades.Speed or 0) + Equipment.Stat(gear, "Speed") + Pets.Stat(gear, "Speed") + Classes.Bonus(gear, "Speed")
end

-- Štěstí z výbavy a od petů, počítá se jako další úrovně vylepšení.
function Progression.Luck(gear)
	return Equipment.Stat(gear, "Luck") + Pets.Stat(gear, "Luck")
end

-- Násobič váhy při výběru houby. Nejběžnější houby (RarityLevel 1) se nemění.
function Progression.RarityWeight(rarityLevel, upgrades, hasRarityPass)
	local weight = 1 + 0.08 * (upgrades.Luck or 0) * (rarityLevel - 1)
	if rarityLevel > 1 then
		weight *= 1 + (upgrades.Boost or 0) -- štěstí z kašny
	end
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
