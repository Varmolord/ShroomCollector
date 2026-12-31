-- Dílna u kováře Brama (výroba, slepování, rozebírání) a kouzelný kruh můry Velvet (vylepšování statů).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Cooking = require(Modules:WaitForChild("Cooking"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Interiors = require(Modules:WaitForChild("Interiors"))
local Items = require(Modules:WaitForChild("Items"))
local Recipes = require(Modules:WaitForChild("Recipes"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Traders = require(Modules:WaitForChild("Traders"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Workshop = {}

local New = Theme.New
local LAYOUT = {
	Forge = { Name = "Forge", Title = "Bram", Icon = "FolkBram", Set = Theme.Sets.Wood, Width = 1000, Height = 540 },
	Kitchen = { Name = "Kitchen", Title = "Cauldron", Icon = "MushCauldron", Set = Theme.Sets.Gold, Width = 1000, Height = 540 },
	Enchant = { Name = "Enchant", Title = "Velvet", Icon = "FolkVelvet", Set = Theme.Sets.Purple, Width = 1000, Height = 540 },
}
local TABS = { { "Craft", "Craft" }, { "Fuse", "Glue together" }, { "Break", "Break down" } }

local function shelf(body, top)
	return GearView.Grid(body, { Name = "Shelf", Position = UDim2.fromOffset(-6, top - 6), Size = UDim2.new(1, -316, 1, 12 - top) }, 6, 94)
end

local function panel(body)
	return New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 306, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24) })
end

local function hint(parent, text, y)
	return Theme.Text({ Name = "Hint", Text = text, TextSize = 17, Center = true, Position = UDim2.fromOffset(20, y or 170), Size = UDim2.new(1, -40, 0, 110), Parent = parent })
end

-- Obrázek a jméno vybraného kusu nahoře v detailu.
local function header(parent, item)
	local set, rarity = GearView.Rarity(item)
	local picture = Theme.Block({ Name = "Picture", Position = UDim2.fromOffset(18, 16), Size = UDim2.new(1, -36, 0, 116), Parent = parent }, set, 18, 7)
	Icons.SpinAlways(Icons.Gear(item, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(108, 108), Parent = picture }))
	Theme.Label({ Name = "Name", Text = Equipment.Name(item), TextSize = 20, TextWrapped = true, Center = true, Position = UDim2.fromOffset(12, 138), Size = UDim2.new(1, -24, 0, 42), Parent = parent })
	Theme.Label({ Text = rarity .. ", level " .. item.Level, TextSize = 16, TextColor3 = set.Light, Center = true, Position = UDim2.fromOffset(0, 180), Size = UDim2.new(1, 0, 0, 20), Parent = parent })
end

local function bigButton(parent, name, good, content, press)
	return Theme.Button({ Name = name, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(1, -36, 0, 60), Parent = parent }, good and Theme.Sets.Green or Theme.Sets.Grey, content, press)
end

-- Řádky "tohle potřebuješ". Vrací funkci na přidání řádku a funkci, která řekne, jestli hráč má všechno.
local function needs(detail, top)
	local ready, row = true, 0
	return function(name, have, wanted, draw)
		local enough = have >= wanted
		ready = ready and enough
		local frame = New("Frame", { Name = name, Position = UDim2.fromOffset(16, top + row * 54), Size = UDim2.new(1, -32, 0, 48), BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = detail }, { Theme.Corner(15) })
		draw({ Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(42, 42), Parent = frame })
		Theme.Label({ Text = name, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -128, 1, 0), Parent = frame })
		Theme.Label({ Name = "Have", Text = have .. " / " .. wanted, TextSize = 17, TextColor3 = enough and Theme.Sets.Green.Light or Theme.Sets.Red.Light, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 70, 1, 0), Parent = frame })
		row += 1
	end, function()
		return ready
	end
end

local function itemNeeds(need, state, items)
	for _, info in ipairs(items) do
		need(Items.Get(info[1]).Name, state.Inventory[info[1]] and state.Inventory[info[1]].Count or 0, info[2], function(place)
			Icons.Item(info[1], place)
		end)
	end
end

local render = {}

