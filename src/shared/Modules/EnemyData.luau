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
}
