-- Party: malé kulaté avatary se zdravím nad mincemi a okno pod klávesou P, kde vůdce zve a vyhazuje.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Parties = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Parties"))
local Ask = require(script.Parent:WaitForChild("Ask"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local PartyPanel = {}

local New = Theme.New
local FACE, GAP = 30, 8 -- velikost malého avataru

function PartyPanel.Color(health)
	return health < 0.4 and Theme.Sets.Crimson.Main or health < 0.7 and Theme.Gold or Theme.Good
end

-- Korunka vůdce z pěti dílků.
function PartyPanel.Crown(parent, width, position, layer)
	local crown = New("Frame", { Name = "Crown", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = position, Size = UDim2.fromOffset(width, width * 0.7), ZIndex = layer, Parent = parent })
	New("Frame", { Name = "Band", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.42), BackgroundColor3 = Theme.Coin, BorderSizePixel = 0, ZIndex = layer, Parent = crown }, { Theme.Corner(2), Theme.Stroke(Theme.Ink, 1, true) })
	for index, x in ipairs({ 0.12, 0.5, 0.88 }) do
		New("Frame", { Name = "Spike", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, index == 2 and 0.34 or 0.46), Size = UDim2.fromOffset(width * 0.32, width * 0.32), Rotation = 45, BackgroundColor3 = Theme.Coin, BorderSizePixel = 0, ZIndex = layer, Parent = crown })
	end
	return crown
end

