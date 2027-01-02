-- Vylamování zámku: hráč si klekne ke dveřím, kamera najede na zámek a myší se hledá místo, kde šperhák sedí.
-- Tam se zámek (klávesa D) otočí. Jinde se zasekne, rozklepe a šperhák praskne.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Chests = require(script.Parent:WaitForChild("Chests"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local LockPick = {}

local New = Theme.New
local v, rgb = Vector3.new, Color3.fromRGB
local TAU = math.pi * 2
local SCALE = 0.2 -- zámek je postavený ve velkém a na dveře zmenšený
local KNEEL, ZOOM = 0.7, 1.1 -- jak dlouho si hráč kleká a jak dlouho kamera najíždí
local HOLD = 0.75 -- kolik sekund vydrží zaseknutý šperhák, než praskne
local TURN = 1.5 -- za kolik sekund se dobře chycený zámek otočí
local OPEN = 1.4 -- závěrečný záběr

---------------------------------------------------------------- pravidla
-- Jak moc šperhák sedí (0 až 1). aim a spot jsou úhly, hard = zámek obchodníka.
function LockPick.Fit(aim, spot, hard)
	local away = math.abs((aim - spot + math.pi) % TAU - math.pi)
	local sweet, edge = hard and 0.13 or 0.2, hard and 0.7 or 1
	if away <= sweet then
		return 1
	end
	return math.clamp(1 - (away - sweet) / (edge - sweet), 0, 1) * 0.85
end

-- Kam až se zámek nechá otočit (0 až 1). Jen dobře chycený se otočí celý.
function LockPick.Limit(fit)
	return fit >= 1 and 1 or fit * 0.55
end

-- Jeden krok: lock = { Turn, Strain }, held = hráč otáčí. Vrací "Open", "Break" nebo nil.
function LockPick.Step(lock, fit, held, dt)
	local limit = LockPick.Limit(fit)
	if not held then
		lock.Turn = math.max(0, lock.Turn - dt * 2.4)
		lock.Strain = math.max(0, lock.Strain - dt * 1.5)
		return nil
	end
	if lock.Turn < limit then
		lock.Turn = math.min(limit, lock.Turn + dt / TURN)
		if lock.Turn >= 1 then
			return "Open"
		end
		return nil
	end
	lock.Strain += dt / HOLD
	if lock.Strain >= 1 then
		lock.Strain, lock.Turn = 0, 0
		return "Break"
	end
	return nil
end

local function smooth(a, b, t)
	t = math.clamp((t - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Klek u zámku. k = 0 stojí, 1 klečí a dloube.
function LockPick.Pose(k, t)
	local work = math.sin(t * 9) * 4
	return {
		Weight = k,
		RightShoulder = CFrame.Angles(math.rad(72 + work), 0, math.rad(14)),
		RightElbow = CFrame.Angles(math.rad(26), 0, 0),
		LeftShoulder = CFrame.Angles(math.rad(66 - work), 0, math.rad(-14)),
		LeftElbow = CFrame.Angles(math.rad(30), 0, 0),
		Waist = CFrame.Angles(math.rad(-14), 0, 0),
	}
end

---------------------------------------------------------------- zámek z dílů
local ROUND = Enum.PartType.Cylinder
local METAL, SMOOTH = Enum.Material.Metal, Enum.Material.SmoothPlastic

-- Postaví zámek, šperhák a napínák. at = střed zámku, čelem k hráči (+Z). Vrací { Model, Set(stav) }.
function LockPick.Build(at, parent)
	local model = New("Model", { Name = "Lock", Parent = parent })
	local pieces = {}
	local function add(group, size, place, color, material, shape)
		local item = New("Part", { Name = group, Size = size * SCALE, Color = color, Material = material or METAL, Shape = shape or Enum.PartType.Block, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Parent = model })
		table.insert(pieces, { Item = item, Group = group, At = CFrame.new(place.Position * SCALE) * place.Rotation })
		return item
	end
	local face = CFrame.Angles(0, math.pi / 2, 0) -- válec čelem k hráči
	-- Štítek ve tvaru erbu, nýty.
	add("Plate", v(3.7, 4, 0.3), CFrame.new(0, 0.5, 0), rgb(74, 75, 85))
	add("Plate", v(2.9, 0.8, 0.3), CFrame.new(0, 2.7, 0), rgb(74, 75, 85))
	add("Plate", v(2.6, 2.6, 0.29), CFrame.new(0, -1.3, 0) * CFrame.Angles(0, 0, math.pi / 4), rgb(74, 75, 85))
	for _, spot in ipairs({ v(-1.5, 2.2, 0.2), v(1.5, 2.2, 0.2), v(-1.5, -1.2, 0.2), v(1.5, -1.2, 0.2), v(0, -2.6, 0.2) }) do
		add("Plate", v(0.4, 0.4, 0.4), CFrame.new(spot), rgb(150, 152, 164), METAL, Enum.PartType.Ball)
	end
	-- Mosazný prstenec s ryskami.
	add("Plate", v(0.34, 3, 3), CFrame.new(0, 0.25, 0.16) * face, rgb(185, 138, 69), METAL, ROUND)
	for index = 0, 23 do
		local angle = index / 24 * TAU
		add("Plate", v(0.06, index % 6 == 0 and 0.3 or 0.16, 0.06), CFrame.new(math.sin(angle) * 1.7, 0.25 + math.cos(angle) * 1.7, 0.2) * CFrame.Angles(0, 0, -angle), rgb(232, 194, 122), SMOOTH)
	end
	local glow = add("Plate", v(0.3, 2.66, 2.66), CFrame.new(0, 0.25, 0.2) * face, rgb(255, 215, 106), Enum.Material.Neon, ROUND)
	-- Otočný váleček s klíčovou dírkou.
	add("Core", v(0.34, 2.4, 2.4), CFrame.new(0, 0, 0.24) * face, rgb(206, 158, 84), METAL, ROUND)
	for index = 1, 3 do
		add("Core", v(0.345 + index * 0.006, 2.1 - index * 0.5, 2.1 - index * 0.5), CFrame.new(0, 0, 0.24) * face, index % 2 == 0 and rgb(206, 158, 84) or rgb(150, 110, 56), METAL, ROUND)
	end
	add("Core", v(0.4, 0.62, 0.62), CFrame.new(0, 0.17, 0.24) * face, rgb(21, 17, 15), SMOOTH, ROUND)
	add("Core", v(0.26, 0.8, 0.4), CFrame.new(0, -0.25, 0.24), rgb(21, 17, 15), SMOOTH)
	add("Core", v(0.1, 0.34, 0.42), CFrame.new(0, 0.95, 0.24), rgb(255, 240, 196), SMOOTH)
	local dot = add("Dot", v(0.3, 0.3, 0.3), CFrame.new(), rgb(255, 90, 58), Enum.Material.Neon, Enum.PartType.Ball)
	-- Nástroje s rukavicemi. Počátek je v klíčové dírce.
	local function tool(group, width, color)
		add(group, v(width, width, 0.7), CFrame.new(0, 0, 0.3), color)
		add(group, v(width, 2.5, width), CFrame.new(0, -1.15, 0.86) * CFrame.Angles(0.24, 0, 0), color)
		add(group, v(0.95, 1, 0.9), CFrame.new(0, -2.7, 1.3) * CFrame.Angles(0.3, 0, 0), rgb(77, 54, 38), SMOOTH)
		add(group, v(1.1, 0.55, 1.05), CFrame.new(0, -3.4, 1.55) * CFrame.Angles(0.3, 0, 0), rgb(59, 90, 63), SMOOTH)
	end
	tool("Pick", 0.11, rgb(223, 228, 234))
	tool("Wrench", 0.17, rgb(154, 162, 173))
	local light = New("PointLight", { Color = rgb(255, 214, 160), Range = 5, Brightness = 1.2, Parent = glow })

	local self = { Model = model, Light = light }
	-- info = { Aim, Turn (0 až 1), Fit, Shake, Tools (0 až 1, jak moc jsou vidět), Broken, Done }
	function self.Set(info)
		local angle = info.Turn * math.pi / 2
		local shake = info.Shake * 0.05
		local out = (1 - info.Tools) * 3
		local aim = info.Aim + angle
		local side = math.sin(aim)
		local frames = {
			Plate = CFrame.new(),
			Core = CFrame.new(0, 0.25 * SCALE, 0) * CFrame.Angles(0, 0, -angle + shake * 0.6),
			Dot = CFrame.new(v(side * 1.7, 0.25 + math.cos(aim) * 1.7, 0.36) * SCALE),
			Pick = CFrame.new(v(0.06 + side * 0.1, 0.42 + math.cos(aim) * 0.08 - out - (info.Broken and 1.3 or 0), 0.5 + (info.Broken and 1.4 or 0)) * SCALE) * CFrame.Angles(0, 0.3, -0.95 * math.sin(aim / 2) + shake),
			Wrench = CFrame.new(v(-0.05, 0.02 - out, 0.5) * SCALE) * CFrame.Angles(0, -0.4, 0.75 - angle * 0.5 + shake * 0.5),
		}
		for _, piece in ipairs(pieces) do
			piece.Item.CFrame = at * frames[piece.Group] * piece.At
			if piece.Group == "Pick" or piece.Group == "Wrench" or piece.Group == "Dot" then
				piece.Item.Transparency = info.Tools < 0.03 and 1 or 0
			end
		end
		dot.Color = rgb(255, 90, 58):Lerp(rgb(255, 215, 106), info.Fit)
		glow.Transparency = 1 - math.max(info.Done or 0, info.Fit >= 1 and 0.55 or 0)
	end
	return self
end

---------------------------------------------------------------- dveře
-- Křídlo dveří domu (kloub Door v modelu). Otevře se jen u hráče, který zámek vylomil.
local function leafOf(id, door)
	for _, prompt in ipairs(CollectionService:GetTagged("DoorPrompt")) do
		if prompt:GetAttribute("Home") == id then
			local parts, left = {}, 0
			for _, item in ipairs(prompt.Parent.Parent:GetChildren()) do
				if item:IsA("BasePart") and item:GetAttribute("Joint") == "Door" then
					table.insert(parts, { Item = item, At = door:ToObjectSpace(item.CFrame) })
					left = math.min(left, parts[#parts].At.Position.X - item.Size.X / 2)
				end
			end
			return parts, left
		end
	end
	return {}, 0
end

local function swing(scene, share)
	local hinge = CFrame.new(scene.Hinge, 0, -0.1)
	local turn = hinge * CFrame.Angles(0, -1.9 * share, 0) * hinge:Inverse()
	for _, piece in ipairs(scene.Leaf) do
		piece.Item.CFrame = scene.Door * turn * piece.At
	end
end

---------------------------------------------------------------- scéna a ovládání
-- send(co) = zpráva na server, show(ano/ne) = ukázat HUD.
function LockPick.Create(gui, send, show)
	local self = {}
	local scene = nil
	local held, aim = false, 0
	local touch = UserInputService.TouchEnabled

	local hud = New("Frame", { Name = "LockPick", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 8, Parent = gui })
	local left = Theme.Brassed({ Name = "Picks", Position = UDim2.fromOffset(28, 24), Size = UDim2.fromOffset(196, 52), Parent = hud }, 12)
	Icons.Supply("Lockpick", { Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(42, 42), Parent = left })
	Theme.Label({ Text = "Lockpicks", TextSize = 18, Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -54, 1, 0), Parent = left })
	local count = Theme.Label({ Name = "Count", Text = "", TextSize = 22, TextColor3 = Theme.Coin, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 50, 1, 0), Parent = left })
	local right = Theme.Brassed({ Name = "House", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 24), Size = UDim2.fromOffset(140, 52), Parent = hud }, 12)
	local house = Theme.Heading({ Name = "Number", Text = "", TextSize = 22, TextColor3 = Theme.Coin, Center = true, Size = UDim2.fromScale(1, 1), Parent = right })
	local note = Theme.Heading({ Name = "Note", Text = "", TextSize = 38, TextColor3 = Theme.Coin, Outline = 4, Center = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.16), Size = UDim2.fromOffset(700, 52), Parent = hud })
	local keys = New("Frame", { Name = "Keys", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -28), Size = UDim2.fromOffset(620, 52), BackgroundTransparency = 1, Parent = hud }, { Theme.List("Horizontal", 12, "Center", "Center") })
	local caps = {}
	local function key(name, cap, text, order, press)
		local pill = New("TextButton", { Name = name, LayoutOrder = order, Text = "", AutoButtonColor = false, BackgroundColor3 = Theme.Base, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 50), Parent = keys }, {
			Theme.Corner(12, true),
			Theme.Stroke(Theme.Gold, 2, true),
			Theme.List("Horizontal", 10, "Left", "Center"),
			New("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 16) }),
		})
		local box = New("Frame", { Name = "Cap", LayoutOrder = 1, Size = UDim2.fromOffset(math.max(36, 18 + #cap * 10), 36), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = pill }, { Theme.Corner(8, true) })
		Theme.Label({ Text = cap, TextSize = 18, Center = true, Size = UDim2.fromScale(1, 1), Parent = box })
		Theme.Label({ Text = text, LayoutOrder = 2, TextSize = 18, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = pill })
		caps[name] = box
		if press then
			pill.MouseButton1Down:Connect(function()
				press(true)
			end)
			pill.MouseButton1Up:Connect(function()
				press(false)
			end)
			pill.MouseLeave:Connect(function()
				press(false)
			end)
		end
	end
	key("Move", touch and "Drag" or "Mouse", "Move the pick", 1)
	key("Turn", touch and "Hold" or "D", "Turn the lock", 2, function(on)
		held = on
	end)
	key("Leave", touch and "X" or "Q", "Leave", 3, function(on)
		if on then
			self.Stop()
		end
	end)

	function self.Busy()
		return scene ~= nil
	end

	local function finish()
		if not scene then
			return
		end
		local old = scene
		scene, held = nil, false
		old.Lock.Model:Destroy()
		if old.Glow then
			old.Glow:Destroy()
		end
		if old.Root and old.Root.Parent then
			old.Root.Anchored = false
			if old.Stand then
				old.Root.CFrame = old.Stand
			end
		end
		for _, part in ipairs(old.Hidden) do
			part.LocalTransparencyModifier = 0
		end
		-- Dveře se zavřou, až bude hráč uvnitř.
		if old.Opened then
			task.delay(1.2, swing, old, 0)
		end
		Fight.Custom = nil
		hud.Visible = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		show(true)
	end

	function self.Stop()
		if scene and scene.Stage == "Pick" then
			send("Stop")
			finish()
		end
	end

	-- info ze serveru = { Id, Number, Hard, Door = střed nabídky u dveří, Picks }
	function self.Open(info)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if scene or not root then
			return
		end
		-- Nabídka visí 0,8 studu před středem dveří a 4 nad prahem.
		local door = info.Door * CFrame.new(0, -4, -0.6)
		local lock = door * CFrame.new(1.05, 3.3, 0)
		scene = { Info = info, Stage = "Pick", Began = os.clock(), Door = door, At = lock, Root = root, Stand = root.CFrame, State = { Turn = 0, Strain = 0 }, Picks = info.Picks, Spot = math.random() * 4.4 - 2.2, Hidden = {}, From = workspace.CurrentCamera.CFrame }
		scene.Lock = LockPick.Build(lock, workspace)
		scene.Leaf, scene.Hinge = leafOf(info.Id, door)
		aim, held = 0, false
		root.Anchored = true
		local feet = door * CFrame.new(1.05, 0, 3)
		root.CFrame = CFrame.lookAt(v(feet.X, root.Position.Y, feet.Z), v(door.X, root.Position.Y, door.Z) + door.RightVector * 1.05)
		scene.Kneel = root.CFrame
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") or part:IsA("Decal") then
				table.insert(scene.Hidden, part)
			end
		end
		house.Text, count.Text, note.Text = "House " .. info.Number, "x" .. info.Picks, ""
		hud.Visible = true
		show(false)
		UserInputService.MouseBehavior = touch and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
		workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		Sounds.Play("UiOpen", 0.8)
		Fight.Custom = function()
			return scene and LockPick.Pose(smooth(0, KNEEL, os.clock() - scene.Began) * (scene.Opened and 1 - smooth(0.3, 0.8, os.clock() - scene.Opened) or 1), os.clock()) or nil
		end
	end

	local function say(text, color)
		note.Text, note.TextColor3 = text, color
		note.Visible = text ~= ""
	end

	local function broke()
		scene.Picks -= 1
		scene.Broken = os.clock()
		count.Text = "x" .. scene.Picks
		count.TextColor3 = Theme.Bad
		Motion.Bump(count, 0.3)
		say("The lockpick broke", Theme.Bad)
		Sounds.Play("UiClose", 1.7)
		Sounds.At("VoiceStone", scene.At.Position, 1.9, 0.8)
		Chests.Burst(scene.At.Position, { rgb(223, 228, 234), rgb(255, 200, 110) }, 8, 3)
		send("Break")
	end

	local function opened()
		scene.Opened, scene.Stage = os.clock(), "Open"
		say("Unlocked", Theme.Coin)
		Sounds.Play("QuestDone", 1.25)
		Sounds.At("PorciniPlop", scene.At.Position, 1.5)
		send("Open")
		-- Ze škvíry vyjde teplé světlo.
		scene.Glow = New("Part", { Name = "DoorGlow", Size = v(0.1, 6.6, 0.1), Color = rgb(255, 214, 140), Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, CFrame = scene.Door * CFrame.new(1.7, 3.3, -0.35), Parent = workspace }, { New("PointLight", { Color = rgb(255, 190, 110), Range = 16, Brightness = 0 }) })
		if #scene.Leaf == 0 then
			TweenService:Create(scene.Glow, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Transparency = 0.1, Size = v(0.5, 6.6, 0.1) }):Play()
		end
		TweenService:Create(scene.Glow.PointLight, TweenInfo.new(0.9), { Brightness = 3 }):Play()
	end

	-- Kam se kamera dívá: nejdřív přes rameno na dveře, pak zblízka na zámek.
	function self.Camera(now)
		local near = smooth(KNEEL, KNEEL + ZOOM, now - scene.Began)
		if scene.Opened then
			near *= 1 - smooth(0.25, 1.1, now - scene.Opened)
		end
		local wide = scene.Door * CFrame.new(-4.6, 5.4, 9.6)
		local close = scene.At * CFrame.new(0.06, -0.02, 2.15)
		local look = (scene.Door * CFrame.new(0.4, 3.4, 0)).Position:Lerp(scene.At.Position + v(0, 0.02, 0), near)
		local goal = CFrame.lookAt(wide.Position:Lerp(close.Position, near), look)
		local start = smooth(0, KNEEL, now - scene.Began)
		return start < 1 and scene.From:Lerp(goal, start) or goal, 50 - 6 * near, near
	end

	function self.Tick(now, dt)
		if not scene then
			return
		end
		local humanoid = scene.Root.Parent and scene.Root.Parent:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or scene.Opened and now - scene.Opened > OPEN then
			if not scene.Opened then
				send("Stop")
			end
			finish()
			return
		end
		local frame, view, near = self.Camera(now)
		local camera = workspace.CurrentCamera
		camera.CFrame, camera.FieldOfView = frame, view
		-- Klek: postava klesne, zblízka zmizí, ať nezakrývá zámek.
		local down = smooth(0, KNEEL, now - scene.Began) * (scene.Opened and 1 - smooth(0.3, 0.8, now - scene.Opened) or 1)
		scene.Root.CFrame = scene.Kneel * CFrame.new(0, -0.9 * down, 0)
		for _, part in ipairs(scene.Hidden) do
			part.LocalTransparencyModifier = near > 0.55 and 1 or 0
		end
		local state, working = scene.State, near >= 0.98 and scene.Stage == "Pick"
		if scene.Broken and now - scene.Broken > 0.9 then
			scene.Broken = nil
			say("", Theme.Coin)
			count.TextColor3 = Theme.Coin
			scene.Spot = math.random() * 4.4 - 2.2
			if scene.Picks <= 0 then
				finish()
				return
			end
		end
		local fit = LockPick.Fit(aim, scene.Spot, scene.Info.Hard)
		local turning = held and working and not scene.Broken
		if working and not scene.Broken then
			local result = LockPick.Step(state, fit, turning, dt)
			if result == "Break" then
				broke()
			elseif result == "Open" then
				opened()
			elseif turning and now > (scene.Tock or 0) then
				scene.Tock = now + (state.Strain > 0 and 0.09 or 0.24)
				Sounds.Play("UiHover", state.Strain > 0 and 0.7 + state.Strain or 1.3 + state.Turn * 0.5)
			end
		end
		caps.Turn.BackgroundColor3 = turning and Theme.Gold or Theme.Panel
		caps.Move.BackgroundColor3 = working and not turning and Theme.Gold or Theme.Panel
		if scene.Opened then
			swing(scene, smooth(0.45, 1.35, now - scene.Opened))
			if now - scene.Opened > 0.4 then
				scene.Lock.Model:Destroy()
				return
			end
		end
		scene.Lock.Set({
			Aim = aim,
			Turn = scene.Opened and 1 or state.Turn,
			Fit = scene.Opened and 1 or fit,
			Shake = state.Strain > 0 and math.sin(now * 90) * state.Strain or 0,
			Tools = smooth(0.5, 0.95, near),
			Broken = scene.Broken ~= nil,
			Done = scene.Opened and 1 - smooth(0.2, 0.8, now - scene.Opened) or 0,
		})
	end

	UserInputService.InputChanged:Connect(function(input)
		if not scene or scene.Stage ~= "Pick" then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
			aim = math.clamp(aim + input.Delta.X * (touch and 0.011 or 0.006), -2.6, 2.6)
		elseif input.KeyCode == Enum.KeyCode.Thumbstick1 then
			self.Stick = math.abs(input.Position.X) > 0.15 and input.Position.X or 0
		end
	end)
	local TURNS = { [Enum.KeyCode.D] = true, [Enum.KeyCode.ButtonR2] = true }
	UserInputService.InputBegan:Connect(function(input)
		if scene and TURNS[input.KeyCode] then
			held = true
		elseif scene and (input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB) then
			self.Stop()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if TURNS[input.KeyCode] then
			held = false
		end
	end)

	function self.Start()
		RunService:BindToRenderStep("LockPick", Enum.RenderPriority.Camera.Value + 1, function(dt)
			if scene and self.Stick then
				aim = math.clamp(aim + self.Stick * dt * 1.8, -2.6, 2.6)
			end
			self.Tick(os.clock(), dt)
		end)
	end
	return self
end

return LockPick
