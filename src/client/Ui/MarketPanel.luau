-- Tržiště jen mezi hráči: Buy = nabídky ostatních, My stall = vlastní pult. Cena je v mincích, ve věcech, nebo v obojím.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Items = require(Modules:WaitForChild("Items"))
local Market = require(Modules:WaitForChild("Market"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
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

function MarketPanel.Create(gui, action, onToggle)
	local state, listings = nil, {}
	local tab, picked, count, price = "Buy", nil, 1, nil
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
		local slot = Theme.Block({ Name = "Picture", Position = position, Size = size, Parent = parent }, set, 16, 6)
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

	local function renderBuy(opening)
		local offers = {}
		for _, offer in ipairs(listings) do
			if offer.Seller ~= Players.LocalPlayer.UserId then
				table.insert(offers, offer)
			end
		end
		table.sort(offers, function(a, b)
			return a.Price < b.Price
		end)
		if #offers == 0 then
			Theme.Text({ Name = "Empty", Text = "Nobody is selling anything right now. Put something on your own stall and say what you want for it: coins, items or both.", TextSize = 19, TextColor3 = Theme.White, Center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(560, 110), Parent = body })
			return
		end
		local grid = scroll(body, { Name = "Offers", Position = UDim2.fromOffset(-5, 66), Size = UDim2.new(1, 14, 1, -66) }, 4, 236)
		for index, offer in ipairs(offers) do
			local cell = New("Frame", { Name = offer.Key, LayoutOrder = index, BackgroundTransparency = 1, Parent = grid })
			local card = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Card, 20, 0)
			picture(card, offer, UDim2.fromOffset(84, 84), UDim2.fromOffset(10, 10))
			Theme.Label({ Name = "Title", Text = Market.Name(offer), TextSize = 16, TextWrapped = true, Position = UDim2.fromOffset(102, 8), Size = UDim2.new(1, -108, 0, 52), Parent = card })
			Theme.Label({ Name = "Seller", Text = offer.Name, TextSize = 14, TextColor3 = Theme.Teal, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(102, 66), Size = UDim2.new(1, -108, 0, 18), Parent = card })
			if offer.Gear then
				GearView.Stats(card, offer.Gear, UDim2.fromOffset(14, 102), UDim2.new(1, -28, 0, 0), { Size = 14, Gap = 18, Compare = Equipment.Worn(state, Equipment.Bases[offer.Gear.Base].Kind) })
			elseif offer.Want then
				Theme.Text({ Text = "Wants " .. offer.Want.Count .. "x " .. Items.Get(offer.Want.Id).Name, TextSize = 14, Center = true, Position = UDim2.fromOffset(12, 112), Size = UDim2.new(1, -24, 0, 40), Parent = card })
			end
			local _, face = Theme.Button({ Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -20, 0, 52), Parent = card }, affordable(offer) and Theme.Sets.Green or Theme.Sets.Grey, { Radius = 18, Lip = 7 }, function()
				action("marketBuy", { Seller = offer.Seller, Key = offer.Key, Price = offer.Price })
			end)
			cost(face, offer, 20)
			if opening then
				Motion.PopIn(card, 0.05 + index * 0.03)
			end
		end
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
			Theme.Label({ Text = Market.Name(offer), TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(70, 8), Size = UDim2.new(1, -150, 0, 20), Parent = row })
			local price = cost(row, offer, 17)
			price.Position, price.Size = UDim2.fromOffset(70, 30), UDim2.new(1, -150, 0, 30)
			price.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
			Theme.Button({ Name = "Back", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(74, 44), Parent = row }, Theme.Sets.Grey, { Text = "Take", TextSize = 16, Radius = 13, Lip = 5 }, function()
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
				local first, second = Items.Get(a), Items.Get(b)
				if (first.Stolen == true) ~= (second.Stolen == true) then
					return first.Stolen == true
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
			local tile, face = Theme.Tile({ Name = id, LayoutOrder = index, Parent = bag }, Theme.Rarity[Items.Get(id).Rarity], id == (choosing and want or picked), function()
				if choosing then
					want, wantCount, choosing = id, 1, false
				else
					picked, count, price, want = id, state.Inventory[id].Count, nil, nil
				end
				refresh()
			end)
			Icons.SpinOnHover(tile, Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(68, 68), Parent = face }))
			if not choosing then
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
				local box = New("TextBox", { Name = "Value", LayoutOrder = 2, BackgroundTransparency = 1, Font = Theme.Title, Text = text, TextSize = 20, TextColor3 = Theme.White, ClearTextOnFocus = true, Size = UDim2.new(1, -40, 1, 0), Parent = middle })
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
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
		Theme.Pill({ Parent = side }, { Icon = "Coin", Text = Theme.Number(state.Coins), TextSize = 26, Height = 48, Color = Theme.Coin })
		for index, info in ipairs({ { "Buy", "Buy" }, { "Stall", "My stall" } }) do
			Theme.Button({ Name = "Tab" .. info[1], Position = UDim2.fromOffset((index - 1) * 172, 0), Size = UDim2.fromOffset(160, 52), Parent = body }, tab == info[1] and Theme.Sets.Gold or Theme.Sets.Card, { Text = info[2], TextSize = 21, Radius = 16, Lip = 6 }, function()
				tab = info[1]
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
			picked, price, want, choosing = nil, nil, nil, false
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
