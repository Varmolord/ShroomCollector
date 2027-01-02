-- 3D ikony ve ViewportFrame. Modely připraví WorldBuilder do ReplicatedStorage.Icons, nic se nenahrává jako obrázek.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Camps = require(Modules:WaitForChild("Camps"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Scrolls = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Scrolls"))
local Tack = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Tack"))
local FruitModels = require(Modules:WaitForChild("FruitModels"))
local Items = require(Modules:WaitForChild("Items"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local PetModels = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PetModels"))
local Materials = require(Modules:WaitForChild("Materials"))
local MealModels = require(Modules:WaitForChild("MealModels"))
local Variants = require(Modules:WaitForChild("Variants"))
local WeaponModels = require(Modules:WaitForChild("WeaponModels"))

local Icons = {}

local RunService = game:GetService("RunService")

local FIELD_OF_VIEW = 20
local HIDDEN = Color3.fromRGB(26, 53, 47)
local STEM, CAP, DOTS = "EFE3CB", "D8583A", "FFF4E0" -- barvy předlohy houby v balíčku modelů

local SPIN_DELAY = 0.18 -- jak dlouho musí být myš na místě, než se věc roztočí
local SPIN_SPEED = 3.2 -- radiánů za sekundu

local rgb = Color3.fromRGB

local cameras = setmetatable({}, { __mode = "k" }) -- [ViewportFrame] = odkud se model fotí
local spinning = {}
-- Klobouk jen tam, kde by herní barva na ikoně moc svítila, a tečky, které se od klobouku mají lišit.
local CAPS = { Red = rgb(224, 52, 44), Iced = rgb(42, 166, 238), Click = rgb(47, 168, 74), Sun = rgb(255, 210, 31), Rainbow = rgb(255, 122, 184) }
local SPOTS = {
	Rainbow = rgb(255, 225, 74), Snowcap = rgb(169, 212, 242), Star = rgb(255, 247, 194), Void = rgb(182, 156, 255),
	Lava = rgb(255, 210, 59), Ash = rgb(255, 138, 74), Golden = rgb(255, 246, 208), Toxic = rgb(92, 72, 120),
	King = rgb(255, 210, 59), Bog = rgb(169, 176, 96), Sun = rgb(255, 157, 46),
}
local GOODS = { Blueberry = "IconBerries", Acorn = "Acorn" }
-- Odkud se model fotí: natočení do strany, náklon a kolik místa zabere.
local VIEWS = {
	Pebble = { 0.5, 0.42, 0.62 }, -- kamínek má i na ikoně vypadat malý
	Meal = { 0.3, 0.42, 1 }, Material = { 0.35, 0.25, 1 },
	Merchant = { 0.3, 0.08, 1 }, QuestMaster = { 0.3, 0.08, 1 }, Trader = { 0.6, 0.12, 1 }, ArrowSign = { 0.35, 0.1, 1 }, Stall = { 0.5, 0.2, 1 },
	PackSatchel = { 0.5, 0.2, 1 }, PackLeaf = { 0.5, 0.2, 1 }, PackCap = { 0.5, 0.2, 1 }, PackBasket = { 0.5, 0.35, 1 }, PackExplorer = { 0.5, 0.2, 1 }, PackRoyal = { 0.5, 0.2, 1 },
	IconTag = { 0.45, 0.18, 1 }, IconGear = { 0.35, 0.14, 1 }, Coin = { 0.35, 0.12, 1 }, CoinSack = { 0.3, 0.25, 1 }, CoinPouch = { 0.3, 0.25, 1 },
}

-- Ozubené kolečko se skládá tady z obyčejných dílů, takže není potřeba v balíčku modelů.
local gear = nil
local GEAR_TEETH = 8
local function buildGear()
	local model = Instance.new("Model")
	local function add(shape, size, cframe, color)
		local part = Instance.new("Part")
		part.Shape, part.Size, part.CFrame, part.Color = shape, size, cframe, color
		part.Material, part.Anchored = Enum.Material.SmoothPlastic, true
		part.Parent = model
	end
	local steel, light, dark = rgb(150, 166, 184), rgb(205, 216, 228), rgb(44, 62, 70)
	local facing = CFrame.Angles(0, math.pi / 2, 0) -- válec má osu X, natočí se čelem
	for index = 1, GEAR_TEETH do
		local tooth = CFrame.Angles(0, 0, index / GEAR_TEETH * math.pi * 2) * CFrame.new(0, 1.5, 0)
		add(Enum.PartType.Block, Vector3.new(0.66, 0.9, 0.62), tooth, steel)
	end
	add(Enum.PartType.Cylinder, Vector3.new(0.7, 2.9, 2.9), facing, steel)
	add(Enum.PartType.Cylinder, Vector3.new(0.86, 2.2, 2.2), facing, light)
	add(Enum.PartType.Cylinder, Vector3.new(0.94, 1.1, 1.1), facing, dark)
	return model
end

local function template(name)
	if name == "IconGear" then
		gear = gear or buildGear()
		return gear
	end
	local folder = ReplicatedStorage:FindFirstChild("Icons")
	return folder and folder:FindFirstChild(name)
end

local function fit(camera, model, view)
	local low, high = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			low = low:Min(part.CFrame.Position - part.Size / 2)
			high = high:Max(part.CFrame.Position + part.Size / 2)
		end
	end
	local center, size = (low + high) / 2, high - low
	local yaw, pitch = view[1], view[2]
	local width = size.X * math.cos(yaw) + size.Z * math.abs(math.sin(yaw))
	local height = size.Y * math.cos(pitch) + size.Z * math.sin(pitch)
	local distance = math.max(width, height) / 2 / math.tan(math.rad(FIELD_OF_VIEW / 2)) / (view[3] * 0.9) + math.max(size.X, size.Z) / 2
	camera.FieldOfView = FIELD_OF_VIEW
	return { Camera = camera, Center = center, Distance = distance, Yaw = yaw, Pitch = pitch, Angle = 0, Speed = 0 }
end

local function aim(shot)
	local yaw, pitch = shot.Yaw + shot.Angle, shot.Pitch
	local direction = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
	shot.Camera.CFrame = CFrame.lookAt(shot.Center + direction * shot.Distance, shot.Center)
end

local function turn(dt)
	for frame, shot in pairs(spinning) do
		if not frame.Parent then
			spinning[frame] = nil
			continue
		end
		local wanted = shot.Always or (shot.Hover and os.clock() - shot.Hover > SPIN_DELAY)
		if wanted then
			shot.Speed += ((shot.Always and SPIN_SPEED * 0.28 or SPIN_SPEED) - shot.Speed) * math.min(1, dt * 5)
			shot.Angle += shot.Speed * dt
		else
			-- Dotočí se zpátky čelem.
			local rest = math.round(shot.Angle / (math.pi * 2)) * math.pi * 2
			shot.Speed = 0
			shot.Angle += (rest - shot.Angle) * math.min(1, dt * 9)
			if not shot.Hover and math.abs(rest - shot.Angle) < 0.01 then
				shot.Angle = 0
				spinning[frame] = nil
			end
		end
		aim(shot)
	end
end

local started = false
local function spin(frame)
	local shot = cameras[frame]
	if shot then
		spinning[frame] = shot
		if not started then
			started = true
			RunService.RenderStepped:Connect(turn)
		end
	end
	return shot
end

-- Když nad tlačítkem zůstane myš, model na ikoně se začne točit.
function Icons.SpinOnHover(button, frame)
	button.MouseEnter:Connect(function()
		local shot = spin(frame)
		if shot then
			shot.Hover = os.clock()
		end
	end)
	button.MouseLeave:Connect(function()
		local shot = cameras[frame]
		if shot then
			shot.Hover = nil
		end
	end)
	return frame
end

-- Pomalu se otáčí pořád, třeba vybraná věc v detailu.
local lastKey, lastShot = nil, nil
function Icons.SpinAlways(frame)
	local shot = spin(frame)
	if shot then
		shot.Always = true
		-- Stejná věc po překreslení okna pokračuje tam, kde byla.
		local key = tostring(frame:GetAttribute("Icon")) .. tostring(frame:GetAttribute("Fruit"))
		if key == lastKey then
			shot.Angle, shot.Speed = lastShot.Angle, lastShot.Speed
			aim(shot)
		end
		lastKey, lastShot = key, shot
	end
	return frame
end

local function show(name, model, properties)
	local frame = Instance.new("ViewportFrame")
	frame.Name = "Icon"
	frame.BackgroundTransparency = 1
	frame.Ambient = rgb(168, 172, 160)
	frame.LightColor = rgb(255, 240, 214)
	frame.LightDirection = Vector3.new(0.6, -1, -0.8)
	frame:SetAttribute("Icon", name)
	for key, value in pairs(properties) do
		if key ~= "Parent" then
			frame[key] = value
		end
	end
	if model then
		local camera = Instance.new("Camera")
		cameras[frame] = fit(camera, model, VIEWS[name] or { 0.45, 0.18, 1 })
		aim(cameras[frame])
		camera.Parent = frame
		frame.CurrentCamera = camera
		model.Parent = frame
	end
	frame.Parent = properties.Parent
	return frame
end

-- Víčka šneka jsou v klidu schovaná.
local function clean(model)
	for _, part in ipairs(model:GetDescendants()) do
		local joint = part:GetAttribute("Joint")
		if joint == "LidL" or joint == "LidR" then
			part:Destroy()
		end
	end
	return model
end

-- Prut je dlouhý a tenký, na ikonu se položí šikmo a zesílí.
local function slant(name, model)
	if WeaponModels.Has(name) and not name:find("Shield") then
		for _, part in ipairs(model:GetChildren()) do
			if part:IsA("BasePart") then
				-- Luk je placatý ve směru výstřelu, na ikoně se ukáže z boku.
				part.CFrame = CFrame.Angles(0, 0, math.rad(-45)) * CFrame.Angles(0, name:find("Bow") and math.rad(90) or 0, 0) * part.CFrame
			end
		end
	elseif name:sub(1, 3) == "Rod" and name ~= "RodFloat" then
		for _, part in ipairs(model:GetChildren()) do
			if part:IsA("BasePart") then
				part.Size *= Vector3.new(2, 1, 2)
				part.CFrame = CFrame.Angles(0, 0, math.rad(-45)) * CFrame.new(part.CFrame.Position * Vector3.new(2, 1, 2)) * part.CFrame.Rotation
			end
		end
	end
	return model
end

function Icons.Model(name, properties)
	if name == "IconPaw" or name == "Gem" or name == "Party" then
		return Icons.Supply(name, properties)
	end
	if Materials.Has(name) or Items.Goods[name] and Items.Goods[name].Meal then
		return Icons.Item(name, properties)
	end
	if WeaponModels.Has(name) then
		return show(name, slant(name, WeaponModels.Build(name)), properties)
	end
	local source = template(name)
	return show(name, source and slant(name, clean(source:Clone())), properties)
end

-- Obarví model podle tint, světlé a tmavé díly zůstanou od sebe poznat.
local function dye(model, tint)
	for _, part in ipairs(tint and model and model:GetDescendants() or {}) do
		if part:IsA("BasePart") then
			local _, _, bright = part.Color:ToHSV()
			local shade = 0.45 + bright * 0.65
			part.Color = Color3.new(math.min(1, tint.R * shade), math.min(1, tint.G * shade), math.min(1, tint.B * shade))
		end
	end
	return model
end

-- Zásoby jsou poskládané z obyčejných dílů: { tvar, velikost, poloha, natočení ve stupních, barva, materiál }.
local BLOCK, BALL, ROUND, WEDGE = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge
local v = Vector3.new
local CampModels = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CampModels"))
local SUPPLIES = {
	Lockpick = {
		{ BLOCK, v(0.2, 2.2, 0.2), v(0, -0.1, 0), v(0, 0, -35), rgb(206, 214, 222), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.2, 0.62, 0.2), v(0.84, 0.86, 0), v(0, 0, 40), rgb(206, 214, 222), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.5, 0.9, 0.34), v(-0.62, -0.98, 0), v(0, 0, -35), rgb(122, 78, 50), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.2, 1.7, 0.2), v(0.2, -0.3, 0.3), v(0, 0, 35), rgb(150, 160, 172), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.5, 0.8, 0.34), v(0.72, -1.05, 0.3), v(0, 0, 35), rgb(122, 78, 50), Enum.Material.SmoothPlastic },
	},
	HouseKey = {
		{ ROUND, v(0.3, 1.1, 1.1), v(0, 0.72, 0), v(0, 90, 0), rgb(128, 134, 146), Enum.Material.SmoothPlastic },
		{ ROUND, v(0.36, 0.56, 0.56), v(0, 0.72, 0), v(0, 90, 0), rgb(34, 46, 44), Enum.Material.SmoothPlastic },
		{ ROUND, v(1.6, 0.28, 0.28), v(0, -0.5, 0), v(0, 0, 90), rgb(128, 134, 146), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.52, 0.22, 0.24), v(0.3, -1.1, 0), v(0, 0, 0), rgb(128, 134, 146), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.38, 0.22, 0.24), v(0.24, -0.72, 0), v(0, 0, 0), rgb(128, 134, 146), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.7, 0.9, 0.1), v(-0.55, -0.1, 0.24), v(0, 0, 12), rgb(240, 222, 178), Enum.Material.SmoothPlastic },
	},
	StarPowder = {
		{ BALL, v(1.7, 1.7, 1.7), v(0, -0.2, 0), v(0, 0, 0), rgb(150, 120, 230), Enum.Material.Fabric },
		{ ROUND, v(0.7, 0.9, 0.9), v(0, 0.8, 0), v(0, 0, 90), rgb(120, 92, 200), Enum.Material.Fabric },
		{ BALL, v(0.36, 0.36, 0.36), v(0.5, 1.3, 0.3), v(0, 0, 0), rgb(255, 232, 150), Enum.Material.Neon },
		{ BALL, v(0.28, 0.28, 0.28), v(-0.4, 1.5, 0.2), v(0, 0, 0), rgb(255, 255, 255), Enum.Material.Neon },
		{ BLOCK, v(0.6, 0.6, 0.12), v(0, -0.2, 0.85), v(0, 0, 45), rgb(255, 226, 122), Enum.Material.Neon },
	},
	Rope = {},
	Nails = {},
	Gem = {
		{ BLOCK, v(1.5, 1.5, 1.5), v(0, 0, 0), v(35, 45, 0), rgb(166, 132, 255), Enum.Material.Glass },
		{ BLOCK, v(1.15, 1.15, 1.15), v(0, 0, 0), v(35, 45, 60), rgb(206, 186, 255), Enum.Material.Neon },
		{ BALL, v(0.5, 0.5, 0.5), v(0.95, 0.95, 0.4), v(0, 0, 0), rgb(255, 255, 255), Enum.Material.Neon },
		{ BALL, v(0.3, 0.3, 0.3), v(-1, -0.7, 0.5), v(0, 0, 0), rgb(255, 255, 255), Enum.Material.Neon },
	},
	Jar = {
		-- Prázdná sklenice: světlé sklo, silnější dno a odlesk.
		{ ROUND, v(2, 1.9, 1.9), v(0, -0.2, 0), v(0, 0, 90), rgb(206, 236, 244), Enum.Material.SmoothPlastic },
		{ ROUND, v(0.24, 1.96, 1.96), v(0, -1.12, 0), v(0, 0, 90), rgb(166, 206, 220), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.16, 1.3, 0.1), v(-0.62, -0.1, 0.74), v(0, -40, 0), rgb(250, 255, 255), Enum.Material.SmoothPlastic },
		{ ROUND, v(0.5, 2.1, 2.1), v(0, 1, 0), v(0, 0, 90), rgb(214, 104, 72), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.9, 0.8, 0.1), v(0, -0.2, 0.96), v(0, 0, 0), rgb(255, 246, 226), Enum.Material.SmoothPlastic },
	},
	-- Dva kamarádi s houbovými čepicemi.
	Party = {
		{ ROUND, v(1.2, 1.5, 1.5), v(-0.85, -1, -0.5), v(0, 0, 90), rgb(70, 115, 168), Enum.Material.SmoothPlastic },
		{ BALL, v(1.15, 1.15, 1.15), v(-0.85, 0.1, -0.5), v(0, 0, 0), rgb(232, 195, 158), Enum.Material.SmoothPlastic },
		{ ROUND, v(0.55, 1.6, 1.6), v(-0.85, 0.72, -0.5), v(0, 0, 90), rgb(224, 176, 82), Enum.Material.SmoothPlastic },
		{ ROUND, v(1.3, 1.7, 1.7), v(0.6, -1.1, 0.5), v(0, 0, 90), rgb(76, 146, 112), Enum.Material.SmoothPlastic },
		{ BALL, v(1.3, 1.3, 1.3), v(0.6, 0.15, 0.5), v(0, 0, 0), rgb(240, 205, 168), Enum.Material.SmoothPlastic },
		{ ROUND, v(0.6, 1.85, 1.85), v(0.6, 0.85, 0.5), v(0, 0, 90), rgb(201, 73, 60), Enum.Material.SmoothPlastic },
		{ BALL, v(0.36, 0.36, 0.36), v(0.35, 1.1, 1.25), v(0, 0, 0), rgb(255, 246, 226), Enum.Material.SmoothPlastic },
		{ BALL, v(0.28, 0.28, 0.28), v(1.05, 0.98, 1.2), v(0, 0, 0), rgb(255, 246, 226), Enum.Material.SmoothPlastic },
	},
	IconPaw = {
		{ BALL, v(1.5, 1.5, 1.5), v(0, -0.45, 0), v(0, 0, 0), rgb(255, 214, 178), Enum.Material.SmoothPlastic },
		{ BALL, v(1.1, 1.1, 1.1), v(-0.45, -0.7, 0), v(0, 0, 0), rgb(255, 214, 178), Enum.Material.SmoothPlastic },
		{ BALL, v(1.1, 1.1, 1.1), v(0.45, -0.7, 0), v(0, 0, 0), rgb(255, 214, 178), Enum.Material.SmoothPlastic },
		{ BALL, v(0.72, 0.72, 0.72), v(-1.05, 0.2, 0), v(0, 0, 0), rgb(255, 186, 150), Enum.Material.SmoothPlastic },
		{ BALL, v(0.8, 0.8, 0.8), v(-0.42, 0.78, 0), v(0, 0, 0), rgb(255, 186, 150), Enum.Material.SmoothPlastic },
		{ BALL, v(0.8, 0.8, 0.8), v(0.42, 0.78, 0), v(0, 0, 0), rgb(255, 186, 150), Enum.Material.SmoothPlastic },
		{ BALL, v(0.72, 0.72, 0.72), v(1.05, 0.2, 0), v(0, 0, 0), rgb(255, 186, 150), Enum.Material.SmoothPlastic },
	},
	Map = {
		{ BLOCK, v(2.6, 2, 0.12), v(0, 0, 0), v(0, 0, 0), rgb(240, 220, 170), Enum.Material.SmoothPlastic },
		{ ROUND, v(2.2, 0.42, 0.42), v(-1.3, 0, 0.1), v(0, 0, 90), rgb(214, 184, 122), Enum.Material.SmoothPlastic },
		{ ROUND, v(2.2, 0.42, 0.42), v(1.3, 0, 0.1), v(0, 0, 90), rgb(214, 184, 122), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.62, 0.16, 0.06), v(0.55, 0.35, 0.09), v(0, 0, 45), rgb(214, 58, 48), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.62, 0.16, 0.06), v(0.55, 0.35, 0.09), v(0, 0, -45), rgb(214, 58, 48), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.26, 0.12, 0.06), v(0.1, 0.05, 0.09), v(0, 0, 30), rgb(122, 83, 56), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.26, 0.12, 0.06), v(-0.3, -0.2, 0.09), v(0, 0, 40), rgb(122, 83, 56), Enum.Material.SmoothPlastic },
		{ BLOCK, v(0.26, 0.12, 0.06), v(-0.65, -0.5, 0.09), v(0, 0, 35), rgb(122, 83, 56), Enum.Material.SmoothPlastic },
	},
	Dust = {
		{ BALL, v(1.8, 1.8, 1.8), v(0, -0.35, 0), v(0, 0, 0), rgb(122, 78, 176), Enum.Material.SmoothPlastic },
		{ ROUND, v(0.35, 1.15, 1.15), v(0, 0.62, 0), v(0, 0, 90), rgb(255, 214, 94), Enum.Material.SmoothPlastic },
		{ ROUND, v(0.5, 1.4, 1.4), v(0, 0.95, 0), v(0, 0, 90), rgb(150, 104, 204), Enum.Material.SmoothPlastic },
		{ BALL, v(0.42, 0.42, 0.42), v(0.6, 1.6, 0.3), v(0, 0, 0), rgb(255, 170, 240), Enum.Material.Neon },
		{ BALL, v(0.3, 0.3, 0.3), v(-0.35, 1.8, 0.2), v(0, 0, 0), rgb(190, 240, 255), Enum.Material.Neon },
		{ BALL, v(0.24, 0.24, 0.24), v(0.1, 1.45, 0.5), v(0, 0, 0), rgb(255, 240, 170), Enum.Material.Neon },
	},
}
-- Smotané lano a tři pokřivené hřebíky.
for index = 0, 13 do
	local angle = index / 14 * math.pi * 2
	table.insert(SUPPLIES.Rope, { ROUND, v(0.62, 0.42, 0.42), v(math.cos(angle) * 1, math.sin(angle) * 1, 0.16), v(0, 0, math.deg(angle) + 90), index % 2 == 0 and rgb(222, 188, 128) or rgb(190, 152, 94), Enum.Material.SmoothPlastic })
	table.insert(SUPPLIES.Rope, { ROUND, v(0.5, 0.4, 0.4), v(math.cos(angle) * 0.78, math.sin(angle) * 0.78, -0.2), v(0, 0, math.deg(angle) + 90), index % 2 == 0 and rgb(190, 152, 94) or rgb(222, 188, 128), Enum.Material.SmoothPlastic })
