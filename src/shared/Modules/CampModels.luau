-- Tábor z obyčejných dílů: ohniště, kotlík na trojnožce, spací podložka a lavička z klády. Střed je na zemi, přední strana míří k -Z.
local CampModels = {}

local v, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BLOCK, BALL, ROUND = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local UP = CFrame.Angles(0, 0, math.pi / 2)

local function add(model, name, shape, size, at, color, material, solid)
	local item = Instance.new("Part")
	item.Name, item.Shape, item.Size, item.CFrame, item.Color, item.Material = name, shape, size, at, color, material or M.SmoothPlastic
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, solid == true, false, solid == true
	item.Parent = model
	model.PrimaryPart = model.PrimaryPart or item
	return item
end

local Build = {}

function Build.Campfire(model)
	add(model, "Ash", ROUND, v(0.2, 5, 5), CFrame.new(0, 0.05, 0) * UP, rgb(74, 66, 62), M.Ground)
	for index = 1, 9 do
		local angle = index / 9 * math.pi * 2
		add(model, "Stone", BLOCK, v(1.2, 0.95, 0.95), CFrame.new(math.cos(angle) * 2.5, 0.3, math.sin(angle) * 2.5) * CFrame.Angles(0.2 * index, -angle, 0.1), index % 2 == 0 and rgb(150, 148, 152) or rgb(128, 124, 130), M.Slate, true)
	end
	for index = 1, 5 do
		add(model, "Log", ROUND, v(3.2, 0.55, 0.55), CFrame.Angles(0, index * 1.257, 0) * CFrame.new(0.55, 0.85, 0) * CFrame.Angles(0, 0, 0.72), index % 2 == 0 and rgb(120, 82, 54) or rgb(98, 66, 46), M.Wood)
	end
	add(model, "Flame", BALL, v(1.7, 1.7, 1.7), CFrame.new(0, 1.3, 0), rgb(255, 138, 40), M.Neon)
	add(model, "Flame", BALL, v(1.1, 1.1, 1.1), CFrame.new(0.2, 2.1, 0.1), rgb(255, 204, 84), M.Neon)
end

function Build.Pot(model)
	local iron, dark = rgb(78, 74, 84), rgb(54, 50, 60)
	for index = 0, 2 do
		local angle = index * math.pi * 2 / 3
		local foot, top = v(math.cos(angle) * 3.1, 0, math.sin(angle) * 3.1), v(0, 6.4, 0)
		add(model, "Leg", BLOCK, v(0.3, 0.3, (top - foot).Magnitude), CFrame.lookAt((foot + top) / 2, top), rgb(112, 80, 54), M.Wood)
	end
	add(model, "Chain", ROUND, v(1.8, 0.14, 0.14), CFrame.new(0, 5.4, 0) * UP, dark, M.Metal)
	add(model, "Kettle", BALL, v(2.7, 2.7, 2.7), CFrame.new(0, 3.3, 0), iron, M.Metal)
	add(model, "Rim", ROUND, v(0.36, 2.5, 2.5), CFrame.new(0, 4.35, 0) * UP, dark, M.Metal)
	add(model, "Soup", ROUND, v(0.1, 2.1, 2.1), CFrame.new(0, 4.52, 0) * UP, rgb(214, 170, 110))
	add(model, "Handle", BLOCK, v(2.6, 0.16, 0.16), CFrame.new(0, 4.85, 0), dark, M.Metal)
end

function Build.Mat(model)
	add(model, "Mat", BLOCK, v(3.2, 0.3, 6.4), CFrame.new(0, 0.18, 0), rgb(92, 128, 168), M.Fabric)
	for index = -1, 1 do
		add(model, "Stripe", BLOCK, v(3.24, 0.1, 0.5), CFrame.new(0, 0.32, index * 1.7 + 0.8), rgb(236, 226, 204), M.Fabric)
	end
	add(model, "Pillow", BLOCK, v(2.3, 0.6, 1.3), CFrame.new(0, 0.6, -2.4), rgb(250, 244, 230), M.Fabric)
	-- Deka přes nohy a otevřený cíp.
	add(model, "Cover", BLOCK, v(3.3, 1.5, 4), CFrame.new(0, 0.95, 1.3), rgb(72, 104, 142), M.Fabric)
	add(model, "Hem", BLOCK, v(3.36, 1.56, 0.5), CFrame.new(0, 0.96, -0.55), rgb(236, 226, 204), M.Fabric)
	add(model, "Roll", ROUND, v(3.3, 1.5, 1.5), CFrame.new(0, 0.9, 3.2), rgb(72, 104, 142), M.Fabric)
end

