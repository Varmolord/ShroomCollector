-- Minimapa vpravo nahoře: kousek krajiny kolem hráče, postavy, které zná, nepřátelé, ohně a ostatní hráči. Sever je nahoře.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Caves = require(Modules:WaitForChild("Caves"))
local Landmarks = require(Modules:WaitForChild("Landmarks"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local MapView = require(script.Parent:WaitForChild("MapView"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local MiniMap = {}

local New = Theme.New
local SIZE = 158 -- vnitřek kolečka v pixelech
local CELLS = 19 -- políček na šířku, jedno navíc na plynulé posouvání
local STUDS = 15 -- kolik studů má jedno políčko
local PIXEL = SIZE / (CELLS - 1)
local REACH = (CELLS - 1) * STUDS / 2
local PINS = 26
local WATER = Color3.fromRGB(56, 134, 164)
local COLORS = { Enemy = Color3.fromRGB(226, 71, 76), Npc = Color3.fromRGB(255, 210, 74), Player = Color3.fromRGB(127, 208, 255), Fire = Color3.fromRGB(255, 146, 60) }

-- Barvy políček se pamatují, při chůzi se tak dopočítá jen nový okraj.
local known, size = {}, 0
local function colorOf(column, row)
	local key = column * 65536 + row
	if not known[key] then
		if size > 20000 then
			known, size = {}, 0
		end
		known[key] = (MapView.ColorAt((column + 0.5) * STUDS, (row + 0.5) * STUDS, true) or WATER):Lerp(Theme.Ink, 0.22)
		size += 1
	end
	return known[key]
end

-- Kde na minimapě bod leží: posun od středu v pixelech, nebo nil, když je moc daleko.
function MiniMap.Spot(x, z, atX, atZ)
	local dx, dz = (x - atX) / STUDS * PIXEL, (z - atZ) / STUDS * PIXEL
	if dx * dx + dz * dz > (SIZE / 2 - 7) ^ 2 then
		return nil
	end
	return dx, dz
end

function MiniMap.Create(gui)
	local root = New("Frame", { Name = "MiniMap", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 12), Size = UDim2.fromOffset(SIZE + 14, SIZE + 40), BackgroundTransparency = 1, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local plate = New("Frame", { Name = "Plate", Size = UDim2.fromOffset(SIZE + 14, SIZE + 14), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = root }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Theme.Stroke(Theme.Ink, 2, true) })
	local view = New("CanvasGroup", { Name = "View", Position = UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(SIZE, SIZE), BackgroundColor3 = WATER, BorderSizePixel = 0, Parent = plate }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	New("Frame", { Name = "Rim", Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(SIZE + 4, SIZE + 4), BackgroundTransparency = 1, ZIndex = 3, Parent = plate }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Theme.Stroke(Theme.Brass, 4, true) })
	local land = New("Frame", { Name = "Land", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = view })
	local cells = {}
	for row = 1, CELLS do
		cells[row] = {}
		for column = 1, CELLS do
			cells[row][column] = New("Frame", { Name = "Cell", BorderSizePixel = 0, BackgroundColor3 = WATER, Position = UDim2.fromOffset(math.floor((column - 1) * PIXEL), math.floor((row - 1) * PIXEL)), Size = UDim2.fromOffset(math.ceil(PIXEL) + 1, math.ceil(PIXEL) + 1), Parent = land })
		end
	end
	local pins = {}
	for index = 1, PINS do
		pins[index] = New("Frame", { Name = "Pin", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(9, 9), BorderSizePixel = 0, Visible = false, ZIndex = 4, Parent = view }, { Theme.Corner(5), Theme.Stroke(Theme.Ink, 1.5, true) })
	end
	-- Šipka hráče ze dvou proužků.
	local arrow = New("Frame", { Name = "Arrow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 18), BackgroundTransparency = 1, ZIndex = 5, Parent = view })
	for _, side in ipairs({ -1, 1 }) do
		New("Frame", { Name = "Half", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * 3, 0.5, 0), Size = UDim2.fromOffset(5, 17), Rotation = side * -24, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5, Parent = arrow }, { Theme.Corner(2), Theme.Stroke(Theme.Ink, 1.5, true) })
	end
	local north = New("Frame", { Name = "North", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -5), Size = UDim2.fromOffset(23, 20), BackgroundColor3 = Theme.Brass, BorderSizePixel = 0, ZIndex = 5, Parent = plate }, { Theme.Corner(5) })
	Theme.Heading({ Text = "N", TextSize = 14, TextColor3 = Theme.Ink, Center = true, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = north })
	local name = Theme.Brassed({ Name = "Place", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, SIZE + 1), Size = UDim2.fromOffset(164, 27), ZIndex = 6, Parent = root }, 7)
	local caption = Theme.Heading({ Name = "Caption", Text = "", TextSize = 14, Center = true, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = name })

	local self = { Root = root, Seen = {} }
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
		view.BackgroundColor3 = inside and Theme.PanelDark or WATER
		arrow.Rotation = math.deg(yaw)
		local nowColumn, nowRow = math.floor(position.X / STUDS), math.floor(position.Z / STUDS)
		if not inside and (nowColumn ~= column or nowRow ~= row) then
			column, row = nowColumn, nowRow
			for r = 1, CELLS do
				for c = 1, CELLS do
					cells[r][c].BackgroundColor3 = colorOf(column + c - (CELLS + 1) / 2, row + r - (CELLS + 1) / 2)
				end
			end
		end
		local slip = (CELLS * PIXEL - SIZE) / 2
		land.Position = UDim2.fromOffset(-slip - (position.X / STUDS - math.floor(position.X / STUDS) - 0.5) * PIXEL, -slip - (position.Z / STUDS - math.floor(position.Z / STUDS) - 0.5) * PIXEL)
		local used = 0
		local function pin(x, z, color, size)
			local dx, dz = MiniMap.Spot(x, z, position.X, position.Z)
			if dx and used < PINS then
				used += 1
				local item = pins[used]
				item.Position, item.Size, item.BackgroundColor3, item.Visible = UDim2.new(0.5, dx, 0.5, dz), UDim2.fromOffset(size, size), color, true
			end
		end
		if not inside then
			for _, info in ipairs(Landmarks.Order) do
				if self.Seen[info.Id] and not info.Moving then
					pin(info.X, info.Z, COLORS.Npc, 10)
				end
			end
			for _, trader in ipairs(CollectionService:GetTagged("Trader")) do
				pin(trader.Position.X, trader.Position.Z, COLORS.Npc, 10)
			end
			for _, core in ipairs(CollectionService:GetTagged("Campfire")) do
				pin(core.Position.X, core.Position.Z, COLORS.Fire, 9)
			end
			for _, player in ipairs(Players:GetPlayers()) do
				local other = player ~= Players.LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if other then
					pin(other.Position.X, other.Position.Z, COLORS.Player, 9)
				end
			end
		end
		for _, body in ipairs(CollectionService:GetTagged("Enemy")) do
			if math.abs(body.Position.Y - position.Y) < 60 then
				pin(body.Position.X, body.Position.Z, COLORS.Enemy, 8)
			end
		end
		for index = used + 1, PINS do
			pins[index].Visible = false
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
