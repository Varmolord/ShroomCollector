-- Peti a vejce z obyčejných dílů. Každý díl patří ke kloubu, pohyb počítá PetModels.Pose.
-- Střed je na zemi pod zvířetem, dívá se na -Z. { kloub, tvar, velikost, poloha, natočení, barva, materiál }.
local Pets = require(script.Parent:WaitForChild("Pets"))

local PetModels = {}

local v, rgb = Vector3.new, Color3.fromRGB
local M = Enum.Material
local BOX, BALL, ROUND, WEDGE = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge
local BLACK, WHITE, PINK = rgb(34, 30, 36), rgb(255, 252, 246), rgb(255, 150, 170)

local MODELS = {}

-- Společná očka s jiskrou, ať jsou všichni roztomilí.
local function eyes(list, y, z, apart, size)
	for _, side in ipairs({ -1, 1 }) do
		table.insert(list, { "Head", BALL, v(size, size, size), v(side * apart, y, z), nil, BLACK })
		table.insert(list, { "Head", BALL, v(size, size, size) * 0.4, v(side * apart + size * 0.16, y + size * 0.22, z - size * 0.36), nil, WHITE })
	end
end
local function legs(list, size, x, front, back, y, color)
	for index, spot in ipairs({ { -x, front }, { x, front }, { -x, back }, { x, back } }) do
		table.insert(list, { (index == 1 or index == 4) and "LegA" or "LegB", BOX, size, v(spot[1], y, spot[2]), nil, color })
	end
end

local fur, cream, dark = rgb(206, 118, 58), rgb(252, 228, 190), rgb(150, 78, 38)
MODELS.Squirrel = {
	{ "Body", BALL, v(1.3, 1.3, 1.3), v(0, 0.95, 0.15), nil, fur }, { "Body", BALL, v(0.95, 0.95, 0.95), v(0, 0.85, -0.2), nil, cream },
	{ "Head", BALL, v(1.35, 1.35, 1.35), v(0, 1.95, -0.35), nil, fur }, { "Head", BALL, v(0.62, 0.62, 0.62), v(0, 1.75, -0.85), nil, cream }, { "Head", BALL, v(0.2, 0.2, 0.2), v(0, 1.88, -1.14), nil, dark },
	{ "Head", BOX, v(0.3, 0.55, 0.16), v(-0.42, 2.68, -0.25), v(0, 0, 14), dark }, { "Head", BOX, v(0.3, 0.55, 0.16), v(0.42, 2.68, -0.25), v(0, 0, -14), dark },
	{ "Tail", BALL, v(0.9, 0.9, 0.9), v(0, 1.1, 1), nil, dark }, { "Tail", BALL, v(1.2, 1.2, 1.2), v(0, 1.85, 1.3), nil, fur }, { "Tail", BALL, v(1.05, 1.05, 1.05), v(0, 2.6, 1.1), nil, rgb(230, 150, 84) },
	{ "Body", BALL, v(0.5, 0.5, 0.5), v(0, 1.05, -0.78), nil, rgb(150, 98, 52) }, { "Body", ROUND, v(0.16, 0.52, 0.52), v(0, 1.28, -0.78), v(0, 0, 90), rgb(96, 62, 40) },
}
legs(MODELS.Squirrel, v(0.38, 0.4, 0.55), 0.4, -0.3, 0.45, 0.2, dark)
eyes(MODELS.Squirrel, 2.08, -0.88, 0.36, 0.32)

