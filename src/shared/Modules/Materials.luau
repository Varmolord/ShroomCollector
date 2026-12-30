-- Rudy, dřevo a byliny: co se kde těží, kolik ran to vydrží a jak to vypadá.
local Materials = {}

local v, rgb = Vector3.new, Color3.fromRGB
local M = Enum.Material

-- Job = profese, Level = level profese, XP = zkušenosti do profese za kus, Hits = kolik síly nástroje je potřeba.
-- Zones = kde to roste nebo leží (zóny i jeskyně) a jak často.
Materials.List = {
	Stone = { Name = "Stone", Job = "Mining", Level = 1, XP = 6, Value = 6, Hits = 5, Color = rgb(150, 148, 150), Rock = true, Zones = { Forest = 5, Frost = 3, Canyon = 4, Beach = 3, Grove = 2, Swamp = 3, Blossom = 2, Kingdom = 3, Volcano = 3, Starfall = 2, WebCave = 3, FrostCave = 3 } },
	Copper = { Name = "Copper ore", Job = "Mining", Level = 1, XP = 9, Value = 14, Hits = 6, Color = rgb(222, 128, 72), Rock = true, Zones = { Forest = 2, Frost = 2, WebCave = 5 } },
	Coal = { Name = "Coal", Job = "Mining", Level = 4, XP = 13, Value = 20, Hits = 7, Color = rgb(52, 50, 56), Rock = true, Zones = { Frost = 1, Canyon = 2, Volcano = 2, WebCave = 3, FrostCave = 3 } },
	Iron = { Name = "Iron ore", Job = "Mining", Level = 8, XP = 20, Value = 38, Hits = 10, Color = rgb(186, 160, 150), Rock = true, Zones = { Canyon = 2, Beach = 1, WebCave = 2, FrostCave = 4 } },
	Silver = { Name = "Silver ore", Job = "Mining", Level = 14, XP = 32, Value = 75, Hits = 13, Color = rgb(224, 232, 244), Rock = true, Zones = { Grove = 2, Swamp = 1, FrostCave = 3 } },
	Gold = { Name = "Gold ore", Job = "Mining", Level = 20, XP = 48, Value = 140, Hits = 16, Color = rgb(255, 204, 64), Rock = true, Zones = { Canyon = 1, Blossom = 2, Kingdom = 3, FrostCave = 1 } },
	Moonstone = { Name = "Moonstone", Job = "Mining", Level = 28, XP = 75, Value = 260, Hits = 21, Color = rgb(150, 200, 255), Glow = true, Rock = true, Zones = { Grove = 1, Kingdom = 1, Volcano = 2, Starfall = 3 } },

	Branch = { Name = "Branch", Job = "Woodcutting", Level = 1, XP = 2, Value = 4, Color = rgb(140, 98, 62) },
	OakLog = { Name = "Oak log", Job = "Woodcutting", Level = 1, XP = 9, Value = 12, Hits = 8, Color = rgb(150, 106, 66) },
	PineLog = { Name = "Pine log", Job = "Woodcutting", Level = 4, XP = 14, Value = 22, Hits = 10, Color = rgb(178, 128, 82) },
	PalmLog = { Name = "Palm log", Job = "Woodcutting", Level = 8, XP = 20, Value = 36, Hits = 12, Color = rgb(196, 160, 110) },
	SwampLog = { Name = "Mossy log", Job = "Woodcutting", Level = 14, XP = 32, Value = 70, Hits = 15, Color = rgb(108, 112, 74) },
	CherryLog = { Name = "Cherry log", Job = "Woodcutting", Level = 19, XP = 46, Value = 120, Hits = 17, Color = rgb(196, 108, 100) },
	CharredLog = { Name = "Charred log", Job = "Woodcutting", Level = 24, XP = 62, Value = 180, Hits = 20, Color = rgb(82, 72, 70) },

	Chamomile = { Name = "Chamomile", Job = "Herbalism", Level = 1, XP = 9, Value = 10, Color = rgb(255, 246, 220), Core = rgb(255, 204, 64), Herb = "Flower", Zones = { Forest = 4, Kingdom = 2 } },
	Nettle = { Name = "Stinging nettle", Job = "Herbalism", Level = 3, XP = 12, Value = 16, Color = rgb(92, 158, 70), Herb = "Leaf", Zones = { Forest = 3, Swamp = 1 } },
	FrostMint = { Name = "Frost mint", Job = "Herbalism", Level = 6, XP = 17, Value = 28, Color = rgb(160, 232, 222), Herb = "Leaf", Zones = { Frost = 4 } },
	DesertSage = { Name = "Desert sage", Job = "Herbalism", Level = 9, XP = 23, Value = 42, Color = rgb(176, 160, 206), Herb = "Spike", Zones = { Canyon = 4 } },
	SeaHolly = { Name = "Sea holly", Job = "Herbalism", Level = 12, XP = 29, Value = 58, Color = rgb(96, 140, 220), Core = rgb(200, 220, 255), Herb = "Flower", Zones = { Beach = 4 } },
	MoonOrchid = { Name = "Moon orchid", Job = "Herbalism", Level = 16, XP = 37, Value = 85, Color = rgb(196, 160, 255), Core = rgb(255, 244, 180), Glow = true, Herb = "Flower", Zones = { Grove = 4 } },
	BogMyrtle = { Name = "Bog myrtle", Job = "Herbalism", Level = 21, XP = 48, Value = 130, Color = rgb(150, 170, 60), Herb = "Spike", Zones = { Swamp = 4 } },
	SilkPeony = { Name = "Silk peony", Job = "Herbalism", Level = 25, XP = 58, Value = 170, Color = rgb(255, 150, 190), Core = rgb(255, 230, 150), Herb = "Flower", Zones = { Blossom = 4, Kingdom = 2 } },
	FireLily = { Name = "Fire lily", Job = "Herbalism", Level = 31, XP = 76, Value = 260, Color = rgb(255, 100, 40), Core = rgb(255, 220, 90), Glow = true, Herb = "Flower", Zones = { Volcano = 4 } },
	Stardrop = { Name = "Stardrop", Job = "Herbalism", Level = 37, XP = 100, Value = 420, Color = rgb(160, 190, 255), Glow = true, Herb = "Spike", Zones = { Starfall = 4 } },
}
Materials.Order = {
	"Stone", "Copper", "Coal", "Iron", "Silver", "Gold", "Moonstone",
	"Branch", "OakLog", "PineLog", "PalmLog", "SwampLog", "CherryLog", "CharredLog",
	"Chamomile", "Nettle", "FrostMint", "DesertSage", "SeaHolly", "MoonOrchid", "BogMyrtle", "SilkPeony", "FireLily", "Stardrop",
}

