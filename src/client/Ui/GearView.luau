-- Společné kousky pro všechna okna s výbavou: dlaždice, seznam statů a zásoby.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Scrolls = require(Modules:WaitForChild("Scrolls"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local GearView = {}

local New = Theme.New

function GearView.Rarity(item)
	local name = Equipment.Rarities[item.Rarity].Name
	return Theme.Rarity[name], name
end

-- Kusy seřazené od nejvzácnějšího. only = funkce, která vybere jen některé.
function GearView.Sorted(gears, only)
	local list = {}
	for uid, item in pairs(gears or {}) do
		if Equipment.Valid(item) and (not only or only(uid, item)) then
			table.insert(list, { Uid = uid, Item = item })
		end
	end
	table.sort(list, function(a, b)
		if a.Item.Rarity ~= b.Item.Rarity then
			return a.Item.Rarity > b.Item.Rarity
		elseif a.Item.Level ~= b.Item.Level then
			return a.Item.Level > b.Item.Level
		end
		return a.Uid < b.Uid
	end)
	return list
end

function GearView.IsWorn(state, uid)
	for _, worn in pairs(state.Worn or {}) do
		if worn == uid then
			return true
		end
	end
	return false
end

-- Posuvná mřížka dlaždic.
function GearView.Grid(parent, properties, columns, height, gap)
	gap = gap or 10
	properties.BackgroundTransparency, properties.BorderSizePixel = 1, 0
	properties.CanvasSize, properties.AutomaticCanvasSize, properties.ScrollingDirection = UDim2.new(), Enum.AutomaticSize.Y, Enum.ScrollingDirection.Y
	properties.ScrollBarThickness, properties.ScrollBarImageColor3, properties.Parent = 7, Theme.Muted, parent
	return New("ScrollingFrame", properties, {
		New("UIGridLayout", { CellSize = UDim2.new(1 / columns, -gap, 0, height), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder }),
		New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingRight = UDim.new(0, 8) }),
	})
end

-- Dlaždice s kusem výbavy. info = { Selected, Worn, Size }.
function GearView.Tile(properties, item, info, onActivated)
	local tile, face = Theme.Tile(properties, Theme.SlotOf((GearView.Rarity(item))), info.Selected, onActivated)
	local size = info.Size or 72
	Icons.SpinOnHover(tile, Icons.Gear(item, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(size, size), Parent = face }))
	local plus = 0
	for _, stat in ipairs(item.Stats) do
		plus += stat[3]
	end
	if plus > 0 then
		Theme.Label({ Name = "Plus", Text = "+" .. plus, TextSize = 17, Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -8), Size = UDim2.fromOffset(50, 20), ZIndex = 3, Parent = face })
	end
	-- Barevné tečky = kouzla ze svitků.
	for index, magic in ipairs(item.Magic or {}) do
		New("Frame", { Name = "Magic" .. index, Position = UDim2.new(0, 7 + (index - 1) * 14, 1, -19), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Scrolls.Get(magic.Id).Color, BorderSizePixel = 0, ZIndex = 3, Parent = face }, { Theme.Corner(6, true), Theme.Stroke(Theme.Ink, 2, true) })
	end
	-- U zbraně je důležité, pod kterou klávesou v liště je. Key = 0: v liště není.
	if info.Key and info.Key > 0 then
		Theme.Pill({ Name = "Worn", Position = UDim2.fromOffset(4, 4), ZIndex = 3, Parent = face }, { Text = tostring(info.Key), TextSize = 13, Height = 20, Back = Theme.Ink, Color = Theme.Coin })
	elseif info.Worn and not info.Key then
		Theme.Pill({ Name = "Worn", Position = UDim2.fromOffset(4, 4), ZIndex = 3, Parent = face }, { Text = "On", TextSize = 13, Height = 20, Back = Theme.Ink, Color = Theme.Teal })
	end
	return tile, face
end

-- Řádky se staty pod sebou. info = { Size, Gap, Compare }. Compare = nasazený kus, se kterým se porovnává. Vrací výšku.
function GearView.Stats(parent, item, position, width, info)
	info = info or {}
	local size, gap = info.Size or 17, info.Gap or 25
	local holder = New("Frame", { Name = "Stats", BackgroundTransparency = 1, Position = position, Size = UDim2.new(width.X.Scale, width.X.Offset, 0, #item.Stats * gap), LayoutOrder = info.LayoutOrder or 0, Parent = parent })
	for index, stat in ipairs(item.Stats) do
		local row = New("Frame", { Name = stat[1], BackgroundTransparency = 1, Position = UDim2.fromOffset(0, (index - 1) * gap), Size = UDim2.new(1, 0, 0, gap), Parent = holder })
		local better = nil
		if info.Compare then
			local other = 0
			for _, old in ipairs(info.Compare.Stats) do
				other += old[1] == stat[1] and Equipment.ValueOf(info.Compare, old) or 0
			end
			better = Equipment.ValueOf(item, stat) - other
		end
		Theme.Label({ Text = Equipment.Stats[stat[1]].Name .. (stat[3] > 0 and " +" .. stat[3] or ""), TextSize = size, TextColor3 = Theme.Muted, Size = UDim2.fromScale(0.66, 1), Parent = row })
		Theme.Label({ Name = "Value", Text = Equipment.Format(item, stat), TextSize = size, TextColor3 = better and better < -0.001 and Theme.Sets.Red.Light or better and better > 0.001 and Theme.Sets.Green.Light or Theme.White, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromScale(0.6, 0), Size = UDim2.fromScale(0.4, 1), Parent = row })
	end
	local rows = #item.Stats
	-- Kouzla ze svitků: jméno v barvě kouzla a pod sebou co dávají a berou.
	for _, magic in ipairs(item.Magic or {}) do
		local info = Scrolls.Get(magic.Id)
		for place, gain in ipairs(magic.Gains) do
			local row = New("Frame", { Name = magic.Id .. place, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, rows * gap), Size = UDim2.new(1, 0, 0, gap), Parent = holder })
			Theme.Label({ Text = (place == 1 and info.Name .. (magic.Plus > 0 and " +" .. magic.Plus or "") .. ": " or "") .. Equipment.Stats[gain[1]].Name:lower(), TextSize = size, TextColor3 = info.Color:Lerp(Theme.White, 0.3), TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.fromScale(0.68, 1), Parent = row })
			Theme.Label({ Name = "Value", Text = Equipment.MagicText(item, magic, gain), TextSize = size, TextColor3 = gain[2] < 0 and Theme.Sets.Red.Light or Theme.Sets.Green.Light, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromScale(0.6, 0), Size = UDim2.fromScale(0.4, 1), Parent = row })
			rows += 1
		end
	end
	holder.Size = UDim2.new(width.X.Scale, width.X.Offset, 0, rows * gap)
	return rows * gap
end

-- Zásoba nebo prach s počtem.
function GearView.Supply(parent, id, text, height, order)
	local pill = New("Frame", { Name = id, LayoutOrder = order or 0, BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, height), Parent = parent }, {
		New("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Theme.List("Horizontal", 5, "Left", "Center"),
		New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 14) }),
	})
	Icons.Supply(id, { LayoutOrder = 1, Size = UDim2.fromOffset(height - 6, height - 6), Parent = pill })
	Theme.Label({ Name = "Value", LayoutOrder = 2, Text = text, TextSize = math.floor(height * 0.52), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = pill })
	return pill
end

GearView.SupplyList = Supplies.Order
return GearView
