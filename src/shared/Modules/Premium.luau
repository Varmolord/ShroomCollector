-- Zboží za Robux. Prodává se vzhled, pohodlí a rolly, nikdy mince: jinak by pod pravidla placené náhody spadla i výroba u Brama.
-- Price je cena, na kterou se má pass v Creator Hubu nastavit. Obchod ukazuje skutečnou cenu z Robloxu, tahle je záložní.
local Gamepasses = require(script.Parent:WaitForChild("Gamepasses"))
local MushroomData = require(script.Parent:WaitForChild("MushroomData"))
local Pets = require(script.Parent:WaitForChild("Pets"))
local Progression = require(script.Parent:WaitForChild("Progression"))
local Variants = require(script.Parent:WaitForChild("Variants"))

local Premium = {}

Premium.PetRarity = 5 -- koupený pet je legendární
Premium.ExtraGear = 60 -- kolik kusů výbavy navíc uveze Big chest
Premium.Gift = { Dust = 15, Slime = 3 } -- denní dárek VIP, vždycky stejný

Premium.Tabs = {
	{ Id = "Perks", Name = "Perks", Set = "Gold" },
	{ Id = "Rolls", Name = "Class rolls", Set = "Crimson" },
	{ Id = "Trail", Name = "Weapon trails", Set = "Blue" },
	{ Id = "Aura", Name = "Auras", Set = "Purple" },
	{ Id = "Pet", Name = "Pets", Set = "Green" },
	{ Id = "Camp", Name = "Campfire", Set = "Gold" },
}

Premium.List = {
	{ Id = "RARITY_BOOST", Tab = "Perks", Name = "Rare Hunter", Icon = "IconStar", Text = "Rare mushrooms grow more often around you, forever. The exact numbers are below" },
	{ Id = "SecondClass", Tab = "Perks", Name = "Second class", Price = 399, Icon = "MoonSword", Text = "Keep two classes and switch between them in the village" },
	{ Id = "SecondPet", Tab = "Perks", Name = "Second pet", Price = 349, Icon = "IconPaw", Text = "Two pets can walk with you at the same time" },
	{ Id = "Vip", Tab = "Perks", Name = "VIP", Price = 299, Icon = "IconStar", Text = "A golden name plate and a gift every day: 15 magic dust and 3 jars of snail slime" },
	{ Id = "BigChest", Tab = "Perks", Name = "Big chest", Price = 199, Icon = "IconPack", Text = "Room for 60 more pieces of gear" },
	{ Id = "AutoEquip", Tab = "Perks", Name = "Helping hands", Price = 249, Icon = "GearFurHat", Text = "The right hat for the weather and every better piece of gear go on by themselves" },

	{ Id = "Roll1", Tab = "Rolls", Product = true, Random = true, Rolls = 1, Name = "1 class roll", Price = 49, Icon = "MoonSword", Text = "One more roll for your class" },
	{ Id = "Roll5", Tab = "Rolls", Product = true, Random = true, Rolls = 5, Name = "5 class rolls", Price = 199, Icon = "MoonSword", Text = "Five more rolls for your class" },

	-- Prášek do ohně je zásoba: koupí se do zásoby a hráč ho přihodí, kdy chce.
	{ Id = "StarPowder1", Tab = "Camp", Product = true, Supply = "StarPowder", Count = 1, Name = "Star powder", Price = 29, Icon = "MiniStar", Text = "Put it by any campfire. For 15 minutes everyone around it gets 50% more XP from everything" },
	{ Id = "StarPowder5", Tab = "Camp", Product = true, Supply = "StarPowder", Count = 5, Name = "5x star powder", Price = 119, Icon = "MiniStar", Text = "Five portions. Each one gives everyone around a campfire 50% more XP from everything for 15 minutes" },

	{ Id = "TrailEmber", Tab = "Trail", Name = "Ember trail", Price = 99, Icon = "FireLily", Text = "Your weapon leaves a trail of fire" },
	{ Id = "TrailFrost", Tab = "Trail", Name = "Frost trail", Price = 149, Icon = "FrostMint", Text = "Your weapon leaves a trail of ice" },
	{ Id = "TrailStar", Tab = "Trail", Name = "Star trail", Price = 249, Icon = "Stardrop", Text = "Your weapon leaves a trail of stars" },

	{ Id = "AuraFireflies", Tab = "Aura", Name = "Fireflies", Price = 79, Icon = "GearFirefly", Text = "Fireflies fly around you" },
	{ Id = "AuraPetals", Tab = "Aura", Name = "Falling petals", Price = 129, Icon = "SilkPeony", Text = "Pink petals fall around you" },
	{ Id = "AuraStardust", Tab = "Aura", Name = "Stardust", Price = 199, Icon = "Gem", Text = "Rings of stars circle around you" },

	-- Velké aury: v obchodě jsou vždycky dvě a každé tři dny se vystřídají (Premium.Offered).
	{ Id = "AuraPhoenix", Tab = "Aura", Rotates = true, Name = "Phoenix wings", Price = 449, Icon = "FireLily", Text = "Two slowly beating wings of fire grow from your back" },
	{ Id = "AuraFrost", Tab = "Aura", Rotates = true, Name = "Frost crown", Price = 399, Icon = "FrostMint", Text = "A crown of icicles hangs behind you and snow falls where you walk" },
	{ Id = "AuraGalaxy", Tab = "Aura", Rotates = true, Name = "Little galaxy", Price = 449, Icon = "Stardrop", Text = "Stars and four small planets circle around you" },
	{ Id = "AuraSakura", Tab = "Aura", Rotates = true, Name = "Cherry blossom", Price = 399, Icon = "SilkPeony", Text = "Two branches in full bloom wrap around you and drop their petals" },
	{ Id = "AuraTide", Tab = "Aura", Rotates = true, Name = "Moon tide", Price = 399, Icon = "Gem", Text = "Ribbons of water dance around you under a silver moon" },
	{ Id = "AuraStorm", Tab = "Aura", Rotates = true, Name = "Rune storm", Price = 449, Icon = "IconStar", Text = "Six old rune stones, one angry cloud and a lot of lightning" },

	-- Peti: produkty, aby si je šlo koupit znovu a vyměnit s kamarádem. Koupený druh je vždycky legendární, náhoda je jen v Pet rollu.
	{ Id = "PetRoll", Tab = "Pet", Product = true, Random = true, Name = "Pet roll", Price = 99, Icon = "IconPaw", Text = "One random pet out of every pet in the game, with a random rarity" },
	{ Id = "PetDragon", Tab = "Pet", Product = true, Price = 399, Pet = "Dragon" },
	{ Id = "PetPhoenix", Tab = "Pet", Product = true, Price = 399, Pet = "Phoenix" },
	{ Id = "PetGriffin", Tab = "Pet", Product = true, Price = 399, Pet = "Griffin" },
	{ Id = "PetStag", Tab = "Pet", Product = true, Price = 399, Pet = "Stag" },
	{ Id = "PetMossback", Tab = "Pet", Product = true, Price = 399, Pet = "Mossback" },
	{ Id = "PetFrostWolf", Tab = "Pet", Product = true, Price = 399, Pet = "FrostWolf" },
	{ Id = "PetNightmare", Tab = "Pet", Product = true, Price = 399, Pet = "Nightmare" },
}
local byId = {}
for _, item in ipairs(Premium.List) do
	byId[item.Id] = item
	if item.Pet then
		local info = Pets.List[item.Pet]
		item.Name, item.Icon, item.Text = info.Name, info.Model, info.Perk
	end
