-- Všechno, co se dá dát do batohu a prodat: houby a k nim lesní plody a žaludy.
local Book = require(script.Parent:WaitForChild("Book"))
local Cooking = require(script.Parent:WaitForChild("Cooking"))
local Fishing = require(script.Parent:WaitForChild("Fishing"))
local Materials = require(script.Parent:WaitForChild("Materials"))
local MushroomData = require(script.Parent:WaitForChild("MushroomData"))

local Items = {}

Items.GoodsOrder = { "Blueberry", "Acorn", "Plum", "Apple", "Pear", "Walnut", "Cherry" }

Items.Goods = {
	Blueberry = {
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
}

-- Věci, které vypadnou Shelbymu z batohu: { id, cena od-do, co Shelby řekne za vrácení, barva }.
-- Některé se dají i používat, viz Hotbar.Tools.
local LOST = {
	{ "LostWatch", 90, 160, "My pocket watch! I was already late. For everything.", Color3.fromRGB(255, 198, 46) },
	{ "LostKey", 60, 120, "My key! Do not ask what it opens. Really. Do not.", Color3.fromRGB(176, 188, 192) },
	{ "LostMug", 50, 100, "My favourite mug! Tea tastes wrong without it.", Color3.fromRGB(232, 85, 59) },
	{ "LostCompass", 90, 170, "So that is why I kept walking in circles.", Color3.fromRGB(214, 158, 60) },
	{ "LostLantern", 80, 150, "Finally! I have been sleeping with my eyes open. It was dark either way.", Color3.fromRGB(255, 210, 106) },
	{ "LostSpyglass", 110, 200, "Now I can see the next customer. Three days before he gets here.", Color3.fromRGB(176, 110, 60) },
	{ "LostWhistle", 60, 110, "Good. I thought the silence was coming from me.", Color3.fromRGB(150, 180, 200) },
	{ "LostCoin", 70, 140, "Heads, I say thank you. Tails, I say it slowly.", Color3.fromRGB(245, 200, 90) },
	{ "LostLetter", 40, 90, "You did not read it, did you? Your face says you did.", Color3.fromRGB(246, 234, 210) },
	{ "LostSock", 20, 45, "My sock! I only have the one. And no feet, but still.", Color3.fromRGB(212, 86, 110) },
	{ "LostSpoon", 25, 55, "It was straight before I met soup.", Color3.fromRGB(190, 200, 208) },
	{ "LostDuck", 45, 95, "Captain Quack! We do not talk about the pond.", Color3.fromRGB(255, 214, 60) },
}
-- Co se dá ukrást v Shelbyho domečku: { id, cena od-do, barva }. Obchodníci kradené nekoupí, jen market.
local STOLEN = {
	{ "StolenTeapot", 260, 420, Color3.fromRGB(196, 206, 216) },
	{ "StolenPortrait", 340, 560, Color3.fromRGB(150, 96, 60) },
	{ "StolenVase", 420, 700, Color3.fromRGB(140, 220, 240) },
	{ "StolenSnail", 700, 1100, Color3.fromRGB(255, 198, 46) },
	{ "StolenRecipe", 500, 820, Color3.fromRGB(126, 217, 87) },
}
-- Věci z domácností ve vesnici: { id, barva }.
local HOUSEHOLD = {
	{ "Plate", Color3.fromRGB(178, 186, 194) },
	{ "BreadLoaf", Color3.fromRGB(206, 142, 72) },
	{ "OldBook", Color3.fromRGB(122, 64, 52) },
	{ "CheeseWheel", Color3.fromRGB(246, 196, 84) },
	{ "Candlestick", Color3.fromRGB(214, 164, 76) },
	{ "HandMirror", Color3.fromRGB(190, 214, 226) },
	{ "Goblet", Color3.fromRGB(255, 198, 46) },
	{ "Hourglass", Color3.fromRGB(226, 196, 140) },
	{ "MusicBox", Color3.fromRGB(146, 84, 120) },
	{ "JewelBox", Color3.fromRGB(120, 60, 160) },
	{ "Horseshoe", Color3.fromRGB(150, 158, 170) },
	{ "LeatherRoll", Color3.fromRGB(150, 92, 54) },
	{ "SilkThread", Color3.fromRGB(226, 120, 150) },
}
Items.LostOrder, Items.StolenOrder, Items.HouseholdOrder = {}, {}, {}
local function thing(info, color)
	return {
		Level = 1,
		RarityLevel = 1,
		MinValue = info[2],
		MaxValue = info[3],
		RewardData = { XP = { Min = 5, Max = 10 } },
		Round = true,
		CapColor = color,
		StemColor = Color3.fromRGB(28, 43, 42),
	}
end
for _, info in ipairs(LOST) do
	local item = thing(info, info[5])
	item.Lost, item.Thanks = true, info[4]
	item.Rarity, item.RarityColor = "Shelby's lost item", Color3.fromRGB(47, 156, 146)
	Items.Goods[info[1]] = item
	table.insert(Items.LostOrder, info[1])
end
for _, info in ipairs(STOLEN) do
	local item = thing(info, info[4])
	item.Stolen = true
	item.Rarity, item.RarityColor = "Valuable", Color3.fromRGB(122, 54, 100)
	Items.Goods[info[1]] = item
	table.insert(Items.StolenOrder, info[1])
end
for _, info in ipairs(HOUSEHOLD) do
	local item = thing({ info[1], 10, 16 }, info[2])
	item.Household = true
	item.Rarity, item.RarityColor = "Household", Color3.fromRGB(120, 88, 58)
	Items.Goods[info[1]] = item
	table.insert(Items.HouseholdOrder, info[1])
end

-- Další plody: { id, roste na stromě, level, cena od-do, zkušenosti od-do, barva }.
local MORE = {
	{ "Raspberry", false, 1, 10, 22, 4, 7, Color3.fromRGB(224, 50, 90) },
	{ "Strawberry", false, 1, 14, 28, 5, 8, Color3.fromRGB(232, 38, 60) },
	{ "Elderberry", false, 2, 18, 34, 6, 9, Color3.fromRGB(44, 30, 70) },
	{ "Frostberry", false, 3, 30, 60, 10, 16, Color3.fromRGB(127, 216, 255) },
	{ "PricklyPear", false, 6, 55, 110, 20, 30, Color3.fromRGB(224, 64, 110) },
	{ "SeaGrape", false, 8, 80, 150, 26, 38, Color3.fromRGB(138, 95, 192) },
	{ "Glowberry", false, 10, 110, 220, 34, 50, Color3.fromRGB(255, 138, 240) },
	{ "Blackberry", false, 15, 140, 280, 48, 70, Color3.fromRGB(58, 37, 80) },
	{ "Cranberry", false, 15, 160, 310, 52, 76, Color3.fromRGB(200, 33, 60) },
	{ "Rosehip", false, 20, 260, 480, 86, 126, Color3.fromRGB(240, 86, 46) },
	{ "Grapes", false, 24, 340, 640, 110, 160, Color3.fromRGB(122, 63, 168) },
	{ "Emberberry", false, 28, 420, 800, 140, 200, Color3.fromRGB(255, 138, 42) },
	{ "Starberry", false, 33, 700, 1300, 230, 320, Color3.fromRGB(255, 232, 138) },
	{ "Carrot", false, 1, 5, 9, 2, 3, Color3.fromRGB(231, 123, 44) },
	{ "Corn", false, 1, 6, 11, 2, 4, Color3.fromRGB(240, 196, 58) },
	{ "Pumpkin", false, 1, 11, 19, 3, 5, Color3.fromRGB(224, 138, 46) },
	{ "BeeHoney", false, 1, 60, 120, 14, 22, Color3.fromRGB(255, 181, 46) },
	{ "RawSlime", false, 1, 20, 36, 5, 8, Color3.fromRGB(126, 217, 87) },
	{ "Stinger", false, 1, 14, 26, 4, 7, Color3.fromRGB(70, 58, 54) },
	{ "Worm", false, 1, 3, 6, 2, 3, Color3.fromRGB(214, 120, 112) },
	{ "Chestnut", true, 1, 20, 38, 5, 9, Color3.fromRGB(122, 66, 36) },
	{ "SnowPear", true, 3, 36, 70, 11, 18, Color3.fromRGB(214, 236, 246) },
	{ "Fig", true, 6, 70, 140, 22, 34, Color3.fromRGB(108, 60, 110) },
	{ "Lemon", true, 6, 60, 120, 20, 32, Color3.fromRGB(250, 214, 50) },
	{ "PalmNut", true, 8, 95, 180, 28, 42, Color3.fromRGB(122, 79, 48) },
	{ "Mango", true, 8, 100, 190, 30, 44, Color3.fromRGB(255, 160, 60) },
	{ "Orange", true, 10, 130, 250, 38, 56, Color3.fromRGB(255, 140, 30) },
	{ "Pawpaw", true, 15, 180, 340, 56, 82, Color3.fromRGB(168, 190, 70) },
	{ "Peach", true, 20, 300, 560, 94, 136, Color3.fromRGB(255, 176, 130) },
	{ "Pomegranate", true, 24, 380, 720, 118, 170, Color3.fromRGB(204, 46, 66) },
	{ "Dragonfruit", true, 28, 500, 950, 150, 215, Color3.fromRGB(236, 50, 130) },
	{ "Starfruit", true, 33, 850, 1600, 250, 345, Color3.fromRGB(250, 220, 90) },
}
for _, info in ipairs(MORE) do
	local id, tree, color = info[1], info[2], info[8]
	Items.Goods[id] = {
		Level = info[3],
		Rarity = tree and "Tree fruit" or "Forest fruit",
		RarityColor = color:Lerp(Color3.new(0, 0, 0), 0.25),
		RarityLevel = math.clamp(1 + math.floor(info[3] / 10), 1, 4),
		MinValue = info[4],
		MaxValue = info[5],
		RewardData = { XP = { Min = info[6], Max = info[7] } },
		Round = true,
		CapColor = color,
		StemColor = Color3.fromRGB(98, 160, 70),
	}
	table.insert(Items.GoodsOrder, id)
end

Items.Goods.Stinger.Rarity = "Sharp find"
Items.Goods.Worm.Rarity = "Fishing bait"

-- Ryby (viz Fishing). Kupuje je jen rybář Finn.
Items.FishOrder = Fishing.Order
for _, id in ipairs(Fishing.Order) do
	local fish = Fishing.Fish[id]
	Items.Goods[id] = {
		Fish = true,
		Zone = fish.Zone,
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
		Tint = fish.Tint,
		Bait = fish.Bait,
	}
	table.insert(Items.GoodsOrder, id)
end

-- Rudy, dřevo a byliny. Kdo je smí sbírat, rozhoduje level profese (viz GatherService).
for _, id in ipairs(Materials.Order) do
	local info = Materials.List[id]
	local step = info.Step or math.clamp(1 + math.floor(info.Level / 9), 1, 5)
	Items.Goods[id] = {
		Material = true,
		Level = 1,
		Rarity = ({ "Common", "Uncommon", "Rare", "Epic", "Legendary" })[step],
		RarityColor = info.Color:Lerp(Color3.new(0, 0, 0), 0.25),
		RarityLevel = step,
		MinValue = info.Value,
		MaxValue = math.ceil(info.Value * 1.3),
		RewardData = { XP = { Min = math.ceil(info.XP / 4), Max = math.ceil(info.XP / 3) } },
		CapColor = info.Color,
		StemColor = info.Color,
	}
	table.insert(Items.GoodsOrder, id)
end

-- Jídla a lektvary z kotlíku, každé obyčejné a skvěle vyvedené.
Items.MealOrder = {}
for _, meal in ipairs(Cooking.List) do
	for _, fine in ipairs({ false, true }) do
		local id = (fine and "Fine" or "") .. meal.Id
		Items.Goods[id] = {
			Meal = true,
			Level = meal.Level,
			Rarity = fine and "Fine meal" or "Meal",
			RarityColor = fine and Color3.fromRGB(214, 160, 40) or Color3.fromRGB(176, 104, 60),
			RarityLevel = fine and 3 or 2,
			MinValue = meal.Value * (fine and 2 or 1),
			MaxValue = meal.Value * (fine and 2 or 1),
			RewardData = { XP = { Min = 0, Max = 0 } },
			CapColor = meal.Color,
			StemColor = meal.Color,
		}
		table.insert(Items.MealOrder, id)
		table.insert(Items.GoodsOrder, id)
	end
end

-- Předměty jsou až na konci.
for _, list in ipairs({ Items.LostOrder, Items.StolenOrder, Items.HouseholdOrder }) do
	for _, id in ipairs(list) do
		table.insert(Items.GoodsOrder, id)
	end
end

for id, item in pairs(Items.Goods) do
	Book.Worth(item, id)
end

-- Kategorie v Dexu. Bossové jsou houby s životy.
function Items.Category(id)
	local mushroom = MushroomData[id]
	if mushroom then
		return mushroom.MinHP and "Bosses" or "Mushrooms"
	end
	local item = Items.Goods[id]
	return item.Material and "Materials" or item.Meal and "Meals" or (item.Lost or item.Stolen or item.Household or id == "Stinger" or id == "Worm") and "Items" or item.Fish and "Fish" or "Fruit"
end

function Items.IsMushroom(id)
	return MushroomData[id] ~= nil
end

function Items.Get(id)
	return MushroomData[id] or Items.Goods[id]
end

return Items
