-- Okno výměny mezi dvěma hráči: nahoře obě nabídky, dole vlastní věci, ze kterých se vybírá, a tlačítko na potvrzení.
-- Platí jen to, co pošle server. Tady se drží jen návrh vlastní nabídky, než odletí.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Items = require(Modules:WaitForChild("Items"))
local Pets = require(Modules:WaitForChild("Pets"))
local Trades = require(Modules:WaitForChild("Trades"))
local Ask = require(script.Parent:WaitForChild("Ask"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local TradePanel = {}

local New = Theme.New
local SEND_AFTER = 0.18 -- víc rychlých kliknutí odletí najednou
local TABS = { { "Items", "Items" }, { "Gear", "Gear" }, { "Pets", "Pets" } }

-- Co z vlastních věcí jde ještě přidat. Vrací seznam { Kind, Key, Id, Count, Item, Pet }.
function TradePanel.Mine(state, tab, offer, paid)
	local list = {}
	if tab == "Items" then
		for id, entry in pairs(state.Inventory or {}) do
			local left = entry.Count - (offer.Items[id] or 0)
			if left > 0 and Items.Get(id) and not (state.Keep and state.Keep[id]) then
				table.insert(list, { Kind = "Item", Key = id, Id = id, Count = left, Name = Items.Get(id).Name })
			end
		end
	elseif tab == "Gear" then
		for uid, item in pairs(state.Gears or {}) do
			if Equipment.Valid(item) and not offer.Gears[uid] and not GearView.IsWorn(state, uid) then
				table.insert(list, { Kind = "Gear", Key = uid, Item = item, Name = string.format("%d%s", 9 - item.Rarity, Equipment.Name(item)) })
			end
		end
	else
		for uid, pet in pairs(state.Pets or {}) do
			if Pets.Valid(pet) and not offer.Pets[uid] and (paid or not pet.Paid) then
				table.insert(list, { Kind = "Pet", Key = uid, Pet = pet, Name = string.format("%d%s", 9 - pet.Rarity, Pets.Name(pet)) })
			end
		end
	end
	table.sort(list, function(a, b)
		if a.Name ~= b.Name then
			return a.Name < b.Name
		end
		return a.Key < b.Key
	end)
	return list
end

function TradePanel.Create(gui, action, onToggle)
	local state, trade = nil, nil
	local draft = Trades.Empty()
	local view = { Tab = "Items", Look = nil }
	local until_, sending = 0, false
	local window, body, side
	local refresh

	local function shut()
		trade = nil
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	local function cancel()
		if trade then
			trade = nil
			action("trade", { Do = "Cancel" })
		end
		shut()
	end
	window, body, side = Theme.Window(gui, { Name = "Trade", Title = "Trade", Icon = "Party", Set = Theme.Sets.Teal, Width = 1000, Height = 540 }, cancel)

	local function send()
		if sending then
			return
		end
		sending = true
		task.delay(SEND_AFTER, function()
			sending = false
			if trade then
				action("trade", { Do = "Set", Offer = draft })
			end
		end)
	end
	local function entries()
		local count = 0
		for _, name in ipairs({ "Items", "Gears", "Pets" }) do
			for _ in pairs(draft[name]) do
				count += 1
			end
		end
		return count
	end
	local function change(entry, count)
		local list = entry.Kind == "Item" and draft.Items or entry.Kind == "Gear" and draft.Gears or draft.Pets
		if count ~= 0 and list[entry.Key] == nil and entries() >= Trades.Most then
			return
		end
		if entry.Kind == "Item" then
			local wanted = count == 0 and 0 or (list[entry.Key] or 0) + count
			list[entry.Key] = wanted > 0 and wanted or nil
		else
			list[entry.Key] = count ~= 0 or nil
		end
		send()
		refresh()
	end

	-- Jedna věc jako dlaždice.
	local function tile(parent, place, entry, onClick, size)
		local button, face
		if entry.Kind == "Gear" then
			button, face = GearView.Tile(place, entry.Item, { Size = size }, onClick)
		else
			local set = entry.Kind == "Pet" and Theme.Rarity[Pets.RarityName(entry.Pet)] or Theme.Sets.Card
			button, face = Theme.Tile(place, set, false, onClick)
			local spot = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(size, size), Parent = face }
			Icons.SpinOnHover(button, entry.Kind == "Pet" and Icons.Pet(entry.Pet.Kind, spot) or Icons.Item(entry.Id, spot))
			if entry.Kind == "Item" then
				Theme.Label({ Name = "Count", Text = "x" .. entry.Count, TextSize = 14, Outline = 2, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -8), Size = UDim2.fromOffset(60, 16), ZIndex = 3, Parent = face })
			else
				Theme.Label({ Name = "Level", Text = "Lv " .. entry.Pet.Level, TextSize = 13, Outline = 2, Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(44, 15), ZIndex = 3, Parent = face })
			end
		end
		button.MouseEnter:Connect(function()
			if view.Look ~= entry then
				view.Look = entry
				view.Draw()
			end
		end)
		button.Parent = parent
		return button
	end

	-- Nabídka jedné strany. mine = vlastní jde měnit.
	local function side_(name, left, title, userId, offer, mine)
		local box = New("Frame", { Name = name, Position = left and UDim2.new() or UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, -8, 0, 152), BackgroundColor3 = offer.Yes and Color3.fromRGB(30, 62, 44) or Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24), offer.Yes and Theme.Stroke(Theme.Good, 2, true) or nil })
		if not left then
			box.Position = UDim2.new(0.5, 8, 0, 0)
		end
		Ask.Avatar({ Name = "Face", Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(32, 32) , Parent = box }, userId)
		Theme.Label({ Name = "Who", Text = title, TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(54, 6), Size = UDim2.new(0.6, 0, 0, 32), Parent = box })
		Theme.Label({ Name = "Ready", Text = offer.Yes and "Agreed" or "Choosing", TextSize = 17, TextColor3 = offer.Yes and Theme.Good or Theme.Muted, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 6), Size = UDim2.fromOffset(120, 32), Parent = box })
		local row = New("Frame", { Name = "Slots", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 42), Size = UDim2.new(1, -20, 0, 58), Parent = box })
		for index = 1, Trades.Most do
			local entry = offer.List[index]
			local place = { Name = "Slot" .. index, Position = UDim2.new((index - 1) / Trades.Most, 2, 0, 0), Size = UDim2.new(1 / Trades.Most, -4, 0, 56) }
			if entry then
				tile(row, place, entry, function()
					if mine then
						change(entry, 0)
					end
				end, 42)
			else
				place.BackgroundColor3, place.BackgroundTransparency, place.BorderSizePixel, place.Parent = Theme.Ink, 0.5, 0, row
				New("Frame", place, { Theme.Corner(14) })
			end
		end
		local coins = New("Frame", { Name = "Coins", Position = UDim2.fromOffset(10, 105), Size = UDim2.new(1, -20, 0, 38), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = box }, { Theme.Corner(14) })
		Icons.Model("Coin", { Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(32, 32), Parent = coins })
		if mine then
			local field = New("TextBox", { Name = "Box", Text = offer.Coins > 0 and tostring(offer.Coins) or "", PlaceholderText = "Add coins, you have " .. Theme.Number(state.Coins), PlaceholderColor3 = Theme.Muted, ClearTextOnFocus = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -56, 1, 0), FontFace = Theme.Title, TextSize = 19, TextColor3 = Theme.Coin, TextXAlignment = Enum.TextXAlignment.Left, Parent = coins })
			field.Focused:Connect(function()
				view.Typing = true -- dokud hráč píše, okno se nepřekresluje
			end)
			field.FocusLost:Connect(function()
				view.Typing = false
				local value = math.clamp(math.floor(tonumber((field.Text:gsub("[^%d]", ""))) or 0), 0, state.Coins)
				if value ~= draft.Coins then
					draft.Coins = value
					send()
				end
				refresh()
			end)
		else
			Theme.Label({ Name = "Value", Text = offer.Coins > 0 and Theme.Number(offer.Coins) or "No coins", TextSize = 19, TextColor3 = offer.Coins > 0 and Theme.Coin or Theme.Muted, Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -56, 1, 0), Parent = coins })
		end
	end

	-- Podrobnosti o věci pod myší, ať každý ví, co dostane.
	local detail = nil
	function view.Draw()
		if not detail or not detail.Parent then
			return
		end
		Theme.Clear(detail)
		local entry = view.Look
		if not entry then
			Theme.Text({ Name = "Hint", Text = "Point at anything to see what it is. Every change cancels both agreements.", TextSize = 16, Center = true, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 1, 0), Parent = detail })
			return
		end
		local name, under, color = nil, "", Theme.Muted
		if entry.Kind == "Item" then
			name, under = Items.Get(entry.Id).Name, Items.Get(entry.Id).Text or ""
		elseif entry.Kind == "Gear" then
			local set, rarity = GearView.Rarity(entry.Item)
			name, under, color = Equipment.Name(entry.Item), rarity .. ", level " .. entry.Item.Level, set.Light
			GearView.Stats(detail, entry.Item, UDim2.fromOffset(16, 62), UDim2.new(1, -32, 0, 0), { Size = 15, Gap = 20 })
		else
			local rarity = Pets.RarityName(entry.Pet)
			name, under, color = Pets.Name(entry.Pet), rarity .. ", level " .. entry.Pet.Level, Theme.Rarity[rarity].Light
			for index, stat in ipairs(entry.Pet.Stats) do
				Theme.Label({ Text = Pets.Stats[stat[1]].Name, TextSize = 15, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(16, 62 + (index - 1) * 20), Size = UDim2.new(0.6, 0, 0, 20), Parent = detail })
				Theme.Label({ Text = Pets.Format(entry.Pet, stat), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 62 + (index - 1) * 20), Size = UDim2.new(0.4, 0, 0, 20), Parent = detail })
			end
		end
		Theme.Label({ Name = "Name", Text = name, TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 24), Parent = detail })
		Theme.Text({ Name = "Under", Text = under, TextSize = 15, TextColor3 = color, Position = UDim2.fromOffset(16, 35), Size = UDim2.new(1, -32, 0, entry.Kind == "Item" and 60 or 20), Parent = detail })
	end

	local function left()
		return math.max(0, math.ceil(until_ - os.clock()))
	end
	local function acceptText()
		if trade.Mine.Yes then
			return "Wait, not yet"
		end
		return left() > 0 and "Agree in " .. left() or "I agree"
	end

	function refresh()
		if not trade or not state or view.Typing or not Motion.IsOpen(window) then
			return
		end
		view.Scroll = view.Grid and view.Grid.CanvasPosition.Y or 0 -- po překreslení zůstane posunutá, kde byla
		for _, holder in ipairs({ body, side }) do
			Theme.Clear(holder)
		end
		Theme.Pill({ Name = "Coins", Parent = side }, { Icon = "Coin", Text = Theme.Number(state.Coins), TextSize = 22, Height = 44, Color = Theme.Coin })
		side_("Mine", true, "You give", game:GetService("Players").LocalPlayer.UserId, trade.Mine, true)
		side_("Theirs", false, trade.Name .. " gives", trade.UserId, trade.Theirs, false)

		local shelf = New("Frame", { Name = "Shelf", Position = UDim2.fromOffset(0, 162), Size = UDim2.new(1, -316, 1, -162), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24) })
		for index, tab in ipairs(TABS) do
			Theme.Button({ Name = "Tab" .. tab[1], Position = UDim2.fromOffset(12 + (index - 1) * 118, 10), Size = UDim2.fromOffset(110, 38), Parent = shelf }, view.Tab == tab[1] and Theme.Sets.Teal or Theme.Sets.Card, { Text = tab[2], TextSize = 17, Radius = 13, Lip = 4 }, function()
				view.Tab = tab[1]
				refresh()
			end)
		end
		if view.Tab == "Items" then
			-- Kolik se jedním kliknutím přidá: jeden kus, nebo všechny.
			Theme.Button({ Name = "Amount", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(150, 38), Parent = shelf }, view.All and Theme.Sets.Gold or Theme.Sets.Card, { Text = view.All and "Adding all" or "Adding one", TextSize = 16, Radius = 13, Lip = 4 }, function()
				view.All = not view.All
				refresh()
			end)
		end
		Theme.Label({ Name = "Hint", Text = view.Tab == "Items" and "" or view.Tab == "Gear" and "What you wear stays with you" or not trade.Paid and "Pets bought for Robux can't be traded here" or "", TextSize = 14, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 10), Size = UDim2.new(1, -390, 0, 38), TextWrapped = true, Parent = shelf })
		local list = TradePanel.Mine(state, view.Tab, draft, trade.Paid)
		if #list == 0 then
			Theme.Text({ Name = "Empty", Text = "Nothing to offer here.", TextSize = 18, Center = true, Position = UDim2.fromOffset(20, 50), Size = UDim2.new(1, -40, 1, -60), Parent = shelf })
		else
			local grid = GearView.Grid(shelf, { Name = "Grid", Position = UDim2.fromOffset(8, 54), Size = UDim2.new(1, -14, 1, -62) }, 7, 78, 8)
			grid.CanvasPosition = Vector2.new(0, view.Tab == view.LastTab and view.Scroll or 0)
			view.LastTab = view.Tab
			view.Grid = grid
			for index, entry in ipairs(list) do
				tile(grid, { Name = entry.Key, LayoutOrder = index }, entry, function()
					change(entry, entry.Kind == "Item" and view.All and entry.Count or 1)
				end, 56)
			end
		end

		detail = New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 162), Size = UDim2.new(0, 304, 1, -296), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24) })
		view.Draw()
		local ready = trade.Mine.Yes or left() == 0
		local accept = Theme.Button({ Name = "Accept", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, -58), Size = UDim2.fromOffset(304, 66), Parent = body }, trade.Mine.Yes and Theme.Sets.Gold or ready and Theme.Sets.Green or Theme.Sets.Grey, { Text = acceptText(), TextSize = 23, Radius = 18, Lip = 6 }, function()
			if trade and (trade.Mine.Yes or left() == 0) and not sending then
				action("trade", { Do = "Accept" })
			end
		end)
		view.Accept = accept
		Theme.Button({ Name = "Cancel", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(304, 48), Parent = body }, Theme.Sets.Grey, { Text = "End the trade", TextSize = 18, Radius = 16, Lip = 5 }, cancel)
	end

	-- Odpočet na tlačítku, než jde potvrdit.
	task.spawn(function()
		local shown = nil
		while true do
			task.wait(0.25)
			local now = trade and left() or nil
			if now ~= shown and trade then
				refresh()
			end
			shown = now
		end
	end)

	local function build(side_info)
		local offer = Trades.Empty()
		offer.Coins = side_info.Coins
		for _, entry in ipairs(side_info.List) do
			if entry.Kind == "Item" then
				offer.Items[entry.Id] = entry.Count
			elseif entry.Kind == "Gear" then
				offer.Gears[entry.Key] = true
			else
				offer.Pets[entry.Key] = true
			end
		end
		return offer
	end

	return {
		Close = cancel,
		-- Zpráva ze serveru: výměna začala, změnila se, nebo skončila.
		Show = function(info)
			if not info.Open then
				shut()
				return
			end
			local fresh = trade == nil
			local agreed = trade and trade.Theirs.Yes
			trade = info
			until_ = os.clock() + info.Wait
			if fresh then
				draft, view.Look, view.Tab, view.Typing, view.All = build(info.Mine), nil, "Items", false, false
				Motion.Open(window)
				onToggle("Trade")
			elseif not sending then
				draft = build(info.Mine)
			end
			if info.Theirs.Yes and not agreed then
				Sounds.Play("GuideDone", 1.2)
			end
			refresh()
		end,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return TradePanel