end

function Premium.Get(id)
	return byId[id]
end

function Premium.In(tab)
	local list = {}
	for _, item in ipairs(Premium.List) do
		if item.Tab == tab then
			table.insert(list, item)
		end
	end
	return list
end

-- Střídání nabídky: stejné na všech serverech, počítá se jen z času. Vrací zboží, které je teď vystavené, a kdy se vymění.
Premium.RotateSeconds = 3 * 24 * 60 * 60
Premium.RotateCount = 2
function Premium.Rotation(tab, now)
	local all = {}
	for _, item in ipairs(Premium.In(tab)) do
		if item.Rotates then
			table.insert(all, item)
		end
	end
	local turn = math.floor(now / Premium.RotateSeconds)
	local list = {}
	for index = 1, math.min(Premium.RotateCount, #all) do
		table.insert(list, all[((turn * Premium.RotateCount + index - 1) % #all) + 1])
	end
	return list, (turn + 1) * Premium.RotateSeconds - now
end
-- Co záložka právě ukazuje: stálé zboží, co je zrovna na řadě, a co už hráč má.
function Premium.Offered(tab, now, passes)
	local list, left = {}, nil
	local now_, ends = Premium.Rotation(tab, now)
	for _, item in ipairs(Premium.In(tab)) do
		if not item.Rotates then
			table.insert(list, item)
		end
	end
	for _, item in ipairs(now_) do
		table.insert(list, item)
		left = ends
	end
	for _, item in ipairs(Premium.In(tab)) do
		if item.Rotates and passes and passes[item.Id] and not table.find(list, item) then
			table.insert(list, item)
		end
	end
	return list, left
end

-- Číslo passu nebo produktu, nil když ještě není založený.
function Premium.Number(id)
	local number = Gamepasses[id]
	return number and number > 0 and number or nil
end

-- Zboží podle čísla z Robloxu.
function Premium.Find(number, product)
	for _, item in ipairs(Premium.List) do
		if Premium.Number(item.Id) == number and (item.Product == true) == product then
			return item
		end
	end
	return nil
end

-- Přesné šance s passem Rare Hunter a bez něj. entries = houby biomu. Vrací řádky { název, bez passu, s passem } v procentech.
function Premium.HunterOdds(entries, luck)
	local rows, order = {}, {}
	local upgrades = { Luck = luck or 0 }
	for column, pass in ipairs({ false, true }) do
		local total, sums = 0, {}
		for _, entry in ipairs(entries) do
			local data = MushroomData[entry.id]
			local weight = entry.chance * Progression.RarityWeight(data.RarityLevel, upgrades, pass)
			total += weight
			sums[data.Rarity] = (sums[data.Rarity] or 0) + weight
			if not rows[data.Rarity] then
				rows[data.Rarity] = { data.Rarity, 0, 0, Level = data.RarityLevel }
				table.insert(order, rows[data.Rarity])
			end
		end
		for rarity, weight in pairs(sums) do
			rows[rarity][column + 1] = weight / total * 100
		end
	end
	table.sort(order, function(a, b)
		return a.Level < b.Level
	end)
	local sizes = {}
	for index, tier in ipairs(Variants.Tiers) do
		sizes[index] = { tier.Label, 0, 0 }
	end
	for column, pass in ipairs({ false, true }) do
		local total = 0
		for _, tier in ipairs(Variants.Tiers) do
			total += tier.Chance * Progression.RarityWeight(tier.Rarity, upgrades, pass)
		end
		for index, tier in ipairs(Variants.Tiers) do
			sizes[index][column + 1] = tier.Chance * Progression.RarityWeight(tier.Rarity, upgrades, pass) / total * 100
		end
	end
	return order, sizes
end

return Premium
