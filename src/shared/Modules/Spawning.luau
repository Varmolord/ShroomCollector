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
			{ "BerryBush", 16 }, { "BushRaspberry", 16 }, { "BushStrawberry", 18 }, { "BushElderberry", 10 },
			{ "AppleBush", 9 }, { "PearBush", 9 }, { "PlumBush", 9 }, { "WalnutBush", 7 }, { "ChestnutBush", 7 }, { "CherryBush", 7 },
		},
	},
	Frost = { Mushrooms = { Nearby = 12, Every = 5 }, Enemies = { PerPlayer = 2, Every = 24 }, Plants = { { "BushFrostberry", 22 }, { "SnowPearBush", 14 } } },
	Canyon = { Mushrooms = { Nearby = 11, Every = 5 }, Enemies = { PerPlayer = 2, Every = 24 }, Plants = { { "BushPricklyPear", 20 }, { "FigBush", 9 }, { "LemonBush", 9 } } },
	Beach = { Mushrooms = { Nearby = 11, Every = 5 }, Enemies = { PerPlayer = 2, Every = 24 }, Plants = { { "BushSeaGrape", 20 }, { "MangoBush", 10 } } },
	Grove = { Mushrooms = { Nearby = 11, Every = 5.5 }, Enemies = { PerPlayer = 2, Every = 22 }, Plants = { { "BushGlowberry", 20 }, { "OrangeBush", 16 } } },
	Swamp = { Mushrooms = { Nearby = 10, Every = 6 }, Enemies = { PerPlayer = 3, Every = 20 }, Plants = { { "BushCranberry", 16 }, { "BushBlackberry", 14 }, { "PawpawBush", 12 } } },
	Blossom = { Mushrooms = { Nearby = 10, Every = 6 }, Enemies = { PerPlayer = 3, Every = 20 }, Plants = { { "BushRosehip", 20 }, { "CherryBush", 12 }, { "PeachBush", 12 } } },
	Kingdom = { Mushrooms = { Nearby = 10, Every = 6.5 }, Enemies = { PerPlayer = 3, Every = 18 }, Plants = { { "BushGrapes", 22 }, { "PomegranateBush", 12 }, { "AppleBush", 8 } } },
	Volcano = { Mushrooms = { Nearby = 9, Every = 7 }, Enemies = { PerPlayer = 3, Every = 17 }, Plants = { { "BushEmberberry", 18 }, { "DragonfruitBush", 12 } } },
	Starfall = { Mushrooms = { Nearby = 9, Every = 7 }, Enemies = { PerPlayer = 4, Every = 15 }, Plants = { { "BushStarberry", 18 }, { "StarfruitBush", 12 } } },
}

-- Na kolika obřích stromech v zóně visí úl.
Spawning.Hives = { Forest = 36, Blossom = 20 }

-- Co roste na kterém keři a jak dlouho trvá, než dozraje znovu.
Spawning.Bushes = {
	BerryBush = "Blueberry", BushRaspberry = "Raspberry", BushBlackberry = "Blackberry", BushStrawberry = "Strawberry", BushElderberry = "Elderberry",
	BushFrostberry = "Frostberry", BushPricklyPear = "PricklyPear", BushSeaGrape = "SeaGrape", BushGlowberry = "Glowberry", BushCranberry = "Cranberry",
	BushRosehip = "Rosehip", BushGrapes = "Grapes", BushEmberberry = "Emberberry", BushStarberry = "Starberry",
	-- Velké keře s ovocem.
	AppleBush = "Apple", PearBush = "Pear", PlumBush = "Plum", WalnutBush = "Walnut", ChestnutBush = "Chestnut", CherryBush = "Cherry", SnowPearBush = "SnowPear", FigBush = "Fig", LemonBush = "Lemon", MangoBush = "Mango", OrangeBush = "Orange", PawpawBush = "Pawpaw", PeachBush = "Peach", PomegranateBush = "Pomegranate", DragonfruitBush = "Dragonfruit", StarfruitBush = "Starfruit",
}
Spawning.BushRegrow = 110

return Spawning
