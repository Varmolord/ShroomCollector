-- Výbava s náhodnými vlastnostmi: každý kus má raritu a staty, žádné dva nejsou stejné.
-- Uložený kus je { Base, Rarity, Level, Stats = { { id, kvalita 0 až 1, kolikrát vylepšeno } } }.
local Book = require(script.Parent:WaitForChild("Book"))
local Fishing = require(script.Parent:WaitForChild("Fishing"))
local Scrolls = require(script.Parent:WaitForChild("Scrolls"))
local Weapons = require(script.Parent:WaitForChild("Weapons"))

local Equipment = {}

Equipment.Max = 60 -- kolik kusů se hráči vejde do truhly
Equipment.MaxPlus = 5 -- kolikrát jde jeden stat vylepšit
Equipment.PlusStep = 0.12
Equipment.Kinds = { "Weapon", "Shield", "Gloves", "Boots", "Pack", "Charm", "Rod", "Pickaxe", "Axe" }
Equipment.KindNames = { Pickaxe = "Pickaxe", Axe = "Axe", Weapon = "Weapon", Shield = "Shield", Rod = "Fishing rod", Pack = "Backpack", Gloves = "Gloves", Boots = "Boots", Charm = "Charm" }

-- Weight = jak často padá, Low a High = v jakém rozmezí se losuje kvalita statu, Count = kolik statů, Price = násobek ceny,
-- Dust = kolik prachu dá rozebraný kus.
Equipment.Rarities = {
	{ Name = "Common", Weight = 560, Low = 0, High = 0.35, Count = 1, Price = 1, Dust = 1 },
	{ Name = "Uncommon", Weight = 260, Low = 0.12, High = 0.5, Count = 2, Price = 2.2, Dust = 2 },
	{ Name = "Rare", Weight = 115, Low = 0.28, High = 0.66, Count = 2, Price = 5, Dust = 5 },
	{ Name = "Epic", Weight = 48, Low = 0.42, High = 0.82, Count = 3, Price = 12, Dust = 12 },
	{ Name = "Legendary", Weight = 14, Low = 0.58, High = 0.94, Count = 4, Price = 30, Dust = 30 },
	{ Name = "Mythic", Weight = 3, Low = 0.78, High = 1, Count = 4, Price = 80, Dust = 80 },
}

