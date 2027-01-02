-- Zbraně a pravidla souboje. O zásazích rozhoduje server (CombatService), pohyby a střely kreslí klient (Ui/Fight).
local Weapons = {}

-- Every = kolik sekund trvá jeden útok, Windup = za jak dlouho rána dopadne, Range = dosah, Arc = polovina úhlu ve stupních,
-- Targets = kolik nepřátel najednou, Power = násobek síly, Steps = násobky jednotlivých ran v sérii, Push = jak daleko odhodí.
-- Speed = rychlost střely, Blast = poloměr výbuchu, Energy = kolik energie útok stojí, Charge = za jak dlouho je luk natažený.
-- Tire = kolik energie ubere každé máchnutí. Unavený hráč bojuje dál, ale jen s poloviční silou.
Weapons.Kinds = {
	Fist = { Name = "Fists", Tire = 1, Every = 0.55, Windup = 0.16, Range = 6, Arc = 55, Targets = 1, Power = 0.5, Steps = { 1, 1 }, Push = 1 },
	Sword = { Name = "Sword", Tire = 2, Every = 0.6, Windup = 0.17, Range = 9, Arc = 75, Targets = 3, Power = 1, Steps = { 1, 1, 1.5 }, Push = 2.5, Text = "Fast. Every third hit is stronger" },
	Daggers = { Name = "Daggers", Tire = 1.5, Every = 0.4, Windup = 0.12, Range = 7.5, Arc = 65, Targets = 2, Power = 0.72, Steps = { 1, 1, 1, 1.7 }, Push = 1, Text = "Very fast, but short. Every fourth hit is stronger" },
	Hammer = { Name = "Hammer", Tire = 4, Every = 1.15, Windup = 0.45, Range = 10, Arc = 120, Targets = 8, Power = 2.1, Steps = { 1 }, Push = 9, Text = "Slow. Hits everything around and knocks it back" },
	Spear = { Name = "Spear", Tire = 2.5, Every = 0.75, Windup = 0.22, Range = 14, Arc = 20, Targets = 4, Power = 1.35, Steps = { 1, 1.15 }, Push = 3, Text = "Long reach. Pierces enemies in a line" },
	Bow = { Name = "Bow", Tire = 3, Every = 0.55, Windup = 0.05, Range = 85, Arc = 0, Targets = 1, Power = 1.9, Steps = { 1 }, Push = 3, Speed = 120, Charge = 0.9, Weakest = 0.35, Text = "Hold to draw. A full draw hits hard" },
	Knife = { Name = "Thrown knife", Every = 1, Windup = 0, Range = 40, Arc = 0, Targets = 1, Power = 1, Steps = { 1 }, Push = 1, Speed = 110 }, -- jen kouzlo, v ruce nebývá
	Staff = { Name = "Staff", Every = 1, Windup = 0.3, Range = 65, Arc = 0, Targets = 8, Power = 1.45, Steps = { 1 }, Push = 3, Speed = 62, Blast = 8, Energy = 7, Text = "Magic that explodes. Costs energy" },
}
Weapons.Order = { "Sword", "Daggers", "Hammer", "Spear", "Bow", "Staff" }

Weapons.Energy = { Most = 100, Dodge = 14 }
Weapons.Dodge = { Every = 0.8, Safe = 0.38, Seconds = 0.24, Speed = 74 }
Weapons.Block = { Base = 0.5, Most = 0.92, Slow = 0.5, Energy = 6 } -- Energy = kolik stojí každá vykrytá rána
Weapons.CritMultiplier = 2

-- Základy zbraní a štítů: { id, druh, jméno, level }.
Weapons.Bases = {
	{ "WoodSword", "Sword", "wooden sword", 1 }, { "ThornSword", "Sword", "thorn blade", 10 }, { "MoonSword", "Sword", "moonsteel sword", 24 },
	{ "RustyDaggers", "Daggers", "rusty daggers", 1 }, { "FangDaggers", "Daggers", "fang daggers", 10 }, { "MoonDaggers", "Daggers", "moon daggers", 24 },
	{ "WoodHammer", "Hammer", "wooden mallet", 1 }, { "StoneHammer", "Hammer", "stone maul", 10 }, { "StarHammer", "Hammer", "star breaker", 24 },
	{ "WoodSpear", "Spear", "pointy stick", 1 }, { "FangSpear", "Spear", "fang spear", 10 }, { "RoyalSpear", "Spear", "royal lance", 24 },
	{ "TwigBow", "Bow", "twig bow", 1 }, { "HunterBow", "Bow", "hunter bow", 10 }, { "MoonBow", "Bow", "moon bow", 24 },
	{ "SporeStaff", "Staff", "spore staff", 1 }, { "CrystalStaff", "Staff", "crystal staff", 10 }, { "CometStaff", "Staff", "comet staff", 24 },
	{ "LidShield", "Shield", "barrel lid", 1 }, { "OakShield", "Shield", "oak shield", 10 }, { "KnightShield", "Shield", "knight shield", 24 },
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

-- Jak silný je výstřel podle toho, jak dlouho hráč luk natahoval.
function Weapons.Draw(kind, seconds)
	if not kind.Charge then
		return 1
	end
	return kind.Weakest + (1 - kind.Weakest) * math.clamp(seconds / kind.Charge, 0, 1)
end

return Weapons