-- Jaké dřevo je z kterého stromu. Obři se nekácejí.
Materials.Trees = {
	Oak = "OakLog", Beech = "OakLog", Linden = "OakLog", BirchA = "OakLog", BirchB = "OakLog", Acacia = "OakLog", Walnut = "OakLog",
	Spruce = "PineLog", SpruceSnow = "PineLog", Fir = "PineLog", FirSnow = "PineLog", Pine = "PineLog", PineSnow = "PineLog", Larch = "PineLog",
	PalmA = "PalmLog", PalmB = "PalmLog", Willow = "SwampLog", Cypress = "SwampLog", Cherry = "CherryLog", DeadTree = "CharredLog", DryTree = "CharredLog",
}
Materials.TreeRegrow = 20 * 60

-- Co leží nebo roste v zóně (nebo jeskyni): { { id, váha } }.
function Materials.In(place)
	local result = {}
	for _, id in ipairs(Materials.Order) do
		local chance = Materials.List[id].Zones and Materials.List[id].Zones[place]
		if chance then
			table.insert(result, { id, chance })
		end
	end
	return result
end

function Materials.Pick(place, random)
	local list, sum = Materials.In(place), 0
	for _, info in ipairs(list) do
		sum += info[2]
	end
	local target = random * sum
	for _, info in ipairs(list) do
		target -= info[2]
		if target <= 0 then
			return info[1]
		end
	end
	return list[1] and list[1][1]
end

