-- Rybaření u hráče: tlačítko k nahození, vykřičník při záběru, souboj s rybou a karta úlovku.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Fishing = require(Modules:WaitForChild("Fishing"))
local Items = require(Modules:WaitForChild("Items"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local FishingGame = {}

local New = Theme.New
local TRACK = 500
local CARD_SECONDS = 4.5
local HINT_SECONDS = 7
local REASONS = {
	late = "Too slow! It swam away",
	early = "Too early! Wait for the splash",
	lost = "It got away...",
}

local current = nil -- otevřené rozhraní, Effects mu předává zprávy ze serveru

function FishingGame.Play(info)
	if current and info.Player == Players.LocalPlayer then
		current.Phase(info)
	end
end

function FishingGame.Create(gui)
	local touch = UserInputService.TouchEnabled
	local key = touch and "" or " [F]"
	local self = {}
	local state, phase, spot, reel, rod, since = nil, "Idle", nil, nil, nil, 0
	local holding, hinted, busy = false, nil, false

	local root = New("Frame", { Name = "Fishing", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -192), Size = UDim2.fromOffset(560, 170), BackgroundTransparency = 1, Parent = gui }, { New("UIScale", { Name = "Scale" }) })

	-- Velké tlačítko: nahodit, zaseknout, držet.
	local button = Theme.Button({ Name = "Cast", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(250, 58), Visible = false, Parent = root }, Theme.Sets.Blue, { Text = "Cast" .. key, TextSize = 23, Radius = 20, Lip = 6 }, function()
		self.Press()
	end)
	local caption = button:FindFirstChild("Caption", true)
	local note = Theme.Pill({ Name = "Note", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Visible = false, Parent = root }, { Text = "", TextSize = 20, Height = 40, Border = true, Outline = 2 })
	-- Přepínač návnady vedle nahazování: sliz na háček.
	local bait, baitFace = Theme.Button({ Name = "Bait", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 134, 1, 0), Size = UDim2.fromOffset(150, 58), Visible = false, Parent = root }, Theme.Sets.Grey, { Radius = 20, Lip = 6 }, function()
		task.spawn(function()
			Remotes.Action:InvokeServer("bait")
		end)
	end)
	Icons.Supply("Slime", { Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(42, 42), Parent = baitFace })
	local baitText = Theme.Label({ Name = "Text", Text = "", TextSize = 17, Outline = 2, TextWrapped = true, Position = UDim2.fromOffset(54, 4), Size = UDim2.new(1, -60, 1, -14), Parent = baitFace })
	local alarm = Theme.Label({ Name = "Alarm", Text = "!", TextSize = 92, TextColor3 = Theme.Gold, Outline = 6, Center = true, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -62), Size = UDim2.fromOffset(120, 100), Visible = false, Parent = root })

	-- Souboj: ryba jezdí po dráze, hráč nad ní drží zelené pole.
	local panel = Theme.Block({ Name = "Reel", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(TRACK + 40, 158), Visible = false, Parent = root }, Theme.Sets.Card, 26, 0)
	Theme.Label({ Name = "Help", Text = touch and "Hold anywhere to move right. Keep the fish in the green" or "Hold F or the mouse to move right. Keep the fish in the green", TextSize = 16, Center = true, Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, 0, 0, 22), Parent = panel })
	local track = New("Frame", { Name = "Track", Position = UDim2.fromOffset(20, 38), Size = UDim2.fromOffset(TRACK, 62), BackgroundColor3 = Color3.fromRGB(34, 92, 128), BorderSizePixel = 0, ClipsDescendants = true, Parent = panel }, { Theme.Corner(20), Theme.Stroke(Theme.Ink, 3, true) })
	local zone = New("Frame", { Name = "Zone", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.3, 0, 1, -8), BackgroundColor3 = Theme.Sets.Green.Main, BorderSizePixel = 0, Parent = track }, { Theme.Corner(16) })
	local fish = Icons.Item("FishTrout", { Name = "Fish", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(74, 58), ZIndex = 3, Parent = track }, true)
	local _, fill = Theme.Bar({ Name = "Progress", Position = UDim2.fromOffset(20, 112), Size = UDim2.fromOffset(TRACK, 28), Parent = panel }, Theme.Sets.Gold.Main, Theme.Sets.Gold.Light, 1)

	local function say(text, seconds)
		note.Caption.Text = text
		note.Visible = true
		Motion.PopIn(note)
		local mine = os.clock()
		since = mine
		task.delay(seconds, function()
			if since == mine then
				note.Visible = false
			end
		end)
	end

	local function show()
		button.Visible = phase == "Idle" and spot ~= nil and rod ~= nil and not note.Visible or phase == "Bite"
		local using = Players.LocalPlayer:GetAttribute("Bait") == true
		bait.Visible = button.Visible and phase == "Idle" and state ~= nil and (state.Slime or 0) > 0
		baitText.Text = using and "Bait on" or "Use slime"
		Theme.Paint(baitFace, using and Theme.Sets.Green or Theme.Sets.Grey)
		alarm.Visible = phase == "Bite"
		panel.Visible = phase == "Reel"
		caption.Text = (phase == "Bite" and "Pull!" or "Cast") .. key
	end

	local function finish(caught)
		reel = nil
		-- Když zprávu server zahodí (moc rychle po jiné), pošle se znovu.
		task.spawn(function()
			for _ = 1, 4 do
				if phase ~= "Reel" then
					return
				end
				Remotes.Action:InvokeServer("land", caught)
				task.wait(0.25)
			end
		end)
	end

	function self.Press()
		if busy then
			return
		end
		if phase == "Idle" and spot and rod then
			busy = true
			task.spawn(function()
				Remotes.Action:InvokeServer("cast", spot)
				busy = false
			end)
		elseif phase == "Bite" or phase == "Wait" then
			busy = true
			task.spawn(function()
				local fight = Remotes.Action:InvokeServer("hook")
				busy = false
				if fight and rod and phase ~= "Idle" then
					phase = "Reel"
					reel = Fishing.NewReel(rod, fight)
					zone.Size = UDim2.new(reel.Width, 0, 1, -8)
					show()
					Motion.PopIn(panel)
				end
			end)
		end
	end

	-- Prut vybraný v rychlé liště.
	function self.Use()
		if phase == "Idle" and not spot then
			say("Stand by the water and face it to cast", 2.5)
			show()
			return
		end
		self.Press()
	end

	-- Má hráč prut v ruce, nebo může hned nahodit?
	function self.Busy()
		return phase ~= "Idle"
	end
	function self.Ready()
		return phase ~= "Idle" or spot ~= nil and rod ~= nil
	end

	function self.Phase(info)
		if info.Phase == "Cast" then
			phase = "Wait"
			say("Wait for a bite...", 60)
		elseif info.Phase == "Bite" then
			phase = "Bite"
			note.Visible = false
			Motion.PopIn(alarm)
			Sounds.Play("VoiceBell", 1.4)
		elseif info.Phase == "End" then
			phase, reel, holding = "Idle", nil, false
			note.Visible = false
			if info.Reason == "caught" and info.Id then
				self.Card(info)
			elseif REASONS[info.Reason] then
				Sounds.Play("UiError")
				say(REASONS[info.Reason], 2)
			end
		end
		show()
	end

	-- Co se chytilo: ryba, délka, cena a případně rekord.
	function self.Card(info)
		local old = gui:FindFirstChild("CatchCard")
		if old then
			old:Destroy()
		end
		local data = Items.Get(info.Id)
		local set = Theme.Rarity[data.Rarity]
		local holder = New("Frame", { Name = "CatchCard", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(430, 176), BackgroundTransparency = 1, ZIndex = 8, Parent = gui }, { New("UIScale", { Name = "Scale", Scale = root.Scale.Scale }) })
		local card = Theme.Block({ Name = "Card", Size = UDim2.fromScale(1, 1), Parent = holder }, Theme.Sets.Card, 26, 0)
		local picture = New("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(170, 148), BackgroundColor3 = set.Dark, BorderSizePixel = 0, Parent = card }, { Theme.Corner(20) })
		Icons.SpinAlways(Icons.Item(info.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(164, 144), Parent = picture }))
		Theme.Label({ Name = "Title", Text = data.Name, TextSize = 25, Outline = 2, Position = UDim2.fromOffset(198, 14), Size = UDim2.new(1, -206, 0, 30), Parent = card })
		Theme.Pill({ Position = UDim2.fromOffset(198, 50), Parent = card }, { Text = data.Rarity, TextSize = 15, Height = 28, Back = set.Main, Outline = 2 })
		Theme.Label({ Name = "Size", Text = info.Size .. " cm", TextSize = 28, Outline = 2, TextColor3 = info.Record and Theme.Gold or Theme.White, Position = UDim2.fromOffset(198, 84), Size = UDim2.fromOffset(120, 32), Parent = card })
		if info.Record then
			Theme.Pill({ Name = "Record", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 86), Parent = card }, { Text = "Record!", TextSize = 16, Height = 30, Back = Theme.Sets.Gold.Main, Outline = 2, Border = true })
		end
		Theme.Pill({ Position = UDim2.fromOffset(198, 122), Parent = card }, { Icon = "Coin", Text = Theme.Number(info.Value), TextSize = 22, Height = 38, Color = Theme.Coin })
		Motion.PopIn(card)
		Sounds.Play(info.Record and "LevelUp" or "GuideDone")
		task.delay(CARD_SECONDS, function()
			holder:Destroy()
		end)
		return card
	end

	function self.Update(newState)
		state = newState
		rod = Equipment.Rod(state)
		show()
	end

	-- Kam by hráč právě teď nahodil.
	local function look()
		local character = Players.LocalPlayer.Character
		local part = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not part or not humanoid or humanoid.Health <= 0 or part.Position.Y > WorldMap.WaterLevel + 40 or part.Position.Y < WorldMap.WaterLevel + 1.5 then
			return nil
		end
		return Fishing.FindSpot(part.Position, part.CFrame.LookVector, WorldMap.Height, WorldMap.WaterLevel)
	end

	local function isHold(input)
		local kind = input.UserInputType
		return kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonL2
	end

	function self.Start()
		current = self
		Players.LocalPlayer:GetAttributeChangedSignal("Bait"):Connect(show)
		UserInputService.InputBegan:Connect(function(input, processed)
			if phase == "Reel" and isHold(input) then
				holding = true
			elseif not processed and (input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonL2) then
				self.Press()
				holding = true -- kdo klávesu po záseku nepustí, rovnou táhne
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if isHold(input) then
				holding = false
			end
		end)
		task.spawn(function()
			while true do
				task.wait(0.2)
				if phase == "Idle" then
					spot = state and look() or nil
					if spot and not rod and not hinted then
						hinted = true
						say("Want to fish? Shelby sells simple rods, Finn the better ones", HINT_SECONDS)
					end
					show()
				end
			end
		end)
		RunService.RenderStepped:Connect(function(dt)
			if not reel then
				return
			end
			local result = Fishing.Reel(reel, holding, math.min(dt, 0.1), math.random)
			zone.Position = UDim2.fromScale(reel.Zone, 0.5)
			zone.BackgroundColor3 = reel.Inside and Theme.Sets.Green.Light or Theme.Sets.Green.Dark
			fish.Position = UDim2.new(reel.Fish, 0, 0.5, math.sin(reel.Time * 9) * 3)
			Theme.Fill(fill, reel.Progress)
			if result then
				finish(result == "caught")
			end
		end)
	end

	show()
	return self
end

return FishingGame