-- Min a Max platí pro výbavu nejvyšší úrovně, slabší má jen část. Percent = ukazuje se v procentech.
-- Main = tenhle stat má daný druh výbavy vždycky.
Equipment.Stats = {
	Power = { Name = "Power", Word = "Brutal", Kinds = { Weapon = true }, Main = true, Min = 3, Max = 60, Text = "damage of every hit" },
	Haste = { Name = "Attack speed", Word = "Rapid", Kinds = { Weapon = true }, Min = 0.02, Max = 0.3, Percent = true, Text = "faster attacks" },
	Leech = { Name = "Life steal", Word = "Thirsty", Kinds = { Weapon = true }, Min = 0.005, Max = 0.08, Percent = true, Text = "heals you for a part of the damage" },
	Block = { Name = "Block", Word = "Solid", Kinds = { Shield = true }, Main = true, Min = 0.05, Max = 0.4, Percent = true, Text = "stops more damage while blocking" },
	Energy = { Name = "Energy", Word = "Tireless", Kinds = { Boots = true, Charm = true, Shield = true }, Min = 5, Max = 60, Text = "more energy for dodging and magic" },
	Dig = { Name = "Digging", Word = "Hard", Kinds = { Pickaxe = true }, Main = true, Min = 0.5, Max = 5, Decimals = 1, Text = "breaks rocks faster" },
	Chop = { Name = "Chopping", Word = "Keen", Kinds = { Axe = true }, Main = true, Min = 0.5, Max = 5, Decimals = 1, Text = "cuts trees faster" },
	Bounty = { Name = "Bounty", Word = "Plentiful", Kinds = { Pickaxe = true, Axe = true }, Min = 0.02, Max = 0.3, Percent = true, Text = "chance for double materials" },
	Control = { Name = "Control", Word = "Steady", Kinds = { Rod = true }, Min = 0.01, Max = 0.09, Percent = true, Text = "wider green zone" },
	Bite = { Name = "Bite speed", Word = "Quick", Kinds = { Rod = true }, Min = 0.05, Max = 0.7, Percent = true, Text = "fish bite sooner" },
	FishLuck = { Name = "Fish luck", Word = "Lucky", Kinds = { Rod = true }, Min = 0.05, Max = 1, Percent = true, Text = "more rare fish" },
	FishValue = { Name = "Fish value", Word = "Golden", Kinds = { Rod = true }, Min = 0.03, Max = 0.5, Percent = true, Text = "fish are worth more" },
	Space = { Name = "Space", Word = "Roomy", Kinds = { Pack = true }, Main = true, Min = 6, Max = 90, Text = "more room in the bag" },
	Damage = { Name = "Strength", Word = "Mighty", Kinds = { Gloves = true }, Main = true, Min = 1, Max = 16, Text = "damage of every hit" },
	Crit = { Name = "Critical hits", Word = "Sharp", Kinds = { Gloves = true, Charm = true, Weapon = true }, Min = 0.01, Max = 0.2, Percent = true, Text = "chance to hit twice as hard" },
	Speed = { Name = "Speed", Word = "Swift", Kinds = { Boots = true }, Main = true, Min = 0.6, Max = 5, Decimals = 1, Text = "walking and running" },
	Jump = { Name = "Jump", Word = "Springy", Kinds = { Boots = true }, Min = 0.05, Max = 0.6, Percent = true, Text = "higher jumps" },
	Health = { Name = "Health", Word = "Sturdy", Kinds = { Boots = true, Pack = true, Gloves = true, Shield = true }, Min = 5, Max = 90, Text = "more health" },
	Luck = { Name = "Luck", Word = "Charmed", Kinds = { Charm = true }, Main = true, Min = 0.5, Max = 8, Decimals = 1, Text = "rare mushrooms grow more often" },
	XP = { Name = "Wisdom", Word = "Wise", Kinds = { Charm = true, Gloves = true }, Min = 0.02, Max = 0.35, Percent = true, Text = "more XP from everything you pick" },
	Value = { Name = "Haggling", Word = "Gilded", Kinds = { Charm = true, Pack = true }, Min = 0.02, Max = 0.3, Percent = true, Text = "traders pay more" },
}
local STAT_ORDER = { "Dig", "Chop", "Bounty", "Power", "Haste", "Leech", "Block", "Energy", "Control", "Bite", "FishLuck", "FishValue", "Space", "Damage", "Crit", "Speed", "Jump", "Health", "Luck", "XP", "Value" }

Equipment.Bases = {
	Satchel = { Kind = "Pack", Level = 1, Icon = "PackSatchel" },
	TrailPack = { Kind = "Pack", Level = 4, Icon = "PackBasket" },
	LeafPack = { Kind = "Pack", Level = 7, Icon = "PackLeaf" },
	CanvasPack = { Kind = "Pack", Level = 10, Icon = "PackExplorer" },
	CapPack = { Kind = "Pack", Level = 16, Icon = "PackCap" },
	GrandPack = { Kind = "Pack", Level = 24, Icon = "PackRoyal" },
	GardenGloves = { Kind = "Gloves", Level = 1, Icon = "IconGlove", Tint = Color3.fromRGB(120, 176, 96) },
	BarkGloves = { Kind = "Gloves", Level = 10, Icon = "IconGlove", Tint = Color3.fromRGB(150, 100, 62) },
	KnightGloves = { Kind = "Gloves", Level = 24, Icon = "IconGlove", Tint = Color3.fromRGB(176, 190, 208) },
	MudBoots = { Kind = "Boots", Level = 1, Icon = "IconBoot", Tint = Color3.fromRGB(134, 98, 66) },
	TrailBoots = { Kind = "Boots", Level = 10, Icon = "IconBoot", Tint = Color3.fromRGB(64, 130, 122) },
	CloudBoots = { Kind = "Boots", Level = 24, Icon = "IconBoot", Tint = Color3.fromRGB(206, 222, 250) },
	CloverCharm = { Kind = "Charm", Level = 1, Icon = "IconClover" },
	AmberCharm = { Kind = "Charm", Level = 10, Icon = "IconClover", Tint = Color3.fromRGB(240, 160, 50) },
	WoodPickaxe = { Kind = "Pickaxe", Level = 1, Icon = "WoodPickaxe" },
	StonePickaxe = { Kind = "Pickaxe", Level = 8, Icon = "StonePickaxe" },
	MoonPickaxe = { Kind = "Pickaxe", Level = 22, Icon = "MoonPickaxe" },
	WoodAxe = { Kind = "Axe", Level = 1, Icon = "WoodAxe" },
	StoneAxe = { Kind = "Axe", Level = 8, Icon = "StoneAxe" },
	MoonAxe = { Kind = "Axe", Level = 22, Icon = "MoonAxe" },
	StarCharm = { Kind = "Charm", Level = 24, Icon = "IconStar" },
}
for _, rod in ipairs(Fishing.Rods) do
	Equipment.Bases[rod.Id] = { Kind = "Rod", Level = rod.Level, Icon = rod.Model }
