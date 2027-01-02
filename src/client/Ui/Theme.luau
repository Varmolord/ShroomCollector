-- Barvy, písmo a stavebnice pro UI ve stylu "Ranger": tmavé plochy, mosazné rámečky. Všechno je z obyčejných rámečků, obrázky nejsou potřeba.
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Theme = {}

local rgb = Color3.fromRGB

Theme.Ink = rgb(10, 18, 19)
Theme.Panel = rgb(29, 43, 42)
Theme.PanelDark = rgb(20, 32, 31)
Theme.Base = rgb(22, 33, 31) -- podklad oken
Theme.Card = rgb(36, 54, 49)
Theme.Track = rgb(51, 70, 63)
Theme.Edge = rgb(64, 84, 79) -- tenký rámeček slotů a panelů
Theme.Brass = rgb(179, 138, 74) -- rámeček oken a HUDu
Theme.Muted = rgb(195, 203, 194)
Theme.White = rgb(245, 239, 224)
Theme.Coin = rgb(255, 217, 143)
Theme.Teal = rgb(143, 208, 196)
Theme.Good, Theme.Bad = rgb(143, 208, 111), rgb(255, 106, 92)
-- Popisky a čísla bezpatkové, nadpisy a jména patkové.
Theme.Title = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
Theme.Body = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Bold)
Theme.Serif = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)

-- Každá barva má plochu, tmavší hranu a světlejší odstín. Text = barva popisku na tlačítku, Edge = rámeček.
Theme.Sets = {
	Red = { Main = rgb(150, 62, 50), Dark = rgb(96, 36, 30), Light = rgb(255, 157, 134) },
	Gold = { Main = rgb(224, 176, 82), Dark = rgb(150, 110, 42), Light = rgb(255, 217, 143), Text = rgb(28, 22, 10) },
	Blue = { Main = rgb(47, 112, 158), Dark = rgb(28, 70, 102), Light = rgb(140, 200, 240) },
	Green = { Main = rgb(63, 134, 74), Dark = rgb(36, 84, 44), Light = rgb(160, 222, 132) },
	Teal = { Main = rgb(38, 110, 104), Dark = rgb(22, 72, 68), Light = rgb(143, 216, 204) },
	Purple = { Main = rgb(112, 76, 160), Dark = rgb(72, 46, 108), Light = rgb(206, 170, 248) },
	Grey = { Main = rgb(51, 67, 62), Dark = rgb(34, 47, 43), Light = rgb(160, 176, 168), Text = rgb(195, 203, 194), Edge = rgb(91, 113, 105) },
	Crimson = { Main = rgb(178, 48, 54), Dark = rgb(112, 28, 34), Light = rgb(255, 138, 132) },
	Wood = { Main = rgb(120, 82, 52), Dark = rgb(78, 52, 32), Light = rgb(210, 168, 126) },
	Slot = { Main = rgb(20, 32, 31), Dark = rgb(14, 23, 22), Light = rgb(64, 84, 79), Edge = rgb(64, 84, 79) },
	Chosen = { Main = rgb(49, 65, 58), Dark = rgb(34, 47, 42), Light = rgb(255, 217, 143), Edge = rgb(255, 217, 143) },
	Line = { Main = rgb(34, 51, 47), Dark = rgb(24, 37, 34), Light = rgb(160, 176, 168), Edge = rgb(91, 113, 105) },
	Panel = { Main = Theme.Panel, Dark = Theme.PanelDark, Light = rgb(51, 70, 63), Edge = rgb(51, 70, 63) },
	Card = { Main = Theme.Card, Dark = rgb(26, 40, 36), Light = rgb(72, 98, 89), Edge = rgb(64, 84, 79) },
}
Theme.Red, Theme.Green, Theme.Gold = Theme.Sets.Red.Main, Theme.Sets.Green.Main, rgb(224, 176, 82)
Theme.Blue, Theme.Purple = Theme.Sets.Blue.Main, Theme.Sets.Purple.Main

