-- Barvy, písmo a stavebnice pro UI.
local Theme = {}

Theme.Ink = Color3.fromRGB(61, 43, 38)
Theme.InkSoft = Color3.fromRGB(122, 98, 86)
Theme.Cream = Color3.fromRGB(250, 241, 222)
Theme.CreamDark = Color3.fromRGB(236, 221, 193)
Theme.Red = Color3.fromRGB(205, 52, 44)
Theme.Green = Color3.fromRGB(62, 140, 78)
Theme.Gold = Color3.fromRGB(247, 187, 62)
Theme.Blue = Color3.fromRGB(58, 125, 181)
Theme.Purple = Color3.fromRGB(128, 78, 168)
Theme.White = Color3.new(1, 1, 1)
Theme.Title = Enum.Font.FredokaOne
Theme.Body = Enum.Font.GothamMedium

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

function Theme.Corner(radius)
	return Theme.New("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Theme.Stroke(color, thickness, forBorder)
	return Theme.New("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = forBorder and Enum.ApplyStrokeMode.Border or Enum.ApplyStrokeMode.Contextual,
	})
end

function Theme.Padding(x, y)
	return Theme.New("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	})
end

function Theme.Label(properties)
	local defaults = {
		BackgroundTransparency = 1,
		Font = Theme.Body,
		TextColor3 = Theme.Ink,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}
	for name, value in pairs(properties) do
		defaults[name] = value
	end
	return Theme.New("TextLabel", defaults)
end

function Theme.Button(properties, color)
	local defaults = {
		AutoButtonColor = true,
		BackgroundColor3 = color,
		Font = Theme.Title,
		TextColor3 = Theme.White,
		TextSize = 20,
	}
	for name, value in pairs(properties) do
		defaults[name] = value
	end
	return Theme.New("TextButton", defaults, { Theme.Corner(12), Theme.Stroke(Theme.Ink, 2, true) })
end

-- Houba poskládaná z tvarů, takže nepotřebuje obrázek. Neobjevená se kreslí jako silueta.
function Theme.Mushroom(size, capColor, stemColor, hidden)
	local dark = Color3.fromRGB(150, 130, 112)
	local cap = Theme.New("Frame", {
		Name = "CapClip",
		Size = UDim2.fromScale(1, 0.55),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 2,
	}, {
		Theme.New("Frame", {
			Size = UDim2.fromScale(1, 2),
			BackgroundColor3 = hidden and dark or capColor,
			BorderSizePixel = 0,
		}, { Theme.New("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
	})
	if not hidden then
		for _, spot in ipairs({ { 0.22, 0.6, 0.16 }, { 0.5, 0.32, 0.2 }, { 0.78, 0.65, 0.14 } }) do
			Theme.New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(spot[1], spot[2]),
				Size = UDim2.fromScale(spot[3], spot[3] / 0.55),
				BackgroundColor3 = Theme.White,
				BorderSizePixel = 0,
				ZIndex = 3,
				Parent = cap,
			}, { Theme.New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
	end
	return Theme.New("Frame", {
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
	}, {
		Theme.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromScale(0.34, 0.55),
			BackgroundColor3 = hidden and dark or stemColor:Lerp(Theme.CreamDark, 0.35),
			BorderSizePixel = 0,
		}, { Theme.New("UICorner", { CornerRadius = UDim.new(0.35, 0) }) }),
		cap,
	})
end

-- Kulatá ikona pro plody: barva plodu a barva stopky nebo čepičky.
function Theme.Round(size, color, topColor)
	return Theme.New("Frame", { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 }, {
		Theme.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromScale(0.8, 0.8),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		}, { Theme.New("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		Theme.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.08),
			Size = UDim2.fromScale(0.5, 0.3),
			BackgroundColor3 = topColor,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, { Theme.New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
	})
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
