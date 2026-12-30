-- Den a noc. Čas se počítá ze serverových hodin, takže ho mají všichni stejný a nemusí se nic posílat.
local DayCycle = {}

DayCycle.DaySeconds = 600 -- od úsvitu do soumraku
DayCycle.NightSeconds = 240 -- noc je kratší, ať se hráč nenudí ve tmě
local SUNRISE, SUNSET = 6, 18.5

-- Herní hodiny (0 až 24) v daném serverovém čase.
function DayCycle.Clock(seconds)
	local at = seconds % (DayCycle.DaySeconds + DayCycle.NightSeconds)
	if at < DayCycle.DaySeconds then
		return SUNRISE + (SUNSET - SUNRISE) * at / DayCycle.DaySeconds
	end
	return (SUNSET + (24 - SUNSET + SUNRISE) * (at - DayCycle.DaySeconds) / DayCycle.NightSeconds) % 24
end

-- Jak moc je noc: 0 ve dne, 1 v noci, mezi tím svítání a soumrak.
function DayCycle.Night(clock)
	local fromNoon = math.abs((clock - 12.25 + 12) % 24 - 12)
	return math.clamp((fromNoon - 5.6) / 1.4, 0, 1)
end

return DayCycle
