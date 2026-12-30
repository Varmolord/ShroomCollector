-- Nepřátelé. Server hýbe jen neviditelným tělem a rozhoduje o zásazích,
-- samotný model si vykresluje a plynule posouvá každý klient (Ui/Creatures).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local EnemyData = require(Modules:WaitForChild("EnemyData"))
local Progression = require(Modules:WaitForChild("Progression"))
local Spawning = require(Modules:WaitForChild("Spawning"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local ForageService = require(script.Parent:WaitForChild("ForageService"))
local MushroomSpawner = require(script.Parent:WaitForChild("MushroomSpawner"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local EnemyService = {}

local TICK = 1 / 12
local CHECK_INTERVAL = 2
local MAX_TOTAL = 28
local SPAWN_DISTANCE = { 45, 75 }
local DESPAWN_DISTANCE = 150
local VILLAGE_SAFE = 40 -- kolik studů za vesnicí a kolem tábora je klid
local CAMP_SAFE = 55
local STAND_SAFE = 42
local ROOF = 600 -- výš už jsou jen vnitřky domů
local CLICK_DISTANCE = 26
local MIN_CLICK_INTERVAL = 0.07

local enemies = {}
local folder = nil
local nextFor = setmetatable({}, { __mode = "k" }) -- [hráč] = kdy smí přijít další nepřítel

local function flat(vector)
	return Vector3.new(vector.X, 0, vector.Z)
end

-- Vesnice a tábor s úkoly jsou bezpečné.
function EnemyService.IsSafe(x, z)
	for _, places in ipairs({ WorldMap.Stands, WorldMap.Givers }) do
		for _, place in pairs(places) do
			if (x - place.X) ^ 2 + (z - place.Z) ^ 2 < STAND_SAFE ^ 2 then
				return true
			end
		end
	end
	local camp = WorldMap.QuestCamp
	return math.sqrt(x * x + z * z) < WorldMap.HubRadius + VILLAGE_SAFE
		or math.sqrt((x - camp.X) ^ 2 + (z - camp.Z) ^ 2) < CAMP_SAFE
end

-- Kdo v zóně žije.
function EnemyService.Kinds(zoneId)
	local kinds = {}
	for kind, data in pairs(EnemyData) do
		if data.Zones[zoneId] then
			table.insert(kinds, kind)
		end
	end
	table.sort(kinds)
	return kinds
end

-- Co má nepřítel udělat: "bite", "throw", "chase", "return" nebo "wander".
function EnemyService.Decide(data, distance, homeDistance, targetSafe, biteReady, throwReady)
	if homeDistance > data.LeashRange then
		return "return"
	end
	if not distance or distance > data.SightRange or targetSafe then
		return "wander"
	end
	if distance <= data.BiteRange then
		return biteReady and "bite" or "wait"
	end
	if throwReady and data.ThrowRange and distance >= data.ThrowRange[1] and distance <= data.ThrowRange[2] then
		return "throw"
	end
	return "chase"
end

local function getTargets()
	local result = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local data = PlayerData.Get(player)
		if root and humanoid and humanoid.Health > 0 and data and root.Position.Y < ROOF then
			table.insert(result, { Player = player, Root = root, Humanoid = humanoid, Level = data.Level, Character = character })
		end
	end
	return result
end

local function hurt(target, damage)
	-- TakeDamage respektuje ochranu po oživení.
	target.Humanoid:TakeDamage(damage)
	Remotes.Effect:FireClient(target.Player, "Hurt", { Position = target.Root.Position, Damage = damage })
end

local function throw(enemy, target)
	local data = enemy.Data
	local from = enemy.Position + Vector3.new(0, 3, 0)
	local distance = (target.Root.Position - from).Magnitude
	local duration = math.max(0.45, distance / data.ThrowSpeed)
	-- Míří kousek před běžícího hráče, změnou směru se dá uhnout.
	local aim = target.Root.Position + flat(target.Root.AssemblyLinearVelocity) * duration * 0.7
	local ground = MushroomSpawner.GroundAt(aim.X, aim.Z)
	local landing = ground or Vector3.new(aim.X, target.Root.Position.Y - 3, aim.Z)
	Remotes.Effect:FireAllClients("Throw", { Item = data.Loot, From = from, To = landing, Duration = duration })

	task.delay(duration, function()
		for _, other in ipairs(getTargets()) do
			local offset = other.Root.Position - landing
			if flat(offset).Magnitude <= data.ThrowHitRadius and math.abs(offset.Y) < 6 then
				hurt(other, data.ThrowDamage)
				break
			end
		end
		if ground then -- do vody žalud zapadne
			ForageService.Drop(data.Loot, landing)
		end
	end)
end

local function defeat(enemy)
	enemy.Dead = true
	local data = enemy.Data
	for player in pairs(enemy.Attackers) do
		if PlayerData.Get(player) then
			Economy.AddXP(player, data.XP)
			Economy.Emit(player, "Enemy", enemy.Kind, 1)
			Economy.Popup(player, data.Name .. " ran away! +" .. data.XP .. " XP", "good")
		end
	end
	for index = 1, math.random(data.LootCount[1], data.LootCount[2]) do
		local angle = index * 2.4
		local x, z = enemy.Position.X + math.cos(angle) * 2.5, enemy.Position.Z + math.sin(angle) * 2.5
		local ground = MushroomSpawner.GroundAt(x, z)
		if ground then
			ForageService.Drop(data.Loot, ground)
		end
	end
	enemy.Body:Destroy()
end

local function spawn(kind, position)
	local data = EnemyData[kind]
	local body = Instance.new("Part")
	body.Name = kind
	local scale = data.Scale or 1
	body.Size = Vector3.new(4, 5, 5) * scale -- o něco větší než model, aby šla snadno trefit
	body.CFrame = CFrame.new(position + Vector3.new(0, 2.5 * scale, 0))
	body.Anchored = true
	body.CanCollide = false
	body.CanTouch = false
	body.Transparency = 1
	body:SetAttribute("HP", data.HP)
	body:SetAttribute("MaxHP", data.HP)

	local enemy = {
		Kind = kind,
		Data = data,
		Body = body,
		Position = position,
		Home = position,
		Goal = position,
		Facing = Vector3.new(0, 0, -1),
		NextBite = 0,
		NextThrow = os.clock() + 1.5,
		NextWander = 0,
		Attackers = {},
	}

	local detector = Instance.new("ClickDetector")
	detector.MaxActivationDistance = CLICK_DISTANCE
	detector.Parent = body
	local lastClick = {}
	detector.MouseClick:Connect(function(player)
		local now = os.clock()
		local playerData = PlayerData.Get(player)
		if enemy.Dead or not playerData or now - (lastClick[player] or 0) < MIN_CLICK_INTERVAL then
			return
		end
		lastClick[player] = now
		local damage = Progression.ClickDamage(playerData.Upgrades)
		local crit = math.random() < Progression.CritChance
		if crit then
			damage *= Progression.CritMultiplier
		end
		local hp = body:GetAttribute("HP") - damage
		body:SetAttribute("HP", math.max(0, hp))
		enemy.Attackers[player] = true
		enemy.Provoked = player
		Remotes.Effect:FireAllClients("EnemyHit", { Kind = kind, Position = body.Position, Damage = damage, Crit = crit, By = player })
		if hp <= 0 then
			defeat(enemy)
		end
	end)

	CollectionService:AddTag(body, "Enemy")
	body.Parent = folder
	table.insert(enemies, enemy)
end

local function move(enemy, goal, speed)
	local offset = flat(goal - enemy.Position)
	if offset.Magnitude < 0.5 then
		return false
	end
	local step = math.min(offset.Magnitude, speed * TICK)
	local nextPosition = enemy.Position + offset.Unit * step
	local ground = MushroomSpawner.GroundAt(nextPosition.X, nextPosition.Z)
	-- Do vody a na příkré skály nejde.
	if not ground or math.abs(ground.Y - enemy.Position.Y) > 2.5 + step * 1.5 then
		return false
	end
	enemy.Position = ground
	enemy.Facing = offset.Unit
	return true
end

local function nearestTarget(enemy, targets)
	local best, bestDistance = nil, math.huge
	for _, target in ipairs(targets) do
		local allowed = target.Level >= enemy.Data.PeacefulBelow or enemy.Provoked == target.Player
		local distance = (target.Root.Position - enemy.Position).Magnitude
		if allowed and distance < bestDistance then
			best, bestDistance = target, distance
		end
	end
	return best, best and bestDistance
end

local function update(enemy, targets)
	local now = os.clock()
	local data = enemy.Data
	local target, distance = nearestTarget(enemy, targets)
	local safe = target ~= nil and EnemyService.IsSafe(target.Root.Position.X, target.Root.Position.Z)
	local homeDistance = flat(enemy.Position - enemy.Home).Magnitude
	if enemy.Returning and homeDistance > 10 then
		homeDistance = math.huge -- jakmile se otočí domů, dojde až tam
	end
	local action = EnemyService.Decide(data, distance, homeDistance, safe, now >= enemy.NextBite, now >= enemy.NextThrow)
	enemy.Returning = action == "return"

	if action == "return" then
		if not move(enemy, enemy.Home, data.ChaseSpeed) then
			enemy.Home = enemy.Position
		end
	elseif action == "wander" then
		if now >= enemy.NextWander then
			enemy.NextWander = now + math.random(2, 5)
			enemy.Goal = enemy.Home + Vector3.new(math.random(-18, 18), 0, math.random(-18, 18))
		end
		move(enemy, enemy.Goal, data.WanderSpeed)
	else
		local toTarget = flat(target.Root.Position - enemy.Position)
		if toTarget.Magnitude > 0.1 then
			enemy.Facing = toTarget.Unit
		end
		if action == "bite" then
			enemy.NextBite = now + data.BiteCooldown
			enemy.Body:SetAttribute("Bite", (enemy.Body:GetAttribute("Bite") or 0) + 1)
			hurt(target, data.BiteDamage)
			if data.Effect then
				AuraService.Give(target.Player, data.Effect)
			end
		elseif action == "throw" then
			enemy.NextThrow = now + data.ThrowCooldown
			enemy.Body:SetAttribute("Throw", (enemy.Body:GetAttribute("Throw") or 0) + 1)
			throw(enemy, target)
		elseif action == "chase" then
			move(enemy, target.Root.Position, data.ChaseSpeed)
		end
	end
	local at = enemy.Position + Vector3.new(0, 2.5 * (data.Scale or 1), 0)
	enemy.Body.CFrame = CFrame.lookAt(at, at + enemy.Facing)
end

local function trySpawn(targets)
	for _, target in ipairs(targets) do
		local origin = target.Root.Position
		local now = os.clock()
		local plan = Spawning.Zones[WorldMap.ZoneAt(origin.X, origin.Z).Id].Enemies
		if not plan or now < (nextFor[target.Player] or 0) then
			continue
		end
		local nearby = 0
		for _, enemy in ipairs(enemies) do
			if (enemy.Position - origin).Magnitude < DESPAWN_DISTANCE then
				nearby += 1
			end
		end
		if nearby < plan.PerPlayer and #enemies < MAX_TOTAL then
			for _ = 1, 8 do
				local angle = math.random() * math.pi * 2
				local distance = math.random(SPAWN_DISTANCE[1], SPAWN_DISTANCE[2])
				local x, z = origin.X + math.cos(angle) * distance, origin.Z + math.sin(angle) * distance
				local zone = WorldMap.GrowingAreaAt(x, z)
				local ground, normal = MushroomSpawner.GroundAt(x, z)
				if zone and #EnemyService.Kinds(zone.Id) > 0 and ground and normal.Y > 0.8 and not EnemyService.IsSafe(x, z) then
					local kinds = EnemyService.Kinds(zone.Id)
					spawn(kinds[math.random(#kinds)], ground)
					nextFor[target.Player] = now + plan.Every * (0.7 + math.random() * 0.6)
					break
				end
			end
		end
	end
end

function EnemyService.Run()
	folder = Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = workspace
	local nextSpawn = 0
	while true do
		task.wait(TICK)
		local targets = getTargets()
		if os.clock() >= nextSpawn then
			nextSpawn = os.clock() + CHECK_INTERVAL
			trySpawn(targets)
		end
		for index = #enemies, 1, -1 do
			local enemy = enemies[index]
			local near = false
			for _, target in ipairs(targets) do
				near = near or (target.Root.Position - enemy.Position).Magnitude < DESPAWN_DISTANCE
			end
			if enemy.Dead or not near then
				if not enemy.Dead then
					enemy.Body:Destroy()
				end
				table.remove(enemies, index)
			else
				update(enemy, targets)
			end
		end
	end
end

return EnemyService