function Build.Bench(model)
	add(model, "Seat", ROUND, v(5.6, 1.5, 1.5), CFrame.new(0, 0.95, 0), rgb(134, 94, 62), M.Wood, true)
	for _, side in ipairs({ -1, 1 }) do
		add(model, "End", ROUND, v(0.1, 1.3, 1.3), CFrame.new(side * 2.82, 0.95, 0), rgb(214, 178, 128), M.Wood)
		add(model, "Foot", ROUND, v(1.8, 0.8, 0.8), CFrame.new(side * 1.7, 0.3, 0) * CFrame.Angles(0, math.pi / 2, 0), rgb(98, 66, 46), M.Wood, true)
	end
	add(model, "Moss", BALL, v(1.4, 0.5, 1), CFrame.new(1.5, 1.6, 0.1), rgb(112, 160, 80), M.Grass)
end

---------------------------------------------------------------- přísady, které leží v kruhu kolem ohně
function Build.FireFuel(model)
	for index, spot in ipairs({ { -0.5, 0.25 }, { 0, 0.25 }, { 0.5, 0.25 }, { -0.25, 0.68 }, { 0.25, 0.68 } }) do
		add(model, "Stick", ROUND, v(2.2, 0.46, 0.46), CFrame.new(spot[1], spot[2], 0) * CFrame.Angles(0, math.pi / 2 + (index % 2 - 0.5) * 0.14, 0), index % 2 == 0 and rgb(140, 98, 62) or rgb(112, 76, 48), M.Wood)
	end
end

function Build.FireHerbs(model)
	for index = -2, 2 do
		add(model, "Stem", BLOCK, v(0.14, 1.7, 0.14), CFrame.new(index * 0.1, 0.85, 0) * CFrame.Angles(0, 0, -index * 0.17), rgb(84, 142, 70))
		add(model, "Head", BALL, v(0.52, 0.52, 0.52), CFrame.new(index * 0.27, 1.75 - math.abs(index) * 0.1, 0), index % 2 == 0 and rgb(255, 246, 220) or rgb(150, 220, 140))
	end
	add(model, "Band", ROUND, v(0.24, 0.56, 0.5), CFrame.new(0, 0.62, 0) * UP, rgb(214, 180, 120), M.Fabric)
end

function Build.FireResin(model)
	add(model, "Log", ROUND, v(2.3, 1, 1), CFrame.new(0, 0.5, 0), rgb(178, 128, 82), M.Wood)
	for _, side in ipairs({ -1, 1 }) do
		add(model, "End", ROUND, v(0.08, 0.84, 0.84), CFrame.new(side * 1.16, 0.5, 0), rgb(232, 196, 142), M.Wood)
	end
	add(model, "Resin", BALL, v(0.5, 0.34, 0.4), CFrame.new(0.3, 0.98, 0.1), rgb(255, 176, 60), M.Neon)
end

function Build.FireCoal(model)
	for index = 1, 7 do
		local angle = index * 2.4
		local far = index == 7 and 0 or 0.55
		add(model, "Coal", BLOCK, v(0.72, 0.6, 0.66), CFrame.new(math.cos(angle) * far, index == 7 and 0.72 or 0.3, math.sin(angle) * far) * CFrame.Angles(index, angle, 0.4), index % 3 == 0 and rgb(255, 96, 46) or rgb(52, 50, 56), index % 3 == 0 and M.Neon or M.Slate)
	end
end

function Build.FireGlow(model)
	for _, side in ipairs({ -1, 1 }) do
		add(model, "Stem", BLOCK, v(0.16, 1.2, 0.16), CFrame.new(side * 0.4, 0.6, 0) * CFrame.Angles(0, 0, side * -0.15), rgb(70, 130, 110))
		for petal = 1, 5 do
			local angle = petal / 5 * math.pi * 2
			add(model, "Petal", BALL, v(0.46, 0.2, 0.46), CFrame.new(side * 0.5 + math.cos(angle) * 0.34, 1.26, math.sin(angle) * 0.34), rgb(143, 240, 224), M.Neon)
		end
	end
end

function Build.FireStar(model)
	add(model, "Jar", ROUND, v(1.3, 1.1, 1.1), CFrame.new(0, 0.68, 0) * UP, rgb(190, 160, 255), M.Neon)
	add(model, "Foot", ROUND, v(0.16, 1.24, 1.24), CFrame.new(0, 0.08, 0) * UP, rgb(84, 66, 130), M.Metal)
	add(model, "Lid", ROUND, v(0.26, 1.2, 1.2), CFrame.new(0, 1.42, 0) * UP, rgb(84, 66, 130), M.Metal)
	add(model, "Knob", BALL, v(0.4, 0.4, 0.4), CFrame.new(0, 1.7, 0), rgb(255, 217, 143), M.Neon)
end

function CampModels.Create(id)
	local model = Instance.new("Model")
	model.Name = id
	Build[id](model)
	return model
end

-- Posune celý model na místo. Díly jsou postavené kolem počátku.
function CampModels.Place(model, at)
	for _, item in ipairs(model:GetChildren()) do
		if item:IsA("BasePart") then
			item.CFrame = at * item.CFrame
		end
	end
	return model
end

return CampModels