---------------------------------------------------------------- vzhled
local function add(model, shape, size, at, color, material, joint)
	local item = Instance.new("Part")
	item.Name = joint or "Part"
	item.Shape, item.Size, item.CFrame, item.Color, item.Material = shape, size, at, color, material or M.SmoothPlastic
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
	item.Parent = model
	return item
end
local BLOCK, BALL, ROUND = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder

function Materials.Has(id)
	return Materials.List[id] ~= nil
end

-- Kus do batohu (ikona, věc na zemi). Střed je v počátku.
function Materials.Create(id)
	local info = Materials.List[id]
	local model = Instance.new("Model")
	model.Name = id
	local dark = info.Color:Lerp(rgb(30, 26, 30), 0.35)
	local light = info.Color:Lerp(rgb(255, 255, 255), 0.35)
	if info.Rock then
		local stone = id == "Stone" and info.Color or rgb(128, 124, 126)
		add(model, BLOCK, v(1.5, 1.1, 1.3), CFrame.Angles(0.2, 0.4, 0.3), stone, M.Slate)
		add(model, BLOCK, v(1.1, 1, 1.2), CFrame.new(0.55, -0.2, 0.2) * CFrame.Angles(0.5, 0.9, 0.1), stone:Lerp(rgb(70, 66, 70), 0.25), M.Slate)
		if id ~= "Stone" then
			for index, spot in ipairs({ v(-0.35, 0.5, 0.5), v(0.4, 0.35, 0.65), v(0.05, 0.1, 0.85), v(0.75, 0.1, 0.5), v(-0.6, 0, 0.6) }) do
				add(model, BLOCK, v(0.42, 0.42, 0.42), CFrame.new(spot) * CFrame.Angles(index, index * 2, index * 3), index % 2 == 0 and light or info.Color, info.Glow and M.Neon or M.SmoothPlastic)
			end
		end
	elseif id == "Branch" then
		add(model, ROUND, v(2.6, 0.32, 0.32), CFrame.Angles(0, 0, 0.6), info.Color, M.Wood)
		add(model, ROUND, v(1.1, 0.22, 0.22), CFrame.new(0.5, 0.75, 0) * CFrame.Angles(0, 0, 1.6), dark, M.Wood)
		add(model, BLOCK, v(0.5, 0.1, 0.3), CFrame.new(0.55, 1.25, 0) * CFrame.Angles(0, 0, 0.5), rgb(104, 166, 74))
		add(model, BLOCK, v(0.5, 0.1, 0.3), CFrame.new(1.1, 0.95, 0) * CFrame.Angles(0, 0, -0.4), rgb(122, 184, 84))
	elseif info.Job == "Woodcutting" then
		local lean = CFrame.Angles(0, 0.5, 0.25)
		add(model, ROUND, v(2.2, 1.15, 1.15), lean, dark, M.Wood)
		add(model, ROUND, v(2.24, 0.95, 0.95), lean, light, M.Wood)
		add(model, ROUND, v(2.27, 0.5, 0.5), lean, info.Color, M.Wood)
		add(model, ROUND, v(0.5, 0.34, 0.34), lean * CFrame.new(0.3, 0.6, 0) * CFrame.Angles(0, 0, 1.2), dark, M.Wood)
	else
		Materials.Plant(id, model, CFrame.new(0, -1.1, 0), 0.8)
	end
	return model
end

