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
		item.CFrame = CFrame.new(shape[3] * scale)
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
