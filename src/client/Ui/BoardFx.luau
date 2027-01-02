-- Žebříčky jako ve filmu: když hráč někoho předběhne, kamera ho objede a jeho řádek vyletí nad toho, koho předstihl.
-- Za odměny na konci týdne dostane oslavu s pohárem a konfetami, které vidí i ostatní kolem.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Leaders = require(Modules:WaitForChild("Leaders"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local LeaderPanel = require(script.Parent:WaitForChild("LeaderPanel"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local BoardFx = {}

local New = Theme.New
local v, rgb = Vector3.new, Color3.fromRGB
local ROW, GAP = 58, 8
local CLIMB = 5.2 -- celá scéna předběhnutí
local PASS = 1.5 -- kdy v ní hráč soupeře přeskočí
local CUP = 6.4
local SEE = 180
local MEDALS = { rgb(255, 205, 84), rgb(206, 214, 226), rgb(214, 146, 92) }
local PAPER = { rgb(255, 92, 92), rgb(255, 205, 84), rgb(108, 214, 120), rgb(92, 176, 255), rgb(206, 130, 255), rgb(255, 150, 210) }

local function smooth(a, b, t)
	t = math.clamp((t - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
-- Přeletí cíl a vrátí se.
local function back(t)
	t = math.clamp(t, 0, 1) - 1
	return 1 + 2.4 * t * t * t + 1.4 * t * t
end

---------------------------------------------------------------- výpočty
-- Kde je který řádek v čase t. rows = řádky shora tak, jak budou po předběhnutí, mine = index hráče, passed = kolik řádků přeskočil.
-- Vrací seznam { Y, Scale, Tilt }.
function BoardFx.Rows(count, mine, passed, t)
	local out, step = {}, ROW + GAP
	local jump = back((t - PASS) / 0.7)
	local lift = smooth(PASS - 0.55, PASS - 0.1, t) * (1 - smooth(PASS + 0.55, PASS + 0.95, t))
	for index = 1, count do
		local from = index
		if index == mine then
			from = mine + passed
		elseif index > mine and index <= mine + passed then
			from = index - 1
		end
		local share = index == mine and jump or smooth(PASS + 0.05, PASS + 0.6, t)
		local knock = index ~= mine and from ~= index and smooth(PASS, PASS + 0.2, t) * (1 - smooth(PASS + 0.3, PASS + 0.8, t)) or 0
		out[index] = { Y = (from + (index - from) * share - 1) * step, Scale = index == mine and 1 + lift * 0.12 or 1 - knock * 0.05, Tilt = knock * 4 }
	end
	return out
end

-- Kamera kolem hráče. around = kam se hráč dívá.
function BoardFx.Camera(feet, way, t, long, high)
	local angle = -0.9 + 1.5 * smooth(0, long, t)
	local side = v(-way.Z, 0, way.X)
	local out = way * math.cos(angle) + side * math.sin(angle)
	local far = 10.5 - 2.5 * smooth(0, 1.4, t)
	local eye = feet + out * far + v(0, 3 + (high or 0) * smooth(0, 2, t), 0)
	-- Hráč je v levé třetině, vpravo zůstává místo na žebříček.
	local right = v(-out.Z, 0, out.X)
	return CFrame.lookAt(eye, feet + v(0, 3.2 + (high or 0) * 0.35, 0) - right * 3)
end

---------------------------------------------------------------- konfety
-- info = { By = hráč }. Papírky létají kolem něj, vidí je každý, kdo je poblízku.
function BoardFx.Confetti(info)
	local character = info.By and info.By.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > SEE then
		return
	end
	local folder = New("Folder", { Name = "Confetti", Parent = workspace })
	Sounds.At("QuestDone", root.Position, 1.1, 0.8)
	for _, side in ipairs({ -1, 1 }) do
		local base = root.CFrame * CFrame.new(side * 4, -2.6, -1)
		local cannon = New("Part", { Name = "Cannon", Shape = Enum.PartType.Cylinder, Size = v(2.2, 1, 1), Color = side < 0 and PAPER[1] or PAPER[4], Material = Enum.Material.SmoothPlastic, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CFrame = base * CFrame.Angles(0, 0, math.rad(90 - side * 18)), Parent = folder })
		TweenService:Create(cannon, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { Size = v(1.7, 1.3, 1.3) }):Play()
	end
	local bits = {}
	for index = 1, 130 do
		local side = index % 2 == 0 and 1 or -1
		local angle = math.random() * math.pi * 2
		local part = New("Part", { Name = "Paper", Size = v(0.34, 0.03, 0.2 + index % 3 * 0.1), Color = PAPER[index % #PAPER + 1], Material = Enum.Material.SmoothPlastic, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Parent = folder })
		bits[index] = {
			Part = part,
			From = root.Position + v(side * 3.4, -1.4, 0),
			Speed = v(-side * (2 + math.random() * 5) + math.cos(angle) * 3, 22 + math.random() * 16, math.sin(angle) * 7),
			Late = index % 3 * 0.35 + math.random() * 0.25,
			Turn = math.random() * 6,
			Sway = math.random() * 6,
		}
	end
	local began, ground = os.clock(), root.Position.Y - 2.9
	local connection
	connection = RunService.Heartbeat:Connect(function()
		local now = os.clock() - began
		if now > 7.5 then
			connection:Disconnect()
			folder:Destroy()
			return
		end
		for _, bit in ipairs(bits) do
			local t = now - bit.Late
			if t > 0 then
				-- Rychle vyletí, vzduch je zbrzdí a dolů se snášejí kolébavě.
				local slow = (1 - math.exp(-t * 2.2)) / 2.2
				local place = bit.From + bit.Speed * slow + v(math.sin(t * 2.4 + bit.Sway) * 0.8, -3.4 * math.max(0, t - 0.25), math.cos(t * 2 + bit.Sway) * 0.8)
				local lying = place.Y <= ground
				bit.Part.CFrame = CFrame.new(place.X, math.max(ground, place.Y), place.Z) * (lying and CFrame.Angles(0, bit.Turn, 0) or CFrame.Angles(t * 5 + bit.Turn, t * 3, t * 4))
				bit.Part.Transparency = math.clamp((now - 6) / 1.4, 0, 1)
			end
		end
	end)
end

---------------------------------------------------------------- scény
-- hooks = { Busy, Focus(ano/ne), Cheer, Reward(výhry), Hurt }
function BoardFx.Create(gui, hooks)
	local self = {}
	local queue = {} -- { Kind = "Climb" | "Cup", Info }
	local scene = nil

	local bars = {}
	for index, side in ipairs({ 0, 1 }) do
		bars[index] = New("Frame", { Name = "BoardBar" .. index, AnchorPoint = Vector2.new(0, side), Position = UDim2.new(0, 0, side, side == 0 and -60 or 60), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = rgb(11, 18, 18), BorderSizePixel = 0, ZIndex = 6, Visible = false, Parent = gui })
	end
	local function film(on)
		for _, bar in ipairs(bars) do
			bar.Visible = true
			TweenService:Create(bar, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = UDim2.new(1, 0, on and 0.085 or 0, on and 60 or 0) }):Play()
			if not on then
				task.delay(0.5, function()
					bar.Visible = scene ~= nil and scene.Film
				end)
			end
		end
	end

	local function rootOf()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return humanoid and humanoid.Health > 0 and root or nil
	end

	-- Tabule s několika řádky kolem hráče.
	local function draw(info)
		local board, count = Leaders.Get(info.Id), #info.Rows
		local tall = 128 + count * (ROW + GAP)
		local root = New("Frame", { Name = "BoardClimb", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 500, 0.5, 0), Size = UDim2.fromOffset(430, tall), BackgroundTransparency = 1, ZIndex = 8, Parent = gui }, { New("UIScale", { Name = "Scale", Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 720, 0.6, 1.4) }) })
		local panel = Theme.Brassed({ Name = "Panel", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.06, Parent = root }, 16)
		local place = { Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(52, 52), Parent = panel }
		if board.Job then
			Icons.Model(board.Icon, place)
		else
			Icons.Item(board.Icon, place)
		end
		Theme.Heading({ Name = "Title", Text = board.Name, TextSize = 24, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(80, 12), Size = UDim2.new(1, -90, 0, 30), Parent = panel })
		Theme.Label({ Name = "Sub", Text = "This week", TextSize = 16, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(80, 40), Size = UDim2.new(1, -90, 0, 22), Parent = panel })
		local holder = New("Frame", { Name = "Rows", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 78), Size = UDim2.new(1, -32, 0, count * (ROW + GAP)), Parent = panel })
		local list, mine = {}, 1
		for index, row in ipairs(info.Rows) do
			local own = row.UserId == Players.LocalPlayer.UserId
			mine = own and index or mine
			local line = New("Frame", { Name = own and "Mine" or "Row" .. index, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 0, 0, ROW), BackgroundColor3 = own and rgb(92, 70, 26) or Theme.PanelDark, BorderSizePixel = 0, ZIndex = own and 5 or 2, Parent = holder }, { Theme.Corner(11, true), Theme.Stroke(own and Theme.Coin or Theme.Edge, own and 2.5 or 2, true), New("UIScale", { Name = "Scale" }) })
			local medal = New("Frame", { Name = "Medal", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = line }, { Theme.Corner(19, true) })
			local number = Theme.Label({ Name = "Place", Text = "", TextSize = 18, Center = true, Size = UDim2.fromScale(1, 1), Parent = medal })
			New("ImageLabel", { Name = "Face", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 58, 0.5, 0), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Image = "rbxthumb://type=AvatarHeadShot&id=" .. row.UserId .. "&w=150&h=150", Parent = line }, { Theme.Corner(21, true) })
			Theme.Label({ Name = "Player", Text = own and "You" or row.Name, TextSize = 19, TextColor3 = own and Theme.Coin or Theme.White, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(112, 0), Size = UDim2.new(1, -240, 1, 0), Parent = line })
			Theme.Label({ Name = "Value", Text = LeaderPanel.Value(board, false, row.Value), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 120, 1, 0), Parent = line })
			list[index] = { Line = line, Medal = medal, Number = number }
		end
		local cheer = Theme.Heading({ Name = "Cheer", Text = "", TextSize = 22, TextColor3 = Theme.Coin, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -10), Size = UDim2.new(1, 0, 0, 32), Parent = panel })
		return root, list, mine, cheer
	end

	local function paint(list, mine, passed, first, t)
		local after = t >= PASS + 0.35
		for index, item in ipairs(BoardFx.Rows(#list, mine, passed, t)) do
			local row = list[index]
			row.Line.Position = UDim2.new(0.5, 0, 0, item.Y + ROW / 2)
			row.Line.Scale.Scale, row.Line.Rotation = item.Scale, item.Tilt
			local place = first + index - 1
			if not after then
				place = index == mine and place + passed or index > mine and index <= mine + passed and place - 1 or place
			end
			if row.Shown ~= place then
				row.Shown = place
				row.Number.Text = tostring(place)
				row.Number.TextColor3 = MEDALS[place] and Theme.Ink or Theme.White
				row.Medal.BackgroundColor3 = MEDALS[place] or Theme.Panel
			end
		end
	end
	BoardFx.Draw, BoardFx.Paint = draw, paint -- kvůli náhledům

	local function begin(next)
		local root = rootOf()
		local calm = root ~= nil and not hooks.Hurt() and (next.Kind == "Cup" or (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude < 60)
		scene = { Kind = next.Kind, Info = next.Info, At = os.clock(), Root = root, Film = calm, From = workspace.CurrentCamera.CFrame, View = workspace.CurrentCamera.FieldOfView }
		if calm then
			hooks.Focus(true)
			film(true)
			root.Anchored = true
			workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
			local began = os.clock()
			Fight.Custom = function()
				-- Pěst vzhůru a poskočení.
				local t = os.clock() - began
				local up = smooth(0.9, 1.5, t) * (1 - smooth(4.2, 4.8, t))
				local pump = math.sin(t * 9) * 8 * up
				return {
					Weight = smooth(0.4, 0.9, t) * (1 - smooth(4.6, 5.1, t)),
					RightShoulder = CFrame.Angles(math.rad(165 * up + pump), 0, math.rad(10)),
					RightElbow = CFrame.Angles(math.rad(20 * up), 0, 0),
					LeftShoulder = CFrame.Angles(math.rad((next.Kind == "Cup" and 165 or 30) * up - pump), 0, math.rad(-12)),
					Waist = CFrame.Angles(math.rad(6 * up), 0, 0),
				}
			end
		end
		if next.Kind == "Climb" then
			scene.Board, scene.List, scene.Mine, scene.Cheer = draw(next.Info)
			TweenService:Create(scene.Board, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(1, -56, 0.5, 0) }):Play()
			Sounds.Play("UiOpen")
		else
			-- Pohár podle nejlepšího místa.
			local best = math.huge
			for _, win in ipairs(next.Info) do
				best = math.min(best, win.Place)
			end
			scene.Best = best
			if root then
				scene.Cup = BoardFx.Cup(MEDALS[best] or Theme.Teal, workspace)
			end
			scene.Title = Theme.Heading({ Name = "CupTitle", Text = Leaders.Place(best) .. " place!", TextSize = 64, TextColor3 = MEDALS[best] or Theme.Teal, Outline = 5, Center = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.13), Size = UDim2.fromOffset(800, 80), ZIndex = 8, Visible = false, Parent = gui })
			Sounds.Play("UiOpen")
		end
	end

	local function finish()
		local old = scene
		scene = nil
		if old.Film then
			if old.Root and old.Root.Parent then
				old.Root.Anchored = false
			end
			Fight.Custom = nil
			local camera = workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = old.View
			film(false)
			hooks.Focus(false)
		end
		if old.Board then
			TweenService:Create(old.Board, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(1, 500, 0.5, 0) }):Play()
			task.delay(0.4, old.Board.Destroy, old.Board)
		end
		if old.Cup then
			old.Cup:Destroy()
		end
		if old.Title then
			old.Title:Destroy()
			hooks.Reward(old.Info)
		end
	end

	-- Hráč předběhl někoho jiného: info = { Id, Rows, First = místo prvního řádku, Passed }. Čeká se na klid, novější zpráva starší nahradí.
	function self.Climb(info)
		for index = #queue, 1, -1 do
			if queue[index].Kind == "Climb" and queue[index].Info.Id == info.Id then
				table.remove(queue, index)
			end
		end
		table.insert(queue, { Kind = "Climb", Info = info })
	end
	function self.Won(won)
		table.insert(queue, 1, { Kind = "Cup", Info = won })
	end
	function self.Playing()
		return scene ~= nil
	end

	function self.Tick(now)
		if not scene then
			if #queue > 0 and not hooks.Busy() and rootOf() then
				begin(table.remove(queue, 1))
			end
			return
		end
		local t = now - scene.At
		if scene.Root and not scene.Root.Parent or t > (scene.Kind == "Climb" and CLIMB or CUP) then
			finish()
			return
		end
		if scene.Film then
			local way = scene.Root.CFrame.LookVector
			way = v(way.X, 0, way.Z).Unit
			local goal = BoardFx.Camera(scene.Root.Position - v(0, 3, 0), way, t, scene.Kind == "Climb" and CLIMB or CUP, scene.Kind == "Cup" and 3 or 0)
			local blend = smooth(0, 0.8, t)
			workspace.CurrentCamera.CFrame = blend < 1 and scene.From:Lerp(goal, blend) or goal
			workspace.CurrentCamera.FieldOfView = scene.View + (52 - scene.View) * blend
		end
		if scene.Kind == "Climb" then
			paint(scene.List, scene.Mine, scene.Info.Passed, scene.Info.First, t)
			if t > PASS and not scene.Passed then
				scene.Passed = true
				Sounds.Play("BossThrow", 1.3)
			elseif t > PASS + 0.6 and not scene.Landed then
				scene.Landed = true
				local place = scene.Info.First + scene.Mine - 1
				scene.Cheer.Text = place == 1 and "You are the best!" or "You are now " .. Leaders.Place(place)
				Motion.Bump(scene.Cheer, 0.25)
				Motion.Shake(scene.Board)
				Sounds.Play(place <= 3 and "NewMushroom" or "QuestDone", 1.1)
			end
		else
			if scene.Cup and scene.Root then
				local up = back((t - 0.9) / 0.8)
				BoardFx.PutCup(scene.Cup, CFrame.new(scene.Root.Position + v(0, 1 + 5.2 * math.max(0, up) + math.sin(t * 2) * 0.12, 0)) * CFrame.Angles(0, t * 1.6, 0), math.max(0.05, up))
			end
			if t > 1.3 and not scene.Cheered then
				scene.Cheered = true
				scene.Title.Visible = true
				Motion.Bump(scene.Title, 0.3)
				Sounds.Play("NewMushroom")
				hooks.Cheer() -- konfety rozešle server všem okolo
			end
		end
	end

	function self.Start()
		RunService:BindToRenderStep("BoardFx", Enum.RenderPriority.Camera.Value + 2, function()
			self.Tick(os.clock())
		end)
	end
	return self
end

---------------------------------------------------------------- pohár
-- Pohár z dílů kolem počátku.
function BoardFx.Cup(color, parent)
	local model = New("Model", { Name = "Cup" })
	local dark = color:Lerp(rgb(60, 30, 10), 0.35)
	local function add(shape, size, offset, shade, material)
		local part = New("Part", { Shape = shape, Size = size, Color = shade or color, Material = material or Enum.Material.Metal, Reflectance = 0.15, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Parent = model })
		part:SetAttribute("Offset", offset)
		part:SetAttribute("Full", size)
	end
	local UP = CFrame.Angles(0, 0, math.pi / 2)
	local block, round, ball = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball
	add(block, v(1.9, 0.5, 1.9), CFrame.new(0, -1.5, 0), rgb(70, 46, 34), Enum.Material.Wood)
	add(round, v(0.3, 1.3, 1.3), CFrame.new(0, -1.1, 0) * UP, dark)
	add(round, v(0.8, 0.45, 0.45), CFrame.new(0, -0.6, 0) * UP)
	for index = 0, 4 do
		local wide = 1 + math.sqrt(index) * 0.55
		add(round, v(0.32, wide, wide), CFrame.new(0, -0.15 + index * 0.3, 0) * UP)
	end
	add(round, v(0.14, 2.35, 2.35), CFrame.new(0, 1.28, 0) * UP, color:Lerp(rgb(255, 255, 255), 0.35))
	for _, side in ipairs({ -1, 1 }) do
		add(block, v(0.55, 0.2, 0.24), CFrame.new(side * 1.3, 1, 0))
		add(block, v(0.2, 0.95, 0.24), CFrame.new(side * 1.55, 0.55, 0))
		add(block, v(0.6, 0.2, 0.24), CFrame.new(side * 1.2, 0.1, 0) * CFrame.Angles(0, 0, side * 0.5))
	end
	add(ball, v(0.7, 0.7, 0.7), CFrame.new(0, 0.6, -0.95), rgb(255, 255, 255), Enum.Material.Neon)
	New("PointLight", { Color = color, Range = 14, Brightness = 1.2, Parent = model:GetChildren()[3] })
	model.Parent = parent
	return model
end
function BoardFx.PutCup(model, at, scale)
	for _, part in ipairs(model:GetChildren()) do
		local offset = part:GetAttribute("Offset")
		part.Size = part:GetAttribute("Full") * scale
		part.CFrame = at * (CFrame.new(offset.Position * scale) * offset.Rotation)
	end
end

return BoardFx
