-- Podoba petů z balíčku modelů (assets/source/pets.js), jejich pohyby a vejce. Veverka má vlastní pohyby (Ui/Squirrel).
-- Model je čelem k +Z a stojí v počátku. Klouby: Body, Head, Tail, FR, FL, BR, BL (nohy) a WingR, WingL, kolem čeho se otáčejí, je v PetJoints.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetJoints = require(script.Parent:WaitForChild("PetJoints"))
local Pets = require(script.Parent:WaitForChild("Pets"))

local PetModels = {}

local v, rgb = Vector3.new, Color3.fromRGB
local M = Enum.Material
local BALL = Enum.PartType.Ball
local sin, cos, abs, max, min, pi = math.sin, math.cos, math.abs, math.max, math.min, math.pi

local function template(name)
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	return icons and icons:FindFirstChild(name)
end

function PetModels.Has(kind)
	return Pets.List[kind] ~= nil and (PetJoints[kind] ~= nil or Pets.List[kind].Model == "Squirrel")
end

-- Rozměry zvířete v klidu (bez měřítka).
local SQUIRREL = v(2, 4.6, 5.3)
function PetModels.Size(kind)
	return PetJoints[kind] and PetJoints[kind].Size or SQUIRREL
end

-- Model peta, tack = seznam výstroje koně (Saddle, Bridle…). Dokud svět modely nemá, poslouží jednoduchá náhrada.
function PetModels.Build(kind, tack)
	local model = Instance.new("Model")
	model.Name = "Pet" .. kind
	local function take(name)
		local source = template(name)
		for _, item in ipairs(source and source:GetChildren() or {}) do
			if item:IsA("BasePart") and item:GetAttribute("Joint") ~= "Nut" then
				local copy = item:Clone()
				copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
				copy.Parent = model
			end
		end
		return source ~= nil
	end
	if take(Pets.List[kind].Model) then
		for _, name in ipairs(tack or {}) do
			take("Tack" .. name)
		end
		return model
	end
	local size = PetModels.Size(kind)
	for index, info in ipairs({ { "Body", 0.3, 0.4, 0 }, { "Head", 0.24, 0.75, 0.35 } }) do
		local item = Instance.new("Part")
		item.Name = info[1]
		item.Shape, item.Size, item.CFrame = BALL, v(1, 1, 1) * size.Y * info[2] * 2, CFrame.new(0, size.Y * info[3], size.Z * info[4])
		item.Color, item.Material = Pets.List[kind].Color:Lerp(Color3.new(1, 1, 1), (index - 1) * 0.2), M.SmoothPlastic
		item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
		item:SetAttribute("Joint", info[1])
		item.Parent = model
	end
	return model
end

-- Díly připravené k pohybu. scale = měřítko, rovnou se jím upraví velikosti.
function PetModels.Collect(model, scale)
	local parts = {}
	for _, item in ipairs(model:GetChildren()) do
		if item:IsA("BasePart") then
			table.insert(parts, { Part = item, Joint = item:GetAttribute("Joint") or "Body", Offset = item.CFrame })
			item.Size *= scale
		end
	end
	return parts
end

---------------------------------------------------------------- pohyb
local function around(pivot, x, y, z)
	return CFrame.new(pivot) * CFrame.Angles(x or 0, y or 0, z or 0) * CFrame.new(-pivot)
end

-- Jak se kdo hýbe: Hop = skáče místo chůze, Sit = za chvíli klidu si sedne, Wag = jak moc mává ocasem, Slow = pomalé těžké kroky.
-- Spread = o kolik se křídla za letu roztáhnou (v modelu jsou složená).
local WAYS = {
	Dog = { Sit = true, Wag = 1 }, Cat = { Sit = true, Wag = 0.45 }, Fox = { Sit = true, Wag = 0.5 }, Wolf = { Sit = true, Wag = 0.4 }, FrostWolf = { Sit = true, Wag = 0.4 }, Lynx = { Sit = true, Wag = 0.3 },
	Bunny = { Hop = 1.5, Wag = 0.3 }, Hamster = { Hop = 0.5, Wag = 0.2 }, Marten = { Wag = 0.4 }, Rat = { Wag = 0.35 }, Boar = { Wag = 0.6 }, Chicken = { Wag = 0.1 },
	Bear = { Slow = true, Wag = 0.2 }, PolarBear = { Slow = true, Wag = 0.2 }, Mossback = { Slow = true, Wag = 0.2 }, Owl = { Spread = 1.25, Wag = 0.1 },
}
local PLAIN = { Wag = 0.3 }

