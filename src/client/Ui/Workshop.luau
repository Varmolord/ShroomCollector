-- Rozdělaná práce obchodníků: kus kovu, který Bram ková, kalí a nese na místo, věci od Nettie a Mabel a Finnovy ryby.
-- Co se vyrábí a od kdy, říká server na modelu Wares (Work, WorkAt, Slot), všechno ostatní se tu jen dopočítá.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Forging = require(Modules:WaitForChild("Forging"))
local Wares = require(Modules:WaitForChild("Wares"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Workshop = {}

local FAR = 110
local HOT, WARM = Color3.fromRGB(255, 214, 120), Color3.fromRGB(255, 96, 32)
local IRON = Color3.fromRGB(92, 96, 106)

local stands = {} -- [obchodník] = { Model, House, Home, … }

-- Kolikátá vteřina práce právě běží a kam hotový kus přijde.
function Workshop.Time(id)
	local stand = stands[id]
	local from = stand and stand.Model:GetAttribute("WorkAt")
	if not from then
		return nil
	end
	return math.clamp(workspace:GetServerTimeNow() - from, 0, Wares.Shops[id].Every - 0.01), stand.Seat
end

local function drop(stand)
	if stand.Ware then
		stand.Ware:Destroy()
	end
	stand.Ware, stand.Parts, stand.Look, stand.Scale = nil, nil, nil, nil
end

-- Připraví model kolem počátku a zapamatuje si, kde který díl má být.
local function prepare(stand, id, look)
	drop(stand)
	local model = Wares.Build(look) or Instance.new("Model")
	stand.Size = Wares.Place(model, CFrame.new(), Wares.SizeOf(id, look))
	stand.Parts, stand.Look, stand.Ware = {}, look, model
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			item.CastShadow = false
			table.insert(stand.Parts, { Part = item, Offset = item.CFrame, Size = item.Size, Color = item.Color, Material = item.Material, Clear = item.Transparency })
		elseif item:IsA("ParticleEmitter") or item:IsA("Light") then
			item:Destroy()
		end
	end
	if id == "Bram" then
		local ingot = Instance.new("Part")
		ingot.Name, ingot.Size, ingot.Color = "Ingot", Vector3.new(0.5, 1.1, 0.4), IRON
		ingot.Anchored, ingot.CanCollide, ingot.CanTouch, ingot.CanQuery, ingot.CastShadow = true, false, false, false, false
		ingot.Parent = model
		stand.Ingot = ingot
	end
	model.Name = "Making"
	model.Parent = workspace
end

local function heat(item, color, material, glow)
	if glow > 0.02 then
		item.Color = color:Lerp(WARM:Lerp(HOT, glow), math.min(1, glow * 1.5))
		item.Material = glow > 0.35 and Enum.Material.Neon or material
	elseif item.Color ~= color then
		item.Color, item.Material = color, material
	end
end

-- at = kde věc je, scale = jak je velká, glow = jak žhne, shape = ještě ingot?
local function draw(stand, at, scale, glow, shape)
	local raw = shape and shape.Ingot
	for _, info in ipairs(stand.Parts) do
		local item = info.Part
		item.Transparency = (raw or not at) and 1 or info.Clear
		if at and not raw then
			if stand.Scale ~= scale then
				item.Size = info.Size * math.max(0.02, scale)
			end
			item.CFrame = at * (CFrame.new(info.Offset.Position * scale) * info.Offset.Rotation)
			heat(item, info.Color, info.Material, glow)
		end
	end
	stand.Scale = at and not raw and scale or stand.Scale
	if stand.Ingot then
		stand.Ingot.Transparency = raw and at and 0 or 1
		if raw and at then
			stand.Ingot.Size = Vector3.new(0.5, 1.1 * shape.Long, 0.4)
			stand.Ingot.CFrame = at
			heat(stand.Ingot, IRON, Enum.Material.SmoothPlastic, glow)
		end
	end
end

-- Pára ze sudu a světlo výhně.
local function dress(stand)
	local function spot(name, at)
		local item = Instance.new("Part")
		item.Name, item.Size, item.CFrame, item.Transparency = name, Vector3.new(0.6, 0.2, 0.6), stand.Home * CFrame.new(at), 1
		item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
		item.Parent = workspace
		return item
	end
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color, steam.Rate, steam.Enabled = ColorSequence.new(Color3.fromRGB(240, 246, 250)), 0, false
	steam.Lifetime, steam.Speed, steam.SpreadAngle = NumberRange.new(0.9, 1.8), NumberRange.new(3, 6), Vector2.new(22, 22)
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 3.2) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	steam.Parent = spot("Steam", Forging.Barrel + Vector3.new(0, 0.4, 0))
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(255, 140, 60), 14, 1, false
	light.Parent = spot("Glow", Forging.Fire + Vector3.new(0, 0.5, 0.6))
	stand.Steam, stand.Light = steam, light
end

local function update(id, stand, camera)
	local look, t = stand.Model:GetAttribute("Work"), Workshop.Time(id)
	if not look or not t or (stand.Home.Position - camera).Magnitude > FAR then
		if stand.Ware then
			drop(stand)
		end
		return
	end
	if stand.Look ~= look or stand.Ware and not stand.Ware.Parent then
		prepare(stand, id, look)
	end
	local slot = stand.Model:GetAttribute("Slot") or 1
	if stand.SeatOf ~= look .. slot then
		stand.SeatOf, stand.Seat = look .. slot, Wares.Seat(id, slot, look, stand.Size, stand.House, stand.Home)
	end
	local seat = stand.Seat
	local before = stand.Before and stand.Before <= t and stand.Before or t
	stand.Before = t
	local function passed(moment)
		return before < moment and t >= moment
	end
	if id == "Bram" then
		if not stand.Light then
			dress(stand)
		end
		local at, shape = Forging.Ware(t, seat), Forging.Shape(t)
		draw(stand, at and stand.Home * at, shape.Grow, Forging.Glow(t), shape)
		local phase, since = Forging.Phase(t)
		stand.Light.Brightness = (phase == "Heat" and 2.6 or 1) + math.sin(t * 11) * 0.25
		if Forging.Blows(t) > Forging.Blows(before) then
			Sounds.At("MagnusIdle", stand.Home.Position + Forging.Anvil, 1 + math.random() * 0.2, 0.5)
		end
		if phase == "Quench" and passed(t - since + 1) then
			stand.Steam:Emit(26)
			Sounds.At("BossSplash", stand.Steam.Parent.CFrame.Position, 1.8, 0.5)
		end
	else
		if id == "Finn" and t < Forging.Bring.Finn.Show then
			for cast = 0, 2 do
				for _, beat in ipairs({ { 1.9, 1.7, 0.4 }, { 8.8, 1.6, 0.5 }, { 11.2, 1.35, 0.7 }, { 13.05, 1, 0.8 } }) do
					if passed(cast * 17 + beat[1]) then
						Sounds.At(beat[1] > 13 and "PorciniPlop" or "BossSplash", stand.Home.Position, beat[2], beat[3])
					end
				end
			end
		end
		local at, scale = Forging.Parcel(id, t, seat)
		draw(stand, at and stand.Home * at, scale, 0)
		if passed(Forging.Bring[id].Show + 0.1) then
			Sounds.At("PackNew", stand.Home.Position, 1.2, 0.6)
		end
	end
	if passed(Wares.Shops[id].Done - 0.3) then
		Sounds.At("PorciniPlop", (stand.Home * seat.At).Position, id == "Bram" and 0.8 or 1.1, 0.7)
	end
end

function Workshop.Start()
	local function add(model)
		local id, house, home = model:GetAttribute("Shop"), model:GetAttribute("House"), model:GetAttribute("Home")
		if id and house and home and Wares.Shops[id] then
			stands[id] = { Model = model, House = house, Home = home }
		end
	end
	CollectionService:GetInstanceAddedSignal("Wares"):Connect(add)
	for _, model in ipairs(CollectionService:GetTagged("Wares")) do
		add(model)
	end
	CollectionService:GetInstanceRemovedSignal("Wares"):Connect(function(model)
		for id, stand in pairs(stands) do
			if stand.Model == model then
				drop(stand)
				stands[id] = nil
			end
		end
	end)
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera.CFrame.Position
		for id, stand in pairs(stands) do
			update(id, stand, camera)
		end
	end)
end

Workshop.Stands, Workshop.Update = stands, update

return Workshop
