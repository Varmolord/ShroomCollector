-- Rybaření: pruty, ryby podle biomů a pravidla chytání. Sdílí je server i klient.
local Fishing = {}

local rgb = Color3.fromRGB

Fishing.MinCast, Fishing.MaxCast = 7, 30 -- jak daleko jde nahodit
Fishing.MinDepth = 1 -- jak hluboká musí být voda
Fishing.BiteMin, Fishing.BiteMax = 3, 8 -- za kolik sekund ryba zabere (dělí se rychlostí prutu)
Fishing.BiteWindow = 1.7 -- do kdy musí hráč zaseknout
Fishing.MaxWalk = 5 -- o kolik se smí hráč pohnout, než si prut sbalí
Fishing.ReelLimit = 45

-- Control = šířka zeleného pole při zdolávání, Speed = kolikrát rychleji ryby berou, Luck = o kolik častější jsou vzácné.
Fishing.Rods = {
	{ Id = "WillowRod", Model = "RodWillow", Name = "Willow rod", Level = 1, Cost = 300, Control = 0.26, Speed = 1, Luck = 0, Description = "Every angler starts with a stick" },
	{ Id = "BambooRod", Model = "RodBamboo", Name = "Bamboo rod", Level = 3, Cost = 2200, Control = 0.29, Speed = 1.2, Luck = 0.25, Description = "Light, bendy and hard to snap" },
	{ Id = "ReefRod", Model = "RodReef", Name = "Reef rod", Level = 8, Cost = 9500, Control = 0.32, Speed = 1.4, Luck = 0.5, Description = "Living coral. Fish think it's home" },
	{ Id = "ClockworkRod", Model = "RodClockwork", Name = "Clockwork rod", Level = 15, Cost = 32000, Control = 0.36, Speed = 1.75, Luck = 0.8, Description = "The gears do half of the work" },
	{ Id = "RoyalRod", Model = "RodRoyal", Name = "Royal rod", Level = 24, Cost = 95000, Control = 0.4, Speed = 2, Luck = 1.2, Description = "Fish bow before they bite" },
	{ Id = "StarfallRod", Model = "RodStarfall", Name = "Starfall rod", Level = 33, Cost = 260000, Control = 0.45, Speed = 2.5, Luck = 1.8, Description = "Forged from a fallen star" },
}

function Fishing.GetRod(id)
	for _, rod in ipairs(Fishing.Rods) do
		if rod.Id == id then
			return rod
		end
	end
	return nil
end

-- Pro každou raritu: váha, o kolik ji zvedá štěstí, násobek ceny a zkušeností, obtížnost.
local RARITY = {
	Common = { Level = 1, Weight = 62, Luck = 0, Value = 1.6, Fight = 1 },
	Uncommon = { Level = 2, Weight = 28, Luck = 0.5, Value = 2.4, Fight = 2 },
	Rare = { Level = 3, Weight = 9, Luck = 1, Value = 5, Fight = 3 },
	Epic = { Level = 4, Weight = 5, Luck = 1.2, Value = 8, Fight = 4 },
	Legendary = { Level = 5, Weight = 0.8, Luck = 1.6, Value = 22, Fight = 5 },
}

-- Základní cena úlovku v biomu, zkušenosti a level.
local ZONES = { Forest = { 24, 7, 1 }, Frost = { 50, 13, 3 }, Canyon = { 88, 24, 6 }, Beach = { 135, 34, 8 }, Grove = { 180, 44, 10 }, Swamp = { 250, 66, 15 }, Blossom = { 410, 112, 20 }, Kingdom = { 530, 145, 24 }, Volcano = { 690, 185, 28 }, Starfall = { 1080, 290, 33 } }

