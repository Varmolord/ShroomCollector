-- Házení s mířením: sliz a žalud. Podržením tlačítka se ukáže oblouk a místo dopadu, po puštění věc letí po parabole.
-- Stejný výpočet má klient (kreslí oblouk) i server (rozhoduje, kam to dopadne).
local Tosses = {}

Tosses.Gravity = 60
Tosses.Hold = 0.25 -- po jak dlouhém držení se začne mířit
Tosses.Near = 5
Tosses.Wait = 0.8
-- Reach = nejdelší hod ve studech, Speed = podle ní se počítá doba letu.
Tosses.Kinds = {
	Slime = { Reach = 62, Speed = 48, Radius = 7.5, Seconds = 12, Color = Color3.fromRGB(126, 217, 87), Hint = "to throw the slime" },
	Acorn = { Reach = 78, Speed = 62, Radius = 2.6, Power = 0.4, Color = Color3.fromRGB(226, 160, 84), Hint = "to throw the acorn" },
}

-- Kaluž slizu zpomalí o polovinu a účinek ještě chvilku doznívá.
Tosses.Slow, Tosses.SlowSeconds = 0.5, 0.7
-- Stopa za Shelbym: jak daleko od sebe jsou skvrny, za kolik sekund zaschnou a jak jsou velké.
Tosses.Trail = { Step = 2.6, Seconds = 16, Radius = 1.7, Behind = 3.4 }
Tosses.Recipe = { Items = { { "RawSlime", 1 }, { "Moss", 1 } }, Gives = 2 }

-- Přitáhne cíl do dosahu. Vrací bod, kam se opravdu hodí.
function Tosses.Clamp(id, from, to)
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local far = flat.Magnitude
	local wanted = math.clamp(far, Tosses.Near, Tosses.Kinds[id].Reach)
	if far < 0.05 then
		return nil
	elseif wanted == far then
		return to
	end
	local at = from + flat * (wanted / far)
	return Vector3.new(at.X, to.Y, at.Z)
end

-- Počáteční rychlost a doba letu z bodu do bodu.
function Tosses.Arc(id, from, to)
	local way = to - from
	local flat = math.sqrt(way.X ^ 2 + way.Z ^ 2)
	local time = math.clamp(flat / Tosses.Kinds[id].Speed, 0.35, 1.5) + math.max(0, way.Y) / 60
	return Vector3.new(way.X / time, way.Y / time + Tosses.Gravity * time / 2, way.Z / time), time
end

function Tosses.At(from, speed, t)
	return from + speed * t - Vector3.new(0, Tosses.Gravity / 2 * t * t, 0)
end

-- Kde oblouk do něčeho narazí. cast(a, b) vrací { Position, Normal } nebo nil. Letí se i kousek za cíl, aby hod nezůstal viset ve vzduchu.
function Tosses.Land(from, speed, time, cast)
	local last = from
	for step = 1, math.ceil((time + 1.2) / 0.05) do
		local t = step * 0.05
		local at = Tosses.At(from, speed, t)
		local hit = cast(last, at)
		if hit then
			local part = (hit.Position - last).Magnitude / math.max(0.01, (at - last).Magnitude)
			return hit.Position, t - 0.05 + 0.05 * math.clamp(part, 0, 1), hit.Normal
		end
		last = at
	end
	return Tosses.At(from, speed, time), time, nil
end

return Tosses
