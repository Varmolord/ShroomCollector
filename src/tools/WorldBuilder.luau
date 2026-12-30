-- Postaví celý svět v editoru. Do Command Baru ve Studiu vlož:
-- require(game.ServerStorage.WorldBuilder:Clone()).Build()
-- Jde to pustit opakovaně, předchozí postavený svět se nahradí. Ruční úpravy terénu se tím ztratí.
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local WorldMap = require(ReplicatedStorage.Modules.WorldMap:Clone())

local WorldBuilder = {}

local RESOLUTION = 4
local BOTTOM, TOP = -40, 168
local CHUNK = 64 -- sloupců v jednom kroku
local M = Enum.Material

local COLORS = {
	[M.Grass] = Color3.fromRGB(104, 158, 68),
	[M.LeafyGrass] = Color3.fromRGB(70, 128, 104),
	[M.Ground] = Color3.fromRGB(150, 116, 80),
	[M.Sand] = Color3.fromRGB(226, 187, 122),
	[M.Sandstone] = Color3.fromRGB(196, 112, 66),
	[M.Snow] = Color3.fromRGB(236, 243, 248),
	[M.Rock] = Color3.fromRGB(112, 114, 122),
	[M.Mud] = Color3.fromRGB(104, 104, 62),
	[M.Salt] = Color3.fromRGB(240, 184, 206),
	[M.Basalt] = Color3.fromRGB(66, 60, 64),
	[M.CrackedLava] = Color3.fromRGB(255, 104, 28),
	[M.Slate] = Color3.fromRGB(104, 94, 156),
}
local ZONE_GROUND = { Meadow = M.Grass, Frost = M.Snow, Canyon = M.Sand, Grove = M.LeafyGrass,
	Swamp = M.Mud, Blossom = M.Salt, Volcano = M.Basalt, Starfall = M.Slate }
local ZONE_CLIFF = { Canyon = M.Sandstone, Volcano = M.Basalt, Starfall = M.Slate }

function WorldBuilder.SurfaceMaterial(x, z, height, slope)
	local radius = math.sqrt(x * x + z * z)
	if WorldMap.PondInfluence(x, z) > 0.25 then
		return M.Sand
	end
	if WorldMap.Path(x, z) < 5 or radius < 30 then
		return M.Ground
	end
	if radius > WorldMap.EdgeStart + 20 then
		return height > 85 and M.Snow or M.Rock
	end
	local zone, strength = WorldMap.Influence(x, z)
	if zone and zone.Id == "Volcano" and Vector3.new(x - zone.X, 0, z - zone.Z).Magnitude < 17 then
		return M.CrackedLava
	end
	local blended = zone and strength + math.noise(x / 9, z / 9, 2.5) * 0.35 > 0.5
	if slope > 1.1 then
		return blended and ZONE_CLIFF[zone.Id] or M.Rock
	end
	return blended and ZONE_GROUND[zone.Id] or M.Grass
end

local function fillTerrain(terrain)
	local half = WorldMap.HalfSize
	local levels = (TOP - BOTTOM) / RESOLUTION
	for startX = -half, half - 1, CHUNK * RESOLUTION do
		for startZ = -half, half - 1, CHUNK * RESOLUTION do
			local heights = {}
			for ix = 0, CHUNK + 1 do
				heights[ix] = {}
				for iz = 0, CHUNK + 1 do
					heights[ix][iz] = WorldMap.Height(startX + (ix - 0.5) * RESOLUTION, startZ + (iz - 0.5) * RESOLUTION)
				end
			end

			local materials, occupancy = {}, {}
			for ix = 1, CHUNK do
				materials[ix], occupancy[ix] = {}, {}
				for iy = 1, levels do
					materials[ix][iy], occupancy[ix][iy] = table.create(CHUNK, M.Air), table.create(CHUNK, 0)
				end
				for iz = 1, CHUNK do
					local x, z = startX + (ix - 0.5) * RESOLUTION, startZ + (iz - 0.5) * RESOLUTION
					local height = heights[ix][iz]
					local slope = math.max(
						math.abs(heights[ix + 1][iz] - heights[ix - 1][iz]),
						math.abs(heights[ix][iz + 1] - heights[ix][iz - 1])
					) / (2 * RESOLUTION)
					local surface = WorldBuilder.SurfaceMaterial(x, z, height, slope)
					for iy = 1, levels do
						local bottom = BOTTOM + (iy - 1) * RESOLUTION
						local fill = math.clamp((height - bottom) / RESOLUTION, 0, 1)
						if fill > 0 then
							materials[ix][iy][iz] = height - bottom > 12 and M.Rock or surface
							occupancy[ix][iy][iz] = fill
						elseif bottom < WorldMap.WaterLevel then
							materials[ix][iy][iz] = M.Water
							occupancy[ix][iy][iz] = 1
						end
					end
				end
			end

			local size = CHUNK * RESOLUTION
			local region = Region3.new(Vector3.new(startX, BOTTOM, startZ), Vector3.new(startX + size, TOP, startZ + size))
			terrain:WriteVoxels(region, RESOLUTION, materials, occupancy)
			task.wait()
		end
	end
