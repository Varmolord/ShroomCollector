-- Pohyby veverky: cval se spojenýma nohama, poskoky, čenichání, panáčkování s žaludem, hod, výpad a útěk.
-- Každý díl visí na předchozím: ocas na zádech, tlapky na nohou, hlava na hrudi.
local Squirrel = {}

local v = Vector3.new
local sin, cos, abs, max, min, pi = math.sin, math.cos, math.abs, math.max, math.min, math.pi
local TAU = pi * 2

local SPINE = v(0, 1.55, 0.05)
local NECK = v(0, 1.95, 1.05)
local HIP, KNEE = v(0, 1.25, -0.8), v(0, 0.58, -0.4)
local SHOULDER, ELBOW = v(0, 1.45, 0.72), v(0, 0.78, 0.55)
local TAIL = { v(0, 1.75, -1.3), v(0, 1.85, -1.95), v(0, 2.45, -2.6), v(0, 3.35, -2.85), v(0, 4.25, -2.6), v(0, 4.8, -1.95) }

local function ease(t, from, to)
	t = math.clamp((t - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

local function around(pivot, x, y, z)
	return CFrame.new(pivot) * CFrame.Angles(x or 0, y or 0, z or 0) * CFrame.new(-pivot)
end

-- gait: 0 = stojí, 1 = plný cval. phase = krok cvalu (1 = jeden skok). action a u = co právě dělá a jak dlouho.
-- Vrací pohyb každého kloubu.
function Squirrel.Pose(t, gait, phase, action, u)
	u = u or 0
	local p = phase * TAU
	-- Cval: odraz zadních, let, dopad na přední. Hřbet se přitom ohýbá a napíná.
	local flex = sin(p) * gait
	local lift = max(0, sin(p + 0.9)) * gait
	local hind, fore = sin(p + 0.35) * gait, sin(p + 2.5) * gait
	local pitch = cos(p + 0.6) * 0.16 * gait
	local hop = lift * 0.95
	local breath = sin(t * 5) * 0.02 * (1 - gait)

	local up, reach, armBend, headX, headY, headZ, tailCurl, tailSwing, lunge, nut = 0, 0, 0, 0, 0, 0, 0, 0, 0, nil
	-- Klid: trhavé pohyby hlavy a cukání ocasem.
	local calm = 1 - gait
	headY = calm * (math.floor(sin(t * 0.9) * 2.4 + 0.5) * 0.28)
	headX = calm * sin(t * 13) * 0.035
	local flick = calm * max(0, sin(t * 1.7)) ^ 6 * sin(t * 26) * 0.16

	if action == "Eat" then
		-- Panáčkuje a ohryzává žalud v předních tlapkách.
		up = ease(u, 0, 0.35)
		reach, armBend = 1.15 * up, -1.5 * up
		headX = up * (0.25 + sin(u * 30) * 0.05)
		headY *= 1 - up
		nut = "Hold"
	elseif action == "Throw" then
		-- Vztyčí se, napřáhne a hodí.
		up = ease(u, 0, 0.18) * (1 - ease(u, 0.62, 0.85))
		local swing = ease(u, 0.3, 0.42)
		reach, armBend = up * (2.5 - swing * 2.1), -0.9 * up * (1 - swing)
		headX, headY = -0.1 * up, 0
		tailCurl = up * 0.12 - swing * up * 0.3
		nut = u < 0.38 and "Hold" or nil
	elseif action == "Bite" then
		lunge = sin(min(1, u / 0.4) * pi)
		headX, headY = -0.45 * lunge, 0
		pitch -= lunge * 0.18
		hop += lunge * 0.4
	elseif action == "Scold" then
		-- Naštvaná: dupe a mlátí ocasem.
		headY, headX = sin(u * 5) * 0.12, 0.1
		hop += abs(sin(u * 11)) * 0.12
		tailSwing = sin(u * 22) * 0.22
		pitch += 0.08
	end

	local J = {}
	local feet = v(0, 0.1, -0.75)
	local root = CFrame.new(0, hop + breath, lunge * 1.3) * around(v(0, 1.2, -0.4), pitch) * around(feet, -1.02 * up) * CFrame.new(0, 0.1 * up, 0.1 * up)
	local rump = root * around(SPINE, -flex * 0.3)
	local chest = root * around(SPINE, flex * 0.3 + 0.16 * up)
	J.Rump, J.Chest = rump, chest
	J.Head = chest * around(NECK, headX - flex * 0.2 - pitch * 0.8 + 0.78 * up, headY, headZ)
	local ears = sin(t * 2.3) * 0.05 + gait * 0.45
	J.EarR, J.EarL = J.Head * around(v(0.4, 2.8, 1.05), -ears, 0, 0), J.Head * around(v(-0.4, 2.8, 1.05), -ears - max(0, sin(t * 1.1)) ^ 12 * 0.5, 0, 0)
	for side, sign in pairs({ R = 1, L = -1 }) do
		local late = sign * 0.16 * gait -- nohy v páru nejdou úplně současně
		local h, f = sin(p + 0.35 + late) * gait, sin(p + 2.5 + late) * gait
		J["Thigh" .. side] = rump * around(HIP, h * 0.95 + 0.62 * up, 0, 0)
		J["Shin" .. side] = J["Thigh" .. side] * around(KNEE, -max(0, -h) * 0.9 + max(0, h) * 0.75 + 0.36 * up, 0, 0)
		J["Arm" .. side] = chest * around(SHOULDER, -f * 1.05 - reach, 0, 0)
		J["Paw" .. side] = J["Arm" .. side] * around(ELBOW, -max(0, -f) * 0.8 + armBend, 0, 0) * CFrame.new(-sign * 0.24 * up, 0, 0)
	end
	-- Ocas: vlna, která jím projede od kořene ke špičce. Za běhu se natáhne dozadu.
	local link = rump
	for index = 0, 5 do
		local lag = index * 0.75
		local wave = sin(p - lag) * 0.2 * gait + sin(t * 2.1 - lag) * 0.05 * calm + flick * (index / 3)
		local straight = gait * ({ -0.18, -0.35, -0.42, -0.36, -0.25, -0.12 })[index + 1]
		local side = sin(t * 1.6 - lag) * 0.09 * calm + sin(p * 0.5 - lag) * 0.07 * gait + tailSwing * (0.4 + index * 0.14)
		link *= around(TAIL[index + 1], straight + wave + tailCurl + 0.12 * up, 0, side)
		J["Tail" .. index] = link
	end
	if nut then
		local a, b = J.PawR * v(0.22, 0.1, 1.05), J.PawL * v(-0.22, 0.1, 1.05)
		J.Nut = CFrame.new((a + b) / 2) * CFrame.Angles(0.5, 0, 0)
	end
	return J
end

return Squirrel
