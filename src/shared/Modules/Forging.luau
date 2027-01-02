-- Jak Bram kove: co dělá v které sekundě jednoho kola, kde stojí a kde má rozdělanou práci.
-- Všechno je vůči místu, kde stojí u kovadliny (čelem k +Z). Server podle toho ví, kdy je kus na stojanu, klient to hraje.
local Forging = {}

local v = Vector3.new
local pi = math.pi

Forging.Beat = 1.4 -- jedna rána kladivem
-- Úseky kola: jméno a kdy začíná.
Forging.Plan = { { "Heat", 0 }, { "Lay", 5 }, { "Beat", 6 }, { "Heat", 17.2 }, { "Lay", 21.4 }, { "Beat", 22.4 }, { "Quench", 30.8 }, { "Show", 34 }, { "Walk", 36.6 }, { "Hang", 41 }, { "Back", 42.2 }, { "Rest", 46.4 }, { "End", 60 } }

Forging.Anvil = v(1.5, 3.55, 4.2)
Forging.Fire = v(-2, 4.1, -3.2)
Forging.Barrel = v(4.8, 2.7, 0.8)
-- Cesta od kovadliny ke stojanu.
Forging.Route = { v(0, 0, 0), v(-1.9, 0, 2.6), v(-1.7, 0, 8.2) }
Forging.Rack = CFrame.new(10.4, 0, 6.6) * CFrame.Angles(0, math.rad(-35), 0)

