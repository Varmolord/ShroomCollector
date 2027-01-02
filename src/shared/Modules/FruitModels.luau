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

local V = Vector3.new
SHAPES.LostCompass = {
	{ "Cylinder", V(0.34, 1.6, 1.6), V(0, 0, 0), rgb(198, 142, 48), FRONT },
	{ "Cylinder", V(0.4, 1.28, 1.28), V(0, 0, 0), rgb(236, 244, 240), FRONT },
	{ "Block", V(0.2, 0.52, 0.46), V(0.13, 0.2, 0), rgb(212, 58, 52), V(0, 0, -32) },
	{ "Block", V(0.2, 0.52, 0.46), V(-0.13, -0.2, 0), rgb(60, 84, 110), V(0, 0, -32) },
	{ "Ball", V(0.3, 0.3, 0.56), V(0, 0, 0), rgb(198, 142, 48) },
	{ "Cylinder", V(0.3, 0.34, 0.34), V(0, 0.9, 0), rgb(198, 142, 48), UP },
}
SHAPES.LostLantern = {
	{ "Cylinder", V(0.22, 1.05, 1.05), V(0, -0.7, 0), rgb(84, 74, 78), UP },
	{ "Cylinder", V(1, 0.8, 0.8), V(0, -0.1, 0), rgb(255, 224, 138), UP },
	{ "Block", V(0.12, 1.05, 0.12), V(0.42, -0.1, 0.42), rgb(84, 74, 78) },
	{ "Block", V(0.12, 1.05, 0.12), V(-0.42, -0.1, 0.42), rgb(84, 74, 78) },
	{ "Block", V(0.12, 1.05, 0.12), V(0.42, -0.1, -0.42), rgb(84, 74, 78) },
	{ "Block", V(0.12, 1.05, 0.12), V(-0.42, -0.1, -0.42), rgb(84, 74, 78) },
	{ "Cylinder", V(0.24, 1.15, 1.15), V(0, 0.52, 0), rgb(84, 74, 78), UP },
	{ "Cylinder", V(0.24, 0.6, 0.6), V(0, 0.74, 0), rgb(110, 96, 98), UP },
	{ "Block", V(0.5, 0.1, 0.1), V(0, 1.12, 0), rgb(110, 96, 98) },
	{ "Block", V(0.1, 0.36, 0.1), V(0.24, 0.96, 0), rgb(110, 96, 98) },
	{ "Block", V(0.1, 0.36, 0.1), V(-0.24, 0.96, 0), rgb(110, 96, 98) },
}
do
	local tilt = V(0, 0, 38)
	local function along(distance)
		return V(math.cos(math.rad(38)) * distance, math.sin(math.rad(38)) * distance, 0)
	end
	SHAPES.LostSpyglass = {
		{ "Cylinder", V(0.95, 0.86, 0.86), along(0.62), rgb(150, 88, 46), tilt },
		{ "Cylinder", V(0.8, 0.66, 0.66), along(-0.2), rgb(176, 110, 60), tilt },
		{ "Cylinder", V(0.7, 0.48, 0.48), along(-0.88), rgb(150, 88, 46), tilt },
		{ "Cylinder", V(0.16, 0.98, 0.98), along(1.1), rgb(240, 186, 70), tilt },
		{ "Cylinder", V(0.18, 0.78, 0.78), along(1.13), rgb(176, 226, 244), tilt },
		{ "Cylinder", V(0.14, 0.76, 0.76), along(0.14), rgb(240, 186, 70), tilt },
		{ "Cylinder", V(0.14, 0.58, 0.58), along(-0.58), rgb(240, 186, 70), tilt },
	}
