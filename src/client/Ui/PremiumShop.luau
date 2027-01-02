-- Obchod za Robux: záložky, seznam zboží a náhled na vlastní postavě. U rollů a u Rare Hunter jsou přesné šance.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Classes = require(Modules:WaitForChild("Classes"))
local Looks = require(Modules:WaitForChild("Looks"))
local Pets = require(Modules:WaitForChild("Pets"))
local Premium = require(Modules:WaitForChild("Premium"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local HeroView = require(script.Parent:WaitForChild("HeroView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local PremiumShop = {}

local New = Theme.New
local prices = {} -- [id] = skutečná cena z Robloxu

function PremiumShop.Price(id)
	return prices[id] or Premium.Get(id).Price
end

-- Procenta tak, aby ani malá šance nevypadala jako nula.
function PremiumShop.Percent(value)
	return string.format(value >= 10 and "%.1f%%" or value >= 0.1 and "%.2f%%" or "%.3f%%", value)
end

local function loadPrices(done)
	for _, item in ipairs(Premium.List) do
		local number = Premium.Number(item.Id)
		if number and not prices[item.Id] then
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(number, item.Product and Enum.InfoType.Product or Enum.InfoType.GamePass)
			end)
			if ok and info and info.PriceInRobux then
				prices[item.Id] = info.PriceInRobux
			end
		end
	end
	done()
end

-- Co je na tlačítku pod zbožím: { text, barva, co udělá } podle toho, jestli ho hráč má a jestli jde koupit.
function PremiumShop.Offer(item, state, paidRolls, studio)
	if item.Random and not paidRolls then
		return "Not available for you", "Grey", nil
	elseif (state.Passes or {})[item.Id] then
		if item.Tab == "Trail" or item.Tab == "Aura" then
			local on = state.Looks[item.Tab] == item.Id
			return on and "Take off" or "Wear", on and "Grey" or "Green", "look"
		end
		return "Owned", "Grey", nil
	elseif not Premium.Number(item.Id) then
		return studio and "Try it (Studio)" or "Coming soon", studio and "Blue" or "Grey", studio and "testBuy" or nil
	end
	local price = PremiumShop.Price(item.Id)
	return price and Theme.Number(price) .. " Robux" or "Get it", "Green", "buy"
end

-- "2 days 5 h" do výměny nabídky.
function PremiumShop.Left(seconds)
	local hours = math.max(1, math.ceil(seconds / 3600))
	local days = hours // 24
	return days > 0 and days .. (days == 1 and " day " or " days ") .. hours % 24 .. " h" or hours .. " h"
end

function PremiumShop.Create(gui, action, onToggle)
	local player = Players.LocalPlayer
	local state, view = nil, { Tab = "Perks", Pick = "RARITY_BOOST" }
	local stage = nil -- otočná postava v náhledu
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "PremiumShop", Title = "Shop", Icon = "Gem", Set = Theme.Sets.Purple, Width = 1000, Height = 540 }, close)

	local function buy(item, what)
		if what == "buy" then
			local number = Premium.Number(item.Id)
			if item.Product then
				MarketplaceService:PromptProductPurchase(player, number)
			else
				MarketplaceService:PromptGamePassPurchase(player, number)
			end
		elseif what then
			action(what, item.Id)
		end
	end

	-- Řádky se šancemi. columns = nadpisy číselných sloupců.
	local function table_(parent, order, rows, columns, height)
		local frame = New("Frame", { Name = "Odds", LayoutOrder = order, Size = UDim2.new(1, 0, 0, (#rows + (columns and 1 or 0)) * height + 12), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = parent }, { Theme.Corner(16) })
		local function line(index, cells, colors)
			for place = 1, #cells do
				Theme.Label({ Name = "Cell" .. index .. "_" .. place, Text = cells[place], TextSize = 16, TextColor3 = colors[place], TextXAlignment = place == 1 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(place == 1 and 0 or 1, 0), Position = place == 1 and UDim2.fromOffset(16, 6 + index * height) or UDim2.new(1, -16 - (#cells - place) * 104, 0, 6 + index * height), Size = UDim2.new(0, place == 1 and 170 or 104, 0, height), Parent = frame })
			end
		end
		local first = 0
		if columns then
			line(0, columns, { Theme.Muted, Theme.Muted, Theme.Muted })
			first = 1
		end
		for index, row in ipairs(rows) do
			local set = Theme.Rarity[row.Rarity or row[1]]
			line(first + index - 1, row, { set and set.Light or Theme.White, Theme.White, Theme.Gold })
		end
	end

	-- Postava hráče a kolem ní vybraný vzhled.
	local function drawStage(parent, item)
		local block = Theme.Block({ Name = "Stage", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 248), Parent = parent }, Theme.Sets.Panel, 22, 7)
		local screen = New("ViewportFrame", { Name = "Screen", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -6), Ambient = Color3.fromRGB(180, 176, 196), LightColor = Color3.fromRGB(255, 240, 214), LightDirection = Vector3.new(0.5, -1, -0.7), Parent = block })
		local world = New("WorldModel", { Parent = screen })
		local camera = New("Camera", { FieldOfView = 40, CFrame = item.Rotates and CFrame.lookAt(Vector3.new(0, 1.6, -15.5), Vector3.new(0, 0.7, 0)) or CFrame.lookAt(Vector3.new(0, 1.2, -11), Vector3.new(0, 0, 0)), Parent = screen })
		screen.CurrentCamera = camera
		local character = player.Character
		local copy = character and character:FindFirstChild("HumanoidRootPart") and HeroView.Copy(character)
		if copy then
			copy:PivotTo(CFrame.new())
			copy.Parent = world
		end
		stage = { Item = item, Screen = screen, Copy = copy, Parts = {} }
		if item.Tab == "Aura" then
			stage.Parts = Looks.Build(item.Id, world)
		else
			local colors = Looks.Trails[item.Id]
			for index = 1, Looks.ArcCount do
				local share = index / Looks.ArcCount
				stage.Parts[index] = New("Part", { Size = Vector3.new(0.14, 1.7, 0.75), Color = colors[1]:Lerp(colors[2], 1 - share), Material = Enum.Material.Neon, Anchored = true, CanCollide = false, Transparency = 1, Parent = world })
			end
		end
	end

	local function tick()
		if not stage or not stage.Screen.Parent or not window.Visible then
			return
		end
		local t = os.clock()
		if stage.Copy then
			stage.Copy:PivotTo(CFrame.Angles(0, t * 0.6, 0))
		end
		if stage.Item.Tab == "Aura" then
			Looks.Move(stage.Item.Id, stage.Parts, Looks.Auras[stage.Item.Id].Turns and CFrame.Angles(0, t * 0.6, 0) or CFrame.new(), t)
		else
			for index, item in ipairs(stage.Parts) do
				local place, seen = Looks.Arc(index, t)
				item.CFrame, item.Transparency = place, 1 - seen * 0.85
			end
		end
	end
	RunService.RenderStepped:Connect(tick)

	local refresh
	local function drawDetail(item)
		local frame = New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(0, 440, 1, -58), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24), Theme.List("Vertical", 8, "Center"), Theme.Padding(16, 14) })
		local text = item.Text
		if item.Tab == "Trail" or item.Tab == "Aura" then
			drawStage(frame, item)
		elseif item.Rolls then
			local rows = {}
			for _, class in ipairs(Classes.List) do
				table.insert(rows, { class.Name, PremiumShop.Percent(class.Chance), Rarity = class.Rarity })
			end
			table_(frame, 1, rows, nil, 23)
			text = "Each roll gives you one of these classes. If you already have it, or keep your old one, you get a point of mastery instead, or " .. Classes.MasteryDust .. " magic dust when mastery is full"
		elseif item.Id == "PetRoll" then
			-- Všechny šance najednou: druhy ve dvou sloupcích a pod nimi rarity.
			local scroll = New("ScrollingFrame", { Name = "Chances", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 220), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, ScrollBarThickness = 7, ScrollBarImageColor3 = Theme.Muted, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = frame }, {
				Theme.Corner(16), Theme.Padding(12, 8), New("UIGridLayout", { CellSize = UDim2.new(0.5, -6, 0, 26), CellPadding = UDim2.fromOffset(10, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			local function chance(order, name, value, color)
				local row = New("Frame", { Name = name, LayoutOrder = order, BackgroundTransparency = 1, Parent = scroll })
				Theme.Label({ Text = name, TextSize = 15, TextColor3 = color, Size = UDim2.new(1, -56, 1, 0), Parent = row })
				Theme.Label({ Name = "Chance", Text = PremiumShop.Percent(value), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 56, 1, 0), Parent = row })
			end
			for index, rarity in ipairs(Pets.RarityOdds()) do
				chance(index, rarity[1], rarity[2], Theme.Rarity[rarity[1]].Light)
			end
			for index, entry in ipairs(Pets.Roll) do
				chance(10 + index, Pets.List[entry[1]].Name, entry[2], Pets.List[entry[1]].Group == "Fantasy" and Theme.Coin or Theme.White)
			end
		elseif item.Id == "RARITY_BOOST" then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local zone = root and root.Position.Y < 1000 and WorldMap.ZoneAt(root.Position.X, root.Position.Z) or WorldMap.Zones[1]
			local kinds, sizes = Premium.HunterOdds(zone.Mushrooms, state.Upgrades.Luck)
			local rows = {}
			for _, list in ipairs({ kinds, sizes }) do
				for _, row in ipairs(list) do
					table.insert(rows, { row[1], PremiumShop.Percent(row[2]), PremiumShop.Percent(row[3]) })
				end
			end
			table_(frame, 1, rows, { zone.Name, "Without", "With pass" }, 25)
			text = "Chances for every new mushroom that grows around you, with your upgrades"
		else
			local block = Theme.Block({ Name = "Picture", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 200), Parent = frame }, Theme.Sets[item.Tab == "Pet" and "Green" or "Gold"], 22, 7)
			local place = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(184, 184), Parent = block }
			Icons.SpinAlways(item.Pet and Icons.Pet(item.Pet, place) or Icons.Model(item.Icon, place))
		end
		Theme.Label({ Name = "Title", LayoutOrder = 2, Text = item.Name, TextSize = 24, Center = true, Size = UDim2.new(1, 0, 0, 28), Parent = frame })
		Theme.Text({ Name = "Text", LayoutOrder = 3, Text = text .. ".", TextSize = 15, TextColor3 = Theme.White, Center = true, Size = UDim2.new(1, 0, 0, item.Product and 70 or 40), Parent = frame })
		local caption, set, what = PremiumShop.Offer(item, state, player:GetAttribute("PaidRolls") == true, RunService:IsStudio())
		if item.Product and what == nil and caption:sub(1, 3) == "Not" then
			Theme.Text({ LayoutOrder = 4, Text = item.Rolls and "Buying rolls is not allowed in your region. You still get a free one every " .. Classes.RollEvery .. " levels." or "Random purchases are not allowed in your region. You can still hatch eggs and buy a pet you choose yourself.", TextSize = 15, TextColor3 = Theme.Gold, Center = true, Size = UDim2.new(1, 0, 0, 38), Parent = frame })
			return
		end
		Theme.Button({ Name = "Buy", LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 54), Parent = frame }, Theme.Sets[set], { Text = caption, TextSize = 23, Radius = 18, Lip = 6 }, what and function()
			buy(item, what)
		end or nil)
	end

	function refresh()
		if not state or not Motion.IsOpen(window) then
			return
		end
		stage = nil
		for _, holder in ipairs({ body, side }) do
			Theme.Clear(holder)
		end
		for index, tab in ipairs(Premium.Tabs) do
			local on = tab.Id == view.Tab
			Theme.Button({ Name = "Tab" .. tab.Id, Position = UDim2.new((index - 1) / #Premium.Tabs, 0, 0, 0), Size = UDim2.new(1 / #Premium.Tabs, -8, 0, 46), Parent = body }, on and Theme.Sets[tab.Set] or Theme.Sets.Card, { Text = tab.Name, TextSize = 16, Radius = 15, Lip = 5 }, function()
				view.Tab, view.Pick = tab.Id, Premium.In(tab.Id)[1].Id
				refresh()
			end)
		end
		local list = New("Frame", { Name = "List", Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, -454, 1, -58), BackgroundTransparency = 1, Parent = body }, { Theme.List("Vertical", 9) })
		-- Delší nabídka má nižší řádky, aby se vešla celá.
		local items, left = Premium.Offered(view.Tab, os.time(), state.Passes)
		local tall = #items > 7 and 44 or #items > 5 and 52 or left and 62 or 68
		for index, item in ipairs(items) do
			local chosen = item.Id == view.Pick
			local button, face = Theme.Button({ Name = item.Id, LayoutOrder = index, Size = UDim2.new(1, -4, 0, tall), Parent = list }, chosen and Theme.Sets.Chosen or Theme.Sets.Card, { Radius = 18, Lip = 5 }, function()
				view.Pick = item.Id
				refresh()
			end)
			local place = { Position = UDim2.fromOffset(12, 5), Size = UDim2.fromOffset(tall - 16, tall - 16), Parent = face }
			Icons.SpinOnHover(button, item.Pet and Icons.Pet(item.Pet, place) or Icons.Model(item.Icon, place))
			Theme.Label({ Text = item.Name, TextSize = 20, TextColor3 = chosen and Theme.Ink or Theme.White, Position = UDim2.fromOffset(78, 0), Size = UDim2.new(1, -220, 1, -4), Parent = face })
			local owned, price = (state.Passes or {})[item.Id], PremiumShop.Price(item.Id)
			Theme.Label({ Name = "Price", Text = owned and "Owned" or not Premium.Number(item.Id) and "Soon" or price and Theme.Number(price) .. " Robux" or "", TextSize = 17, TextColor3 = chosen and Theme.Sets.Gold.Dark or owned and Theme.Teal or Theme.Coin, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(0, 120, 1, -4), Parent = face })
		end
		if left then
			Theme.Label({ Name = "Rotation", LayoutOrder = 99, Text = "New auras in " .. PremiumShop.Left(left), TextSize = 15, TextColor3 = Theme.Coin, Center = true, Size = UDim2.new(1, -4, 0, 22), Parent = list })
		end
		drawDetail(Premium.Get(view.Pick))
	end

	local self = { Close = close, Tick = tick }
	function self.Open(tab)
		if tab then
			view.Tab, view.Pick = tab, Premium.In(tab)[1].Id
		end
		if Motion.IsOpen(window) then
			if tab then
				refresh()
			else
				close()
			end
			return
		end
		Motion.Open(window)
		refresh()
		onToggle("Premium")
		task.spawn(loadPrices, refresh)
	end
	function self.Update(newState)
		-- Sbírání mění stav pořád, okno se překreslí jen kvůli nákupům.
		local key = {}
		for id, owned in pairs(newState.Passes or {}) do
			table.insert(key, id .. tostring(owned))
		end
		table.sort(key)
		key = table.concat(key) .. newState.Looks.Trail .. newState.Looks.Aura
		state = newState
		if key ~= view.Key then
			view.Key = key
			refresh()
		end
	end
	return self
end

return PremiumShop