end

---------------------------------------------------------------- stromy, kameny a další kulisy
local function part(parent, properties)
	local item = Instance.new("Part")
	item.Anchored = true
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Material = M.SmoothPlastic
	for name, value in pairs(properties) do
		item[name] = value
	end
	item.Parent = parent
	return item
end

-- Svislý válec. Partu typu Cylinder vede osa po X, proto otočení.
local function pillar(parent, at, y, radius, height, color, material)
	return part(parent, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = at * CFrame.new(0, y + height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material or M.SmoothPlastic,
	})
end

local function ball(parent, at, offset, size, color)
	return part(parent, {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size, size, size),
		CFrame = at * CFrame.new(offset),
		Color = color,
		CanCollide = false,
	})
end

local BARK = Color3.fromRGB(110, 78, 56)
local make = {}

function make.LeafTree(model, at, scale, random)
	local green = Color3.fromRGB(88, 152, 66):Lerp(Color3.fromRGB(142, 176, 72), random:NextNumber())
	pillar(model, at, -1, 0.9 * scale, 9 * scale, BARK, M.Wood)
	ball(model, at, Vector3.new(0, 10, 0) * scale, 9 * scale, green)
	ball(model, at, Vector3.new(3, 8, 1.5) * scale, 6.5 * scale, green:Lerp(Color3.new(0, 0, 0), 0.08))
	ball(model, at, Vector3.new(-2.5, 8.5, -2) * scale, 7 * scale, green:Lerp(Color3.new(1, 1, 1), 0.06))
end

function make.Pine(model, at, scale, _, snowy)
	pillar(model, at, -1, 0.7 * scale, 5 * scale, BARK, M.Wood)
	local green = Color3.fromRGB(48, 104, 78)
	for index, radius in ipairs({ 4.2, 3.2, 2.1, 1 }) do
		local tier = pillar(model, at, (1 + index * 2.4) * scale, radius * scale, 2.5 * scale, green:Lerp(Color3.new(1, 1, 1), index * 0.04))
		tier.CanCollide = false
		if snowy then
			local cap = pillar(model, at, (3.4 + index * 2.4) * scale, radius * 0.92 * scale, 0.35 * scale, Color3.fromRGB(240, 246, 250))
			cap.CanCollide = false
		end
	end
end

function make.SnowPine(model, at, scale, random)
	make.Pine(model, at, scale, random, true)
end

function make.Cactus(model, at, scale)
	local green = Color3.fromRGB(86, 140, 84)
	pillar(model, at, -1, 0.9 * scale, 9 * scale, green)
	ball(model, at, Vector3.new(0, 8, 0) * scale, 1.8 * scale, green)
	for _, arm in ipairs({ { 1.9, 3, 3.6 }, { -1.9, 4.2, 2.8 } }) do
		part(model, {
			Size = Vector3.new(2.2, 0.9, 0.9) * scale,
			CFrame = at * CFrame.new(Vector3.new(arm[1] / 2, arm[2], 0) * scale),
			Color = green,
		})
		pillar(model, at * CFrame.new(arm[1] * scale, 0, 0), arm[2] * scale, 0.55 * scale, arm[3] * scale, green)
	end
end

function make.CherryTree(model, at, scale, random)
	local pink = Color3.fromRGB(246, 170, 200):Lerp(Color3.fromRGB(255, 214, 226), random:NextNumber())
	pillar(model, at, -1, 0.8 * scale, 8 * scale, Color3.fromRGB(92, 64, 60), M.Wood)
	ball(model, at, Vector3.new(0, 9.5, 0) * scale, 9 * scale, pink)
	ball(model, at, Vector3.new(4, 7.5, 0.5) * scale, 6 * scale, pink:Lerp(Color3.new(1, 1, 1), 0.15))
	ball(model, at, Vector3.new(-3.5, 8, 1.5) * scale, 6.5 * scale, pink:Lerp(Color3.fromRGB(214, 98, 146), 0.2))
end

