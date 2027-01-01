-- Strom z plamene: když někdo hodí do ohně hvězdný prášek, vyroste z ohniště zářící strom a kolem ohně se setmí.
-- Kreslí ho každý klient sám podle atributu Boosts na ohništi, takže ho uvidí i hráč, který přijde později.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Camps = require(Modules:WaitForChild("Camps"))
local Chests = require(script.Parent:WaitForChild("Chests"))
local Mood = require(script.Parent:WaitForChild("Mood"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local FlameTree = {}

local v, rgb = Vector3.new, Color3.fromRGB
local GOLD, AMBER, CREAM, ROSE = rgb(255, 196, 84), rgb(255, 140, 50), rgb(255, 240, 190), rgb(255, 130, 140)
local FORKS = { 5.6, 6.4, 7.4, 8.2, 9, 9.8, 10.4, 10.8 } -- kde z kmene odbočují větve, stejně jako v assets/source/flametree.js
local GROWN = 4.2 -- za jak dlouho je strom celý
local WITHER = 2.6 -- jak dlouho mizí
local DARK = 62 -- odtud začíná tma, u ohně je úplná
local SEE = 260 -- dál se strom jen nehýbe
local ROOTS, BITS = 9, 13
local FALLING = 26

local trees = {}
local folder, bloom = nil, nil

-- Kolik sekund bude prášek ještě hořet, nebo 0.
function FlameTree.Left(boosts, now)
	for id, ends in (boosts or ""):gmatch("(%w+),(%d+)") do
		if id == "FireStar" then
			return math.max(0, tonumber(ends) - now)
		end
	end
	return 0
end
function FlameTree.Burning(boosts, now)
	return FlameTree.Left(boosts, now) > 0
end
-- 754 -> "12:34"
function FlameTree.Clock(seconds)
	seconds = math.ceil(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- Nejdřív rychle, na konci maličko přeroste a vrátí se.
local function spring(t)
	t = math.clamp(t, 0, 1)
	return 1 + 2.7 * (t - 1) ^ 3 + 1.7 * (t - 1) ^ 2
end

-- Jak velká je část stromu ve stáří age: { velikost, bod, ze kterého roste }.
function FlameTree.Grow(joint, age)
	local kind, index = joint:match("^(%a+)(%d*)$")
	index = tonumber(index)
	if kind == "Trunk" or not index then
		return 1 - (1 - math.clamp((age - 0.15) / 1.1, 0, 1)) ^ 3, Vector3.zero
	end
	local late = index * 0.13
	return spring(kind == "Bough" and (age - 0.75 - late) / 0.9 or (age - 1.5 - late) / 1.1), v(0, FORKS[index], 0)
end

-- Stáří, podle kterého se strom kreslí: po dohoření jde zpátky do země.
function FlameTree.Age(born, over, now)
	if over then
		return math.min(over - born, GROWN) * (1 - (now - over) / WITHER)
	end
	return now - born
end

-- Tma kolem ohně podle vzdálenosti: 1 u ohně, 0 na kraji.
function FlameTree.Shade(distance)
	local t = math.clamp((DARK - distance) / (DARK - Camps.BoostReach), 0, 1)
	return t * t * (3 - 2 * t)
end

---------------------------------------------------------------- stavba
local function part(parent, name, size, at, color, transparency)
	local item = Instance.new("Part")
	item.Name, item.Size, item.CFrame, item.Color, item.Transparency = name, size, at, color, transparency or 0
	item.Material = Enum.Material.Neon
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
	item.Parent = parent
	return item
end

local function fade(...)
	local keys = {}
	for index, pair in ipairs({ ... }) do
		keys[index] = NumberSequenceKeypoint.new(pair[1], pair[2])
	end
	return NumberSequence.new(keys)
end

local function emitter(parent, texture, set)
	local item = Instance.new("ParticleEmitter")
	item.Texture = "rbxasset://textures/particles/" .. texture .. ".dds"
	item.LightEmission, item.LightInfluence, item.Enabled = 1, 0, false
	for name, value in pairs(set) do
		item[name] = value
	end
	item.Parent = parent
	return item
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { workspace.Terrain }

-- Zářící kořeny se plazí po zemi přesně podle terénu.
local function makeRoots(model, ground)
	local roots = {}
	local random = Random.new(math.floor(ground.X * 7 + ground.Z * 13))
	for index = 1, ROOTS do
		local angle = index / ROOTS * math.pi * 2
		local last = ground + v(math.cos(angle) * 1.6, 0.15, math.sin(angle) * 1.6)
		for step = 1, BITS do
			angle += random:NextNumber(-0.11, 0.11)
			local reach = 1.6 + step * 1
			local at = ground + v(math.cos(angle) * reach, 0, math.sin(angle) * reach)
			local hit = workspace:Raycast(at + v(0, 8, 0), v(0, -20, 0), ray)
			local next = (hit and hit.Position or at) + v(0, 0.1, 0)
			local width = 0.5 * (1 - step / (BITS + 2))
			table.insert(roots, { Step = step, Root = index, Part = part(model, "Root", v(width, 0.16, (next - last).Magnitude + 0.1), CFrame.lookAt((last + next) / 2, next), step % 2 == 0 and GOLD or AMBER, 1) })
			last = next
		end
	end
	return roots
end

local function plant(core)
	local ground = core.Position - v(0, 1.6, 0)
	local model = Instance.new("Model")
	model.Name = "FlameTree"
	local tree = { Core = core, Base = CFrame.new(ground), Model = model, Born = os.clock(), Parts = {}, Leaves = {}, Emitters = {}, Falling = {}, Hide = 0 }

	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local template = icons and icons:FindFirstChild("FlameTree")
	for _, source in ipairs(template and template:GetChildren() or {}) do
		local item = source:Clone()
		local joint = item:GetAttribute("Joint") or "Trunk"
		item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
		table.insert(tree.Parts, { Part = item, Joint = joint, Size = source.Size, Offset = source.CFrame, Index = tonumber(joint:match("%d+")) or 0 })
		if joint:sub(1, 4) == "Leaf" then
			table.insert(tree.Leaves, item)
		end
		item.Size = source.Size * 0.02
		item.CFrame = tree.Base
		item.Parent = model
	end
	tree.Roots = makeRoots(model, ground)
	tree.Wave = part(model, "Wave", v(0.12, 4, 4), tree.Base * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.pi / 2), CREAM, 0.4)
	tree.Wave.Shape = Enum.PartType.Cylinder

	-- Plameny u paty kmene, jiskry a třpyt v koruně.
	local foot = part(model, "Foot", v(3.4, 0.6, 3.4), tree.Base * CFrame.new(0, 1, 0), GOLD, 1)
	local crown = part(model, "Crown", v(19, 10, 19), tree.Base * CFrame.new(0, 18, 0), GOLD, 1)
	local warm = ColorSequence.new({ ColorSequenceKeypoint.new(0, CREAM), ColorSequenceKeypoint.new(0.3, GOLD), ColorSequenceKeypoint.new(1, rgb(255, 90, 40)) })
	tree.Emitters = {
		{ From = 0, Item = emitter(foot, "fire_main", { Color = warm, Size = fade({ 0, 2.6 }, { 0.3, 3.4 }, { 1, 0.4 }), Transparency = fade({ 0, 1 }, { 0.15, 0.35 }, { 0.7, 0.5 }, { 1, 1 }), Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(4, 8), Rate = 42, Rotation = NumberRange.new(-20, 20), SpreadAngle = Vector2.new(9, 9), LockedToPart = true }) },
		{ From = 0.2, Item = emitter(foot, "sparkles_main", { Color = ColorSequence.new(GOLD, AMBER), Size = fade({ 0, 0.5 }, { 1, 0 }), Lifetime = NumberRange.new(1.6, 3.2), Speed = NumberRange.new(5, 11), Rate = 26, SpreadAngle = Vector2.new(24, 24), Drag = 0.6, Acceleration = v(0, 2, 0) }) },
		{ From = 2.4, Item = emitter(crown, "sparkles_main", { Color = ColorSequence.new(CREAM, GOLD), Size = fade({ 0, 0 }, { 0.3, 0.9 }, { 1, 0 }), Lifetime = NumberRange.new(1.2, 2.6), Speed = NumberRange.new(0, 1), Rate = 34, SpreadAngle = Vector2.new(180, 180) }) },
		{ From = 2.8, Item = emitter(crown, "sparkles_main", { Color = ColorSequence.new(GOLD, ROSE), Size = fade({ 0, 0 }, { 0.15, 0.45 }, { 1, 0.1 }), Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(0, 0.6), Rate = 22, SpreadAngle = Vector2.new(180, 180), Acceleration = v(0, -1.1, 0) }) },
	}
	local low, high = Instance.new("PointLight"), Instance.new("PointLight")
	low.Color, low.Range, low.Brightness, low.Parent = rgb(255, 180, 90), 44, 0, foot
	high.Color, high.Range, high.Brightness, high.Parent = rgb(255, 206, 120), 58, 0, crown
	tree.Lights = { low, high }

	for index = 1, FALLING do
		local angle, reach = math.random() * math.pi * 2, 2 + math.sqrt(math.random()) * 9
		tree.Falling[index] = { Part = part(model, "Petal", v(0.5, 0.05, 0.34), tree.Base, ({ GOLD, CREAM, AMBER, ROSE })[index % 4 + 1], 1), X = math.cos(angle) * reach, Z = math.sin(angle) * reach, Late = math.random(), Pace = 0.085 + math.random() * 0.05 }
	end
	-- Cedulka na kmeni: jak dlouho prášek ještě vydrží.
	local board = Theme.New("BillboardGui", { Name = "Time", Size = UDim2.fromOffset(190, 62), StudsOffsetWorldSpace = v(0, 5.4, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 70, Adornee = foot, Parent = foot })
	local plate = Theme.Brassed({ Name = "Plate", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(150, 54), BackgroundTransparency = 0.12, Parent = board }, 12)
	Theme.Label({ Name = "Name", Text = Camps.Boost("FireStar").Name, TextSize = 15, TextColor3 = Theme.Coin, Center = true, Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 18), ZIndex = 2, Parent = plate })
	tree.Clock = Theme.Label({ Name = "Left", Text = "", TextSize = 23, Center = true, Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, 0, 0, 26), ZIndex = 2, Parent = plate })
	tree.Board = board
	model.Parent = folder
	trees[core] = tree

	Sounds.At("LevelUp", core.Position, 0.55, 0.9)
	Chests.Burst(core.Position + v(0, 1, 0), { CREAM, GOLD, AMBER, ROSE }, 44, 24)
	task.delay(1.7, function()
		if not tree.Over then
			Sounds.At("AuraGood", ground + v(0, 14, 0), 0.8, 0.8)
		end
	end)
	return tree
end

---------------------------------------------------------------- pohyb
function FlameTree.Pose(tree, now, eye)
	local age = FlameTree.Age(tree.Born, tree.Over, now)
	local near = (tree.Base.Position - eye).Magnitude < SEE
	if not near and not tree.Over and tree.Still then
		return
	end
	tree.Still = age > GROWN and not tree.Over
	for _, info in ipairs(tree.Parts) do
		local size, pivot = FlameTree.Grow(info.Joint, age)
		size = math.max(0.02, size)
		local leaf = info.Joint:sub(1, 4) == "Leaf"
		-- Větve se pohupují a listí na nich dýchá, každý trs jinak.
		local swing = info.Index == 0 and CFrame.identity or CFrame.Angles(math.sin(now * 0.9 + info.Index * 1.7) * 0.022, math.sin(now * 0.5 + info.Index) * 0.02, math.cos(now * 0.75 + info.Index * 2.3) * 0.022)
		if leaf then
			size *= 1 + math.sin(now * 1.6 + info.Index * 1.3) * 0.012
		end
		info.Part.Size = info.Size * size
		info.Part.CFrame = tree.Base * CFrame.new(pivot) * swing * CFrame.new((info.Offset.Position - pivot) * size) * info.Offset.Rotation
	end
	for _, root in ipairs(tree.Roots) do
		local shown = math.clamp(age * 9 - root.Step, 0, 1)
		local pulse = 0.5 + 0.5 * math.sin(now * 3 - root.Step * 0.8 + root.Root)
		root.Part.Transparency = 1 - shown * (0.55 + 0.4 * pulse)
	end
	local wave = tree.Over and 1 or math.clamp((now - tree.Born) / 0.9, 0, 1)
	local wide = 4 + (1 - (1 - wave) ^ 3) * 50
	tree.Wave.Size = v(0.12, wide, wide)
	tree.Wave.Transparency = 0.72 + wave * 0.28
	for _, info in ipairs(tree.Emitters) do
		info.Item.Enabled = not tree.Over and age > info.From
	end
	local flicker = 1 + math.sin(now * 13) * 0.05 + math.sin(now * 23) * 0.03
	tree.Lights[1].Brightness = math.clamp(age / 1, 0, 1) * 3 * flicker
	tree.Lights[2].Brightness = math.clamp((age - 2) / 1.5, 0, 1) * 1.8
	local full = math.clamp(age - 3, 0, 1)
	for _, petal in ipairs(tree.Falling) do
		local t = (now * petal.Pace + petal.Late) % 1
		local sway = now * 1.3 + petal.Late * 9
		petal.Part.CFrame = tree.Base * CFrame.new(petal.X + math.sin(sway) * 1.3, 16 * (1 - t) + 0.3, petal.Z + math.cos(sway * 0.8) * 1.3) * CFrame.Angles(sway * 1.6, sway, math.sin(sway) * 1.1)
		petal.Part.Transparency = 1 - full * math.clamp(math.min(t, 1 - t) * 9, 0, 1)
	end
	-- Kamera v koruně: listí se zprůhlední, aby hráči nestálo ve výhledu.
	local offset = eye - tree.Base.Position
	local inside = offset.Y > 6 and offset.Y < 30 and v(offset.X, 0, offset.Z).Magnitude < 15
	local hide = tree.Hide + ((inside and 0.85 or 0) - tree.Hide) * 0.15
	if math.abs(hide - tree.Hide) > 0.001 then
		tree.Hide = hide
		for _, item in ipairs(tree.Leaves) do
			item.LocalTransparencyModifier = hide
		end
	end
end

-- Kdo sedí v dosahu, kolem toho poletují zlaté jiskry.
local function dress(character, on)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local glow = root:FindFirstChild("StarGlow")
	if on and not glow then
		glow = emitter(root, "sparkles_main", { Name = "StarGlow", Color = ColorSequence.new(CREAM, GOLD), Size = fade({ 0, 0 }, { 0.3, 0.4 }, { 1, 0 }), Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(1, 2.5), Rate = 9, SpreadAngle = Vector2.new(180, 180), LockedToPart = true })
	end
	if glow then
		glow.Enabled = on
	end
end

local checked = 0
local function step(dt)
	local now, server = os.clock(), workspace:GetServerTimeNow()
	local eye = workspace.CurrentCamera.CFrame.Position
	if now - checked > 0.25 then
		checked = now
		for _, core in ipairs(CollectionService:GetTagged("Campfire")) do
			if not trees[core] and FlameTree.Burning(core:GetAttribute("Boosts"), server) then
				plant(core)
			end
		end
		for core, tree in pairs(trees) do
			local left = FlameTree.Left(core:GetAttribute("Boosts"), server)
			tree.Clock.Text = FlameTree.Clock(left)
			tree.Clock.TextColor3 = left < 60 and Theme.Bad or Theme.White
			tree.Board.Enabled = not tree.Over
			if not tree.Over and not (core:IsDescendantOf(workspace) and FlameTree.Burning(core:GetAttribute("Boosts"), server)) then
				tree.Over = now
			end
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local on = false
			for _, tree in pairs(trees) do
				on = on or not tree.Over and root ~= nil and (root.Position - tree.Base.Position).Magnitude < Camps.BoostReach
			end
			dress(player.Character, on)
		end
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local shade = 0
	for core, tree in pairs(trees) do
		if tree.Over and now - tree.Over > WITHER then
			tree.Model:Destroy()
			trees[core] = nil
		else
			FlameTree.Pose(tree, now, eye)
			if root and not tree.Over then
				shade = math.max(shade, FlameTree.Shade((root.Position - tree.Base.Position).Magnitude))
			end
		end
	end
	Mood.Dark += (shade - Mood.Dark) * math.min(1, dt * 2.2)
	if Mood.Dark < 0.002 and shade == 0 then
		Mood.Dark = 0
	end
	bloom.Enabled, bloom.Intensity = Mood.Dark > 0, Mood.Dark * 0.55
end

function FlameTree.Start()
	folder = Instance.new("Folder")
	folder.Name = "FlameTrees"
	folder.Parent = workspace
	bloom = Instance.new("BloomEffect")
	bloom.Name, bloom.Size, bloom.Threshold, bloom.Intensity, bloom.Enabled = "FlameTreeBloom", 30, 1.1, 0, false
	bloom.Parent = Lighting
	RunService.RenderStepped:Connect(step)
end

return FlameTree
