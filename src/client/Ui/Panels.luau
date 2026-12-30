-- Okna: batoh, vylepšení, ShroomDex a mapa. Otevřené je vždy nejvýš jedno.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Gamepasses = require(Modules:WaitForChild("Gamepasses"))
local Hotbar = require(Modules:WaitForChild("Hotbar"))
local Items = require(Modules:WaitForChild("Items"))
local Landmarks = require(Modules:WaitForChild("Landmarks"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Upgrades = require(Modules:WaitForChild("Upgrades"))
local Backpacks = require(Modules:WaitForChild("Backpacks"))
local Sale = require(Modules:WaitForChild("Sale"))
local Traders = require(Modules:WaitForChild("Traders"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Variants = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Variants"))
local QuestGivers = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("QuestGivers"))
local GearView = require(script.Parent:WaitForChild("GearView"))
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
	{ Id = "Fruit", Name = "Fruit", Icon = "IconBerries", Set = "Green", Items = {} },
	{ Id = "Fish", Name = "Fish", Icon = "SwimTrout", Set = "Blue", Items = {} },
	{ Id = "Items", Name = "Items", Thing = "LostWatch", Set = "Teal", Items = {} },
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

-- Výbava: nahoře co má hráč na sobě, pod tím všechno ostatní, dole zásoby na výrobu.
local function gearBag(body, state, action, view)
	local top = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -78), Parent = body })
	local list = GearView.Sorted(state.Gears)
	if not (view.Gear and state.Gears[view.Gear]) then
		view.Gear = list[1] and list[1].Uid
	end
	for index, kind in ipairs(Equipment.Kinds) do
		local item, uid = Equipment.Worn(state, kind)
		local place = { Name = "Worn" .. kind, Position = UDim2.fromOffset((index - 1) * 120, 0), Size = UDim2.fromOffset(106, 106), Parent = top }
		if item then
			local _, face = GearView.Tile(place, item, { Selected = view.Gear == uid, Size = 80 }, function()
				view.Select("Gear", uid)
			end)
			view.Enter(face, view.Gear == uid)
		else
			place.BackgroundColor3, place.BorderSizePixel = Theme.PanelDark, 0
			local slot = New("Frame", place, { Theme.Corner(18) })
			Theme.Label({ Text = Equipment.KindNames[kind], TextSize = 15, TextWrapped = true, TextColor3 = Theme.Muted, Center = true, Size = UDim2.fromScale(1, 1), Parent = slot })
		end
	end
	local tiles = GearView.Grid(top, { Name = "Chest", Position = UDim2.fromOffset(-6, 116), Size = UDim2.new(0, 610, 1, -112) }, 6, 90)
	local shown = 0
	for index, info in ipairs(list) do
		if not GearView.IsWorn(state, info.Uid) then
			shown += 1
			local _, face = GearView.Tile({ Name = info.Uid, LayoutOrder = index, Parent = tiles }, info.Item, { Selected = view.Gear == info.Uid, Size = 68 }, function()
				view.Select("Gear", info.Uid)
			end)
			view.Enter(face, view.Gear == info.Uid)
		end
	end
	for index = shown + 1, 18 do
		New("Frame", { LayoutOrder = 1000 + index, BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = tiles }, { Theme.Corner(18) })
	end

	local footer = New("Frame", { Name = "Supplies", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = body }, { Theme.Corner(20), Theme.List("Horizontal", 6, "Center", "Center") })
	for index, id in ipairs(GearView.SupplyList) do
		GearView.Supply(footer, id, tostring(Supplies.Count(state, id)), 48, index)
	end
	GearView.Supply(footer, "Dust", tostring(state.Dust or 0), 48, 10)
	if Supplies.Count(state, "Map") > 0 then
		Theme.Button({ Name = "UseMap", LayoutOrder = 20, Size = UDim2.fromOffset(150, 48), Parent = footer }, Theme.Sets.Gold, { Text = "Read the map", TextSize = 16, Radius = 14, Lip = 5 }, function()
			action("useMap")
			view.Close()
		end)
	end

	local item = view.Gear and state.Gears[view.Gear]
	if not item then
		Theme.Text({ Text = "No gear yet. Shelby sells some, Bram can make it from what you find, and bosses drop it now and then.", TextSize = 18, Center = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 130), Size = UDim2.fromOffset(248, 140), Parent = top })
		return
	end
	local set, rarity = GearView.Rarity(item)
	local kind = Equipment.Bases[item.Base].Kind
	local worn = GearView.IsWorn(state, view.Gear)
	local frame, picture = detail(top, set)
	picture.Size = UDim2.new(1, 0, 0, 112)
	Icons.SpinAlways(Icons.Gear(item, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(106, 106), Parent = picture }))
	Theme.Label({ Name = "GearName", LayoutOrder = 2, Text = Equipment.Name(item), TextSize = 20, TextWrapped = true, Center = true, Size = UDim2.new(1, 0, 0, 44), Parent = frame })
	chip(frame, 3, rarity .. ", level " .. item.Level, set)
	GearView.Stats(frame, item, UDim2.new(), UDim2.fromScale(1, 0), { Size = 17, Gap = 24, LayoutOrder = 4, Compare = not worn and Equipment.Worn(state, kind) or nil })
	Theme.Button({ Name = "Wear", LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 50), Parent = frame }, worn and Theme.Sets.Grey or Theme.Sets.Green, { Text = worn and "Take off" or "Equip", TextSize = 22, Radius = 16, Lip = 6 }, function()
		action("wear", view.Gear)
	end)
