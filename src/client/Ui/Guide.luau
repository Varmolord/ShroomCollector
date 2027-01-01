-- Travel: místo teleportu ukáže cestu. Po zemi před hráčem běží šipky, nad cílem svítí sloup a nahoře je vidět, kolik zbývá.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Landmarks = require(Modules:WaitForChild("Landmarks"))
local Route = require(Modules:WaitForChild("Route"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Guide = {}

Guide.Target = nil -- id místa, kam hráč právě jde
Guide.Points = nil

local ARROWS = 11
local SPACING = 7
local SPEED = 9
local ARRIVED = 14
local BEACON_HEIGHT = 70

local v = Vector3.new
local New = Theme.New
local folder, beacon, arrows = nil, nil, {}
local pill, label = nil, nil
local index = 1
local nextLook = 0

local function part(size, color, transparency)
	local item = Instance.new("Part")
	item.Size = size
	item.Color = color
	item.Material = Enum.Material.Neon
	item.Transparency = transparency
	item.Anchored = true
	item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = false, false, false, false
	item.Parent = folder
	return item
end

local function placeInfo(id)
	if id == "Treasure" then
		return "Treasure", Theme.Gold
	elseif id == "LostPack" then
		return "Your backpack", Theme.Gold
	end
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Id == id then
			return zone.Name, zone.Color
		end
	end
	local landmark = Landmarks.Get(id)
	if landmark then
		return landmark.Name, Theme.Sets[landmark.Set].Light
	end
	return "Village", Theme.Gold
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local function ground(x, z)
	local height = WorldMap.Height(x, z)
	local hit = workspace:Raycast(v(x, height + 24, z), v(0, -60, 0), params)
	return hit and hit.Position or v(x, height, z), hit and hit.Normal or v(0, 1, 0)
end

function Guide.Stop()
	Guide.Target, Guide.Points = nil, nil
	if pill then
		Motion.Close(pill)
	end
	if folder then
		folder:ClearAllChildren()
	end
	arrows, beacon = {}, nil
end

local treasure = nil -- truhla z mapy k pokladu

-- Kde právě je postava, která chodí po světě. Nil u všeho ostatního.
local function movingTarget(id)
	if id == "Treasure" or id == "LostPack" then
		return treasure
	end
	local landmark = Landmarks.Get(id)
	local body = landmark and landmark.Moving and CollectionService:GetTagged("Trader")[1]
	return body and { X = body.Position.X, Z = body.Position.Z } or nil
end

local function playerPosition()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

local function placeBeacon()
	local last = Guide.Points[#Guide.Points]
	beacon.CFrame = CFrame.new(ground(last.X, last.Z) + v(0, BEACON_HEIGHT / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
end

function Guide.Go(id)
	local position = playerPosition()
	local points = position and Route.Create(position.X, position.Z, id, movingTarget(id))
	if not points then
		return false
	end
	Guide.Stop()
	Guide.Target, Guide.Points, index = id, points, 1
	local name, color = placeInfo(id)
	local bright = color:Lerp(Theme.White, 0.45)
	params.FilterDescendantsInstances = { workspace.Terrain, table.unpack(CollectionService:GetTagged("BridgeFloor")) }
	for number = 1, ARROWS do
		-- Šipka jsou dvě ramena do V.
		arrows[number] = { part(v(0.5, 0.12, 2), bright, 0.15), part(v(0.5, 0.12, 2), bright, 0.15) }
	end
	beacon = part(v(BEACON_HEIGHT, 3.4, 3.4), bright, 0.55)
	beacon.Shape = Enum.PartType.Cylinder
	placeBeacon()
	label.Text = name
	Motion.Open(pill)
	Sounds.Play("Travel")
	return true
end

-- spot = { X, Z }, id = "Treasure" nebo "LostPack" (co po hráči zůstalo ležet).
function Guide.Treasure(spot, id)
	treasure = spot
	return Guide.Go(id or "Treasure")
end

local function update()
	local position = Guide.Points and playerPosition()
	if not position then
		return
	end
	local away, left
	index, away, left = Route.Locate(Guide.Points, position.X, position.Z, index)
	if left < ARRIVED and not Guide.Points.Portal then
		Sounds.Play("GuideDone")
		Guide.Stop()
		return
	elseif away > Route.Lost then
		-- Sešel z cesty, najde se nová odsud.
		Guide.Points = Route.Create(position.X, position.Z, Guide.Target, movingTarget(Guide.Target))
		index = 1
		placeBeacon()
		return
	end
	-- Shelby mezitím popošel: trasa se přepočítá a sloup se posune za ním.
	local target = os.clock() > nextLook and not Guide.Points.Portal and movingTarget(Guide.Target)
	if target then
		nextLook = os.clock() + 1.5
		local last = Guide.Points[#Guide.Points]
		if (last.X - target.X) ^ 2 + (last.Z - target.Z) ^ 2 > 24 ^ 2 then
			Guide.Points = Route.Create(position.X, position.Z, Guide.Target, target)
			index = 1
			placeBeacon()
			return
		end
	end
	label.Text = placeInfo(Guide.Target) .. "  " .. math.max(1, math.floor(left / 10 + 0.5) * 10) .. " m" .. (Guide.Points.Portal and " to the tunnel" or "")
	beacon.Transparency = left < 40 and 0.9 or 0.55 + math.sin(os.clock() * 2) * 0.08

	-- Šipky běží po trase dopředu, na začátku a na konci mizí.
	local offset = os.clock() * SPEED % SPACING
	local travelled, at = 0, index
	for number, arrow in ipairs(arrows) do
		local wanted = (number - 1) * SPACING + offset + 3
		while at < #Guide.Points - 1 do
			local a, b = Guide.Points[at], Guide.Points[at + 1]
			local length = math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
			if travelled + length >= wanted then
				break
			end
			travelled += length
			at += 1
		end
		local a, b = Guide.Points[at], Guide.Points[at + 1] or Guide.Points[at]
		local length = math.max(0.01, math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2))
		local share = math.clamp((wanted - travelled) / length, 0, 1)
		local spot, normal = ground(a.X + (b.X - a.X) * share, a.Z + (b.Z - a.Z) * share)
		local ahead = v(b.X - a.X, 0, b.Z - a.Z)
		if ahead.Magnitude < 0.01 then
			ahead = v(0, 0, -1)
		end
		local face = CFrame.lookAt(spot + normal * 0.35, spot + normal * 0.35 + (ahead - normal * ahead:Dot(normal)), normal)
		local fade = math.min(1, wanted / 8, (ARROWS * SPACING - wanted) / 14)
		for side, item in ipairs(arrow) do
			local sign = side == 1 and 1 or -1
			item.CFrame = face * CFrame.new(0.62 * sign, 0, 0) * CFrame.Angles(0, 0.7 * sign, 0)
			item.Transparency = 1 - 0.85 * math.clamp(fade, 0, 1)
		end
	end
end

-- Cesta pokračuje i za tunelem do jiného place: cíl si pamatuje klient přes teleport.
local MEMORY = "ShroomGuide"
function Guide.Remember()
	local id = Guide.Target
	pcall(function()
		TeleportService:SetTeleportSetting(MEMORY, id ~= "Treasure" and id ~= "LostPack" and id or "")
	end)
end

function Guide.Resume()
	local ok, id = pcall(function()
		return TeleportService:GetTeleportSetting(MEMORY)
	end)
	if not ok or type(id) ~= "string" or id == "" then
		return false
	end
	pcall(function()
		TeleportService:SetTeleportSetting(MEMORY, "")
	end)
	for _ = 1, 40 do
		if playerPosition() then
			task.wait(1.5) -- než server postavu přenese k tunelu
			return Guide.Go(id)
		end
		task.wait(0.25)
	end
	return false
end

function Guide.Create(gui)
	pill = New("Frame", { Name = "Guide", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(380, 56), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Visible = false, ZIndex = 8, Parent = gui }, {
		New("UIScale", { Name = "Scale" }),
		Theme.Corner(28),
		Theme.Stroke(Theme.Track, 2.5, true),
	})
	Icons.Model("ArrowSign", { Position = UDim2.fromOffset(6, -10), Size = UDim2.fromOffset(66, 66), Parent = pill })
	label = Theme.Label({ Name = "Place", Text = "", TextSize = 23, Position = UDim2.fromOffset(76, 0), Size = UDim2.new(1, -140, 1, 0), Parent = pill })
	Theme.Button({ Name = "Stop", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(44, 42), Parent = pill }, Theme.Sets.Crimson, { Text = "X", TextSize = 20, Radius = 14, Lip = 5 }, Guide.Stop)
end

function Guide.Start()
	folder = Instance.new("Folder")
	folder.Name = "Guide"
	folder.Parent = workspace
	RunService.Heartbeat:Connect(update)
	task.spawn(Guide.Resume)
end

return Guide
