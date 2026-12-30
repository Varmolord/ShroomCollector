-- Úvodní obrazovka: logo, Play, nastavení, ovládání a credits. V pozadí je vidět vesnice.
-- Okno s nastavením jde otevřít i ze hry (tlačítko pod HUD).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Settings = require(Modules:WaitForChild("Settings"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Options = require(script.Parent:WaitForChild("Options"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Menu = {}

local New = Theme.New
local BIND = "ShroomMenuCamera"
-- Kamera se pohupuje kolem nejhezčího záběru: fontána, hostinec a za ním obří strom.
local VIEW_ANGLE, VIEW_SWING, VIEW_SPEED = 2.36, 0.3, 0.09
local VIEW_RADIUS, VIEW_HEIGHT = 34, 15
local FADE_SECONDS = 0.35
local CREAM = Color3.fromRGB(255, 246, 226)

-- Kdo hru dělá. První řádek doplní hra podle toho, komu na Robloxu patří.
Menu.Credits = {
	{ "Created by", "Varmolord" },
	{ "Ideas and design", "Varmolord" },
	{ "Code, 3D models and sounds", "Made with Claude" },
	{ "Font", "Fredoka One" },
	{ "Special thanks", "You, for playing!" },
}

local KEYS = {
	{ "W A S D", "Walk around" },
	{ "Shift", "Run" },
	{ "Click", "Pick mushrooms, hit bosses" },
	{ "E", "Talk, trade, open doors" },
	{ "F", "Cast your rod by the water" },
	{ "G", "Use snail slime" },
}
local TOUCH_KEYS = {
	{ "Left thumb", "Walk around" },
	{ "Run", "Run faster" },
	{ "Tap", "Pick mushrooms, hit bosses" },
	{ "Bubble", "Tap it to talk, trade or open doors" },
	{ "Cast", "Fish by the water" },
}
local TIPS = {
	{ "Pick", "ShroomA" },
	{ "Sell", "Coin" },
	{ "Upgrade", "IconPack" },
	{ "Explore", "ArrowSign" },
}

-- Kde je kamera v čase t. ground(x, z) = výška terénu.
function Menu.CameraAt(t, ground)
	local angle = VIEW_ANGLE + math.sin(t * VIEW_SPEED) * VIEW_SWING
	local middle = ground(0, 0)
	local x, z = math.cos(angle) * VIEW_RADIUS, math.sin(angle) * VIEW_RADIUS
	local from = Vector3.new(x, math.max(middle, ground(x, z)) + VIEW_HEIGHT + math.sin(t * 0.21) * 1.5, z)
	-- Dívá se přes náves na domky na druhé straně.
	return from, Vector3.new(-x * 0.55, middle + 8, -z * 0.55)
end

local function controls()
	local ok, result = pcall(function()
		return require(Players.LocalPlayer.PlayerScripts.PlayerModule):GetControls()
	end)
	return ok and result or nil
end

---------------------------------------------------------------- okna
local function buildSettings(gui, onToggle)
	local window, body
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body = Theme.Window(gui, { Name = "SettingsWindow", Title = "Settings", Icon = "IconGear", Set = Theme.Sets.Blue, Width = 700, Height = 436 }, close)

	local refreshers = {}
	for index, info in ipairs(Settings.List) do
		local row = New("Frame", { Name = info.Id, Position = UDim2.fromOffset(0, (index - 1) * 74), Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(18) })
		Theme.Label({ Name = "Title", Text = info.Name, TextSize = 23, Position = UDim2.fromOffset(20, info.Text and 10 or 20), Size = UDim2.fromOffset(260, 26), Parent = row })
		if info.Text then
			Theme.Text({ Text = info.Text, TextSize = 14, Position = UDim2.fromOffset(20, 38), Size = UDim2.new(1, -170, 0, 20), Parent = row })
		end
		if info.Kind == "Slider" then
			local function nudge(by)
				Options.Set(info.Id, Options.Get(info.Id) + by)
			end
			Theme.Button({ Name = "Less", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -318, 0.5, 0), Size = UDim2.fromOffset(48, 46), Parent = row }, Theme.Sets.Grey, { Text = "-", TextSize = 28, Radius = 14, Lip = 5 }, function()
				nudge(-1)
			end)
			local bar, fill, label = Theme.Bar({ Name = "Level", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -74, 0.5, 0), Size = UDim2.fromOffset(236, 34), Parent = row }, Theme.Sets.Green.Main, Theme.Sets.Green.Light, 18)
			Theme.Button({ Name = "More", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(48, 46), Parent = row }, Theme.Sets.Grey, { Text = "+", TextSize = 28, Radius = 14, Lip = 5 }, function()
				nudge(1)
			end)
			-- Na pruh se dá i rovnou kliknout.
			local touch = New("TextButton", { Name = "Pick", BackgroundTransparency = 1, Text = "", ZIndex = 5, Size = UDim2.fromScale(1, 1), Parent = bar })
			touch.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					Options.Set(info.Id, (input.Position.X - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X) * Settings.Steps)
				end
			end)
			table.insert(refreshers, function()
				local value = Options.Get(info.Id)
				label.Text = value == 0 and "Off" or value * 100 / Settings.Steps .. "%"
				Theme.Fill(fill, value / Settings.Steps)
			end)
		else
			local switch, face = nil, nil
			switch, face = Theme.Button({ Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(110, 46), Parent = row }, Theme.Sets.Green, { Text = "On", TextSize = 22, Radius = 14, Lip = 5 }, function()
				Options.Set(info.Id, not Options.Get(info.Id))
			end)
			table.insert(refreshers, function()
				local on = Options.Get(info.Id)
				Theme.Paint(face, on and Theme.Sets.Green or Theme.Sets.Grey)
				switch:FindFirstChild("Caption", true).Text = on and "On" or "Off"
			end)
		end
	end
	local function refresh()
		for _, fn in ipairs(refreshers) do
			fn()
		end
	end
	Options.Changed(refresh)
	refresh()
	return window, close
end

local function buildHelp(gui, onToggle)
	local window, body
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body = Theme.Window(gui, { Name = "HelpWindow", Title = "How to play", Icon = "IconBook", Set = Theme.Sets.Gold, Width = 760, Height = 444 }, close)
	-- Koloběh hry ve čtyřech obrázcích.
	for index, tip in ipairs(TIPS) do
		local card = New("Frame", { Name = tip[1], Position = UDim2.new((index - 1) * 0.25, index > 1 and 6 or 0, 0, 0), Size = UDim2.new(0.25, -10, 0, 118), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(20) })
		Icons.SpinOnHover(card, Icons.Model(tip[2], { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(80, 80), Parent = card }))
		Theme.Label({ Text = index .. ". " .. tip[1], TextSize = 20, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -8), Size = UDim2.new(1, 0, 0, 24), Parent = card })
	end
	local keys = UserInputService.TouchEnabled and TOUCH_KEYS or KEYS
	for index, key in ipairs(keys) do
		local y = 132 + (index - 1) * 41
		local cap = Theme.Block({ Name = "Key", Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(136, 34), Parent = body }, { Main = CREAM, Dark = Color3.fromRGB(200, 186, 156), Light = Theme.White }, 11, 5, 2)
		Theme.Label({ Text = key[1], TextSize = 18, TextColor3 = Theme.Ink, Center = true, Size = UDim2.new(1, 0, 1, -4), Parent = cap })
		Theme.Label({ Text = key[2], TextSize = 20, Position = UDim2.fromOffset(154, y), Size = UDim2.new(1, -154, 0, 32), Parent = body })
	end
	return window, close
