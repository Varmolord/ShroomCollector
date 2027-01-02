-- Obrazovka při hře: dole kouzla a rychlé sloty se zkušenostmi, vedle nich efekty, kolem postavy oblouky života a energie,
-- vpravo dole mince a tlačítka oken, vpravo nahoře úkol. Levý horní roh patří chatu Robloxu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Items = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Items"))
local Backpacks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Backpacks"))
local EnemyData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("EnemyData"))
local Classes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Classes"))
local Auras = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Auras"))
local Equipment = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Equipment"))
local Stones = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Stones"))
local Tosses = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Tosses"))
local Hotbar = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Hotbar"))
local QuestGivers = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("QuestGivers"))
local Hand = require(script.Parent:WaitForChild("Hand"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Hud = {}

local New = Theme.New
-- { okno, ikona, klávesa }
local BUTTONS = {
	{ "Bag", "IconPack", "B" },
	{ "Jobs", "StonePickaxe", "K" },
	{ "Dex", "IconBook", "J" },
	{ "Map", "ArrowSign", "M" },
	{ "Premium", "Gem", "O" },
	{ "Party", "Party", "P" },
	{ "Settings", "IconGear" },
}
local DIGITS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
local SLOT, GAP = 48, 5
local WIDTH = Hotbar.Size * SLOT + (Hotbar.Size - 1) * GAP + 24 -- panel s rychlými sloty
local PANEL = 88
local SPELL = 62 -- místa na kouzla nad panelem
local BUTTON = 46
-- Oblouky života a energie kolem postavy.
local ARC = { Radius = 126, Spread = math.rad(43), Dots = 30, Thick = 11 }
local FOE_SECONDS, FOE_DISTANCE = 7, 90 -- jak dlouho a jak daleko se ukazuje nepřítel nahoře
-- Kolik mincí na obrazovce vyletí z jedné mince, měšce a pytle, a jakou část výdělku nesou.
local BURST = { Coin = 1, CoinPouch = 4, CoinSack = 7 }
local WEIGHT = { Coin = 1, CoinPouch = 10, CoinSack = 30 }

-- Oblouk z krátkých natočených dílků. out = o kolik je dál od postavy (mana vně energie). side = -1 vlevo, 1 vpravo. Vrací funkci, která ho naplní (0 až 1, odspodu), a jeho rámeček.
function Hud.Arc(parent, side, color, track, out)
	local ARC = { Radius = ARC.Radius + (out or 0), Spread = ARC.Spread * (out and 0.72 or 1), Dots = ARC.Dots, Thick = ARC.Thick }
	local holder = New("CanvasGroup", { Name = out and "Mana" or side < 0 and "Left" or "Right", BackgroundTransparency = 1, GroupTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = parent })
	local function ring(count, thick, shade, layer, inset, transparency)
		local list = {}
		for index = 1, count do
			local angle = ((index - 0.5) / count * 2 - 1) * ARC.Spread -- odspodu nahoru
			local length = ARC.Radius * ARC.Spread * 2 / count
			list[index] = New("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * math.cos(angle) * (ARC.Radius + inset), 0.5, -math.sin(angle) * (ARC.Radius + inset)), Size = UDim2.fromOffset(thick, length + 2), Rotation = -side * math.deg(angle), BackgroundColor3 = shade, BackgroundTransparency = transparency or 0, BorderSizePixel = 0, ZIndex = layer, Parent = holder })
		end
		return list
	end
	ring(14, ARC.Thick + 5, Theme.Ink, 1, 0)
	ring(14, ARC.Thick, track, 2, 0)
	local dots = ring(ARC.Dots, ARC.Thick, color, 3, 0)
	local shine = ring(ARC.Dots, 3, Color3.new(1, 1, 1), 4, 2.5, 0.72)
	for _, way in ipairs({ -1, 1 }) do
		New("Frame", { Name = "Cap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * math.cos(ARC.Spread) * ARC.Radius, 0.5, way * math.sin(ARC.Spread) * ARC.Radius), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = Color3.fromRGB(224, 183, 101), BorderSizePixel = 0, ZIndex = 5, Parent = holder }, { Theme.Corner(7), Theme.Stroke(Theme.Ink, 2, true) })
	end
	return function(share)
		for index, dot in ipairs(dots) do
			local part = math.clamp(share * ARC.Dots - index + 1, 0, 1)
			dot.BackgroundTransparency = 1 - part
			shine[index].BackgroundTransparency = 1 - part * 0.28
		end
	end, holder
end

-- Má být oblouk vidět? Každý zvlášť, a jen když není plný.
function Hud.Missing(value, most)
	return value < most - 0.5
end

function Hud.Create(gui, onButton, action)
	local touch = UserInputService.TouchEnabled
	---------------------------------------------------------------- dole uprostřed: kouzla, rychlé sloty a zkušenosti
	local bar = New("Frame", { Name = "Status", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(WIDTH, PANEL + SPELL + 10), BackgroundTransparency = 1, ZIndex = 2, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local board = Theme.Brassed({ Name = "Board", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(WIDTH, PANEL), BackgroundTransparency = 0.1, Parent = bar }, 12)
	-- Místa na kouzla. Schopnost classy si do prvního sedne sama (Ui/ClassFx).
	New("Frame", { Name = "Spells", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, SPELL), Parent = bar }, { Theme.List("Horizontal", 9, "Center", "Bottom") })

	local xpTrack = New("TextButton", { Name = "XP", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(12, PANEL - 23), Size = UDim2.fromOffset(WIDTH - 24, 14), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, ZIndex = 3, Parent = board }, { Theme.Corner(4) })
	local xpFill = New("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(80, 142, 184), BorderSizePixel = 0, Parent = xpTrack }, { Theme.Corner(4) })
	local level = Theme.Label({ Name = "Level", Text = "", TextSize = 13, Outline = 1.5, Center = true, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = xpTrack })
	local xpText, xpHover = { "", "" }, false
	local function showXp()
		level.Text = xpText[xpHover and 2 or 1]
	end
	xpTrack.MouseEnter:Connect(function()
		xpHover = true
		showXp()
	end)
	xpTrack.MouseLeave:Connect(function()
		xpHover = false
		showXp()
	end)

	---------------------------------------------------------------- oblouky kolem postavy
	local vitals = New("Frame", { Name = "Vitals", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 34), Size = UDim2.fromOffset(360, 250), BackgroundTransparency = 1, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local fillHealth, healthArc = Hud.Arc(vitals, -1, Color3.fromRGB(216, 67, 74), Color3.fromRGB(59, 21, 24))
	local fillEnergy, energyArc = Hud.Arc(vitals, 1, Color3.fromRGB(233, 174, 56), Color3.fromRGB(58, 44, 13))
	local fillMana, manaArc = Hud.Arc(vitals, 1, Color3.fromRGB(86, 142, 255), Color3.fromRGB(20, 32, 70), 21)
	local manaText = Theme.Label({ Name = "Mana", Text = "", TextSize = 19, TextColor3 = Color3.fromRGB(164, 200, 255), Outline = 2, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 156, 0.5, 0), Size = UDim2.fromOffset(60, 22), ZIndex = 6, Parent = manaArc })
	local healthText = Theme.Label({ Name = "Health", Text = "", TextSize = 21, Outline = 2, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.5, -184, 0, 14), Size = UDim2.fromOffset(84, 24), ZIndex = 6, Parent = healthArc })
	local energyText = Theme.Label({ Name = "Energy", Text = "", TextSize = 21, Outline = 2, Position = UDim2.new(0.5, 102, 0, 14), Size = UDim2.fromOffset(78, 24), ZIndex = 6, Parent = energyArc })

	---------------------------------------------------------------- rychlé sloty
	local hud = { QuestHidden = false, Spells = bar.Spells }
	local slots, layout, places, eatenAt = {}, {}, {}, 0

	local function useSlot(index)
		local item = layout[index]
		if not item or item.Count <= 0 then
			return
		end
		if item.Id == "Rod" or Stones.Kinds[item.Id] or Tosses.Kinds[item.Id] or item.Gear then
			action("hand", item.Id)
			hud.UpdateHand(Hand.Now)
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
		local button, face = Theme.Button({ Name = "Slot" .. index, Position = UDim2.fromOffset(12 + (index - 1) * (SLOT + GAP), SPELL + 10 + 11), Size = UDim2.fromOffset(SLOT, SLOT), ZIndex = 3, Parent = bar }, Theme.Sets.Slot, { Radius = 10, Lip = 0 }, function()
			useSlot(index)
		end)
		local picture = New("Frame", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), ZIndex = 2, Parent = face })
		local shade = New("Frame", { Name = "Shade", BackgroundColor3 = Color3.fromRGB(10, 18, 16), BackgroundTransparency = 0.4, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), Visible = false, ZIndex = 3, Parent = face }, { Theme.Corner(10) })
		local amount = Theme.Label({ Name = "Count", Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Outline = 2.5, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -1), Size = UDim2.fromOffset(44, 18), ZIndex = 4, Parent = face })
		if not touch then
			Theme.Label({ Name = "Key", Text = tostring(index), TextSize = 13, TextColor3 = Theme.Muted, Outline = 1.5, Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(14, 16), ZIndex = 4, Parent = face })
		end
		slots[index] = { Button = button, Face = face, Picture = picture, Shade = shade, Count = amount, Home = button.Position }
	end

	-- Obrázek a počet.
	local function showSlots(state)
		layout = Hotbar.Layout(state, places)
		for index, slot in ipairs(slots) do
			local item = layout[index]
			if item then
				item.Gear = Hotbar.Weapon(state, item.Id)
			end
			local look = item and (item.Gear and item.Id .. item.Gear.Base or item.Id == "Rod" and Equipment.Rod(state) and Equipment.Rod(state).Model or item.Id) or nil
			if slot.Look ~= look then
				slot.Look = look
				slot.Picture:ClearAllChildren()
				if look then
					local place = { Size = UDim2.fromScale(1, 1), Parent = slot.Picture }
					if item.Gear then
						Icons.SpinOnHover(slot.Button, Icons.Gear(item.Gear, place))
					elseif item.Id == "Rod" then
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
			slot.Count.Text = item and item.Id ~= "Rod" and not item.Gear and not (Hotbar.Tools[item.Id] and item.Count == 1) and tostring(item.Count) or ""
		end
	end

	local function showCooldowns()
		local eating = 1 - (os.clock() - eatenAt) / Hotbar.EatSeconds
		for index, slot in ipairs(slots) do
			local item, share = layout[index], 0
			if item and Hotbar.Tools[item.Id] then
				local ready = Players.LocalPlayer:GetAttribute("Wait" .. item.Id)
				share = ready and (ready - workspace:GetServerTimeNow()) / Hotbar.Tools[item.Id].Wait or 0
			elseif item and item.Id ~= "Rod" and item.Id ~= "Slime" and not item.Gear then
				share = eating
			end
			slot.Shade.Visible = share > 0.02
			slot.Shade.Size = UDim2.fromScale(1, math.clamp(share, 0, 1))
			local chosen = item ~= nil and item.Id == hud.Hand
			if slot.Chosen ~= chosen then
				slot.Chosen = chosen
				Theme.Paint(slot.Face, chosen and Theme.Sets.Chosen or Theme.Sets.Slot)
				slot.Button.Position = slot.Home - UDim2.fromOffset(0, chosen and 4 or 0)
			end
		end
	end
	-- Co má hráč v ruce, je v liště zlatě a o kousek výš.
	function hud.UpdateHand(id)
		hud.Hand = id
		showCooldowns()
	end

	---------------------------------------------------------------- vpravo dole: mince, místo v batohu a tlačítka oken
	-- Vlevo nahoře je chat Robloxu. Na dotyku musí dole zůstat místo pro palce, proto je tam sloupec vpravo nahoře.
	local across = #BUTTONS * BUTTON + (#BUTTONS - 1) * 7
	local column = New("Frame", {
		Name = "Hud",
		AnchorPoint = touch and Vector2.new(1, 0) or Vector2.new(1, 1),
		Position = touch and UDim2.new(1, -16, 0, 4) or UDim2.new(1, -22, 1, -14),
		Size = UDim2.fromOffset(across, BUTTON + 46),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { New("UIScale", { Name = "Scale" }) })
	local purse = Theme.Brassed({ Name = "Purse", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, touch and BUTTON + 8 or 0), Size = UDim2.fromOffset(232, 36), BackgroundTransparency = 0.1, Parent = column }, 9)
	local purseCoin = Icons.Model("Coin", { Position = UDim2.fromOffset(8, 3), Size = UDim2.fromOffset(30, 30), ZIndex = 3, Parent = purse })
	local coins = Theme.Label({ Name = "Coins", Text = "0", TextSize = 18, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(0, 80, 1, 0), ZIndex = 3, Parent = purse })
	local bagText = Theme.Label({ Name = "Pack", Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 110, 1, 0), ZIndex = 3, Parent = purse })
	local pursePlace = UDim2.new(1, -232, 0, touch and BUTTON + 8 or 0)

	local news, newsText = nil, nil
	local bagIcon, showPack = nil, nil -- obrázek batohu na tlačítku a jeho výměna
	for index, info in ipairs(BUTTONS) do
		local button, face = Theme.Button({ Name = info[1], Position = UDim2.fromOffset((index - 1) * (BUTTON + 7), touch and 0 or 46), Size = UDim2.fromOffset(BUTTON, BUTTON), Parent = column }, { Main = Theme.Base, Dark = Theme.Ink, Edge = Theme.Brass }, { Radius = 10, Lip = 0 }, function()
			onButton(info[1])
		end)
		local picture = nil
		local function draw(model)
			if picture then
				picture:Destroy()
			end
			picture = Icons.Model(model, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 1, 0.5, 2), Size = UDim2.fromOffset(36, 36), ZIndex = 2, Parent = face })
			Icons.SpinOnHover(button, picture)
			if info[1] == "Bag" then
				bagIcon = picture
			end
		end
		draw(info[2])
		if info[1] == "Bag" then
			showPack = draw
		end
		if not touch and info[3] then
			Theme.Label({ Name = "Key", Text = info[3], TextSize = 13, Outline = 1.5, Position = UDim2.fromOffset(4, 0), Size = UDim2.fromOffset(20, 16), ZIndex = 3, Parent = face })
		end
		if info[1] == "Dex" then
			news = New("Frame", { Name = "New", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Theme.Sets.Crimson.Main, BorderSizePixel = 0, Visible = false, ZIndex = 4, Parent = face }, { Theme.Corner(10, true), Theme.Stroke(Theme.Ink, 2, true) })
			newsText = Theme.Label({ Text = "", TextSize = 13, Center = true, Size = UDim2.fromScale(1, 1), Parent = news })
		end
	end

	-- Klávesy: okna, sloty 1 až 9 a G pro sliz.
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not gui.Enabled then
			return
		end
		for _, info in ipairs(BUTTONS) do
			if info[3] and input.KeyCode == Enum.KeyCode[info[3]] then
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
			action("hand", "Slime")
			hud.UpdateHand(Hand.Now)
		end
	end)

	-- Úkol vpravo pod minimapou.
	local onQuestToggle = nil
	local quest = Theme.Brassed({ Name = "Quest", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 250), Size = UDim2.fromOffset(236, 92), BackgroundTransparency = 0.1, Visible = false, Parent = gui }, 10)
	New("UIScale", { Name = "Scale", Parent = quest })
	local questTabIcon, questGiver = nil, nil
	local questTitle = Theme.Heading({ Name = "Giver", Text = "", TextSize = 15, TextColor3 = Theme.Coin, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(13, 8), Size = UDim2.new(1, -50, 0, 22), Parent = quest })
	local questIcon = New("Frame", { Name = "Target", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 36), Size = UDim2.fromOffset(30, 30), Parent = quest })
	local questName = Theme.Label({ Name = "Task", Text = "", TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(46, 38), Size = UDim2.new(1, -124, 0, 26), Parent = quest })
	local questCount = Theme.Label({ Name = "Count", Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -13, 0, 38), Size = UDim2.fromOffset(74, 26), Parent = quest })
	local questTrack = New("Frame", { Name = "Track", BackgroundColor3 = Theme.Track, BorderSizePixel = 0, Position = UDim2.new(0, 13, 1, -17), Size = UDim2.new(1, -26, 0, 6), Parent = quest }, { Theme.Corner(3) })
	local questFill = New("Frame", { Name = "Fill", BackgroundColor3 = Theme.Good, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = questTrack }, { Theme.Corner(3) })

	---------------------------------------------------------------- nepřítel, se kterým hráč bojuje
	local target_ = New("Frame", { Name = "Target", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(310, 58), BackgroundTransparency = 1, Visible = false, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local foeFace = Theme.Brassed({ Name = "Face", Size = UDim2.fromOffset(58, 58), BackgroundColor3 = Color3.fromRGB(66, 54, 46), ZIndex = 2, Parent = target_ }, 9)
	local foeBoard = Theme.Brassed({ Name = "Board", Position = UDim2.fromOffset(54, 4), Size = UDim2.fromOffset(256, 50), BackgroundTransparency = 0.1, Parent = target_ }, 9)
	local foeName = Theme.Heading({ Name = "Title", Text = "", TextSize = 15, Position = UDim2.fromOffset(14, 4), Size = UDim2.new(1, -90, 0, 21), Parent = foeBoard })
	local foeLevel = Theme.Label({ Name = "Level", Text = "", TextSize = 14, TextColor3 = Theme.Coin, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -11, 0, 4), Size = UDim2.fromOffset(80, 21), Parent = foeBoard })
	local _, foeFill, foeText = Theme.Bar({ Name = "HP", Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -23, 0, 18), Parent = foeBoard }, Color3.fromRGB(196, 58, 64), Color3.new(1, 1, 1), 12)
	local foeShown, foe, foeSeen = nil, nil, 0

	-- Hráč nepřítele právě zasáhl.
	function hud.Fighting(body)
		foe, foeSeen = body, os.clock()
		hud.Hurt = os.clock()
	end

	-- Zmizí, když nepřítel padne, uteče daleko nebo se na něj chvíli neútočí. Bossové mají vlastní pruh.
	function hud.TickTarget(position)
		local data = foe and EnemyData[foe.Name]
		local hp = foe and foe:GetAttribute("HP")
		if not data or data.Guardian or not foe.Parent or not hp or hp <= 0 or os.clock() - foeSeen > FOE_SECONDS or (foe.Position - position).Magnitude > FOE_DISTANCE then
			foe = nil
			hud.UpdateTarget(nil)
			return
		end
		hud.UpdateTarget({ Name = data.Name, Level = data.Level, Model = data.Model or foe.Name, HP = hp, MaxHP = foe:GetAttribute("MaxHP") or hp })
	end

	-- info = { Name, Level, Model, HP, MaxHP } nebo nil.
	function hud.UpdateTarget(info)
		target_.Visible = info ~= nil
		if not info then
			foeShown = nil
			return
		end
		if foeShown ~= info.Name then
			foeShown = info.Name
			if foeFace:FindFirstChild("Picture") then
				foeFace.Picture:Destroy()
			end
			local picture = Icons.Model(info.Model, { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = 3, Parent = foeFace })
			picture.Name = "Picture"
			foeName.Text, foeLevel.Text = info.Name, "Level " .. info.Level
		end
		foeText.Text = math.ceil(info.HP) .. " / " .. math.ceil(info.MaxHP)
		Theme.Fill(foeFill, info.HP / info.MaxHP)
	end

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
		local label = Theme.Label({ Name = "Gain", Text = text, TextSize = 28, TextColor3 = color, Outline = 3, Position = pursePlace + UDim2.fromOffset(40, touch and 34 or -30), Size = UDim2.fromOffset(200, 32), ZIndex = 9, Parent = column })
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
	Theme.Button({ Name = "Hide", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 7), Size = UDim2.fromOffset(28, 22), ZIndex = 4, Parent = quest }, Theme.Sets.Line, { Text = "-", TextSize = 17, Radius = 7, Lip = 0 }, function()
		onQuestToggle(true)
	end)
	local questTab, questTabFace = Theme.Button({ Name = "QuestTab", AnchorPoint = Vector2.new(1, 0), Position = quest.Position, Size = UDim2.fromOffset(66, 66), Visible = false, Parent = gui }, { Main = Theme.Base, Dark = Theme.Ink, Edge = Theme.Brass }, { Radius = 10, Lip = 0 }, function()
		onQuestToggle(false)
	end)
	New("UIScale", { Name = "Scale", Parent = questTab })
	-- Minimapa se na velkých obrazovkách zvětšuje, úkol proto musí pod ni i s jejím popiskem.
	function hud.PlaceQuest(scale)
		quest.Position = UDim2.new(1, -18, 0, 14 + math.ceil(218 * scale) + 12)
		questTab.Position = quest.Position
	end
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
		questTabIcon = Icons.Model(model, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(50, 50), Parent = questTabFace })
	end
	setGiver("Forest")
	local questMini = Theme.Label({ Name = "Count", Text = "", TextSize = 15, Outline = 2.5, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 20), ZIndex = 3, Parent = questTabFace })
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
		local class = Classes.Get(state.Class)
		xpText[1] = (class and class.Name .. "  ·  " or "") .. "Level " .. state.Level .. "  ·  " .. math.floor(math.clamp(state.XP / state.XPNeeded, 0, 1) * 100) .. "%"
		xpText[2] = Theme.Number(state.XP) .. " / " .. Theme.Number(state.XPNeeded) .. " XP"
		showXp()
		TweenService:Create(xpFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(math.clamp(state.XP / state.XPNeeded, 0, 1), 1) }):Play()

		-- Ikona batohu je ten, který má hráč na zádech.
		local wearing = (Backpacks.For(state) or {}).Model or "IconPack"
		if wearing ~= pack then
			pack = wearing
			showPack(pack)
		end

		local full = state.Count >= state.Capacity
		bagText.Text = "Bag " .. state.Count .. " / " .. state.Capacity
		bagText.TextColor3 = full and Theme.Sets.Red.Light or Theme.Muted
		if hud.Count and state.Count ~= hud.Count then
			Motion.Bump(bagIcon, state.Count > hud.Count and 0.3 or 0.15)
		end
		hud.Count = state.Count
		if hud.Level and state.Level > hud.Level then
			Motion.Bump(xpTrack, 0.12)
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
			questName.Size = UDim2.new(1, done and -60 or -124, 0, 26)
			questFill.Size = UDim2.fromScale(math.clamp(info.Progress / math.max(1, info.Goal), 0, 1), 1)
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

	local shownArcs = {}
	local function showArc(arc, value, most)
		local wanted = Hud.Missing(value, most)
		if wanted ~= (shownArcs[arc] == true) then
			shownArcs[arc] = wanted
			TweenService:Create(arc, TweenInfo.new(wanted and 0.15 or 0.8), { GroupTransparency = wanted and 0 or 1 }):Play()
		end
	end

	function hud.UpdateEnergy(energy, most)
		if hud.Energy ~= energy or hud.EnergyMost ~= most then
			hud.Energy, hud.EnergyMost = energy, most
			fillEnergy(energy / most)
			energyText.Text = tostring(math.floor(energy))
			energyText.TextColor3 = energy < 28 and Theme.Bad or Theme.White
		end
		showArc(energyArc, energy, most)
	end

	-- Mana. Vidět je, jen když hráč drží hůl. magic = drží ji.
	function hud.UpdateMana(mana, most, magic)
		if magic and (hud.Mana ~= mana or hud.ManaMost ~= most) then
			hud.Mana, hud.ManaMost = mana, most
			fillMana(mana / most)
			manaText.Text = tostring(math.floor(mana))
		end
		showArc(manaArc, magic and 0 or 1, 1)
	end

	-- Životy. Když jich je málo, číslo zčervená a poskakuje.
	function hud.UpdateHealth(health, most)
		local before = hud.Health
		hud.Health, hud.HealthMost, hud.Healthy = health, most, health >= most
		healthText.Text = tostring(math.ceil(health))
		local low = health <= most * 0.3
		healthText.TextColor3 = low and Theme.Bad or Theme.White
		if before ~= health then
			fillHealth(health / most)
		end
		if before and health < before - 1 then
			hud.Hurt = os.clock()
			Motion.Shake(healthText)
		elseif low and health > 0 then
			Motion.Bump(healthText, 0.25)
		end
		showArc(healthArc, health, most)
	end

	-- Schová nebo ukáže všechno, co kreslí hra při hraní (rozhovor potřebuje čistou obrazovku).
	function hud.Show(visible)
		bar.Visible, column.Visible, vitals.Visible = visible, visible, visible
	end
	-- Spodní lišta sjede pod okraj, když ji hráč nepotřebuje (řídí Ui/Focus), a zase vyjede.
	local barHome, columnHome = bar.Position, column.Position
	-- calm = v hospodě: z pravého sloupce zbyl jen váček s mincemi a ten zůstane u kraje.
	function hud.Tuck(away, calm)
		hud.Tucked = away
		local info = TweenInfo.new(away and 0.45 or 0.25, Enum.EasingStyle.Quad, away and Enum.EasingDirection.In or Enum.EasingDirection.Out)
		TweenService:Create(bar, info, { Position = barHome + UDim2.fromOffset(0, away and 260 or 0) }):Play()
		if not touch then
			TweenService:Create(column, info, { Position = columnHome + UDim2.fromOffset(0, calm and 46 or away and 200 or 0) }):Play()
		end
	end

	-- Výdrž v zimě a v horku, nad lištou vpravo. Ukáže se, jen když není plná.
	local comfort = New("Frame", { Name = "Comfort", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0, -16, 1, -116), Size = UDim2.fromOffset(190, 26), BackgroundTransparency = 1, Visible = false, Parent = bar })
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

	-- Co na hráče právě působí, vlevo vedle slotů. Špatné efekty jsou červené a první, dobré zelené. Po najetí myší (a chvíli po získání) popis.
	local effects = New("Frame", { Name = "Effects", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0, -16, 1, 0), Size = UDim2.fromOffset(330, 64), BackgroundTransparency = 1, Parent = bar }, { Theme.List("Horizontal", 9, "Right", "Bottom") })
	local about = Theme.Pill({ Name = "About", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0, -16, 1, -72), Visible = false, ZIndex = 5, Parent = bar }, { Text = "", TextSize = 15, Height = 30, Border = true })
	local chips = {} -- [id houby] = { Frame, Clock }
	-- Za bonus od ohně se dá jednou poděkovat tomu, kdo ho tam dal.
	local thankId = nil
	local thank = New("TextButton", { Name = "Thank", Text = "", AutoButtonColor = false, AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0, -16, 1, -108), Size = UDim2.fromOffset(0, 32), BackgroundColor3 = Theme.Sets.Gold.Main, BorderSizePixel = 0, Visible = false, ZIndex = 5, Parent = bar }, { Theme.Corner(9), Theme.Stroke(Theme.Ink, 2, true), Theme.List("Horizontal", 0, "Left", "Center"), New("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }), New("UIScale", { Name = "Scale" }) })
	local thankText = Theme.Label({ Name = "Caption", Text = "", TextSize = 15, TextColor3 = Theme.Ink, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), ZIndex = 5, Parent = thank })
	thank.Activated:Connect(function()
		if thankId then
			Sounds.Play("UiClick")
			action("thank", thankId)
			thank.Visible = false
		end
	end)
	-- text = atribut FireFrom ("FireStar,UserId;..."), find(UserId) = hráč. Ukáže se jen u bonusu, který ještě působí.
	function hud.UpdateThanks(text, find)
		local id, giver = nil, nil
		for boost, userId in (text or ""):gmatch("(%w+),(%d+)") do
			local player = chips[boost] and find(tonumber(userId))
			if player and (not id or boost == "FireStar") then
				id, giver = boost, player
			end
		end
		local key = id and id .. giver.UserId or nil
		thank.Position = UDim2.new(0, -16, 1, comfort.Visible and -150 or -108)
		if key ~= thank:GetAttribute("Key") then
			thank:SetAttribute("Key", key)
			thankId, thank.Visible = id, id ~= nil
			if id then
				thankText.Text = "Thank " .. giver.DisplayName .. " for the " .. Auras.StatusOf(id).Name:lower()
				Motion.PopIn(thank)
			end
		end
	end
	local aboutId, aboutUntil = nil, 0

	local function explain(effect, seconds)
		aboutId, aboutUntil = effect.Id, os.clock() + seconds
		about.Caption.Text = effect.Status.Name .. ": " .. effect.Status.Text
		about.Caption.TextColor3 = Auras.IsBad(effect.Status) and Theme.Sets.Crimson.Light or Theme.Sets.Green.Light
		about.Visible = true
	end

	local function createChip(effect)
		local bad = Auras.IsBad(effect.Status)
		local color = bad and Theme.Bad or Theme.Good
		local frame = New("TextButton", { Name = effect.Id, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(44, 64), BackgroundTransparency = 1, Parent = effects })
		local plate = New("Frame", { Name = "Plate", Size = UDim2.fromOffset(44, 44), BackgroundColor3 = bad and Color3.fromRGB(53, 26, 25) or Color3.fromRGB(26, 42, 34), BorderSizePixel = 0, Parent = frame }, { Theme.Corner(9), Theme.Stroke(color, 2.5, true) })
		local place = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(36, 36), ZIndex = 2, Parent = plate }
		if effect.Id:sub(1, 4) == "Fire" then
			Icons.Camp(effect.Id, place) -- bonus od ohně vypadá jako to, co ho dalo
		elseif effect.Id:sub(1, 4) == "Wish" then
			Icons.Model("Coin", place)
		elseif effect.Id:sub(1, 5) == "Drink" or effect.Id == "Cheers" then
			Icons.Model(effect.Id == "DrinkBerry" and "WineCup" or "BeerMug", place)
		elseif Items.IsMushroom(effect.Id) then
			Icons.Mushroom(effect.Id, place)
		else
			Icons.Item(effect.Id, place)
		end
		-- Plus nebo minus v rohu, aby se dobré a špatné poznalo i bez barev.
		local badge = New("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 3, Parent = plate }, { Theme.Corner(8), Theme.Stroke(Theme.Ink, 2, true) })
		for _, size in ipairs(bad and { { 8, 2.5 } } or { { 8, 2.5 }, { 2.5, 8 } }) do
			New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size[1], size[2]), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, ZIndex = 4, Parent = badge })
		end
		local clock = Theme.Label({ Name = "Left", Text = "", TextSize = 14, Outline = 2, Center = true, Position = UDim2.fromOffset(-4, 47), Size = UDim2.fromOffset(52, 17), Parent = frame })
		local chip = { Frame = frame, Clock = clock, Bad = bad }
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
		Motion.PopIn(plate)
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
			chip.Frame.LayoutOrder = (chip.Bad and 0 or 100) + index
			chip.Clock.Text = effect.Left < 100 and math.ceil(effect.Left) .. "s" or math.ceil(effect.Left / 60) .. "m"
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
