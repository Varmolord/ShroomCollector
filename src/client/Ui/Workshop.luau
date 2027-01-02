-- Dílna u kováře Brama (výroba, slepování, rozebírání) a kouzelný kruh můry Velvet (vylepšování statů).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Book = require(Modules:WaitForChild("Book"))
local Cooking = require(Modules:WaitForChild("Cooking"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Items = require(Modules:WaitForChild("Items"))
local Recipes = require(Modules:WaitForChild("Recipes"))
local Scrolls = require(Modules:WaitForChild("Scrolls"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Workshop = {}

local New = Theme.New
local LAYOUT = {
	Forge = { Name = "Forge", Title = "Bram", Icon = "FolkBram", Set = Theme.Sets.Wood, Width = 1000, Height = 540 },
	Kitchen = { Name = "Kitchen", Title = "Cauldron", Icon = "MushCauldron", Set = Theme.Sets.Gold, Width = 1000, Height = 540 },
	Enchant = { Name = "Enchant", Title = "Velvet", Icon = "FolkVelvet", Set = Theme.Sets.Purple, Width = 1000, Height = 540 },
}
local TABS = {
	Forge = { { "Craft", "Craft" }, { "Fuse", "Glue together" }, { "Break", "Break down" } },
	Enchant = { { "Enchant", "Improve stats" }, { "Scrolls", "Scrolls and books" } },
}

local function shelf(body, top)
	return GearView.Grid(body, { Name = "Shelf", Position = UDim2.fromOffset(-6, top - 6), Size = UDim2.new(1, -316, 1, 12 - top) }, 6, 94)
end

local function panel(body)
	return New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 306, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24) })
end

local function hint(parent, text, y)
	return Theme.Text({ Name = "Hint", Text = text, TextSize = 17, Center = true, Position = UDim2.fromOffset(20, y or 170), Size = UDim2.new(1, -40, 0, 110), Parent = parent })
end

-- Obrázek a jméno vybraného kusu nahoře v detailu.
local function header(parent, item)
	local set, rarity = GearView.Rarity(item)
	local picture = Theme.Block({ Name = "Picture", Position = UDim2.fromOffset(18, 16), Size = UDim2.new(1, -36, 0, 116), Parent = parent }, set, 18, 7)
	Icons.SpinAlways(Icons.Gear(item, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(108, 108), Parent = picture }))
	Theme.Label({ Name = "Name", Text = Equipment.Name(item), TextSize = 20, TextWrapped = true, Center = true, Position = UDim2.fromOffset(12, 138), Size = UDim2.new(1, -24, 0, 42), Parent = parent })
	Theme.Label({ Text = rarity .. ", level " .. item.Level, TextSize = 16, TextColor3 = set.Light, Center = true, Position = UDim2.fromOffset(0, 180), Size = UDim2.new(1, 0, 0, 20), Parent = parent })
end

local function bigButton(parent, name, good, content, press)
	return Theme.Button({ Name = name, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(1, -36, 0, 60), Parent = parent }, good and Theme.Sets.Green or Theme.Sets.Grey, content, press)
end

-- Řádky "tohle potřebuješ". Vrací funkci na přidání řádku a funkci, která řekne, jestli hráč má všechno.
local function needs(detail, top)
	local ready, row = true, 0
	return function(name, have, wanted, draw)
		local enough = have >= wanted
		ready = ready and enough
		local frame = New("Frame", { Name = name, Position = UDim2.fromOffset(16, top + row * 54), Size = UDim2.new(1, -32, 0, 48), BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = detail }, { Theme.Corner(15) })
		draw({ Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(42, 42), Parent = frame })
		Theme.Label({ Text = name, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -128, 1, 0), Parent = frame })
		Theme.Label({ Name = "Have", Text = have .. " / " .. wanted, TextSize = 17, TextColor3 = enough and Theme.Sets.Green.Light or Theme.Sets.Red.Light, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 70, 1, 0), Parent = frame })
		row += 1
	end, function()
		return ready
	end
end

