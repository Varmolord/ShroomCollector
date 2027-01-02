-- Výroba u kováře Brama. Items = co se bere z batohu, Supplies = zásoby (sliz všechno drží pohromadě).
-- Rarita a staty hotového kusu se losují, o štěstí rozhoduje ruční práce (viz Crafting).
local Equipment = require(script.Parent:WaitForChild("Equipment"))
local Tack = require(script.Parent:WaitForChild("Tack"))
local Weapons = require(script.Parent:WaitForChild("Weapons"))

local Recipes = {}

-- Podle toho, jak se výroba povedla (Crafting.Tiers): štěstí při losování a nejnižší rarita.
Recipes.Luck = { 0, 2, 4, 7 }
Recipes.Least = { 1, 1, 2, 3 }
Recipes.FuseCount = 3 -- kolik kusů stejné rarity se slepí v jeden vzácnější
Recipes.FuseSlime = 2

Recipes.List = {
	{ Base = "GardenGloves", Coins = 150, Items = { { "Moss", 5 }, { "Acorn", 3 } }, Supplies = { { "Slime", 1 } } },
	{ Base = "MudBoots", Coins = 180, Items = { { "Morel", 5 }, { "Walnut", 3 } }, Supplies = { { "Slime", 1 }, { "Nails", 2 } } },
	{ Base = "CloverCharm", Coins = 220, Items = { { "Red", 6 }, { "Blueberry", 6 } }, Supplies = { { "Slime", 1 }, { "Rope", 1 } } },
	{ Base = "TrailPack", Coins = 260, Items = { { "Honey", 6 }, { "Apple", 4 } }, Supplies = { { "Slime", 2 }, { "Rope", 2 } } },
	{ Base = "WoodPickaxe", Coins = 60, Items = { { "Stone", 3 }, { "Branch", 3 } }, Supplies = { { "Rope", 1 } } },
	{ Base = "WoodAxe", Coins = 60, Items = { { "Stone", 3 }, { "Branch", 3 } }, Supplies = { { "Rope", 1 } } },
	{ Base = "StonePickaxe", Coins = 1200, Items = { { "Copper", 8 }, { "OakLog", 4 } }, Supplies = { { "Slime", 2 }, { "Nails", 4 } } },
	{ Base = "StoneAxe", Coins = 1200, Items = { { "Copper", 8 }, { "OakLog", 4 } }, Supplies = { { "Slime", 2 }, { "Nails", 4 } } },
	{ Base = "MoonPickaxe", Coins = 16000, Items = { { "Silver", 10 }, { "SwampLog", 6 } }, Supplies = { { "Slime", 4 }, { "Nails", 10 }, { "Gem", 1 } } },
	{ Base = "MoonAxe", Coins = 16000, Items = { { "Silver", 10 }, { "SwampLog", 6 } }, Supplies = { { "Slime", 4 }, { "Nails", 10 }, { "Gem", 1 } } },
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

-- Zbraně: podle druhu a úrovně. Suroviny dodává těžba, dřevorubectví a bylinkářství.
local FORGE = {
	{ Sword = { "Copper", "OakLog" }, Daggers = { "Copper", "Branch" }, Hammer = { "Stone", "OakLog" }, Spear = { "Copper", "Branch" }, Bow = { "OakLog", "Branch" }, Staff = { "OakLog", "Chamomile" }, Shield = { "OakLog", "Stone" }, Coins = 160, Counts = { 4, 3 }, Supplies = { { "Slime", 1 }, { "Nails", 2 } } },
	{ Sword = { "Iron", "PineLog" }, Daggers = { "Iron", "FrostMint" }, Hammer = { "Iron", "Coal" }, Spear = { "Iron", "PalmLog" }, Bow = { "PalmLog", "DesertSage" }, Staff = { "PineLog", "FrostMint" }, Shield = { "PineLog", "Iron" }, Coins = 2400, Counts = { 7, 5 }, Supplies = { { "Slime", 3 }, { "Nails", 6 }, { "Rope", 2 } } },
	{ Sword = { "Moonstone", "CherryLog" }, Daggers = { "Moonstone", "SilkPeony" }, Hammer = { "Moonstone", "Gold" }, Spear = { "Gold", "CherryLog" }, Bow = { "CherryLog", "SilkPeony" }, Staff = { "CherryLog", "Moonstone" }, Shield = { "Gold", "SwampLog" }, Coins = 21000, Counts = { 10, 8 }, Supplies = { { "Slime", 5 }, { "Nails", 12 }, { "Gem", 1 } } },
}
local tiers = {}
for _, info in ipairs(Weapons.Bases) do
	tiers[info[2]] = (tiers[info[2]] or 0) + 1
	local tier = FORGE[tiers[info[2]]]
	table.insert(Recipes.List, { Base = info[1], Coins = tier.Coins, Items = { { tier[info[2]][1], tier.Counts[1] }, { tier[info[2]][2], tier.Counts[2] } }, Supplies = tier.Supplies })
end
-- Zbraně napřed, vždycky od nejslabších.
table.sort(Recipes.List, function(a, b)
	local first, second = Equipment.Bases[a.Base], Equipment.Bases[b.Base]
	if first.Level ~= second.Level then
		return first.Level < second.Level
	elseif (first.Type ~= nil) ~= (second.Type ~= nil) then
		return first.Type ~= nil
	end
	return a.Base < b.Base
end)

-- První batoh: hráč si ho ušije u Nettie z toho, co mu sama dá. V nabídce u Brama není.
Recipes.First = { Base = "Satchel", Coins = 0, Items = { { "LeatherRoll", 2 }, { "SilkThread", 1 } }, Supplies = {} }

-- Výstroj pro koně: vyrábí se stejně, jen výsledek nemá raritu ani staty.
Recipes.Tack = {}
for _, id in ipairs(Tack.Order) do
	local info = Tack.List[id]
	table.insert(Recipes.Tack, { Base = id, Tack = true, At = info.At, Coins = info.Coins, Items = info.Items, Supplies = info.Supplies })
end

-- Co u koho jde vyrobit ručně.
function Recipes.At(who)
	local list = who == "Bram" and table.clone(Recipes.List) or {}
	for _, recipe in ipairs(Recipes.Tack) do
		if recipe.At == who then
			table.insert(list, recipe)
		end
	end
	return list
end

-- Jméno, popis, level a druh toho, co z receptu vznikne.
function Recipes.Info(base)
	return Equipment.Bases[base] or Tack.List[base]
end

function Recipes.Get(base)
	if base == Recipes.First.Base then
		return Recipes.First
	end
	for _, recipe in ipairs(Recipes.List) do
		if recipe.Base == base then
			return recipe
		end
	end
	for _, recipe in ipairs(Recipes.Tack) do
		if recipe.Base == base then
			return recipe
		end
	end
	return nil
end

return Recipes
