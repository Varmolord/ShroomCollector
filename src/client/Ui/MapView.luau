-- Mapa světa poskládaná z rámečků podle WorldMap: zóny, řeky, jezera, cesty, stromy a živá poloha hráče a Shelbyho.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))
local Guide = require(script.Parent:WaitForChild("Guide"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local MapView = {}

local HALF = 2360 -- kolik studů od středu kontinentu mapa ukazuje
local ROWS = 132 -- na kolik řádků se krajina rozdělí
local rgb = Color3.fromRGB
local WATER, SHALLOW, PATH, ICE = rgb(56, 134, 164), rgb(92, 178, 192), rgb(214, 172, 118), rgb(190, 226, 242)
local GROUND = {
	Forest = rgb(92, 158, 62), Frost = rgb(232, 240, 244), Canyon = rgb(224, 170, 104), Beach = rgb(240, 220, 162), Grove = rgb(82, 168, 140), Swamp = rgb(122, 128, 66),
	Blossom = rgb(244, 192, 210), Kingdom = rgb(168, 196, 92), Volcano = rgb(88, 76, 78), Starfall = rgb(136, 116, 196),
}
local TREES = {
	Forest = rgb(48, 112, 50), Frost = rgb(96, 150, 132), Canyon = rgb(188, 104, 56), Beach = rgb(92, 166, 82), Grove = rgb(186, 110, 208), Swamp = rgb(80, 104, 62),
	Blossom = rgb(222, 132, 166), Kingdom = rgb(108, 158, 66), Volcano = rgb(48, 42, 44), Starfall = rgb(96, 76, 156),
}

local function share(value, center)
	return 0.5 + (value - center) / (HALF * 2)
end

-- Kde na mapě místo leží. marginX a marginY drží popisky uvnitř rámečku.
function MapView.Place(x, z, marginX, marginY)
	return UDim2.fromScale(math.clamp(share(x, WorldMap.CenterX), marginX or 0, 1 - (marginX or 0)), math.clamp(share(z, WorldMap.CenterZ), marginY or 0, 1 - (marginY or 0)))
end

-- Kam na mapě patří cedulky míst (podíl šířky a výšky), aby se nepřekrývaly.
local PINS = {
	Village = { 0.475, 0.47 }, Frost = { 0.5, 0.13 }, Canyon = { 0.17, 0.49 }, Beach = { 0.5, 0.83 }, Grove = { 0.78, 0.51 }, Swamp = { 0.8, 0.71 },
	Blossom = { 0.2, 0.71 }, Kingdom = { 0.7, 0.35 }, Volcano = { 0.84, 0.22 }, Starfall = { 0.2, 0.24 },
}
function MapView.Pin(id)
	return UDim2.fromScale(PINS[id][1], PINS[id][2])
end

local function dot(parent, x, z, size, color, layer)
	return Theme.New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = MapView.Place(x, z),
		Size = UDim2.fromScale(size / (HALF * 2), size / (HALF * 2)),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = layer,
		Parent = parent,
	}, { Theme.New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
end

-- Barva krajiny v jednom místě. Svahy odvrácené od světla jsou tmavší, aby byly vidět hory.
local function colorAt(x, z)
	local height, water = WorldMap.Height(x, z), WorldMap.WaterLevel
	if height < water - 0.5 then
		if WorldMap.IsFrozen(x, z) and height > water - 20 then
			return ICE
		end
		return height > water - 14 and SHALLOW or nil
	elseif height < water + 3 then
		return GROUND.Beach
	end
	local color = GROUND[WorldMap.ZoneAt(x, z).Id]
	local slope = WorldMap.Height(x + 24, z + 24) - height
	if slope < -9 then
		return color:Lerp(rgb(40, 40, 60), slope < -24 and 0.3 or 0.15)
	end
	return color
end

local function createGround()
	local ground = Theme.New("Frame", { Name = "Ground", BackgroundColor3 = WATER, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
	-- Krajina po řádcích, sousední políčka stejné barvy se spojí do jednoho pruhu.
	local cell = HALF * 2 / ROWS
	for row = 0, ROWS - 1 do
		local z = WorldMap.CenterZ - HALF + (row + 0.5) * cell
		local from, color = 0, nil
		for column = 0, ROWS do
			local here = column < ROWS and colorAt(WorldMap.CenterX - HALF + (column + 0.5) * cell, z) or nil
			if here ~= color then
				if color then
					Theme.New("Frame", {
						Position = UDim2.fromScale(from / ROWS, row / ROWS),
						Size = UDim2.new((column - from) / ROWS, 1, 1 / ROWS, 1),
						BackgroundColor3 = color,
						BorderSizePixel = 0,
						Parent = ground,
					})
				end
				from, color = column, here
			end
		end
	end
	for _, points in ipairs(WorldMap.Roads) do
		for index = 1, #points - 1 do
			local a, b = points[index], points[index + 1]
			local length = math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
			Theme.New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = MapView.Place((a.X + b.X) / 2, (a.Z + b.Z) / 2),
				Size = UDim2.fromScale((length + 12) / (HALF * 2), 26 / (HALF * 2)),
				Rotation = math.deg(math.atan2(b.Z - a.Z, b.X - a.X)),
				BackgroundColor3 = PATH,
				BorderSizePixel = 0,
				ZIndex = 4,
				Parent = ground,
			})
		end
	end
	dot(ground, 0, 0, 170, PATH, 4)
	dot(ground, WorldMap.Crater.X, WorldMap.Crater.Z, 120, rgb(255, 138, 42), 4)
	-- Náhoda s pevným semínkem, aby mapa vypadala pokaždé stejně.
	local seed = 7
	local function random()
		seed = (seed * 16807) % 2147483647
		return seed / 2147483647
	end
	for _ = 1, 900 do
		local x, z = WorldMap.CenterX + (random() * 2 - 1) * HALF, WorldMap.CenterZ + (random() * 2 - 1) * HALF
		local id = WorldMap.ZoneAt(x, z).Id
		if (id == "Forest" or random() < 0.45) and WorldMap.Path(x, z) > 38 and x * x + z * z > 150 ^ 2 and WorldMap.Height(x, z) > WorldMap.WaterLevel + 4 then
			dot(ground, x, z, 44 + random() * 40, TREES[id]:Lerp(rgb(255, 255, 255), random() * 0.16), 5)
		end
	end
	return ground
end

local ground = nil

function MapView.Create(properties)
	local values = { Name = "Map", BackgroundColor3 = WATER, BorderSizePixel = 0, ClipsDescendants = false }
	for name, value in pairs(properties) do
		if name ~= "Parent" then
			values[name] = value
		end
	end
	local map = Theme.New("Frame", values, { Theme.Corner(24), Theme.Stroke(Theme.Ink, 4, true) })
	-- Kreslí se jen jednou, dál se používá hotová kopie.
	ground = ground or createGround()
	local clip = Theme.New("CanvasGroup", { Name = "Clip", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = map }, { Theme.Corner(24) })
	ground:Clone().Parent = clip
	map.Parent = properties.Parent
	return map
end

-- Tečka hráče a hlava Shelbyho, které se po mapě hýbou.
function MapView.Follow(map)
	-- Právě ukazovaná trasa.
	for index = 1, #(Guide.Points or {}), 3 do
		local spot = dot(map, Guide.Points[index].X, Guide.Points[index].Z, 1, Theme.Coin, 5)
		spot.Size = UDim2.fromOffset(7, 7)
	end
	local you = Theme.New("Frame", { Name = "You", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Theme.White, BorderSizePixel = 0, ZIndex = 8, Visible = false, Parent = map }, {
		Theme.Corner(10),
		Theme.Stroke(Theme.Sets.Red.Main, 5, true),
	})
	local shelby = Theme.New("Frame", { Name = "Shelby", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Theme.Sets.Teal.Main, BorderSizePixel = 0, ZIndex = 6, Visible = false, Parent = map }, {
		Theme.Corner(26),
		Theme.Stroke(Theme.White, 3, true),
	})
	Icons.Model("Trader", { Position = UDim2.fromOffset(1, -1), Size = UDim2.fromOffset(50, 50), Parent = shelby })
	local function update()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		you.Visible = root ~= nil
		if root then
			you.Position = MapView.Place(root.Position.X, root.Position.Z)
		end
		local body = CollectionService:GetTagged("Trader")[1]
		shelby.Visible = body ~= nil
		if body then
			shelby.Position = MapView.Place(body.Position.X, body.Position.Z)
		end
	end
	update()
	local connection = RunService.Heartbeat:Connect(update)
	map.Destroying:Connect(function()
		connection:Disconnect()
	end)
end

return MapView