-- state = { T = čas, Stride = ujitá cesta v měřítku modelu, Pace = 0 stojí až 1 běží, Rest = jak dlouho stojí, Act = 0 až 1 útočí, Joy = 0 až 1 hlazení, Eat = 0 až 1 žere, Mood = 1 až 4, Fly = letí }.
-- Vrací pohyb každého kloubu.
function PetModels.Pose(kind, state)
	local joints, way = PetJoints[kind], WAYS[kind] or PLAIN
	local t, pace, act, joy, eat = state.T, state.Pace, state.Act or 0, state.Joy or 0, state.Eat or 0
	local calm, high = 1 - pace, joints.Size.Y
	local leg = joints.FR or joints.BR
	local long = leg and leg.Y or high * 0.3
	local phase = state.Stride / max(0.5, long) * (way.Slow and 0.95 or 1.15)
	local J = {}

	local lift, pitch, roll = sin(t * 2.2) * 0.012 * high * calm, 0, 0
	local run = max(0, (pace - 0.55) / 0.45) -- od svižného kroku přechází do cvalu
	if state.Fly then
		lift = sin(t * 6 - 0.6) * -0.05 * high
		pitch = pace * 0.16
	elseif way.Hop then
		local hop = abs(sin(phase * 0.6)) * pace
		lift += hop * way.Hop * 0.3 * high * 0.5
		pitch = cos(phase * 1.2) * 0.16 * pace
	else
		lift += abs(sin(phase)) * 0.035 * high * pace + max(0, sin(phase + 0.9)) * 0.09 * high * run
		pitch = cos(phase + 0.6) * 0.1 * run
		roll = sin(phase) * (way.Slow and 0.05 or 0.02) * pace
	end
	-- Radost: poskakuje na místě. Útok: přikrčí se a vyrazí hlavou napřed.
	lift += abs(sin(joy * pi * 3)) * 0.1 * high * (joy > 0 and joy < 1 and 1 or 0)
	pitch += act * 0.14

	-- Sedne si, když hráč chvíli stojí: zadek klesne, přední nohy zůstanou rovně.
	local sit = way.Sit and not state.Fly and math.clamp(((state.Rest or 0) - 3.5) / 0.7, 0, 1) * (1 - min(1, act * 4 + eat * 4)) or 0
	sit = sit * sit * (3 - 2 * sit)
	local hip = joints.BR or v(0, high * 0.4, 0)
	local body = CFrame.new(0, lift, 0) * around(v(0, high * 0.35, 0), pitch, 0, roll)
	if sit > 0 then
		body *= CFrame.new(0, -hip.Y * 0.42 * sit, 0) * around(v(0, hip.Y, hip.Z), -0.42 * sit)
	end
	J.Body = body

	-- Nohy: chůze křížem, ve cvalu přední a zadní pár zvlášť.
	local wide = way.Slow and 0.42 or 0.58
	for _, side in ipairs({ "R", "L" }) do
		local sign = side == "R" and 1 or -1
		local front, back = joints["F" .. side], joints["B" .. side]
		local stepF = sin(phase + (sign > 0 and 0 or pi) * (1 - run) + sign * 0.25 * run)
		local stepB = sin(phase + (sign > 0 and pi or 0) * (1 - run) + (2.4 + sign * 0.25) * run)
		if way.Hop then
			stepF, stepB = sin(phase * 1.2 + 2.2), sin(phase * 1.2)
		end
		if front then
			local swing = state.Fly and 0.55 or stepF * wide * pace + act * -0.5
			J["F" .. side] = body * around(front, swing + 0.42 * sit)
		end
		if back then
			local swing = state.Fly and 0.8 or stepB * wide * pace
			J["B" .. side] = body * around(back, swing - 0.62 * sit)
		end
		local wing = joints["Wing" .. side]
		if wing then
			local flap
			if state.Fly then
				flap = (way.Spread or 0) + sin(t * (5 + pace * 3 + act * 6)) * 0.55 + 0.05
			else
				flap = (max(0, sin(t * 0.7)) ^ 20 * 0.25 + act + joy * (joy < 1 and 0.6 or 0)) * (0.5 + sin(t * 26) * 0.35)
			end
			J["Wing" .. side] = body * around(wing, 0, state.Fly and sign * -0.12 or 0, sign * flap)
		end
	end

	-- Hlava: rozhlíží se, při běhu kývá, smutný ji nosí níž, při jídle ji skloní k zemi.
	if joints.Head then
		local look = math.floor(sin(t * 0.7) * 1.6 + 0.5) * 0.3 * calm * (1 - eat) * (1 - joy)
		state.Look = (state.Look or 0) + (look - (state.Look or 0)) * 0.12
		local droop = state.Mood == 1 and 0.22 or 0
		local nod = sin(phase * 2) * 0.05 * pace + sin(t * 1.9) * 0.025 * calm
		local peck = kind == "Chicken" and max(0, sin(t * 0.9 + 2)) ^ 16 * 0.9 * calm or 0
		local down = (eat > 0 and eat < 1) and min(1, sin(eat * pi) * 2.2) * (0.55 + sin(t * 14) * 0.1) or 0
		J.Head = body * around(joints.Head, nod + droop + peck + down - act * 0.4 - pitch * 0.5 + 0.3 * sit, state.Look, joy > 0 and joy < 1 and sin(joy * pi * 4) * 0.25 or 0)
	end
	if joints.Tail then
		local happy = ({ 0.25, 0.7, 1, 1.4 })[state.Mood or 2]
		local wag = way.Wag * (happy + joy)
		J.Tail = body * around(joints.Tail, sin(t * 1.7) * 0.06 + pace * 0.12 - (state.Mood == 1 and 0.2 or 0), sin(t * (6 + 6 * wag)) * 0.55 * wag * (1 - run * 0.6), 0)
	end
	return J