-- { model, jméno, biom (false = kdekoli), rarita, nejmenší a největší délka v cm, barva }
local LIST = {
	{ "Minnow", "Moss minnow", "Forest", "Common", 6, 14, rgb(111, 154, 78) },
	{ "Trout", "Brook trout", "Forest", "Uncommon", 25, 55, rgb(138, 106, 69) },
	{ "Capcarp", "Toadstool carp", "Forest", "Rare", 40, 95, rgb(217, 161, 90) },
	{ "Perch", "Ice perch", "Frost", "Common", 15, 35, rgb(156, 203, 228) },
	{ "Char", "Snow char", "Frost", "Uncommon", 30, 70, rgb(74, 120, 168) },
	{ "Icepike", "Icicle pike", "Frost", "Rare", 60, 130, rgb(127, 208, 238) },
	{ "Loach", "Sand loach", "Canyon", "Common", 12, 30, rgb(216, 168, 96) },
	{ "Cactuspuffer", "Cactus puffer", "Canyon", "Uncommon", 20, 45, rgb(111, 174, 90) },
	{ "Sungar", "Sun gar", "Canyon", "Rare", 80, 170, rgb(255, 181, 46) },
	{ "Coralclown", "Coral clown", "Beach", "Common", 8, 18, rgb(255, 122, 58) },
	{ "Parasolray", "Parasol ray", "Beach", "Uncommon", 60, 140, rgb(63, 166, 200) },
	{ "Hammershark", "Hammer shark", "Beach", "Epic", 180, 420, rgb(111, 138, 166) },
	{ "Guppy", "Candy guppy", "Grove", "Common", 4, 9, rgb(255, 143, 196) },
	{ "Prismbetta", "Prism betta", "Grove", "Uncommon", 6, 14, rgb(90, 95, 224) },
	{ "Rainbowkoi", "Rainbow koi", "Grove", "Rare", 40, 85, rgb(255, 159, 58) },
	{ "Mudcat", "Mud catfish", "Swamp", "Common", 40, 110, rgb(106, 90, 64) },
	{ "Bogeel", "Bog eel", "Swamp", "Uncommon", 50, 120, rgb(90, 122, 58) },
	{ "Angler", "Lantern angler", "Swamp", "Epic", 35, 90, rgb(63, 74, 94) },
	{ "Petalgold", "Petal goldfish", "Blossom", "Common", 8, 20, rgb(255, 154, 122) },
	{ "Flutterfish", "Flutterfish", "Blossom", "Uncommon", 12, 28, rgb(122, 95, 208) },
	{ "Lotuskoi", "Lotus koi", "Blossom", "Rare", 45, 95, rgb(255, 106, 154) },
	{ "Knightbass", "Knight bass", "Kingdom", "Common", 30, 65, rgb(150, 160, 178) },
	{ "Jesterfish", "Jester fish", "Kingdom", "Uncommon", 18, 40, rgb(63, 111, 216) },
	{ "Crownsturgeon", "Crown sturgeon", "Kingdom", "Epic", 150, 380, rgb(106, 74, 154) },
	{ "Embertetra", "Ember tetra", "Volcano", "Common", 5, 12, rgb(255, 122, 42) },
	{ "Lavaeel", "Lava eel", "Volcano", "Uncommon", 60, 150, rgb(200, 84, 40) },
	{ "Magmasnapper", "Magma snapper", "Volcano", "Rare", 45, 100, rgb(150, 70, 50) },
	{ "Comettetra", "Comet tetra", "Starfall", "Common", 6, 15, rgb(90, 106, 216) },
	{ "Moonray", "Moon ray", "Starfall", "Uncommon", 90, 200, rgb(90, 80, 170) },
	{ "Voidwhale", "Void whaleling", "Starfall", "Epic", 200, 500, rgb(74, 60, 134) },
	{ "Golden", "Golden carp", false, "Legendary", 50, 110, rgb(255, 194, 31) },
	{ "Boot", "Soggy boot", false, "Common", 26, 46, rgb(122, 83, 56) },
}
local JUNK_WEIGHT = 7

Fishing.Fish, Fishing.Order = {}, {}
for _, info in ipairs(LIST) do
	local id, rarity = "Fish" .. info[1], RARITY[info[4]]
	local base = ZONES[info[3] or "Forest"]
	local junk = info[1] == "Boot"
	Fishing.Fish[id] = {
		Id = id,
		Model = "Swim" .. info[1],
		Name = info[2],
		Zone = info[3] or nil,
		Rarity = info[4],
		RarityLevel = rarity.Level,
		Level = base[3],
		Junk = junk,
		Fight = junk and 1 or rarity.Fight,
		Value = junk and 5 or base[1] * rarity.Value,
		XP = junk and 2 or math.floor(base[2] * (1 + rarity.Level * 0.35)),
		MinSize = info[5],
		MaxSize = info[6],
		Color = info[7],
	}
	table.insert(Fishing.Order, id)
