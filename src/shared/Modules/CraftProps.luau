-- Vybavení kuchyně a kovárny. Když jsou v ReplicatedStorage.Icons modely Craft… z balíčku, použijí se ty, jinak se poskládá z obyčejných dílů. Používá ho svět (WorldBuilder) i scéna ruční výroby (Ui/CraftScene).
-- Díl je { tvar, velikost, poloha, natočení ve stupních, barva, materiál, jméno }. Všechno stojí na y = 0.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CraftProps = {}

local v, rgb = Vector3.new, Color3.fromRGB
local M = Enum.Material
local BLOCK, BALL, ROUND, WEDGE = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge
local UP = v(0, 0, 90) -- válec postavený na výšku
local WOOD, DARK, PALE = rgb(146, 98, 60), rgb(98, 62, 40), rgb(204, 158, 104)
local IRON, STEEL, STONE = rgb(62, 66, 76), rgb(150, 158, 170), rgb(132, 128, 126)

local List = {}

-- Kruh z kvádrů: count kusů na poloměru radius.
local function ring(list, count, radius, size, y, color, material, name)
	for index = 1, count do
		local angle = (index - 0.5) / count * 360
		local a = math.rad(angle)
		table.insert(list, { BLOCK, type(size) == "function" and size(index) or size, v(math.sin(a) * radius, y, math.cos(a) * radius), v(0, angle, 0), type(color) == "function" and color(index) or color, material, name })
	end
end

List.Pot = {
	{ ROUND, v(1.1, 4.3, 4.3), v(0, 1.75, 0), UP, IRON, M.Metal },
	{ ROUND, v(1.3, 5, 5), v(0, 2.7, 0), UP, rgb(72, 77, 88), M.Metal },
	{ ROUND, v(0.3, 3.4, 3.4), v(0, 1.1, 0), UP, rgb(48, 51, 60), M.Metal },
	{ ROUND, v(0.12, 4.5, 4.5), v(0, 3.42, 0), UP, rgb(120, 170, 200), M.SmoothPlastic, "Liquid" },
}
ring(List.Pot, 18, 2.4, v(0.9, 0.75, 0.42), 3.6, function(index) return index % 2 == 0 and rgb(84, 90, 102) or rgb(76, 81, 93) end, M.Metal)
for _, side in ipairs({ -1, 1 }) do
	table.insert(List.Pot, { BLOCK, v(0.3, 0.9, 0.3), v(side * 2.85, 3.2, -0.5), v(0, 0, 0), IRON, M.Metal })
	table.insert(List.Pot, { BLOCK, v(0.3, 0.9, 0.3), v(side * 2.85, 3.2, 0.5), v(0, 0, 0), IRON, M.Metal })
	table.insert(List.Pot, { BLOCK, v(0.3, 0.3, 1.3), v(side * 2.85, 3.65, 0), v(0, 0, 0), IRON, M.Metal })
end

-- Malý kotlík nad táborákem.
List.Kettle = {
	{ ROUND, v(1.6, 2.8, 2.8), v(0, 2.5, 0), UP, IRON, M.Metal },
	{ ROUND, v(0.1, 2.5, 2.5), v(0, 3.38, 0), UP, rgb(120, 170, 200), M.SmoothPlastic, "Liquid" },
}
for index = 0, 2 do
	local angle = index * math.pi * 2 / 3
	table.insert(List.Kettle, { ROUND, v(10, 0.35, 0.35), v(math.cos(angle) * 2, 5, math.sin(angle) * 2), v(0, -math.deg(angle), 110), DARK, M.Wood })
end

List.Hearth = {}
ring(List.Hearth, 11, 3.1, function(index) return v(1.5, 0.9 + index % 3 * 0.22, 1.05) end, 0.45, function(index) return index % 2 == 0 and STONE or rgb(112, 108, 108) end, M.Slate)
for index = 1, 5 do
	table.insert(List.Hearth, { ROUND, v(2.9, 0.5, 0.5), v(0, 0.45 + index % 2 * 0.2, 0), v(0, index * 36, 8), index % 2 == 0 and DARK or rgb(74, 48, 34), M.Wood })
end

List.Bellows = {
	{ BLOCK, v(1.9, 0.22, 2.4), v(0, 0.35, 0), v(0, 0, 0), DARK, M.Wood },
	{ BLOCK, v(1.6, 1, 2), v(0, 0.95, 0), v(0, 0, 0), rgb(150, 78, 52), M.Fabric, "Bag" },
	{ BLOCK, v(1.9, 0.22, 2.4), v(0, 1.55, 0), v(0, 0, 0), WOOD, M.Wood, "Lid" },
	{ BLOCK, v(0.35, 0.22, 1.5), v(0, 1.62, 1.8), v(0, 0, 0), PALE, M.Wood, "Lid" },
	{ ROUND, v(1.4, 0.4, 0.4), v(0, 0.75, -1.8), v(0, 90, 0), STEEL, M.Metal },
}

