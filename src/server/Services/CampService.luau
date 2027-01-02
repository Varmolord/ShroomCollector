-- Tábořiště hráčů: stavění, oheň, který po půl hodině dohoří, posezení, přísady položené kolem ohně pro všechny okolo, kotlík na jedno vaření,
-- a spánek ve spacáku, který jde rozložit kdekoli, i s okrádáním spáčů.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local CampModels = require(Modules:WaitForChild("CampModels"))
local Camps = require(Modules:WaitForChild("Camps"))
local Items = require(Modules:WaitForChild("Items"))
local Materials = require(Modules:WaitForChild("Materials"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local CraftService = require(script.Parent:WaitForChild("CraftService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local EnemyService = require(script.Parent:WaitForChild("EnemyService"))
local GearService = require(script.Parent:WaitForChild("GearService"))
local MushroomSpawner = require(script.Parent:WaitForChild("MushroomSpawner"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local CampService = {}

local folder = nil
local fires = {} -- { Id, Owner, Position, Ends, Folder, Core, Pieces = { [druh] = { polohy } }, Boosts = { [id] = konec }, Pot }
local sleepers = {} -- [hráč] = { Model, At, From, Prompt, Rested }
local robbedAt = setmetatable({}, { __mode = "k" })
local givenAt = setmetatable({}, { __mode = "k" })
local stays = setmetatable({}, { __mode = "k" }) -- [hráč] = { Fire, Since }: u kterého ohně je a odkdy
local grateful = setmetatable({}, { __mode = "k" }) -- [hráč] = { [přísada] = { Player, Thanked } }: komu může poděkovat

CampService.Fires = fires
GearService.Fires, EnemyService.Fires, CombatService.Fires = fires, fires, fires -- u ohně je teplo a nepřátelé se mu vyhýbají

local function isHerb(id)
	return Materials.List[id] ~= nil and Materials.List[id].Herb ~= nil
end

local function bodyOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil
end

-- Vezme hráči, co stavba nebo přísada stojí. Vrací false, když to nemá.
-- first = bylina, kterou si hráč vybral, ta se vezme jako první.
function CampService.Pay(player, item, first)
	local data = PlayerData.Get(player)
	if not Camps.Has(item, data, isHerb) then
		return false
	end
	if item.Supply then
		if not item.Keep then
			Economy.AddSupply(player, item.Supply, -1)
		end
	elseif item.Any then
		-- Byliny se berou od nejlevnějších.
		local herbs, left = {}, item.Count
		for id in pairs(data.Inventory) do
			if isHerb(id) then
				table.insert(herbs, id)
			end
		end
		table.sort(herbs, function(a, b)
			if (a == first) ~= (b == first) then
				return a == first
			end
			return Materials.List[a].Value < Materials.List[b].Value
		end)
		for _, id in ipairs(herbs) do
			local count = math.min(left, data.Inventory[id].Count)
			if count > 0 then
				Economy.Take(player, id, count)
				left -= count
			end
		end
	else
		for _, need in ipairs(item.Needs) do
			Economy.Take(player, need[1], need[2])
		end
	end
	Economy.MarkDirty(player)
	return true
end

local function prompt(parent, action, object, hold, reach)
	local item = Instance.new("ProximityPrompt")
	item.ActionText, item.ObjectText, item.HoldDuration, item.MaxActivationDistance, item.RequiresLineOfSight = action, object, hold or 0.2, reach or 9, false
	item.Parent = parent
	return item
end

local function anchor(parent, name, at, size)
	local item = Instance.new("Part")
	item.Name, item.Size, item.CFrame, item.Transparency = name, size or Vector3.new(1, 1, 1), at, 1
	item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch = true, false, false, false
	item.Parent = parent
	return item
end

---------------------------------------------------------------- posezení
local function addSeat(fire, at)
	local seat = Instance.new("Seat")
	seat.Name, seat.Size, seat.CFrame, seat.Transparency = "CampSeat", Vector3.new(2, 0.4, 2), at, 1
	-- Bez dotyku si na sedadlo nikdo nesedne omylem, jen přes nabídku u ohně.
	seat.Anchored, seat.CanCollide, seat.CanQuery, seat.CanTouch = true, false, false, false
	seat:SetAttribute("Camp", fire.Id)
	seat.Parent = fire.Folder
	table.insert(fire.Seats, seat)
end

function CampService.Sit(player, fire)
	local root, humanoid = bodyOf(player)
	if not root or humanoid.SeatPart or sleepers[player] then
		return false
	end
	if CombatService.InFight(player, Camps.Rest.Calm) then
		Economy.Popup(player, "You can't rest in the middle of a fight", "warn")
		return false
	end
	local best, bestDistance = nil, math.huge
	for _, seat in ipairs(fire.Seats) do
		local distance = (seat.Position - root.Position).Magnitude
		if not seat.Occupant and distance < bestDistance then
			best, bestDistance = seat, distance
		end
	end
	if not best then
		Economy.Popup(player, "The benches are full", "warn")
		return false
	end
	best:Sit(humanoid)
	return true
end

---------------------------------------------------------------- spánek
local function getUp(player, sleep)
	sleepers[player] = nil
	sleep.Model:Destroy() -- spacák si hráč zase sbalí
	player:SetAttribute("Sleeping", nil)
	player:SetAttribute("SleepUntil", nil)
end

function CampService.Wake(player)
	local sleep = sleepers[player]
	if not sleep then
		return false
	end
	getUp(player, sleep)
	local root = bodyOf(player)
	if root then
		root.Anchored = false
		player.Character:PivotTo(sleep.At * CFrame.new(0, 3.2, 0))
	end
	return true
end

-- Hráč chce vstát. Chvíli to nejde.
function CampService.GetUp(player)
	local sleep = sleepers[player]
	return sleep ~= nil and os.clock() - sleep.From >= Camps.Sleep.Least and CampService.Wake(player)
end

function CampService.Steal(thief, victim)
	local sleep, data = sleepers[victim], PlayerData.Get(victim)
	local root = bodyOf(thief)
	if thief == victim or not sleep or not data or not PlayerData.Get(thief) or not root or sleepers[thief] then
		return false
	end
	if (root.Position - sleep.At.Position).Magnitude > 14 or os.clock() - sleep.From < Camps.Sleep.Safe then
		return false
	elseif os.clock() - (robbedAt[victim] or -math.huge) < Camps.Sleep.StealAgain then
		Economy.Popup(thief, "Somebody already emptied these pockets", "info")
		return false
	end
	local loot = Camps.Loot(data.Inventory, function(id)
		local item = Items.Get(id)
		return item ~= nil and not item.Lost and not item.Stolen
	end)
	local taken = {}
	for _, piece in ipairs(loot) do
		local value = Economy.Take(victim, piece.Id, piece.Count)
		if Economy.Put(thief, piece.Id, piece.Count, value, false, { Player = piece.Count }) then
			table.insert(taken, piece.Count .. "x " .. Items.Get(piece.Id).Name:lower())
		else
			Economy.Put(victim, piece.Id, piece.Count, value, true) -- zloděj má plný batoh
		end
	end
	if #taken == 0 then
		Economy.Popup(thief, #loot == 0 and "The pockets are empty" or "Your backpack is full", "info")
		return false
	end
	robbedAt[victim] = os.clock()
	Economy.Popup(thief, "You sneaked away with " .. table.concat(taken, ", "), "good")
	CampService.Wake(victim)
	Economy.Popup(victim, (thief.DisplayName or thief.Name) .. " robbed you while you were asleep! You lost " .. table.concat(taken, ", "), "warn")
	Remotes.Effect:FireClient(victim, "Robbed", {})
	return true
end

function CampService.LieDown(player, at)
	local root, humanoid = bodyOf(player)
	if not root or sleepers[player] then
		return false
	end
	if humanoid.SeatPart then
		humanoid.Sit = false
	end
	local model = CampModels.Place(CampModels.Create("Mat"), at)
	model.Parent = folder
	root.Anchored = true
	-- Leží na zádech s hlavou na polštáři.
	player.Character:PivotTo(at * CFrame.new(0, 1, 0.4) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.pi / 2, 0, 0))
	local rob = prompt(anchor(model, "Core", at * CFrame.new(0, 1.4, 0)), "Rob", player.DisplayName or player.Name, Camps.Sleep.Hold, 8)
	rob:SetAttribute("Victim", player.UserId)
	CollectionService:AddTag(rob, "RobPrompt")
	rob.Triggered:Connect(function(thief)
		CampService.Steal(thief, player)
	end)
	sleepers[player] = { Model = model, At = at, From = os.clock(), Prompt = rob }
	player:SetAttribute("SleepUntil", workspace:GetServerTimeNow() + Camps.Sleep.Least)
	player:SetAttribute("Sleeping", workspace:GetServerTimeNow())
	return true
end

---------------------------------------------------------------- stavění
local function light(core, fire)
	local flame = Instance.new("Fire")
	flame.Name, flame.Size, flame.Heat, flame.Parent = "Fire", 6, 9, core
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Parent = Color3.fromRGB(255, 160, 80), 32, 1.8, core
	core:SetAttribute("Ends", fire.Ends)
end

local function publish(fire)
	local list = {}
	for id, ends in pairs(fire.Boosts) do
		table.insert(list, id .. "," .. math.floor(ends))
	end
	table.sort(list)
	fire.Core:SetAttribute("Boosts", table.concat(list, ";"))
	fire.Core:SetAttribute("Ends", fire.Ends)
end

function CampService.Extinguish(fire, text)
	local index = table.find(fires, fire)
	if not index then
		return
	end
	table.remove(fires, index)
	for _, seat in ipairs(fire.Seats) do
		if seat.Occupant then
			seat.Occupant.Sit = false
		end
	end
	fire.Folder:Destroy()
	if text and PlayerData.Get(fire.Owner) then
		Economy.Popup(fire.Owner, text, "info")
	end
end

local Place = {}

function Place.Campfire(player, at)
	for _, old in ipairs(table.clone(fires)) do
		if old.Owner == player then
			CampService.Extinguish(old, "Your old campfire went out")
		end
	end
	local fire = { Id = HttpService:GenerateGUID(false), Owner = player, Position = at.Position, Ends = workspace:GetServerTimeNow() + Camps.Seconds, Folder = Instance.new("Folder"), Pieces = {}, Seats = {}, Boosts = {}, Offers = {}, Givers = {} }
	fire.Folder.Name = "Camp"
	CampModels.Place(CampModels.Create("Campfire"), at).Parent = fire.Folder
	fire.Core = anchor(fire.Folder, "Core", at * CFrame.new(0, 1.6, 0))
	fire.Core:SetAttribute("Camp", fire.Id)
	fire.Core:SetAttribute("Owner", player.DisplayName or player.Name)
	light(fire.Core, fire)
	fire.Prompt = prompt(fire.Core, "Sit down", Camps.Get("Bench").Name, 0.2, 11)
	fire.Prompt.Enabled = false -- bez lavičky se u ohně jen stojí
	fire.Prompt.Triggered:Connect(function(who)
		CampService.Sit(who, fire)
	end)
	fire.Folder.Parent = folder
	table.insert(fires, fire)
	CollectionService:AddTag(fire.Core, "Campfire")
end

function Place.Pot(player, _, fire)
	local model = CampModels.Place(CampModels.Create("Pot"), CFrame.new(fire.Position))
	model.Parent = fire.Folder
	local item = prompt(anchor(model, "Cook", CFrame.new(fire.Position + Vector3.new(0, 5, 0))), "Cook", "Pot, one meal", 0.2, 11)
	item.KeyboardKeyCode, item.GamepadKeyCode, item.Exclusivity = Enum.KeyCode.H, Enum.KeyCode.ButtonB, Enum.ProximityPromptExclusivity.AlwaysShow
	fire.Pot = { Model = model, Prompt = item, Position = fire.Position }
	item.Triggered:Connect(function(who)
		Remotes.Effect:FireClient(who, "OpenKitchen", { X = fire.Position.X, Z = fire.Position.Z })
	end)
end

function Place.Bench(_, at, fire)
	CampModels.Place(CampModels.Create("Bench"), at).Parent = fire.Folder
	-- Ať je lavička otočená jakkoli, sedí se čelem k ohni.
	local front = at.LookVector:Dot(fire.Position - at.Position) >= 0 and at or at * CFrame.Angles(0, math.pi, 0)
	for _, side in ipairs({ -1.4, 1.4 }) do
		addSeat(fire, front * CFrame.new(side, 1.75, 0))
	end
	fire.Prompt.Enabled = true
end

-- Přísada položená do kruhu kolem ohně. Leží tam a doutná, dokud její bonus trvá.
local function offer(player, at, fire, boost)
	local now = workspace:GetServerTimeNow()
	local ends = now + (boost.Fuel or Camps.BoostSeconds)
	if boost.Fuel then
		fire.Ends = math.min(now + Camps.Seconds, fire.Ends + boost.Fuel)
	else
		fire.Boosts[boost.Id] = ends
		fire.Givers[boost.Id] = { Player = player, Thanked = {} }
		-- Oheň musí vydržet aspoň tak dlouho, jak hoří přísada, aby o ni nikdo nepřišel.
		fire.Ends = math.max(fire.Ends, ends)
	end
	local model = CampModels.Place(CampModels.Create(boost.Id), at)
	local flame = Instance.new("Fire")
	flame.Size, flame.Heat, flame.Color, flame.SecondaryColor = 2, 3, boost.Color, Color3.fromRGB(255, 204, 84)
	flame.Parent = model.PrimaryPart
	model.Parent = fire.Folder
	table.insert(fire.Offers, { Id = boost.Id, Model = model, At = at.Position, Ends = ends })
	publish(fire)
	Remotes.Effect:FireAllClients("FireFed", { Position = at.Position, Color = boost.Color })
	for _, other in ipairs(Players:GetPlayers()) do
		local body = bodyOf(other)
		if body and (body.Position - fire.Position).Magnitude < Camps.BoostReach then
			givenAt[other] = nil
			Economy.Popup(other, (other == player and "You" or player.DisplayName or player.Name) .. " put by the fire: " .. boost.Name:lower(), "good")
		end
	end
end

-- Přísada dohořela.
local function burnOut(fire, item)
	item.Model:Destroy()
	table.remove(fire.Offers, table.find(fire.Offers, item))
	local places = fire.Pieces[item.Id]
	for index, place in ipairs(places or {}) do
		if (place - item.At).Magnitude < 0.1 then
			table.remove(places, index)
			break
		end
	end
	fire.Core:SetAttribute(item.Id, places and #places > 0 and #places or nil)
end

-- info = { Id, X, Z, Yaw, Item }. Item = kterou bylinu hráč drží. Výšku a sklon si server zjistí sám.
function CampService.Build(player, info)
	local root = bodyOf(player)
	local item = type(info) == "table" and type(info.Id) == "string" and Camps.Piece(info.Id)
	if not root or not item or type(info.X) ~= "number" or type(info.Z) ~= "number" or info.X ~= info.X or info.Z ~= info.Z or math.abs(info.X) > 20000 or math.abs(info.Z) > 20000 or sleepers[player] then
		return false
	end
	local yaw = type(info.Yaw) == "number" and info.Yaw == info.Yaw and math.clamp(info.Yaw, -10, 10) or 0
	local ground, normal = MushroomSpawner.GroundAt(info.X, info.Z)
	local problem, fire = "You can't build here", nil
	if ground then
		problem, fire = Camps.Problem(item.Id, ground, normal, root.Position, fires)
	end
	if not problem and EnemyService.IsSafe(info.X, info.Z) and item.Id == "Campfire" then
		problem = "You are safe here already. Build it out in the wild"
	elseif not problem and CombatService.InFight(player, Camps.Rest.Calm) then
		problem = "Not in the middle of a fight"
	elseif not problem and Camps.Blocked(item.Id, ground) then
		problem = "Something is in the way"
	elseif not problem and item.Id == "Campfire" and #fires >= Camps.Most then
		problem = "There are too many campfires in this world already"
	end
	if not problem and item.Fuel and fire.Ends - workspace:GetServerTimeNow() > Camps.Seconds - 60 then
		problem = "The fire is already as big as it gets"
	end
	if problem then
		Economy.Popup(player, problem, "warn")
		return false
	elseif not CampService.Pay(player, item, info.Item) then
		Economy.Popup(player, "You don't have everything you need for this", "warn")
		return false
	end
	local at = CFrame.new(ground) * CFrame.Angles(0, yaw, 0)
	if item.Anywhere then
		return CampService.LieDown(player, at)
	elseif item.Boost then
		offer(player, at, fire, item)
	else
		Place[item.Id](player, at, fire)
	end
	fire = fire or fires[#fires]
	if item.Id ~= "Campfire" then
		fire.Pieces[item.Id] = fire.Pieces[item.Id] or {}
		table.insert(fire.Pieces[item.Id], ground)
		fire.Core:SetAttribute(item.Id, #fire.Pieces[item.Id])
	end
	Economy.AddXP(player, 8)
	Remotes.Effect:FireAllClients("Built", { Position = ground })
	return true
end

---------------------------------------------------------------- kotlík u ohně (CraftService)
-- Volný kotlík, u kterého hráč stojí.
function CampService.FindPot(player)
	local root = bodyOf(player)
	for _, fire in ipairs(root and fires or {}) do
		if fire.Pot and not fire.Pot.Cook and (fire.Position - root.Position).Magnitude < 24 then
			return fire.Pot
		end
	end
	return nil
end

-- Vaření začalo: kotlík je obsazený. Až skončí (nebo ho hráč vzdá), rozpadne se.
function CampService.TakePot(player, pot)
	pot.Cook = player
	pot.Prompt.Enabled = false
end

function CampService.UsePot(pot)
	for _, fire in ipairs(fires) do
		if fire.Pot == pot then
			fire.Pot = nil
			fire.Pieces.Pot = nil
			fire.Core:SetAttribute("Pot", nil)
		end
	end
	pot.Model:Destroy()
end

CraftService.Pots = CampService

---------------------------------------------------------------- co se u ohně děje
local function rest(player, humanoid, share)
	local data = PlayerData.Get(player)
	if CombatService.InFight(player, Camps.Rest.Calm) or not data then
		return
	end
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * share.Health)
	CombatService.Refresh(player, share.Energy)
end

-- Hráč má bonus díky někomu jinému, může mu za něj jednou poděkovat. Klient to čte z atributu FireFrom ("FireStar,UserId;...").
local function showGivers(player)
	local parts = {}
	for id, giver in pairs(grateful[player] or {}) do
		table.insert(parts, id .. "," .. giver.Player.UserId)
	end
	table.sort(parts)
	player:SetAttribute("FireFrom", #parts > 0 and table.concat(parts, ";") or nil)
end

local function owe(player, id, giver)
	local list = grateful[player] or {}
	grateful[player] = list
	local wanted = giver and giver.Player ~= player and not giver.Thanked[player] and giver or nil
	if list[id] ~= wanted then
		list[id] = wanted
		showGivers(player)
	end
end

function CampService.Thank(player, id)
	local list = grateful[player]
	local giver = list and type(id) == "string" and list[id]
	if not giver then
		return false
	end
	list[id], giver.Thanked[player] = nil, true
	showGivers(player)
	if not giver.Player:IsDescendantOf(Players) then
		return false
	end
	local what = Camps.Boost(id).Name:lower()
	Economy.Popup(giver.Player, (player.DisplayName or player.Name) .. " thanked you for the " .. what .. "!", "good")
	Economy.Popup(player, "You thanked " .. (giver.Player.DisplayName or giver.Player.Name), "good")
	Remotes.Effect:FireClient(giver.Player, "Thanked", { UserId = player.UserId })
	return true
end

function CampService.Step(now)
	for index = #fires, 1, -1 do
		local fire = fires[index]
		if now >= fire.Ends then
			CampService.Extinguish(fire, "Your campfire burned out")
			continue
		end
		if not fire.Warned and fire.Ends - now < 120 then
			fire.Warned = true
			if PlayerData.Get(fire.Owner) then
				Economy.Popup(fire.Owner, "Your campfire burns out in 2 minutes. Add some wood!", "warn")
			end
		elseif fire.Warned and fire.Ends - now > 150 then
			fire.Warned = nil
		end
		if fire.Core:GetAttribute("Ends") ~= fire.Ends then
			fire.Core:SetAttribute("Ends", fire.Ends)
		end
		for at = #fire.Offers, 1, -1 do
			if now >= fire.Offers[at].Ends then
				burnOut(fire, fire.Offers[at])
			end
		end
		for id, ends in pairs(fire.Boosts) do
			if now >= ends then
				fire.Boosts[id] = nil
				publish(fire)
			end
		end
	end
	for player, sleep in pairs(table.clone(sleepers)) do
		local _, humanoid = bodyOf(player)
		if not humanoid or not PlayerData.Get(player) or CombatService.InFight(player, 1) then
			CampService.Wake(player)
		else
			rest(player, humanoid, { Health = 1 / Camps.Sleep.Seconds, Energy = 1 / Camps.Sleep.Seconds })
			if not sleep.Rested and os.clock() - sleep.From >= Camps.Sleep.Seconds then
				sleep.Rested = true
				Economy.Popup(player, "You are fully rested!", "good")
			end
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local root, humanoid = bodyOf(player)
		local seat = humanoid and humanoid.SeatPart
		local fire, near = nil, Camps.BoostReach
		for _, other in ipairs(root and fires or {}) do
			local distance = (root.Position - other.Position).Magnitude
			if distance < near then
				fire, near = other, distance
			end
		end
		-- Na lavičce se odpočívá nejlíp, u ohně se dá i stát.
		if seat and seat:GetAttribute("Camp") then
			rest(player, humanoid, Camps.Rest)
		elseif fire and near < Camps.StandReach and humanoid.MoveDirection.Magnitude < 0.05 and not sleepers[player] then
			rest(player, humanoid, Camps.Stand)
		end
		-- Bonusy dostane jen ten, kdo u ohně chvíli pobyl.
		local stay = stays[player]
		if not fire or not stay or stay.Fire ~= fire then
			stay = fire and { Fire = fire, Since = now } or nil
			stays[player] = stay
		end
		local ready = stay ~= nil and now - stay.Since >= Camps.WarmUp
		local waits = stay ~= nil and not ready and next(fire.Boosts) ~= nil and stay.Since + Camps.WarmUp or nil
		if player:GetAttribute("WarmAt") ~= waits then
			player:SetAttribute("WarmAt", waits)
		end
		if ready and now - (givenAt[player] or 0) > 20 then
			for id in pairs(fire.Boosts) do
				givenAt[player] = now
				AuraService.Give(player, id)
				owe(player, id, fire.Givers[id])
			end
		end
	end
end

function CampService.Run()
	folder = Instance.new("Folder")
	folder.Name = "Camps"
	folder.Parent = workspace
	Players.PlayerRemoving:Connect(function(player)
		if sleepers[player] then
			sleepers[player].Model:Destroy()
			sleepers[player] = nil
		end
		for _, fire in ipairs(fires) do
			if fire.Pot and fire.Pot.Cook == player then
				CampService.UsePot(fire.Pot)
			end
		end
		-- Oheň hoří dál i bez majitele, posedět u něj může kdokoli.
	end)
	while true do
		task.wait(1)
		CampService.Step(workspace:GetServerTimeNow())
	end
end

return CampService
