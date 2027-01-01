-- Těžba, kácení stromů a sbírání bylin. Rudy, byliny a listy s recepty se objevují kolem hráčů, stromy postavil WorldBuilder.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Caves = require(Modules:WaitForChild("Caves"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Materials = require(Modules:WaitForChild("Materials"))
local Stamina = require(Modules:WaitForChild("Stamina"))
local Stones = require(Modules:WaitForChild("Stones"))
local Pets = require(Modules:WaitForChild("Pets"))
local Professions = require(Modules:WaitForChild("Professions"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local EnemyService = require(script.Parent:WaitForChild("EnemyService"))
local ForageService = require(script.Parent:WaitForChild("ForageService"))
local HiveService = require(script.Parent:WaitForChild("HiveService"))
local JobService = require(script.Parent:WaitForChild("JobService"))
local MushroomSpawner = require(script.Parent:WaitForChild("MushroomSpawner"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local GatherService = {}

GatherService.FallSeconds = 3.1 -- jak dlouho padá obr
GatherService.Every = 0.7 -- jak rychle se dá sekat
local REACH = 14
local CHECK = 2.5
local AROUND = { Rock = 7, Herb = 7, Cave = 9 } -- kolik má být čeho v okolí jednoho hráče
local NEAR, FAR, GONE = 45, 150, 260
local MOST = 170
local PAGE_AGAIN = 420 -- jak často se v kraji objeví list s receptem

local folder = nil
local nodes = {} -- [model] = { Id, HP, Position, Kind }
local nature = setmetatable({}, { __mode = "k" }) -- [model z krajiny] = { Item, Kind, HP, Most, Base, Along, Girth, Zone }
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
	local power = info.Hand and 1 or GatherService.Power(data, info.Job)
	if not power then
		local tool = Professions.Get(info.Job).Tool:lower()
		Economy.Popup(player, "You need " .. (tool == "axe" and "an " or "a ") .. tool .. ". Bram can help you make one", "warn")
		return false
	end
	if not info.Hand and Professions.Get(info.Job).Tool then
		power *= CombatService.Tire(player, Stamina.Work) -- práce s nástrojem unavuje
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

---------------------------------------------------------------- krajina: stromy, kmeny, kameny a květiny postavené stavitelem
local TREE_HITS, FALLEN_HITS = 2.6, 0.8 -- obr vydrží víc ran, než by řeklo samotné dřevo

-- Kolik ran věc vydrží.
function GatherService.HitsFor(kind, item, thick, girth)
	if kind == "Herb" then
		return 1
	end
	local hits = Materials.List[item].Hits
	if kind == "Tree" then
		return hits * TREE_HITS * math.clamp(thick, 0.7, 1.3)
	elseif kind == "Fallen" then
		return hits * FALLEN_HITS * math.clamp(girth / 4, 0.7, 1.6)
	end
	return hits * math.clamp(thick, 0.7, 1.8)
end

-- Údaje se počítají až při první ráně, v lese jsou takových věcí tisíce.
local function natureOf(model)
	local entry = nature[model]
	if not entry then
		local item, kind = model:GetAttribute("Item"), model:GetAttribute("Kind")
		if not Materials.Has(item) or not model:GetAttribute("Base") then
			return nil
		end
		local hits = GatherService.HitsFor(kind, item, model:GetAttribute("Thick") or 1, model:GetAttribute("Girth") or 1)
		entry = { Item = item, Kind = kind, HP = hits, Most = hits, Base = model:GetAttribute("Base"), Along = model:GetAttribute("Along"), Girth = model:GetAttribute("Girth") or 1, Zone = model:GetAttribute("Zone") }
		nature[model] = entry
	end
	return entry
end

local function show(model, entry, visible)
	if visible then
		for item, look in pairs(entry.Look) do
			item.Transparency, item.CanCollide, item.CanQuery = look[1], look[2], look[3]
		end
		return
	end
	entry.Look = {}
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			entry.Look[item] = { item.Transparency, item.CanCollide, item.CanQuery }
			item.Transparency, item.CanCollide, item.CanQuery = 1, false, false
		elseif item:IsA("Light") then
			item.Enabled = false
		end
	end
end

-- Stojí někdo tam, kde má věc znovu vyrůst? Pak se počká, jinak by v ní uvízl.
function GatherService.IsOccupied(entry, positions)
	for _, at in ipairs(positions) do
		local near = Materials.Closest(entry.Base, entry.Along, at)
		if (near.X - at.X) ^ 2 + (near.Z - at.Z) ^ 2 < (entry.Girth + 5) ^ 2 and math.abs(near.Y - at.Y) < 40 then
			return true
		end
	end
	return false
end

local function regrow(model, entry, stump)
	local positions = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(positions, root.Position)
		end
	end
	if GatherService.IsOccupied(entry, positions) then
		task.delay(8, regrow, model, entry, stump)
		return
	end
	if stump then
		stump:Destroy()
	end
	if model.Parent then
		show(model, entry, true)
		for _, item in ipairs(model:GetDescendants()) do
			if item:IsA("Light") then
				item.Enabled = true
			end
		end
		entry.HP = entry.Most
		model:SetAttribute("Left", 1)
		model:SetAttribute("Felled", nil)
	end
end

local function hide(model, entry, seconds, stump)
	model:SetAttribute("Felled", true)
	show(model, entry, false)
	task.delay(seconds, regrow, model, entry, stump)
end

local function dropAt(id, x, z)
	local ground = MushroomSpawner.GroundAt(x, z)
	if ground then
		ForageService.Drop(id, ground, 90)
	end
end

local function fell(player, data, model, tree, root)
	local base = tree.Base
	-- Strom padá pryč od hráče.
	local away = Vector3.new(base.X - root.Position.X, 0, base.Z - root.Position.Z)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, -1)
	Remotes.Effect:FireAllClients("TreeFall", { Model = model, Base = base, Direction = away })
	hide(model, tree, Materials.TreeRegrow, Materials.Stump(tree.Item, CFrame.new(base), tree.Girth * 0.8, folder))
	local logs, twigs = GatherService.Yield(data, "Woodcutting", math.random(5, 7)), math.random(2, 4)
	JobService.Add(player, "Woodcutting", Materials.List[tree.Item].XP * logs)
	local loot, start = {}, tree.Girth + 5
	for index = 1, logs do
		table.insert(loot, { tree.Item, start + index * 4 })
	end
	for index = 1, twigs do
		table.insert(loot, { "Branch", start + 6 + index * 5 })
	end
	local fruit = model:GetAttribute("Fruit")
	for index = 1, fruit and math.random(2, 4) or 0 do
		table.insert(loot, { fruit, start + 14 + index * 3 })
	end
	local hive = model:GetAttribute("Hive")
	if hive then
		task.delay(GatherService.FallSeconds, HiveService.Break, player, HiveService.Landing(base, away, hive))
	end
	-- Dřevo leží tam, kam strom dopadl, a sebrat ho musí hráč sám.
	task.delay(GatherService.FallSeconds, function()
		for index, info in ipairs(loot) do
			local side = (index % 3 - 1) * 4
			dropAt(info[1], base.X + away.X * info[2] - away.Z * side, base.Z + away.Z * info[2] + away.X * side)
		end
	end)
end

-- Starý kmen: dřeva je málo, zato v něm může někdo bydlet.
function GatherService.Bugs(player, zone, position, random)
	random = random or math.random
	if random() >= Materials.Bugs.Chance then
		return 0
	end
	local level = 1
	for _, info in ipairs(WorldMap.Zones) do
		level = info.Id == zone and info.Level or level
	end
	local count = Materials.Bugs.Count[1] + math.floor(random() * (Materials.Bugs.Count[2] - Materials.Bugs.Count[1] + 0.99))
	local came = EnemyService.Swarm(player, level >= 16 and "FireAnt" or "Ant", position, count)
	if came > 0 then
		Economy.Popup(player, "You broke their home! The ants are angry", "warn")
	end
	return came
end

-- Pod kamenem nebo v trouchnivém dřevě bývá červ na ryby.
local function worm(player, chance, most)
	if math.random() < chance then
		local got = 0
		for _ = 1, math.random(1, most) do
			got += Economy.Collect(player, "Worm", value("Pebble")) and 1 or 0
		end
		if got > 0 then
			Economy.Popup(player, "+" .. got .. (got == 1 and " worm" or " worms") .. ". Good bait for fishing", "good")
		end
	end
end

local function breakUp(player, data, model, log, near)
	hide(model, log, Materials.Regrow.Fallen)
	Remotes.Effect:FireAllClients("Mined", { Position = near + Vector3.new(0, 2, 0) })
	local logs = log.Girth > 3.5 and 2 or 1
	JobService.Add(player, "Woodcutting", Materials.List[log.Item].XP * logs)
	for index = 1, logs do
		dropAt(log.Item, near.X + index * 2.5 - 3, near.Z + 2)
	end
	if math.random() < 0.5 then
		dropAt("Branch", near.X - 1, near.Z - 2.5)
	end
	worm(player, 0.65, 3)
	GatherService.Bugs(player, log.Zone, near)
end

-- Kámen nebo květina z krajiny jde rovnou do batohu.
local function collect(player, data, model, entry, near)
	local info = Materials.List[entry.Item]
	local count = GatherService.Yield(data, info.Job, info.Hand and math.random(1, 3) or info.Rock and math.random(2, 3) + math.min(4, math.floor(entry.Girth / 4)) or 1)
	local got, found = 0, {}
	for index = 1, count do
		-- První kamínek je vždycky obyčejný (na ohniště), mezi dalšími se najdou i zvláštní.
		local id = index > 1 and entry.Item == "Pebble" and Stones.Pick(entry.Zone, math.random()) or entry.Item
		if Economy.Collect(player, id, value(id)) then
			got += 1
			if not found[id] then
				table.insert(found, id)
			end
			found[id] = (found[id] or 0) + 1
		end
	end
	if got == 0 then
		entry.HP = 0.5 -- plný batoh
		return false
	end
	if entry.Item == "Stone" and math.random() < Materials.OreChance then
		for _ = 1, 6 do
			local ore = Materials.Pick(entry.Zone, math.random())
			if ore and ore ~= "Stone" and Materials.List[ore].Rock and Professions.Level(data, "Mining") >= Materials.List[ore].Level then
				Economy.Collect(player, ore, value(ore))
				Economy.Popup(player, "There was " .. Materials.List[ore].Name:lower() .. " inside!", "good")
				break
			end
		end
	end
	JobService.Add(player, info.Job, info.XP * got)
	for _, id in ipairs(found) do
		Economy.Popup(player, "+" .. found[id] .. " " .. Materials.List[id].Name:lower(), "good")
	end
	Remotes.Effect:FireAllClients("Mined", { Position = near + Vector3.new(0, 1.5, 0) })
	worm(player, info.Hand and entry.Item == "Pebble" and 0.3 or entry.Kind == "Herb" and 0.07 or 0.15, 2)
	if model:GetAttribute("Endless") then
		entry.HP = entry.Most
		model:SetAttribute("Left", 1)
		return true
	end
	hide(model, entry, Materials.Regrow[entry.Kind])
	return true
end

local function workNature(player, data, model, entry, root)
	if model:GetAttribute("Felled") then
		return false
	end
	local power = allowed(player, data, entry.Item)
	if not power then
		return false
	end
	local info = Materials.List[entry.Item]
	local near = Materials.Closest(entry.Base, entry.Along, root.Position)
	entry.HP -= power
	model:SetAttribute("Left", math.max(0, entry.HP / entry.Most))
	-- Třísky lítají z kraje, na který hráč dosáhne, ne zevnitř kmene.
	local side = Vector3.new(root.Position.X - near.X, 0, root.Position.Z - near.Z)
	local edge = near + (side.Magnitude > 0.1 and side.Unit * math.min(side.Magnitude, entry.Girth) or Vector3.zero)
	local tool = not info.Hand and Professions.Get(info.Job).Tool or nil
	Remotes.Effect:FireAllClients("Work", { By = player, Kind = tool or "Hand", Base = tool and Equipment.Worn(data, tool).Base or nil, Position = edge + Vector3.new(0, entry.Kind == "Herb" and 1.5 or 2.6, 0), Color = info.Color, Tree = entry.Kind == "Tree" and model or nil })
	if entry.HP > 0 then
		return true
	elseif entry.Kind == "Tree" then
		fell(player, data, model, entry, root)
	elseif entry.Kind == "Fallen" then
		breakUp(player, data, model, entry, near)
	else
		return collect(player, data, model, entry, near)
	end
	return true
end

---------------------------------------------------------------- hráč pracuje
function GatherService.Work(player, model)
	local data = PlayerData.Get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not data or not root or not humanoid or humanoid.Health <= 0 or typeof(model) ~= "Instance" then
		return false
	end
	local now = os.clock()
	if now - (swings[player] or -math.huge) < GatherService.Every * 0.85 then
		return false
	end
	local entry = not nodes[model] and CollectionService:HasTag(model, "Nature") and natureOf(model) or nil
	if not nodes[model] and not entry then
		return false
	end
	local spot = entry and Materials.Closest(entry.Base, entry.Along, root.Position) or nodes[model].Position
	local reach = REACH + (entry and entry.Girth or 0)
	if (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(spot.X, 0, spot.Z)).Magnitude > reach or math.abs(root.Position.Y - spot.Y) > 14 then
		return false
	end
	swings[player] = now
	if nodes[model] then
		return gather(player, data, model)
	end
	return workNature(player, data, model, entry, root)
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
				-- Obyčejného kamení leží v krajině dost, přidávají se jen rudy. V jeskyni i kámen.
				if info and (info.Rock and "Rock" or "Herb") == wanted and (cave or id ~= "Stone") then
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
