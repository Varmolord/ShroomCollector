-- Okna: batoh, vylepšení, ShroomDex a mapa. Otevřené je vždy nejvýš jedno.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Gamepasses = require(Modules:WaitForChild("Gamepasses"))
local Hotbar = require(Modules:WaitForChild("Hotbar"))
local Items = require(Modules:WaitForChild("Items"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Upgrades = require(Modules:WaitForChild("Upgrades"))
local Backpacks = require(Modules:WaitForChild("Backpacks"))
local Sale = require(Modules:WaitForChild("Sale"))
local Traders = require(Modules:WaitForChild("Traders"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Variants = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Variants"))
local QuestGivers = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("QuestGivers"))
local MapView = require(script.Parent:WaitForChild("MapView"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Panels = {}

local New = Theme.New
local LAYOUT = {
	Bag = { Title = "Backpack", Icon = "IconPack", Set = Theme.Sets.Red, Width = 960, Height = 540 },
	Shop = { Title = "Upgrades", Icon = "Stall", Set = Theme.Sets.Gold, Width = 980, Height = 552 },
	Dex = { Title = "Dex", Icon = "IconBook", Set = Theme.Sets.Blue, Width = 960, Height = 540 },
	Map = { Title = "Travel", Icon = "ArrowSign", Set = Theme.Sets.Green, Width = 980, Height = 564 },
}
local UPGRADE_ICONS = { Click = "IconGlove", Backpack = "IconPack", Merchant = "IconTag", Speed = "IconBoot", Luck = "IconClover" }

-- Houby seřazené od nejběžnější po nejvzácnější.
local order = {}
for id in pairs(MushroomData) do
	table.insert(order, id)
end
table.sort(order, function(a, b)
	local first, second = MushroomData[a], MushroomData[b]
	if first.Level ~= second.Level then
		return first.Level < second.Level
	end
	return first.MaxValue < second.MaxValue
end)

-- V batohu jsou za houbami ještě lesní plody a žaludy.
local bagOrder = table.clone(order)
for _, id in ipairs(Items.GoodsOrder) do
	table.insert(bagOrder, id)
end

local places = { { Id = "Village", Name = "Village", Level = 1, X = 0, Z = 0, Color = Color3.fromRGB(138, 106, 74), ValueMultiplier = 1, Mushrooms = WorldMap.Zones[1].Mushrooms } }
for _, zone in ipairs(WorldMap.Zones) do
	if zone.Distance > 0 then -- les začíná hned za vesnicí
		table.insert(places, zone)
	end
end

-- Dex: kategorie všeho, co se dá sebrat.
local CATEGORIES = {
	{ Id = "Mushrooms", Name = "Mushrooms", Icon = "ShroomA", Set = "Red", Items = {} },
	{ Id = "Bosses", Name = "Bosses", Icon = "IconGlove", Set = "Crimson", Items = {} },
	{ Id = "Fruit", Name = "Fruit & nuts", Icon = "IconBerries", Set = "Green", Items = {} },
	{ Id = "Fish", Name = "Fish", Icon = "SwimTrout", Set = "Blue", Items = {} },
	{ Id = "Lost", Name = "Lost things", Icon = "Trader", Set = "Teal", Items = {} },
}
for _, id in ipairs(bagOrder) do
	for _, category in ipairs(CATEGORIES) do
		if category.Id == Items.Category(id) then
			table.insert(category.Items, id)
		end
	end
end

local homes = {}
for _, zone in ipairs(WorldMap.Zones) do
	for _, entry in ipairs(zone.Mushrooms) do
		homes[entry.id] = homes[entry.id] or zone.Name
	end
end

local function grid(body, width, columns, height)
	local scroll = New("ScrollingFrame", {
		Position = UDim2.fromOffset(-6, -6),
		Size = UDim2.new(0, width + 24, 1, 12),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Theme.Muted,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = body,
	}, {
		New("UIGridLayout", { CellSize = UDim2.fromOffset((width - (columns - 1) * 14) / columns, height), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder }),
		New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingRight = UDim.new(0, 18) }),
	})
	return scroll
end

local function detail(body, set)
	local frame = New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 268, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, {
		Theme.Corner(24),
		Theme.List("Vertical", 9, "Center"),
		Theme.Padding(18, 18),
	})
	local picture = Theme.Block({ LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 160), Parent = frame }, set, 18, 8)
	return frame, picture
end

local function chip(parent, order_, text, set)
	Theme.Pill({ LayoutOrder = order_, Parent = parent }, { Text = text, TextSize = 18, Height = 32, Back = set.Main, Outline = 2 })
end

local function line(parent, order_, icon, text)
	local row = New("Frame", { LayoutOrder = order_, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), Parent = parent })
	Icons.Model(icon, { Size = UDim2.fromOffset(30, 30), Parent = row })
	Theme.Label({ Text = text, TextSize = 18, Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -40, 1, 0), Parent = row })
