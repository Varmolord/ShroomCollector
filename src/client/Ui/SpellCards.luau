-- Výběr nového kouzla: každých 20 levelů tři karty, hráč si vezme jednu. Dokud si nevybere, svítí nahoře tlačítko.
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Classes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Classes"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local SpellCards = {}

local New = Theme.New
local WIDE, TALL, GAP = 276, 400, 22

-- Čísla na kartě: čekání, energie a co k tomu.
-- magic = hráč kouzlí s holí, platí manou.
function SpellCards.Facts(spell, magic)
	local list = { { "Every", spell.Wait .. " s" }, { magic and "Mana" or "Energy", tostring(spell.Energy) } }
	if spell.Stun then
		table.insert(list, { "Stun", spell.Stun .. " s" })
	elseif spell.Heal then
		table.insert(list, { "Heals", "Yes" })
	elseif spell.Leech then
		table.insert(list, { "Gives health", "Yes" })
	elseif spell.Seconds and spell.Seconds >= 2 then
		table.insert(list, { "Lasts", spell.Seconds .. " s" })
	elseif spell.Dash then
		table.insert(list, { "Dash", "Yes" })
	end
	return list
end

function SpellCards.Create(gui, action, onToggle)
	local state, mine = nil, nil
	local root = New("Frame", { Name = "SpellCards", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(3 * WIDE + 2 * GAP, TALL + 150), BackgroundTransparency = 1, Visible = false, ZIndex = 10, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local title = Theme.Heading({ Name = "Title", Text = "Choose a new spell", TextSize = 32, TextColor3 = Theme.Coin, Outline = 2, Center = true, Size = UDim2.new(1, 0, 0, 40), Parent = root })
	local note = Theme.Label({ Name = "Note", Text = "", TextSize = 17, Outline = 1.5, Center = true, Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 24), Parent = root })
	local holder = New("Frame", { Name = "Cards", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 78), Size = UDim2.new(1, 0, 0, TALL), Parent = root })
	local later = New("Frame", { Name = "Later", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(440, 48), Parent = root })

	local open = false
	local self = {}
	local chip = Theme.Button({ Name = "NewSpell", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 118), Size = UDim2.fromOffset(270, 46), Visible = false, ZIndex = 4, Parent = gui }, Theme.Sets.Gold, { Text = UserInputService.TouchEnabled and "Choose a new spell" or "New spell! Press V", TextSize = 19, Radius = 12, Lip = 3 }, function()
		self.Open()
	end)
	New("UIScale", { Name = "Scale", Parent = chip })

	function self.Close()
		if open then
			open = false
			root.Visible = false
			onToggle(nil)
			chip.Visible = mine ~= nil and mine.Cards ~= nil
		end
	end

	local function card(id, index)
		local spell, class = Classes.SpellOf(id), Classes.Get(state.Class)
		local old = mine[spell.Key] and Classes.SpellOf(mine[spell.Key])
		local ultimate = spell.Key == "R"
		local frame = Theme.Brassed({ Name = "Card" .. index, Position = UDim2.fromOffset((index - 1) * (WIDE + GAP), 0), Size = UDim2.fromOffset(WIDE, TALL), Parent = holder }, 16)
		local picture = Theme.Block({ Name = "Picture", Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 0, 132), Parent = frame }, ultimate and Theme.Sets.Gold or Theme.Rarity[class.Rarity], 12, 0)
		Icons.SpinAlways(Icons.Model(spell.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(112, 112), Parent = picture }))
		local cap = New("Frame", { Name = "Cap", Position = UDim2.fromOffset(22, 22), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = Theme.White, BorderSizePixel = 0, ZIndex = 4, Parent = frame }, { Theme.Corner(8) })
		Theme.Label({ Text = spell.Key, TextSize = 21, TextColor3 = Theme.Ink, Center = true, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = cap })
		Theme.Heading({ Name = "SpellName", Text = spell.Name, TextSize = 22, Center = true, Position = UDim2.fromOffset(8, 154), Size = UDim2.new(1, -16, 0, 30), Parent = frame })
		Theme.Text({ Name = "About", Text = spell.Text .. ".", TextSize = 16, TextColor3 = Theme.White, Center = true, Position = UDim2.fromOffset(18, 186), Size = UDim2.new(1, -36, 0, 62), Parent = frame })
		local facts = SpellCards.Facts(spell, class and class.Weapons and class.Weapons[1] == "Staff")
		for place, fact in ipairs(facts) do
			local cell = New("Frame", { Name = "Fact" .. place, BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Position = UDim2.new((place - 1) / #facts, place == 1 and 14 or 4, 0, 254), Size = UDim2.new(1 / #facts, -18, 0, 46), Parent = frame }, { Theme.Corner(8) })
			Theme.Label({ Text = fact[1], TextSize = 13, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 18), Parent = cell })
			Theme.Label({ Name = "Value", Text = fact[2], TextSize = 17, Center = true, Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 22), Parent = cell })
		end
		Theme.Label({ Name = "Instead", Text = old and "Replaces " .. old.Name or ultimate and "Your strongest spell" or "", TextSize = 14, TextColor3 = old and Theme.Bad or Theme.Coin, Center = true, Position = UDim2.fromOffset(8, 305), Size = UDim2.new(1, -16, 0, 20), Parent = frame })
		Theme.Button({ Name = "Take", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(1, -32, 0, 50), Parent = frame }, Theme.Sets.Gold, { Text = "Take", TextSize = 21, Radius = 12, Lip = 3 }, function()
			Sounds.Play("QuestDone")
			action("pickSpell", index)
			self.Close()
		end)
		-- Karty přiletí jedna po druhé.
		local home = frame.Position
		frame.Position = home + UDim2.fromOffset(0, 60)
		TweenService:Create(frame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (index - 1) * 0.07), { Position = home }):Play()
	end

	function self.Open()
		if open or not mine or not mine.Cards then
			return
		end
		open = true
		onToggle("Spells")
		chip.Visible = false
		holder:ClearAllChildren()
		later:ClearAllChildren()
		note.Text = Classes.Get(state.Class).Name .. ", level " .. state.Level .. ". You can only take one"
		for index, id in ipairs(mine.Cards) do
			card(id, index)
		end
		local full = mine.E ~= nil and mine.R ~= nil
		Theme.Button({ Name = "Wait", Position = UDim2.fromOffset(full and 0 or 110, 0), Size = UDim2.fromOffset(212, 44), Parent = later }, Theme.Sets.Line, { Text = "Decide later", TextSize = 17, Radius = 10, Lip = 0 }, self.Close)
		if full then
			Theme.Button({ Name = "Skip", Position = UDim2.fromOffset(228, 0), Size = UDim2.fromOffset(212, 44), Parent = later }, Theme.Sets.Line, { Text = "Keep mine, +" .. Classes.SkipDust .. " dust", TextSize = 17, Radius = 10, Lip = 0 }, function()
				action("pickSpell", "skip")
				self.Close()
			end)
		end
		root.Visible = true
		Sounds.Play("NewMushroom")
	end

	function self.Update(new)
		state = new
		mine = (state.Spells or {})[state.Class]
		local ready = mine ~= nil and mine.Cards ~= nil and Classes.Owed(state) > 0
		if not ready then
			mine = nil
			self.Close()
		end
		if ready and not open and not chip.Visible then
			chip.Visible = true
			Motion.PopIn(chip)
		end
		chip.Visible = ready and not open
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.V then
			if open then
				self.Close()
			else
				self.Open()
			end
		end
	end)
	self.Title = title
	return self
end

return SpellCards
