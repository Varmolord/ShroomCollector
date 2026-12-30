-- Boss UI: velký pruh nahoře, když je hráč u bosse, pořadí podle poškození a po výhře rozdělení odměny.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local BossAttacks = require(Modules:WaitForChild("BossAttacks"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Variants = require(Modules:WaitForChild("Variants"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local BossBar = {}

local New = Theme.New
local SHOW_DISTANCE, HIDE_DISTANCE = 58, 72
local ROWS = 3
local RESULT_ROWS = 5
local RESULT_SECONDS = 9
local MEDALS = { Color3.fromRGB(255, 198, 46), Color3.fromRGB(206, 214, 226), Color3.fromRGB(214, 138, 78) }

-- "12:340;7:120" -> { { UserId, Damage } }
function BossBar.Parse(text)
	local rows = {}
	for id, damage in (text or ""):gmatch("(%-?%d+):(%d+)") do
		table.insert(rows, { UserId = tonumber(id), Damage = tonumber(damage) })
	end
	return rows
end

local function nameOf(userId)
	for _, player in ipairs(Players:GetPlayers()) do
		if player.UserId == userId then
			return player.DisplayName ~= "" and player.DisplayName or player.Name
		end
	end
	return "Someone"
end

function BossBar.Create(gui)
	local root = New("Frame", { Name = "BossBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(600, 190), BackgroundTransparency = 1, Visible = false, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local face = nil
	local medallion = New("Frame", { Name = "Face", Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(96, 96), BackgroundColor3 = Theme.Sets.Crimson.Dark, BorderSizePixel = 0, ZIndex = 3, Parent = root }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Theme.Stroke(Theme.Ink, 4, true) })
	local title = Theme.Label({ Name = "Title", TextSize = 28, Outline = 3, Text = "", Position = UDim2.fromOffset(108, 2), Size = UDim2.new(1, -240, 0, 34), Parent = root })
	local rarity = Theme.Pill({ Name = "Rarity", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Parent = root }, { Text = "", TextSize = 16, Height = 28, Outline = 2, Border = true })
	local bar, fill, label = Theme.Bar({ Name = "Health", Position = UDim2.fromOffset(84, 40), Size = UDim2.new(1, -84, 0, 38), Parent = root }, Theme.Sets.Crimson.Main, Theme.Sets.Crimson.Light, 21)
	Theme.Stroke(Theme.Ink, 3, true).Parent = bar
	-- Světlá stopa ukazuje, kolik životů právě ubylo.
	local ghost = New("Frame", { Name = "Ghost", BackgroundColor3 = Theme.Cream or Color3.fromRGB(255, 226, 170), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = bar.Inside }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	-- Čárka, pod kterou se boss rozzuří.
	New("Frame", { Name = "RageMark", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(BossAttacks.RageBelow, 0), Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 2, Parent = bar.Inside })
	local board = New("Frame", { Name = "Board", Position = UDim2.fromOffset(108, 86), Size = UDim2.new(1, -112, 0, 90), BackgroundTransparency = 1, Parent = root }, { Theme.List("Horizontal", 8, "Left", "Top") })
	local rows = {}
	for index = 1, ROWS do
		local chip = New("Frame", { Name = "Row" .. index, LayoutOrder = index, Size = UDim2.fromOffset(154, 46), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Visible = false, Parent = board }, { Theme.Corner(14), Theme.Stroke(MEDALS[index], 2, true) })
		rows[index] = {
			Frame = chip,
			Name = Theme.Label({ Text = "", TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -66, 0, 18), Parent = chip }),
			Share = Theme.Label({ Text = "", TextSize = 17, TextColor3 = MEDALS[index], TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 4), Size = UDim2.fromOffset(56, 20), Parent = chip }),
		}
		local _, share = Theme.Bar({ Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -24, 0, 11), Parent = chip }, MEDALS[index], MEDALS[index], 1)
		rows[index].Fill = share
	end

	-- Perla, která bosse léčí: vlastní menší pruh pod životy.
	local pearlBar, pearlFill, pearlLabel = Theme.Bar({ Name = "Pearl", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 40, 0, 140), Size = UDim2.fromOffset(330, 30), Visible = false, Parent = root }, Theme.Sets.Purple.Main, Theme.Sets.Purple.Light, 16)
	Theme.Stroke(Theme.Ink, 3, true).Parent = pearlBar
	-- Rada, co se děje a jak se tomu vyhnout.
	local hint = Theme.Pill({ Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 40, 0, 178), Visible = false, Parent = root }, { Text = "", TextSize = 20, Height = 36, Back = Theme.Sets.Crimson.Main, Outline = 2, Border = true })
	local hintUntil = 0

	local shown, ghostValue = nil, 1
	local self = {}

	function self.Show(model)
		if model ~= shown then
			shown = model
			if not model then
				root.Visible = false
				return
			end
			local id = model:GetAttribute("MushroomId")
			local data = MushroomData[id]
			local _, name = Variants.Get(id, model:GetAttribute("Variant"))
			if face then
				face:Destroy()
			end
			face = Icons.Mushroom(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(104, 104), ZIndex = 4, Parent = medallion }, false, model:GetAttribute("Variant"))
			title.Text = name
			rarity.Caption.Text, rarity.BackgroundColor3 = data.Rarity, Theme.Rarity[data.Rarity].Main
			ghostValue = 1
			root.Visible = true
			Motion.PopIn(root)
		end
		if not model then
			return
		end
		local hp, most = model:GetAttribute("HP") or 0, model:GetAttribute("MaxHP") or 1
		local share = math.clamp(hp / most, 0, 1)
		label.Text = Theme.Number(hp) .. " / " .. Theme.Number(most)
		Theme.Fill(fill, share)
		-- Stopa dojíždí se zpožděním.
		ghostValue = share > ghostValue and share or ghostValue + (share - ghostValue) * 0.25
		ghost.Size = UDim2.fromScale(ghostValue, 1)
		local rage = model:GetAttribute("Rage") == true
		title.TextColor3 = rage and Theme.Sets.Crimson.Light or Theme.White
		local entries, total = BossBar.Parse(model:GetAttribute("Board")), math.max(1, model:GetAttribute("Dealt") or most - hp)
		local pearl = model:GetAttribute("Pearl") or 0
		pearlBar.Visible = pearl > 0
		if pearl > 0 then
			pearlLabel.Text = "Break the pearl! It heals " .. title.Text
			Theme.Fill(pearlFill, pearl / math.max(1, model:GetAttribute("PearlMax") or 1))
		end
		-- V bublině má přednost rada, jak z ní ven.
		local taps = Players.LocalPlayer:GetAttribute("Bubble")
		if taps then
			hint.Caption.Text = "Click fast to pop the bubble! " .. taps
		end
		hint.Visible = taps ~= nil or os.clock() < hintUntil
		for index, row in ipairs(rows) do
			local entry = entries[index]
			row.Frame.Visible = entry ~= nil
			if entry then
				local mine = entry.UserId == Players.LocalPlayer.UserId
				row.Name.Text = mine and "You" or nameOf(entry.UserId)
				row.Share.Text = math.floor(entry.Damage / total * 100 + 0.5) .. "%"
				row.Fill.Size = UDim2.fromScale(math.clamp(entry.Damage / total, 0.05, 1), 1)
			end
		end
	end

	-- Boss se chystá zaútočit. Radu dostane jen ten, kdo jeho pruh právě vidí.
	function self.Warn(info)
		local style = BossAttacks.List[info.Id]
		local attack = style and style.Attacks[info.Attack]
		if attack and attack.Hint and info.Model == shown and shown then
			hint.Caption.Text = attack.Hint
			hintUntil = os.clock() + attack.Wait + 1
			hint.Visible = true
			Motion.PopIn(hint)
		end
	end

	-- Tabulka po výhře: kdo dal kolik poškození a jaký díl odměny dostal.
	function self.Result(info)
		local old = gui:FindFirstChild("BossResult")
		if old then
			old:Destroy()
		end
		local count = math.min(RESULT_ROWS, #info.Board)
		local _, name = Variants.Get(info.Id, info.Variant)
		local panel = New("Frame", { Name = "BossResult", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(560, 128 + count * 54), BackgroundTransparency = 1, ZIndex = 12, Parent = gui }, { New("UIScale", { Name = "Scale", Scale = root.Scale.Scale }) })
		local card = Theme.Block({ Name = "Card", Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -40), Parent = panel }, Theme.Sets.Card, 26, 0)
		local ribbon = Theme.Block({ Name = "Ribbon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(1, -70, 0, 66), ZIndex = 3, Parent = panel }, Theme.Sets.Gold, 22, 6)
		Theme.Label({ Text = name .. " defeated!", TextSize = 27, Outline = 3, Center = true, Size = UDim2.new(1, -60, 1, -6), Position = UDim2.fromOffset(46, 0), ZIndex = 4, Parent = ribbon })
		Icons.SpinAlways(Icons.Mushroom(info.Id, { Position = UDim2.fromOffset(-30, -22), Size = UDim2.fromOffset(96, 96), ZIndex = 5, Parent = ribbon }, false, info.Variant))
		for index = 1, count do
			local entry = info.Board[index]
			local mine = entry.UserId == Players.LocalPlayer.UserId
			local color = MEDALS[index] or Theme.Muted
			local row = New("Frame", { Name = "Place" .. index, Position = UDim2.fromOffset(18, 42 + (index - 1) * 54), Size = UDim2.new(1, -36, 0, 48), BackgroundColor3 = mine and Theme.Sets.Teal.Dark or Theme.PanelDark, BorderSizePixel = 0, Parent = card }, { Theme.Corner(15) })
			New("Frame", { Name = "Share", Size = UDim2.fromScale(math.clamp(entry.Share, 0.04, 1), 1), BackgroundColor3 = color, BackgroundTransparency = 0.72, BorderSizePixel = 0, Parent = row }, { Theme.Corner(15) })
			Theme.Label({ Text = index .. ".", TextSize = 24, TextColor3 = color, Outline = 2, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0, 34, 1, 0), ZIndex = 2, Parent = row })
			Theme.Label({ Name = "Player", Text = mine and entry.Name .. " (you)" or entry.Name, TextSize = 19, Outline = 2, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(50, 4), Size = UDim2.new(1, -270, 0, 22), ZIndex = 2, Parent = row })
			Theme.Label({ Name = "Damage", Text = Theme.Number(entry.Damage) .. " damage", TextSize = 14, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(50, 25), Size = UDim2.new(1, -270, 0, 18), ZIndex = 2, Parent = row })
			Theme.Label({ Name = "Percent", Text = math.floor(entry.Share * 100 + 0.5) .. "%", TextSize = 24, Outline = 2, Center = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -138, 0, 0), Size = UDim2.new(0, 74, 1, 0), ZIndex = 2, Parent = row })
			Theme.Pill({ Name = "Reward", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 2, Parent = row }, { Icon = "Coin", Text = Theme.Number(entry.Value), TextSize = 19, Height = 34, Color = Theme.Coin })
			Motion.PopIn(row, 0.15 + index * 0.12)
		end
		if #info.Board > 0 then
			Theme.Text({ Text = "Your share of the mushroom is in your bag. Sell it to get the coins", TextSize = 14, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -6), Size = UDim2.new(1, -28, 0, 18), Parent = card })
		end
		Motion.PopIn(panel)
		Sounds.Play("LevelUp")
		task.delay(RESULT_SECONDS, function()
			panel:Destroy()
		end)
		return panel
	end

	function self.Start()
		task.spawn(function()
			while true do
				local character = Players.LocalPlayer.Character
				local rootPart = character and character:FindFirstChild("HumanoidRootPart")
				local best, distance = nil, SHOW_DISTANCE
				for _, model in ipairs(rootPart and CollectionService:GetTagged("Mushroom") or {}) do
					local area = model:GetAttribute("MaxHP") and not model:GetAttribute("Gone") and model:FindFirstChild("Area")
					if area then
						local away = (area.Position - rootPart.Position).Magnitude
						-- Pruh u hranice nebliká: jednou ukázaný boss má dosah větší.
						if model == shown and away < HIDE_DISTANCE then
							away = math.min(away, SHOW_DISTANCE - 1) * 0.7
						end
						if away < distance then
							best, distance = model, away
						end
					end
				end
				self.Show(best)
				task.wait(0.1)
			end
		end)
	end

	return self
end

return BossBar
