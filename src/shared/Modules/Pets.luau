-- Peti a vejce: kdo se z čeho vylíhne, co umí, co jí, jakou má náladu a jak roste.
-- Uložený pet je { Kind, Rarity = 1 až 6, Level, XP, Stats = { { id, kvalita 0 až 1 } }, Food, Love = 0 až 1, Paid = koupený za Robux, Tack = výstroj koně }.
-- Stejný druh může mít různou raritu: čím vzácnější, tím větší rány dává a tím lepší má staty. Jméno a popis jsou v Catalog.json pod Pet + druh.
local Book = require(script.Parent:WaitForChild("Book"))
local Equipment = require(script.Parent:WaitForChild("Equipment"))
local Items = require(script.Parent:WaitForChild("Items"))

local Pets = {}

local rgb = Color3.fromRGB

Pets.Max = 24
Pets.MaxLevel = 20
Pets.MaxEggs = 6

-- Kolikrát větší rány a staty má pet podle rarity a kolik statů dostane.
Pets.Force = { 1, 1.22, 1.5, 1.85, 2.3, 3 }
local QUALITY = { 0.6, 0.68, 0.78, 0.9, 1.05, 1.25 }
local COUNTS = { 1, 2, 2, 3, 3, 4 }

-- Group = Home (domácí), Wild (divocí), Horse (koně), Fantasy (jen za Robux). Útočí každý sám, jakmile hráč bojuje:
-- Every = jak často, Reach = na jakou vzdálenost, Power = násobek hráčovy síly.
-- Attack = Bite (přiskočí a kousne), Swoop (nalétne), jinak střela: Fire, Ice, Star, Spore. Slow = zpomalí na tolik sekund.
-- Fly = v jaké výšce letí (nil = běhá), Scale = velikost, Fetch = nosí věci ze země. Perk = čím pomáhá navíc.
-- Ostatní vlastnosti: Light, Warm a staty Luck, XP, Value, Speed, Health, Energy, Guard, Ore.
-- Loves = oblíbená jídla, Eats = kategorie z Items, které sní taky.
Pets.List = {
	Chicken = { Group = "Home", Every = 1.7, Reach = 26, Power = 0.2, Attack = "Bite", Scale = 0.6, Luck = 0.6, Color = rgb(247, 239, 224), Perk = "Rare mushrooms grow a little more often around you", Loves = { "Corn", "Worm", "Wheat" }, Eats = { "Fruit" } },
	Squirrel = { Group = "Home", Every = 1.9, Reach = 30, Power = 0.22, Attack = "Bite", Scale = 0.5, Fetch = 1.2, Color = rgb(206, 118, 58), Perk = "Picks up nuts, wood and fruit lying around you", Loves = { "Acorn", "Walnut", "Chestnut" }, Eats = { "Fruit", "Mushrooms" } },
	Rat = { Group = "Home", Every = 1.5, Reach = 26, Power = 0.19, Attack = "Bite", Scale = 0.62, Value = 0.05, Color = rgb(125, 113, 104), Perk = "Sniffs out a better deal: traders pay 5% more", Loves = { "CheeseWheel", "BreadLoaf" }, Eats = { "Fruit", "Mushrooms", "Meals", "Fish" } },
	Boar = { Group = "Home", Every = 2.3, Reach = 28, Power = 0.34, Attack = "Bite", Scale = 0.85, Guard = 0.04, Color = rgb(106, 75, 56), Perk = "Takes 4% of the damage for you", Loves = { "Acorn", "Chestnut", "Pumpkin" }, Eats = { "Fruit", "Mushrooms", "Meals" } },
	Cat = { Group = "Home", Every = 1.6, Reach = 28, Power = 0.22, Attack = "Bite", Scale = 0.62, Speed = 0.5, Color = rgb(141, 143, 156), Perk = "You move a little faster", Loves = { "FishMinnow", "FishTrout", "FishGolden" }, Eats = { "Fish", "Meals" } },
	Dog = { Group = "Home", Every = 1.9, Reach = 30, Power = 0.27, Attack = "Bite", Scale = 0.68, Fetch = 1.8, Color = rgb(201, 138, 75), Perk = "Brings you things lying on the ground", Loves = { "BreadLoaf", "FineKnightStew", "KnightStew" }, Eats = { "Meals", "Fish", "Fruit" } },
	Bunny = { Group = "Home", Every = 1.7, Reach = 26, Power = 0.19, Attack = "Bite", Scale = 0.55, Luck = 1, Color = rgb(217, 180, 140), Perk = "A lucky paw: rare mushrooms grow more often around you", Loves = { "Carrot", "DaisyFlower" }, Eats = { "Fruit" } },
	Hamster = { Group = "Home", Every = 1.6, Reach = 24, Power = 0.18, Attack = "Bite", Scale = 0.5, Ore = 0.08, Color = rgb(224, 162, 85), Perk = "8% chance for double ore", Loves = { "Sunflower", "Walnut" }, Eats = { "Fruit" } },

	Wolf = { Group = "Wild", Every = 1.7, Reach = 36, Power = 0.38, Attack = "Bite", Scale = 0.85, Color = rgb(109, 116, 128), Perk = "The strongest bite in the forest", Loves = { "FishPerch", "FishChar" }, Eats = { "Fish", "Meals" } },
	Fox = { Group = "Wild", Every = 1.5, Reach = 34, Power = 0.29, Attack = "Bite", Scale = 0.75, Speed = 1, Color = rgb(216, 102, 42), Perk = "You move faster", Loves = { "Blueberry", "Blackberry" }, Eats = { "Fruit", "Fish", "Meals" } },
	Marten = { Group = "Wild", Every = 1.2, Reach = 32, Power = 0.23, Attack = "Bite", Scale = 0.68, Ore = 0.12, Color = rgb(107, 70, 48), Perk = "12% chance for double ore", Loves = { "BeeHoney", "Cherry" }, Eats = { "Fruit", "Fish" } },
	Lynx = { Group = "Wild", Every = 1.9, Reach = 40, Power = 0.43, Attack = "Bite", Scale = 0.8, Color = rgb(201, 154, 102), Perk = "Jumps very far and hits hard", Loves = { "FishTrout", "FishPerch" }, Eats = { "Fish", "Meals" } },
	Owl = { Group = "Wild", Every = 2.2, Reach = 46, Power = 0.38, Attack = "Swoop", Scale = 0.6, Fly = 4.2, Light = 26, XP = 0.06, Color = rgb(138, 106, 76), Perk = "Lights up the dark and you learn 6% faster", Loves = { "Worm", "FishMinnow" }, Eats = { "Fish" } },
	Bear = { Group = "Wild", Every = 2.6, Reach = 30, Power = 0.56, Attack = "Bite", Scale = 1, Guard = 0.08, Color = rgb(110, 74, 49), Perk = "Takes 8% of the damage for you", Loves = { "BeeHoney", "FishChar" }, Eats = { "Fruit", "Fish", "Meals" } },
	PolarBear = { Group = "Wild", Every = 2.6, Reach = 30, Power = 0.54, Attack = "Bite", Scale = 1, Guard = 0.06, Warm = true, Color = rgb(233, 236, 238), Perk = "Keeps you warm in the cold and takes 6% of the damage for you", Loves = { "FishIcepike", "FishChar" }, Eats = { "Fish", "Meals" } },

	Horse = { Group = "Horse", Every = 2.8, Reach = 24, Power = 0.4, Attack = "Bite", Scale = 1.12, Health = 15, Color = rgb(138, 79, 44), Perk = "A friend with long legs. Gives you 15 health", Loves = { "Apple", "Carrot" }, Eats = { "Fruit" } },
	PaintHorse = { Group = "Horse", Every = 2.8, Reach = 24, Power = 0.4, Attack = "Bite", Scale = 1.12, Energy = 12, Color = rgb(232, 226, 214), Perk = "A friend with long legs. Gives you 12 energy", Loves = { "Apple", "Carrot" }, Eats = { "Fruit" } },

	Nightmare = { Group = "Fantasy", Every = 2.1, Reach = 40, Power = 0.6, Attack = "Fire", Scale = 1.15, Light = 20, Speed = 1, Color = rgb(255, 122, 42), Perk = "Throws fire, lights up the dark and makes you faster", Loves = { "Emberberry", "Apple" }, Eats = { "Fruit" } },
	FrostWolf = { Group = "Fantasy", Every = 1.6, Reach = 42, Power = 0.5, Attack = "Ice", Scale = 0.95, Slow = 2.5, Warm = true, Color = rgb(150, 210, 245), Perk = "Ice shards slow enemies down. Keeps you warm in the cold", Loves = { "Frostberry", "FishIcepike" }, Eats = { "Fish", "Meals", "Fruit" } },
	Dragon = { Group = "Fantasy", Every = 1.9, Reach = 50, Power = 0.68, Attack = "Fire", Scale = 0.85, Fly = 3.4, Light = 16, Color = rgb(226, 74, 50), Perk = "Spits fire at enemies from far away", Loves = { "Dragonfruit", "Emberberry" }, Eats = { "Fish", "Meals", "Fruit" } },
	Griffin = { Group = "Fantasy", Every = 2, Reach = 54, Power = 0.7, Attack = "Swoop", Scale = 0.85, Fly = 3.2, Speed = 1, Health = 15, Color = rgb(226, 184, 110), Perk = "Dives at enemies from the sky. You are faster and have 15 more health", Loves = { "FishKnightbass", "Grapes" }, Eats = { "Fish", "Meals" } },
	Phoenix = { Group = "Fantasy", Every = 1.8, Reach = 50, Power = 0.58, Attack = "Fire", Scale = 0.75, Fly = 3.8, Light = 30, Warm = true, XP = 0.1, Color = rgb(255, 150, 50), Perk = "Lights up the dark, keeps you warm and you learn 10% faster", Loves = { "Emberberry", "FireLily" }, Eats = { "Fruit", "Mushrooms" } },
	Stag = { Group = "Fantasy", Every = 1.9, Reach = 48, Power = 0.56, Attack = "Star", Scale = 0.95, Light = 22, Luck = 4, Color = rgb(176, 200, 255), Perk = "Rare mushrooms grow more often around you and it lights up the dark", Loves = { "Starberry", "Starfruit" }, Eats = { "Fruit", "Mushrooms" } },
	Mossback = { Group = "Fantasy", Every = 2.4, Reach = 40, Power = 0.62, Attack = "Spore", Scale = 0.9, Slow = 1.5, Guard = 0.12, Energy = 10, Color = rgb(143, 190, 96), Perk = "Takes 12% of the damage for you and gives you 10 energy", Loves = { "Moss", "WaterLily" }, Eats = { "Fruit", "Mushrooms" } },
}
Pets.Order = { "Chicken", "Squirrel", "Rat", "Hamster", "Bunny", "Cat", "Dog", "Boar", "Marten", "Fox", "Owl", "Wolf", "Lynx", "Bear", "PolarBear", "Horse", "PaintHorse", "Nightmare", "FrostWolf", "Mossback", "Stag", "Griffin", "Phoenix", "Dragon" }
for kind, info in pairs(Pets.List) do
	info.Mount = info.Group == "Horse" or kind == "Nightmare" -- jde na něm jezdit (Tack)
	info.Name, info.About, info.Model = Book.Name("Pet" .. kind), Book.Text("Pet" .. kind), Book.Get("Pet" .. kind).Image
