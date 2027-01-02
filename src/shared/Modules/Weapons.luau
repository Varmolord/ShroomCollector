-- Zbraně a pravidla souboje. O zásazích rozhoduje server (CombatService), pohyby a střely kreslí klient (Ui/Fight).
local Weapons = {}

-- Every = kolik sekund trvá jeden útok, Windup = za jak dlouho rána dopadne, Range = dosah, Arc = polovina úhlu ve stupních,
-- Targets = kolik nepřátel najednou, Power = násobek síly, Steps = násobky jednotlivých ran v sérii, Push = jak daleko odhodí.
-- Speed = rychlost střely, Blast = poloměr výbuchu, Energy = kolik energie útok stojí, Charge = za jak dlouho je luk natažený.
-- Tire = kolik energie ubere máchnutí v plné síle. Unavený hráč bojuje dál, ale jen s poloviční silou.
-- Ready = za jak dlouho po ráně má zbraň zase plnou sílu (meč, kopí). Kdo kliká rychleji, dává jen slabé rány, které ale skoro neunaví.
-- Near = dostřel nenataženého luku, s natažením roste až na Range. Mana = kolik many stojí výstřel z hole (energii nebere).
-- Quake = rána otřese zemí, Stun = na kolik sekund omráčí.
Weapons.Kinds = {
	Fist = { Name = "Fists", Tire = 1, Every = 0.55, Windup = 0.16, Range = 6, Arc = 55, Targets = 1, Power = 0.5, Steps = { 1, 1 }, Push = 1 },
	Sword = { Name = "Sword", Tire = 3, Every = 0.26, Ready = 0.95, Weak = 0.1, Windup = 0.15, Range = 9, Arc = 75, Targets = 3, Power = 1.9, Steps = { 1, 1, 1.35 }, Push = 2.5, Text = "Wait for the full swing. Fast clicking only scratches" },
	Daggers = { Name = "Daggers", Tire = 0.5, Every = 0.25, Windup = 0.07, Range = 7.5, Arc = 65, Targets = 1, Power = 0.52, Steps = { 1, 1, 1, 1, 1.9 }, Push = 0.4, Text = "A storm of small cuts that hardly tires you" },
	Hammer = { Name = "Hammer", Tire = 12, Every = 2.1, Windup = 0.62, Range = 11, Arc = 140, Targets = 10, Power = 5.2, Steps = { 1 }, Push = 13, Quake = true, Stun = 0.7, Text = "One huge blow. It costs a lot of energy and you have to catch your breath" },
	Spear = { Name = "Spear", Tire = 3.5, Every = 0.3, Ready = 1, Weak = 0.1, Windup = 0.2, Range = 14, Arc = 20, Targets = 4, Power = 1.9, Steps = { 1, 1.2 }, Push = 3, Text = "Long reach. A full thrust pierces everybody in a line" },
	Bow = { Name = "Bow", Tire = 4, Every = 0.4, Windup = 0.05, Near = 16, Range = 120, Arc = 0, Targets = 1, Power = 3.1, Steps = { 1 }, Push = 4, Speed = 135, Charge = 1.4, Weakest = 0.15, Text = "Hold to draw. The longer you pull, the farther and harder it flies" },
	Knife = { Name = "Thrown knife", Every = 1, Windup = 0, Range = 40, Arc = 0, Targets = 1, Power = 1, Steps = { 1 }, Push = 1, Speed = 110 }, -- jen kouzlo, v ruce nebývá
	Staff = { Name = "Staff", Every = 1, Windup = 0.3, Range = 65, Arc = 0, Targets = 8, Power = 1.6, Steps = { 1 }, Push = 3, Speed = 62, Blast = 8, Mana = 8, Text = "Magic that explodes. Costs mana" },
}
Weapons.Order = { "Sword", "Daggers", "Hammer", "Spear", "Bow", "Staff" }

Weapons.Energy = { Most = 100, Dodge = 14 }
Weapons.Dodge = { Every = 0.8, Safe = 0.38, Seconds = 0.24, Speed = 74 }
Weapons.Block = { Base = 0.5, Most = 0.92, Slow = 0.5, Energy = 6 } -- Energy = kolik stojí každá vykrytá rána
Weapons.CritMultiplier = 2