end
for index, turn in ipairs({ -28, 4, 34 }) do
	local x = (index - 2) * 0.62
	local lean = CFrame.new(x, 0, index * 0.12) * CFrame.Angles(0, 0, math.rad(turn))
	table.insert(SUPPLIES.Nails, { ROUND, v(2, 0.26, 0.26), (lean * CFrame.new(0, 0, 0)).Position, v(0, 0, turn + 90), rgb(160, 172, 184), Enum.Material.Metal })
	table.insert(SUPPLIES.Nails, { ROUND, v(0.18, 0.72, 0.72), (lean * CFrame.new(0, 1.02, 0)).Position, v(0, 0, turn + 90), rgb(198, 208, 218), Enum.Material.Metal })
end
VIEWS.IconPaw, VIEWS.Pet, VIEWS.Egg = { 0.25, 0.08, 1 }, { 0.5, 0.12, 1 }, { 0.3, 0.1, 1 }
VIEWS.Campfire, VIEWS.Pot, VIEWS.Mat, VIEWS.Bench, VIEWS.StarPowder = { 0.5, 0.32, 1 }, { 0.5, 0.14, 1 }, { 0.7, 0.5, 1 }, { 0.5, 0.3, 1 }, { 0.3, 0.12, 1 }
VIEWS.Party = { 0.2, 0.1, 1 }
VIEWS.Jar = { 0.3, 0.16, 1 }
VIEWS.Rope, VIEWS.Nails, VIEWS.Map, VIEWS.Dust, VIEWS.Gem = { 0.25, 0.15, 1 }, { 0.2, 0.1, 1 }, { 0.2, 0.12, 1 }, { 0.3, 0.12, 1 }, { 0.3, 0.12, 1 }

