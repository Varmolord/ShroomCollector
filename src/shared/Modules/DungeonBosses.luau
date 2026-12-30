-- Bossové v dungeonech. Každý má fáze a v každé pevné pořadí útoků, takže se dají naučit.
-- Below = pod jakým podílem životů fáze začíná, Speed = násobek času na úhyb a pauz (menší = rychlejší).
-- Útok: Kind = tvar na zemi, Wait = kolik sekund je na úhyb, Damage, Hint = rada, Act = pohyb modelu.
--   Circle { Radius, Leap = boss tam doskočí }, Cone { Range, Angle = polovina úhlu, Turn = pootočení },
--   Line { Length, Width, Fan = pootočení jednotlivých čar, Charge = boss po čáře proběhne },
--   Ring { Reach, Speed } vlna po zemi, která se přeskočí, Rain { Radius, Count } kruhy na hráče i kolem,
--   Summon { Enemy, Count }, Rest { Seconds } vyčerpaný boss dostává větší rány.
local DungeonBosses = {}

DungeonBosses.RestDamage = 1.6 -- kolikrát víc bolí rány, když je boss vyčerpaný
DungeonBosses.JumpHeight = 3.2 -- o kolik výš musí být střed postavy, aby ho vlna minula
DungeonBosses.ResetSeconds = 8 -- když v síni nikdo není, boss se vyléčí a začne od začátku

DungeonBosses.List = {
	BroodMother = {
		Name = "Brood Mother",
		Color = Color3.fromRGB(196, 232, 80),
		Pause = 0.7,
		Phases = {
			{ Below = 1, Speed = 1, Attacks = {
				{ Kind = "Circle", Radius = 11, Wait = 1.25, Damage = 26, Leap = true, Act = "Leap", Hint = "She jumps! Get out of the circle" },
				{ Kind = "Cone", Range = 20, Angle = 48, Turn = 48, Wait = 0.95, Damage = 20, Act = "Slam", Hint = "Right claws, then left" },
				{ Kind = "Cone", Range = 20, Angle = 48, Turn = -48, Wait = 0.7, Damage = 20, Act = "Slam" },
				{ Kind = "Line", Length = 58, Width = 6, Fan = { -26, 0, 26 }, Wait = 1.1, Damage = 16, Slow = 2.5, Act = "Throw", Hint = "Webs! Stand between them" },
				{ Kind = "Rest", Seconds = 3.4, Hint = "She is exhausted. Attack!" },
			} },
			{ Below = 0.62, Speed = 0.92, Attacks = {
				{ Kind = "Summon", Enemy = "CaveSpider", Count = 2, Wait = 1, Act = "Throw", Hint = "Her children are coming" },
				{ Kind = "Rain", Radius = 7, Count = 5, Wait = 1.25, Damage = 20, Act = "Throw", Hint = "Keep moving" },
				{ Kind = "Circle", Radius = 11, Wait = 1.15, Damage = 28, Leap = true, Act = "Leap" },
				{ Kind = "Ring", Reach = 46, Speed = 30, Wait = 0.9, Damage = 24, Act = "Leap", Hint = "Jump over the wave" },
				{ Kind = "Rest", Seconds = 3.2, Hint = "She is exhausted. Attack!" },
			} },
			{ Below = 0.28, Speed = 0.8, Attacks = {
				{ Kind = "Circle", Radius = 10, Wait = 1.1, Damage = 28, Leap = true, Act = "Leap", Hint = "Three jumps in a row" },
				{ Kind = "Circle", Radius = 10, Wait = 0.95, Damage = 28, Leap = true, Act = "Leap" },
				{ Kind = "Circle", Radius = 13, Wait = 0.95, Damage = 32, Leap = true, Act = "Leap" },
				{ Kind = "Ring", Reach = 46, Speed = 32, Wait = 0.7, Damage = 24, Act = "Leap", Hint = "Jump!" },
				{ Kind = "Line", Length = 58, Width = 6, Fan = { -40, -20, 0, 20, 40 }, Wait = 1.15, Damage = 18, Slow = 2.5, Act = "Throw" },
				{ Kind = "Rest", Seconds = 3.6, Hint = "Now! Everything you have" },
			} },
		},
	},
	IceTroll = {
		Name = "Grumbling Troll",
		Color = Color3.fromRGB(130, 214, 255),
		Pause = 0.8,
		Phases = {
			{ Below = 1, Speed = 1, Attacks = {
				{ Kind = "Line", Length = 30, Width = 11, Fan = { 0 }, Wait = 1.25, Damage = 36, Act = "Slam", Hint = "Club from above. Step aside" },
				{ Kind = "Cone", Range = 24, Angle = 80, Turn = 0, Wait = 1.15, Damage = 28, Act = "Slam", Hint = "Wide swing. Get behind him" },
				{ Kind = "Ring", Reach = 50, Speed = 27, Wait = 1, Damage = 26, Act = "Leap", Hint = "Jump over the wave" },
				{ Kind = "Rest", Seconds = 3.6, Hint = "He is out of breath. Attack!" },
			} },
			{ Below = 0.65, Speed = 0.92, Attacks = {
				{ Kind = "Rain", Radius = 7.5, Count = 7, Wait = 1.35, Damage = 26, Act = "Throw", Hint = "Falling ice! Watch the floor" },
				{ Kind = "Line", Length = 64, Width = 12, Fan = { 0 }, Wait = 1.3, Damage = 38, Charge = true, Act = "Slam", Hint = "He charges! Step aside" },
				{ Kind = "Rest", Seconds = 2.2, Hint = "He hit the wall. Attack!" },
				{ Kind = "Cone", Range = 24, Angle = 80, Turn = 0, Wait = 1, Damage = 28, Act = "Slam" },
				{ Kind = "Ring", Reach = 50, Speed = 29, Wait = 0.9, Damage = 26, Act = "Leap", Hint = "Jump!" },
				{ Kind = "Rest", Seconds = 3.2, Hint = "He is out of breath. Attack!" },
			} },
			{ Below = 0.3, Speed = 0.8, Attacks = {
				{ Kind = "Ring", Reach = 50, Speed = 30, Wait = 0.95, Damage = 26, Act = "Leap", Hint = "Two waves. Jump twice" },
				{ Kind = "Ring", Reach = 50, Speed = 30, Wait = 0.6, Damage = 26, Act = "Leap" },
				{ Kind = "Line", Length = 30, Width = 11, Fan = { -34, 0, 34 }, Wait = 1.2, Damage = 36, Act = "Slam", Hint = "Three strikes. Stand between them" },
				{ Kind = "Rain", Radius = 7.5, Count = 9, Wait = 1.3, Damage = 28, Act = "Throw" },
				{ Kind = "Line", Length = 64, Width = 12, Fan = { 0 }, Wait = 1.15, Damage = 40, Charge = true, Act = "Slam", Hint = "He charges!" },
				{ Kind = "Rest", Seconds = 4, Hint = "Now! Everything you have" },
			} },
		},
	},
}