function make.DeadTree(model, at, scale, random)
	local bark = Color3.fromRGB(78, 66, 60)
	pillar(model, at, -1, 0.7 * scale, 10 * scale, bark, M.Wood)
	for index = 1, 4 do
		local length = random:NextNumber(3, 5) * scale
		part(model, {
			Size = Vector3.new(0.5 * scale, length, 0.5 * scale),
			CFrame = at
				* CFrame.new(0, (4 + index * 1.2) * scale, 0)
				* CFrame.Angles(0, index * 1.9, 0)
				* CFrame.Angles(math.rad(52), 0, 0)
				* CFrame.new(0, length / 2, 0),
			Color = bark,
			Material = M.Wood,
			CanCollide = false,
		})
	end
end

-- Sloupy tmavého kamene různé výšky.
function make.Spire(model, at, scale, random)
	for index = 1, 4 do
		local angle, height = index * 1.7, random:NextNumber(4, 13) * scale
		pillar(model, at * CFrame.new(math.cos(angle) * 1.8 * scale, 0, math.sin(angle) * 1.8 * scale), -2, 1.5 * scale, height, Color3.fromRGB(70, 66, 76), M.Slate)
	end
end

local function rock(color, material)
	return function(model, at, scale, random)
		for _ = 1, random:NextInteger(1, 3) do
			local size = random:NextNumber(2.5, 5) * scale
			part(model, {
				Size = Vector3.new(size, size * 0.8, size * 1.1),
				CFrame = at
					* CFrame.new(random:NextNumber(-2, 2) * scale, size * 0.15, random:NextNumber(-2, 2) * scale)
					* CFrame.Angles(random:NextNumber(-0.5, 0.5), random:NextNumber(0, 6), random:NextNumber(-0.5, 0.5)),
				Color = color,
				Material = material,
			})
		end
	end
end
make.Rock = rock(Color3.fromRGB(126, 128, 134), M.Slate)
make.RedRock = rock(Color3.fromRGB(190, 108, 66), M.Sandstone)

