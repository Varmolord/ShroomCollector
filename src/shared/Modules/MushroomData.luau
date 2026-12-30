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

-- DALŠÍ DRUHY
-- Vycházejí z některé houby výše (base), takže stačí napsat jen to, čím se liší.
-- CapMaterial mění povrch klobouku, Glow přidá světlo v barvě klobouku.
local function add(id, base, changes)
	local mushroom = table.clone(Mushrooms[base])
	mushroom.Image = nil
	for key, value in pairs(changes) do
		mushroom[key] = value
	end
	Mushrooms[id] = mushroom
end

local RARITY = {
	Common = Color3.fromRGB(96, 96, 96),
	Uncommon = Color3.fromRGB(54, 120, 62),
	Rare = Color3.fromRGB(0, 85, 127),
	Epic = Color3.fromRGB(132, 40, 190),
	Legendary = Color3.fromRGB(190, 110, 0),
}

local function species(id, base, name, level, rarity, rarityLevel, value, xp, cap, stem, extra)
	local changes = {
		Name = name,
		Level = level,
		Rarity = rarity,
		RarityColor = RARITY[rarity],
		RarityLevel = rarityLevel,
		MinValue = value[1],
		MaxValue = value[2],
		RewardData = { Coins = { Min = 0, Max = 0 }, XP = { Min = xp[1], Max = xp[2] }, Items = {} },
		CapColor = cap,
		StemColor = stem,
	}
	for key, item in pairs(extra or {}) do
		changes[key] = item
	end
	add(id, base, changes)
end

local rgb = Color3.fromRGB
local CREAM = rgb(245, 235, 214)
local M = Enum.Material

species("Button", "Red", "Button shroom", 1, "Common", 1, { 3, 12 }, { 4, 7 }, rgb(196, 154, 108), CREAM)
species("Moss", "Red", "Moss shroom", 2, "Uncommon", 2, { 15, 40 }, { 9, 15 }, rgb(98, 146, 62), rgb(214, 220, 180), { CapMaterial = M.Grass })
species("Snowcap", "Red", "Snowcap shroom", 3, "Uncommon", 2, { 25, 60 }, { 13, 20 }, rgb(238, 246, 255), rgb(150, 190, 220), { CapMaterial = M.Snow })
species("Cactus", "Red", "Cactus shroom", 6, "Uncommon", 2, { 60, 140 }, { 26, 42 }, rgb(232, 98, 140), rgb(98, 152, 88))
species("Crystal", "Red", "Crystal shroom", 10, "Rare", 3, { 120, 300 }, { 50, 80 }, rgb(120, 214, 232), rgb(214, 240, 246), { CapMaterial = M.Glass, Glow = 10 })
species("Bog", "Red", "Bog shroom", 15, "Uncommon", 2, { 160, 320 }, { 70, 100 }, rgb(98, 84, 48), rgb(150, 150, 104), { CapMaterial = M.Mud })
species("Toxic", "Red", "Toxic shroom", 15, "Rare", 3, { 240, 480 }, { 95, 135 }, rgb(170, 240, 40), rgb(92, 72, 120), { CapMaterial = M.Neon, Glow = 12 })
species("Blossom", "Red", "Blossom shroom", 20, "Rare", 3, { 350, 700 }, { 130, 190 }, rgb(248, 168, 200), rgb(255, 238, 242))
species("Ash", "Red", "Ash shroom", 28, "Rare", 3, { 500, 900 }, { 180, 250 }, rgb(74, 72, 78), rgb(150, 146, 150), { CapMaterial = M.Slate })
species("Lava", "Red", "Lava shroom", 28, "Epic", 4, { 700, 1400 }, { 230, 320 }, rgb(255, 96, 24), rgb(58, 46, 48), { CapMaterial = M.Neon, Glow = 14 })
species("Void", "Red", "Void shroom", 33, "Epic", 4, { 1000, 1900 }, { 300, 420 }, rgb(44, 28, 78), rgb(128, 104, 190), { CapMaterial = M.Glass })
species("Star", "Red", "Star shroom", 33, "Legendary", 5, { 1500, 2800 }, { 400, 560 }, rgb(150, 170, 255), rgb(240, 240, 255), { CapMaterial = M.Neon, Glow = 16 })
species("Golden", "Sun", "Golden shroom", 1, "Legendary", 6, { 300, 600 }, { 80, 120 }, rgb(255, 196, 40), rgb(255, 232, 160), { Abilities = { "Touchable", "Clickable" }, CapMaterial = M.Foil, Glow = 16 })
species("King", "Click", "King shroom", 24, "Legendary", 5, { 2500, 6000 }, { 400, 700 }, rgb(122, 44, 160), rgb(236, 214, 160), { MinHP = 400, MaxHP = 1200, MinSize = 4, MaxSize = 6 })

