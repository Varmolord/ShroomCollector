-- Barvy, písmo a stavebnice pro UI. Všechno je z obyčejných rámečků, obrázky nejsou potřeba.
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Theme = {}

local rgb = Color3.fromRGB

Theme.Ink = rgb(28, 43, 42)
Theme.Panel = rgb(36, 70, 63)
Theme.PanelDark = rgb(26, 53, 47)
Theme.Card = rgb(51, 89, 79)
Theme.Track = rgb(58, 90, 80)
Theme.Muted = rgb(200, 222, 211)
Theme.White = Color3.new(1, 1, 1)
Theme.Coin = rgb(255, 215, 94)
Theme.Teal = rgb(127, 224, 212)
Theme.Title = Enum.Font.FredokaOne

-- Každá barva má tři odstíny: plochu, spodní hranu a světlo nahoře.
Theme.Sets = {
	Red = { Main = rgb(232, 85, 59), Dark = rgb(184, 58, 38), Light = rgb(255, 138, 107) },
	Gold = { Main = rgb(245, 169, 28), Dark = rgb(196, 125, 11), Light = rgb(255, 211, 106) },
	Blue = { Main = rgb(61, 149, 220), Dark = rgb(37, 105, 166), Light = rgb(134, 198, 245) },
	Green = { Main = rgb(84, 181, 69), Dark = rgb(53, 128, 43), Light = rgb(150, 222, 127) },
	Teal = { Main = rgb(47, 156, 146), Dark = rgb(31, 113, 106), Light = rgb(111, 211, 200) },
	Purple = { Main = rgb(167, 88, 224), Dark = rgb(122, 54, 173), Light = rgb(207, 151, 247) },
	Grey = { Main = rgb(111, 133, 125), Dark = rgb(83, 103, 95), Light = rgb(143, 166, 157) },
	Crimson = { Main = rgb(212, 42, 63), Dark = rgb(156, 26, 44), Light = rgb(255, 115, 130) },
	Wood = { Main = rgb(138, 98, 68), Dark = rgb(101, 69, 46), Light = rgb(176, 131, 96) },
	Slot = { Main = rgb(58, 42, 32), Dark = rgb(40, 28, 21), Light = rgb(44, 31, 23) },
	Chosen = { Main = rgb(255, 241, 201), Dark = rgb(255, 198, 46), Light = rgb(255, 255, 255) },
	Panel = { Main = Theme.Panel, Dark = Theme.PanelDark, Light = rgb(58, 100, 90) },
	Card = { Main = Theme.Card, Dark = rgb(40, 72, 63), Light = rgb(72, 114, 102) },
}
Theme.Red, Theme.Green, Theme.Gold = Theme.Sets.Red.Main, Theme.Sets.Green.Main, rgb(255, 198, 46)
Theme.Blue, Theme.Purple = Theme.Sets.Blue.Main, Theme.Sets.Purple.Main

Theme.Rarity = {
	Common = { Main = rgb(138, 154, 160), Dark = rgb(104, 120, 128), Light = rgb(178, 191, 196) },
	Uncommon = Theme.Sets.Green,
	Rare = Theme.Sets.Blue,
	Epic = Theme.Sets.Purple,
	Legendary = Theme.Sets.Gold,
	Mythic = { Main = rgb(236, 60, 110), Dark = rgb(172, 30, 78), Light = rgb(255, 140, 176) },
	["Forest fruit"] = { Main = rgb(92, 116, 214), Dark = rgb(61, 83, 173), Light = rgb(143, 162, 240) },
	["Squirrel loot"] = { Main = rgb(185, 121, 63), Dark = rgb(138, 85, 40), Light = rgb(220, 164, 110) },
	["Shelby's lost item"] = Theme.Sets.Teal,
	["Stolen"] = { Main = rgb(122, 54, 100), Dark = rgb(86, 34, 72), Light = rgb(176, 96, 150) },
	["Meal"] = { Main = rgb(196, 122, 74), Dark = rgb(146, 86, 48), Light = rgb(232, 172, 124) },
	["Fine meal"] = Theme.Sets.Gold,
	["Sharp find"] = { Main = rgb(224, 178, 60), Dark = rgb(166, 126, 32), Light = rgb(250, 214, 120) },
	["Tree fruit"] = { Main = rgb(214, 104, 92), Dark = rgb(165, 70, 62), Light = rgb(242, 152, 140) },
}