local CRYSTALS = { Color3.fromRGB(120, 214, 232), Color3.fromRGB(196, 120, 232), Color3.fromRGB(246, 134, 178) }
function make.Crystal(model, at, scale, random)
	local color = CRYSTALS[random:NextInteger(1, #CRYSTALS)]
	for index = 1, 3 do
		local height = random:NextNumber(4, 9) * scale / (index * 0.6 + 0.4)
		part(model, {
			Size = Vector3.new(1.3 * scale, height, 1.3 * scale),
			CFrame = at
				* CFrame.Angles(0, index * 2.1, 0)
				* CFrame.Angles(math.rad(index * 11 - 8), 0, 0)
				* CFrame.new(0, height / 2 - 1, 0),
			Color = color,
			Material = M.Glass,
			Transparency = 0.15,
		})
	end
end

-- Obří ozdobná houba z herního modelu. Nedá se sebrat, slouží jen jako strom.
function make.GiantMushroom(model, at, scale, random)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets.Mushrooms:FindFirstChild("RedMushroom")
	if not template then
		return make.LeafTree(model, at, scale, random)
	end
	local copy = template:Clone()
	copy:ScaleTo(template:GetScale() * random:NextNumber(6, 11) * scale)
	local stem, cap = copy:FindFirstChild("Stem", true), copy:FindFirstChild("Cap", true)
	copy:PivotTo(at)
	local drop = at.Position.Y - 1 - (stem.Position.Y - stem.Size.Y / 2)
	for _, piece in ipairs({ stem, cap }) do
		piece.CFrame += Vector3.new(0, drop, 0)
		piece.Anchored = true
		piece.CanCollide = true
		piece.CanTouch = false
		piece.Parent = model
	end
	stem.Color = Color3.fromRGB(240, 230, 214)
	cap.Color = Color3.fromHSV(random:NextNumber(0.72, 0.96), 0.55, 0.85)
	copy:Destroy()
end

local KINDS = {
	Wild = { "LeafTree", "LeafTree", "LeafTree", "Pine", "Pine", "Rock" },
	Meadow = { "LeafTree", "LeafTree", "Rock" },
	Frost = { "SnowPine", "SnowPine", "SnowPine", "Rock" },
	Canyon = { "Cactus", "Cactus", "RedRock" },
	Grove = { "GiantMushroom", "GiantMushroom", "Crystal" },
	Swamp = { "DeadTree", "DeadTree", "LeafTree", "Rock" },
	Blossom = { "CherryTree", "CherryTree", "CherryTree", "Rock" },
	Volcano = { "Spire", "Spire", "DeadTree" },
	Starfall = { "Crystal", "Crystal", "Spire" },
}
local GRID = 32

-- Seznam kulis a jejich míst. Cesty, vesnice, stánky a voda zůstávají volné.
function WorldBuilder.PlanProps(random)
	local props = {}
	local limit = WorldMap.EdgeStart + 10
	for gridX = -limit, limit, GRID do
		for gridZ = -limit, limit, GRID do
			local x = gridX + random:NextNumber(-10, 10)
			local z = gridZ + random:NextNumber(-10, 10)
			local roll = random:NextNumber()
			local pick, scale, yaw = random:NextNumber(), random:NextNumber(0.85, 1.5), random:NextNumber(0, math.pi * 2)
			local radius = math.sqrt(x * x + z * z)
			local free = radius < limit
				and radius > WorldMap.HubRadius + 8
				and WorldMap.Path(x, z) > 13
				and WorldMap.Height(x, z) > WorldMap.WaterLevel + 2
			for _, stand in ipairs(WorldMap.Stands) do
				free = free and Vector3.new(x - stand.X, 0, z - stand.Z).Magnitude > 22
			end
			local zone, strength = WorldMap.Influence(x, z)
			local kinds = zone and strength > 0.5 and KINDS[zone.Id] or KINDS.Wild
			-- V zónách je volněji, aby bylo dost místa na houby.
			local density = WorldMap.ZoneAt(x, z) and 0.38 or 0.8
			local height = WorldMap.Height(x, z)
			local steep = math.abs(WorldMap.Height(x + 3, z) - height) > 4 or math.abs(WorldMap.Height(x, z + 3) - height) > 4
			if free and not steep and roll < density then
				table.insert(props, {
					Kind = kinds[math.min(#kinds, math.floor(pick * #kinds) + 1)],
					CFrame = CFrame.new(x, height, z) * CFrame.Angles(0, yaw, 0),
					Scale = scale,
				})
			end
		end
	end
	return props
end

local function sign(parent, zone)
	local along = zone.Distance - zone.Radius - 6
	local x = zone.DirX * along + zone.DirZ * 13
	local z = zone.DirZ * along - zone.DirX * 13
	local at = CFrame.new(x, WorldMap.Height(x, z), z)
	local model = Instance.new("Model")
	model.Name = "Sign" .. zone.Id
	pillar(model, at, -1, 0.5, 9, BARK, M.Wood)
	local board = part(model, {
		Name = "Board",
		Size = Vector3.new(3, 3, 3),
		CFrame = at * CFrame.new(0, 9, 0) * CFrame.Angles(0, math.rad(45), 0),
		Color = zone.Color,
	})
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(18, 5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	gui.MaxDistance = 320
	gui.Adornee = board
	for index, text in ipairs({ zone.Name, zone.Level > 1 and "Level " .. zone.Level or "Start here" }) do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0, index == 1 and 0 or 0.6)
		label.Size = UDim2.fromScale(1, index == 1 and 0.6 or 0.4)
		label.Font = Enum.Font.FredokaOne
		label.Text = text
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(61, 43, 38)
		stroke.Thickness = 2.5
		stroke.Parent = label
		label.Parent = gui
	end
	gui.Parent = board
	model.Parent = parent
end

-- Starou rovnou mapu nemažeme, jen ji uklidíme do ServerStorage.
local function archiveOldMap()
	local archive = ServerStorage:FindFirstChild("OldMap") or Instance.new("Folder")
	archive.Name = "OldMap"
	archive.Parent = ServerStorage
	for _, name in ipairs({ "Baseplate", "MushroomSpawns" }) do
		local item = workspace:FindFirstChild(name)
		if item then
			item.Parent = archive
		end
	end
end

function WorldBuilder.Build()
	local recording = ChangeHistoryService:TryBeginRecording("BuildWorld", "Build world")
	print("[WorldBuilder] Building the world, please wait...")
	local terrain = workspace.Terrain
	archiveOldMap()
	local old = workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	terrain:Clear()
	for material, color in pairs(COLORS) do
		terrain:SetMaterialColor(material, color)
	end
	terrain.WaterColor = Color3.fromRGB(64, 156, 178)
	terrain.WaterTransparency = 0.5
	terrain.WaterWaveSize = 0.08
	fillTerrain(terrain)

	local world = Instance.new("Folder")
	world.Name = "World"
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = world
	local random = Random.new(7)
	local props = WorldBuilder.PlanProps(random)
	for _, prop in ipairs(props) do
		local model = Instance.new("Model")
		model.Name = prop.Kind
		make[prop.Kind](model, prop.CFrame, prop.Scale, random)
		model.Parent = scenery
	end
	for _, zone in ipairs(WorldMap.Zones) do
		sign(world, zone)
	end
	world.Parent = workspace

	if recording then
		ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
	end
	print("[WorldBuilder] Done: " .. #props .. " trees, rocks and plants. Save the place now.")
end

return WorldBuilder
