-- Obchod u šneka Shelbyho: vlevo prodej plodů, vpravo jeho zboží.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local Progression = require(Modules:WaitForChild("Progression"))
local Sale = require(Modules:WaitForChild("Sale"))
local TraderGoods = require(Modules:WaitForChild("TraderGoods"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local TraderShop = {}

local New = Theme.New
local CLOSE_DISTANCE = 28

function TraderShop.Create(gui, action, onToggle)
	local state = nil
	local window, body, side
	local function close()
		if not Motion.IsOpen(window) then
			return
		end
		Motion.Close(window)
		if onToggle then
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "TraderShop", Title = "Shelby", Icon = "Trader", Set = Theme.Sets.Teal, Width = 980, Height = 480 }, close)

	local function renderSell()
		local panel = New("Frame", { Name = "Sell", Size = UDim2.new(0, 280, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24), Theme.Padding(18, 16) })
		Theme.Label({ Text = "Sell to Shelby", TextSize = 24, Center = true, Size = UDim2.new(1, 0, 0, 30), Parent = panel })
		local slots = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = Theme.Muted, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Position = UDim2.fromOffset(-6, 42), Size = UDim2.new(1, 12, 0, 160), Parent = panel }, {
			New("UIGridLayout", { CellSize = UDim2.fromOffset(74, 74), CellPadding = UDim2.fromOffset(10, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local lost = nil
		for _, id in ipairs(Items.LostOrder) do
			lost = lost or (state.Inventory[id] and id)
		end
		local value = Sale.Of(state.Inventory, state.Quest, "Goods").Value
		for index, id in ipairs(Items.GoodsOrder) do
			local entry = state.Inventory[id]
			if entry and Items.Category(id) == "Fruit" then
				local slot = Theme.Block({ Name = id, LayoutOrder = index, Parent = slots }, Theme.Rarity[Items.Get(id).Rarity], 18, 6)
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
			Position = value > 0 and UDim2.fromOffset(0, 212) or UDim2.fromOffset(0, 80),
			Size = UDim2.new(1, 0, 0, 60),
			Parent = panel,
		})
		local coins = math.floor(value * state.SellMultiplier + 0.5)
		if value > 0 then
			Theme.Button({ Name = "SellAll", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 62), Parent = panel }, Theme.Sets.Gold, { Text = "Sell all " .. Theme.Number(coins), Icon = "Coin", TextSize = 23 }, function()
				action("sellGoods")
				close()
			end)
		end
	end

	local owned = nil
	local function renderGoods(opening)
		local shelf = New("Frame", { Name = "Goods", Position = UDim2.fromOffset(298, 0), Size = UDim2.new(1, -298, 1, 0), BackgroundTransparency = 1, Parent = body }, {
			New("UIGridLayout", { CellSize = UDim2.new(1 / 3, -10, 1, 0), CellPadding = UDim2.fromOffset(15, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local counts = {}
		for index, item in ipairs(TraderGoods.List) do
			local cell = New("Frame", { LayoutOrder = index, BackgroundTransparency = 1, Parent = shelf })
			local card = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Card, 24, 0)
			local slot = New("Frame", { Position = UDim2.fromOffset(13, 13), Size = UDim2.new(1, -26, 0, 142), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = card }, { Theme.Corner(18) })
			local picture = Icons.Model(item.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(130, 130), Parent = slot })
			Icons.SpinOnHover(card, picture)
			local has = item.Stack and (state.Slime or 0) or (state.Owned and state.Owned[item.Id] and 1 or 0)
			if opening then
				Motion.PopIn(card, 0.1 + index * 0.07)
			elseif owned and has > (owned[item.Id] or 0) then
				Motion.Bump(card, 0.06)
				Motion.Bump(picture, 0.5)
			end
			counts[item.Id] = has
			Theme.Label({ Text = item.Name, TextSize = 23, Center = true, Position = UDim2.fromOffset(0, 164), Size = UDim2.new(1, 0, 0, 28), Parent = card })
			Theme.Text({ Text = item.Description, TextSize = 14, Center = true, Position = UDim2.fromOffset(12, 196), Size = UDim2.new(1, -24, 0, 62), Parent = card })
			local status, reason = TraderGoods.Status(item, state)
			if item.Stack and (state.Slime or 0) > 0 then
				Theme.Pill({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Parent = slot }, { Text = "x" .. state.Slime, TextSize = 18, Height = 28 })
			end
			Theme.Button({ Name = item.Id, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -13), Size = UDim2.new(1, -28, 0, 58), Parent = card }, status and state.Coins >= item.Cost and Theme.Sets.Green or Theme.Sets.Grey, {
				Text = status and Theme.Number(item.Cost) or reason,
				Icon = status and "Coin" or nil,
				TextSize = 24,
			}, status and function()
				action("buyGood", item.Id)
			end or nil)
		end
		owned = counts
	end

	local function refresh(opening)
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
		renderSell()
		renderGoods(opening == true)
	end

	-- Když hráč od šneka odejde, obchod se zavře.
	task.spawn(function()
		while true do
			task.wait(0.5)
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