Theme.Rarity = {
	Common = { Main = rgb(70, 84, 84), Dark = rgb(46, 58, 58), Light = rgb(190, 202, 202) },
	Uncommon = Theme.Sets.Green,
	Rare = Theme.Sets.Blue,
	Epic = Theme.Sets.Purple,
	Legendary = Theme.Sets.Gold,
	Mythic = { Main = rgb(155, 54, 83), Dark = rgb(172, 30, 78), Light = rgb(255, 140, 176) },
	["Forest fruit"] = { Main = rgb(73, 87, 144), Dark = rgb(61, 83, 173), Light = rgb(143, 162, 240) },
	["Squirrel loot"] = { Main = rgb(124, 87, 54), Dark = rgb(138, 85, 40), Light = rgb(220, 164, 110) },
	["Shelby's lost item"] = Theme.Sets.Teal,
	["Household"] = { Main = rgb(92, 70, 50), Dark = rgb(70, 52, 38), Light = rgb(214, 172, 124) },
	["Valuable"] = { Main = rgb(84, 44, 71), Dark = rgb(86, 34, 72), Light = rgb(176, 96, 150) },
	["Meal"] = { Main = rgb(132, 89, 61), Dark = rgb(146, 86, 48), Light = rgb(232, 172, 124) },
	["Fine meal"] = Theme.Sets.Gold,
	["Sharp find"] = { Main = rgb(151, 125, 57), Dark = rgb(166, 126, 32), Light = rgb(250, 214, 120) },
	["Fishing bait"] = { Main = rgb(146, 92, 84), Dark = rgb(96, 56, 50), Light = rgb(240, 176, 160) },
	["Tree fruit"] = { Main = rgb(143, 80, 73), Dark = rgb(165, 70, 62), Light = rgb(242, 152, 140) },
}

-- Neznámá vzácnost vypadá jako obyčejná. Jedna zapomenutá barva by jinak zastavila kreslení celého okna.
setmetatable(Theme.Rarity, { __index = function(list)
	return rawget(list, "Common")
end })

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

-- Větší zaoblení se zmenší, ať všechna okna drží jeden tvar. exact = nechat přesně (kolečka).
function Theme.Corner(radius, exact)
	return New("UICorner", { CornerRadius = UDim.new(0, exact and radius or radius > 9 and math.min(14, math.floor(4 + radius * 0.42)) or radius) })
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
		FontFace = Theme.Title,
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
		FontFace = Theme.Body,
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

-- Nadpis patkovým písmem.
function Theme.Heading(properties)
	properties.FontFace = Theme.Serif
	return Theme.Label(properties)
end

-- Barva rámečku, který patří k sadě.
function Theme.EdgeOf(set)
	return set.Edge or set.Main:Lerp(Color3.new(1, 1, 1), 0.28)
end

-- Plocha s tenkým rámečkem, tmavší spodní hranou a světlou linkou nahoře.
function Theme.Block(properties, set, radius, lip, border)
	local values = { BorderSizePixel = 0, BackgroundColor3 = set.Dark }
	for name, value in pairs(properties) do
		if name ~= "Parent" then
			values[name] = value
		end
	end
	local edge = lip > 0 and 3 or 0
	local block = New("Frame", values, {
		Theme.Corner(radius),
		Theme.Stroke(Theme.EdgeOf(set), border and border >= 4 and 2.5 or 2, true),
		New("Frame", { Name = "Light", ZIndex = 0, BorderSizePixel = 0, BackgroundColor3 = set.Main:Lerp(Color3.new(1, 1, 1), 0.12), Size = UDim2.new(1, 0, 1, -edge) }, { Theme.Corner(radius) }),
		New("Frame", { Name = "Main", ZIndex = 0, BorderSizePixel = 0, BackgroundColor3 = set.Main, Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 1, -edge - 2) }, { Theme.Corner(radius) }),
	})
	block.Parent = properties.Parent
	return block
