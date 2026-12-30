-- Mince, tlačítka oken, level, batoh, úkol a sklenička slizu na obrazovce.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Items = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Items"))
local Backpacks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Backpacks"))
local Auras = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Auras"))
local QuestGivers = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("QuestGivers"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Hud = {}

local New = Theme.New
local BUTTONS = {
	{ "Bag", "Red", "IconPack", 76, -8 },
	{ "Shop", "Gold", "Stall", 88, -13 },
	{ "Dex", "Blue", "IconBook", 74, -9 },
	{ "Map", "Green", "ArrowSign", 88, -16 },
}
-- Kolik mincí na obrazovce vyletí z jedné mince, měšce a pytle, a jakou část výdělku nesou.
local BURST = { Coin = 1, CoinPouch = 4, CoinSack = 7 }
local WEIGHT = { Coin = 1, CoinPouch = 10, CoinSack = 30 }
local GOLD_LIGHT = Color3.fromRGB(255, 228, 138)

function Hud.Create(gui, onButton, action)
	local touch = UserInputService.TouchEnabled
	-- Na dotyku musí zůstat volné místo pro palce, proto je sloupec úplně nahoře.
	local column = New("Frame", {
		Name = "Hud",
		Position = touch and UDim2.fromOffset(16, 4) or UDim2.new(0, 20, 0.5, -200),
		Size = UDim2.fromOffset(236, 300),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { New("UIScale", { Name = "Scale" }) })

	local purse = New("Frame", { Name = "Purse", Position = UDim2.fromOffset(24, 4), Size = UDim2.fromOffset(208, 50), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = column }, {
		Theme.Corner(25),
		New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8) }, { Theme.Corner(21), Theme.Stroke(Theme.Track, 2.5, true) }),
	})
	local purseCoin = Icons.Model("Coin", { Position = UDim2.fromOffset(-26, -9), Size = UDim2.fromOffset(68, 68), ZIndex = 3, Parent = purse })
	local coins = Theme.Label({ Name = "Coins", Text = "0", TextSize = 30, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -56, 1, 0), ZIndex = 3, Parent = purse })

	local badge, badgeText = nil, nil
	for index, info in ipairs(BUTTONS) do
		local x, y = (index - 1) % 2 * 122, 76 + math.floor((index - 1) / 2) * 118
		local button, face = Theme.Button({ Name = info[1], Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(108, 104), Parent = column }, Theme.Sets[info[2]], { Radius = 22, Lip = 9 }, function()
			onButton(info[1])
		end)
		Icons.SpinOnHover(button, Icons.Model(info[3], { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, info[5]), Size = UDim2.fromOffset(info[4], info[4]), ZIndex = 2, Parent = face }))
		Theme.Label({ Text = info[1], TextSize = 24, Outline = 2.8, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -8), Size = UDim2.new(1, 0, 0, 28), ZIndex = 3, Parent = face })
		if info[1] == "Dex" then
			badge = New("Frame", { Name = "New", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = Theme.Sets.Crimson.Main, BorderSizePixel = 0, Visible = false, ZIndex = 4, Parent = face }, {
				Theme.Corner(15),
				Theme.Stroke(Theme.Ink, 3, true),
			})
			badgeText = Theme.Label({ Text = "", TextSize = 18, Center = true, Size = UDim2.fromScale(1, 1), Parent = badge })
		end
	end

	-- Hlasitost: vše, bez hudby, ticho.
	local soundButton
	soundButton = Theme.Button({ Name = "Sound", Position = UDim2.fromOffset(0, 312), Size = UDim2.fromOffset(108, 36), Parent = column }, Theme.Sets.Grey, { Text = Sounds.Modes[Sounds.Mode], TextSize = 16, Radius = 12, Lip = 4 }, function()
		soundButton:FindFirstChild("Caption", true).Text = Sounds.NextMode()
	end)

	-- Dole uprostřed: batoh a level.
	local width = touch and 440 or 580
	local bottom = New("Frame", { Name = "Status", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(width, 90), BackgroundTransparency = 1, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local bagBar, bagFill, bagText = Theme.Bar({ Name = "Bag", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(262, 34), Parent = bottom }, Theme.Red, Theme.Sets.Red.Light, 20)
	local bagIcon = Icons.Model("IconPack", { Position = UDim2.fromOffset(-28, -11), Size = UDim2.fromOffset(54, 54), ZIndex = 4, Parent = bagBar })
	local levelBar, levelFill, levelText = Theme.Bar({ Name = "Level", Position = UDim2.fromOffset(0, 44), Size = UDim2.fromOffset(width, 44), Parent = bottom }, Theme.Gold, GOLD_LIGHT, 21)
	local star = Icons.Model("IconStar", { Position = UDim2.fromOffset(-32, -27), Size = UDim2.fromOffset(94, 94), ZIndex = 4, Parent = levelBar })
	local level = Theme.Label({ Name = "Number", Text = "1", TextSize = 30, Outline = 3, Center = true, Position = UDim2.fromOffset(-32, 2), Size = UDim2.fromOffset(94, 42), ZIndex = 5, Parent = levelBar })

	-- Šnečí sliz: kolik skleniček zbývá, nebo jak dlouho ještě klouže.
	local slime, slimeFace = Theme.Button({ Name = "Slime", Position = UDim2.new(1, 20, 0, 6), Size = UDim2.fromOffset(82, 82), Visible = false, Parent = bottom }, Theme.Sets.Teal, { Radius = 22, Lip = 7 }, function()
		action("slime")
	end)
	local jar = Icons.Model("IconSlime", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -5), Size = UDim2.fromOffset(66, 66), Parent = slimeFace })
	Icons.SpinOnHover(slime, jar)
	local slimeText = Theme.Label({ Text = "", TextSize = 22, Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -6), Size = UDim2.fromOffset(70, 26), ZIndex = 3, Parent = slimeFace })
	if not touch then
		Theme.Label({ Text = "G", TextSize = 18, Outline = 2.5, Position = UDim2.fromOffset(9, 4), Size = UDim2.fromOffset(20, 22), ZIndex = 3, Parent = slimeFace })
		UserInputService.InputBegan:Connect(function(input, processed)
			if not processed and input.KeyCode == Enum.KeyCode.G and slime.Visible then
				action("slime")
			end
		end)
	end

	-- Úkol vpravo, pod seznamem hráčů.
	local onQuestToggle = nil
	local quest = New("Frame", {
		Name = "Quest",
		AnchorPoint = Vector2.new(1, 0),
		Position = touch and UDim2.new(1, -16, 0, 40) or UDim2.new(1, -20, 0.36, 0),
		Size = UDim2.fromOffset(268, 112),
		BackgroundColor3 = Theme.Ink,
		BorderSizePixel = 0,
		Visible = false,
		Parent = gui,
	}, {
		New("UIScale", { Name = "Scale" }),
		Theme.Corner(22),
		New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8) }, { Theme.Corner(18), Theme.Stroke(Theme.Track, 2.5, true) }),
	})
	local questFace, questTabIcon, questGiver = nil, nil, nil
	local questTitle = Theme.Label({ Text = "Barkley's quest", TextSize = 18, TextColor3 = Theme.Teal, Position = UDim2.fromOffset(72, 12), Size = UDim2.new(1, -80, 0, 24), ZIndex = 3, Parent = quest })
	local questIcon = New("Frame", { Name = "Target", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 48), Size = UDim2.fromOffset(52, 52), ZIndex = 3, Parent = quest })
	local questName = Theme.Label({ Name = "Task", Text = "", TextSize = 18, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(72, 44), Size = UDim2.new(1, -86, 0, 24), ZIndex = 3, Parent = quest })
	local questBar, questFill, questCount = Theme.Bar({ Position = UDim2.fromOffset(72, 72), Size = UDim2.new(1, -90, 0, 24), ZIndex = 3, Parent = quest }, Color3.fromRGB(53, 194, 176), Theme.Teal, 16)
	questBar.BackgroundColor3 = Theme.Track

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
		local label = Theme.Label({ Name = "Gain", Text = text, TextSize = 28, TextColor3 = color, Outline = 3, Position = UDim2.fromOffset(74, 56), Size = UDim2.fromOffset(200, 32), ZIndex = 9, Parent = column })
		TweenService:Create(label, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(74, 26), TextTransparency = 1 }):Play()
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
	Theme.Button({ Name = "Hide", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(32, 30), ZIndex = 4, Parent = quest }, Theme.Sets.Grey, { Text = "-", TextSize = 22, Radius = 10, Lip = 4 }, function()
		onQuestToggle(true)
	end)
	local questTab, questTabFace = Theme.Button({ Name = "QuestTab", AnchorPoint = Vector2.new(1, 0), Position = quest.Position, Size = UDim2.fromOffset(92, 92), Visible = false, Parent = gui }, Theme.Sets.Panel, { Radius = 24, Lip = 7 }, function()
		onQuestToggle(false)
	end)
	New("UIScale", { Name = "Scale", Parent = questTab })
	-- Obličej toho, od koho úkol je.
	local function setGiver(id)
		if id == questGiver then
			return
		end
		questGiver = id
		if questFace then
			questFace:Destroy()
			questTabIcon:Destroy()
		end
		local model = QuestGivers.Get(id).Model
		questFace = Icons.Model(model, { Position = UDim2.fromOffset(-32, -34), Size = UDim2.fromOffset(94, 94), ZIndex = 3, Parent = quest })
		questTabIcon = Icons.Model(model, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -12), Size = UDim2.fromOffset(76, 76), Parent = questTabFace })
	end
	setGiver("Forest")
	local questMini = Theme.Label({ Name = "Count", Text = "", TextSize = 18, Outline = 2.5, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -9), Size = UDim2.new(1, 0, 0, 22), ZIndex = 3, Parent = questTabFace })
	local function countDex(state)
		local count = 0
		for _ in pairs(state.Dex) do
			count += 1
		end
		return count
	end

	local hud = { QuestHidden = false }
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
		level.TextSize = state.Level >= 100 and 24 or 30
		levelText.Text = Theme.Number(state.XP) .. " / " .. Theme.Number(state.XPNeeded) .. " XP"
		Theme.Fill(levelFill, state.XP / state.XPNeeded)

		-- Ikona batohu je ten, který má hráč na zádech.
		local wearing = Backpacks.For(state.Upgrades or {}).Model
		if wearing ~= pack then
			pack = wearing
			local place = bagIcon.Position
			bagIcon:Destroy()
			bagIcon = Icons.Model(pack, { Position = place, Size = UDim2.fromOffset(54, 54), ZIndex = 4, Parent = bagBar })
		end

		local full = state.Count >= state.Capacity
		bagText.Text = full and "Backpack full" or (state.Count .. " / " .. state.Capacity)
		bagFill.BackgroundColor3 = full and Theme.Sets.Crimson.Main or Theme.Red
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
		badge.Visible = hud.Dex > seen
		badgeText.Text = tostring(hud.Dex - seen)

		hud.Slime = state.Slime or 0
		hud.UpdateSlime()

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
			Theme.Fill(questFill, info.Progress / info.Goal)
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

	-- Výdrž v zimě a v horku, nad batohem. Ukáže se, jen když není plná.
	local comfort = New("Frame", { Name = "Comfort", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -14), Size = UDim2.fromOffset(300, 34), BackgroundTransparency = 1, Visible = false, Parent = bottom })
	local comfortBar, comfortFill, comfortText = Theme.Bar({ Size = UDim2.fromScale(1, 1), Parent = comfort }, Theme.Sets.Blue.Main, Theme.Sets.Blue.Light, 17)
	local comfortIcons = {
		Cold = Icons.Model("MiniFlake", { Position = UDim2.fromOffset(-30, -11), Size = UDim2.fromOffset(56, 56), ZIndex = 4, Parent = comfortBar }),
		Heat = Icons.Model("MiniFlame", { Position = UDim2.fromOffset(-30, -13), Size = UDim2.fromOffset(56, 56), ZIndex = 4, Parent = comfortBar }),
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

	-- Efekty hub vpravo dole: obrázek houby, co dělá a ubíhající čas.
	local effects = New("Frame", { Name = "Effects", AnchorPoint = Vector2.new(1, 1), Position = touch and UDim2.new(1, -190, 1, -16) or UDim2.new(1, -20, 1, -112), Size = UDim2.fromOffset(264, 300), BackgroundTransparency = 1, Parent = gui }, {
		New("UIScale", { Name = "Scale" }),
		New("UIListLayout", { Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local chips = {} -- [id houby] = { Frame, Fill, Clock }

	local function createChip(effect)
		local bad = Auras.IsBad(effect.Status)
		local set = bad and Theme.Sets.Crimson or Theme.Sets.Teal
		local frame = New("Frame", { Name = effect.Id, Size = UDim2.fromOffset(256, 62), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = effects }, { Theme.Corner(20), Theme.Stroke(set.Main, 3, true) })
		Icons.Mushroom(effect.Id, { Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(54, 54), Parent = frame })
		Theme.Label({ Text = effect.Status.Name, TextSize = 18, TextColor3 = set.Light, Position = UDim2.fromOffset(62, 5), Size = UDim2.new(1, -112, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame })
		Theme.Label({ Text = effect.Status.Text, TextSize = 14, Position = UDim2.fromOffset(62, 25), Size = UDim2.new(1, -72, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame })
		local clock = Theme.Label({ Name = "Left", Text = "", TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -62, 0, 4), Size = UDim2.fromOffset(50, 22), Parent = frame })
		local track = New("Frame", { Name = "Track", Position = UDim2.new(0, 62, 1, -16), Size = UDim2.new(1, -74, 0, 8), BackgroundColor3 = Theme.Track, BorderSizePixel = 0, Parent = frame }, { Theme.Corner(4) })
		local fill = New("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = set.Main, BorderSizePixel = 0, Parent = track }, { Theme.Corner(4) })
		Motion.PopIn(frame)
		Sounds.Play(bad and "AuraBad" or "AuraGood")
		return { Frame = frame, Fill = fill, Clock = clock }
	end

	-- list = Auras.Effects(player), volá se několikrát za sekundu.
	function hud.UpdateEffects(list)
		local keep = {}
		for index, effect in ipairs(list) do
			keep[effect.Id] = true
			local chip = chips[effect.Id] or createChip(effect)
			chips[effect.Id] = chip
			chip.Frame.LayoutOrder = index
			chip.Fill.Size = UDim2.fromScale(math.clamp(effect.Left / effect.Total, 0, 1), 1)
			chip.Clock.Text = math.ceil(effect.Left) .. "s"
		end
		for id, chip in pairs(chips) do
			if not keep[id] then
				chip.Frame:Destroy()
				chips[id] = nil
			end
		end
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
		badge.Visible = false
	end

	function hud.UpdateSlime(secondsLeft)
		hud.SlimeLeft = secondsLeft or hud.SlimeLeft or 0
		slime.Visible = hud.Slime > 0 or hud.SlimeLeft > 0
		slimeText.Text = hud.SlimeLeft > 0 and (math.ceil(hud.SlimeLeft) .. "s") or ("x" .. hud.Slime)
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
