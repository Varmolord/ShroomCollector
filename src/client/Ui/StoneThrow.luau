-- Házení kamínků u hráče. S kamínkem v ruce se u vody nabídne F: kamera předvede hod jako ve filmu, na vodě se ukáže měřítko
-- a nakonec je vidět, kam kamínek doletěl. Jinde se kamínek prostě hodí kliknutím.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Materials = require(Modules:WaitForChild("Materials"))
local Stones = require(Modules:WaitForChild("Stones"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local ActionHint = require(script.Parent:WaitForChild("ActionHint"))
local Chests = require(script.Parent:WaitForChild("Chests"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local StoneThrow = {}

local New = Theme.New
local v = Vector3.new
local SEE = 260
local GIVE_UP = 9 -- za kolik sekund míření se kamera vrátí
local WINDUP, RELEASE = 1, 0.72 -- jak dlouho trvá nápřah a kdy v něm kamínek opustí ruku
local SLOW, SLOW_UNTIL, FLY = 0.42, 0.5, 0.8 -- první chvíle letu je zpomalená
local CARD = 4.2
local EVERY, FAN = 5, 0.6 -- metrů mezi čarami na vodě a jak široký je vějíř
local WIDE = 320

local flying = {} -- { Pieces, Index, Start, Part }
local folder = nil

local function ring(position, size)
	local disc = Instance.new("Part")
	disc.Shape, disc.Size, disc.Material, disc.Color, disc.Transparency = Enum.PartType.Cylinder, v(0.06, 1, 1), Enum.Material.Neon, Color3.fromRGB(226, 244, 255), 0.35
	disc.Anchored, disc.CanCollide, disc.CanTouch, disc.CanQuery, disc.CastShadow = true, false, false, false, false
	disc.CFrame = CFrame.new(position.X, WorldMap.WaterLevel + 0.1, position.Z) * CFrame.Angles(0, 0, math.pi / 2)
	disc.Parent = folder
	TweenService:Create(disc, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = v(0.03, size, size), Transparency = 1 }):Play()
	task.delay(0.9, disc.Destroy, disc)
end

local WATER = { Color3.fromRGB(226, 244, 255), Color3.fromRGB(150, 205, 235) }
local function touch(kind, position, index)
	if kind == "Skip" then
		ring(position, 9)
		Chests.Burst(position, WATER, 7, 8)
		Sounds.At("BossSplash", position, 1.7 + index * 0.06, 0.5)
	elseif kind == "Sink" then
		ring(position, 14)
		Chests.Burst(position, WATER, 16, 12)
		Sounds.At("PorciniPlop", position, 0.8)
	else
		Chests.Burst(position, { Color3.fromRGB(168, 172, 174), Color3.fromRGB(128, 124, 126) }, 6, 6)
		Sounds.At("VoiceStone", position, 1.5, 0.6)
	end
end

local mine = nil -- rozjetá filmová scéna, která čeká na výsledek hodu

local function launch(info)
	local first = info.Pieces[1]
	local stone = Materials.Pebble(info.Id or "Pebble")
	stone.Anchored = true
	stone.CFrame = CFrame.new(first.From)
	stone.Parent = folder
	Sounds.At("BossThrow", first.From, 1.9, 0.5)
	return { Pieces = info.Pieces, Index = 1, Start = os.clock(), Part = stone }
end

-- Zpráva ze serveru: info = { By, Id, Pieces, Skips, Meters, Best, Record }.
function StoneThrow.Play(info)
	if info.By == Players.LocalPlayer and mine and not mine.Info then
		mine.Info = info -- vyletí, až ho ruka pustí
		return
	end
	if not folder or (info.Pieces[1].From - workspace.CurrentCamera.CFrame.Position).Magnitude > SEE then
		return
	end
	if info.By and info.By ~= Players.LocalPlayer then
		Fight.Swing({ By = info.By, Kind = "Fist", Step = 1, Seconds = 0.45, Mine = true, Quiet = true })
	end
	table.insert(flying, launch(info))
end

-- Posune jeden letící kamínek. Vrací true, když doletěl.
function StoneThrow.Step(stone, now)
	local piece = stone.Pieces[stone.Index]
	while piece and now - stone.Start >= piece.Time do
		touch(piece.End, Stones.At(piece, piece.Time), stone.Index)
		stone.Start += piece.Time
		stone.Index += 1
		piece = stone.Pieces[stone.Index]
	end
	if not piece then
		return true
	end
	stone.Part.CFrame = CFrame.new(Stones.At(piece, now - stone.Start)) * CFrame.Angles(0.12, now * 24, 0)
	return false
end

---------------------------------------------------------------- filmová scéna
local function smooth(a, b, t)
	t = math.clamp((t - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Kde je kamera, kam se dívá a jak je široká. scene = { Feet, Way, Right }, t = čas ve fázi, stone = poloha kamínku, far = délka hodu ve studech.
function StoneThrow.Camera(scene, stage, t, stone, far)
	local up = v(0, 1, 0)
	local function at(right, height, ahead)
		return scene.Feet + scene.Right * right + up * height + scene.Way * ahead
	end
	if stage == "Aim" then
		return at(5.4, 7.4, -8.6), at(2.6, 0.6, 22), 50
	elseif stage == "Throw" then
		local k = smooth(0, WINDUP, t)
		return at(8.6 - 1.6 * k, 3, 7 + 1.2 * k), at(0.9, 3.2 - 0.3 * k, 0.6), 46
	elseif stage == "Fly" then
		local k = smooth(0, 0.9, t)
		local level = v(stone.X, WorldMap.WaterLevel, stone.Z)
		return level + scene.Right * (1.5 + 0.6 * math.sin(t * 1.4)) + up * (1.6 + 0.6 * k) - scene.Way * (4.8 + 1.6 * k), level + up * 0.9 + scene.Way * 7, 60
	end
	local k, size = smooth(0, 1.6, t), math.clamp(far / 75, 0.45, 2)
	return at((9 - 2 * k) * size, 6 + (7 + 13 * k) * size, -(8 + 7 * k) * size), at(2.5 * size, 0, far * (0.4 + 0.06 * k)), 54
end

-- Postoj při míření, nápřahu a švihu. aim a t = jak dlouho hráč míří a jak dlouho už háže (nil = ještě ne).
function StoneThrow.Pose(aim, t)
	local function turn(pitch, yaw, roll)
		return CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch), 0, math.rad(roll or 0))
	end
	local a = smooth(0, 0.5, aim)
	local wind = t and smooth(0, 0.5, t) or 0
	local cut = t and smooth(0.55, 0.8, t) or 0
	local rest = t and 1 - smooth(1.5, 2.2, t) or 1
	return {
		Weight = a * rest,
		RightShoulder = turn(48 + 14 * wind + 6 * cut, -34 - 48 * wind + 138 * cut),
		RightElbow = CFrame.Angles(math.rad((48 + 30 * wind) * (1 - cut)), 0, 0),
		LeftShoulder = turn(34 + 12 * wind - 40 * cut, 22),
		Waist = CFrame.Angles(math.rad(-8 - 6 * wind - 8 * cut), math.rad(-18 - 26 * wind + 74 * cut), 0),
	}
end

-- Které čáry se na vodě nakreslí: { metry, hlavní čára s číslem? }. length = kolik studů vody před hráčem je.
function StoneThrow.Marks(length)
	local list = {}
	for meters = EVERY, math.floor(Stones.Longest / Stones.Studs), EVERY do
		if meters * Stones.Studs > length + EVERY * Stones.Studs then
			break
		end
		table.insert(list, { meters, meters % 10 == 0 })
	end
	return list
end

local function plate(properties)
	properties.Material = properties.Material or Enum.Material.Neon
	properties.Anchored, properties.CanCollide, properties.CanTouch, properties.CanQuery, properties.CastShadow = true, false, false, false, false
	return New("Part", properties)
end

-- Měřítko na hladině: oblouky po pěti metrech, čísla po deseti a vlaječka na osobním rekordu.
local function ruler(scene, best)
	local holder = New("Folder", { Name = "Ruler", Parent = folder })
	local level = WorldMap.WaterLevel + 0.12
	local base = math.atan2(scene.Way.X, scene.Way.Z)
	local function spot(radius, angle)
		return v(scene.Feet.X + math.sin(base + angle) * radius, level, scene.Feet.Z + math.cos(base + angle) * radius)
	end
	local function wet(place)
		return WorldMap.Height(place.X, place.Z) < WorldMap.WaterLevel - 0.3
	end
	local function arc(radius, width, color, clear)
		local count = math.max(6, math.floor(radius * FAN * 2 / 3))
		for index = 1, count do
			local angle = ((index - 0.5) / count * 2 - 1) * FAN
			local place = spot(radius, angle)
			if wet(place) then
				plate({ Name = "Line", Size = v(radius * FAN * 2 / count + 0.1, 0.06, width), Color = color, Transparency = clear, CFrame = CFrame.lookAt(place, v(scene.Feet.X, level, scene.Feet.Z)), Parent = holder })
			end
		end
	end
	for _, mark in ipairs(StoneThrow.Marks(scene.Start + scene.Length)) do
		local radius = mark[1] * Stones.Studs
		arc(radius, mark[2] and 0.4 or 0.18, Color3.fromRGB(255, 248, 230), mark[2] and 0.15 or 0.55)
		if mark[2] then
			for _, angle in ipairs({ -FAN * 0.9, FAN * 0.9 }) do
				local place = spot(radius + 2.4, angle)
				if wet(place) then
					local tall = 4 + mark[1] * 0.06
					-- Horní strana desky: text se čte od hráče.
					local board = plate({ Name = "Number", Size = v(tall * 2.2, 0.05, tall), Transparency = 1, Material = Enum.Material.SmoothPlastic, CFrame = CFrame.lookAt(place, place + scene.Way), Parent = holder })
					local face = New("SurfaceGui", { Face = Enum.NormalId.Top, LightInfluence = 0, CanvasSize = Vector2.new(220, 100), Parent = board })
					Theme.Label({ Text = mark[1] .. " m", TextSize = 74, Outline = 6, Center = true, Size = UDim2.fromScale(1, 1), Parent = face })
				end
			end
		end
	end
	if best > 0 then
		local radius = best * Stones.Studs
		arc(radius, 0.55, Theme.Gold, 0.05)
		local place = spot(radius, -FAN * 0.5)
		plate({ Name = "Pole", Size = v(0.16, 4, 0.16), Color = Color3.fromRGB(138, 90, 56), Material = Enum.Material.Wood, CFrame = CFrame.new(place + v(0, 1.9, 0)), Parent = holder })
		plate({ Name = "Flag", Size = v(2, 1.1, 0.1), Color = Theme.Gold, Material = Enum.Material.Fabric, CFrame = CFrame.lookAt(place, place + scene.Way) * CFrame.new(1, 3.3, 0), Parent = holder })
		plate({ Name = "Buoy", Shape = Enum.PartType.Ball, Size = v(1.3, 1.3, 1.3), Color = Theme.Sets.Red.Main, Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(place), Parent = holder })
	end
	return holder
end

-- Tečkovaná čára od břehu k místu dopadu.
local function trace(scene, finish)
	local level = WorldMap.WaterLevel + 0.16
	local way = v(finish.X - scene.Feet.X, 0, finish.Z - scene.Feet.Z)
	local count = math.floor(way.Magnitude / 2.4)
	for index = 1, count do
		local place = scene.Feet + way * (index / count)
		plate({ Name = "Dot", Size = v(0.24, 0.06, 1.1), Color = Theme.Coin, Transparency = 0.1, CFrame = CFrame.lookAt(v(place.X, level, place.Z), v(finish.X, level, finish.Z) + way * 0.01), Parent = scene.Ruler })
	end
	plate({ Name = "End", Shape = Enum.PartType.Cylinder, Size = v(0.1, 2.2, 2.2), Color = Theme.Coin, CFrame = CFrame.new(finish.X, level, finish.Z) * CFrame.Angles(0, 0, math.pi / 2), Parent = scene.Ruler })
end

-- fight = míření, action = zprávy na server, isBusy = kdy házet nejde, show(ano/ne) = ukázat HUD.
function StoneThrow.Create(gui, fight, action, isBusy, show)
	local self = {}
	local touch_ = UserInputService.TouchEnabled
	local holding, count, freeAt = false, nil, 0
	local picked, bag = "Pebble", {} -- který kamínek drží a co má v batohu
	local scene = nil -- { Stage, At, Feet, Way, Right, Start, Length, Ruler, Needle }
	local offered = nil -- voda, u které hráč stojí

	---------------------------------------------------------------- HUD
	local root = New("Frame", { Name = "StoneThrow", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -104), Size = UDim2.fromOffset(WIDE, 62), BackgroundTransparency = 1, Visible = false, ZIndex = 8, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local track = Theme.Brassed({ Name = "Track", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 30), Parent = root }, 8)
	-- Čím blíž ke středu, tím plošší hod.
	for _, zone in ipairs({ { 0.92, Theme.Sets.Crimson.Main }, { 0.56, Theme.Gold }, { 0.2, Theme.Sets.Green.Main } }) do
		New("Frame", { Name = "Zone", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(zone[1], 0, 0, 14), BackgroundColor3 = zone[2], BorderSizePixel = 0, Parent = track }, { Theme.Corner(5) })
	end
	local needle = New("Frame", { Name = "Needle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.04, 0.5), Size = UDim2.fromOffset(6, 34), BackgroundColor3 = Theme.White, BorderSizePixel = 0, ZIndex = 3, Parent = track }, { Theme.Corner(3), Theme.Stroke(Theme.Ink, 2, true) })
	local hint = Theme.Label({ Name = "Hint", Text = "", TextSize = 18, Outline = 2, Center = true, Size = UDim2.new(1, 0, 0, 24), Parent = root })
	local bars = {}
	for index, side in ipairs({ 0, 1 }) do
		bars[index] = New("Frame", { Name = "FilmBar" .. index, AnchorPoint = Vector2.new(0, side), Position = UDim2.new(0, 0, side, side == 0 and -60 or 60), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.fromRGB(11, 18, 18), BorderSizePixel = 0, ZIndex = 6, Visible = false, Parent = gui })
	end
	local meter = New("Frame", { Name = "ThrowMeter", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -60, 0, 96), Size = UDim2.fromOffset(300, 96), BackgroundTransparency = 1, Visible = false, ZIndex = 8, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local meters = Theme.Label({ Name = "Meters", Text = "", TextSize = 50, Outline = 4, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, 0, 0, 56), Parent = meter })
	local skipped = Theme.Label({ Name = "Skips", Text = "", TextSize = 27, TextColor3 = Theme.Coin, Outline = 3, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 34), Parent = meter })
	local card = Theme.Brassed({ Name = "ThrowCard", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -60, 0.45, 0), Size = UDim2.fromOffset(290, 212), Visible = false, ZIndex = 8, Parent = gui }, 14)
	New("UIScale", { Name = "Scale", Parent = card })
	local cardTitle = Theme.Heading({ Name = "Title", Text = "", TextSize = 24, TextColor3 = Theme.Coin, Center = true, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 32), Parent = card })
	local cardMeters = Theme.Label({ Name = "Meters", Text = "", TextSize = 50, Center = true, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 62), Parent = card })
	local lines = {}
	for index, name in ipairs({ "Skips", "Best" }) do
		Theme.Label({ Text = index == 1 and "Skips" or "Your best", TextSize = 17, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(24, 94 + index * 32), Size = UDim2.fromOffset(140, 26), Parent = card })
		lines[index] = Theme.Label({ Name = name, Text = "", TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -144, 0, 94 + index * 32), Size = UDim2.fromOffset(120, 26), Parent = card })
	end

	---------------------------------------------------------------- kamínek v ruce
	-- Jmenuje se jako nástroj, takže zbraň mezitím zmizí (viz Fight.Hide).
	local function hold(on)
		local character = Players.LocalPlayer.Character
		local old = character and character:FindFirstChild("ShroomTool")
		if old and (not on or old:GetAttribute("Pebble")) then
			old:Destroy()
		end
		local hand = on and character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
		if hand then
			local tool = New("Model", { Name = "ShroomTool" })
			tool:SetAttribute("Pebble", true)
			local stone = Materials.Pebble(picked)
			stone.Massless, stone.Parent = true, tool
			New("Weld", { Part0 = hand, Part1 = stone, C0 = CFrame.new(0, hand.Name == "RightHand" and -0.2 or -1, -0.25), Parent = stone })
			tool.Parent = character
		end
	end
	local function body()
		local character = Players.LocalPlayer.Character
		local part = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if part and humanoid and humanoid.Health > 0 then
			return part, humanoid
		end
		return nil
	end
	local function has()
		return count == nil or count > 0
	end

	function self.Away()
		if holding then
			holding, offered = false, nil
			hold(false)
			ActionHint.Set("Stone", nil)
			freeAt = os.clock() + 0.25 -- stejné kliknutí už nesmí máchnout zbraní
		end
	end

	---------------------------------------------------------------- scéna
	local function film(on)
		for index, bar in ipairs(bars) do
			bar.Visible = true
			TweenService:Create(bar, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = UDim2.new(1, 0, on and 0.085 or 0, on and 60 or 0) }):Play()
			if not on then
				task.delay(0.5, function()
					bar.Visible = scene ~= nil
				end)
			end
		end
		show(not on)
	end

	local function finish()
		if not scene then
			return
		end
		local old = scene
		scene, mine = nil, nil
		if old.Ruler then
			old.Ruler:Destroy()
		end
		if old.Flying then
			old.Flying.Part:Destroy()
		end
		if old.Root and old.Root.Parent then
			old.Root.Anchored = false
		end
		Fight.Custom = nil
		root.Visible, meter.Visible, card.Visible = false, false, false
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		TweenService:Create(camera, TweenInfo.new(0.4), { FieldOfView = 70 }):Play()
		film(false)
		freeAt = os.clock() + 0.25
		if holding and has() then
			hold(true)
		else
			self.Away()
		end
	end
	self.Cancel = finish

	local function begin(water)
		local part = body()
		if scene or not part then
			return
		end
		local way = water.Way
		local feet = part.Position - v(0, 3, 0)
		scene = { Stage = "Aim", Began = os.clock(), At = os.clock(), Root = part, Feet = feet, Way = way, Right = v(-way.Z, 0, way.X), Start = water.Start, Length = water.Length }
		part.Anchored = true
		part.CFrame = CFrame.lookAt(part.Position, part.Position + way)
		ActionHint.Set("Stone", nil)
		scene.Ruler = ruler(scene, self.Best or 0)
		hint.Text, hint.TextColor3 = touch_ and "Tap when it is in the green" or "Click when it is in the green", Theme.White
		root.Visible = true
		Motion.PopIn(root)
		scene.From = workspace.CurrentCamera.CFrame
		workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		film(true)
		Sounds.Play("UiOpen")
		Fight.Custom = function()
			return scene and StoneThrow.Pose(os.clock() - scene.Began, scene.Stage ~= "Aim" and os.clock() - scene.Threw or nil) or nil
		end
	end

	local function release()
		local place = Stones.Needle(os.clock() - scene.Began)
		local flat = Stones.Flat(place)
		scene.Needle = place
		hint.Text = flat > 0.9 and "Perfect!" or flat > 0.55 and "Good!" or "Too steep"
		hint.TextColor3 = flat > 0.9 and Theme.Good or flat > 0.55 and Theme.Coin or Theme.Bad
		scene.Stage, scene.Threw = "Wait", os.clock()
		mine = scene
		action("throw", { Way = scene.Way, Flat = flat, Show = true, Id = picked })
	end

	local function quick()
		local way = fight.Direction(true)
		if way then
			Fight.Swing({ By = Players.LocalPlayer, Kind = "Fist", Step = 1, Seconds = 0.45, Mine = true, Quiet = true })
			action("throw", { Way = way, Flat = 0.5, Id = picked })
			freeAt = os.clock() + 0.25
			if count and count <= 1 then
				self.Away()
			end
		end
	end

	function self.Busy()
		return scene ~= nil or holding or os.clock() < freeAt
	end
	function self.Filming()
		return scene ~= nil
	end
	-- F teď patří kamínku.
	function self.Offering()
		return offered ~= nil
	end

	-- Poprvé vezme kamínek do ruky, podruhé ho schová.
	function self.Use(id)
		id = id or "Pebble"
		if scene then
			return
		elseif holding and id ~= picked then
			picked = id -- jen vymění kamínek za jiný
			count = bag[id] and bag[id].Count or 0
			hold(true)
			Sounds.Play("UiClick", 0.8)
		elseif holding then
			self.Away()
		elseif not isBusy() and os.clock() >= freeAt then
			holding, picked = true, id
			count = bag[id] and bag[id].Count or count
			hold(true)
			Sounds.Play("UiClick", 0.8)
		end
	end
	function self.Update(state)
		bag = state.Inventory
		count = bag[picked] and bag[picked].Count or 0
		self.Best = state.Stats and state.Stats.Throw or 0
		if count <= 0 and not scene then
			self.Away()
		end
	end

	local function start()
		if offered and not scene and not isBusy() then
			begin(offered)
			return true
		end
		return false
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local kind = input.UserInputType
		local click = kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonR2
		if scene then
			if click and scene.Stage == "Aim" and os.clock() - scene.Began > 0.7 then
				release()
			elseif click and scene.Stage == "Card" and os.clock() - scene.At > 1 then
				finish()
			end
		elseif holding then
			if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonX then
				start()
			elseif click and not offered and not isBusy() and os.clock() >= freeAt then
				quick()
			end
		end
	end)

	-- Kamera plynule přejíždí mezi fázemi, do letu se střihne.
	local function film_(now)
		local stage, t = scene.Stage, now - scene.At
		if stage == "Wait" then
			stage, t = "Aim", 9
			if now - scene.Threw > 0.45 then
				stage, t = "Throw", now - scene.Threw - 0.45
			end
		end
		local stone = scene.Flying and scene.Flying.Part.Position or scene.Feet
		if scene.Stage == "Fly" then
			t = scene.Clock
		end
		local place, look, view = StoneThrow.Camera(scene, stage, t, stone, scene.Far or 30)
		-- Strom ani skála nesmí zůstat mezi kamerou a hráčem.
		if stage ~= "Fly" then
			local eye = scene.Feet + v(0, 4, 0)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { Players.LocalPlayer.Character, folder }
			params.IgnoreWater = true
			local hit = workspace:Raycast(eye, place - eye, params)
			if hit then
				place = eye + (place - eye) * math.max(0.25, hit.Distance / (place - eye).Magnitude - 0.06)
			end
		end
		place = v(place.X, math.max(place.Y, WorldMap.WaterLevel + 1), place.Z)
		local camera = workspace.CurrentCamera
		local goal = CFrame.lookAt(place, look)
		local blend = scene.Stage == "Aim" and smooth(0, 1.1, now - scene.Began) or 1
		camera.CFrame = blend < 1 and scene.From:Lerp(goal, blend) or goal
		camera.FieldOfView = blend < 1 and 70 + (view - 70) * blend or view
	end

	local function play(now, dt)
		local part = body()
		if not part or part ~= scene.Root then
			finish()
			return
		end
		if scene.Stage == "Aim" then
			needle.Position = UDim2.fromScale(0.5 + Stones.Needle(now - scene.Began) * 0.46, 0.5)
			if now - scene.Began > GIVE_UP then
				finish()
				return
			end
		elseif scene.Stage == "Wait" then
			root.Visible = now - scene.Threw < 0.45
			local info = scene.Info
			if info and now - scene.Threw >= RELEASE + 0.1 then
				hold(false)
				scene.Flying, scene.Clock, scene.Stage, scene.At = launch(info), 0, "Fly", now
				scene.Flying.Start = 0
				meter.Visible = true
				local last = info.Pieces[#info.Pieces]
				scene.Finish = Stones.At(last, last.Time)
				scene.Far = v(scene.Finish.X - scene.Feet.X, 0, scene.Finish.Z - scene.Feet.Z).Magnitude
			elseif not info and now - scene.Threw > 3 then
				finish() -- server hod neuznal
				return
			end
		elseif scene.Stage == "Fly" then
			scene.Clock += dt * (scene.Clock < SLOW_UNTIL * SLOW and SLOW or FLY)
			local done = StoneThrow.Step(scene.Flying, scene.Clock)
			local there = done and scene.Finish or scene.Flying.Part.Position
			meters.Text = string.format("%.1f m", Stones.Meters(scene.Feet, there))
			local skips = math.min(scene.Info.Skips, scene.Flying.Index - 1)
			local text = skips > 0 and skips .. (skips == 1 and " skip" or " skips") or ""
			if text ~= skipped.Text then
				skipped.Text = text
				Motion.Bump(meter, 0.12)
			end
			if done then
				scene.Flying.Part.Transparency = 1
				scene.Ended = scene.Ended or now
				if now - scene.Ended > 0.45 then
					local info = scene.Info
					trace(scene, scene.Finish)
					scene.Stage, scene.At = "Card", now
					meter.Visible, skipped.Text = false, ""
					cardTitle.Text = info.Record and "New record!" or info.Skips == 0 and "Plop!" or info.Skips >= 6 and "Great throw!" or "Nice throw"
					cardMeters.Text = string.format("%.1f m", info.Meters)
					lines[1].Text, lines[2].Text = tostring(info.Skips), string.format("%.1f m", math.max(info.Best, info.Record and info.Meters or 0))
				end
			end
		elseif scene.Stage == "Card" then
			if not card.Visible and now - scene.At > 1 then
				card.Visible = true
				Motion.PopIn(card)
				Sounds.Play(scene.Info.Record and "QuestDone" or "UiPopup")
			elseif now - scene.At > CARD + 1 then
				finish()
				return
			end
		end
		film_(now)
	end

	local lookAgain = 0
	function self.Tick(now, dt)
		if scene then
			play(now, dt or 1 / 60)
		elseif holding and now > lookAgain then
			-- Je hráč u vody? Podle směru kamery se najde nejdelší kus hladiny.
			lookAgain = now + 0.25
			local part = body()
			if not part then
				self.Away()
			else
				local look = workspace.CurrentCamera.CFrame.LookVector
				offered = not isBusy() and not WorldMap.IsFrozen(part.Position.X, part.Position.Z) and Stones.Water(part.Position, look, WorldMap.Height, WorldMap.WaterLevel) or nil
				ActionHint.Set("Stone", offered and { Text = "throw the " .. Materials.List[picked].Name:lower(), Press = function(on)
					if on then
						start()
					end
				end } or not isBusy() and { Plain = (touch_ and "Tap" or "Click") .. " to throw the " .. Materials.List[picked].Name:lower() } or nil)
			end
		end
		for index = #flying, 1, -1 do
			if StoneThrow.Step(flying[index], now) then
				flying[index].Part:Destroy()
				table.remove(flying, index)
			end
		end
	end

	function self.Start()
		folder = New("Folder", { Name = "Stones", Parent = workspace })
		-- Až po kameře Robloxu, aby ji scéna přebila.
		RunService:BindToRenderStep("StoneThrow", Enum.RenderPriority.Camera.Value + 1, function(dt)
			self.Tick(os.clock(), dt)
		end)
	end
	return self
end

return StoneThrow
