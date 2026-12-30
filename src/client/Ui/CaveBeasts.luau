-- Pohyby obyvatel jeskyní. Klouby a jejich středy odpovídají modelům v assets/source/cave.js.
-- Každá funkce dostane t = čas, walk = fáze kroku, pace = 0 stojí až 1 běží, swing = síla útoku 0 až 1, throw = hod 0 až 1.
local CaveBeasts = {}

local v = Vector3.new
local sin, cos, abs, max = math.sin, math.cos, math.abs, math.max

local function around(pivot, x, y, z)
	return CFrame.new(pivot) * CFrame.Angles(x or 0, y or 0, z or 0) * CFrame.new(-pivot)
end

-- Pavouk: nohy se střídají po čtyřech, zadeček se pohupuje. Před hodem ho vystrčí dopředu.
local LEG_ANGLE, LEG_REACH = { 0.75, 0.25, -0.3, -0.85 }, { 1.15, 1, 1, 1.2 }
function CaveBeasts.CaveSpider(t, walk, pace, swing, throw)
	local J = {}
	local bob = sin(t * 2.4) * 0.1 + abs(sin(walk * 2)) * 0.18 * pace
	local body = CFrame.new(0, bob + swing * 0.5, swing * 0.6) * around(v(0, 3, 0), -swing * 0.35 + throw * 0.5, 0, 0)
	J.Body = body
	J.Belly = body * around(v(0, 3.1, -0.8), throw * -1.1 + sin(t * 1.7) * 0.05, sin(walk) * 0.08 * pace, 0)
	J.FangR = body * around(v(0.42, 2.6, 1.9), swing * 0.7 + sin(t * 5) * 0.08, 0, 0)
	J.FangL = body * around(v(-0.42, 2.6, 1.9), swing * 0.7 + sin(t * 5 + 1) * 0.08, 0, 0)
	for index = 0, 3 do
		local a, q = LEG_ANGLE[index + 1], LEG_REACH[index + 1]
		for _, d in ipairs({ -1, 1 }) do
			local name = "Leg" .. (d > 0 and "R" or "L") .. index
			local function at(r, y)
				return v(d * (cos(a) * r * q + 0.4), y, sin(a) * r * q + 0.5)
			end
			-- Sousední a protější nohy jdou proti sobě.
			local phase = walk * 1.6 + ((index + (d > 0 and 1 or 0)) % 2) * math.pi
			local step, lift = sin(phase) * 0.34 * pace, max(0, cos(phase)) * 0.34 * pace
			local rear = index == 0 and swing * 0.9 or 0
			local idle = max(0, sin(t * 1.3 + index * 1.9 + d)) ^ 8 * 0.12
			local upper = CFrame.new(0, bob * 0.4, 0) * around(at(0.6, 3), 0, -d * step, d * (lift + rear + idle))
			J[name .. "A"] = upper
			J[name .. "B"] = upper * around(at(3, 5.3), 0, 0, -d * (lift * 0.7 - rear * 0.3))
		end
	end
	return J
end

-- Netopýr: mává křídly a pohupuje se, při útoku se vrhne dopředu.
function CaveBeasts.CaveBat(t, _, pace, swing)
	local flap = sin(t * (13 + pace * 7))
	local body = CFrame.new(0, -flap * 0.22 + sin(t * 1.6) * 0.3, 0) * CFrame.Angles(pace * 0.35 + swing * 0.5, 0, sin(t * 1.1) * 0.1)
	return {
		Body = body,
		WingR = body * around(v(0.5, 0.3, -0.1), 0, 0, flap * 0.75),
		WingL = body * around(v(-0.5, 0.3, -0.1), 0, 0, -flap * 0.75),
	}
end

-- Medvěd: těžká chůze křížem, při útoku zvedne tlapu a zařve.
function CaveBeasts.CaveBear(t, walk, pace, swing)
	local stride = walk * 0.8
	local sway = sin(stride) * 0.05 * pace
	local body = CFrame.new(0, abs(sin(stride)) * 0.16 * pace + sin(t * 1.6) * 0.04, 0) * around(v(0, 2, -3), -swing * 0.22, sway, sway)
	local J = { Base = body }
	J.Head = body * around(v(0, 5, 2.4), sin(t * 1.2) * 0.06 - swing * 0.3 + sin(stride * 2) * 0.05 * pace, sin(t * 0.7) * 0.25 * (1 - pace), swing * sin(t * 22) * 0.05)
	J.Jaw = J.Head * around(v(0, 4.3, 4.1), swing * 0.6 + max(0, sin(t * 0.9)) * 0.08, 0, 0)
	local function leg(name, x, z, phase, strike)
		J[name] = body * around(v(x, 4.4, z), sin(stride + phase) * 0.45 * pace - (strike or 0), 0, 0)
	end
	leg("FrontR", 1.5, 1.4, 0, swing * 1.5)
	leg("FrontL", -1.5, 1.4, math.pi)
	leg("BackR", 1.5, -3.2, math.pi)
	leg("BackL", -1.5, -3.2, 0)
	return J
end

-- Troll: kolébá se, kyjem se rozmáchne přes hlavu a při hodu švihne volnou rukou.
function CaveBeasts.IceTroll(t, walk, pace, swing, throw)
	local stride = walk * 0.55
	local lean = sin(stride) * 0.07 * pace
	local body = CFrame.new(0, abs(sin(stride)) * 0.25 * pace + sin(t * 1.3) * 0.08, 0) * around(v(0, 3, 0), swing * 0.28 + throw * 0.12, throw * 0.4, lean)
	local J = { Base = body }
	J.Head = body * around(v(0, 10, 1.6), sin(t * 0.9) * 0.05 - swing * 0.15, sin(t * 0.55) * 0.3 * (1 - pace), sin(t * 0.8) * 0.06)
	J.LegR = around(v(1.6, 3.6, 0), sin(stride) * 0.5 * pace, 0, 0)
	J.LegL = around(v(-1.6, 3.6, 0), -sin(stride) * 0.5 * pace, 0, 0)
	-- Kyj: chvíli nahoře, pak rána před sebe.
	J.ArmR = body * around(v(3, 9.8, 0.4), swing * 1.25 + sin(t * 1.3) * 0.05, 0, 0)
	J.ForeR = J.ArmR * around(v(5.4, 8.2, 1), swing * 0.5 + sin(t * 1.3 + 1) * 0.05, 0, 0)
	J.Club = J.ForeR * around(v(6, 10.6, 3.4), swing * 0.35, 0, 0)
	J.ArmL = body * around(v(-3, 9.8, 0.4), -sin(stride) * 0.3 * pace - throw * 1.9, 0, 0)
	J.ForeL = J.ArmL * around(v(-5.2, 7.2, 1), -throw * 0.5 + sin(t * 1.1) * 0.05, 0, 0)
	return J
end

return CaveBeasts