function Icons.BuildSupply(id)
	if id == "Pot" or id == "Mat" then
		return CampModels.Create(id)
	end
	local model = Instance.new("Model")
	model.Name = id
	for _, info in ipairs(SUPPLIES[id]) do
		local part = Instance.new("Part")
		part.Shape, part.Size, part.Color, part.Material = info[1], info[2], info[5], info[6]
		part.CFrame = CFrame.new(info[3]) * CFrame.Angles(math.rad(info[4].X), math.rad(info[4].Y), math.rad(info[4].Z))
		part.Anchored, part.CanCollide = true, false
		part.Parent = model
	end
	return model
end

-- Věc, která se pokládá k ohni (viz Camps): stejná ikona v batohu, v liště u ohně i u efektu.
function Icons.Camp(id, properties)
	local item = Camps.Piece(id)
	if item.Supply then
		return Icons.Supply(item.Supply, properties)
	elseif id == "Bench" or id == "Campfire" then
		return show(id, CampModels.Create(id), properties)
	end
	return Icons.Item(item.Icon or item.Needs[1][1], properties)
end

-- Hotový model v rámečku.
function Icons.Show(name, model, properties)
	return show(name, model, properties)
end

-- Zásoba (Supplies) nebo čarovný prach.
function Icons.Supply(id, properties)
	if Tack.List[id] then
		return Icons.Model(Tack.List[id].Icon, properties)
	end
	id = id:match("^HouseKey") or id
	if id == "Slime" then
		return Icons.Model("IconSlime", properties)
	end
	return show(id, Icons.BuildSupply(id), properties)
