-- Svitky a knihy kouzel pro Velvet. Každý nalezený kus je jiný: kouzlo, síla i to, jestli v něm není háček, se losují.
-- Nalezený svitek: { Id, Tier, Gains = { { stat, díl } } }. Díl je část rozsahu statu z Equipment, záporný stat ubírá.
-- Na výbavu se vejdou nejvýš tři kouzla (item.Magic), tam mají navíc Plus = kolikrát je Velvet za čarovný prach zesílila.
local Scrolls = {}

local rgb = Color3.fromRGB

Scrolls.Most = 3 -- kouzel na jednom kusu
Scrolls.Carry = 40 -- kolik svitků hráč unese
Scrolls.MaxPlus = 3
Scrolls.PlusStep = 0.3 -- o kolik jedno zesílení zvedne dobré vlastnosti
Scrolls.PlusHeal = 0.3 -- a o kolik zmírní špatné

-- Low a High = jaký díl statu dává dobrá vlastnost, Bad = jak velký háček, Flaw = jak často tam nějaký je.
Scrolls.Tiers = {
	{ Name = "scroll", Icon = "IconScroll", Weight = 66, Low = 0.1, High = 0.26, Bad = { 0.05, 0.14 }, Flaw = 0.35, Dust = 6, Coins = 120 },
	{ Name = "sealed scroll", Icon = "IconScrollSeal", Weight = 27, Low = 0.22, High = 0.46, Bad = { 0.08, 0.22 }, Flaw = 0.45, Dust = 16, Coins = 400 },
	{ Name = "spellbook", Icon = "IconSpellbook", Weight = 7, Low = 0.42, High = 0.8, Bad = { 0.14, 0.36 }, Flaw = 0.55, Dust = 40, Coins = 1400 },
}

-- Good = co dává (první vždycky, druhé jen někdy), Bad = z čeho se losuje háček. Kinds = na jakou výbavu jde.
Scrolls.List = {
	{ Id = "Fury", Name = "Fury", Color = rgb(226, 84, 60), Kinds = { "Weapon" }, Good = { "Power", "Crit" }, Bad = { "Haste", "Health" } },
	{ Id = "Gale", Name = "Gale", Color = rgb(120, 206, 196), Kinds = { "Weapon" }, Good = { "Haste", "Speed" }, Bad = { "Power", "Health" } },
	{ Id = "Thirst", Name = "Thirst", Color = rgb(178, 40, 70), Kinds = { "Weapon" }, Good = { "Leech", "Power" }, Bad = { "Health", "Energy" } },
	{ Id = "Bulwark", Name = "Bulwark", Color = rgb(112, 132, 160), Kinds = { "Shield" }, Good = { "Block", "Health" }, Bad = { "Speed", "Energy" } },
	{ Id = "Feather", Name = "Feather", Color = rgb(206, 222, 250), Kinds = { "Boots" }, Good = { "Jump", "Speed" }, Bad = { "Health", "Energy" } },
	{ Id = "Wanderer", Name = "Wanderer", Color = rgb(110, 176, 92), Kinds = { "Boots", "Pack" }, Good = { "Speed", "Energy" }, Bad = { "Health", "Value" } },
	{ Id = "Stone", Name = "Stone", Color = rgb(150, 140, 126), Kinds = { "Gloves", "Boots", "Pack", "Shield" }, Good = { "Health", "Block" }, Bad = { "Speed", "Jump" } },
	{ Id = "Hoard", Name = "Hoard", Color = rgb(196, 142, 70), Kinds = { "Pack" }, Good = { "Space", "Value" }, Bad = { "Speed", "Energy" } },
	{ Id = "Claw", Name = "Claw", Color = rgb(232, 150, 60), Kinds = { "Gloves" }, Good = { "Damage", "Crit" }, Bad = { "Health", "XP" } },
	{ Id = "Clover", Name = "Clover", Color = rgb(92, 191, 70), Kinds = { "Charm" }, Good = { "Luck", "XP" }, Bad = { "Value", "Health" } },
	{ Id = "Owl", Name = "Owl", Color = rgb(132, 110, 200), Kinds = { "Charm", "Gloves" }, Good = { "XP", "Energy" }, Bad = { "Value", "Damage" } },
	{ Id = "Gilt", Name = "Gilt", Color = rgb(255, 198, 46), Kinds = { "Charm", "Pack" }, Good = { "Value", "Luck" }, Bad = { "XP", "Speed" } },
	{ Id = "Tide", Name = "Tide", Color = rgb(70, 150, 214), Kinds = { "Rod" }, Good = { "FishLuck", "Bite" }, Bad = { "Control", "FishValue" } },
	{ Id = "Pearl", Name = "Pearl", Color = rgb(236, 214, 226), Kinds = { "Rod" }, Good = { "FishValue", "Control" }, Bad = { "Bite", "FishLuck" } },
	{ Id = "Vein", Name = "Vein", Color = rgb(190, 120, 84), Kinds = { "Pickaxe" }, Good = { "Dig", "Bounty" }, Bad = { "Energy", "Speed" } },
	{ Id = "Sap", Name = "Sap", Color = rgb(154, 176, 72), Kinds = { "Axe" }, Good = { "Chop", "Bounty" }, Bad = { "Energy", "Speed" } },
}
local byId = {}
for _, info in ipairs(Scrolls.List) do
	byId[info.Id] = info
	info.Fits = {}
	for _, kind in ipairs(info.Kinds) do
		info.Fits[kind] = true
	end
