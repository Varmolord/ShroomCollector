-- Tržiště: vlevo přepínač Buy / My stall. Kupuje se od ostatních hráčů, na svůj pult se dává z batohu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local Market = require(Modules:WaitForChild("Market"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local MarketPanel = {}

local New = Theme.New
local CLOSE_DISTANCE = 42

function MarketPanel.Create(gui, action, onToggle)
	local state, listings = nil, {}
	local tab, picked, count, price = "Buy", nil, 1, nil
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

	-- Obrázek věci s počtem v barvě vzácnosti.
	local function picture(parent, id, amount, size, position)
		local set = Theme.Rarity[Items.Get(id).Rarity]
		local slot = Theme.Block({ Name = "Picture", Position = position, Size = size, Parent = parent }, set, 16, 6)
		Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.new(0.86, 0, 0.86, 0), Parent = slot })
		Theme.Label({ Text = "x" .. amount, TextSize = 21, Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -7), Size = UDim2.fromOffset(70, 24), ZIndex = 3, Parent = slot })
		return slot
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
			Theme.Text({ Name = "Empty", Text = "Nobody is selling anything right now. Put something on your own stall. Other players can buy it, and travellers stop by from time to time.", TextSize = 19, TextColor3 = Theme.White, Center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(560, 110), Parent = body })
			return
		end
		local grid = scroll(body, { Name = "Offers", Position = UDim2.fromOffset(-5, 66), Size = UDim2.new(1, 14, 1, -66) }, 4, 184)
		for index, offer in ipairs(offers) do
			local cell = New("Frame", { Name = offer.Key, LayoutOrder = index, BackgroundTransparency = 1, Parent = grid })
			local card = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Card, 20, 0)
			picture(card, offer.Id, offer.Count, UDim2.fromOffset(84, 84), UDim2.fromOffset(10, 10))
			Theme.Label({ Text = Items.Get(offer.Id).Name, TextSize = 17, TextWrapped = true, Position = UDim2.fromOffset(102, 12), Size = UDim2.new(1, -108, 0, 42), Parent = card })
			Theme.Label({ Text = offer.Name, TextSize = 14, TextColor3 = Theme.Teal, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(102, 60), Size = UDim2.new(1, -108, 0, 18), Parent = card })
			Theme.Button({ Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -20, 0, 52), Parent = card }, state.Coins >= offer.Price and Theme.Sets.Green or Theme.Sets.Grey, { Text = Theme.Number(offer.Price), Icon = "Coin", TextSize = 22 }, function()
				action("marketBuy", { Seller = offer.Seller, Key = offer.Key, Price = offer.Price })
			end)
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
			picture(row, offer.Id, offer.Count, UDim2.fromOffset(56, 56), UDim2.fromOffset(6, 5))
			Theme.Label({ Text = Items.Get(offer.Id).Name, TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(70, 8), Size = UDim2.new(1, -150, 0, 20), Parent = row })
			Theme.Label({ Text = Theme.Number(offer.Price), TextSize = 19, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(70, 32), Size = UDim2.new(1, -150, 0, 24), Parent = row })
			Theme.Button({ Name = "Back", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(74, 44), Parent = row }, Theme.Sets.Grey, { Text = "Take", TextSize = 16, Radius = 13, Lip = 5 }, function()
				action("marketBack", offer.Key)
			end)
		end
		if #mine == 0 then
			Theme.Text({ Text = "Your stall is empty. Pick something from your bag and set a price.", TextSize = 16, Center = true, Position = UDim2.fromOffset(20, 130), Size = UDim2.new(1, -40, 0, 70), Parent = left })
		end

		local ids = {}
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
		local bag = scroll(body, { Name = "Bag", Position = UDim2.fromOffset(340, 66), Size = UDim2.new(1, -616, 1, -66) }, 3, 88)
		for index, id in ipairs(ids) do
			local tile, face = Theme.Tile({ Name = id, LayoutOrder = index, Parent = bag }, Theme.Rarity[Items.Get(id).Rarity], id == picked, function()
				picked, count, price = id, state.Inventory[id].Count, nil
				refresh()
			end)
			Icons.SpinOnHover(tile, Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(68, 68), Parent = face }))
			Theme.Label({ Text = "x" .. state.Inventory[id].Count, TextSize = 19, Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -7), Size = UDim2.fromOffset(60, 22), Parent = face })
		end

		local detail = New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 262, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(22) })
		local entry = picked and state.Inventory[picked]
		if not entry then
			Theme.Text({ Text = #ids > 0 and "Pick something you want to sell." or "Your bag is empty.", TextSize = 18, Center = true, Position = UDim2.fromOffset(20, 190), Size = UDim2.new(1, -40, 0, 60), Parent = detail })
			return
		end
		count = math.clamp(count, 1, entry.Count)
		local worth = Market.Worth(entry, count, state.Upgrades or {}, state.Level)
		local asked = math.max(1, math.floor((price or 1) * worth + 0.5))
		picture(detail, picked, count, UDim2.new(1, -36, 0, 128), UDim2.fromOffset(18, 16))
		Theme.Label({ Text = Items.Get(picked).Name, TextSize = 21, Center = true, Position = UDim2.fromOffset(0, 150), Size = UDim2.new(1, 0, 0, 28), Parent = detail })
		-- Řádek s hodnotou a tlačítky minus a plus.
		local function stepper(name, y, text, icon, change)
			local row = New("Frame", { Name = name, Position = UDim2.fromOffset(18, y), Size = UDim2.new(1, -36, 0, 46), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = detail }, { Theme.Corner(16) })
			for _, info in ipairs({ { "Less", "-", -1, 0 }, { "More", "+", 1, 1 } }) do
				Theme.Button({ Name = info[1], AnchorPoint = Vector2.new(info[4], 0), Position = UDim2.fromScale(info[4], 0), Size = UDim2.fromOffset(46, 46), Parent = row }, Theme.Sets.Card, { Text = info[2], TextSize = 26, Radius = 14, Lip = 5 }, function()
					change(info[3])
					refresh()
				end)
			end
			local middle = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -92, 1, 0), Parent = row }, { Theme.List("Horizontal", 5, "Center", "Center") })
			if icon then
				Icons.Model(icon, { LayoutOrder = 1, Size = UDim2.fromOffset(28, 28), Parent = middle })
			end
			Theme.Label({ Name = "Value", LayoutOrder = 2, Text = text, TextSize = 20, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = middle })
		end
		stepper("Count", 188, count .. " of " .. entry.Count, nil, function(by)
			-- Velké hromádky se nastavují po větších krocích.
			count = math.clamp(count + by * math.max(1, math.floor(entry.Count / 10)), 1, entry.Count)
		end)
		stepper("Price", 242, Theme.Number(asked), "Coin", function(by)
			price = math.clamp((price or 1) + by * 0.1, 0.1, 20)
		end)
		Theme.Text({ Name = "Hint", Text = asked <= worth * Market.VisitorPays + 1 and "A fair price. Travellers will buy it too." or "Travellers pay up to " .. Theme.Number(math.floor(worth * Market.VisitorPays)) .. ". Only a player can pay more.", TextSize = 15, Center = true, Position = UDim2.fromOffset(16, 298), Size = UDim2.new(1, -32, 0, 42), Parent = detail })
		Theme.Button({ Name = "Offer", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(1, -36, 0, 62), Parent = detail }, #mine < Market.Slots and Theme.Sets.Green or Theme.Sets.Grey, { Text = "Put on stall", TextSize = 23 }, function()
			action("marketOffer", { Id = picked, Count = count, Price = asked })
			picked, price = nil, nil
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
