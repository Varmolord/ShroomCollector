-- Jídla a lektvary z kotlíku. Steps je postup z receptu, hráč ho dělá vlastníma rukama (viz Crafting a Ui/CraftScene).
-- Items = suroviny, Color = barva hotového vývaru, Glass = lektvar v lahvičce místo misky,
-- Status = co jídlo dělá (viz Auras), Seconds = jak dlouho.
local Cooking = {}

local rgb = Color3.fromRGB

Cooking.FineBoost = 1.6 -- kolikrát déle působí jídlo vyvedené skvěle

Cooking.List = {
	{ Id = "MushroomSoup", Name = "Mushroom soup", Level = 1, Color = rgb(214, 170, 110), Value = 60, Seconds = 25,
		Items = { { "Button", 4 }, { "Acorn", 2 } },
		Status = { Name = "Warm belly", Text = "Healing", Heal = 4 },
		Steps = { { "Add", "Button" }, { "Boil", 6 }, { "Grind", "Acorn" }, { "Add", "Acorn" }, { "Stir", 4 }, { "Pour" } } },
	{ Id = "BerryTea", Name = "Berry tea", Level = 2, Color = rgb(150, 70, 170), Value = 80, Seconds = 150,
		Items = { { "Blueberry", 6 }, { "Honey", 3 } },
		Status = { Name = "Wide awake", Text = "Energy returns 60% faster", Energy = 1.6 },
		Steps = { { "Boil", 5 }, { "Grind", "Blueberry" }, { "Add", "Blueberry" }, { "Stir", 3 }, { "Add", "Honey" }, { "Stir", -3 }, { "Pour" } } },
	{ Id = "AppleStew", Name = "Apple stew", Level = 4, Color = rgb(208, 104, 58), Value = 150, Seconds = 150,
		Items = { { "Apple", 3 }, { "Walnut", 2 }, { "Red", 4 } },
		Status = { Name = "Thick skin", Text = "You take 20% less damage", Guard = 0.2 },
		Steps = { { "Add", "Red" }, { "Boil", 6 }, { "Add", "Apple" }, { "Stir", 4 }, { "Grind", "Walnut" }, { "Add", "Walnut" }, { "Boil", 5 }, { "Pour" } } },
	{ Id = "CactusChili", Name = "Cactus chili", Level = 6, Color = rgb(222, 64, 36), Value = 260, Seconds = 150,
		Items = { { "Cactus", 4 }, { "PricklyPear", 3 }, { "Red", 3 } },
		Status = { Name = "On fire", Text = "+20% damage, no cold", Power = 1.2, Resist = "Cold" },
		Steps = { { "Grind", "PricklyPear" }, { "Add", "PricklyPear" }, { "Boil", 7 }, { "Add", "Cactus" }, { "Stir", 5 }, { "Add", "Red" }, { "Stir", -3 }, { "Pour" } } },
	{ Id = "LemonCooler", Name = "Lemon cooler", Level = 8, Color = rgb(238, 222, 90), Glass = true, Value = 330, Seconds = 180,
		Items = { { "Lemon", 4 }, { "Shell", 3 }, { "SeaGrape", 3 } },
		Status = { Name = "Sea breeze", Text = "+15% speed, no heat", Speed = 0.15, Resist = "Heat" },
		Steps = { { "Add", "Lemon" }, { "Stir", 4 }, { "Grind", "Shell" }, { "Add", "Shell" }, { "Boil", 5 }, { "Add", "SeaGrape" }, { "Stir", -4 }, { "Pour" } } },
	{ Id = "CandyPotion", Name = "Candy potion", Level = 10, Color = rgb(255, 120, 190), Glass = true, Value = 480, Seconds = 180,
		Items = { { "Candy", 4 }, { "Orange", 3 }, { "Glowberry", 4 } },
		Status = { Name = "Bright idea", Text = "+40% XP from picking", XP = 1.4 },
		Steps = { { "Boil", 5 }, { "Add", "Candy" }, { "Stir", 5 }, { "Grind", "Glowberry" }, { "Add", "Glowberry" }, { "Stir", -5 }, { "Add", "Orange" }, { "Boil", 6 }, { "Pour" } } },
	{ Id = "SwampBrew", Name = "Swamp brew", Level = 15, Color = rgb(120, 170, 60), Glass = true, Value = 700, Seconds = 180,
		Items = { { "Bog", 5 }, { "Pawpaw", 3 }, { "Lilypad", 3 } },
		Status = { Name = "Troll blood", Text = "Healing, and 15% less damage", Heal = 2, Guard = 0.15 },
		Steps = { { "Add", "Bog" }, { "Boil", 8 }, { "Grind", "Pawpaw" }, { "Add", "Pawpaw" }, { "Stir", 6 }, { "Add", "Lilypad" }, { "Boil", 5 }, { "Stir", -4 }, { "Pour" } } },
	{ Id = "KnightStew", Name = "Knight's stew", Level = 24, Color = rgb(150, 60, 50), Value = 1500, Seconds = 200,
		Items = { { "Shield", 5 }, { "Grapes", 4 }, { "Rosehip", 4 } },
		Status = { Name = "Knight's courage", Text = "+25% damage, 15% less damage taken", Power = 1.25, Guard = 0.15 },
		Steps = { { "Add", "Grapes" }, { "Boil", 7 }, { "Grind", "Rosehip" }, { "Add", "Rosehip" }, { "Stir", 6 }, { "Add", "Shield" }, { "Boil", 8 }, { "Stir", -5 }, { "Pour" } } },
	{ Id = "StarElixir", Name = "Star elixir", Level = 33, Color = rgb(150, 150, 255), Glass = true, Value = 4000, Seconds = 220,
		Items = { { "Star", 4 }, { "Starfruit", 4 }, { "Moon", 3 } },
		Status = { Name = "Falling star", Text = "+35% damage, endless energy", Power = 1.35, Energy = 2.2, Speed = 0.08 },
		Steps = { { "Boil", 6 }, { "Grind", "Star" }, { "Add", "Star" }, { "Stir", 6 }, { "Add", "Moon" }, { "Boil", 8 }, { "Stir", -6 }, { "Grind", "Starfruit" }, { "Add", "Starfruit" }, { "Stir", 4 }, { "Pour" } } },
}

local byId = {}
for _, meal in ipairs(Cooking.List) do
	byId[meal.Id] = { Meal = meal, Fine = false }
	byId["Fine" .. meal.Id] = { Meal = meal, Fine = true }
end

function Cooking.Get(id)
	return byId[id] and byId[id].Meal or nil
end

-- Hotové jídlo: recept, jestli je vyvedené skvěle, a jak dlouho působí. Pro cokoli jiného nil.
function Cooking.Of(id)
	local info = byId[id]
	if not info then
		return nil
	end
	return info.Meal, info.Fine, math.floor(info.Meal.Seconds * (info.Fine and Cooking.FineBoost or 1) + 0.5)
end

-- Kolik porcí a jaké jídlo vznikne podle známky (viz Crafting.Tier).
function Cooking.Result(meal, tier)
	return (tier >= 3 and "Fine" or "") .. meal.Id, ({ 1, 2, 2, 3 })[tier]
end

return Cooking
