-- Energie hráče: co ji ubírá (sprint, skok, úskok, máchání zbraní, těžba, kouzla) a jak se vrací. Počítá ji server, klient si ji dopočítává z atributů
-- Energy, EnergyMost, EnergyAt (stav a kdy platil), Running (hráč zrovna sprintuje) a Idle (stojí a nic nedělá).
-- Sama od sebe se vrací jen velmi pomalu, a to i zdraví. Pořádně si hráč odpočine u ohně nebo ve spacáku (Camps.Rest, Camps.Sleep).
local Auras = require(script.Parent:WaitForChild("Auras"))
local Weapons = require(script.Parent:WaitForChild("Weapons"))

local Stamina = {}

Stamina.Run = 2.5 -- za sekundu sprintu
Stamina.Jump = 3 -- za skok
Stamina.Work = 2 -- za ránu krumpáčem nebo sekerou (máchnutí zbraní viz Weapons.Kinds.Tire)
Stamina.Weak = 0.5 -- síla vyčerpaného hráče
Stamina.Again = 8 -- kolik jí musí být, aby unavený hráč mohl znovu sprintovat

Stamina.Idle = { Energy = 0.9, Health = 0.0035, After = 2.5 } -- energie a podíl zdraví za sekundu, After = jak dlouho musí hráč stát
Stamina.Mana = 4.5 -- kolik many se za sekundu vrátí, i v boji
Stamina.Calm = 6 -- kolik sekund po ráně (své i cizí) se ještě nic nevrací

-- O kolik se energie za sekundu změní.
function Stamina.Rate(boost, running, idle)
	local quick = boost and boost.Energy or 1
	return running and -Stamina.Run / quick or idle and Stamina.Idle.Energy * quick or 0
end

function Stamina.After(energy, most, seconds, boost, running, idle)
	return math.clamp(energy + seconds * Stamina.Rate(boost, running, idle), 0, most)
end

-- Kolik energie hráč teď má a kolik nejvíc může mít (pro klienta).
function Stamina.Now(player)
	local most = player:GetAttribute("EnergyMost") or Weapons.Energy.Most
	local at = player:GetAttribute("EnergyAt")
	if not at then
		return most, most
	end
	return Stamina.After(player:GetAttribute("Energy") or most, most, math.max(0, workspace:GetServerTimeNow() - at), Auras.Active(player), player:GetAttribute("Running") == true, player:GetAttribute("Idle") == true), most
end

-- Mana pro hole a jejich kouzla. Vrací se sama pořád, atributy Mana, ManaMost a ManaAt fungují stejně jako u energie.
function Stamina.ManaAfter(mana, most, seconds, boost)
	return math.clamp(mana + seconds * Stamina.Mana * (boost and boost.Energy or 1), 0, most)
end
function Stamina.ManaNow(player)
	local most = player:GetAttribute("ManaMost") or Weapons.Energy.Most
	local at = player:GetAttribute("ManaAt")
	if not at then
		return most, most
	end
	return Stamina.ManaAfter(player:GetAttribute("Mana") or most, most, math.max(0, workspace:GetServerTimeNow() - at), Auras.Active(player)), most
end

return Stamina
