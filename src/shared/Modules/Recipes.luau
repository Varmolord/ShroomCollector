-- Výroba u kováře Brama. Items = co se bere z batohu, Supplies = zásoby (sliz všechno drží pohromadě).
-- Rarita a staty hotového kusu se losují, výroba má ale o něco větší štěstí než náhodný nález.
local Recipes = {}

Recipes.Luck = 2
Recipes.FuseCount = 3 -- kolik kusů stejné rarity se slepí v jeden vzácnější
Recipes.FuseSlime = 2

Recipes.List = {
	{ Base = "GardenGloves", Coins = 150, Items = { { "Moss", 5 }, { "Acorn", 3 } }, Supplies = { { "Slime", 1 } } },
	{ Base = "MudBoots", Coins = 180, Items = { { "Morel", 5 }, { "Walnut", 3 } }, Supplies = { { "Slime", 1 }, { "Nails", 2 } } },
	{ Base = "CloverCharm", Coins = 220, Items = { { "Red", 6 }, { "Blueberry", 6 } }, Supplies = { { "Slime", 1 }, { "Rope", 1 } } },
	{ Base = "TrailPack", Coins = 260, Items = { { "Honey", 6 }, { "Apple", 4 } }, Supplies = { { "Slime", 2 }, { "Rope", 2 } } },
	{ Base = "BambooRod", Coins = 900, Items = { { "Snowcap", 6 }, { "FishTrout", 2 } }, Supplies = { { "Slime", 2 }, { "Rope", 2 } } },
	{ Base = "ReefRod", Coins = 4200, Items = { { "Coral", 8 }, { "FishCoralclown", 3 } }, Supplies = { { "Slime", 3 }, { "Rope", 3 }, { "Nails", 3 } } },
	{ Base = "BarkGloves", Coins = 2600, Items = { { "Cactus", 8 }, { "Fig", 4 } }, Supplies = { { "Slime", 3 }, { "Nails", 5 } } },
	{ Base = "TrailBoots", Coins = 2800, Items = { { "Coconut", 8 }, { "PalmNut", 4 } }, Supplies = { { "Slime", 3 }, { "Rope", 3 } } },
	{ Base = "AmberCharm", Coins = 3600, Items = { { "Crystal", 8 }, { "Glowberry", 6 } }, Supplies = { { "Slime", 3 }, { "Rope", 2 } } },
	{ Base = "CanvasPack", Coins = 4200, Items = { { "Candy", 8 }, { "Orange", 5 } }, Supplies = { { "Slime", 4 }, { "Rope", 5 } } },
	{ Base = "ClockworkRod", Coins = 15000, Items = { { "Bog", 10 }, { "FishBogeel", 3 } }, Supplies = { { "Slime", 5 }, { "Nails", 10 }, { "Gem", 1 } } },
	{ Base = "KnightGloves", Coins = 22000, Items = { { "Shield", 10 }, { "Grapes", 6 } }, Supplies = { { "Slime", 5 }, { "Nails", 10 }, { "Gem", 1 } } },
	{ Base = "CloudBoots", Coins = 24000, Items = { { "Squire", 10 }, { "Peach", 6 } }, Supplies = { { "Slime", 5 }, { "Rope", 6 }, { "Gem", 1 } } },
	{ Base = "GrandPack", Coins = 30000, Items = { { "Tower", 10 }, { "Pomegranate", 6 } }, Supplies = { { "Slime", 6 }, { "Rope", 10 }, { "Gem", 1 } } },
	{ Base = "StarCharm", Coins = 38000, Items = { { "Obsidian", 10 }, { "Emberberry", 8 } }, Supplies = { { "Slime", 6 }, { "Rope", 4 }, { "Gem", 2 } } },
}

function Recipes.Get(base)
	for _, recipe in ipairs(Recipes.List) do
		if recipe.Base == base then
			return recipe
		end
	end
	return nil
end

return Recipes
