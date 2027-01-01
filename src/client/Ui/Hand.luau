-- Co má hráč právě v ruce: uid zbraně, "Rod", druh kamínku, nebo "Fist" (prázdné ruce). Mění se klávesami rychlé lišty.
-- Obrazovka se přepne hned, server to potvrdí o okamžik později (stav Hand). V ruce je vždycky jen jedna věc.
local Hand = { Now = "Fist" }

local WAIT = 1.5 -- jak dlouho má vlastní volba přednost před stavem ze serveru
local wanted, listeners = nil, {}

local function put(id)
	if id == Hand.Now then
		return
	end
	local before = Hand.Now
	Hand.Now = id
	for _, listener in ipairs(listeners) do
		listener(id, before)
	end
end

function Hand.OnChange(listener)
	table.insert(listeners, listener)
end

-- Jak to vidí server: data.Hand je "Weapon", "Fist", "Rod" nebo druh kamínku.
function Hand.Of(state)
	if (state.Hand or "Weapon") == "Weapon" then
		return state.Worn and state.Worn.Weapon or "Fist"
	end
	return state.Hand
end

function Hand.Set(id)
	wanted = os.clock() + WAIT
	put(id)
end

-- Stejná klávesa podruhé věc zase schová.
function Hand.Toggle(id)
	local new = Hand.Now == id and "Fist" or id
	Hand.Set(new)
	return new
end

function Hand.Update(state)
	local id = Hand.Of(state)
	if id == Hand.Now or not wanted or os.clock() > wanted then
		wanted = nil
		put(id)
	end
end

-- Server volbu odmítl.
function Hand.Refuse()
	wanted = nil
end

return Hand
