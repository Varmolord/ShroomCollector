-- Lupiči a pašeráci v Mushroom Kingdomu. Party chodí po cestách z místa na místo, občas si na hráče počkají u cesty
-- a hlídají své tábory. Kdo dostane ránu, může přijít o pár mincí nebo věcí. Zloděj s lupem utíká:
-- když ho hráč dostihne, má všechno zpátky, jinak si to vyzvedne z lupu v táboře.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Bandits = require(Modules:WaitForChild("Bandits"))
local Items = require(Modules:WaitForChild("Items"))
local Places = require(Modules:WaitForChild("Places"))
local Wonders = require(Modules:WaitForChild("Wonders"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local EnemyService = require(script.Parent:WaitForChild("EnemyService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local BanditService = {}

local gangs, camps = {}, {}
local stash = setmetatable({}, { __mode = "k" }) -- [hráč] = co mu odnesli do tábora
local robbedAt = setmetatable({}, { __mode = "k" })
local nextGang, nextAmbush = 0, setmetatable({}, { __mode = "k" })
local roads = nil

local function between(range)
	return range[1] + math.random() * (range[2] - range[1])
end

local function say(enemy, kind)
	local list = Bandits.Shouts[kind]
	enemy.Body:SetAttribute("Say", list[math.random(#list)] .. string.rep(" ", math.random(0, 3))) -- mezery, aby se změnil i stejný text
end

---------------------------------------------------------------- krádež
-- Co zloděj sebral jednomu hráči: { Coins, Items = { { Id, Count, Value } } }. Vrací nil, když není co.
function BanditService.Rob(player, steals)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	if steals == "Items" then
		local choice = {}
		for id, entry in pairs(data.Inventory) do
			local item = Items.Get(id)
			if item and not item.Lost and not item.Stolen and entry.Count > 0 then
				table.insert(choice, id)
			end
		end
		table.sort(choice)
		if #choice > 0 then
			local id = choice[math.random(#choice)]
			local count = Bandits.Pieces(data.Inventory[id].Count)
			local value = Economy.Take(player, id, count)
			Economy.Popup(player, "The smuggler took " .. count .. "x " .. Items.Get(id).Name:lower() .. "! Catch him!", "warn")
			return { Coins = 0, Items = { { Id = id, Count = count, Value = value } } }
		end
	end
	local coins = Bandits.Coins(data.Coins, data.Level)
	if coins < 1 then
		return nil
	end
	data.Coins -= coins
	Economy.MarkDirty(player)
	Economy.Popup(player, "The bandit stole " .. coins .. " coins! Catch him!", "warn")
	return { Coins = coins, Items = {} }
end

-- Vrátí hráči ukradené věci.
function BanditService.GiveBack(player, purse, text)
	local data = PlayerData.Get(player)
	if not data or not purse then
		return false
	end
	data.Coins += purse.Coins
	for _, item in ipairs(purse.Items) do
		Economy.Put(player, item.Id, item.Count, item.Value, true)
	end
	Economy.MarkDirty(player)
	Economy.Popup(player, text, "good")
	return true
end

local function keep(player, purse)
	local mine = stash[player] or { Coins = 0, Items = {} }
	mine.Coins += purse.Coins
	for _, item in ipairs(purse.Items) do
		table.insert(mine.Items, item)
	end
	stash[player] = mine
end

-- Hráč se hrabe v lupu v táboře. Vrací true, když tam měl něco svého.
function BanditService.Recover(player)
	local mine = stash[player]
	stash[player] = nil
	return BanditService.GiveBack(player, mine, "You found everything they stole from you!")
end

local function struck(enemy, victim)
	local player, now = victim.Player, os.clock()
	if not enemy.Data.Steals or enemy.Purse or player:GetAttribute("Blocking") or now < (robbedAt[player] or 0) then
		return
	end
	local purse = BanditService.Rob(player, enemy.Data.Steals)
	if purse then
		robbedAt[player] = now + Bandits.StealAgain
		enemy.Purse, enemy.Owner, enemy.Flee = purse, player, true
		say(enemy, "Steal")
		enemy.Body:SetAttribute("Loot", true)
		task.delay(Bandits.FleeSeconds, function()
			if not enemy.Dead and PlayerData.Get(player) then
				keep(player, purse)
				Economy.Popup(player, "The thief got away. Search the loot in a bandit camp to get your things back", "warn")
				enemy.Purse = nil
				EnemyService.Dismiss(enemy)
			end
		end)
	end
end

local function beaten(enemy)
	enemy.Gang.Beat = true
	if enemy.Purse then
		BanditService.GiveBack(enemy.Owner, enemy.Purse, "You got your things back!")
		enemy.Purse = nil
	end
end

---------------------------------------------------------------- pochod po cestách
local function living(gang)
	for index = #gang.Members, 1, -1 do
		local enemy = gang.Members[index]
		if enemy.Dead then
			-- Zmizel z dohledu i s lupem: hráč ho najde v táboře.
			if enemy.Purse and PlayerData.Get(enemy.Owner) then
				keep(enemy.Owner, enemy.Purse)
				enemy.Purse = nil
			end
			table.remove(gang.Members, index)
		end
	end
	return #gang.Members
end

local function roadPoints()
	if not roads then
		roads = {}
		for _, points in ipairs(WorldMap.Roads) do
			for _, point in ipairs(points) do
				if WorldMap.ZoneAt(point.X, point.Z).Id == Bandits.Zone and not EnemyService.IsSafe(point.X, point.Z) then
					table.insert(roads, point)
				end
			end
		end
	end
	return roads
end

-- Trasa po cestách kraje odněkud někam. Končí před tunelem i před bezpečným místem.
function BanditService.Route(from)
	local list = roadPoints()
	local goal = list[math.random(#list)]
	local route = {}
	for _, point in ipairs(WorldMap.FindRoute(from.X, from.Z, goal.X, goal.Z) or {}) do
		if WorldMap.ZoneAt(point.X, point.Z).Id ~= Bandits.Zone or EnemyService.IsSafe(point.X, point.Z) then
			break
		end
		table.insert(route, Vector3.new(point.X, 0, point.Z))
	end
	return route
end

local function walkers(from)
	local gang = { Route = BanditService.Route(from), At = 1, Struck = struck, Beaten = beaten }
	function gang.Goal(enemy)
		local leader = gang.Members[1]
		if not leader then
			return nil
		end
		local at = gang.Route[gang.At]
		if not at then
			gang.Route, gang.At = BanditService.Route(leader.Position), 1
			return nil
		end
		if enemy == leader then
			local offset = Vector3.new(at.X - enemy.Position.X, 0, at.Z - enemy.Position.Z)
			if offset.Magnitude < 7 or (enemy.Stuck or 0) > 30 then
				gang.At += 1
				enemy.Stuck = nil
			end
			return Vector3.new(at.X, enemy.Position.Y, at.Z)
		end
		local side, back = Bandits.Place(table.find(gang.Members, enemy) or 2)
		local front = leader.Facing
		return leader.Position + Vector3.new(-front.Z, 0, front.X) * side - front * back
	end
	return gang
end

local function spots(x, z, count)
	local list = {}
	for index = 1, count do
		local side, back = Bandits.Place(index)
		list[index] = { X = x + side, Z = z + back }
	end
	return list
end

local function startPatrol(origin, level)
	local choice = {}
	for _, point in ipairs(roadPoints()) do
		local distance = math.sqrt((point.X - origin.X) ^ 2 + (point.Z - origin.Z) ^ 2)
		if distance > Bandits.Near[1] and distance < Bandits.Near[2] then
			table.insert(choice, point)
		end
	end
	if #choice == 0 then
		return false
	end
	local start = choice[math.random(#choice)]
	local kinds = Bandits.Gang(level)
	local gang = EnemyService.Gang(kinds, spots(start.X, start.Z, #kinds), walkers(start))
	table.insert(gangs, gang)
	return true
end

-- Přepadení: vyskočí u cesty před hráčem a jdou rovnou po něm.
local function ambush(player, root, level)
	local ahead = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
	if ahead.Magnitude < 6 then
		return false -- kdo stojí nebo sbírá, toho nechají
	end
	local at = root.Position + ahead.Unit * between(Bandits.Ambush.Distance)
	if EnemyService.IsSafe(at.X, at.Z) or WorldMap.ZoneAt(at.X, at.Z).Id ~= Bandits.Zone then
		return false
	end
	local kinds = Bandits.Gang(level)
	local side = Vector3.new(-ahead.Unit.Z, 0, ahead.Unit.X)
	local list = {}
	for index in ipairs(kinds) do
		local where = at + side * (index % 2 == 0 and 11 or -11) + ahead.Unit * index * 2
		list[index] = { X = where.X, Z = where.Z }
	end
	local gang = EnemyService.Gang(kinds, list, walkers(at), player)
	table.insert(gangs, gang)
	if gang.Members[1] then
		say(gang.Members[1], "Ambush")
		Economy.Popup(player, "Ambush! The bandits want your things", "warn")
	end
	return true
end

local function guardCamp(spot)
	local gang = { Struck = struck, Beaten = beaten }
	local list = {}
	for index = 1, 3 do
		local angle = index * 2.1
		list[index] = { X = spot.X + math.cos(angle) * 9, Z = spot.Z + math.sin(angle) * 9 }
	end
	return EnemyService.Gang({ "Smuggler", "Bandit", "BanditArcher" }, list, gang)
end

local function step(now)
	local targets = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local data = PlayerData.Get(player)
		if root and data and root.Position.Y < 600 and WorldMap.ZoneAt(root.Position.X, root.Position.Z).Id == Bandits.Zone then
			table.insert(targets, { Player = player, Root = root, Level = data.Level })
		end
	end
	for index = #gangs, 1, -1 do
		if living(gangs[index]) == 0 then
			table.remove(gangs, index)
		elseif math.random() < 0.03 then
			say(gangs[index].Members[math.random(#gangs[index].Members)], "Walk")
		end
	end
	for _, target in ipairs(targets) do
		local position = target.Root.Position
		if #gangs < Bandits.Most and now >= nextGang then
			local close = 0
			for _, gang in ipairs(gangs) do
				close += (gang.Members[1].Position - position).Magnitude < Bandits.Forget and 1 or 0
			end
			if close == 0 and startPatrol(position, target.Level) then
				nextGang = now + between(Bandits.Every)
			end
		end
		nextAmbush[target.Player] = nextAmbush[target.Player] or now + between(Bandits.Ambush.Every) * 0.4
		if now >= nextAmbush[target.Player] and #gangs < Bandits.Most and WorldMap.Path(position.X, position.Z) < 24 and not EnemyService.IsSafe(position.X, position.Z) then
			if math.random() > Bandits.Ambush.Chance or ambush(target.Player, target.Root, target.Level) then
				nextAmbush[target.Player] = now + between(Bandits.Ambush.Every)
			end
		end
	end
	for _, spot in ipairs(Wonders.In(Bandits.Zone)) do
		if spot.Kind == "BanditCamp" then
			local camp = camps[spot.Id] or { Again = 0 }
			camps[spot.Id] = camp
			if camp.Gang and living(camp.Gang) == 0 then
				camp.Again = now + (camp.Gang.Beat and Bandits.CampAgain or 2)
				camp.Gang = nil
			end
			for _, target in ipairs(targets) do
				if not camp.Gang and now >= camp.Again and (target.Root.Position - Vector3.new(spot.X, spot.Height, spot.Z)).Magnitude < 110 then
					camp.Gang = guardCamp(spot)
				end
			end
		end
	end
end

function BanditService.Run()
	if not Places.Has(Bandits.Zone) then
		return
	end
	while true do
		task.wait(1)
		step(os.clock())
	end
end

return BanditService
