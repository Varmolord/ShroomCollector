-- Kraje ožívají u hráče: skákací květiny, stoupající vítr, slabá gravitace u nebeských schodů, křídla mlýnů, paprsek majáku,
-- bludičky, sníh, okvětní lístky a popel ve vzduchu a bouře. Všechno kreslí a počítá klient, server jen řekne, že se něco děje.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Caves = require(Modules:WaitForChild("Caves"))
local Weather = require(Modules:WaitForChild("Weather"))
local Wonders = require(Modules:WaitForChild("Wonders"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Chests = require(script.Parent:WaitForChild("Chests"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local WonderFx = {}

local v, rgb = Vector3.new, Color3.fromRGB
local AROUND = 46 -- jak daleko od kamery poletují vločky a lístky
local SEE = 620

-- Co je v kraji ve vzduchu: Count kousků, Fall a Wind = rychlost, Sway = jak moc se houpou, Storm = co se změní v bouři.
WonderFx.Air = {
	Frost = { Count = 46, Size = v(0.22, 0.22, 0.22), Colors = { rgb(255, 255, 255), rgb(226, 242, 255) }, Fall = 5, Wind = 2, Sway = 1.4, Storm = { Fall = 9, Wind = 46 } },
	Blossom = { Count = 34, Size = v(0.5, 0.06, 0.36), Colors = { rgb(255, 176, 208), rgb(255, 214, 230), rgb(214, 170, 246) }, Fall = 3, Wind = 4, Sway = 2.6 },
	Volcano = { Count = 30, Size = v(0.16, 0.16, 0.16), Colors = { rgb(255, 130, 40), rgb(255, 196, 84), rgb(96, 88, 92) }, Fall = -2.6, Wind = 3, Sway = 1.6, Glow = true, Storm = { Fall = 7, Wind = 6 } },
	Grove = { Count = 24, Size = v(0.16, 0.16, 0.16), Colors = { rgb(143, 240, 224), rgb(255, 200, 240), rgb(255, 240, 160) }, Fall = -0.7, Wind = 0.6, Sway = 2.2, Glow = true },
	Swamp = { Count = 18, Size = v(0.18, 0.18, 0.18), Colors = { rgb(214, 255, 110), rgb(150, 255, 190) }, Fall = -0.3, Wind = 0.4, Sway = 3, Glow = true },
	Starfall = { Count = 26, Size = v(0.18, 0.18, 0.18), Colors = { rgb(255, 242, 176), rgb(184, 196, 255) }, Fall = 1, Wind = 0.8, Sway = 1.8, Glow = true, Storm = { Fall = 24, Wind = 14 } },
	Canyon = { Count = 14, Size = v(0.3, 0.1, 0.1), Colors = { rgb(226, 188, 128), rgb(206, 158, 100) }, Fall = 0.4, Wind = 13, Sway = 1, Storm = { Fall = 1, Wind = 74 } },
	Kingdom = { Count = 12, Size = v(0.14, 0.14, 0.14), Colors = { rgb(255, 250, 220) }, Fall = 0.5, Wind = 2, Sway = 2.4 },
}

local folder = nil
local pads, winds, drifts, sails, beams, bells, wisps = {}, {}, {}, {}, {}, {}, {}
local air, airZone = {}, nil
local rung = -math.huge
local glideUntil, nextBounce = 0, 0
local normal = Wonders.Gravity

local function watch(tag, list, make)
	local function add(item)
		list[item] = make(item)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(item)
		list[item] = nil
	end)
	for _, item in ipairs(CollectionService:GetTagged(tag)) do
		add(item)
	end
end

---------------------------------------------------------------- pohyb hráče
-- Je bod ve svislém válci kolem dílu?
function WonderFx.Within(position, center, radius, low, high)
	return (position.X - center.X) ^ 2 + (position.Z - center.Z) ^ 2 < radius * radius and position.Y > center.Y + low and position.Y < center.Y + high
end

-- Svislá rychlost ve větru: rychle se srovná na stoupání, nahoře vítr slábne.
function WonderFx.Lift(speed, height, dt)
	local wind = Wonders.Wind
	local goal = wind.Speed * math.clamp((wind.Height - height) / 14, 0, 1)
	return speed + (goal - speed) * math.min(1, dt * 5)
end

local function movePlayer(root, humanoid, now, dt)
	local position, velocity = root.Position, root.AssemblyLinearVelocity
	if now > nextBounce and velocity.Y < 12 then
		for pad, radius in pairs(pads) do
			if WonderFx.Within(position, pad.Position, radius, 0, 5.4) then
				nextBounce = now + 0.45
				humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
				root.AssemblyLinearVelocity = v(velocity.X, Wonders.Launch(Wonders.Bounce.Height), velocity.Z)
				Sounds.At("PorciniPlop", pad.Position, 1.3)
				Chests.Burst(pad.Position, { rgb(255, 176, 216), rgb(255, 226, 122) }, 10, 12)
				return
			end
		end
	end
	for wind in pairs(winds) do
		local floor = wind.Position.Y - wind.Size.Y / 2
		if WonderFx.Within(position, v(wind.Position.X, floor, wind.Position.Z), Wonders.Wind.Radius, -2, Wonders.Wind.Height + 12) then
			if humanoid.FloorMaterial ~= Enum.Material.Air then
				humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
				Sounds.At("Travel", position, 1.3, 0.6)
			end
			glideUntil = now + Wonders.Wind.Glide
			root.AssemblyLinearVelocity = v(velocity.X, WonderFx.Lift(velocity.Y, position.Y - floor, dt), velocity.Z)
			return
		end
	end
	-- Kdo z větru vyletí, chvíli plachtí, místo aby padal jako kámen.
	if now < glideUntil then
		if humanoid.FloorMaterial ~= Enum.Material.Air then
			glideUntil = 0
		elseif velocity.Y < -Wonders.Wind.Fall then
			root.AssemblyLinearVelocity = v(velocity.X, -Wonders.Wind.Fall, velocity.Z)
		end
	end
end

local function gravity(position)
	local goal = normal
	for drift in pairs(drifts) do
		if WonderFx.Within(position, drift.Position, Wonders.Drift.Radius, -drift.Size.Y / 2, drift.Size.Y / 2) then
			goal = Wonders.Drift.Gravity
		end
	end
	if math.abs(workspace.Gravity - goal) > 0.5 then
		workspace.Gravity = goal
	end
end

---------------------------------------------------------------- vzduch
local function clearAir()
	for _, item in ipairs(air) do
		item.Part:Destroy()
	end
	air = {}
end

local function fillAir(info)
	for index = 1, info.Count do
		local item = Instance.new("Part")
		item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
		item.Size, item.Color = info.Size, info.Colors[index % #info.Colors + 1]
		item.Material = info.Glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
		item.Parent = folder
		air[index] = { Part = item, Offset = v(math.random() * 2 - 1, math.random() * 2 - 1, math.random() * 2 - 1) * AROUND, Phase = math.random() * 6.3, Speed = 0.7 + math.random() * 0.6 }
	end
end

local function wrap(value)
	return (value + AROUND) % (AROUND * 2) - AROUND
end

local function moveAir(camera, now, dt)
	local position = camera.CFrame.Position
	local zone = position.Y < 600 and not Caves.At(position) and WorldMap.ZoneAt(position.X, position.Z).Id or nil
	local info = zone and WonderFx.Air[zone]
	if zone ~= airZone then
		airZone = zone
		clearAir()
		if info then
			fillAir(info)
		end
	end
	if not info then
		return
	end
	local storm = info.Storm and Weather.Active(zone, workspace:GetServerTimeNow()) and info.Storm or info
	local shift = v(storm.Wind * 0.92, -storm.Fall, storm.Wind * 0.39) * dt
	local parts, frames = {}, {}
	for index, item in ipairs(air) do
		-- Kousky zůstávají ve světě stát, když se hráč hne, a za okrajem se vrátí z druhé strany.
		item.World = (item.World or position + item.Offset) + shift * item.Speed
		local offset = item.World - position
		item.World = position + v(wrap(offset.X), wrap(offset.Y), wrap(offset.Z))
		local sway = math.sin(now * 1.3 + item.Phase) * info.Sway
		parts[index] = item.Part
		frames[index] = CFrame.new(item.World + v(sway, 0, math.cos(now + item.Phase) * info.Sway * 0.6)) * CFrame.Angles(now * item.Speed + item.Phase, item.Phase, now * 0.7)
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------- stavby
local function turnThings(camera, now)
	local eye = camera.CFrame.Position
	for item, info in pairs(sails) do
		if (info.Pivot.Position - eye).Magnitude < SEE then
			item.CFrame = info.Pivot * CFrame.Angles(0, 0, -now * 0.55) * info.Offset
		end
	end
	for item, info in pairs(beams) do
		if (info.Pivot.Position - eye).Magnitude < SEE * 1.4 then
			item.CFrame = info.Pivot * CFrame.Angles(0, now * 0.6, 0) * info.Offset
		end
	end
	local since = now - rung
	if since < 6 then
		local swing = math.sin(since * 5) * 0.4 * math.exp(-since * 0.6)
		for item, info in pairs(bells) do
			item.CFrame = info.Pivot * CFrame.Angles(0, 0, swing) * info.Offset
		end
	end
	for item, info in pairs(wisps) do
		info.At = (info.At or item.Position):Lerp(item.Position, 0.045)
		local at = info.At + v(math.sin(now * 2.1) * 0.8, math.sin(now * 3.3) * 0.7, math.cos(now * 1.7) * 0.8)
		info.Glow.CFrame = CFrame.new(at)
		for index, spark in ipairs(info.Sparks) do
			local turn = now * 2.4 + index * 1.57
			spark.CFrame = CFrame.new(at + v(math.cos(turn) * 1.5, math.sin(turn * 1.3) * 0.9, math.sin(turn) * 1.5))
		end
	end
end

local function ball(size, color, transparency)
	local item = Instance.new("Part")
	item.Shape, item.Size, item.Color, item.Material, item.Transparency = Enum.PartType.Ball, v(size, size, size), color, Enum.Material.Neon, transparency or 0
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
	item.Parent = folder
	return item
end

local function makeWisp(body)
	body.Transparency = 1
	local info = { Glow = ball(1.6, body.Color), Sparks = {} }
	for index = 1, 4 do
		info.Sparks[index] = ball(0.35, rgb(220, 255, 240), 0.2)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = body.Color, 26, 2, info.Glow
	return info
end

function WonderFx.Play(kind, info)
	if kind == "Bell" then
		rung = os.clock()
		Sounds.At("GuideDone", info.Position, 0.5, 1.4)
		Chests.Burst(info.Position, { rgb(255, 204, 84), rgb(255, 176, 208) }, 20, 12)
	elseif kind == "Dug" then
		Sounds.At("Pick", info.Position, 0.7)
		Chests.Burst(info.Position + v(0, 1, 0), { rgb(222, 188, 132), rgb(255, 204, 84) }, 16, 11)
	elseif kind == "WispEnd" then
		Sounds.At("LevelUp", info.Position, 1.5, 0.6)
		Chests.Burst(info.Position, { rgb(150, 255, 214), rgb(255, 255, 255) }, 22, 13)
	elseif kind == "GasPuff" then
		Sounds.At("PorciniPlop", info.Position, 0.7)
		Chests.Burst(info.Position + v(0, 2, 0), { rgb(190, 240, 64), rgb(143, 163, 82) }, 16, 7)
	end
end

function WonderFx.Start()
	folder = Instance.new("Folder")
	folder.Name = "WonderFx"
	folder.Parent = workspace
	watch("BouncePad", pads, function(item)
		return item:GetAttribute("Radius") or Wonders.Bounce.Radius
	end)
	watch("Updraft", winds, function()
		return true
	end)
	watch("Drift", drifts, function()
		return true
	end)
	local function pivoted(item)
		local pivot = item:GetAttribute("Pivot")
		return pivot and { Pivot = pivot, Offset = pivot:ToObjectSpace(item:GetAttribute("Rest") or item.CFrame) } or nil
	end
	watch("Sails", sails, pivoted)
	watch("LighthouseBeam", beams, pivoted)
	watch("WishBell", bells, pivoted)
	watch("Wisp", wisps, makeWisp)
	CollectionService:GetInstanceRemovedSignal("Wisp"):Connect(function()
		-- Odlétlá bludička po sobě nenechá světýlka.
		task.defer(function()
			for _, item in ipairs(folder:GetChildren()) do
				local used = false
				for _, info in pairs(wisps) do
					used = used or info.Glow == item or table.find(info.Sparks, item) ~= nil
				end
				for _, piece in ipairs(air) do
					used = used or piece.Part == item
				end
				if not used then
					item:Destroy()
				end
			end
		end)
	end)

	RunService.RenderStepped:Connect(function(dt)
		local camera, now = workspace.CurrentCamera, os.clock()
		moveAir(camera, now, dt)
		turnThings(camera, now)
	end)
	RunService.Heartbeat:Connect(function(dt)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 and not root.Anchored then
			gravity(root.Position)
			movePlayer(root, humanoid, os.clock(), dt)
		end
	end)
end

return WonderFx