-- send(Do, Id) pošle příkaz serveru.
function PartyPanel.Create(gui, send, onToggle)
	local me = Players.LocalPlayer
	local touch = UserInputService.TouchEnabled
	local party = { Members = {} }
	local self = {}
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "Party", Title = "Party", Icon = "Party", Set = Theme.Sets.Blue, Width = 1000, Height = 500 }, close)

	local function person(member)
		return Players:GetPlayerByUserId(member.UserId)
	end
	local function health(member)
		local player = person(member)
		return player and player:GetAttribute("PartyHealth") or 0
	end
	local function leads()
		return #party.Members == 0 or party.Leader == me.UserId
	end

	---------------------------------------------------------------- malé avatary nad mincemi
	local column = gui.Hud
	local row = New("Frame", { Name = "PartyRow", AnchorPoint = Vector2.new(1, touch and 0 or 1), Position = touch and UDim2.new(1, -2, 1, 12) or UDim2.new(1, -2, 0, -9), Size = UDim2.fromOffset(Parties.Most * (FACE + GAP), FACE + 11), BackgroundTransparency = 1, Visible = false, Parent = column }, { Theme.List("Horizontal", GAP, "Right", "Bottom") })
	local faces = {}
	local function drawRow()
		for _, item in pairs(faces) do
			item.Frame:Destroy()
		end
		faces = {}
		row.Visible = #party.Members > 0
		for index, member in ipairs(party.Members) do
			local frame = New("TextButton", { Name = "Face" .. index, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, LayoutOrder = index, Size = UDim2.fromOffset(FACE, FACE + 11), Parent = row })
			local avatar = Ask.Avatar({ Name = "Avatar", Size = UDim2.fromOffset(FACE, FACE), Parent = frame }, member.UserId, member.UserId == me.UserId and Theme.Coin or Theme.Brass, 2)
			if member.UserId == party.Leader then
				PartyPanel.Crown(frame, 14, UDim2.new(0.5, 0, 0, 1), 4)
			end
			local track = New("Frame", { Name = "Track", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Color3.fromRGB(59, 21, 24), BorderSizePixel = 0, Parent = frame }, { Theme.Corner(3), Theme.Stroke(Theme.Ink, 1.5, true) })
			local fill = New("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Good, BorderSizePixel = 0, Parent = track }, { Theme.Corner(3) })
			frame.Activated:Connect(function()
				self.Toggle()
			end)
			faces[member.UserId] = { Frame = frame, Fill = fill, Face = avatar.Face, Member = member }
		end
	end
	function self.Tick()
		for _, item in pairs(faces) do
			local value = health(item.Member)
			item.Fill.Size = UDim2.fromScale(value, 1)
			item.Fill.BackgroundColor3 = PartyPanel.Color(value)
			item.Face.ImageTransparency = value <= 0 and 0.6 or 0
		end
	end

	---------------------------------------------------------------- okno
	local sent = {} -- [UserId] = kdy byl pozvaný
	local function refresh()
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
		Theme.Pill({ Name = "Count", Parent = side }, { Text = math.max(1, #party.Members) .. " / " .. Parties.Most, TextSize = 22, Height = 46, Color = Theme.Gold })
		local members = #party.Members > 0 and party.Members or { { UserId = me.UserId, Name = me.DisplayName } }
		for index = 1, Parties.Most do
			local member = members[index]
			local place = New("Frame", { Name = "Place" .. index, Position = UDim2.fromOffset(0, (index - 1) * 92), Size = UDim2.fromOffset(590, 84), BackgroundColor3 = Theme.PanelDark, BackgroundTransparency = member and 0 or 0.5, BorderSizePixel = 0, Parent = body }, { Theme.Corner(12, true) })
			if not member then
				Theme.Label({ Text = "Free place", TextSize = 17, TextColor3 = Theme.Muted, Center = true, Size = UDim2.fromScale(1, 1), Parent = place })
				continue
			end
			local lead = #party.Members > 0 and member.UserId == party.Leader
			Ask.Avatar({ Name = "Avatar", Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(56, 56), Parent = place }, member.UserId)
			if lead then
				PartyPanel.Crown(place, 24, UDim2.fromOffset(44, 15), 4)
			end
			local player = person(member)
			Theme.Label({ Name = "Name", Text = member.Name .. (member.UserId == me.UserId and "  (you)" or ""), TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(88, 8), Size = UDim2.fromOffset(270, 26), Parent = place })
			local about = {}
			if member.Class then
				table.insert(about, member.Class)
			end
			if member.Level then
				table.insert(about, "level " .. member.Level)
			end
			if lead then
				table.insert(about, "party leader")
			end
			local where = player and player:GetAttribute("PartyPlace")
			if where then
				table.insert(about, where)
			end
			Theme.Label({ Name = "About", Text = #about > 0 and table.concat(about, ", ") or "Not in a party yet", TextSize = 14, TextColor3 = Theme.Muted, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(88, 32), Size = UDim2.fromOffset(290, 20), Parent = place })
			if #party.Members > 0 then
				local value = health(member)
				local track = New("Frame", { Name = "Track", Position = UDim2.fromOffset(88, 58), Size = UDim2.fromOffset(250, 11), BackgroundColor3 = Color3.fromRGB(59, 21, 24), BorderSizePixel = 0, Parent = place }, { Theme.Corner(4) })
				New("Frame", { Name = "Fill", Size = UDim2.fromScale(value, 1), BackgroundColor3 = PartyPanel.Color(value), BorderSizePixel = 0, Parent = track }, { Theme.Corner(4) })
			end
			if #party.Members > 0 and leads() and member.UserId ~= me.UserId then
				Theme.Button({ Name = "Lead", Position = UDim2.fromOffset(386, 22), Size = UDim2.fromOffset(112, 40), Parent = place }, Theme.Sets.Line, { Text = "Make leader", TextSize = 15, Radius = 10, Lip = 0 }, function()
					send("Lead", member.UserId)
				end)
				Theme.Button({ Name = "Kick", Position = UDim2.fromOffset(506, 22), Size = UDim2.fromOffset(68, 40), Parent = place }, Theme.Sets.Red, { Text = "Kick", TextSize = 15, Radius = 10, Lip = 0 }, function()
					send("Kick", member.UserId)
				end)
			end
		end
		if #party.Members > 0 then
			Theme.Button({ Name = "Leave", Position = UDim2.fromOffset(0, 376), Size = UDim2.fromOffset(180, 44), Parent = body }, Theme.Sets.Red, { Text = "Leave party", TextSize = 18, Radius = 12, Lip = 4 }, function()
				send("Leave")
			end)
		end
		Theme.Text({ Name = "Tip", Text = "When the leader goes into a cave or a tunnel, everybody else can follow with one click.", TextSize = 15, TextColor3 = Theme.Muted, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(#party.Members > 0 and 196 or 4, 376), Size = UDim2.fromOffset(#party.Members > 0 and 394 or 580, 44), Parent = body })

		-- Kdo je na serveru a dá se pozvat.
		local list = New("ScrollingFrame", { Name = "People", Position = UDim2.fromOffset(608, 0), Size = UDim2.new(1, -608, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = Theme.Brass, Parent = body }, { Theme.Corner(12, true), Theme.List("Vertical", 8, "Center", "Top"), New("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }) })
		Theme.Heading({ Name = "Head", LayoutOrder = 0, Text = "Players here", TextSize = 19, TextColor3 = Theme.Coin, Center = true, Size = UDim2.new(1, -24, 0, 26), Parent = list })
		local some = false
		for index, player in ipairs(Players:GetPlayers()) do
			if player ~= me and not (player:GetAttribute("Party") and player:GetAttribute("Party") == me:GetAttribute("Party")) then
				some = true
				local line = New("Frame", { Name = player.Name, LayoutOrder = index, Size = UDim2.new(1, -24, 0, 58), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = list }, { Theme.Corner(10, true) })
				Ask.Avatar({ Name = "Avatar", Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(40, 40), Parent = line }, player.UserId)
				local stats = player:FindFirstChild("leaderstats")
				Theme.Label({ Name = "Name", Text = player.DisplayName, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(60, 7), Size = UDim2.new(1, -160, 0, 24), Parent = line })
				Theme.Label({ Text = "Level " .. (stats and stats:FindFirstChild("Level") and stats.Level.Value or "?"), TextSize = 14, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(60, 30), Size = UDim2.new(1, -160, 0, 18), Parent = line })
				local taken, asked = player:GetAttribute("Party") ~= nil, os.clock() - (sent[player.UserId] or -math.huge) < Parties.Answer
				local can = leads() and not taken and not asked and #party.Members < Parties.Most
				Theme.Button({ Name = "Invite", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(88, 36), Parent = line }, can and Theme.Sets.Green or Theme.Sets.Grey, { Text = taken and "In a party" or asked and "Sent" or "Invite", TextSize = taken and 13 or 15, Radius = 10, Lip = 0 }, can and function()
					sent[player.UserId] = os.clock()
					send("Invite", player.UserId)
					refresh()
				end or nil)
			end
		end
		if not some then
			Theme.Text({ Name = "Alone", LayoutOrder = 1, Text = "Nobody else is here right now. Invite your friends to the game!", TextSize = 16, Center = true, Size = UDim2.new(1, -36, 0, 80), Parent = list })
		end
	end

	-- info = { Leader, Members = { { UserId, Name, Level, Class } } }.
	function self.Set(info)
		party = info
		drawRow()
		self.Tick()
		refresh()
	end
	function self.Invited(userId)
		sent[userId] = os.clock()
	end
	self.Close = close
	function self.Toggle()
		if Motion.IsOpen(window) then
			close()
			return
		end
		Motion.Open(window)
		onToggle("Party")
		refresh()
	end
	function self.Start()
		task.spawn(function()
			local round = 0
			while true do
				self.Tick()
				round += 1
				if round % 6 == 0 then
					refresh() -- zdraví, místa a noví hráči
				end
				task.wait(0.4)
			end
		end)
	end
	return self
end

return PartyPanel
