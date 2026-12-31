-- Vejce a peti na serveru: odkud vejce padají, líhnutí chůzí, kdo je venku a čím pomáhá.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Canopy = require(Modules:WaitForChild("Canopy"))
local Classes = require(Modules:WaitForChild("Classes"))
local EnemyData = require(Modules:WaitForChild("EnemyData"))
local Pets = require(Modules:WaitForChild("Pets"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local ForageService = require(script.Parent:WaitForChild("ForageService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local PetService = {}

local TICK = 0.5
local LONGEST_STEP = 24 -- delší skok za půl vteřiny je teleport, ne chůze
-- Z čeho a s jakou šancí vejce padá.
local CHANCES = { Enemy = 0.012, Boss = 0.07, Guardian = 0.4, Chest = 0.14, Quest = 0.1 }
local XP = { Collect = 2, Enemy = 9, Boss = 45, Guardian = 160, Chest = 25, Quest = 30 }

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
	local count = 0
	for _ in pairs(data.Pets) do
		count += 1
	end
	if count >= Pets.Max then
		egg.Walked = Pets.Eggs[egg.Kind].Steps - 200
		Economy.Popup(player, "The egg wants to hatch, but you have too many pets. Release one first", "warn")
		return nil
	end
	table.remove(data.Eggs, 1)
	local pet = Pets.Hatch(egg.Kind, random or math.random)
	data.PetSerial += 1
	local uid = "p" .. data.PetSerial
	data.Pets[uid] = pet
	if #data.PetsOut == 0 then
		data.PetsOut = { uid }
	end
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

-- Vypustí peta do volné přírody. Nechá za sebou trochu prachu.
function PetService.Release(player, uid)
	local data = PlayerData.Get(player)
	if not data or type(uid) ~= "string" or not data.Pets[uid] or data.Pets[uid].Skin or table.find(data.PetsOut, uid) then
		return false
	end
	local pet = data.Pets[uid]
	data.Pets[uid] = nil
	local dust = 4 + pet.Level * 2
	data.Dust += dust
	Economy.Popup(player, Pets.List[pet.Kind].Name .. " went home. It left you " .. dust .. " magic dust", "good")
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
			table.insert(parts, uid .. ":" .. pet.Kind .. ":" .. pet.Level .. (pet.Skin and ":" .. pet.Skin or ""))
		end
	end
	local text = table.concat(parts, ",")
	if (player:GetAttribute("Pets") or "") ~= text then
		player:SetAttribute("Pets", text)
	end
end

---------------------------------------------------------------- pomoc
-- Jak silný je pet: roste s levelem a s classou Beastfriend, při zuřivosti ještě víc.
function PetService.Strength(player, data, pet)
	local rage = (player:GetAttribute("RageUntil") or 0) > workspace:GetServerTimeNow() and 1.6 or 1
	return (0.6 + 0.4 * pet.Level / Pets.MaxLevel) * (1 + Classes.Bonus(data, "Pets")) * rage
end

function PetService.Help(player, uid, pet, now)
	local info, state = Pets.List[pet.Kind], stateOf(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not info.Every or not root or now < (state.Next[uid] or 0) then
		return false
	end
	local data = PlayerData.Get(player)
	if not info.Power then
		-- Veverka nosí věci ze země.
		if ForageService.Fetch(player, root.Position, info.Reach) then
			state.Next[uid] = now + info.Every
			Remotes.Effect:FireAllClients("PetHelp", { By = player, Uid = uid })
			return true
		end
		return false
	end
	local best, bestDistance = nil, math.huge
	for _, target in ipairs(CombatService.Around(root.Position, info.Reach)) do
		local distance = (target.Body.Position - root.Position).Magnitude
		-- Sám si nikoho nezačíná, pomáhá jen v boji.
		if distance < bestDistance and CombatService.IsFighting(player, target) then
			best, bestDistance = target, distance
		end
	end
	if not best then
		return false
	end
	state.Next[uid] = now + info.Every
	Remotes.Effect:FireAllClients("PetHelp", { By = player, Uid = uid, To = best.Body.Position, Kind = pet.Kind })
	task.delay(0.35, function()
		if PlayerData.Get(player) == data and data then
			CombatService.Strike(player, best, info.Power * PetService.Strength(player, data, pet), { Push = 0, From = root.Position, Pet = true })
			if info.Slow then
				CombatService.Affect(best, "Slow", info.Slow)
			end
		end
	end)
	return true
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
	if moved > 0.5 and moved < LONGEST_STEP then
		PetService.Walk(player, moved)
	end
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