List.Mortar = {
	{ ROUND, v(0.3, 1.5, 1.5), v(0, 0.15, 0), UP, rgb(156, 152, 160), M.Slate },
	{ ROUND, v(0.8, 1.9, 1.9), v(0, 0.65, 0), UP, rgb(176, 172, 180), M.Slate },
	{ ROUND, v(0.1, 1.75, 1.75), v(0, 1.08, 0), UP, rgb(92, 88, 98), M.Slate, "Hollow" },
}
ring(List.Mortar, 12, 1.05, v(0.62, 0.6, 0.26), 1.05, rgb(190, 186, 194), M.Slate)
List.Pestle = {
	{ ROUND, v(2, 0.42, 0.42), v(0, 1.2, 0), UP, rgb(206, 202, 210), M.Slate },
	{ BALL, v(0.8, 0.8, 0.8), v(0, 0.25, 0), v(0, 0, 0), rgb(190, 186, 194), M.Slate },
	{ BALL, v(0.55, 0.55, 0.55), v(0, 2.25, 0), v(0, 0, 0), rgb(206, 202, 210), M.Slate },
}

List.Ladle = {
	{ ROUND, v(4.4, 0.32, 0.32), v(0, 2.4, 0), UP, PALE, M.Wood },
	{ BALL, v(1.1, 0.7, 1.1), v(0, 0.2, 0), v(0, 0, 0), WOOD, M.Wood },
	{ BALL, v(0.5, 0.5, 0.5), v(0, 4.65, 0), v(0, 0, 0), WOOD, M.Wood },
}

List.Tray = {
	{ BLOCK, v(6.6, 0.24, 3.6), v(0, 0.12, 0), v(0, 0, 0), rgb(172, 122, 76), M.Wood },
	{ BLOCK, v(6.9, 0.5, 0.28), v(0, 0.25, 1.8), v(0, 0, 0), DARK, M.Wood },
	{ BLOCK, v(6.9, 0.5, 0.28), v(0, 0.25, -1.8), v(0, 0, 0), DARK, M.Wood },
	{ BLOCK, v(0.28, 0.5, 3.6), v(3.3, 0.25, 0), v(0, 0, 0), DARK, M.Wood },
	{ BLOCK, v(0.28, 0.5, 3.6), v(-3.3, 0.25, 0), v(0, 0, 0), DARK, M.Wood },
}

List.Furnace = {
	{ BLOCK, v(5.6, 1.1, 4.4), v(0, 0.55, 0), v(0, 0, 0), rgb(106, 98, 98), M.Slate },
	{ BLOCK, v(1.2, 2.4, 4), v(-2, 2.3, 0), v(0, 0, 0), STONE, M.Slate },
	{ BLOCK, v(1.2, 2.4, 4), v(2, 2.3, 0), v(0, 0, 0), STONE, M.Slate },
	{ BLOCK, v(2.8, 2.4, 1.2), v(0, 2.3, -1.4), v(0, 0, 0), rgb(84, 78, 80), M.Slate },
	{ BLOCK, v(5.4, 1.1, 4.2), v(0, 4.05, 0), v(0, 0, 0), rgb(118, 112, 112), M.Slate },
	{ BLOCK, v(3.4, 2.2, 2.8), v(0, 5.7, -0.4), v(0, 0, 0), rgb(134, 128, 128), M.Slate },
	{ BLOCK, v(2.8, 0.3, 2.6), v(0, 1.25, 0.6), v(0, 0, 0), rgb(255, 120, 40), M.Neon, "Coals" },
}

List.Anvil = {
	{ ROUND, v(1.3, 3.4, 3.4), v(0, 0.65, 0), UP, DARK, M.Wood },
	{ ROUND, v(0.22, 3.6, 3.6), v(0, 0.95, 0), UP, STEEL, M.Metal },
	{ BLOCK, v(2.2, 0.4, 1.5), v(0, 1.5, 0), v(0, 0, 0), IRON, M.Metal },
	{ BLOCK, v(1.2, 0.8, 1), v(0, 2, 0), v(0, 0, 0), IRON, M.Metal },
	{ BLOCK, v(4.2, 0.8, 1.7), v(0.1, 2.75, 0), v(0, 0, 0), rgb(84, 90, 102), M.Metal },
	{ ROUND, v(1.4, 0.75, 0.75), v(-2.6, 2.75, 0), v(0, 0, 0), rgb(84, 90, 102), M.Metal },
	{ BALL, v(0.75, 0.75, 0.75), v(-3.3, 2.75, 0), v(0, 0, 0), rgb(84, 90, 102), M.Metal },
	{ BLOCK, v(4.2, 0.08, 1.7), v(0.1, 3.18, 0), v(0, 0, 0), STEEL, M.Metal },
}

List.Barrel = {
	{ ROUND, v(3, 3.2, 3.2), v(0, 1.5, 0), UP, DARK, M.Wood },
	{ ROUND, v(0.1, 3.1, 3.1), v(0, 3.02, 0), UP, rgb(92, 176, 226), M.SmoothPlastic, "Liquid" },
}
ring(List.Barrel, 14, 1.75, v(0.84, 3.4, 0.3), 1.7, function(index) return index % 2 == 0 and WOOD or rgb(162, 110, 68) end, M.Wood)
ring(List.Barrel, 14, 1.83, v(0.88, 0.26, 0.3), 0.8, STEEL, M.Metal)
ring(List.Barrel, 14, 1.83, v(0.88, 0.26, 0.3), 2.6, STEEL, M.Metal)