end
SHAPES.LostWhistle = {
	{ "Cylinder", V(0.62, 1.05, 1.05), V(-0.28, -0.1, 0), rgb(134, 166, 190), FRONT },
	{ "Block", V(1.1, 0.42, 0.62), V(0.5, 0.22, 0), rgb(164, 194, 214) },
	{ "Block", V(0.2, 0.2, 0.64), V(0.16, 0.42, 0), rgb(36, 50, 60) },
	{ "Cylinder", V(0.68, 0.4, 0.4), V(-0.28, -0.1, 0), rgb(98, 130, 154), FRONT },
	{ "Cylinder", V(0.14, 0.46, 0.46), V(-0.82, 0.42, 0), rgb(232, 86, 76), FRONT },
}
SHAPES.LostCoin = {
	{ "Cylinder", V(0.26, 1.7, 1.7), V(0, 0, 0), rgb(214, 158, 40), FRONT },
	{ "Cylinder", V(0.32, 1.38, 1.38), V(0, 0, 0), rgb(250, 206, 96), FRONT },
	{ "Ball", V(0.2, 0.2, 0.4), V(-0.24, 0.18, 0), rgb(120, 78, 20) },
	{ "Ball", V(0.2, 0.2, 0.4), V(0.24, 0.18, 0), rgb(120, 78, 20) },
	{ "Block", V(0.62, 0.12, 0.4), V(0, -0.26, 0), rgb(120, 78, 20) },
}
SHAPES.LostLetter = {
	{ "Block", V(1.8, 1.2, 0.12), V(0, 0, 0), rgb(246, 234, 210) },
	{ "Block", V(1.06, 0.08, 0.16), V(-0.42, 0.26, 0), rgb(206, 186, 150), V(0, 0, -33) },
	{ "Block", V(1.06, 0.08, 0.16), V(0.42, 0.26, 0), rgb(206, 186, 150), V(0, 0, 33) },
	{ "Cylinder", V(0.24, 0.44, 0.44), V(0, -0.04, 0), rgb(196, 44, 52), FRONT },
}
SHAPES.LostSock = {
	{ "Cylinder", V(1.1, 0.66, 0.66), V(-0.2, 0.36, 0), rgb(212, 86, 110), UP },
	{ "Cylinder", V(0.18, 0.7, 0.7), V(-0.2, 0.5, 0), rgb(255, 240, 226), UP },
	{ "Cylinder", V(0.18, 0.7, 0.7), V(-0.2, 0.14, 0), rgb(255, 240, 226), UP },
	{ "Cylinder", V(0.24, 0.78, 0.78), V(-0.2, 0.96, 0), rgb(255, 240, 226), UP },
	{ "Ball", V(0.74, 0.74, 0.74), V(-0.2, -0.32, 0), rgb(255, 240, 226) },
	{ "Cylinder", V(0.72, 0.62, 0.62), V(0.24, -0.38, 0), rgb(212, 86, 110) },
	{ "Ball", V(0.66, 0.62, 0.62), V(0.64, -0.38, 0), rgb(255, 240, 226) },
}
SHAPES.LostSpoon = {
	{ "Ball", V(0.72, 1, 0.3), V(-0.34, 0.72, 0), rgb(198, 208, 216), V(0, 0, 14) },
	{ "Ball", V(0.5, 0.76, 0.3), V(-0.34, 0.74, 0.06), rgb(150, 164, 176), V(0, 0, 14) },
	{ "Block", V(0.18, 0.8, 0.14), V(-0.1, 0, 0), rgb(198, 208, 216), V(0, 0, 10) },
	{ "Block", V(0.2, 0.9, 0.14), V(0.26, -0.68, 0), rgb(198, 208, 216), V(0, 0, 38) },
}
SHAPES.LostDuck = {
	{ "Ball", V(1.5, 0.95, 1.05), V(0, -0.34, 0), rgb(255, 214, 60) },
	{ "Ball", V(0.86, 0.86, 0.86), V(0.4, 0.4, 0), rgb(255, 222, 84) },
	{ "Block", V(0.36, 0.16, 0.4), V(0.9, 0.34, 0), rgb(255, 138, 42) },
	{ "Ball", V(0.16, 0.16, 0.9), V(0.6, 0.52, 0), rgb(28, 43, 42) },
	{ "Block", V(0.46, 0.4, 0.4), V(-0.66, -0.08, 0), rgb(255, 214, 60), V(0, 0, 40) },
}
SHAPES.StolenTeapot = {
	{ "Ball", V(1.45, 1.2, 1.3), V(0, -0.12, 0), rgb(196, 206, 216) },
	{ "Cylinder", V(0.14, 0.8, 0.8), V(0, 0.46, 0), rgb(150, 164, 178), UP },
	{ "Ball", V(0.3, 0.3, 0.3), V(0, 0.64, 0), rgb(255, 198, 46) },
	{ "Block", V(0.7, 0.2, 0.22), V(0.88, 0.08, 0), rgb(176, 188, 200), V(0, 0, 40) },
	{ "Block", V(0.5, 0.13, 0.16), V(-0.82, 0.28, 0), rgb(150, 164, 178) },
	{ "Block", V(0.13, 0.62, 0.16), V(-1.02, 0, 0), rgb(150, 164, 178) },
	{ "Block", V(0.42, 0.13, 0.16), V(-0.84, -0.28, 0), rgb(150, 164, 178) },
	{ "Cylinder", V(0.14, 0.86, 0.86), V(0, -0.72, 0), rgb(150, 164, 178), UP },
}
SHAPES.StolenPortrait = {
	{ "Block", V(1.6, 1.9, 0.2), V(0, 0, 0), rgb(214, 158, 60) },
	{ "Block", V(1.24, 1.54, 0.26), V(0, 0, 0), rgb(70, 110, 104) },
	{ "Ball", V(0.86, 0.86, 0.4), V(0, -0.08, 0), rgb(226, 178, 140) },
	{ "Block", V(1, 0.4, 0.34), V(0, -0.56, 0), rgb(146, 92, 190) },
	{ "Cylinder", V(0.36, 0.62, 0.62), V(0, 0.36, 0), rgb(214, 214, 220), FRONT },
	{ "Ball", V(0.12, 0.14, 0.42), V(-0.15, -0.06, 0), rgb(28, 43, 42) },
	{ "Ball", V(0.12, 0.14, 0.42), V(0.15, -0.06, 0), rgb(28, 43, 42) },
}
SHAPES.StolenVase = {
	{ "Ball", V(1.2, 1.1, 1.2), V(0, -0.3, 0), rgb(140, 220, 240) },
	{ "Cylinder", V(0.7, 0.56, 0.56), V(0, 0.42, 0), rgb(170, 232, 246), UP },
	{ "Cylinder", V(0.14, 0.86, 0.86), V(0, 0.8, 0), rgb(206, 244, 252), UP },
	{ "Cylinder", V(0.16, 0.8, 0.8), V(0, -0.86, 0), rgb(110, 190, 214), UP },
	{ "Cylinder", V(0.12, 1.26, 1.26), V(0, -0.3, 0), rgb(255, 198, 46), UP },
}
SHAPES.StolenSnail = {
	{ "Cylinder", V(0.24, 1.5, 1.1), V(0, -0.86, 0), rgb(92, 60, 40), UP },
	{ "Block", V(1.5, 0.3, 0.5), V(0.1, -0.6, 0), rgb(255, 206, 80) },
	{ "Cylinder", V(0.5, 1.2, 1.2), V(-0.16, 0.02, 0), rgb(255, 198, 46), FRONT },
	{ "Cylinder", V(0.58, 0.76, 0.76), V(-0.1, 0.06, 0), rgb(224, 156, 30), FRONT },
	{ "Cylinder", V(0.66, 0.36, 0.36), V(-0.04, 0.1, 0), rgb(255, 222, 120), FRONT },
	{ "Block", V(0.3, 0.7, 0.36), V(0.72, -0.24, 0), rgb(255, 206, 80), V(0, 0, -12) },
	{ "Block", V(0.08, 0.4, 0.08), V(0.86, 0.26, 0.12), rgb(255, 206, 80), V(0, 0, -14) },
	{ "Block", V(0.08, 0.4, 0.08), V(0.86, 0.26, -0.12), rgb(255, 206, 80), V(0, 0, -14) },
}
SHAPES.StolenRecipe = {
	{ "Block", V(1.3, 1.5, 0.1), V(0, 0, 0), rgb(240, 224, 186) },
	{ "Cylinder", V(1.6, 0.34, 0.34), V(0, 0.8, 0), rgb(214, 190, 142) },
	{ "Cylinder", V(1.6, 0.34, 0.34), V(0, -0.8, 0), rgb(214, 190, 142) },
	{ "Ball", V(0.56, 0.5, 0.24), V(0, 0.12, 0), rgb(126, 217, 87) },
	{ "Block", V(0.8, 0.08, 0.16), V(0, -0.28, 0), rgb(120, 96, 70) },
	{ "Block", V(0.6, 0.08, 0.16), V(-0.1, -0.46, 0), rgb(120, 96, 70) },
}

