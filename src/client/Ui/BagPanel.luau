-- Jedno okno pod klávesou B: postava s výbavou, obsah batohu, zahazování věcí a záložka s výrobou.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Book = require(Modules:WaitForChild("Book"))
local Camps = require(Modules:WaitForChild("Camps"))
local Classes = require(Modules:WaitForChild("Classes"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Gear = require(Modules:WaitForChild("Gear"))
local Homes = require(Modules:WaitForChild("Homes"))
local Hotbar = require(Modules:WaitForChild("Hotbar"))
local Items = require(Modules:WaitForChild("Items"))
local QuestGivers = require(Modules:WaitForChild("QuestGivers"))
local Stones = require(Modules:WaitForChild("Stones"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Weapons = require(Modules:WaitForChild("Weapons"))
local BagTabs = require(script.Parent:WaitForChild("BagTabs"))
local BagView = require(script.Parent:WaitForChild("BagView"))
local CampPanel = require(script.Parent:WaitForChild("CampPanel"))
local CraftTab = require(script.Parent:WaitForChild("CraftTab"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local HeroView = require(script.Parent:WaitForChild("HeroView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local BagPanel = {}

local New = Theme.New
local LEFT, RIGHT = 300, 250 -- šířka levého a pravého panelu
local COLUMNS, CELL, GAP = 7, 59, 7
local ROOM = 42 -- kolik dlaždic je vidět bez posouvání
local SLOT = 52
local SLOTS = { { "Weapon", "Shield", "Gloves", "Boots", "Outfit" }, { "Pack", "Charm", "Rod", "Pickaxe", "Axe" } }
local NAMES = { Outfit = "Hat", Rod = "Rod" }
local DROP = { Main = Color3.fromRGB(58, 32, 32), Dark = Color3.fromRGB(40, 22, 22), Light = Color3.fromRGB(255, 179, 166), Text = Color3.fromRGB(255, 190, 178), Edge = Color3.fromRGB(178, 85, 74) }

local function nameOf(kind)
	return NAMES[kind] or Equipment.KindNames[kind]
end

-- Co se v mřížce ukáže: { Kind = "Item" | "Gear" | "Hat" | "Supply", Key, Count }. filter = kategorie, kind = jen výbava do jednoho slotu.
function BagPanel.Entries(state, filter, kind)
	local list = {}
	if kind == "Outfit" then
		table.insert(list, { Kind = "Hat", Key = "" })
		table.insert(list, { Kind = "Hat", Key = "None" })
	end
	if not kind then
		for _, id in ipairs(BagView.Order) do
			local entry = state.Inventory[id]
			if entry and (filter == "All" or BagView.Filter(id) == filter) then
				table.insert(list, { Kind = "Item", Key = id, Count = entry.Count })
			end
		end
	end
	if kind ~= "Outfit" and (kind or filter == "All" or filter == "Gear") then
		for _, info in ipairs(GearView.Sorted(state.Gears, function(_, item)
			return not kind or Equipment.Bases[item.Base].Kind == kind
		end)) do
			table.insert(list, { Kind = "Gear", Key = info.Uid, Item = info.Item })
		end
	end
	if kind == "Outfit" or not kind and (filter == "All" or filter == "Gear") then
		for _, item in ipairs(Gear.List) do
			if state.Owned and state.Owned[Gear.Key(item.Id)] then
				table.insert(list, { Kind = "Hat", Key = item.Id })
			end
		end
	end
	if not kind and (filter == "All" or filter == "Materials") then
		for _, id in ipairs(Supplies.Order) do
			if Supplies.Count(state, id) > 0 then
				table.insert(list, { Kind = "Supply", Key = id, Count = Supplies.Count(state, id) })
			end
		end
		local keys = {}
		for id in pairs(state.Keys or {}) do
			table.insert(keys, id)
		end
		table.sort(keys, function(a, b)
			return #a == #b and a < b or #a < #b
		end)
		for _, id in ipairs(keys) do
			table.insert(list, { Kind = "Supply", Key = "HouseKey" .. id, Count = id:match("%d+") })
		end
		if (state.Dust or 0) > 0 then
			table.insert(list, { Kind = "Supply", Key = "Dust", Count = state.Dust })
		end
	end
	return list
end

-- go = { Build(id), Tab(jméno) }: co zařizují jiná okna.
function BagPanel.Create(gui, action, onToggle, go)
	local state, view = nil, { Tab = "Bag", Filter = "All", Marked = {}, Drop = 1 }
	local window, body, side
	local refresh, self
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "PanelBag", Title = "Bag", Icon = "IconPack", Set = Theme.Sets.Red, Width = BagTabs.Width, Height = BagTabs.Height }, close)
	local chooseTab = BagTabs.Add(window, body, "Bag", function(name)
		if name == "Bag" or name == "Craft" then
			view.Tab = name
			refresh()
		else
			go.Tab(name)
		end
	end)

	-- Postava zůstává, překresluje se jen to kolem.
	local hero = New("Frame", { Name = "Hero", Size = UDim2.fromOffset(LEFT, 372), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = body }, { Theme.Corner(12, true), Theme.Stroke(Theme.Track, 2, true) })
	local stage = New("Frame", { Name = "Stage", Position = UDim2.fromOffset(SLOT + 18, 52), Size = UDim2.new(1, -2 * SLOT - 36, 1, -58), BackgroundTransparency = 1, Active = true, Parent = hero })
	New("Frame", { Name = "Shade", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.new(0.8, 0, 0, 20), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = stage }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local dress = HeroView.Create(stage, window)
	local parts = New("Frame", { Name = "Parts", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = body })
	local scroll = nil

	local function passed(id)
		return state.Passes ~= nil and state.Passes[id] == true
	end
	local function pick(entry)
		view.Pick, view.Assign, view.Drop = entry and entry.Key, nil, 1
		refresh()
	end

	---------------------------------------------------------------- vlevo: výbava a staty
	local function drawHero()
		local class = Classes.Get(state.Class)
		Theme.Heading({ Name = "HeroName", Text = class and class.Name or "No class yet", TextSize = 20, Center = true, Position = UDim2.fromOffset(SLOT + 14, 8), Size = UDim2.fromOffset(LEFT - 2 * SLOT - 28, 26), Parent = parts })
		Theme.Label({ Name = "HeroLevel", Text = "Level " .. state.Level, TextSize = 15, TextColor3 = Theme.Good, Center = true, Position = UDim2.fromOffset(SLOT + 14, 33), Size = UDim2.fromOffset(LEFT - 2 * SLOT - 28, 18), Parent = parts })
		for column, kinds in ipairs(SLOTS) do
			for row, kind in ipairs(kinds) do
				local x, y = column == 1 and 10 or LEFT - SLOT - 10, 8 + (row - 1) * 72
				local place = { Name = "Slot" .. kind, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(SLOT, SLOT), Parent = parts }
				local chosen = view.Slot == kind
				local function choose()
					view.Slot = not chosen and kind or nil
					view.Many, view.Top = false, true
					local _, uid = Equipment.Worn(state, kind)
					pick(view.Slot and { Key = kind == "Outfit" and state.Outfit or uid })
				end
				local item = kind ~= "Outfit" and Equipment.Worn(state, kind)
				local hat = kind == "Outfit" and state.Outfit ~= "" and Gear.Get(state.Outfit)
				if item then
					GearView.Tile(place, item, { Selected = chosen, Size = 44 }, choose)
				else
					local _, face = Theme.Tile(place, Theme.Sets.Slot, chosen, choose)
					if hat then
						Icons.Model("Gear" .. hat.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44), Parent = face })
					elseif kind == "Outfit" then
						Theme.Label({ Text = state.Outfit == "" and passed("AutoEquip") and "Auto" or "None", TextSize = 14, TextColor3 = Theme.Muted, Center = true, Size = UDim2.fromScale(1, 1), Parent = face })
					end
				end
				Theme.Label({ Name = "Caption", Text = nameOf(kind):gsub("Fishing rod", "Rod"), TextSize = 12, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(x - 6, y + SLOT + 2), Size = UDim2.fromOffset(SLOT + 12, 15), Parent = parts })
			end
		end
		local board = New("Frame", { Name = "Totals", Position = UDim2.fromOffset(0, 382), Size = UDim2.new(0, LEFT, 1, -382), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = parts }, { Theme.Corner(12, true), Theme.Stroke(Theme.Track, 2, true) })
		for index, info in ipairs(HeroView.Totals(state)) do
			local cell = New("Frame", { Name = info[1], BackgroundTransparency = 1, Position = UDim2.new(0.5 * math.floor((index - 1) / 4), 14, 0, 12 + (index - 1) % 4 * 30), Size = UDim2.new(0.5, -26, 0, 28), Parent = board })
			Theme.Label({ Text = info[1], TextSize = 15, TextColor3 = Theme.Muted, Size = UDim2.fromScale(0.7, 1), Parent = cell })
			Theme.Label({ Name = "Value", Text = info[2], TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1), Parent = cell })
		end
	end

	---------------------------------------------------------------- uprostřed: co v batohu je
	local function drawTile(parent, entry, index)
		local properties = { Name = entry.Key == "" and "Auto" or entry.Key, LayoutOrder = index, Parent = parent }
		local chosen = not view.Many and view.Pick == entry.Key
		if entry.Kind == "Item" then
			local marked = view.Many and view.Marked[entry.Key] or nil
			local _, face = BagView.Tile(properties, entry.Key, { Count = marked and marked .. "/" .. entry.Count or entry.Count, Selected = chosen or marked ~= nil }, function()
				if view.Many then
					view.Marked[entry.Key] = not marked and entry.Count or nil
					refresh()
				else
					pick(entry)
				end
			end)
			if Homes.Stolen(state.Hot, entry.Key) > 0 then
				BagView.Stolen(face)
			end
			if (state.Keep or {})[entry.Key] then
				Icons.Model("IconLock", { Name = "Lock", Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(18, 18), ZIndex = 3, Parent = face })
			end
			return
		end
		local function choose()
			if not view.Many then
				pick(entry)
			end
		end
		if entry.Kind == "Gear" then
			GearView.Tile(properties, entry.Item, { Selected = chosen, Worn = GearView.IsWorn(state, entry.Key), Key = Hotbar.Weapon(state, entry.Key) and (Hotbar.Find(state, entry.Key) or 0), Size = 50 }, choose)
			return
		end
		local _, face = Theme.Tile(properties, Theme.Sets.Slot, chosen, choose)
		local place = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(48, 48), Parent = face }
		if entry.Kind == "Supply" then
			Icons.Supply(entry.Key, place)
			Theme.Label({ Name = "Count", Text = tostring(entry.Count), TextSize = 17, Outline = 2, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -5, 1, -3), Size = UDim2.fromOffset(50, 19), ZIndex = 3, Parent = face })
		elseif entry.Key == "" or entry.Key == "None" then
			Theme.Label({ Text = entry.Key == "" and "Auto" or "No hat", TextSize = 15, TextWrapped = true, Center = true, Size = UDim2.fromScale(1, 1), Parent = face })
		else
			Icons.Model("Gear" .. entry.Key, place)
		end
	end

	local function drawGrid(entries)
		local middle = New("Frame", { Name = "Middle", BackgroundTransparency = 1, Position = UDim2.fromOffset(LEFT + 14, 0), Size = UDim2.new(1, -LEFT - RIGHT - 28, 1, 0), Parent = parts })
		local filters = New("Frame", { Name = "Filters", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), Parent = middle }, { Theme.List("Horizontal", 5, "Left", "Center") })
		for index, info in ipairs(BagView.Filters) do
			local on = not view.Slot and view.Filter == info[1]
			Theme.Button({ Name = info[1], LayoutOrder = index, Size = UDim2.fromOffset(22 + #info[2] * 7.2, 32), Parent = filters }, on and Theme.Sets.Gold or Theme.Sets.Panel, { Text = info[2], TextSize = 15, Radius = 16, Lip = 0 }, function()
				view.Filter, view.Slot, view.Top = info[1], nil, true
				pick(nil)
			end)
		end
		scroll = New("ScrollingFrame", { Name = "Tiles", Position = UDim2.fromOffset(-4, 42), Size = UDim2.new(1, 12, 1, -106), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Theme.Muted, Parent = middle }, {
			New("UIGridLayout", { CellSize = UDim2.fromOffset(CELL, CELL), CellPadding = UDim2.fromOffset(GAP, GAP), FillDirectionMaxCells = COLUMNS, SortOrder = Enum.SortOrder.LayoutOrder }),
			New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }),
		})
		for index, entry in ipairs(entries) do
			drawTile(scroll, entry, index)
		end
		-- Prázdná místa jen tolikrát, kolikrát se do batohu opravdu ještě něco vejde.
		if view.Filter == "All" and not view.Slot then
			for index = 1, BagView.Free(state, #entries, ROOM) do
				New("Frame", { Name = "Empty", LayoutOrder = 1000 + index, BackgroundColor3 = Theme.Base, BorderSizePixel = 0, Parent = scroll }, { Theme.Corner(10), Theme.Stroke(Color3.fromRGB(38, 54, 50), 2, true) })
			end
		end
		if view.Scroll then
			-- Podruhé až ve chvíli, kdy seznam zná svou délku, jinak by skočil nahoru.
			local list, where = scroll, view.Scroll
			list.CanvasPosition = where
			task.delay(0.02, function()
				list.CanvasPosition = where
			end)
		end
		if #entries == 0 and (view.Slot or view.Filter ~= "All" or state.Count >= state.Capacity) then
			Theme.Text({ Name = "Nothing", Text = view.Slot and "Nothing for this slot yet." or "Nothing like that in your bag.", TextSize = 17, Center = true, Position = UDim2.fromOffset(40, 130), Size = UDim2.new(1, -80, 0, 90), Parent = middle })
		end

		local full = state.Count >= state.Capacity
		local foot = New("Frame", { Name = "Space", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 50), Parent = middle })
		Theme.Label({ Text = "Space in the bag", TextSize = 15, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(2, 6), Size = UDim2.fromOffset(150, 20), Parent = foot })
		Theme.Label({ Name = "Count", Text = full and "Bag full  " .. state.Count .. " / " .. state.Capacity or state.Count .. " / " .. state.Capacity, TextSize = 16, TextColor3 = full and Theme.Bad or Theme.White, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -310, 0, 6), Size = UDim2.fromOffset(150, 20), Parent = foot })
		local track = New("Frame", { Name = "Track", BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Position = UDim2.fromOffset(2, 32), Size = UDim2.new(1, -162, 0, 8), Parent = foot }, { Theme.Corner(4) })
		New("Frame", { Name = "Fill", BackgroundColor3 = full and Theme.Bad or Theme.Gold, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(state.Count / math.max(1, state.Capacity), 0, 1), 1), Parent = track }, { Theme.Corner(4) })
		Theme.Button({ Name = "Many", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 4), Size = UDim2.fromOffset(146, 42), Parent = foot }, view.Many and Theme.Sets.Gold or Theme.Sets.Line, { Text = view.Many and "Done" or "Select more", TextSize = 17, Radius = 10, Lip = 0 }, function()
			view.Many, view.Marked, view.Slot = not view.Many, {}, nil
			refresh()
		end)
	end

	---------------------------------------------------------------- vpravo: co s věcí jde dělat
	local function dropFoot(frame, count, drop)
		New("Frame", { Name = "Line", BackgroundColor3 = Theme.Track, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -(count and 142 or 96)), Size = UDim2.new(1, -32, 0, 2), Parent = frame })
		if count then
			BagView.Stepper(frame, { Name = "Amount", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -94), Size = UDim2.new(1, -32, 0, 36) }, view.Drop .. " of " .. count, view.Drop, 1, count, function(value)
				view.Drop = value
				refresh()
			end)
		end
		Theme.Button({ Name = "Drop", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -36), Size = UDim2.new(1, -32, 0, 46), Parent = frame }, DROP, { Text = "Drop on the ground", TextSize = 17, Radius = 10, Lip = 0 }, drop)
		Theme.Label({ Name = "Note", Text = "Anyone can pick it up for 5 minutes", TextSize = 13, TextColor3 = Theme.Muted, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -11), Size = UDim2.new(1, -16, 0, 18), Parent = frame })
	end

	local function slotPicker(box, id)
		local holder = New("Frame", { Name = "Slots", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), Parent = box }, {
			New("UIGridLayout", { CellSize = UDim2.new(1 / 3, -4, 1 / 3, -4), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for slot = 1, Hotbar.Size do
			local saved = (state.Slots or {})[tostring(slot)]
			Theme.Button({ Name = "Slot" .. slot, LayoutOrder = slot, Parent = holder }, saved == id and Theme.Sets.Gold or saved and Theme.Sets.Wood or Theme.Sets.Line, { Text = tostring(slot), TextSize = 19, Radius = 8, Lip = 0 }, function()
				action("slot", { Slot = slot, Id = id })
				view.Assign = nil
				refresh()
			end)
		end
	end

	local function panel()
		return New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, RIGHT, 1, 0), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = parts }, { Theme.Corner(12, true), Theme.Stroke(Theme.Track, 2, true) })
	end
	-- Obrázek, jméno a řádek pod ním. Vrací rámeček obrázku a výšku, kde začíná zbytek.
	local function top(frame, set, name, note, color)
		local box = New("Frame", { Name = "Picture", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(120, 120), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = frame }, { Theme.Corner(10, true), Theme.Stroke(Theme.EdgeOf(Theme.SlotOf(set)), 2, true) })
		Theme.Heading({ Name = "GearName", Text = name, TextSize = #name > 20 and 17 or 21, TextWrapped = true, Center = true, Position = UDim2.fromOffset(12, 142), Size = UDim2.new(1, -24, 0, 42), Parent = frame })
		Theme.Label({ Name = "Kind", Text = note, TextSize = 15, TextColor3 = color or Theme.Muted, Center = true, Position = UDim2.fromOffset(8, 184), Size = UDim2.new(1, -16, 0, 20), Parent = frame })
		return box, 210
	end
	local function inside(size, box)
		return { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), Parent = box }
	end
	local function wide(frame, name, y, set, text, run)
		Theme.Button({ Name = name, Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -32, 0, 42), Parent = frame }, set, { Text = text, TextSize = 18, Radius = 10, Lip = name == "Eat" and 3 or 0 }, run)
	end

	-- Věc, která se pokládá ke kotlíku, podložce nebo do kruhu kolem ohně. Vzít do ruky jde jen u ohně a když je jí dost.
	local function fireButton(frame, y, item, have, need, held)
		local near = item.Anywhere or CampPanel.Near() ~= nil
		if not near then
			return -- co s věcí jde dělat u ohně, zjistí hráč až tam
		end
		local ready = have >= need
		wide(frame, "Place", y, ready and Theme.Sets.Gold or Theme.Sets.Grey, have < need and "Needs " .. need .. " by a fire" or need > 1 and "Put " .. need .. " by the fire" or item.Anywhere and "Sleep here" or "Put it by the fire", ready and function()
			close()
			go.Build(item.Id, held)
		end or nil)
	end
	local function herbs()
		local count = 0
		for id, entry in pairs(state.Inventory) do
			count += CampPanel.IsHerb(id) and entry.Count or 0
		end
		return count
	end

	local function drawItem(frame, id)
		local item, entry = Items.Get(id), state.Inventory[id]
		local food, tool = Hotbar.Food(id), Hotbar.Tools[id]
		local set = Theme.Rarity[item.Rarity]
		local hot = Homes.Stolen(state.Hot, id)
		local box, y = top(frame, set, item.Name, hot > 0 and (hot >= entry.Count and "Stolen" or hot .. " of " .. entry.Count .. " stolen") or item.Rarity .. "  ·  You have " .. entry.Count, hot > 0 and Theme.Bad or set.Light)
		if view.Assign then
			slotPicker(box, id)
		else
			Icons.SpinAlways(Icons.Item(id, inside(108, box)))
		end
		local boost, need = Camps.BoostOf(id, CampPanel.IsHerb)
		local wanted = state.Quest and state.Quest.Target == id and state.Quest.Kind == "Collect"
		Theme.Text({ Name = "About", Text = BagView.About(id) .. ".", TextSize = 15, TextColor3 = Theme.White, Center = true, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 40), Parent = frame })
		local worth = Theme.Number(math.floor(entry.Value / entry.Count * state.SellMultiplier + 0.5))
		Theme.Label({ Name = "Worth", Text = wanted and QuestGivers.Get(state.Quest.Giver or "Forest").Name .. " is waiting for it" or "Worth " .. worth .. " coins", TextSize = 15, TextColor3 = Theme.Coin, Center = true, Position = UDim2.fromOffset(14, y + 40), Size = UDim2.new(1, -28, 0, 18), Parent = frame })
		y += 16
		y += 48
		if food or tool then
			if Stones.Kinds[id] then
				-- Čím se kamínky liší: tři řádky puntíků.
				for index, info in ipairs(Stones.Show(id)) do
					local cell = New("Frame", { Name = info[1], BackgroundTransparency = 1, Position = UDim2.new((index - 1) / 3, index == 1 and 14 or 8, 0, y), Size = UDim2.new(1 / 3, -16, 0, 34), Parent = frame })
					Theme.Label({ Text = info[1], TextSize = 13, TextColor3 = Theme.Muted, Center = true, Size = UDim2.new(1, 0, 0, 16), Parent = cell })
					for dot = 1, 5 do
						New("Frame", { Name = dot <= info[2] and "On" or "Off", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, (dot - 3) * 12, 0, 20), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = dot <= info[2] and Theme.Gold or Theme.Track, BorderSizePixel = 0, Parent = cell }, { Theme.Corner(4) })
					end
				end
				y += 44
			end
			wide(frame, "Eat", y, Theme.Sets.Gold, food and "Eat" or tool.Button, function()
				if Stones.Kinds[id] then
					close() -- hází se až ve světě
					action("take", id)
					return
				end
				action(food and "eat" or "useTool", id)
			end)
			wide(frame, "Slot", y + 49, Theme.Sets.Line, view.Assign and "Back" or Stones.Kinds[id] and "Quick bar" or "Put in the quick bar", function()
				view.Assign = not view.Assign
				refresh()
			end)
			if Stones.Kinds[id] then
				-- Obě tlačítka vedle sebe, aby se vešly i vlastnosti.
				for index, name in ipairs({ "Eat", "Slot" }) do
					local button = frame:FindFirstChild(name)
					button.Position, button.Size = UDim2.new((index - 1) / 2, index == 1 and 16 or 4, 0, y), UDim2.new(0.5, -20, 0, 42)
				end
			end
		elseif boost then
			fireButton(frame, y, boost, boost.Any and herbs() or entry.Count, need, id)
		elseif Items.IsMushroom(id) or item.Fish then
			local kept = (state.Keep or {})[id]
			wide(frame, "Keep", y, kept and Theme.Sets.Gold or Theme.Sets.Line, kept and "Unlock" or "Lock, never sell it", function()
				action("keep", id)
			end)
		end
		view.Drop = math.clamp(view.Drop, 1, entry.Count)
		dropFoot(frame, entry.Count, function()
			action("drop", { [id] = view.Drop })
			view.Drop = 1
		end)
	end

	local function drawGear(frame, uid)
		local item = state.Gears[uid]
		local base = Equipment.Bases[item.Base]
		local set, rarity = GearView.Rarity(item)
		local worn, wornUid = Equipment.Worn(state, base.Kind)
		local box, y = top(frame, set, Equipment.Name(item), rarity .. ", level " .. item.Level, set.Light)
		Icons.SpinAlways(Icons.Gear(item, inside(108, box)))
		y += 6 + GearView.Stats(frame, item, UDim2.fromOffset(18, y), UDim2.new(1, -36, 0, 0), { Size = 16, Gap = 24, Compare = uid ~= wornUid and worn or nil })
		local text = base.Type and base.Type ~= "Shield" and Weapons.Kinds[base.Type].Text or base.Kind == "Shield" and Equipment.Fighting(state) ~= "Sword" and "Works only together with a sword"
		if text then
			Theme.Text({ Name = "About", Text = text .. ".", TextSize = 14, Center = true, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 36), Parent = frame })
		end
		local on = uid == wornUid
		if base.Kind == "Weapon" then
			-- Zbraň se nosí v rychlé liště, v jakém slotu, si hráč může vybrat.
			local slot = Hotbar.Find(state, uid)
			on = slot ~= nil
			if view.Assign then
				box:ClearAllChildren()
				slotPicker(box, uid)
			end
			if slot or view.Assign then
				Theme.Button({ Name = "Slot", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -72), Size = UDim2.new(1, -32, 0, 40), Parent = frame }, Theme.Sets.Line, { Text = view.Assign and "Back" or "Quick bar: " .. slot, TextSize = 17, Radius = 10, Lip = 0 }, function()
					view.Assign = not view.Assign
					refresh()
				end)
			end
		end
		Theme.Button({ Name = "Wear", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16), Size = UDim2.new(1, -32, 0, 48), Parent = frame }, on and Theme.Sets.Line or Theme.Sets.Gold, { Text = on and "Take off" or "Equip", TextSize = 20, Radius = 11, Lip = 3 }, function()
			action("wear", uid)
		end)
	end

	local function drawHat(frame, id)
		local hat = Gear.Get(id) or id == "None" and { Name = "No hat", Text = "Your hair, your rules" } or { Name = "Auto", Text = passed("AutoEquip") and "Puts on whatever helps against the weather" or "With Helping hands the right hat and better gear go on by themselves. Without it you dress for the trip yourself" }
		local box, y = top(frame, Theme.Rarity.Common, hat.Name, "Hat")
		if Gear.Get(id) then
			Icons.SpinAlways(Icons.Model("Gear" .. id, inside(104, box)))
		end
		Theme.Text({ Name = "About", Text = hat.Text .. ".", TextSize = 16, Center = true, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 130), Parent = frame })
		if id == "" and not passed("AutoEquip") then
			Theme.Button({ Name = "Wear", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16), Size = UDim2.new(1, -32, 0, 48), Parent = frame }, Theme.Sets.Purple, { Text = "Helping hands", TextSize = 19, Radius = 11, Lip = 3 }, function()
				action("openPremium", "Perks")
			end)
			return
		end
		local worn = state.Outfit == id or id == "None" and state.Outfit == "" and not passed("AutoEquip")
		Theme.Button({ Name = "Wear", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16), Size = UDim2.new(1, -32, 0, 48), Parent = frame }, worn and Theme.Sets.Grey or Theme.Sets.Gold, { Text = worn and "Selected" or "Wear it", TextSize = 20, Radius = 11, Lip = 3 }, not worn and function()
			action("outfit", id)
		end or nil)
	end

	local function drawSupply(frame, id)
		local key = id:match("^HouseKey(.+)")
		local info = Book.Get(key and "HouseKey" or id)
		local box, y = top(frame, Theme.Rarity.Common, key and Homes.KeyName(key) or info.Name, key and "" or "You have " .. (id == "Dust" and state.Dust or Supplies.Count(state, id)))
		Icons.SpinAlways(Icons.Supply(id, inside(104, box)))
		Theme.Text({ Name = "About", Text = info.Text .. ".", TextSize = 16, Center = true, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 80), Parent = frame })
		if id == "Map" then
			wide(frame, "UseMap", y + 90, Theme.Sets.Gold, "Read the map", function()
				action("useMap")
				close()
			end)
		elseif id == "Pot" or id == "Mat" then
			fireButton(frame, y + 90, Camps.Get(id), Supplies.Count(state, id), 1)
		elseif Camps.BoostOf(id, CampPanel.IsHerb) then
			fireButton(frame, y + 90, (Camps.BoostOf(id, CampPanel.IsHerb)), Supplies.Count(state, id), 1)
		end
	end

	local function drawMany(frame)
		local kinds, count = 0, 0
		for id, marked in pairs(view.Marked) do
			local entry = state.Inventory[id]
			view.Marked[id] = entry and math.min(marked, entry.Count) or nil
			kinds += entry and 1 or 0
			count += view.Marked[id] or 0
		end
		Theme.Heading({ Name = "Title", Text = kinds == 0 and "Select items" or count .. " selected", TextSize = 21, Center = true, Position = UDim2.fromOffset(8, 16), Size = UDim2.new(1, -16, 0, 30), Parent = frame })
		if kinds == 0 then
			Theme.Text({ Name = "About", Text = "Click the things you want to drop. Click again to leave them in the bag.", TextSize = 16, Center = true, Position = UDim2.fromOffset(18, 56), Size = UDim2.new(1, -36, 0, 80), Parent = frame })
			return
		end
		local rows = New("ScrollingFrame", { Name = "Rows", Position = UDim2.fromOffset(12, 56), Size = UDim2.new(1, -18, 1, -164), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = Theme.Muted, Parent = frame }, { Theme.List("Vertical", 6, "Left", "Top") })
		for index, id in ipairs(BagView.Order) do
			local marked = view.Marked[id]
			if marked then
				local row = New("Frame", { Name = id, LayoutOrder = index, Size = UDim2.new(1, -8, 0, 68), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = rows }, { Theme.Corner(9) })
				Icons.Item(id, { Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(30, 30), Parent = row })
				Theme.Label({ Text = Items.Get(id).Name, TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(42, 4), Size = UDim2.new(1, -48, 0, 30), Parent = row })
				BagView.Stepper(row, { Name = "Amount", Position = UDim2.fromOffset(42, 36), Size = UDim2.new(1, -50, 0, 27) }, marked .. " of " .. state.Inventory[id].Count, marked, 0, state.Inventory[id].Count, function(value)
					view.Marked[id] = value > 0 and value or nil
					refresh()
				end)
			end
		end
		dropFoot(frame, nil, function()
			local list = view.Marked
			view.Many, view.Marked = false, {}
			action("drop", list)
			refresh()
		end)
	end

	local function drawDetail(entries)
		local frame = panel()
		if view.Many then
			drawMany(frame)
			return
		end
		local chosen = nil
		for _, entry in ipairs(entries) do
			if entry.Key == view.Pick then
				chosen = entry
			end
		end
		if not chosen then
			Theme.Text({ Name = "About", Text = state.Count == 0 and "Nothing here yet. Walk into the forest, find a mushroom and do what it asks for." or "Pick something from the bag.", TextSize = 17, Center = true, Position = UDim2.fromOffset(18, 180), Size = UDim2.new(1, -36, 0, 110), Parent = frame })
		elseif chosen.Kind == "Item" then
			drawItem(frame, chosen.Key)
		elseif chosen.Kind == "Gear" then
			drawGear(frame, chosen.Key)
		elseif chosen.Kind == "Hat" then
			drawHat(frame, chosen.Key)
		else
			drawSupply(frame, chosen.Key)
		end
	end

	---------------------------------------------------------------- dohromady
	function refresh()
		if not Motion.IsOpen(window) or not state then
			return
		end
		-- Posun seznamu přežije překreslení, jiný filtr začíná zase nahoře.
		if scroll and scroll.Parent and not view.Top then
			view.Scroll = scroll.CanvasPosition
		else
			view.Scroll = nil
		end
		scroll, view.Top = nil, false
		for _, holder in ipairs({ parts, side }) do
			Theme.Clear(holder)
		end
		chooseTab(view.Tab)
		Theme.Purse(side, state.Coins, 22, 42)
		hero.Visible = view.Tab == "Bag"
		if view.Tab == "Craft" then
			CraftTab.Draw(parts, state, view, { Build = function(id)
				if id == "SnailSlime" then
					action("makeSlime") -- vyrobí se hned v batohu
					return
				elseif id == "Lockpick" then
					action("makeLockpick")
					return
				end
				close()
				go.Build(id)
			end, Go = function(id)
				close()
				action("travel", id)
			end, Redraw = refresh })
			return
		end
		local entries = BagPanel.Entries(state, view.Filter, view.Slot)
		if not view.Many then
			local found = false
			for _, entry in ipairs(entries) do
				found = found or entry.Key == view.Pick
			end
			if not found then
				view.Pick, view.Drop, view.Assign = entries[1] and entries[1].Key, 1, nil
			end
		end
		drawHero()
		drawGrid(entries)
		drawDetail(entries)
	end

	self = { Close = close, View = view }
	function self.Open(tab, craft)
		view.Tab, view.Craft = tab or "Bag", craft or view.Craft
		view.Many, view.Marked, view.Top = false, {}, true
		if Motion.IsOpen(window) then
			refresh()
			return
		end
		Motion.Open(window)
		onToggle("Bag")
		refresh()
		dress()
	end
	function self.Toggle(tab)
		if Motion.IsOpen(window) then
			close()
		else
			self.Open(tab)
		end
	end
	-- Ukáže věci do jednoho slotu výbavy.
	function self.Select(kind, uid)
		view.Tab, view.Slot, view.Pick = "Bag", kind, uid
		refresh()
	end
	function self.Update(newState)
		state = newState
		if Motion.IsOpen(window) then
			refresh()
			if view.Tab == "Bag" then
				-- Server nové věci připne na postavu o okamžik později.
				task.delay(0.35, function()
					if Motion.IsOpen(window) then
						dress(state)
					end
				end)
			end
		end
	end
	return self
end

return BagPanel
