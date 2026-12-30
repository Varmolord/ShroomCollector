-- Zima a horko. Hráč má výdrž od 100 do 0, v drsném kraji ubývá a jinde se rychle vrací.
local Climate = {}

-- Seconds = jak dlouho hráč vydrží bez výbavy. DayOnly = jen když svítí slunce.
Climate.Zones = {
	Frost = { Kind = "Cold", Seconds = 75, Text = "It's freezing here! Nettie in the village sells warm clothes" },
	Canyon = { Kind = "Heat", Seconds = 95, DayOnly = true, Text = "The sun is burning! Nettie in the village sells a hat for that" },
	Volcano = { Kind = "Heat", Seconds = 55, Text = "It's boiling here! Nettie in the village sells cooling gear" },
}
Climate.RecoverSeconds = 14 -- za jak dlouho se výdrž vrátí celá
Climate.Damage = 4 -- životů za sekundu, když výdrž dojde
Climate.SlowBelow = 25 -- pod tolik procent začne hráč zpomalovat
Climate.Slow = 0.25
Climate.CampRadius = 48 -- u obchodníka a u zadavatele úkolů se hráč zahřeje nebo zchladí

-- Podnebí v zóně, nebo nil. night = 0 až 1.
function Climate.At(zoneId, night)
	local info = Climate.Zones[zoneId]
	if not info or (info.DayOnly and night > 0.5) then
		return nil
	end
	return info
end

-- Nová výdrž po dt sekundách. factor = kolikrát déle vydrží s výbavou, relief = je u ohně, ve vodě a podobně.
function Climate.Step(comfort, info, factor, relief, dt)
	if info and not relief then
		return math.max(0, comfort - 100 / (info.Seconds * factor) * dt)
	end
	return math.min(100, comfort + 100 / Climate.RecoverSeconds * dt)
end

return Climate
