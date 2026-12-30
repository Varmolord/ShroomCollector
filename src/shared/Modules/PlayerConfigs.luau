local PlayerConfigs = {}

PlayerConfigs.Default = {
	-- 🔪 BOJ A INTERAKCE
	ClickDamage = 1,                   -- Základní DMG při kliknutí
	CriticalChance = 0.05,             -- 5% šance na kritický zásah
	CriticalMultiplier = 2,            -- Kritický zásah udělí dvojnásobek

	-- 💰 ODMĚNY
	CoinMultiplier = 1.0,              -- Násobič coinů z hub
	XPMultiplier = 1.0,                -- Násobič XP za sběr
	Luck = 0,                          -- Bonus na výběr vzácnější houby

	-- 🎁 DROP SYSTÉM
	ItemDropChance = 0.05,             -- 5% šance na item
	ItemLuckBoost = 0,                 -- Bonus k šanci na vzácné itemy

	-- 🧠 ABILITY BOOSTS / GAMEPASSY
	FasterSpawn = false,               -- Zrychlený spawn hub
	AutoClick = false,                 -- Automatické klikání
	AutoCollect = false,               -- Automatické sbírání
	SpawnRareOnly = false,             -- Pouze raritní houby

	-- 🔢 STATISTIKY A PROGRESE
	TotalClicks = 0,
	TotalCollected = 0,
	HighestDamage = 1,
	Level = 1,
	XP = 0,
	XPToNextLevel = 100,

	-- 🎟️ GAMEPASSY A BOOSTY
	Gamepasses = {
		Rarity = false,
		DoubleCoins = false,
		AutoClick = false,
	},
	Boosts = {
		DoubleXP = { Active = false, Expires = 0 },
		CoinRain = { Active = false, Expires = 0 },
	},

	-- 🎮 VIZUÁLY A NASTAVENÍ
	Settings = {
		ShowDamageNumbers = true,
		MusicVolume = 0.5,
		Language = "cz",
		LowGraphics = false,
	},

	-- 🧬 CLASS / ROLE SYSTÉM (volitelné)
	Class = "Starter",
	Bonuses = {
		Farmer = { CoinBoost = 0.25 },
		Collector = { ItemBoost = 0.1 },
		Fighter = { CritChance = 0.15 },
	},
}

-- 🔁 Funkce pro získání hráčova configu (nebo defaultního)
function PlayerConfigs:Get(player)
	if not player then return self.Default end

	local data = player:FindFirstChild("PlayerConfig")
	if data and data:IsA("Folder") then
		-- TODO: můžeš zde mapovat hodnoty z folderu → tabulky
		return self.Default -- dočasně vracíme defaultní
	end

	return self.Default
end

return PlayerConfigs