function Theme.New(class, properties, children)
	local item = Instance.new(class)
	for name, value in pairs(properties) do
		if name ~= "Parent" then
			item[name] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = item
	end
	item.Parent = properties.Parent
	return item
end

local New = Theme.New

function Theme.Corner(radius)
	return New("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Theme.Stroke(color, thickness, forBorder)
	return New("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = forBorder and Enum.ApplyStrokeMode.Border or Enum.ApplyStrokeMode.Contextual,
	})
end

function Theme.Padding(x, y)
	return New("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	})
end

function Theme.List(direction, gap, horizontal, vertical)
	return New("UIListLayout", {
		FillDirection = Enum.FillDirection[direction],
		Padding = UDim.new(0, gap),
		HorizontalAlignment = Enum.HorizontalAlignment[horizontal or "Left"],
		VerticalAlignment = Enum.VerticalAlignment[vertical or "Top"],
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

-- Popisek. Outline = tloušťka tmavého obrysu, Center = zarovnat na střed.
function Theme.Label(properties)
	local defaults = {
		BackgroundTransparency = 1,
		Font = Theme.Title,
		TextColor3 = Theme.White,
		TextSize = 18,
		TextXAlignment = properties.Center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
	}
	local outline = properties.Outline
	for name, value in pairs(properties) do
		if name ~= "Outline" and name ~= "Center" then
			defaults[name] = value
		end
	end
	return New("TextLabel", defaults, outline and { Theme.Stroke(Theme.Ink, outline) } or {})
end

-- Delší text, který se zalamuje.
function Theme.Text(properties)
	local defaults = {
		Font = Enum.Font.GothamBold,
		TextColor3 = Theme.Muted,
		TextSize = 14,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	}
	for name, value in pairs(properties) do
		defaults[name] = value
	end
	return Theme.Label(defaults)
end

-- Plastická kostka: tmavý obrys, spodní hrana a světlý proužek nahoře.
function Theme.Block(properties, set, radius, lip, border)
	local values = { BorderSizePixel = 0, BackgroundColor3 = set.Dark }
	for name, value in pairs(properties) do
		if name ~= "Parent" then
			values[name] = value
		end
	end
	local block = New("Frame", values, {
		Theme.Corner(radius),
		Theme.Stroke(Theme.Ink, border or 3, true),
		New("Frame", { Name = "Light", ZIndex = 0, BorderSizePixel = 0, BackgroundColor3 = set.Light, Size = UDim2.new(1, 0, 1, -lip) }, { Theme.Corner(radius) }),
		New("Frame", { Name = "Main", ZIndex = 0, BorderSizePixel = 0, BackgroundColor3 = set.Main, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 1, -lip - 3) }, { Theme.Corner(radius) }),
	})
	block.Parent = properties.Parent
	return block
end

function Theme.Paint(block, set)
	block.BackgroundColor3 = set.Dark
	block.Light.BackgroundColor3 = set.Light
	block.Main.BackgroundColor3 = set.Main
end

-- Tlačítko. content = { Text, TextSize, Icon, IconSize, Radius, Lip }. Vrací tlačítko a jeho plochu na další obsah.
function Theme.Button(properties, set, content, onActivated)
	local values = { BackgroundTransparency = 1, Text = "", AutoButtonColor = false }
	for name, value in pairs(properties) do
		if name ~= "Parent" then
			values[name] = value
		end
	end
	local button = New("TextButton", values)
	local face = Theme.Block({ Name = "Face", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = button }, set, content.Radius or 18, content.Lip or 7)
	if content.Text then
		local row = New("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -(content.Lip or 7) + 1), Parent = face }, {
			Theme.List("Horizontal", 6, "Center", "Center"),
		})
		if content.Icon then
			local size = content.IconSize or 32
			Icons.SpinOnHover(button, Icons.Model(content.Icon, { LayoutOrder = 1, Size = UDim2.fromOffset(size, size), Parent = row }))
		end
		Theme.Label({ Name = "Caption", LayoutOrder = 2, Text = content.Text, TextSize = content.TextSize or 24, Outline = 2.5, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
	end
	if onActivated then
		local function press(offset)
			TweenService:Create(face, TweenInfo.new(0.08), { Position = UDim2.new(0.5, 0, 0.5, offset) }):Play()
		end
		button.MouseButton1Down:Connect(function()
			press(4)
		end)
		button.MouseButton1Up:Connect(function()
			press(0)
		end)
		button.MouseEnter:Connect(function()
			press(-2)
			Sounds.Play("UiHover")
		end)
		button.MouseLeave:Connect(function()
			press(0)
		end)
		button.Activated:Connect(function()
			Motion.Bump(face, 0.08)
			Sounds.Play("UiClick", Sounds.Vary(0.05))
			onActivated()
		end)
	end
	button.Parent = properties.Parent
	return button, face
end

-- Ukazatel s textem uprostřed. Vrací rámeček, výplň a popisek.
function Theme.Bar(properties, color, light, textSize)
	local values = { BackgroundColor3 = Theme.Ink, BorderSizePixel = 0 }
	for name, value in pairs(properties) do
		if name ~= "Parent" then
			values[name] = value
		end
	end
	local fill = New("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ClipsDescendants = true }, {
		New("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		New("Frame", { Name = "Shine", BackgroundColor3 = light, BorderSizePixel = 0, Position = UDim2.new(0, 3, 0, 0), Size = UDim2.new(1, -6, 0.24, 0) }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
	})
	local label = Theme.Label({ Name = "Value", Text = "", TextSize = textSize, Outline = 2, Center = true, ZIndex = 3, Size = UDim2.fromScale(1, 1) })
	local bar = New("Frame", values, {
		New("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		New("Frame", { Name = "Inside", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6) }, { fill }),
		label,
	})
	bar.Parent = properties.Parent
	return bar, fill, label
end

function Theme.Fill(fill, share)
	share = math.clamp(share, 0, 1)
	fill.Visible = share > 0
	TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(math.max(share, 0.06), 1) }):Play()
end

-- Tmavá pilulka s ikonou a textem, šířka podle obsahu. info = { Icon, Text, TextSize, Height, Color, Back, Outline, Border }
function Theme.Pill(properties, info)
	local height = info.Height or 40
	local values = {
		BackgroundColor3 = info.Back or Theme.Ink,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, height),
	}
	for name, value in pairs(properties) do
		if name ~= "Parent" then
			values[name] = value
		end
	end
	local side = math.floor(height / 2) - 4
	local pill = New("Frame", values, {
		New("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Theme.List("Horizontal", 5, "Left", "Center"),
		New("UIPadding", { PaddingLeft = UDim.new(0, info.Icon and 6 or side), PaddingRight = UDim.new(0, side) }),
	})
	if info.Border then
		Theme.Stroke(Theme.Ink, 2.5, true).Parent = pill
	end
	if info.Icon then
		Icons.Model(info.Icon, { LayoutOrder = 1, Size = UDim2.fromOffset(height - 8, height - 8), Parent = pill })
	end
	Theme.Label({
		Name = "Caption",
		LayoutOrder = 2,
		Text = info.Text,
		TextSize = info.TextSize or 20,
		TextColor3 = info.Color or Theme.White,
		Outline = info.Outline,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		Parent = pill,
	})
	pill.Parent = properties.Parent
	return pill
end

-- Dlaždice s ikonou v barvě vzácnosti. Vrací tlačítko a jeho plochu.
function Theme.Tile(properties, set, selected, onActivated)
	local button, face = Theme.Button(properties, set, { Radius = 18, Lip = 7 }, onActivated)
	if selected then
		New("Frame", { Name = "Ring", BackgroundTransparency = 1, Position = UDim2.fromOffset(-4, -4), Size = UDim2.new(1, 8, 1, 8), Parent = face }, {
			Theme.Corner(21),
			Theme.Stroke(Theme.White, 4, true),
		})
	end
	return button, face
end

---------------------------------------------------------------- okno s kloboukem houby
-- info = { Name, Title, Icon, Set, Width, Height }. Vrací okno, tělo na obsah a místo vpravo v záhlaví.
function Theme.Window(gui, info, onClose)
	local set = info.Set
	local window = New("Frame", {
		Name = info.Name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 8),
		Size = UDim2.fromOffset(info.Width + 60, info.Height + 78),
		BackgroundTransparency = 1,
		Visible = false,
		Active = true,
		ZIndex = 10,
	}, { New("UIScale", { Name = "Scale" }) })
	local base = Theme.Block({ Name = "Base", Position = UDim2.fromOffset(30, 60), Size = UDim2.new(1, -60, 1, -60), Parent = window }, Theme.Sets.Panel, 32, 8, 4)
	-- Lupeny pod kloboukem.
	local gills = New("Frame", { Name = "Gills", BackgroundColor3 = rgb(255, 240, 210), BorderSizePixel = 0, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 18), Parent = base })
	for x = 11, info.Width - 4, 15 do
		New("Frame", { BackgroundColor3 = rgb(217, 191, 149), BorderSizePixel = 0, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, 4, 1, 0), Parent = gills })
	end
	local cap = Theme.Block({ Name = "Cap", Size = UDim2.new(1, 0, 0, 78), ZIndex = 2, Parent = window }, set, 36, 9, 4)
	local spots = New("Frame", { Name = "Spots", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, 0, 1, -9), Parent = cap })
	for _, spot in ipairs({ { 0.41, -6, 42 }, { 0.36, 50, 24 }, { 0.62, -8, 50 }, { 0.55, 44, 28 } }) do
		New("Frame", { BackgroundColor3 = rgb(255, 246, 226), BorderSizePixel = 0, Position = UDim2.new(spot[1], 0, 0, spot[2]), Size = UDim2.fromOffset(spot[3], math.floor(spot[3] * 0.72)), Parent = spots }, {
			New("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		})
	end
	local emblem = Icons.Model(info.Icon, { Name = "Emblem", Position = UDim2.fromOffset(-6, -26), Size = UDim2.fromOffset(116, 116), ZIndex = 4, Parent = window })
	Icons.SpinOnHover(emblem, emblem)
	Theme.Label({ Name = "Title", Text = info.Title, TextSize = 42, Outline = 3.5, Position = UDim2.fromOffset(126, 0), Size = UDim2.new(0.5, 0, 0, 72), ZIndex = 4, Parent = window })
	local side = New("Frame", { Name = "Side", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -64, 0, 12), Size = UDim2.fromOffset(300, 46), ZIndex = 4, Parent = window }, {
		Theme.List("Horizontal", 8, "Right", "Center"),
	})
	local close, face = Theme.Button({ Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -12), Size = UDim2.fromOffset(56, 56), ZIndex = 5, Parent = window }, Theme.Sets.Crimson, { Radius = 18, Lip = 6 }, onClose)
	for _, turn in ipairs({ 45, -45 }) do
		New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromOffset(28, 7), Rotation = turn, BackgroundColor3 = Theme.White, BorderSizePixel = 0, Parent = face }, { Theme.Corner(4) })
	end
	close.Modal = true -- v pohledu z první osoby uvolní myš
	local body = New("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(52, 110), Size = UDim2.new(1, -104, 1, -134), ZIndex = 3, Parent = window })
	window.Parent = gui
	return window, body, side
end

-- 12500 -> 12,500 a 2500000 -> 2.5M
function Theme.Number(value)
	if value >= 1e9 then
		return string.format("%.1fB", value / 1e9)
	elseif value >= 1e6 then
		return string.format("%.1fM", value / 1e6)
	end
	local text = tostring(math.floor(value))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

return Theme