end

function Theme.Paint(block, set)
	block.BackgroundColor3 = set.Dark
	block.Light.BackgroundColor3 = set.Main:Lerp(Color3.new(1, 1, 1), 0.12)
	block.Main.BackgroundColor3 = set.Main
	block.UIStroke.Color = Theme.EdgeOf(set)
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
		Theme.Label({ Name = "Caption", LayoutOrder = 2, Text = content.Text, TextSize = content.TextSize or 24, TextColor3 = set.Text or Theme.White, Outline = not set.Text and 1.5 or nil, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
	end
	if onActivated then
		local function press(offset)
			TweenService:Create(face, TweenInfo.new(0.08), { Position = UDim2.new(0.5, 0, 0.5, offset) }):Play()
		end
		button.MouseButton1Down:Connect(function()
			press(2)
		end)
		button.MouseButton1Up:Connect(function()
			press(0)
		end)
		button.MouseEnter:Connect(function()
			press(-1)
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
		New("UICorner", { CornerRadius = UDim.new(0, 5) }),
		New("Frame", { Name = "Shine", BackgroundColor3 = light, BorderSizePixel = 0, Position = UDim2.new(0, 3, 0, 0), Size = UDim2.new(1, -6, 0.34, 0), BackgroundTransparency = 0.72 }, { New("UICorner", { CornerRadius = UDim.new(0, 5) }) }),
	})
	local label = Theme.Label({ Name = "Value", Text = "", TextSize = textSize, Outline = 2, Center = true, ZIndex = 3, Size = UDim2.fromScale(1, 1) })
	local bar = New("Frame", values, {
		New("UICorner", { CornerRadius = UDim.new(0, 5) }),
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
		New("UICorner", { CornerRadius = UDim.new(0, math.min(10, math.floor(height * 0.3))) }),
		Theme.List("Horizontal", 5, "Left", "Center"),
		New("UIPadding", { PaddingLeft = UDim.new(0, info.Icon and 6 or side), PaddingRight = UDim.new(0, side) }),
	})
	if info.Border then
		Theme.Stroke(Theme.Brass, 2, true).Parent = pill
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

-- Tmavý slot s rámečkem v barvě vzácnosti.
local slots = {}
function Theme.SlotOf(set)
	if not slots[set] then
		local plain = set == Theme.Rarity.Common
		slots[set] = { Main = Theme.Sets.Slot.Main, Dark = Theme.Sets.Slot.Dark, Light = set.Light, Edge = plain and Theme.Edge or set.Main:Lerp(set.Light, 0.35) }
	end
	return slots[set]
end

-- Dlaždice s ikonou v barvě vzácnosti. Vrací tlačítko a jeho plochu.
function Theme.Tile(properties, set, selected, onActivated)
	local button, face = Theme.Button(properties, set, { Radius = 18, Lip = 7 }, onActivated)
	if selected then
		New("Frame", { Name = "Ring", BackgroundTransparency = 1, Position = UDim2.fromOffset(-3, -3), Size = UDim2.new(1, 6, 1, 6), Parent = face }, {
			Theme.Corner(24),
			Theme.Stroke(Theme.Coin, 3, true),
		})
	end
	return button, face
end

---------------------------------------------------------------- okno
-- Panel s mosazným rámečkem jako v HUDu. Vrací dva díly: rámeček a tmavou linku uvnitř.
function Theme.Brassed(properties, radius)
	local values = { BackgroundColor3 = Theme.Base, BorderSizePixel = 0 }
	for name, value in pairs(properties) do
		if name ~= "Parent" then
			values[name] = value
		end
	end
	local frame = New("Frame", values, {
		Theme.Corner(radius, true),
		Theme.Stroke(Theme.Brass, 2, true),
		New("Frame", { Name = "Inner", ZIndex = 0, BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4) }, { Theme.Corner(math.max(2, radius - 2), true), Theme.Stroke(Theme.Ink, 1.5, true) }),
	})
	frame.Parent = properties.Parent
	return frame
