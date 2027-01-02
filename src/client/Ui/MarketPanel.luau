-- Tržiště jen mezi hráči: Buy = nabídky ostatních, My stall = vlastní pult. Cena je v mincích, ve věcech, nebo v obojím.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Items = require(Modules:WaitForChild("Items"))
local Homes = require(Modules:WaitForChild("Homes"))
local Market = require(Modules:WaitForChild("Market"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local BagView = require(script.Parent:WaitForChild("BagView"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local MarketPanel = {}

local New = Theme.New
local CLOSE_DISTANCE = 42
local everything = {} -- všechno, co se dá chtít na výměnu
for id, data in pairs(MushroomData) do
	if not data.MinHP then
		table.insert(everything, id)
	end
end
table.sort(everything)
for _, id in ipairs(Items.GoodsOrder) do
	table.insert(everything, id)
end

-- Sloučí nabídky stejné věci: { { Key, Name, Count, Sellers, Low (nejnižší cena za kus), Offers (od nejlevnější) } }.
-- Výbava se slučuje podle druhu, každý kus má svoje staty. Nabídky jen na výměnu jsou až za těmi za mince.
function MarketPanel.Groups(offers)
	local groups, list = {}, {}
	local function each(offer)
		return not offer.Want and offer.Price / (offer.Count or 1) or nil
	end
	for _, offer in ipairs(offers) do
		local key = offer.Gear and "Gear" .. offer.Gear.Base or offer.Id
		local group = groups[key]
		if not group then
			local name = offer.Gear and Equipment.Bases[offer.Gear.Base].Name or Market.Name(offer)
			group = { Key = key, Name = name:sub(1, 1):upper() .. name:sub(2), Count = 0, Sellers = 0, Names = {}, Offers = {} }
			groups[key] = group
			table.insert(list, group)
		end
		group.Count += offer.Count or 1
		if not group.Names[offer.Seller] then
			group.Names[offer.Seller] = true
			group.Sellers += 1
		end
		local price = each(offer)
		group.Low = price and math.min(price, group.Low or math.huge) or group.Low
		table.insert(group.Offers, offer)
	end
	for _, group in ipairs(list) do
		table.sort(group.Offers, function(a, b)
			local first, second = each(a) or math.huge, each(b) or math.huge
			if first ~= second then
				return first < second
			elseif a.Price ~= b.Price then
				return a.Price < b.Price
			end
			return tostring(a.Key) < tostring(b.Key)
		end)
	end
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	return list
end

-- Cena za kus: malé ceny s desetinným místem, aby se daly porovnat.
function MarketPanel.Each(value)
	return value < 100 and value % 1 > 0.049 and string.format("%.1f", value) or Theme.Number(math.floor(value + 0.5))
end

function MarketPanel.Create(gui, action, onToggle)
	local state, listings = nil, {}
	local tab, picked, count, price = "Buy", nil, 1, nil
	local chosen = nil -- věc, jejíž prodejce hráč prohlíží
	local want, wantCount, choosing = nil, 1, false -- co chce prodávající na výměnu
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "Market", Title = "Market", Icon = "Stall", Set = Theme.Sets.Gold, Width = 1000, Height = 540 }, close)
	local refresh

	local function scroll(parent, properties, columns, height)
		properties.BackgroundTransparency, properties.BorderSizePixel = 1, 0
		properties.CanvasSize, properties.AutomaticCanvasSize, properties.ScrollingDirection = UDim2.new(), Enum.AutomaticSize.Y, Enum.ScrollingDirection.Y
		properties.ScrollBarThickness, properties.ScrollBarImageColor3, properties.Parent = 7, Theme.Muted, parent
		return New("ScrollingFrame", properties, {
			New("UIGridLayout", { CellSize = UDim2.new(1 / columns, -12, 0, height), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
			New("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingRight = UDim.new(0, 10) }),
		})
	end

	-- Obrázek věci s počtem v barvě vzácnosti. offer = { Id, Count } nebo { Gear }.
	local function picture(parent, offer, size, position)
		local set = offer.Gear and GearView.Rarity(offer.Gear) or Theme.Rarity[Items.Get(offer.Id).Rarity]
		local slot = Theme.Block({ Name = "Picture", Position = position, Size = size, Parent = parent }, Theme.SlotOf(set), 16, 0)
		local place = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.new(0.86, 0, 0.86, 0), Parent = slot }
		if offer.Gear then
			Icons.Gear(offer.Gear, place)
		else
			Icons.Item(offer.Id, place)
			Theme.Label({ Text = "x" .. offer.Count, TextSize = 21, Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -7), Size = UDim2.fromOffset(70, 24), ZIndex = 3, Parent = slot })
		end
		return slot
	end

	-- Cena na tlačítku: mince a věc, kterou prodávající chce.
	local function cost(parent, offer, size)
		local row = New("Frame", { Name = "Cost", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -5), Parent = parent }, { Theme.List("Horizontal", 4, "Center", "Center") })
		local function text(order, value)
			Theme.Label({ LayoutOrder = order, Text = value, TextSize = size, Outline = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
		end
		if offer.Price > 0 then
			Icons.Model("Coin", { LayoutOrder = 1, Size = UDim2.fromOffset(size + 6, size + 6), Parent = row })
			text(2, Theme.Number(offer.Price))
		end
		if offer.Want then
			if offer.Price > 0 then
				text(3, "+")
			end
			text(4, offer.Want.Count .. "x")
			Icons.Item(offer.Want.Id, { LayoutOrder = 5, Size = UDim2.fromOffset(size + 14, size + 14), Parent = row })
		end
		return row
	end

	local function affordable(offer)
		local entry = offer.Want and state.Inventory[offer.Want.Id]
		return state.Coins >= offer.Price and (not offer.Want or entry ~= nil and entry.Count >= offer.Want.Count)
	end

	-- Přehled věcí na trhu. Stejná věc od víc hráčů je jen jednou, po kliknutí se ukážou její prodejci.
	local function renderGoods(groups, opening)
		local grid = scroll(body, { Name = "Goods", Position = UDim2.fromOffset(-5, 62), Size = UDim2.new(1, 14, 1, -62) }, 3, 104)
		for index, group in ipairs(groups) do
			local first = group.Offers[1]
			local cell = New("Frame", { Name = group.Key, LayoutOrder = index, BackgroundTransparency = 1, Parent = grid })
			local _, card = Theme.Button({ Name = "Open", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Panel, { Radius = 12, Lip = 0 }, function()
				chosen = group.Key
				refresh(true)
			end)
			picture(card, first.Gear and { Gear = first.Gear } or { Id = first.Id, Count = group.Count }, UDim2.fromOffset(82, 82), UDim2.fromOffset(11, 11))
			Theme.Label({ Name = "Title", Text = group.Name, TextSize = 17, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(106, 12), Size = UDim2.new(1, -116, 0, 24), Parent = card })
			Theme.Label({ Name = "Sellers", Text = group.Sellers == 1 and "1 seller" or group.Sellers .. " sellers", TextSize = 15, TextColor3 = Theme.Teal, Position = UDim2.fromOffset(106, 37), Size = UDim2.new(1, -116, 0, 20), Parent = card })
			local row = New("Frame", { Name = "From", BackgroundTransparency = 1, Position = UDim2.fromOffset(106, 62), Size = UDim2.new(1, -112, 0, 26), Parent = card }, { Theme.List("Horizontal", 4, "Left", "Center") })
			if group.Low then
				Theme.Label({ LayoutOrder = 1, Text = "from", TextSize = 15, TextColor3 = Theme.Muted, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
				Icons.Model("Coin", { LayoutOrder = 2, Size = UDim2.fromOffset(22, 22), Parent = row })
				Theme.Label({ Name = "Value", LayoutOrder = 3, Text = MarketPanel.Each(group.Low) .. (first.Gear and "" or " each"), TextSize = 16, TextColor3 = Theme.Coin, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
			else
				Theme.Label({ Name = "Value", Text = "Only for trade", TextSize = 15, TextColor3 = Theme.Muted, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = row })
			end
			if opening then
				Motion.PopIn(card, 0.05 + math.min(index, 12) * 0.03)
			end
		end
	end

	-- Stránka jedné věci: kdo ji prodává, kolik jich má, za kolik a vpravo tlačítko na koupi.
	local function renderSellers(group, opening)
		local first = group.Offers[1]
		local head = New("Frame", { Name = "Head", Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 92), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = body }, { Theme.Corner(12, true), Theme.Stroke(Theme.Track, 2, true) })
		picture(head, first.Gear and { Gear = first.Gear } or { Id = first.Id, Count = group.Count }, UDim2.fromOffset(74, 74), UDim2.fromOffset(9, 9))
		Theme.Heading({ Name = "Title", Text = group.Name, TextSize = 25, Position = UDim2.fromOffset(100, 14), Size = UDim2.new(1, -290, 0, 34), Parent = head })
		Theme.Label({ Name = "Sellers", Text = (group.Sellers == 1 and "1 player sells it" or group.Sellers .. " players sell it. The cheapest is on top"), TextSize = 16, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(100, 49), Size = UDim2.new(1, -290, 0, 24), Parent = head })
		Theme.Button({ Name = "BackToAll", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 46), Parent = head }, Theme.Sets.Line, { Text = "All goods", TextSize = 18, Radius = 10, Lip = 0 }, function()
			chosen = nil
			refresh(true)
		end)
		local tall = first.Gear and 106 or 74
		local list = scroll(body, { Name = "Offers", Position = UDim2.fromOffset(-5, 160), Size = UDim2.new(1, 14, 1, -160) }, 1, tall)
		for index, offer in ipairs(group.Offers) do
			local row = New("Frame", { Name = offer.Key, LayoutOrder = index, BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = list }, { Theme.Corner(11, true), Theme.Stroke(Theme.Track, 2, true) })
			local left = 20
			if offer.Gear then
				picture(row, offer, UDim2.fromOffset(tall - 20, tall - 20), UDim2.fromOffset(10, 10))
				left = tall + 4
				Theme.Label({ Name = "Title", Text = Equipment.Name(offer.Gear), TextSize = 15, TextColor3 = GearView.Rarity(offer.Gear).Light, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(left, 34), Size = UDim2.fromOffset(230, 20), Parent = row })
				GearView.Stats(row, offer.Gear, UDim2.fromOffset(left + 246, 8), UDim2.fromOffset(190, 0), { Size = 13, Gap = 15, Compare = Equipment.Worn(state, Equipment.Bases[offer.Gear.Base].Kind) })
				Theme.Label({ Name = "Level", Text = "Level " .. offer.Gear.Level, TextSize = 14, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(left, 56), Size = UDim2.fromOffset(200, 18), Parent = row })
			else
				Theme.Label({ Name = "Amount", Text = offer.Count .. (offer.Count == 1 and " piece" or " pieces"), TextSize = 18, Position = UDim2.fromOffset(300, 0), Size = UDim2.new(0, 120, 1, 0), Parent = row })
			end
			Theme.Label({ Name = "Seller", Text = offer.Name, TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(left, offer.Gear and 10 or 0), Size = UDim2.new(0, 240, offer.Gear and 0 or 1, offer.Gear and 24 or 0), Parent = row })
			local price = cost(row, offer, 20)
			price.AnchorPoint, price.Position, price.Size = Vector2.new(1, 0), UDim2.new(1, -176, 0, offer.Gear and 0 or 8), UDim2.new(0, 250, offer.Gear and 1 or 0, offer.Gear and 0 or 34)
			price.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
			if not offer.Gear and offer.Count > 1 then
				Theme.Label({ Name = "Each", Text = offer.Want and "for all " .. offer.Count or MarketPanel.Each(offer.Price / offer.Count) .. " for one", TextSize = 14, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -176, 0, 43), Size = UDim2.fromOffset(200, 18), Parent = row })
			end
			local can = affordable(offer)
			Theme.Button({ Name = "Buy", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(142, 50), Parent = row }, can and Theme.Sets.Green or Theme.Sets.Grey, { Text = can and (offer.Price > 0 and "Buy" or "Trade") or offer.Want and state.Coins >= offer.Price and "Need items" or "Need coins", TextSize = 19, Radius = 11, Lip = 3 }, function()
				action("marketBuy", { Seller = offer.Seller, Key = offer.Key, Price = offer.Price })
			end)
			if opening then
				Motion.PopIn(row, 0.05 + math.min(index, 10) * 0.03)
			end
		end
	end

	local function renderBuy(opening)
		local offers = {}
		for _, offer in ipairs(listings) do
			if offer.Seller ~= Players.LocalPlayer.UserId and (offer.Left or 1) > 0 then
				table.insert(offers, offer)
			end
		end
		local groups = MarketPanel.Groups(offers)
		if #groups == 0 then
			chosen = nil
			Theme.Text({ Name = "Empty", Text = "Nobody is selling anything right now. Put something on your own stall and say what you want for it: coins, items or both.", TextSize = 19, TextColor3 = Theme.White, Center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(560, 110), Parent = body })
			return
		end
		for _, group in ipairs(groups) do
			if group.Key == chosen then
				renderSellers(group, opening)
				return
			end
		end
		chosen = nil -- poslední kus se právě prodal
		renderGoods(groups, opening)
	end

	local function renderStall()
		-- Vlevo co už na pultu leží, vpravo batoh a cena.
		local mine = {}
		for _, offer in ipairs(listings) do
			if offer.Seller == Players.LocalPlayer.UserId then
				table.insert(mine, offer)
			end
		end
		local left = New("Frame", { Name = "Mine", Position = UDim2.fromOffset(0, 70), Size = UDim2.new(0, 330, 1, -70), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(22) })
		Theme.Label({ Text = "On your stall", TextSize = 20, Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -110, 0, 26), Parent = left })
		Theme.Label({ Text = #mine .. " / " .. Market.Slots, TextSize = 18, TextColor3 = Theme.Coin, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 12), Size = UDim2.fromOffset(80, 26), Parent = left })
		local list = scroll(left, { Name = "List", Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -14, 1, -52) }, 1, 66)
		for index, offer in ipairs(mine) do
			local row = New("Frame", { Name = offer.Key, LayoutOrder = index, BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = list }, { Theme.Corner(16) })
			picture(row, offer, UDim2.fromOffset(56, 56), UDim2.fromOffset(6, 5))
			Theme.Label({ Text = Market.Name(offer), TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(70, 5), Size = UDim2.new(1, -150, 0, 20), Parent = row })
			local price = cost(row, offer, 17)
			price.Position, price.Size = UDim2.fromOffset(70, 25), UDim2.new(1, -150, 0, 24)
			price.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
			-- Po týdnu nabídka zmizí ostatním z očí a věc tu čeká na vyzvednutí.
			local over = offer.Left ~= nil and offer.Left <= 0
			price.Visible = not over
			Theme.Label({ Name = "Left", Text = over and "Nobody bought it" or Market.Time(offer.Left or Market.Seconds) .. " left", TextSize = 13, TextColor3 = over and Theme.Sets.Red.Light or Theme.Muted, Position = UDim2.fromOffset(70, over and 30 or 46), Size = UDim2.new(1, -150, 0, 16), Parent = row })
			Theme.Button({ Name = "Back", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(74, 44), Parent = row }, over and Theme.Sets.Gold or Theme.Sets.Grey, { Text = over and "Pick up" or "Take", TextSize = over and 15 or 16, Radius = 13, Lip = 5 }, function()
				action("marketBack", offer.Key)
			end)
		end
		if #mine == 0 then
			Theme.Text({ Text = "Your stall is empty. Pick something from your bag and set a price.", TextSize = 16, Center = true, Position = UDim2.fromOffset(20, 130), Size = UDim2.new(1, -40, 0, 70), Parent = left })
		end

		local ids = {}
		if choosing then
			-- Co by za to hráč chtěl: všechno, co už někdy držel v ruce.
			for _, id in ipairs(everything) do
				if state.Dex and state.Dex[id] then
					table.insert(ids, id)
				end
			end
		else
			for id in pairs(state.Inventory) do
				table.insert(ids, id)
			end
			-- Kradené první, to se jinde neprodá.
			table.sort(ids, function(a, b)
				local first, second = Homes.Stolen(state.Hot, a) > 0, Homes.Stolen(state.Hot, b) > 0
				if first ~= second then
					return first
				end
				return state.Inventory[a].Value / state.Inventory[a].Count > state.Inventory[b].Value / state.Inventory[b].Count
			end)
		end
		local gears = choosing and {} or GearView.Sorted(state.Gears, function(uid)
			return not GearView.IsWorn(state, uid)
		end)
		Theme.Label({ Name = "Question", Text = choosing and "What do you want for it?" or "Your bag", TextSize = 18, TextColor3 = choosing and Theme.Coin or Theme.Muted, Position = UDim2.fromOffset(346, 62), Size = UDim2.new(1, -622, 0, 24), Parent = body })
		local bag = scroll(body, { Name = "Bag", Position = UDim2.fromOffset(340, 88), Size = UDim2.new(1, -616, 1, -88) }, 3, 88)
		for index, id in ipairs(ids) do
			local tile, face = Theme.Tile({ Name = id, LayoutOrder = index, Parent = bag }, Theme.SlotOf(Theme.Rarity[Items.Get(id).Rarity]), id == (choosing and want or picked), function()
				if choosing then
					want, wantCount, choosing = id, 1, false
				else
					picked, count, price, want = id, state.Inventory[id].Count, nil, nil
				end
				refresh()
			end)
			Icons.SpinOnHover(tile, Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(68, 68), Parent = face }))
			if not choosing then
				if Homes.Stolen(state.Hot, id) > 0 then
					BagView.Stolen(face)
				end
				Theme.Label({ Text = "x" .. state.Inventory[id].Count, TextSize = 19, Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -7), Size = UDim2.fromOffset(60, 22), Parent = face })
			end
		end
		for index, info in ipairs(gears) do
			GearView.Tile({ Name = info.Uid, LayoutOrder = 1000 + index, Parent = bag }, info.Item, { Selected = picked == info.Uid }, function()
				picked, count, price, want = info.Uid, 1, nil, nil
				refresh()
			end)
		end

		local detail = New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 262, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(22) })
		local entry, item = picked and state.Inventory[picked], picked and state.Gears and state.Gears[picked]
		if not entry and not item then
			Theme.Text({ Text = (#ids > 0 or #gears > 0) and "Pick something you want to sell." or "Your bag is empty.", TextSize = 18, Center = true, Position = UDim2.fromOffset(20, 190), Size = UDim2.new(1, -40, 0, 60), Parent = detail })
			return
		end
		count = entry and math.clamp(count, 1, entry.Count) or 1
		local worth = item and Equipment.Worth(item) or Market.Worth(entry, count, state.Upgrades or {}, state.Level, state)
		local asked = price or want and 0 or worth
		picture(detail, item and { Gear = item } or { Id = picked, Count = count }, UDim2.new(1, -36, 0, 104), UDim2.fromOffset(18, 14))
		Theme.Label({ Name = "Title", Text = item and Equipment.Name(item) or Items.Get(picked).Name, TextSize = 18, TextWrapped = true, Center = true, Position = UDim2.fromOffset(8, 120), Size = UDim2.new(1, -16, 0, 40), Parent = detail })
		-- Řádek s hodnotou a tlačítky minus a plus. write = číslo jde i napsat.
		local function stepper(name, y, text, draw, change, write)
			local row = New("Frame", { Name = name, Position = UDim2.fromOffset(18, y), Size = UDim2.new(1, -36, 0, 46), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = detail }, { Theme.Corner(16) })
			for _, info in ipairs({ { "Less", "-", -1, 0 }, { "More", "+", 1, 1 } }) do
				Theme.Button({ Name = info[1], AnchorPoint = Vector2.new(info[4], 0), Position = UDim2.fromScale(info[4], 0), Size = UDim2.fromOffset(42, 46), Parent = row }, Theme.Sets.Card, { Text = info[2], TextSize = 26, Radius = 14, Lip = 5 }, function()
					change(info[3])
					refresh()
				end)
			end
			local middle = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -84, 1, 0), Parent = row }, { Theme.List("Horizontal", 5, "Center", "Center") })
			if draw then
				draw({ LayoutOrder = 1, Size = UDim2.fromOffset(30, 30), Parent = middle })
			end
			if write then
				local box = New("TextBox", { Name = "Value", LayoutOrder = 2, BackgroundTransparency = 1, FontFace = Theme.Title, Text = text, TextSize = 20, TextColor3 = Theme.White, ClearTextOnFocus = true, Size = UDim2.new(1, -40, 1, 0), Parent = middle })
				box.FocusLost:Connect(function()
					local number = tonumber((box.Text:gsub("[^%d]", "")))
					if number then
						write(number)
					end
					refresh()
				end)
			else
				Theme.Label({ Name = "Value", LayoutOrder = 2, Text = text, TextSize = 20, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = middle })
			end
		end
		if entry then
			stepper("Count", 164, count .. " of " .. entry.Count, nil, function(by)
				-- Velké hromádky se nastavují po větších krocích.
				count = math.clamp(count + by * math.max(1, math.floor(entry.Count / 10)), 1, entry.Count)
			end)
		else
			GearView.Stats(detail, item, UDim2.fromOffset(20, 160), UDim2.new(1, -40, 0, 0), { Size = 14, Gap = 15 })
		end
		Theme.Label({ Text = "I want for it", TextSize = 16, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(0, 222), Size = UDim2.new(1, 0, 0, 20), Parent = detail })
		stepper("Price", 246, Theme.Number(asked), function(place)
			Icons.Model("Coin", place)
		end, function(by)
			price = math.clamp(math.floor(asked + by * math.max(1, worth * 0.1) + 0.5), 0, Market.MaxPrice)
		end, function(number)
			price = math.clamp(number, 0, Market.MaxPrice)
		end)
		if want then
			stepper("Want", 298, "x" .. wantCount, function(place)
				Icons.Item(want, place)
			end, function(by)
				wantCount += by
				if wantCount < 1 then
					want, wantCount = nil, 1
				end
				wantCount = math.min(wantCount, Market.MaxWant)
			end)
		end
		Theme.Button({ Name = "Ask", Position = UDim2.fromOffset(18, want and 350 or 300), Size = UDim2.new(1, -36, 0, 44), Parent = detail }, choosing and Theme.Sets.Gold or Theme.Sets.Card, { Text = choosing and "Never mind" or want and "Another item" or "Ask for an item", TextSize = 17, Radius = 14, Lip = 5 }, function()
			choosing = not choosing
			refresh()
		end)
		if not want then
			Theme.Text({ Name = "Hint", Text = (item and "Similar gear costs about " or "A trader would give about ") .. Theme.Number(worth) .. ". The market keeps 5% of the coins.", TextSize = 13, Center = true, Position = UDim2.fromOffset(16, 352), Size = UDim2.new(1, -32, 0, 40), Parent = detail })
		end
		local ready = #mine < Market.Slots and (asked > 0 or want ~= nil)
		Theme.Button({ Name = "Offer", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, -36, 0, 56), Parent = detail }, ready and Theme.Sets.Green or Theme.Sets.Grey, { Text = "Put on stall", TextSize = 22 }, function()
			action("marketOffer", { Id = entry and picked or nil, Count = entry and count or nil, Uid = item and picked or nil, Price = asked, Want = want and { Id = want, Count = wantCount } or nil })
			picked, price, want, choosing = nil, nil, nil, false
			refresh()
		end)
	end

	refresh = function(opening)
		if not Motion.IsOpen(window) or not state then
			return
		end
		for _, holder in ipairs({ body, side }) do
			Theme.Clear(holder)
		end
		Theme.Pill({ Parent = side }, { Icon = "Coin", Text = Theme.Number(state.Coins), TextSize = 26, Height = 48, Color = Theme.Coin })
		for index, info in ipairs({ { "Buy", "Buy" }, { "Stall", "My stall" } }) do
			Theme.Button({ Name = "Tab" .. info[1], Position = UDim2.fromOffset((index - 1) * 172, 0), Size = UDim2.fromOffset(160, 52), Parent = body }, tab == info[1] and Theme.Sets.Gold or Theme.Sets.Card, { Text = info[2], TextSize = 21, Radius = 16, Lip = 6 }, function()
				tab, chosen = info[1], nil
				refresh(true)
			end)
		end
		if tab == "Buy" then
			renderBuy(opening)
		else
			renderStall()
		end
	end

	task.spawn(function()
		local spot
		for _, building in ipairs(WorldMap.Buildings) do
			spot = building.Model == "Market" and building or spot
		end
		while true do
			task.wait(0.5)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if window.Visible and root and Vector3.new(root.Position.X - spot.X, 0, root.Position.Z - spot.Z).Magnitude > CLOSE_DISTANCE then
				close()
			end
		end
	end)

	return {
		Open = function(current)
			listings = current or listings
			tab = "Buy"
			picked, price, want, choosing, chosen = nil, nil, nil, false, nil
			-- Kdo má něco kradeného a nikdo nic nenabízí, chce nejspíš prodávat.
			if #listings == 0 then
				tab = "Stall"
			end
			Motion.Open(window)
			refresh(true)
			onToggle("Market")
		end,
		Close = close,
		Listings = function(current)
			listings = current
			refresh()
		end,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return MarketPanel
