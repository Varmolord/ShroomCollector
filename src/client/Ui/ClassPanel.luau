-- Okno classy: vlevo ta hráčova, uprostřed losování a to, co z něj padlo, vpravo přesné šance.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Classes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Classes"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local ClassPanel = {}

local New = Theme.New
local CELL, CELLS, STOP = 106, 34, 30 -- výška políčka, kolik jich na pásu je a na kterém se zastaví
local LEFT, MIDDLE, BOX = 360, 386, 318 -- kde začíná prostředek, jak je široký a jak vysoké je okénko s pásem
local SPIN = 4.2

-- Šance jako text, vždycky s tolika místy, kolik je potřeba.
function ClassPanel.Chance(value)
	return (value % 1 == 0 and "%d%%" or "%.1f%%"):format(value)
end

-- Co je na pásu: náhodné classy, na místě zastavení ta, která opravdu padla.
function ClassPanel.Strip(id, random)
	local strip = {}
	for index = 1, CELLS do
		strip[index] = index == STOP and id or Classes.Roll(random())
	end
	return strip
end

function ClassPanel.Create(gui, ask, onToggle, onMore)
	local state, spinning, result = nil, false, nil
	local before, strip = nil, nil -- co bylo vidět vlevo, když se losovalo, a poslední pás
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "Class", Title = "Class", Icon = "MoonSword", Set = Theme.Sets.Crimson, Width = 1090, Height = 580 }, close)

	-- Velká karta classy.
	local function card(id, place, note)
		local class = Classes.Get(id)
		local set = Theme.Rarity[class.Rarity]
		place.BackgroundColor3, place.BorderSizePixel, place.Parent = Theme.PanelDark, 0, body
		local frame = New("Frame", place, { Theme.Corner(24) })
		local picture = Theme.Block({ Name = "Picture", Position = UDim2.fromOffset(16, 16), Size = UDim2.new(1, -32, 0, 88), Parent = frame }, set, 20, 0)
		Icons.SpinAlways(Icons.Model(class.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(84, 84), Parent = picture }))
		Theme.Label({ Name = "ClassName", Text = class.Name, TextSize = 23, Outline = 1.5, Center = true, Position = UDim2.fromOffset(0, 104), Size = UDim2.new(1, 0, 0, 30), Parent = frame })
		Theme.Label({ Name = "Rarity", Text = class.Rarity .. (note and ", " .. note or ""), TextSize = 16, TextColor3 = set.Light, Center = true, Position = UDim2.fromOffset(0, 132), Size = UDim2.new(1, 0, 0, 20), Parent = frame })
		Theme.Text({ Name = "Perks", Text = class.Perks .. ".", TextSize = 14, TextColor3 = Theme.White, Center = true, Position = UDim2.fromOffset(14, 153), Size = UDim2.new(1, -28, 0, 42), Parent = frame })
		-- Tři kouzla pod sebou. Q dává zbraň, E a R se vybírají z karet.
		for index, key in ipairs(Classes.Keys) do
			local spell = id == state.Class and Classes.Spell(state, key) or nil
			local heading, text = "From your weapon", "Every weapon has its own spell"
			if key ~= "Q" and not spell then
				local names = {}
				for _, option in ipairs(class[key]) do
					table.insert(names, option.Name)
				end
				heading, text = "Level " .. Classes.Unlock(key) .. ": pick one", names[1] .. ", " .. names[2]:sub(1, 1):lower() .. names[2]:sub(2) .. " or " .. names[3]:sub(1, 1):lower() .. names[3]:sub(2)
			elseif spell then
				heading, text = spell.Name, spell.Text
			end
			local box = New("Frame", { Name = "Spell" .. key, Position = UDim2.fromOffset(14, 200 + (index - 1) * 56), Size = UDim2.new(1, -28, 0, 52), BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = frame }, { Theme.Corner(9) })
			local cap = New("Frame", { Name = "Cap", Position = UDim2.fromOffset(8, 12), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = index == 3 and Theme.Gold or Theme.White, BorderSizePixel = 0, Parent = box }, { Theme.Corner(7) })
			Theme.Label({ Text = key, TextSize = 18, TextColor3 = Theme.Ink, Center = true, Size = UDim2.fromScale(1, 1), Parent = cap })
			Theme.Label({ Name = "Title", Text = heading, TextSize = 15, TextColor3 = (spell or key == "Q") and Theme.Coin or Theme.Muted, Position = UDim2.fromOffset(44, 2), Size = UDim2.new(1, -92, 0, 18), Parent = box })
			if spell then
				Theme.Label({ Name = "Wait", Text = spell.Wait .. " s", TextSize = 14, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 2), Size = UDim2.fromOffset(44, 18), Parent = box })
			end
			Theme.Text({ Name = "About", Text = text .. ".", TextSize = 13, TextColor3 = Theme.White, Position = UDim2.fromOffset(44, 19), Size = UDim2.new(1, -52, 0, 31), Parent = box })
		end
		return frame
	end

	local refresh
	local function drawOdds()
		local list = New("Frame", { Name = "Odds", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 280, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24) })
		Theme.Label({ Text = "Chances", TextSize = 22, Center = true, Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 28), Parent = list })
		for index, class in ipairs(Classes.List) do
			local set = Theme.Rarity[class.Rarity]
			-- Během točení se tu nic nezvýrazní, prozradilo by to výsledek.
			local owned = not spinning and (state.Classes or {})[class.Id]
			local row = New("Frame", { Name = class.Id, Position = UDim2.fromOffset(12, 44 + (index - 1) * 36), Size = UDim2.new(1, -24, 0, 33), BackgroundColor3 = class.Id == state.Class and not spinning and Theme.Card or Theme.Ink, BorderSizePixel = 0, Parent = list }, { Theme.Corner(12) })
			Icons.Model(class.Icon, { Position = UDim2.fromOffset(6, 1), Size = UDim2.fromOffset(31, 31), Parent = row })
			Theme.Label({ Text = class.Name, TextSize = 16, TextColor3 = set.Light, Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -150, 1, 0), Parent = row })
			Theme.Label({ Name = "Mastery", Text = owned and owned > 0 and "+" .. owned or "", TextSize = 15, TextColor3 = Theme.Gold, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -72, 0, 0), Size = UDim2.new(0, 36, 1, 0), Parent = row })
			Theme.Label({ Name = "Chance", Text = ClassPanel.Chance(class.Chance), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 60, 1, 0), Parent = row })
		end
		Theme.Text({ Text = "A class you already have gives you mastery: +1.5% damage each, up to " .. Classes.MostMastery .. ". After that you get magic dust.", TextSize = 13, Center = true, Position = UDim2.fromOffset(16, 442), Size = UDim2.new(1, -32, 0, 56), Parent = list })
	end

	local function roll()
		if spinning then
			return
		end
		spinning, result = true, nil
		before = { Class = state.Class, Mastery = Classes.Mastery(state) }
		task.spawn(function()
			local answer = ask("rollClass")
			if type(answer) == "table" then
				result = answer
				strip = ClassPanel.Strip(answer.Id, math.random)
			else
				spinning = false
			end
			refresh()
		end)
	end

	local function rollButton()
		local can = not spinning and state.Rolls > 0 and state.Offer == ""
		Theme.Button({ Name = "More", Position = UDim2.fromOffset(LEFT + MIDDLE / 2 - 90, 372), Size = UDim2.fromOffset(180, 36), Parent = body }, Theme.Sets.Purple, { Text = "Get more rolls", TextSize = 16, Radius = 14, Lip = 4 }, function()
			onMore()
		end)
		local nextLevel = (Classes.LevelRolls(state.Level) + 1) * Classes.RollEvery
		Theme.Label({ Name = "Next", Text = "Next free roll at level " .. nextLevel, TextSize = 15, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(LEFT, 416), Size = UDim2.fromOffset(MIDDLE, 20), Parent = body })
		Theme.Button({ Name = "Roll", Position = UDim2.fromOffset(LEFT + MIDDLE / 2 - 130, 444), Size = UDim2.fromOffset(260, 60), Parent = body }, can and Theme.Sets.Green or Theme.Sets.Grey, { Text = spinning and "Rolling..." or state.Rolls > 0 and "Roll (" .. state.Rolls .. " left)" or "No rolls left", TextSize = 23, Radius = 20, Lip = 7 }, can and roll or nil)
	end

	-- Okénko s pásem. Roztočí se odshora dolů a zpomalí na classe, která padla.
	local function drawReel()
		local view = New("Frame", { Name = "Reel", Position = UDim2.fromOffset(LEFT, 0), Size = UDim2.fromOffset(MIDDLE, BOX), BackgroundColor3 = Theme.Ink, ClipsDescendants = true, BorderSizePixel = 0, Parent = body }, { Theme.Corner(12, true), Theme.Stroke(Theme.Brass, 2, true) })
		view:SetAttribute("Spin", spinning and result ~= nil)
		strip = strip or ClassPanel.Strip(Classes.Roll(math.random()), math.random)
		-- Pás jede dolů, vítězné políčko je proto nahoře.
		local belt = New("Frame", { Name = "Belt", BackgroundTransparency = 1, Size = UDim2.fromOffset(MIDDLE, CELL * CELLS), Parent = view })
		for index, id in ipairs(strip) do
			-- Když se netočí, stačí políčka, která jsou vidět.
			if spinning and result or math.abs(index - STOP) <= 2 then
				local class = Classes.Get(id)
				local cell = Theme.Block({ Name = "Cell" .. index, Position = UDim2.fromOffset(44, (CELLS - index) * CELL + 5), Size = UDim2.fromOffset(MIDDLE - 88, CELL - 10), Parent = belt }, Theme.Rarity[class.Rarity], 18, 0)
				Icons.Model(class.Icon, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(78, 78), Parent = cell })
				Theme.Label({ Text = class.Name, TextSize = 21, Outline = 2, Position = UDim2.new(0, 104, 0.5, -24), Size = UDim2.new(1, -110, 0, 26), Parent = cell })
				Theme.Label({ Text = class.Rarity, TextSize = 15, TextColor3 = Theme.Rarity[class.Rarity].Light, Position = UDim2.new(0, 104, 0.5, 2), Size = UDim2.new(1, -110, 0, 20), Parent = cell })
			end
		end
		local function at(index)
			return UDim2.fromOffset(0, BOX / 2 - (CELLS - index + 0.5) * CELL)
		end
		for _, side in ipairs({ 0, 1 }) do
			New("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(side, 0.5), Size = UDim2.fromOffset(34, 34), Rotation = 45, BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, ZIndex = 5, Parent = view }, { Theme.Corner(4), Theme.Stroke(Theme.Ink, 2, true) })
		end
		belt.Position = at(STOP)
		if not (spinning and result) then
			if not result then
				-- Ještě se nelosovalo: pás je jen naznačený.
				New("Frame", { Name = "Veil", BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.18, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = view }, { Theme.Corner(12, true) })
				Theme.Heading({ Name = "Question", Text = "Who are you going to be?", TextSize = 24, Center = true, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = view })
			end
			return
		end
		belt.Position = at(2)
		TweenService:Create(belt, TweenInfo.new(SPIN, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = at(STOP) }):Play()
		-- Cvakání, jak políčka ubíhají pod ryskou.
		task.spawn(function()
			local started, last = os.clock(), 0
			while os.clock() - started < SPIN and view.Parent do
				local cell = math.floor(belt.Position.Y.Offset / CELL)
				if cell ~= last then
					last = cell
					Sounds.Play("UiHover", 1.2)
				end
				task.wait()
			end
		end)
		local mine = result
		task.delay(SPIN + 0.5, function()
			if not spinning or result ~= mine then
				return -- okno se mezitím zavřelo a otevřelo, dotočil to jiný pás
			end
			spinning = false
			local rarity = Classes.Get(result.Id).Rarity
			Sounds.Play((rarity == "Common" or rarity == "Uncommon") and "QuestDone" or "NewMushroom")
			refresh()
		end)
	end

	-- Vlevo: classa hráče s jejím mistrovstvím. Během točení ta, kterou měl před losováním.
	local function drawMine()
		local id, mastery = state.Class, Classes.Mastery(state)
		if spinning and before then
			id, mastery = before.Class, before.Mastery
		end
		if id == "" then
			local place = New("Frame", { Name = "NoClass", Size = UDim2.fromOffset(340, 504), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24) })
			Theme.Heading({ Text = "No class yet", TextSize = 26, Center = true, Position = UDim2.fromOffset(0, 120), Size = UDim2.new(1, 0, 0, 36), Parent = place })
			Theme.Text({ Text = "Your class makes some weapons stronger and every 20 levels you choose a new spell for it. You can still use every weapon. The first " .. Classes.FreeRolls .. " rolls are free.", TextSize = 18, Center = true, Position = UDim2.fromOffset(28, 168), Size = UDim2.new(1, -56, 0, 130), Parent = place })
			return
		end
		card(id, { Name = "Mine", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(340, 504) }, state.Offer ~= "" and not spinning and "you are this now" or "mastery " .. mastery .. " / " .. Classes.MostMastery)
		local _, fill = Theme.Bar({ Name = "Mastery", Position = UDim2.fromOffset(28, 388), Size = UDim2.fromOffset(284, 18), Parent = body }, Theme.Gold, Theme.Sets.Gold.Light, 1)
		Theme.Fill(fill, mastery / Classes.MostMastery)
		Theme.Label({ Text = string.format("+%.1f%% damage from mastery", mastery * Classes.MasteryStep * 100), TextSize = 16, TextColor3 = Theme.Teal, Center = true, Position = UDim2.fromOffset(0, 412), Size = UDim2.fromOffset(340, 22), Parent = body })
		if not spinning and state.Offer == "" and (state.SecondClass or "") ~= "" and (state.Passes or {}).SecondClass then
			Theme.Button({ Name = "Swap", Position = UDim2.fromOffset(28, 440), Size = UDim2.fromOffset(284, 38), Parent = body }, Theme.Sets.Blue, { Text = "Switch to " .. Classes.Get(state.SecondClass).Name, TextSize = 16, Radius = 14, Lip = 4 }, function()
				task.spawn(ask, "swapClass")
			end)
			Theme.Label({ Text = "Only in the village", TextSize = 13, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(28, 481), Size = UDim2.fromOffset(284, 18), Parent = body })
		end
	end

	-- Uprostřed, když padla jiná classa: její karta a rozhodnutí. Porovnat se dá s tou vlevo.
	local function drawChoice()
		card(state.Offer, { Name = "TakeCard", Position = UDim2.fromOffset(LEFT, 0), Size = UDim2.fromOffset(MIDDLE, 376) }, "you rolled this")
		for index, info in ipairs({ { "Keep", state.Class, Theme.Sets.Grey, false }, { "Take", state.Offer, Theme.Sets.Green, true } }) do
			Theme.Button({ Name = info[1], Position = UDim2.fromOffset(LEFT + (index - 1) * 197, 388), Size = UDim2.fromOffset(189, 54), Parent = body }, info[3], { Text = info[1] .. " " .. Classes.Get(info[2]).Name, TextSize = 17, Radius = 18, Lip = 6 }, function()
				result = nil
				task.spawn(ask, "chooseClass", info[4])
			end)
		end
		if (state.Passes or {}).SecondClass then
			Theme.Button({ Name = "Second", Position = UDim2.fromOffset(LEFT, 454), Size = UDim2.fromOffset(MIDDLE, 40), Parent = body }, Theme.Sets.Blue, { Text = "Take it as your second class", TextSize = 17, Radius = 13, Lip = 4 }, function()
				result = nil
				task.spawn(ask, "chooseClass", "second")
			end)
			return
		end
		Theme.Label({ Text = "If you keep your class, it gains one point of mastery", TextSize = 15, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(LEFT, 456), Size = UDim2.fromOffset(MIDDLE, 20), Parent = body })
	end

	local function drawRoll()
		drawReel()
		local name = result and not spinning and Classes.Get(result.Id).Name
		local text = spinning and "" or name and result.Mastery and "You rolled " .. name .. " again. Mastery " .. result.Mastery .. "!" or name and result.Dust and "Mastery is full. You got " .. result.Dust .. " magic dust!" or name and result.New and "You are " .. name .. " now!" or state.Class == "" and "" or "Not happy with your class? Roll again. You can always keep the one you have."
		Theme.Text({ Name = "Note", Text = text, TextSize = 16, Center = true, TextColor3 = name and Theme.Coin or Theme.White, Position = UDim2.fromOffset(LEFT + 10, BOX + 6), Size = UDim2.fromOffset(MIDDLE - 20, 42), Parent = body })
		rollButton()
	end

	function refresh()
		if not state or not Motion.IsOpen(window) then
			return
		end
		for _, holder in ipairs({ body, side }) do
			Theme.Clear(holder)
		end
		Theme.Pill({ Name = "Rolls", Parent = side }, { Text = state.Rolls .. (state.Rolls == 1 and " roll" or " rolls"), TextSize = 22, Height = 46, Color = Theme.Gold })
		drawOdds()
		drawMine()
		if state.Offer ~= "" and not spinning then
			drawChoice()
		else
			drawRoll()
		end
	end

	return {
		Close = close,
		Open = function()
			if not Motion.IsOpen(window) then
				Motion.Open(window)
				onToggle("Class")
				refresh()
			end
		end,
		Update = function(newState)
			state = newState
			-- Během točení se okno nepřekresluje, výsledek by se prozradil.
			if not spinning then
				refresh()
			end
		end,
	}
end

return ClassPanel
