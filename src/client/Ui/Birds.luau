-- Ptáci v korunách obřích stromů: sedí na větvích, poskakují, zobou, přelétají ze stromu na strom a kroužívají nad lesem.
-- Existují jen u hráče, drží se kolem něj. Když padne strom nebo se někdo přiblíží, vyplaší se.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local DayCycle = require(Modules:WaitForChild("DayCycle"))
local Perches = require(Modules:WaitForChild("Perches"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Options = require(script.Parent:WaitForChild("Options"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Birds = {}

local v, rgb = Vector3.new, Color3.fromRGB
local COUNT, FLOCK = 18, 7 -- kolik jich žije na větvích a kolik jich krouží v hejnu nad lesem
local LIVE, FORGET = 170, 250 -- jak daleko od hráče mohou být stromy s ptáky
local SPEED = 26
local FLOCK_HEIGHT = 128

-- Barvy: tělo, hruď, křídla, ocas, zobák. Size = velikost, Night = jen v noci.
Birds.Kinds = {
	Robin = { rgb(122, 92, 68), rgb(236, 112, 58), rgb(98, 72, 54), rgb(84, 62, 48), rgb(60, 48, 40), Size = 1 },
	Tit = { rgb(92, 150, 214), rgb(255, 220, 92), rgb(66, 112, 176), rgb(54, 92, 150), rgb(48, 44, 50), Size = 0.85 },
	Finch = { rgb(126, 176, 78), rgb(206, 226, 120), rgb(88, 132, 60), rgb(66, 98, 50), rgb(196, 160, 110), Size = 0.9 },
	Jay = { rgb(190, 142, 122), rgb(222, 186, 166), rgb(74, 130, 214), rgb(40, 38, 46), rgb(44, 40, 42), Size = 1.4 },
	Owl = { rgb(138, 108, 82), rgb(214, 190, 156), rgb(108, 82, 62), rgb(94, 70, 54), rgb(232, 178, 70), Size = 1.9, Night = true, Owl = true },
	Snowbird = { rgb(240, 246, 252), rgb(255, 255, 255), rgb(178, 200, 222), rgb(150, 176, 202), rgb(240, 160, 70), Size = 1 },
	Gull = { rgb(250, 250, 250), rgb(255, 255, 255), rgb(168, 180, 194), rgb(236, 240, 244), rgb(250, 180, 50), Size = 1.5 },
	Glowbird = { rgb(120, 96, 190), rgb(143, 240, 224), rgb(92, 72, 156), rgb(74, 58, 130), rgb(255, 226, 140), Size = 1, Glow = true },
	Crow = { rgb(44, 42, 54), rgb(60, 58, 74), rgb(34, 32, 42), rgb(30, 28, 38), rgb(70, 64, 66), Size = 1.6 },
	Petalbird = { rgb(250, 170, 200), rgb(255, 236, 242), rgb(226, 120, 164), rgb(206, 98, 146), rgb(250, 200, 90), Size = 0.95 },
	Starling = { rgb(82, 74, 160), rgb(196, 190, 255), rgb(60, 54, 126), rgb(50, 44, 110), rgb(255, 226, 122), Size = 1, Glow = true },
}
Birds.Zones = {
	Forest = { "Robin", "Tit", "Finch", "Jay", "Owl" }, Frost = { "Snowbird", "Owl" }, Canyon = { "Finch", "Crow" }, Beach = { "Gull" }, Grove = { "Glowbird", "Owl" },
	Swamp = { "Crow", "Owl" }, Blossom = { "Petalbird", "Tit" }, Kingdom = { "Robin", "Jay", "Tit" }, Volcano = { "Crow" }, Starfall = { "Starling", "Owl" },
}

local folder = nil
local birds, flock = {}, {}
local trees = {} -- stromy v okolí: { Model, Spots }

---------------------------------------------------------------- počty bez modelů
-- Místa na větvích daného stromu ve světě.
function Birds.Spots(asset, base, scale)
	local spots = {}
	for index, spot in ipairs(Perches[asset] or {}) do
		spots[index] = base * (spot * scale)
	end
	return spots
end

-- Let z místa na místo: obloukem, před přistáním zpomalí. t = 0 až 1.
function Birds.Flight(from, to, t, bend)
	local eased = t < 0.5 and 2 * t * t or 1 - (1 - t) ^ 2 * 2
	local offset = to - from
	local side = v(-offset.Z, 0, offset.X)
	side = side.Magnitude > 0.01 and side.Unit or v(1, 0, 0)
	local arc = math.sin(eased * math.pi)
	return from + offset * eased + side * arc * bend + v(0, arc * (3 + offset.Magnitude * 0.06), 0)
end

-- Máchnutí křídel: chvíli mává, chvíli plachtí.
function Birds.Flap(t, gliding)
	if gliding then
		return 0.12 + math.sin(t * 2.4) * 0.06
	end
	return math.sin(t * 21) * 0.95
end

-- Hejno krouží nad korunami, každý pták má svou dráhu.
function Birds.Circle(center, index, t)
	local angle = t * 0.21 + index * 0.34
	local reach = 74 + math.sin(t * 0.13 + index) * 16 + index * 2.5
	return center + v(math.cos(angle) * reach, FLOCK_HEIGHT + math.sin(t * 0.5 + index * 1.7) * 5 + index % 3 * 3, math.sin(angle) * reach)
end

---------------------------------------------------------------- modely
local BLOCK, BALL = Enum.PartType.Block, Enum.PartType.Ball
function Birds.Build(kind)
	local info = Birds.Kinds[kind]
	local size, parts = info.Size, {}
	local function add(shape, dimensions, at, color, joint, material)
		local item = Instance.new("Part")
		item.Shape, item.Size, item.Color, item.Material = shape, dimensions * size, color, material or Enum.Material.SmoothPlastic
		item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
		table.insert(parts, { Part = item, Offset = CFrame.new(at.Position * size) * at.Rotation, Joint = joint })
	end
	local glow = info.Glow and Enum.Material.Neon or nil
	add(BALL, v(1.1, 1.1, 1.1), CFrame.new(0, 0.62, 0), info[1], "Body")
	add(BALL, v(0.86, 0.86, 0.86), CFrame.new(0, 0.52, -0.24), info[2], "Body", glow)
	add(BALL, v(0.78, 0.78, 0.78), CFrame.new(0, 1.2, -0.38), info[1], "Head")
	if info.Owl then
		for _, side in ipairs({ -1, 1 }) do
			add(BALL, v(0.36, 0.36, 0.36), CFrame.new(side * 0.18, 1.26, -0.64), rgb(255, 214, 90), "Head", Enum.Material.Neon)
			add(BALL, v(0.18, 0.18, 0.18), CFrame.new(side * 0.18, 1.26, -0.8), rgb(28, 24, 28), "Head")
			add(BLOCK, v(0.14, 0.34, 0.12), CFrame.new(side * 0.26, 1.62, -0.34) * CFrame.Angles(0, 0, side * -0.3), info[3], "Head")
		end
	else
		for _, side in ipairs({ -1, 1 }) do
			add(BALL, v(0.15, 0.15, 0.15), CFrame.new(side * 0.26, 1.28, -0.64), rgb(24, 22, 26), "Head")
		end
	end
	add(BLOCK, v(0.16, 0.14, 0.42), CFrame.new(0, 1.12, -0.86), info[5], "Head")
	add(BLOCK, v(0.44, 0.1, 1), CFrame.new(0, 0.62, 0.86) * CFrame.Angles(0.24, 0, 0), info[4], "Tail")
	for _, side in ipairs({ -1, 1 }) do
		add(BLOCK, v(1, 0.1, 0.74), CFrame.new(side * 0.5, 0, 0.04), info[3], side < 0 and "WingL" or "WingR")
		add(BLOCK, v(0.62, 0.08, 0.5), CFrame.new(side * 1.24, 0, 0.14), info[4], side < 0 and "WingL" or "WingR")
	end
	return parts
end

-- Poloha dílu: open = 0 složená křídla až 1 rozepjatá, flap = úhel křídel, nod = sklon hlavy, turn = otočení hlavy.
function Birds.Pose(joint, size, open, flap, nod, turn)
	if joint == "WingL" or joint == "WingR" then
		local side = joint == "WingR" and 1 or -1
		local root = v(side * 0.42, 0.78, 0) * size
		if open < 0.5 then
			return CFrame.new(root) * CFrame.Angles(0.15, side * -1.25, side * -1.15) -- přitisknutá k tělu
		end
		return CFrame.new(root) * CFrame.Angles(0, 0, side * flap)
	elseif joint == "Head" then
		local neck = v(0, 0.95, -0.2) * size
		return CFrame.new(neck) * CFrame.Angles(-nod, turn, 0) * CFrame.new(-neck)
	end
	return CFrame.new()
end

local function create(kind)
	local parts = Birds.Build(kind)
	for _, info in ipairs(parts) do
		info.Part.Parent = folder
	end
	return { Kind = kind, Size = Birds.Kinds[kind].Size, Parts = parts, Seed = math.random() * 50, Yaw = math.random() * 6 }
end

local function destroy(bird)
	for _, info in ipairs(bird.Parts) do
		info.Part:Destroy()
	end
end

local function draw(bird, position, yaw, pitch, open, flap, nod, turn)
	local base = CFrame.new(position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	for _, info in ipairs(bird.Parts) do
		info.Part.CFrame = base * Birds.Pose(info.Joint, bird.Size, open, flap, nod, turn) * info.Offset
	end
end

---------------------------------------------------------------- chování
local function pickSpot(avoid)
	local standing = {}
	for _, tree in ipairs(trees) do
		if tree.Model.Parent and not tree.Model:GetAttribute("Felled") then
			table.insert(standing, tree)
		end
	end
	for _ = 1, 6 do
		local tree = #standing > 0 and standing[math.random(#standing)]
		if tree then
			local spot = tree.Spots[math.random(#tree.Spots)]
			local free = not avoid or (spot - avoid).Magnitude > 6
			for _, other in ipairs(birds) do
				free = free and (not other.Goal or (other.Goal - spot).Magnitude > 2.5)
			end
			if free then
				return spot, tree.Model
			end
		end
	end
	return nil
end

local function takeOff(bird, now)
	local spot, tree = pickSpot(bird.Goal)
	if not spot then
		return false
	end
	bird.From, bird.Goal, bird.Tree = bird.At, spot, tree
	bird.Start, bird.Bend = now, (math.random() - 0.5) * 26
	bird.Seconds = math.max(1.1, (spot - bird.At).Magnitude / SPEED)
	bird.Flying = true
	return true
end

-- Všichni ptáci blízko místa vzlétnou.
function Birds.Startle(position, radius)
	local now, frightened = os.clock(), false
	for _, bird in ipairs(birds) do
		if bird.At and not bird.Flying and v(bird.At.X - position.X, 0, bird.At.Z - position.Z).Magnitude < radius then
			frightened = takeOff(bird, now) or frightened
		end
	end
	if frightened then
		Sounds.At("VoiceFlutter", position + v(0, 30, 0), 1.2)
	end
end

local function refresh(origin)
	local zone = WorldMap.ZoneAt(origin.X, origin.Z).Id
	local night = DayCycle.Night(DayCycle.Clock(workspace:GetServerTimeNow())) > 0.5
	trees = {}
	for _, model in ipairs(CollectionService:GetTagged("Nature")) do
		local base = model:GetAttribute("Kind") == "Tree" and model:GetAttribute("Base")
		if base and Perches[model.Name] and (base.X - origin.X) ^ 2 + (base.Z - origin.Z) ^ 2 < LIVE ^ 2 then
			table.insert(trees, { Model = model, Spots = Birds.Spots(model.Name, CFrame.new(base) * CFrame.Angles(0, model:GetAttribute("Yaw") or 0, 0), model:GetAttribute("Thick") or 1) })
		end
	end
	local wanted = Options.Get("Sparkles") and origin.Y < 900 and #trees > 2 and COUNT or 0
	-- V noci většina spí, létají hlavně sovy.
	wanted = night and math.floor(wanted * 0.5) or wanted
	for index = #birds, 1, -1 do
		local bird = birds[index]
		if index > wanted or (bird.At - origin).Magnitude > FORGET or not table.find(Birds.Zones[zone], bird.Kind) and math.random() < 0.3 then
			destroy(bird)
			table.remove(birds, index)
		end
	end
	for _ = 1, math.min(5, wanted - #birds) do
		local kinds = {}
		for _, kind in ipairs(Birds.Zones[zone]) do
			if (Birds.Kinds[kind].Night == true) == night or not Birds.Kinds[kind].Night and math.random() < 0.35 then
				table.insert(kinds, kind)
			end
		end
		local spot, tree = pickSpot(nil)
		if spot and #kinds > 0 then
			local bird = create(kinds[math.random(#kinds)])
			bird.At, bird.Goal, bird.Tree, bird.NextFlight, bird.NextSong = spot, spot, tree, os.clock() + 2 + math.random() * 14, os.clock() + math.random() * 12
			table.insert(birds, bird)
		end
	end
	-- Hejno nad lesem jen ve dne.
	local flying = wanted > 0 and not night and FLOCK or 0
	while #flock > flying do
		destroy(table.remove(flock))
	end
	while #flock < flying do
		table.insert(flock, create(zone == "Beach" and "Gull" or zone == "Frost" and "Snowbird" or "Crow"))
	end
end

local function step(bird, now)
	if bird.Tree and (not bird.Tree.Parent or bird.Tree:GetAttribute("Felled")) and not bird.Flying then
		takeOff(bird, now)
	end
	if bird.Flying then
		local t = (now - bird.Start) / bird.Seconds
		if t >= 1 then
			bird.At, bird.Flying, bird.NextFlight = bird.Goal, false, now + 5 + math.random() * 16
			bird.Yaw = math.random() * math.pi * 2
			return
		end
		local at = Birds.Flight(bird.From, bird.Goal, t, bird.Bend)
		local way = Birds.Flight(bird.From, bird.Goal, math.min(1, t + 0.02), bird.Bend) - at
		if way.Magnitude > 0.001 then
			bird.Yaw = math.atan2(-way.X, -way.Z)
			bird.Pitch = math.clamp(math.asin(math.clamp(way.Unit.Y, -1, 1)), -0.7, 0.7)
		end
		bird.At = at
		-- Delší let střídá mávání a plachtění, přistává s křídly nahoře.
		local gliding = bird.Seconds > 2.4 and t < 0.86 and math.sin(now * 1.7 + bird.Seed) > 0.35
		draw(bird, at, bird.Yaw, bird.Pitch or 0, 1, Birds.Flap(now + bird.Seed, gliding), 0, 0)
		return
	end
	if now > bird.NextFlight then
		takeOff(bird, now)
	end
	if now > bird.NextSong then
		bird.NextSong = now + 9 + math.random() * 22
		Sounds.At("Squirrel", bird.At, (bird.Kind == "Owl" and 0.6 or bird.Kind == "Crow" and 0.9 or 2.1) + math.random() * 0.4, 0.5)
	end
	-- Sedí: občas poskočí a otočí se, jinak zobe a rozhlíží se.
	local beat = now * 0.7 + bird.Seed
	local hop = beat % 5
	if hop < 0.35 and not bird.Hopped then
		bird.Hopped = true
		bird.Yaw += (math.random() - 0.5) * 2.4
	elseif hop > 1 then
		bird.Hopped = false
	end
	local up = hop < 0.35 and math.sin(hop / 0.35 * math.pi) * 0.5 or 0
	local nod = beat % 3.3 > 2.7 and math.abs(math.sin(now * 13)) * 0.7 or 0
	draw(bird, bird.At + v(0, up, 0), bird.Yaw, 0, 0, 0, nod, math.floor(math.sin(beat * 1.9) * 2.5) * 0.35)
end

function Birds.Start()
	folder = Instance.new("Folder")
	folder.Name = "Birds"
	folder.Parent = workspace
	local center = nil
	task.spawn(function()
		while true do
			local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			if root then
				center = center or v(root.Position.X, 0, root.Position.Z)
				refresh(root.Position)
			end
			task.wait(2.5)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		for _, bird in ipairs(birds) do
			step(bird, now)
		end
		local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if center and root then
			center = center:Lerp(v(root.Position.X, 0, root.Position.Z), 1 - math.exp(-dt * 0.15))
		end
		for index, bird in ipairs(flock) do
			local at, ahead = Birds.Circle(center, index, now), Birds.Circle(center, index, now + 0.1)
			draw(bird, at, math.atan2(-(ahead.X - at.X), -(ahead.Z - at.Z)), 0, 1, Birds.Flap(now + bird.Seed, math.sin(now * 0.8 + index) > -0.2), 0, 0)
		end
	end)
end

return Birds
