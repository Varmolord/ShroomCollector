-- Všechno, co se dá dát do batohu a prodat: houby a k nim lesní plody a žaludy.
local Fishing = require(script.Parent:WaitForChild("Fishing"))
local MushroomData = require(script.Parent:WaitForChild("MushroomData"))

local Items = {}

Items.GoodsOrder = { "Blueberry", "Acorn", "Plum", "Apple", "Pear", "Walnut", "Cherry", "LostWatch", "LostKey", "LostMug" }
Items.LostOrder = { "LostWatch", "LostKey", "LostMug" } -- co může Shelbymu vypadnout z batohu

Items.Goods = {
	Blueberry = {
		Name = "Blueberries",
		Source = "Blueberry bushes",
		Level = 1,
		Rarity = "Forest fruit",
		RarityColor = Color3.fromRGB(52, 74, 150),
		RarityLevel = 1,
		MinValue = 8,
		MaxValue = 18,
		RewardData = { XP = { Min = 4, Max = 7 } },
		Round = true, -- ikona je kulatý plod, ne houba
		CapColor = Color3.fromRGB(63, 86, 176),
		StemColor = Color3.fromRGB(61, 122, 74),
	},
	Acorn = {
		Name = "Acorn",
		Source = "Dropped by squirrels",
		Level = 1,
		Rarity = "Squirrel loot",
		RarityColor = Color3.fromRGB(138, 84, 40),
		RarityLevel = 1,
		MinValue = 12,
		MaxValue = 25,
		RewardData = { XP = { Min = 3, Max = 6 } },
		Round = true,
		CapColor = Color3.fromRGB(185, 121, 63),
		StemColor = Color3.fromRGB(107, 74, 48),
	},
	Plum = {
		Name = "Plum",
		Source = "Plum trees",
		Tree = "Plum tree",
		Level = 1,
		Rarity = "Tree fruit",
		RarityColor = Color3.fromRGB(98, 58, 142),
		RarityLevel = 1,
		MinValue = 10,
		MaxValue = 22,
		RewardData = { XP = { Min = 3, Max = 6 } },
		Round = true,
		CapColor = Color3.fromRGB(98, 58, 142),
		StemColor = Color3.fromRGB(98, 160, 70),
	},
	Apple = {
		Name = "Apple",
		Source = "Apple trees",
		Tree = "Apple tree",
		Level = 1,
		Rarity = "Tree fruit",
		RarityColor = Color3.fromRGB(168, 40, 38),
		RarityLevel = 1,
		MinValue = 15,
		MaxValue = 30,
		RewardData = { XP = { Min = 4, Max = 7 } },
		Round = true,
		CapColor = Color3.fromRGB(208, 48, 44),
		StemColor = Color3.fromRGB(98, 160, 70),
	},
	Pear = {
		Name = "Pear",
		Source = "Pear trees",
		Tree = "Pear tree",
		Level = 1,
		Rarity = "Tree fruit",
		RarityColor = Color3.fromRGB(120, 124, 30),
		RarityLevel = 1,
		MinValue = 18,
		MaxValue = 34,
		RewardData = { XP = { Min = 4, Max = 8 } },
		Round = true,
		CapColor = Color3.fromRGB(196, 204, 74),
		StemColor = Color3.fromRGB(92, 66, 46),
	},
	Walnut = {
		Name = "Walnut",
		Source = "Walnut trees",
		Tree = "Walnut tree",
		Level = 1,
		Rarity = "Tree fruit",
		RarityColor = Color3.fromRGB(128, 86, 50),
		RarityLevel = 1,
		MinValue = 20,
		MaxValue = 38,
		RewardData = { XP = { Min = 5, Max = 8 } },
		Round = true,
		CapColor = Color3.fromRGB(168, 120, 74),
		StemColor = Color3.fromRGB(132, 90, 54),
	},
	Cherry = {
		Name = "Cherries",
		Source = "Cherry trees",
		Tree = "Cherry tree",
		Level = 1,
		Rarity = "Tree fruit",
		RarityColor = Color3.fromRGB(176, 24, 50),
		RarityLevel = 1,
		MinValue = 60,
		MaxValue = 120,
		RewardData = { XP = { Min = 25, Max = 40 } },
		Round = true,
		CapColor = Color3.fromRGB(200, 28, 56),
		StemColor = Color3.fromRGB(92, 66, 46),
	},
	LostWatch = {
		Name = "Pocket watch",
		Source = "Falls out of Shelby's pack",
		Lost = true, -- ztracená věc: Shelby za vrácení odmění víc, než kolik by zaplatil
		Thanks = "My pocket watch! I was already late. For everything.",
		Level = 1,
		Rarity = "Shelby's lost item",
		RarityColor = Color3.fromRGB(47, 156, 146),
		RarityLevel = 1,
		MinValue = 90,
		MaxValue = 160,
		RewardData = { XP = { Min = 5, Max = 10 } },
		Round = true,
		CapColor = Color3.fromRGB(255, 198, 46),
		StemColor = Color3.fromRGB(28, 43, 42),
	},
	LostKey = {
		Name = "Old key",
		Source = "Falls out of Shelby's pack",
		Lost = true, -- ztracená věc: Shelby za vrácení odmění víc, než kolik by zaplatil
		Thanks = "My key! Do not ask what it opens. I forgot.",
		Level = 1,
		Rarity = "Shelby's lost item",
		RarityColor = Color3.fromRGB(47, 156, 146),
		RarityLevel = 1,
		MinValue = 60,
		MaxValue = 120,
		RewardData = { XP = { Min = 5, Max = 10 } },
		Round = true,
		CapColor = Color3.fromRGB(176, 188, 192),
		StemColor = Color3.fromRGB(28, 43, 42),
	},
	LostMug = {
		Name = "Tea mug",
		Source = "Falls out of Shelby's pack",
		Lost = true, -- ztracená věc: Shelby za vrácení odmění víc, než kolik by zaplatil
		Thanks = "My favourite mug! Tea tastes wrong without it.",
		Level = 1,
		Rarity = "Shelby's lost item",
		RarityColor = Color3.fromRGB(47, 156, 146),
		RarityLevel = 1,
		MinValue = 50,
		MaxValue = 100,
		RewardData = { XP = { Min = 5, Max = 10 } },
		Round = true,
		CapColor = Color3.fromRGB(232, 85, 59),
		StemColor = Color3.fromRGB(28, 43, 42),
	},
}