end

local function buildCredits(gui, onToggle)
	local window, body
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body = Theme.Window(gui, { Name = "CreditsWindow", Title = "Credits", Icon = "IconStar", Set = Theme.Sets.Purple, Width = 620, Height = 412 }, close)
	local creator = nil
	for index, line in ipairs(Menu.Credits) do
		local y = (index - 1) * 68
		Theme.Label({ Text = line[1], TextSize = 17, TextColor3 = Theme.Teal, Center = true, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 22), Parent = body })
		local name = Theme.Label({ Name = "Name" .. index, Text = line[2], TextSize = 27, Outline = 2, Center = true, Position = UDim2.fromOffset(0, y + 22), Size = UDim2.new(1, 0, 0, 32), Parent = body })
		creator = creator or name
	end
	-- Jméno autora podle vlastníka hry na Robloxu.
	task.spawn(function()
		pcall(function()
			if game.CreatorType == Enum.CreatorType.Group then
				creator.Text = game:GetService("GroupService"):GetGroupInfoAsync(game.CreatorId).Name
			elseif game.CreatorId > 0 then
				creator.Text = Players:GetNameFromUserIdAsync(game.CreatorId)
			end
		end)
	end)
	return window, close
end

---------------------------------------------------------------- úvodní obrazovka
-- hudGui = rozhraní hry, které se do stisku Play schová. onToggle hlásí okno nastavení hře.
function Menu.Create(hudGui, onToggle, onPlay)
	local gui = Instance.new("ScreenGui")
	gui.Name = "ShroomMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local self = { Gui = gui, Shown = true }
	-- Celoplošné tlačítko: klikání v menu nesmí sbírat houby za ním. Modal uvolní myš.
	local shade = New("TextButton", { Name = "Shade", Text = "", AutoButtonColor = false, Modal = true, BackgroundColor3 = Color3.fromRGB(12, 28, 26), BackgroundTransparency = 0.72, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })
	local title = New("Frame", { Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 530), BackgroundTransparency = 1, ZIndex = 2, Parent = gui }, { New("UIScale", { Name = "Scale" }) })

	-- Logo: nápis se stínem a houby po stranách.
	local logo = New("Frame", { Name = "Logo", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(700, 220), BackgroundTransparency = 1, Parent = title })
	local function word(text, y, size, color)
		for layer, shift in ipairs({ 8, 0 }) do
			Theme.Label({ Name = text .. layer, Text = text, TextSize = size, TextColor3 = layer == 1 and Theme.Ink or color, Outline = 7, Center = true, ZIndex = layer + 1, Position = UDim2.fromOffset(0, y + shift), Size = UDim2.new(1, 0, 0, size), Parent = logo })
		end
	end
	word("Shroom", 0, 118, Color3.fromRGB(255, 112, 92))
	word("Collector", 108, 92, CREAM)
	for _, side in ipairs({ { "Red", 0, -12 }, { "Rainbow", 1, 12 } }) do
		local shroom = Icons.Mushroom(side[1], { Name = "Shroom" .. side[1], AnchorPoint = Vector2.new(side[2], 0), Position = UDim2.new(side[2], 0, 0, 26), Size = UDim2.fromOffset(170, 170), Rotation = side[3], ZIndex = 5, Parent = logo })
		Icons.SpinAlways(shroom)
	end

	local windows, closers, opened = {}, {}, nil
	local function toggled(name)
		return function(state)
			if state then
				local before = opened
				opened = name
				if before and before ~= name then
					closers[before]()
				end
			elseif opened == name then
				opened = nil
			end
			title.Visible = self.Shown and opened == nil
			if name == "Settings" and not self.Shown then
				onToggle(state)
			end
		end
	end
	windows.Settings, closers.Settings = buildSettings(gui, toggled("Settings"))
	windows.Help, closers.Help = buildHelp(gui, toggled("Help"))
	windows.Credits, closers.Credits = buildCredits(gui, toggled("Credits"))

	local function open(name)
		if Motion.IsOpen(windows[name]) then
			closers[name]()
		else
			Motion.Open(windows[name])
			toggled(name)(name)
		end
	end
	self.OpenSettings = function()
		open("Settings")
	end
	self.CloseSettings = closers.Settings

	local play, playFace = Theme.Button({ Name = "Play", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 262), Size = UDim2.fromOffset(360, 112), Parent = title }, Theme.Sets.Green, { Text = "Play", TextSize = 58, Icon = "IconPack", IconSize = 78, Radius = 34, Lip = 12 }, function()
		self.Play()
	end)
	local progress = Theme.Pill({ Name = "Progress", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 392), Visible = false, Parent = title }, { Icon = "IconStar", Text = "", TextSize = 20, Height = 42, Border = true })
	for index, info in ipairs({ { "Settings", "Settings", "Blue", "IconGear" }, { "Help", "How to play", "Gold" }, { "Credits", "Credits", "Purple" } }) do
		Theme.Button({ Name = info[1], AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, (index - 2) * 222, 0, 456), Size = UDim2.fromOffset(206, 70), Parent = title }, Theme.Sets[info[3]], { Text = info[2], Icon = info[4], IconSize = 42, TextSize = 26, Radius = 22, Lip = 8 }, function()
			open(info[1])
		end)
	end

	-- Přechod do hry přes krátké zatmění.
	local curtain = New("Frame", { Name = "Curtain", BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 60, Visible = false, Parent = gui })

	function self.Update(state)
		if not self.Shown then
			return
		end
		local found = 0
		for id in pairs(state.Dex or {}) do
			if Items.IsMushroom(id) then
				found += 1
			end
		end
		local new = state.Level <= 1 and found == 0
		progress.Visible = not new
		progress.Caption.Text = "Level " .. state.Level .. "  |  " .. Theme.Number(state.Coins) .. " coins  |  " .. found .. " / " .. Menu.Species .. " shrooms"
	end

	function self.Rescale(titleScale, windowScale)
		Motion.SetScale(title, titleScale)
		for _, window in pairs(windows) do
			Motion.SetScale(window, windowScale)
		end
	end

	-- Hra pod menu: HUD, nápovědy u postav, chůze a kamera počkají.
	local function setGame(on)
		hudGui.Enabled = on
		ProximityPromptService.Enabled = on
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, on)
		end)
		local walk = controls()
		if walk then
			if on then
				walk:Enable()
			else
				walk:Disable()
			end
		end
	end

	local leaving = false
	function self.Play()
		if leaving or not self.Shown then
			return
		end
		leaving = true
		Sounds.Play("GuideDone")
		curtain.Visible = true
		TweenService:Create(curtain, TweenInfo.new(FADE_SECONDS), { BackgroundTransparency = 0 }):Play()
		task.delay(FADE_SECONDS, function()
			self.Shown = false
			RunService:UnbindFromRenderStep(BIND)
			local camera = workspace.CurrentCamera
			local character = Players.LocalPlayer.Character
			camera.CameraType = Enum.CameraType.Custom
			camera.CameraSubject = character and character:FindFirstChildOfClass("Humanoid") or camera.CameraSubject
			title.Visible, shade.Visible, shade.Modal = false, false, false
			setGame(true)
			if onPlay then
				onPlay()
			end
			TweenService:Create(curtain, TweenInfo.new(FADE_SECONDS * 1.6), { BackgroundTransparency = 1 }):Play()
			task.delay(FADE_SECONDS * 1.6, function()
				curtain.Visible = false
			end)
		end)
	end

	function self.Start()
		setGame(false)
		local start = os.clock()
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, function()
			local t = os.clock() - start
			local from, to = Menu.CameraAt(t, WorldMap.Height)
			local camera = workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = CFrame.lookAt(from, to)
			logo.Position = UDim2.new(0.5, 0, 0, math.sin(t * 1.4) * 6)
			playFace.Rotation = math.sin(t * 2.2) * 0.8
		end)
		-- Ovládání postavy se načítá zvlášť, proto se vypnutí pro jistotu zopakuje.
		task.delay(2, function()
			if self.Shown and not leaving then
				setGame(false)
			end
		end)
	end

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return self
end

Menu.Species = 0
for _ in pairs(MushroomData) do
	Menu.Species += 1
end

return Menu
