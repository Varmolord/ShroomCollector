-- Úvodní obrazovka: vlevo jméno hry a Play, za nimi pomalé záběry na vesnici. Nováčkovi se po kliknutí nabídne tutorial.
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
local Classes = require(Modules:WaitForChild("Classes"))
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
-- Záběry se střídají a mezi nimi se obraz na chvilku setmí: { odkud, kam dojede, kam se dívá na začátku a na konci }.
-- Výška je nad zemí. To hlavní je vždycky vpravo, vlevo leží nápis.
local SHOTS = {
	{ { -24, 13, 36 }, { -34, 12, 22 }, { 18, 6, -14 }, { 14, 6, -18 } }, -- kašna, kotel a stánek
	{ { 32, 11.5, -53 }, { 41, 11.5, -48 }, { 76, 8, -34 }, { 86, 8, -26 } }, -- ulička od Mabel k hospodě
	{ { -44, 42, -74 }, { -26, 38, -82 }, { 26, 4, 4 }, { 32, 4, 0 } }, -- celé město shora
}
local SHOT_SECONDS, DARK_SECONDS = 15, 0.9
-- V místech bez vesnice kamera krouží kolem bodu, kde hráč začíná.
local VIEW_ANGLE, VIEW_SWING, VIEW_SPEED = 2.36, 0.3, 0.09
local VIEW_RADIUS, VIEW_HEIGHT = 34, 15
local FADE_SECONDS = 0.35
local CREAM = Color3.fromRGB(255, 246, 226)

-- Kde je kamera v čase t, kam se dívá a jak moc je obraz setmělý (0 až 1). ground(x, z) = výška terénu.
function Menu.CameraAt(t, ground)
	if Places.Has("Forest") then
		local index, inside = math.floor(t / SHOT_SECONDS) % #SHOTS + 1, t % SHOT_SECONDS
		local shot, k = SHOTS[index], inside / SHOT_SECONDS
		local function point(from, to)
			local x, y, z = from[1] + (to[1] - from[1]) * k, from[2] + (to[2] - from[2]) * k, from[3] + (to[3] - from[3]) * k
			return Vector3.new(x, ground(x, z) + y, z)
		end
		local dark = math.max(t < SHOT_SECONDS and 0 or 1 - inside / DARK_SECONDS, 1 - (SHOT_SECONDS - inside) / DARK_SECONDS, 0)
		return point(shot[1], shot[2]), point(shot[3], shot[4]), dark
	end
	local angle = VIEW_ANGLE + math.sin(t * VIEW_SPEED) * VIEW_SWING
	local homeX, homeZ = Places.Home()
	local middle = ground(homeX, homeZ)
	local x, z = math.cos(angle) * VIEW_RADIUS, math.sin(angle) * VIEW_RADIUS
	local from = Vector3.new(homeX + x, math.max(middle, ground(homeX + x, homeZ + z)) + VIEW_HEIGHT + math.sin(t * 0.21) * 1.5, homeZ + z)
	return from, Vector3.new(homeX - x * 0.55, middle + 8, homeZ - z * 0.55), 0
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
	Theme.Text({ Text = "Do you want a short tutorial? You get a class, a weapon that suits it and a backpack. Then I will show you around.", TextSize = 18, TextColor3 = Theme.White, Position = UDim2.fromOffset(214, 90), Size = UDim2.new(1, -240, 0, 100), Parent = window })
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
	local shade = New("TextButton", { Name = "Shade", Text = "", AutoButtonColor = false, Modal = true, BackgroundColor3 = Color3.fromRGB(12, 28, 26), BackgroundTransparency = 0.9, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })
	-- Setmění vlevo, aby byl nápis čitelný nad jakýmkoli záběrem.
	New("Frame", { Name = "Veil", BackgroundColor3 = Color3.fromRGB(8, 20, 19), BorderSizePixel = 0, Size = UDim2.fromScale(0.72, 1), Parent = shade }, {
		New("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.45, 0.45), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	local title = New("Frame", { Name = "Title", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.07, 0, 0.5, 0), Size = UDim2.fromOffset(620, 430), BackgroundTransparency = 1, ZIndex = 2, Parent = gui }, { New("UIScale", { Name = "Scale" }) })

	-- Jméno hry: patkové písmo, pod ním mosazná linka s kosočtvercem. Stejné je na načítací obrazovce.
	local logo = New("Frame", { Name = "Logo", Size = UDim2.fromOffset(620, 220), BackgroundTransparency = 1, Parent = title })
	Theme.Heading({ Name = "First", Text = "Forest", TextSize = 104, TextColor3 = CREAM, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 112), Parent = logo })
	Theme.Heading({ Name = "Second", Text = "Exploration", TextSize = 68, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(3, 104), Size = UDim2.new(1, 0, 0, 80), Parent = logo })
	New("Frame", { Name = "Line", BackgroundColor3 = Theme.Brass, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 202), Size = UDim2.fromOffset(400, 2), Parent = logo })
	New("Frame", { Name = "Gem", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Theme.Brass, BorderSizePixel = 0, Position = UDim2.fromOffset(204, 203), Size = UDim2.fromOffset(12, 12), Rotation = 45, Parent = logo })
	local who = Theme.Label({ Name = "Who", Text = "", TextSize = 19, TextColor3 = Color3.fromRGB(206, 220, 212), Position = UDim2.fromOffset(4, 222), Size = UDim2.new(1, 0, 0, 26), Parent = title })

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

	local play = Theme.Button({ Name = "Play", Position = UDim2.fromOffset(4, 276), Size = UDim2.fromOffset(330, 92), Parent = title }, Theme.Sets.Gold, { Text = "Play", TextSize = 46, Radius = 18, Lip = 8 }, function()
		self.Play()
	end)
	New("UIScale", { Name = "Pulse", Parent = play })
	-- Přechod do hry přes krátké zatmění.
	local curtain = New("Frame", { Name = "Curtain", BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 60, Visible = false, Parent = gui })

	local new = false -- hráč, který ještě nehrál
	local ask = nil
	function self.Update(state)
		new = state.NewPlayer == true
		-- Kdo už hrál, vidí, za koho pokračuje.
		local class = Classes.Get(state.Class)
		who.Text = not new and state.Level and "Level " .. state.Level .. (class and " " .. class.Name:lower() or "") .. ", welcome back" or "Welcome to Mosswood Forest"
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
		curtain.ZIndex, curtain.BackgroundTransparency = 60, 1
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
			local from, to, dark = Menu.CameraAt(t, WorldMap.Height)
			local camera = workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = CFrame.lookAt(from, to)
			if not leaving then
				curtain.Visible, curtain.BackgroundTransparency, curtain.ZIndex = dark > 0, 1 - dark, 1
			end
			play.Pulse.Scale = 1 + math.sin(t * 2.4) * 0.012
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