-- Druhá vlna: dva druhy do každé zóny a dva bossové.
species("Honey", "Red", "Honey shroom", 1, "Common", 1, { 6, 18 }, { 5, 8 }, rgb(232, 165, 58), rgb(243, 223, 178))
species("Morel", "Red", "Morel shroom", 2, "Rare", 3, { 60, 150 }, { 18, 26 }, rgb(185, 132, 82), rgb(240, 224, 189))
species("Igloo", "Red", "Igloo shroom", 3, "Uncommon", 2, { 40, 90 }, { 15, 23 }, rgb(238, 247, 253), rgb(214, 232, 242))
species("Frostbell", "Red", "Frostbell shroom", 4, "Rare", 3, { 90, 220 }, { 24, 36 }, rgb(90, 169, 230), rgb(127, 180, 214))
species("Dune", "Red", "Dune shroom", 6, "Uncommon", 2, { 80, 170 }, { 28, 44 }, rgb(217, 164, 90), rgb(232, 207, 154))
species("Fossil", "Red", "Fossil shroom", 7, "Rare", 3, { 150, 380 }, { 40, 60 }, rgb(196, 154, 108), rgb(203, 184, 148))
species("Candy", "Red", "Candy shroom", 10, "Uncommon", 2, { 140, 320 }, { 50, 76 }, rgb(255, 111, 168), rgb(255, 255, 255))
species("Lantern", "Red", "Lantern shroom", 11, "Epic", 4, { 350, 800 }, { 90, 130 }, rgb(255, 184, 77), rgb(106, 74, 138), { Glow = 18 })
species("Jelly", "Red", "Jelly shroom", 8, "Rare", 3, { 130, 300 }, { 45, 68 }, rgb(111, 214, 192), rgb(63, 168, 148))
species("Eyeball", "Red", "Eyeball shroom", 16, "Epic", 4, { 500, 1100 }, { 140, 200 }, rgb(224, 69, 47), rgb(111, 138, 74))
species("Heart", "Red", "Heart shroom", 20, "Rare", 3, { 400, 820 }, { 135, 195 }, rgb(238, 74, 120), rgb(255, 240, 244))
species("Butterfly", "Red", "Butterfly shroom", 21, "Epic", 4, { 700, 1500 }, { 190, 270 }, rgb(255, 154, 208), rgb(251, 233, 243))
species("Obsidian", "Red", "Obsidian shroom", 28, "Rare", 3, { 550, 1000 }, { 185, 255 }, rgb(74, 64, 104), rgb(58, 52, 70))
species("Phoenix", "Red", "Phoenix shroom", 28, "Legendary", 5, { 1800, 3600 }, { 380, 540 }, rgb(255, 122, 30), rgb(255, 217, 160), { Glow = 16 })
species("Moon", "Red", "Moon shroom", 33, "Epic", 4, { 1100, 2100 }, { 310, 430 }, rgb(255, 233, 168), rgb(201, 194, 236), { Glow = 12 })
species("Planet", "Red", "Planet shroom", 35, "Legendary", 5, { 2600, 4800 }, { 520, 740 }, rgb(232, 138, 90), rgb(138, 127, 208), { Glow = 12 })
species("Yeti", "Click", "Yeti shroom", 5, "Epic", 4, { 700, 2200 }, { 120, 220 }, rgb(79, 154, 214), rgb(244, 249, 252), { MinHP = 120, MaxHP = 420, MinSize = 3, MaxSize = 5 })
species("Witch", "Click", "Witch shroom", 17, "Legendary", 5, { 3000, 7000 }, { 450, 760 }, rgb(61, 42, 92), rgb(154, 184, 106), { MinHP = 500, MaxHP = 1400, MinSize = 4, MaxSize = 6 })

-- Pláž a království.
species("Coral", "Red", "Coral shroom", 8, "Uncommon", 2, { 90, 200 }, { 34, 54 }, rgb(255, 127, 138), rgb(255, 217, 194))
species("Shell", "Red", "Shell shroom", 8, "Uncommon", 2, { 100, 230 }, { 36, 56 }, rgb(255, 158, 138), rgb(255, 241, 221))
species("Coconut", "Red", "Coconut shroom", 9, "Rare", 3, { 150, 340 }, { 46, 70 }, rgb(122, 79, 48), rgb(201, 168, 120))
species("Pearl", "Red", "Pearl shroom", 9, "Epic", 4, { 320, 760 }, { 85, 125 }, rgb(255, 246, 251), rgb(127, 134, 200), { Glow = 10 })
species("Squire", "Red", "Squire shroom", 24, "Rare", 3, { 440, 860 }, { 160, 225 }, rgb(185, 193, 207), rgb(241, 226, 196))
species("Tower", "Red", "Tower shroom", 24, "Rare", 3, { 480, 940 }, { 165, 235 }, rgb(122, 44, 160), rgb(201, 194, 180))
species("Jewel", "Red", "Jewel shroom", 25, "Legendary", 5, { 1400, 2900 }, { 320, 460 }, rgb(255, 95, 168), rgb(255, 198, 46), { Glow = 14 })

-- Životy patří jen bossům.
for _, mushroom in pairs(Mushrooms) do
	if not table.find(mushroom.Abilities, "ClickBoss") then
		mushroom.MinHP, mushroom.MaxHP = nil, nil
	end
end

return Mushrooms