end

-- Steps = kolik studů se vejcem je potřeba ujít, Odds = šance v procentech.
Pets.Eggs = {
	Forest = { Name = "Forest egg", Steps = 2600, Colors = { rgb(126, 178, 92), rgb(240, 230, 196) }, Odds = { { "Squirrel", 18 }, { "Chicken", 16 }, { "Rat", 14 }, { "Hamster", 13 }, { "Bunny", 13 }, { "Cat", 11 }, { "Dog", 10 }, { "Boar", 5 } } },
	Cave = { Name = "Cave egg", Steps = 4200, Colors = { rgb(112, 96, 140), rgb(190, 170, 220) }, Odds = { { "Rat", 26 }, { "Hamster", 22 }, { "Marten", 22 }, { "Owl", 18 }, { "Bear", 12 } } },
	Frost = { Name = "Frost egg", Steps = 5200, Colors = { rgb(150, 206, 236), rgb(240, 250, 255) }, Odds = { { "Fox", 32 }, { "Owl", 26 }, { "Wolf", 26 }, { "PolarBear", 16 } } },
	Star = { Name = "Star egg", Steps = 8000, Colors = { rgb(74, 70, 148), rgb(255, 226, 122) }, Odds = { { "Wolf", 28 }, { "Lynx", 28 }, { "Bear", 24 }, { "PolarBear", 20 } } },
}
Pets.EggOrder = { "Forest", "Cave", "Frost", "Star" }

