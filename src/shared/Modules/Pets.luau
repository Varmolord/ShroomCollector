-- Peti a vejce: kdo se z čeho vylíhne, co umí a jak roste.
-- Uložený pet je { Kind, Level, XP, Stats = { { id, kvalita 0 až 1 } } }.
local Pets = {}

local rgb = Color3.fromRGB

Pets.Max = 24
Pets.MaxLevel = 20
Pets.MaxEggs = 6

-- Fly = v jaké výšce letí (nil = běhá), Every = jak často pomáhá, Reach = na jakou vzdálenost, Power = násobek hráčovy síly.
Pets.List = {
	Squirrel = { Name = "Squirrel", Rarity = "Common", Color = rgb(206, 118, 58), Every = 1.2, Reach = 30, Text = "Picks up nuts, wood and fruit lying around you" },
	Spiderling = { Name = "Spiderling", Rarity = "Uncommon", Color = rgb(110, 160, 84), Every = 4.5, Reach = 34, Power = 0.35, Slow = 2.5, Text = "Shoots webs that slow enemies down" },
	Bat = { Name = "Gem bat", Rarity = "Uncommon", Color = rgb(134, 104, 190), Fly = 4.4, Light = 26, Ore = 0.12, Text = "Lights up the dark. +12% chance for double ore" },
	FrostCub = { Name = "Frost cub", Rarity = "Rare", Color = rgb(220, 236, 248), Guard = 0.08, Warm = true, Text = "Keeps you warm in the cold and takes 8% of the damage for you" },
	Dragonling = { Name = "Shroom dragonling", Rarity = "Epic", Color = rgb(226, 74, 60), Fly = 3.6, Every = 2.6, Reach = 46, Power = 0.55, Text = "Spits fire at enemies from a distance" },
	MoonMoth = { Name = "Moon moth", Rarity = "Legendary", Color = rgb(176, 200, 255), Fly = 4.8, Light = 22, Luck = 4, Text = "Rare mushrooms grow more often around you" },
}
Pets.Order = { "Squirrel", "Spiderling", "Bat", "FrostCub", "Dragonling", "MoonMoth" }

-- Steps = kolik studů se vejcem je potřeba ujít, Odds = šance v procentech.
Pets.Eggs = {
	Forest = { Name = "Forest egg", Steps = 2600, Colors = { rgb(126, 178, 92), rgb(240, 230, 196) }, Odds = { { "Squirrel", 70 }, { "Spiderling", 20 }, { "Bat", 10 } } },
	Cave = { Name = "Cave egg", Steps = 4200, Colors = { rgb(112, 96, 140), rgb(190, 170, 220) }, Odds = { { "Spiderling", 45 }, { "Bat", 45 }, { "Dragonling", 10 } } },
	Frost = { Name = "Frost egg", Steps = 5200, Colors = { rgb(150, 206, 236), rgb(240, 250, 255) }, Odds = { { "FrostCub", 70 }, { "Bat", 20 }, { "Dragonling", 10 } } },
	Star = { Name = "Star egg", Steps = 8000, Colors = { rgb(74, 70, 148), rgb(255, 226, 122) }, Odds = { { "Dragonling", 40 }, { "FrostCub", 30 }, { "MoonMoth", 30 } } },
}
Pets.EggOrder = { "Forest", "Cave", "Frost", "Star" }

-- Co může pet přidat hráči. Hodnoty platí pro level 20 a nejlepší kvalitu.
Pets.Stats = {
	Damage = { Name = "Strength", Most = 9 },
	Health = { Name = "Health", Most = 60 },
	Energy = { Name = "Energy", Most = 30 },
	Speed = { Name = "Speed", Most = 2, Decimals = 1 },
	Luck = { Name = "Luck", Most = 4, Decimals = 1 },
	XP = { Name = "Wisdom", Most = 0.2, Percent = true },
	Value = { Name = "Haggling", Most = 0.18, Percent = true },
}
local STATS = { "Damage", "Health", "Energy", "Speed", "Luck", "XP", "Value" }

-- random = funkce vracející 0 až 1.
function Pets.Hatch(egg, random)
	local target, kind = random() * 100, nil
	for _, info in ipairs(Pets.Eggs[egg].Odds) do
		target -= info[2]
		kind = info[1]
		if target < 0 then
			break
		end
	end
	local first = math.min(#STATS, math.floor(random() * #STATS) + 1)
	local second = (first + math.min(#STATS - 2, math.floor(random() * (#STATS - 1)))) % #STATS + 1
	local function quality()
		return math.floor((0.25 + random() * 0.75) * 100 + 0.5) / 100
	end
	return { Kind = kind, Level = 1, XP = 0, Stats = { { STATS[first], quality() }, { STATS[second], quality() } } }
end

function Pets.Need(level)
	return math.floor(60 * level ^ 1.7 + 0.5)
end

-- Přidá petovi zkušenosti. Vrací, o kolik levelů povyrostl.
function Pets.Grow(pet, amount)
	local before = pet.Level
	pet.XP += amount
	while pet.Level < Pets.MaxLevel and pet.XP >= Pets.Need(pet.Level) do
		pet.XP -= Pets.Need(pet.Level)
		pet.Level += 1
	end
	return pet.Level - before
end

function Pets.Valid(pet)
	return type(pet) == "table" and Pets.List[pet.Kind] ~= nil and type(pet.Level) == "number" and type(pet.XP) == "number" and type(pet.Stats) == "table"
end

function Pets.ValueOf(pet, stat)
	return Pets.Stats[stat[1]].Most * stat[2] * (0.3 + 0.7 * (pet.Level - 1) / (Pets.MaxLevel - 1))
end

function Pets.Format(pet, stat)
	local info, value = Pets.Stats[stat[1]], Pets.ValueOf(pet, stat)
	if info.Percent then
		return string.format("+%.1f%%", value * 100)
	end
	return string.format(info.Decimals and "+%.1f" or "+%.0f", info.Decimals and value or math.max(1, value))
end

-- Peti, které má hráč právě venku: seznam. Druhý smí jen s passem (Second).
function Pets.Out(data)
	local result = {}
	for _, uid in ipairs(data and data.PetsOut or {}) do
		local pet = data.Pets and data.Pets[uid]
		if Pets.Valid(pet) then
			table.insert(result, pet)
		end
	end
	return result
end

-- Koupení peti se jmenují podle svého vzhledu.
local SKIN_NAMES = { Golden = "Golden squirrel", Candy = "Candy cub", Ghost = "Ghost dragonling" }
function Pets.Name(pet)
	return SKIN_NAMES[pet.Skin] or Pets.List[pet.Kind].Name
end

function Pets.Has(data, trait)
	for _, pet in ipairs(Pets.Out(data)) do
		if Pets.List[pet.Kind][trait] then
			return true
		end
	end
	return false
end

-- Součet statu ze všech petů venku.
function Pets.Stat(data, id)
	local sum = 0
	for _, pet in ipairs(Pets.Out(data)) do
		for _, stat in ipairs(pet.Stats) do
			if stat[1] == id then
				sum += Pets.ValueOf(pet, stat)
			end
		end
		sum += Pets.List[pet.Kind][id] or 0
	end
	return sum
end

return Pets
