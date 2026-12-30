-- Všechno, co se dá dát do batohu a prodat: houby a k nim lesní plody a žaludy.
local MushroomData = require(script.Parent:WaitForChild("MushroomData"))

local Items = {}

Items.GoodsOrder = { "Blueberry", "Acorn" }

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
}

function Items.IsMushroom(id)
	return MushroomData[id] ~= nil
end

function Items.Get(id)
	return MushroomData[id] or Items.Goods[id]
end

return Items
