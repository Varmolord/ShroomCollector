-- Lupiči z Mushroom Kingdomu: z čeho se skládá parta, co kradou a jak často přepadávají.
local Bandits = {}

Bandits.Zone = "Kingdom"
Bandits.Most = 4 -- part na celé mapě
Bandits.Near = { 95, 150 } -- jak daleko od hráče se parta objeví na cestě
Bandits.Forget = 260
Bandits.Every = { 45, 90 } -- po kolika sekundách přijde další
Bandits.Ambush = { Every = { 240, 420 }, Chance = 0.5, Distance = { 24, 34 } } -- přepadení ze zálohy
Bandits.CampAgain = 240 -- za jak dlouho se do tábora vrátí hlídka
Bandits.FleeSeconds = 24 -- jak dlouho s lupem utíká, potom zmizí v lese
Bandits.StealAgain = 14 -- kolik sekund má okradený hráč klid

-- Parta podle toho, jaký má hráč level: vedoucí jde první.
function Bandits.Gang(level, random)
	random = random or math.random
	local gang = { "Smuggler", "Bandit" }
	if random() < 0.55 then
		table.insert(gang, "BanditArcher")
	end
	if level >= 30 and random() < 0.5 then
		table.insert(gang, "Bandit")
	end
	return gang
end

-- Kolik mincí sebere: malý podíl, ale nikdy ne víc než strop podle levelu.
function Bandits.Coins(coins, level)
	return math.min(math.floor(coins * 0.05), 40 + level * 12)
end

-- Kolik kusů z hromádky odnese pašerák.
function Bandits.Pieces(count)
	return math.clamp(math.ceil(count * 0.25), 1, 3)
end

-- Kde v partě kdo jde: vedoucí vepředu, ostatní za ním do V.
function Bandits.Place(index)
	if index == 1 then
		return 0, 0
	end
	local row = math.floor(index / 2)
	return (index % 2 == 0 and -1 or 1) * 4 * row, 5 * row
end

Bandits.Shouts = {
	Ambush = { "Hands up, shroom head!", "Your coins or your cap!", "This road isn't free!" },
	See = { "Look, a full backpack!", "Get him!", "Easy money!" },
	Steal = { "Yoink!", "Thanks for the gift!", "Finders keepers!" },
	Flee = { "Run!", "You'll never catch me!" },
	Walk = { "My feet hurt...", "Boss, are we there yet?", "Keep your eyes open.", "I smell mushrooms." },
}

return Bandits
