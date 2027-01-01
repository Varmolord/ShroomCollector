-- Okno classy: která je hráčova, losování s točícím se pásem, přesné šance a výběr mezi starou a novou.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Classes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Classes"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local ClassPanel = {}

local New = Theme.New
local CELL, CELLS, STOP = 126, 34, 30 -- šířka políčka, kolik jich na pásu je a na kterém se zastaví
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
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "Class", Title = "Class", Icon = "MoonSword", Set = Theme.Sets.Crimson, Width = 1000, Height = 540 }, close)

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
		-- Tři kouzla pod sebou: klávesa, jméno a co umí.
		for index, key in ipairs(Classes.Keys) do
			local spell = class.Spells[key]
			local box = New("Frame", { Name = "Spell" .. key, Position = UDim2.fromOffset(14, 200 + (index - 1) * 56), Size = UDim2.new(1, -28, 0, 52), BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = frame }, { Theme.Corner(9) })
			local cap = New("Frame", { Name = "Cap", Position = UDim2.fromOffset(8, 12), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = index == 3 and Theme.Gold or Theme.White, BorderSizePixel = 0, Parent = box }, { Theme.Corner(7) })
			Theme.Label({ Text = key, TextSize = 18, TextColor3 = Theme.Ink, Center = true, Size = UDim2.fromScale(1, 1), Parent = cap })
			Theme.Label({ Name = "Title", Text = spell.Name, TextSize = 15, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(44, 2), Size = UDim2.new(1, -92, 0, 18), Parent = box })
			Theme.Label({ Name = "Wait", Text = spell.Wait .. " s", TextSize = 14, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 2), Size = UDim2.fromOffset(44, 18), Parent = box })
			Theme.Text({ Name = "About", Text = spell.Text .. ".", TextSize = 13, TextColor3 = Theme.White, Position = UDim2.fromOffset(44, 19), Size = UDim2.new(1, -52, 0, 31), Parent = box })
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
			local row = New("Frame", { Name = class.Id, Position = UDim2.fromOffset(12, 44 + (index - 1) * 43), Size = UDim2.new(1, -24, 0, 38), BackgroundColor3 = class.Id == state.Class and not spinning and Theme.Card or Theme.Ink, BorderSizePixel = 0, Parent = list }, { Theme.Corner(12) })
			Icons.Model(class.Icon, { Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(34, 34), Parent = row })
			Theme.Label({ Text = class.Name, TextSize = 16, TextColor3 = set.Light, Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -150, 1, 0), Parent = row })
			Theme.Label({ Name = "Mastery", Text = owned and owned > 0 and "+" .. owned or "", TextSize = 15, TextColor3 = Theme.Gold, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -72, 0, 0), Size = UDim2.new(0, 36, 1, 0), Parent = row })
			Theme.Label({ Name = "Chance", Text = ClassPanel.Chance(class.Chance), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 60, 1, 0), Parent = row })
		end
		Theme.Text({ Text = "A class you already have gives you mastery: +1.5% damage each, up to " .. Classes.MostMastery .. ". After that you get magic dust.", TextSize = 13, Center = true, Position = UDim2.fromOffset(16, 392), Size = UDim2.new(1, -32, 0, 60), Parent = list })
	end

	local function rollButton(position)
		local can = state.Rolls > 0 and state.Offer == ""
		Theme.Button({ Name = "Roll", AnchorPoint = Vector2.new(0.5, 1), Position = position, Size = UDim2.fromOffset(250, 60), Parent = body }, can and Theme.Sets.Green or Theme.Sets.Grey, { Text = state.Rolls > 0 and "Roll (" .. state.Rolls .. " left)" or "No rolls left", TextSize = 23, Radius = 20, Lip = 7 }, can and function()
			if spinning then
				return
			end
			spinning = true
			task.spawn(function()
				result = ask("rollClass")
				if type(result) == "table" then
					refresh()
				else
					spinning, result = false, nil
				end
			end)
		end or nil)
		local nextLevel = (Classes.LevelRolls(state.Level) + 1) * Classes.RollEvery
		Theme.Label({ Name = "Next", Text = "Next free roll at level " .. nextLevel, TextSize = 15, TextColor3 = Theme.Muted, Center = true, AnchorPoint = Vector2.new(0.5, 1), Position = position + UDim2.fromOffset(0, -66), Size = UDim2.fromOffset(300, 20), Parent = body })
	end

	-- Pás s classami, který se roztočí a zpomalí na té, co padla.
	local function drawSpin()
		local view = New("Frame", { Name = "Reel", Position = UDim2.fromOffset(0, 120), Size = UDim2.new(1, -300, 0, 150), BackgroundColor3 = Theme.Ink, ClipsDescendants = true, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24) })
		local belt = New("Frame", { Name = "Belt", BackgroundTransparency = 1, Size = UDim2.fromOffset(CELL * CELLS, 150), Parent = view })
		for index, id in ipairs(ClassPanel.Strip(result.Id, math.random)) do
			local class = Classes.Get(id)
			local cell = Theme.Block({ Name = "Cell" .. index, Position = UDim2.fromOffset((index - 1) * CELL + 6, 14), Size = UDim2.fromOffset(CELL - 12, 122), Parent = belt }, Theme.Rarity[class.Rarity], 18, 6)
			Icons.Model(class.Icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(78, 78), Parent = cell })
			Theme.Label({ Text = class.Name, TextSize = 14, Outline = 2, Center = true, Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 20), Parent = cell })
		end
		New("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, ZIndex = 5, Parent = view })
		Theme.Label({ Text = "Who are you going to be?", TextSize = 28, Outline = 3, Center = true, Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, -300, 0, 36), Parent = body })
		local half = 656 / 2
		local goal = UDim2.fromOffset(half - (STOP - 0.5) * CELL + (math.random() - 0.5) * CELL * 0.6, 0)
		TweenService:Create(belt, TweenInfo.new(SPIN, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = goal }):Play()
		-- Cvakání, jak políčka ubíhají pod ryskou.
		task.spawn(function()
			local started, last = os.clock(), 0
			while os.clock() - started < SPIN and view.Parent do
				local cell = math.floor((half - belt.Position.X.Offset) / CELL)
				if cell ~= last then
					last = cell
					Sounds.Play("UiHover", 1.2)
				end
				task.wait()
			end
		end)
		task.delay(SPIN + 0.35, function()
			spinning = false
			local rarity = Classes.Get(result.Id).Rarity
			Sounds.Play((rarity == "Common" or rarity == "Uncommon") and "QuestDone" or "NewMushroom")
			refresh()
		end)
	end

	local function drawChoice()
		Theme.Label({ Name = "Question", Text = "Do you want to change?", TextSize = 24, Center = true, Position = UDim2.fromOffset(0, -6), Size = UDim2.new(1, -300, 0, 28), Parent = body })
		for index, info in ipairs({ { state.Class, "you are this now", "Keep", Theme.Sets.Grey, false }, { state.Offer, "just rolled", "Take", Theme.Sets.Green, true } }) do
			local x = (index - 1) * 334
			card(info[1], { Name = info[3] .. "Card", Position = UDim2.fromOffset(x, 24), Size = UDim2.fromOffset(322, 372) }, info[2])
			Theme.Button({ Name = info[3], Position = UDim2.fromOffset(x, 402), Size = UDim2.fromOffset(322, 46), Parent = body }, info[4], { Text = info[3] .. " " .. Classes.Get(info[1]).Name, TextSize = 21, Radius = 18, Lip = 6 }, function()
				result = nil
				task.spawn(ask, "chooseClass", info[5])
			end)
		end
		if (state.Passes or {}).SecondClass then
			Theme.Button({ Name = "Second", Position = UDim2.fromOffset(148, 453), Size = UDim2.fromOffset(360, 34), Parent = body }, Theme.Sets.Blue, { Text = "Take it as your second class", TextSize = 17, Radius = 13, Lip = 4 }, function()
				result = nil
				task.spawn(ask, "chooseClass", "second")
			end)
			return
		end
		Theme.Label({ Text = "If you keep your class, it gains one point of mastery", TextSize = 15, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(0, 454), Size = UDim2.new(1, -300, 0, 20), Parent = body })
	end

	local function drawIdle()
		if state.Class == "" then
			Theme.Label({ Text = "Roll your class", TextSize = 34, Outline = 3, Center = true, Position = UDim2.fromOffset(0, 90), Size = UDim2.new(1, -300, 0, 42), Parent = body })
			Theme.Text({ Text = "Your class gives you three spells and makes one kind of weapon stronger. You can still use every weapon. The first " .. Classes.FreeRolls .. " rolls are free.", TextSize = 19, Center = true, Position = UDim2.fromOffset(80, 146), Size = UDim2.new(1, -460, 0, 100), Parent = body })
			rollButton(UDim2.new(0, 328, 1, -20))
			return
		end
		local mastery = Classes.Mastery(state)
		card(state.Class, { Name = "Mine", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(340, 456) }, "mastery " .. mastery .. " / " .. Classes.MostMastery)
		local _, fill = Theme.Bar({ Name = "Mastery", Position = UDim2.fromOffset(28, 384), Size = UDim2.fromOffset(284, 18), Parent = body }, Theme.Gold, Theme.Sets.Gold.Light, 1)
		Theme.Fill(fill, mastery / Classes.MostMastery)
		Theme.Label({ Text = string.format("+%.1f%% damage from mastery", mastery * Classes.MasteryStep * 100), TextSize = 16, TextColor3 = Theme.Teal, Center = true, Position = UDim2.fromOffset(0, 408), Size = UDim2.fromOffset(340, 22), Parent = body })
		local text = result and result.Mastery and "You rolled " .. Classes.Get(result.Id).Name .. " again. Mastery " .. result.Mastery .. "!" or result and result.Dust and "Mastery is full. You got " .. result.Dust .. " magic dust!" or "Not happy with your class? Roll again. You can always keep the one you have."
		Theme.Text({ Name = "Note", Text = text, TextSize = 19, Center = true, Position = UDim2.fromOffset(362, 130), Size = UDim2.fromOffset(280, 130), Parent = body })
		if (state.SecondClass or "") ~= "" and (state.Passes or {}).SecondClass then
			Theme.Button({ Name = "Swap", Position = UDim2.fromOffset(362, 20), Size = UDim2.fromOffset(280, 48), Parent = body }, Theme.Sets.Blue, { Text = "Switch to " .. Classes.Get(state.SecondClass).Name, TextSize = 18, Radius = 16, Lip = 5 }, function()
				task.spawn(ask, "swapClass")
			end)
			Theme.Label({ Text = "Only in the village", TextSize = 14, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(362, 72), Size = UDim2.fromOffset(280, 18), Parent = body })
		end
		Theme.Button({ Name = "More", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0, 502, 1, -112), Size = UDim2.fromOffset(180, 38), Parent = body }, Theme.Sets.Purple, { Text = "Get more rolls", TextSize = 16, Radius = 14, Lip = 5 }, function()
			onMore()
		end)
		rollButton(UDim2.new(0, 502, 1, -20))
	end

	function refresh()
		if not state or not Motion.IsOpen(window) then
			return
		end
		for _, holder in ipairs({ body, side }) do
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
		Theme.Pill({ Name = "Rolls", Parent = side }, { Text = state.Rolls .. (state.Rolls == 1 and " roll" or " rolls"), TextSize = 22, Height = 46, Color = Theme.Gold })
		drawOdds()
		if spinning and result then
			drawSpin()
		elseif state.Offer ~= "" then
			drawChoice()
		else
			drawIdle()
		end
	end

	return {
		Close = close,
		Open = function()
			if not Motion.IsOpen(window) then
				Motion.Open(window)
				refresh()
				onToggle("Class")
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
