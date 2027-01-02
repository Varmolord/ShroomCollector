-- Vzácné truhly. Objeví se náhodně kdekoli na mapě, po čase zmizí a kořist dostane ten, kdo ji otevře první.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Places = require(Modules:WaitForChild("Places"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local EnemyService = require(script.Parent:WaitForChild("EnemyService"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local MushroomSpawner = require(script.Parent:WaitForChild("MushroomSpawner"))
local JobService = require(script.Parent:WaitForChild("JobService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local ChestService = {}

ChestService.Most = 1 -- kolik jich může být na serveru najednou
ChestService.Every = { 1200, 2100 } -- po kolika sekundách se objeví další
ChestService.Lifetime = 1200
local AWAY = 130 -- nikdy se neobjeví někomu před nosem
local TRIES = 60

local chests = {} -- { Body, X, Z, Ends }
local folder = nil

-- Náhodné místo v některé ze zón do daného levelu. near = { X, Z, Radius } omezí hledání na okolí.
function ChestService.FindPlace(level, avoid, near, random)
	random = random or math.random
	local zones, open = {}, {}
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Level <= level and Places.Has(zone.Id) then
			zones[zone.Id] = true
			table.insert(open, zone)
		end
	end
	for _ = 1, near and TRIES or TRIES * 6 do
		local x, z
		if near then
			local angle, distance = random() * math.pi * 2, AWAY + random() * (near.Radius - AWAY)
			x, z = near.X + math.cos(angle) * distance, near.Z + math.sin(angle) * distance
		else
			local zone = open[math.min(#open, math.floor(random() * #open) + 1)]
			local half = zone.Half - 170 -- za tím už jsou hory po obvodu
			x, z = zone.CX + (random() * 2 - 1) * half, zone.CZ + (random() * 2 - 1) * half
		end
		local zone = WorldMap.ZoneAt(x, z)
		if zones[zone.Id] and WorldMap.IsInside(x, z, zone, 12) and WorldMap.IsClear(x, z, 5) and WorldMap.Height(x, z) > WorldMap.WaterLevel + 2 and not EnemyService.IsSafe(x, z) then
			local far = true
			for _, spot in ipairs(avoid) do
				far = far and (spot.X - x) ^ 2 + (spot.Z - z) ^ 2 > AWAY ^ 2 * 0.9
			end
			local ground, normal = nil, nil
			if far then
				ground, normal = MushroomSpawner.GroundAt(x, z)
			end
			if ground and normal.Y > 0.86 then
				return ground, zone
			end
		end
	end
	return nil
end

-- Kořist: výbava aspoň vzácná, mince a zásoby. grade = 1 jeskynní zásoby, 2 poklad strážce, 3 náhodná truhla.
function ChestService.Reward(player, grade, random)
	random = random or math.random
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	local item = Equipment.Roll({ Level = data.Level, Luck = grade, Least = 3 }, random)
	if not EquipmentService.Give(player, item) then
		return false
	end
	local coins = math.floor((80 + data.Level * 35) * (0.8 + random() * 0.7) * grade / 10 + 0.5) * 10
	Economy.AddCoins(player, coins)
	Economy.AddXP(player, 40 + data.Level * 12)
	local found = { coins .. " coins" }
	local function add(id, count)
		if Economy.AddSupply(player, id, count) > 0 then
			table.insert(found, count .. "x " .. Supplies.List[id].Name:lower())
		end
	end
	add("Slime", 2 + math.floor(random() * 3))
	if random() < 0.2 * grade then
		add("Gem", 1)
	end
	if random() < 0.12 then
		add("Map", 1)
	end
	if random() < 0.25 + 0.15 * grade then
		EquipmentService.FindScroll(player, grade, random)
	end
	if random() < 0.25 then
		add("Pot", 1)
	end
	if random() < 0.06 then
		add("Mat", 1)
	end
	local key = random() < 0.1 * grade and ChestService.FindKey and ChestService.FindKey(player)
	if key then
		table.insert(found, key:sub(1, 1):lower() .. key:sub(2))
	end
	if random() < 0.3 then
		JobService.Learn(player)
	end
	Economy.Emit(player, "Chest", nil, 1)
	Economy.Popup(player, "In the chest: " .. table.concat(found, ", "), "good")
	return true
end

local function remove(chest, opened)
	local index = table.find(chests, chest)
	if index then
		table.remove(chests, index)
	end
	if opened then
		chest.Body:SetAttribute("Open", true)
		task.delay(4, chest.Body.Destroy, chest.Body)
	else
		chest.Body:Destroy()
	end
end

local function open(player, chest)
	if chest.Taken or not table.find(chests, chest) then
		return
	end
	chest.Taken = true
	if ChestService.Reward(player, 3) then
		remove(chest, true)
		Remotes.Effect:FireAllClients("ChestOpen", { Position = chest.Body.Position })
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player then
				Economy.Popup(other, (player.DisplayName or player.Name) .. " found a rare chest!", "info")
			end
		end
	else
		chest.Taken = nil
	end
end

ChestService.FindKey = nil -- klíč od některého domu, nastaví Main

function ChestService.Place(ground)
	local body = Instance.new("Part")
	body.Name = "Chest"
	body.Size = Vector3.new(4.6, 3.6, 3.2)
	body.CFrame = CFrame.new(ground + Vector3.new(0, 1.7, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	body.Anchored = true
	body.Transparency = 1
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "Rare chest"
	prompt.HoldDuration = 1.2
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	local chest = { Body = body, X = ground.X, Z = ground.Z, Ends = os.clock() + ChestService.Lifetime }
	prompt.Triggered:Connect(function(player)
		open(player, chest)
	end)
	CollectionService:AddTag(body, "Chest")
	body.Parent = folder
	table.insert(chests, chest)
	return chest
end

local function positions()
	local result, level = {}, 1
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local data = PlayerData.Get(player)
		if root and data then
			table.insert(result, { X = root.Position.X, Z = root.Position.Z })
			level = math.max(level, data.Level)
		end
	end
	return result, level
end

-- Mapa k pokladu: ukáže nejbližší truhlu, a když žádná není, jedna se objeví.
function ChestService.UseMap(player)
	local data = PlayerData.Get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not data or not root or Supplies.Count(data, "Map") < 1 then
		return false
	end
	if root.Position.Y > 900 then
		Economy.Popup(player, "You can't read the map in here. Go outside first", "warn")
		return false
	end
	local best, bestDistance = nil, math.huge
	for _, chest in ipairs(chests) do
		local distance = (chest.X - root.Position.X) ^ 2 + (chest.Z - root.Position.Z) ^ 2
		if not chest.Taken and distance < bestDistance and WorldMap.ZoneAt(chest.X, chest.Z).Level <= data.Level then
			best, bestDistance = chest, distance
		end
	end
	if not best then
		local spots = positions()
		local ground = ChestService.FindPlace(data.Level, spots, { X = root.Position.X, Z = root.Position.Z, Radius = 420 }) or ChestService.FindPlace(data.Level, spots)
		if not ground then
			Economy.Popup(player, "The map is too smudged here. Try it somewhere else", "warn")
			return false
		end
		best = ChestService.Place(ground)
	end
	Economy.AddSupply(player, "Map", -1)
	best.Ends = math.max(best.Ends, os.clock() + ChestService.Lifetime)
	Remotes.Effect:FireClient(player, "TreasureMap", { X = best.X, Z = best.Z })
	return true
end

function ChestService.Run()
	folder = Instance.new("Folder")
	folder.Name = "Chests"
	folder.Parent = workspace
	local function pause()
		return math.random(ChestService.Every[1], ChestService.Every[2])
	end
	local nextAt = os.clock() + pause()
	while true do
		task.wait(5)
		for index = #chests, 1, -1 do
			if os.clock() > chests[index].Ends and not chests[index].Taken then
				remove(chests[index])
			end
		end
		if os.clock() > nextAt then
			nextAt = os.clock() + pause()
			local spots, level = positions()
			if #spots > 0 and #chests < ChestService.Most then
				local ground = ChestService.FindPlace(level, spots)
				if ground then
					ChestService.Place(ground)
				end
			end
		end
	end
end

return ChestService
