-- Nepřátelé. Server hýbe jen neviditelným tělem a rozhoduje o zásazích,
-- samotný model si vykresluje a plynule posouvá každý klient (Ui/Creatures).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Camps = require(Modules:WaitForChild("Camps"))
local Caves = require(Modules:WaitForChild("Caves"))
local DungeonBosses = require(Modules:WaitForChild("DungeonBosses"))
local Gear = require(Modules:WaitForChild("Gear"))
local EnemyData = require(Modules:WaitForChild("EnemyData"))
local Spawning = require(Modules:WaitForChild("Spawning"))
local Wonders = require(Modules:WaitForChild("Wonders"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local DungeonBoss = require(script.Parent:WaitForChild("DungeonBoss"))
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local ForageService = require(script.Parent:WaitForChild("ForageService"))
local MushroomSpawner = require(script.Parent:WaitForChild("MushroomSpawner"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Supplies = require(Modules:WaitForChild("Supplies"))

local EnemyService = {}

local TICK = 1 / 12
local CHECK_INTERVAL = 2
local MAX_TOTAL = 28
local SPAWN_DISTANCE = { 45, 75 }
local DESPAWN_DISTANCE = 150
local GANG_DISTANCE = 270 -- party lupičů se drží déle, chodí z místa na místo
local VILLAGE_SAFE = 40 -- kolik studů za vesnicí a kolem tábora je klid
local CAMP_SAFE = 55
local STAND_SAFE = 42
local ROOF = 600 -- výš už jsou jen vnitřky domů
local PUSH_SECONDS = 0.18
local STRIKE_SECONDS = 0.42 -- jak dlouho se nepřítel napřahuje, za tu dobu se dá uskočit

EnemyService.Fires = {} -- ohniště hráčů (CampService), blízko k nim se nepřátelé neodváží

local enemies = {}
local folder = nil
local guardians = {} -- [jeskyně] = žijící strážce
local guardianAt = {} -- [jeskyně] = kdy se vrátí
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
	for _, fire in ipairs(EnemyService.Fires) do
		if (fire.Position.X - x) ^ 2 + (fire.Position.Z - z) ^ 2 < Camps.Calm ^ 2 then
			return true
		end
	end
	local wonder = Wonders.At(WorldMap.ZoneAt(x, z).Id, x, z, 4)
	if wonder and Wonders.Kinds[wonder.Kind].Safe then
		return true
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
		local cave = root and Caves.At(root.Position)
		if root and humanoid and humanoid.Health > 0 and data and (cave or root.Position.Y < ROOF) then
			table.insert(result, { Cave = cave, Player = player, Root = root, Humanoid = humanoid, Level = data.Level, Character = character })
		end
	end
	return result
end

-- Země pod bodem: na mapě terén, v jeskyni její podlaha. margin = jak daleko od stěny.
local function groundFor(cave, x, z, margin)
	if cave then
		return Caves.Ground(cave, x, z, margin)
	end
	return MushroomSpawner.GroundAt(x, z)
end

local function hurt(target, damage)
	local dealt = CombatService.Hurt(target.Player, target.Humanoid, damage)
	if dealt > 0 then
		Remotes.Effect:FireClient(target.Player, "Hurt", { Position = target.Root.Position, Damage = dealt })
	end
	return dealt
end

-- Včelařský klobouk od Nettie zeslabí žihadla.
function EnemyService.Bite(data, owner)
	local veil = data.Stings and owner and Gear.Best(owner.Owned, "Bees")
	return data.BiteDamage / (veil and veil.Factor or 1)
end

local function throw(enemy, target)
	local data = enemy.Data
	local from = enemy.Position + Vector3.new(0, 3, 0)
	local distance = (target.Root.Position - from).Magnitude
	local duration = math.max(0.45, distance / data.ThrowSpeed)
	-- Míří kousek před běžícího hráče, změnou směru se dá uhnout.
	local aim = target.Root.Position + flat(target.Root.AssemblyLinearVelocity) * duration * 0.7
	local ground = groundFor(enemy.Cave, aim.X, aim.Z, 1)
	local landing = ground or Vector3.new(aim.X, target.Root.Position.Y - 3, aim.Z)
	Remotes.Effect:FireAllClients("Throw", { Item = data.Throws or data.Loot, From = from, To = landing, Duration = duration })

	task.delay(duration, function()
		for _, other in ipairs(getTargets()) do
			local offset = other.Root.Position - landing
			if flat(offset).Magnitude <= data.ThrowHitRadius and math.abs(offset.Y) < 6 then
				hurt(other, data.ThrowDamage)
				break
			end
		end
		if ground and data.Loot then -- do vody žalud zapadne
			ForageService.Drop(data.Loot, landing)
		end
	end)
end

-- "You have killed a Grumpy Boar."
function EnemyService.Killed(name)
	local article = name:match("^The ") and "" or name:match("^[AEIOU]") and "an " or "a "
	return "You have killed " .. article .. name .. "."
end

local function defeat(enemy)
	enemy.Dead = true
	enemy.Forget()
	local data = enemy.Data
	for player in pairs(enemy.Attackers) do
		if PlayerData.Get(player) then
			Economy.AddXP(player, data.XP)
			Economy.Emit(player, "Enemy", enemy.Kind, 1)
			Economy.Popup(player, EnemyService.Killed(data.Name) .. " +" .. data.XP .. " XP", "good")
			if data.Supply and math.random() < data.Supply[2] and Economy.AddSupply(player, data.Supply[1], 1) > 0 then
				Economy.Popup(player, "+1 " .. Supplies.List[data.Supply[1]].Name:lower(), "good")
			end
			if data.Guardian then
				local owner = PlayerData.Get(player)
				Economy.AddCoins(player, 120 + owner.Level * 45)
				EquipmentService.Give(player, Equipment.Roll({ Level = owner.Level, Luck = 3, Least = 3 }))
				Economy.Popup(player, "The way to the treasure is free!", "good")
			end
		end
	end
	if enemy.Gang then
		enemy.Gang.Beaten(enemy)
	end
	if enemy.Guards then
		guardians[enemy.Cave] = nil
		guardianAt[enemy.Cave] = os.clock() + Caves.List[enemy.Cave].Guardian.Again
	end
	for index = 1, data.Loot and math.random(data.LootCount[1], data.LootCount[2]) or 0 do
		local angle = index * 2.4
		local x, z = enemy.Position.X + math.cos(angle) * 2.5, enemy.Position.Z + math.sin(angle) * 2.5
		local ground = MushroomSpawner.GroundAt(x, z)
		if ground then
			ForageService.Drop(data.Loot, ground)
		end
	end
	enemy.Body:Destroy()
end

local function spawn(kind, position, cave)
	local data = EnemyData[kind]
	local body = Instance.new("Part")
	body.Name = kind
	local scale = data.Body or data.Scale or 1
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
		Cave = cave,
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

	enemy.Forget = CombatService.Add({
		Body = body,
		Radius = math.min(body.Size.X, body.Size.Z) / 2,
		Level = data.Level,
		Affect = not data.Guardian and function(effect, seconds)
			local key = effect == "Stun" and "StunUntil" or "SlowUntil"
			enemy[key] = math.max(enemy[key] or 0, os.clock() + seconds)
			body:SetAttribute(effect == "Stun" and "Stunned" or "Slowed", workspace:GetServerTimeNow() + seconds)
			if effect == "Stun" then
				enemy.Strike = nil
			end
		end or nil,
		Hit = function(player, damage, crit, info)
			if enemy.Dead then
				return 0
			end
			if enemy.Resting then
				damage = math.floor(damage * DungeonBosses.RestDamage + 0.5)
			end
			damage = math.min(damage, body:GetAttribute("HP"))
			local hp = body:GetAttribute("HP") - damage
			body:SetAttribute("HP", hp)
			enemy.Attackers[player] = true
			enemy.Provoked = player
			-- Rána nepřítele odhodí, strážce ustojí skoro všechno.
			local push = info.Push * (data.Guardian and 0.15 or 1)
			enemy.Pushed = { Direction = info.Direction, Speed = push / PUSH_SECONDS, Until = os.clock() + PUSH_SECONDS }
			Remotes.Effect:FireAllClients("EnemyHit", { Kind = kind, Body = body, Position = body.Position, Damage = damage, Crit = crit, By = player })
			if hp <= 0 then
				defeat(enemy)
			end
			return damage
		end,
	})

	CollectionService:AddTag(body, "Enemy")
	body.Parent = folder
	table.insert(enemies, enemy)
	return enemy
end

local function move(enemy, goal, speed)
	local offset = flat(goal - enemy.Position)
	if offset.Magnitude < 0.5 then
		return false
	end
	local step = math.min(offset.Magnitude, speed * TICK * (os.clock() < (enemy.SlowUntil or 0) and 0.45 or 1))
	local nextPosition = enemy.Position + offset.Unit * step
	local ground = groundFor(enemy.Cave, nextPosition.X, nextPosition.Z, 3 + (enemy.Data.Body or 1))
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
		local allowed = target.Cave == enemy.Cave and target.Level >= enemy.Data.PeacefulBelow or target.Cave == enemy.Cave and enemy.Provoked == target.Player
		local distance = (target.Root.Position - enemy.Position).Magnitude
		if allowed and distance < bestDistance then
			best, bestDistance = target, distance
		end
	end
	return best, best and bestDistance
end

-- Tělo se postaví tam, kde nepřítel právě je. Lift = o kolik je bosse při skoku nad zemí.
local function settle(enemy)
	local at = enemy.Position + Vector3.new(0, enemy.Body.Size.Y / 2 + (enemy.Lift or 0), 0)
	enemy.Body.CFrame = CFrame.lookAt(at, at + enemy.Facing)
end

local function update(enemy, targets)
	if enemy.Guards then
		settle(enemy) -- o tom, co dělá, rozhoduje DungeonBoss
		return
	end
	local now = os.clock()
	local data = enemy.Data
	local target, distance = nearestTarget(enemy, targets)
	local safe = target ~= nil and not enemy.Cave and EnemyService.IsSafe(target.Root.Position.X, target.Root.Position.Z)
	local homeDistance = flat(enemy.Position - enemy.Home).Magnitude
	if enemy.Returning and homeDistance > 10 then
		homeDistance = math.huge -- jakmile se otočí domů, dojde až tam
	end
	-- Napřažená rána dopadne jen na toho, kdo zůstal v dosahu.
	if enemy.Strike and now >= enemy.Strike.At then
		local victim = enemy.Strike.Target
		enemy.Strike = nil
		if victim.Root.Parent and victim.Humanoid.Health > 0 and (victim.Root.Position - enemy.Position).Magnitude < data.BiteRange * 1.25 and hurt(victim, EnemyService.Bite(data, PlayerData.Get(victim.Player))) > 0 then
			if data.Effect then
				AuraService.Give(victim.Player, data.Effect)
			end
			if enemy.Gang then
				enemy.Gang.Struck(enemy, victim)
			end
		end
	end
	local pushed = enemy.Pushed
	if pushed and now < pushed.Until then
		local facing = enemy.Facing
		move(enemy, enemy.Position + flat(pushed.Direction) * 20, pushed.Speed)
		enemy.Facing = facing
	end
	if enemy.Flee and not (pushed and now < pushed.Until) and now >= (enemy.StunUntil or 0) then
		-- S lupem utíká od všech pryč. Když narazí na skálu nebo vodu, zkusí to bokem.
		local away = target and flat(enemy.Position - target.Root.Position) or enemy.Facing
		away = away.Magnitude > 0.1 and away.Unit or Vector3.new(1, 0, 0)
		for _, turn in ipairs({ 0, 0.7, -0.7, 1.5, -1.5 }) do
			if move(enemy, enemy.Position + CFrame.Angles(0, turn, 0) * away * 20, data.ChaseSpeed * 1.08) then
				break
			end
		end
		settle(enemy)
		return
	end
	local action = EnemyService.Decide(data, distance, homeDistance, safe, now >= enemy.NextBite, now >= enemy.NextThrow)
	enemy.Returning = action == "return"

	if enemy.Strike or pushed and now < pushed.Until or now < (enemy.StunUntil or 0) then
		action = "wait"
	end
	if action == "return" then
		if not move(enemy, enemy.Home, data.ChaseSpeed) then
			enemy.Home = enemy.Position
		end
	elseif action == "wander" and enemy.Gang and enemy.Gang.Goal then
		local goal = enemy.Gang.Goal(enemy)
		if goal and not move(enemy, goal, data.WanderSpeed * ((goal - enemy.Position).Magnitude > 9 and 1.8 or 1)) and (goal - enemy.Position).Magnitude > 6 then
			enemy.Stuck = (enemy.Stuck or 0) + 1
		else
			enemy.Stuck = nil
		end
		enemy.Home = enemy.Position -- domov má tam, kam zrovna došel
	elseif action == "wander" then
		if now >= enemy.NextWander then
			enemy.NextWander = now + math.random(2, 5)
			enemy.Goal = enemy.Home + Vector3.new(math.random(-18, 18), 0, math.random(-18, 18))
		end
		move(enemy, enemy.Goal, data.WanderSpeed)
	elseif target then
		local toTarget = flat(target.Root.Position - enemy.Position)
		if toTarget.Magnitude > 0.1 then
			enemy.Facing = toTarget.Unit
		end
		if action == "bite" then
			enemy.NextBite = now + data.BiteCooldown
			enemy.Body:SetAttribute("Bite", (enemy.Body:GetAttribute("Bite") or 0) + 1)
			enemy.Strike = { Target = target, At = now + STRIKE_SECONDS }
		elseif action == "throw" then
			enemy.NextThrow = now + data.ThrowCooldown
			enemy.Body:SetAttribute("Throw", (enemy.Body:GetAttribute("Throw") or 0) + 1)
			throw(enemy, target)
		elseif action == "chase" then
			-- Lučištník si drží odstup, ostatní jdou až k hráči.
			if not (data.Keeps and distance < data.Keeps) then
				move(enemy, target.Root.Position, data.ChaseSpeed)
			elseif distance < data.Keeps * 0.55 then
				local facing = enemy.Facing
				move(enemy, enemy.Position - facing * 12, data.ChaseSpeed * 0.8)
				enemy.Facing = facing
			end
		end
	end
	settle(enemy)
end

function EnemyService.GuardianAlive(cave)
	return guardians[cave] ~= nil
end

-- Pavouci vyskakující z kokonu.
function EnemyService.Ambush(cave, kind, position)
	for _, side in ipairs({ -1, 1 }) do
		local ground = Caves.Ground(cave, position.X + side * 4, position.Z + 4) or Caves.Ground(cave, position.X, position.Z, 0)
		if ground then
			spawn(kind, ground, cave)
		end
	end
end

-- Hráč rozbil baráček: jeho obyvatelé vylezou a jdou rovnou po něm. Vrací, kolik jich bylo.
function EnemyService.Swarm(player, kind, position, count)
	local came = 0
	for index = 1, folder and count or 0 do
		local angle = index / count * math.pi * 2 + math.random()
		local ground = MushroomSpawner.GroundAt(position.X + math.cos(angle) * 4, position.Z + math.sin(angle) * 4)
		if ground and #enemies < MAX_TOTAL + 8 then
			spawn(kind, ground).Provoked = player
			came += 1
		end
	end
	return came
end

-- Parta lupičů. spots = kde kdo stojí, gang = { Goal(člen), Struck(člen, oběť), Beaten(člen), Members }, o všem ostatním rozhoduje BanditService.
function EnemyService.Gang(kinds, spots, gang, player)
	gang.Members = {}
	for index, kind in ipairs(kinds) do
		local ground = folder and MushroomSpawner.GroundAt(spots[index].X, spots[index].Z)
		if ground and #enemies < MAX_TOTAL + 14 then
			local enemy = spawn(kind, ground)
			enemy.Gang, enemy.Rank, enemy.Provoked = gang, index, player
			table.insert(gang.Members, enemy)
		end
	end
	return gang
end

-- Nepřítel zmizí bez boje.
function EnemyService.Dismiss(enemy)
	if not enemy.Dead then
		enemy.Dead = true
		enemy.Forget()
		enemy.Body:Destroy()
	end
end

-- V jeskyni se objevují v síních kousek od hráče a u truhly stojí strážce.
local function spawnInCave(target, now)
	local id = target.Cave
	local cave, origin = Caves.List[id], target.Root.Position
	if not guardians[id] and now >= (guardianAt[id] or 0) then
		guardians[id] = spawn(cave.Guardian.Kind, Caves.Hall(id, cave.Guardian.Hall), id)
		guardians[id].Guards = true
		task.spawn(DungeonBoss.Run, guardians[id], {
			Targets = getTargets,
			Hurt = hurt,
			Slow = function(victim, seconds)
				victim.Player:SetAttribute("Webbed", workspace:GetServerTimeNow() + seconds)
			end,
			Summon = function(kind, position)
				spawn(kind, position, id)
			end,
		})
	end
	if now < (nextFor[target.Player] or 0) then
		return
	end
	local nearby = 0
	for _, enemy in ipairs(enemies) do
		nearby += enemy.Cave == id and not enemy.Guards and (enemy.Position - origin).Magnitude < 90 and 1 or 0
	end
	if nearby >= cave.PerPlayer or #enemies >= MAX_TOTAL + 8 then
		return
	end
	for _ = 1, 12 do
		local angle, distance = math.random() * math.pi * 2, 26 + math.random() * 34
		local ground = Caves.Ground(id, origin.X + math.cos(angle) * distance, origin.Z + math.sin(angle) * distance, 6)
		-- Hned u vchodu je klid.
		if ground and (ground - Caves.Inside(id).Position).Magnitude > 34 then
			spawn(cave.Kinds[math.random(#cave.Kinds)], ground, id)
			nextFor[target.Player] = now + cave.Every * (0.7 + math.random() * 0.6)
			return
		end
	end
end

local function trySpawn(targets)
	for _, target in ipairs(targets) do
		local origin = target.Root.Position
		local now = os.clock()
		if target.Cave then
			spawnInCave(target, now)
			continue
		end
		local plan = Spawning.Zones[WorldMap.ZoneAt(origin.X, origin.Z).Id].Enemies
		if not plan or now < (nextFor[target.Player] or 0) then
			continue
		end
		local nearby = 0
		for _, enemy in ipairs(enemies) do
			if not enemy.Gang and (enemy.Position - origin).Magnitude < DESPAWN_DISTANCE then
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
				near = near or enemy.Guards and target.Cave == enemy.Cave or (target.Root.Position - enemy.Position).Magnitude < (enemy.Gang and GANG_DISTANCE or DESPAWN_DISTANCE)
			end
			if enemy.Dead or not near then
				if not enemy.Dead then
					enemy.Forget()
					if enemy.Guards then
						guardians[enemy.Cave] = nil
					end
					enemy.Dead = true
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