end
for _, info in ipairs(Weapons.Bases) do
	Equipment.Bases[info[1]] = { Kind = info[2] == "Shield" and "Shield" or "Weapon", Type = info[2], Level = info[3], Icon = info[1] }
end
-- Jména uprostřed věty, třeba "Lucky bamboo rod".
local order = {}
for id, base in pairs(Equipment.Bases) do
	local item = Book.Get(id) or error("Catalog.json has no item " .. id)
	base.Name, base.Text, base.Price = Book.Lower(id), item.Text, item.Price
	table.insert(order, id)
end
table.sort(order, function(a, b)
	local first, second = Equipment.Bases[a], Equipment.Bases[b]
	if first.Kind ~= second.Kind then
		return first.Kind < second.Kind
	end
	if first.Level ~= second.Level then
		return first.Level < second.Level
	end
	return a < b
end)
Equipment.Order = order

---------------------------------------------------------------- losování
local PICK = { "Weapon", "Weapon", "Weapon", "Shield", "Gloves", "Boots", "Pack", "Charm", "Rod", "Pickaxe", "Axe" }

-- luck 0 = obyčejné šance, každý bod luck zvedá vzácnější rarity. least = nejnižší rarita, která smí padnout.
function Equipment.RollRarity(luck, random, least)
	local total, weights = 0, {}
	for index, rarity in ipairs(Equipment.Rarities) do
		weights[index] = index >= (least or 1) and rarity.Weight * (1 + (luck or 0) * 0.3 * (index - 1)) or 0
		total += weights[index]
	end
	local target = random * total
	for index, weight in ipairs(weights) do
		target -= weight
		if target <= 0 and weight > 0 then
			return index
		end
	end
	return #Equipment.Rarities
end

-- Které základy může hráč na daném levelu najít: z každého druhu ty dva nejlepší, na které má.
function Equipment.Pool(level, kind)
	local result = {}
	for _, wanted in ipairs(Equipment.Kinds) do
		if not kind or kind == wanted then
			local open = {}
			for _, id in ipairs(order) do
				if Equipment.Bases[id].Kind == wanted and Equipment.Bases[id].Level <= level then
					table.insert(open, id)
				end
			end
			-- Zbraní je šest druhů, z každého se nabízí ty dva nejlepší.
			local kept = {}
			for index = #open, 1, -1 do
				local group = Equipment.Bases[open[index]].Type or wanted
				kept[group] = (kept[group] or 0) + 1
				if kept[group] <= 2 then
					table.insert(result, open[index])
				end
			end
		end
	end
	return result
end

