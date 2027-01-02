-- Vzhled nepřátel a letících žaludů. Server posílá jen polohu, plynulý pohyb a animace jsou tady.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EnemyData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("EnemyData"))
local PetModels = require(ReplicatedStorage.Modules:WaitForChild("PetModels"))
local CaveBeasts = require(script.Parent:WaitForChild("CaveBeasts"))
local FruitModels = require(ReplicatedStorage.Modules:WaitForChild("FruitModels"))
local Squirrel = require(script.Parent:WaitForChild("Squirrel"))
local ClassFx = require(script.Parent:WaitForChild("ClassFx"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Creatures = {}

local SHOW_BAR_DISTANCE = 45
local ACTION_SECONDS = 0.35
local HALF_TURN = CFrame.Angles(0, math.pi, 0) -- modely jsou čelem k +Z

Creatures.Tamer = nil -- funkce, která řekne, jestli umí hráč ochočovat
Creatures.OnTame = nil -- hráč chce zvíře ochočit: funkce(tělo)

local visuals = {}
local flying = {}
local folder = nil

local function getTemplate(name)
	local creatures = ReplicatedStorage:FindFirstChild("Creatures")
	return creatures and creatures:FindFirstChild(name)
end

-- Když svět ještě není postavený, poslouží jednoduchá náhrada.
local function createModel(name, size, color)
	local template = getTemplate(name)
	if template then
		return template:Clone()
	end
	local model = Instance.new("Model")
	local part = Instance.new("Part")
	part.Size = size
	part.Color = color
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = model
	model.PrimaryPart = part
	return model
end

-- Klouby nového nepřítele. Střed otáčení se pozná z dílů: noha se kýve v kyčli, křídlo u těla, ocas u zadku.
function Creatures.Rig(model)
	local groups, parts = {}, {}
	local base = model.PrimaryPart
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") and item ~= base then
			local joint = item:GetAttribute("Joint")
			local offset = base.CFrame:ToObjectSpace(item.CFrame)
			table.insert(parts, { Part = item, Offset = offset, Joint = joint })
			if joint then
				local low, high = offset.Position - item.Size / 2, offset.Position + item.Size / 2
				local group = groups[joint] or { Low = low, High = high }
				group.Low, group.High = group.Low:Min(low), group.High:Max(high)
				groups[joint] = group
			end
		end
	end
	for joint, group in pairs(groups) do
		local middle = (group.Low + group.High) / 2
		if joint == "LegA" or joint == "LegB" then
			group.Pivot = Vector3.new(0, group.High.Y, middle.Z)
		elseif joint == "WingL" or joint == "ClawL" then
			group.Pivot = Vector3.new(group.High.X, middle.Y, joint == "ClawL" and group.Low.Z or middle.Z)
		elseif joint == "WingR" or joint == "ClawR" then
			group.Pivot = Vector3.new(group.Low.X, middle.Y, joint == "ClawR" and group.Low.Z or middle.Z)
		elseif joint == "Tail" then
			group.Pivot = Vector3.new(0, group.Low.Y + 0.6, group.High.Z)
		else
			group.Pivot = Vector3.new(0, middle.Y, group.Low.Z)
		end
	end
	return next(groups) and { Parts = parts, Groups = groups } or nil
end

-- Natočení kloubu. walk = krok, pace = 0 stojí až 1 běží, swing = síla kousnutí nebo hodu.
function Creatures.Joint(joint, t, walk, pace, swing)
	if joint == "LegA" or joint == "LegB" then
		return CFrame.Angles(math.sin(walk + (joint == "LegA" and 0 or math.pi)) * 0.5 * pace, 0, 0)
	elseif joint == "WingL" or joint == "WingR" then
		return CFrame.Angles(0, 0, math.sin(t * 46) * 0.55 * (joint == "WingR" and 1 or -1))
	elseif joint == "ClawL" or joint == "ClawR" then
		local side = joint == "ClawR" and 1 or -1
		return CFrame.Angles(-swing * 0.9 + math.sin(t * 2.2 + side) * 0.08, side * (math.sin(t * 1.6) * 0.08 - swing * 0.5), 0)
	elseif joint == "Tail" then
		return CFrame.Angles(swing * 0.7 + math.sin(t * 2) * 0.05, math.sin(t * 3 + walk * 0.5) * (0.12 + pace * 0.14), 0)
	end
	return CFrame.Angles(-swing * 0.4 + math.sin(t * 1.9) * 0.04, math.sin(t * 0.8) * 0.22 * (1 - pace), math.sin(walk) * 0.05 * pace)
end

-- Veverka má vlastní pohyby (Ui/Squirrel). Když chvíli stojí, vytáhne žalud a ohryzává ho.
local STRIDE = 7 -- kolik studs je jeden skok cvalu
local SQUIRREL_ACTIONS = { Bite = 0.45, Throw = 0.9 }
local EAT_AFTER, EAT_SECONDS = 2.5, 3.4

function Creatures.SquirrelAction(kind, since, still)
	if kind and since < SQUIRREL_ACTIONS[kind] then
		return kind, since
	end
	local rest = still - EAT_AFTER
	if rest > 0 and rest % (EAT_AFTER + EAT_SECONDS) < EAT_SECONDS then
		return "Eat", rest % (EAT_AFTER + EAT_SECONDS)
	end
	return nil, 0
end

local function animateSquirrel(visual, speed, dt)
	local t = os.clock()
	visual.Gait = (visual.Gait or 0) + (math.clamp(speed / 9, 0, 1) - (visual.Gait or 0)) * (1 - math.exp(-dt * 9))
	visual.Hop += speed * dt / STRIDE
	visual.Still = speed < 1 and (visual.Still or 0) + dt or 0
	local action, u = Creatures.SquirrelAction(visual.Kind, t - visual.ActionStart, visual.Still)
	local joints = Squirrel.Pose(t, visual.Gait, visual.Hop, action, u)
	local base = visual.CFrame * CFrame.new(0, -2.5, 0) * HALF_TURN
	visual.Model.PrimaryPart.CFrame = base
	for _, info in ipairs(visual.Rig.Parts) do
		local joint = joints[info.Joint]
		if joint then
			info.Part.CFrame = base * joint * info.Offset
		end
		if info.Joint == "Nut" then
			info.Part.Transparency = joint and 0 or 1
		end
	end
end

-- Zvířata se stejnou podobou jako peti (assets/source/pets.js) se hýbou stejně jako oni.
local function animatePet(visual, speed, dt)
	local state, t = visual.Pet, os.clock()
	state.Stride += speed * dt / visual.Scale
	state.Pace += (math.clamp(speed / 15, 0, 1) - state.Pace) * (1 - math.exp(-dt * 8))
	state.Rest = speed < 1 and state.Rest + dt or 0
	local progress = (t - visual.ActionStart) / 0.5
	state.T, state.Act = t + visual.Hop, progress < 1 and math.sin(progress * math.pi) or 0
	local base = visual.CFrame * CFrame.new(0, -visual.Low, -state.Act * 1.8 * visual.Scale) * HALF_TURN
	PetModels.Apply(visual.Parts, base, PetModels.Pose(visual.Shape, state), visual.Scale)
end

-- Zesláblé zvíře: kdo to umí, tomu se ukáže nabídka ochočení.
local function offerTame(body)
	local prompt = body:FindFirstChild("TamePrompt")
	if prompt or not body:GetAttribute("Tame") then
		return
	end
	prompt = Instance.new("ProximityPrompt")
	prompt.Name, prompt.ActionText, prompt.ObjectText = "TamePrompt", "Tame", ""
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = Enum.KeyCode.X, Enum.KeyCode.ButtonY
	prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0.8, 14, false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.Enabled = Creatures.Tamer ~= nil and Creatures.Tamer() == true
	prompt.Parent = body
	prompt.Triggered:Connect(function()
		if Creatures.OnTame then
			Creatures.OnTame(body)
		end
	end)
end

-- Pokus o ochočení: nad zvířetem vyskočí srdce, nebo otazník.
function Creatures.Tried(info)
	local place = info.Position or info.Body and info.Body.Parent and info.Body.Position
	if not place or not folder then
		return
	end
	local pin = Instance.new("Attachment")
	pin.Name, pin.Parent = "TamePin", workspace.Terrain
	pin.WorldPosition = place + Vector3.new(0, 3, 0)
	local gui = Theme.New("BillboardGui", { Name = "TameTry", Size = UDim2.fromOffset(90, 90), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 120, Adornee = pin, Parent = pin })
	local label = Theme.Label({ Text = info.Done and "♥" or "?", TextColor3 = info.Done and Color3.fromRGB(255, 110, 140) or Theme.Coin, TextSize = 64, Outline = 4, Center = true, Size = UDim2.fromScale(1, 1), Parent = gui })
	game:GetService("TweenService"):Create(label, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0, -0.5), TextTransparency = 1 }):Play()
	task.delay(1.3, pin.Destroy, pin)