end

-- Ryby, které berou jen na návnadu. Bait = na co, Chance = jak často na ni zabere právě ona.
Fishing.Bait = { Slime = { Fish = "FishGulper", Chance = 0.6 } }
-- Návnady: Speed = kolikrát rychleji ryba zabere, Luck = o kolik častější jsou vzácné, Big = posune délku k větším kusům, Plain = jak často berou ty obyčejné.
Fishing.Baits = {
	Worm = { Name = "Worm", Text = "Used to catch fish faster", Speed = 1.5, Luck = 0.3 },
	Small = { Name = "Small fish", Text = "Used to catch bigger and rarer fish", Speed = 0.5, Luck = 1.4, Big = true, Plain = 0.3 },
	Slime = { Name = "Snail slime", Text = "Used to catch something strange" },
}
Fishing.Fish.FishGulper = {
	Id = "FishGulper",
	Model = "SwimMudcat",
	Tint = rgb(126, 217, 87),
	Name = "Slime gulper",
	Zone = nil,
	Bait = "Slime",
	Rarity = "Epic",
	RarityLevel = 4,
	Level = 1,
	Fight = 3,
	Value = ZONES.Forest[1] * 11,
	XP = 40,
	MinSize = 30,
	MaxSize = 120,
	Color = rgb(126, 217, 87),
}
table.insert(Fishing.Order, "FishGulper")

-- Je věc z batohu návnada? Vrací pravidla návnady. Malá rybka je každá obyčejná ryba kromě boty.
function Fishing.BaitFor(id)
	local fish = Fishing.Fish[id]
	return Fishing.Baits[id ~= "Small" and id or ""] or fish and fish.Rarity == "Common" and not fish.Junk and Fishing.Baits.Small or nil
end

-- Co si hráč může dát na háček: { { Id, Count, Info } }. state = data hráče nebo přehled u klienta.
function Fishing.BaitsOf(state)
	local list = {}
	if state.Inventory.Worm then
		table.insert(list, { Id = "Worm", Count = state.Inventory.Worm.Count, Info = Fishing.Baits.Worm })
	end
	for _, id in ipairs(Fishing.Order) do
		if state.Inventory[id] and Fishing.BaitFor(id) then
			table.insert(list, { Id = id, Count = state.Inventory[id].Count, Info = Fishing.Baits.Small })
		end
	end
	if (state.Slime or 0) > 0 then
		table.insert(list, { Id = "Slime", Count = state.Slime, Info = Fishing.Baits.Slime })
	end
	return list
end

-- Co jde v biomu chytit a s jakou vahou.
function Fishing.Table(zoneId, luck, bait)
	luck += bait and bait.Luck or 0
	local result, total = {}, 0
	for _, id in ipairs(Fishing.Order) do
		local fish = Fishing.Fish[id]
		if not fish.Bait and (fish.Zone == zoneId or fish.Zone == nil) then
			local rarity = RARITY[fish.Rarity]
			local weight = fish.Junk and JUNK_WEIGHT / (1 + luck) or rarity.Weight * (1 + rarity.Luck * luck)
			if bait and bait.Plain and fish.Rarity == "Common" then
				weight *= bait.Plain
			end
			total += weight
			table.insert(result, { Id = id, Weight = weight })
		end
	end
	return result, total
end

-- bait = návnada na háčku, lure = náhoda, jestli na ni zabere její ryba.
function Fishing.Roll(zoneId, luck, random, bait, lure)
	local special = bait and Fishing.Bait[bait]
	if special and lure < special.Chance then
		return special.Fish
	end
	local options, total = Fishing.Table(zoneId, luck, bait and Fishing.BaitFor(bait))
	local target = random * total
	for _, option in ipairs(options) do
		target -= option.Weight
		if target <= 0 then
			return option.Id
		end
	end
	return options[1].Id
end

