-- Vzhled nepřátel a letících žaludů. Server posílá jen polohu, plynulý pohyb a animace jsou tady.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EnemyData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("EnemyData"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Creatures = {}

local SHOW_BAR_DISTANCE = 45
local ACTION_SECONDS = 0.35
local HALF_TURN = CFrame.Angles(0, math.pi, 0) -- modely jsou čelem k +Z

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

local function createBar(body, data)
	local gui, column = Plates.Create(body, 200, 64, SHOW_BAR_DISTANCE)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
	Plates.Title(column, data.Name, 20)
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
	local model = createModel(body.Name, Vector3.new(2, 3, 3), Color3.fromRGB(196, 98, 45))
	model.Parent = folder
	local visual = { Model = model, CFrame = body.CFrame, Hop = 0, ActionStart = -1, Kind = nil }
	visuals[body] = visual
	local refresh = createBar(body, data)
	body:GetAttributeChangedSignal("HP"):Connect(refresh)
	refresh()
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

local function animate(body, visual, dt)
	local before = visual.CFrame
	local blend = 1 - math.exp(-dt * 12)
	visual.CFrame = before:Lerp(body.CFrame, blend)
	local speed = (visual.CFrame.Position - before.Position).Magnitude / math.max(dt, 0.001)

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
	local model = createModel(info.Item, Vector3.new(0.9, 1.2, 0.9), Color3.fromRGB(185, 121, 63))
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
