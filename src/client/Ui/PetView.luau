-- Peti ve světě: běhají nebo létají za svým hráčem, pomáhají a svítí. Server posílá jen, kdo je venku.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local PetModels = require(Modules:WaitForChild("PetModels"))
local Pets = require(Modules:WaitForChild("Pets"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local PetView = {}

local v = Vector3.new
local SEE, FAR = 170, 55 -- dál než FAR od hráče se pet objeví rovnou u něj
local SCALE = 0.82
local ACT, FLY = 0.6, 0.35
local VOICES = { Squirrel = { "Squirrel", 1.4 } }

local folder = nil
local out = {} -- [uid hráče:uid peta] = pet ve světě
local shots = {}
local params = RaycastParams.new()

-- Atribut na hráči "uid:druh:level,…" rozebere na seznam.
function PetView.Parse(text)
	local list = {}
	for uid, kind, level, skin in string.gmatch(text or "", "([^:,]+):([^:,]+):(%d+):?([^:,]*)") do
		if Pets.List[kind] then
			table.insert(list, { Uid = uid, Kind = kind, Level = tonumber(level), Skin = skin ~= "" and skin or nil })
		end
	end
	return list
end

-- Kde má pet být vůči hráči. index = kolikátý pet.
function PetView.Spot(root, index, flies)
	local side = index == 1 and 1 or -1
	return root * v(side * (flies and 2.8 or 3.4), 0, flies and 2.2 or 3)
end

local function create(player, info, index)
	local model = PetModels.Build(info.Kind, info.Skin)
	local pet = { Player = player, Kind = info.Kind, Index = index, Model = model, Parts = {}, Stride = 0, Pace = 0, ActAt = -10, Seed = math.random() * 9 }
	-- S levelem kousek povyroste.
	pet.Scale = SCALE * (1 + 0.25 * (info.Level - 1) / (Pets.MaxLevel - 1))
	for _, item in ipairs(model:GetChildren()) do
		item.Size *= pet.Scale
		item.CastShadow = false
		table.insert(pet.Parts, { Part = item, Joint = item:GetAttribute("Joint"), Offset = item.CFrame })
	end
	local data = Pets.List[info.Kind]
	if data.Light then
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = data.Light, 1.3, data.Color:Lerp(Color3.new(1, 1, 1), 0.5)
		light.Parent = pet.Parts[1].Part
	end
	if player ~= Players.LocalPlayer then
		local gui, column = Plates.Create(pet.Parts[1].Part, 160, 30, 34)
		gui.StudsOffsetWorldSpace = v(0, 2.8, 0)
		Plates.Title(column, Pets.Name(info), 16)
		gui.Parent = pet.Parts[1].Part
	end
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
				seen[key] = true
				if out[key] and out[key].Level ~= info.Level then
					out[key].Model:Destroy()
					out[key] = nil
				end
				if not out[key] then
					out[key] = create(player, info, index)
					out[key].Level = info.Level
				end
				out[key].Index = index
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

local function move(pet, dt)
	local root = pet.Player.Character and pet.Player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local flies = Pets.List[pet.Kind].Fly
	local goal = PetView.Spot(root.CFrame, pet.Index, flies)
	local floor = root.Position.Y - 3
	if flies then
		goal = v(goal.X, floor + flies + math.sin(os.clock() * 2 + pet.Seed) * 0.35, goal.Z)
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
	-- Kousek za cílem se zastaví, ať pořád nepřešlapuje.
	local rate = 1 - math.exp(-dt * (flat.Magnitude > 1.2 and 5 or 2))
	local step = flat * rate
	pet.Position = v(before.X + step.X, before.Y + offset.Y * (1 - math.exp(-dt * 10)), before.Z + step.Z)
	local speed = step.Magnitude / math.max(dt, 0.001)
	pet.Stride += step.Magnitude
	pet.Pace += (math.clamp(speed / 9, 0, 1) - pet.Pace) * (1 - math.exp(-dt * 8))
	local look = pet.LookAt and os.clock() < pet.ActAt + ACT and v(pet.LookAt.X - before.X, 0, pet.LookAt.Z - before.Z) or speed > 1.5 and flat or v(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude > 0.05 then
		local mixed = pet.Facing:Lerp(look.Unit, 1 - math.exp(-dt * 8))
		pet.Facing = mixed.Magnitude > 0.05 and v(mixed.X, 0, mixed.Z).Unit or look.Unit
	end
	local since = os.clock() - pet.ActAt
	local act = since < ACT and math.sin(since / ACT * math.pi) or 0
	local base = CFrame.lookAt(pet.Position, pet.Position + pet.Facing) * CFrame.new(0, (not flies) and act * 1.1 or 0, 0)
	local poses, t = {}, os.clock() + pet.Seed
	for _, info in ipairs(pet.Parts) do
		poses[info.Joint] = poses[info.Joint] or PetModels.Pose(info.Joint, flies ~= nil, t, pet.Stride, pet.Pace, act)
		local place = poses[info.Joint] * info.Offset
		info.Part.CFrame = base * CFrame.new(place.Position * pet.Scale) * place.Rotation
	end
end

-- Pet pomohl: poskočí, případně vystřelí pavučinu nebo oheň.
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
	if info.To then
		local fire = pet.Kind == "Dragonling"
		Sounds.At(fire and "BossThrow" or "VoiceBubble", pet.Position, 1.6)
		local ball = Instance.new("Part")
		ball.Shape, ball.Size = Enum.PartType.Ball, v(1, 1, 1) * (fire and 1.1 or 0.8)
		ball.Color, ball.Material = fire and Color3.fromRGB(255, 140, 50) or Color3.fromRGB(240, 246, 240), fire and Enum.Material.Neon or Enum.Material.SmoothPlastic
		ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = true, false, false, false, false
		ball.Position = pet.Position + v(0, 1.6, 0)
		ball.Parent = folder
		table.insert(shots, { Part = ball, From = ball.Position, To = info.To, Start = os.clock() })
	end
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
