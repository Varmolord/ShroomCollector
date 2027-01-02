-- Útoky bossů u hráče: varovné kruhy na zemi, letící koule, tlaková vlna, louže a otřes kamery.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local BossAttacks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("BossAttacks"))
local Options = require(script.Parent:WaitForChild("Options"))
local Shrooms = require(script.Parent:WaitForChild("Shrooms"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local BossFx = {}

local WARNING = Color3.fromRGB(226, 42, 63)
local SEE_DISTANCE = 160
local RELEASE = 0.35 -- v jaké části čekání koule opustí ruku

local v = Vector3.new
local folder = nil
local flying = {}
local waves = {}
local bubbles = {} -- [hráč] = { Part, Left }
local WAVE_PIECES = 36
local BUBBLE = Color3.fromRGB(176, 232, 255)
local HEALING = Color3.fromRGB(120, 255, 150)

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }

local function part(shape, size, color, transparency)
	local item = Instance.new("Part")
	item.Shape = shape
	item.Size = size
	item.Color = color
	item.Transparency = transparency
	item.Material = Enum.Material.Neon
	item.Anchored = true
	item.CanCollide = false
	item.CanQuery = false
	item.CanTouch = false
	item.CastShadow = false
	item.Parent = folder
	return item
end

local function tween(item, seconds, goal, style)
	TweenService:Create(item, TweenInfo.new(seconds, style or Enum.EasingStyle.Linear), goal):Play()
end

local function removeAfter(item, seconds)
	task.delay(seconds, function()
		item:Destroy()
	end)
end

-- Kotouč ležící na zemi, natočený podle svahu.
local function lie(point)
	local hit = workspace:Raycast(point + v(0, 6, 0), v(0, -16, 0), groundParams)
	local normal = hit and hit.Normal or v(0, 1, 0)
	local position = (hit and hit.Position or point) + normal * 0.25
	-- Válec má osu podél X, ta se natočí kolmo k zemi.
	local side = math.abs(normal.Z) < 0.9 and v(0, 0, 1) or v(1, 0, 0)
	return CFrame.fromMatrix(position, normal, normal:Cross(side).Unit)
end

local function warn(point, radius, seconds)
	local place = lie(point)
	local edge = part(Enum.PartType.Cylinder, v(0.2, radius * 2, radius * 2), WARNING, 0.72)
	edge.CFrame = place
	-- Vnitřní kruh se plní, až bude plný, útok dopadne.
	local fill = part(Enum.PartType.Cylinder, v(0.26, 0.5, 0.5), WARNING, 0.45)
	fill.CFrame = place
	tween(fill, seconds, { Size = v(0.26, radius * 2, radius * 2) })
	removeAfter(edge, seconds)
	removeAfter(fill, seconds)
end

local function burst(point, radius, color)
	local ring = part(Enum.PartType.Cylinder, v(0.5, 2, 2), color, 0.25)
	ring.CFrame = lie(point)
	tween(ring, 0.4, { Size = v(0.15, radius * 2.3, radius * 2.3), Transparency = 1 }, Enum.EasingStyle.Quad)
	removeAfter(ring, 0.4)
	for index = 1, 10 do
		local angle = index / 10 * math.pi * 2 + math.random()
		local size = 0.5 + math.random() * 0.8
		local bit = part(Enum.PartType.Ball, v(size, size, size), color, 0.05)
		bit.Position = point + v(0, 0.6, 0)
		tween(bit, 0.5, { Position = point + v(math.cos(angle) * radius * 0.8, 1.5 + math.random() * 3, math.sin(angle) * radius * 0.8), Size = v(0.1, 0.1, 0.1) }, Enum.EasingStyle.Quad)
		removeAfter(bit, 0.5)
	end
end

local function puddle(point, radius, color, seconds)
	local pool = part(Enum.PartType.Cylinder, v(0.22, radius, radius), color, 0.35)
	pool.CFrame = lie(point)
	tween(pool, 0.3, { Size = v(0.22, radius * 2, radius * 2) })
	task.delay(seconds - 0.5, function()
		tween(pool, 0.5, { Transparency = 1 })
	end)
	removeAfter(pool, seconds)
end

-- Věci, které po útoku zůstanou ležet na zemi (ježci). Vyrostou, a než zmizí, zase se zmenší.
local function scatter(point, radius, name, seconds)
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local source = icons and icons:FindFirstChild(name)
	if not source then
		return
	end
	for index = 1, 3 do
		local angle = index / 3 * math.pi * 2 + math.random()
		local spot = lie(point + v(math.cos(angle), 0, math.sin(angle)) * radius * 0.52).Position
		local scale, turn = radius * (0.24 + math.random() * 0.08), CFrame.Angles(0, math.random() * 6, 0)
		for _, template in ipairs(source:GetChildren()) do
			if template:IsA("BasePart") then
				local item = template:Clone()
				item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch = true, false, false, false
				local place = CFrame.new(spot) * turn * CFrame.new(template.CFrame.Position * scale) * template.CFrame.Rotation
				item.Size, item.CFrame = template.Size * 0.05, CFrame.new(spot)
				item.Parent = folder
				tween(item, 0.25, { Size = template.Size * scale, CFrame = place }, Enum.EasingStyle.Back)
				task.delay(seconds - 0.3, function()
					tween(item, 0.3, { Size = template.Size * 0.05, CFrame = CFrame.new(spot) })
				end)
				removeAfter(item, seconds)
			end
		end
	end
end

-- Jak vysoká je vlna: rychle naroste a u okraje se rozplyne.
function BossFx.WaveHeight(front, radius)
	local share = math.clamp((front - BossAttacks.WaveStart) / (radius - BossAttacks.WaveStart), 0, 1)
	return 3 * math.min(share * 8 + 0.3, 1) * math.min((1 - share) * 5 + 0.15, 1)
end

local function startWave(center, attack)
	local wave = { Center = center, Attack = attack, Start = os.clock(), Pieces = {} }
	for _ = 1, WAVE_PIECES do
		local water = part(Enum.PartType.Block, v(1, 1, 1), Color3.fromRGB(64, 176, 214), 0.25)
		water.Material = Enum.Material.Glass
		local foam = part(Enum.PartType.Block, v(1, 1, 1), Color3.fromRGB(240, 252, 255), 0.05)
		foam.Material = Enum.Material.SmoothPlastic
		table.insert(wave.Pieces, { Water = water, Foam = foam })
	end
	table.insert(waves, wave)
end

local function updateWave(wave, now)
	local front = BossAttacks.WaveFront(wave.Attack, now - wave.Start)
	if front > wave.Attack.Radius then
		for _, piece in ipairs(wave.Pieces) do
			piece.Water:Destroy()
			piece.Foam:Destroy()
		end
		return false
	end
	local height, width = BossFx.WaveHeight(front, wave.Attack.Radius), front * math.pi * 2 / WAVE_PIECES * 1.12
	for index, piece in ipairs(wave.Pieces) do
		local angle = index / WAVE_PIECES * math.pi * 2
		local out = v(math.cos(angle), 0, math.sin(angle))
		local spot = wave.Center + out * front
		-- Povrch se hledá postupně, celý kruh naráz by zbytečně brzdil.
		if not piece.Ground or index % 3 == wave.Turn then
			local hit = workspace:Raycast(spot + v(0, 14, 0), v(0, -34, 0), groundParams)
			piece.Ground = hit and hit.Position.Y or piece.Ground or wave.Center.Y
		end
		local tall = height * (0.86 + 0.14 * math.sin(index * 2.3 + now * 9))
		local base = CFrame.lookAt(v(spot.X, piece.Ground, spot.Z), v(spot.X, piece.Ground, spot.Z) + out)
		-- Hřeben se naklání dopředu.
		piece.Water.Size, piece.Water.CFrame = v(width, tall, 1.7), base * CFrame.new(0, tall / 2 - 0.2, 0) * CFrame.Angles(-0.25, 0, 0)
		piece.Foam.Size, piece.Foam.CFrame = v(width, 0.55, 1.5), base * CFrame.new(0, tall - 0.1, -0.45) * CFrame.Angles(-0.45, 0, 0)
	end
	wave.Turn = ((wave.Turn or 0) + 1) % 3
	return true
end

-- Bubliny kolem chycených hráčů. Každé klepnutí ji rozvlní, poslední praskne.
local function updateBubbles(now)
	for _, player in ipairs(Players:GetPlayers()) do
		local left, entry = player:GetAttribute("Bubble"), bubbles[player]
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if left and root then
			if not entry then
				local ball = part(Enum.PartType.Ball, v(1, 1, 1), BUBBLE, 0.62)
				ball.Material = Enum.Material.Glass
				entry = { Part = ball, Left = left, Start = now, Tap = 0 }
				bubbles[player] = entry
				Sounds.At("BossSplash", root.Position, 1.5)
			elseif left ~= entry.Left then
				entry.Left, entry.Tap = left, now
				Sounds.At("Pick", root.Position, 1 + (BossAttacks.BubbleTaps - left) * 0.08)
			end
			local shake = math.max(0, 1 - (now - entry.Tap) / 0.25)
			local size = 7.6 * math.min((now - entry.Start) / 0.2, 1) * (1 + math.sin(now * 40) * 0.07 * shake) + math.sin(now * 3) * 0.15
			entry.Part.Size = v(size, size, size)
			entry.Part.Position = root.Position
		elseif entry then
			burst(entry.Part.Position - v(0, 2.6, 0), 4, BUBBLE)
			Sounds.At("BossSplash", entry.Part.Position, 1.8)
			entry.Part:Destroy()
			bubbles[player] = nil
		end
	end
	for player, entry in pairs(bubbles) do
		if not player.Parent then
			entry.Part:Destroy()
			bubbles[player] = nil
		end
	end
end

-- Z vysunuté perly stékají do bosse zelené kapky, aby bylo vidět, že ho léčí.
local function drip()
	for _, model in ipairs(CollectionService:GetTagged("Mushroom")) do
		local area = (model:GetAttribute("Pearl") or 0) > 0 and model:FindFirstChild("Area")
		local target = area and model:FindFirstChild("PearlTarget")
		if target and (area.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < SEE_DISTANCE then
			for _ = 1, 3 do
				local drop = part(Enum.PartType.Ball, v(0.7, 0.7, 0.7), HEALING, 0.1)
				drop.Position = target.Position
				tween(drop, 0.6, { Position = area.Position + v((math.random() - 0.5) * area.Size.X * 0.7, 0, (math.random() - 0.5) * area.Size.Z * 0.7), Size = v(0.2, 0.2, 0.2) }, Enum.EasingStyle.Quad)
				removeAfter(drop, 0.6)
			end
		end
	end
end

local function quake(point, strength)
	if not Options.Get("Shake") then
		return
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	local power = strength * math.clamp(1 - (root.Position - point).Magnitude / 50, 0, 1)
	task.spawn(function()
		for step = 8, 1, -1 do
			local size = power * step / 8
			humanoid.CameraOffset = v((math.random() - 0.5) * size, (math.random() - 0.5) * size, 0)
			task.wait(0.03)
		end
		humanoid.CameraOffset = Vector3.zero
	end)
end

BossFx.Quake = quake

function BossFx.Play(info)
	local style = BossAttacks.List[info.Id]
	local attack = style and style.Attacks[info.Attack]
	if not attack or (info.Points[1] - workspace.CurrentCamera.CFrame.Position).Magnitude > SEE_DISTANCE then
		return
	end
	if info.Model then
		Shrooms.Attack(info.Model, attack.Kind, attack.Wait, info.Look)
	end
	Sounds.At("BossWarn", info.Points[1], 1.1 / attack.Wait)
	if attack.Kind == "Throw" then
		task.delay(attack.Wait * RELEASE, Sounds.At, "BossThrow", info.Points[1], Sounds.Vary())
	end
	local color = attack.Color or style.Color
	for _, point in ipairs(info.Points) do
		-- U vlny se ukáže jen místo, odkud vyrazí.
		warn(point, attack.Kind == "Wave" and BossAttacks.WaveStart + 3 or attack.Radius, attack.Wait)
	end
	if (attack.Kind == "Throw" or attack.Kind == "Bubble") and info.Model and info.Model.PrimaryPart then
		local area = info.Model.PrimaryPart
		local from = area.Position + v(0, area.Size.Y * 0.35, 0)
		for _, point in ipairs(info.Points) do
			local ball = part(Enum.PartType.Ball, v(1, 1, 1) * attack.Radius * (attack.Kind == "Bubble" and 0.8 or 0.42), attack.Kind == "Bubble" and BUBBLE or color, 1)
			table.insert(flying, { Part = ball, Clear = attack.Kind == "Bubble" and 0.5 or 0, From = from, To = point, Start = os.clock() + attack.Wait * RELEASE, Seconds = attack.Wait * (1 - RELEASE) })
		end
	end
	task.delay(attack.Wait, function()
		-- Když boss mezitím padl, nic nedopadne.
		if not info.Model or not info.Model.Parent or info.Model:GetAttribute("Gone") then
			return
		end
		if attack.Kind == "Wave" then
			startWave(info.Points[1], attack)
			Sounds.At("BossSlam", info.Points[1], 0.8)
			Sounds.At("BossSplash", info.Points[1], 0.6)
			quake(info.Points[1], 1.8)
			return
		end
		for _, point in ipairs(info.Points) do
			burst(point, attack.Radius, color)
			Sounds.At(attack.Kind == "Slam" and "BossSlam" or "BossSplash", point, Sounds.Vary())
			if attack.Puddle then
				puddle(point, attack.Radius, color, attack.Puddle)
				if attack.Drop then
					scatter(point, attack.Radius, attack.Drop, attack.Puddle)
				end
			end
		end
		quake(info.Points[1], attack.Kind == "Slam" and 1.6 or 0.5)
	end)
end

function BossFx.Start()
	folder = Instance.new("Folder")
	folder.Name = "BossEffects"
	folder.Parent = workspace
	Shrooms.PearlBroke = function(position)
		burst(position, 7, Color3.fromRGB(255, 217, 238))
		Sounds.At("Crit", position, 0.8)
		Sounds.At("BossDown", position, 1.5)
		quake(position, 0.8)
	end
	UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if Players.LocalPlayer:GetAttribute("Bubble") and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.Gamepad1 or input.KeyCode == Enum.KeyCode.E) then
			task.spawn(function()
				ReplicatedStorage.Remotes.Action:InvokeServer("popBubble")
			end)
		end
	end)
	task.spawn(function()
		while true do
			drip()
			task.wait(0.25)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for index = #waves, 1, -1 do
			if not updateWave(waves[index], now) then
				table.remove(waves, index)
			end
		end
		updateBubbles(now)
		for index = #flying, 1, -1 do
			local ball = flying[index]
			local t = (now - ball.Start) / ball.Seconds
			if t >= 1 then
				ball.Part:Destroy()
				table.remove(flying, index)
			elseif t >= 0 then
				ball.Part.Transparency = ball.Clear
				ball.Part.CFrame = CFrame.new(ball.From:Lerp(ball.To, t) + v(0, 4 * t * (1 - t) * 9, 0)) * CFrame.Angles(t * 9, t * 5, 0)
			end
		end
	end)
end

return BossFx
