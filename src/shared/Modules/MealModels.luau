-- Miska s jídlem a lahvička s lektvarem z obyčejných dílů. Skvěle vyvedené jídlo má kolem sebe jiskry.
local Cooking = require(script.Parent:WaitForChild("Cooking"))

local MealModels = {}

local v, rgb = Vector3.new, Color3.fromRGB

local function add(model, shape, size, position, color, material, turn)
	local part = Instance.new("Part")
	part.Shape, part.Size, part.Color, part.Material = shape, size, color, material or Enum.Material.SmoothPlastic
	part.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(turn or 0))
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Parent = model
	return part
end

function MealModels.Build(id)
	local meal, fine = Cooking.Of(id)
	local model = Instance.new("Model")
	model.Name = id
	local ROUND, BALL, BLOCK = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block
	local light = meal.Color:Lerp(Color3.new(1, 1, 1), 0.35)
	if meal.Glass then
		add(model, BALL, v(2, 2, 2), v(0, 0, 0), meal.Color, Enum.Material.Glass)
		add(model, BALL, v(1.5, 1.5, 1.5), v(0, -0.1, 0), light, Enum.Material.Neon)
		add(model, ROUND, v(0.9, 0.75, 0.75), v(0, 1.2, 0), rgb(222, 240, 240), Enum.Material.SmoothPlastic, 90)
		add(model, ROUND, v(0.18, 1.05, 1.05), v(0, 1.62, 0), rgb(236, 250, 248), Enum.Material.SmoothPlastic, 90)
		add(model, ROUND, v(0.55, 0.6, 0.6), v(0, 1.92, 0), rgb(176, 122, 74), Enum.Material.SmoothPlastic, 90)
		add(model, BLOCK, v(0.9, 0.55, 0.1), v(0, 0.05, 1), rgb(244, 226, 184))
	else
		-- Miska se nahoru rozšiřuje.
		for step = 0, 3 do
			local wide = 1.5 + step * 0.42
			add(model, ROUND, v(0.32, wide, wide), v(0, -0.7 + step * 0.3, 0), step % 2 == 0 and rgb(150, 98, 58) or rgb(170, 114, 68), nil, 90)
		end
		add(model, ROUND, v(0.2, 3.05, 3.05), v(0, 0.42, 0), rgb(196, 140, 88), nil, 90)
		add(model, ROUND, v(0.2, 2.6, 2.6), v(0, 0.47, 0), meal.Color, nil, 90)
		for index, spot in ipairs({ { -0.6, 0.35 }, { 0.5, 0.5 }, { 0.15, -0.6 }, { -0.45, -0.4 } }) do
			add(model, BALL, v(0.55, 0.55, 0.55), v(spot[1], 0.62, spot[2]), index % 2 == 0 and light or rgb(240, 226, 196))
		end
		-- Pára.
		add(model, BALL, v(0.34, 0.34, 0.34), v(-0.4, 1.35, 0), rgb(255, 255, 255))
		add(model, BALL, v(0.26, 0.26, 0.26), v(0.3, 1.75, 0), rgb(255, 255, 255))
	end
	for index = 1, fine and 3 or 0 do
		local spot = ({ v(1.5, 1.5, 0.4), v(-1.5, 1.1, 0.5), v(1.35, -0.7, 0.8) })[index]
		add(model, BLOCK, v(0.42, 0.42, 0.42), spot, rgb(255, 222, 96), Enum.Material.Neon, 45)
	end
	return model
end

return MealModels
