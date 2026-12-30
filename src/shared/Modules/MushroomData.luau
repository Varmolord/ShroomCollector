-- MushroomData.lua

local Mushrooms = {

	Red = {
		-- 🏷️ ZÁKLADNÍ IDENTIFIKACE
		Name = "Red shroom",                               -- Název houby
		ModelName = "RedMushroom",                           -- Název modelu v ReplicatedStorage/Assets/Mushrooms/
		Image = "rbxassetid://185432045",                     -- Obrázek houby pro UI

		-- 🎨 VZHLED A VELIKOST
		MinSize = 1,                                         -- Minimální scale velikost modelu
		MaxSize = 3,                                         -- Maximální velikost
		CapColor = Color3.fromRGB(255, 0, 0),
		StemColor = Color3.fromRGB(255, 255, 255),          -- Výchozí barva modelu

		-- 💰 HODNOTA A RARITA
		MinValue = 5,                                       -- Minimální hodnota (např. při prodeji)
		MaxValue = 20,                                       -- Maximální hodnota
		Rarity = "Uncommon", 
		RarityColor = Color3.fromRGB(54, 54, 54), 
		RarityLevel = 1,-- Rarita ("Common", "Rare", "Epic"…)
		Level = 1,                                           -- Minimální level hráče nebo zóny pro výskyt

		-- ⚙️ SCHOPNOSTI A LOGIKA
		Abilities = { "Touchable", "Clickable" },                         -- Typ interakce (Clickable, ClickBoss, Timed, Exploding, atd.)
		Lifetime = 120,                                       -- Jak dlouho houba vydrží na mapě (v sekundách)
		MaxSpawn = 30,                                        -- Kolik těchto hub může být současně ve světě

		-- ❤️ BOSS STATY (jen pokud je boss typ)
		MinHP = nil,                                         -- Minimální HP pro boss houby (ClickBoss)
		MaxHP = nil,                                         -- Maximální HP

		-- 🔁 RESPAWN / DESPAWN
		RespawnDelay = 15,                                   -- Po kolika sekundách může být houba znovu spawnutá
		DespawnEffects = { "Shockwave" },                -- Efekty při zmizení houby (ne sběru)

		-- 🎁 ODMĚNY
		RewardData = {
			Coins = { Min = 10, Max = 25 },                  -- Rozmezí coinů
			XP = { Min = 5, Max = 10 },                      -- Zkušenosti za sběr
			Items = {}                                       -- Volitelné předměty (dropy)
		},

		-- 🔊 ZVUKY
		Sounds = {
			OnSpawn = "SpawnPop",                            -- Zvuk při spawnutí houby
			OnCollect = "ShroomPickup",                      -- Zvuk při sebrání
			OnExplode = nil                                  -- Zvuk při výbuchu (pokud má "Exploding")
		},

		-- 🧪 POŽADAVKY
		RequireTool = nil,                                   -- { ToolName = "GoldenNet", Level = 1 } pokud je potřeba konkrétní nástroj

		-- 👀 CÍLOVÁ INTERAKCE
		Targeting = {
			CanBeCollectedByPets = true,                     -- Může houbu sbírat pet
			CanBeCollectedByPlayer = true                    -- Může ji sbírat hráč
		},

		-- 🔁 MUTACE / TRANSFORMACE
		MutateInto = nil,                                    -- ID jiné houby, pokud se má změnit (např. "Glow")

		-- 🎟️ MONETIZACE
		GamepassOnly = nil,                                  -- { GamepassId = 12345678 } pokud je houba exkluzivní

		-- 📅 PODMÍNKY SPAWNU
		SpawnConditions = {
			TimeOfDay = nil,                                 -- "Day", "Night", nebo nil
			ZoneRequired = nil,                              -- např. "ForestZone"
			Weather = nil                                    -- např. "Rain"
		},

		-- 🧠 ROZŠIŘENÍ PRO VZHLED
		CustomModelSettings = {
			Orientation = Vector3.new(0, 0, 0),               -- Počáteční otočení
			Transparency = 0,                                 -- Výchozí průhlednost
			Highlight = false                                -- Zda má model glow efekt nebo outline
		},

		-- 🔢 DEFAULTNÍ VELIKOSTI KOMPONENT
		DefaultSizes = {
			MushRadius = Vector3.new(20, 5, 10),              -- Výchozí velikost MushRadius (ochranný rádius kolem houby)
			Area = Vector3.new(2.365, 2.239, 2.411)           -- Výchozí velikost modelu "Area", přes který probíhá klikání/dotyk
		},

		-- 🧩 KATEGORIZACE
		CustomTags = { "Default", "Starter" },               -- Tvoje vlastní tagy (pro filtry, eventy, třídění)

		-- 🔢 VÁHA PRO SPAWN LOGIKU
		SpawnWeight = 25                                     -- Pravděpodobnost, že se tato houba vybere ve spawn randomizaci
	},
	
	Iced = {
		-- 🏷️ ZÁKLADNÍ IDENTIFIKACE
		Name = "Iced shroom",                               -- Název houby
		ModelName = "IcedMushroom",                           -- Název modelu v ReplicatedStorage/Assets/Mushrooms/
		Image = "rbxassetid://91293604",                     -- Obrázek houby pro UI

		-- 🎨 VZHLED A VELIKOST
		MinSize = 1,                                         -- Minimální scale velikost modelu
		MaxSize = 3,                                         -- Maximální velikost
		CapColor = Color3.fromRGB(0, 170, 255),
		StemColor = Color3.fromRGB(0, 255, 255),          -- Výchozí barva modelu

		-- 💰 HODNOTA A RARITA
		MinValue = 30,                                       -- Minimální hodnota (např. při prodeji)
		MaxValue = 90,                                       -- Maximální hodnota
		Rarity = "Rare", 
		RarityColor = Color3.fromRGB(0, 85, 127), 
		RarityLevel = 2,-- Rarita ("Common", "Rare", "Epic"…)
		Level = 2,                                           -- Minimální level hráče nebo zóny pro výskyt

		-- ⚙️ SCHOPNOSTI A LOGIKA
		Abilities = { "Touchable", "Clickable" },                         -- Typ interakce (Clickable, ClickBoss, Timed, Exploding, atd.)
		Lifetime = 60,                                       -- Jak dlouho houba vydrží na mapě (v sekundách)
		MaxSpawn = 10,                                        -- Kolik těchto hub může být současně ve světě

		-- ❤️ BOSS STATY (jen pokud je boss typ)
		MinHP = nil,                                         -- Minimální HP pro boss houby (ClickBoss)
		MaxHP = nil,                                         -- Maximální HP

		-- 🔁 RESPAWN / DESPAWN
		RespawnDelay = 300,                                   -- Po kolika sekundách může být houba znovu spawnutá
		DespawnEffects = { "Shockwave" },                -- Efekty při zmizení houby (ne sběru)

		-- 🎁 ODMĚNY
		RewardData = {
			Coins = { Min = 10, Max = 25 },                  -- Rozmezí coinů
			XP = { Min = 15, Max = 25 },                      -- Zkušenosti za sběr
			Items = {}                                       -- Volitelné předměty (dropy)
		},

		-- 🔊 ZVUKY
		Sounds = {
			OnSpawn = "SpawnPop",                            -- Zvuk při spawnutí houby
			OnCollect = "ShroomPickup",                      -- Zvuk při sebrání
			OnExplode = nil                                  -- Zvuk při výbuchu (pokud má "Exploding")
		},

		-- 🧪 POŽADAVKY
		RequireTool = nil,                                   -- { ToolName = "GoldenNet", Level = 1 } pokud je potřeba konkrétní nástroj

		-- 👀 CÍLOVÁ INTERAKCE
		Targeting = {
			CanBeCollectedByPets = true,                     -- Může houbu sbírat pet
			CanBeCollectedByPlayer = true                    -- Může ji sbírat hráč
		},

		-- 🔁 MUTACE / TRANSFORMACE
		MutateInto = nil,                                    -- ID jiné houby, pokud se má změnit (např. "Glow")

		-- 🎟️ MONETIZACE
		GamepassOnly = nil,                                  -- { GamepassId = 12345678 } pokud je houba exkluzivní

		-- 📅 PODMÍNKY SPAWNU
		SpawnConditions = {
			TimeOfDay = nil,                                 -- "Day", "Night", nebo nil
			ZoneRequired = nil,                              -- např. "ForestZone"
			Weather = nil                                    -- např. "Rain"
		},

		-- 🧠 ROZŠIŘENÍ PRO VZHLED
		CustomModelSettings = {
			Orientation = Vector3.new(0, 0, 0),               -- Počáteční otočení
			Transparency = 0,                                 -- Výchozí průhlednost
			Highlight = false                                -- Zda má model glow efekt nebo outline
		},

		-- 🔢 DEFAULTNÍ VELIKOSTI KOMPONENT
		DefaultSizes = {
			MushRadius = Vector3.new(20, 5, 10),              -- Výchozí velikost MushRadius (ochranný rádius kolem houby)
			Area = Vector3.new(2.365, 2.239, 2.411)           -- Výchozí velikost modelu "Area", přes který probíhá klikání/dotyk
		},

		-- 🧩 KATEGORIZACE
		CustomTags = { "Default", "Starter" },               -- Tvoje vlastní tagy (pro filtry, eventy, třídění)

		-- 🔢 VÁHA PRO SPAWN LOGIKU
		SpawnWeight = 25                                     -- Pravděpodobnost, že se tato houba vybere ve spawn randomizaci
	},
	
	Click = {
		-- 🏷️ ZÁKLADNÍ IDENTIFIKACE
		Name = "Click shroom",                               -- Název houby
		ModelName = "ClickMushroom",                           -- Název modelu v ReplicatedStorage/Assets/Mushrooms/
		Image = "rbxassetid://11807347527",                     -- Obrázek houby pro UI

		-- 🎨 VZHLED A VELIKOST
		MinSize = 1,                                         -- Minimální scale velikost modelu
		MaxSize = 3,                                         -- Maximální velikost
		CapColor = Color3.fromRGB(0, 170, 0),
		StemColor = Color3.fromRGB(255, 255, 255),          -- Výchozí barva modelu

		-- 💰 HODNOTA A RARITA
		MinValue = 150,                                       -- Minimální hodnota (např. při prodeji)
		MaxValue = 900,                                       -- Maximální hodnota
		Rarity = "Rare", 
		RarityColor = Color3.fromRGB(0, 85, 127),
		RarityLevel = 3,-- Rarita ("Common", "Rare", "Epic"…)
		Level = 3,                                           -- Minimální level hráče nebo zóny pro výskyt

		-- ⚙️ SCHOPNOSTI A LOGIKA
		Abilities = {"ClickBoss"},                         -- Typ interakce (Clickable, ClickBoss, Timed, Exploding, atd.)
		Lifetime = 600,                                       -- Jak dlouho houba vydrží na mapě (v sekundách)
		MaxSpawn = 2,                                        -- Kolik těchto hub může být současně ve světě

		-- ❤️ BOSS STATY (jen pokud je boss typ)
		MinHP = 25,                                         -- Minimální HP pro boss houby (ClickBoss)
		MaxHP = 200,                                         -- Maximální HP

		-- 🔁 RESPAWN / DESPAWN
		RespawnDelay = 300,                                   -- Po kolika sekundách může být houba znovu spawnutá
		DespawnEffects = { "Shockwave" },                -- Efekty při zmizení houby (ne sběru)

		-- 🎁 ODMĚNY
		RewardData = {
			Coins = { Min = 10, Max = 25 },                  -- Rozmezí coinů
			XP = { Min = 60, Max = 100 },                      -- Zkušenosti za sběr
			Items = {}                                       -- Volitelné předměty (dropy)
		},

		-- 🔊 ZVUKY
		Sounds = {
			OnSpawn = "SpawnPop",                            -- Zvuk při spawnutí houby
			OnCollect = "ShroomPickup",                      -- Zvuk při sebrání
			OnExplode = nil                                  -- Zvuk při výbuchu (pokud má "Exploding")
		},

		-- 🧪 POŽADAVKY
		RequireTool = nil,                                   -- { ToolName = "GoldenNet", Level = 1 } pokud je potřeba konkrétní nástroj

		-- 👀 CÍLOVÁ INTERAKCE
		Targeting = {
			CanBeCollectedByPets = true,                     -- Může houbu sbírat pet
			CanBeCollectedByPlayer = true                    -- Může ji sbírat hráč
		},

		-- 🔁 MUTACE / TRANSFORMACE
		MutateInto = nil,                                    -- ID jiné houby, pokud se má změnit (např. "Glow")

		-- 🎟️ MONETIZACE
		GamepassOnly = nil,                                  -- { GamepassId = 12345678 } pokud je houba exkluzivní

		-- 📅 PODMÍNKY SPAWNU
		SpawnConditions = {
			TimeOfDay = nil,                                 -- "Day", "Night", nebo nil
			ZoneRequired = nil,                              -- např. "ForestZone"
			Weather = nil                                    -- např. "Rain"
		},

		-- 🧠 ROZŠIŘENÍ PRO VZHLED
		CustomModelSettings = {
			Orientation = Vector3.new(0, 0, 0),               -- Počáteční otočení
			Transparency = 0,                                 -- Výchozí průhlednost
			Highlight = false                                -- Zda má model glow efekt nebo outline
		},

		-- 🔢 DEFAULTNÍ VELIKOSTI KOMPONENT
		DefaultSizes = {
			MushRadius = Vector3.new(20, 5, 10),              -- Výchozí velikost MushRadius (ochranný rádius kolem houby)
			Area = Vector3.new(2.365, 2.239, 2.411)           -- Výchozí velikost modelu "Area", přes který probíhá klikání/dotyk
		},

		-- 🧩 KATEGORIZACE
		CustomTags = { "Default", "Starter" },               -- Tvoje vlastní tagy (pro filtry, eventy, třídění)

		-- 🔢 VÁHA PRO SPAWN LOGIKU
		SpawnWeight = 25                                     -- Pravděpodobnost, že se tato houba vybere ve spawn randomizaci
	},
	Sun = {
		-- 🏷️ ZÁKLADNÍ IDENTIFIKACE
		Name = "Sun shroom",                               -- Název houby
		ModelName = "SunMushroom",                           -- Název modelu v ReplicatedStorage/Assets/Mushrooms/
		Image = "rbxassetid://49860573",                     -- Obrázek houby pro UI

		-- 🎨 VZHLED A VELIKOST
		MinSize = 1,                                         -- Minimální scale velikost modelu
		MaxSize = 3,                                         -- Maximální velikost
		CapColor = Color3.fromRGB(255, 255, 0),
		StemColor = Color3.fromRGB(255, 255, 255),          -- Výchozí barva modelu

		-- 💰 HODNOTA A RARITA
		MinValue = 80,                                       -- Minimální hodnota (např. při prodeji)
		MaxValue = 250,                                       -- Maximální hodnota
		Rarity = "Epic", 
		RarityColor = Color3.fromRGB(170, 0, 255),
		RarityLevel = 3,-- Rarita ("Common", "Rare", "Epic"…)
		Level = 4,                                           -- Minimální level hráče nebo zóny pro výskyt

		-- ⚙️ SCHOPNOSTI A LOGIKA
		Abilities = { "Clickable" },                         -- Typ interakce (Clickable, ClickBoss, Timed, Exploding, atd.)
		Lifetime = 300,                                       -- Jak dlouho houba vydrží na mapě (v sekundách)
		MaxSpawn = 4,                                        -- Kolik těchto hub může být současně ve světě

		-- ❤️ BOSS STATY (jen pokud je boss typ)
		MinHP = 100,                                         -- Minimální HP pro boss houby (ClickBoss)
		MaxHP = 1000,                                         -- Maximální HP

		-- 🔁 RESPAWN / DESPAWN
		RespawnDelay = 600,                                   -- Po kolika sekundách může být houba znovu spawnutá
		DespawnEffects = { "Shockwave" },                -- Efekty při zmizení houby (ne sběru)

		-- 🎁 ODMĚNY
		RewardData = {
			Coins = { Min = 10, Max = 25 },                  -- Rozmezí coinů
			XP = { Min = 30, Max = 50 },                      -- Zkušenosti za sběr
			Items = {}                                       -- Volitelné předměty (dropy)
		},

		-- 🔊 ZVUKY
		Sounds = {
			OnSpawn = "SpawnPop",                            -- Zvuk při spawnutí houby
			OnCollect = "ShroomPickup",                      -- Zvuk při sebrání
			OnExplode = nil                                  -- Zvuk při výbuchu (pokud má "Exploding")
		},

		-- 🧪 POŽADAVKY
		RequireTool = nil,                                   -- { ToolName = "GoldenNet", Level = 1 } pokud je potřeba konkrétní nástroj

		-- 👀 CÍLOVÁ INTERAKCE
		Targeting = {
			CanBeCollectedByPets = true,                     -- Může houbu sbírat pet
			CanBeCollectedByPlayer = true                    -- Může ji sbírat hráč
		},

		-- 🔁 MUTACE / TRANSFORMACE
		MutateInto = nil,                                    -- ID jiné houby, pokud se má změnit (např. "Glow")

		-- 🎟️ MONETIZACE
		GamepassOnly = nil,                                  -- { GamepassId = 12345678 } pokud je houba exkluzivní

		-- 📅 PODMÍNKY SPAWNU
		SpawnConditions = {
			TimeOfDay = nil,                                 -- "Day", "Night", nebo nil
			ZoneRequired = nil,                              -- např. "ForestZone"
			Weather = nil                                    -- např. "Rain"
		},

		-- 🧠 ROZŠIŘENÍ PRO VZHLED
		CustomModelSettings = {
			Orientation = Vector3.new(0, 0, 0),               -- Počáteční otočení
			Transparency = 0,                                 -- Výchozí průhlednost
			Highlight = false                                -- Zda má model glow efekt nebo outline
		},

		-- 🔢 DEFAULTNÍ VELIKOSTI KOMPONENT
		DefaultSizes = {
			MushRadius = Vector3.new(20, 5, 10),              -- Výchozí velikost MushRadius (ochranný rádius kolem houby)
			Area = Vector3.new(2.365, 2.239, 2.411)           -- Výchozí velikost modelu "Area", přes který probíhá klikání/dotyk
		},

		-- 🧩 KATEGORIZACE
		CustomTags = { "Default", "Starter" },               -- Tvoje vlastní tagy (pro filtry, eventy, třídění)

		-- 🔢 VÁHA PRO SPAWN LOGIKU
		SpawnWeight = 25                                     -- Pravděpodobnost, že se tato houba vybere ve spawn randomizaci
	},
	Rainbow = {
		-- 🏷️ ZÁKLADNÍ IDENTIFIKACE
		Name = "Rainbow shroom",                               -- Název houby
		ModelName = "RainbowMushroom",                           -- Název modelu v ReplicatedStorage/Assets/Mushrooms/
		Image = "rbxassetid://10234186785",                     -- Obrázek houby pro UI

		-- 🎨 VZHLED A VELIKOST
		MinSize = 3,                                         -- Minimální scale velikost modelu
		MaxSize = 5,                                         -- Maximální velikost
		CapColor = Color3.fromRGB(255, 255, 0),
		RainbowColor = true,
		StemColor = Color3.fromRGB(255, 255, 255),          -- Výchozí barva modelu

		-- 💰 HODNOTA A RARITA
		MinValue = 500,                                       -- Minimální hodnota (např. při prodeji)
		MaxValue = 1500,                                       -- Maximální hodnota
		Rarity = "Epic", 
		RarityColor = Color3.fromRGB(170, 0, 255),
		RarityLevel = 5,-- Rarita ("Common", "Rare", "Epic"…)
		Level = 5,                                           -- Minimální level hráče nebo zóny pro výskyt

		-- ⚙️ SCHOPNOSTI A LOGIKA
		Abilities = { "PlayerCountBoss" },                         -- Typ interakce (Clickable, ClickBoss, Timed, Exploding, atd.)
		MinPlayers = 1,
		MaxPlayers = 5,                                       -- S kolika hráči se sběr ještě zrychluje
		GatherRadius = 18,                                    -- Poloměr kruhu, ve kterém se stojí
		GatherSeconds = 60,                                   -- Jak dlouho to trvá jednomu hráči
		Lifetime = 600,                                       -- Jak dlouho houba vydrží na mapě (v sekundách)
		MaxSpawn = 3,                                        -- Kolik těchto hub může být současně ve světě

		-- ❤️ BOSS STATY (jen pokud je boss typ)
		MinHP = 100,                                         -- Minimální HP pro boss houby (ClickBoss)
		MaxHP = 1000,                                         -- Maximální HP

		-- 🔁 RESPAWN / DESPAWN
		RespawnDelay = 600,                                   -- Po kolika sekundách může být houba znovu spawnutá
		DespawnEffects = { "Shockwave" },                -- Efekty při zmizení houby (ne sběru)

		-- 🎁 ODMĚNY
		RewardData = {
			Coins = { Min = 10, Max = 25 },                  -- Rozmezí coinů
			XP = { Min = 150, Max = 250 },                      -- Zkušenosti za sběr
			Items = {}                                       -- Volitelné předměty (dropy)
		},

		-- 🔊 ZVUKY
		Sounds = {
			OnSpawn = "SpawnPop",                            -- Zvuk při spawnutí houby
			OnCollect = "ShroomPickup",                      -- Zvuk při sebrání
			OnExplode = nil                                  -- Zvuk při výbuchu (pokud má "Exploding")
		},

		-- 🧪 POŽADAVKY
		RequireTool = nil,                                   -- { ToolName = "GoldenNet", Level = 1 } pokud je potřeba konkrétní nástroj

		-- 👀 CÍLOVÁ INTERAKCE
		Targeting = {
			CanBeCollectedByPets = true,                     -- Může houbu sbírat pet
			CanBeCollectedByPlayer = true                    -- Může ji sbírat hráč
		},

		-- 🔁 MUTACE / TRANSFORMACE
		MutateInto = nil,                                    -- ID jiné houby, pokud se má změnit (např. "Glow")

		-- 🎟️ MONETIZACE
		GamepassOnly = nil,                                  -- { GamepassId = 12345678 } pokud je houba exkluzivní

		-- 📅 PODMÍNKY SPAWNU
		SpawnConditions = {
			TimeOfDay = nil,                                 -- "Day", "Night", nebo nil
			ZoneRequired = nil,                              -- např. "ForestZone"
			Weather = nil                                    -- např. "Rain"
		},

		-- 🧠 ROZŠIŘENÍ PRO VZHLED
		CustomModelSettings = {
			Orientation = Vector3.new(0, 0, 0),               -- Počáteční otočení
			Transparency = 0,                                 -- Výchozí průhlednost
			Highlight = false                                -- Zda má model glow efekt nebo outline
		},

		-- 🔢 DEFAULTNÍ VELIKOSTI KOMPONENT
		DefaultSizes = {
			MushRadius = Vector3.new(60, 15, 30),              -- Výchozí velikost MushRadius (ochranný rádius kolem houby)
			Area = Vector3.new(2.365, 2.239, 2.411)           -- Výchozí velikost modelu "Area", přes který probíhá klikání/dotyk
		},

		-- 🧩 KATEGORIZACE
		CustomTags = { "Default", "Starter" },               -- Tvoje vlastní tagy (pro filtry, eventy, třídění)

		-- 🔢 VÁHA PRO SPAWN LOGIKU
		SpawnWeight = 25                                     -- Pravděpodobnost, že se tato houba vybere ve spawn randomizaci
	},
}

return Mushrooms