function render.Craft(body, state, view, action, refresh)
	view.Recipe = view.Recipe or Recipes.List[1].Base
	local grid = shelf(body, 66)
	for index, recipe in ipairs(Recipes.List) do
		local base, open = Equipment.Bases[recipe.Base], state.Level >= Equipment.Bases[recipe.Base].Level
		local tile, face = Theme.Tile({ Name = recipe.Base, LayoutOrder = index, Parent = grid }, open and Theme.Sets.Wood or Theme.Sets.Card, view.Recipe == recipe.Base, function()
			view.Recipe = recipe.Base
			refresh()
		end)
		Icons.SpinOnHover(tile, Icons.Gear(recipe.Base, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(72, 72), Parent = face }))
		if not open then
			Theme.Pill({ Name = "Level", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), ZIndex = 3, Parent = face }, { Text = "Level " .. base.Level, TextSize = 13, Height = 20, Back = Theme.Ink })
		end
	end
	local recipe = Recipes.Get(view.Recipe)
	local base = Equipment.Bases[recipe.Base]
	local detail = panel(body)
	Theme.Label({ Name = "Name", Text = base.Name:sub(1, 1):upper() .. base.Name:sub(2), TextSize = 24, Center = true, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 30), Parent = detail })
	Theme.Text({ Text = Equipment.KindNames[base.Kind] .. ". You make it with your own hands. The better you do it, the rarer it gets.", TextSize = 14, Center = true, Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -32, 0, 38), Parent = detail })
	local need, ready = needs(detail, 96)
	itemNeeds(need, state, recipe.Items)
	for _, info in ipairs(recipe.Supplies) do
		need(Supplies.List[info[1]].Name, Supplies.Count(state, info[1]), info[2], function(place)
			Icons.Supply(info[1], place)
		end)
	end
	local open = state.Level >= base.Level
	bigButton(detail, "Craft", ready() and open and state.Coins >= recipe.Coins, { Text = open and "Craft " .. Theme.Number(recipe.Coins) or "Level " .. base.Level, Icon = open and "Coin" or nil, TextSize = 23 }, open and function()
		action("handcraft", { Place = "Forge", Id = recipe.Base })
	end or nil)
end

-- Kuchařka u kotlíku.
function render.Cook(body, state, view, action, refresh)
	view.Meal = view.Meal or Cooking.List[1].Id
	local grid = shelf(body, 0)
	for index, meal in ipairs(Cooking.List) do
		local known = meal.Known or (state.Recipes or {})[meal.Id] == true
		local open = known and state.Level >= meal.Level
		local tile, face = Theme.Tile({ Name = meal.Id, LayoutOrder = index, Parent = grid }, open and Theme.Rarity.Meal or Theme.Sets.Card, view.Meal == meal.Id, function()
			view.Meal = meal.Id
			refresh()
		end)
		Icons.SpinOnHover(tile, Icons.Item(meal.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(76, 76), Parent = face }, not known))
		if known and not open then
			Theme.Pill({ Name = "Level", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), ZIndex = 3, Parent = face }, { Text = "Level " .. meal.Level, TextSize = 13, Height = 20, Back = Theme.Ink })
		end
	end
	local meal = Cooking.Get(view.Meal)
	local detail = panel(body)
	Theme.Label({ Name = "Dish", Text = meal.Name, TextSize = 25, Center = true, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 30), Parent = detail })
	Theme.Text({ Name = "Effect", Text = meal.Status.Text .. ". Lasts " .. meal.Seconds .. " seconds, longer when you cook it really well.", TextSize = 15, Center = true, Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -32, 0, 58), Parent = detail })
	if not (meal.Known or (state.Recipes or {})[meal.Id]) then
		detail.Dish.Text = "Unknown recipe"
		detail.Effect.Text = "Somebody lost this page in " .. Traders.ZoneName(meal.Zone) .. ". Look around for a glowing sheet of paper, or try your luck with treasure chests."
		detail.Effect.Size = UDim2.new(1, -32, 0, 110)
		return
	end
	local need, ready = needs(detail, 116)
	itemNeeds(need, state, meal.Items)
	local open = state.Level >= meal.Level
	bigButton(detail, "Cook", ready() and open, { Text = open and "Cook" or "Level " .. meal.Level, TextSize = 25 }, open and function()
		action("handcraft", { Place = "Cook", Id = meal.Id })
	end or nil)
end

