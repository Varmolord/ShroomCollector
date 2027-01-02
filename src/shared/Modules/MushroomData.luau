-- Houby. Jména, popisy a nejnižší ceny jsou v Catalog.json (viz Book).
local Book = require(script.Parent:WaitForChild("Book"))

local Mushrooms = {

	Red = {
		-- 🏷️ ZÁKLADNÍ IDENTIFIKACE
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

local function species(id, base, level, rarity, rarityLevel, value, xp, cap, stem, extra)
	local changes = {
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

species("Button", "Red", 1, "Common", 1, { 3, 12 }, { 4, 7 }, rgb(196, 154, 108), CREAM)
species("Moss", "Red", 2, "Uncommon", 2, { 15, 40 }, { 9, 15 }, rgb(98, 146, 62), rgb(214, 220, 180), { CapMaterial = M.Grass })
species("Snowcap", "Red", 3, "Uncommon", 2, { 25, 60 }, { 13, 20 }, rgb(238, 246, 255), rgb(150, 190, 220), { CapMaterial = M.Snow })
species("Cactus", "Red", 6, "Uncommon", 2, { 60, 140 }, { 26, 42 }, rgb(232, 98, 140), rgb(98, 152, 88))
species("Crystal", "Red", 10, "Rare", 3, { 120, 300 }, { 50, 80 }, rgb(120, 214, 232), rgb(214, 240, 246), { CapMaterial = M.Glass, Glow = 10 })
species("Bog", "Red", 15, "Uncommon", 2, { 160, 320 }, { 70, 100 }, rgb(98, 84, 48), rgb(150, 150, 104), { CapMaterial = M.Mud })
species("Toxic", "Red", 15, "Rare", 3, { 240, 480 }, { 95, 135 }, rgb(170, 240, 40), rgb(92, 72, 120), { CapMaterial = M.Neon, Glow = 12 })
species("Blossom", "Red", 20, "Rare", 3, { 350, 700 }, { 130, 190 }, rgb(248, 168, 200), rgb(255, 238, 242))
species("Ash", "Red", 28, "Rare", 3, { 500, 900 }, { 180, 250 }, rgb(74, 72, 78), rgb(150, 146, 150), { CapMaterial = M.Slate })
species("Lava", "Red", 28, "Epic", 4, { 700, 1400 }, { 230, 320 }, rgb(255, 96, 24), rgb(58, 46, 48), { CapMaterial = M.Neon, Glow = 14 })
species("Void", "Red", 33, "Epic", 4, { 1000, 1900 }, { 300, 420 }, rgb(44, 28, 78), rgb(128, 104, 190), { CapMaterial = M.Glass })
species("Star", "Red", 33, "Legendary", 5, { 1500, 2800 }, { 400, 560 }, rgb(150, 170, 255), rgb(240, 240, 255), { CapMaterial = M.Neon, Glow = 16 })
species("Golden", "Sun", 1, "Legendary", 6, { 300, 600 }, { 80, 120 }, rgb(255, 196, 40), rgb(255, 232, 160), { Abilities = { "Touchable", "Clickable" }, CapMaterial = M.Foil, Glow = 16 })
species("King", "Click", 24, "Legendary", 5, { 2500, 6000 }, { 400, 700 }, rgb(122, 44, 160), rgb(236, 214, 160), { MinHP = 400, MaxHP = 1200, MinSize = 4, MaxSize = 6 })

-- Druhá vlna: dva druhy do každé zóny a dva bossové.
species("Honey", "Red", 1, "Common", 1, { 6, 18 }, { 5, 8 }, rgb(232, 165, 58), rgb(243, 223, 178))
species("Morel", "Red", 2, "Rare", 3, { 60, 150 }, { 18, 26 }, rgb(185, 132, 82), rgb(240, 224, 189))
species("Igloo", "Red", 3, "Uncommon", 2, { 40, 90 }, { 15, 23 }, rgb(238, 247, 253), rgb(214, 232, 242))
species("Frostbell", "Red", 4, "Rare", 3, { 90, 220 }, { 24, 36 }, rgb(90, 169, 230), rgb(127, 180, 214))
species("Dune", "Red", 6, "Uncommon", 2, { 80, 170 }, { 28, 44 }, rgb(217, 164, 90), rgb(232, 207, 154))
species("Fossil", "Red", 7, "Rare", 3, { 150, 380 }, { 40, 60 }, rgb(196, 154, 108), rgb(203, 184, 148))
species("Candy", "Red", 10, "Uncommon", 2, { 140, 320 }, { 50, 76 }, rgb(255, 111, 168), rgb(255, 255, 255))
species("Lantern", "Red", 11, "Epic", 4, { 350, 800 }, { 90, 130 }, rgb(255, 184, 77), rgb(106, 74, 138), { Glow = 18 })
species("Jelly", "Red", 8, "Rare", 3, { 130, 300 }, { 45, 68 }, rgb(111, 214, 192), rgb(63, 168, 148))
species("Eyeball", "Red", 16, "Epic", 4, { 500, 1100 }, { 140, 200 }, rgb(224, 69, 47), rgb(111, 138, 74))
species("Heart", "Red", 20, "Rare", 3, { 400, 820 }, { 135, 195 }, rgb(238, 74, 120), rgb(255, 240, 244))
species("Butterfly", "Red", 21, "Epic", 4, { 700, 1500 }, { 190, 270 }, rgb(255, 154, 208), rgb(251, 233, 243))
species("Obsidian", "Red", 28, "Rare", 3, { 550, 1000 }, { 185, 255 }, rgb(74, 64, 104), rgb(58, 52, 70))
species("Phoenix", "Red", 28, "Legendary", 5, { 1800, 3600 }, { 380, 540 }, rgb(255, 122, 30), rgb(255, 217, 160), { Glow = 16 })
species("Moon", "Red", 33, "Epic", 4, { 1100, 2100 }, { 310, 430 }, rgb(255, 233, 168), rgb(201, 194, 236), { Glow = 12 })
species("Planet", "Red", 35, "Legendary", 5, { 2600, 4800 }, { 520, 740 }, rgb(232, 138, 90), rgb(138, 127, 208), { Glow = 12 })
species("Yeti", "Click", 5, "Epic", 4, { 700, 2200 }, { 120, 220 }, rgb(79, 154, 214), rgb(244, 249, 252), { MinHP = 120, MaxHP = 420, MinSize = 3, MaxSize = 5 })
species("Reefback", "Click", 8, "Epic", 4, { 1200, 3400 }, { 180, 320 }, rgb(47, 143, 158), rgb(224, 112, 154), { MinHP = 200, MaxHP = 700, MinSize = 5.5, MaxSize = 6.5 })
species("Witch", "Click", 17, "Legendary", 5, { 3000, 7000 }, { 450, 760 }, rgb(61, 42, 92), rgb(154, 184, 106), { MinHP = 500, MaxHP = 1400, MinSize = 4, MaxSize = 6 })

-- Pláž a království.
species("Coral", "Red", 8, "Uncommon", 2, { 90, 200 }, { 34, 54 }, rgb(255, 127, 138), rgb(255, 217, 194))
species("Shell", "Red", 8, "Uncommon", 2, { 100, 230 }, { 36, 56 }, rgb(255, 158, 138), rgb(255, 241, 221))
species("Coconut", "Red", 9, "Rare", 3, { 150, 340 }, { 46, 70 }, rgb(122, 79, 48), rgb(201, 168, 120))
species("Pearl", "Red", 9, "Epic", 4, { 320, 760 }, { 85, 125 }, rgb(255, 246, 251), rgb(127, 134, 200), { Glow = 10 })
species("Squire", "Red", 24, "Rare", 3, { 440, 860 }, { 160, 225 }, rgb(185, 193, 207), rgb(241, 226, 196))
species("Tower", "Red", 24, "Rare", 3, { 480, 940 }, { 165, 235 }, rgb(122, 44, 160), rgb(201, 194, 180))
species("Jewel", "Red", 25, "Legendary", 5, { 1400, 2900 }, { 320, 460 }, rgb(255, 95, 168), rgb(255, 198, 46), { Glow = 14 })

-- Třetí vlna: každý biom má aspoň deset druhů.
species("Puffball", "Red", 1, "Common", 1, { 8, 20 }, { 7, 10 }, rgb(205, 185, 142), rgb(245, 235, 214))
species("Trumpet", "Red", 2, "Uncommon", 2, { 15, 40 }, { 10, 15 }, rgb(122, 100, 116), rgb(245, 235, 214))
species("Bracket", "Red", 2, "Uncommon", 2, { 15, 40 }, { 10, 15 }, rgb(217, 138, 62), rgb(245, 235, 214))
species("Acorncap", "Red", 3, "Rare", 3, { 25, 65 }, { 14, 20 }, rgb(201, 138, 74), rgb(245, 235, 214))
species("Snowman", "Red", 3, "Uncommon", 2, { 40, 90 }, { 16, 24 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Snowflake", "Red", 4, "Rare", 3, { 65, 145 }, { 22, 32 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Frozen", "Red", 4, "Rare", 3, { 65, 145 }, { 22, 32 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Pinecap", "Red", 3, "Uncommon", 2, { 40, 90 }, { 16, 24 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Aurora", "Red", 5, "Epic", 4, { 120, 270 }, { 32, 48 }, rgb(90, 255, 192), rgb(245, 235, 214))
species("Wheel", "Red", 6, "Uncommon", 2, { 80, 170 }, { 28, 42 }, rgb(237, 200, 136), rgb(245, 235, 214))
species("Skullcap", "Red", 7, "Rare", 3, { 130, 270 }, { 38, 57 }, rgb(243, 232, 207), rgb(245, 235, 214))
species("Mesa", "Red", 6, "Uncommon", 2, { 80, 170 }, { 28, 42 }, rgb(224, 138, 78), rgb(245, 235, 214))
species("Tumble", "Red", 6, "Common", 1, { 40, 85 }, { 20, 29 }, rgb(214, 171, 102), rgb(245, 235, 214))
species("Sombrero", "Red", 7, "Rare", 3, { 130, 270 }, { 38, 57 }, rgb(255, 210, 31), rgb(245, 235, 214))
species("Rattler", "Red", 8, "Epic", 4, { 240, 510 }, { 56, 84 }, rgb(201, 152, 74), rgb(245, 235, 214))
species("Starfish", "Red", 8, "Uncommon", 2, { 100, 230 }, { 36, 54 }, rgb(200, 240, 255), rgb(245, 235, 214))
species("Urchin", "Red", 9, "Rare", 3, { 160, 370 }, { 49, 73 }, rgb(160, 111, 216), rgb(245, 235, 214))
species("Anemone", "Red", 9, "Rare", 3, { 160, 370 }, { 49, 73 }, rgb(255, 154, 200), rgb(245, 235, 214))
species("Crabcap", "Red", 8, "Uncommon", 2, { 100, 230 }, { 36, 54 }, rgb(255, 176, 138), rgb(245, 235, 214))
species("Parasol", "Red", 8, "Common", 1, { 50, 115 }, { 25, 38 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Prism", "Red", 11, "Rare", 3, { 225, 510 }, { 70, 105 }, rgb(238, 66, 86), rgb(245, 235, 214))
species("Pinwheel", "Red", 10, "Uncommon", 2, { 140, 320 }, { 52, 78 }, rgb(255, 111, 168), rgb(245, 235, 214))
species("Bubbles", "Red", 10, "Common", 1, { 70, 160 }, { 36, 55 }, rgb(159, 216, 255), rgb(245, 235, 214))
species("Unicorn", "Red", 13, "Epic", 4, { 420, 960 }, { 104, 156 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Cloud", "Red", 11, "Rare", 3, { 225, 510 }, { 70, 105 }, rgb(122, 208, 255), rgb(245, 235, 214))
species("Lollipop", "Red", 10, "Uncommon", 2, { 140, 320 }, { 52, 78 }, rgb(255, 79, 138), rgb(245, 235, 214))
species("Flytrap", "Red", 16, "Rare", 3, { 270, 545 }, { 97, 146 }, rgb(168, 200, 74), rgb(245, 235, 214))
species("Cauldron", "Red", 17, "Epic", 4, { 510, 1020 }, { 144, 216 }, rgb(138, 240, 58), rgb(245, 235, 214))
species("Tentacle", "Red", 16, "Rare", 3, { 270, 545 }, { 97, 146 }, rgb(106, 74, 138), rgb(245, 235, 214))
species("Lilypad", "Red", 15, "Uncommon", 2, { 170, 340 }, { 72, 108 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Ribs", "Red", 16, "Rare", 3, { 270, 545 }, { 97, 146 }, rgb(168, 240, 80), rgb(245, 235, 214))
species("Wisp", "Red", 17, "Epic", 4, { 510, 1020 }, { 144, 216 }, rgb(122, 255, 216), rgb(245, 235, 214))
species("Tulip", "Red", 20, "Uncommon", 2, { 300, 600 }, { 115, 172 }, rgb(255, 122, 148), rgb(245, 235, 214))
species("Sakura", "Red", 22, "Epic", 4, { 900, 1800 }, { 230, 345 }, rgb(255, 179, 207), rgb(245, 235, 214))
species("Teapot", "Red", 21, "Rare", 3, { 480, 960 }, { 155, 233 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Fan", "Red", 20, "Uncommon", 2, { 300, 600 }, { 115, 172 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Rose", "Red", 21, "Rare", 3, { 480, 960 }, { 155, 233 }, rgb(232, 80, 110), rgb(245, 235, 214))
species("Lotus", "Red", 22, "Epic", 4, { 900, 1800 }, { 230, 345 }, rgb(255, 226, 122), rgb(245, 235, 214))
species("Daisy", "Red", 20, "Common", 1, { 150, 300 }, { 80, 121 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Crown", "Red", 26, "Epic", 4, { 1140, 2280 }, { 290, 435 }, rgb(255, 198, 46), rgb(245, 235, 214))
species("Chalice", "Red", 25, "Rare", 3, { 610, 1215 }, { 196, 294 }, rgb(192, 42, 122), rgb(245, 235, 214))
species("Shield", "Red", 25, "Rare", 3, { 610, 1215 }, { 196, 294 }, rgb(195, 202, 214), rgb(245, 235, 214))
species("Jester", "Red", 24, "Uncommon", 2, { 380, 760 }, { 145, 218 }, rgb(210, 53, 74), rgb(245, 235, 214))
species("Chest", "Red", 26, "Epic", 4, { 1140, 2280 }, { 290, 435 }, rgb(255, 215, 94), rgb(245, 235, 214))
species("Scepter", "Red", 24, "Uncommon", 2, { 380, 760 }, { 145, 218 }, rgb(192, 74, 240), rgb(245, 235, 214))
species("Geyser", "Red", 28, "Uncommon", 2, { 430, 820 }, { 165, 248 }, rgb(200, 244, 251), rgb(245, 235, 214))
species("Ember", "Red", 28, "Common", 1, { 215, 410 }, { 115, 173 }, rgb(255, 154, 30), rgb(245, 235, 214))
species("Dragon", "Red", 30, "Epic", 4, { 1290, 2460 }, { 330, 495 }, rgb(255, 138, 46), rgb(245, 235, 214))
species("Furnace", "Red", 29, "Rare", 3, { 690, 1310 }, { 223, 334 }, rgb(138, 128, 136), rgb(245, 235, 214))
species("Torch", "Red", 28, "Uncommon", 2, { 430, 820 }, { 165, 248 }, rgb(255, 198, 46), rgb(245, 235, 214))
species("Basalt", "Red", 29, "Rare", 3, { 690, 1310 }, { 223, 334 }, rgb(255, 122, 46), rgb(245, 235, 214))
species("Comet", "Red", 33, "Uncommon", 2, { 800, 1500 }, { 260, 390 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Rocket", "Red", 34, "Rare", 3, { 1280, 2400 }, { 351, 526 }, rgb(216, 212, 240), rgb(245, 235, 214))
species("Ufo", "Red", 35, "Epic", 4, { 2400, 4500 }, { 520, 780 }, rgb(138, 255, 192), rgb(245, 235, 214))
species("Dish", "Red", 33, "Uncommon", 2, { 800, 1500 }, { 260, 390 }, rgb(138, 154, 255), rgb(245, 235, 214))
species("Galaxy", "Red", 36, "Legendary", 5, { 4800, 9000 }, { 832, 1248 }, rgb(255, 255, 255), rgb(245, 235, 214))
species("Alien", "Red", 34, "Rare", 3, { 1280, 2400 }, { 351, 526 }, rgb(122, 216, 90), rgb(245, 235, 214))

-- Životy patří jen bossům.
for _, mushroom in pairs(Mushrooms) do
	if not table.find(mushroom.Abilities, "ClickBoss") then
		mushroom.MinHP, mushroom.MaxHP = nil, nil
	end
end

for id, mushroom in pairs(Mushrooms) do
	Book.Worth(mushroom, id)
end

return Mushrooms
