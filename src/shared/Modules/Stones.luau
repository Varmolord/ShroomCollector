-- Hod kamínkem: let po parabole, žabky na vodě, dopad na zem. Server dráhu spočítá, klient ji podle stejných úseků nakreslí.
local Stones = {}

Stones.Speed, Stones.Gravity = 66, 50
Stones.Wait = 0.7 -- pauza mezi hody
Stones.Angle = math.rad(27) -- strměji než takhle se kamínek od vody neodrazí
Stones.Slow = 19 -- pomalejší kamínek se potopí
Stones.Sweep = 1.15 -- kolik sekund trvá ručičce cesta tam a zpátky

-- Jak plochý hod je, podle toho, kde byla ručička (-1 až 1, uprostřed je nejlíp).
function Stones.Flat(needle)
	return math.clamp(1.08 - math.abs(needle) * 1.25, 0, 1)
end
function Stones.Needle(seconds)
	return math.sin(seconds / Stones.Sweep * math.pi * 2 - math.pi / 2)
end

function Stones.At(piece, t)
	return piece.From + piece.Speed * t - Vector3.new(0, Stones.Gravity / 2 * t * t, 0)
end

-- way = vodorovný směr, flat = 0 až 1, height(x, z) = výška země, water = hladina, blocked(a, b) = narazil mezi dvěma body?
-- Vrací úseky { From, Speed, Time, End = "Skip" | "Sink" | "Land" } a počet žabek.
function Stones.Throw(from, way, flat, height, water, random, blocked)
	local lift = 0.5 - 0.45 * flat
	local speed = Vector3.new(way.X, 0, way.Z).Unit * (Stones.Speed * math.cos(lift)) + Vector3.new(0, Stones.Speed * math.sin(lift), 0)
	local pieces, skips, total = {}, 0, 0
	while true do
		local piece = { From = from, Speed = speed, Time = 0 }
		table.insert(pieces, piece)
		local t, last = 0, from
		while not piece.End do
			t += 1 / 40
			total += 1 / 40
			local at = Stones.At(piece, t)
			local ground = height(at.X, at.Z)
			if at.Y <= water and ground < water then
				piece.End = "Sink"
			elseif at.Y <= ground or total > 8 or blocked and blocked(last, at) then
				piece.End = "Land"
			end
			piece.Time, last = t, at
		end
		if piece.End ~= "Sink" then
			return pieces, skips
		end
		local across = math.sqrt(speed.X ^ 2 + speed.Z ^ 2)
		local down = math.abs(speed.Y - Stones.Gravity * t)
		local lucky = random() > (1 - flat) * 0.6
		if across < Stones.Slow or math.atan2(down, across) > Stones.Angle or not lucky or skips >= 20 then
			return pieces, skips
		end
		piece.End = "Skip"
		skips += 1
		local keep = 0.64 + 0.23 * flat + (random() - 0.5) * 0.08
		from = Vector3.new(last.X, water + 0.05, last.Z)
		speed = Vector3.new(speed.X * keep, math.max(5, down * 0.5), speed.Z * keep)
	end
end

return Stones
