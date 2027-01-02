-- Vejce a peti na serveru: odkud vejce padají, líhnutí chůzí, ochočování, kdo je venku, jak útočí a jakou má náladu.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Canopy = require(Modules:WaitForChild("Canopy"))
local Classes = require(Modules:WaitForChild("Classes"))
local EnemyData = require(Modules:WaitForChild("EnemyData"))
local Items = require(Modules:WaitForChild("Items"))
local Pets = require(Modules:WaitForChild("Pets"))
local Tack = require(Modules:WaitForChild("Tack"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local EnemyService = require(script.Parent:WaitForChild("EnemyService"))
local ForageService = require(script.Parent:WaitForChild("ForageService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local RideService = require(script.Parent:WaitForChild("RideService"))

local PetService = {}

local TICK = 0.5
local LONGEST_STEP = 24 -- delší skok za půl vteřiny je teleport, ne chůze
-- Z čeho a s jakou šancí vejce padá.
local CHANCES = { Enemy = 0.012, Boss = 0.07, Guardian = 0.4, Chest = 0.14, Quest = 0.1 }
local XP = { Collect = 2, Enemy = 9, Boss = 45, Guardian = 160, Chest = 25, Quest = 30 }

local PAT_DISTANCE = 22 -- hladit jde jen peta, u kterého hráč stojí
local TAME_DISTANCE = 20

local states = setmetatable({}, { __mode = "k" }) -- [hráč] = { Last, Next = { [uid] = kdy pet zase pomůže } }

local function stateOf(player)
	states[player] = states[player] or { Next = {} }
	return states[player]
end

---------------------------------------------------------------- vejce
function PetService.GiveEgg(player, kind)
	local data = PlayerData.Get(player)
	if not data or not Pets.Eggs[kind] or #data.Eggs >= Pets.MaxEggs then
		return false
	end
	table.insert(data.Eggs, { Kind = kind, Walked = 0 })
	Economy.Popup(player, "You found a " .. Pets.Eggs[kind].Name:lower() .. "! Walk with it and it will hatch", "good")
	Remotes.Effect:FireClient(player, "EggFound", { Kind = kind })
	Economy.MarkDirty(player)
	return true
end

-- Hnízdo na vyhlídce v korunách: vejce si každý hráč může vzít jednou za čas.
function PetService.Nest(player, id)
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	local left = (data.Chests[id] or -math.huge) + Canopy.NestSeconds - os.time()
	if left > 0 then
		Economy.Popup(player, "The nest is empty. Come back in " .. (left > 3600 and math.ceil(left / 3600) .. " h" or math.ceil(left / 60) .. " min"), "info")
		return false
	elseif not PetService.GiveEgg(player, "Forest") then
		Economy.Popup(player, "You carry too many eggs already", "warn")
		return false
	end
	data.Chests[id] = os.time()
	return true
end

-- Jaké vejce patří k místu, kde hráč stojí.
function PetService.EggFor(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return "Forest"
	elseif root.Position.Y > 2800 then
		return "Frost"
	elseif root.Position.Y > 1500 then
		return "Cave"
	end
	local zone = WorldMap.ZoneAt(root.Position.X, root.Position.Z).Id
	return zone == "Starfall" and "Star" or zone == "Frost" and "Frost" or "Forest"
end

function PetService.TryEgg(player, source, random)
	if (random or math.random)() < (CHANCES[source] or 0) then
		return PetService.GiveEgg(player, PetService.EggFor(player))
	end
	return false
end

-- První vejce je jisté, ať hráč peta pozná brzo.
function PetService.FirstEgg(player)
	local data = PlayerData.Get(player)
	if data and data.PetSerial == 0 and #data.Eggs == 0 then
		return PetService.GiveEgg(player, "Forest")
	end
	return false
end

-- Hráč dostal nového peta. Když je první, jde rovnou ven. Nil = nemá místo.
function PetService.Add(player, pet, anyway)
	local data = PlayerData.Get(player)
	if not data or not anyway and Pets.Count(data) >= Pets.Max then
		return nil
	end
	data.PetSerial += 1
	local uid = "p" .. data.PetSerial
	data.Pets[uid] = pet
	if #data.PetsOut == 0 then
		data.PetsOut = { uid }
	end
	Economy.MarkDirty(player)
	return uid
end

-- Hráč ušel kus cesty, počítá se prvnímu vejci v řadě. Vrací peta, když se vylíhl.
function PetService.Walk(player, distance, random)
	local data = PlayerData.Get(player)
	local egg = data and data.Eggs[1]
	if not egg or not Pets.Eggs[egg.Kind] then
		return nil
	end
	local before = math.floor(egg.Walked / Pets.Eggs[egg.Kind].Steps * 20)
	egg.Walked += distance
	if egg.Walked < Pets.Eggs[egg.Kind].Steps then
		if math.floor(egg.Walked / Pets.Eggs[egg.Kind].Steps * 20) > before then
			Economy.MarkDirty(player) -- ukazatel stačí posílat po pěti procentech
		end
		return nil
	end
	if Pets.Count(data) >= Pets.Max then
		egg.Walked = Pets.Eggs[egg.Kind].Steps - 200
		Economy.Popup(player, "The egg wants to hatch, but you have too many pets. Release one first", "warn")
		return nil
	end
	table.remove(data.Eggs, 1)
	local pet = Pets.Hatch(egg.Kind, random or math.random)
	PetService.Add(player, pet)
	Remotes.Effect:FireClient(player, "EggHatch", { Egg = egg.Kind, Pet = pet })
	Economy.MarkDirty(player)
	return pet
end

-- Tohle vejce se má líhnout jako první.
function PetService.First(player, index)
	local data = PlayerData.Get(player)
	if not data or type(index) ~= "number" or index % 1 ~= 0 or not data.Eggs[index] then
		return false
	end
	table.insert(data.Eggs, 1, table.remove(data.Eggs, index))
	Economy.MarkDirty(player)
	return true
end

---------------------------------------------------------------- kdo je venku
function PetService.Slots(player)
	return player:GetAttribute("SecondPet") and 2 or 1
end

-- Zavolá peta, nebo ho pošle domů. Když je plno, vymění se ten, který je venku nejdéle.
function PetService.Call(player, uid)
	local data = PlayerData.Get(player)
	if not data or type(uid) ~= "string" or not data.Pets[uid] then
		return false
	end
	local place = table.find(data.PetsOut, uid)
	if place then
		table.remove(data.PetsOut, place)
	else
		table.insert(data.PetsOut, uid)
		while #data.PetsOut > PetService.Slots(player) do
			table.remove(data.PetsOut, 1)
		end
	end
	Economy.MarkDirty(player)
	return true
end

-- Vypustí peta do volné přírody. Nic za to není, peti nejsou na prodej. Koupeného za Robux pustit nejde, aby o něj hráč nepřišel omylem.
function PetService.Release(player, uid)
	local data = PlayerData.Get(player)
	if not data or type(uid) ~= "string" or not data.Pets[uid] or data.Pets[uid].Paid or table.find(data.PetsOut, uid) then
		return false
	end
	local pet = data.Pets[uid]
	data.Pets[uid] = nil
	Economy.Popup(player, "Your " .. Pets.Name(pet):lower() .. " runs off into the forest. It looks back once", "good")
	Economy.MarkDirty(player)
	return true
end

-- Ostatní hráči vidí peta podle atributu na hráči.
function PetService.Publish(player)
	local data = PlayerData.Get(player)
	local parts = {}
	for index, uid in ipairs(data and data.PetsOut or {}) do
		local pet = index <= PetService.Slots(player) and data.Pets[uid]
		if Pets.Valid(pet) then
			table.insert(parts, table.concat({ uid, pet.Kind, pet.Level, pet.Rarity, Pets.MoodIndex(pet), table.concat(Tack.Of(pet), "+") }, ":"))
		end
	end
	local text = table.concat(parts, ",")
	if (player:GetAttribute("Pets") or "") ~= text then
		player:SetAttribute("Pets", text)
	end
end

---------------------------------------------------------------- pomoc
-- Jak velkou ránu pet dá: druh, rarita, level a nálada (Pets.Power), k tomu class a zuřivost.
function PetService.Strength(player, data, pet)
	local rage = (player:GetAttribute("RageUntil") or 0) > workspace:GetServerTimeNow() and 1.6 or 1
	return Pets.Power(pet) * (1 + Classes.Bonus(data, "Pets")) * rage
end

-- Veverka a pes nosí věci ze země, dokud se nebojuje.
local function fetch(player, uid, info, state, root, now)
	if not info.Fetch or now < (state.Next["f" .. uid] or 0) or not ForageService.Fetch(player, root.Position, 30) then
		return false
	end
	state.Next["f" .. uid] = now + info.Fetch
	Remotes.Effect:FireAllClients("PetHelp", { By = player, Uid = uid })
	return true
end

function PetService.Help(player, uid, pet, now)
	local info, state = Pets.List[pet.Kind], stateOf(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or now < (state.Next[uid] or 0) then
		return false
	end
	local data = PlayerData.Get(player)
	local best, bestDistance = nil, math.huge
	for _, target in ipairs(CombatService.Around(root.Position, info.Reach)) do
		local distance = (target.Body.Position - root.Position).Magnitude
		-- Sám si nikoho nezačíná, pomáhá jen v boji. Zvíře, které chce hráč ochočit, nechá být.
		if distance < bestDistance and CombatService.IsFighting(player, target) and not (data and data.Class == "Hunter" and target.Body:GetAttribute("Tame")) then
			best, bestDistance = target, distance
		end
	end
	if not best then
		return fetch(player, uid, info, state, root, now)
	end
	state.Next[uid] = now + info.Every
	Remotes.Effect:FireAllClients("PetHelp", { By = player, Uid = uid, To = best.Body.Position })
	task.delay(0.35, function()
		if PlayerData.Get(player) == data and data then
			CombatService.Strike(player, best, PetService.Strength(player, data, pet), { Push = 0, From = root.Position, Pet = true })
			if info.Slow then
				CombatService.Affect(best, "Slow", info.Slow)
			end
		end
	end)
	return true
end

---------------------------------------------------------------- péče
-- Peti venku pomalu dostávají hlad a stýská se jim. Obrazovka se dozví jen o větší změně.
function PetService.Tire(player, seconds)
	local data = PlayerData.Get(player)
	for index, uid in ipairs(data and data.PetsOut or {}) do
		local pet = index <= PetService.Slots(player) and data.Pets[uid]
		if Pets.Valid(pet) then
			local before, mood = math.floor((pet.Food or 0.7) * 20) + math.floor((pet.Love or 0.7) * 20) * 100, Pets.MoodIndex(pet)
			Pets.Tire(pet, seconds)
			if math.floor(pet.Food * 20) + math.floor(pet.Love * 20) * 100 ~= before then
				Economy.MarkDirty(player)
			end
			if Pets.MoodIndex(pet) < mood and Pets.MoodIndex(pet) == 1 then
				Economy.Popup(player, "Your " .. Pets.Name(pet):lower() .. " is sad. Feed it and give it some attention", "warn")
			end
		end
	end
end

local function near(a, b)
	local first, second = a.Character and a.Character:FindFirstChild("HumanoidRootPart"), b.Character and b.Character:FindFirstChild("HumanoidRootPart")
	return first and second and (first.Position - second.Position).Magnitude < PAT_DISTANCE
end

-- Pohlazení: vlastního peta i cizího. info = { Owner = čí je (nil = můj), Uid }.
function PetService.Pat(player, info, now)
	if type(info) ~= "table" or type(info.Uid) ~= "string" then
		return false
	end
	local owner = typeof(info.Owner) == "Instance" and info.Owner:IsA("Player") and info.Owner or type(info.Owner) == "table" and info.Owner or player
	local data = PlayerData.Get(owner)
	local pet = data and data.Pets[info.Uid]
	if not pet or not table.find(data.PetsOut, info.Uid) or not near(player, owner) then
		return false
	end
	local state, key = stateOf(player), "l" .. owner.UserId .. info.Uid
	now = now or os.clock()
	if now < (state.Next[key] or 0) then
		return false
	end
	state.Next[key] = now + Pets.PatSeconds
	pet.Love = math.min(1, (pet.Love or 0.7) + Pets.PatLove)
	Remotes.Effect:FireAllClients("PetLove", { Owner = owner, Uid = info.Uid, By = player, Kind = "Pat" })
	if owner ~= player then
		Economy.Popup(owner, (player.DisplayName or player.Name) .. " petted your " .. Pets.Name(pet):lower(), "good")
	end
	Economy.MarkDirty(owner)
	return true
end

-- Nakrmí vlastního peta věcí z batohu.
function PetService.Feed(player, info)
	local data = PlayerData.Get(player)
	if not data or type(info) ~= "table" or type(info.Uid) ~= "string" or type(info.Item) ~= "string" then
		return false
	end
	local pet, entry = data.Pets[info.Uid], data.Inventory[info.Item]
	if not pet or not entry or entry.Count < 1 or not table.find(data.PetsOut, info.Uid) then
		return false
	elseif Pets.Taste(pet.Kind, info.Item) == 0 then
		Economy.Popup(player, "Your " .. Pets.Name(pet):lower() .. " turns its head away", "warn")
		return false
	elseif not Pets.Feed(pet, info.Item) then
		Economy.Popup(player, "Your " .. Pets.Name(pet):lower() .. " is full", "info")
		return false
	end
	Economy.Take(player, info.Item, 1)
	Remotes.Effect:FireAllClients("PetLove", { Owner = player, Uid = info.Uid, By = player, Kind = "Eat", Item = info.Item })
	Economy.MarkDirty(player)
	return true
end

---------------------------------------------------------------- ochočování
-- Hunter si ochočí zesláblé zvíře, když mu dá něco, co má rádo. Nejoblíbenější jídlo pomůže víc.
function PetService.TameChance(kind, taste)
	return ({ Home = 0.45, Wild = 0.3, Horse = 0.28 })[Pets.List[kind].Group] + (taste == 2 and 0.25 or 0)
end

-- Čím zvíře nalákat: nejoblíbenější jídlo, které má hráč u sebe a nezamkl si ho. Z ostatních to nejlevnější.
function PetService.Lure(data, kind)
	local best, bestTaste, bestPrice = nil, 0, math.huge
	for id, entry in pairs(data.Inventory) do
		local taste = entry.Count > 0 and not data.Keep[id] and Pets.Taste(kind, id) or 0
		local price = taste > 0 and (Items.Get(id).MinValue or 0) or 0
		if taste > bestTaste or taste == bestTaste and taste > 0 and (price < bestPrice or price == bestPrice and id < best) then
			best, bestTaste, bestPrice = id, taste, price
		end
	end
	return best, bestTaste
end

function PetService.Tame(player, body, random)
	local data = PlayerData.Get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local enemy = data and root and EnemyService.Find(body)
	local kind = enemy and enemy.Data.Tames
	if not kind or not body:GetAttribute("Tame") or (root.Position - body.Position).Magnitude > TAME_DISTANCE then
		return false
	elseif data.Class ~= "Hunter" then
		Economy.Popup(player, "Only hunters know how to talk to wild animals", "warn")
		return false
	elseif Pets.Count(data) >= Pets.Max then
		Economy.Popup(player, "You have too many pets already. Set one free first", "warn")
		return false
	end
	local state = stateOf(player)
	if os.clock() < (state.Next.Tame or 0) then
		return false
	end
	local food, taste = PetService.Lure(data, kind)
	if not food then
		Economy.Popup(player, "You have nothing it would like to eat", "warn")
		return false
	end
	state.Next.Tame = os.clock() + 2.5
	Economy.Take(player, food, 1)
	Economy.MarkDirty(player)
	random = random or math.random
	if random() >= PetService.TameChance(kind, taste) then
		EnemyService.Calm(enemy, 1.2)
		Economy.Popup(player, "It took the " .. Items.Get(food).Name:lower() .. ", but it does not trust you yet", "info")
		Remotes.Effect:FireAllClients("TameTry", { Body = body, Done = false })
		return false
	end
	Remotes.Effect:FireAllClients("TameTry", { Position = body.Position, Done = true })
	EnemyService.Leave(enemy)
	local pet = Pets.New(kind, random)
	PetService.Add(player, pet)
	Economy.AddXP(player, enemy.Data.XP * 2)
	Remotes.Effect:FireClient(player, "EggHatch", { Pet = pet, Tamed = true })
	return pet
end

function PetService.Grow(player, amount)
	local data = PlayerData.Get(player)
	for _, pet in ipairs(Pets.Out(data)) do
		if Pets.Grow(pet, amount) > 0 then
			Economy.Popup(player, Pets.Name(pet) .. " is level " .. pet.Level .. " now!", "good")
			Economy.MarkDirty(player)
		end
	end
end

function PetService.Step(player, now)
	local data = PlayerData.Get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not data or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	local state = stateOf(player)
	local at = Vector3.new(root.Position.X, 0, root.Position.Z)
	local moved = state.Last and (at - state.Last).Magnitude or 0
	state.Last = at
	RideService.Step(player)
	-- Vejce se líhnou chůzí, ne jízdou na koni.
	if moved > 0.5 and moved < LONGEST_STEP and not RideService.Riding(player) then
		PetService.Walk(player, moved)
	end
	PetService.Tire(player, TICK)
	for index, uid in ipairs(data.PetsOut) do
		if index <= PetService.Slots(player) and Pets.Valid(data.Pets[uid]) then
			PetService.Help(player, uid, data.Pets[uid], now)
		end
	end
end

function PetService.Run()
	Economy.OnFlush(PetService.Publish)
	for _, prompt in ipairs(CollectionService:GetTagged("NestPrompt")) do
		prompt.Triggered:Connect(function(player)
			PetService.Nest(player, prompt:GetAttribute("Nest"))
		end)
	end
	Economy.OnEvent(function(player, kind, target, amount)
		if kind == "Quest" and PetService.FirstEgg(player) then
			return
		elseif kind == "Enemy" and EnemyData[target] and EnemyData[target].Guardian then
			kind = "Guardian"
		end
		if XP[kind] then
			PetService.Grow(player, XP[kind] * (kind == "Collect" and (amount or 1) or 1))
		end
		PetService.TryEgg(player, kind)
	end)
	while true do
		task.wait(TICK)
		local now = os.clock()
		for _, player in ipairs(Players:GetPlayers()) do
			PetService.Step(player, now)
		end
	end
end

return PetService
