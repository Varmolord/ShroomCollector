-- Mapa kraje, ve kterém hráč právě je, poskládaná z rámečků podle WorldMap. Kolečkem nebo tlačítky se přibližuje, tažením posouvá.
-- Do ostatních krajů ukazuje jen tunely. Místa a postavy, které hráč ještě neobjevil, na mapě nejsou.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Landmarks = require(Modules:WaitForChild("Landmarks"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Guide = require(script.Parent:WaitForChild("Guide"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local MapView = {}

local region = WorldMap.Zones[1] -- kraj, který mapa ukazuje
local HALF = region.Half -- kolik studů od jeho středu
local ROWS = 132 -- na kolik řádků se krajina rozdělí
local MAX_ZOOM = 10
local PEOPLE_ZOOM, VILLAGE_ZOOM = 1, 3.4 -- odkud jsou vidět postavy v krajích a odkud ty natěsnané ve vesnici
local ZONES_UNTIL = 2.4 -- potom už cedulky krajů jen překážejí
local VILLAGE = 170 -- jak daleko od studny se místo ještě počítá k vesnici
local FINE_ZOOM, TILES, TILE_CELLS, KEEP_TILES = 3.6, 11, 24, 36 -- zblízka se krajina dokreslí jemněji po dlaždicích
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

local ROOFS = { Tannery = rgb(196, 124, 62), Smithy = rgb(92, 88, 98), Store = rgb(146, 92, 190), Fishery = rgb(70, 132, 168), Market = rgb(236, 176, 60), Fountain = rgb(120, 206, 226) }

local function share(value, center)
	return 0.5 + (value - center) / (HALF * 2)
end

-- Kde na mapě místo leží. marginX a marginY drží popisky uvnitř rámečku.
function MapView.Place(x, z, marginX, marginY)
	return UDim2.fromScale(math.clamp(share(x, region.CX), marginX or 0, 1 - (marginX or 0)), math.clamp(share(z, region.CZ), marginY or 0, 1 - (marginY or 0)))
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

-- Pro minimapu: stejné barvy, cesty se přimíchají rovnou. nil = hluboká voda.
function MapView.ColorAt(x, z, roads)
	local color = colorAt(x, z)
	if color and roads and WorldMap.Path(x, z) < 9 and WorldMap.Height(x, z) > WorldMap.WaterLevel then
		return PATH
	end
	return color
end

-- Krajina po řádcích, sousední políčka stejné hodnoty se spojí do jednoho pruhu.
local function strips(parent, columns, rows, pick, layer)
	for row = 0, rows - 1 do
		local from, value = 0, nil
		for column = 0, columns do
			local here = column < columns and pick(column, row) or nil
			if here ~= value then
				if value then
					Theme.New("Frame", {
						Position = UDim2.fromScale(from / columns, row / rows),
						Size = UDim2.new((column - from) / columns, 1, 1 / rows, 1),
						BackgroundColor3 = value,
						BorderSizePixel = 0,
						ZIndex = layer,
						Parent = parent,
					})
				end
				from, value = column, here
			end
		end
	end
end

local function createGround()
	local ground = Theme.New("Frame", { Name = "Ground", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	local cell = HALF * 2 / ROWS
	strips(ground, ROWS, ROWS, function(column, row)
		return colorAt(region.CX - HALF + (column + 0.5) * cell, region.CZ - HALF + (row + 0.5) * cell)
	end, 1)
	for _, points in ipairs(WorldMap.Roads) do
		for index = 1, WorldMap.ZoneAt(points[1].X, points[1].Z) == region and #points - 1 or 0 do
			local a, b = points[index], points[index + 1]
			local length = math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
			Theme.New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = MapView.Place((a.X + b.X) / 2, (a.Z + b.Z) / 2),
				Size = UDim2.new((length + 9) / (HALF * 2), 0, 11 / (HALF * 2), 2),
				Rotation = math.deg(math.atan2(b.Z - a.Z, b.X - a.X)),
				BackgroundColor3 = PATH,
				BorderSizePixel = 0,
				ZIndex = 4,
				Parent = ground,
			})
		end
	end
	if region.Id == "Forest" then
		dot(ground, 0, 0, 96, PATH, 4)
		-- Domy obchodníků a Finnovo molo jako natočené střechy.
		for _, building in ipairs(WorldMap.Buildings) do
			local round = building.Model == "Fountain"
			local roof = dot(ground, building.X, building.Z, building.Radius * (round and 1.3 or 1.15), ROOFS[building.Model] or PATH, 5)
			if not round then
				roof.UICorner.CornerRadius = UDim.new(0.18, 0)
				roof.Rotation = -building.Yaw
				Theme.New("Frame", { Name = "Ridge", BackgroundColor3 = (ROOFS[building.Model] or PATH):Lerp(Theme.Ink, 0.3), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.1), Parent = roof })
			end
		end
		for _, plank in ipairs({ { 14, -103, 6, 24 }, { 14, -110, 13, 6 } }) do
			local pier = dot(ground, plank[1], plank[2], 1, rgb(176, 130, 88), 5)
			pier.UICorner:Destroy()
			pier.Size = UDim2.fromScale(plank[3] / (HALF * 2), plank[4] / (HALF * 2))
		end
	elseif region.Id == "Volcano" then
		dot(ground, WorldMap.Crater.X, WorldMap.Crater.Z, 120, rgb(255, 138, 42), 4)
	end
	-- Náhoda s pevným semínkem, aby mapa vypadala pokaždé stejně.
	local seed = 7
	local function random()
		seed = (seed * 16807) % 2147483647
		return seed / 2147483647
	end
	for _ = 1, 320 do
		local x, z = region.CX + (random() * 2 - 1) * HALF, region.CZ + (random() * 2 - 1) * HALF
		local id = region.Id
		if (id == "Forest" or random() < 0.45) and WorldMap.Path(x, z) > 38 and x * x + z * z > 150 ^ 2 and WorldMap.Height(x, z) > WorldMap.WaterLevel + 4 then
			dot(ground, x, z, 34 + random() * 30, TREES[id]:Lerp(rgb(255, 255, 255), random() * 0.16), 5)
		end
	end
	return ground
end

local grounds = {} -- [kraj] = nakreslená krajina, kreslí se jen jednou

-- Mapa se staví jen jednou a mezi překresleními okna zůstává, aby se neztratilo přiblížení.
-- properties = rámeček mapy. Vrací objekt s metodami Show, Focus, Reset a ZoomBy.
function MapView.Create(properties)
	local values = { Name = "Map", BackgroundColor3 = WATER, BorderSizePixel = 0, ClipsDescendants = false }
	for name, value in pairs(properties) do
		if name ~= "Parent" then
			values[name] = value
		end
	end
	local map = Theme.New("Frame", values, { Theme.Corner(24), Theme.Stroke(Theme.Ink, 4, true) })
	grounds[region.Id] = grounds[region.Id] or createGround()
	local clip = Theme.New("CanvasGroup", { Name = "Clip", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = map }, { Theme.Corner(24) })
	local land = grounds[region.Id]:Clone()
	land.Parent = clip
	local fine = Theme.New("Frame", { Name = "Fine", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = land })
	-- Ikony jsou v samostatné vrstvě nad krajinou, posouvají se stejně, ale nezvětšují se.
	local window = Theme.New("Frame", { Name = "Window", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = map })
	-- Tlačítko přes celou mapu chytá tažení a nepustí kolečko do kamery.
	local surface = Theme.New("TextButton", { Name = "Surface", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = window })
	local pins = Theme.New("Frame", { Name = "Pins", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = window })

	local self = { Frame = map, Zoom = 1, X = 0.5, Y = 0.5 }
	local shown = { Zoom = 1, X = 0.5, Y = 0.5 } -- kde pohled právě je, plynule dojíždí k self
	local zonePins, people = {}, {}
	local moved, hovering = 0, false

	local function clamp()
		self.Zoom = math.clamp(self.Zoom, 1, MAX_ZOOM)
		local edge = 0.5 / self.Zoom
		self.X, self.Y = math.clamp(self.X, edge, 1 - edge), math.clamp(self.Y, edge, 1 - edge)
	end

	---------------------------------------------------------------- jemná krajina
	local tiles, tileCount = {}, 0
	local function drawTile()
		if shown.Zoom < FINE_ZOOM then
			fine.Visible = false
			return
		end
		fine.Visible = true
		local reach = 0.5 / shown.Zoom
		local bestKey, bestAway, bestColumn, bestRow = nil, math.huge, 0, 0
		for row = math.floor((shown.Y - reach) * TILES), math.floor((shown.Y + reach) * TILES) do
			for column = math.floor((shown.X - reach) * TILES), math.floor((shown.X + reach) * TILES) do
				local key = row * TILES + column
				if column >= 0 and row >= 0 and column < TILES and row < TILES and not tiles[key] then
					local away = ((column + 0.5) / TILES - shown.X) ^ 2 + ((row + 0.5) / TILES - shown.Y) ^ 2
					if away < bestAway then
						bestKey, bestAway, bestColumn, bestRow = key, away, column, row
					end
				end
			end
		end
		if not bestKey then
			return
		end
		if tileCount >= KEEP_TILES then
			for _, old in pairs(tiles) do
				old:Destroy()
			end
			tiles, tileCount = {}, 0
		end
		local tile = Theme.New("Frame", { Name = "Tile", BackgroundColor3 = WATER, BorderSizePixel = 0, Position = UDim2.fromScale(bestColumn / TILES, bestRow / TILES), Size = UDim2.new(1 / TILES, 1, 1 / TILES, 1) })
		local size = HALF * 2 / TILES
		local cell = size / TILE_CELLS
		strips(tile, TILE_CELLS, TILE_CELLS, function(column, row)
			return colorAt(region.CX - HALF + bestColumn * size + (column + 0.5) * cell, region.CZ - HALF + bestRow * size + (row + 0.5) * cell)
		end)
		tile.Parent = fine
		tiles[bestKey], tileCount = tile, tileCount + 1
	end

	---------------------------------------------------------------- pohled
	local function apply()
		local zoom = shown.Zoom
		local size = UDim2.fromScale(zoom, zoom)
		local position = UDim2.fromScale(0.5 - shown.X * zoom, 0.5 - shown.Y * zoom)
		land.Size, land.Position, pins.Size, pins.Position = size, position, size, position
		for id, pin in pairs(zonePins) do
			pin.Visible = id ~= "Village" or zoom < ZONES_UNTIL
		end
		for id, person in pairs(people) do
			local from = person.Near and VILLAGE_ZOOM or PEOPLE_ZOOM
			person.Pin.Visible = zoom >= from or person.Chosen or person.Always
			local size = person.Always and not person.Chosen and zoom < PEOPLE_ZOOM and 34 or 46
			person.Pin.Size = UDim2.fromOffset(size, size)
			person.Name.Visible = zoom >= from * 1.35 or person.Chosen
		end
	end

	-- Přiblíží mapu tak, aby místo pod myší zůstalo na místě. factor = kolikrát, px a py = podíl šířky a výšky.
	function self.ZoomBy(factor, px, py)
		px, py = px or 0.5, py or 0.5
		local x, y = self.X + (px - 0.5) / self.Zoom, self.Y + (py - 0.5) / self.Zoom
		self.Zoom = math.clamp(self.Zoom * factor, 1, MAX_ZOOM)
		self.X, self.Y = x - (px - 0.5) / self.Zoom, y - (py - 0.5) / self.Zoom
		clamp()
	end

	function self.Focus(x, z, zoom)
		self.Zoom, self.X, self.Y = math.max(self.Zoom, zoom), share(x, region.CX), share(z, region.CZ)
		clamp()
	end

	-- Přepne mapu na jiný kraj. Krajina se vymění, přiblížení začne od začátku.
	function self.SetZone(zone)
		if zone == region then
			return false
		end
		region, HALF = zone, zone.Half
		grounds[zone.Id] = grounds[zone.Id] or createGround()
		land:Destroy()
		land = grounds[zone.Id]:Clone()
		land.Parent = clip
		fine = Theme.New("Frame", { Name = "Fine", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = land })
		tiles, tileCount = {}, 0
		self.Reset()
		return true
	end
	function self.Zone()
		return region
	end

	function self.Reset()
		self.Zoom, self.X, self.Y = 1, 0.5, 0.5
		shown.Zoom, shown.X, shown.Y = 1, 0.5, 0.5
		apply()
	end

	-- Posune pohled k cíli hned (seconds = nil) nebo o kus.
	function self.Step(seconds)
		local part = seconds and 1 - math.exp(-seconds * 13) or 1
		if math.abs(self.Zoom - shown.Zoom) + math.abs(self.X - shown.X) + math.abs(self.Y - shown.Y) > 0.0002 then
			-- Zoom se mění v násobcích a střed s ním, aby místo pod myší neujíždělo.
			local zoom = shown.Zoom * (self.Zoom / shown.Zoom) ^ part
			local mix = math.abs(self.Zoom - shown.Zoom) > 0.001 and (1 / shown.Zoom - 1 / zoom) / (1 / shown.Zoom - 1 / self.Zoom) or part
			shown.X += (self.X - shown.X) * mix
			shown.Y += (self.Y - shown.Y) * mix
			shown.Zoom = zoom
			apply()
		end
		drawTile()
	end

	---------------------------------------------------------------- ovládání
	function self.Bounds()
		return map.AbsolutePosition, map.AbsoluteSize
	end
	local function place(position)
		local corner, size = self.Bounds()
		return (position.X - corner.X) / math.max(1, size.X), (position.Y - corner.Y) / math.max(1, size.Y)
	end
	local touches, last, spread = {}, nil, nil
	local MOUSE, TOUCH = Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch
	-- Táhnout jde i za ikonu, proto to hlásí každá z nich.
	local function press(input)
		if input.UserInputType == MOUSE or input.UserInputType == TOUCH then
			touches[input.UserInputType == TOUCH and input or MOUSE] = input.Position
			last, spread, moved = nil, nil, 0
		end
	end
	surface.InputBegan:Connect(press)
	surface.MouseEnter:Connect(function()
		hovering = true
	end)
	surface.MouseLeave:Connect(function()
		hovering = false
	end)

	local function middle()
		local sum, count, points = Vector2.zero, 0, {}
		for _, position in pairs(touches) do
			local point = Vector2.new(position.X, position.Y)
			sum += point
			count += 1
			table.insert(points, point)
		end
		return sum / math.max(1, count), count, count == 2 and (points[1] - points[2]).Magnitude or nil
	end

	local function onChanged(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			if not self.Open() then
				return
			end
			local px, py = place(input.Position)
			if px >= 0 and px <= 1 and py >= 0 and py <= 1 then
				self.ZoomBy(1.28 ^ input.Position.Z, px, py)
			end
			return
		end
		local key = input.UserInputType == TOUCH and input or input.UserInputType == Enum.UserInputType.MouseMovement and MOUSE or nil
		if not key or not touches[key] then
			return
		end
		touches[key] = input.Position
		local center, _, gap = middle()
		if last then
			local _, size = self.Bounds()
			local shift = center - last
			moved += shift.Magnitude
			self.X -= shift.X / math.max(1, size.X) / self.Zoom
			self.Y -= shift.Y / math.max(1, size.Y) / self.Zoom
			clamp()
		end
		if gap and spread and spread > 1 then
			moved += 20
			self.ZoomBy(gap / spread, place(center))
		end
		last, spread = center, gap
	end
	local connections = {
		UserInputService.InputChanged:Connect(onChanged),
		UserInputService.InputEnded:Connect(function(input)
			touches[input.UserInputType == TOUCH and input or MOUSE] = nil
			last, spread = nil, nil
		end),
	}

	local buttons = Theme.New("Frame", { Name = "Buttons", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(146, 44), ZIndex = 6, Parent = map }, { Theme.List("Horizontal", 7) })
	for order, info in ipairs({ { "In", "+", 1.7 }, { "Out", "-", 1 / 1.7 }, { "Me", "Me" } }) do
		Theme.Button({ Name = info[1], LayoutOrder = order, Size = UDim2.fromOffset(44, 44), Parent = buttons }, info[3] and Theme.Sets.Card or Theme.Sets.Red, { Text = info[2], TextSize = info[3] and 30 or 17, Radius = 14, Lip = 5 }, function()
			if info[3] then
				self.ZoomBy(info[3])
			elseif self.You then
				self.Focus(self.You.X, self.You.Z, VILLAGE_ZOOM * 1.4)
			end
		end)
	end

	---------------------------------------------------------------- hráč, trasa a Shelby
	local you = Theme.New("Frame", { Name = "You", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Theme.White, BorderSizePixel = 0, ZIndex = 9, Visible = false, Parent = pins }, {
		Theme.Corner(10),
		Theme.Stroke(Theme.Sets.Red.Main, 5, true),
	})
	local trail = Theme.New("Frame", { Name = "Trail", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = pins })
	local drawn = nil
	local function update()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local inside = root and root.Position.Y > 900 -- vnitřky domů jsou vysoko nad mapou
		local there = root ~= nil and not inside and WorldMap.ZoneAt(root.Position.X, root.Position.Z) == region
		you.Visible = there
		if there then
			self.You = root.Position
			you.Position = MapView.Place(root.Position.X, root.Position.Z)
		end
		local body = CollectionService:GetTagged("Trader")[1]
		local shelby = people.Shelby
		if shelby and body then
			shelby.Pin.Position = MapView.Place(body.Position.X, body.Position.Z)
			shelby.X, shelby.Z = body.Position.X, body.Position.Z
		end
		if drawn ~= Guide.Points then
			drawn = Guide.Points
			trail:ClearAllChildren()
			for index = 1, drawn and WorldMap.ZoneAt(drawn[1].X, drawn[1].Z) == region and #drawn or 0, 3 do
				local spot = dot(trail, drawn[index].X, drawn[index].Z, 1, Theme.Coin, 3)
				spot.Size = UDim2.fromOffset(7, 7)
			end
		end
	end

	---------------------------------------------------------------- cedulky
	local signature = nil
	-- places = vesnice a kraje, state = stav hráče, chosen = id vybraného místa, pick(id) = hráč na něco klikl.
	function self.Show(places, state, chosen, pick)
		local seen = state.Seen or {}
		local parts = { state.Level, chosen or "", region.Id }
		for id in pairs(seen) do
			table.insert(parts, id)
		end
		table.sort(parts, function(a, b)
			return tostring(a) < tostring(b)
		end)
		local now = table.concat(parts, ",")
		if now == signature then
			return
		end
		signature, drawn = now, nil
		for _, pin in pairs(zonePins) do
			pin:Destroy()
		end
		for _, person in pairs(people) do
			person.Pin:Destroy()
		end
		zonePins, people = {}, {}
		local function choose(id)
			return function()
				if moved < 8 then
					pick(id)
				end
			end
		end
		-- Cedulky: vesnice a tunely do sousedních krajů.
		local spots = { Village = region.Id == "Forest" and MapView.Place(0, -110) or nil }
		for _, portal in ipairs(WorldMap.Portals) do
			if portal.From == region.Id then
				spots[portal.To] = MapView.Place(portal.X, portal.Z, 0.14, 0.13)
				if portal.To == "Forest" then
					spots.Forest = nil
					spots.Village = MapView.Place(portal.X, portal.Z, 0.14, 0.13)
				end
			end
		end
		for _, info in ipairs(places) do
			if not spots[info.Id] then
				continue
			end
			local open = state.Level >= info.Level
			local known = info.Id == "Village" or seen[info.Id] == true
			local color = known and open and info.Color or rgb(77, 95, 89)
			local pin, face = Theme.Tile({ Name = info.Id, AnchorPoint = Vector2.new(0.5, 0.5), Position = spots[info.Id], Size = UDim2.fromOffset(known and 128 or 104, 38), ZIndex = info.Id == chosen and 7 or 5, Parent = pins }, { Main = color, Dark = color:Lerp(Theme.Ink, 0.35), Light = color:Lerp(Theme.White, 0.35) }, info.Id == chosen, choose(info.Id))
			pin.InputBegan:Connect(press)
			local row = Theme.New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -6), Parent = face }, { Theme.List("Horizontal", 3, "Center", "Center") })
			if not open then
				Icons.Model("IconLock", { LayoutOrder = 1, Size = UDim2.fromOffset(24, 24), Parent = row })
			end
			Theme.Label({ Name = "Caption", LayoutOrder = 2, Text = not open and "Level " .. info.Level or known and (info.Id == "Village" and region.Id ~= "Forest" and "Mosswood" or info.Name:gsub("^Mushroom ", "")) or "? ? ?", TextSize = 15, Outline = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
			zonePins[info.Id] = pin
		end
		for _, info in ipairs(Landmarks.Order) do
			if seen[info.Id] and (info.Zone or "Forest") == region.Id then
				local set = Theme.Sets[info.Set] or Theme.Sets.Teal
				local picked = info.Id == chosen
				local pin = Theme.New("TextButton", { Name = info.Id, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = MapView.Place(info.X, info.Z), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = set.Main, BorderSizePixel = 0, ZIndex = picked and 8 or 6, Parent = pins }, {
					Theme.Corner(23),
					Theme.Stroke(picked and Theme.Coin or Theme.White, picked and 5 or 3, true),
				})
				Icons.SpinOnHover(pin, Icons.Model(info.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -1), Size = UDim2.fromScale(0.92, 0.92), Parent = pin }))
				local name = Theme.Label({ Name = "Name", Text = info.Name, TextSize = 17, Outline = 2.5, Center = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 3), Size = UDim2.fromOffset(140, 20), Parent = pin })
				pin.InputBegan:Connect(press)
				pin.Activated:Connect(choose(info.Id))
				people[info.Id] = { Pin = pin, Name = name, X = info.X, Z = info.Z, Near = info.X ^ 2 + info.Z ^ 2 < VILLAGE ^ 2 and not info.Moving, Chosen = picked, Always = info.Moving == true }
			end
		end
		update()
		apply()
	end

	-- Kde na mapě je postava teď.
	function self.Where(id)
		return people[id] and people[id].X or nil, people[id] and people[id].Z or nil
	end

	self.Open = function()
		return true
	end
	table.insert(connections, RunService.Heartbeat:Connect(function(dt)
		if self.Open() then
			update()
			self.Step(dt)
		end
	end))
	map.Destroying:Connect(function()
		for _, connection in pairs(connections) do
			connection:Disconnect()
		end
	end)
	map.Parent = properties.Parent
	return self
end

return MapView
