-- Kašna u hráče: tekoucí voda, okno na výběr mincí a hod, při kterém kamera sleduje letící minci.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Fountain = require(Modules:WaitForChild("Fountain"))
local Chests = require(script.Parent:WaitForChild("Chests"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local FountainFx = {}

local New = Theme.New
local v, rgb = Vector3.new, Color3.fromRGB
local SEE = 130 -- dál už se voda nehýbe
local CLOSE = 24
local WATER = { rgb(226, 244, 255), rgb(150, 205, 235) }

---------------------------------------------------------------- voda
local flowing = {} -- [model] = { Origin, Scale, Beads, Rings, Parts }

local function wet(name, parent, shape)
	return New("Part", { Name = name, Shape = shape or Enum.PartType.Block, Color = rgb(196, 232, 246), Material = Enum.Material.Glass, Transparency = 0.45, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Parent = parent })
end

local function pour(model, folder)
	local flow = { Origin = model:GetAttribute("Origin"), Scale = model:GetAttribute("Scale") or 1, Parts = {}, Beads = {}, Rings = {}, Pools = {} }
	for _, info in ipairs(Fountain.Streams) do
		for index = 0, Fountain.Beads - 1 do
			table.insert(flow.Beads, { Part = wet("Water", folder), Info = info, Index = index })
		end
		for index = 0, Fountain.Rings - 1 do
			local ring = wet("Ripple", folder, Enum.PartType.Cylinder)
			ring.Material, ring.Color = Enum.Material.SmoothPlastic, rgb(232, 248, 255)
			table.insert(flow.Rings, { Part = ring, Foot = Fountain.Foot(info), Index = index + info.Angle })
		end
	end
	for _, item in ipairs(model:GetChildren()) do
		local joint = item:GetAttribute("Joint")
		if joint == "Pool" or joint == "BowlA" or joint == "BowlB" then
			table.insert(flow.Pools, { Part = item, At = item.CFrame })
		end
	end
	return flow
end

-- Posune všechnu vodu do času t.
function FountainFx.Flow(flow, t)
	local parts, frames = {}, {}
	for _, bead in ipairs(flow.Beads) do
		local at, size = Fountain.Bead(bead.Info, bead.Index, t)
		bead.Part.Size = size * flow.Scale
		table.insert(parts, bead.Part)
		table.insert(frames, flow.Origin * CFrame.new(at.Position * flow.Scale) * at.Rotation)
	end
	for _, ring in ipairs(flow.Rings) do
		local wide, clear = Fountain.Ring(ring.Index, t)
		ring.Part.Size = v(0.03, wide * 2, wide * 2) * flow.Scale
		ring.Part.Transparency = 0.55 + clear * 0.45
		table.insert(parts, ring.Part)
		table.insert(frames, flow.Origin * CFrame.new((ring.Foot + v(0, 0.07, 0)) * flow.Scale) * CFrame.Angles(0, 0, math.pi / 2))
	end
	for index, pool in ipairs(flow.Pools) do
		table.insert(parts, pool.Part)
		table.insert(frames, pool.At * CFrame.new(0, math.sin(t * 1.7 + index) * 0.025, 0))
	end
	return parts, frames
end

---------------------------------------------------------------- hozené mince
local tossed = {} -- { Parts, From, To, Start }

local function coinPart(folder)
	return New("Part", { Name = "WishCoin", Shape = Enum.PartType.Cylinder, Size = v(0.1, 0.66, 0.66), Color = rgb(255, 206, 62), Material = Enum.Material.Metal, Reflectance = 0.15, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Parent = folder })
end

local function smooth(a, b, t)
	t = math.clamp((t - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Cvrnknutí mince: ruka vpřed dlaní nahoru, pokrčí se a vyhodí.
function FountainFx.Pose(t)
	local ready, flick = smooth(0, 0.45, t), smooth(Fountain.Throw - 0.18, Fountain.Throw + 0.06, t)
	local rest = 1 - smooth(Fountain.Throw + 1.2, Fountain.Throw + 1.8, t)
	local dip = smooth(0.5, Fountain.Throw - 0.18, t) * (1 - flick)
	return {
		Weight = ready * rest,
		RightShoulder = CFrame.Angles(math.rad(38 - 16 * dip + 62 * flick), math.rad(-8), 0),
		RightElbow = CFrame.Angles(math.rad(62 + 14 * dip - 44 * flick), 0, 0),
		LeftShoulder = CFrame.Angles(math.rad(-8 * ready), 0, math.rad(-8)),
		Waist = CFrame.Angles(math.rad(-4 - 5 * dip + 8 * flick), math.rad(10 - 18 * flick), 0),
	}
end

-- Kamera při hodu: zboku za hráčem, pak za mincí a nakonec nad hladinu.
function FountainFx.Camera(scene, t, coin)
	local up, right = v(0, 1, 0), v(-scene.Way.Z, 0, scene.Way.X)
	local function at(x, y, z)
		return scene.Feet + right * x + up * y + scene.Way * z
	end
	local first, firstLook = at(6.2, 5.6, 3.2), at(0.2, 4, 0.5)
	local follow = smooth(Fountain.Throw - 0.1, Fountain.Throw + 0.7, t)
	local over, overLook = scene.To - scene.Way * 3.4 + right * 2.6 + up * 4.2, scene.To + up * 0.2
	local look = firstLook:Lerp(t < Fountain.Throw + Fountain.Fly and coin:Lerp(overLook, smooth(0.5, 1, (t - Fountain.Throw) / Fountain.Fly)) or overLook, follow)
	return first:Lerp(over, follow), look, 48
end

---------------------------------------------------------------- okno a děj
function FountainFx.Create(gui, action, onToggle, show)
	local self = {}
	local state, amount, scene = nil, 100, nil
	local folder = New("Folder", { Name = "FountainFx", Parent = workspace })
	local window, body, side
	local refresh

	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "Fountain", Title = "Make a wish", Icon = "Coin", Set = Theme.Sets.Gold, Width = 620, Height = 440 }, close)

	local function least()
		return Fountain.Least
	end
	local function set(value)
		amount = math.clamp(math.floor(value), least(), math.max(least(), math.min(state.Coins, Fountain.Most)))
		refresh()
	end

	function refresh()
		if not Motion.IsOpen(window) or not state then
			return
		end
		for _, holder in ipairs({ body, side }) do
			Theme.Clear(holder)
		end
		Theme.Purse(side, state.Coins, 22, 42)
		local enough = state.Coins >= amount
		-- Kolik mincí: předvolby, − a +, nebo se číslo napíše.
		local row = New("Frame", { Name = "Amount", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 62), Parent = body }, { Theme.List("Horizontal", 12, "Center", "Center") })
		local step = amount >= 2000 and 500 or amount >= 400 and 100 or 25
		Theme.Button({ Name = "Less", LayoutOrder = 1, Size = UDim2.fromOffset(58, 56), Parent = row }, Theme.Sets.Line, { Text = "-", TextSize = 32 }, function()
			set(amount - step)
		end)
		local field = New("Frame", { Name = "Field", LayoutOrder = 2, Size = UDim2.fromOffset(236, 58), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = row }, { Theme.Corner(12, true), Theme.Stroke(enough and Theme.Gold or Theme.Bad, 2, true) })
		Icons.Model("Coin", { Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(40, 40), Parent = field })
		local box = New("TextBox", { Name = "Box", Text = tostring(amount), ClearTextOnFocus = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -70, 1, 0), FontFace = Theme.Title, TextSize = 30, TextColor3 = Theme.Coin, TextXAlignment = Enum.TextXAlignment.Left, Parent = field })
		box.FocusLost:Connect(function()
			set(tonumber((box.Text:gsub("[^%d]", ""))) or amount)
		end)
		Theme.Button({ Name = "More", LayoutOrder = 3, Size = UDim2.fromOffset(58, 56), Parent = row }, Theme.Sets.Line, { Text = "+", TextSize = 32 }, function()
			set(amount + step)
		end)
		local quick = New("Frame", { Name = "Quick", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 78), Size = UDim2.new(1, 0, 0, 42), Parent = body }, { Theme.List("Horizontal", 10, "Center", "Center") })
		local full = Fountain.Full(state.Level)
		for index, value in ipairs({ 25, 100, math.floor(full / 4 / 25 + 0.5) * 25, full }) do
			Theme.Button({ Name = "Quick" .. index, LayoutOrder = index, Size = UDim2.fromOffset(112, 40), Parent = quick }, value == amount and Theme.Sets.Gold or Theme.Sets.Panel, { Text = Theme.Number(value), TextSize = 18, Radius = 12, Lip = 0 }, function()
				set(value)
			end)
		end
		-- Co za to bude.
		local percent, seconds = Fountain.Luck(amount, state.Level)
		local result = New("Frame", { Name = "Result", Position = UDim2.fromOffset(0, 136), Size = UDim2.new(1, 0, 0, 108), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = body }, { Theme.Corner(14, true), Theme.Stroke(Theme.Track, 2, true) })
		for index, info in ipairs({ { "Luck", "+" .. percent .. "%", percent / Fountain.MostLuck }, { "Time", string.format("%d:%02d", seconds // 60, seconds % 60), seconds / 60 / Fountain.MostMinutes } }) do
			local half = New("Frame", { Name = info[1], BackgroundTransparency = 1, Position = UDim2.new((index - 1) / 2, 18, 0, 0), Size = UDim2.new(0.5, -36, 1, 0), Parent = result })
			Theme.Label({ Text = index == 1 and "Rare mushrooms and fish" or "How long", TextSize = 15, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 20), Parent = half })
			Theme.Label({ Name = "Value", Text = info[2], TextSize = 32, TextColor3 = Theme.Good, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 38), Parent = half })
			local track = New("Frame", { Name = "Track", BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 82), Size = UDim2.new(1, 0, 0, 8), Parent = half }, { Theme.Corner(4) })
			New("Frame", { Name = "Fill", BackgroundColor3 = Theme.Good, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(info[3], 0, 1), 1), Parent = track }, { Theme.Corner(4) })
		end
		Theme.Button({ Name = "Toss", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(320, 58), Parent = body }, enough and Theme.Sets.Gold or Theme.Sets.Grey, { Text = enough and "Toss it in" or "Not enough coins", TextSize = 23 }, enough and function()
			close()
			action("wish", amount)
		end or nil)
		Theme.Label({ Name = "Note", Text = "The fountain never gives coins back", TextSize = 14, TextColor3 = Theme.Muted, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 20), Parent = body })
	end

	function self.Open()
		if scene or not state then
			return
		end
		Motion.Open(window)
		amount = math.clamp(amount, least(), math.max(least(), state.Coins))
		refresh()
		onToggle("Fountain")
	end
	self.Close = close
	function self.Update(newState)
		state = newState
		refresh()
	end
	function self.Busy()
		return scene ~= nil
	end

	local function finish()
		if not scene then
			return
		end
		local old = scene
		scene = nil
		if old.Root.Parent then
			old.Root.Anchored = false
		end
		Fight.Custom = nil
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		TweenService:Create(camera, TweenInfo.new(0.4), { FieldOfView = 70 }):Play()
		show(true)
	end

	-- Zpráva ze serveru: někdo hodil mince. info = { By, Coins, Percent, Seconds, To, Pieces }.
	function self.Wish(info)
		local character = info.By and info.By.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 200 then
			return
		end
		local way = v(info.To.X - root.Position.X, 0, info.To.Z - root.Position.Z)
		way = way.Magnitude > 0.1 and way.Unit or v(0, 0, -1)
		local mine = info.By == Players.LocalPlayer
		if mine then
			root.Anchored = true
			root.CFrame = CFrame.lookAt(root.Position, root.Position + way)
			scene = { Root = root, Began = os.clock(), Feet = root.Position - v(0, 3, 0), Way = way, To = info.To, From = workspace.CurrentCamera.CFrame }
			workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
			show(false)
			local began = scene.Began
			Fight.Custom = function()
				return scene and FountainFx.Pose(os.clock() - began) or nil
			end
		else
			Fight.Swing({ By = info.By, Kind = "Fist", Step = 1, Seconds = 0.5, Mine = true, Quiet = true })
		end
		local hand = root.Position + way * 1.9 + v(-way.Z, 0, way.X) * 1 + v(0, 1.4, 0)
		local parts = {}
		for index = 1, info.Pieces do
			parts[index] = coinPart(folder)
			parts[index].Transparency = 1
		end
		table.insert(tossed, { Parts = parts, From = hand, To = info.To, Start = os.clock() + Fountain.Throw, Mine = mine, Info = info, Side = v(-way.Z, 0, way.X) })
	end

	local function splash(position, big)
		Chests.Burst(position, WATER, big and 18 or 8, big and 11 or 7)
		Sounds.At("PorciniPlop", position, 1.15 * Sounds.Vary())
		Sounds.At("BossSplash", position, 1.9, 0.35)
		for index = 1, 3 do
			local ring = wet("Ripple", folder, Enum.PartType.Cylinder)
			ring.Color, ring.Material, ring.Size = rgb(232, 248, 255), Enum.Material.SmoothPlastic, v(0.05, 0.4, 0.4)
			ring.CFrame = CFrame.new(position + v(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			TweenService:Create(ring, TweenInfo.new(0.7 + index * 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = v(0.03, 1.5 + index * 1.5, 1.5 + index * 1.5), Transparency = 1 }):Play()
			task.delay(1.5, ring.Destroy, ring)
		end
	end

	-- Kde je první mince letícího hodu.
	local function fly(now)
		local lead = nil
		for index = #tossed, 1, -1 do
			local toss = tossed[index]
			local t = (now - toss.Start) / Fountain.Fly
			if toss.Mine then
				lead = Fountain.Arc(toss.From, toss.To, math.clamp(t, 0, 1))
			end
			if t >= 0 and not toss.Rang then
				toss.Rang = true
				Sounds.At("CoinTick", toss.From, 1.5)
			end
			for number, part in ipairs(toss.Parts) do
				local own = t - (number - 1) * 0.07
				part.Transparency = (own < 0 or own > 1) and 1 or 0
				if number == 1 and t < 0 and t > -0.5 then
					part.Transparency = 0 -- mince leží na dlani
				end
				local place = Fountain.Arc(toss.From, toss.To + toss.Side * ((number % 3 - 1) * 0.8), math.clamp(own, 0, 1))
				part.CFrame = CFrame.new(place) * CFrame.Angles(own > 0 and now * 21 + number or 0, 0, math.pi / 2)
				if own >= 1 and not toss[number] then
					toss[number] = true
					splash(place, number == 1)
				end
			end
			if t > 1.6 then
				for _, part in ipairs(toss.Parts) do
					part:Destroy()
				end
				table.remove(tossed, index)
			end
		end
		return lead
	end

	function self.Tick(now)
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, model in ipairs(CollectionService:GetTagged("Fountain")) do
			local origin = model:GetAttribute("Origin")
			if origin and (origin.Position - eye).Magnitude < SEE then
				flowing[model] = flowing[model] or pour(model, folder)
				workspace:BulkMoveTo(FountainFx.Flow(flowing[model], now))
			end
		end
		local coin = fly(now)
		if scene then
			local t = now - scene.Began
			if t > Fountain.Throw + Fountain.Fly + 1.1 or not scene.Root.Parent then
				finish()
				return
			end
			local place, look, view = FountainFx.Camera(scene, t, coin or scene.To)
			local camera, k = workspace.CurrentCamera, smooth(0, 0.6, t)
			camera.CFrame = scene.From:Lerp(CFrame.lookAt(place, look), k)
			camera.FieldOfView = 70 + (view - 70) * k
		end
	end

	function self.Start()
		RunService:BindToRenderStep("Fountain", Enum.RenderPriority.Camera.Value + 1, function()
			self.Tick(os.clock())
		end)
		task.spawn(function()
			while true do
				task.wait(0.5)
				local root = Motion.IsOpen(window) and Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
				if root then
					local near = false
					for _, model in ipairs(CollectionService:GetTagged("Fountain")) do
						near = near or (model:GetAttribute("Origin").Position - root.Position).Magnitude < CLOSE
					end
					if not near then
						close()
					end
				end
			end
		end)
	end
	return self
end

return FountainFx
