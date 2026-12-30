-- Ovoce a ořechy poskládané z jednoduchých dílů. Používá je stavitel světa, server i animace u hráče.
local FruitModels = {}

local rgb = Color3.fromRGB
local STEM = rgb(92, 66, 46)
local LEAF = rgb(98, 160, 70)

-- Díl: tvar, velikost, posun od středu, barva.
local SHAPES = {
	Apple = {
		{ "Ball", Vector3.new(1.3, 1.3, 1.3), Vector3.new(0, 0, 0), rgb(208, 48, 44) },
		{ "Block", Vector3.new(0.14, 0.5, 0.14), Vector3.new(0, 0.75, 0), STEM },
		{ "Block", Vector3.new(0.5, 0.1, 0.28), Vector3.new(0.3, 0.85, 0), LEAF },
	},
	Pear = {
		{ "Ball", Vector3.new(1.25, 1.25, 1.25), Vector3.new(0, -0.2, 0), rgb(196, 204, 74) },
		{ "Ball", Vector3.new(0.85, 0.85, 0.85), Vector3.new(0, 0.5, 0), rgb(206, 210, 90) },
		{ "Block", Vector3.new(0.14, 0.45, 0.14), Vector3.new(0, 1.05, 0), STEM },
	},
	Plum = {
		{ "Ball", Vector3.new(1.05, 1.05, 1.05), Vector3.new(0, 0, 0), rgb(98, 58, 142) },
		{ "Block", Vector3.new(0.12, 0.4, 0.12), Vector3.new(0, 0.6, 0), STEM },
	},
	Walnut = {
		{ "Ball", Vector3.new(1, 1, 1), Vector3.new(0, 0, 0), rgb(168, 120, 74) },
		{ "Block", Vector3.new(0.12, 1.06, 0.7), Vector3.new(0, 0, 0), rgb(132, 90, 54) },
	},
	Cherry = {
		{ "Ball", Vector3.new(0.75, 0.75, 0.75), Vector3.new(-0.42, -0.35, 0), rgb(190, 24, 52) },
		{ "Ball", Vector3.new(0.75, 0.75, 0.75), Vector3.new(0.42, -0.2, 0.1), rgb(206, 34, 60) },
		{ "Block", Vector3.new(0.9, 0.1, 0.1), Vector3.new(0, 0.35, 0), STEM },
	},
}

-- Věci, které vypadly Shelbymu z batohu. Pátá hodnota je natočení, válec má osu podél X.
local FRONT, UP = Vector3.new(0, 90, 0), Vector3.new(0, 0, 90)
SHAPES.LostWatch = {
	{ "Cylinder", Vector3.new(0.3, 1.5, 1.5), Vector3.new(0, 0, 0), rgb(217, 134, 10), FRONT },
	{ "Cylinder", Vector3.new(0.36, 1.18, 1.18), Vector3.new(0, 0, 0), rgb(255, 246, 226), FRONT },
	{ "Block", Vector3.new(0.1, 0.46, 0.44), Vector3.new(0, 0.18, 0), rgb(28, 43, 42) },
	{ "Block", Vector3.new(0.36, 0.1, 0.44), Vector3.new(0.14, 0, 0), rgb(200, 68, 47) },
	{ "Cylinder", Vector3.new(0.3, 0.3, 0.3), Vector3.new(0, 0.86, 0), rgb(255, 198, 46), UP },
	{ "Ball", Vector3.new(0.4, 0.4, 0.4), Vector3.new(0, 1.12, 0), rgb(217, 134, 10) },
}
SHAPES.LostKey = {
	{ "Cylinder", Vector3.new(0.26, 0.95, 0.95), Vector3.new(0, 0.62, 0), rgb(214, 158, 60), FRONT },
	{ "Cylinder", Vector3.new(0.32, 0.45, 0.45), Vector3.new(0, 0.62, 0), rgb(28, 43, 42), FRONT },
	{ "Cylinder", Vector3.new(1.3, 0.26, 0.26), Vector3.new(0, -0.4, 0), rgb(214, 158, 60), UP },
	{ "Block", Vector3.new(0.42, 0.2, 0.22), Vector3.new(0.26, -0.92, 0), rgb(214, 158, 60) },
	{ "Block", Vector3.new(0.32, 0.18, 0.22), Vector3.new(0.22, -0.58, 0), rgb(214, 158, 60) },
}
SHAPES.LostMug = {
	{ "Cylinder", Vector3.new(1.15, 1.15, 1.15), Vector3.new(0, 0, 0), rgb(232, 85, 59), UP },
	{ "Cylinder", Vector3.new(0.1, 0.95, 0.95), Vector3.new(0, 0.56, 0), rgb(122, 74, 44), UP },
	{ "Cylinder", Vector3.new(0.2, 1.18, 1.18), Vector3.new(0, -0.2, 0), rgb(255, 246, 226), UP },
	{ "Block", Vector3.new(0.4, 0.14, 0.2), Vector3.new(0.7, 0.26, 0), rgb(232, 85, 59) },
	{ "Block", Vector3.new(0.4, 0.14, 0.2), Vector3.new(0.7, -0.26, 0), rgb(232, 85, 59) },
	{ "Block", Vector3.new(0.14, 0.62, 0.2), Vector3.new(0.88, 0, 0), rgb(232, 85, 59) },
}

