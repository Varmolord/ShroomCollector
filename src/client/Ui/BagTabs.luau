-- Záložky v záhlaví: batoh s výbavou, výroba, classa, mazlíčci a profese vypadají jako jedno okno.
local Theme = require(script.Parent:WaitForChild("Theme"))

local BagTabs = {}

local New = Theme.New
BagTabs.Width, BagTabs.Height = 1090, 580
BagTabs.List = { { "Bag", "Bag and gear", 156 }, { "Craft", "Crafting", 120 }, { "Class", "Class", 96 }, { "Pets", "Pets", 88 }, { "Jobs", "Jobs", 88 }, { "Leaders", "Leaderboards", 148 } }

-- Srovná okno na společnou velikost a přidá záložky. Obsah menších oken zůstane uprostřed. Vrací funkci, která záložku zvýrazní.
function BagTabs.Add(window, body, current, onTab)
	local size = UDim2.fromOffset(BagTabs.Width + 60, BagTabs.Height + 78)
	local inner = Vector2.new(window.Size.X.Offset - 104, window.Size.Y.Offset - 134)
	local room = Vector2.new(size.X.Offset - 104, size.Y.Offset - 134)
	window.Size = size
	body.Size = UDim2.fromOffset(inner.X, inner.Y)
	body.Position = UDim2.fromOffset(52 + (room.X - inner.X) / 2, 110 + (room.Y - inner.Y) / 2)
	window.Title.Visible, window.Emblem.Visible = false, false
	local row = New("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(46, 36), Size = UDim2.fromOffset(730, 56), ZIndex = 4, Parent = window }, { Theme.List("Horizontal", 4, "Left", "Bottom") })
	local tabs = {}
	for index, info in ipairs(BagTabs.List) do
		local tab = New("TextButton", { Name = info[1], Text = "", AutoButtonColor = false, LayoutOrder = index, Size = UDim2.fromOffset(info[3], 52), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = row }, { Theme.Corner(9) })
		local line = New("Frame", { Name = "Line", BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 3), Parent = tab }, { Theme.Corner(2) })
		local caption = Theme.Heading({ Name = "Caption", Text = info[2], TextSize = 18, Center = true, Size = UDim2.fromScale(1, 1), Parent = tab })
		tab.Activated:Connect(function()
			onTab(info[1])
		end)
		tabs[info[1]] = { Tab = tab, Line = line, Caption = caption }
	end
	local function choose(name)
		for id, item in pairs(tabs) do
			local on = id == name
			item.Tab.BackgroundTransparency = on and 0 or 1
			item.Line.Visible = on
			item.Caption.TextColor3 = on and Theme.Coin or Theme.Muted
		end
	end
	choose(current)
	return choose
end

return BagTabs
