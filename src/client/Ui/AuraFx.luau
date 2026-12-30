-- Drobnosti létající kolem hub a kolem hráčů, na které houba zapůsobila.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Auras = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Auras"))

local AuraFx = {}

local SEE_DISTANCE = 60
local MAX_SWARMS = 16 -- víc hub najednou by zbytečně zatěžovalo telefony
local PLAYER_SCALE = 0.75

local v = Vector3.new
local swarms = {} -- [houba nebo hráč] = roj
local folder = nil

local function createItem(aura, index)
	local color = aura.Colors and aura.Colors[(index - 1) % #aura.Colors + 1]
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local source = aura.Item ~= "Ball" and icons and icons:FindFirstChild(aura.Item)
	local parts = {}
	if source then
		for _, template in ipairs(source:GetChildren()) do
			if template:IsA("BasePart") then
				local part = template:Clone()
				if color then
					part.Color = color
				end
				table.insert(parts, { Part = part, Offset = template.CFrame, Size = template.Size, Joint = template:GetAttribute("Joint") })
			end
		end
	else
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Color = color or Color3.new(1, 1, 1)
		ball.Material = aura.Glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
		table.insert(parts, { Part = ball, Offset = CFrame.new(), Size = v(1, 1, 1) })
	end
	for _, info in ipairs(parts) do
		info.Part.Anchored, info.Part.CanCollide, info.Part.CanQuery, info.Part.CanTouch, info.Part.CastShadow = true, false, false, false, false
		info.Part.Parent = folder
	end
	return parts
end

local function create(key, id, count, scale)
	local aura = Auras.List[id]
	local items = {}
	for index = 1, count do
		items[index] = createItem(aura, index)
	end
	swarms[key] = { Id = id, Aura = aura, Items = items, Seed = math.random() * 40, Scale = scale }
	return swarms[key]
end

local function remove(key)
	for _, parts in ipairs(swarms[key].Items) do
		for _, info in ipairs(parts) do
			info.Part:Destroy()
		end
	end
	if swarms[key].Light then
		swarms[key].Light:Destroy()
	end
	swarms[key] = nil
end

local function update(swarm, base, radius, height, now)
	local aura = swarm.Aura
	local t = now + swarm.Seed
	for index, parts in ipairs(swarm.Items) do
		local offset, yaw, visible = Auras.Path(aura.Motion, index, #swarm.Items, t, radius, height)
		local size = aura.Size * swarm.Scale * math.max(visible, 0.02)
		-- Srdíčka a hvězdy se pohupují, včely a motýli letí dopředu.
		local place = CFrame.new(base + offset) * CFrame.Angles(0, yaw, math.sin(t * 2 + index) * 0.25)
		for _, info in ipairs(parts) do
			local pose = info.Offset
			if info.Joint == "WingL" or info.Joint == "WingR" then
				pose = CFrame.Angles(0, 0, math.sin(t * 26 + index) * 0.6 * (info.Joint == "WingR" and 1 or -1)) * pose
			end
			info.Part.Size = info.Size * size
			info.Part.CFrame = place * CFrame.new(pose.Position * size) * pose.Rotation
		end
	end
end

local function refresh()
	local camera = workspace.CurrentCamera.CFrame.Position
	local found = {}
	for _, model in ipairs(CollectionService:GetTagged("Mushroom")) do
		local area = model:FindFirstChild("Area")
		if area and Auras.List[model:GetAttribute("MushroomId")] and not model:GetAttribute("Gone") then
			local distance = (area.Position - camera).Magnitude
			if distance < SEE_DISTANCE then
				table.insert(found, { Model = model, Area = area, Distance = distance })
			end
		end
	end
	table.sort(found, function(a, b)
		return a.Distance < b.Distance
	end)
	local keep = {}
	for index = 1, math.min(#found, MAX_SWARMS) do
		local model = found[index].Model
		local id = model:GetAttribute("MushroomId")
		keep[model] = true
		local size = found[index].Area.Size
		local swarm = swarms[model] or create(model, id, Auras.List[id].Count, math.clamp(size.Y / 5, 0.7, 2.2))
		swarm.Base = found[index].Area.Position - v(0, size.Y / 2, 0)
		swarm.Radius, swarm.Height = math.max(1.4, size.X * 0.62), size.Y
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local id = player:GetAttribute("Aura")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if id and Auras.List[id] and root and (root.Position - camera).Magnitude < SEE_DISTANCE then
			if swarms[player] and swarms[player].Id ~= id then
				remove(player)
			end
			local swarm = swarms[player] or create(player, id, math.min(6, Auras.List[id].Count), PLAYER_SCALE)
			swarm.Root = root
			keep[player] = true
			local light = Auras.StatusOf(id).Light
			if light and not swarm.Light then
				swarm.Light = Instance.new("PointLight")
				swarm.Light.Color, swarm.Light.Range, swarm.Light.Brightness = light, 22, 1.6
				swarm.Light.Parent = root
			end
		end
	end
	for key in pairs(swarms) do
		if not keep[key] then
			remove(key)
		end
	end
end

-- onStatus dostane id houby, jejíž efekt místní hráč právě má, nebo nil.
function AuraFx.Start(onStatus)
	folder = Instance.new("Folder")
	folder.Name = "Auras"
	folder.Parent = workspace
	task.spawn(function()
		while true do
			refresh()
			task.wait(0.3)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for _, swarm in pairs(swarms) do
			if swarm.Root then
				if swarm.Root.Parent then
					update(swarm, swarm.Root.Position - v(0, 2.5, 0), 2, 5, now)
				end
			else
				update(swarm, swarm.Base, swarm.Radius, swarm.Height, now)
			end
		end
	end)
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("Aura"):Connect(function()
		onStatus(player:GetAttribute("Aura"))
	end)
end

return AuraFx
