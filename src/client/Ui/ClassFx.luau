-- Kouzla class u hráče: klávesy Q, E a R, tlačítka s odpočtem nad rychlými sloty a efekty ve světě.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Classes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Classes"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local ClassFx = {}

local New = Theme.New
local v = Vector3.new
local SEE = 160
local PAD = { Q = "ButtonR1", E = "DPadRight", R = "DPadUp" } -- totéž na ovladači

local folder = nil
local moving = {} -- co letí nebo drží na hráči: { Update = function(t) -> hotovo?, Start }

local function part(properties)
	local item = Instance.new("Part")
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
	item.Material = Enum.Material.Neon
	for key, value in pairs(properties) do
		item[key] = value
	end
	item.Parent = folder
	return item
end

local function fade(item, seconds, goal)
	goal.Transparency = 1
	TweenService:Create(item, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	task.delay(seconds, item.Destroy, item)
end

local function wave(position, radius, color)
	local ring = part({ Shape = Enum.PartType.Cylinder, Size = v(0.5, 3, 3), CFrame = CFrame.new(position - v(0, 2.7, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Transparency = 0.25 })
	fade(ring, 0.5, { Size = v(0.15, radius * 2, radius * 2) })
end

-- Dokud se nevrátí true, volá se každý snímek.
local function run(update)
	table.insert(moving, { Update = update, Start = os.clock() })
end

local WHITE = Color3.new(1, 1, 1)

local function rootOf(info)
	return info.By and info.By.Character and info.By.Character:FindFirstChild("HumanoidRootPart")
end

local function flat(direction)
	local way = v(direction.X, 0, direction.Z)
	return way.Magnitude > 0.05 and way.Unit or v(0, 0, -1)
end

-- Podoby kouzel: Shows[Look nebo Kind](info, class, spell). info = { By, Position, Direction, Center }.
local Shows = {}

-- Rána do země: vlna a kameny, u ultimátního několikrát za sebou a pokaždé dál.
function Shows.Slam(info, class, spell)
	local pulses = spell.Pulses or 1
	for pulse = 1, pulses do
		task.delay((pulse - 1) * (spell.Every or 0), function()
			local root = pulse > 1 and rootOf(info)
			local center = root and root.Position or info.Position
			local reach = spell.Radius * (pulses > 1 and 0.45 + pulse / pulses * 0.5 or 0.6)
			Sounds.At("BossSlam", center, 1.1 - pulse * 0.1)
			wave(center, spell.Radius * math.min(1, 0.5 + pulse / pulses * 0.5), class.Color)
			local count = 10 + pulse * 2
			for index = 1, count do
				local angle = index / count * math.pi * 2 + pulse
				local at = center + v(math.cos(angle) * reach, -3, math.sin(angle) * reach)
				local tall = 2.4 + pulse * 0.8
				local rock = part({ Size = v(1.6, tall, 1.6), CFrame = CFrame.new(at - v(0, 2, 0)) * CFrame.Angles(0.5, angle, 0.3), Color = Color3.fromRGB(128, 112, 98), Material = Enum.Material.Slate })
				TweenService:Create(rock, TweenInfo.new(0.16, Enum.EasingStyle.Back), { CFrame = CFrame.new(at + v(0, tall * 0.45, 0)) * CFrame.Angles(0.5, angle, 0.3) }):Play()
				task.delay(0.6, fade, rock, 0.4, { Size = v(0.5, 0.5, 0.5) })
			end
		end)
	end
end
Shows.Ring = Shows.Slam

-- Střely kreslí Ui/Fight, tady je jen záblesk u luku nebo hole.
function Shows.Arrows(info, class)
	Sounds.At("BossThrow", info.Position, 1.7)
	local spark = part({ Shape = Enum.PartType.Ball, Size = v(1, 1, 1), Position = info.Position + flat(info.Direction) * 2, Color = class.Color, Transparency = 0.2 })
	fade(spark, 0.25, { Size = v(4, 4, 4) })
end

-- Štít ze světla. Ultimátní má navíc vlnu a zlaté sloupy.
function Shows.Wall(info, class, spell)
	Sounds.At("MagnusIdle", info.Position, 0.9)
	local dome = part({ Shape = Enum.PartType.Ball, Size = v(2, 2, 2), Position = info.Position, Color = class.Color, Transparency = 0.7, Material = Enum.Material.ForceField })
	TweenService:Create(dome, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = v(spell.Radius, spell.Radius, spell.Radius) * 2 }):Play()
	task.delay(spell.Seconds, fade, dome, 0.4, {})
	if spell.Heal then
		Sounds.At("BossRage", info.Position, 1.6)
		local gold = Color3.fromRGB(255, 224, 138)
		wave(info.Position, spell.Radius, gold)
		for index = 1, 8 do
			local angle = index / 8 * math.pi * 2
			local beam = part({ Size = v(0.9, 2, 0.9), Position = info.Position + v(math.cos(angle) * 9, -2, math.sin(angle) * 9), Color = gold, Transparency = 0.25 })
			TweenService:Create(beam, TweenInfo.new(0.3), { Size = v(0.9, 26, 0.9), Position = beam.Position + v(0, 12, 0) }):Play()
			task.delay(0.55, fade, beam, 0.6, { Size = v(0.1, 30, 0.1) })
		end
	end
end

-- Výpad: světelný pruh tam, kudy rána prošla.
function Shows.Lane(info, class, spell)
	Sounds.At("BossThrow", info.Position, spell.Range > 30 and 0.7 or 1)
	local way = flat(info.Direction)
	local middle = info.Position + way * spell.Range / 2
	local beam = part({ Size = v(spell.Width, 0.4, spell.Range), CFrame = CFrame.lookAt(middle, middle + way), Color = class.Color, Transparency = 0.35 })
	fade(beam, 0.45, { Size = v(0.2, 0.2, spell.Range) })
	if spell.Range > 30 then
		-- Dračí výpad: kroužky, kterými hráč prolétl.
		for index = 1, 5 do
			task.delay(index * 0.06, function()
				local at = info.Position + way * spell.Range * index / 5
				local ring = part({ Shape = Enum.PartType.Cylinder, Size = v(0.4, 3, 3), CFrame = CFrame.lookAt(at, at + way) * CFrame.Angles(0, math.pi / 2, 0), Color = index % 2 == 0 and WHITE or class.Color, Transparency = 0.3 })
				fade(ring, 0.5, { Size = v(0.1, spell.Width * 2, spell.Width * 2) })
			end)
		end
	end
end

-- Tři zářivé seky těsně před hráčem.
function Shows.Claws(info, class, spell)
	Sounds.At("PorciniChop", info.Position, 1.25)
	local way = flat(info.Direction)
	local base = CFrame.lookAt(info.Position + way * 4, info.Position + way * 5)
	for index = -1, 1 do
		task.delay((index + 1) * 0.05, function()
			local slash = part({ Size = v(spell.Width * 1.5, 0.22, 0.5), CFrame = base * CFrame.new(0, index * 1.1, 0) * CFrame.Angles(0, 0, -0.6), Color = index == 0 and WHITE or class.Color, Transparency = 0.05 })
			TweenService:Create(slash, TweenInfo.new(0.16), { CFrame = slash.CFrame + way * (spell.Range - 5) }):Play()
			task.delay(0.12, fade, slash, 0.2, { Size = v(spell.Width * 2, 0.05, 0.1) })
		end)
	end
end

-- Stádo duchů: světelná zvířata běží vlnou dopředu.
function Shows.Herd(info, class, spell)
	Sounds.At("BossRage", info.Position, 0.8)
	local way = flat(info.Direction)
	local side = v(-way.Z, 0, way.X)
	local herd = {}
	for index = 1, 9 do
		local body = {}
		for _, piece in ipairs({ { v(1.5, 1.7, 3), v(0, 0, 0) }, { v(1.2, 1.3, 1.2), v(0, 0.9, -2) }, { v(0.3, 0.9, 0.3), v(0.4, 1.9, -2) }, { v(0.3, 0.9, 0.3), v(-0.4, 1.9, -2) }, { v(0.4, 1.3, 0.4), v(0.5, -1.3, -1) }, { v(0.4, 1.3, 0.4), v(-0.5, -1.3, 1) } }) do
			table.insert(body, { Item = part({ Size = piece[1], Color = index % 3 == 0 and WHITE or class.Color, Transparency = 0.35 }), Offset = CFrame.new(piece[2]) })
		end
		herd[index] = { Body = body, Side = ((index * 0.618) % 1 - 0.5) * 2 * spell.Width * 0.8, Late = index % 3 * 0.12 }
	end
	run(function(t)
		local over = t > spell.Range / spell.Speed + 0.4
		for index, beast in ipairs(herd) do
			local far = math.max(0, t - beast.Late) * spell.Speed
			local at = info.Position + way * far + side * beast.Side + v(0, -1 + math.abs(math.sin(t * 15 + index)) * 1.1, 0)
			for _, piece in ipairs(beast.Body) do
				if over then
					piece.Item:Destroy()
				else
					piece.Item.CFrame = CFrame.lookAt(at, at + way) * CFrame.Angles(math.sin(t * 15 + index) * 0.16, 0, 0) * piece.Offset
					piece.Item.Transparency = far > spell.Range and 1 or 0.35
				end
			end
		end
		return over
	end)
end

-- Trny vyrůstají ze země jeden za druhým.
function Shows.Thorns(info, class, spell)
	Sounds.At("TreeShake", info.Position, 1.2)
	local way = flat(info.Direction)
	local count = math.floor(spell.Range / 2.2)
	for index = 1, count do
		task.delay(index * 2.2 / spell.Speed, function()
			local at = info.Position + way * index * 2.2 + v(math.sin(index * 2.4) * 0.8, -3, math.cos(index * 1.7) * 0.8)
			local tall = 3 + index % 3
			local lean = CFrame.Angles(math.sin(index) * 0.35, index, math.cos(index) * 0.35)
			local thorn = part({ Size = v(0.9, 0.4, 0.9), CFrame = CFrame.new(at) * lean, Color = index % 2 == 0 and class.Color or Color3.fromRGB(236, 224, 210), Material = index % 2 == 0 and Enum.Material.Neon or Enum.Material.SmoothPlastic })
			TweenService:Create(thorn, TweenInfo.new(0.14, Enum.EasingStyle.Back), { Size = v(0.5, tall, 0.5), CFrame = CFrame.new(at) * lean * CFrame.new(0, tall / 2, 0) }):Play()
			task.delay(0.5, fade, thorn, 0.35, { Size = v(0.1, 0.3, 0.1) })
		end)
	end
end

-- Mrak spor. big = ultimátní podoba má víc spor a stoupají výš.
function Shows.Cloud(info, class, spell)
	local center = info.Center or info.Position
	Sounds.At("VoiceBubble", center, 0.7)
	local radius, spores = spell.Radius, {}
	local big = radius > 20
	for index = 1, big and 64 or 34 do
		local size = 0.35 + index % 4 * 0.3
		spores[index] = part({ Shape = Enum.PartType.Ball, Size = v(size, size, size), Position = center, Color = class.Color:Lerp(WHITE, index % 3 * 0.2), Transparency = 0.25 })
	end
	local ground = part({ Shape = Enum.PartType.Cylinder, Size = v(0.2, 2, 2), CFrame = CFrame.new(center - v(0, 2.8, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = class.Color, Transparency = 0.75 })
	TweenService:Create(ground, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Size = v(0.2, radius * 2, radius * 2) }):Play()
	run(function(t)
		local over = t > spell.Seconds
		for index, spore in ipairs(spores) do
			if over then
				spore:Destroy()
			else
				local reach = radius * math.sqrt((index * 0.618) % 1) * math.min(1, t * 3)
				local angle = index * 2.4 + t * (0.5 + index % 3 * 0.25)
				spore.Position = center + v(math.cos(angle) * reach, -2 + (index * 0.37 + t * 0.9) % 1 * (big and 10 or 5), math.sin(angle) * reach)
			end
		end
		if over then
			ground:Destroy()
		end
		return over
	end)
end

-- Déšť šípů na jedno místo.
function Shows.Storm(info, class, spell)
	local center = info.Center or info.Position
	Sounds.At("BossThrow", info.Position, 1.3)
	local ground = part({ Shape = Enum.PartType.Cylinder, Size = v(0.2, 2, 2), CFrame = CFrame.new(center - v(0, 2.8, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = class.Color, Transparency = 0.7 })
	TweenService:Create(ground, TweenInfo.new(0.3), { Size = v(0.2, spell.Radius * 2, spell.Radius * 2) }):Play()
	task.delay(spell.Seconds, fade, ground, 0.4, {})
	for index = 1, math.floor(spell.Seconds * 16) do
		task.delay(0.15 + index / 16, function()
			if not folder then
				return
			end
			local reach, angle = spell.Radius * math.sqrt((index * 0.618) % 1), index * 2.4
			local at = center + v(math.cos(angle) * reach, -2.4, math.sin(angle) * reach)
			local arrow = part({ Size = v(0.22, 3.4, 0.22), CFrame = CFrame.new(at + v(4, 34, 0)) * CFrame.Angles(0, 0, -0.12), Color = index % 4 == 0 and WHITE or class.Color })
			TweenService:Create(arrow, TweenInfo.new(0.22, Enum.EasingStyle.Linear), { CFrame = CFrame.new(at + v(0, 1.2, 0)) * CFrame.Angles(0, 0, -0.12) }):Play()
			task.delay(0.5, fade, arrow, 0.3, {})
			if index % 5 == 0 then
				Sounds.At("Pick", at, 1.5, 0.4)
			end
		end)
	end
end

-- Obří houba vyroste uprostřed a sype spory.
function Shows.Mother(info, class, spell)
	local center = info.Center or info.Position
	Shows.Cloud(info, class, spell)
	Sounds.At("TreeShake", center, 0.5)
	wave(center, spell.Radius, class.Color)
	local stem = part({ Shape = Enum.PartType.Cylinder, Size = v(1, 3, 3), Color = Color3.fromRGB(244, 234, 214), Material = Enum.Material.SmoothPlastic })
	local cap = part({ Shape = Enum.PartType.Ball, Size = v(2, 2, 2), Color = class.Color, Material = Enum.Material.SmoothPlastic })
	local dots = {}
	for index = 1, 7 do
		dots[index] = part({ Shape = Enum.PartType.Ball, Size = v(1, 1, 1), Color = WHITE })
	end
	run(function(t)
		local grown = math.min(1, t / 0.7)
		grown = 1 - (1 - grown) ^ 3
		local left = math.clamp((spell.Seconds - t) / 0.5, 0, 1)
		local size = grown * left
		local breathe = 1 + math.sin(t * 5) * 0.04
		local over = t > spell.Seconds
		local tall, wide = 15 * size, 15 * size * breathe
		stem.Size = v(math.max(0.1, tall), 3.4 * math.max(0.05, size), 3.4 * math.max(0.05, size))
		stem.CFrame = CFrame.new(center + v(0, -3 + tall / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		cap.Size = v(math.max(0.1, wide), math.max(0.1, wide), math.max(0.1, wide))
		cap.Position = center + v(0, -3 + tall, 0)
		for index, dot in ipairs(dots) do
			local angle, up = index * 2.4, 0.25 + index * 0.09
			local out = math.sqrt(1 - up * up)
			dot.Size = v(1, 1, 1) * math.max(0.05, 2 * size)
			dot.Position = cap.Position + v(math.cos(angle) * out, up, math.sin(angle) * out) * wide * 0.5
		end
		if over then
			stem:Destroy()
			cap:Destroy()
			for _, dot in ipairs(dots) do
				dot:Destroy()
			end
		end
		return over
	end)
end

function Shows.Rage(info, class, spell)
	Sounds.At("BossRage", info.Position, 1.5)
	wave(info.Position, 9, class.Color)
	local bits = {}
	for index = 1, 10 do
		bits[index] = part({ Size = v(0.5, 0.5, 0.5), Position = info.Position, Color = index % 2 == 0 and class.Color or Color3.fromRGB(255, 120, 90) })
	end
	run(function(t)
		local root = rootOf(info)
		local over = t > spell.Seconds or not root
		for index, item in ipairs(bits) do
			if over then
				item:Destroy()
			else
				local angle = index / #bits * math.pi * 2 + t * 4
				item.CFrame = CFrame.new(root.Position + v(math.cos(angle) * 2.6, -2.5 + (index * 0.31 + t) % 1 * 5, math.sin(angle) * 2.6)) * CFrame.Angles(t * 3, t * 5, 0)
			end
		end
		return over
	end)
end

-- Srpek z devíti dílků, otevřený dopředu.
local function crescent(width, color)
	local pieces = {}
	for index = 1, 9 do
		local bend = (index - 5) / 4
		pieces[index] = { Item = part({ Size = v(1.5, 0.35, 1.7 - math.abs(bend) * 1.1), Color = color, Transparency = 0.1 }), Offset = CFrame.new(bend * width, 0, bend * bend * 2.6) * CFrame.Angles(0, -bend * 0.9, 0) }
	end
	return pieces
end

function Shows.Crescent(info, class, spell)
	Sounds.At("PorciniChop", info.Position, 0.7)
	local way = flat(info.Direction)
	local pieces = crescent(spell.Width, class.Color)
	run(function(t)
		local far = t * spell.Speed
		local over = far > spell.Range
		local at = CFrame.lookAt(info.Position + way * far, info.Position + way * (far + 1))
		for _, piece in ipairs(pieces) do
			if over then
				piece.Item:Destroy()
			else
				piece.Item.CFrame = at * piece.Offset
			end
		end
		return over
	end)
end

-- Úplněk nad hráčem a tři srpky, které kolem něj krouží.
function Shows.Moon(info, class, spell)
	Sounds.At("NewMushroom", info.Position, 0.7)
	local seconds = spell.Pulses * spell.Every + 0.2
	local moon = part({ Shape = Enum.PartType.Ball, Size = v(1, 1, 1), Position = info.Position + v(0, 18, 0), Color = Color3.fromRGB(240, 246, 255), Transparency = 0.1 })
	TweenService:Create(moon, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Size = v(9, 9, 9) }):Play()
	local blades = {}
	for index = 1, 3 do
		blades[index] = crescent(4, index == 2 and WHITE or class.Color)
	end
	wave(info.Position, spell.Radius, class.Color)
	run(function(t)
		local root = rootOf(info)
		local over = t > seconds or not root
		for index, pieces in ipairs(blades) do
			local angle = index / 3 * math.pi * 2 + t * 7
			local reach = spell.Radius * (0.45 + 0.3 * math.sin(t * 4 + index))
			for _, piece in ipairs(pieces) do
				if over then
					piece.Item:Destroy()
				else
					local at = root.Position + v(math.cos(angle) * reach, 0, math.sin(angle) * reach)
					piece.Item.CFrame = CFrame.lookAt(at, at + v(-math.sin(angle), 0, math.cos(angle))) * piece.Offset
				end
			end
		end
		if over then
			fade(moon, 0.4, { Size = v(0.5, 0.5, 0.5) })
		else
			moon.Position = root.Position + v(0, 18, 0)
		end
		return over
	end)
end

function Shows.Roots(info, class, spell)
	Sounds.At("TreeShake", info.Position, 0.6)
	wave(info.Position, spell.Radius, class.Color)
	for index = 1, 22 do
		local angle = index * 2.4
		local reach = spell.Radius * math.sqrt(index / 22) * 0.95
		local at = info.Position + v(math.cos(angle) * reach, -3, math.sin(angle) * reach)
		local tall = 2.5 + index % 4
		local lean = CFrame.Angles(math.sin(index) * 0.5, angle, math.cos(index) * 0.5)
		local root = part({ Size = v(0.7, 0.4, 0.7), CFrame = CFrame.new(at) * lean, Color = index % 3 == 0 and class.Color or Color3.fromRGB(236, 224, 210), Material = index % 3 == 0 and Enum.Material.Neon or Enum.Material.SmoothPlastic })
		TweenService:Create(root, TweenInfo.new(0.2 + index * 0.01, Enum.EasingStyle.Back), { Size = v(0.5, tall, 0.5), CFrame = CFrame.new(at) * lean * CFrame.new(0, tall / 2, 0) }):Play()
		task.delay(spell.Stun, fade, root, 0.4, { Size = v(0.1, 0.3, 0.1) })
	end
end

-- Vír čepelí kolem hráče, tolikrát, kolik má kouzlo vln.
function Shows.Spin(info, class, spell)
	local seconds = (spell.Pulses or 1) * (spell.Every or 0) + 0.45
	local blades = {}
	for index = 1, 3 do
		blades[index] = crescent(spell.Radius * 0.3, index == 2 and WHITE or class.Color)
	end
	for pulse = 1, spell.Pulses or 1 do
		task.delay((pulse - 1) * (spell.Every or 0), function()
			local root = rootOf(info)
			Sounds.At("PorciniChop", root and root.Position or info.Position, 1.15 + pulse % 2 * 0.15)
		end)
	end
	run(function(t)
		local root = rootOf(info)
		local over = t > seconds or not root
		for index, pieces in ipairs(blades) do
			local angle = index / 3 * math.pi * 2 - t * 15
			for _, piece in ipairs(pieces) do
				if over then
					piece.Item:Destroy()
				else
					local at = root.Position + v(math.cos(angle), 0, math.sin(angle)) * spell.Radius * 0.62 + v(0, -0.6 + index * 0.5, 0)
					piece.Item.CFrame = CFrame.lookAt(at, at + v(math.sin(angle), 0, -math.cos(angle))) * piece.Offset
				end
			end
		end
		return over
	end)
end

-- Ledové hroty vyrostou v kruzích odshora k okraji.
function Shows.Frost(info, class, spell)
	for pulse = 1, spell.Pulses or 1 do
		task.delay((pulse - 1) * (spell.Every or 0), function()
			local root = pulse > 1 and rootOf(info)
			local center = root and root.Position or info.Position
			Sounds.At("VoiceCrystal", center, 0.7)
			wave(center, spell.Radius, class.Color)
			local count = math.floor(spell.Radius * 1.7)
			for index = 1, count do
				local reach = spell.Radius * math.sqrt(index / count)
				task.delay(reach / 60, function()
					local angle = index * 2.4
					local at = center + v(math.cos(angle) * reach, -3, math.sin(angle) * reach)
					local tall = 2 + index % 4 * 0.9 + reach * 0.1
					local lean = CFrame.Angles(math.sin(angle) * 0.35, angle, -math.cos(angle) * 0.35)
					local spike = part({ Size = v(0.8, 0.3, 0.8), CFrame = CFrame.new(at) * lean, Color = index % 3 == 0 and WHITE or class.Color, Material = index % 2 == 0 and Enum.Material.Glass or Enum.Material.Neon, Transparency = 0.15 })
					TweenService:Create(spike, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Size = v(0.75, tall, 0.75), CFrame = CFrame.new(at) * lean * CFrame.new(0, tall / 2, 0) }):Play()
					task.delay(math.min(1.6, spell.Stun or 1), fade, spike, 0.4, { Size = v(0.1, 0.2, 0.1) })
				end)
			end
		end)
	end
end

-- Klikatý blesk mezi dvěma body.
local function lightning(from, to, color, seconds)
	local last, steps = from, 6
	for index = 1, steps do
		local at = from:Lerp(to, index / steps)
		if index < steps then
			at += v(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (to - from).Magnitude * 0.14
		end
		local length = (at - last).Magnitude
		if length > 0.05 then
			local bolt = part({ Size = v(0.35, 0.35, length), CFrame = CFrame.lookAt((at + last) / 2, at), Color = index % 2 == 0 and WHITE or color })
			fade(bolt, seconds or 0.25, { Size = v(0.05, 0.05, length) })
		end
		last = at
	end
	local flash = part({ Shape = Enum.PartType.Ball, Size = v(1, 1, 1), Position = to, Color = color, Transparency = 0.3 })
	fade(flash, 0.3, { Size = v(6, 6, 6) })
end

function Shows.Lightning(info, class, spell)
	Sounds.At("BossSlam", info.Position, 1.9, 0.6)
	if spell.Kind == "Lane" then
		-- Skok prostorem: blesk zůstane tam, kudy hráč proletěl.
		local way = flat(info.Direction)
		for index = 0, 2 do
			task.delay(index * 0.07, lightning, info.Position, info.Position + way * spell.Range, class.Color, 0.3)
		end
		return
	end
	wave(info.Position, 10, class.Color)
	-- Mrak nad hráčem, blesky z něj posílá Minion.
	local puffs = {}
	for index = 1, 9 do
		local size = 4 + index % 3 * 1.6
		puffs[index] = part({ Shape = Enum.PartType.Ball, Size = v(size, size * 0.6, size), Position = info.Position + v(0, 15, 0), Color = Color3.fromRGB(74, 80, 104), Material = Enum.Material.SmoothPlastic, Transparency = 0.25 })
	end
	run(function(t)
		local root = rootOf(info)
		local over = t > spell.Seconds or not root
		for index, puff in ipairs(puffs) do
			if over then
				fade(puff, 0.5, {})
			else
				local angle = index * 2.4 + t * 0.5
				puff.Position = root.Position + v(math.cos(angle) * index * 0.75, 15 + index % 3, math.sin(angle) * index * 0.75)
			end
		end
		return over
	end)
end

-- Hořící kameny (nebo hvězdy) padají na místo, kam hráč mířil.
function Shows.Meteor(info, class, spell)
	local center = info.Center or info.Position
	Sounds.At("BossRage", center, 0.9)
	local ground = part({ Shape = Enum.PartType.Cylinder, Size = v(0.2, 2, 2), CFrame = CFrame.new(center - v(0, 2.8, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = class.Color, Transparency = 0.7 })
	TweenService:Create(ground, TweenInfo.new(0.3), { Size = v(0.2, spell.Radius * 2, spell.Radius * 2) }):Play()
	task.delay(spell.Seconds, fade, ground, 0.4, {})
	for index = 1, math.floor(spell.Seconds * 4) do
		task.delay(index / 4 - 0.1, function()
			if not folder then
				return
			end
			local reach, angle = spell.Radius * math.sqrt((index * 0.618) % 1) * 0.9, index * 2.4
			local at = center + v(math.cos(angle) * reach, -2, math.sin(angle) * reach)
			local from = at + v(16, 46, 6)
			local size = 2.2 + index % 3 * 0.7
			local rock = part({ Size = v(size, size, size), CFrame = CFrame.new(from) * CFrame.Angles(index, index * 2, 0), Color = Color3.fromRGB(92, 62, 54), Material = Enum.Material.Slate })
			local glow = part({ Shape = Enum.PartType.Ball, Size = v(size, size, size) * 1.5, Position = from, Color = class.Color, Transparency = 0.35 })
			local seconds = 0.42
			run(function(t)
				local u = math.min(1, t / seconds)
				local spot = from:Lerp(at, u)
				rock.CFrame = CFrame.new(spot) * CFrame.Angles(t * 9, t * 7, 0)
				glow.Position = spot
				local spark = part({ Shape = Enum.PartType.Ball, Size = v(1, 1, 1) * size * 0.8, Position = spot, Color = class.Color, Transparency = 0.3 })
				fade(spark, 0.35, { Size = v(0.1, 0.1, 0.1) })
				if u >= 1 then
					rock:Destroy()
					glow:Destroy()
					Sounds.At("BossSlam", at, 1.3, 0.5)
					wave(at + v(0, 2.7, 0), 7, class.Color)
				end
				return u >= 1
			end)
		end)
	end
end

-- Kladivo ze světla spadne z nebe.
function Shows.Smite(info, class, spell)
	local center = info.Center or info.Position
	local big = spell.Radius / 10
	local head = part({ Size = v(6, 3.6, 3.6) * big, Color = class.Color, Transparency = 0.1 })
	local stem = part({ Size = v(0.9, 9, 0.9) * big, Color = WHITE, Transparency = 0.1 })
	local ray = part({ Shape = Enum.PartType.Cylinder, Size = v(60, 1, 1), CFrame = CFrame.new(center + v(0, 27, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = class.Color, Transparency = 0.75 })
	fade(ray, 0.9, { Size = v(60, spell.Radius * 1.4, spell.Radius * 1.4) })
	local hit = false
	run(function(t)
		local u = math.min(1, t / 0.4)
		local at = CFrame.new(center + v(0, -3 + 1.8 * big + 34 * (1 - u * u), 0)) * CFrame.Angles(0, 0.6, 0)
		head.CFrame, stem.CFrame = at, at * CFrame.new(0, 5.6 * big, 0)
		if u >= 1 and not hit then
			hit = true
			Sounds.At("BossSlam", center, 0.9)
			wave(center, spell.Radius, class.Color)
			wave(center, spell.Radius * 0.6, WHITE)
		end
		if t > 0.85 then
			fade(head, 0.4, {})
			fade(stem, 0.4, {})
			return true
		end
		return false
	end)
end

-- Hráč se rozplyne v kouři a je skoro průsvitný.
function Shows.Veil(info, class, spell)
	Sounds.At("VoiceBubble", info.Position, 0.5)
	for index = 1, 12 do
		local angle = index * 2.4
		local puff = part({ Shape = Enum.PartType.Ball, Size = v(1.4, 1.4, 1.4), Position = info.Position + v(math.cos(angle), index % 4 - 2, math.sin(angle)), Color = index % 2 == 0 and class.Color or Color3.fromRGB(56, 44, 76), Transparency = 0.3, Material = Enum.Material.SmoothPlastic })
		fade(puff, 0.7, { Size = v(4, 4, 4), Position = puff.Position + v(math.cos(angle) * 3, 1, math.sin(angle) * 3) })
	end
	local character = info.By and info.By.Character
	local faded = {}
	for _, item in ipairs(character and character:GetDescendants() or {}) do
		if (item:IsA("BasePart") or item:IsA("Decal")) and item.Transparency < 0.7 then
			faded[item] = item.Transparency
			item.Transparency = 0.72
		end
	end
	task.delay(spell.Seconds, function()
		for item, clear in pairs(faded) do
			if item.Parent and item.Transparency == 0.72 or item.Transparency > 0.71 and item.Transparency < 0.73 then
				item.Transparency = clear
			end
		end
	end)
end

-- Duše, bludičky nebo hvězdy krouží kolem hráče. Ránu kreslí ClassFx.Minion.
function Shows.Minions(info, class, spell)
	Sounds.At("NewMushroom", info.Position, 0.8)
	wave(info.Position, 8, class.Color)
	local orbs = {}
	for index = 1, spell.Orbs or 3 do
		orbs[index] = {
			part({ Shape = Enum.PartType.Ball, Size = v(1.1, 1.1, 1.1), Position = info.Position, Color = WHITE, Transparency = 0.05 }),
			part({ Shape = Enum.PartType.Ball, Size = v(1.9, 1.9, 1.9), Position = info.Position, Color = class.Color, Transparency = 0.55 }),
		}
	end
	local nextDust = 0
	run(function(t)
		local root = rootOf(info)
		local over = t > spell.Seconds or not root
		local dust = t > nextDust
		nextDust = dust and t + 0.09 or nextDust
		for index, orb in ipairs(orbs) do
			local angle = index / #orbs * math.pi * 2 + t * 2.2
			for _, item in ipairs(orb) do
				if over then
					fade(item, 0.3, {})
				else
					item.Position = root.Position + v(math.cos(angle) * 4.2, 1.6 + math.sin(t * 3 + index * 1.7) * 0.9, math.sin(angle) * 4.2)
				end
			end
			if dust and not over then
				local bit = part({ Shape = Enum.PartType.Ball, Size = v(0.8, 0.8, 0.8), Position = orb[1].Position, Color = class.Color, Transparency = 0.45 })
				fade(bit, 0.5, { Size = v(0.1, 0.1, 0.1) })
			end
		end
		return over
	end)
end

-- Barva kouzla: vlastní, nebo podle classy.
local function paintOf(class, spell)
	return { Color = spell.Color or class and class.Color or Color3.fromRGB(255, 226, 160) }
end

-- Pomocník zaútočil: info = { By, Spell, To }.
function ClassFx.Minion(info)
	local spell, root = Classes.SpellOf(info.Spell), rootOf(info)
	if not spell or not folder or not root or (info.To - workspace.CurrentCamera.CFrame.Position).Magnitude > SEE then
		return
	end
	local color = paintOf(Classes.Get(spell.Class), spell).Color
	if spell.Look == "Lightning" then
		Sounds.At("BossSlam", info.To, 2.2, 0.35)
		lightning(root.Position + v(0, 14, 0), info.To, color)
		return
	end
	local from = root.Position + v(math.cos((info.Step or 0) * 2.1) * 4, 2, math.sin((info.Step or 0) * 2.1) * 4)
	local soul = part({ Shape = Enum.PartType.Ball, Size = v(1.1, 1.1, 1.1), Position = from, Color = WHITE })
	Sounds.At("BossThrow", from, 2, 0.35)
	run(function(t)
		local u = math.min(1, t / 0.2)
		soul.Position = from:Lerp(info.To, u) + v(0, math.sin(u * math.pi) * 2, 0)
		local bit = part({ Shape = Enum.PartType.Ball, Size = v(0.9, 0.9, 0.9), Position = soul.Position, Color = color, Transparency = 0.35 })
		fade(bit, 0.3, { Size = v(0.1, 0.1, 0.1) })
		if u >= 1 then
			fade(soul, 0.25, { Size = v(4, 4, 4) })
		end
		return u >= 1
	end)
end
ClassFx.Shows = Shows

-- Omráčenému nepříteli krouží kolem hlavy hvězdičky.
function ClassFx.Stun(body)
	local ends = body:GetAttribute("Stunned") or 0
	if not folder or ends <= workspace:GetServerTimeNow() then
		return
	end
	local stars = {}
	for index = 1, 4 do
		stars[index] = part({ Shape = Enum.PartType.Ball, Size = v(0.5, 0.5, 0.5), Position = body.Position, Color = Color3.fromRGB(255, 224, 96) })
	end
	run(function(t)
		local over = not body.Parent or workspace:GetServerTimeNow() > ends
		for index, star in ipairs(stars) do
			if over then
				star:Destroy()
			else
				local angle = index / #stars * math.pi * 2 + t * 6
				star.Position = body.Position + v(math.cos(angle) * 1.7, body.Size.Y / 2 + 0.6, math.sin(angle) * 1.7)
			end
		end
		return over
	end)
end

function ClassFx.Show(info)
	local class, spell = Classes.Get(info.Class), Classes.SpellOf(info.Spell)
	if spell and folder and (info.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < SEE then
		Shows[spell.Look or spell.Kind](info, paintOf(class, spell), spell)
	end
end

---------------------------------------------------------------- ovládání
-- fight = ovládání souboje (míření a úskoky), isBusy = kdy se schopnosti nepoužívají, onCards = otevře výběr kouzla.
function ClassFx.Create(gui, fight, isBusy, onCards)
	local player = Players.LocalPlayer
	local self = {}
	local touch = UserInputService.TouchEnabled
	local row = not touch and gui:FindFirstChild("Status") and gui.Status:FindFirstChild("Spells") or nil
	local class = nil
	local spells, owed = {}, 0 -- [klávesa] = kouzlo, které hráč má
	local slots = {}
	for index, key in ipairs(Classes.Keys) do
		-- Ultimátní kouzlo je větší a má zlatý rámeček.
		local last = index == #Classes.Keys
		local size = last and 62 or 56
		local button, face = Theme.Button({ Name = "Spell" .. key, LayoutOrder = index, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -230, 1, -172 - (index - 1) * 66), Size = UDim2.fromOffset(size, size), Visible = false, Parent = row or gui }, Theme.Sets.Slot, { Radius = 14, Lip = 0 }, function()
			self.Use(key)
		end)
		if not row then
			New("UIScale", { Name = "Scale", Parent = button })
		end
		local shade = New("Frame", { Name = "Shade", BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 3, Parent = face }, { Theme.Corner(14) })
		local count = Theme.Label({ Name = "Count", Text = "", TextSize = 23, Outline = 3, Center = true, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = face })
		if not touch then
			Theme.Label({ Name = "Key", Text = key, TextSize = 15, Outline = 2, Position = UDim2.fromOffset(6, 1), Size = UDim2.fromOffset(20, 19), ZIndex = 5, Parent = face })
		end
		local lock = Theme.Label({ Name = "Lock", Text = "", TextSize = 15, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(0, 8), Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = face })
		slots[key] = { Button = button, Face = face, Shade = shade, Count = count, Size = size, Last = last, Lock = lock, Key = key }
	end

	-- Jméno a popis kouzla po najetí myší.
	local about = Theme.Pill({ Name = "SpellAbout", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -224), Visible = false, ZIndex = 6, Parent = gui }, { Text = "", TextSize = 16, Height = 34, Border = true })
	New("UIScale", { Name = "Scale", Parent = about })
	for key, slot in pairs(slots) do
		slot.Button.MouseEnter:Connect(function()
			local spell = spells[key]
			if not touch and (spell or class) then
				about.Caption.Text = spell and spell.Name .. ": " .. spell.Text:sub(1, 1):lower() .. spell.Text:sub(2) or owed > 0 and "Click to choose a new spell" or "You choose this spell at level " .. Classes.Unlock(key)
				about.Visible = true
			end
		end)
		slot.Button.MouseLeave:Connect(function()
			about.Visible = false
		end)
	end

	-- U ohně kouzla zmizí a na jejich místě jsou věci k táboření.
	local hidden = false
	local function show()
		for _, slot in pairs(slots) do
			slot.Button.Visible = (spells[slot.Key] ~= nil or class ~= nil) and not hidden
		end
		about.Visible = about.Visible and not hidden
	end
	function self.Hide(on)
		if hidden ~= on then
			hidden = on
			show()
		end
	end

	function self.Update(state)
		class = Classes.Get(state.Class)
		owed = Classes.Owed(state)
		for key, slot in pairs(slots) do
			local spell = Classes.Spell(state, key)
			spells[key] = spell
			local empty = not spell and (owed > 0 and "new!" or "lv " .. Classes.Unlock(key)) or ""
			slot.Lock.Text, slot.Lock.TextColor3 = empty, owed > 0 and Theme.Gold or Theme.Muted
			local look = (spell and spell.Id or "") .. (class and class.Id or "")
			if slot.Look ~= look then
				slot.Look = look
				if slot.Picture then
					slot.Picture:Destroy()
					slot.Picture = nil
				end
				local set = Theme.SlotOf(Theme.Rarity[class and spell and class.Rarity or "Common"])
				Theme.Paint(slot.Face, slot.Last and { Main = set.Main, Dark = set.Dark, Light = set.Light, Edge = Theme.Gold } or set)
				slot.Picture = spell and Icons.Model(spell.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 2, 0.5, 2), Size = UDim2.fromOffset(slot.Size - 12, slot.Size - 12), ZIndex = 2, Parent = slot.Face }) or nil
			end
		end
		show()
	end

	-- Kolik sekund zbývá, než půjde kouzlo znovu použít.
	function self.Left(key)
		return math.max(0, (player:GetAttribute("Spell" .. key) or 0) - workspace:GetServerTimeNow())
	end

	function self.Use(key)
		local spell, slot = spells[key], slots[key]
		if not spell and owed > 0 and key ~= "Q" and onCards then
			onCards()
			return false
		end
		if not spell or isBusy() or self.Left(key) > 0 or not fight.Affords(spell.Energy) then
			Motion.Shake(slot.Button)
			return false
		end
		local direction = fight.Direction(spell.Kind == "Arrows" or spell.Ahead ~= nil)
		if not direction then
			return false
		end
		if spell.Dash then
			fight.Dash(spell.Dash, 0.24, direction)
		end
		Motion.Bump(slot.Face, 0.15)
		Remotes.Fight:FireServer("Spell", direction, key)
		return true
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		for key in pairs(slots) do
			if input.KeyCode == Enum.KeyCode[key] or input.KeyCode == Enum.KeyCode[PAD[key]] then
				self.Use(key)
			end
		end
	end)
	function self.Tick()
		for key, slot in pairs(slots) do
			local spell = spells[key]
			local left = spell and self.Left(key) or 0
			slot.Shade.Size = UDim2.fromScale(1, spell and math.clamp(left / spell.Wait, 0, 1) or 0)
			slot.Count.Text = left > 0 and tostring(math.ceil(left)) or ""
		end
	end
	return self
end

function ClassFx.Start(self)
	folder = New("Folder", { Name = "AbilityEffects", Parent = workspace })
	RunService.RenderStepped:Connect(function()
		self.Tick()
		for index = #moving, 1, -1 do
			if moving[index].Update(os.clock() - moving[index].Start) then
				table.remove(moving, index)
			end
		end
	end)
end

return ClassFx
