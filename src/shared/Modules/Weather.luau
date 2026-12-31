-- Počasí, které v kraji občas přijde. Server jen zapíše do workspace, dokdy trvá (atribut "Weather" + kraj),
-- obraz a zvuk si dělá klient a zásahy hlídá WonderService.
local Weather = {}

-- Every = pauza mezi událostmi v sekundách, Seconds = jak dlouho trvá, Slow = o kolik zpomalí venku.
-- Rain = co padá z nebe: Every, Count = kolik kruhů na hráče, Radius, Warn = varování předem, Damage = podíl z celého zdraví,
-- Drop = { věc, šance }, co po dopadu zůstane na zemi.
Weather.List = {
	Frost = { Kind = "Blizzard", Every = { 420, 720 }, Seconds = 40, Slow = 0.1, Start = "A blizzard is coming! Hide in a hot spring, a cave or by a fire", Stop = "The blizzard is over" },
	Canyon = { Kind = "Sandstorm", Every = { 360, 600 }, Seconds = 40, Slow = 0.15, Start = "Sandstorm! You can barely see a thing", Stop = "The storm uncovered something in the sand. Look for a cross!" },
	Volcano = {
		Kind = "Eruption", Every = { 300, 540 }, Seconds = 26, Start = "The volcano is erupting! Keep away from the red circles", Stop = "The volcano calmed down",
		Rain = { Every = 1.3, Count = 2, Radius = 6.5, Warn = 1.5, Damage = 0.16, Drop = { { "Coal", 0.2 }, { "ObsidianShard", 0.14 } }, Color = Color3.fromRGB(255, 106, 30), Size = 3.6 },
	},
	Starfall = {
		Kind = "Star shower", Every = { 300, 540 }, Seconds = 30, Start = "Stars are falling! Catch them, but not with your head", Stop = "The last star has fallen",
		Rain = { Every = 1.2, Count = 2, Radius = 5, Warn = 1.7, Damage = 0.1, Drop = { { "StarShard", 0.16 }, { "Starberry", 0.2 } }, Color = Color3.fromRGB(255, 226, 122), Size = 2.4 },
	},
}

function Weather.Key(zone)
	return "Weather" .. zone
end

-- Zuří v kraji zrovna něco? now = čas serveru.
function Weather.Active(zone, now)
	return Weather.List[zone] ~= nil and (workspace:GetAttribute(Weather.Key(zone)) or 0) > now
end

return Weather