local function ease(t, from, to)
	t = math.clamp((t - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Ve kterém úseku je čas t, jak dlouho už trvá a jak je dlouhý.
function Forging.Phase(t)
	for index = #Forging.Plan - 1, 1, -1 do
		local start = Forging.Plan[index][2]
		if t >= start then
			return Forging.Plan[index][1], t - start, Forging.Plan[index + 1][2] - start, index
		end
	end
	return "Heat", 0, 5, 1
end

-- Kolik ran už dopadlo (rána dopadne v čase 1,05 s každého úderu).
function Forging.Blows(t)
	local count = 0
	for index, phase in ipairs(Forging.Plan) do
		if phase[1] == "Beat" then
			local long = Forging.Plan[index + 1][2] - phase[2]
			count += math.clamp(math.floor((math.min(t - phase[2], long) - 1.05) / Forging.Beat) + 1, 0, math.floor(long / Forging.Beat + 0.01))
		end
	end
	return count
end

-- Jak moc kov žhne (0 až 1).
function Forging.Glow(t)
	if t < 5 then
		return ease(t, 0.8, 4.6)
	elseif t < 17.2 then
		return 1 - 0.55 * (t - 5) / 12.2
	elseif t < 21.4 then
		return 0.45 + 0.5 * ease(t, 17.8, 21)
	elseif t < 31.6 then
		return 0.95 - 0.4 * (t - 21.4) / 10.2
	end
	return 0.55 * (1 - ease(t, 31.6, 32.5))
end

-- Tvar: Ingot = ještě jen kus kovu (Long = jak je vytažený), jinak rozpoznatelná věc velká Grow.
function Forging.Shape(t)
	local blows = Forging.Blows(t)
	if blows < 5 then
		return { Ingot = true, Long = 1 + blows * 0.22, Grow = 1 }
	end
	return { Ingot = false, Long = 1, Grow = math.min(1, 0.62 + (blows - 5) * 0.045) }
end

-- Chůze po trase. share = kolik už ušel, back = jde zpátky, goal = kam se v cíli otočí. Vrací posun a natočení.
local function walk(route, since, long, back, goal)
	local total = 0
	for index = 2, #route do
		total += (route[index] - route[index - 1]).Magnitude
	end
	local function at(left)
		left = math.clamp(left, 0, total)
		for index = 2, #route do
			local gap = route[index] - route[index - 1]
			if left <= gap.Magnitude or index == #route then
				return route[index - 1] + gap * math.min(1, left / gap.Magnitude)
			end
			left -= gap.Magnitude
		end
		return route[1]
	end
	local share = ease(since, 0, long)
	local done = total * (back and 1 - share or share)
	-- Dívá se kousek před sebe i za sebe, takže se v zatáčce otáčí plynule.
	local way = (at(done + 1) - at(done - 1)) * (back and -1 or 1)
	local turn = math.atan2(way.X, way.Z)
	local function toward(angle)
		return (angle - turn + pi) % (pi * 2) - pi
	end
	-- Vychází z původního natočení a do cíle dojde už natočený.
	local lean = toward(back and goal or 0) * (1 - ease(since, 0, 0.5)) + toward(back and 0 or goal) * ease(since, long - 0.7, long)
	return at(done), turn + lean
end

-- Kde Bram stojí a kam je otočený. x = kam na stojanu jde věšet. Vrací posun, natočení a jestli právě jde.
function Forging.Stand(t, x)
	local phase, since, long = Forging.Phase(t)
	local fire, barrel = math.atan2(Forging.Fire.X, Forging.Fire.Z), math.atan2(Forging.Barrel.X, Forging.Barrel.Z)
	local facing = math.rad(-35) + pi
	if phase == "Heat" then
		return v(0, 0, 0), fire * ease(since, 0, 0.9) * (1 - ease(since, long - 0.9, long)), false
	elseif phase == "Quench" then
		return v(0, 0, 0), barrel * ease(since, 0, 0.7) * (1 - ease(since, long - 0.6, long)), false
	elseif phase == "Walk" or phase == "Back" or phase == "Hang" then
		local route = table.clone(Forging.Route)
		route[#route + 1] = (Forging.Rack * CFrame.new(x or 0, 0, 3.4)).Position
		if phase == "Hang" then
			return route[#route], facing, false
		end
		local place, turn = walk(route, since, long, phase == "Back", facing)
		return place, turn, true
	end
	return v(0, 0, 0), 0, false
end

-- Na kovadlině leží naplocho: délka podél X, líc nahoru.
local FLAT = CFrame.fromMatrix(v(0, 0, 0), v(0, 0, 1), v(1, 0, 0), v(0, 1, 0))

-- Kde je rozdělaná věc. body = posun a natočení Brama (Stand), slot = místo na stojanu. Nil = nic v ruce nemá.
function Forging.Ware(t, slot)
	local phase, since, long, index = Forging.Phase(t)
	local place, turn = Forging.Stand(t, slot.X)
	local body = CFrame.new(place) * CFrame.Angles(0, turn, 0)
	local held = body * CFrame.new(-0.2, 3.6, 3.1) * FLAT
	local anvil = CFrame.new(Forging.Anvil) * FLAT
	local fire = CFrame.new(Forging.Fire) * CFrame.Angles(0, math.atan2(Forging.Fire.X, Forging.Fire.Z), 0) * FLAT
	if phase == "Heat" then
		local put = ease(since, 0.9, 1.6) * (1 - ease(since, long - 1.5, long - 0.9))
		local from = index == 1 and held or anvil:Lerp(held, ease(since, 0, 0.5))
		return from:Lerp(fire, put)
	elseif phase == "Lay" then
		return held:Lerp(anvil, ease(since, 0, 0.8))
	elseif phase == "Beat" then
		return anvil
	elseif phase == "Quench" then
		local dip = ease(since, 0.8, 1.1) * (1 - ease(since, 2, 2.4))
		local over = body * CFrame.new(0, 4.3, 4.6)
		return anvil:Lerp(over, ease(since, 0, 0.7)) * CFrame.new(0, -1.5 * dip, 0)
	elseif phase == "Show" then
		local up = ease(since, 0, 0.6)
		return (body * CFrame.new(0, 4.3, 3.4)):Lerp(body * CFrame.new(0, 5 + math.sin(since * 2) * 0.1, 2.9) * CFrame.Angles(0, math.sin(since * 2.4) * 0.7, 0), up)
	elseif phase == "Walk" then
		return body * CFrame.new(0, 4.1, 2.9)
	elseif phase == "Hang" then
		return (body * CFrame.new(0, 4.1, 2.9)):Lerp(Forging.Rack * slot, ease(since, 0, 0.9))
	end
	return nil
end

-- Nettie a Mabel: pracují na svém místě, pak hotový kus ukážou, donesou na stolek vedle a dají si pauzu.
-- Show, Walk, Put, Back, Rest = kdy co začíná. Rack = stolek vůči místu, kde stojí.
Forging.Bring = {
	Nettie = { Show = 52, Walk = 55, Put = 58.4, Back = 59.4, Rest = 62.4, Every = 72, Rack = CFrame.new(-7, 0, 0.5) * CFrame.Angles(0, math.rad(20), 0), Facing = math.rad(20) - pi, Route = { v(0, 0, 0), v(-3, 0, 0.8) } },
	Mabel = { Show = 58, Walk = 61, Put = 64.4, Back = 65.4, Rest = 68.4, Every = 80, Rack = CFrame.new(-6, 0, 1) * CFrame.Angles(0, math.rad(25), 0), Facing = math.rad(25) - pi, Route = { v(0, 0, 0), v(-2, 0, 2.4) } },
}

-- Úsek práce: "Work", "Show", "Walk", "Put", "Back", "Rest" a jak dlouho už trvá.
function Forging.Errand(id, t)
	local plan = Forging.Bring[id]
	for _, name in ipairs({ "Rest", "Back", "Put", "Walk", "Show" }) do
		if t >= plan[name] then
			return name, t - plan[name]
		end
	end
	return "Work", t
end

function Forging.Visit(id, t, x)
	local plan, phase, since = Forging.Bring[id], Forging.Errand(id, t)
	if phase ~= "Walk" and phase ~= "Put" and phase ~= "Back" then
		return v(0, 0, 0), 0, false
	end
	local route = table.clone(plan.Route)
	route[#route + 1] = (plan.Rack * CFrame.new(x or 0, 0, 2.9)).Position
	if phase == "Put" then
		return route[#route], plan.Facing, false
	end
	local place, turn = walk(route, since, phase == "Walk" and plan.Put - plan.Walk or plan.Rest - plan.Back, phase == "Back", plan.Facing)
	return place, turn, true
end

-- Kde je hotový kus, který nese na stolek (a jak je velký), nebo nil.
function Forging.Parcel(id, t, slot)
	local phase, since = Forging.Errand(id, t)
	if phase == "Work" or phase == "Back" or phase == "Rest" then
		return nil, 0
	end
	local place, turn = Forging.Visit(id, t, slot.X)
	local body = CFrame.new(place) * CFrame.Angles(0, turn, 0)
	local held = body * CFrame.new(0, 3.7, 2.7)
	if phase == "Show" then
		return body * CFrame.new(0, 3.7 + 0.7 * ease(since, 0.3, 1) * (1 - ease(since, 2.3, 3)), 2.7) * CFrame.Angles(0, math.sin(since * 2.6) * 0.6 * (1 - ease(since, 2.3, 3)), 0), ease(since, 0, 0.45)
	elseif phase == "Put" then
		return held:Lerp(Forging.Bring[id].Rack * slot, ease(since, 0, 0.9)), 1
	end
	return held, 1
end

return Forging
