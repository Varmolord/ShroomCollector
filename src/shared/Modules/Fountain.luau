-- Kašna na náměstí: kolik štěstí je za kolik mincí, kde na dně mince leží a kudy teče voda.
-- Rozměry odpovídají modelu Fountain (assets/source/town.js), střed kašny je v počátku.
local Fountain = {}

Fountain.Least, Fountain.Most = 1, 1000000 -- nejmenší a největší hod
local FIRST = 25 -- od kolika mincí je štěstí jisté
Fountain.Chance = 0.12 -- u menšího hodu se přání splní jen občas
Fountain.Linger = 12 -- po kolika sekundách u kašny se nabídne větší hod
Fountain.MostLuck, Fountain.MostMinutes = 25, 5
Fountain.Shown = 240 -- kolik mincí se na dně nejvýš ukáže, pak ubývají ty nejstarší
Fountain.Near = 17 -- jak blízko musí hráč stát (od středu)
Fountain.Fly = 1.15 -- jak dlouho mince letí
Fountain.Throw = 0.95 -- za jak dlouho po povelu ji ruka pustí

local FLOOR, WATER = 1.05, 2.6 -- výška dna a hladiny
local BOWL_A, BOWL_B = 7.74, 9.9 -- okraje mís, přes které voda přepadá

-- Za kolik mincí je na daném levelu plné štěstí.
function Fountain.Full(level)
	return math.floor((1000 + (level - 1) * 450) / 50 + 0.5) * 50
end

-- Kolik procent štěstí a kolik sekund za hozené mince. Každá další mince přidá o něco méně.
-- roll = náhoda 0 až 1 pro malé hody. Hráči se předem neříká, co za to bude.
function Fountain.Luck(coins, level, roll)
	if coins < FIRST then
		if coins < 1 or (roll or 1) > Fountain.Chance + coins * 0.01 then
			return 0, 0
		end
		coins = FIRST
	end
	local share = math.clamp(math.log(coins / FIRST) / math.log(Fountain.Full(level) / FIRST), 0, 1)
	local percent = math.floor(3 + (Fountain.MostLuck - 3) * share + 0.5)
	local seconds = math.floor((60 + (Fountain.MostMinutes * 60 - 60) * share) / 15 + 0.5) * 15
	return percent, seconds
end

-- Číslo ze zprávy od klienta. Nil = nesmysl.
function Fountain.Clean(coins)
	if type(coins) ~= "number" or coins ~= coins or coins < Fountain.Least or coins > Fountain.Most then
		return nil
	end
	return math.floor(coins)
end

-- Kolik mincí po hodu přibude na dně.
function Fountain.Pieces(coins)
	return math.clamp(math.floor(math.log(math.max(coins, 10) / 10) / math.log(2) + 0.5), 1, 14)
end

-- Náhodné místo na dně: mezi sloupem a stěnou. Mince leží trochu nakřivo, u sloupu i na sobě.
function Fountain.Spot(random)
	local angle, reach = random() * math.pi * 2, math.sqrt(2.7 ^ 2 + random() * (6.6 ^ 2 - 2.7 ^ 2))
	return CFrame.new(math.cos(angle) * reach, FLOOR + 0.06 + random() * 0.16, math.sin(angle) * reach) * CFrame.Angles((random() - 0.5) * 0.5, random() * 6.28, (random() - 0.5) * 0.5)
end

-- Oblouk hozené mince, t = 0 až 1.
function Fountain.Arc(from, to, t)
	local high = math.max(from.Y, to.Y) + 4.5
	local lift = high - (from.Y + to.Y) / 2
	return from:Lerp(to, t) + Vector3.new(0, 4 * lift * t * (1 - t), 0)
end

---------------------------------------------------------------- tekoucí voda
-- Proud = odkud teče, jak rychle a kam dopadne. Kapky v něm plynule putují, takže je vidět, že teče.
local GRAVITY = 22
local streams = {}
-- lift = rychlost vzhůru (voda vyvěrající z vázy a z lvích hlav stoupá, než začne padat).
local function stream(radius, from, to, angle, speed, width, lift)
	lift = lift or 0
	table.insert(streams, { Angle = angle, Radius = radius, From = from, To = to, Speed = speed, Lift = lift, Time = (lift + math.sqrt(lift * lift + 2 * GRAVITY * (from - to))) / GRAVITY, Width = width })
end
for index = 0, 11 do
	stream(4.1, BOWL_A, WATER, (index + 0.5) * math.pi / 6, 1.3, 0.3)
end
for index = 0, 7 do
	stream(2.12, BOWL_B, 7.56, index * math.pi / 4, 1, 0.22)
end
for index = 0, 3 do
	stream(2, 4.08, WATER, index * math.pi / 2, 6, 0.2, 1)
end
for index = 0, 5 do
	stream(0.12, 11.2, 9.78, (index + 0.5) * math.pi / 3, 1.45, 0.17, 5.4)
end
Fountain.Streams = streams
Fountain.Beads = 12 -- na kolik kousků je jeden proud rozdělený
Fountain.Rings = 2 -- kolik kruhů se najednou šíří od místa dopadu

-- Jeden kousek proudu v čase t. Vrací polohu (vůči středu kašny), velikost a jak daleko už je (0 až 1).
function Fountain.Bead(info, index, t)
	local share = (t / info.Time / 1.3 + index / Fountain.Beads) % 1
	local time = share * info.Time
	local fall = GRAVITY * time - info.Lift
	local direction = Vector3.new(math.sin(info.Angle), 0, math.cos(info.Angle))
	local place = direction * (info.Radius + info.Speed * time) + Vector3.new(0, info.From + info.Lift * time - GRAVITY * time * time / 2, 0)
	local length = math.max(0.3, math.sqrt(info.Speed ^ 2 + fall ^ 2) * info.Time / Fountain.Beads * 1.5)
	-- Jak proud zrychluje, tenčí se a trochu se vlní.
	local thick = info.Width * (1.15 - 0.45 * share) * (1 + 0.28 * math.sin(t * 9 + index * 2.3 + info.Angle * 5))
	local way = direction * info.Speed + Vector3.new(0, -fall - 0.01, 0)
	return CFrame.lookAt(place, place + way, direction + Vector3.new(0, 0.01, 0)), Vector3.new(thick * 1.5, thick * 0.8, length), share
end

-- Kde proud dopadá.
function Fountain.Foot(info)
	local reach = info.Radius + info.Speed * info.Time
	return Vector3.new(math.sin(info.Angle) * reach, info.To, math.cos(info.Angle) * reach)
end

-- Kruh na hladině: poloměr a průhlednost v čase t.
function Fountain.Ring(index, t)
	local life = (t * 0.9 + index / Fountain.Rings) % 1
	return 0.3 + life * 1.5, 0.35 + 0.65 * life
end

return Fountain
