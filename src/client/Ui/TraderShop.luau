-- Obchod u šneka Shelbyho: vlevo prodej plodů, vpravo zboží, které se pravidelně mění.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Book = require(Modules:WaitForChild("Book"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Items = require(Modules:WaitForChild("Items"))
local Progression = require(Modules:WaitForChild("Progression"))
local Sale = require(Modules:WaitForChild("Sale"))
local Stock = require(Modules:WaitForChild("Stock"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local TraderGoods = require(Modules:WaitForChild("TraderGoods"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Restock = require(script.Parent:WaitForChild("Restock"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local TraderShop = {}

local New = Theme.New
local CLOSE_DISTANCE = 28

function TraderShop.Create(gui, action, onToggle)
	local state = nil
	local window, body, side
	local clock = nil
	local restock
	local function close()
		if not Motion.IsOpen(window) then
			return
		end
		Motion.Close(window)
		if onToggle then
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "TraderShop", Title = "Shelby", Icon = "Trader", Set = Theme.Sets.Teal, Width = 1090, Height = 560 }, close)

	local function renderSell()
		local panel = New("Frame", { Name = "Sell", Size = UDim2.new(0, 280, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24), Theme.Padding(18, 16) })
		Theme.Label({ Text = "Sell to Shelby", TextSize = 24, Center = true, Size = UDim2.new(1, 0, 0, 30), Parent = panel })
		local slots = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = Theme.Muted, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Position = UDim2.fromOffset(-6, 42), Size = UDim2.new(1, 12, 0, 240), Parent = panel }, {
			New("UIGridLayout", { CellSize = UDim2.fromOffset(74, 74), CellPadding = UDim2.fromOffset(10, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local lost = nil
		for _, id in ipairs(Items.LostOrder) do
			lost = lost or (state.Inventory[id] and id)
		end
		local value = Sale.Of(state.Inventory, state.Quest, "Goods", nil, nil, state.Keep, state.Hot).Value
		for index, id in ipairs(Items.GoodsOrder) do
			local entry = state.Inventory[id]
			if entry and Items.Category(id) == "Fruit" then
				local slot = Theme.Block({ Name = id, LayoutOrder = index, Parent = slots }, Theme.SlotOf(Theme.Rarity[Items.Get(id).Rarity]), 18, 6)
				Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -3, 0, 3), Size = UDim2.fromOffset(56, 56), Parent = slot })
				Theme.Label({ Text = "x" .. entry.Count, TextSize = 20, Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -5), Size = UDim2.fromOffset(60, 22), Parent = slot })
			end
		end
		if lost then
			-- Hráč má u sebe něco, co Shelbymu vypadlo. Je na něm, jestli to vrátí.
			slots.Size = UDim2.new(1, 12, 0, 112)
			slots.UIGridLayout.CellSize = UDim2.fromOffset(54, 54)
			slots.UIGridLayout.CellPadding = UDim2.fromOffset(8, 8)
			local card = Theme.Block({ Name = "Lost", Position = UDim2.fromOffset(-6, 160), Size = UDim2.new(1, 12, 0, 138), Parent = panel }, Theme.Sets.Teal, 20, 6)
			local picture = Icons.Item(lost, { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(62, 62), Parent = card })
			Icons.SpinAlways(picture)
			Theme.Label({ Text = "Is that mine?", TextSize = 21, Outline = 2, Position = UDim2.fromOffset(74, 12), Size = UDim2.new(1, -80, 0, 26), Parent = card })
			Theme.Label({ Text = Items.Get(lost).Name, TextSize = 17, Outline = 2, Position = UDim2.fromOffset(74, 38), Size = UDim2.new(1, -80, 0, 22), Parent = card })
			local worth = math.floor(state.Inventory[lost].Value * Progression.LostScale(state.Level) + 0.5)
			Theme.Button({ Name = "GiveBack", Position = UDim2.fromOffset(10, 76), Size = UDim2.new(0.5, -14, 0, 48), Parent = card }, Theme.Sets.Green, { Text = "Give back", TextSize = 18, Radius = 15, Lip = 5 }, function()
				action("returnLost", lost)
				close()
			end)
			Theme.Button({ Name = "SellLost", Position = UDim2.new(0.5, 4, 0, 76), Size = UDim2.new(0.5, -14, 0, 48), Parent = card }, Theme.Sets.Grey, { Text = "Sell " .. Theme.Number(worth), TextSize = 18, Radius = 15, Lip = 5 }, function()
				action("sellLost", lost)
				close()
			end)
			Motion.Bump(card, 0.05)
		end
		Theme.Text({
			Visible = not lost,
			Text = value > 0 and "Mushrooms go to Mr. Porcini." or "Bring me fruit, berries and nuts. Mushrooms go to Mr. Porcini.",
			TextSize = 15,
			Center = true,
			Position = value > 0 and UDim2.fromOffset(0, 292) or UDim2.fromOffset(0, 80),
			Size = UDim2.new(1, 0, 0, 60),
			Parent = panel,
		})
		local coins = math.floor(value * state.SellMultiplier + 0.5)
		if value > 0 then
			Theme.Button({ Name = "Choose", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -60), Size = UDim2.new(1, 0, 0, 48), Parent = panel }, Theme.Sets.Line, { Text = "Choose what to sell", TextSize = 18 }, function()
				action("openSell", { Kind = "Goods" })
			end)
			Theme.Button({ Name = "SellAll", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 52), Parent = panel }, Theme.Sets.Gold, { Text = "Sell all " .. Theme.Number(coins), Icon = "Coin", TextSize = 21 }, function()
				action("sell", { Kind = "Goods" })
				close()
			end)
		end
	end

	-- Nabídka se každých deset minut vymění. Každý kus výbavy má svou raritu a staty.
	local before = nil
	local function renderGoods(opening)
		local offers = state.Shelby and state.Shelby.Offers or {}
		local shelf = New("Frame", { Name = "Goods", Position = UDim2.fromOffset(298, 0), Size = UDim2.new(1, -298, 1, 0), BackgroundTransparency = 1, Parent = body }, {
			New("UIGridLayout", { CellSize = UDim2.new(1 / 4, -9, 0.5, -6), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local left = {}
		for index, offer in ipairs(offers) do
			local item = offer.Item
			local stock, back = Stock.OfferLeft(offer, os.time())
			local set, rarity = Theme.Sets.Card, nil
			if item then
				set, rarity = GearView.Rarity(item)
			end
			local cell = New("Frame", { Name = "Cell" .. index, LayoutOrder = index, BackgroundTransparency = 1, Parent = shelf })
			local card = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Card, 22, 0)
			local slot = New("Frame", { Name = "Slot", Position = UDim2.fromOffset(9, 9), Size = UDim2.new(1, -18, 0, 88), BackgroundColor3 = item and set.Main or Theme.Panel, BorderSizePixel = 0, Parent = card }, { Theme.Corner(16) })
			local place = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(84, 84), Parent = slot }
			local picture = item and Icons.Gear(item, place) or Icons.Supply(offer.Id, place)
			Icons.SpinOnHover(card, picture)
			if item then
				Theme.Pill({ Name = "Rarity", Position = UDim2.fromOffset(6, 6), ZIndex = 3, Parent = slot }, { Text = rarity, TextSize = 12, Height = 20, Back = Theme.Ink, Color = set.Light })
			else
				restock.Count(slot, stock)
				Theme.Pill({ Name = "Have", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), ZIndex = 3, Parent = slot }, { Text = "Have " .. Supplies.Count(state, offer.Id), TextSize = 12, Height = 20 })
			end
			Theme.Label({ Name = "Title", Text = Book.Name(item and item.Base or offer.Id), TextSize = item and 15 or 17, TextWrapped = true, Center = true, Position = UDim2.fromOffset(8, 100), Size = UDim2.new(1, -16, 0, 34), Parent = card })
			-- Každý kus je jiný, jeho vlastnosti se hráč dozví, až bude jeho. Ceny konkrétních kusů se staty jsou jen na marketu.
			Theme.Text({ Name = "About", Text = Book.Text(item and item.Base or offer.Id) .. ".", TextSize = 13, Center = true, Position = UDim2.fromOffset(12, 138), Size = UDim2.new(1, -24, 0, 50), Parent = card })
			left[index] = stock
			if opening then
				Motion.PopIn(card, 0.08 + index * 0.05)
			elseif before and before.Window == state.Shelby.Window and stock < (before[index] or 0) then
				Motion.Bump(card, 0.06)
				Motion.Bump(picture, 0.5)
			end
			local open = stock > 0
			local buy = Theme.Button({ Name = "Buy" .. index, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -9), Size = UDim2.new(1, -18, 0, 46), Parent = card }, open and state.Coins >= offer.Cost and Theme.Sets.Green or Theme.Sets.Grey, {
				Text = open and Theme.Number(offer.Cost) or back and restock.Text(back) or "Sold out",
				Icon = open and "Coin" or nil,
				TextSize = 19,
				IconSize = 26,
				Radius = 15,
				Lip = 5,
			}, open and function()
				action("buyOffer", index)
			end or nil)
			if back then
				restock.Watch(buy, back)
			end
		end
		left.Window = state.Shelby and state.Shelby.Window
		before = left
	end

	local function refresh(opening)
		if not Motion.IsOpen(window) or not state then
			return
		end
		for _, holder in ipairs({ body, side }) do
			Theme.Clear(holder)
		end
		restock.Clear()
		clock = Theme.Pill({ Name = "Clock", LayoutOrder = 1, Parent = side }, { Text = "New goods in " .. TraderGoods.Clock(os.time()), TextSize = 16, Height = 38, Color = Theme.Teal })
		Theme.Pill({ LayoutOrder = 2, Parent = side }, { Icon = "Coin", Text = Theme.Number(state.Coins), TextSize = 26, Height = 48, Color = Theme.Coin })
		renderSell()
		renderGoods(opening == true)
	end

	-- Když hráč od šneka odejde, obchod se zavře.
	restock = Restock.Create(refresh)

	task.spawn(function()
		while true do
			task.wait(0.5)
			if window.Visible then
				restock.Tick()
			end
			if clock and clock.Parent then
				clock.Caption.Text = "New goods in " .. TraderGoods.Clock(os.time())
			end
			local trader = CollectionService:GetTagged("Trader")[1]
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if window.Visible and trader and root and (trader.Position - root.Position).Magnitude > CLOSE_DISTANCE then
				close()
			end
		end
	end)

	return {
		Open = function()
			Motion.Open(window)
			refresh(true)
			if onToggle then
				onToggle("Trader")
			end
		end,
		Close = close,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return TraderShop