end

function Icons.Pet(kind, properties, tack)
	local frame = show("Pet", PetModels.Build(kind, tack), properties)
	frame:SetAttribute("Pet", kind)
	return frame
end

function Icons.Egg(kind, properties)
	local frame = show("Egg", PetModels.Egg(kind), properties)
	frame:SetAttribute("Egg", kind)
	return frame
end

-- Samotný model věci bez rámečku (pro Ui/CraftScene).
function Icons.TakeModel(frame)
	local model = frame:FindFirstChildOfClass("Model")
	if model then
		model.Parent = nil
	end
	frame:Destroy()
	return model
end

-- Kus výbavy, nebo jen jméno jeho základu.
function Icons.Gear(item, properties)
	if Tack.List[item] then
		return Icons.Model(Tack.List[item].Icon, properties)
	end
	-- Zbraně se fotí čelem, štíty svou lícovou stranou.
	local base = Equipment.Bases[type(item) == "table" and item.Base or item]
	local source = WeaponModels.Has(base.Icon) and WeaponModels.Build(base.Icon) or template(base.Icon)
	local frame = show(base.Icon, source and dye(slant(base.Icon, clean(source:Clone())), base.Tint), properties)
	frame:SetAttribute("GearId", base.Tint and (type(item) == "table" and item.Base or item) or nil)
	return frame
