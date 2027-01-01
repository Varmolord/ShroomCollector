-- Prodej obchodníkovi: vlevo věci, které kupuje (kliknutím se označí), vpravo označené s počtem a cenou.
-- Zamčená věc se nikdy neprodá omylem, ani přes "Sell all". Ceny počítá Sale, server si je spočítá znovu sám.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local Sale = require(Modules:WaitForChild("Sale"))
local Traders = require(Modules:WaitForChild("Traders"))
local BagView = require(script.Parent:WaitForChild("BagView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local SellPanel = {}

local New = Theme.New
local WALK = 24 -- když hráč odejde dál, okno se zavře
local RIGHT = 320

-- Kdo kupuje: jméno, obrázek a co říká.
function SellPanel.Buyer(info)
	if info.Kind == "Goods" then
		return "Shelby", "Trader", "Fruit, berries and nuts, please. No rush."
	elseif info.Kind == "Fish" then
		return "Finn", "FolkFinn", "Show me what you caught."
	end
	local zone = info.Zone or Traders.Village
	local name = Traders.List[zone].Name
	return name, zone == Traders.Village and "Merchant" or "Trader" .. zone, zone == Traders.Village and "I buy every mushroom. The ones from this forest for the full price." or "Full price for mushrooms from " .. Traders.ZoneName(zone) .. "."
end

-- Co si tenhle kupec vezme: { Id, Most (kolik nejvýš), Kept (kolik čeká na úkol), Price (za kus) }, a co ne: { Id, Count }.
function SellPanel.Lines(state, info)
	local buys, leaves = {}, {}
	for _, id in ipairs(BagView.Order) do
		local entry = state.Inventory[id]
		if entry then
			local one = Sale.Of({ [id] = entry }, state.Quest, info.Kind, info.Zone)
			if one.Count + one.Kept > 0 then
				table.insert(buys, { Id = id, Most = one.Count, Kept = one.Kept, Price = one.Count > 0 and one.Value / one.Count * state.SellMultiplier or 0 })
			else
				table.insert(leaves, { Id = id, Count = entry.Count })
			end
		end
	end
	return buys, leaves
end

function SellPanel.Create(gui, action, onToggle)
	local state, info, marked, from = nil, nil, {}, nil
	local window, body, side
	local refresh
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "SellPanel", Title = "Sell", Icon = "Merchant", Set = Theme.Sets.Gold, Width = 1040, Height = 560 }, close)
	local said = Theme.Text({ Name = "Said", Text = "", TextSize = 16, Position = UDim2.fromOffset(120, 64), Size = UDim2.fromOffset(620, 22), ZIndex = 4, Parent = window })
	window.Title.Position, window.Title.Size = UDim2.fromOffset(120, 24), UDim2.fromOffset(500, 42)

	local function card(parent, line, index)
		local id, item = line.Id, Items.Get(line.Id)
		local kept, count = (state.Keep or {})[id], marked[line.Id]
		local open = line.Most > 0 and not kept
		local tile, face = Theme.Button({ Name = id, LayoutOrder = index, Parent = parent }, count and Theme.Sets.Chosen or Theme.Sets.Panel, { Radius = 11, Lip = 0 }, open and function()
			marked[id] = not count and line.Most or nil
			refresh()
		end or nil)
		local box = New("Frame", { Name = "Box", Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = face }, { Theme.Corner(9), Theme.Stroke(Theme.EdgeOf(Theme.SlotOf(Theme.Rarity[item.Rarity])), 2, true) })
		local picture = Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(54, 54), Parent = box })
		Icons.SpinOnHover(tile, picture)
		Theme.Label({ Name = "Title", Text = item.Name, TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(82, 8), Size = UDim2.new(1, -86, 0, 22), Parent = face })
		Theme.Label({ Name = "Have", Text = line.Most == 0 and "For a quest" or count and count .. " of " .. line.Most or "You have " .. line.Most, TextSize = 14, TextColor3 = count and Theme.Coin or Theme.Muted, Position = UDim2.fromOffset(82, 30), Size = UDim2.new(1, -90, 0, 18), Parent = face })
		local price = New("Frame", { Name = "Price", BackgroundTransparency = 1, Position = UDim2.fromOffset(80, 49), Size = UDim2.new(1, -120, 0, 22), Parent = face })
		Icons.Model("Coin", { Size = UDim2.fromOffset(22, 22), Parent = price })
		Theme.Label({ Name = "Value", Text = Theme.Number(math.floor(line.Price + 0.5)) .. " each", TextSize = 15, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(27, 0), Size = UDim2.new(1, -27, 1, 0), Parent = price })
		-- Zaškrtávátko na obrázku, zámek vpravo dole.
		local check = New("Frame", { Name = "Mark", Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(22, 22), ZIndex = 3, BackgroundColor3 = count and Theme.Gold or Theme.Ink, BorderSizePixel = 0, Visible = open, Parent = face }, { Theme.Corner(6), Theme.Stroke(count and Theme.Gold or Theme.Edge, 2, true) })
		if count then
			BagView.Check(check, 18, Theme.Ink)
		end
		local lock, lockFace = Theme.Button({ Name = "Keep", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -7), Size = UDim2.fromOffset(28, 28), ZIndex = 4, Parent = face }, kept and Theme.Sets.Gold or Theme.Sets.Slot, { Radius = 8, Lip = 0 }, function()
			marked[id] = nil
			action("keep", id)
		end)
		local padlock = Icons.Model("IconLock", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 22), ZIndex = 2, Parent = lockFace })
		padlock.ImageTransparency = kept and 0 or 0.55
		lock:SetAttribute("Kept", kept == true)
		if kept or line.Most == 0 then
			picture.ImageTransparency = 0.5
		end
	end

	local function grid(short)
		return New("ScrollingFrame", { Name = "Cards", Position = UDim2.fromOffset(-4, -4), Size = UDim2.new(1, -RIGHT - 4, 1, short and -68 or 8), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 7, ScrollBarImageColor3 = Theme.Muted, Parent = body }, {
			New("UIGridLayout", { CellSize = UDim2.new(1 / 3, -11, 0, 80), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
			New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingRight = UDim.new(0, 10) }),
		})
	end

	function refresh()
		if not state or not info or not Motion.IsOpen(window) then
			return
		end
		local was = body:FindFirstChild("Cards")
		was = was and was.CanvasPosition
		for _, holder in ipairs({ body, side }) do
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
		Theme.Pill({ Name = "Coins", Parent = side }, { Icon = "Coin", Text = Theme.Number(state.Coins), TextSize = 24, Height = 44, Color = Theme.Coin })
		local buys, leaves = SellPanel.Lines(state, info)
		local most = {}
		for _, line in ipairs(buys) do
			most[line.Id] = not (state.Keep or {})[line.Id] and line.Most or 0
		end
		for id, count in pairs(marked) do
			marked[id] = (most[id] or 0) > 0 and math.min(count, most[id]) or nil
		end

		---------------------------------------------------------------- co kupuje
		local cards = grid(#leaves > 0)
		for index, line in ipairs(buys) do
			card(cards, line, index)
		end
		if was then
			cards.CanvasPosition = was
		end
		if #buys == 0 then
			Theme.Text({ Name = "Nothing", Text = "You have nothing I would buy right now.", TextSize = 18, Center = true, Position = UDim2.fromOffset(60, 180), Size = UDim2.new(1, -RIGHT - 140, 0, 40), Parent = body })
		end
		if #leaves > 0 then
			local row = New("Frame", { Name = "Leaves", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -RIGHT - 16, 0, 62), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, ClipsDescendants = true, Parent = body }, { Theme.Corner(10) })
			Theme.Text({ Text = "Does not\nbuy these", TextSize = 14, Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(84, 42), TextYAlignment = Enum.TextYAlignment.Center, Parent = row })
			for index, line in ipairs(leaves) do
				if index <= 12 then
					Icons.Item(line.Id, { Position = UDim2.fromOffset(104 + (index - 1) * 46, 11), Size = UDim2.fromOffset(40, 40), Parent = row }).ImageTransparency = 0.35
				end
			end
		end

		---------------------------------------------------------------- co je označené
		local panel = New("Frame", { Name = "Marked", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, RIGHT, 1, 0), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = body }, { Theme.Corner(12, true), Theme.Stroke(Theme.Track, 2, true) })
		Theme.Heading({ Text = "Marked for sale", TextSize = 19, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(190, 28), Parent = panel })
		local any = next(marked) ~= nil
		Theme.Button({ Name = "MarkAll", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 11), Size = UDim2.fromOffset(92, 32), Parent = panel }, Theme.Sets.Line, { Text = any and "Clear" or "Mark all", TextSize = 15, Radius = 8, Lip = 0 }, function()
			for id, count in pairs(any and {} or most) do
				marked[id] = count > 0 and count or nil
			end
			if any then
				marked = {}
			end
			refresh()
		end)
		local rows = New("ScrollingFrame", { Name = "Rows", Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -18, 1, -254), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = Theme.Muted, Parent = panel }, { Theme.List("Vertical", 6, "Left", "Top") })
		for index, line in ipairs(buys) do
			local count = marked[line.Id]
			if count then
				local row = New("Frame", { Name = line.Id, LayoutOrder = index, Size = UDim2.new(1, -8, 0, 62), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = rows }, { Theme.Corner(9) })
				Icons.Item(line.Id, { Position = UDim2.fromOffset(6, 11), Size = UDim2.fromOffset(40, 40), Parent = row })
				Theme.Label({ Text = Items.Get(line.Id).Name, TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(54, 5), Size = UDim2.new(1, -130, 0, 24), Parent = row })
				Theme.Label({ Name = "Value", Text = Theme.Number(math.floor(line.Price * count + 0.5)), TextSize = 16, TextColor3 = Theme.Coin, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 5), Size = UDim2.fromOffset(74, 24), Parent = row })
				BagView.Stepper(row, { Name = "Amount", Position = UDim2.fromOffset(54, 31), Size = UDim2.new(1, -64, 0, 26) }, count .. " of " .. line.Most, count, 0, line.Most, function(value)
					marked[line.Id] = value > 0 and value or nil
					refresh()
				end)
			end
		end
		if not any then
			Theme.Text({ Name = "Hint", Text = "Click the things you want to sell. The lock keeps a thing safe, it never gets sold.", TextSize = 16, Center = true, Position = UDim2.fromOffset(22, 110), Size = UDim2.new(1, -44, 0, 90), Parent = panel })
		end

		local function coins(picks)
			return math.floor(Sale.Of(state.Inventory, state.Quest, info.Kind, info.Zone, picks, state.Keep).Value * state.SellMultiplier + 0.5)
		end
		local picked, everything = any and coins(marked) or 0, Sale.Of(state.Inventory, state.Quest, info.Kind, info.Zone, nil, state.Keep)
		New("Frame", { BackgroundColor3 = Theme.Track, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -190), Size = UDim2.new(1, -32, 0, 2), Parent = panel })
		Theme.Label({ Text = "Together", TextSize = 18, TextColor3 = Theme.Muted, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -144), Size = UDim2.fromOffset(100, 38), Parent = panel })
		Theme.Pill({ Name = "Total", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -143), Parent = panel }, { Icon = "Coin", Text = Theme.Number(picked), TextSize = 24, Height = 40, Color = Theme.Coin })
		Theme.Button({ Name = "SellMarked", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -78), Size = UDim2.new(1, -32, 0, 54), Parent = panel }, any and Theme.Sets.Gold or Theme.Sets.Grey, { Text = "Sell marked", TextSize = 21, Radius = 12, Lip = 3 }, any and function()
			local list = marked
			marked = {}
			action("sell", { Kind = info.Kind, Zone = info.Zone, Items = list })
			refresh()
		end or nil)
		local all = everything.Count > 0
		Theme.Button({ Name = "SellAll", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16), Size = UDim2.new(1, -32, 0, 50), Parent = panel }, all and Theme.Sets.Line or Theme.Sets.Grey, { Text = all and "Sell everything for " .. Theme.Number(math.floor(everything.Value * state.SellMultiplier + 0.5)) or "Nothing to sell", TextSize = 17, Radius = 12, Lip = 0 }, all and function()
			marked = {}
			action("sell", { Kind = info.Kind, Zone = info.Zone })
		end or nil)
		-- Houby z jiných krajů tu stojí míň.
		if everything.Missed * state.SellMultiplier >= 1 then
			said.Text = "You would get " .. Theme.Number(math.floor(everything.Missed * state.SellMultiplier + 0.5)) .. " more from the traders where these grow."
			said.TextColor3 = Color3.fromRGB(255, 178, 92)
		end
	end

	local function position()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return root and root.Position
	end
	task.spawn(function()
		while true do
			task.wait(0.5)
			local now = window.Visible and from and position()
			if now and (now - from).Magnitude > WALK then
				close()
			end
		end
	end)

	local self = { Close = close }
	-- newInfo = { Kind = "Mushrooms" | "Goods" | "Fish", Zone }
	function self.Open(newInfo)
		info, marked, from = newInfo, {}, position()
		local name, icon, words = SellPanel.Buyer(info)
		window.Title.Text, said.Text, said.TextColor3 = name, words, Theme.Muted
		local old = window.Emblem
		local emblem = Icons.Model(icon, { Name = "Emblem", Position = old.Position, Size = old.Size, ZIndex = old.ZIndex, Parent = window })
		Icons.SpinOnHover(emblem, emblem)
		old:Destroy()
		if not Motion.IsOpen(window) then
			Motion.Open(window)
			onToggle("Sell")
		end
		refresh()
	end
	function self.Update(newState)
		state = newState
		refresh()
	end
	return self
end

return SellPanel