-- Bobule: pár kuliček u sebe.
local function berries(color, size, count, leaf)
	local list = {}
	for index = 1, count do
		local angle = index * 2.4
		local reach = index == 1 and 0 or size * 0.95
		table.insert(list, { "Ball", Vector3.one * size, Vector3.new(math.cos(angle) * reach, (index % 3 - 1) * size * 0.45, math.sin(angle) * reach), color })
	end
	table.insert(list, { "Block", Vector3.new(0.5, 0.1, 0.34), Vector3.new(0, size * 1.05, 0), leaf or LEAF })
	return list
end
SHAPES.Raspberry = berries(rgb(224, 50, 90), 0.5, 7)
SHAPES.Blackberry = berries(rgb(58, 37, 80), 0.5, 7)
SHAPES.Elderberry = berries(rgb(44, 30, 70), 0.36, 9)
SHAPES.Frostberry = berries(rgb(127, 216, 255), 0.62, 4, rgb(242, 248, 252))
SHAPES.SeaGrape = berries(rgb(138, 95, 192), 0.44, 8)
SHAPES.Glowberry = berries(rgb(255, 138, 240), 0.62, 4, rgb(63, 143, 134))
SHAPES.Cranberry = berries(rgb(200, 33, 60), 0.54, 5)
SHAPES.Grapes = berries(rgb(122, 63, 168), 0.46, 10)
SHAPES.Emberberry = berries(rgb(255, 138, 42), 0.62, 4, rgb(74, 60, 66))
SHAPES.Starberry = berries(rgb(255, 232, 138), 0.54, 5, rgb(93, 88, 172))
SHAPES.Strawberry = {
	{ "Ball", Vector3.new(0.95, 0.95, 0.95), Vector3.new(0, 0.1, 0), rgb(232, 38, 60) },
	{ "Ball", Vector3.new(0.6, 0.6, 0.6), Vector3.new(0, -0.38, 0), rgb(232, 38, 60) },
	{ "Block", Vector3.new(0.8, 0.1, 0.3), Vector3.new(0, 0.56, 0), LEAF },
	{ "Block", Vector3.new(0.3, 0.1, 0.8), Vector3.new(0, 0.58, 0), LEAF },
}
SHAPES.PricklyPear = {
	{ "Ball", Vector3.new(0.9, 0.9, 0.9), Vector3.new(0, -0.2, 0), rgb(224, 64, 110) },
	{ "Ball", Vector3.new(0.8, 0.8, 0.8), Vector3.new(0, 0.3, 0), rgb(236, 84, 124) },
	{ "Block", Vector3.new(0.4, 0.12, 0.4), Vector3.new(0, 0.7, 0), rgb(106, 161, 92) },
}
SHAPES.Rosehip = {
	{ "Ball", Vector3.new(0.75, 0.75, 0.75), Vector3.new(-0.35, 0, 0), rgb(240, 86, 46) },
	{ "Ball", Vector3.new(0.75, 0.75, 0.75), Vector3.new(0.4, -0.15, 0.1), rgb(228, 70, 40) },
	{ "Block", Vector3.new(0.7, 0.1, 0.1), Vector3.new(0, 0.42, 0), STEM },
}
SHAPES.BeeHoney = {
	{ "Cylinder", Vector3.new(1.1, 1.05, 1.05), Vector3.new(0, 0, 0), rgb(255, 181, 46), Vector3.new(0, 0, 90) },
	{ "Cylinder", Vector3.new(0.24, 0.9, 0.9), Vector3.new(0, 0.62, 0), rgb(246, 234, 210), Vector3.new(0, 0, 90) },
	{ "Block", Vector3.new(0.6, 0.5, 0.08), Vector3.new(0, 0, 0.52), rgb(255, 244, 220) },
}
local function round(color, size, top)
	return {
		{ "Ball", Vector3.one * size, Vector3.new(0, 0, 0), color },
		{ "Block", Vector3.new(0.14, 0.34, 0.14), Vector3.new(0, size * 0.56, 0), STEM },
		{ "Block", Vector3.new(0.52, 0.1, 0.28), Vector3.new(0.28, size * 0.62, 0), top or LEAF },
	}
