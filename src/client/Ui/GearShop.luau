-- Obchod brašnářky Nettie: batohy, výbava proti zimě, horku, mlze a včelám a výstroj pro koně, kterou si tu jde i ušít.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Backpacks = require(Modules:WaitForChild("Backpacks"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Gear = require(Modules:WaitForChild("Gear"))
local Stock = require(Modules:WaitForChild("Stock"))
local Recipes = require(Modules:WaitForChild("Recipes"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Tack = require(Modules:WaitForChild("Tack"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Restock = require(script.Parent:WaitForChild("Restock"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local GearShop = {}

local New = Theme.New
local CLOSE_DISTANCE = 30
-- Zásoba a kolik se jich kupuje najednou (stejně jako GearService.Packs).
local GOODS = { { "Jar", 3 }, { "Pot", 1 }, { "Mat", 1 }, { "Blanket", 1 }, { "Saddle", 1 }, { "Bridle", 1 }, { "Stirrups", 1 } }

-- Má hráč všechno na ruční výrobu? Vrací recept, nebo nil, když ho Nettie nešije, a jestli to jde hned.
function GearShop.CanSew(state, id)
	local info, recipe = Tack.List[id], Recipes.Get(id)
	if not info or info.At ~= "Nettie" then
		return nil, false
	end
	local ready = state.Coins >= recipe.Coins
	for _, need in ipairs(recipe.Items) do
		ready = ready and state.Inventory ~= nil and state.Inventory[need[1]] ~= nil and state.Inventory[need[1]].Count >= need[2]
	end
	for _, need in ipairs(recipe.Supplies) do
		ready = ready and Supplies.Count(state, need[1]) >= need[2]
	end
	return recipe, ready
end

function GearShop.Create(gui, action, onToggle)
	local state = nil
	local window, body, side
	local restock
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "GearShop", Title = "Nettie", Icon = "FolkNettie", Set = Theme.Sets.Red, Width = 1000, Height = 540 }, close)

	local function refresh(opening)
		if not Motion.IsOpen(window) or not state then
			return
		end
		for _, holder in ipairs({ body, side }) do
			Theme.Clear(holder)
		end
		restock.Clear()
		Theme.Pill({ Parent = side }, { Icon = "Coin", Text = Theme.Number(state.Coins), TextSize = 26, Height = 48, Color = Theme.Coin })
		local grid = New("ScrollingFrame", { Name = "Goods", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = Theme.Muted, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = body }, {
			New("UIGridLayout", { CellSize = UDim2.new(0.25, -15, 0, 204), CellPadding = UDim2.fromOffset(16, 16), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		-- Batohy. Na ty lepší musí mít hráč level, staty se ukážou až v tašce.
		for index, pack in ipairs(Backpacks.List) do
			local cost, open = Equipment.PackCost(pack.Base), (state.Level or 1) >= pack.Level
			local left, back = Stock.Left(state, pack.Base, os.time())
			local cell = New("Frame", { Name = pack.Base, LayoutOrder = index - 20, BackgroundTransparency = 1, Parent = grid })
			local card = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Card, 22, 0)
			local slot = New("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = card }, { Theme.Corner(16) })
			Icons.SpinOnHover(card, Icons.Model(pack.Model, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(80, 80), Parent = slot }))
			Theme.Label({ Text = pack.Name:sub(1, 1):upper() .. pack.Name:sub(2), TextSize = 18, TextWrapped = true, Position = UDim2.fromOffset(102, 12), Size = UDim2.new(1, -110, 0, 44), Parent = card })
			Theme.Text({ Text = Equipment.Bases[pack.Base].Text .. ".", TextSize = 14, Position = UDim2.fromOffset(14, 100), Size = UDim2.new(1, -28, 0, 40), Parent = card })
			local can = open and left > 0
			local buy = Theme.Button({ Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 50), Parent = card }, can and state.Coins >= cost and Theme.Sets.Green or Theme.Sets.Grey, {
				Text = not open and "Level " .. pack.Level or left > 0 and Theme.Number(cost) or restock.Text(back),
				Icon = can and "Coin" or nil,
				TextSize = 21,
			}, can and function()
				action("buyPack", pack.Base)
			end or nil)
			if open and left <= 0 then
				restock.Watch(buy, back)
			end
		end
		for index, item in ipairs(Gear.List) do
			local owned = state.Owned and state.Owned[Gear.Key(item.Id)] == true
			local cell = New("Frame", { Name = item.Id, LayoutOrder = index, BackgroundTransparency = 1, Parent = grid })
			local card = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Card, 22, 0)
			local slot = New("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = card }, { Theme.Corner(16) })
			local picture = Icons.Model("Gear" .. item.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(78, 78), Parent = slot })
			Icons.SpinOnHover(card, picture)
			Theme.Label({ Text = item.Name, TextSize = 18, TextWrapped = true, Position = UDim2.fromOffset(102, 12), Size = UDim2.new(1, -110, 0, 44), Parent = card })
			Theme.Text({ Text = item.Text .. ".", TextSize = 14, Position = UDim2.fromOffset(14, 100), Size = UDim2.new(1, -28, 0, 40), Parent = card })
			Theme.Button({ Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 50), Parent = card }, not owned and state.Coins >= item.Cost and Theme.Sets.Green or Theme.Sets.Grey, {
				Text = owned and "Owned" or Theme.Number(item.Cost),
				Icon = not owned and "Coin" or nil,
				TextSize = 21,
			}, not owned and function()
				action("buyGear", item.Id)
			end or nil)
			if opening then
				Motion.PopIn(card, 0.06 + index * 0.04)
			end
		end
		-- Zásoby, které se kupují pořád dokola.
		for index, info in ipairs(GOODS) do
			local id, pack = info[1], info[2]
			local cost = Supplies.List[id].Cost * pack
			local left, back = Stock.Left(state, id, os.time())
			local cell = New("Frame", { Name = id, LayoutOrder = 90 + index, BackgroundTransparency = 1, Parent = grid })
			local card = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Card, 22, 0)
			local slot = New("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = card }, { Theme.Corner(16) })
			restock.Count(slot, left)
			Icons.SpinOnHover(card, Icons.Supply(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(78, 78), Parent = slot }))
			Theme.Label({ Text = Supplies.List[id].Name .. (pack > 1 and " x" .. pack or ""), TextSize = 18, TextWrapped = true, Position = UDim2.fromOffset(102, 12), Size = UDim2.new(1, -110, 0, 44), Parent = card })
			Theme.Pill({ Name = "Have", Position = UDim2.fromOffset(102, 62), Parent = card }, { Text = "You have " .. Supplies.Count(state, id), TextSize = 15, Height = 26 })
			Theme.Text({ Text = Supplies.List[id].Text .. ".", TextSize = 14, Position = UDim2.fromOffset(14, 100), Size = UDim2.new(1, -28, 0, 40), Parent = card })
			-- Kožené věci pro koně si hráč může i ušít: vlevo koupit, vpravo vyrobit.
			local recipe, ready = GearShop.CanSew(state, id)
			if recipe then
				Theme.Button({ Name = "Sew", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10), Size = UDim2.new(0.36, -4, 0, 50), Parent = card }, ready and Theme.Sets.Gold or Theme.Sets.Grey, { Text = "Sew", TextSize = 19 }, ready and function()
					close()
					action("handcraft", { Place = "Forge", Id = id })
				end or nil)
			end
			local buy = Theme.Button({ Name = "Buy", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10), Size = UDim2.new(recipe and 0.64 or 1, recipe and -16 or -24, 0, 50), Parent = card }, left > 0 and state.Coins >= cost and Theme.Sets.Green or Theme.Sets.Grey, {
				Text = left > 0 and Theme.Number(cost) or restock.Text(back),
				Icon = left > 0 and "Coin" or nil,
				TextSize = 21,
			}, left > 0 and function()
				action("buySupply", id)
			end or nil)
			if left <= 0 then
				restock.Watch(buy, back)
			end
		end
	end

	restock = Restock.Create(refresh)

	task.spawn(function()
		while true do
			task.wait(0.5)
			if window.Visible then
				restock.Tick()
			end
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local spot = WorldMap.Nettie
			if window.Visible and root and Vector3.new(root.Position.X - spot.X, 0, root.Position.Z - spot.Z).Magnitude > CLOSE_DISTANCE then
				close()
			end
		end
	end)

	return {
		Open = function()
			Motion.Open(window)
			refresh(true)
			onToggle("Gear")
		end,
		Close = close,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return GearShop