end

-- Svitek nebo kniha: stuha, pečeť a desky mají barvu kouzla.
function Icons.Scroll(scroll, properties)
	local color, name = Scrolls.Get(scroll.Id).Color, Scrolls.Tiers[scroll.Tier].Icon
	local source = template(name)
	local model = source and clean(source:Clone())
	for _, part in ipairs(model and model:GetChildren() or {}) do
		if part:IsA("BasePart") and part:GetAttribute("Hex") == "#b0486a" or part:IsA("BasePart") and part.Color == rgb(176, 72, 106) then
			part.Color = color
		end
	end
	local frame = show(name, model, properties)
	frame:SetAttribute("ScrollId", scroll.Id)
	return frame
end

-- variant = která ze tří variant se má ukázat (bez ní obyčejná).
function Icons.Mushroom(id, properties, hidden, variant)
	local data = MushroomData[id]
	-- Každý druh má vlastní model. Dokud není svět přestavěný, poslouží přebarvená obyčejná houba.
	local looks = ReplicatedStorage:FindFirstChild("Mushrooms")
	local own = looks and looks:FindFirstChild(id)
	local source = own or template(#id % 2 == 0 and "ShroomA" or "ShroomB")
	local model = source and (own and Variants.Build(own, id, variant) or source:Clone())
	if model and own then
		for _, part in ipairs(hidden and model:GetDescendants() or {}) do
			if part:IsA("BasePart") then
				part.Color, part.Material = HIDDEN, Enum.Material.SmoothPlastic
			end
		end
	elseif model then
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") then
				local color = part.Color:ToHex():upper()
				if hidden then
					part.Color = HIDDEN
				elseif color == CAP then
					part.Color = CAPS[id] or data.CapColor
				elseif color == STEM then
					part.Color = data.StemColor
				elseif color == DOTS then
					part.Color = SPOTS[id] or part.Color
				end
			end
		end
	end
	local frame = show("Shroom", model, properties)
	frame:SetAttribute("Mushroom", id)
	frame:SetAttribute("Variant", variant)
	if hidden then
		frame:SetAttribute("Hidden", true)
		frame.Ambient, frame.LightColor = rgb(200, 200, 200), rgb(60, 60, 60)
	end
	return frame
end

function Icons.Exists(id)
	return Items.Get(id) ~= nil and ReplicatedStorage:FindFirstChild("Icons") ~= nil
end

-- Cokoli, co může být v batohu.
function Icons.Item(id, properties, hidden)
	if Items.IsMushroom(id) then
		return Icons.Mushroom(id, properties, hidden)
	end
	local name = GOODS[id] or Items.Get(id).Icon or Items.Get(id).Meal and "Meal" or Materials.Has(id) and (Materials.List[id].Pebble and "Pebble" or "Material")
	local source = name and template(name)
	local model = name == "Meal" and MealModels.Build(id) or (name == "Material" or name == "Pebble") and Materials.Create(id) or name and (source and source:Clone()) or not name and FruitModels.Create(id) or nil
	dye(model, Items.Get(id).Tint)
	for _, part in ipairs(hidden and model and model:GetDescendants() or {}) do
		if part:IsA("BasePart") then
			part.Color, part.Material = HIDDEN, Enum.Material.SmoothPlastic
		end
	end
	local frame = show(name or "Fruit", model, properties)
	if not name or name == "Meal" or name == "Material" or name == "Pebble" then
		frame:SetAttribute("Fruit", id)
	end
	if hidden then
		frame:SetAttribute("Hidden", true)
		frame.Ambient, frame.LightColor = rgb(200, 200, 200), rgb(60, 60, 60)
	end
	return frame
end

return Icons