end
SHAPES.Chestnut = { { "Ball", Vector3.one, Vector3.new(0, 0, 0), rgb(122, 66, 36) }, { "Ball", Vector3.new(0.62, 0.62, 0.62), Vector3.new(0, 0.28, 0), rgb(214, 184, 140) } }
SHAPES.SnowPear = { { "Ball", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, -0.2, 0), rgb(196, 226, 240) }, { "Ball", Vector3.new(0.85, 0.85, 0.85), Vector3.new(0, 0.48, 0), rgb(242, 248, 252) }, { "Block", Vector3.new(0.14, 0.45, 0.14), Vector3.new(0, 1.05, 0), STEM } }
SHAPES.Fig = { { "Ball", Vector3.new(1.1, 1.1, 1.1), Vector3.new(0, -0.15, 0), rgb(108, 60, 110) }, { "Ball", Vector3.new(0.6, 0.6, 0.6), Vector3.new(0, 0.48, 0), rgb(128, 92, 110) } }
SHAPES.Lemon = { { "Ball", Vector3.new(1.05, 1.05, 1.05), Vector3.new(0, 0, 0), rgb(250, 214, 50) }, { "Ball", Vector3.new(0.45, 0.45, 0.45), Vector3.new(0, 0.5, 0), rgb(250, 214, 50) }, { "Ball", Vector3.new(0.4, 0.4, 0.4), Vector3.new(0, -0.5, 0), rgb(240, 200, 40) } }
SHAPES.PalmNut = { { "Ball", Vector3.new(1.35, 1.35, 1.35), Vector3.new(0, 0, 0), rgb(122, 79, 48) }, { "Ball", Vector3.new(0.24, 0.24, 0.24), Vector3.new(-0.18, 0.2, 0.6), rgb(58, 36, 24) }, { "Ball", Vector3.new(0.24, 0.24, 0.24), Vector3.new(0.18, 0.2, 0.6), rgb(58, 36, 24) } }
SHAPES.Mango = { { "Ball", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 0, 0), rgb(255, 160, 60) }, { "Ball", Vector3.new(0.95, 0.95, 0.95), Vector3.new(0.22, 0.24, 0), rgb(232, 84, 62) } }
SHAPES.Orange = round(rgb(255, 140, 30), 1.2)
SHAPES.Pawpaw = { { "Ball", Vector3.new(1, 1, 1), Vector3.new(-0.22, 0, 0), rgb(168, 190, 70) }, { "Ball", Vector3.new(0.95, 0.95, 0.95), Vector3.new(0.3, 0.05, 0), rgb(186, 204, 84) } }
SHAPES.Peach = { { "Ball", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 0, 0), rgb(255, 176, 130) }, { "Ball", Vector3.new(0.9, 0.9, 0.9), Vector3.new(0.2, 0.12, 0.2), rgb(250, 122, 104) }, { "Block", Vector3.new(0.52, 0.1, 0.28), Vector3.new(0.26, 0.74, 0), LEAF } }
SHAPES.Pomegranate = { { "Ball", Vector3.new(1.25, 1.25, 1.25), Vector3.new(0, 0, 0), rgb(204, 46, 66) }, { "Cylinder", Vector3.new(0.34, 0.5, 0.5), Vector3.new(0, 0.7, 0), rgb(224, 100, 70), Vector3.new(0, 0, 90) } }
SHAPES.Dragonfruit = { { "Ball", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 0, 0), rgb(236, 50, 130) }, { "Block", Vector3.new(1.4, 0.16, 0.3), Vector3.new(0, 0.25, 0), rgb(140, 200, 80) }, { "Block", Vector3.new(0.3, 0.16, 1.4), Vector3.new(0, -0.1, 0), rgb(140, 200, 80) }, { "Block", Vector3.new(0.16, 0.6, 0.16), Vector3.new(0, 0.75, 0), rgb(140, 200, 80) } }
SHAPES.Starfruit = { { "Block", Vector3.new(1.3, 0.8, 0.32), Vector3.new(0, 0, 0), rgb(250, 220, 90) }, { "Block", Vector3.new(0.32, 0.8, 1.3), Vector3.new(0, 0, 0), rgb(255, 232, 120) }, { "Block", Vector3.new(0.92, 0.86, 0.92), Vector3.new(0, 0, 0), rgb(250, 220, 90), Vector3.new(0, 45, 0) } }

local BASE_SCALE = 1.45 -- o něco větší než ve skutečnosti, aby bylo ovoce na stromě dobře vidět

function FruitModels.Has(id)
	return SHAPES[id] ~= nil
end

function FruitModels.Create(id, scale)
	scale = (scale or 1) * BASE_SCALE
	local model = Instance.new("Model")
	model.Name = id
	for _, shape in ipairs(SHAPES[id]) do
		local item = Instance.new("Part")
		item.Shape = Enum.PartType[shape[1]]
		item.Size = shape[2] * scale
		local turn = shape[5] or Vector3.zero -- natočení ve stupních
		item.CFrame = CFrame.new(shape[3] * scale) * CFrame.Angles(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z))
		item.Color = shape[4]
		item.Material = Enum.Material.SmoothPlastic
		item.TopSurface = Enum.SurfaceType.Smooth
		item.BottomSurface = Enum.SurfaceType.Smooth
		item.Anchored = true
		item.CanCollide = false
		item.CanTouch = false
		item.CanQuery = false
		item.CastShadow = false
		item.Parent = model
		model.PrimaryPart = model.PrimaryPart or item
	end
	return model
end

return FruitModels
