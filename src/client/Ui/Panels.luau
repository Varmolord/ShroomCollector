-- Okna: batoh, obchod s vylepšeními a ShroomDex. Otevřené je vždy nejvýš jedno.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Gamepasses = require(Modules:WaitForChild("Gamepasses"))
local Items = require(Modules:WaitForChild("Items"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Upgrades = require(Modules:WaitForChild("Upgrades"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Panels = {}

local SIZE = Vector2.new(520, 430)
local TITLES = { Bag = "Backpack", Shop = "Upgrades", Dex = "ShroomDex", Map = "Travel" }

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

local function card(parent, index, height)
	return Theme.New("Frame", {
		LayoutOrder = index,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Theme.CreamDark,
		BorderSizePixel = 0,
		Parent = parent,
	}, { Theme.Corner(10), Theme.Padding(12, 8) })
end

local function placeIcon(parent, size, data, hidden)
	local icon = data.Round and Theme.Round(size, data.CapColor, data.StemColor)
		or Theme.Mushroom(size, data.CapColor, data.StemColor, hidden)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.fromScale(0, 0.5)
	icon.Parent = parent
end

local render = {}

function render.Bag(body, state)
	local total, goods = 0, 0
	for index, id in ipairs(bagOrder) do
		local entry = state.Inventory[id]
		if entry then
			local data = Items.Get(id)
			if Items.IsMushroom(id) then
				total += entry.Value
			else
				goods += entry.Value
			end
			local item = card(body, index, 62)
			placeIcon(item, 44, data)
			Theme.Label({
				Text = data.Name,
				Font = Theme.Title,
				TextSize = 20,
				Position = UDim2.fromOffset(58, 0),
				Size = UDim2.new(1, -200, 0.5, 0),
				Parent = item,
			})
			Theme.Label({
				Text = data.Rarity,
				TextSize = 14,
				TextColor3 = data.RarityColor,
				Position = UDim2.new(0, 58, 0.5, 0),
				Size = UDim2.new(1, -200, 0.5, 0),
				Parent = item,
			})
			Theme.Label({
				Text = "x" .. entry.Count .. "   " .. Theme.Number(entry.Value * state.SellMultiplier) .. " coins",
				Font = Theme.Title,
				TextSize = 18,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0, 190, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = item,
			})
		end
	end
	local message = "Your backpack is empty. Walk into the field and touch a mushroom to pick it."
	local offers = {}
	if total > 0 then
		table.insert(offers, "Mr. Porcini pays " .. Theme.Number(math.floor(total * state.SellMultiplier + 0.5)) .. " coins for the mushrooms.")
	end
	if goods > 0 then
		table.insert(offers, "Shelby the snail pays " .. Theme.Number(math.floor(goods * state.SellMultiplier + 0.5)) .. " coins for the fruit and nuts.")
	end
	if #offers > 0 then
		message = table.concat(offers, " ")
	end
	Theme.Label({
		LayoutOrder = 1000,
		Text = message,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextColor3 = Theme.InkSoft,
		Size = UDim2.new(1, 0, 0, 48),
		Parent = body,
	})
end

function render.Shop(body, state, action)
	for index, id in ipairs(Upgrades.Order) do
		local upgrade = Upgrades.List[id]
		local level = state.Upgrades[id] or 0
		local cost = Upgrades.Cost(id, level)
		local item = card(body, index, 66)
		Theme.Label({
			Text = upgrade.Name,
			Font = Theme.Title,
			TextSize = 20,
			Size = UDim2.new(1, -140, 0.5, 0),
			Parent = item,
		})
		Theme.Label({
			Text = upgrade.Description .. "  (" .. level .. "/" .. upgrade.MaxLevel .. ")",
			TextSize = 14,
			TextColor3 = Theme.InkSoft,
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.new(1, -140, 0.5, 0),
			Parent = item,
		})
		local affordable = cost ~= nil and state.Coins >= cost
		local button = Theme.Button({
			Name = id,
			Text = cost and (Theme.Number(cost) .. " coins") or "Max",
			TextSize = 18,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(126, 42),
			AutoButtonColor = affordable,
			Parent = item,
		}, affordable and Theme.Green or Theme.InkSoft)
		if cost then
			button.Activated:Connect(function()
				action("buy", id)
			end)
		end
	end

	local pass = card(body, 50, 66)
	pass.BackgroundColor3 = Color3.fromRGB(247, 224, 163)
	Theme.Label({ Text = "Rare Hunter", Font = Theme.Title, TextSize = 20, Size = UDim2.new(1, -140, 0.5, 0), Parent = pass })
	Theme.Label({
		Text = "Game pass: rare mushrooms grow more often",
		TextSize = 14,
		TextColor3 = Theme.InkSoft,
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, -140, 0.5, 0),
		Parent = pass,
	})
	local buy = Theme.Button({
		Text = state.RarityPass and "Owned" or "Get pass",
		TextSize = 18,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(126, 42),
		Parent = pass,
	}, state.RarityPass and Theme.InkSoft or Theme.Blue)
	if not state.RarityPass then
		buy.Activated:Connect(function()
			MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, Gamepasses.RARITY_BOOST)
		end)
	end
end

function render.Dex(body, state)
	local found = 0
	for index, id in ipairs(order) do
		local data = MushroomData[id]
		local known = state.Dex[id] == true
		if known then
			found += 1
		end
		local item = card(body, index, 66)
		placeIcon(item, 48, data, not known)
		Theme.Label({
			Text = known and data.Name or "Undiscovered",
			Font = Theme.Title,
			TextSize = 20,
			Position = UDim2.fromOffset(62, 0),
			Size = UDim2.new(1, -62, 0.5, 0),
			Parent = item,
		})
		local detail = "Collect from level " .. data.Level
		if known then
			detail ..= "  |  " .. data.Rarity .. "  |  " .. data.MinValue .. " to " .. data.MaxValue .. " coins"
		end
		Theme.Label({
			Text = detail,
			TextSize = 14,
			TextColor3 = Theme.InkSoft,
			Position = UDim2.new(0, 62, 0.5, 0),
			Size = UDim2.new(1, -62, 0.5, 0),
			Parent = item,
		})
	end
	Theme.Label({
		LayoutOrder = 0,
		Text = found .. " of " .. #order .. " mushrooms discovered",
		TextColor3 = Theme.InkSoft,
		Size = UDim2.new(1, 0, 0, 24),
		Parent = body,
	})
end

function render.Map(body, state, action)
	local places = { { Id = "Village", Name = "Village", Level = 1, Color = Theme.InkSoft } }
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Distance > 0 then -- les začíná hned za vesnicí
			table.insert(places, zone)
		end
	end
	for index, place in ipairs(places) do
		local open = state.Level >= place.Level
		local item = card(body, index, 58)
		Theme.New("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = place.Color,
			BackgroundTransparency = open and 0 or 0.6,
			Parent = item,
		}, { Theme.Corner(13) })
		Theme.Label({
			Text = place.Name,
			Font = Theme.Title,
			TextSize = 20,
			TextColor3 = open and Theme.Ink or Theme.InkSoft,
			Position = UDim2.fromOffset(40, 0),
			Size = UDim2.new(1, -176, 1, 0),
			Parent = item,
		})
		local button = Theme.Button({
			Name = place.Id,
			Text = open and "Go" or ("Level " .. place.Level),
			TextSize = 18,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(110, 40),
			AutoButtonColor = open,
			Parent = item,
		}, open and Theme.Green or Theme.InkSoft)
		if open then
			button.Activated:Connect(function()
				action("travel", place.Id)
			end)
		end
	end
end

function Panels.Create(gui, action)
	local current = nil
	local state = nil

	local window = Theme.New("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(SIZE.X, SIZE.Y),
		BackgroundColor3 = Theme.Cream,
		Visible = false,
		Active = true,
		ZIndex = 10,
		Parent = gui,
	}, {
		Theme.Corner(18),
		Theme.Stroke(Theme.Ink, 3, true),
		Theme.Padding(18, 14),
		Theme.New("UIScale", { Name = "Scale" }),
	})
	local title = Theme.Label({
		Font = Theme.Title,
		TextSize = 30,
		Size = UDim2.new(1, -56, 0, 42),
		Parent = window,
	})
	local close = Theme.Button({
		Name = "Close",
		Text = "X",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(42, 42),
		Parent = window,
	}, Theme.Red)
	local body = Theme.New("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 54),
		Size = UDim2.new(1, 0, 1, -54),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Theme.InkSoft,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = window,
	}, {
		Theme.New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		Theme.New("UIPadding", { PaddingRight = UDim.new(0, 12) }),
	})

	local function refresh()
		if not current or not state then
			return
		end
		for _, child in ipairs(body:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		title.Text = TITLES[current]
		render[current](body, state, action)
	end

	local function toggle(name)
		current = current ~= name and name or nil
		window.Visible = current ~= nil
		body.CanvasPosition = Vector2.zero
		refresh()
	end

	close.Activated:Connect(function()
		if current then
			toggle(current)
		end
	end)

	return toggle, function(newState)
		state = newState
		refresh()
	end
end

return Panels
