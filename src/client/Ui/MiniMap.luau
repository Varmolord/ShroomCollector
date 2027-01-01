-- Minimapa vpravo nahoře: kousek krajiny kolem hráče, postavy, které zná, nepřátelé, ohně a ostatní hráči. Sever je nahoře.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Caves = require(Modules:WaitForChild("Caves"))
local Landmarks = require(Modules:WaitForChild("Landmarks"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Guide = require(script.Parent:WaitForChild("Guide"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MapView = require(script.Parent:WaitForChild("MapView"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local MiniMap = {}

local New = Theme.New
local SIZE = 176 -- vnitřek kolečka v pixelech
local SCALE = 0.585 -- pixelů na stud
local REACH = SIZE / 2 / SCALE
-- Podklad: tenké řádky, v každém plynulé přechody mezi vzorky krajiny.
local STEP, POINTS, BLOCKS = 10, MapView.Points, 2 -- studů mezi vzorky, vzorků v proužku, proužků v řádku
local ROW = 6 -- výška řádku ve studech
local ROWS = math.ceil(SIZE / SCALE / ROW) + 2
local REDRAW = 45 -- po kolika studech se znovu rozmístí cesty, řeky a stromy
local PINS = 26
local COLORS = { Enemy = Color3.fromRGB(226, 71, 76), Player = Color3.fromRGB(127, 208, 255), Party = Color3.fromRGB(143, 208, 111), Fire = Color3.fromRGB(255, 146, 60) }
local WHITE = Color3.new(1, 1, 1)

-- Barvy vzorků se pamatují, při chůzi se tak dopočítá jen nový okraj.
local known, size = {}, 0
local function colorOf(column, row)
	local key = column * 65536 + row
	if not known[key] then
		if size > 20000 then
			known, size = {}, 0
		end
		known[key] = MapView.Tone(column * STEP, row * ROW)
		size += 1
	end
	return known[key]
end

-- Kde na minimapě bod leží: posun od středu v pixelech, nebo nil, když je moc daleko.
function MiniMap.Spot(x, z, atX, atZ)
	local dx, dz = (x - atX) * SCALE, (z - atZ) * SCALE
	if dx * dx + dz * dz > (SIZE / 2 - 9) ^ 2 then
		return nil
	end
	return dx, dz
end

local function round(parent, properties)
	properties.BorderSizePixel, properties.Parent = 0, parent
	return New("Frame", properties, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
end

function MiniMap.Create(gui)
	local root = New("Frame", { Name = "MiniMap", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 14), Size = UDim2.fromOffset(SIZE + 18, SIZE + 42), BackgroundTransparency = 1, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	round(root, { Name = "Shadow", Position = UDim2.fromOffset(-2, 2), Size = UDim2.fromOffset(SIZE + 22, SIZE + 22), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.72 })
	local plate = round(root, { Name = "Plate", Size = UDim2.fromOffset(SIZE + 18, SIZE + 18), BackgroundColor3 = Theme.Ink, ZIndex = 2 })
	local view = New("CanvasGroup", { Name = "View", Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(SIZE, SIZE), BackgroundColor3 = MapView.Water, BorderSizePixel = 0, Parent = plate }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local land = New("Frame", { Name = "Land", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = view })
	local ground = New("Frame", { Name = "Ground", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = land })
	local scene = New("Frame", { Name = "Scene", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = land })
	local wide, tall = (POINTS - 1) * STEP * SCALE / SIZE, ROW * SCALE / SIZE
	local rows = {}
	for index = 1, ROWS do
		rows[index] = {}
		for block = 1, BLOCKS do
			rows[index][block] = MapView.Strip(ground, 0.5 + (block - 1 - BLOCKS / 2) * wide, 0.5 + (index - 1 - ROWS / 2) * tall, wide, tall)
		end
	end
	-- Okraj mapy jde do tmy, kolečko tak působí jako čočka.
	for index = 1, 3 do
		local inset = index * 3
		New("UIStroke", { Color = Theme.Ink, Thickness = inset * 2, Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = round(view, { Name = "Dusk", Position = UDim2.fromOffset(inset, inset), Size = UDim2.new(1, -inset * 2, 1, -inset * 2), BackgroundTransparency = 1, ZIndex = 3 }) })
	end

	-- Mosazný rám: světlá a tmavá obruč a zářezy světových stran.
	local rim = Theme.Stroke(WHITE, 4, true)
	New("UIGradient", { Rotation = 60, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Theme.Brass:Lerp(WHITE, 0.45)), ColorSequenceKeypoint.new(0.5, Theme.Brass), ColorSequenceKeypoint.new(1, Theme.Brass:Lerp(Theme.Ink, 0.45)) }), Parent = rim })
	rim.Parent = round(plate, { Name = "Rim", Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1, ZIndex = 3 })
	for index = 1, 7 do
		local angle = index / 8 * math.pi * 2
		local main = index % 2 == 0
		local out = (SIZE + 11) / 2
		New("Frame", { Name = "Notch", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.sin(angle) * out, 0.5, -math.cos(angle) * out), Size = main and UDim2.fromOffset(8, 8) or UDim2.fromOffset(4, 4), Rotation = math.deg(angle) + 45, BackgroundColor3 = main and Theme.Brass:Lerp(WHITE, 0.35) or Theme.Ink, BorderSizePixel = 0, ZIndex = 4, Parent = plate }, main and { Theme.Stroke(Theme.Ink, 1.5, true) } or {})
	end

	local marks = New("Frame", { Name = "Marks", BackgroundTransparency = 1, Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(SIZE, SIZE), ZIndex = 5, Parent = plate })
	local pins, badges = {}, {}
	for index = 1, PINS do
		pins[index] = New("Frame", { Name = "Pin", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(9, 9), BorderSizePixel = 0, Visible = false, ZIndex = 4, Parent = marks }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Theme.Stroke(Theme.Ink, 1.5, true) })
	end
	-- Postavy mají stejné odznaky jako na velké mapě, jen menší. Vzniknou, až když jsou poprvé potřeba.
	local function badge(id, icon, set)
		if not badges[id] then
			local frame = New("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = (Theme.Sets[set] or Theme.Sets.Teal).Main, BorderSizePixel = 0, ZIndex = 5, Parent = marks }, { New("UICorner", { CornerRadius = UDim.new(0.26, 0) }), Theme.Stroke(Theme.White, 2, true) })
			Icons.Model(icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.94), ZIndex = 5, Parent = frame })
			badges[id] = frame
		end
		return badges[id]
	end
	-- Cíl cesty: zlatý kosočtverec, za okrajem mapy drží na obruči.
	local goal = New("Frame", { Name = "Goal", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), Rotation = 45, BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Visible = false, ZIndex = 7, Parent = marks }, { Theme.Corner(2), Theme.Stroke(Theme.Ink, 2, true) })

	local arrow = MapView.Arrow(marks, 22, 6)
	local north = New("Frame", { Name = "North", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.fromOffset(25, 22), BackgroundColor3 = Theme.Brass, BorderSizePixel = 0, ZIndex = 6, Parent = plate }, { Theme.Corner(6), Theme.Stroke(Theme.Ink, 2, true) })
	Theme.Heading({ Text = "N", TextSize = 15, TextColor3 = Theme.Ink, Center = true, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = north })
	local name = Theme.Brassed({ Name = "Place", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, SIZE + 7), Size = UDim2.fromOffset(170, 28), ZIndex = 6, Parent = root }, 8)
	local caption = Theme.Heading({ Name = "Caption", Text = "", TextSize = 14, Center = true, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = name })

	local self = { Root = root, Seen = {} }

	---------------------------------------------------------------- cesty, řeky, stromy a střechy
	local pieces, used = {}, 0
	local atX, atZ, route = nil, nil, nil -- kolem jakého místa je nakresleno a s jakou trasou

	local function piece(x, z, width, height, color, layer, rotation, corner, transparency)
		used += 1
		local item = pieces[used]
		if not item then
			item = New("Frame", { Name = "Piece", AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Parent = scene }, { New("UICorner", {}) })
			pieces[used] = item
		end
		item.Position = UDim2.fromScale(0.5 + (x - atX) * SCALE / SIZE, 0.5 + (z - atZ) * SCALE / SIZE)
		item.Size = UDim2.fromScale(width * SCALE / SIZE, height * SCALE / SIZE)
		item.BackgroundColor3, item.ZIndex, item.Rotation, item.BackgroundTransparency, item.Visible = color, layer, rotation or 0, transparency or 0, true
		item.UICorner.CornerRadius = UDim.new(corner or 0.5, 0)
	end

	local function redraw(x, z)
		atX, atZ, route, used = x, z, Guide.Points, 0
		-- Trasa k cíli jen od místa, kde hráč je.
		local ahead = nil
		if route then
			local first, best = 1, math.huge
			for index, point in ipairs(route) do
				local away = (point.X - x) ^ 2 + (point.Z - z) ^ 2
				if away < best then
					first, best = index, away
				end
			end
			ahead = table.move(route, first, #route, 1, {})
		end
		local far = REACH + REDRAW + 20
		MapView.Lines(piece, x, z, far, 1, ahead)
		MapView.Woods(piece, x - far, z - far, x + far, z + far, function(tx, tz)
			return (tx - x) ^ 2 + (tz - z) ^ 2 < far * far
		end)
		for index = used + 1, #pieces do
			pieces[index].Visible = false
		end
	end

	local column, row = nil, nil

	function self.Update(state)
		self.Seen = state.Seen or {}
	end

	-- Pod zemí a v domech je kolem jen tma.
	function self.Place(position, yaw)
		local inside = position.Y > 900 or Caves.At(position) ~= nil
		local zone = WorldMap.ZoneAt(position.X, position.Z)
		caption.Text = inside and "Inside" or zone.Name
		land.Visible = not inside
		view.BackgroundColor3 = inside and Theme.PanelDark or MapView.Water
		arrow.Rotation = math.deg(yaw)
		if not inside then
			local nowColumn, nowRow = math.floor(position.X / STEP + 0.5), math.floor(position.Z / ROW + 0.5)
			if nowColumn ~= column or nowRow ~= row then
				column, row = nowColumn, nowRow
				for index, blocks in ipairs(rows) do
					for block, gradient in ipairs(blocks) do
						MapView.Paint(gradient, function(point)
							return colorOf(column + point + (block - 1 - BLOCKS / 2) * (POINTS - 1), row + index - math.ceil(ROWS / 2))
						end)
					end
				end
			end
			ground.Position = UDim2.fromScale((column * STEP - position.X) * SCALE / SIZE, ((row - math.ceil(ROWS / 2) + (ROWS + 1) / 2) * ROW - position.Z) * SCALE / SIZE)
			if not atX or (position.X - atX) ^ 2 + (position.Z - atZ) ^ 2 > REDRAW ^ 2 or route ~= Guide.Points then
				redraw(position.X, position.Z)
			end
			scene.Position = UDim2.fromScale((atX - position.X) * SCALE / SIZE, (atZ - position.Z) * SCALE / SIZE)
		end
		local count = 0
		local function pin(x, z, color, across)
			local dx, dz = MiniMap.Spot(x, z, position.X, position.Z)
			if dx and count < PINS then
				count += 1
				local item = pins[count]
				item.Position, item.Size, item.BackgroundColor3, item.Visible = UDim2.new(0.5, dx, 0.5, dz), UDim2.fromOffset(across, across), color, true
			end
		end
		local near = {}
		local function face(id, icon, set, x, z)
			local dx, dz = MiniMap.Spot(x, z, position.X, position.Z)
			if dx then
				near[id] = true
				badge(id, icon, set).Position = UDim2.new(0.5, dx, 0.5, dz)
			end
		end
		if not inside then
			for _, info in ipairs(Landmarks.Order) do
				if self.Seen[info.Id] and not info.Moving then
					face(info.Id, info.Icon, info.Set, info.X, info.Z)
				end
			end
			for index, trader in ipairs(CollectionService:GetTagged("Trader")) do
				face("Trader" .. index, "Trader", "Teal", trader.Position.X, trader.Position.Z)
			end
			for _, core in ipairs(CollectionService:GetTagged("Campfire")) do
				pin(core.Position.X, core.Position.Z, COLORS.Fire, 10)
			end
			for _, player in ipairs(Players:GetPlayers()) do
				local other = player ~= Players.LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if other then
					local party = player:GetAttribute("Party")
					pin(other.Position.X, other.Position.Z, party and party == Players.LocalPlayer:GetAttribute("Party") and COLORS.Party or COLORS.Player, 10)
				end
			end
		end
		for _, body in ipairs(CollectionService:GetTagged("Enemy")) do
			if math.abs(body.Position.Y - position.Y) < 60 then
				pin(body.Position.X, body.Position.Z, COLORS.Enemy, 8)
			end
		end
		for index = count + 1, PINS do
			pins[index].Visible = false
		end
		for id, item in pairs(badges) do
			item.Visible = near[id] == true
		end
		local last = not inside and Guide.Points and Guide.Points[#Guide.Points]
		goal.Visible = last and true or false
		if last then
			local dx, dz = (last.X - position.X) * SCALE, (last.Z - position.Z) * SCALE
			local away = math.sqrt(dx * dx + dz * dz)
			local fit = math.min(1, (SIZE / 2 - 2) / math.max(away, 0.01))
			goal.Position = UDim2.new(0.5, dx * fit, 0.5, dz * fit)
		end
	end

	function self.Start()
		task.spawn(function()
			while true do
				local character = Players.LocalPlayer.Character
				local part = character and character:FindFirstChild("HumanoidRootPart")
				if part and root.Visible and gui.Enabled then
					local look = part.CFrame.LookVector
					self.Place(part.Position, math.atan2(look.X, -look.Z))
				end
				task.wait(0.08)
			end
		end)
	end
	return self
end

MiniMap.Reach = REACH
return MiniMap