-- Další plody: { jméno, odkud je, strom, level, cena od-do, zkušenosti od-do, barva }.
local MORE = {
	{ "Raspberry", "Raspberries", "Raspberry bushes", false, 1, 10, 22, 4, 7, Color3.fromRGB(224, 50, 90) },
	{ "Strawberry", "Strawberries", "Strawberry patches", false, 1, 14, 28, 5, 8, Color3.fromRGB(232, 38, 60) },
	{ "Elderberry", "Elderberries", "Elderberry shrubs", false, 2, 18, 34, 6, 9, Color3.fromRGB(44, 30, 70) },
	{ "Frostberry", "Frostberries", "Frostberry bushes", false, 3, 30, 60, 10, 16, Color3.fromRGB(127, 216, 255) },
	{ "PricklyPear", "Prickly pears", "Prickly pear cacti", false, 6, 55, 110, 20, 30, Color3.fromRGB(224, 64, 110) },
	{ "SeaGrape", "Sea grapes", "Sea grape bushes", false, 8, 80, 150, 26, 38, Color3.fromRGB(138, 95, 192) },
	{ "Glowberry", "Glowberries", "Glowberry bushes", false, 10, 110, 220, 34, 50, Color3.fromRGB(255, 138, 240) },
	{ "Blackberry", "Blackberries", "Blackberry bushes", false, 15, 140, 280, 48, 70, Color3.fromRGB(58, 37, 80) },
	{ "Cranberry", "Cranberries", "Cranberry bogs", false, 15, 160, 310, 52, 76, Color3.fromRGB(200, 33, 60) },
	{ "Rosehip", "Rosehips", "Wild rose bushes", false, 20, 260, 480, 86, 126, Color3.fromRGB(240, 86, 46) },
	{ "Grapes", "Grapes", "Royal vineyards", false, 24, 340, 640, 110, 160, Color3.fromRGB(122, 63, 168) },
	{ "Emberberry", "Emberberries", "Ember bushes", false, 28, 420, 800, 140, 200, Color3.fromRGB(255, 138, 42) },
	{ "Starberry", "Starberries", "Starberry bushes", false, 33, 700, 1300, 230, 320, Color3.fromRGB(255, 232, 138) },
	{ "BeeHoney", "Honey", "Bee hives", false, 1, 60, 120, 14, 22, Color3.fromRGB(255, 181, 46) },
	{ "Chestnut", "Chestnut", "Chestnut trees", "Chestnut tree", 1, 20, 38, 5, 9, Color3.fromRGB(122, 66, 36) },
	{ "SnowPear", "Snow pear", "Snow pear trees", "Snow pear tree", 3, 36, 70, 11, 18, Color3.fromRGB(214, 236, 246) },
	{ "Fig", "Fig", "Fig trees", "Fig tree", 6, 70, 140, 22, 34, Color3.fromRGB(108, 60, 110) },
	{ "Lemon", "Lemon", "Lemon trees", "Lemon tree", 6, 60, 120, 20, 32, Color3.fromRGB(250, 214, 50) },
	{ "PalmNut", "Coconut", "Coconut palms", "Coconut palm", 8, 95, 180, 28, 42, Color3.fromRGB(122, 79, 48) },
	{ "Mango", "Mango", "Mango trees", "Mango tree", 8, 100, 190, 30, 44, Color3.fromRGB(255, 160, 60) },
	{ "Orange", "Orange", "Orange trees", "Orange tree", 10, 130, 250, 38, 56, Color3.fromRGB(255, 140, 30) },
	{ "Pawpaw", "Pawpaw", "Pawpaw trees", "Pawpaw tree", 15, 180, 340, 56, 82, Color3.fromRGB(168, 190, 70) },
	{ "Peach", "Peach", "Peach trees", "Peach tree", 20, 300, 560, 94, 136, Color3.fromRGB(255, 176, 130) },
	{ "Pomegranate", "Pomegranate", "Pomegranate trees", "Pomegranate tree", 24, 380, 720, 118, 170, Color3.fromRGB(204, 46, 66) },
	{ "Dragonfruit", "Dragonfruit", "Dragonfruit trees", "Dragonfruit tree", 28, 500, 950, 150, 215, Color3.fromRGB(236, 50, 130) },
	{ "Starfruit", "Starfruit", "Starfruit trees", "Starfruit tree", 33, 850, 1600, 250, 345, Color3.fromRGB(250, 220, 90) },
}
for _, info in ipairs(MORE) do
	local id, tree, color = info[1], info[4], info[10]
	Items.Goods[id] = {
		Name = info[2],
		Source = info[3],
		Tree = tree or nil,
		Level = info[5],
		Rarity = tree and "Tree fruit" or "Forest fruit",
		RarityColor = color:Lerp(Color3.new(0, 0, 0), 0.25),
		RarityLevel = math.clamp(1 + math.floor(info[5] / 10), 1, 4),
		MinValue = info[6],
		MaxValue = info[7],
		RewardData = { XP = { Min = info[8], Max = info[9] } },
		Round = true,
		CapColor = color,
		StemColor = Color3.fromRGB(98, 160, 70),
	}
	table.insert(Items.GoodsOrder, #Items.GoodsOrder - #Items.LostOrder + 1, id)
end

-- Ryby (viz Fishing). Kupuje je jen rybář Finn.
Items.FishOrder = Fishing.Order
for _, id in ipairs(Fishing.Order) do
	local fish = Fishing.Fish[id]
	Items.Goods[id] = {
		Name = fish.Name,
		Fish = true,
		Zone = fish.Zone,
		Source = fish.Zone and "Fishing" or "Fishing anywhere",
		Level = fish.Level,
		Rarity = fish.Rarity,
		RarityColor = fish.Color:Lerp(Color3.new(0, 0, 0), 0.25),
		RarityLevel = fish.RarityLevel,
		MinValue = fish.Value,
		MaxValue = fish.Value * 2,
		RewardData = { XP = { Min = fish.XP, Max = fish.XP + math.ceil(fish.XP * 0.4) } },
		CapColor = fish.Color,
		StemColor = fish.Color,
		Icon = fish.Model,
	}
	table.insert(Items.GoodsOrder, #Items.GoodsOrder - #Items.LostOrder + 1, id)
end

-- Kategorie v Dexu. Bossové jsou houby s životy.
function Items.Category(id)
	local mushroom = MushroomData[id]
	if mushroom then
		return mushroom.MinHP and "Bosses" or "Mushrooms"
	end
	local item = Items.Goods[id]
	return (item.Lost or item.Stolen) and "Items" or item.Fish and "Fish" or "Fruit"
end

function Items.IsMushroom(id)
	return MushroomData[id] ~= nil
end

function Items.Get(id)
	return MushroomData[id] or Items.Goods[id]
end

return Items