end

-- Mřížka 1 až 9 místo obrázku: do kterého slotu rychlé lišty věc patří.
local function slotPicker(picture, id, state, action, view)
	local holder = New("Frame", { Name = "Slots", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 1, -24), Parent = picture }, {
		New("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 1 / 3, -5), CellPadding = UDim2.fromOffset(8, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for slot = 1, Hotbar.Size do
		local saved = (state.Slots or {})[tostring(slot)]
		Theme.Button({ Name = "Slot" .. slot, LayoutOrder = slot, Parent = holder }, saved == id and Theme.Sets.Gold or saved and Theme.Sets.Wood or Theme.Sets.Slot, { Text = tostring(slot), TextSize = 21, Radius = 10, Lip = 4 }, function()
			action("slot", { Slot = slot, Id = id })
			view.Assign = nil
			view.Select("Bag", id)
		end)
	end
end

local render = {}

function render.Bag(body, side, state, action, view)
	Theme.Pill({ Name = "Count", Parent = side }, { Text = state.Count .. " / " .. state.Capacity, TextSize = 24, Height = 46, Color = state.Count >= state.Capacity and Theme.Sets.Red.Light or Theme.White })
	local top = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -78), Parent = body })
	local tiles = grid(top, 586, 5, 106)
	local mushrooms = Sale.Of(state.Inventory, state.Quest, "Mushrooms").Value
	local goods, shown = Sale.Of(state.Inventory, state.Quest, "Goods").Value, 0
	if not state.Inventory[view.Bag] then
		view.Bag = nil
	end
	for index, id in ipairs(bagOrder) do
		local entry = state.Inventory[id]
		if entry then
			shown += 1
			view.Bag = view.Bag or id
			local tile, face = Theme.Tile({ Name = id, LayoutOrder = index, Parent = tiles }, Theme.Rarity[Items.Get(id).Rarity], id == view.Bag, function()
				view.Assign = nil
				view.Select("Bag", id)
			end)
			view.Enter(face, id == view.Bag)
			Icons.SpinOnHover(tile, Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -4, 0, 4), Size = UDim2.fromOffset(82, 82), Parent = face }))
			Theme.Label({ Text = "x" .. entry.Count, TextSize = 24, Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -7), Size = UDim2.fromOffset(80, 28), Parent = face })
		end
	end
	for index = shown + 1, 15 do
		New("Frame", { LayoutOrder = 1000 + index, BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = tiles }, { Theme.Corner(18) })
	end

	local footer = New("Frame", { Name = "Buyers", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = body }, { Theme.Corner(20) })
	local function buyer(x, icon, text, value)
		Icons.Model(icon, { Position = UDim2.new(x, 12, 0, -6), Size = UDim2.fromOffset(68, 68), Parent = footer })
		local row = New("Frame", { BackgroundTransparency = 1, Position = UDim2.new(x, 88, 0, 0), Size = UDim2.new(1 / 3, -90, 1, 0), Parent = footer }, { Theme.List("Horizontal", 10, "Left", "Center") })
		Theme.Label({ LayoutOrder = 1, Text = text, TextSize = 19, TextColor3 = Theme.Muted, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
		Theme.Pill({ LayoutOrder = 2, Parent = row }, { Icon = "Coin", Text = Theme.Number(math.floor(value * state.SellMultiplier + 0.5)), TextSize = 26, Height = 44, Color = Theme.Coin })
	end
	buyer(0, "Merchant", "Mr. Porcini", mushrooms)
	buyer(0.36, "Trader", "Shelby", goods)
	buyer(0.68, "FolkFinn", "Finn", Sale.Of(state.Inventory, state.Quest, "Fish").Value)

	local selected = view.Bag
	if selected then
		local data, entry = Items.Get(selected), state.Inventory[selected]
		local set = Theme.Rarity[data.Rarity]
		local frame, picture = detail(top, set)
		local food = Hotbar.Food(selected)
		if food then
			picture.Size = UDim2.new(1, 0, 0, 132)
		end
		if food and view.Assign then
			slotPicker(picture, selected, state, action, view)
		else
			local size = food and 118 or 144
			Icons.SpinAlways(Icons.Item(selected, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(size, size), Parent = picture }))
		end
		Theme.Label({ LayoutOrder = 2, Text = data.Name, TextSize = 26, Center = true, Size = UDim2.new(1, 0, 0, 30), Parent = frame })
		chip(frame, 3, data.Rarity, set)
		if data.Lost then
			Theme.Text({ LayoutOrder = 4, Text = "Shelby dropped this. Give it back for a reward, or keep it.", TextSize = 16, Center = true, Size = UDim2.new(1, 0, 0, 90), Parent = frame })
			return
		end
		Theme.Pill({ LayoutOrder = 4, Parent = frame }, { Icon = "Coin", Text = Theme.Number(math.floor(entry.Value * state.SellMultiplier + 0.5)), TextSize = 30, Height = 48, Color = Theme.Coin, Back = Theme.PanelDark })
		if food then
			line(frame, 5, food.Heal and "MiniHeart" or "IconStar", food.Heal and "Heals " .. food.Heal .. " health" or food.Status.Text)
			local row = New("Frame", { Name = "Use", LayoutOrder = 6, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), Parent = frame })
			Theme.Button({ Name = "Eat", Size = UDim2.new(0.5, -5, 1, 0), Parent = row }, Theme.Sets.Green, { Text = "Eat", TextSize = 20, Radius = 14, Lip = 5 }, function()
				action("eat", selected)
			end)
			Theme.Button({ Name = "Slot", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, -5, 1, 0), Parent = row }, view.Assign and Theme.Sets.Grey or Theme.Sets.Gold, { Text = view.Assign and "Back" or "Quick slot", TextSize = 17, Radius = 14, Lip = 5 }, function()
				view.Assign = not view.Assign
				view.Select("Bag", selected)
			end)
			return
		end
		Theme.Label({ LayoutOrder = 5, Text = entry.Count == 1 and "for one" or ("for all " .. entry.Count), TextSize = 17, TextColor3 = Theme.Muted, Center = true, Size = UDim2.new(1, 0, 0, 20), Parent = frame })
		-- Kdo dá nejvíc, případně že je věc slíbená Barkleymu.
		if state.Quest and state.Quest.Target == selected and state.Quest.Kind == "Collect" then
			local giver = QuestGivers.Get(state.Quest.Giver or "Forest")
			line(frame, 6, giver.Model, giver.Name .. " is waiting")
		elseif Items.IsMushroom(selected) then
			local buyer = Traders.Best(selected)[1] or Traders.Village
			line(frame, 6, buyer == Traders.Village and "Merchant" or "Trader" .. buyer, "Sell to " .. Traders.List[buyer].Name)
		elseif data.Fish then
			line(frame, 6, "FolkFinn", "Sell to Finn")
		end
	else
		Theme.Text({ Text = "Nothing here yet. Walk into the forest, find a mushroom and do what it asks for.", TextSize = 18, Center = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 130), Size = UDim2.fromOffset(248, 120), Parent = top })
	end
