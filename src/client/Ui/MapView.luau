-- Mapa kraje, ve kterém hráč právě je, poskládaná z rámečků podle WorldMap. Kolečkem nebo tlačítky se přibližuje, tažením posouvá.
-- Do ostatních krajů ukazuje jen tunely. Místa a postavy, které hráč ještě neobjevil, na mapě nejsou.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Landmarks = require(Modules:WaitForChild("Landmarks"))
local Farm = require(Modules:WaitForChild("Farm"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Guide = require(script.Parent:WaitForChild("Guide"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local MapView = {}

local region = WorldMap.Zones[1] -- kraj, který mapa ukazuje
local HALF = region.Half -- kolik studů od jeho středu
local ROWS, BLOCKS = 150, 8 -- na kolik řádků se krajina rozdělí a kolik úseků má řádek
local MAX_ZOOM = 10
local PEOPLE_ZOOM, VILLAGE_ZOOM = 1.6, 3.4 -- odkud jsou vidět postavy v krajích a odkud ty natěsnané ve vesnici
local ZONES_UNTIL = 2.4 -- potom už cedulky krajů jen překážejí
local VILLAGE = 170 -- jak daleko od studny se místo ještě počítá k vesnici
local FINE_ZOOM, TILES, TILE_CELLS, KEEP_TILES = 3, 11, 36, 20 -- zblízka se krajina dokreslí jemněji po dlaždicích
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

local ROOFS = { Tannery = rgb(196, 124, 62), Smithy = rgb(92, 88, 98), Store = rgb(146, 92, 190), Fishery = rgb(70, 132, 168), PorciniHouse = rgb(190, 146, 74), EnchanterHouse = rgb(96, 110, 176), Market = rgb(236, 176, 60), Fountain = rgb(120, 206, 226) }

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

local WHITE = Color3.new(1, 1, 1)

-- Barva podkladu i s jemnými fleky. Řeky a jejich břehy kreslí hladké čáry, podklad pod nimi zůstane zelený.
local function tone(x, z)
	local color = colorAt(x, z) or WATER
	local distance, width = WorldMap.RiverDistance(x, z)
	if (distance < width + 14 or distance < width + 40 and color == GROUND.Beach) and WorldMap.Height(x, z) > WorldMap.WaterLevel - 14 then
		color = GROUND[WorldMap.ZoneAt(x, z).Id]
	end
	local patch = math.noise(x / 46, z / 46, 3.7) + math.noise(x / 17, z / 17, 9.1) * 0.5
	color = color:Lerp(patch > 0 and WHITE or Theme.Ink, math.min(0.16, math.abs(patch) * 0.2))
	return color:Lerp(Theme.Ink, 0.16)
end
MapView.Tone = tone
MapView.Water = WATER

-- Jeden proužek podkladu: plynulý přechod přes POINTS vzorků krajiny. Vrací UIGradient.
local POINTS = 20
MapView.Points = POINTS
function MapView.Strip(parent, left, top, width, height)
	return Theme.New("UIGradient", { Name = "Colors", Parent = Theme.New("Frame", { Name = "Row", BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.fromScale(left, top), Size = UDim2.new(width, 1, height, 1), Parent = parent }) })
end
function MapView.Paint(gradient, pick)
	local keys = {}
	for point = 0, POINTS - 1 do
		keys[point + 1] = ColorSequenceKeypoint.new(point / (POINTS - 1), pick(point))
	end
	gradient.Color = ColorSequence.new(keys)
end

-- Čtverec krajiny od rohu x, z poskládaný z proužků.
local function strips(parent, x, z, across, blocks, rows)
	local step = across / blocks / (POINTS - 1)
	for row = 0, rows - 1 do
		for block = 0, blocks - 1 do
			MapView.Paint(MapView.Strip(parent, block / blocks, row / rows, 1 / blocks, 1 / rows), function(point)
				return tone(x + block * across / blocks + point * step, z + (row + 0.5) * across / rows)
			end)
		end
	end
end

-- Cesty, řeky, stromy a střechy do vzdálenosti far od místa atX, atZ. Kreslí je stejně velká mapa i minimapa.
-- piece(x, z, šířka, výška, barva, vrstva, natočení, zaoblení, průhlednost) položí jeden kousek, thick = kolikrát silnější mají být čáry.
local GRID = 42 -- rozestup stromů
function MapView.Lines(piece, atX, atZ, far, thick, route)
	-- Čára se zaoblenými konci a okrajem jiné barvy.
	local function line(a, b, width, color, edge, layer, rim)
		local dx, dz = b.X - a.X, b.Z - a.Z
		local length = math.sqrt(dx * dx + dz * dz)
		local along = length > 0 and math.clamp(((atX - a.X) * dx + (atZ - a.Z) * dz) / (length * length), 0, 1) or 0
		if length > WorldMap.Jump or (a.X + dx * along - atX) ^ 2 + (a.Z + dz * along - atZ) ^ 2 > (far + width) ^ 2 then
			return
		end
		local x, z, angle = (a.X + b.X) / 2, (a.Z + b.Z) / 2, math.deg(math.atan2(dz, dx))
		if edge then
			piece(x, z, length + width + rim * 2, width + rim * 2, edge, layer, angle)
		end
		piece(x, z, length + width, width, color, layer + 1, angle)
	end
	local function near(x, z, more)
		return (x - atX) ^ 2 + (z - atZ) ^ 2 < (far + more) ^ 2
	end

	local shore, water = GROUND.Beach:Lerp(Theme.Ink, 0.24), SHALLOW:Lerp(Theme.Ink, 0.16)
	for _, points in ipairs(WorldMap.Rivers) do
		for index = 1, #points - 1 do
			local a, b = points[index], points[index + 1]
			line(a, b, (a.Width + b.Width) * 0.72 + 5, WorldMap.IsFrozen(a.X, a.Z) and ICE or water, shore, 1, 3)
		end
	end
	local path, verge = PATH:Lerp(Theme.Ink, 0.1), PATH:Lerp(Theme.Ink, 0.5)
	for _, points in ipairs(WorldMap.Roads) do
		for index = 1, #points - 1 do
			line(points[index], points[index + 1], 9 * thick, path, verge, 3, 2 * thick)
		end
	end
	for _, bridge in ipairs(WorldMap.Bridges) do
		local a, b = bridge.From, bridge.To
		if near(a.X, a.Z, 50) then
			local dx, dz = b.X - a.X, b.Z - a.Z
			for plank = 1, 7 do
				piece(a.X + dx * plank / 8, a.Z + dz * plank / 8, 4, 14 * thick, rgb(132, 88, 54), 5, math.deg(math.atan2(dz, dx)), 0.2)
			end
		end
	end
	for index = 1, route and #route - 1 or 0 do
		line(route[index], route[index + 1], 4.5 * thick, Theme.Gold, nil, 5)
	end
	if near(40, 60, 250) then
		-- Dlážděné náměstí a uličky.
		for _, street in ipairs(WorldMap.Streets) do
			for index = 1, #street - 1 do
				line({ X = street[index][1], Z = street[index][2] }, { X = street[index + 1][1], Z = street[index + 1][2] }, 8, path, nil, 3)
			end
		end
		piece(0, 0, 72, 72, verge, 3)
		piece(0, 0, 67, 67, rgb(168, 160, 148), 4)
		-- Domy obchodníků a Finnovo molo jako natočené střechy.
		for _, building in ipairs(WorldMap.Buildings) do
			local roof, side = ROOFS[building.Model] or verge, building.Radius * 1.15
			if building.Model == "Fountain" then
				piece(building.X, building.Z, side + 4, side + 4, rgb(150, 146, 140), 6)
				piece(building.X, building.Z, side, side, roof, 7)
			else
				piece(building.X + 2, building.Z + 3, side + 3, side + 3, Theme.Ink, 6, -building.Yaw, 0.12, 0.6)
				piece(building.X, building.Z, side + 3, side + 3, roof:Lerp(Theme.Ink, 0.55), 7, -building.Yaw, 0.12)
				piece(building.X, building.Z, side, side, roof, 8, -building.Yaw, 0.1)
				piece(building.X, building.Z, side, side * 0.14, roof:Lerp(WHITE, 0.35), 9, -building.Yaw, 0)
			end
		end
		for _, house in ipairs(WorldMap.Houses) do
			local side = house.Radius * 1.2
			piece(house.X, house.Z, side + 3, side * 0.8 + 3, rgb(66, 44, 34), 7, -house.Yaw, 0.1)
			piece(house.X, house.Z, side, side * 0.8, rgb(150, 92, 62), 8, -house.Yaw, 0.08)
			piece(house.X, house.Z, side, side * 0.1, rgb(206, 148, 110), 9, -house.Yaw, 0)
		end
		-- Pole na farmě.
		for index, field in ipairs(Farm.Fields) do
			piece(field.X, field.Z, 30, 12, rgb(112, 78, 52), 5, 0, 0.04)
			for row = 1, Farm.Rows do
				piece(field.X, Farm.Row(field, row).Z, 28, 2, ({ rgb(226, 190, 70), rgb(232, 130, 52), rgb(104, 150, 66) })[index], 6, 0, 0)
			end
		end
		piece(14, -103, 6, 24, rgb(150, 108, 70), 6, 0, 0)
		piece(14, -110, 13, 6, rgb(150, 108, 70), 6, 0, 0)
	end
	if near(WorldMap.Crater.X, WorldMap.Crater.Z, 80) then
		piece(WorldMap.Crater.X, WorldMap.Crater.Z, 120, 120, rgb(196, 84, 40), 4)
		piece(WorldMap.Crater.X, WorldMap.Crater.Z, 100, 100, rgb(255, 138, 42), 5)
	end
end

-- Stromy mají pevné místo v mřížce, takže jsou na obou mapách stejné a při chůzi neposkakují.
-- inside(x, z) = patří strom do kresleného místa, coarse = kolikrát řidší a větší mají být (celý kraj najednou).
function MapView.Woods(piece, left, top, right, bottom, inside, coarse)
	local grid = GRID * (coarse or 1)
	for row = math.floor(top / grid) - 1, math.ceil(bottom / grid) do
		for column = math.floor(left / grid) - 1, math.ceil(right / grid) do
			local dice = math.abs(math.sin(column * 127.1 + row * 311.7) * 43758.5) % 1
			local second, third = dice * 57.3 % 1, dice * 911.7 % 1
			local x, z = (column + second * 0.9) * grid, (row + third * 0.9) * grid
			if inside(x, z) then
				local id = WorldMap.ZoneAt(x, z).Id
				local crown = (20 + third * 20) * (coarse or 1) ^ 0.7
				local river, width = WorldMap.RiverDistance(x, z)
				if dice < (id == "Forest" and 0.72 or 0.34) and not WorldMap.InTown(x, z, 6) and WorldMap.Path(x, z) > 9 + crown * 0.55 and river > width + 6 + crown * 0.5 and WorldMap.Height(x, z) > WorldMap.WaterLevel + 4 then
					local color = TREES[id]:Lerp(second > 0.5 and WHITE or Theme.Ink, 0.04 + second * 0.14)
					piece(x + crown * 0.07, z + crown * 0.13, crown, crown, Theme.Ink, 6, 0, 0.5, 0.65)
					piece(x, z, crown, crown, color, 7)
					piece(x - crown * 0.14, z - crown * 0.16, crown * 0.5, crown * 0.5, color:Lerp(WHITE, 0.17), 8)
				end
			end
		end
	end
end

-- Šipka hráče, na obou mapách stejná: trojúhelník s vykrojením, poskládaný z proužků.
function MapView.Arrow(parent, across, layer)
	local arrow = Theme.New("Frame", { Name = "Arrow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(across, across), BackgroundTransparency = 1, ZIndex = layer, Parent = parent })
	Theme.New("Frame", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = arrow }, { Theme.New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	for shade = 1, 2 do
		local edge = shade == 1 and 2 or 0
		for index = 0, 15 + edge do
			local width = (index + 1) * 0.92 + edge * 1.6
			local notch = math.max(0, (index - 10 - edge) * 2.2)
			for _, side in ipairs(notch > 0 and { -1, 1 } or { 0 }) do
				local part = notch > 0 and (width - notch) / 2 or width
				if part > 0 then
					Theme.New("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5 + side * (notch + part) / 2 / 22, (index + 2 - edge) / 22), Size = UDim2.fromScale(part / 22, 1.6 / 22), BackgroundColor3 = shade == 1 and Theme.Ink or WHITE, BorderSizePixel = 0, ZIndex = shade + 1, Parent = arrow })
				end
			end
		end
	end
	return arrow
end

-- Pokládá kousky do rámečku, který ukazuje čtverec krajiny od rohu left, top.
local function painter(parent, left, top, across)
	return function(x, z, width, height, color, layer, rotation, corner, transparency)
		local u, v = (x - left) / across, (z - top) / across
		local margin = width / across
		if u > -margin and u < 1 + margin and v > -margin and v < 1 + margin then
			local item = Theme.New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(u, v),
				Size = UDim2.fromScale(width / across, height / across),
				BackgroundColor3 = color,
				BackgroundTransparency = transparency or 0,
				BorderSizePixel = 0,
				Rotation = rotation or 0,
				ZIndex = layer,
				Parent = parent,
			})
			if corner ~= 0 then
				Theme.New("UICorner", { CornerRadius = UDim.new(corner or 0.5, 0), Parent = item })
			end
		end
	end
end

local function createGround()
	local ground = Theme.New("Frame", { Name = "Ground", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	strips(Theme.New("Frame", { Name = "Base", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = ground }), region.CX - HALF, region.CZ - HALF, HALF * 2, BLOCKS, ROWS)
	-- Far se ukazuje zdálky (silnější cesty, méně stromů), Near zblízka, kdy stromy přidají dlaždice.
	for _, info in ipairs({ { "Far", 2.1 }, { "Near", 1 } }) do
		local layer = Theme.New("Frame", { Name = info[1], BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Visible = info[1] == "Far", Parent = ground })
		local piece = painter(layer, region.CX - HALF, region.CZ - HALF, HALF * 2)
		MapView.Lines(piece, region.CX, region.CZ, HALF * 1.45, info[2])
		if info[1] == "Far" then
			MapView.Woods(piece, region.CX - HALF, region.CZ - HALF, region.CX + HALF, region.CZ + HALF, function(x, z)
				return math.abs(x - region.CX) < HALF - 20 and math.abs(z - region.CZ) < HALF - 20
			end, 2.6)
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
		local tile = Theme.New("Frame", { Name = "Tile", ClipsDescendants = true, BackgroundColor3 = WATER, BorderSizePixel = 0, Position = UDim2.fromScale(bestColumn / TILES, bestRow / TILES), Size = UDim2.new(1 / TILES, 1, 1 / TILES, 1) })
		local size = HALF * 2 / TILES
		local left, top = region.CX - HALF + bestColumn * size, region.CZ - HALF + bestRow * size
		strips(tile, left, top, size, 2, TILE_CELLS)
		-- Strom na hraně patří oběma dlaždicím, jinak by ho sousední překryla.
		MapView.Woods(painter(Theme.New("Frame", { Name = "Woods", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = tile }), left, top, size), left - 25, top - 25, left + size + 25, top + size + 25, function(x, z)
			return x > left - 25 and z > top - 25 and x < left + size + 25 and z < top + size + 25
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
		land.Far.Visible, land.Near.Visible = zoom < FINE_ZOOM, zoom >= FINE_ZOOM
		for id, pin in pairs(zonePins) do
			pin.Visible = id ~= "Village" or zoom < ZONES_UNTIL
		end
		for id, person in pairs(people) do
			local from = person.Near and VILLAGE_ZOOM or PEOPLE_ZOOM
			person.Pin.Visible = zoom >= from or person.Chosen or person.Always
			local size = person.Always and not person.Chosen and zoom < PEOPLE_ZOOM and 30 or zoom < VILLAGE_ZOOM and 36 or 46
			person.Pin.Size = UDim2.fromOffset(size, size)
			person.Pin.UICorner.CornerRadius = UDim.new(0.26, 0)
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

	-- Tlačítka si sednou do rohu, ve kterém není žádný tunel.
	local function seat()
		local best, bestAway = nil, -1
		for _, corner in ipairs({ { 1, 1 }, { 1, 0 }, { 0, 1 }, { 0, 0 } }) do
			local away = math.huge
			for _, portal in ipairs(WorldMap.Portals) do
				if portal.From == region.Id then
					local spot = MapView.Place(portal.X, portal.Z, 0.14, 0.13)
					-- Lišta je široká, vodorovná vzdálenost se proto počítá od jejího středu.
					local dx, dy = spot.X.Scale - (corner[1] == 1 and 0.83 or 0.17), spot.Y.Scale - (corner[2] == 1 and 0.93 or 0.07)
					away = math.min(away, dx * dx * 0.3 + dy * dy)
				end
			end
			if away > bestAway then
				best, bestAway = corner, away
			end
		end
		buttons.AnchorPoint = Vector2.new(best[1], best[2])
		buttons.Position = UDim2.new(best[1], best[1] == 1 and -12 or 12, best[2], best[2] == 1 and -12 or 12)
	end
	seat()

	---------------------------------------------------------------- hráč, trasa a Shelby
	local you = MapView.Arrow(pins, 30, 9)
	you.Name, you.Visible = "You", false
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
			local look = root.CFrame.LookVector
			you.Rotation = math.deg(math.atan2(look.X, -look.Z))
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
		seat()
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