-- Věci z domácností.
SHAPES.Plate = {
	{ "Cylinder", V(0.14, 1.8, 1.8), V(0, 0, 0), rgb(178, 186, 194), V(0, 90, 20) },
	{ "Cylinder", V(0.18, 1.3, 1.3), V(0, 0, 0.03), rgb(150, 158, 168), V(0, 90, 20) },
	{ "Cylinder", V(0.22, 1.1, 1.1), V(0, 0, 0.05), rgb(196, 204, 212), V(0, 90, 20) },
	{ "Ball", V(0.16, 0.16, 0.1), V(0.72, 0.1, 0.1), rgb(150, 158, 168) },
}
SHAPES.BreadLoaf = {
	{ "Ball", V(0.9, 0.9, 0.9), V(-0.6, 0, 0), rgb(196, 130, 62) },
	{ "Ball", V(1.05, 1.05, 1.05), V(0, 0.04, 0), rgb(206, 142, 72) },
	{ "Ball", V(0.9, 0.9, 0.9), V(0.6, 0, 0), rgb(196, 130, 62) },
	{ "Block", V(0.14, 0.12, 0.7), V(-0.4, 0.5, 0), rgb(242, 210, 150), V(0, 24, 0) },
	{ "Block", V(0.14, 0.12, 0.7), V(0, 0.56, 0), rgb(242, 210, 150), V(0, 24, 0) },
	{ "Block", V(0.14, 0.12, 0.7), V(0.4, 0.5, 0), rgb(242, 210, 150), V(0, 24, 0) },
}
SHAPES.OldBook = {
	{ "Block", V(1.3, 1.7, 0.5), V(0, 0, 0), rgb(122, 64, 52) },
	{ "Block", V(1.2, 1.56, 0.36), V(0.1, 0, 0), rgb(240, 226, 192) },
	{ "Block", V(0.16, 1.72, 0.54), V(-0.6, 0, 0), rgb(92, 46, 38) },
	{ "Block", V(0.6, 0.6, 0.56), V(0.05, 0.1, 0), rgb(214, 164, 76), V(0, 0, 45) },
	{ "Block", V(0.14, 0.6, 0.08), V(0.3, -1, 0), rgb(200, 60, 54) },
}
SHAPES.CheeseWheel = {
	{ "Cylinder", V(0.7, 1.7, 1.7), V(0, 0, 0), rgb(232, 170, 60), UP },
	{ "Cylinder", V(0.74, 1.5, 1.5), V(0, 0, 0), rgb(250, 208, 104), UP },
	{ "Ball", V(0.34, 0.34, 0.2), V(0.3, 0.06, 0.78), rgb(226, 176, 74) },
	{ "Ball", V(0.22, 0.22, 0.2), V(-0.2, -0.12, 0.8), rgb(226, 176, 74) },
	{ "Ball", V(0.3, 0.12, 0.3), V(-0.3, 0.36, 0.1), rgb(226, 176, 74) },
}
SHAPES.Candlestick = {
	{ "Cylinder", V(0.2, 1.2, 1.2), V(0, -0.9, 0), rgb(214, 164, 76), UP },
	{ "Cylinder", V(0.9, 0.26, 0.26), V(0, -0.4, 0), rgb(190, 138, 58), UP },
	{ "Ball", V(0.44, 0.44, 0.44), V(0, -0.34, 0), rgb(232, 188, 96) },
	{ "Cylinder", V(0.18, 0.72, 0.72), V(0, 0.06, 0), rgb(214, 164, 76), UP },
	{ "Cylinder", V(0.8, 0.38, 0.38), V(0, 0.5, 0), rgb(246, 238, 216), UP },
	{ "Ball", V(0.2, 0.34, 0.2), V(0, 1.06, 0), rgb(255, 176, 70) },
}
SHAPES.HandMirror = {
	{ "Cylinder", V(0.16, 1.4, 1.4), V(0, 0.45, 0), rgb(176, 188, 200), FRONT },
	{ "Cylinder", V(0.2, 1.08, 1.08), V(0, 0.45, 0), rgb(198, 232, 244), FRONT },
	{ "Block", V(0.1, 0.7, 0.22), V(-0.14, 0.5, 0), rgb(240, 250, 255), V(0, 0, 30) },
	{ "Block", V(0.22, 1.1, 0.16), V(0, -0.7, 0), rgb(176, 188, 200) },
	{ "Ball", V(0.34, 0.34, 0.24), V(0, -1.24, 0), rgb(206, 216, 226) },
}
SHAPES.Goblet = {
	{ "Ball", V(1.1, 1.1, 1.1), V(0, 0.3, 0), rgb(255, 198, 46) },
	{ "Cylinder", V(0.5, 1.12, 1.12), V(0, 0.55, 0), rgb(255, 214, 90), UP },
	{ "Cylinder", V(0.06, 0.94, 0.94), V(0, 0.8, 0), rgb(122, 32, 54), UP },
	{ "Cylinder", V(0.7, 0.24, 0.24), V(0, -0.5, 0), rgb(224, 156, 30), UP },
	{ "Cylinder", V(0.16, 0.9, 0.9), V(0, -0.88, 0), rgb(255, 198, 46), UP },
	{ "Ball", V(0.24, 0.24, 0.2), V(0, 0.4, 0.54), rgb(214, 58, 72) },
}
SHAPES.Hourglass = {
	{ "Cylinder", V(0.18, 1.2, 1.2), V(0, 0.95, 0), rgb(122, 80, 50), UP },
	{ "Cylinder", V(0.18, 1.2, 1.2), V(0, -0.95, 0), rgb(122, 80, 50), UP },
	{ "Ball", V(0.86, 0.86, 0.86), V(0, 0.42, 0), rgb(214, 236, 242) },
	{ "Ball", V(0.86, 0.86, 0.86), V(0, -0.42, 0), rgb(240, 206, 130) },
	{ "Block", V(0.12, 1.8, 0.12), V(-0.5, 0, 0), rgb(160, 108, 66) },
	{ "Block", V(0.12, 1.8, 0.12), V(0.5, 0, 0), rgb(160, 108, 66) },
}
SHAPES.MusicBox = {
	{ "Block", V(1.5, 0.8, 1.1), V(0, -0.3, 0), rgb(146, 84, 120) },
	{ "Block", V(1.56, 0.12, 1.16), V(0, 0.12, 0), rgb(214, 164, 76) },
	{ "Block", V(1.5, 0.9, 0.12), V(0, 0.54, -0.55), rgb(168, 102, 140), V(-14, 0, 0) },
	{ "Cylinder", V(0.34, 0.3, 0.3), V(0, 0.36, 0), rgb(246, 226, 236), UP },
	{ "Ball", V(0.26, 0.3, 0.26), V(0, 0.66, 0), rgb(240, 200, 180) },
	{ "Block", V(0.4, 0.1, 0.1), V(0.92, -0.3, 0), rgb(214, 164, 76) },
	{ "Ball", V(0.22, 0.22, 0.22), V(1.1, -0.2, 0), rgb(255, 214, 90) },
}
SHAPES.JewelBox = {
	{ "Block", V(1.5, 0.8, 1.1), V(0, -0.35, 0), rgb(120, 60, 160) },
	{ "Cylinder", V(1.5, 1.1, 1.1), V(0, 0.05, 0), rgb(140, 78, 184) },
	{ "Block", V(0.16, 1.1, 1.16), V(-0.5, -0.2, 0), rgb(255, 198, 46) },
	{ "Block", V(0.16, 1.1, 1.16), V(0.5, -0.2, 0), rgb(255, 198, 46) },
	{ "Block", V(0.36, 0.4, 0.16), V(0, -0.06, 0.56), rgb(255, 214, 90) },
	{ "Ball", V(0.3, 0.3, 0.3), V(0, 0.62, 0), rgb(110, 224, 220) },
}
SHAPES.Horseshoe = {
	{ "Block", V(0.36, 1, 0.24), V(-0.72, -0.35, 0), rgb(150, 158, 170), V(0, 0, 6) },
	{ "Block", V(0.36, 1, 0.24), V(0.72, -0.35, 0), rgb(150, 158, 170), V(0, 0, -6) },
	{ "Block", V(0.38, 0.72, 0.24), V(-0.6, 0.36, 0), rgb(160, 168, 180), V(0, 0, -32) },
	{ "Block", V(0.38, 0.72, 0.24), V(0.6, 0.36, 0), rgb(160, 168, 180), V(0, 0, 32) },
	{ "Block", V(0.86, 0.38, 0.24), V(0, 0.68, 0), rgb(168, 176, 188) },
	{ "Ball", V(0.12, 0.12, 0.3), V(-0.72, -0.4, 0), rgb(60, 62, 70) },
	{ "Ball", V(0.12, 0.12, 0.3), V(0.72, -0.4, 0), rgb(60, 62, 70) },
	{ "Ball", V(0.12, 0.12, 0.3), V(-0.56, 0.4, 0), rgb(60, 62, 70) },
	{ "Ball", V(0.12, 0.12, 0.3), V(0.56, 0.4, 0), rgb(60, 62, 70) },
}
SHAPES.LeatherRoll = {
	{ "Cylinder", V(1.9, 0.9, 0.9), V(0, 0, 0), rgb(150, 92, 54) },
	{ "Cylinder", V(1.94, 0.6, 0.6), V(0, 0, 0), rgb(196, 138, 90) },
	{ "Cylinder", V(1.98, 0.3, 0.3), V(0, 0, 0), rgb(112, 66, 38) },
	{ "Cylinder", V(0.16, 1, 1), V(-0.5, 0, 0), rgb(240, 214, 160) },
	{ "Cylinder", V(0.16, 1, 1), V(0.5, 0, 0), rgb(240, 214, 160) },
}
SHAPES.SilkThread = {
	{ "Cylinder", V(0.2, 1.1, 1.1), V(0, 0.62, 0), rgb(176, 124, 78), UP },
	{ "Cylinder", V(0.2, 1.1, 1.1), V(0, -0.62, 0), rgb(176, 124, 78), UP },
	{ "Cylinder", V(1.05, 0.86, 0.86), V(0, 0, 0), rgb(226, 120, 150), UP },
	{ "Cylinder", V(0.12, 0.92, 0.92), V(0, 0.22, 0), rgb(246, 160, 184), UP },
	{ "Cylinder", V(0.12, 0.92, 0.92), V(0, -0.2, 0), rgb(246, 160, 184), UP },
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
SHAPES.Stinger = {
	{ "Ball", Vector3.new(0.6, 0.6, 0.6), Vector3.new(0, 0.5, 0), rgb(255, 198, 46) },
	{ "Cylinder", Vector3.new(0.5, 0.42, 0.42), Vector3.new(0, 0.1, 0), rgb(43, 32, 32), Vector3.new(0, 0, 90) },
	{ "Cylinder", Vector3.new(0.5, 0.26, 0.26), Vector3.new(0, -0.35, 0), rgb(70, 58, 54), Vector3.new(0, 0, 90) },
	{ "Cylinder", Vector3.new(0.5, 0.11, 0.11), Vector3.new(0, -0.8, 0), rgb(120, 104, 96), Vector3.new(0, 0, 90) },
}
SHAPES.Carrot = {
	{ "Cylinder", V(0.8, 0.66, 0.66), V(0, 0.3, 0), rgb(231, 123, 44), UP },
	{ "Cylinder", V(0.6, 0.48, 0.48), V(0, -0.3, 0), rgb(224, 114, 36), UP },
	{ "Cylinder", V(0.5, 0.28, 0.28), V(0, -0.78, 0), rgb(214, 104, 32), UP },
	{ "Ball", V(0.66, 0.4, 0.66), V(0, 0.7, 0), rgb(234, 132, 52) },
	{ "Block", V(0.14, 0.9, 0.14), V(0, 1.15, 0), rgb(95, 145, 72) },
	{ "Block", V(0.14, 0.8, 0.14), V(0.2, 1.05, 0.05), rgb(115, 169, 87), V(0, 0, -28) },
	{ "Block", V(0.14, 0.8, 0.14), V(-0.2, 1.05, -0.05), rgb(115, 169, 87), V(0, 0, 28) },
}
SHAPES.Corn = {
	{ "Ball", V(0.8, 2, 0.8), V(0, 0.25, 0), rgb(240, 196, 58) },
	{ "Cylinder", V(0.12, 0.84, 0.84), V(0, 0.55, 0), rgb(250, 214, 92), UP },
	{ "Cylinder", V(0.12, 0.84, 0.84), V(0, 0.15, 0), rgb(250, 214, 92), UP },
	{ "Block", V(0.5, 1.3, 0.16), V(0.34, -0.45, 0.14), rgb(143, 183, 90), V(0, 30, -16) },
	{ "Block", V(0.5, 1.3, 0.16), V(-0.34, -0.45, 0.14), rgb(125, 166, 76), V(0, -30, 16) },
	{ "Block", V(0.5, 1.2, 0.16), V(0, -0.45, -0.34), rgb(143, 183, 90), V(-14, 0, 0) },
}
SHAPES.Pumpkin = {
	{ "Ball", V(1.1, 1.2, 1.1), V(0, 0, 0), rgb(224, 138, 46) },
	{ "Ball", V(0.8, 1.1, 0.8), V(0.48, 0, 0), rgb(214, 122, 36) },
	{ "Ball", V(0.8, 1.1, 0.8), V(-0.48, 0, 0), rgb(214, 122, 36) },
	{ "Ball", V(0.8, 1.1, 0.8), V(0, 0, 0.48), rgb(231, 150, 58) },
	{ "Ball", V(0.8, 1.1, 0.8), V(0, 0, -0.48), rgb(231, 150, 58) },
	{ "Block", V(0.2, 0.5, 0.2), V(0.04, 0.75, 0), rgb(95, 122, 58), V(0, 20, -12) },
	{ "Block", V(0.6, 0.08, 0.44), V(0.36, 0.62, 0), rgb(111, 158, 60), V(0, 0, -14) },
}
SHAPES.Worm = {
	{ "Ball", Vector3.new(0.5, 0.5, 0.5), Vector3.new(-0.72, -0.2, 0), rgb(226, 138, 128) },
	{ "Cylinder", Vector3.new(0.6, 0.44, 0.44), Vector3.new(-0.42, 0.08, 0), rgb(214, 120, 112), Vector3.new(0, 0, 42) },
	{ "Cylinder", Vector3.new(0.36, 0.5, 0.5), Vector3.new(-0.04, 0.28, 0), rgb(238, 168, 156) },
	{ "Cylinder", Vector3.new(0.62, 0.42, 0.42), Vector3.new(0.36, 0.06, 0.04), rgb(214, 120, 112), Vector3.new(0, 0, -44) },
	{ "Ball", Vector3.new(0.4, 0.4, 0.4), Vector3.new(0.72, -0.2, 0.06), rgb(200, 104, 98) },
}
SHAPES.Rosehip = {
	{ "Ball", Vector3.new(0.75, 0.75, 0.75), Vector3.new(-0.35, 0, 0), rgb(240, 86, 46) },
	{ "Ball", Vector3.new(0.75, 0.75, 0.75), Vector3.new(0.4, -0.15, 0.1), rgb(228, 70, 40) },
	{ "Block", Vector3.new(0.7, 0.1, 0.1), Vector3.new(0, 0.42, 0), STEM },
}
-- Sklenička slizu, v ruce i v letu.
SHAPES.RawSlime = {
	{ "Cylinder", V(1, 1.1, 1.1), V(0, -0.1, 0), rgb(126, 217, 87), UP },
	{ "Ball", V(0.95, 0.5, 0.95), V(0, 0.36, 0), rgb(168, 236, 124) },
	{ "Cylinder", V(0.16, 1.24, 1.24), V(0, -0.64, 0), rgb(206, 232, 238), UP },
	{ "Cylinder", V(0.14, 1.2, 1.2), V(0, 0.42, 0), rgb(206, 232, 238), UP },
	{ "Cylinder", V(0.24, 1, 1), V(0, 0.66, 0), rgb(150, 104, 66), UP },
	{ "Ball", V(0.2, 0.2, 0.2), V(0.26, 0.02, 0.44), rgb(206, 250, 176) },
	{ "Ball", V(0.14, 0.14, 0.14), V(-0.2, -0.28, 0.48), rgb(206, 250, 176) },
}
SHAPES.AcornShot = {
	{ "Ball", V(0.8, 1, 0.8), V(0, -0.1, 0), rgb(185, 121, 63) },
	{ "Ball", V(0.94, 0.5, 0.94), V(0, 0.26, 0), rgb(107, 74, 48) },
	{ "Block", V(0.12, 0.3, 0.12), V(0, 0.58, 0), rgb(84, 56, 36) },
	{ "Ball", V(0.2, 0.3, 0.2), V(0, -0.6, 0), rgb(150, 94, 46) },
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