local function itemNeeds(need, state, items)
	for _, info in ipairs(items) do
		need(Items.Get(info[1]).Name, state.Inventory[info[1]] and state.Inventory[info[1]].Count or 0, info[2], function(place)
			Icons.Item(info[1], place)
		end)
	end
end

local render = {}

function render.Craft(body, state, view, action, refresh)
	view.Recipe = view.Recipe or Recipes.List[1].Base
	local grid = shelf(body, 66)
	for index, recipe in ipairs(Recipes.List) do
		local base, open = Equipment.Bases[recipe.Base], state.Level >= Equipment.Bases[recipe.Base].Level
		local tile, face = Theme.Tile({ Name = recipe.Base, LayoutOrder = index, Parent = grid }, open and Theme.Sets.Wood or Theme.Sets.Card, view.Recipe == recipe.Base, function()
			view.Recipe = recipe.Base
			refresh()
		end)
		Icons.SpinOnHover(tile, Icons.Gear(recipe.Base, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(72, 72), Parent = face }))
		if not open then
			Theme.Pill({ Name = "Level", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), ZIndex = 3, Parent = face }, { Text = "Level " .. base.Level, TextSize = 13, Height = 20, Back = Theme.Ink })
		end
	end
	local recipe = Recipes.Get(view.Recipe)
	local base = Equipment.Bases[recipe.Base]
	local detail = panel(body)
	Theme.Label({ Name = "Name", Text = base.Name:sub(1, 1):upper() .. base.Name:sub(2), TextSize = 24, Center = true, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 30), Parent = detail })
	Theme.Text({ Text = base.Text .. ".", TextSize = 14, Center = true, Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -32, 0, 38), Parent = detail })
	local need, ready = needs(detail, 96)
	itemNeeds(need, state, recipe.Items)
	for _, info in ipairs(recipe.Supplies) do
		need(Supplies.List[info[1]].Name, Supplies.Count(state, info[1]), info[2], function(place)
			Icons.Supply(info[1], place)
		end)
	end
	local open = state.Level >= base.Level
	bigButton(detail, "Craft", ready() and open and state.Coins >= recipe.Coins, { Text = open and "Craft " .. Theme.Number(recipe.Coins) or "Level " .. base.Level, Icon = open and "Coin" or nil, TextSize = 23 }, open and function()
		action("handcraft", { Place = "Forge", Id = recipe.Base })
	end or nil)
end

-- Kuchařka u kotlíku.
function render.Cook(body, state, view, action, refresh)
	-- U ohniště je jen malý kotlík, jde v něm uvařit pár jednoduchých jídel.
	local camp = view.Spot ~= nil
	local first = nil
	for _, meal in ipairs(Cooking.List) do
		first = first or (not camp or meal.Camp) and meal.Id
	end
	if not view.Meal or camp and not Cooking.Get(view.Meal).Camp then
		view.Meal = first
	end
	local grid = shelf(body, 0)
	for index, meal in ipairs(Cooking.List) do
		if camp and not meal.Camp then
			continue
		end
		local known = meal.Known or (state.Recipes or {})[meal.Id] == true
		local open = known and state.Level >= meal.Level
		local tile, face = Theme.Tile({ Name = meal.Id, LayoutOrder = index, Parent = grid }, open and Theme.Rarity.Meal or Theme.Sets.Card, view.Meal == meal.Id, function()
			view.Meal = meal.Id
			refresh()
		end)
		Icons.SpinOnHover(tile, Icons.Item(meal.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(76, 76), Parent = face }, not known))
		if known and not open then
			Theme.Pill({ Name = "Level", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), ZIndex = 3, Parent = face }, { Text = "Level " .. meal.Level, TextSize = 13, Height = 20, Back = Theme.Ink })
		end
	end
	local meal = Cooking.Get(view.Meal)
	local detail = panel(body)
	Theme.Label({ Name = "Dish", Text = meal.Name, TextSize = 25, Center = true, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 30), Parent = detail })
	Theme.Text({ Name = "Effect", Text = meal.Text .. ".", TextSize = 15, Center = true, Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -32, 0, 58), Parent = detail })
	if not (meal.Known or (state.Recipes or {})[meal.Id]) then
		detail.Dish.Text = "Unknown recipe"
		detail.Effect.Text = "This page of the cookbook is missing."
		detail.Effect.Size = UDim2.new(1, -32, 0, 110)
		return
	end
	local need, ready = needs(detail, 116)
	itemNeeds(need, state, meal.Items)
	local open = state.Level >= meal.Level
	bigButton(detail, "Cook", ready() and open, { Text = open and "Cook" or "Level " .. meal.Level, TextSize = 25 }, open and function()
		action("handcraft", { Place = camp and "Camp" or "Cook", Id = meal.Id })
	end or nil)
