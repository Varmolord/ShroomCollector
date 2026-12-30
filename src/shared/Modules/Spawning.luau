-- Kolik čeho má v které zóně být, aby se dalo pořád něco najít, ale nebylo to všude.
-- Mushrooms: Nearby = nejvíc hub kolem hráče, Every = za kolik sekund přibude další.
-- Enemies: PerPlayer = kolik jich hráče obtěžuje najednou, Every = za kolik sekund přijde další.
-- Plants: { druh, kolik kusů v celé zóně }. Rozmístí je stavitel světa daleko od sebe.
local Spawning = {}

Spawning.Zones = {
	Forest = {
		Mushrooms = { Nearby = 14, Every = 4 },
		Enemies = { PerPlayer = 2, Every = 22 },
		Plants = {
			{ "BerryBush", 16 }, { "BushRaspberry", 16 }, { "BushStrawberry", 18 }, { "BushElderberry", 10 }, { "BeeHive", 14 },
			{ "AppleTree", 9 }, { "PearTree", 9 }, { "PlumTree", 9 }, { "Walnut", 7 }, { "ChestnutTree", 7 }, { "CherryTree", 7 },
		},
	},
	Frost = { Mushrooms = { Nearby = 12, Every = 5 }, Enemies = { PerPlayer = 2, Every = 24 }, Plants = { { "BushFrostberry", 22 }, { "SnowPearTree", 14 } } },
	Canyon = { Mushrooms = { Nearby = 11, Every = 5 }, Enemies = { PerPlayer = 2, Every = 24 }, Plants = { { "BushPricklyPear", 20 }, { "FigTree", 9 }, { "LemonTree", 9 } } },
	Beach = { Mushrooms = { Nearby = 11, Every = 5 }, Enemies = { PerPlayer = 2, Every = 24 }, Plants = { { "BushSeaGrape", 20 }, { "CoconutPalm", 16 }, { "MangoTree", 10 } } },
	Grove = { Mushrooms = { Nearby = 11, Every = 5.5 }, Enemies = { PerPlayer = 2, Every = 22 }, Plants = { { "BushGlowberry", 20 }, { "OrangeTree", 16 } } },
	Swamp = { Mushrooms = { Nearby = 10, Every = 6 }, Enemies = { PerPlayer = 3, Every = 20 }, Plants = { { "BushCranberry", 16 }, { "BushBlackberry", 14 }, { "PawpawTree", 12 } } },
	Blossom = { Mushrooms = { Nearby = 10, Every = 6 }, Enemies = { PerPlayer = 3, Every = 20 }, Plants = { { "BushRosehip", 20 }, { "CherryTree", 12 }, { "PeachTree", 12 }, { "BeeHive", 8 } } },
	Kingdom = { Mushrooms = { Nearby = 10, Every = 6.5 }, Enemies = { PerPlayer = 3, Every = 18 }, Plants = { { "BushGrapes", 22 }, { "PomegranateTree", 12 }, { "AppleTree", 8 } } },
	Volcano = { Mushrooms = { Nearby = 9, Every = 7 }, Enemies = { PerPlayer = 3, Every = 17 }, Plants = { { "BushEmberberry", 18 }, { "DragonfruitTree", 12 } } },
	Starfall = { Mushrooms = { Nearby = 9, Every = 7 }, Enemies = { PerPlayer = 4, Every = 15 }, Plants = { { "BushStarberry", 18 }, { "StarfruitTree", 12 } } },
}

-- Co roste na kterém keři a jak dlouho trvá, než dozraje znovu.
Spawning.Bushes = {
	BerryBush = "Blueberry", BushRaspberry = "Raspberry", BushBlackberry = "Blackberry", BushStrawberry = "Strawberry", BushElderberry = "Elderberry",
	BushFrostberry = "Frostberry", BushPricklyPear = "PricklyPear", BushSeaGrape = "SeaGrape", BushGlowberry = "Glowberry", BushCranberry = "Cranberry",
	BushRosehip = "Rosehip", BushGrapes = "Grapes", BushEmberberry = "Emberberry", BushStarberry = "Starberry",
}
Spawning.BushRegrow = 110
Spawning.TreeRegrow = 100
Spawning.HiveRegrow = 210

return Spawning