end

function render.Bag(body, side, state, action, view)
	for index, info in ipairs({ { false, "Items" }, { true, "Gear" } }) do
		Theme.Button({ Name = "Show" .. info[2], LayoutOrder = index, Size = UDim2.fromOffset(78, 46), Parent = side }, (view.ShowGear == true) == info[1] and Theme.Sets.Gold or Theme.Sets.Card, { Text = info[2], TextSize = 18, Radius = 15, Lip = 5 }, function()
			view.Assign = nil
			view.Select("ShowGear", info[1])
		end)
	end
	if view.ShowGear then
		gearBag(body, state, action, view)
		return
	end
	Theme.Pill({ Name = "Count", LayoutOrder = 3, Parent = side }, { Text = state.Count .. " / " .. state.Capacity, TextSize = 21, Height = 46, Color = state.Count >= state.Capacity and Theme.Sets.Red.Light or Theme.White })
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
		local food, tool = Hotbar.Food(selected), Hotbar.Tools[selected]
		local usable = food or tool
		if usable then
			picture.Size = UDim2.new(1, 0, 0, 132)
		end
		if usable and view.Assign then
			slotPicker(picture, selected, state, action, view)
		else
			local size = usable and 118 or 144
			Icons.SpinAlways(Icons.Item(selected, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(size, size), Parent = picture }))
		end
		Theme.Label({ LayoutOrder = 2, Text = data.Name, TextSize = 26, Center = true, Size = UDim2.new(1, 0, 0, 30), Parent = frame })
		chip(frame, 3, data.Rarity, set)
		-- Tlačítko na použití a na zařazení do rychlé lišty.
		local function useRow(caption, use)
			local row = New("Frame", { Name = "Use", LayoutOrder = 6, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), Parent = frame })
			Theme.Button({ Name = "Eat", Size = UDim2.new(0.5, -5, 1, 0), Parent = row }, Theme.Sets.Green, { Text = caption, TextSize = 20, Radius = 14, Lip = 5 }, use)
			Theme.Button({ Name = "Slot", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, -5, 1, 0), Parent = row }, view.Assign and Theme.Sets.Grey or Theme.Sets.Gold, { Text = view.Assign and "Back" or "Quick slot", TextSize = 17, Radius = 14, Lip = 5 }, function()
				view.Assign = not view.Assign
				view.Select("Bag", selected)
			end)
		end
		if data.Lost then
			Theme.Text({ LayoutOrder = 4, Text = (tool and tool.Text .. ". " or "") .. "Shelby dropped this. Give it back for a reward, or keep it.", TextSize = 16, Center = true, Size = UDim2.new(1, 0, 0, 80), Parent = frame })
			if tool then
				useRow(tool.Button, function()
					action("useTool", selected)
				end)
			end
			return
		elseif data.Stolen then
			Theme.Text({ LayoutOrder = 4, Text = "Stolen from somebody's house. Traders won't touch it, but the market in the village asks no questions.", TextSize = 16, Center = true, Size = UDim2.new(1, 0, 0, 110), Parent = frame })
			return
		end
		Theme.Pill({ LayoutOrder = 4, Parent = frame }, { Icon = "Coin", Text = Theme.Number(math.floor(entry.Value * state.SellMultiplier + 0.5)), TextSize = 30, Height = 48, Color = Theme.Coin, Back = Theme.PanelDark })
		if food then
			line(frame, 5, food.Heal and "MiniHeart" or "IconStar", food.Heal and "Heals " .. food.Heal .. " health" or food.Status.Text)
			useRow("Eat", function()
				action("eat", selected)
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
	-- Kategorie se vejdou vedle detailu. Kdyby jich přibylo, jde řádek posouvat.
	local tabs = New("ScrollingFrame", { Name = "Tabs", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(-6, -6), Size = UDim2.fromOffset(606, 74), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, Parent = body }, { Theme.List("Horizontal", 9), Theme.Padding(6, 6) })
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
		local tab, face = Theme.Tile({ Name = "Tab" .. category.Id, LayoutOrder = index, Size = UDim2.fromOffset(110, 58), Parent = tabs }, chosen and Theme.Sets[category.Set] or Theme.Sets.Card, chosen, function()
			view.Dex = nil
			view.Select("Category", category.Id)
		end)
		local place = { Position = UDim2.fromOffset(2, 9), Size = UDim2.fromOffset(34, 34), Parent = face }
		Icons.SpinOnHover(tab, category.Thing and Icons.Item(category.Thing, place) or Icons.Model(category.Icon, place))
		Theme.Label({ Text = category.Name, TextSize = 13, Outline = 2, Position = UDim2.fromOffset(37, 8), Size = UDim2.new(1, -38, 0, 18), Parent = face })
		Theme.Label({ Text = found .. " / " .. #category.Items, TextSize = 15, Outline = 2, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(37, 26), Size = UDim2.new(1, -38, 0, 20), Parent = face })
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
		line(frame, 5, data.Stolen and "Stall" or "Trader", data.Lost and "Shelby wants it back" or data.Stolen and "Only for the market" or "Sell to Shelby")
	end
end

-- Postava vybraná na mapě: kdo to je, k čemu je dobrá a cesta k ní.
local function landmarkDetail(panel, info, action, view)
	local set = Theme.Sets[info.Set] or Theme.Sets.Teal
	local picture = Theme.Block({ Name = "Picture", Size = UDim2.new(1, 0, 0, 190), Parent = panel }, set, 20, 8)
	Icons.SpinAlways(Icons.Model(info.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(180, 180), Parent = picture }))
	Theme.Label({ Name = "Title", Text = info.Name, TextSize = 31, Center = true, Position = UDim2.fromOffset(0, 200), Size = UDim2.new(1, 0, 0, 36), Parent = panel })
	local middle = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 240), Size = UDim2.new(1, 0, 0, 34), Parent = panel }, { Theme.List("Horizontal", 0, "Center", "Center") })
	Theme.Pill({ Parent = middle }, { Text = info.Role, TextSize = 18, Height = 32, Back = set.Main, Outline = 2 })
	Theme.Text({ Text = info.Text, TextSize = 16, Center = true, TextColor3 = Theme.White, Position = UDim2.fromOffset(0, 286), Size = UDim2.new(1, 0, 0, 66), Parent = panel })
	Theme.Button({ Name = "Travel", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 68), Parent = panel }, Theme.Sets.Green, { Text = "Travel", TextSize = 30, Radius = 20 }, function()
		action("travel", info.Id)
		view.Close()
	end)