end

function render.Shop(body, side, state, action, view)
	Theme.Pill({ Name = "Coins", Parent = side }, { Icon = "Coin", Text = Theme.Number(state.Coins), TextSize = 26, Height = 48, Color = Theme.Coin })
	New("UIGridLayout", { CellSize = UDim2.new(1 / 3, -11, 0.5, -8), CellPadding = UDim2.fromOffset(16, 16), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })

	local function card(index, set, icon, title, text)
		-- Karta je v průhledném rámečku, aby se při animaci zvětšovala od středu.
		local cell = New("Frame", { LayoutOrder = index, BackgroundTransparency = 1, Parent = body })
		local block = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, set, 24, 0)
		view.Enter(block, false)
		local slot = New("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = set.Dark, BorderSizePixel = 0, Parent = block }, { Theme.Corner(20) })
		local picture = Icons.Model(icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(76, 76), Parent = slot })
		Icons.SpinOnHover(block, picture)
		Theme.Label({ Text = title, TextSize = 21, Position = UDim2.fromOffset(108, 16), Size = UDim2.new(1, -116, 0, 26), Parent = block })
		Theme.Text({ Text = text, Position = UDim2.fromOffset(108, 44), Size = UDim2.new(1, -118, 0, 50), Parent = block })
		return block, picture
	end
	local function buttonArea(name)
		return { Name = name, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -13), Size = UDim2.new(1, -28, 0, 54) }
	end

	for index, id in ipairs(Upgrades.Order) do
		local upgrade = Upgrades.List[id]
		local level = state.Upgrades[id] or 0
		local cost = Upgrades.Cost(id, level)
		local icon, text = UPGRADE_ICONS[id], upgrade.Description
		if id == "Backpack" then
			-- Ukáže další model, který hráč dostane na záda.
			local coming = Backpacks.Next(state.Upgrades)
			icon = (coming or Backpacks.For(state.Upgrades)).Model
			text = coming and ("+10 space. Level " .. coming.Level .. ": " .. coming.Name) or text
		end
		local block, picture = card(index, Theme.Sets.Card, icon, upgrade.Name, text)
		local _, fill, label = Theme.Bar({ Position = UDim2.fromOffset(14, 108), Size = UDim2.new(1, -28, 0, 26), Parent = block }, Theme.Gold, Color3.fromRGB(255, 228, 138), 17)
		fill.Size = UDim2.fromScale(level > 0 and math.max(level / upgrade.MaxLevel, 0.08) or 0, 1)
		label.Text = level .. " / " .. upgrade.MaxLevel
		-- Právě koupené vylepšení poskočí.
		if view.Levels and level > (view.Levels[id] or 0) then
			Motion.Bump(block, 0.06)
			Motion.Bump(picture, 0.5)
		end
		local area = buttonArea(id)
		area.Parent = block
		if cost then
			Theme.Button(area, state.Coins >= cost and Theme.Sets.Green or Theme.Sets.Grey, { Text = Theme.Number(cost), Icon = "Coin", TextSize = 25 }, function()
				action("buy", id)
			end)
		else
			area.BackgroundColor3, area.Text, area.Center, area.TextColor3, area.TextSize, area.BackgroundTransparency = Theme.PanelDark, "Max level", true, Theme.Muted, 22, 0
			Theme.Corner(18).Parent = Theme.Label(area)
		end
	end

	view.Levels = table.clone(state.Upgrades)

	local pass = card(50, { Main = Color3.fromRGB(107, 63, 158), Dark = Color3.fromRGB(79, 43, 122), Light = Color3.fromRGB(150, 104, 204) }, "IconStar", "Rare Hunter", "Find rare mushrooms more often, forever")
	Theme.Label({ Text = "Game pass", TextSize = 18, TextColor3 = Theme.Coin, Center = true, Position = UDim2.fromOffset(0, 108), Size = UDim2.new(1, 0, 0, 26), Parent = pass })
	local area = buttonArea("Pass")
	area.Parent = pass
	if state.RarityPass then
		Theme.Button(area, Theme.Sets.Grey, { Text = "Owned", TextSize = 25 })
	else
		Theme.Button(area, Theme.Sets.Gold, { Text = "Get pass", TextSize = 25 }, function()
			MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, Gamepasses.RARITY_BOOST)
		end)
	end