List.Bench = {
	{ BLOCK, v(7.4, 0.5, 4.2), v(0, 2.5, 0), v(0, 0, 0), WOOD, M.Wood },
	{ BLOCK, v(7.4, 0.12, 1.2), v(0, 2.78, -1.4), v(0, 0, 0), rgb(160, 110, 68), M.Wood },
	{ BLOCK, v(7.4, 0.12, 1.2), v(0, 2.78, 0), v(0, 0, 0), rgb(170, 118, 74), M.Wood },
	{ BLOCK, v(7.4, 0.12, 1.2), v(0, 2.78, 1.4), v(0, 0, 0), rgb(160, 110, 68), M.Wood },
}
for _, x in ipairs({ -3.2, 3.2 }) do
	for _, z in ipairs({ -1.6, 1.6 }) do
		table.insert(List.Bench, { BLOCK, v(0.55, 2.3, 0.55), v(x, 1.15, z), v(0, 0, 0), DARK, M.Wood })
	end
end

List.Hammer = {
	{ ROUND, v(3, 0.34, 0.34), v(0, 0, 1.4), v(0, 90, 0), PALE, M.Wood },
	{ BLOCK, v(0.95, 1.7, 0.95), v(0, 0, 0), v(0, 0, 0), STEEL, M.Metal },
	{ BLOCK, v(1.05, 0.3, 1.05), v(0, -0.8, 0), v(0, 0, 0), rgb(186, 194, 206), M.Metal },
}

List.Bowl = {}
for step = 0, 4 do
	local wide = 1.3 + step * 0.36
	table.insert(List.Bowl, { ROUND, v(0.28, wide, wide), v(0, 0.14 + step * 0.24, 0), UP, step % 2 == 0 and rgb(150, 98, 58) or rgb(170, 114, 68), M.Wood })
end
ring(List.Bowl, 14, 1.4, v(0.66, 0.36, 0.24), 1.35, rgb(196, 140, 88), M.Wood)

List.Bottle = {
	{ ROUND, v(0.2, 1.9, 1.9), v(0, 0.1, 0), UP, rgb(206, 232, 236), M.SmoothPlastic },
}
-- Lahvička je z proužků, aby bylo dovnitř vidět.
ring(List.Bottle, 14, 1, v(0.2, 1.9, 0.1), 1, rgb(226, 246, 248), M.Glass)
ring(List.Bottle, 10, 0.5, v(0.34, 0.8, 0.12), 2.4, rgb(226, 246, 248), M.Glass)
ring(List.Bottle, 10, 0.78, v(0.5, 0.12, 0.5), 1.98, rgb(206, 232, 236), M.SmoothPlastic)

List.SlimeJar = {
	{ ROUND, v(1.5, 1.4, 1.4), v(0, 0.75, 0), UP, rgb(126, 217, 87), M.SmoothPlastic },
	{ ROUND, v(0.3, 1.6, 1.6), v(0, 1.6, 0), UP, rgb(222, 240, 226), M.SmoothPlastic },
	{ ROUND, v(0.2, 1.6, 1.6), v(0, 0.1, 0), UP, rgb(222, 240, 226), M.SmoothPlastic },
}

CraftProps.List = List

-- Postaví věc na místo. Vrací model, díly si pamatují svoje jméno.
function CraftProps.Build(id, at, parent, scale)
	scale = scale or 1
	local model = Instance.new("Model")
	model.Name = id
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local source = icons and icons:FindFirstChild("Craft" .. id)
	local pieces = List[id] or {}
	if source then
		for _, item in ipairs(source:GetChildren()) do
			if item:IsA("BasePart") then
				local copy = item:Clone()
				copy.Name = item:GetAttribute("Joint") or "Part"
				copy.Size = item.Size * scale
				copy.CFrame = at * (CFrame.new(item.CFrame.Position * scale) * item.CFrame.Rotation)
				copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
				copy.Parent = model
			end
		end
		pieces = {}
		for _, info in ipairs(List[id] or {}) do
			if (id == "Pot" or id == "Kettle") and info[7] == "Liquid" then
				table.insert(pieces, info) -- polévku v kotli model nemá
			end
		end
	end
	for _, info in ipairs(pieces) do
		local item = Instance.new("Part")
		item.Name = info[7] or "Part"
		item.Shape, item.Size, item.Color, item.Material = info[1], info[2] * scale, info[5], info[6]
		-- Pořadí Y, X, Z: nejdřív se díl postaví, pak se otočí kolem svislé osy.
		item.CFrame = at * CFrame.new(info[3] * scale) * CFrame.Angles(0, math.rad(info[4].Y), 0) * CFrame.Angles(math.rad(info[4].X), 0, math.rad(info[4].Z))
		item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
		item.TopSurface, item.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		item.Parent = model
	end
	model.Parent = parent
	return model
end

return CraftProps