function render.Fuse(body, state, view, action, refresh)
	view.Glue = view.Glue or {}
	for index = #view.Glue, 1, -1 do
		if not state.Gears[view.Glue[index]] then
			table.remove(view.Glue, index)
		end
	end
	local rarity = view.Glue[1] and state.Gears[view.Glue[1]].Rarity
	local list = GearView.Sorted(state.Gears, function(_, item)
		return item.Rarity < #Equipment.Rarities and (not rarity or item.Rarity == rarity)
	end)
	local grid = shelf(body, 66)
	for index, info in ipairs(list) do
		local place = table.find(view.Glue, info.Uid)
		GearView.Tile({ Name = info.Uid, LayoutOrder = index, Parent = grid }, info.Item, { Selected = place ~= nil, Worn = GearView.IsWorn(state, info.Uid) }, function()
			if place then
				table.remove(view.Glue, place)
			elseif #view.Glue < Recipes.FuseCount then
				table.insert(view.Glue, info.Uid)
			end
			refresh()
		end)
	end
	local detail = panel(body)
	Theme.Label({ Text = "Three into one", TextSize = 24, Center = true, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 30), Parent = detail })
	Theme.Text({ Text = "Glue three pieces of the same rarity into one rarer piece.", TextSize = 14, Center = true, Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -32, 0, 38), Parent = detail })
	for index = 1, Recipes.FuseCount do
		local uid = view.Glue[index]
		local place = { Name = "Part" .. index, Position = UDim2.fromOffset(18 + (index - 1) * 93, 100), Size = UDim2.fromOffset(84, 84), Parent = detail }
		if uid then
			GearView.Tile(place, state.Gears[uid], { Size = 64 }, function()
				table.remove(view.Glue, index)
				refresh()
			end)
		else
			place.BackgroundColor3, place.BorderSizePixel = Theme.Ink, 0
			New("Frame", place, { Theme.Corner(18) })
		end
	end
	if rarity then
		local name = Equipment.Rarities[rarity + 1].Name
		Theme.Label({ Text = "You will get", TextSize = 16, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(0, 206), Size = UDim2.new(1, 0, 0, 20), Parent = detail })
		Theme.Pill({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 232), Parent = detail }, { Text = name, TextSize = 24, Height = 42, Back = Theme.Rarity[name].Main, Outline = 2.5 })
	else
		hint(detail, #list > 0 and "Pick the first piece on the left." or "You have nothing to glue yet. Shelby, chests and elites all have gear.", 220)
	end
	local slime = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -88), Size = UDim2.new(1, 0, 0, 36), Parent = detail }, { Theme.List("Horizontal", 8, "Center", "Center") })
	GearView.Supply(slime, "Slime", (state.Slime or 0) .. " / " .. Recipes.FuseSlime, 36)
	local ready = #view.Glue == Recipes.FuseCount
	bigButton(detail, "Fuse", ready and (state.Slime or 0) >= Recipes.FuseSlime, { Text = "Glue together", TextSize = 23 }, ready and function()
		action("fuse", table.clone(view.Glue))
		view.Glue = {}
		refresh()
	end or nil)
end

function render.Break(body, state, view, action, refresh)
	local grid = shelf(body, 66)
	local list = GearView.Sorted(state.Gears)
	-- Nejdřív ty nejobyčejnější, ty se rozebírají nejspíš.
	for index, info in ipairs(list) do
		GearView.Tile({ Name = info.Uid, LayoutOrder = -index, Parent = grid }, info.Item, { Selected = view.Old == info.Uid, Worn = GearView.IsWorn(state, info.Uid) }, function()
			view.Old = info.Uid
			refresh()
		end)
	end
	local detail = panel(body)
	local item = view.Old and state.Gears[view.Old]
	if not item then
		hint(detail, #list > 0 and "Pick a piece you don't need. Bram grinds it into magic dust, and Velvet uses the dust to improve your best gear." or "You have no gear yet.")
		return
	end
	header(detail, item)
	GearView.Stats(detail, item, UDim2.fromOffset(20, 210), UDim2.new(1, -40, 0, 0))
	local gain = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -88), Size = UDim2.new(1, 0, 0, 40), Parent = detail }, { Theme.List("Horizontal", 8, "Center", "Center") })
	GearView.Supply(gain, "Dust", "+" .. Equipment.Dust(item), 40)
	local worn = GearView.IsWorn(state, view.Old)
	bigButton(detail, "Break", not worn, { Text = worn and "You are wearing it" or "Break down", TextSize = worn and 19 or 23 }, not worn and function()
		action("breakDown", view.Old)
		view.Old = nil
	end or nil)
end

