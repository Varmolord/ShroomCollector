-- Všechno, co se dá dát do batohu a prodat: houby a k nim lesní plody a žaludy.
local MushroomData = require(script.Parent:WaitForChild("MushroomData"))

local Items = {}

Items.GoodsOrder = { "Blueberry", "Acorn", "Plum", "Apple", "Pear", "Walnut", "Cherry" }

Items.Goods = {
	Blueberry = {
		Name = "Blueberries",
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
}

function Items.IsMushroom(id)
	return MushroomData[id] ~= nil
end

function Items.Get(id)
	return MushroomData[id] or Items.Goods[id]
end

return Items