-- Základy zbraní a štítů: { id, druh, level }.
Weapons.Bases = {
	{ "WoodSword", "Sword", 1 }, { "ThornSword", "Sword", 10 }, { "MoonSword", "Sword", 24 },
	{ "RustyDaggers", "Daggers", 1 }, { "FangDaggers", "Daggers", 10 }, { "MoonDaggers", "Daggers", 24 },
	{ "WoodHammer", "Hammer", 1 }, { "StoneHammer", "Hammer", 10 }, { "StarHammer", "Hammer", 24 },
	{ "WoodSpear", "Spear", 1 }, { "FangSpear", "Spear", 10 }, { "RoyalSpear", "Spear", 24 },
	{ "TwigBow", "Bow", 1 }, { "HunterBow", "Bow", 10 }, { "MoonBow", "Bow", 24 },
	{ "SporeStaff", "Staff", 1 }, { "CrystalStaff", "Staff", 10 }, { "CometStaff", "Staff", 24 },
	{ "LidShield", "Shield", 1 }, { "OakShield", "Shield", 10 }, { "KnightShield", "Shield", 24 },
}

-- Jak moc se v souboji projeví rozdíl levelů: kdo je níž, dává menší rány.
function Weapons.Gap(attacker, defender)
	return math.clamp(1 + (attacker - defender) * 0.05, 0.4, 1.3)
end

-- Síla rány bez násobků zbraně. power = součet statů Power a Damage.
function Weapons.Strength(level, power)
	return 3 + level * 0.4 + power
end

-- Leží cíl v dosahu rány? Všechno vodorovně. radius = poloměr cíle.
function Weapons.Reaches(kind, from, direction, target, radius)
	local dx, dz = target.X - from.X, target.Z - from.Z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance - radius > kind.Range or math.abs(target.Y - from.Y) > radius + 9 then
		return false
	elseif distance <= radius + 1.5 then
		return true -- stojí těsně u něj
	end
	local size = math.sqrt(direction.X ^ 2 + direction.Z ^ 2)
	if size < 0.001 then
		return false
	end
	local dot = math.clamp((dx * direction.X + dz * direction.Z) / (distance * size), -1, 1)
	-- Velký cíl jde trefit i krajem.
	return math.acos(dot) <= math.rad(kind.Arc) + math.asin(math.min(1, radius / distance))
end

-- Kdy střela letící rovně mine cíl: vrací vzdálenost, na které ho trefí, nebo nil.
function Weapons.Along(from, direction, target, radius, range)
	local offset = target - from
	local along = offset:Dot(direction)
	if along < 0 or along > range + radius then
		return nil
	end
	local side = (offset - direction * along).Magnitude
	return side <= radius and math.max(0, along - math.sqrt(math.max(0, radius * radius - side * side))) or nil
end

-- Jak moc je zbraň připravená: 0 hned po ráně, 1 = plná síla.
function Weapons.Ready(kind, seconds)
	return kind.Ready and math.clamp(seconds / kind.Ready, 0, 1) or 1
end

-- Síla rány podle připravenosti. Zbrklé klikání dává skoro nic.
function Weapons.Force(kind, ready)
	return kind.Ready and kind.Weak + (1 - kind.Weak) * ready * ready or 1
end

-- Kolik energie rána stojí: krátký sek nebo sotva natažený luk bere málo. share = připravenost nebo natažení.
function Weapons.Tire(kind, share)
	return (kind.Tire or 0) * ((kind.Ready or kind.Charge) and 0.25 + 0.75 * share or 1)
end

-- Jak daleko doletí střela podle natažení luku.
function Weapons.Reach(kind, drawn)
	return kind.Near and kind.Near + (kind.Range - kind.Near) * drawn or kind.Range
end

-- Jak dlouho trvá pohyb ruky. Slabý sek je krátký.
function Weapons.Swing(kind, every, ready)
	return kind.Ready and every + (math.min(kind.Ready, 0.62) - math.min(every, 0.3)) * ready or math.min(every, 1.25)
end

-- Jak silný je výstřel podle toho, jak dlouho hráč luk natahoval.
function Weapons.Draw(kind, seconds)
	if not kind.Charge then
		return 1
	end
	return kind.Weakest + (1 - kind.Weakest) * math.clamp(seconds / kind.Charge, 0, 1)
end

return Weapons