-- Velikost ryby (většinou menší, výjimečně obr) a její cena. Ryba odkudkoli má cenu podle biomu.
-- big = návnada na velké ryby.
function Fishing.Weigh(id, zoneId, random, big)
	local fish = Fishing.Fish[id]
	local share = random ^ (big and 0.75 or 1.6)
	local size = math.floor(fish.MinSize + (fish.MaxSize - fish.MinSize) * share + 0.5)
	local value = fish.Value
	if fish.Zone == nil and not fish.Junk then
		value *= ZONES[zoneId][1] / ZONES.Forest[1]
	end
	return size, math.max(1, math.floor(value * (0.7 + 0.9 * share) + 0.5)), share
end

---------------------------------------------------------------- zdolávání
-- Ryba (Fish) jezdí po stupnici 0 až 1, hráč drží zelené pole (Zone) nad ní. Drží = pole jede vpravo, pustí = vlevo.
local GAIN, LOSS, PUSH, DRAG = 0.24, 0.14, 2.5, 1.7

function Fishing.Width(rod, fight)
	return math.clamp(rod.Control - (fight - 1) * 0.008, 0.15, 0.5)
end

function Fishing.NewReel(rod, fight)
	return { Fight = fight, Width = Fishing.Width(rod, fight), Fish = 0.5, Goal = 0.5, Think = 0, Zone = 0.3, Speed = 0, Progress = 0.35, Time = 0 }
end

-- Posune souboj o dt. Vrací "caught", "lost", nebo nil, dokud se bojuje.
function Fishing.Reel(state, holding, dt, random)
	state.Time += dt
	state.Think -= dt
	if state.Think <= 0 then
		local reach = 0.34 + state.Fight * 0.07
		-- Vždycky popluje kousek jinam a radši přes střed, aby nestačilo nechat pole ležet u kraje.
		local side = random() < state.Fish and -1 or 1
		state.Goal = math.clamp(state.Fish + side * reach * (0.45 + random() * 0.75), 0.08, 0.92)
		state.Think = 1.5 - state.Fight * 0.17 + random() * 0.5
	end
	local step = (0.19 + state.Fight * 0.045) * dt
	state.Fish += math.clamp(state.Goal - state.Fish, -step, step)

	state.Speed = (state.Speed + (holding and PUSH or -PUSH) * dt) * math.exp(-DRAG * dt)
	state.Zone += state.Speed * dt
	local half = state.Width / 2
	if state.Zone < half or state.Zone > 1 - half then
		state.Zone = math.clamp(state.Zone, half, 1 - half)
		state.Speed *= -0.25 -- od kraje se lehce odrazí
	end
	state.Inside = math.abs(state.Fish - state.Zone) <= half
	state.Progress += (state.Inside and GAIN / (1 + (state.Fight - 1) * 0.16) or -LOSS) * dt
	if state.Progress >= 1 then
		return "caught"
	elseif state.Progress <= 0 then
		return "lost"
	end
	return nil
end

-- Rychleji než takhle rybu vytáhnout nejde. Server podle toho pozná podvod.
function Fishing.FastestReel(fight)
	return 0.65 / (GAIN / (1 + (fight - 1) * 0.16)) * 0.9
end

---------------------------------------------------------------- kam nahodit
-- height(x, z) = výška dna. Vrátí nejvzdálenější dost hlubokou vodu před hráčem, nebo nil.
function Fishing.FindSpot(position, direction, height, waterLevel)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude < 0.01 then
		return nil
	end
	flat = flat.Unit
	local best = nil
	for distance = Fishing.MinCast + 1, 21, 2 do
		local x, z = position.X + flat.X * distance, position.Z + flat.Z * distance
		if height(x, z) < waterLevel - Fishing.MinDepth then
			best = Vector3.new(x, waterLevel, z)
		elseif best then
			break -- za vodou už je druhý břeh
		end
	end
	return best
end

function Fishing.CanCast(position, spot, height, waterLevel)
	local distance = Vector3.new(position.X - spot.X, 0, position.Z - spot.Z).Magnitude
	return distance >= Fishing.MinCast - 2 and distance <= Fishing.MaxCast and position.Y - waterLevel < 40 and height(spot.X, spot.Z) < waterLevel - Fishing.MinDepth * 0.8
end

return Fishing