end

function render.Fuse(body, state, view, action, refresh)
	view.Glue = view.Glue or {}
	for index = #view.Glue, 1, -1 do
		if not state.Gears[view.Glue[index]] then
			table.remove(view.Glue, index)
		end
	end
	local rarity = view.Glue[1] and state.Gears[view.Glue[1]].Rarity
	local list = GearView.Sorted(state.Gears, function(_, item)
		return item.Rarity < #Equipment.Rarities and (not rarity or item.Rarity == rarity)
	end)
	local grid = shelf(body, 66)
	for index, info in ipairs(list) do
		local place = table.find(view.Glue, info.Uid)
		GearView.Tile({ Name = info.Uid, LayoutOrder = index, Parent = grid }, info.Item, { Selected = place ~= nil, Worn = GearView.IsWorn(state, info.Uid) }, function()
			if place then
				table.remove(view.Glue, place)
			elseif #view.Glue < Recipes.FuseCount then
				table.insert(view.Glue, info.Uid)
			end
			refresh()
		end)
	end
	local detail = panel(body)
	Theme.Label({ Text = "Three into one", TextSize = 24, Center = true, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 30), Parent = detail })
	Theme.Text({ Text = "Glue three pieces of the same rarity into one rarer piece.", TextSize = 14, Center = true, Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -32, 0, 38), Parent = detail })
	for index = 1, Recipes.FuseCount do
		local uid = view.Glue[index]
		local place = { Name = "Part" .. index, Position = UDim2.fromOffset(18 + (index - 1) * 93, 100), Size = UDim2.fromOffset(84, 84), Parent = detail }
		if uid then
			GearView.Tile(place, state.Gears[uid], { Size = 64 }, function()
				table.remove(view.Glue, index)
				refresh()
			end)
		else
			place.BackgroundColor3, place.BorderSizePixel = Theme.Ink, 0
			New("Frame", place, { Theme.Corner(18) })
		end
	end
	if rarity then
		local name = Equipment.Rarities[rarity + 1].Name
		Theme.Label({ Text = "You will get", TextSize = 16, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(0, 206), Size = UDim2.new(1, 0, 0, 20), Parent = detail })
		Theme.Pill({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 232), Parent = detail }, { Text = name, TextSize = 24, Height = 42, Back = Theme.Rarity[name].Main, Outline = 2.5 })
	else
		hint(detail, #list > 0 and "Pick the first piece on the left." or "You have nothing to glue yet. Shelby, chests and elites all have gear.", 220)
	end
	local slime = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -88), Size = UDim2.new(1, 0, 0, 36), Parent = detail }, { Theme.List("Horizontal", 8, "Center", "Center") })
	GearView.Supply(slime, "Slime", (state.Slime or 0) .. " / " .. Recipes.FuseSlime, 36)
	local ready = #view.Glue == Recipes.FuseCount
	bigButton(detail, "Fuse", ready and (state.Slime or 0) >= Recipes.FuseSlime, { Text = "Glue together", TextSize = 23 }, ready and function()
		action("fuse", table.clone(view.Glue))
		view.Glue = {}
		refresh()
	end or nil)
end