-- info = { Level, Luck, Kind, Least, Rarity, Base }. random = funkce vracející 0 až 1.
function Equipment.Roll(info, random)
	random = random or math.random
	local level = math.max(1, info.Level or 1)
	local id = info.Base
	if not id then
		-- Nejdřív se losuje druh, ať zbraně kvůli svému počtu nepřeváží nad vším ostatním.
		local kind = info.Kind or PICK[math.min(#PICK, math.floor(random() * #PICK) + 1)]
		local pool = Equipment.Pool(level, kind)
		id = pool[math.min(#pool, math.floor(random() * #pool) + 1)]
	end
	local base = Equipment.Bases[id]
	local index = info.Rarity or Equipment.RollRarity(info.Luck, random(), info.Least)
	local rarity = Equipment.Rarities[index]
	local options, stats = {}, {}
	for _, stat in ipairs(STAT_ORDER) do
		if Equipment.Stats[stat].Kinds[base.Kind] then
			table.insert(options, stat)
		end
	end
	local function quality()
		return math.floor((rarity.Low + (rarity.High - rarity.Low) * random()) * 1000 + 0.5) / 1000
	end
	for place = #options, 1, -1 do
		if Equipment.Stats[options[place]].Main then
			table.insert(stats, { table.remove(options, place), quality(), 0 })
		end
	end
	while #stats < rarity.Count and #options > 0 do
		table.insert(stats, { table.remove(options, math.min(#options, math.floor(random() * #options) + 1)), quality(), 0 })
	end
	return { Base = id, Rarity = index, Level = math.max(base.Level, math.min(level, base.Level + 12)), Stats = stats }
end

---------------------------------------------------------------- vlastnosti
-- Výbava nízké úrovně umí jen část toho, co ta nejlepší.
function Equipment.Power(item)
	return 0.3 + 0.7 * math.clamp((item.Level - 1) / 34, 0, 1)
end

function Equipment.ValueOf(item, stat)
	local info = Equipment.Stats[stat[1]]
	local quality = stat[2] + stat[3] * Equipment.PlusStep
	return (info.Min + (info.Max - info.Min) * quality) * Equipment.Power(item)
end

-- Kolik dává jedna vlastnost kouzla ze svitku (viz Scrolls). Záporná ubírá.
function Equipment.MagicValue(item, magic, gain)
	local info = Equipment.Stats[gain[1]]
	return (info.Max - info.Min) * Scrolls.Share(magic, gain) * Equipment.Power(item)
end
function Equipment.MagicText(item, magic, gain)
	local info, value = Equipment.Stats[gain[1]], Equipment.MagicValue(item, magic, gain)
	local size, sign = math.abs(value), value < 0 and "-" or "+"
	if info.Percent then
		return sign .. string.format(size < 0.1 and "%.1f" or "%.0f", size * 100) .. "%"
	elseif info.Decimals then
		return sign .. string.format("%.1f", size)
	end
	return sign .. math.max(size > 0.05 and 1 or 0, math.floor(size + 0.5))
end

function Equipment.Format(item, stat)
	local info, value = Equipment.Stats[stat[1]], Equipment.ValueOf(item, stat)
	if info.Percent then
		return "+" .. string.format(value < 0.1 and "%.1f" or "%.0f", value * 100) .. "%"
	elseif info.Decimals then
		return "+" .. string.format("%.1f", value)
	end
	return "+" .. math.max(1, math.floor(value + 0.5))
end

-- Jméno podle nejlepšího statu, třeba "Lucky bamboo rod". Vzácné kusy mají přívlastky dva.
function Equipment.Name(item)
	local base = Equipment.Bases[item.Base]
	local best = table.clone(item.Stats)
	table.sort(best, function(a, b)
		if a[2] ~= b[2] then
			return a[2] > b[2]
		end
		return a[1] < b[1]
	end)
	if item.Rarity == 1 then
		return base.Name:sub(1, 1):upper() .. base.Name:sub(2)
	end
	local name = Equipment.Stats[best[1][1]].Word
	if item.Rarity >= 5 and best[2] then
		name ..= " and " .. Equipment.Stats[best[2][1]].Word:lower()
	end
	return name .. " " .. base.Name
end

-- Cena, za kterou kus jde zhruba koupit.
function Equipment.Worth(item)
	local sum = 0
	for _, stat in ipairs(item.Stats) do
		sum += stat[2] + stat[3] * Equipment.PlusStep
	end
	for _, magic in ipairs(item.Magic or {}) do
		sum += magic.Tier * 0.25 * #item.Stats
	end
	-- Cena základu platí pro jeho nejnižší level, s levelem roste.
	local base = Equipment.Bases[item.Base]
	local plain = base.Kind == "Rod" and 170 * (1 + item.Level * 0.42) or base.Price * (1 + item.Level * 0.42) / (1 + base.Level * 0.42)
	local price = plain * Equipment.Rarities[item.Rarity].Price * (0.75 + 0.5 * sum / math.max(1, #item.Stats))
	return math.max(10, math.floor(price / 10 + 0.5) * 10)
end

function Equipment.Dust(item)
	local plus = 0
	for _, stat in ipairs(item.Stats) do
		plus += stat[3]
	end
	return Equipment.Rarities[item.Rarity].Dust + plus
end

-- Cena dalšího vylepšení statu: mince a prach, nebo nil, když je na maximu.
function Equipment.EnchantCost(item, stat)
	if stat[3] >= Equipment.MaxPlus then
		return nil
	end
	local coins = 90 * (1 + item.Level * 0.45) * item.Rarity ^ 1.4 * (1 + stat[3]) ^ 1.5
	return math.floor(coins / 10 + 0.5) * 10, math.ceil(item.Rarity * 1.5 * (1 + stat[3]))
end

---------------------------------------------------------------- co má hráč na sobě
-- data = data hráče nebo jejich přehled u klienta (Gears a Worn).
function Equipment.Worn(data, kind)
	local uid = data and data.Worn and data.Worn[kind]
	return uid and data.Gears and data.Gears[uid] or nil, uid
end

-- Kolik stojí batoh u Nettie.
function Equipment.PackCost(base)
	return Equipment.Bases[base].Price * 3
end

-- Kolik místa přidá jeden batoh.
function Equipment.Space(item)
	local sum = 0
	for _, stat in ipairs(item.Stats) do
		if stat[1] == "Space" then
			sum += Equipment.ValueOf(item, stat)
		end
	end
	for _, magic in ipairs(item.Magic or {}) do
		for _, gain in ipairs(magic.Gains) do
			sum += gain[1] == "Space" and Equipment.MagicValue(item, magic, gain) or 0
		end
	end
	return math.floor(sum + 0.5)
end

-- Má hráč zbraň v ruce? data.Hand = "Weapon" (nebo nic), "Fist", "Rod" nebo druh kamínku.
function Equipment.Drawn(data)
	return (data and data.Hand or "Weapon") == "Weapon"
end

-- Součet statu ze všeho, co má hráč nasazené.
function Equipment.Stat(data, id)
	local sum = 0
	for _, kind in ipairs(Equipment.Kinds) do
		-- Zbraň pomáhá, jen když ji hráč drží.
		local item = (kind ~= "Weapon" or Equipment.Drawn(data)) and Equipment.Worn(data, kind) or nil
		for _, stat in ipairs(item and item.Stats or {}) do
			if stat[1] == id then
				sum += Equipment.ValueOf(item, stat)
			end
		end
		for _, magic in ipairs(item and item.Magic or {}) do
			for _, gain in ipairs(magic.Gains) do
				sum += gain[1] == id and Equipment.MagicValue(item, magic, gain) or 0
			end
		end
	end
	-- Háčky ve svitcích můžou stat srazit, ale nejvýš o polovinu toho, co umí nejlepší kus.
	local info = Equipment.Stats[id]
	return math.max(sum, info and -info.Max * 0.5 or sum)
end

-- Čím hráč bojuje: druh zbraně, kterou drží (viz Weapons), nebo pěsti. Štít funguje jen k meči.
function Equipment.Fighting(data)
	local item = Equipment.Drawn(data) and Equipment.Worn(data, "Weapon") or nil
	local base = item and Equipment.Bases[item.Base]
	local kind = base and base.Type or "Fist"
	return kind, item, kind == "Sword" and Equipment.Worn(data, "Shield") or nil
end

-- Prut v ruce i se staty, ve tvaru, jaký čeká Fishing. Bez prutu nil.
function Equipment.Rod(data)
	local item = Equipment.Worn(data, "Rod")
	local base = item and Fishing.GetRod(item.Base)
	if not base then
		return nil
	end
	return {
		Id = base.Id,
		Model = base.Model,
		Name = Equipment.Name(item),
		Level = base.Level,
		Rarity = item.Rarity,
		Control = base.Control + Equipment.Stat(data, "Control"),
		Speed = base.Speed * (1 + Equipment.Stat(data, "Bite")),
		Luck = base.Luck + Equipment.Stat(data, "FishLuck"),
		Value = 1 + Equipment.Stat(data, "FishValue"),
	}
end

-- Kontrola uloženého nebo cizího kusu, aby poškozená data hru nepoložila.
function Equipment.Valid(item)
	if type(item) ~= "table" or not Equipment.Bases[item.Base] or not Equipment.Rarities[item.Rarity] or type(item.Level) ~= "number" or type(item.Stats) ~= "table" or #item.Stats == 0 then
		return false
	end
	for _, stat in ipairs(item.Stats) do
		if not Equipment.Stats[stat[1]] or type(stat[2]) ~= "number" or type(stat[3]) ~= "number" then
			return false
		end
	end
	if item.Magic ~= nil then
		if type(item.Magic) ~= "table" or #item.Magic > Scrolls.Most then
			return false
		end
		for _, magic in ipairs(item.Magic) do
			if not Scrolls.Valid(magic) then
				return false
			end
			for _, gain in ipairs(magic.Gains) do
				if not Equipment.Stats[gain[1]] then
					return false
				end
			end
		end
	end
	return true
end

return Equipment