end

local function createBar(body, data)
	local gui, column = Plates.Create(body, 200, 64, SHOW_BAR_DISTANCE)
	gui.StudsOffsetWorldSpace = Vector3.new(0, body.Size.Y / 2 + 0.7, 0)
	Plates.Title(column, "Lv " .. data.Level .. "  " .. data.Name, 20)
	local _, fill, label = Theme.Bar({ LayoutOrder = 2, Size = UDim2.fromOffset(120, 22), Parent = column }, Theme.Sets.Crimson.Main, Theme.Sets.Crimson.Light, 14)
	gui.Parent = body
	return function()
		local hp, most = body:GetAttribute("HP") or 0, body:GetAttribute("MaxHP") or 1
		label.Text = hp .. " / " .. most
		Theme.Fill(fill, hp / most)
	end
end

local function add(body)
	local data = EnemyData[body.Name]
	if not data or visuals[body] then
		return
	end
	local shape = data.Model and data.Model:match("^Pet(%a+)$")
	local model = shape and PetModels.Build(shape) or createModel(data.Model or body.Name, Vector3.new(2, 3, 3), Color3.fromRGB(196, 98, 45))
	for _, item in ipairs(data.Tint and model:GetDescendants() or {}) do
		if item:IsA("BasePart") then
			item.Color = item.Color:Lerp(data.Tint, 0.45)
		end
	end
	if data.Scale and model.PrimaryPart then
		model:ScaleTo(data.Scale)
	end
	model.Parent = folder
	local visual = { Model = model, CFrame = body.CFrame, Hop = 0, ActionStart = -1, Kind = nil, Rig = model.PrimaryPart and Creatures.Rig(model), Hover = data.Hover or 0, Scale = data.Scale or 1 }
	visual.Beast = visual.Rig and CaveBeasts[data.Model]
	visual.Low = body.Size.Y / 2
	if shape then
		visual.Shape, visual.Parts = shape, PetModels.Collect(model, visual.Scale)
		visual.Pet = { Stride = 0, Pace = 0, Rest = 0, Mood = 2 }
		visual.Hop = math.random() * 9
	end
	visual.Squirrel = visual.Rig and visual.Rig.Groups.Rump ~= nil
	visuals[body] = visual
	if data.Guardian then
		-- Boss má pruh nahoře na obrazovce (Ui/Danger), pohyby mu diktuje server.
		body:GetAttributeChangedSignal("Act"):Connect(function()
			visual.Act = { Kind = body:GetAttribute("ActKind"), Seconds = math.max(0.2, body:GetAttribute("ActSeconds") or 0.8), Start = os.clock() }
		end)
	else
		local refresh = createBar(body, data)
		body:GetAttributeChangedSignal("HP"):Connect(refresh)
		refresh()
	end
	-- Lupiči si při práci povídají a kdo něco ukradl, má nad hlavou váček.
	body:GetAttributeChangedSignal("Say"):Connect(function()
		local text = body:GetAttribute("Say")
		local gui = Theme.New("BillboardGui", { Name = "Speech", Size = UDim2.fromOffset(300, 46), StudsOffsetWorldSpace = Vector3.new(0, body.Size.Y / 2 + 4.2, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 90, Adornee = body, Parent = body })
		Theme.Pill({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = gui }, { Text = text, TextSize = 18, Height = 36, Outline = 2, Border = true })
		task.delay(2.6, gui.Destroy, gui)
	end)
	body:GetAttributeChangedSignal("Loot"):Connect(function()
		local gui = Theme.New("BillboardGui", { Name = "Loot", Size = UDim2.fromOffset(64, 64), StudsOffsetWorldSpace = Vector3.new(0, body.Size.Y / 2 + 6.6, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 160, Adornee = body, Parent = body })
		Icons.Model("CoinPouch", { Size = UDim2.fromScale(1, 1), Parent = gui })
	end)
	body:GetAttributeChangedSignal("Tame"):Connect(function()
		offerTame(body)
	end)
	offerTame(body)
	body:GetAttributeChangedSignal("Stunned"):Connect(function()
		ClassFx.Stun(body)
	end)
	for _, kind in ipairs({ "Bite", "Throw" }) do
		body:GetAttributeChangedSignal(kind):Connect(function()
			visual.ActionStart = os.clock()
			visual.Kind = kind
		end)
	end
end

local function remove(body)
	if visuals[body] then
		visuals[body].Model:Destroy()
		visuals[body] = nil
	end
end

-- Pohyb bosse: po dobu varování se napřahuje (záporná síla), pak prudce udeří a vrátí se. Vrací sílu rány a hodu.
function Creatures.ActPower(kind, t, seconds)
	local power
	if t < seconds then
		local ready = math.min(1, t / seconds * 1.6)
		power = -0.55 * ready * ready * (3 - 2 * ready)
	else
		local after = t - seconds
		power = after < 0.1 and -0.55 + 1.55 * after / 0.1 or math.max(0, 1 - (after - 0.1) / 0.45)
	end
	if kind == "Throw" then
		return 0, math.abs(power)
	elseif kind == "Roar" then
		return -math.abs(math.sin(math.min(1, t / seconds) * math.pi)) * 0.7, 0
	end
	return power, 0
end

local function animate(body, visual, dt)
	local before = visual.CFrame
	local blend = 1 - math.exp(-dt * 12)
	visual.CFrame = before:Lerp(body.CFrame, blend)
	local speed = (visual.CFrame.Position - before.Position).Magnitude / math.max(dt, 0.001)

	if visual.Pet then
		animatePet(visual, speed, dt)
		return
	elseif visual.Squirrel then
		animateSquirrel(visual, speed, dt)
		return
	elseif visual.Beast then
		local t = os.clock()
		local pace = math.clamp(speed / 12, 0, 1)
		visual.Pace = (visual.Pace or 0) + (pace - (visual.Pace or 0)) * (1 - math.exp(-dt * 8))
		visual.Hop += speed * dt * 0.9 / math.max(0.5, visual.Scale)
		local progress = (t - visual.ActionStart) / 0.7
		local power = progress < 1 and math.sin(progress ^ 0.7 * math.pi) or 0
		local swing, throw = visual.Kind == "Bite" and power or 0, visual.Kind == "Throw" and power or 0
		if visual.Act then
			swing, throw = Creatures.ActPower(visual.Act.Kind, t - visual.Act.Start, visual.Act.Seconds)
		elseif body:GetAttribute("Resting") then
			swing = 0.28 + math.sin(t * 5) * 0.06 -- vyčerpaně lapá po dechu
		end
		local joints = visual.Beast(t, visual.Hop, visual.Pace, swing, throw)
		local base = visual.CFrame * CFrame.new(0, -visual.Low + visual.Hover, visual.Kind == "Bite" and not visual.Act and -power * 1.5 or 0) * HALF_TURN
		visual.Model.PrimaryPart.CFrame = base
		for _, info in ipairs(visual.Rig.Parts) do
			local joint = joints[info.Joint] or joints.Base or joints.Body
			info.Part.CFrame = base * CFrame.new(joint.Position * visual.Scale) * joint.Rotation * info.Offset
		end
		return
	elseif visual.Rig then
		local t = os.clock()
		local pace = math.clamp(speed / 14, 0, 1)
		visual.Hop += dt * (3 + speed * 0.75)
		local progress = (t - visual.ActionStart) / ACTION_SECONDS
		local swing = progress < 1 and math.sin(progress * math.pi) or 0
		local lift = visual.Hover > 0 and visual.Hover + math.sin(t * 3) * 0.35 or math.abs(math.sin(visual.Hop)) * 0.18 * pace
		local base = visual.CFrame * CFrame.new(0, -2.5 * visual.Scale + lift, -swing * 1.8 * visual.Scale) * HALF_TURN * CFrame.Angles(pace * 0.06 + swing * 0.12, 0, math.sin(visual.Hop) * 0.04 * pace)
		visual.Model.PrimaryPart.CFrame = base
		for _, info in ipairs(visual.Rig.Parts) do
			local group = info.Joint and visual.Rig.Groups[info.Joint]
			if group then
				info.Part.CFrame = base * CFrame.new(group.Pivot) * Creatures.Joint(info.Joint, t, visual.Hop, pace, swing) * CFrame.new(-group.Pivot) * info.Offset
			else
				info.Part.CFrame = base * info.Offset
			end
		end
		return
	end

	-- Skáče podle rychlosti, vestoje jen lehce dýchá.
	local pose
	if speed > 2 then
		visual.Hop += dt * (7 + speed * 0.35)
		local phase = visual.Hop % math.pi
		pose = CFrame.new(0, math.sin(phase) * math.min(1.6, speed * 0.1), 0) * CFrame.Angles(math.cos(phase) * 0.25, 0, 0)
	else
		pose = CFrame.new(0, math.sin(os.clock() * 5) * 0.05, 0)
	end
	local progress = (os.clock() - visual.ActionStart) / ACTION_SECONDS
	if progress < 1 then
		local swing = math.sin(progress * math.pi)
		if visual.Kind == "Bite" then
			pose *= CFrame.new(0, swing * 0.5, -swing * 2.2) * CFrame.Angles(-swing * 0.5, 0, 0)
		else
			pose *= CFrame.Angles(swing * 0.6, 0, 0)
		end
	end
	visual.Model:PivotTo(visual.CFrame * CFrame.new(0, -2.5, 0) * pose * HALF_TURN)
end

-- Žalud letí obloukem z packy na místo dopadu.
function Creatures.Throw(info)
	local model = FruitModels.Has(info.Item) and not getTemplate(info.Item) and FruitModels.Create(info.Item) or createModel(info.Item, Vector3.new(0.9, 1.2, 0.9), Color3.fromRGB(185, 121, 63))
	model:PivotTo(CFrame.new(info.From))
	model.Parent = folder
	table.insert(flying, { Model = model, From = info.From, To = info.To, Duration = info.Duration, Start = os.clock() })
end

function Creatures.Start()
	folder = Instance.new("Folder")
	folder.Name = "CreatureVisuals"
	folder.Parent = workspace
	CollectionService:GetInstanceAddedSignal("Enemy"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Enemy"):Connect(remove)
	for _, body in ipairs(CollectionService:GetTagged("Enemy")) do
		add(body)
	end

	RunService.RenderStepped:Connect(function(dt)
		for body, visual in pairs(visuals) do
			animate(body, visual, dt)
		end
		for index = #flying, 1, -1 do
			local item = flying[index]
			local t = (os.clock() - item.Start) / item.Duration
			if t >= 1 then
				item.Model:Destroy()
				table.remove(flying, index)
			else
				local height = 4 * t * (1 - t) * (2 + item.Duration * 5)
				local position = item.From:Lerp(item.To, t) + Vector3.new(0, height, 0)
				item.Model:PivotTo(CFrame.new(position) * CFrame.Angles(t * 14, t * 5, 0))
			end
		end
	end)
end

return Creatures
