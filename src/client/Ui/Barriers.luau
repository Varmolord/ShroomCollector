-- Průsvitné stěny na hranicích zamčených zón. Každý hráč má svoje podle vlastního levelu.
-- Hranice jsou dlouhé kilometry, proto se staví jen kus kolem hráče a za ním se zase uklízí.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Barriers = {}

local STEP = WorldMap.GridStep
local REACH = 17 -- kolik políček mřížky kolem hráče se staví
local WALL_HEIGHT = 110
local BELOW_GROUND = 40
local OPEN_TWEEN = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local folder = nil
local level = nil
local walls = {} -- [políčko] = { Zone, stěny }
local signs = {} -- [zóna] = cedule s levelem u vstupu

-- Kudy políčkem mřížky vede hranice zamčené zóny. Vrací zónu a úsečky { ax, az, bx, bz }.
function Barriers.Cell(column, row, playerLevel)
	local corners = {
		WorldMap.GridZone(column, row),
		WorldMap.GridZone(column + 1, row),
		WorldMap.GridZone(column + 1, row + 1),
		WorldMap.GridZone(column, row + 1),
	}
	local zone = nil
	local locked = {}
	for index, corner in ipairs(corners) do
		locked[index] = playerLevel < corner.Level
		if locked[index] and (not zone or corner.Level < zone.Level) then
			zone = corner
		end
	end
	if not zone then
		return nil
	end
	local x, z = WorldMap.MinX + column * STEP, WorldMap.MinZ + row * STEP
	-- Středy hran, na kterých se zamčená a volná strana potkávají.
	local middles = { { x + STEP / 2, z }, { x + STEP, z + STEP / 2 }, { x + STEP / 2, z + STEP }, { x, z + STEP / 2 } }
	local crossed = {}
	for index = 1, 4 do
		if locked[index] ~= locked[index % 4 + 1] then
			table.insert(crossed, middles[index])
		end
	end
	local lines = {}
	for index = 1, #crossed - 1, 2 do
		table.insert(lines, { crossed[index][1], crossed[index][2], crossed[index + 1][1], crossed[index + 1][2] })
	end
	return zone, lines
end

local function createWall(zone, line)
	local ax, az, bx, bz = table.unpack(line)
	local x, z = (ax + bx) / 2, (az + bz) / 2
	local base = math.max(WorldMap.Height(x, z), WorldMap.WaterLevel)
	local position = Vector3.new(x, base + WALL_HEIGHT / 2 - BELOW_GROUND, z)
	local along = Vector3.new(bx - ax, 0, bz - az)
	local wall = Instance.new("Part")
	wall.Name = "Wall"
	wall.Size = Vector3.new(1.5, WALL_HEIGHT, along.Magnitude + 0.4)
	wall.CFrame = CFrame.lookAt(position, position + along)
	wall.Anchored = true
	wall.CanQuery = false
	wall.CastShadow = false
	wall.Color = zone.Color
	wall.Material = Enum.Material.SmoothPlastic
	wall.Transparency = 0.72
	wall.Parent = folder
	return wall
end

local function createSign(zone)
	local x, z = WorldMap.Entrance(zone, 0)
	local anchor = Instance.new("Part")
	anchor.Name = "Lock" .. zone.Id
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
	return anchor
end

local function remove(key, open)
	for _, wall in ipairs(walls[key].Parts) do
		if open then
			wall.CanCollide = false
			TweenService:Create(wall, OPEN_TWEEN, { Transparency = 1, CFrame = wall.CFrame - Vector3.new(0, WALL_HEIGHT * 0.6, 0) }):Play()
			task.delay(OPEN_TWEEN.Time, function()
				wall:Destroy()
			end)
		else
			wall:Destroy()
		end
	end
	walls[key] = nil
end

local function refresh(position)
	local column, row = math.floor((position.X - WorldMap.MinX) / STEP), math.floor((position.Z - WorldMap.MinZ) / STEP)
	for key, item in pairs(walls) do
		if math.abs(item.Column - column) > REACH + 2 or math.abs(item.Row - row) > REACH + 2 then
			remove(key, false)
		end
	end
	for c = column - REACH, column + REACH do
		for r = row - REACH, row + REACH do
			local key = c * 4096 + r
			if not walls[key] then
				local zone, lines = Barriers.Cell(c, r, level)
				if zone and #lines > 0 then
					local parts = {}
					for _, line in ipairs(lines) do
						table.insert(parts, createWall(zone, line))
					end
					walls[key] = { Zone = zone, Column = c, Row = r, Parts = parts }
				end
			end
		end
	end
end

local function currentPosition()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

function Barriers.Update(newLevel)
	if newLevel == level then
		return
	end
	local first = level == nil
	level = newLevel
	if first then
		folder = Instance.new("Folder")
		folder.Name = "Barriers"
		folder.Parent = workspace
		task.spawn(function()
			local last = nil
			while true do
				local position = currentPosition()
				if position and (not last or (position - last).Magnitude > STEP) then
					last = position
					refresh(position)
				end
				task.wait(0.3)
			end
		end)
	else
		-- Nově otevřené zóně stěny spadnou, zbytek se postaví znovu podle nového levelu.
		for key, item in pairs(walls) do
			remove(key, level >= item.Zone.Level)
		end
		local position = currentPosition()
		if position then
			refresh(position)
		end
	end
	for _, zone in ipairs(WorldMap.Zones) do
		if level < zone.Level and not signs[zone.Id] then
			signs[zone.Id] = createSign(zone)
		elseif level >= zone.Level and signs[zone.Id] then
			signs[zone.Id]:Destroy()
			signs[zone.Id] = nil
		end
	end
end

return Barriers