end

-- Rozmístí díly. base = kde zvíře stojí a kam kouká (+Z), scale = měřítko.
function PetModels.Apply(parts, base, joints, scale)
	for _, info in ipairs(parts) do
		local joint = joints[info.Joint] or joints.Body or CFrame.identity
		local place = joint * info.Offset
		info.Part.CFrame = base * CFrame.new(place.Position * scale) * place.Rotation
	end
end

---------------------------------------------------------------- vejce
function PetModels.Egg(kind)
	local colors = Pets.Eggs[kind].Colors
	local model = Instance.new("Model")
	model.Name = kind .. "Egg"
	local function add(size, at, color, material)
		local item = Instance.new("Part")
		item.Shape, item.Size, item.CFrame, item.Color, item.Material = BALL, size, CFrame.new(at), color, material or M.SmoothPlastic
		item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
		item.Parent = model
	end
	-- Koule se dá jen kulatá, vejce proto tvoří čtyři přes sebe.
	add(v(2, 2, 2), v(0, 1, 0), colors[1])
	add(v(1.85, 1.85, 1.85), v(0, 1.35, 0), colors[1])
	add(v(1.55, 1.55, 1.55), v(0, 1.72, 0), colors[1])
	add(v(1.15, 1.15, 1.15), v(0, 2.1, 0), colors[1])
	for index = 1, 9 do
		local angle, height = index * 2.4, 0.5 + index % 5 * 0.38
		local reach = math.sqrt(math.max(0.05, 1 - ((height - 1.15) / 1.5) ^ 2)) * 0.8
		add(v(0.46, 0.46, 0.46), v(math.cos(angle) * reach, height, math.sin(angle) * reach), colors[2], kind == "Star" and M.Neon or nil)
	end
	return model
end

return PetModels
