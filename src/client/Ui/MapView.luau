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

local HALF = 760 -- kolik studů od středu mapa ukazuje
local rgb = Color3.fromRGB
local GRASS, GRASS_LIGHT, ROCK, SNOW = rgb(92, 158, 62), rgb(112, 178, 74), rgb(108, 120, 122), rgb(226, 233, 234)
local WATER, PATH = rgb(92, 178, 192), rgb(186, 134, 88)
local GROUND = {
	Frost = rgb(232, 240, 244), Canyon = rgb(232, 204, 146), Grove = rgb(82, 150, 128), Swamp = rgb(122, 118, 62),
	Blossom = rgb(240, 200, 214), Volcano = rgb(74, 66, 66), Starfall = rgb(128, 104, 184),
}
local TREES = {
	Frost = rgb(96, 150, 132), Canyon = rgb(204, 124, 66), Grove = rgb(186, 110, 208), Swamp = rgb(88, 136, 126),
	Blossom = rgb(222, 132, 166), Volcano = rgb(48, 42, 44), Starfall = rgb(96, 76, 156),
}

local function share(value)
	return 0.5 + value / (HALF * 2)
end

-- Kde na mapě místo leží. marginX a marginY drží popisky uvnitř rámečku.
function MapView.Place(x, z, marginX, marginY)
	return UDim2.fromScale(math.clamp(share(x), marginX or 0, 1 - (marginX or 0)), math.clamp(share(z), marginY or 0, 1 - (marginY or 0)))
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

local function createGround()
	local ground = Theme.New("Frame", { Name = "Ground", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	dot(ground, 0, 0, HALF * 2.02, ROCK, 1)
	dot(ground, 0, 0, HALF * 1.9, GRASS, 1)
	-- Náhoda s pevným semínkem, aby mapa vypadala pokaždé stejně.
	local seed = 7
	local function random()
		seed = (seed * 16807) % 2147483647
		return seed / 2147483647
	end
	for _ = 1, 34 do
		local angle = random() * math.pi * 2
		dot(ground, math.cos(angle) * HALF * 0.99, math.sin(angle) * HALF * 0.99, 60 + random() * 70, random() < 0.5 and SNOW or ROCK, 1)
	end
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Distance > 0 then
			dot(ground, zone.X, zone.Z, zone.Radius * 2, GROUND[zone.Id] or zone.Color, 2)
		end
	end
	-- Voda a cesty se kreslí jako řada koleček.
	for x = -HALF + 20, HALF - 20, 13 do
		for z = -HALF + 20, HALF - 20, 13 do
			if x * x + z * z < (HALF * 0.9) ^ 2 and WorldMap.Height(x, z) < WorldMap.WaterLevel - 1 then
				dot(ground, x, z, 27, WATER, 3)
			end
		end
	end
	for _, path in ipairs(WorldMap.Paths) do
		for along = 30, path.Stop + 10, 13 do
			local x, z = WorldMap.PathPoint(path, along)
			dot(ground, x, z, 15, PATH, 4)
		end
	end
	dot(ground, 0, 0, 92, PATH, 4)
	for _ = 1, 230 do
		local angle, distance = random() * math.pi * 2, math.sqrt(random()) * HALF * 0.9
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		if WorldMap.IsClear(x, z, 8) and WorldMap.Height(x, z) > WorldMap.WaterLevel + 2 then
			local zone = WorldMap.ZoneAt(x, z)
			local color = zone and TREES[zone.Id] or (random() < 0.5 and rgb(52, 116, 52) or GRASS_LIGHT)
			dot(ground, x, z, 26 + random() * 26, color, 5)
		end
	end
	return ground
end

local ground = nil

function MapView.Create(properties)
	local values = { Name = "Map", BackgroundColor3 = SNOW, BorderSizePixel = 0, ClipsDescendants = false }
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
