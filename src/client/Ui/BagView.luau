-- Co je v batohu: pořadí, kategorie a dlaždice společné pro okno batohu a okno prodeje.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Book = require(Modules:WaitForChild("Book"))
local Fishing = require(Modules:WaitForChild("Fishing"))
local Hotbar = require(Modules:WaitForChild("Hotbar"))
local Items = require(Modules:WaitForChild("Items"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local BagView = {}

-- Všechno, co se dá mít v batohu: jídlo, houby od běžných po vzácné, suroviny a nakonec zvláštnosti.
BagView.Order = {}
BagView.Filters = { { "All", "All" }, { "Food", "Food" }, { "Mushrooms", "Mushrooms" }, { "Materials", "Materials" }, { "Gear", "Gear" }, { "Treasures", "Treasures" } }

function BagView.Filter(id)
	local item = Items.Get(id)
	if Items.IsMushroom(id) then
		return "Mushrooms"
	elseif item.Lost or item.Stolen or item.Household then
		return "Treasures"
	elseif item.Material or id == "Stinger" or id == "Worm" then
		return "Materials"
	end
	return "Food"
end

local RANK = { Food = 1, Mushrooms = 2, Materials = 3, Treasures = 4 }
do
	for id in pairs(MushroomData) do
		table.insert(BagView.Order, id)
	end
	table.sort(BagView.Order, function(a, b)
		local first, second = MushroomData[a], MushroomData[b]
		if first.Level ~= second.Level then
			return first.Level < second.Level
		elseif first.MaxValue ~= second.MaxValue then
			return first.MaxValue < second.MaxValue
		end
		return a < b
	end)
	local place = {}
	for _, id in ipairs(Items.GoodsOrder) do
		table.insert(BagView.Order, id)
	end
	for index, id in ipairs(BagView.Order) do
		place[id] = index
	end
	table.sort(BagView.Order, function(a, b)
		local first, second = RANK[BagView.Filter(a)], RANK[BagView.Filter(b)]
		if first ~= second then
			return first < second
		end
		return place[a] < place[b]
	end)
end

-- Kolik prázdných míst se ukáže: jen tolik, kolik jich hráč opravdu má, a ne víc, než se vejde do mřížky.
function BagView.Free(state, shown, room)
	return math.clamp(math.min(state.Capacity - state.Count, room - shown), 0, room)
end

-- Dlaždice s věcí z batohu. info = { Count, Selected, Size }.
function BagView.Tile(properties, id, info, onActivated)
	local tile, face = Theme.Tile(properties, Theme.SlotOf(Theme.Rarity[Items.Get(id).Rarity]), info.Selected, onActivated)
	local size = info.Size or 50
	Icons.SpinOnHover(tile, Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(size, size), Parent = face }))
	if info.Count then
		Theme.Label({ Name = "Count", Text = tostring(info.Count), TextSize = 17, Outline = 2, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -5, 1, -3), Size = UDim2.fromOffset(60, 19), ZIndex = 3, Parent = face })
	end
	return tile, face
end

-- Červený štítek na kradené věci.
function BagView.Stolen(face)
	local tag = Theme.New("Frame", { Name = "Stolen", Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(46, 15), BackgroundColor3 = Color3.fromRGB(150, 42, 52), BorderSizePixel = 0, ZIndex = 3, Parent = face }, { Theme.Corner(5) })
	Theme.Label({ Text = "Stolen", TextSize = 11, Center = true, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = tag })
end

-- Háček ze dvou čárek.
function BagView.Check(parent, size, color)
	local holder = Theme.New("Frame", { Name = "Check", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), ZIndex = 4, Parent = parent })
	for _, line in ipairs({ { 0.3, 0.6, 0.42, 45 }, { 0.6, 0.48, 0.74, -52 } }) do
		Theme.New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(line[1], line[2]), Size = UDim2.fromOffset(size * line[3], math.max(2, size * 0.16)), Rotation = line[4], BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 4, Parent = holder }, { Theme.Corner(2) })
	end
	return holder
end

-- Řádek "− kolik +". onChange(nový počet).
function BagView.Stepper(parent, properties, text, count, least, most, onChange)
	properties.BackgroundTransparency, properties.Parent = 1, parent
	local row = Theme.New("Frame", properties)
	local height = properties.Size.Y.Offset
	local function button(name, caption, x, value)
		local can = value >= least and value <= most
		Theme.Button({ Name = name, AnchorPoint = Vector2.new(x, 0), Position = UDim2.fromScale(x, 0), Size = UDim2.fromOffset(height, height), Parent = row }, can and Theme.Sets.Line or Theme.Sets.Slot, { Text = caption, TextSize = math.floor(height * 0.6), Radius = 9, Lip = 0 }, can and function()
			onChange(value)
		end or nil)
	end
	button("Less", "-", 0, count - 1)
	button("More", "+", 1, count + 1)
	Theme.Label({ Name = "Value", Text = text, TextSize = math.floor(height * 0.5), Center = true, Position = UDim2.fromOffset(height, 0), Size = UDim2.new(1, -2 * height, 1, 0), Parent = row })
	return row
end

-- Obecný popis věci ze seznamu (Catalog.json). K čemu je, na to hráč přijde sám.
function BagView.About(id)
	return Book.Text(id)
end

return BagView
