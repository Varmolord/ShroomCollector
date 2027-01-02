-- Vlastnosti nepřátel. Zóny určují, kde se objevují.
return {
	Squirrel = {
		Name = "Angry Squirrel",
		HP = 45,
		Level = 1,
		XP = 30,
		Zones = { Forest = true }, -- jen Mosswood Forest, ostatní zóny dostanou vlastní nepřátele
		PeacefulBelow = 2, -- hráče s nižším levelem si nevšímá
		Loot = "Acorn",
		LootCount = { 2, 3 },

		SightRange = 34,
		LeashRange = 85, -- dál od svého místa hráče nepronásleduje
		WanderSpeed = 7,
		ChaseSpeed = 18, -- chůze je 16 a sprint 25, takže se jí dá utéct

		BiteRange = 5,
		BiteDamage = 12,
		BiteCooldown = 1.5,

		ThrowRange = { 12, 32 },
		ThrowDamage = 9,
		ThrowCooldown = 3.2,
		ThrowSpeed = 34,
		ThrowHitRadius = 3.2,
		Tames = "Squirrel", -- co z něj bude, když si ho Hunter ochočí (Pets)
	},
	-- Obyvatelé jeskyní (Zones je prázdné, spouští je Caves). Body = velikost těla na klikání, Supply = { zásoba, šance }.
	-- Guardian = strážce truhly, Throws = model, který hází.
	CaveSpider = {
		Name = "Moss Spider", Model = "CaveSpider", Scale = 0.55, Body = 1.15, HP = 110, Level = 5, XP = 110, Zones = {}, PeacefulBelow = 0,
		Supply = { "Rope", 0.35 }, SightRange = 34, LeashRange = 80, WanderSpeed = 6, ChaseSpeed = 17,
		BiteRange = 6, BiteDamage = 16, BiteCooldown = 1.6,
	},
	CaveBat = {
		Name = "Gloom Bat", Model = "CaveBat", Body = 0.9, HP = 60, Level = 5, XP = 75, Zones = {}, PeacefulBelow = 0, Hover = 3,
		Supply = { "Nails", 0.25 }, SightRange = 44, LeashRange = 90, WanderSpeed = 9, ChaseSpeed = 20,
		BiteRange = 6, BiteDamage = 12, BiteCooldown = 1.4,
	},
	BroodMother = {
		Name = "Brood Mother", Model = "CaveSpider", Scale = 1.5, Body = 2.3, HP = 2600, Level = 6, XP = 1400, Zones = {}, PeacefulBelow = 0, Guardian = true,
		SightRange = 46, LeashRange = 70, WanderSpeed = 4, ChaseSpeed = 15,
		BiteRange = 12, BiteDamage = 28, BiteCooldown = 1.8,
		ThrowRange = { 14, 44 }, ThrowDamage = 21, ThrowCooldown = 3.4, ThrowSpeed = 36, ThrowHitRadius = 4.5, Throws = "Cocoon",
	},
	CaveBear = {
		Name = "Cave Bear", Model = "CaveBear", Scale = 0.85, Body = 1.5, HP = 260, Level = 10, XP = 300, Zones = {}, PeacefulBelow = 0,
		Supply = { "Nails", 0.35 }, SightRange = 34, LeashRange = 80, WanderSpeed = 5, ChaseSpeed = 17,
		BiteRange = 8, BiteDamage = 28, BiteCooldown = 1.8,
	},
	IceBat = {
		Name = "Frost Bat", Model = "CaveBat", Body = 0.9, HP = 130, Level = 9, XP = 190, Zones = {}, PeacefulBelow = 0, Hover = 3,
		Supply = { "Rope", 0.25 }, SightRange = 44, LeashRange = 90, WanderSpeed = 9, ChaseSpeed = 20,
		BiteRange = 6, BiteDamage = 17, BiteCooldown = 1.4, Effect = "Iced",
	},
	IceTroll = {
		Name = "Grumbling Troll", Model = "IceTroll", Scale = 0.95, Body = 2.6, HP = 5500, Level = 11, XP = 3600, Zones = {}, PeacefulBelow = 0, Guardian = true,
		SightRange = 50, LeashRange = 72, WanderSpeed = 4, ChaseSpeed = 14,
		BiteRange = 13, BiteDamage = 40, BiteCooldown = 2.1,
		ThrowRange = { 15, 48 }, ThrowDamage = 30, ThrowCooldown = 3.8, ThrowSpeed = 36, ThrowHitRadius = 5, Throws = "IceCrystals",
	},
	-- Jeden nepřítel pro každý biom. Extra = { věc navíc, šance }. Effect = houba, jejíž špatný efekt dá kousnutí. Hover = jak vysoko létá, Scale = kolikrát je větší.
	Boar = {
		Name = "Grumpy Boar", Model = "PetBoar", Tames = "Boar", Extra = { "LeatherRoll", 0.35 }, Scale = 1.25, Body = 1.3, HP = 95, Level = 2, XP = 60, Zones = { Forest = true }, PeacefulBelow = 3,
		Loot = "Acorn", LootCount = { 2, 4 }, SightRange = 32, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 18,
		BiteRange = 7.5, BiteDamage = 18, BiteCooldown = 1.7,
	},
	Wolf = {
		Name = "Frost Wolf", Model = "PetWolf", Tames = "Wolf", Extra = { "LeatherRoll", 0.35 }, Scale = 1.05, Body = 1.1, HP = 115, Level = 4, XP = 75, Zones = { Frost = true }, PeacefulBelow = 0,
		Loot = "Frostberry", LootCount = { 1, 3 }, SightRange = 42, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 19,
		BiteRange = 5.5, BiteDamage = 16, BiteCooldown = 1.6, Effect = "Iced",
	},
	Scorpion = {
		Name = "Dune Scorpion", Model = "FoeScorpion", HP = 160, Level = 7, XP = 140, Zones = { Canyon = true }, PeacefulBelow = 0,
		Loot = "PricklyPear", LootCount = { 1, 3 }, SightRange = 32, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 17,
		BiteRange = 5.5, BiteDamage = 20, BiteCooldown = 1.6, Effect = "Rattler",
	},
	Crab = {
		Name = "Top Hat Crab", Model = "FoeCrab", HP = 200, Level = 9, XP = 180, Zones = { Beach = true }, PeacefulBelow = 0,
		Loot = "SeaGrape", LootCount = { 1, 3 }, SightRange = 30, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 17.5,
		BiteRange = 5.5, BiteDamage = 20, BiteCooldown = 1.6,
		ThrowRange = { 10, 26 }, ThrowDamage = 15, ThrowCooldown = 3.6, ThrowSpeed = 32, ThrowHitRadius = 3.2,
	},
	Beetle = {
		Name = "Prism Beetle", Model = "FoeBeetle", HP = 250, Level = 11, XP = 240, Zones = { Grove = true }, PeacefulBelow = 0,
		Loot = "Glowberry", LootCount = { 1, 3 }, SightRange = 30, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 16.5,
		BiteRange = 5.5, BiteDamage = 22, BiteCooldown = 1.6,
		ThrowRange = { 12, 30 }, ThrowDamage = 16, ThrowCooldown = 3.6, ThrowSpeed = 32, ThrowHitRadius = 3.2,
	},
	Toad = {
		Name = "Warty Toad", Model = "FoeToad", HP = 310, Level = 16, XP = 380, Zones = { Swamp = true }, PeacefulBelow = 0,
		Loot = "Cranberry", LootCount = { 1, 3 }, SightRange = 32, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 18,
		BiteRange = 5.5, BiteDamage = 26, BiteCooldown = 1.6, Effect = "Bog",
		ThrowRange = { 10, 30 }, ThrowDamage = 18, ThrowCooldown = 3.6, ThrowSpeed = 32, ThrowHitRadius = 3.2,
	},
	Wasp = {
		Name = "Petal Wasp", Model = "FoeWasp", HP = 330, Level = 21, XP = 560, Zones = { Blossom = true }, PeacefulBelow = 0,
		Loot = "Rosehip", LootCount = { 1, 3 }, SightRange = 44, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 20,
		BiteRange = 5.5, BiteDamage = 28, BiteCooldown = 1.6, Hover = 1.6,
	},
	Rat = {
		Name = "Sir Squeaks", Model = "FoeRat", HP = 420, Level = 25, XP = 720, Zones = { Kingdom = true }, PeacefulBelow = 0,
		Loot = "Grapes", LootCount = { 1, 3 }, SightRange = 34, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 18.5,
		BiteRange = 5.5, BiteDamage = 34, BiteCooldown = 1.6,
	},
	Lizard = {
		Name = "Ember Lizard", Model = "FoeLizard", HP = 480, Level = 29, XP = 900, Zones = { Volcano = true }, PeacefulBelow = 0,
		Loot = "Emberberry", LootCount = { 1, 3 }, SightRange = 34, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 18,
		BiteRange = 5.5, BiteDamage = 40, BiteCooldown = 1.6, Effect = "Lava",
		ThrowRange = { 12, 32 }, ThrowDamage = 24, ThrowCooldown = 3.6, ThrowSpeed = 32, ThrowHitRadius = 3.2,
	},
	Mite = {
		Name = "Star Mite", Model = "FoeMite", HP = 560, Level = 34, XP = 1250, Zones = { Starfall = true }, PeacefulBelow = 0,
		Loot = "Starberry", LootCount = { 1, 3 }, SightRange = 36, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 19,
		BiteRange = 5.5, BiteDamage = 46, BiteCooldown = 1.6,
		ThrowRange = { 12, 34 }, ThrowDamage = 27, ThrowCooldown = 3.6, ThrowSpeed = 32, ThrowHitRadius = 3.2,
	},
	-- Plachá zvířata: nikoho si nevšímají, dokud je někdo neuhodí. Hunter si je může ochočit.
	Bunny = {
		Name = "Wild Bunny", Model = "PetBunny", Tames = "Bunny", Scale = 0.6, Body = 0.6, HP = 30, Level = 1, XP = 18, Zones = { Forest = true }, PeacefulBelow = 999,
		Loot = "Carrot", LootCount = { 1, 2 }, SightRange = 30, LeashRange = 70, WanderSpeed = 8, ChaseSpeed = 15, BiteRange = 4, BiteDamage = 5, BiteCooldown = 1.5,
	},
	Fox = {
		Name = "Sly Fox", Model = "PetFox", Tames = "Fox", Scale = 0.85, Body = 0.9, HP = 85, Level = 3, XP = 60, Zones = { Forest = true, Blossom = true }, PeacefulBelow = 999,
		Loot = "Raspberry", LootCount = { 1, 2 }, SightRange = 34, LeashRange = 90, WanderSpeed = 7, ChaseSpeed = 18, BiteRange = 5, BiteDamage = 13, BiteCooldown = 1.4,
	},
	PolarBear = {
		Name = "Snow Bear", Model = "PetPolarBear", Tames = "PolarBear", Scale = 1.15, Body = 1.5, HP = 260, Level = 6, XP = 170, Zones = { Frost = true }, PeacefulBelow = 999,
		Loot = "Frostberry", LootCount = { 1, 2 }, SightRange = 32, LeashRange = 90, WanderSpeed = 4, ChaseSpeed = 16, BiteRange = 7, BiteDamage = 24, BiteCooldown = 1.9,
	},
	PaintHorse = {
		Name = "Wild Mustang", Model = "PetPaintHorse", Tames = "PaintHorse", Scale = 1.15, Body = 1.6, HP = 240, Level = 8, XP = 170, Zones = { Canyon = true }, PeacefulBelow = 999,
		Loot = "PricklyPear", LootCount = { 1, 2 }, SightRange = 34, LeashRange = 110, WanderSpeed = 9, ChaseSpeed = 19, BiteRange = 7, BiteDamage = 20, BiteCooldown = 1.9,
	},
	Marten = {
		Name = "Grove Marten", Model = "PetMarten", Tames = "Marten", Scale = 0.8, Body = 0.9, HP = 190, Level = 11, XP = 190, Zones = { Grove = true }, PeacefulBelow = 999,
		Loot = "Glowberry", LootCount = { 1, 2 }, SightRange = 32, LeashRange = 90, WanderSpeed = 8, ChaseSpeed = 18, BiteRange = 5, BiteDamage = 18, BiteCooldown = 1.2,
	},
	Bear = {
		Name = "Honey Bear", Model = "PetBear", Tames = "Bear", Extra = { "LeatherRoll", 0.35 }, Scale = 1.15, Body = 1.5, HP = 480, Level = 16, XP = 460, Zones = { Swamp = true }, PeacefulBelow = 999,
		Loot = "BeeHoney", LootCount = { 1, 2 }, SightRange = 32, LeashRange = 90, WanderSpeed = 4, ChaseSpeed = 16.5, BiteRange = 7, BiteDamage = 34, BiteCooldown = 1.9,
	},
	Lynx = {
		Name = "Blossom Lynx", Model = "PetLynx", Tames = "Lynx", Extra = { "LeatherRoll", 0.35 }, Scale = 0.95, Body = 1, HP = 380, Level = 21, XP = 600, Zones = { Blossom = true }, PeacefulBelow = 999,
		Loot = "Rosehip", LootCount = { 1, 2 }, SightRange = 38, LeashRange = 90, WanderSpeed = 7, ChaseSpeed = 19, BiteRange = 5.5, BiteDamage = 36, BiteCooldown = 1.5,
	},
	Horse = {
		Name = "Meadow Horse", Model = "PetHorse", Tames = "Horse", Scale = 1.15, Body = 1.6, HP = 520, Level = 25, XP = 720, Zones = { Kingdom = true }, PeacefulBelow = 999,
		Loot = "Apple", LootCount = { 1, 2 }, SightRange = 34, LeashRange = 110, WanderSpeed = 9, ChaseSpeed = 19, BiteRange = 7, BiteDamage = 38, BiteCooldown = 1.9,
	},
	-- Bydlí ve spadlých kmenech a vylezou, až jim je někdo rozseká (GatherService). Sami se nikde neobjevují.
	Ant = {
		Name = "Angry ant", Model = "FoeAnt", Scale = 0.55, HP = 22, Level = 2, XP = 10, Zones = {}, PeacefulBelow = 999,
		SightRange = 40, LeashRange = 80, WanderSpeed = 7, ChaseSpeed = 17,
		BiteRange = 4, BiteDamage = 6, BiteCooldown = 1.3,
	},
	FireAnt = {
		Name = "Fire ant", Model = "FoeAnt", Scale = 0.7, Tint = Color3.fromRGB(255, 96, 40), HP = 190, Level = 20, XP = 90, Zones = {}, PeacefulBelow = 999,
		SightRange = 40, LeashRange = 80, WanderSpeed = 8, ChaseSpeed = 18.5,
		BiteRange = 4.4, BiteDamage = 24, BiteCooldown = 1.3,
	},
	-- Vyletí z úlu, který spadl i se stromem (HiveService).
	Bee = {
		Name = "Angry bee", Model = "MiniBee", Scale = 2.2, Body = 0.7, Hover = 6.7, HP = 24, Level = 3, XP = 9, Zones = {}, PeacefulBelow = 999, Stings = true,
		Loot = "Stinger", LootCount = { 1, 1 }, SightRange = 50, LeashRange = 95, WanderSpeed = 8, ChaseSpeed = 18,
		BiteRange = 4.4, BiteDamage = 7, BiteCooldown = 1.2,
	},
}