end

function render.Dex(body, side, state, _, view)
	view.Category = view.Category or "Mushrooms"
	local current, total, all = CATEGORIES[1], 0, 0
	for index, category in ipairs(CATEGORIES) do
		local found = 0
		for _, id in ipairs(category.Items) do
			found += state.Dex[id] and 1 or 0
		end
		total += found
		all += #category.Items
		local chosen = category.Id == view.Category
		if chosen then
			current = category
		end
		local tab, face = Theme.Tile({ Name = "Tab" .. category.Id, Position = UDim2.fromOffset((index - 1) * 149, 0), Size = UDim2.fromOffset(139, 58), Parent = body }, chosen and Theme.Sets[category.Set] or Theme.Sets.Card, chosen, function()
			view.Dex = nil
			view.Select("Category", category.Id)
		end)
		Icons.SpinOnHover(tab, Icons.Model(category.Icon, { Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(38, 38), Parent = face }))
		Theme.Label({ Text = category.Name, TextSize = 15, Outline = 2, Position = UDim2.fromOffset(44, 7), Size = UDim2.new(1, -46, 0, 20), Parent = face })
		Theme.Label({ Text = found .. " / " .. #category.Items, TextSize = 15, Outline = 2, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(44, 26), Size = UDim2.new(1, -46, 0, 20), Parent = face })
	end
	Theme.Pill({ Name = "Found", Parent = side }, { Text = total .. " / " .. all .. " found", TextSize = 24, Height = 46 })

	local list = New("Frame", { Name = "List", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 1, -76), Parent = body })
	local tiles = grid(list, 586, 5, 104)
	if not table.find(current.Items, view.Dex) then
		view.Dex = current.Items[1]
	end
	for index, id in ipairs(current.Items) do
		local known = state.Dex[id] == true
		local tile, face = Theme.Tile({ Name = id, LayoutOrder = index, Parent = tiles }, known and Theme.Rarity[Items.Get(id).Rarity] or Theme.Sets.Card, id == view.Dex, function()
			view.Select("Dex", id)
		end)
		view.Enter(face, id == view.Dex)
		Icons.SpinOnHover(tile, Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(84, 84), Parent = face }, not known))
	end

	local id = view.Dex
	local data, known = Items.Get(id), state.Dex[id] == true
	local set = known and Theme.Rarity[data.Rarity] or Theme.Sets.Card
	local frame, picture = detail(body, set)
	Icons.SpinAlways(Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(146, 146), Parent = picture }, not known))
	Theme.Label({ LayoutOrder = 2, Text = known and data.Name or "Undiscovered", TextSize = 25, Center = true, Size = UDim2.new(1, 0, 0, 30), Parent = frame })
	chip(frame, 3, known and data.Rarity or "???", set)
	if Items.IsMushroom(id) then
		-- Tři varianty: nalezené v barvách, ostatní jako stín, a šance na lepší raritu.
		local found = New("Frame", { Name = "Variants", LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 78), Parent = frame }, { Theme.List("Horizontal", 8, "Center", "Center") })
		for index, tier in ipairs(Variants.Tiers) do
			local seen = state.Variants and state.Variants[Variants.Key(id, index)] == true or index == 1 and known
			local slot = New("Frame", { Name = "Variant" .. index, LayoutOrder = index, Size = UDim2.fromOffset(68, 76), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = found }, { Theme.Corner(14) })
			Icons.Mushroom(id, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(52, 52), Parent = slot }, not seen, index)
			Theme.Label({ Text = math.floor(tier.Luck * 100 + 0.5) .. "%", TextSize = 15, TextColor3 = Theme.Coin, Center = true, Position = UDim2.new(0, 0, 1, -22), Size = UDim2.new(1, 0, 0, 18), Parent = slot })
		end
		line(frame, 5, "ArrowSign", homes[id] or "Somewhere")
		line(frame, 6, "IconStar", "From level " .. data.Level)
		local buyer = Traders.Best(id)[1] or Traders.Village
		line(frame, 7, buyer == Traders.Village and "Merchant" or "Trader" .. buyer, "Sell to " .. Traders.List[buyer].Name)
	else
		line(frame, 4, "ArrowSign", data.Zone and Traders.ZoneName(data.Zone) or data.Source)
		if data.Fish then
			local best = state.Fish and state.Fish[id]
			line(frame, 5, "IconStar", best and "Your best: " .. best .. " cm" or "Catch it with a rod")
			line(frame, 6, "FolkFinn", "Sell to Finn")
			return
		end
		line(frame, 5, "Trader", data.Lost and "Shelby wants it back" or "Sell to Shelby")
	end
