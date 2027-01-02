-- Peti ve světě: běhají nebo létají za svým hráčem, útočí, nechají se hladit a jí. Server posílá jen, kdo je venku a co zrovna udělal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local PetModels = require(Modules:WaitForChild("PetModels"))
local Pets = require(Modules:WaitForChild("Pets"))
local Tack = require(Modules:WaitForChild("Tack"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Squirrel = require(script.Parent:WaitForChild("Squirrel"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local PetView = {}

local v, rgb = Vector3.new, Color3.fromRGB
local SEE, FAR = 170, 55 -- dál než FAR od hráče se pet objeví rovnou u něj
local ACT, FLY = 0.62, 0.35
local JOY, EAT = 1.5, 1.9
local REST = 1.1 -- jak dlouho musí pet stát, než se ukáže nabídka
local HALF_TURN = CFrame.Angles(0, math.pi, 0) -- modely jsou čelem k +Z
local VOICES = { Squirrel = { "Squirrel", 1.4 } }

-- Co z fantasy petů padá a svítí: { barvy, kolik za vteřinu, velikost, rychlost, jak dlouho, tíha }.
local AIR = {
	FrostWolf = { rgb(232, 250, 255), rgb(140, 210, 250), 9, 0.3, 1.4, 1.6, 1.5 },
	Dragon = { rgb(255, 214, 120), rgb(255, 92, 36), 8, 0.28, 2, 1.1, -3 },
	Phoenix = { rgb(255, 226, 130), rgb(255, 84, 30), 16, 0.36, 2, 1.2, -3 },
	Nightmare = { rgb(255, 206, 110), rgb(255, 70, 20), 12, 0.34, 2, 1, -4 },
	Stag = { rgb(255, 255, 255), rgb(150, 180, 255), 9, 0.26, 1, 2, -0.6 },
	Griffin = { rgb(255, 244, 210), rgb(255, 212, 130), 4, 0.24, 1, 1.6, 0.5 },
	Mossback = { rgb(214, 255, 176), rgb(130, 214, 120), 5, 0.24, 1, 2, -0.5 },
}
-- Střely: { barva, velikost, zvuk, výška }.
local SHOTS = {
	Fire = { rgb(255, 140, 50), 1.1, 1.6 }, Ice = { rgb(170, 230, 255), 0.8, 2 }, Star = { rgb(214, 226, 255), 0.7, 2.2 }, Spore = { rgb(170, 230, 120), 0.9, 1.3 },
}

PetView.OnOpen = nil -- majitel přišel ke svému petovi: funkce(uid)
PetView.OnPat = nil -- hráč hladí cizího peta: funkce(hráč, uid)

local folder = nil
local out = {} -- [uid hráče:uid peta] = pet ve světě
local shots = {}
local params = RaycastParams.new()

-- Atribut na hráči "uid:druh:level:rarita:nálada:výstroj,…" rozebere na seznam.
function PetView.Parse(text)
	local list = {}
	for entry in string.gmatch(text or "", "[^,]+") do
		local info = string.split(entry, ":")
		if Pets.List[info[2]] and tonumber(info[3]) then
			local tack = {}
			for name in string.gmatch(info[6] or "", "[^+]+") do
				table.insert(tack, name)
			end
			table.insert(list, { Uid = info[1], Kind = info[2], Level = tonumber(info[3]), Rarity = tonumber(info[4]) or 1, Mood = tonumber(info[5]) or 2, Tack = tack, TackText = info[6] or "" })
		end
	end
	return list
end

-- Kde má pet být vůči hráči. index = kolikátý pet, big = jak dlouhé zvíře je.
function PetView.Spot(root, index, flies, big)
	local side = index == 1 and 1 or -1
	local away = (flies and 2.8 or 3.2) + (big or 0) * 0.35
	return root * v(side * away, 0, flies and 2.2 or 2.6)
end

local function air(kind, root)
	local info = AIR[kind]
	if not info then
		return
	end
	local item = Instance.new("ParticleEmitter")
	item.Name = "PetAir"
	item.Color = ColorSequence.new(info[1], info[2])
	item.Rate, item.Size = info[3], NumberSequence.new({ NumberSequenceKeypoint.new(0, info[4]), NumberSequenceKeypoint.new(1, 0) })
	item.Speed, item.Lifetime = NumberRange.new(info[5] * 0.4, info[5]), NumberRange.new(info[6] * 0.6, info[6])
	item.Acceleration, item.SpreadAngle = v(0, -info[7], 0), Vector2.new(180, 180)
	item.LightEmission, item.Rotation = 0.8, NumberRange.new(0, 360)
	item.Parent = root
end

local function create(player, info, index)
	local data = Pets.List[info.Kind]
	local model = PetModels.Build(info.Kind, info.Tack)
	local pet = { Player = player, Uid = info.Uid, Kind = info.Kind, Level = info.Level, TackText = info.TackText, Mood = info.Mood, Index = index, Model = model, Stride = 0, Pace = 0, Rest = 0, ActAt = -10, JoyAt = -10, EatAt = -10, Seed = math.random() * 9, State = {} }
	pet.Scale = Pets.ScaleOf(info.Kind, info.Level)
	pet.Size = PetModels.Size(info.Kind) * pet.Scale
	pet.Parts = PetModels.Collect(model, pet.Scale)
	for _, item in ipairs(pet.Parts) do
		item.Part.CastShadow = pet.Size.Y > 3
	end
	-- Neviditelný střed: nese světlo, částečky, jmenovku a nabídku.
	local heart = Instance.new("Part")
	heart.Name = "Heart"
	heart.Size, heart.Transparency = v(pet.Size.X * 0.6, pet.Size.Y * 0.5, pet.Size.Z * 0.5), 1
	heart.Anchored, heart.CanCollide, heart.CanQuery, heart.CanTouch, heart.CastShadow = true, false, false, false, false
	heart.Parent = model
	pet.Heart = heart
	if data.Light then
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = data.Light, 1.3, data.Color:Lerp(Color3.new(1, 1, 1), 0.5)
		light.Parent = heart
	end
	air(info.Kind, heart)
	local mine = player == Players.LocalPlayer
	if not mine then
		local gui, column = Plates.Create(heart, 180, 30, 34)
		gui.StudsOffsetWorldSpace = v(0, pet.Size.Y * 0.6 + 0.8, 0)
		local title = Plates.Title(column, Pets.Name(info), 16)
		if title then
			title.TextColor3 = Theme.Rarity[Equipment.Rarities[info.Rarity].Name].Light
		end
		gui.Parent = heart
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PetPrompt"
	prompt.ActionText = mine and Pets.Name(info) or "Pet"
	prompt.ObjectText, prompt.HoldDuration, prompt.RequiresLineOfSight = "", 0, false
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = Enum.KeyCode.X, Enum.KeyCode.ButtonY -- F patří obchodníkům a sbírání
	prompt.MaxActivationDistance = 5 + pet.Size.Z * 0.5
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.Enabled = false
	prompt.Parent = heart
	prompt.Triggered:Connect(function()
		if mine and PetView.OnOpen then
			PetView.OnOpen(info.Uid)
		elseif not mine and PetView.OnPat then
			PetView.OnPat(player, info.Uid)
		end
	end)
	pet.Prompt = prompt
	model.Parent = folder
	return pet
end

local function sync()
	local seen, camera = {}, workspace.CurrentCamera.CFrame.Position
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - camera).Magnitude < SEE then
			for index, info in ipairs(PetView.Parse(player:GetAttribute("Pets"))) do
				local key = player.UserId .. ":" .. info.Uid
				local pet = out[key]
				seen[key] = true
				if pet and (pet.Level ~= info.Level or pet.TackText ~= info.TackText) then
					local position, facing = pet.Position, pet.Facing
					pet.Model:Destroy()
					pet = create(player, info, index)
					pet.Position, pet.Facing = position, facing
				elseif not pet then
					pet = create(player, info, index)
				end
				out[key] = pet
				pet.Index, pet.Mood = index, info.Mood
			end
		end
	end
	for key, pet in pairs(out) do
		if not seen[key] then
			pet.Model:Destroy()
			out[key] = nil
		end
	end
end

-- Kolik z akce už uběhlo, 0 až 1 (1 = skončila).
local function progress(start, seconds)
	return math.clamp((os.clock() - start) / seconds, 0, 1)
end

-- Výpad na cíl: pet doskočí k nepříteli a zase zpátky. Vrací, o kolik je posunutý.
function PetView.Leap(from, to, t, size, swoop)
	local flat = v(to.X - from.X, 0, to.Z - from.Z)
	local way = flat.Magnitude > 0.1 and flat.Unit or v(0, 0, -1)
	local reach = math.max(0, flat.Magnitude - size * 0.5 - 1)
	local go = t < 0.45 and (t / 0.45) ^ 1.6 or 1 - ((t - 0.45) / 0.55) ^ 1.4
	local arc = math.sin(math.min(1, t / 0.9) * math.pi)
	return way * reach * go + v(0, swoop and (to.Y - from.Y) * go or arc * math.min(3, 0.8 + reach * 0.12), 0)
end

local function move(pet, dt)
	local root = pet.Player.Character and pet.Player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local data = Pets.List[pet.Kind]
	local flies = data.Fly
	local goal = PetView.Spot(root.CFrame, pet.Index, flies, pet.Size.Z)
	local floor = root.Position.Y - 3
	local eating, joy = progress(pet.EatAt, EAT), progress(pet.JoyAt, JOY)
	if flies then
		goal = v(goal.X, floor + flies + math.sin(os.clock() * 2 + pet.Seed) * 0.35 - ((joy < 1 or eating < 1) and flies * 0.55 or 0), goal.Z)
	else
		local hit = workspace:Raycast(v(goal.X, root.Position.Y + 4, goal.Z), v(0, -14, 0), params)
		goal = v(goal.X, hit and hit.Position.Y or floor, goal.Z)
	end
	if not pet.Position or (pet.Position - goal).Magnitude > FAR then
		pet.Position, pet.Facing = goal, root.CFrame.LookVector
	end
	local before = pet.Position
	local offset = goal - before
	local flat = v(offset.X, 0, offset.Z)
	-- Dokud je u svého místa, stojí a neotáčí se s každým pohybem hráče.
	pet.Chasing = flat.Magnitude > (pet.Chasing and 0.6 or 3.2 + pet.Size.Z * 0.2)
	local step = pet.Chasing and flat * (1 - math.exp(-dt * 5)) or Vector3.zero
	pet.Position = v(before.X + step.X, before.Y + offset.Y * (1 - math.exp(-dt * 10)), before.Z + step.Z)
	local speed = step.Magnitude / math.max(dt, 0.001)
	pet.Stride += step.Magnitude / pet.Scale
	pet.Pace += (math.clamp(speed / 15, 0, 1) - pet.Pace) * (1 - math.exp(-dt * 8))
	pet.Rest = speed < 1 and pet.Rest + dt or 0

	-- Hráč sedí v sedle: kůň je přesně pod ním a běží tak rychle, jak se hráč hýbe.
	local ridden = pet.Player:GetAttribute("Ride") == pet.Uid
	if ridden then
		local under = v(root.Position.X, root.Position.Y - 3 - Tack.Lift(pet.Scale), root.Position.Z)
		local way = v(under.X - before.X, 0, under.Z - before.Z)
		pet.Stride += (way.Magnitude < 12 and way.Magnitude or 0) / pet.Scale
		speed = way.Magnitude / math.max(dt, 0.001)
		pet.Pace += (math.clamp(speed / 38, 0, 1) - pet.Pace) * (1 - math.exp(-dt * 8))
		pet.Position, pet.Rest = under - root.CFrame.LookVector * 0.35 * pet.Scale, speed < 1 and pet.Rest + dt or 0
		pet.Facing = v(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	end

	local since = progress(pet.ActAt, ACT)
	local look = ridden and pet.Facing or speed > 1.5 and flat or pet.Facing
	if not ridden and since < 1 and pet.LookAt then
		look = v(pet.LookAt.X - before.X, 0, pet.LookAt.Z - before.Z)
	elseif not ridden and (joy < 1 or eating < 1) and pet.Friend then
		local friend = pet.Friend.Character and pet.Friend.Character:FindFirstChild("HumanoidRootPart")
		look = friend and v(friend.Position.X - before.X, 0, friend.Position.Z - before.Z) or look
	end
	if look.Magnitude > 0.05 then
		local mixed = pet.Facing:Lerp(look.Unit, 1 - math.exp(-dt * 8))
		pet.Facing = mixed.Magnitude > 0.05 and v(mixed.X, 0, mixed.Z).Unit or look.Unit
	end

	local act = since < 1 and math.sin(since * math.pi) or 0
	local place = pet.Position
	if not ridden and since < 1 and pet.LookAt and (data.Attack == "Bite" or data.Attack == "Swoop") then
		place += PetView.Leap(pet.Position, pet.LookAt, since, pet.Size.Z, data.Attack == "Swoop")
	end
	local base = CFrame.lookAt(place, place + pet.Facing) * HALF_TURN
	local state = pet.State
	state.T, state.Stride, state.Pace, state.Rest = os.clock() + pet.Seed, pet.Stride, math.max(pet.Pace, act * 0.7), pet.Rest
	state.Act, state.Joy, state.Eat, state.Mood, state.Fly = act, joy < 1 and joy or 0, eating < 1 and eating or 0, pet.Mood, flies ~= nil
	local joints
	if pet.Kind == "Squirrel" then
		local action, at = nil, 0
		if since < 1 then
			action, at = "Bite", since * 0.45
		elseif eating < 1 then
			action, at = "Eat", eating * EAT
		end
		joints = Squirrel.Pose(state.T, state.Pace, pet.Stride / 7, action, at)
	else
		joints = PetModels.Pose(pet.Kind, state)
	end
	PetModels.Apply(pet.Parts, base, joints, pet.Scale)
	pet.Heart.CFrame = base * CFrame.new(0, pet.Size.Y * 0.5, 0)
	pet.Prompt.Enabled = not ridden and pet.Rest > REST and joy >= 1 and eating >= 1 and since >= 1
end

-- Nad petem vyletí srdíčka nebo drobky.
local function burst(pet, color, count, text)
	local gui = Theme.New("BillboardGui", { Name = "PetLove", Size = UDim2.fromOffset(160, 110), StudsOffsetWorldSpace = v(0, pet.Size.Y * 0.5 + 1, 0), LightInfluence = 0, MaxDistance = 90, Adornee = pet.Heart, Parent = pet.Heart })
	local TweenService = game:GetService("TweenService")
	for index = 1, count do
		local label = Theme.Label({ Name = "Bit" .. index, Text = text, TextColor3 = color, TextSize = 22 + index % 3 * 6, Outline = 2, Center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + (index - (count + 1) / 2) * 0.16, 0.9), Size = UDim2.fromOffset(40, 40), Parent = gui })
		TweenService:Create(label, TweenInfo.new(1 + index % 3 * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5 + (index - (count + 1) / 2) * 0.22, 0.12 + index % 2 * 0.15), TextTransparency = 1 }):Play()
	end
	task.delay(1.6, gui.Destroy, gui)
end

-- Někdo peta pohladil nebo nakrmil. info = { Owner, Uid, By, Kind = Pat nebo Eat, Item }.
function PetView.Love(info)
	local pet = info.Owner and out[info.Owner.UserId .. ":" .. info.Uid]
	if not pet or not pet.Position then
		return
	end
	pet.Friend = info.By
	if info.Kind == "Eat" then
		pet.EatAt = os.clock()
		Sounds.At("PorciniMmm", pet.Position, 1.7)
		task.delay(EAT * 0.8, function()
			if pet.Heart.Parent then
				burst(pet, rgb(255, 120, 150), 3, "♥")
			end
		end)
	else
		pet.JoyAt = os.clock()
		Sounds.At("VoiceBubble", pet.Position, 1.8)
		burst(pet, rgb(255, 120, 150), 5, "♥")
	end
end

-- Pet pomohl: přiskočí k nepříteli, vystřelí, nebo jen přinese věc.
function PetView.Help(info)
	local pet = out[info.By.UserId .. ":" .. info.Uid]
	if not pet or not pet.Position then
		return
	end
	pet.ActAt, pet.LookAt = os.clock(), info.To
	local voice = VOICES[pet.Kind]
	if voice and not info.To then
		Sounds.At(voice[1], pet.Position, voice[2])
	end
	local shot = info.To and SHOTS[Pets.List[pet.Kind].Attack]
	if shot then
		Sounds.At("BossThrow", pet.Position, shot[3])
		local ball = Instance.new("Part")
		ball.Shape, ball.Size = Enum.PartType.Ball, v(1, 1, 1) * shot[2]
		ball.Color, ball.Material = shot[1], Enum.Material.Neon
		ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = true, false, false, false, false
		ball.Position = pet.Position + v(0, pet.Size.Y * 0.7, 0) + pet.Facing * pet.Size.Z * 0.4
		local trail = Instance.new("ParticleEmitter")
		trail.Color = ColorSequence.new(shot[1]:Lerp(Color3.new(1, 1, 1), 0.4), shot[1])
		trail.Rate, trail.Size = 60, NumberSequence.new({ NumberSequenceKeypoint.new(0, shot[2] * 0.8), NumberSequenceKeypoint.new(1, 0) })
		trail.Speed, trail.Lifetime, trail.LightEmission = NumberRange.new(0, 1), NumberRange.new(0.2, 0.4), 0.9
		trail.Parent = ball
		ball.Parent = folder
		table.insert(shots, { Part = ball, From = ball.Position, To = info.To, Start = os.clock() })
	elseif info.To then
		Sounds.At("VoiceBubble", pet.Position, 1.3)
	end
end

-- Kde právě stojí můj pet, nil když není venku.
function PetView.Where(uid)
	local player = Players.LocalPlayer
	local pet = player and out[player.UserId .. ":" .. uid]
	return pet and pet.Position
end

function PetView.Start()
	folder = Instance.new("Folder")
	folder.Name = "Pets"
	folder.Parent = workspace
	params.FilterType = Enum.RaycastFilterType.Exclude
	RunService.RenderStepped:Connect(function(dt)
		for _, pet in pairs(out) do
			move(pet, dt)
		end
		for index = #shots, 1, -1 do
			local shot = shots[index]
			local t = (os.clock() - shot.Start) / FLY
			if t >= 1 then
				shot.Part:Destroy()
				table.remove(shots, index)
			else
				shot.Part.Position = shot.From:Lerp(shot.To, t) + v(0, math.sin(t * math.pi) * 1.5, 0)
			end
		end
	end)
	task.spawn(function()
		while true do
			-- Pod petem se nehledá zem na postavách ani na jiných petech.
			local skip = { folder }
			for _, player in ipairs(Players:GetPlayers()) do
				if player.Character then
					table.insert(skip, player.Character)
				end
			end
			params.FilterDescendantsInstances = skip
			sync()
			task.wait(0.4)
		end
	end)
end

return PetView