local moss, belly = rgb(110, 160, 84), rgb(168, 206, 120)
MODELS.Spiderling = {
	{ "Body", BALL, v(1.6, 1.6, 1.6), v(0, 1.15, 0.65), nil, moss }, { "Body", BALL, v(0.5, 0.5, 0.5), v(-0.35, 1.8, 0.75), nil, belly }, { "Body", BALL, v(0.36, 0.36, 0.36), v(0.3, 1.85, 1), nil, belly }, { "Body", BALL, v(0.4, 0.4, 0.4), v(0.2, 1.9, 0.4), nil, belly },
	{ "Head", BALL, v(1.3, 1.3, 1.3), v(0, 1.1, -0.55), nil, belly }, { "Head", BOX, v(0.12, 0.3, 0.12), v(-0.18, 0.55, -1.02), nil, WHITE }, { "Head", BOX, v(0.12, 0.3, 0.12), v(0.18, 0.55, -1.02), nil, WHITE },
	{ "Head", BALL, v(0.2, 0.2, 0.2), v(-0.2, 1.62, -0.98), nil, BLACK }, { "Head", BALL, v(0.2, 0.2, 0.2), v(0.2, 1.62, -0.98), nil, BLACK },
}
for index = 0, 7 do
	local side, row = index % 2 == 0 and -1 or 1, math.floor(index / 2)
	local z = -0.65 + row * 0.42
	table.insert(MODELS.Spiderling, { (row + index) % 2 == 0 and "LegA" or "LegB", BOX, v(0.9, 0.2, 0.2), v(side * 0.95, 1.15, z), v(0, 0, side * 32), dark })
	table.insert(MODELS.Spiderling, { (row + index) % 2 == 0 and "LegA" or "LegB", BOX, v(0.18, 1.05, 0.18), v(side * 1.4, 0.72, z), v(0, 0, side * 14), rgb(88, 60, 44) })
end
eyes(MODELS.Spiderling, 1.18, -1.08, 0.32, 0.34)

local night, wing = rgb(134, 104, 190), rgb(96, 72, 150)
MODELS.Bat = {
	{ "Body", BALL, v(1.4, 1.4, 1.4), v(0, 0.9, 0), nil, night }, { "Body", BALL, v(0.9, 0.9, 0.9), v(0, 0.72, -0.35), nil, rgb(206, 186, 236) },
	{ "Head", BOX, v(0.5, 0.85, 0.16), v(-0.45, 1.75, 0), v(0, 0, 16), night }, { "Head", BOX, v(0.5, 0.85, 0.16), v(0.45, 1.75, 0), v(0, 0, -16), night }, { "Head", BOX, v(0.24, 0.5, 0.18), v(-0.45, 1.72, -0.03), v(0, 0, 16), PINK }, { "Head", BOX, v(0.24, 0.5, 0.18), v(0.45, 1.72, -0.03), v(0, 0, -16), PINK },
	{ "Head", BOX, v(0.1, 0.2, 0.1), v(-0.14, 0.72, -0.78), nil, WHITE }, { "Head", BOX, v(0.1, 0.2, 0.1), v(0.14, 0.72, -0.78), nil, WHITE },
	{ "Body", BOX, v(0.42, 0.42, 0.42), v(0, 0.2, -0.45), v(45, 45, 0), rgb(110, 230, 255), M.Neon },
}
for _, side in ipairs({ -1, 1 }) do
	local joint = side < 0 and "WingL" or "WingR"
	table.insert(MODELS.Bat, { joint, BOX, v(1.1, 0.14, 0.9), v(side * 1.15, 1.1, 0.1), v(0, 0, side * 12), wing })
	table.insert(MODELS.Bat, { joint, BOX, v(0.95, 0.12, 0.65), v(side * 2.05, 1.2, 0.2), v(0, side * -14, side * -8), night })
end
eyes(MODELS.Bat, 1.08, -0.6, 0.3, 0.32)

local snow, ice = rgb(236, 244, 250), rgb(170, 214, 240)
MODELS.FrostCub = {
	{ "Body", BALL, v(1.7, 1.7, 1.7), v(0, 1.15, 0.3), nil, snow }, { "Body", ROUND, v(0.3, 1.5, 1.5), v(0, 1.5, -0.35), v(0, 90, 0), rgb(222, 80, 76) }, { "Body", BOX, v(0.34, 0.8, 0.16), v(0.42, 1, -0.78), v(0, 0, 8), rgb(196, 60, 60) },
	{ "Head", BALL, v(1.6, 1.6, 1.6), v(0, 2.2, -0.45), nil, snow }, { "Head", BALL, v(0.72, 0.72, 0.72), v(0, 1.98, -1.1), nil, WHITE }, { "Head", BALL, v(0.28, 0.28, 0.28), v(0, 2.14, -1.44), nil, BLACK },
	{ "Head", BALL, v(0.58, 0.58, 0.58), v(-0.6, 2.88, -0.3), nil, snow }, { "Head", BALL, v(0.58, 0.58, 0.58), v(0.6, 2.88, -0.3), nil, snow }, { "Head", BALL, v(0.32, 0.32, 0.32), v(-0.6, 2.9, -0.5), nil, ice }, { "Head", BALL, v(0.32, 0.32, 0.32), v(0.6, 2.9, -0.5), nil, ice },
	{ "Tail", BALL, v(0.5, 0.5, 0.5), v(0, 1.3, 1.2), nil, WHITE }, { "Body", BOX, v(0.26, 0.8, 0.26), v(-0.3, 2, 0.6), v(-24, 20, 12), ice, M.Glass }, { "Body", BOX, v(0.22, 0.6, 0.22), v(0.35, 1.95, 0.7), v(-30, 0, -16), ice, M.Glass },
}
legs(MODELS.FrostCub, v(0.55, 0.6, 0.6), 0.5, -0.3, 0.8, 0.3, rgb(214, 228, 238))
eyes(MODELS.FrostCub, 2.4, -1.12, 0.4, 0.32)

