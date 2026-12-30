-- Mince, level, batoh a tlačítka panelů vlevo na obrazovce.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Quests = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("Quests"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Hud = {}

local WIDTH = 264

local function row(parent, order, height)
	return Theme.New("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Theme.Cream,
		Parent = parent,
	}, { Theme.Corner(12), Theme.Stroke(Theme.Ink, 2, true), Theme.Padding(12, 0) })
end

local function progressBar(parent, color)
	local back = Theme.New("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -8),
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = Theme.CreamDark,
		BorderSizePixel = 0,
		Parent = parent,
	}, { Theme.Corner(4) })
	return Theme.New("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = back,
	}, { Theme.Corner(4) })
end

local function headline(parent, left)
	local name = Theme.Label({ Text = left, Font = Theme.Title, TextSize = 18, Size = UDim2.new(0.5, 0, 0, 30), Parent = parent })
	local value = Theme.Label({
		Text = "",
		Position = UDim2.fromScale(0.4, 0),
		Size = UDim2.new(0.6, 0, 0, 30),
		TextSize = 14,
		TextColor3 = Theme.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = parent,
	})
	return name, value
end

function Hud.Create(gui, onButton)
	local touch = UserInputService.TouchEnabled
	local column = Theme.New("Frame", {
		Name = "Hud",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, touch and 0.36 or 0.55, 0),
		Size = UDim2.fromOffset(WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Theme.New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		Theme.New("UIScale", { Name = "Scale" }),
	})

	local coinRow = row(column, 1, 44)
	Theme.New("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = Theme.Gold,
		Parent = coinRow,
	}, { Theme.Corner(12), Theme.Stroke(Color3.fromRGB(176, 118, 24), 2, true) })
	local coins = Theme.Label({
		Text = "0",
		Font = Theme.Title,
		TextSize = 26,
		Position = UDim2.fromOffset(36, 0),
		Size = UDim2.new(1, -36, 1, 0),
		Parent = coinRow,
	})

	local levelRow = row(column, 2, 48)
	local level, xp = headline(levelRow, "Level 1")
	local xpBar = progressBar(levelRow, Theme.Blue)

	local bagRow = row(column, 3, 48)
	local _, bag = headline(bagRow, "Backpack")
	local bagBar = progressBar(bagRow, Theme.Green)

	local questRow = row(column, 5, 48)
	questRow.Visible = false
	local questName, questCount = headline(questRow, "")
	questName.Size = UDim2.new(0.72, 0, 0, 30)
	questName.TextSize = 15
	questCount.Position = UDim2.fromScale(0.7, 0)
	questCount.Size = UDim2.new(0.3, 0, 0, 30)
	local questBar = progressBar(questRow, Theme.Gold)

	local buttons = Theme.New("Frame", {
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		Parent = column,
	}, {
		Theme.New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for order, info in ipairs({ { "Bag", Theme.Green }, { "Shop", Theme.Red }, { "Dex", Theme.Blue }, { "Map", Theme.Purple } }) do
		local button = Theme.Button({
			Name = info[1],
			LayoutOrder = order,
			Text = info[1],
			Size = UDim2.new(0, (WIDTH - 21) / 4, 1, 0),
			Parent = buttons,
		}, info[2])
		button.Activated:Connect(function()
			onButton(info[1])
		end)
	end

	local tweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local shownCoins = Instance.new("NumberValue")
	shownCoins.Changed:Connect(function(value)
		coins.Text = Theme.Number(value)
	end)

	return function(state)
		TweenService:Create(shownCoins, tweenInfo, { Value = state.Coins }):Play()
		level.Text = "Level " .. state.Level
		xp.Text = Theme.Number(state.XP) .. " / " .. Theme.Number(state.XPNeeded) .. " XP"
		TweenService:Create(xpBar, tweenInfo, { Size = UDim2.fromScale(math.clamp(state.XP / state.XPNeeded, 0, 1), 1) }):Play()

		local full = state.Count >= state.Capacity
		bag.Text = state.Count .. " / " .. state.Capacity
		bag.TextColor3 = full and Theme.Red or Theme.InkSoft
		local quest = state.Quest
		questRow.Visible = quest ~= nil
		if quest then
			local done = quest.Progress >= quest.Goal
			questName.Text = done and "Return to Barkley" or Quests.Describe(quest)
			questCount.Text = Theme.Number(quest.Progress) .. " / " .. Theme.Number(quest.Goal)
			TweenService:Create(questBar, tweenInfo, { Size = UDim2.fromScale(math.clamp(quest.Progress / quest.Goal, 0, 1), 1) }):Play()
		end
		bagBar.BackgroundColor3 = full and Theme.Red or Theme.Green
		TweenService:Create(bagBar, tweenInfo, { Size = UDim2.fromScale(math.clamp(state.Count / state.Capacity, 0, 1), 1) }):Play()
	end
end

return Hud
