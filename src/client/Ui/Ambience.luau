-- Keře, které vítr kutálí pouští. Existují jen u hráče, který je v kaňonu nebo těsně u něj.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))

local Ambience = {}

local COUNT = 6
local WIND = Vector3.new(0.92, 0, 0.39)
local SPEED = { 8, 15 }
local RADIUS = 1.6
local SPAWN_DISTANCE = 70
local MAX_DISTANCE = 110
local VISIBLE_MARGIN = 40

local canyon = nil
for _, zone in ipairs(WorldMap.Zones) do
	if zone.Id == "Canyon" then
		canyon = zone
	end
end

local rolling = {}

local function inCanyon(position, margin)
	return Vector3.new(position.X - canyon.X, 0, position.Z - canyon.Z).Magnitude < canyon.Radius + margin
end

local function getTemplate()
	local creatures = ReplicatedStorage:FindFirstChild("Creatures")
	return creatures and creatures:FindFirstChild("Tumbleweed")
end

local function spawn(template, origin, parent)
	-- Přikutálí se po větru, takže začíná na návětrné straně hráče.
	local side = Vector3.new(-WIND.Z, 0, WIND.X) * (math.random() - 0.5) * 110
	local position = origin - WIND * SPAWN_DISTANCE + side
	if not inCanyon(position, -5) then
		return
	end
	local model = template:Clone()
	model:ScaleTo(0.8 + math.random() * 0.7)
	model.Parent = parent
	table.insert(rolling, {
		Model = model,
		Position = position,
		Speed = SPEED[1] + (SPEED[2] - SPEED[1]) * math.random(),
		Scale = model:GetScale(),
		Phase = math.random() * 6,
		Angle = 0,
	})
end

function Ambience.Start()
	local folder = Instance.new("Folder")
	folder.Name = "Ambience"
	folder.Parent = workspace
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local nextSpawn = 0
	local spinAxis = WIND:Cross(Vector3.yAxis) * -1

	RunService.Heartbeat:Connect(function(dt)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local origin = root.Position
		local now = os.clock()
		if now >= nextSpawn and #rolling < COUNT and inCanyon(origin, VISIBLE_MARGIN) then
			nextSpawn = now + 1.5 + math.random() * 2
			local template = getTemplate()
			if template then
				spawn(template, origin, folder)
			end
		end

		for index = #rolling, 1, -1 do
			local item = rolling[index]
			-- Vítr fouká v poryvech.
			local speed = item.Speed * (0.75 + 0.45 * math.sin(now * 0.9 + item.Phase))
			item.Position += WIND * speed * dt
			local hit = workspace:Raycast(item.Position + Vector3.new(0, 60, 0), Vector3.new(0, -160, 0), params)
			if not hit or not inCanyon(item.Position, 0) or (item.Position - origin).Magnitude > MAX_DISTANCE then
				item.Model:Destroy()
				table.remove(rolling, index)
			else
				local radius = RADIUS * item.Scale
				local hop = math.abs(math.sin(now * 3.2 + item.Phase)) * speed * 0.09
				local height = hit.Position.Y + radius * 0.85 + hop
				-- Výška se vyhlazuje, aby keř na hraně skály neposkočil naráz.
				local smooth = item.Position.Y + (height - item.Position.Y) * math.min(1, dt * 9)
				item.Position = Vector3.new(item.Position.X, smooth, item.Position.Z)
				item.Angle += speed * dt / radius
				item.Model:PivotTo(CFrame.new(item.Position) * CFrame.fromAxisAngle(spinAxis, item.Angle))
			end
		end
	end)
end

return Ambience
