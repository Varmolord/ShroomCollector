-- Žebříčky: vlevo profese a házení žabek, uprostřed nejlepší hráči, vpravo odměny za tenhle týden.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Leaders = require(Modules:WaitForChild("Leaders"))
local Professions = require(Modules:WaitForChild("Professions"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local LeaderPanel = {}

local New = Theme.New
local LEFT, RIGHT = 236, 250
local MEDALS = { Color3.fromRGB(255, 205, 84), Color3.fromRGB(206, 214, 226), Color3.fromRGB(214, 146, 92) }
local AGAIN = 30 -- jak často se otevřené okno ptá znovu

-- Hodnota v řádku: body, počet žabek, nebo level, když jde o celkové pořadí profese.
function LeaderPanel.Value(board, all, value)
	if board.Best then
		return value .. (value == 1 and " skip" or " skips")
	elseif all then
		return "Level " .. Professions.Level({ Jobs = { [board.Id] = value } }, board.Id)
	end
	return Theme.Number(value) .. " points"
end

-- ask(jméno, údaje) se zeptá serveru a počká na odpověď.
function LeaderPanel.Create(gui, ask, onToggle)
	local view, answer, askedAt, busy = { Id = Leaders.List[1].Id, All = false }, nil, 0, false
	local window, body, side
	local refresh
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "Leaders", Title = "Leaderboards", Icon = "IconStar", Set = Theme.Sets.Gold, Width = 1090, Height = 580 }, close)

	local function load()
		if busy then
			return
		end
		busy, askedAt = true, os.clock()
		local id, all = view.Id, view.All
		task.spawn(function()
			local result = ask("board", { Id = id, All = all })
			busy = false
			if type(result) == "table" then
				answer = result
			end
			if id ~= view.Id or all ~= view.All then
				task.wait(0.12)
				load()
			else
				refresh()
			end
		end)
	end

	local function choose(id, all)
		view.Id, view.All, answer = id, all, nil
		refresh()
		load()
	end

	function refresh()
		if not Motion.IsOpen(window) then
			return
		end
		for _, holder in ipairs({ body, side }) do
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
		local board = Leaders.Get(view.Id)
		for index, info in ipairs(Leaders.List) do
			local _, face = Theme.Button({ Name = info.Id, Position = UDim2.fromOffset(0, (index - 1) * 66), Size = UDim2.fromOffset(LEFT, 58), Parent = body }, info == board and Theme.Sets.Chosen or Theme.Sets.Panel, { Radius = 11, Lip = 0 }, function()
				choose(info.Id, view.All)
			end)
			local place = { Position = UDim2.fromOffset(9, 7), Size = UDim2.fromOffset(44, 44), Parent = face }
			if info.Job then
				Icons.Model(info.Icon, place)
			else
				Icons.Item(info.Icon, place)
			end
			Theme.Label({ Text = info.Name, TextSize = 18, Position = UDim2.fromOffset(64, 0), Size = UDim2.new(1, -70, 1, 0), Parent = face })
		end

		---------------------------------------------------------------- pořadí
		local middle = New("Frame", { Name = "Middle", Position = UDim2.fromOffset(LEFT + 14, 0), Size = UDim2.new(1, -LEFT - RIGHT - 28, 1, 0), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = body }, { Theme.Corner(12, true), Theme.Stroke(Theme.Track, 2, true) })
		Theme.Heading({ Name = "Title", Text = board.Name, TextSize = 24, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(18, 12), Size = UDim2.fromOffset(230, 36), Parent = middle })
		for index, tab in ipairs({ { "Week", "This week", false }, { "All", "All time", true } }) do
			Theme.Button({ Name = tab[1], AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14 - (2 - index) * 116, 0, 13), Size = UDim2.fromOffset(108, 34), Parent = middle }, view.All == tab[3] and Theme.Sets.Gold or Theme.Sets.Line, { Text = tab[2], TextSize = 16, Radius = 9, Lip = 0 }, function()
				choose(view.Id, tab[3])
			end)
		end
		local rows = New("ScrollingFrame", { Name = "Rows", Position = UDim2.fromOffset(14, 60), Size = UDim2.new(1, -20, 1, -126), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Theme.Muted, Parent = middle }, { Theme.List("Vertical", 5, "Left", "Top") })
		local shown = answer and answer.Id == view.Id and answer.All == view.All and answer or nil
		for index, row in ipairs(shown and shown.Rows or {}) do
			local mine = row.UserId == Players.LocalPlayer.UserId
			local line = New("Frame", { Name = "Row" .. index, LayoutOrder = index, Size = UDim2.new(1, -12, 0, 42), BackgroundColor3 = mine and Theme.Sets.Chosen.Main or Theme.PanelDark, BorderSizePixel = 0, Parent = rows }, { Theme.Corner(9), mine and Theme.Stroke(Theme.Coin, 2, true) or nil })
			local medal = New("Frame", { Name = "Medal", Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = MEDALS[index] or Theme.Panel, BorderSizePixel = 0, Parent = line }, { Theme.Corner(14, true) })
			Theme.Label({ Name = "Place", Text = tostring(index), TextSize = 15, TextColor3 = MEDALS[index] and Theme.Ink or Theme.Muted, Center = true, Size = UDim2.fromScale(1, 1), Parent = medal })
			Theme.Label({ Name = "Player", Text = row.Name, TextSize = 18, TextColor3 = mine and Theme.Coin or Theme.White, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -200, 1, 0), Parent = line })
			Theme.Label({ Name = "Value", Text = LeaderPanel.Value(board, view.All, row.Value), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 140, 1, 0), Parent = line })
		end
		if not shown or #shown.Rows == 0 then
			Theme.Text({ Name = "Empty", Text = not shown and "Loading..." or board.Best and "Nobody has skipped a stone yet. Be the first!" or "Nobody here yet. Be the first!", TextSize = 18, Center = true, Position = UDim2.fromOffset(20, 190), Size = UDim2.new(1, -40, 0, 50), Parent = middle })
		end
		local foot = New("Frame", { Name = "Mine", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(1, -28, 0, 44), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = middle }, { Theme.Corner(9) })
		Theme.Label({ Name = "Place", Text = not shown and "" or shown.Place and "You are " .. Leaders.Place(shown.Place) or shown.Mine > 0 and "You are not in the top " .. Leaders.Rows .. " yet" or board.Best and "Throw a pebble on water to get here" or "Do some " .. board.Name:lower() .. " to get here", TextSize = 17, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -150, 1, 0), Parent = foot })
		Theme.Label({ Name = "Value", Text = shown and shown.Mine > 0 and LeaderPanel.Value(board, view.All, shown.Mine) or "", TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 140, 1, 0), Parent = foot })

		---------------------------------------------------------------- odměny
		local right = New("Frame", { Name = "Prizes", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, RIGHT, 1, 0), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = body }, { Theme.Corner(12, true), Theme.Stroke(Theme.Track, 2, true) })
		Theme.Heading({ Text = "Weekly rewards", TextSize = 20, TextColor3 = Theme.Coin, Center = true, Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 30), Parent = right })
		Theme.Label({ Name = "Left", Text = "Next in " .. Leaders.Clock(Leaders.Left(os.time())), TextSize = 16, TextColor3 = Theme.Teal, Center = true, Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 22), Parent = right })
		for index, prize in ipairs(Leaders.Prizes) do
			local card = New("Frame", { Name = "Prize" .. index, Position = UDim2.fromOffset(14, 74 + (index - 1) * 70), Size = UDim2.new(1, -28, 0, 62), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = right }, { Theme.Corner(10), Theme.Stroke(MEDALS[index], 2, true) })
			Theme.Label({ Text = prize.Text, TextSize = 18, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 24), Parent = card })
			Theme.Label({ Text = prize.Count .. " random reward" .. (prize.Count == 1 and "" or "s"), TextSize = 15, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(14, 31), Size = UDim2.new(1, -28, 0, 20), Parent = card })
		end
		Theme.Label({ Text = "What you can get", TextSize = 15, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(0, 292), Size = UDim2.new(1, 0, 0, 22), Parent = right })
		local grid = New("Frame", { Name = "Pool", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 320), Size = UDim2.new(1, -32, 0, 140), Parent = right }, { New("UIGridLayout", { CellSize = UDim2.fromOffset(64, 64), CellPadding = UDim2.fromOffset(12, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
		for index, entry in ipairs(Leaders.Pool) do
			local slot = New("Frame", { Name = entry[1], LayoutOrder = index, BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = grid }, { Theme.Corner(10), Theme.Stroke(Theme.Edge, 2, true) })
			LeaderPanel.Picture({ Kind = entry[1] == "Gear" and "Gear" or entry[1] == "Coins" and "Coins" or entry[1] == "Egg" and "Egg" or "Supply", Id = entry[1] }, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(52, 52), Parent = slot })
		end
		Theme.Text({ Text = "The top 10 of every board. Waiting for you when you come back.", TextSize = 14, Center = true, Position = UDim2.fromOffset(14, 470), Size = UDim2.new(1, -28, 0, 44), Parent = right })
	end

	---------------------------------------------------------------- hráč vyhrál
	local cheer = nil
	-- won = { { Id, Place, Rewards } }
	local function reward(won)
		if cheer then
			cheer:Destroy()
		end
		local lines = 0
		for _, win in ipairs(won) do
			lines += 1 + #win.Rewards
		end
		local tall = math.min(520, 128 + #won * 34 + (lines - #won) * 50)
		cheer = Theme.Brassed({ Name = "BoardReward", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(440, tall), ZIndex = 20, Parent = gui }, 16)
		local scale = New("UIScale", { Name = "Scale", Scale = gui:GetAttribute("PanelScale") or 1, Parent = cheer })
		cheer:SetAttribute("BaseScale", scale.Scale)
		Theme.Heading({ Name = "Title", Text = "You are among the best!", TextSize = 25, TextColor3 = Theme.Coin, Center = true, Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 34), Parent = cheer })
		local list = New("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(18, 54), Size = UDim2.new(1, -30, 1, -124), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = Theme.Muted, Parent = cheer }, { Theme.List("Vertical", 5, "Left", "Top") })
		local order = 0
		for _, win in ipairs(won) do
			order += 1
			Theme.Label({ Name = "Win" .. win.Id, LayoutOrder = order, Text = Leaders.Place(win.Place) .. " place in " .. Leaders.Get(win.Id).Name:lower(), TextSize = 18, TextColor3 = MEDALS[win.Place] or Theme.Teal, Size = UDim2.new(1, -8, 0, 26), Parent = list })
			for _, item in ipairs(win.Rewards) do
				order += 1
				local row = New("Frame", { Name = "Reward", LayoutOrder = order, Size = UDim2.new(1, -8, 0, 45), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = list }, { Theme.Corner(9) })
				LeaderPanel.Picture(item, { Position = UDim2.fromOffset(8, 3), Size = UDim2.fromOffset(39, 39), Parent = row })
				local name = Leaders.Name(item)
				Theme.Label({ Text = name:sub(1, 1):upper() .. name:sub(2), TextSize = 18, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -66, 1, 0), Parent = row })
			end
		end
		local mine = cheer
		Theme.Button({ Name = "Great", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(200, 50), Parent = cheer }, Theme.Sets.Gold, { Text = "Great!", TextSize = 21, Radius = 12, Lip = 3 }, function()
			mine:Destroy()
			if cheer == mine then
				cheer = nil
			end
		end)
		Sounds.Play("NewMushroom")
		Motion.PopIn(cheer)
	end

	task.spawn(function()
		while true do
			task.wait(5)
			if Motion.IsOpen(window) and os.clock() - askedAt > AGAIN then
				load()
			end
		end
	end)

	return {
		Close = close,
		Reward = reward,
		Open = function(id)
			view.Id = id or view.Id
			if not Motion.IsOpen(window) then
				Motion.Open(window)
				onToggle("Leaders")
			end
			choose(view.Id, view.All)
		end,
	}
end

-- Obrázek jedné odměny.
function LeaderPanel.Picture(reward, place)
	if reward.Kind == "Gear" then
		return Icons.Gear(reward.Item or "CrystalStaff", place)
	elseif reward.Kind == "Coins" then
		return Icons.Model("CoinSack", place)
	elseif reward.Kind == "Egg" then
		return Icons.Egg("Forest", place)
	end
	return Icons.Supply(reward.Id, place)
end

return LeaderPanel