-- Bylina stojící na zemi.
function Materials.Plant(id, model, at, scale)
	local info = Materials.List[id]
	local green, glow = rgb(86, 146, 70), info.Glow and M.Neon or M.SmoothPlastic
	local function put(shape, size, frame, color, material)
		add(model, shape, size * scale, at * (CFrame.new(frame.Position * scale) * frame.Rotation), color, material)
	end
	local count = info.Herb == "Leaf" and 1 or 3
	for index = 1, count do
		local angle, tall = index / count * math.pi * 2, 1.6 + index % 3 * 0.45
		local x, z = count == 1 and 0 or math.cos(angle) * 0.45, count == 1 and 0 or math.sin(angle) * 0.45
		put(ROUND, v(tall, 0.16, 0.16), CFrame.new(x, tall / 2, z) * CFrame.Angles(0, 0, math.pi / 2), green)
		if info.Herb == "Flower" then
			for petal = 1, 5 do
				local turn = petal / 5 * math.pi * 2
				put(BLOCK, v(0.55, 0.12, 0.4), CFrame.new(x, tall, z) * CFrame.Angles(0, turn, 0.25) * CFrame.new(0.4, 0, 0), info.Color, glow)
			end
			put(BALL, v(0.42, 0.42, 0.42), CFrame.new(x, tall + 0.08, z), info.Core or info.Color)
		elseif info.Herb == "Spike" then
			for step = 0, 4 do
				local wide = 0.52 - step * 0.08
				put(BALL, v(wide, wide, wide), CFrame.new(x + (step % 2 - 0.5) * 0.12, tall + step * 0.3, z), step % 2 == 0 and info.Color or info.Color:Lerp(rgb(255, 255, 255), 0.25), glow)
			end
		end
	end
	for index = 1, info.Herb == "Leaf" and 9 or 4 do
		local turn, height = index * 2.4, info.Herb == "Leaf" and 0.2 + index * 0.21 or 0.25
		put(BLOCK, v(1, 0.1, 0.5), CFrame.new(0, height, 0) * CFrame.Angles(0, turn, 0.45) * CFrame.new(0.6, 0, 0), info.Herb == "Leaf" and info.Color:Lerp(green, index % 3 * 0.2) or green)
	end
end

-- Balvan s rudou stojící na zemi, asi 4 studs velký.
function Materials.Rock(id, model, at, random)
	local info = Materials.List[id]
	local stone = id == "Stone" and info.Color or rgb(122, 118, 122)
	for index = 1, 5 do
		local angle = index / 5 * math.pi * 2 + random() * 0.6
		local size = v(2 + random() * 1.2, 1.7 + random() * 1.5, 2 + random())
		local item = add(model, BLOCK, size, at * CFrame.new(math.cos(angle) * 0.95, size.Y * 0.32, math.sin(angle) * 0.95) * CFrame.Angles(random() * 0.5, angle, random() * 0.5), stone:Lerp(rgb(64, 60, 66), random() * 0.3), M.Slate)
		item.CanCollide, item.CanQuery = true, true
	end
	for index = 1, id == "Stone" and 0 or 9 do
		local angle, height = index * 2.4, 0.7 + index % 4 * 0.55
		local reach = 1.95 - height * 0.28
		add(model, BLOCK, v(0.55, 0.55, 0.55) * (0.8 + random() * 0.7), at * CFrame.new(math.cos(angle) * reach, height, math.sin(angle) * reach) * CFrame.Angles(index, index * 2, index * 3), index % 2 == 0 and info.Color or info.Color:Lerp(rgb(255, 255, 255), 0.3), info.Glow and M.Neon or M.SmoothPlastic, "Ore")
	end
end

-- Pařez po pokáceném stromu.
function Materials.Stump(id, at, radius, parent)
	local color = Materials.List[id].Color
	local model = Instance.new("Model")
	model.Name = "Stump"
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local trunk = add(model, ROUND, v(2.2, radius * 2, radius * 2), at * CFrame.new(0, 0.4, 0) * up, color:Lerp(rgb(40, 28, 22), 0.35), M.Wood)
	trunk.CanCollide = true
	add(model, ROUND, v(0.12, radius * 1.8, radius * 1.8), at * CFrame.new(0, 1.52, 0) * up, color:Lerp(rgb(255, 236, 200), 0.45), M.Wood)
	add(model, ROUND, v(0.14, radius * 1.1, radius * 1.1), at * CFrame.new(0, 1.53, 0) * up, color, M.Wood)
	add(model, ROUND, v(0.16, radius * 0.5, radius * 0.5), at * CFrame.new(0, 1.54, 0) * up, color:Lerp(rgb(255, 236, 200), 0.3), M.Wood)
	for index = 1, 4 do
		add(model, BLOCK, v(0.6, 0.7, radius * 1.3), at * CFrame.Angles(0, index * 1.7, 0) * CFrame.new(0, 0.1, radius * 0.9) * CFrame.Angles(0.35, 0, 0), color:Lerp(rgb(40, 28, 22), 0.4), M.Wood)
	end
	model.Parent = parent
	return model
end

return Materials