function render.Enchant(body, state, view, action, refresh)
	local list = GearView.Sorted(state.Gears)
	if not (view.Magic and state.Gears[view.Magic]) then
		view.Magic = nil
		for _, info in ipairs(list) do
			view.Magic = view.Magic or GearView.IsWorn(state, info.Uid) and info.Uid
		end
		view.Magic = view.Magic or list[1] and list[1].Uid
	end
	local grid = shelf(body, 0)
	grid.Size = UDim2.new(1, -376, 1, 12)
	grid.UIGridLayout.CellSize = UDim2.new(1 / 5, -10, 0, 98)
	for index, info in ipairs(list) do
		GearView.Tile({ Name = info.Uid, LayoutOrder = index, Parent = grid }, info.Item, { Selected = view.Magic == info.Uid, Worn = GearView.IsWorn(state, info.Uid) }, function()
			view.Magic = info.Uid
			refresh()
		end)
	end
	local detail = panel(body)
	detail.Size = UDim2.new(0, 366, 1, 0)
	local item = view.Magic and state.Gears[view.Magic]
	if not item then
		hint(detail, "Bring me a piece of gear and I will make it better. Shelby, chests and elites all have some.")
		return
	end
	header(detail, item)
	for index, stat in ipairs(item.Stats) do
		local coins, dust = Equipment.EnchantCost(item, stat)
		local row = New("Frame", { Name = stat[1], Position = UDim2.fromOffset(14, 206 + (index - 1) * 64), Size = UDim2.new(1, -28, 0, 58), BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = detail }, { Theme.Corner(16) })
		Theme.Label({ Text = Equipment.Stats[stat[1]].Name, TextSize = 16, Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -170, 0, 20), Parent = row })
		local text = Equipment.Format(item, stat)
		if coins then
			text ..= " → " .. Equipment.Format(item, { stat[1], stat[2], stat[3] + 1 })
		end
		Theme.Label({ Name = "Change", Text = text, TextSize = 15, TextColor3 = Theme.Sets.Green.Light, Position = UDim2.fromOffset(14, 24), Size = UDim2.new(1, -170, 0, 18), Parent = row })
		-- Pět teček = kolikrát už je stat vylepšený.
		for step = 1, Equipment.MaxPlus do
			New("Frame", { Position = UDim2.fromOffset(14 + (step - 1) * 14, 45), Size = UDim2.fromOffset(9, 7), BackgroundColor3 = step <= stat[3] and Theme.Sets.Purple.Light or Theme.PanelDark, BorderSizePixel = 0, Parent = row }, { Theme.Corner(4) })
		end
		local ready = coins and state.Coins >= coins and (state.Dust or 0) >= dust
		local _, face = Theme.Button({ Name = "Improve", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0.5, 0), Size = UDim2.fromOffset(142, 46), Parent = row }, ready and Theme.Sets.Purple or Theme.Sets.Grey, coins and { Radius = 14, Lip = 5 } or { Text = "Max", TextSize = 18, Radius = 14, Lip = 5 }, coins and function()
			action("enchant", { Uid = view.Magic, Stat = index })
		end or nil)
		if coins then
			local price = New("Frame", { Name = "Price", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -4), Parent = face }, { Theme.List("Horizontal", 3, "Center", "Center") })
			Icons.Model("Coin", { LayoutOrder = 1, Size = UDim2.fromOffset(22, 22), Parent = price })
			Theme.Label({ Name = "Coins", LayoutOrder = 2, Text = Theme.Number(coins), TextSize = 16, Outline = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = price })
			Icons.Supply("Dust", { LayoutOrder = 3, Size = UDim2.fromOffset(22, 22), Parent = price })
			Theme.Label({ Name = "Dust", LayoutOrder = 4, Text = tostring(dust), TextSize = 16, Outline = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = price })
		end
	end
end

-- place = "Forge", "Enchant" nebo "Kitchen".
function Workshop.Create(gui, place, action, onToggle)
	local state, view = nil, { Tab = ({ Forge = "Craft", Enchant = "Enchant", Kitchen = "Cook" })[place] }
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, LAYOUT[place], close)

	local function refresh()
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
		if place ~= "Kitchen" then
			GearView.Supply(side, "Dust", tostring(state.Dust or 0), 46, 1)
		end
		Theme.Pill({ LayoutOrder = 2, Parent = side }, { Icon = "Coin", Text = Theme.Number(state.Coins), TextSize = 25, Height = 46, Color = Theme.Coin })
		if place == "Forge" then
			for index, info in ipairs(TABS) do
				Theme.Button({ Name = "Tab" .. info[1], Position = UDim2.fromOffset((index - 1) * 192, 0), Size = UDim2.fromOffset(182, 52), Parent = body }, view.Tab == info[1] and Theme.Sets.Gold or Theme.Sets.Card, { Text = info[2], TextSize = 19, Radius = 16, Lip = 6 }, function()
					view.Tab = info[1]
					refresh()
				end)
			end
		end
		render[view.Tab](body, state, view, action, refresh)
	end

	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if window.Visible and root then
				local away
				if place == "Forge" then
					away = math.abs(root.Position.Y - Interiors.Origin("Smithy").Y) > 30
				else
					local spot = place == "Kitchen" and (view.Spot or WorldMap.Kitchen) or WorldMap.Velvet
					away = Vector3.new(root.Position.X - spot.X, 0, root.Position.Z - spot.Z).Magnitude > 34
				end
				if away then
					close()
				end
			end
		end
	end)

	return {
		-- spot = kde kotlík stojí, když to není ten ve vesnici (oheň v tábořišti).
		Open = function(spot)
			view.Spot = spot
			Motion.Open(window)
			refresh()
			onToggle(place)
		end,
		Close = close,
		Tab = function(name)
			view.Tab = name
			refresh()
		end,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return Workshop
