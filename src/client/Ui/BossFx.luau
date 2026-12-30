-- Útoky bossů u hráče: varovné kruhy na zemi, letící koule, tlaková vlna, louže a otřes kamery.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BossAttacks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("BossAttacks"))
local Shrooms = require(script.Parent:WaitForChild("Shrooms"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local BossFx = {}

local WARNING = Color3.fromRGB(226, 42, 63)
local SEE_DISTANCE = 160
local RELEASE = 0.35 -- v jaké části čekání koule opustí ruku

local v = Vector3.new
local folder = nil
local flying = {}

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

local function quake(point, strength)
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
	for _, point in ipairs(info.Points) do
		warn(point, attack.Radius, attack.Wait)
	end
	if attack.Kind == "Throw" and info.Model and info.Model.PrimaryPart then
		local area = info.Model.PrimaryPart
		local from = area.Position + v(0, area.Size.Y * 0.35, 0)
		for _, point in ipairs(info.Points) do
			local ball = part(Enum.PartType.Ball, v(1, 1, 1) * attack.Radius * 0.42, style.Color, 1)
			table.insert(flying, { Part = ball, From = from, To = point, Start = os.clock() + attack.Wait * RELEASE, Seconds = attack.Wait * (1 - RELEASE) })
		end
	end
	task.delay(attack.Wait, function()
		-- Když boss mezitím padl, nic nedopadne.
		if not info.Model or not info.Model.Parent or info.Model:GetAttribute("Gone") then
			return
		end
		for _, point in ipairs(info.Points) do
			burst(point, attack.Radius, style.Color)
			Sounds.At(attack.Kind == "Slam" and "BossSlam" or "BossSplash", point, Sounds.Vary())
			if attack.Puddle then
				puddle(point, attack.Radius, style.Color, attack.Puddle)
			end
		end
		quake(info.Points[1], attack.Kind == "Slam" and 1.6 or 0.5)
	end)
end

function BossFx.Start()
	folder = Instance.new("Folder")
	folder.Name = "BossEffects"
	folder.Parent = workspace
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for index = #flying, 1, -1 do
			local ball = flying[index]
			local t = (now - ball.Start) / ball.Seconds
			if t >= 1 then
				ball.Part:Destroy()
				table.remove(flying, index)
			elseif t >= 0 then
				ball.Part.Transparency = 0
				ball.Part.CFrame = CFrame.new(ball.From:Lerp(ball.To, t) + v(0, 4 * t * (1 - t) * 9, 0)) * CFrame.Angles(t * 9, t * 5, 0)
			end
		end
	end)
end

return BossFx