function render.Break(body, state, view, action, refresh)
	local grid = shelf(body, 66)
	local list = GearView.Sorted(state.Gears)
	-- Nejdřív ty nejobyčejnější, ty se rozebírají nejspíš.
	for index, info in ipairs(list) do
		GearView.Tile({ Name = info.Uid, LayoutOrder = -index, Parent = grid }, info.Item, { Selected = view.Old == info.Uid, Worn = GearView.IsWorn(state, info.Uid) }, function()
			view.Old = info.Uid
			refresh()
		end)
	end
	local detail = panel(body)
	local item = view.Old and state.Gears[view.Old]
	if not item then
		hint(detail, #list > 0 and "Pick a piece you don't need. Bram grinds it into magic dust, and Velvet uses the dust to improve your best gear." or "You have no gear yet.")
		return
	end
	header(detail, item)
	GearView.Stats(detail, item, UDim2.fromOffset(20, 210), UDim2.new(1, -40, 0, 0))
	local gain = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -88), Size = UDim2.new(1, 0, 0, 40), Parent = detail }, { Theme.List("Horizontal", 8, "Center", "Center") })
	GearView.Supply(gain, "Dust", "+" .. Equipment.Dust(item), 40)
	local worn = GearView.IsWorn(state, view.Old)
	bigButton(detail, "Break", not worn, { Text = worn and "You are wearing it" or "Break down", TextSize = worn and 19 or 23 }, not worn and function()
		action("breakDown", view.Old)
		view.Old = nil
	end or nil)
end

function render.Enchant(body, state, view, action, refresh)
	local list = GearView.Sorted(state.Gears)
	if not (view.Magic and state.Gears[view.Magic]) then
		view.Magic = nil
		for _, info in ipairs(list) do
			view.Magic = view.Magic or GearView.IsWorn(state, info.Uid) and info.Uid
		end
		view.Magic = view.Magic or list[1] and list[1].Uid
	end
	local grid = shelf(body, 66)
	grid.Size = UDim2.new(1, -376, 1, -54)
	grid.UIGridLayout.CellSize = UDim2.new(1 / 5, -10, 0, 98)
	for index, info in ipairs(list) do
		GearView.Tile({ Name = info.Uid, LayoutOrder = index, Parent = grid }, info.Item, { Selected = view.Magic == info.Uid, Worn = GearView.IsWorn(state, info.Uid) }, function()
			view.Magic = info.Uid
			refresh()
		end)
	end
	local detail = panel(body)
	detail.Size = UDim2.new(0, 366, 1, 0)
	local item = view.Magic and state.Gears[view.Magic]
	if not item then
		hint(detail, "Bring me a piece of gear and I will make it better. Shelby, chests and elites all have some.")
		return
	end
	header(detail, item)
	for index, stat in ipairs(item.Stats) do
		local coins, dust = Equipment.EnchantCost(item, stat)
		local row = New("Frame", { Name = stat[1], Position = UDim2.fromOffset(14, 206 + (index - 1) * 64), Size = UDim2.new(1, -28, 0, 58), BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = detail }, { Theme.Corner(16) })
		Theme.Label({ Text = Equipment.Stats[stat[1]].Name, TextSize = 16, Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -170, 0, 20), Parent = row })
		local text = Equipment.Format(item, stat)
		if coins then
			text ..= " → " .. Equipment.Format(item, { stat[1], stat[2], stat[3] + 1 })
		end
		Theme.Label({ Name = "Change", Text = text, TextSize = 15, TextColor3 = Theme.Sets.Green.Light, Position = UDim2.fromOffset(14, 24), Size = UDim2.new(1, -170, 0, 18), Parent = row })
		-- Pět teček = kolikrát už je stat vylepšený.
		for step = 1, Equipment.MaxPlus do
			New("Frame", { Position = UDim2.fromOffset(14 + (step - 1) * 14, 45), Size = UDim2.fromOffset(9, 7), BackgroundColor3 = step <= stat[3] and Theme.Sets.Purple.Light or Theme.PanelDark, BorderSizePixel = 0, Parent = row }, { Theme.Corner(4) })
		end
		local ready = coins and state.Coins >= coins and (state.Dust or 0) >= dust
		local _, face = Theme.Button({ Name = "Improve", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0.5, 0), Size = UDim2.fromOffset(142, 46), Parent = row }, ready and Theme.Sets.Purple or Theme.Sets.Grey, coins and { Radius = 14, Lip = 5 } or { Text = "Max", TextSize = 18, Radius = 14, Lip = 5 }, coins and function()
			action("enchant", { Uid = view.Magic, Stat = index })
		end or nil)
		if coins then
			local price = New("Frame", { Name = "Price", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -4), Parent = face }, { Theme.List("Horizontal", 3, "Center", "Center") })
			Icons.Model("Coin", { LayoutOrder = 1, Size = UDim2.fromOffset(22, 22), Parent = price })
			Theme.Label({ Name = "Coins", LayoutOrder = 2, Text = Theme.Number(coins), TextSize = 16, Outline = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = price })
			Icons.Supply("Dust", { LayoutOrder = 3, Size = UDim2.fromOffset(22, 22), Parent = price })
			Theme.Label({ Name = "Dust", LayoutOrder = 4, Text = tostring(dust), TextSize = 16, Outline = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = price })
		end
	end
