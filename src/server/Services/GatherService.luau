-- Těžba, kácení stromů a sbírání bylin. Rudy, byliny a listy s recepty se objevují kolem hráčů, stromy postavil WorldBuilder.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Caves = require(Modules:WaitForChild("Caves"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Materials = require(Modules:WaitForChild("Materials"))
local Pets = require(Modules:WaitForChild("Pets"))
local Professions = require(Modules:WaitForChild("Professions"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local ForageService = require(script.Parent:WaitForChild("ForageService"))
local JobService = require(script.Parent:WaitForChild("JobService"))
local MushroomSpawner = require(script.Parent:WaitForChild("MushroomSpawner"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local GatherService = {}

GatherService.Every = 0.7 -- jak rychle se dá sekat
local REACH = 14
local CHECK = 2.5
local AROUND = { Rock = 7, Herb = 7, Cave = 9 } -- kolik má být čeho v okolí jednoho hráče
local NEAR, FAR, GONE = 45, 150, 260
local MOST = 170
local PAGE_AGAIN = 420 -- jak často se v kraji objeví list s receptem

local folder = nil
local nodes = {} -- [model] = { Id, HP, Position, Kind }
local trees = {} -- [model] = { Wood, HP, Most }
local swings = setmetatable({}, { __mode = "k" })
local pages = {} -- [zóna] = kdy tam smí být další list

---------------------------------------------------------------- pravidla
-- Síla jedné rány nástrojem. Bez nástroje nil.
function GatherService.Power(data, job)
	local tool = Professions.Get(job).Tool
	if not tool then
		return 1
	end
	return Equipment.Worn(data, tool) and 1 + Equipment.Stat(data, tool == "Axe" and "Chop" or "Dig") or nil
end

-- Kolik kusů hráč získá: podle levelu profese a nástroje jich občas je dvakrát tolik.
function GatherService.Yield(data, job, count, random)
	return count * ((random or math.random)() < Professions.Bonus(data, job) + Equipment.Stat(data, "Bounty") + (job == "Mining" and Pets.Stat(data, "Ore") or 0) and 2 or 1)
end

local function allowed(player, data, id)
	local info = Materials.List[id]
	local level = Professions.Level(data, info.Job)
	if level < info.Level then
		Economy.Popup(player, info.Name .. " needs " .. info.Job .. " level " .. info.Level .. ". You have " .. level, "warn")
		return false
	end
	local power = GatherService.Power(data, info.Job)
	if not power then
		local tool = Professions.Get(info.Job).Tool:lower()
		Economy.Popup(player, "You need " .. (tool == "axe" and "an " or "a ") .. tool .. ". Bram can help you make one", "warn")
		return false
	end
	return power
end

local function value(id)
	return math.floor(Materials.List[id].Value * (0.8 + math.random() * 0.5) + 0.5)
end

---------------------------------------------------------------- kameny a byliny
local function remove(model)
	nodes[model] = nil
	model:Destroy()
end

local function gather(player, data, model)
	local node = nodes[model]
	if node.Kind == "Page" then
		remove(model)
		if not JobService.Learn(player, node.Zone) and not JobService.Learn(player) then
			Economy.AddCoins(player, 60 + data.Level * 20)
			Economy.Popup(player, "You already know this recipe. A collector pays you for the page", "info")
		end
		return true
	end
	local info = Materials.List[node.Id]
	local power = allowed(player, data, node.Id)
	if not power then
		return false
	end
	node.HP -= power
	model:SetAttribute("Left", math.max(0, node.HP / node.Most))
	Remotes.Effect:FireAllClients("Work", { By = player, Kind = info.Rock and "Pickaxe" or "Hand", Base = info.Rock and Equipment.Worn(data, "Pickaxe").Base or nil, Position = node.Position + Vector3.new(0, 1.5, 0), Color = info.Color })
	if node.HP > 0 then
		return true
	end
	local count = GatherService.Yield(data, info.Job, info.Rock and math.random(2, 3) or math.random(1, 2))
	local got = 0
	for _ = 1, count do
		if Economy.Collect(player, node.Id, value(node.Id)) then
			got += 1
		end
	end
	if got == 0 then
		node.HP = 0.5 -- plný batoh, kámen počká
		return false
	end
	-- Z každé rudy odpadne i obyčejný kámen.
	if info.Rock and node.Id ~= "Stone" and math.random() < 0.5 then
		Economy.Collect(player, "Stone", value("Stone"))
	end
	JobService.Add(player, info.Job, info.XP * got)
	Economy.Popup(player, "+" .. got .. " " .. info.Name:lower(), "good")
	Remotes.Effect:FireAllClients("Mined", { Position = node.Position + Vector3.new(0, 1.5, 0) })
	remove(model)
	return true
end

function GatherService.AddNode(id, position, zone)
	local info = Materials.List[id]
	local model = Instance.new("Model")
	model.Name = id
	local at = CFrame.new(position) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local kind = info and (info.Rock and "Rock" or "Herb") or "Page"
	if kind == "Rock" then
		Materials.Rock(id, model, at, math.random)
	elseif kind == "Herb" then
		Materials.Plant(id, model, at, 1.5)
	else
		for index, size in ipairs({ Vector3.new(1.7, 2.2, 0.1), Vector3.new(1.1, 0.12, 0.14), Vector3.new(1.2, 0.12, 0.14), Vector3.new(0.9, 0.12, 0.14) }) do
			local item = Instance.new("Part")
			item.Size, item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = size, true, false, false, false
			item.CFrame = at * CFrame.new(0, 2.2 + (index == 1 and 0 or 1 - index * 0.38), index == 1 and 0 or 0.02) * CFrame.Angles(math.rad(-12), 0, 0.1)
			item.Color, item.Material = index == 1 and Color3.fromRGB(250, 232, 186) or Color3.fromRGB(150, 98, 62), index == 1 and Enum.Material.Neon or Enum.Material.SmoothPlastic
			item.Parent = model
		end
	end
	model:SetAttribute("Item", info and id or nil)
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Spot", position)
	model:SetAttribute("Left", 1)
	local hits = info and info.Hits or 1
	nodes[model] = { Id = id, Kind = kind, Zone = zone, HP = hits, Most = hits, Position = position }
	model.Parent = folder
	CollectionService:AddTag(model, "GatherNode")
	return model
end

---------------------------------------------------------------- stromy
function GatherService.AddTree(model)
	local wood = model:GetAttribute("Wood")
	if not Materials.Has(wood) or not model:GetAttribute("Base") then
		return
	end
	local hits = Materials.List[wood].Hits * math.clamp(model:GetAttribute("Thick") or 1, 0.7, 1.6)
	trees[model] = { Wood = wood, HP = hits, Most = hits }
end

local function setTree(model, tree, standing)
	if not standing then
		tree.Look = {}
		for _, item in ipairs(model:GetDescendants()) do
			if item:IsA("BasePart") then
				tree.Look[item] = { item.Transparency, item.CanCollide, item.CanQuery }
				item.Transparency, item.CanCollide, item.CanQuery = 1, false, false
			elseif item:IsA("ProximityPrompt") then
				item.Enabled = false
			end
		end
		return
	end
	for item, look in pairs(tree.Look) do
		item.Transparency, item.CanCollide, item.CanQuery = look[1], look[2], look[3]
	end
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("ProximityPrompt") then
			item.Enabled = true
		end
	end
end

local function fell(player, data, model, tree)
	local base, thick = model:GetAttribute("Base"), model:GetAttribute("Thick") or 1
	local root = player.Character.HumanoidRootPart
	-- Strom padá pryč od hráče.
	local away = Vector3.new(base.X - root.Position.X, 0, base.Z - root.Position.Z)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, -1)
	model:SetAttribute("Felled", true)
	Remotes.Effect:FireAllClients("TreeFall", { Model = model, Base = base, Direction = away })
	setTree(model, tree, false)
	local stump = Materials.Stump(tree.Wood, CFrame.new(base), math.clamp(1.15 * thick, 0.8, 2.2), folder)
	local job = "Woodcutting"
	local logs, twigs = GatherService.Yield(data, job, math.random(2, 3)), math.random(1, 3)
	JobService.Add(player, job, Materials.List[tree.Wood].XP * logs)
	local loot = {}
	for index = 1, logs do
		table.insert(loot, { tree.Wood, 4 + index * 3 })
	end
	for index = 1, twigs do
		table.insert(loot, { "Branch", 5 + index * 3.6 })
	end
	local fruit = model:GetAttribute("Fruit")
	for index = 1, fruit and math.random(2, 4) or 0 do
		table.insert(loot, { fruit, 10 + index * 1.5 })
	end
	-- Dřevo leží tam, kam strom dopadl, a sebrat ho musí hráč sám.
	task.delay(1.7, function()
		for index, info in ipairs(loot) do
			local side = (index % 3 - 1) * 2.2
			local x, z = base.X + away.X * info[2] - away.Z * side, base.Z + away.Z * info[2] + away.X * side
			local ground = MushroomSpawner.GroundAt(x, z)
			if ground then
				ForageService.Drop(info[1], ground, 90)
			end
		end
	end)
	task.delay(Materials.TreeRegrow, function()
		stump:Destroy()
		if model.Parent then
			setTree(model, tree, true)
			tree.HP = tree.Most
			model:SetAttribute("Left", 1)
			model:SetAttribute("Felled", nil)
		end
	end)
end

local function chop(player, data, model)
	local tree = trees[model]
	if model:GetAttribute("Felled") then
		return false
	end
	local power = allowed(player, data, tree.Wood)
	if not power then
		return false
	end
	tree.HP -= power
	model:SetAttribute("Left", math.max(0, tree.HP / tree.Most))
	Remotes.Effect:FireAllClients("Work", { By = player, Kind = "Axe", Base = Equipment.Worn(data, "Axe").Base, Position = model:GetAttribute("Base") + Vector3.new(0, 2.6, 0), Color = Materials.List[tree.Wood].Color, Tree = model })
	if tree.HP <= 0 then
		fell(player, data, model, tree)
	end
	return true
end

---------------------------------------------------------------- hráč pracuje
function GatherService.Work(player, model)
	local data = PlayerData.Get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not data or not root or not humanoid or humanoid.Health <= 0 or typeof(model) ~= "Instance" or not (nodes[model] or trees[model]) then
		return false
	end
	local now = os.clock()
	if now - (swings[player] or -math.huge) < GatherService.Every * 0.85 then
		return false
	end
	local spot = nodes[model] and nodes[model].Position or model:GetAttribute("Base")
	local reach = REACH + (trees[model] and 2 * (model:GetAttribute("Thick") or 1) or 0)
	if (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(spot.X, 0, spot.Z)).Magnitude > reach or math.abs(root.Position.Y - spot.Y) > 14 then
		return false
	end
	swings[player] = now
	if nodes[model] then
		return gather(player, data, model)
	end
	return chop(player, data, model)
end

---------------------------------------------------------------- kde se co objeví
local function count(position, kind, cave)
	local sum = 0
	for _, node in pairs(nodes) do
		if (cave or node.Kind == kind) and (node.Position - position).Magnitude < FAR then
			sum += 1
		end
	end
	return sum
end

local function crowded(position)
	for _, node in pairs(nodes) do
		if (node.Position - position).Magnitude < 11 then
			return true
		end
	end
	return false
end

-- Zkusí v okolí hráče najít místo a něco tam dát.
function GatherService.Populate(position, now, random)
	random = random or math.random
	local cave = Caves.At(position)
	local total = 0
	for _ in pairs(nodes) do
		total += 1
	end
	if total >= MOST then
		return nil
	end
	local wanted
	if cave then
		wanted = count(position, nil, true) < AROUND.Cave and "Rock" or nil
	else
		wanted = count(position, "Rock") < AROUND.Rock and "Rock" or count(position, "Herb") < AROUND.Herb and "Herb" or nil
	end
	for _ = 1, wanted and 10 or 0 do
		local angle = random() * math.pi * 2
		local distance = cave and 14 + random() * 90 or NEAR + random() * (FAR - NEAR - 15)
		local x, z = position.X + math.cos(angle) * distance, position.Z + math.sin(angle) * distance
		local place, ground
		if cave then
			place = cave
			-- V jeskyni u stěn, ať kameny nestojí v cestě.
			local space = Caves.Room(cave, x, z)
			ground = space and space > 2.5 and space < 8 and Caves.Ground(cave, x, z) or nil
		else
			local zone = WorldMap.GrowingAreaAt(x, z)
			local hit, normal = MushroomSpawner.GroundAt(x, z)
			place = zone and zone.Id
			ground = zone and hit and normal.Y > 0.82 and hit.Y > WorldMap.WaterLevel + 1 and WorldMap.IsClear(x, z, 5) and hit or nil
		end
		if ground and not crowded(ground) then
			if not cave and now >= (pages[place] or 0) and random() < 0.12 then
				pages[place] = now + PAGE_AGAIN
				return GatherService.AddNode("Page", ground, place)
			end
			for _ = 1, 8 do
				local id = Materials.Pick(place, random())
				local info = id and Materials.List[id]
				if info and (info.Rock and "Rock" or "Herb") == wanted then
					return GatherService.AddNode(id, ground, place)
				end
			end
		end
	end
	return nil
end

function GatherService.Run()
	folder = Instance.new("Folder")
	folder.Name = "Gathering"
	folder.Parent = workspace
	for _, model in ipairs(CollectionService:GetTagged("WoodTree")) do
		GatherService.AddTree(model)
	end
	Remotes.Fight.OnServerEvent:Connect(function(player, what, target)
		if what == "Gather" then
			GatherService.Work(player, target)
		end
	end)
	while true do
		task.wait(CHECK)
		local spots = {}
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and (root.Position.Y < 900 or Caves.At(root.Position)) then
				table.insert(spots, root.Position)
				for _ = 1, 2 do
					GatherService.Populate(root.Position, os.clock())
				end
			end
		end
		for model, node in pairs(table.clone(nodes)) do
			local near = false
			for _, spot in ipairs(spots) do
				near = near or (spot - node.Position).Magnitude < GONE
			end
			if not near then
				remove(model)
			end
		end
	end
end

return GatherService