end

-- info = { Name, Title, Icon, Set, Width, Height }. Vrací okno, tělo na obsah a místo vpravo v záhlaví.
function Theme.Window(gui, info, onClose)
	local window = New("Frame", {
		Name = info.Name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(info.Width + 60, info.Height + 78),
		BackgroundTransparency = 1,
		Visible = false,
		Active = true,
		ZIndex = 10,
	}, { New("UIScale", { Name = "Scale" }) })
	local base = Theme.Brassed({ Name = "Base", Position = UDim2.fromOffset(28, 14), Size = UDim2.new(1, -56, 1, -14), Parent = window }, 16)
	New("Frame", { Name = "Line", BackgroundColor3 = Theme.Track, BorderSizePixel = 0, Position = UDim2.fromOffset(2, 78), Size = UDim2.new(1, -4, 0, 2), Parent = base })
	local emblem = Icons.Model(info.Icon, { Name = "Emblem", Position = UDim2.fromOffset(46, 22), Size = UDim2.fromOffset(62, 62), ZIndex = 4, Parent = window })
	Icons.SpinOnHover(emblem, emblem)
	Theme.Heading({ Name = "Title", Text = info.Title, TextSize = 30, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(120, 16), Size = UDim2.new(0.5, 0, 0, 76), ZIndex = 4, Parent = window })
	local side = New("Frame", { Name = "Side", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -112, 0, 30), Size = UDim2.fromOffset(300, 46), ZIndex = 4, Parent = window }, {
		Theme.List("Horizontal", 8, "Right", "Center"),
	})
	local close, face = Theme.Button({ Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -50, 0, 30), Size = UDim2.fromOffset(46, 46), ZIndex = 5, Parent = window }, Theme.Sets.Line, { Radius = 12, Lip = 3 }, onClose)
	for _, turn in ipairs({ 45, -45 }) do
		New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 4), Rotation = turn, BackgroundColor3 = Theme.White, BorderSizePixel = 0, Parent = face }, { Theme.Corner(2) })
	end
	close.Modal = true -- v pohledu z první osoby uvolní myš
	local body = New("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(52, 110), Size = UDim2.new(1, -104, 1, -134), ZIndex = 3, Parent = window })
	window.Parent = gui
	return window, body, side
end

-- Uklidí okno před překreslením. Nové 3D ikony se kreslí až o snímek později, proto staré zůstanou ještě chviličku navrchu,
-- jinak by celé okno probliklo. Kde věci řadí rozložení, tam by překážely, a zmizí hned. Atribut Keep = nechat být.
Theme.Hold = 0.05
function Theme.Clear(holder)
	local arranged = false
	for _, child in ipairs(holder:GetChildren()) do
		arranged = arranged or child:IsA("UIGridStyleLayout")
	end
	for _, child in ipairs(holder:GetChildren()) do
		if not child:IsA("GuiObject") or child:GetAttribute("Keep") then
			continue
		elseif arranged or child.Name == "Old" then
			child:Destroy()
		else
			child.Name = "Old"
			child.ZIndex += 100
			task.delay(Theme.Hold, function()
				child:Destroy()
			end)
		end
	end
end

-- Peněženka v záhlaví okna: při překreslení se jen přepíše číslo.
function Theme.Purse(side, coins, size, height)
	local old = side:FindFirstChild("Coins")
	if old then
		old.Caption.Text = Theme.Number(coins)
		return
	end
	local pill = Theme.Pill({ Name = "Coins", Parent = side }, { Icon = "Coin", Text = Theme.Number(coins), TextSize = size, Height = height, Color = Theme.Coin })
	pill:SetAttribute("Keep", true)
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
