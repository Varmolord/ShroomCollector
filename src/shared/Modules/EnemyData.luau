-- Vlastnosti nepřátel. Zóny určují, kde se objevují.
return {
	Squirrel = {
		Name = "Angry Squirrel",
		HP = 8,
		XP = 14,
		Zones = { Forest = true }, -- jen Mosswood Forest, ostatní zóny dostanou vlastní nepřátele
		PeacefulBelow = 2, -- hráče s nižším levelem si nevšímá
		Loot = "Acorn",
		LootCount = { 2, 3 },

		SightRange = 34,
		LeashRange = 85, -- dál od svého místa hráče nepronásleduje
		WanderSpeed = 7,
		ChaseSpeed = 18, -- chůze je 16 a sprint 25, takže se jí dá utéct

		BiteRange = 5,
		BiteDamage = 8,
		BiteCooldown = 1.5,

		ThrowRange = { 12, 32 },
		ThrowDamage = 6,
		ThrowCooldown = 3.2,
		ThrowSpeed = 34,
		ThrowHitRadius = 3.2,
	},
	-- Jeden nepřítel pro každý biom. Effect = houba, jejíž špatný efekt dá kousnutí. Hover = jak vysoko létá, Scale = kolikrát je větší.
	Boar = {
		Name = "Grumpy Boar", Model = "FoeBoar", Scale = 1.65, HP = 24, XP = 30, Zones = { Forest = true }, PeacefulBelow = 3,
		Loot = "Acorn", LootCount = { 2, 4 }, SightRange = 32, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 18,
		BiteRange = 7.5, BiteDamage = 13, BiteCooldown = 1.7,
	},
	Wolf = {
		Name = "Frost Wolf", Model = "FoeWolf", HP = 18, XP = 30, Zones = { Frost = true }, PeacefulBelow = 0,
		Loot = "Frostberry", LootCount = { 1, 3 }, SightRange = 42, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 19,
		BiteRange = 5.5, BiteDamage = 10, BiteCooldown = 1.6, Effect = "Iced",
	},
	Scorpion = {
		Name = "Dune Scorpion", Model = "FoeScorpion", HP = 24, XP = 52, Zones = { Canyon = true }, PeacefulBelow = 0,
		Loot = "PricklyPear", LootCount = { 1, 3 }, SightRange = 32, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 17,
		BiteRange = 5.5, BiteDamage = 12, BiteCooldown = 1.6, Effect = "Rattler",
	},
	Crab = {
		Name = "Top Hat Crab", Model = "FoeCrab", HP = 28, XP = 66, Zones = { Beach = true }, PeacefulBelow = 0,
		Loot = "SeaGrape", LootCount = { 1, 3 }, SightRange = 30, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 17.5,
		BiteRange = 5.5, BiteDamage = 12, BiteCooldown = 1.6,
		ThrowRange = { 10, 26 }, ThrowDamage = 10, ThrowCooldown = 3.6, ThrowSpeed = 32, ThrowHitRadius = 3.2,
	},
	Beetle = {
		Name = "Prism Beetle", Model = "FoeBeetle", HP = 34, XP = 86, Zones = { Grove = true }, PeacefulBelow = 0,
		Loot = "Glowberry", LootCount = { 1, 3 }, SightRange = 30, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 16.5,
		BiteRange = 5.5, BiteDamage = 13, BiteCooldown = 1.6,
		ThrowRange = { 12, 30 }, ThrowDamage = 11, ThrowCooldown = 3.6, ThrowSpeed = 32, ThrowHitRadius = 3.2,
	},
	Toad = {
		Name = "Warty Toad", Model = "FoeToad", HP = 42, XP = 130, Zones = { Swamp = true }, PeacefulBelow = 0,
		Loot = "Cranberry", LootCount = { 1, 3 }, SightRange = 32, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 18,
		BiteRange = 5.5, BiteDamage = 15, BiteCooldown = 1.6, Effect = "Bog",
		ThrowRange = { 10, 30 }, ThrowDamage = 12, ThrowCooldown = 3.6, ThrowSpeed = 32, ThrowHitRadius = 3.2,
	},
	Wasp = {
		Name = "Petal Wasp", Model = "FoeWasp", HP = 38, XP = 190, Zones = { Blossom = true }, PeacefulBelow = 0,
		Loot = "Rosehip", LootCount = { 1, 3 }, SightRange = 44, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 20,
		BiteRange = 5.5, BiteDamage = 16, BiteCooldown = 1.6, Hover = 1.6,
	},
	Rat = {
		Name = "Sir Squeaks", Model = "FoeRat", HP = 58, XP = 240, Zones = { Kingdom = true }, PeacefulBelow = 0,
		Loot = "Grapes", LootCount = { 1, 3 }, SightRange = 34, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 18.5,
		BiteRange = 5.5, BiteDamage = 19, BiteCooldown = 1.6,
	},
	Lizard = {
		Name = "Ember Lizard", Model = "FoeLizard", HP = 70, XP = 300, Zones = { Volcano = true }, PeacefulBelow = 0,
		Loot = "Emberberry", LootCount = { 1, 3 }, SightRange = 34, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 18,
		BiteRange = 5.5, BiteDamage = 21, BiteCooldown = 1.6, Effect = "Lava",
		ThrowRange = { 12, 32 }, ThrowDamage = 16, ThrowCooldown = 3.6, ThrowSpeed = 32, ThrowHitRadius = 3.2,
	},
	Mite = {
		Name = "Star Mite", Model = "FoeMite", HP = 84, XP = 420, Zones = { Starfall = true }, PeacefulBelow = 0,
		Loot = "Starberry", LootCount = { 1, 3 }, SightRange = 36, LeashRange = 90, WanderSpeed = 6, ChaseSpeed = 19,
		BiteRange = 5.5, BiteDamage = 23, BiteCooldown = 1.6,
		ThrowRange = { 12, 34 }, ThrowDamage = 18, ThrowCooldown = 3.6, ThrowSpeed = 32, ThrowHitRadius = 3.2,
	},
}
