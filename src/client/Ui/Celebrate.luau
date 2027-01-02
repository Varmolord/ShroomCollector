-- Oslavy přes celou obrazovku: nový druh houby a nový level. Zavřou se tlačítkem, nebo samy.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Equipment"))
local Items = require(Modules:WaitForChild("Items"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Pets = require(Modules:WaitForChild("Pets"))
local Scrolls = require(Modules:WaitForChild("Scrolls"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Celebrate = {}

local New = Theme.New
local HEADLINES = { Mushrooms = "New mushroom!", Bosses = "First elite trophy!", Fruit = "New find!", Fish = "New fish!", Items = "What is this?", Meals = "New recipe cooked!", Materials = "New material!" }
local FOUND_SECONDS, LEVEL_SECONDS, ZONE_SECONDS = 5, 2.6, 12

function Celebrate.Create(gui, action)
	local queue, showing, dismiss = {}, false, nil

	-- Paprsky sahají za okraj obrazovky a pomalu se otáčejí.
	local backdrop = New("Frame", { Name = "Backdrop", Position = UDim2.fromOffset(0, -100), Size = UDim2.new(1, 0, 1, 200), BackgroundColor3 = Color3.fromRGB(12, 28, 26), BackgroundTransparency = 0.45, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, ZIndex = 30, Parent = gui })
	local rays = {}
	for index = 0, 5 do
		rays[index] = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.new(3, 0, 0, 150), Rotation = index * 30, BackgroundColor3 = Theme.Coin, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = backdrop })
	end
	RunService.Heartbeat:Connect(function()
		if backdrop.Visible then
			for index, ray in pairs(rays) do
				ray.Rotation = index * 30 + os.clock() * 8 % 180
			end
		end
	end)

	local function stage()
		return New("Frame", { Name = "Celebration", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(700, 640), BackgroundTransparency = 1, ZIndex = 31, Parent = gui }, {
			New("UIScale", { Name = "Scale", Scale = gui:GetAttribute("PanelScale") or 1 }),
		})
	end

	local function row(parent, y, height)
		return New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, height), Parent = parent }, { Theme.List("Horizontal", 14, "Center", "Center") })
	end

	local draw = {}

	function draw.Found(info)
		local data = Items.Get(info.Id)
		local set = Theme.Rarity[data.Rarity]
		local frame = stage()
		local card = Theme.Block({ Position = UDim2.fromOffset(100, 92), Size = UDim2.fromOffset(500, 372), Parent = frame }, set, 38, 12, 5)
		Icons.Item(info.Id, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(264, 264), Parent = card })
		Theme.Label({ Text = data.Name, TextSize = 38, Outline = 3.5, Center = true, Position = UDim2.fromOffset(0, 268), Size = UDim2.new(1, 0, 0, 44), Parent = card })
		Theme.Label({ Text = data.Rarity, TextSize = 23, Outline = 2.5, Center = true, Position = UDim2.fromOffset(0, 314), Size = UDim2.new(1, 0, 0, 28), Parent = card })
		local ribbon = Theme.Block({ Position = UDim2.fromOffset(40, 14), Size = UDim2.fromOffset(620, 82), ZIndex = 2, Parent = frame }, Theme.Sets.Red, 36, 9, 5)
		Theme.Label({ Text = HEADLINES[Items.Category(info.Id)], TextSize = 42, Outline = 3.5, Center = true, Size = UDim2.new(1, 0, 1, -8), Parent = ribbon })
		local rewards = row(frame, 484, 54)
		Theme.Pill({ LayoutOrder = 1, Parent = rewards }, { Icon = "Coin", Text = "+" .. Theme.Number(info.Coins), TextSize = 25, Height = 52, Color = Theme.Coin })
		Theme.Pill({ LayoutOrder = 2, Parent = rewards }, { Icon = "IconStar", Text = "+" .. Theme.Number(info.XP) .. " XP", TextSize = 25, Height = 52 })
		Theme.Button({ Name = "Nice", LayoutOrder = 1, Size = UDim2.fromOffset(200, 68), Parent = row(frame, 556, 70) }, Theme.Sets.Green, { Text = "Nice!", TextSize = 28, Radius = 20 }, dismiss)
		return frame, FOUND_SECONDS
	end

	-- Nový kus výbavy: rarita, staty a rovnou možnost si ho nasadit.
	function draw.Gear(info)
		local item = info.Item
		local set, rarity = GearView.Rarity(item)
		local frame = stage()
		local card = Theme.Block({ Name = "GearCard", Position = UDim2.fromOffset(130, 74), Size = UDim2.fromOffset(440, 430), Parent = frame }, set, 36, 12, 5)
		Icons.SpinAlways(Icons.Gear(item, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), Size = UDim2.fromOffset(176, 176), Parent = card }))
		Theme.Label({ Name = "Name", Text = Equipment.Name(item), TextSize = 29, Outline = 3, TextWrapped = true, Center = true, Position = UDim2.fromOffset(14, 208), Size = UDim2.new(1, -28, 0, 64), Parent = card })
		local plate = New("Frame", { Position = UDim2.fromOffset(34, 278), Size = UDim2.new(1, -68, 0, 16 + #item.Stats * 27), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = card }, { Theme.Corner(18) })
		GearView.Stats(plate, item, UDim2.fromOffset(18, 8), UDim2.new(1, -36, 0, 0), { Size = 19, Gap = 27 })
		local ribbon = Theme.Block({ Position = UDim2.fromOffset(100, 14), Size = UDim2.fromOffset(500, 74), ZIndex = 2, Parent = frame }, Theme.Sets.Red, 32, 9, 5)
		Theme.Label({ Text = rarity .. " find!", TextSize = 38, Outline = 3.5, Center = true, Size = UDim2.new(1, 0, 1, -8), Parent = ribbon })
		Theme.Button({ Name = "Nice", LayoutOrder = 1, Size = UDim2.fromOffset(200, 68), Parent = row(frame, 530, 70) }, Theme.Sets.Green, { Text = "Nice!", TextSize = 28, Radius = 20 }, dismiss)
		return frame, FOUND_SECONDS
	end

	-- Nalezený svitek nebo kniha. Přesná čísla závisí na výbavě, tak se ukáže jen co dává, co bere a kam patří.
	function draw.Scroll(info)
		local scroll = info.Scroll
		local spell = Scrolls.Get(scroll.Id)
		local frame = stage()
		local card = Theme.Block({ Name = "ScrollCard", Position = UDim2.fromOffset(130, 74), Size = UDim2.fromOffset(440, 430), Parent = frame }, Theme.Sets.Purple, 36, 12, 5)
		Icons.SpinAlways(Icons.Scroll(scroll, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), Size = UDim2.fromOffset(176, 176), Parent = card }))
		Theme.Label({ Name = "Name", Text = Scrolls.Name(scroll), TextSize = 29, Outline = 3, Center = true, TextColor3 = spell.Color:Lerp(Theme.White, 0.4), Position = UDim2.fromOffset(14, 210), Size = UDim2.new(1, -28, 0, 40), Parent = card })
		Theme.Label({ Name = "Fits", Text = "For " .. table.concat(spell.Kinds, ", "):lower(), TextSize = 18, Outline = 2, Center = true, Position = UDim2.fromOffset(14, 250), Size = UDim2.new(1, -28, 0, 24), Parent = card })
		local plate = New("Frame", { Position = UDim2.fromOffset(34, 284), Size = UDim2.new(1, -68, 0, 16 + #scroll.Gains * 30), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = card }, { Theme.Corner(18) })
		for index, gain in ipairs(scroll.Gains) do
			Theme.Label({ Name = "Gain" .. index, Text = (gain[2] < 0 and "Less " or "More ") .. Equipment.Stats[gain[1]].Name:lower(), TextSize = 20, Center = true, TextColor3 = gain[2] < 0 and Theme.Sets.Red.Light or Theme.Sets.Green.Light, Position = UDim2.fromOffset(14, 8 + (index - 1) * 30), Size = UDim2.new(1, -28, 0, 30), Parent = plate })
		end
		local ribbon = Theme.Block({ Position = UDim2.fromOffset(100, 14), Size = UDim2.fromOffset(500, 74), ZIndex = 2, Parent = frame }, Theme.Sets.Red, 32, 9, 5)
		Theme.Label({ Text = "You found magic!", TextSize = 38, Outline = 3.5, Center = true, Size = UDim2.new(1, 0, 1, -8), Parent = ribbon })
		Theme.Button({ Name = "Nice", LayoutOrder = 1, Size = UDim2.fromOffset(200, 68), Parent = row(frame, 530, 70) }, Theme.Sets.Green, { Text = "Nice!", TextSize = 28, Radius = 20 }, dismiss)
		return frame, FOUND_SECONDS
	end

	-- Z vejce se vylíhl pet.
	function draw.Pet(info)
		local pet = info.Pet
		local data = Pets.List[pet.Kind]
		local frame = stage()
		local card = Theme.Block({ Name = "PetCard", Position = UDim2.fromOffset(130, 74), Size = UDim2.fromOffset(440, 430), Parent = frame }, Theme.Rarity[Pets.RarityName(pet)], 36, 12, 5)
		Icons.SpinAlways(Icons.Pet(pet.Kind, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(230, 230), Parent = card }))
		Theme.Label({ Name = "Name", Text = Pets.Name(pet), TextSize = 33, Outline = 3, Center = true, Position = UDim2.fromOffset(14, 246), Size = UDim2.new(1, -28, 0, 40), Parent = card })
		Theme.Label({ Text = Pets.RarityName(pet), TextSize = 20, Outline = 2, Center = true, Position = UDim2.fromOffset(14, 286), Size = UDim2.new(1, -28, 0, 24), Parent = card })
		local plate = New("Frame", { Position = UDim2.fromOffset(34, 320), Size = UDim2.new(1, -68, 0, 74), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = card }, { Theme.Corner(18) })
		Theme.Text({ Text = data.Perk .. ".", TextSize = 18, TextColor3 = Theme.White, Center = true, Position = UDim2.fromOffset(14, 4), Size = UDim2.new(1, -28, 1, -8), Parent = plate })
		local ribbon = Theme.Block({ Position = UDim2.fromOffset(100, 14), Size = UDim2.fromOffset(500, 74), ZIndex = 2, Parent = frame }, Theme.Sets.Red, 32, 9, 5)
		Theme.Label({ Text = info.Tamed and "It trusts you!" or info.Bought and "Say hello!" or "Your egg hatched!", TextSize = 38, Outline = 3.5, Center = true, Size = UDim2.new(1, 0, 1, -8), Parent = ribbon })
		Theme.Button({ Name = "Nice", LayoutOrder = 1, Size = UDim2.fromOffset(200, 68), Parent = row(frame, 530, 70) }, Theme.Sets.Green, { Text = "Hello!", TextSize = 28, Radius = 20 }, dismiss)
		return frame, FOUND_SECONDS
	end

	function draw.Level(info)
		local frame = stage()
		Icons.Model("IconStar", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -8), Size = UDim2.fromOffset(370, 370), Parent = frame })
		Theme.Label({ Text = tostring(info.Level), TextSize = 118, Outline = 6, Center = true, Position = UDim2.fromOffset(0, 118), Size = UDim2.new(1, 0, 0, 130), ZIndex = 2, Parent = frame })
		Theme.Label({ Text = "Level up!", TextSize = 64, TextColor3 = Theme.Coin, Outline = 5, Center = true, Position = UDim2.fromOffset(0, 326), Size = UDim2.new(1, 0, 0, 76), ZIndex = 2, Parent = frame })
		local zone = info.Zone
		if not zone then
			return frame, LEVEL_SECONDS
		end
		local card = Theme.Block({ Position = UDim2.fromOffset(90, 424), Size = UDim2.fromOffset(520, 128), Parent = frame }, Theme.Sets.Panel, 28, 8, 4)
		local best = zone.Mushrooms[1].id
		local slot = Theme.Block({ Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(88, 88), Parent = card }, Theme.Rarity[MushroomData[best].Rarity], 22, 7)
		Icons.Mushroom(best, { Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(76, 76), Parent = slot })
		Theme.Label({ Text = "New zone unlocked", TextSize = 18, TextColor3 = Theme.Teal, Position = UDim2.fromOffset(126, 14), Size = UDim2.new(1, -140, 0, 24), Parent = card })
		Theme.Label({ Text = zone.Name, TextSize = 32, Position = UDim2.fromOffset(126, 38), Size = UDim2.new(1, -140, 0, 38), Parent = card })
		Theme.Label({ Text = "Mushrooms worth " .. zone.ValueMultiplier .. "x", TextSize = 19, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(126, 78), Size = UDim2.new(1, -140, 0, 24), Parent = card })
		local buttons = row(frame, 568, 70)
		Theme.Button({ Name = "Later", LayoutOrder = 1, Size = UDim2.fromOffset(180, 66), Parent = buttons }, Theme.Sets.Grey, { Text = "Later", TextSize = 26, Radius = 20 }, dismiss)
		Theme.Button({ Name = "Travel", LayoutOrder = 2, Size = UDim2.fromOffset(240, 66), Parent = buttons }, Theme.Sets.Green, { Text = "Show the way", TextSize = 28, Radius = 20 }, function()
			action("travel", zone.Id)
			dismiss()
		end)
		return frame, ZONE_SECONDS
	end

	local function run()
		if showing then
			return
		end
		showing = true
		task.spawn(function()
			while #queue > 0 do
				local info = table.remove(queue, 1)
				local done = false
				dismiss = function()
					done = true
				end
				local frame, seconds = draw[info.Kind](info)
				backdrop.Visible = true
				Sounds.Play(info.Kind == "Level" and "LevelUp" or "NewMushroom")
				local target = frame.Scale.Scale
				frame.Scale.Scale = target * 0.6
				TweenService:Create(frame.Scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = target }):Play()
				local waited = 0
				while not done and waited < seconds do
					waited += task.wait(0.1)
				end
				frame:Destroy()
				backdrop.Visible = false
			end
			showing = false
		end)
	end

	local level = nil
	return {
		Found = function(id, coins, xp)
			if Items.Get(id) then
				table.insert(queue, { Kind = "Found", Id = id, Coins = coins, XP = xp })
				run()
			end
		end,
		Pet = function(pet, how)
			if Pets.Valid(pet) then
				table.insert(queue, { Kind = "Pet", Pet = pet, Tamed = how and how.Tamed, Bought = how and how.Bought })
				run()
			end
		end,
		Scroll = function(scroll)
			if Scrolls.Valid(scroll) then
				table.insert(queue, { Kind = "Scroll", Scroll = scroll })
				run()
			end
		end,
		Gear = function(item)
			if Equipment.Valid(item) then
				table.insert(queue, { Kind = "Gear", Item = item })
				run()
			end
		end,
		-- Porovná level s minulým stavem a oslaví postup.
		Update = function(state)
			if level and state.Level > level then
				local opened = nil
				for _, zone in ipairs(WorldMap.Zones) do
					if zone.Level > level and zone.Level <= state.Level then
						opened = zone
					end
				end
				table.insert(queue, { Kind = "Level", Level = state.Level, Zone = opened })
				run()
			end
			level = state.Level
		end,
	}
end

return Celebrate