local red, gold = rgb(226, 74, 60), rgb(255, 204, 90)
MODELS.Dragonling = {
	{ "Body", BALL, v(1.5, 1.5, 1.5), v(0, 1.05, 0.2), nil, red }, { "Body", BALL, v(1.1, 1.1, 1.1), v(0, 0.92, -0.18), nil, gold },
	{ "Head", BALL, v(1.35, 1.35, 1.35), v(0, 2.05, -0.5), nil, red }, { "Head", BALL, v(0.75, 0.75, 0.75), v(0, 1.85, -1.08), nil, rgb(240, 110, 84) },
	-- Místo rohů má klobouk muchomůrky.
	{ "Head", BALL, v(1.7, 0.9, 1.7), v(0, 2.72, -0.42), nil, rgb(206, 44, 48) }, { "Head", BALL, v(0.34, 0.2, 0.34), v(-0.4, 3.12, -0.6), nil, WHITE }, { "Head", BALL, v(0.4, 0.2, 0.4), v(0.3, 3.14, -0.3), nil, WHITE }, { "Head", BALL, v(0.28, 0.2, 0.28), v(-0.1, 3.08, -0.98), nil, WHITE },
	{ "Tail", BALL, v(0.8, 0.8, 0.8), v(0, 0.95, 1.05), nil, red }, { "Tail", BALL, v(0.55, 0.55, 0.55), v(0, 1.1, 1.6), nil, red }, { "Tail", BOX, v(0.5, 0.5, 0.2), v(0, 1.35, 2), v(0, 0, 45), gold },
}
for _, side in ipairs({ -1, 1 }) do
	local joint = side < 0 and "WingL" or "WingR"
	table.insert(MODELS.Dragonling, { joint, BOX, v(1.1, 0.14, 0.95), v(side * 1.15, 1.7, 0.35), v(0, 0, side * 24), gold })
	table.insert(MODELS.Dragonling, { joint, BOX, v(0.8, 0.12, 0.6), v(side * 1.9, 2.05, 0.45), v(0, side * -16, side * 14), rgb(255, 170, 70) })
end
legs(MODELS.Dragonling, v(0.42, 0.45, 0.55), 0.42, -0.15, 0.6, 0.25, rgb(186, 52, 44))
eyes(MODELS.Dragonling, 2.2, -1.02, 0.38, 0.34)

local moon, pale = rgb(176, 200, 255), rgb(236, 240, 255)
MODELS.MoonMoth = {
	{ "Body", BALL, v(1.2, 1.2, 1.2), v(0, 1, 0), nil, pale }, { "Body", BALL, v(0.95, 0.95, 0.95), v(0, 0.75, 0.65), nil, moon }, { "Body", BALL, v(0.65, 0.65, 0.65), v(0, 0.6, 1.2), nil, pale },
	{ "Head", BALL, v(1.05, 1.05, 1.05), v(0, 1.45, -0.6), nil, pale }, { "Head", BOX, v(0.12, 0.85, 0.12), v(-0.35, 2.15, -0.75), v(-20, 0, 24), gold }, { "Head", BOX, v(0.12, 0.85, 0.12), v(0.35, 2.15, -0.75), v(-20, 0, -24), gold },
	{ "Head", BALL, v(0.3, 0.3, 0.3), v(-0.55, 2.55, -0.9), nil, gold, M.Neon }, { "Head", BALL, v(0.3, 0.3, 0.3), v(0.55, 2.55, -0.9), nil, gold, M.Neon },
}
for _, side in ipairs({ -1, 1 }) do
	local joint = side < 0 and "WingL" or "WingR"
	table.insert(MODELS.MoonMoth, { joint, BOX, v(1.7, 0.12, 1.5), v(side * 1.25, 1.75, 0.1), v(42, side * 14, side * 30), moon })
	table.insert(MODELS.MoonMoth, { joint, BOX, v(1.1, 0.1, 1), v(side * 1.05, 0.75, 0.5), v(42, side * -14, side * -18), rgb(150, 150, 230) })
	table.insert(MODELS.MoonMoth, { joint, BALL, v(0.6, 0.6, 0.6), v(side * 1.45, 1.8, 0.02), nil, gold, M.Neon })