end

function render.Map(body, _, state, action, view)
	view.Map = view.Map or "Village"
	local seen = state.Seen or {}
	local landmark = Landmarks.Get(view.Map)
	local place = places[1]
	for _, info in ipairs(places) do
		if info.Id == view.Map then
			place = info
		end
	end
	local map = view.MapObject
	if not map then
		map = MapView.Create({ Size = UDim2.new(0, 506, 1, 0), Parent = body })
		map.Frame:SetAttribute("Keep", true) -- překreslení okna mapu nechá být
		map.Open = view.MapOpen
		view.MapObject = map
	end
	if view.Opening then
		map.Reset()
	end
	local function pick(id)
		view.Select("Map", id)
	end
	map.Show(places, state, view.Map, pick)

	local panel = New("Frame", { Name = "Detail", Position = UDim2.fromOffset(526, 0), Size = UDim2.new(1, -526, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24), Theme.Padding(24, 22) })
	if landmark and seen[landmark.Id] then
		landmarkDetail(panel, landmark, action, view)
		return
	end
	local open = state.Level >= place.Level
	local known = place.Id == "Village" or seen[place.Id] == true
	Theme.Label({ Name = "Title", Text = known and place.Name or "Undiscovered place", TextSize = 31, Size = UDim2.new(1, 0, 0, 38), Parent = panel })
	local area = { Name = "Travel", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 68), Parent = panel }
	if not known then
		local rows = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 40), Parent = panel })
		line(rows, 1, "IconStar", open and "You can go there now" or "Opens at level " .. place.Level)
		Theme.Text({ Text = "Nobody has drawn this part of your map yet. Follow the road signs around the village and walk there. Places and people you meet are added to the map.", TextSize = 17, TextColor3 = Theme.White, Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 0, 130), Parent = panel })
		return
	end
	local rows = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 30), Parent = panel })
	line(rows, 1, place.ValueMultiplier > 1 and "Coin" or "IconStar", place.ValueMultiplier > 1 and "Level " .. place.Level .. ", mushrooms worth " .. place.ValueMultiplier .. "x" or "Sell, upgrade and rest")

	-- Koho tu hráč už zná. Klepnutím se mapa přiblíží k postavě.
	Theme.Label({ Text = "Who you met here", TextSize = 18, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 24), Parent = panel })
	local friends = New("Frame", { Name = "People", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 116), Size = UDim2.new(1, 0, 0, 58), Parent = panel }, { Theme.List("Horizontal", 7) })
	local home, met, hidden = place.Id == "Village" and "Forest" or place.Id, 0, 0
	for index, info in ipairs(Landmarks.Order) do
		if info.Zone == home then
			if seen[info.Id] then
				met += 1
				local tile, face = Theme.Button({ Name = info.Id, LayoutOrder = index, Size = UDim2.fromOffset(52, 54), Parent = friends }, Theme.Sets[info.Set] or Theme.Sets.Teal, { Radius = 15, Lip = 5 }, function()
					map.Focus(info.X, info.Z, info.Zone == "Forest" and 11 or 6)
					pick(info.Id)
				end)
				Icons.SpinOnHover(tile, Icons.Model(info.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(46, 46), Parent = face }))
			else
				hidden += 1
			end
		end
	end
	if hidden > 0 then
		local more = New("Frame", { Name = "Hidden", LayoutOrder = 1000, Size = UDim2.fromOffset(52, 50), BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = friends }, { Theme.Corner(15) })
		Theme.Label({ Text = "?" .. (hidden > 1 and " " .. hidden or ""), TextSize = 21, TextColor3 = Theme.Muted, Center = true, Size = UDim2.fromScale(1, 1), Parent = more })
	end

	Theme.Label({ Text = "Grows here", TextSize = 18, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(0, 186), Size = UDim2.new(1, 0, 0, 24), Parent = panel })
	local growing = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 214), Size = UDim2.new(1, 0, 0, 150), Parent = panel }, {
		New("UIGridLayout", { CellSize = UDim2.fromOffset(52, 52), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for index, entry in ipairs(place.Mushrooms) do
		local slot = New("Frame", { LayoutOrder = index, BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = growing }, { Theme.Corner(15) })
		Icons.Mushroom(entry.id, { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(46, 46), Parent = slot }, not state.Dex[entry.id])
	end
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
				if (child:IsA("GuiObject") or child:IsA("UIGridLayout")) and not child:GetAttribute("Keep") then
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
	view.MapOpen = function()
		return current == "Map"
	end
	view.Close = function()
		if current then
			toggle(current)
		end
	end

	for name, info in pairs(LAYOUT) do
		windows[name] = Theme.Window(gui, { Name = "Panel" .. name, Title = info.Title, Icon = info.Icon, Set = info.Set, Width = info.Width, Height = info.Height }, view.Close)
	end

	-- V záhlaví batohu je ten, který má hráč na zádech.
	local wearing = nil
	return toggle, function(newState)
		state = newState
		local pack = Backpacks.For(state.Upgrades or {}).Model
		if pack ~= wearing then
			wearing = pack
			local old = windows.Bag.Emblem
			local emblem = Icons.Model(pack, { Name = "Emblem", Position = old.Position, Size = old.Size, ZIndex = old.ZIndex, Parent = windows.Bag })
			Icons.SpinOnHover(emblem, emblem)
			old:Destroy()
		end
		refresh()
	end, view.Close
end

return Panels
