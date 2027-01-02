-- Tutorial pro nové hráče. Začíná se s holýma rukama: hráč si vylosuje classu, u Brama si vyková zbraň, která k ní patří, a naučí se s ní bojovat.
-- U Nettie si ušije první batoh a pak teprve jde sbírat, prodávat a pro první úkol. Texty k souboji se řídí zbraní, kterou drží.
-- Krok se odškrtne sám, jakmile ho hráč udělá. Cíl ve světě označuje značka a šipka na kartě ukazuje směr.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local BossAttacks = require(Modules:WaitForChild("BossAttacks"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Progression = require(Modules:WaitForChild("Progression"))
local Sale = require(Modules:WaitForChild("Sale"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Guide = require(script.Parent:WaitForChild("Guide"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Tutorial = {}

local New = Theme.New
local v = Vector3.new
-- Jak se bojuje s čím: { text na počítači, text na dotyku }. Podle druhu zbraně v ruce.
local LESSONS = {
	Sword = { "Click to swing and wait for the little bar to fill. Full swings hurt, fast clicking only scratches.", "Tap Hit and wait for the little bar to fill. Full swings hurt, fast tapping only scratches." },
	Spear = { "Click to thrust and wait for the little bar to fill. You reach farther than anybody else.", "Tap Hit and wait for the little bar to fill. You reach farther than anybody else." },
	Daggers = { "Hold the left button and cut as fast as you can. Get close, daggers are short.", "Hold Hit and cut as fast as you can. Get close, daggers are short." },
	Hammer = { "Click for one huge blow. It costs a lot of energy, so pick the right moment.", "Tap Hit for one huge blow. It costs a lot of energy, so pick the right moment." },
	Bow = { "Hold the left button to draw your bow and let go. The longer you pull, the farther it flies.", "Hold Hit to draw your bow and let go. The longer you pull, the farther it flies." },
	Staff = { "Click to cast. Every shot takes mana, the blue arc next to you. It comes back by itself.", "Tap Hit to cast. Every shot takes mana, the blue arc next to you. It comes back by itself." },
	Fist = { "Click to punch. Dodge when something swings at you.", "Tap Hit to punch. Dodge when something swings at you." },
}
local WALK = 40 -- kolik studs má hráč ujít v prvním kroku
local PICKS = 3
local SEARCH = 170 -- jak daleko se hledá houba, na kterou ukázat
local ROOF = 1000 -- výš jsou jen vnitřky domů
local CHEER_SECONDS = 1.1
local END_SECONDS = 6

local function sellable(state)
	return Sale.Of(state.Inventory, state.Quest, "Mushrooms", nil, nil, nil, state.Hot).Count
end

local function doorOf(name)
	for _, building in ipairs(WorldMap.Buildings) do
		if building.Model == name then
			local yaw = math.rad(building.Yaw)
			return building.X + math.sin(yaw) * 9, building.Z + math.cos(yaw) * 9
		end
	end
	return 0, 0
end

local function flat(x, z, height)
	return v(x, WorldMap.Height(x, z) + (height or 8), z)
end

-- Nejbližší houba, na kterou hráč stačí. Když žádná poblíž není, ukáže se cesta do lesa.
local function nearestShroom(context)
	local best, bestDistance = nil, SEARCH
	for _, model in ipairs(CollectionService:GetTagged("Mushroom")) do
		local id, area = model:GetAttribute("MushroomId"), model:FindFirstChild("Area")
		local data = MushroomData[id]
		if area and data and not model:GetAttribute("Gone") and not BossAttacks.List[id] and (data.Level or 1) <= context.State.Level then
			local distance = (area.Position - context.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = area, distance
			end
		end
	end
	if best then
		return best.Position + v(0, best.Size.Y / 2 + 1.5, 0)
	end
	local path = WorldMap.Paths[#WorldMap.Paths] -- poslední cesta vede k Barkleymu
	return flat(WorldMap.PathPoint(path, 95))
end

-- Progress(context) vrací kolik je hotovo a kolik má být. Target = kam ukázat, Button = které tlačítko má poskakovat,
-- Go = kam dovést hráče šipkami po zemi.
Tutorial.Steps = {
	{
		Id = "Walk", Icon = "IconBoot", Title = "Take a walk",
		Text = "Move with W A S D and hold Shift to run.", Touch = "Move with your left thumb. Press Run to go faster.",
		Progress = function(context) return math.floor(context.Walked), WALK end,
	},
	{
		Id = "Class", Icon = "MoonSword", Title = "Find out who you are",
		Text = "Press B, open Class and roll it. Your class decides which weapon suits you best. Three rolls are free.",
		Touch = "Tap the bag button, open Class and roll it. Your class decides which weapon suits you best. Three rolls are free.",
		Button = "Bag",
		Progress = function(context) return (context.State.Class or "") ~= "" and 1 or 0, 1 end,
	},
	{
		Id = "Weapon", Icon = "FolkBram", Title = "Forge your first weapon",
		Text = "Bram the blacksmith has the metal ready. Talk to him and make the weapon of your class with your own hands.",
		Target = function() return flat(WorldMap.Keepers.Bram.X, WorldMap.Keepers.Bram.Z, 11) end, Label = "Bram",
		Progress = function(context) return Equipment.Worn(context.State, "Weapon") and 1 or 0, 1 end,
	},
	{
		Id = "Fight", Icon = "WoodSword", Title = "Learn to fight",
		Lesson = true, -- text i obrázek podle zbraně
		Progress = function(context)
			local kind = Equipment.Fighting(context.State)
			local goal = (kind == "Hammer" or kind == "Bow") and 2 or kind == "Daggers" and 6 or 3
			return math.min(goal, Fight.Counts.Swings) + math.min(1, Fight.Counts.Dodges), goal + 1
		end,
	},
	{
		Id = "Pack", Icon = "FolkNettie", Title = "Sew a backpack",
		Text = "Your pockets hold only " .. Progression.Pockets .. " things. Nettie gives you leather and thread, the rest is up to you.",
		Target = function() return flat(WorldMap.Nettie.X, WorldMap.Nettie.Z, 11) end, Label = "Nettie",
		Progress = function(context) return Equipment.Worn(context.State, "Pack") and 1 or 0, 1 end,
	},
	{
		Id = "Pick", Icon = "ShroomA", Title = "Pick " .. PICKS .. " mushrooms",
		Text = "Follow the marker and click a mushroom. Every kind has its own trick, so read the hint above it.",
		Touch = "Follow the marker and tap a mushroom. Every kind has its own trick, so read the hint above it.",
		Target = nearestShroom, Label = "Mushroom",
		Progress = function(context) return sellable(context.State), PICKS end,
	},
	{
		Id = "Bag", Icon = "IconPack", Title = "Open your backpack",
		Text = "Everything you find lands in your bag. Click Bag or press B to see what it is worth.", Touch = "Everything you find lands in your bag. Tap Bag to see what it is worth.",
		Button = "Bag",
		Progress = function(context) return context.Open == "PanelBag" and 1 or 0, 1 end,
	},
	{
		Id = "Sell", Icon = "Coin", Title = "Sell your mushrooms",
		Text = "Mr. Porcini buys mushrooms at his stand in the village. Walk up to him, press F and mark what you want to sell.", Touch = "Mr. Porcini buys mushrooms at his stand in the village. Walk up to him, tap the bubble and mark what you want to sell.",
		Target = function() return flat(WorldMap.Stands[1].X, WorldMap.Stands[1].Z, 13) end, Label = "Mr. Porcini",
		Progress = function(context) return context.Earned and 1 or 0, 1 end,
	},
	{
		Id = "Shop", Icon = "IconGlove", Title = "Visit the shop",
		Text = "Coins buy upgrades: extra pockets, faster boots, more luck. Go through the door with F and talk to Mabel.",
		Touch = "Coins buy upgrades: extra pockets, faster boots, more luck. Go through the door and talk to Mabel.",
		Target = function() local x, z = doorOf("Store") return flat(x, z, 9) end, Label = "Mabel's shop",
		Progress = function(context) return context.Open == "PanelShop" and 1 or 0, 1 end,
	},
	{
		Id = "Quest", Icon = "QuestMaster", Title = "Get your first quest",
		Text = "Barkley the old stump lives in the forest. Follow the arrows, talk to him and accept his quest.",
		Target = function() return flat(WorldMap.Givers.Forest.X, WorldMap.Givers.Forest.Z, 14) end, Label = "Barkley", Go = "Barkley",
		Progress = function(context) return context.State.Quest and 1 or 0, 1 end,
	},
	{
		Id = "Map", Icon = "ArrowSign", Title = "Look at the map",
		Text = "People and places you find are added to your map. Scroll to zoom, pick one and press Travel. Click Map or press M.", Touch = "People and places you find are added to your map. Pinch to zoom, pick one and press Travel. Tap Map.",
		Button = "Map",
		Progress = function(context) return context.Open == "PanelMap" and 1 or 0, 1 end,
	},
}

-- finish(jak) se zavolá na konci: "done", nebo "skip", když hráč tutorial zavře.
function Tutorial.Create(gui, finish)
	local touch = UserInputService.TouchEnabled
	local self = { Running = false }
	local context = { Walked = 0, State = nil, Position = nil, Open = nil, Earned = false }
	local index, busy, last, led = 0, false, nil, false
	local coins, carried = nil, nil
	local pulse = nil

	local card = Theme.Block({ Name = "Tutorial", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 132), Size = UDim2.fromOffset(640, 128), Visible = false, ZIndex = 8, Parent = gui }, Theme.Sets.Panel, 28, 8, 4)
	New("UIScale", { Name = "Scale", Parent = card })
	local picture = New("Frame", { Name = "Picture", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(104, 104), Parent = card })
	local title = Theme.Label({ Name = "Title", Text = "", TextSize = 25, Outline = 2, Position = UDim2.fromOffset(116, 10), Size = UDim2.fromOffset(330, 30), Parent = card })
	local text = Theme.Text({ Name = "Text", Text = "", TextSize = 16, TextColor3 = Theme.White, Position = UDim2.fromOffset(116, 42), Size = UDim2.fromOffset(430, 42), Parent = card })
	local bar, fill, count = Theme.Bar({ Name = "Count", Position = UDim2.fromOffset(116, 88), Size = UDim2.fromOffset(330, 22), Parent = card }, Theme.Sets.Green.Main, Theme.Sets.Green.Light, 15)
	local number = Theme.Label({ Name = "Number", Text = "", TextSize = 17, TextColor3 = Theme.Teal, Position = UDim2.fromOffset(458, 88), Size = UDim2.fromOffset(80, 22), Parent = card })
	Theme.Button({ Name = "Skip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(72, 34), Parent = card }, Theme.Sets.Grey, { Text = "Skip", TextSize = 16, Radius = 12, Lip = 4 }, function()
		self.Stop("skip")
	end)
	-- Kompas: šipka ze dvou ramen a násady, natáčí se k cíli.
	local compass = New("Frame", { Name = "Compass", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -48, 0, 80), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1, Visible = false, Parent = card })
	New("Frame", { Name = "Shaft", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.new(0, 9, 0.84, 0), BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Parent = compass }, { Theme.Corner(5) })
	for _, side in ipairs({ -1, 1 }) do
		New("Frame", { Name = "Arm", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * 8, 0.24, 0), Size = UDim2.fromOffset(9, 27), Rotation = side * -45, BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Parent = compass }, { Theme.Corner(5) })
	end

	-- Značka nad cílem ve světě.
	local anchor, marker, caption = nil, nil, nil
	local function buildMarker()
		anchor = Instance.new("Part")
		anchor.Name = "TutorialMarker"
		anchor.Size, anchor.Transparency, anchor.Anchored = v(0.2, 0.2, 0.2), 1, true
		anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
		anchor.Parent = workspace
		marker = New("BillboardGui", { Name = "Marker", Size = UDim2.fromOffset(240, 96), AlwaysOnTop = true, Adornee = anchor, Parent = anchor })
		local pill = Theme.Pill({ Name = "Pill", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Parent = marker }, { Text = "", TextSize = 20, Height = 38, Back = Theme.Sets.Gold.Main, Outline = 2.5, Border = true })
		caption = pill.Caption
		New("Frame", { Name = "Tip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 54), Size = UDim2.fromOffset(24, 24), Rotation = 45, BackgroundColor3 = Theme.Sets.Gold.Main, BorderSizePixel = 0, Parent = marker }, { Theme.Stroke(Theme.Ink, 2.5, true) })
	end

	local function clearPulse()
		if pulse then
			pulse:Destroy()
			pulse = nil
		end
	end

	-- Zlatý rámeček kolem tlačítka, na které má hráč kliknout.
	local function showButton(name)
		clearPulse()
		local hud = gui:FindFirstChild("Hud")
		local button = name and hud and hud:FindFirstChild(name)
		if button then
			pulse = New("Frame", { Name = "Pulse", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 14, 1, 14), ZIndex = 6, Parent = button }, { Theme.Corner(28), Theme.Stroke(Theme.Gold, 5, true) })
		end
	end

	local function show()
		local step = Tutorial.Steps[index]
		for _, child in ipairs(picture:GetChildren()) do
			child:Destroy()
		end
		local place, words = { Size = UDim2.fromScale(1, 1), Parent = picture }, touch and step.Touch or step.Text
		local weapon = step.Lesson and context.State and Equipment.Worn(context.State, "Weapon")
		if step.Lesson then
			local kind = context.State and Equipment.Fighting(context.State) or "Fist"
			words = LESSONS[kind][touch and 2 or 1] .. (touch and " Then dodge with Dash." or " Then dodge with left Ctrl.")
			Fight.Counts.Swings, Fight.Counts.Dodges = 0, 0
		end
		Icons.SpinAlways(weapon and Icons.Gear(weapon, place) or Icons.Model(step.Icon, place))
		title.Text, text.Text = step.Title, words
		number.Text = index .. " / " .. #Tutorial.Steps
		Theme.Paint(card, Theme.Sets.Panel)
		bar.Visible = true
		showButton(step.Button)
		led = false
		Motion.PopIn(card)
	end

	local function close()
		self.Running = false
		card.Visible = false
		clearPulse()
		if anchor then
			anchor:Destroy()
			anchor = nil
		end
	end

	function self.Stop(how)
		if not self.Running then
			return
		end
		if Guide.Target == "Barkley" then
			Guide.Stop()
		end
		close()
		finish(how)
	end

	local function advance()
		busy = true
		Sounds.Play("GuideDone")
		Theme.Paint(card, Theme.Sets.Green)
		title.Text = "Well done!"
		clearPulse()
		task.delay(CHEER_SECONDS, function()
			busy = false
			if not self.Running then
				return
			end
			index += 1
			if index <= #Tutorial.Steps then
				show()
				return
			end
			-- Rozloučení. Karta zmizí sama.
			busy = true
			title.Text, text.Text = "You are ready!", "Barkley always has work for you. Items on your bar can be used with keys 1 to 9. Have fun!"
			number.Text, bar.Visible, compass.Visible = "", false, false
			Theme.Paint(card, Theme.Sets.Panel)
			Sounds.Play("LevelUp")
			finish("done")
			task.delay(END_SECONDS, close)
		end)
	end

	local function openPanel()
		for _, name in ipairs({ "PanelBag", "PanelShop", "PanelMap" }) do
			local window = gui:FindFirstChild(name)
			if window and Motion.IsOpen(window) then
				return name
			end
		end
		return nil
	end

	-- Jeden krok kontroly. position = kde hráč stojí, look = kam se dívá kamera.
	function self.Tick(position, look)
		if not self.Running or not context.State or not position then
			return
		end
		if last then
			local moved = v(position.X - last.X, 0, position.Z - last.Z).Magnitude
			if moved < 20 then -- teleport dveřmi se nepočítá
				context.Walked += moved
			end
		end
		last, context.Position, context.Open = position, position, openPanel()
		if busy then
			if marker then
				marker.Enabled = false
			end
			return
		end
		local step = Tutorial.Steps[index]
		local done, goal = step.Progress(context)
		done = math.min(done, goal)
		count.Text = goal > 1 and done .. " / " .. goal or ""
		Theme.Fill(fill, done / goal)
		bar.Visible = goal > 1
		if done >= goal then
			advance()
			return
		end
		-- Šipky po zemi, až když hráč není uvnitř domu.
		if step.Go and not led and position.Y < ROOF then
			led = true
			Guide.Go(step.Go)
		end
		local target = step.Target and position.Y < ROOF and step.Target(context) or nil
		if target and not anchor then
			buildMarker()
		end
		if marker then
			marker.Enabled = target ~= nil
		end
		compass.Visible = target ~= nil
		if target then
			local distance = (target - position).Magnitude
			anchor.Position = target
			caption.Text = step.Label .. (distance > 12 and "  " .. math.floor(distance / 5 + 0.5) * 5 .. " m" or "")
			local ahead = v(target.X - position.X, 0, target.Z - position.Z)
			compass.Rotation = Tutorial.Bearing(look, ahead)
		end
	end

	function self.Update(state)
		local step = self.Running and Tutorial.Steps[index]
		-- Prodáno: mince přibyly a batoh se vyprázdnil.
		if coins and step and step.Id == "Sell" and state.Coins > coins and state.Count < carried then
			context.Earned = true
		end
		coins, carried = state.Coins, state.Count
		context.State = state
	end

	function self.Start()
		if self.Running then
			return
		end
		self.Running, busy, index = true, false, 1
		context.Walked, context.Earned, last = 0, false, nil
		Fight.Counts.Swings, Fight.Counts.Dodges = 0, 0
		card.Visible = true
		show()
		task.spawn(function()
			while self.Running do
				local character = Players.LocalPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				self.Tick(root and root.Position, workspace.CurrentCamera.CFrame.LookVector)
				if pulse then
					pulse.UIStroke.Transparency = 0.25 + math.sin(os.clock() * 6) * 0.25
				end
				task.wait(0.1)
			end
		end)
		-- Značka se mezi kontrolami plynule pohupuje.
		local connection
		connection = RunService.RenderStepped:Connect(function()
			if not self.Running then
				connection:Disconnect()
			elseif marker and anchor then
				marker.StudsOffsetWorldSpace = v(0, math.abs(math.sin(os.clock() * 3)) * 1.2, 0)
			end
		end)
	end

	return self
end

-- O kolik stupňů po směru hodin je cíl od pohledu kamery (0 = rovně, 90 = vpravo).
function Tutorial.Bearing(look, ahead)
	return math.deg(math.atan2(look.X * ahead.Z - look.Z * ahead.X, look.X * ahead.X + look.Z * ahead.Z))
end

return Tutorial
