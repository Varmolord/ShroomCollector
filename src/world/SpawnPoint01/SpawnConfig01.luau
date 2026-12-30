local config = {
	SpawnCooldown = 5, -- kolik sekund mezi spawny
	MaxShroomSpawn = 50,
	Mushrooms = {
		{ id = "Red", chance = 99 }, -- Red shroom
		{ id = "Iced", chance = 12.5 }, -- Iced shroom
		{ id = "Click", chance = 25 }, -- ClickBoss
		{ id = "Sun", chance = 12.5 }, -- Sun shroom
		{ id = "Rainbow", chance = 6.25 }, -- PlayerCount mushrooom
	}
}

return config
