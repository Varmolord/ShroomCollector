-- Průsvitné stěny kolem zamčených zón. Každý hráč má svoje podle vlastního levelu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Barriers = {}

local SEGMENT_WIDTH = 16
local WALL_HEIGHT = 90
local BELOW_GROUND = 25
local OPEN_TWEEN = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local walls = {}

local function createSign(folder, zone)
	local x, z = WorldMap.Entrance(zone, 0)
	local anchor = Instance.new("Part")
	anchor.Name = "Lock"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Position = Vector3.new(x, WorldMap.Height(x, z) + 14, z)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Parent = folder

	local label = Theme.Label({
		Name = "Level",
		Text = "Level " .. zone.Level,
		Font = Theme.Title,
		TextColor3 = Theme.White,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
	})
	Theme.Stroke(Theme.Ink, 3).Parent = label
	Theme.New("BillboardGui", {
		Size = UDim2.fromScale(16, 6),
		MaxDistance = 220,
		Adornee = anchor,
		Parent = anchor,
	}, { label })
end

local function createWall(zone)
	local folder = Instance.new("Folder")
	folder.Name = "Barrier" .. zone.Id
	local count = math.ceil(2 * math.pi * zone.Radius / SEGMENT_WIDTH)
	local width = 2 * zone.Radius * math.tan(math.pi / count) + 0.1
	for index = 1, count do
		local angle = index / count * math.pi * 2
		local x, z = zone.X + math.cos(angle) * zone.Radius, zone.Z + math.sin(angle) * zone.Radius
		local y = WorldMap.Height(x, z) + WALL_HEIGHT / 2 - BELOW_GROUND
		local position = Vector3.new(x, y, z)
		local segment = Instance.new("Part")
		segment.Name = "Wall"
		segment.Size = Vector3.new(width, WALL_HEIGHT, 1.5)
		segment.CFrame = CFrame.lookAt(position, Vector3.new(zone.X, y, zone.Z))
		segment.Anchored = true
		segment.CanQuery = false
		segment.CastShadow = false
		segment.Color = zone.Color
		segment.Material = Enum.Material.SmoothPlastic
		segment.Transparency = 0.72
		segment.Parent = folder
	end
	createSign(folder, zone)
	folder.Parent = workspace
	return folder
end

local function openWall(folder)
	folder.Lock:Destroy()
	for _, segment in ipairs(folder:GetChildren()) do
		segment.CanCollide = false
		TweenService:Create(segment, OPEN_TWEEN, {
			Transparency = 1,
			CFrame = segment.CFrame - Vector3.new(0, WALL_HEIGHT * 0.6, 0),
		}):Play()
	end
	task.delay(OPEN_TWEEN.Time, function()
		folder:Destroy()
	end)
end

function Barriers.Update(level)
	for _, zone in ipairs(WorldMap.Zones) do
		local locked = level < zone.Level
		if locked and not walls[zone.Id] then
			walls[zone.Id] = createWall(zone)
		elseif not locked and walls[zone.Id] then
			openWall(walls[zone.Id])
			walls[zone.Id] = nil
		end
	end
end

return Barriers
