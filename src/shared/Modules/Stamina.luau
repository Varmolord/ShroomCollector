-- Energie hráče: co ji ubírá (sprint, skok, úskok, kouzla) a jak se vrací. Počítá ji server, klient si ji dopočítává z atributů
-- Energy, EnergyMost, EnergyAt (stav a kdy platil) a Running (hráč zrovna sprintuje).
local Auras = require(script.Parent:WaitForChild("Auras"))
local Weapons = require(script.Parent:WaitForChild("Weapons"))

local Stamina = {}

Stamina.Run = 7 -- za sekundu sprintu
Stamina.Jump = 8 -- za skok
Stamina.Again = 20 -- kolik jí musí být, aby unavený hráč mohl znovu sprintovat

-- O kolik se energie za sekundu změní.
function Stamina.Rate(boost, running)
	local quick = boost and boost.Energy or 1
	return running and -Stamina.Run / quick or Weapons.Energy.Regen * quick
end

function Stamina.After(energy, most, seconds, boost, running)
	return math.clamp(energy + seconds * Stamina.Rate(boost, running), 0, most)
end

-- Kolik energie hráč teď má a kolik nejvíc může mít (pro klienta).
function Stamina.Now(player)
	local most = player:GetAttribute("EnergyMost") or Weapons.Energy.Most
	local at = player:GetAttribute("EnergyAt")
	if not at then
		return most, most
	end
	return Stamina.After(player:GetAttribute("Energy") or most, most, math.max(0, workspace:GetServerTimeNow() - at), Auras.Active(player), player:GetAttribute("Running") == true), most
end

return Stamina