function DungeonBosses.Phase(boss, share)
	local result = 1
	for index, phase in ipairs(boss.Phases) do
		if share <= phase.Below then
			result = index
		end
	end
	return result
end

local function turn(direction, degrees)
	local a = math.rad(degrees)
	return Vector3.new(direction.X * math.cos(a) + direction.Z * math.sin(a), 0, direction.Z * math.cos(a) - direction.X * math.sin(a))
end
DungeonBosses.Turn = turn

-- Trefí tvar hráče? shape = { Shape, Position, Direction, Radius nebo Length a Width nebo Angle }. Počítá se vodorovně.
function DungeonBosses.Hits(shape, position)
	local dx, dz = position.X - shape.Position.X, position.Z - shape.Position.Z
	if math.abs(position.Y - shape.Position.Y) > 14 then
		return false
	end
	local distance = math.sqrt(dx * dx + dz * dz)
	if shape.Shape == "Circle" then
		return distance <= shape.Radius
	end
	local along = dx * shape.Direction.X + dz * shape.Direction.Z
	if shape.Shape == "Cone" then
		return distance <= shape.Radius and (distance < 2 or math.acos(math.clamp(along / distance, -1, 1)) <= math.rad(shape.Angle))
	end
	local side = math.abs(dx * shape.Direction.Z - dz * shape.Direction.X)
	return along >= -2 and along <= shape.Length and side <= shape.Width / 2
end

-- Tvary, které útok nakreslí na zem. from = kde boss stojí, direction = kam se dívá, targets = místa hráčů, random = 0 až 1.
function DungeonBosses.Shapes(attack, from, direction, targetsAt, random)
	local shapes = {}
	if attack.Kind == "Circle" then
		table.insert(shapes, { Shape = "Circle", Position = targetsAt[1], Radius = attack.Radius })
	elseif attack.Kind == "Cone" then
		table.insert(shapes, { Shape = "Cone", Position = from, Direction = turn(direction, attack.Turn), Radius = attack.Range, Angle = attack.Angle })
	elseif attack.Kind == "Line" then
		for _, degrees in ipairs(attack.Fan) do
			table.insert(shapes, { Shape = "Line", Position = from, Direction = turn(direction, degrees), Length = attack.Length, Width = attack.Width })
		end
	elseif attack.Kind == "Rain" then
		for index = 1, attack.Count do
			local spot = targetsAt[index]
			if not spot then
				local base, angle, distance = targetsAt[(index - 1) % #targetsAt + 1], random() * math.pi * 2, attack.Radius * (1.5 + random() * 2.2)
				spot = base + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
			end
			table.insert(shapes, { Shape = "Circle", Position = spot, Radius = attack.Radius })
		end
	end
	return shapes
end

return DungeonBosses