end

function render.Map(body, _, state, action, view)
	view.Map = view.Map or "Village"
	local place = places[1]
	for _, info in ipairs(places) do
		if info.Id == view.Map then
			place = info
		end
	end
	local map = MapView.Create({ Size = UDim2.new(0, 506, 1, 0), Parent = body })
	for _, info in ipairs(places) do
		local open = state.Level >= info.Level
		local color = open and info.Color or Color3.fromRGB(77, 95, 89)
		local pin, face = Theme.Tile({
			Name = info.Id,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = MapView.Pin(info.Id),
			Size = UDim2.fromOffset(136, 40),
			ZIndex = 5,
			Parent = map,
		}, { Main = color, Dark = color:Lerp(Theme.Ink, 0.35), Light = color:Lerp(Theme.White, 0.35) }, info.Id == view.Map, function()
			view.Select("Map", info.Id)
		end)
		pin.ZIndex = info.Id == view.Map and 7 or 5
		local row = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -6), Parent = face }, { Theme.List("Horizontal", 3, "Center", "Center") })
		if not open then
			Icons.Model("IconLock", { LayoutOrder = 1, Size = UDim2.fromOffset(26, 26), Parent = row })
		else
			-- Hlava obchodníka, který v zóně vykupuje.
			Icons.Model(Traders.List[info.Id] and "Trader" .. info.Id or "Merchant", { LayoutOrder = 1, Size = UDim2.fromOffset(28, 28), Parent = row })
		end
		Theme.Label({ LayoutOrder = 2, Text = open and info.Name:gsub("^Mushroom ", "") or ("Level " .. info.Level), TextSize = 15, Outline = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
	end
	MapView.Follow(map)

	local panel = New("Frame", { Name = "Detail", Position = UDim2.fromOffset(526, 0), Size = UDim2.new(1, -526, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24), Theme.Padding(24, 22) })
	local open = state.Level >= place.Level
	Theme.Label({ Text = place.Name, TextSize = 31, Size = UDim2.new(1, 0, 0, 38), Parent = panel })
	local rows = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 108), Parent = panel }, { Theme.List("Vertical", 8) })
	line(rows, 1, "IconStar", place.Id == "Village" and "Sell, upgrade and rest" or ("Level " .. place.Level))
	if place.ValueMultiplier > 1 then
		line(rows, 2, "Coin", "Mushrooms worth " .. place.ValueMultiplier .. "x")
	end
	local trader = Traders.List[place.Id]
	line(rows, 3, trader and "Trader" .. place.Id or "Merchant", trader and (trader.Name .. " buys them at full price") or "Mr. Porcini buys every mushroom")
	Theme.Label({ Text = "Grows here", TextSize = 18, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(0, 166), Size = UDim2.new(1, 0, 0, 24), Parent = panel })
	local growing = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 196), Size = UDim2.new(1, 0, 0, 160), Parent = panel }, {
		New("UIGridLayout", { CellSize = UDim2.fromOffset(58, 58), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for index, entry in ipairs(place.Mushrooms) do
		local slot = New("Frame", { LayoutOrder = index, BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = growing }, { Theme.Corner(16) })
		Icons.Mushroom(entry.id, { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(52, 52), Parent = slot }, not state.Dex[entry.id])
	end
	local area = { Name = "Travel", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 68), Parent = panel }
	if open then
		Theme.Button(area, Theme.Sets.Green, { Text = "Travel", TextSize = 30, Radius = 20 }, function()
			action("travel", place.Id)
			view.Close()
		end)
	else
		area.Name = "Locked"
		area.BackgroundColor3, area.BorderSizePixel = Theme.Ink, 0
		local locked = New("Frame", area, { Theme.Corner(20), Theme.List("Horizontal", 8, "Center", "Center") })
		Icons.Model("IconLock", { LayoutOrder = 1, Size = UDim2.fromOffset(36, 36), Parent = locked })
		Theme.Label({ LayoutOrder = 2, Text = "Unlocks at level " .. place.Level, TextSize = 22, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = locked })
	end
end

function Panels.Create(gui, action, onToggle)
	local current, state = nil, nil
	local windows = {}
	local view = {}

	-- Při otevření okna dlaždice naskakují jedna po druhé, při výběru jen poskočí ta vybraná.
	local order_ = 0
	view.Enter = function(item, selected)
		if view.Opening then
			order_ += 1
			Motion.PopIn(item, 0.08 + order_ * 0.018)
		elseif selected and view.Picked then
			Motion.Bump(item, 0.12)
		end
	end

	local function refresh(opening)
		view.Opening, order_ = opening == true, 0
		if not current or not state then
			return
		end
		local window = windows[current]
		for _, holder in ipairs({ window.Body, window.Side }) do
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") or child:IsA("UIGridLayout") then
					child:Destroy()
				end
			end
		end
		render[current](window.Body, window.Side, state, action, view)
		view.Picked = false
	end

	local function toggle(name)
		if current then
			Motion.Close(windows[current])
		end
		current = current ~= name and name or nil
		if current then
			view.Levels, view.Assign = nil, nil
			Motion.Open(windows[current])
			refresh(true)
		end
		if onToggle then
			onToggle(current)
		end
	end
	view.Select = function(panel, id)
		view[panel] = id
		view.Picked = true
		refresh()
	end
	view.Close = function()
		if current then
			toggle(current)
		end
	end

	for name, info in pairs(LAYOUT) do
		windows[name] = Theme.Window(gui, { Name = "Panel" .. name, Title = info.Title, Icon = info.Icon, Set = info.Set, Width = info.Width, Height = info.Height }, view.Close)
	end

	return toggle, function(newState)
		state = newState
		refresh()
	end, view.Close
end

return Panels