end

-- Cena v řádku: mince (nepovinné) a prach.
local function price(parent, coins, dust, size)
	local row = New("Frame", { Name = "Price", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -4), Parent = parent }, { Theme.List("Horizontal", 3, "Center", "Center") })
	if coins then
		Icons.Model("Coin", { LayoutOrder = 1, Size = UDim2.fromOffset(size + 6, size + 6), Parent = row })
		Theme.Label({ Name = "Coins", LayoutOrder = 2, Text = Theme.Number(coins), TextSize = size, Outline = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
	end
	Icons.Supply("Dust", { LayoutOrder = 3, Size = UDim2.fromOffset(size + 6, size + 6), Parent = row })
	Theme.Label({ Name = "Dust", LayoutOrder = 4, Text = tostring(dust), TextSize = size, Outline = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
	return row
end

-- Co kouzlo dává a bere, pod sebou. item = na čem je (nebo by bylo), podle něj se počítají čísla.
local function gains(parent, item, magic, x, y, wide)
	for index, gain in ipairs(magic.Gains) do
		Theme.Label({ Name = "Gain" .. index, Text = Equipment.MagicText(item, magic, gain) .. " " .. Equipment.Stats[gain[1]].Name:lower(), TextSize = 15, TextColor3 = gain[2] < 0 and Theme.Sets.Red.Light or Theme.Sets.Green.Light, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(x, y + (index - 1) * 17), Size = UDim2.new(1, -wide, 0, 17), Parent = parent })
	end
end

-- Svitky a knihy: vlevo výbava, uprostřed její tři místa na kouzla, vpravo svitky, které hráč našel.
function render.Scrolls(body, state, view, action, refresh)
	local list = GearView.Sorted(state.Gears)
	if not (view.Magic and state.Gears[view.Magic]) then
		view.Magic = list[1] and list[1].Uid
	end
	local grid = shelf(body, 66)
	grid.Size = UDim2.new(0, 262, 1, -54)
	grid.UIGridLayout.CellSize = UDim2.new(1 / 3, -10, 0, 76)
	for index, info in ipairs(list) do
		GearView.Tile({ Name = info.Uid, LayoutOrder = index, Parent = grid }, info.Item, { Size = 54, Selected = view.Magic == info.Uid, Worn = GearView.IsWorn(state, info.Uid) }, function()
			view.Magic = info.Uid
			refresh()
		end)
	end
	local item = view.Magic and state.Gears[view.Magic]
	local middle = New("Frame", { Name = "Detail", Position = UDim2.fromOffset(266, 66), Size = UDim2.new(1, -576, 1, -66), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24) })
	local right = GearView.Grid(body, { Name = "Found", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, 0), Size = UDim2.new(0, 308, 1, 6) }, 1, 76, 8)
	if not item then
		hint(middle, "Bring me a piece of gear and a scroll. I will write the spell on it.")
		return
	end
	local kind = Equipment.Bases[item.Base].Kind

	-- Nalezené svitky. Ty, které na vybraný kus jdou, jsou nahoře.
	local found = {}
	for uid, scroll in pairs(state.Scrolls or {}) do
		table.insert(found, { Uid = uid, Scroll = scroll, Problem = Scrolls.Problem(item, kind, scroll) })
	end
	table.sort(found, function(a, b)
		if (a.Problem == nil) ~= (b.Problem == nil) then
			return a.Problem == nil
		elseif a.Scroll.Tier ~= b.Scroll.Tier then
			return a.Scroll.Tier > b.Scroll.Tier
		end
		return a.Uid < b.Uid
	end)
	local picked = nil
	for _, info in ipairs(found) do
		if info.Uid == view.Scroll and not info.Problem then
			picked = info
		end
	end
	for index, info in ipairs(found) do
		local spell = Scrolls.Get(info.Scroll.Id)
		local _, face = Theme.Tile({ Name = info.Uid, LayoutOrder = index, Parent = right }, info.Problem and Theme.Sets.Card or Theme.Sets.Purple, picked == info, function()
			view.Scroll = info.Uid
			refresh()
		end)
		Icons.Scroll(info.Scroll, { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(56, 56), Parent = face })
		Theme.Label({ Name = "Name", Text = Scrolls.Name(info.Scroll), TextSize = 15, TextColor3 = spell.Color:Lerp(Theme.White, 0.45), TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(68, 4), Size = UDim2.new(1, -74, 0, 18), Parent = face })
		gains(face, item, info.Scroll, 68, 21, 74)
	end
	if #found == 0 then
		Theme.Text({ Name = "Empty", Text = "You have no scrolls yet. Look into chests and bookshelves, and ask the bosses nicely.", TextSize = 16, TextColor3 = Theme.Muted, Center = true, Size = UDim2.new(1, 0, 0, 90), Parent = right })
	end

	Icons.Gear(item, { Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(58, 58), Parent = middle })
	Theme.Label({ Name = "Name", Text = Equipment.Name(item), TextSize = 18, TextWrapped = true, TextColor3 = GearView.Rarity(item).Light, Position = UDim2.fromOffset(78, 8), Size = UDim2.new(1, -90, 0, 40), Parent = middle })
	Theme.Label({ Name = "Slots", Text = #(item.Magic or {}) .. " of " .. Scrolls.Most .. " spells", TextSize = 15, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(78, 48), Size = UDim2.new(1, -90, 0, 18), Parent = middle })
	for index = 1, Scrolls.Most do
		local magic = item.Magic and item.Magic[index]
		local row = New("Frame", { Name = "Slot" .. index, Position = UDim2.fromOffset(12, 76 + (index - 1) * 88), Size = UDim2.new(1, -24, 0, 80), BackgroundColor3 = magic and Theme.Card or Theme.Ink, BorderSizePixel = 0, Parent = middle }, { Theme.Corner(14) })
		if magic then
			local spell = Scrolls.Get(magic.Id)
			Theme.Stroke(spell.Color, 2, true).Parent = row
			Theme.Label({ Name = "Name", Text = spell.Name .. (magic.Plus > 0 and " +" .. magic.Plus or ""), TextSize = 17, TextColor3 = spell.Color:Lerp(Theme.White, 0.35), Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -130, 0, 20), Parent = row })
			gains(row, item, magic, 12, 26, 130)
			local dust = Scrolls.PlusCost(magic)
			local ready = dust and (state.Dust or 0) >= dust
			local _, face = Theme.Button({ Name = "Stronger", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -7, 0, 7), Size = UDim2.fromOffset(104, 36), Parent = row }, ready and Theme.Sets.Purple or Theme.Sets.Grey, dust and { Radius = 12, Lip = 4 } or { Text = "Max", TextSize = 16, Radius = 12, Lip = 4 }, dust and function()
				action("magic", { Uid = view.Magic, Index = index })
			end or nil)
			if dust then
				price(face, nil, "+ " .. dust, 15)
			end
			local sure = view.Burn == view.Magic .. index
			Theme.Button({ Name = "Burn", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -6), Size = UDim2.fromOffset(104, 26), Parent = row }, sure and Theme.Sets.Red or Theme.Sets.Card, { Text = sure and "Really?" or "Burn", TextSize = 13, Radius = 9, Lip = 3 }, function()
				if sure then
					view.Burn = nil
					action("magic", { Uid = view.Magic, Index = index, Burn = true })
				else
					view.Burn = view.Magic .. index
					refresh()
				end
			end)
		elseif picked and index == #(item.Magic or {}) + 1 then
			local spell = Scrolls.Get(picked.Scroll.Id)
			Theme.Label({ Name = "Name", Text = spell.Name, TextSize = 17, TextColor3 = spell.Color:Lerp(Theme.White, 0.35), TextTransparency = 0.2, Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 20), Parent = row })
			gains(row, item, picked.Scroll, 12, 26, 24)
		else
			Theme.Label({ Name = "Free", Text = "Room for a spell", TextSize = 16, TextColor3 = Theme.Muted, Center = true, Size = UDim2.fromScale(1, 1), Parent = row })
		end
	end
	local coins, dust
	if picked then
		coins, dust = Scrolls.WriteCost(picked.Scroll)
	end
	local good = picked and state.Coins >= coins and (state.Dust or 0) >= dust
	local _, face = bigButton(middle, "Write", good, picked and { Radius = 16, Lip = 6 } or { Text = "Pick a scroll", TextSize = 20 }, picked and function()
		action("writeScroll", { Uid = view.Magic, Scroll = picked.Uid })
		view.Scroll = nil
	end or nil)
	if picked then
		local row = price(face, coins, dust, 21)
		row.UIListLayout.Padding = UDim.new(0, 6)
		Theme.Label({ Name = "Text", LayoutOrder = 0, Text = "Write", TextSize = 22, Outline = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
	end
end

-- place = "Forge", "Enchant" nebo "Kitchen".
function Workshop.Create(gui, place, action, onToggle)
	local state, view = nil, { Tab = ({ Forge = "Craft", Enchant = "Enchant", Kitchen = "Cook" })[place] }
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, LAYOUT[place], close)

	local function refresh()
		if not Motion.IsOpen(window) or not state then
			return
		end
		for _, holder in ipairs({ body, side }) do
			Theme.Clear(holder)
		end
		if place ~= "Kitchen" then
			GearView.Supply(side, "Dust", tostring(state.Dust or 0), 46, 1)
		end
		Theme.Pill({ LayoutOrder = 2, Parent = side }, { Icon = "Coin", Text = Theme.Number(state.Coins), TextSize = 25, Height = 46, Color = Theme.Coin })
		if TABS[place] then
			for index, info in ipairs(TABS[place]) do
				Theme.Button({ Name = "Tab" .. info[1], Position = UDim2.fromOffset((index - 1) * 192, 0), Size = UDim2.fromOffset(182, 52), Parent = body }, view.Tab == info[1] and Theme.Sets.Gold or Theme.Sets.Card, { Text = info[2], TextSize = 19, Radius = 16, Lip = 6 }, function()
					view.Tab = info[1]
					refresh()
				end)
			end
		end
		render[view.Tab](body, state, view, action, refresh)
	end

	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if window.Visible and root then
				local spot = place == "Forge" and WorldMap.Keepers.Bram or place == "Kitchen" and (view.Spot or WorldMap.Kitchen) or WorldMap.Velvet
				if Vector3.new(root.Position.X - spot.X, 0, root.Position.Z - spot.Z).Magnitude > 34 then
					close()
				end
			end
		end
	end)

	return {
		-- spot = kde kotlík stojí, když to není ten ve vesnici (oheň v tábořišti).
		Open = function(spot)
			view.Spot = spot
			Motion.Open(window)
			refresh()
			onToggle(place)
		end,
		Close = close,
		Tab = function(name)
			view.Tab = name
			refresh()
		end,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return Workshop
