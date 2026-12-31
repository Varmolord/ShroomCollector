-- Obrazovka při hře: dřevěná lišta s životy, batohem, levelem a rychlými sloty, vedle ní tlačítka oken a mince.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Items = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Items"))
local Backpacks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Backpacks"))
local Auras = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Auras"))
local Equipment = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Equipment"))
local Hotbar = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Hotbar"))
local TraderGoods = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("TraderGoods"))
local QuestGivers = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("QuestGivers"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Hud = {}

local New = Theme.New
-- { okno, barva, ikona, klávesa }
local BUTTONS = {
	{ "Bag", "Red", "IconPack", "B" },
	{ "Character", "Purple", "ThornSword", "C" },
	{ "Jobs", "Wood", "StonePickaxe", "K" },
	{ "Dex", "Blue", "IconBook", "J" },
	{ "Map", "Green", "ArrowSign", "M" },
	{ "Settings", "Grey", "IconGear", "P" },
	{ "Premium", "Purple", "Gem", "O" },
	{ "Camp", "Gold", "MiniFlame", "N" },
}
local DIGITS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
local WIDTH, HEIGHT = 620, 120 -- dřevěná lišta
local SLOT, GAP = 57, 7
local BUTTON = 48
local BEADS = 22 -- z kolika dílků je kroužek odpočtu
-- Kolik mincí na obrazovce vyletí z jedné mince, měšce a pytle, a jakou část výdělku nesou.
local BURST = { Coin = 1, CoinPouch = 4, CoinSack = 7 }
local WEIGHT = { Coin = 1, CoinPouch = 10, CoinSack = 30 }

function Hud.Create(gui, onButton, action)
	local touch = UserInputService.TouchEnabled
	---------------------------------------------------------------- dřevěná lišta
	local bar = New("Frame", { Name = "Status", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(WIDTH, HEIGHT), BackgroundTransparency = 1, ZIndex = 2, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	-- Prkna sahají pod okraj obrazovky, takže spodní rohy nejsou vidět.
	local wood = Theme.Block({ Name = "Wood", Size = UDim2.fromOffset(WIDTH, HEIGHT + 40), Parent = bar }, Theme.Sets.Wood, 22, 8, 4)
	for x = 103, WIDTH - 50, 104 do
		New("Frame", { Name = "Gap", BackgroundColor3 = Theme.Sets.Wood.Dark, BackgroundTransparency = 0.35, BorderSizePixel = 0, Position = UDim2.fromOffset(x, 4), Size = UDim2.fromOffset(3, HEIGHT), Parent = wood })
	end
	Icons.Mushroom("Red", { Name = "LeftShroom", Position = UDim2.fromOffset(-28, -28), Size = UDim2.fromOffset(62, 66), Rotation = -13, ZIndex = 4, Parent = bar })
	Icons.Mushroom("Rainbow", { Name = "RightShroom", Position = UDim2.fromOffset(WIDTH - 32, -24), Size = UDim2.fromOffset(54, 60), Rotation = 12, ZIndex = 4, Parent = bar })

	local healthBar, healthFill, healthText = Theme.Bar({ Name = "Health", Position = UDim2.fromOffset(44, 7), Size = UDim2.fromOffset(222, 23), ZIndex = 3, Parent = bar }, Theme.Sets.Crimson.Main, Theme.Sets.Crimson.Light, 16)
	-- Energie na úskoky, blok a kouzla.
	local energyBar, energyFill = Theme.Bar({ Name = "Energy", Position = UDim2.fromOffset(58, 32), Size = UDim2.fromOffset(208, 11), ZIndex = 3, Parent = bar }, Theme.Sets.Gold.Main, Theme.Sets.Gold.Light, 1)
	local heart = Icons.Model("MiniHeart", { Position = UDim2.fromOffset(-16, -9), Size = UDim2.fromOffset(44, 44), ZIndex = 4, Parent = healthBar })
	local bagBar, bagFill, bagText = Theme.Bar({ Name = "Pack", Position = UDim2.fromOffset(WIDTH - 266, 12), Size = UDim2.fromOffset(222, 28), ZIndex = 3, Parent = bar }, Theme.Sets.Blue.Main, Theme.Sets.Blue.Light, 17)
	local PACK_PLACE = { Position = UDim2.new(1, -30, 0, -10), Size = UDim2.fromOffset(46, 46), ZIndex = 4 }
	local function packIcon(model)
		local properties = table.clone(PACK_PLACE)
		properties.Parent = bagBar
		return Icons.Model(model, properties)
	end
	local bagIcon = packIcon("IconPack")

	-- Level uprostřed nahoře, zkušenosti jako proužek podél spodního okraje. Přesné číslo se ukáže po najetí myší.
	local badge = New("TextButton", { Name = "Level", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -32), Size = UDim2.fromOffset(84, 84), ZIndex = 5, Parent = bar })
	local star = Icons.Model("IconStar", { Size = UDim2.fromScale(1, 1), Parent = badge })
	local level = Theme.Label({ Name = "Number", Text = "1", TextSize = 28, Outline = 3, Center = true, Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = badge })
	local xpTrack = New("Frame", { Name = "XP", Position = UDim2.fromOffset(0, HEIGHT - 9), Size = UDim2.fromOffset(WIDTH, 9), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, ZIndex = 3, Parent = bar })
	local xpFill = New("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Parent = xpTrack })
	local xpNote = Theme.Pill({ Name = "Note", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -4), Visible = false, Parent = badge }, { Text = "", TextSize = 17, Height = 32 })
	badge.MouseEnter:Connect(function()
		xpNote.Visible = true
	end)
	badge.MouseLeave:Connect(function()
		xpNote.Visible = false
	end)

	---------------------------------------------------------------- rychlé sloty
	local hud = { QuestHidden = false }
	local slots, layout, places, eatenAt = {}, {}, {}, 0

	local function useSlot(index)
		local item = layout[index]
		if not item or item.Count <= 0 then
			return
		end
		if item.Id == "Rod" then
			action("rod")
		elseif item.Id == "Slime" then
			action("slime")
		elseif Hotbar.Tools[item.Id] then
			action("useTool", item.Id)
		elseif os.clock() - eatenAt >= Hotbar.EatSeconds then
			local food = Hotbar.Food(item.Id)
			if not food.Heal or not hud.Healthy then
				eatenAt = os.clock()
			end
			action("eat", item.Id)
		end
	end

	for index = 1, Hotbar.Size do
		local button, face = Theme.Button({ Name = "Slot" .. index, Position = UDim2.fromOffset((WIDTH - Hotbar.Size * SLOT - (Hotbar.Size - 1) * GAP) / 2 + (index - 1) * (SLOT + GAP), 47), Size = UDim2.fromOffset(SLOT, SLOT), ZIndex = 3, Parent = bar }, Theme.Sets.Slot, { Radius = 12, Lip = 3 }, function()
			useSlot(index)
		end)
		local picture = New("Frame", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(46, 46), ZIndex = 2, Parent = face })
		local shade = New("Frame", { Name = "Shade", BackgroundColor3 = Color3.fromRGB(10, 18, 16), BackgroundTransparency = 0.4, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), Visible = false, ZIndex = 3, Parent = face }, { Theme.Corner(12) })
		local amount = Theme.Label({ Name = "Count", Text = "", TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, Outline = 2.5, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -5, 1, -2), Size = UDim2.fromOffset(46, 20), ZIndex = 4, Parent = face })
		if not touch then
			Theme.Label({ Name = "Key", Text = tostring(index), TextSize = 14, Outline = 2, Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(14, 16), ZIndex = 4, Parent = face })
		end
		slots[index] = { Button = button, Face = face, Picture = picture, Shade = shade, Count = amount, Home = button.Position }
	end

	-- Obrázek, počet a zvýraznění prutu, když se dá rybařit.
	local function showSlots(state)
		layout = Hotbar.Layout(state, places)
		for index, slot in ipairs(slots) do
			local item = layout[index]
			local look = item and (item.Id == "Rod" and Equipment.Rod(state) and Equipment.Rod(state).Model or item.Id) or nil
			if slot.Look ~= look then
				slot.Look = look
				slot.Picture:ClearAllChildren()
				if look then
					local place = { Size = UDim2.fromScale(1, 1), Parent = slot.Picture }
					if item.Id == "Rod" then
						Icons.SpinOnHover(slot.Button, Icons.Model(look, place))
					elseif item.Id == "Slime" then
						Icons.SpinOnHover(slot.Button, Icons.Model("IconSlime", place))
					else
						Icons.SpinOnHover(slot.Button, Icons.Item(item.Id, place))
					end
				end
			end
			for _, icon in ipairs(slot.Picture:GetChildren()) do
				icon.ImageTransparency = item.Count > 0 and 0 or 0.6
			end
			slot.Count.Text = item and item.Id ~= "Rod" and not (Hotbar.Tools[item.Id] and item.Count == 1) and tostring(item.Count) or ""
		end
	end

	local function showCooldowns()
		local eating = 1 - (os.clock() - eatenAt) / Hotbar.EatSeconds
		for index, slot in ipairs(slots) do
			local item, share = layout[index], 0
			if item and item.Id == "Slime" then
				share = (hud.SlimeLeft or 0) / TraderGoods.SlimeSeconds
			elseif item and Hotbar.Tools[item.Id] then
				local ready = Players.LocalPlayer:GetAttribute("Wait" .. item.Id)
				share = ready and (ready - workspace:GetServerTimeNow()) / Hotbar.Tools[item.Id].Wait or 0
			elseif item and item.Id ~= "Rod" then
				share = eating
			end
			slot.Shade.Visible = share > 0.02
			slot.Shade.Size = UDim2.fromScale(1, math.clamp(share, 0, 1))
			local chosen = item ~= nil and item.Id == "Rod" and hud.RodReady == true
			if slot.Chosen ~= chosen then
				slot.Chosen = chosen
				Theme.Paint(slot.Face, chosen and Theme.Sets.Chosen or Theme.Sets.Slot)
				slot.Button.Position = slot.Home - UDim2.fromOffset(0, chosen and 6 or 0)
			end
		end
	end
	function hud.UpdateRod(ready)
		hud.RodReady = ready
		showCooldowns()
	end

	---------------------------------------------------------------- tlačítka oken a mince
	-- Na dotyku musí dole zůstat místo pro palce, proto jsou tlačítka i mince vlevo nahoře.
	local column = New("Frame", {
		Name = "Hud",
		AnchorPoint = touch and Vector2.new(0, 0) or Vector2.new(0.5, 1),
		Position = touch and UDim2.fromOffset(16, 4) or UDim2.fromScale(0.5, 1),
		Size = touch and UDim2.fromOffset(408, 110) or UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { New("UIScale", { Name = "Scale" }) })

	local pursePlace = touch and UDim2.fromOffset(22, 4) or UDim2.fromOffset(WIDTH + 40, 14)
	local purse = New("Frame", { Name = "Purse", Position = pursePlace, Size = UDim2.fromOffset(142, 38), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = column }, { Theme.Corner(19) })
	local purseCoin = Icons.Model("Coin", { Position = UDim2.fromOffset(-20, -7), Size = UDim2.fromOffset(52, 52), ZIndex = 3, Parent = purse })
	local coins = Theme.Label({ Name = "Coins", Text = "0", TextSize = 23, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -44, 1, 0), ZIndex = 3, Parent = purse })

	local news, newsText = nil, nil
	local showPack = nil -- vymění batoh na tlačítku
	for index, info in ipairs(BUTTONS) do
		local place = UDim2.fromOffset((index - 1) * (BUTTON + 10), 54)
		if not touch then
			place = UDim2.fromOffset(index >= 6 and WIDTH + 18 + (index - 6) * (BUTTON + 9) or (index - 6) * (BUTTON + 9) - 9, HEIGHT - BUTTON - 16)
		end
		local button, face = Theme.Button({ Name = info[1], Position = place, Size = UDim2.fromOffset(BUTTON, BUTTON), Parent = column }, Theme.Sets[info[2]], { Radius = 13, Lip = 5 }, function()
			onButton(info[1])
		end)
		local picture = nil
		local function draw(model)
			if picture then
				picture:Destroy()
			end
			picture = Icons.Model(model, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(40, 40), ZIndex = 2, Parent = face })
			Icons.SpinOnHover(button, picture)
		end
		draw(info[3])
		if info[1] == "Bag" then
			showPack = draw
		end
		if not touch then
			Theme.Label({ Name = "Key", Text = info[4], TextSize = 15, Outline = 2.5, Center = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -9), Size = UDim2.fromOffset(30, 18), ZIndex = 3, Parent = face })
		end
		if info[1] == "Dex" then
			news = New("Frame", { Name = "New", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -3, 0, 2), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = Theme.Sets.Crimson.Main, BorderSizePixel = 0, Visible = false, ZIndex = 4, Parent = face }, {
				Theme.Corner(11),
				Theme.Stroke(Theme.Ink, 2.5, true),
			})
			newsText = Theme.Label({ Text = "", TextSize = 14, Center = true, Size = UDim2.fromScale(1, 1), Parent = news })
		end
	end

	-- Klávesy: okna, sloty 1 až 9 a G pro sliz.
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not gui.Enabled then
			return
		end
		for _, info in ipairs(BUTTONS) do
			if input.KeyCode == Enum.KeyCode[info[4]] then
				Sounds.Play("UiClick", Sounds.Vary(0.05))
				onButton(info[1])
				return
			end
		end
		if input.KeyCode == Enum.KeyCode.T then
			action("openPets") -- peti nemají na liště vlastní tlačítko
			return
		end
		for index, digit in ipairs(DIGITS) do
			if input.KeyCode == Enum.KeyCode[digit] or input.KeyCode == Enum.KeyCode["Keypad" .. digit] then
				if layout[index] then
					Motion.Bump(slots[index].Face, 0.12)
					Sounds.Play("UiClick", Sounds.Vary(0.05))
				end
				useSlot(index)
				return
			end
		end
		if input.KeyCode == Enum.KeyCode.G and hud.Slime and hud.Slime > 0 then
			action("slime")
		end
	end)

	-- Úkol vpravo, pod seznamem hráčů.
	local onQuestToggle = nil
	local quest = New("Frame", {
		Name = "Quest",
		AnchorPoint = Vector2.new(1, 0),
		Position = touch and UDim2.new(1, -16, 0, 40) or UDim2.new(1, -20, 0.36, 0),
		Size = UDim2.fromOffset(300, 54),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	}, { New("UIScale", { Name = "Scale" }) })
	-- Jen text s obrysem: od koho úkol je, co se má udělat a kolik už je hotovo.
	local questTabIcon, questGiver = nil, nil
	local right = { AnchorPoint = Vector2.new(1, 0), AutomaticSize = Enum.AutomaticSize.X, TextXAlignment = Enum.TextXAlignment.Right }
	local function questLabel(properties)
		for name, value in pairs(right) do
			properties[name] = value
		end
		return Theme.Label(properties)
	end
	local questTitle = questLabel({ Name = "Giver", Text = "", TextSize = 19, Outline = 2.5, TextColor3 = Theme.Teal, Position = UDim2.new(1, -36, 0, 0), Size = UDim2.fromOffset(0, 24), Parent = quest })
	local questRow = New("Frame", { Name = "Row", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 25), Size = UDim2.new(1, 0, 0, 28), Parent = quest }, { Theme.List("Horizontal", 7, "Right", "Center") })
	local questIcon = New("Frame", { Name = "Target", LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.fromOffset(30, 30), Parent = questRow })
	local questName = Theme.Label({ Name = "Task", LayoutOrder = 2, Text = "", TextSize = 20, Outline = 2.5, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 28), Parent = questRow })
	local questCount = Theme.Label({ Name = "Count", LayoutOrder = 3, Text = "", TextSize = 20, Outline = 2.5, TextColor3 = Theme.Coin, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 28), Parent = questRow })

	---------------------------------------------------------------- mince
	-- target = skutečný stav, wallet = co peněženka právě ukazuje. Při prodeji se čeká, až mince doletí.
	local overlay = New("Frame", { Name = "Flights", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = gui })
	local wallet = Instance.new("NumberValue")
	local target, started, sale = 0, false, nil
	wallet.Changed:Connect(function(value)
		coins.Text = Theme.Number(value + 0.5)
	end)
	local function count(value, seconds, style)
		TweenService:Create(wallet, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = value }):Play()
	end
	local function floatGain(text, color)
		local label = Theme.Label({ Name = "Gain", Text = text, TextSize = 28, TextColor3 = color, Outline = 3, Position = pursePlace + UDim2.fromOffset(38, touch and 34 or -30), Size = UDim2.fromOffset(200, 32), ZIndex = 9, Parent = column })
		TweenService:Create(label, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pursePlace + UDim2.fromOffset(38, touch and 54 or -58), TextTransparency = 1 }):Play()
		TweenService:Create(label.UIStroke, TweenInfo.new(1.3), { Transparency = 1 }):Play()
		task.delay(1.3, function()
			label:Destroy()
		end)
	end

	local function finishSale()
		if sale then
			floatGain("+" .. Theme.Number(sale.Coins), Theme.Coin)
			Motion.Bump(purseCoin, 0.45)
			sale = nil
			-- Zbytek se dotočí čím dál rychleji.
			TweenService:Create(wallet, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = target }):Play()
		end
	end

	local seen, questKey, questStage = nil, nil, nil

	-- Úkol jde schovat, zůstane po něm jen Barkleyho hlava s počítadlem. Kliknutím na ni se zase rozbalí.
	Theme.Button({ Name = "Hide", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(28, 24), ZIndex = 4, Parent = quest }, Theme.Sets.Grey, { Text = "-", TextSize = 18, Radius = 8, Lip = 3 }, function()
		onQuestToggle(true)
	end)
	local questTab, questTabFace = Theme.Button({ Name = "QuestTab", AnchorPoint = Vector2.new(1, 0), Position = quest.Position, Size = UDim2.fromOffset(74, 74), Visible = false, Parent = gui }, Theme.Sets.Panel, { Radius = 24, Lip = 7 }, function()
		onQuestToggle(false)
	end)
	New("UIScale", { Name = "Scale", Parent = questTab })
	-- Obličej toho, od koho úkol je.
	local function setGiver(id)
		if id == questGiver then
			return
		end
		questGiver = id
		if questTabIcon then
			questTabIcon:Destroy()
		end
		local model = QuestGivers.Get(id).Model
		questTabIcon = Icons.Model(model, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -10), Size = UDim2.fromOffset(62, 62), Parent = questTabFace })
	end
	setGiver("Forest")
	local questMini = Theme.Label({ Name = "Count", Text = "", TextSize = 15, Outline = 2.5, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -8), Size = UDim2.new(1, 0, 0, 20), ZIndex = 3, Parent = questTabFace })
	local function countDex(state)
		local count = 0
		for _ in pairs(state.Dex) do
			count += 1
		end
		return count
	end

	local pack = nil

	local function showQuest()
		quest.Visible = hud.HasQuest == true and not hud.QuestHidden
		questTab.Visible = hud.HasQuest == true and hud.QuestHidden
	end
	onQuestToggle = function(hidden)
		hud.QuestHidden = hidden
		showQuest()
		if hidden then
			Motion.PopIn(questTab)
		else
			Motion.PopIn(quest)
		end
	end

	function hud.Update(state)
		local change = state.Coins - target
		target = state.Coins
		if not started then
			started = true
			wallet.Value = target
			coins.Text = Theme.Number(target)
		elseif not sale and change ~= 0 then
			count(target, change < 0 and 0.35 or 0.6)
			if change < 0 then
				-- Nákup: peníze z peněženky ubudou a mince se zavrtí.
				floatGain("-" .. Theme.Number(-change), Theme.Sets.Red.Light)
				Motion.Shake(purseCoin)
			else
				Motion.Bump(purseCoin, 0.2)
			end
		end
		level.Text = tostring(state.Level)
		level.TextSize = state.Level >= 100 and 23 or 28
		xpNote.Caption.Text = Theme.Number(state.XP) .. " / " .. Theme.Number(state.XPNeeded) .. " XP"
		TweenService:Create(xpFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(math.clamp(state.XP / state.XPNeeded, 0, 1), 1) }):Play()

		-- Ikona batohu je ten, který má hráč na zádech.
		local wearing = Backpacks.For(state.Upgrades or {}).Model
		if wearing ~= pack then
			pack = wearing
			bagIcon:Destroy()
			bagIcon = packIcon(pack)
			showPack(pack)
		end

		local full = state.Count >= state.Capacity
		bagText.Text = full and "Bag full" or (state.Count .. " / " .. state.Capacity)
		bagFill.BackgroundColor3 = full and Theme.Sets.Red.Main or Theme.Sets.Blue.Main
		Theme.Fill(bagFill, state.Count / state.Capacity)
		if hud.Count and state.Count ~= hud.Count then
			Motion.Bump(bagIcon, state.Count > hud.Count and 0.3 or 0.15)
		end
		hud.Count = state.Count
		if hud.Level and state.Level > hud.Level then
			Motion.Bump(star, 0.6)
			Motion.Bump(level, 0.6)
		end
		hud.Level = state.Level

		hud.Dex = countDex(state)
		seen = seen or hud.Dex
		news.Visible = hud.Dex > seen
		newsText.Text = tostring(hud.Dex - seen)

		hud.Slime = state.Slime or 0
		showSlots(state)
		showCooldowns()

		local info = state.Quest
		hud.HasQuest = info ~= nil
		showQuest()
		if info then
			local done = info.Progress >= info.Goal
			local giver = QuestGivers.Get(info.Giver or "Forest")
			setGiver(info.Giver or "Forest")
			questTitle.Text = done and "Quest complete!" or giver.Name .. "'s quest"
			questName.Text = done and "Return to " .. giver.Name or Hud.QuestName(info)
			questCount.Text = Theme.Number(info.Progress) .. " / " .. Theme.Number(info.Goal)
			questCount.Visible = not done
			questMini.Text = done and "Done!" or questCount.Text
			-- Nový nebo splněný úkol se sám ukáže, i když ho má hráč schovaný.
			local stage = info.Kind .. tostring(info.Target) .. info.Goal .. tostring(done)
			if questStage and stage ~= questStage then
				hud.QuestHidden = false
				showQuest()
			end
			questStage = stage
			local key = info.Kind .. tostring(info.Target)
			if key ~= questKey then
				questKey = key
				questIcon:ClearAllChildren()
				Hud.QuestIcon(info, { Size = UDim2.fromScale(1, 1), Parent = questIcon })
			end
		end
	end

	function hud.UpdateEnergy(energy, most)
		if hud.Energy ~= energy then
			hud.Energy = energy
			Theme.Fill(energyFill, energy / most)
			energyFill.BackgroundTransparency = energy < 28 and 0.4 or 0
		end
	end

	-- Životy. Když jich je málo, srdce tepe.
	function hud.UpdateHealth(health, most)
		local before = hud.Health
		hud.Health, hud.Healthy = health, health >= most
		healthText.Text = math.ceil(health) .. " / " .. math.floor(most)
		if before ~= health then
			Theme.Fill(healthFill, health / most)
		end
		if before and health < before - 1 then
			Motion.Shake(healthBar)
		elseif before and health > before + 4 or health <= most * 0.3 and health > 0 then
			Motion.Bump(heart, 0.3)
		end
	end

	-- Výdrž v zimě a v horku, nad lištou vpravo. Ukáže se, jen když není plná.
	local comfort = New("Frame", { Name = "Comfort", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -36, 0, -12), Size = UDim2.fromOffset(200, 28), BackgroundTransparency = 1, Visible = false, Parent = bar })
	local comfortBar, comfortFill, comfortText = Theme.Bar({ Size = UDim2.fromScale(1, 1), Parent = comfort }, Theme.Sets.Blue.Main, Theme.Sets.Blue.Light, 15)
	local comfortIcons = {
		Cold = Icons.Model("MiniFlake", { Position = UDim2.fromOffset(-24, -9), Size = UDim2.fromOffset(46, 46), ZIndex = 4, Parent = comfortBar }),
		Heat = Icons.Model("MiniFlame", { Position = UDim2.fromOffset(-24, -11), Size = UDim2.fromOffset(46, 46), ZIndex = 4, Parent = comfortBar }),
	}
	local comfortWarned = false
	function hud.UpdateComfort(kind, value)
		comfort.Visible = kind ~= nil and value < 100
		if not comfort.Visible then
			comfortWarned = false
			return
		end
		local cold = kind == "Cold"
		comfortIcons.Cold.Visible, comfortIcons.Heat.Visible = cold, not cold
		local low = value <= 25
		comfortFill.BackgroundColor3 = low and Theme.Sets.Crimson.Main or cold and Theme.Sets.Blue.Main or Theme.Sets.Gold.Main
		comfortText.Text = value <= 0 and (cold and "Freezing!" or "Overheating!") or low and (cold and "Very cold" or "Very hot") or (cold and "Warmth" or "Coolness")
		Theme.Fill(comfortFill, value / 100)
		if low and not comfortWarned then
			comfortWarned = true
			Motion.Shake(comfort)
			Sounds.Play("AuraBad")
		end
	end

	-- Efekty hub nad lištou vlevo: kolečko s houbou, ze kterého ubývá, a po najetí myší (a chvíli po získání) popis.
	local effects = New("Frame", { Name = "Effects", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(42, -10), Size = UDim2.fromOffset(220, 48), BackgroundTransparency = 1, Parent = bar }, { Theme.List("Horizontal", 9, "Left", "Bottom") })
	local about = Theme.Pill({ Name = "About", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(42, -66), Visible = false, Parent = bar }, { Text = "", TextSize = 16, Height = 32 })
	local chips = {} -- [id houby] = { Frame, Beads, Clock }
	local aboutId, aboutUntil = nil, 0

	local function explain(effect, seconds)
		aboutId, aboutUntil = effect.Id, os.clock() + seconds
		about.Caption.Text = effect.Status.Name .. ": " .. effect.Status.Text
		about.Caption.TextColor3 = (Auras.IsBad(effect.Status) and Theme.Sets.Crimson or Theme.Sets.Teal).Light
		about.Visible = true
	end

	local function createChip(effect)
		local bad = Auras.IsBad(effect.Status)
		local set = bad and Theme.Sets.Crimson or Theme.Sets.Teal
		local frame = New("TextButton", { Name = effect.Id, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(46, 46), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = effects }, { Theme.Corner(23) })
		New("Frame", { Name = "Plate", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(35, 35), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = frame }, { Theme.Corner(18) })
		local beads = {}
		for index = 1, BEADS do
			local angle = (index - 0.5) / BEADS * math.pi * 2
			beads[index] = New("Frame", { Name = "Bead", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.sin(angle) * 20, 0.5, -math.cos(angle) * 20), Size = UDim2.fromOffset(6.5, 4), Rotation = math.deg(angle), BackgroundColor3 = set.Main, BorderSizePixel = 0, ZIndex = 2, Parent = frame })
		end
		local place = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(34, 34), ZIndex = 3, Parent = frame }
		if effect.Id:sub(1, 4) == "Fire" then
			Icons.Model("MiniFlame", place) -- bonus od ohně v tábořišti
		else
			Icons.Mushroom(effect.Id, place)
		end
		local clock = Theme.Label({ Name = "Left", Text = "", TextSize = 14, Outline = 2.5, Center = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -11), Size = UDim2.fromOffset(46, 16), ZIndex = 4, Parent = frame })
		local chip = { Frame = frame, Beads = beads, Clock = clock }
		frame.MouseEnter:Connect(function()
			explain(effect, math.huge)
		end)
		frame.MouseLeave:Connect(function()
			aboutUntil = 0
		end)
		frame.Activated:Connect(function()
			explain(effect, 4)
		end)
		explain(effect, 4)
		Motion.PopIn(frame)
		Sounds.Play(bad and "AuraBad" or "AuraGood")
		return chip
	end

	-- list = Auras.Effects(player), volá se několikrát za sekundu.
	function hud.UpdateEffects(list)
		local keep = {}
		for index, effect in ipairs(list) do
			keep[effect.Id] = true
			local chip = chips[effect.Id] or createChip(effect)
			chips[effect.Id] = chip
			chip.Frame.LayoutOrder = index
			local shown = math.ceil(effect.Left / effect.Total * BEADS)
			for number, bead in ipairs(chip.Beads) do
				bead.Visible = number <= shown
			end
			chip.Clock.Text = math.ceil(effect.Left) .. "s"
		end
		for id, chip in pairs(chips) do
			if not keep[id] then
				chip.Frame:Destroy()
				chips[id] = nil
			end
		end
		about.Visible = aboutId ~= nil and chips[aboutId] ~= nil and os.clock() < aboutUntil
	end

	-- Začal prodej: peněženka počká, až mince od obchodníka doletí.
	function hud.StartSale(plan, gained)
		local total = 0
		for _, item in ipairs(plan.Items) do
			total += WEIGHT[item.Kind]
		end
		sale = { Coins = gained, Total = total, Left = #plan.Items, Base = wallet.Value }
		sale.Shown = 0
		local current = sale
		task.delay(plan.Duration + 2.5, function()
			if sale == current then
				finishSale()
			end
		end)
	end

	-- Mince (nebo pytel) doletěla k postavě, dál pokračuje po obrazovce do peněženky.
	function hud.CoinArrived(kind, position)
		local current = sale
		if not current then
			return
		end
		local point, visible = workspace.CurrentCamera:WorldToScreenPoint(position)
		local from = visible and Vector2.new(point.X, point.Y) or overlay.AbsoluteSize / 2
		local burst = BURST[kind]
		for index = 1, burst do
			local icon = Icons.Model("Coin", { Size = UDim2.fromOffset(54, 54), ZIndex = 41 })
			Motion.Fly(overlay, icon, from + Vector2.new(math.random(-24, 24), math.random(-24, 24)), purseCoin, 0.55 + math.random() * 0.2, (index - 1) * 0.05, function()
				Motion.Bump(purseCoin, 0.22)
				Sounds.Play("CoinTick", 0.94 + math.min(0.35, current.Shown * 0.35))
				if sale ~= current then
					return
				end
				current.Shown += WEIGHT[kind] / burst / current.Total
				count(current.Base + current.Coins * math.min(1, current.Shown), 0.18)
				if index == burst then
					current.Left -= 1
					if current.Left <= 0 then
						finishSale()
					end
				end
			end)
		end
	end

	-- Sebraná houba nebo ovoce odletí do batohu.
	function hud.ItemCollected(id, position)
		local point, visible = workspace.CurrentCamera:WorldToScreenPoint(position)
		if visible and Icons.Exists(id) then
			Motion.Fly(overlay, Icons.Item(id, { Size = UDim2.fromOffset(70, 70), ZIndex = 41 }), Vector2.new(point.X, point.Y), bagIcon, 0.6, 0, function()
				Motion.Bump(bagIcon, 0.35)
			end)
		end
	end

	-- Hráč si ShroomDex prohlédl, odznak s novinkami zmizí.
	function hud.SeenDex()
		seen = hud.Dex or seen
		news.Visible = false
	end

	function hud.UpdateSlime(secondsLeft)
		hud.SlimeLeft = secondsLeft or hud.SlimeLeft or 0
		showCooldowns()
	end

	return hud
end

-- Krátký název úkolu, počet ukazuje pruh pod ním.
function Hud.QuestName(quest)
	if quest.Kind == "Collect" or quest.Kind == "Boss" then
		return Items.Get(quest.Target).Name
	elseif quest.Kind == "Enemy" then
		return quest.Target .. "s chased off"
	end
	return quest.Kind == "Earn" and "Coins from selling" or "Mushrooms found"
end

-- Obrázek k úkolu podle toho, co se má udělat.
function Hud.QuestIcon(quest, properties)
	if quest.Kind == "Collect" then
		return Icons.Item(quest.Target, properties)
	elseif quest.Kind == "Boss" then
		return Icons.Mushroom(quest.Target, properties)
	elseif quest.Kind == "Enemy" then
		return Icons.Model(quest.Target, properties)
	end
	return Icons.Model(quest.Kind == "Earn" and "CoinPouch" or "IconBook", properties)
end

return Hud