end
function Scrolls.Get(id)
	return byId[id]
end

-- "Sealed scroll of Fury"
function Scrolls.Name(scroll)
	local name = Scrolls.Tiers[scroll.Tier].Name .. " of " .. byId[scroll.Id].Name
	return name:sub(1, 1):upper() .. name:sub(2)
end

-- luck zvedá šanci na lepší druh svitku (0 = obyčejné místo, 3 = vzácná truhla).
function Scrolls.Roll(luck, random)
	random = random or math.random
	local total, weights = 0, {}
	for index, tier in ipairs(Scrolls.Tiers) do
		weights[index] = tier.Weight * (1 + (luck or 0) * 0.5 * (index - 1))
		total += weights[index]
	end
	local target, tier = random() * total, 1
	for index, weight in ipairs(weights) do
		target -= weight
		if target <= 0 then
			tier = index
			break
		end
	end
	local info = Scrolls.List[math.min(#Scrolls.List, math.floor(random() * #Scrolls.List) + 1)]
	local rule = Scrolls.Tiers[tier]
	local function share(low, high)
		return math.floor((low + (high - low) * random()) * 1000 + 0.5) / 1000
	end
	local gains = { { info.Good[1], share(rule.Low, rule.High) } }
	if random() < 0.25 + tier * 0.15 then
		table.insert(gains, { info.Good[2], share(rule.Low * 0.6, rule.High * 0.7) })
	end
	if random() < rule.Flaw then
		table.insert(gains, { info.Bad[random() < 0.5 and 1 or 2], -share(rule.Bad[1], rule.Bad[2]) })
	end
	return { Id = info.Id, Tier = tier, Gains = gains }
end

-- Díl statu i se zesílením.
function Scrolls.Share(magic, gain)
	local plus = magic.Plus or 0
	return gain[2] > 0 and gain[2] * (1 + plus * Scrolls.PlusStep) or gain[2] * math.max(0, 1 - plus * Scrolls.PlusHeal)
end

-- Co stojí napsání kouzla na výbavu a co jeho zesílení (to jen prach). Nil = víc to nejde.
function Scrolls.WriteCost(scroll)
	local rule = Scrolls.Tiers[scroll.Tier]
	return rule.Coins, rule.Dust
end
function Scrolls.PlusCost(magic)
	local plus = magic.Plus or 0
	return plus < Scrolls.MaxPlus and math.ceil(Scrolls.Tiers[magic.Tier].Dust * (1.5 + plus * 1.5)) or nil
end

-- Jde kouzlo na tenhle druh výbavy? Stejné kouzlo dvakrát na jednom kusu být nesmí. Vrací nil, nebo proč ne.
function Scrolls.Problem(item, kind, scroll)
	if not byId[scroll.Id].Fits[kind] then
		return "It does not fit this piece"
	end
	for _, magic in ipairs(item.Magic or {}) do
		if magic.Id == scroll.Id then
			return "This piece already has " .. byId[scroll.Id].Name
		end
	end
	if #(item.Magic or {}) >= Scrolls.Most then
		return "This piece already has " .. Scrolls.Most .. " spells"
	end
	return nil
end

function Scrolls.Valid(scroll)
	if type(scroll) ~= "table" or not byId[scroll.Id] or not Scrolls.Tiers[scroll.Tier] or type(scroll.Gains) ~= "table" or #scroll.Gains == 0 or type(scroll.Plus or 0) ~= "number" then
		return false
	end
	for _, gain in ipairs(scroll.Gains) do
		if type(gain[1]) ~= "string" or type(gain[2]) ~= "number" then
			return false
		end
	end
	return true
end

return Scrolls
