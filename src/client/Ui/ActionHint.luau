-- Jedna nápověda uprostřed obrazovky nad kouzly: "Press F to fish", "Press F to mine copper ore".
-- Kdo zrovna něco nabízí (rybaření, sbírání), zavolá Set. Na dotyku je to tlačítko.
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))

local ActionHint = {}

local New = Theme.New
ActionHint.Bottom = 182 -- výška nad spodkem obrazovky
ActionHint.Order = { "Fish", "Gather" } -- když se nabízí víc věcí, vyhrává první

local root, button, key, caption, track, fill = nil, nil, nil, nil, nil, nil
local offers = {}

-- Jaký text se ukáže. info = { Text = "fish", Plain = celá věta bez klávesy }.
function ActionHint.Sentence(info, touch)
	return info.Plain or (touch and "Tap to " or "to ") .. info.Text
end

local function show()
	local info = nil
	for _, name in ipairs(ActionHint.Order) do
		info = info or offers[name]
	end
	ActionHint.Current = info
	if not root then
		return
	end
	root.Visible = info ~= nil
	if info then
		local touch = UserInputService.TouchEnabled
		key.Visible = not info.Plain and not touch
		caption.Text = ActionHint.Sentence(info, touch)
		caption.TextColor3 = info.Bad and Theme.Bad or Theme.White
		track.Visible = info.Progress ~= nil and info.Progress < 1
		fill.Size = UDim2.fromScale(math.clamp(info.Progress or 0, 0, 1), 1)
	end
end

-- info = { Text, Plain, Bad, Progress, Press = function(drží) }, nebo nil, když už nabídka neplatí.
function ActionHint.Set(name, info)
	offers[name] = info
	show()
end

function ActionHint.Create(gui)
	root = New("Frame", { Name = "Action", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -ActionHint.Bottom), Size = UDim2.fromOffset(460, 36), BackgroundTransparency = 1, Visible = false, ZIndex = 3, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	button = New("TextButton", { Name = "Press", Text = "", AutoButtonColor = false, AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(0, 36), BackgroundColor3 = Theme.Base, BackgroundTransparency = 0.1, BorderSizePixel = 0, Parent = root }, { Theme.Corner(9), Theme.Stroke(Theme.Brass, 2, true), Theme.List("Horizontal", 7, "Center", "Center"), New("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }) })
	key = New("Frame", { Name = "Key", LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), BackgroundTransparency = 1, Parent = button }, { Theme.List("Horizontal", 7, "Left", "Center") })
	Theme.Label({ Name = "Word", LayoutOrder = 1, Text = "Press", TextSize = 18, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = key })
	local cap = New("Frame", { Name = "Cap", LayoutOrder = 2, Size = UDim2.fromOffset(25, 25), BackgroundColor3 = Theme.White, BorderSizePixel = 0, Parent = key }, { Theme.Corner(6) })
	Theme.Label({ Name = "Letter", Text = "F", TextSize = 17, TextColor3 = Theme.Ink, Center = true, Size = UDim2.fromScale(1, 1), Parent = cap })
	caption = Theme.Label({ Name = "Caption", LayoutOrder = 2, Text = "", TextSize = 18, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = button })
	-- Kolik už je hotovo, třeba u kácení.
	track = New("Frame", { Name = "Track", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -12), Size = UDim2.fromOffset(190, 7), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Visible = false, ZIndex = 2, Parent = root }, { Theme.Corner(3), Theme.Stroke(Theme.Ink, 2, true) })
	fill = New("Frame", { Name = "Fill", BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = track }, { Theme.Corner(2) })
	button.MouseButton1Down:Connect(function()
		local now = ActionHint.Current
		if now and now.Press then
			now.Press(true)
		end
	end)
	button.MouseButton1Up:Connect(function()
		for _, info in pairs(offers) do
			if info.Press then
				info.Press(false)
			end
		end
	end)
	show()
	return root
end

return ActionHint