end
eyes(MODELS.MoonMoth, 1.55, -1.02, 0.28, 0.32)

-- Kolem čeho se klouby otáčejí.
local PIVOTS = { Head = v(0, 1.6, -0.2), Tail = v(0, 0.9, 0.7), LegA = v(0, 0.6, 0), LegB = v(0, 0.6, 0), WingL = v(-0.6, 1.2, 0.1), WingR = v(0.6, 1.2, 0.1) }

function PetModels.Has(id)
	return MODELS[id] ~= nil
end

-- Jiný vzhled peta: barva se počítá ze světlosti původní, oči zůstávají.
local SKINS = {
	Golden = function(light) return rgb(150, 92, 10):Lerp(rgb(255, 232, 130), light), M.SmoothPlastic, 0 end,
	Candy = function(light) return rgb(214, 70, 140):Lerp(rgb(255, 224, 238), light), M.SmoothPlastic, 0 end,
	Ghost = function(light) return rgb(92, 190, 214):Lerp(rgb(232, 255, 255), light), M.Neon, 0.35 end,
}

function PetModels.Build(id, skin)
	local paint = SKINS[skin]
	local model = Instance.new("Model")
	model.Name = id
	for _, info in ipairs(MODELS[id]) do
		local item = Instance.new("Part")
		item.Shape, item.Size, item.Color, item.Material = info[2], info[3], info[6], info[7] or M.SmoothPlastic
		local turn = info[5] or v(0, 0, 0)
		item.CFrame = CFrame.new(info[4]) * CFrame.Angles(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z))
		item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
		if paint and info[6] ~= BLACK and info[6] ~= WHITE then
			local _, _, bright = info[6]:ToHSV()
			item.Color, item.Material, item.Transparency = paint(bright ^ 1.6)
		end
		if info[2] == BALL and (info[3].X ~= info[3].Y or info[3].X ~= info[3].Z) then
			-- Kulatý díl umí být jen přesná koule, zploštělou nakreslí tahle síť.
			item.Shape = BOX
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = item
		end
		item:SetAttribute("Joint", info[1])
		item.Parent = model
	end
	return model
end

-- Pohyb kloubu. t = čas, stride = ujitá vzdálenost, pace = 0 stojí až 1 běží, act = 0 až 1 útočí nebo pomáhá.
function PetModels.Pose(joint, flies, t, stride, pace, act)
	local pivot = PIVOTS[joint]
	local turn
	if joint == "Head" then
		turn = CFrame.Angles(math.sin(t * 2.1) * 0.05 - act * 0.35, math.sin(t * 0.9) * 0.22 * (1 - pace), 0)
	elseif joint == "Tail" then
		turn = CFrame.Angles(math.sin(t * 3) * 0.12, math.sin(t * (4 + pace * 6)) * 0.28, 0)
	elseif joint == "LegA" or joint == "LegB" then
		turn = CFrame.Angles(math.sin(stride * 1.9 + (joint == "LegB" and math.pi or 0)) * 0.75 * pace, 0, 0)
	elseif joint == "WingL" or joint == "WingR" then
		local flap = math.sin(t * (flies and 13 or 9)) * 0.75 + act * 0.4
		turn = CFrame.Angles(0, 0, joint == "WingL" and -flap or flap)
	else
		return CFrame.new(0, flies and 0 or math.abs(math.sin(stride * 1.9)) * 0.28 * pace + math.sin(t * 2.4) * 0.03, 0)
	end
	return CFrame.new(pivot) * turn * CFrame.new(-pivot)
end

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