-- Co může pet přidat hráči. Hodnoty platí pro level 20, nejlepší kvalitu a legendární raritu.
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

---------------------------------------------------------------- odkud je
-- Losuje ze seznamu { druh, šance v procentech }.
local function pick(odds, number)
	local target, kind = number * 100, nil
	for _, info in ipairs(odds) do
		target -= info[2]
		kind = info[1]
		if target < 0 then
			break
		end
	end
	return kind
end

-- Nový pet. random = funkce vracející 0 až 1, rarity = pevná rarita (jinak se losuje).
function Pets.New(kind, random, rarity)
	random = random or math.random
	rarity = rarity or Equipment.RollRarity(0, random())
	local left, stats = table.clone(STATS), {}
	for index = 1, COUNTS[rarity] do
		local id = table.remove(left, math.min(#left, math.floor(random() * #left) + 1))
		stats[index] = { id, math.floor((0.25 + random() * 0.75) * 100 + 0.5) / 100 }
	end
	return { Kind = kind, Rarity = rarity, Level = 1, XP = 0, Stats = stats, Food = 0.8, Love = 0.5 }
end

function Pets.Hatch(egg, random)
	return Pets.New(pick(Pets.Eggs[egg].Odds, random()), random)
end

-- Šance na jednotlivé rarity v procentech.
function Pets.RarityOdds()
	local total, list = 0, {}
	for _, rarity in ipairs(Equipment.Rarities) do
		total += rarity.Weight
	end
	for index, rarity in ipairs(Equipment.Rarities) do
		list[index] = { rarity.Name, rarity.Weight / total * 100 }
	end
	return list
end

-- Pet roll za Robux: všichni peti ze hry. Šance jsou přesné a obchod je ukazuje dřív, než hráč zaplatí.
Pets.Roll = {}
do
	local shares = { Home = 5.5, Wild = 4.8, Horse = 4.4, Fantasy = 2 } -- 8 × 5,5 + 7 × 4,8 + 2 × 4,4 + 7 × 2 = 100,4, chyba se dorovná níž
	local sum = 0
	for _, kind in ipairs(Pets.Order) do
		sum += shares[Pets.List[kind].Group]
	end
	shares.Home -= (sum - 100) / 8
	for _, kind in ipairs(Pets.Order) do
		table.insert(Pets.Roll, { kind, shares[Pets.List[kind].Group] })
	end
end
function Pets.RollAny(random)
	return Pets.New(pick(Pets.Roll, random()), random)
end

function Pets.Count(data)
	local count = 0
	for _ in pairs(data.Pets) do
		count += 1
	end
	return count
end

---------------------------------------------------------------- růst a staty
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
	return type(pet) == "table" and Pets.List[pet.Kind] ~= nil and type(pet.Level) == "number" and type(pet.XP) == "number" and type(pet.Stats) == "table" and Equipment.Rarities[pet.Rarity] ~= nil
end

-- Velikost peta: druh a s levelem kousek povyroste.
function Pets.ScaleOf(kind, level)
	return Pets.List[kind].Scale * (0.88 + 0.12 * (level - 1) / (Pets.MaxLevel - 1))
end

function Pets.RarityName(pet)
	return Equipment.Rarities[pet.Rarity].Name
end

function Pets.ValueOf(pet, stat)
	return Pets.Stats[stat[1]].Most * stat[2] * QUALITY[pet.Rarity] * (0.3 + 0.7 * (pet.Level - 1) / (Pets.MaxLevel - 1)) * Pets.MoodFactor(pet)
end

function Pets.Format(pet, stat)
	local info, value = Pets.Stats[stat[1]], Pets.ValueOf(pet, stat)
	if info.Percent then
		return string.format("+%.1f%%", value * 100)
	end
	return string.format(info.Decimals and "+%.1f" or "+%.0f", info.Decimals and value or math.max(1, value))
end

-- Jak velkou ránu pet dá, jako násobek hráčovy síly: druh, rarita, level a nálada.
function Pets.Power(pet)
	return Pets.List[pet.Kind].Power * Pets.Force[pet.Rarity] * (0.6 + 0.4 * pet.Level / Pets.MaxLevel) * Pets.MoodFactor(pet)
end

---------------------------------------------------------------- nálada
-- Food = jak je najedený, Love = jak moc se mu hráč věnuje. Ubývají, jen když je pet venku.
Pets.FoodSeconds, Pets.LoveSeconds = 45 * 60, 60 * 60
Pets.PatLove, Pets.PatSeconds = 0.12, 15
Pets.Moods = {
	{ Name = "Sad", From = 0, Color = rgb(150, 170, 200) },
	{ Name = "Calm", From = 0.3, Color = rgb(226, 214, 180) },
	{ Name = "Happy", From = 0.55, Color = rgb(140, 220, 120) },
	{ Name = "Overjoyed", From = 0.82, Color = rgb(255, 206, 90) },
}
function Pets.Mood(pet)
	return ((pet.Food or 0.7) + (pet.Love or 0.7)) / 2
end
-- Šťastný pet dává lepší staty i větší rány, smutný horší.
function Pets.MoodFactor(pet)
	return 0.75 + 0.45 * Pets.Mood(pet)
end
function Pets.MoodIndex(pet)
	local mood, best = Pets.Mood(pet), 1
	for index, info in ipairs(Pets.Moods) do
		if mood >= info.From then
			best = index
		end
	end
	return best
end
function Pets.Tire(pet, seconds)
	pet.Food = math.max(0, (pet.Food or 0.7) - seconds / Pets.FoodSeconds)
	pet.Love = math.max(0, (pet.Love or 0.7) - seconds / Pets.LoveSeconds)
end

-- Jak mu to chutná: 0 = nesní to, 1 = sní, 2 = miluje.
function Pets.Taste(kind, id)
	local info = Pets.List[kind]
	if not info or not Items.Get(id) then
		return 0
	elseif table.find(info.Loves, id) then
		return 2
	end
	-- Sliz nikdo nechce.
	return id ~= "RawSlime" and table.find(info.Eats, Items.Category(id)) and 1 or 0
end
-- Nakrmí peta. Vrací, jestli to snědl.
function Pets.Feed(pet, id)
	local taste = Pets.Taste(pet.Kind, id)
	if taste == 0 or (pet.Food or 0.7) >= 0.98 then
		return false
	end
	pet.Food = math.min(1, (pet.Food or 0.7) + (taste == 2 and 0.45 or 0.2))
	pet.Love = math.min(1, (pet.Love or 0.7) + (taste == 2 and 0.1 or 0.02))
	return true
end

---------------------------------------------------------------- kdo je venku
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

function Pets.Name(pet)
	return Pets.List[pet.Kind].Name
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

-- Peti z doby, kdy byli z koulí, se promění v nové druhy. Level jim zůstane.
local OLD = { Spiderling = "Marten", Bat = "Owl", FrostCub = "PolarBear", Dragonling = "Bear", MoonMoth = "Lynx" }
local SKINS = { Golden = "Stag", Candy = "FrostWolf", Ghost = "Dragon" }
function Pets.Migrate(data)
	for uid, pet in pairs(data.Pets or {}) do
		if type(pet) == "table" and not pet.Rarity then
			pet.Rarity = pet.Skin and 5 or ({ MoonMoth = 4, Dragonling = 3, FrostCub = 3, Bat = 2, Spiderling = 2 })[pet.Kind] or 1
			pet.Kind = SKINS[pet.Skin] or OLD[pet.Kind] or pet.Kind
			pet.Paid, pet.Skin = pet.Skin and true or nil, nil
			pet.Food, pet.Love = 0.8, 0.5
		end
		if not Pets.Valid(pet) then
			data.Pets[uid] = nil
		end
	end
	for index = #(data.PetsOut or {}), 1, -1 do
		if not data.Pets[data.PetsOut[index]] then
			table.remove(data.PetsOut, index)
		end
	end
end

return Pets
