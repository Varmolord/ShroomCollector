-- Úvodní obrazovka: logo a Play. Nováčkovi se po kliknutí nabídne tutorial. V pozadí je vidět vesnice.
-- Okno s nastavením se otevírá ze hry.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Places = require(Modules:WaitForChild("Places"))
local Settings = require(Modules:WaitForChild("Settings"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Options = require(script.Parent:WaitForChild("Options"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local PlayerList = require(script.Parent:WaitForChild("PlayerList"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Menu = {}

local New = Theme.New
local BIND = "ShroomMenuCamera"
-- Kamera se pohupuje kolem nejhezčího záběru: fontána, hostinec a za ním obří strom.
local VIEW_ANGLE, VIEW_SWING, VIEW_SPEED = 2.36, 0.3, 0.09
local VIEW_RADIUS, VIEW_HEIGHT = 34, 15
local FADE_SECONDS = 0.35
local CREAM = Color3.fromRGB(255, 246, 226)

-- Kde je kamera v čase t. ground(x, z) = výška terénu.
function Menu.CameraAt(t, ground)
	local angle = VIEW_ANGLE + math.sin(t * VIEW_SPEED) * VIEW_SWING
	-- V place bez vesnice krouží kolem místa, kde hráč začíná.
	local homeX, homeZ = 0, 0
	if not Places.Has("Forest") then
		homeX, homeZ = Places.Home()
	end
	local middle = ground(homeX, homeZ)
	local x, z = math.cos(angle) * VIEW_RADIUS, math.sin(angle) * VIEW_RADIUS
	local from = Vector3.new(homeX + x, math.max(middle, ground(homeX + x, homeZ + z)) + VIEW_HEIGHT + math.sin(t * 0.21) * 1.5, homeZ + z)
	-- Dívá se přes náves na domky na druhé straně.
	return from, Vector3.new(homeX - x * 0.55, middle + 8, homeZ - z * 0.55)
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
		if info.Hidden then
			continue
		end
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

-- Nováčkovi se před první hrou nabídne tutorial. answer(true) = chce ho.
local function buildAsk(gui, answer)
	local window = Theme.Block({ Name = "Ask", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 316), Visible = false, ZIndex = 12, Parent = gui }, Theme.Sets.Panel, 34, 9, 4)
	New("UIScale", { Name = "Scale", Parent = window })
	Icons.Model("QuestMaster", { Name = "Barkley", Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(190, 190), Parent = window })
	Theme.Label({ Name = "Title", Text = "New here?", TextSize = 40, Outline = 3.5, Position = UDim2.fromOffset(214, 34), Size = UDim2.new(1, -230, 0, 46), Parent = window })
	Theme.Text({ Text = "Do you want a short tutorial? I will show you how to pick mushrooms, sell them, find the shop and get your first quest.", TextSize = 18, TextColor3 = Theme.White, Position = UDim2.fromOffset(214, 90), Size = UDim2.new(1, -240, 0, 100), Parent = window })
	Theme.Button({ Name = "Yes", Position = UDim2.fromOffset(24, 214), Size = UDim2.fromOffset(330, 76), Parent = window }, Theme.Sets.Green, { Text = "Yes, show me!", TextSize = 28, Radius = 24, Lip = 8 }, function()
		answer(true)
	end)
	Theme.Button({ Name = "No", Position = UDim2.fromOffset(370, 214), Size = UDim2.fromOffset(226, 76), Parent = window }, Theme.Sets.Grey, { Text = "No, thanks", TextSize = 24, Radius = 24, Lip = 8 }, function()
		answer(false)
	end)
	return window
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
	local title = New("Frame", { Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 420), BackgroundTransparency = 1, ZIndex = 2, Parent = gui }, { New("UIScale", { Name = "Scale" }) })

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

	local play, playFace = Theme.Button({ Name = "Play", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 280), Size = UDim2.fromOffset(420, 132), Parent = title }, Theme.Sets.Green, { Text = "Play", TextSize = 68, Icon = "IconPack", IconSize = 92, Radius = 34, Lip = 12 }, function()
		self.Play()
	end)
	-- Přechod do hry přes krátké zatmění.
	local curtain = New("Frame", { Name = "Curtain", BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 60, Visible = false, Parent = gui })

	local new = false -- hráč, který ještě nehrál
	local ask = nil
	function self.Update(state)
		new = state.NewPlayer == true
	end

	function self.Rescale(titleScale, windowScale)
		Motion.SetScale(title, titleScale)
		Motion.SetScale(ask, titleScale)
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
			-- Životy a sloty 1 až 9 má hra vlastní.
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			if PlayerList.Own() then
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			end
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

	-- choice = odpověď na nabídku tutorialu, nil = nikdo se neptal.
	local leaving = false
	function self.Play(choice)
		if leaving or not self.Shown then
			return
		end
		if new and choice == nil then
			title.Visible, ask.Visible = false, true
			Sounds.Play("UiOpen")
			Motion.PopIn(ask)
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
			title.Visible, ask.Visible, shade.Visible, shade.Modal = false, false, false, false
			setGame(true)
			if onPlay then
				onPlay(choice)
			end
			TweenService:Create(curtain, TweenInfo.new(FADE_SECONDS * 1.6), { BackgroundTransparency = 1 }):Play()
			task.delay(FADE_SECONDS * 1.6, function()
				curtain.Visible = false
			end)
		end)
	end

	ask = buildAsk(gui, function(choice)
		self.Play(choice)
	end)

	-- Kdo přišel tunelem z jiného kraje, už hraje. Menu by ho jen zdržovalo.
	local function cameByTunnel()
		local ok, sent = pcall(function()
			return TeleportService:GetLocalPlayerTeleportData()
		end)
		return ok and type(sent) == "table" and sent.From ~= nil
	end

	function self.Start()
		if cameByTunnel() then
			self.Shown = false
			title.Visible, shade.Visible, shade.Modal = false, false, false
			setGame(true)
			return
		end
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

return Menu
