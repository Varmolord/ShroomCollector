-- Kostry postav a výpočet paže. Animace říkají jen to, kde má být ruka, loket se dopočítá sám.
-- Souřadnice jsou v prostoru modelu (čelem k +Z) a odpovídají assets/source/stall.js.
local NpcRigs = {}

local v = Vector3.new

NpcRigs.Merchant = {
	Hat = v(0, 4.9, -0.3),
	Eyes = v(0, 4, 1.34),
	R = { Shoulder = v(1.45, 3, 0.3), Elbow = v(2.6, 2.7, 1.5), Hand = v(2.75, 4.2, 2.4), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.45, 3, 0.3), Elbow = v(-2.6, 2.5, 1.2), Hand = v(-2.45, 2.95, 2.55), Pole = v(-0.8, -1, 0.1) },
	Item = v(2.8, 4.95, 2.45),
}

NpcRigs.QuestMaster = {
	Hat = v(0.3, 5.4, 0),
	Eyes = v(0, 3.95, 1.5),
	R = { Shoulder = v(1.6, 3, 0.4), Elbow = v(2.9, 2.6, 1.3), Hand = v(2.9, 4.25, 2.25), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.6, 3, 0.4), Elbow = v(-2.8, 2.4, 1.2), Hand = v(-2.55, 2.95, 2.6), Pole = v(-0.8, -1, 0.1) },
	Item = v(2.95, 4.75, 2.35),
}

-- Sahra sedí na létajícím koberci, má proto paže výš.
NpcRigs.Canyon = {
	R = { Shoulder = v(0.85, 4.95, 0.2), Elbow = v(1.75, 4.15, 0.9), Hand = v(1.9, 4.6, 2), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-0.85, 4.95, 0.2), Elbow = v(-1.75, 4.15, 0.9), Hand = v(-1.9, 4.6, 2), Pole = v(-0.8, -1, 0.1) },
}

NpcRigs.Beach = {
	R = { Shoulder = v(1.45, 3, 0.3), Elbow = v(2.6, 2.7, 1.4), Hand = v(2.6, 4.05, 2.42), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.45, 3, 0.3), Elbow = v(-2.6, 2.7, 1.4), Hand = v(-2.6, 4.05, 2.42), Pole = v(-0.8, -1, 0.1) },
}
NpcRigs.Kingdom = {
	R = { Shoulder = v(1.45, 3, 0.3), Elbow = v(2.6, 2.7, 1.5), Hand = v(2.6, 4.3, 2.35), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.45, 3, 0.3), Elbow = v(-2.6, 2.7, 1.5), Hand = v(-2.6, 4.3, 2.35), Pole = v(-0.8, -1, 0.1) },
}

-- Otočení, které převede směr a na směr b.
local function rotationBetween(a, b)
	a, b = a.Unit, b.Unit
	local axis = a:Cross(b)
	local dot = math.clamp(a:Dot(b), -1, 1)
	if axis.Magnitude < 1e-4 then
		if dot > 0 then
			return CFrame.new()
		end
		local side = math.abs(a.X) < 0.9 and v(1, 0, 0) or v(0, 1, 0)
		return CFrame.fromAxisAngle(a:Cross(side).Unit, math.pi)
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(dot))
end

local function around(pivot, rotation, newPivot)
	return CFrame.new(newPivot) * rotation * CFrame.new(-pivot)
end

-- Vrátí posun horní části paže, předloktí a skutečnou polohu ruky pro daný cíl.
function NpcRigs.SolveArm(arm, target)
	local upper = (arm.Elbow - arm.Shoulder).Magnitude
	local fore = (arm.Hand - arm.Elbow).Magnitude
	local offset = target - arm.Shoulder
	local distance = math.clamp(offset.Magnitude, math.abs(upper - fore) + 0.05, upper + fore - 0.02)
	local direction = offset.Magnitude > 0.01 and offset.Unit or v(0, 0, 1)
	local hand = arm.Shoulder + direction * distance

	local cosine = math.clamp((upper * upper + distance * distance - fore * fore) / (2 * upper * distance), -1, 1)
	local bend = arm.Pole - direction * arm.Pole:Dot(direction)
	bend = bend.Magnitude > 0.01 and bend.Unit or v(0, -1, 0)
	local elbow = arm.Shoulder + direction * upper * cosine + bend * upper * math.sqrt(1 - cosine * cosine)

	return around(arm.Shoulder, rotationBetween(arm.Elbow - arm.Shoulder, elbow - arm.Shoulder), arm.Shoulder),
		around(arm.Elbow, rotationBetween(arm.Hand - arm.Elbow, hand - elbow), elbow),
		hand
end

return NpcRigs
