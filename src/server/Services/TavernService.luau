-- Hospoda: Barnaby přes den čepuje a nosí pití ke stolům, hráči si mohou přiťuknout. Když zavře, jde nahoru spát.
-- Kdo se v noci vloupe a dupe, toho probudí. Chyceného vyhodí, vezme si věci zpátky a nějakou dobu ho nepustí dovnitř.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local DayCycle = require(Modules:WaitForChild("DayCycle"))
local Homes = require(Modules:WaitForChild("Homes"))
local Interiors = require(Modules:WaitForChild("Interiors"))
local Tavern = require(Modules:WaitForChild("Tavern"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local BurglaryService = require(script.Parent:WaitForChild("BurglaryService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local HouseService = require(script.Parent:WaitForChild("HouseService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local TavernService = {}

local TICK = 0.2
local POUR, GIVE = 3.2, 1.4
local GRAB = 4.6 -- jak blízko musí být, aby zloděje chytil
local GIVE_UP = 32
local CLINK_EVERY = 4

local state = nil -- složka s atributy, podle kterých klient kreslí (Ui/TavernFx)
local seats = {} -- [číslo] = { Seat, Player, Drink, Sips, Waiting }
local orders = {} -- čekající objednávky, čísla míst
local host = { Mood = "Idle", Path = { Tavern.Home, Tavern.Home }, Start = 0, Speed = Tavern.Walk }
local noise = setmetatable({}, { __mode = "k" })
local last = setmetatable({}, { __mode = "k" }) -- [hráč] = poslední poloha
local clinked = setmetatable({}, { __mode = "k" })
TavernService.Host, TavernService.Seats, TavernService.NoiseOf = host, seats, noise

local function now()
	return workspace:GetServerTimeNow()
end
local function origin()
	return Interiors.Origin(Tavern.Room)
end
function TavernService.IsOpen()
	return Tavern.IsOpen(DayCycle.Clock(now()))
end

-- Kde je hráč v místnosti, nebo nil.
function TavernService.Inside(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local at = root and root.Position - origin()
	local room = Interiors.Rooms[Tavern.Room]
	if at and math.abs(at.X) < room.Width / 2 + 2 and math.abs(at.Z) < room.Depth / 2 + 2 and at.Y > -4 and at.Y < room.Height + 4 then
		return at
	end
	return nil
end

---------------------------------------------------------------- Barnaby
local function where(time)
	return Tavern.Along(host.Path, (time - host.Start) * host.Speed)
end
TavernService.Where = where

local function publish()
	if state then
		state:SetAttribute("Path", Tavern.Write(host.Path))
		state:SetAttribute("Start", host.Start)
		state:SetAttribute("Speed", host.Speed)
		state:SetAttribute("Since", host.Since)
		state:SetAttribute("Drink", host.Drink)
		state:SetAttribute("Mood", host.Mood)
	end
end
local function mood(name, drink)
	host.Mood, host.Since, host.Drink = name, now(), drink
	publish()
end
local function go(name, target, speed, drink)
	local from = where(now())
	host.Path, host.Start, host.Speed = Tavern.Path(from, target), now(), speed or Tavern.Walk
	mood(name, drink)
end

local function showSeat(index)
	local seat = seats[index]
	if state then
		state:SetAttribute("Seat" .. index, seat.Drink and seat.Drink .. "," .. seat.Sips or seat.Waiting and "Wait," .. seat.Waiting or "")
	end
end
local function reset(index)
	local seat = seats[index]
	seat.Drink, seat.Sips, seat.Waiting = nil, nil, nil
	showSeat(index)
end

---------------------------------------------------------------- hosté
local function seatOf(player)
	for index, seat in ipairs(seats) do
		if seat.Player == player then
			return index, seat
		end
	end
	return nil
end
TavernService.SeatOf = seatOf

function TavernService.Order(player, id)
	local index, seat = seatOf(player)
	local drink, data = Tavern.Drink(id), PlayerData.Get(player)
	if not seat or not drink or not data or seat.Drink or seat.Waiting or not TavernService.IsOpen() then
		return false
	end
	if data.Coins < drink.Cost then
		Economy.Popup(player, "You need " .. (drink.Cost - data.Coins) .. " more coins", "warn")
		return false
	end
	data.Coins -= drink.Cost
	Economy.MarkDirty(player)
	seat.Waiting = id
	showSeat(index)
	table.insert(orders, index)
	return true
end

function TavernService.Sip(player)
	local index, seat = seatOf(player)
	if not seat or not seat.Drink or now() - (seat.At or 0) < 1.6 then
		return false
	end
	seat.At = now()
	seat.Sips -= 1
	Remotes.Effect:FireAllClients("TavernSip", { Seat = index })
	AuraService.Give(player, seat.Drink, Tavern.Drink(seat.Drink).Seconds)
	if seat.Sips <= 0 then
		seat.Drink = nil
	end
	showSeat(index)
	return true
end

-- Přiťuknutí: s kým u stejného stolu, kdo má taky plný korbel. Nejbližší vyhrává.
function TavernService.Clink(player)
	local index, seat = seatOf(player)
	if not seat or not seat.Drink or now() - (clinked[player] or 0) < CLINK_EVERY then
		return false
	end
	local best, bestFar = nil, math.huge
	for other, info in ipairs(seats) do
		if other ~= index and info.Player and info.Drink and Tavern.Seats[other].Table == Tavern.Seats[index].Table then
			local far = (Tavern.Seats[other].At - Tavern.Seats[index].At).Magnitude
			if far < bestFar then
				best, bestFar = other, far
			end
		end
	end
	if not best then
		Economy.Popup(player, "Nobody at your table has a drink yet", "info")
		return false
	end
	local friend = seats[best].Player
	clinked[player], clinked[friend] = now(), now()
	Remotes.Effect:FireAllClients("TavernClink", { A = index, B = best })
	AuraService.Give(player, "Cheers", Tavern.CheersSeconds)
	AuraService.Give(friend, "Cheers", Tavern.CheersSeconds)
	return true
end

-- Místa k sezení. Usedne se přes nabídku, vstane skokem.
local function buildSeats(folder)
	for index, info in ipairs(Tavern.Seats) do
		local seat = Instance.new("Seat")
		seat.Name, seat.Size, seat.Transparency = "TavernSeat", Vector3.new(1.8, 0.3, 1.6), 1
		seat.CFrame = CFrame.new(origin() + info.At) * CFrame.Angles(0, info.Yaw + math.pi, 0)
		seat.Anchored, seat.CanCollide, seat.CanQuery, seat.CanTouch = true, false, false, false
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText, prompt.ObjectText = "Sit down", ""
		prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0, 6, false
		prompt.Parent = seat
		seats[index] = { Seat = seat }
		showSeat(index)
		prompt.Triggered:Connect(function(player)
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 and not humanoid.SeatPart and not seat.Occupant and TavernService.IsOpen() then
				seat:Sit(humanoid)
			end
		end)
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local guest = seat.Occupant and Players:GetPlayerFromCharacter(seat.Occupant.Parent)
			prompt.Enabled = seat.Occupant == nil
			if seats[index].Player ~= guest then
				if seats[index].Player then
					seats[index].Player:SetAttribute("TavernSeat", nil)
				end
				seats[index].Player = guest
				reset(index) -- co nedopil, Barnaby uklidí
				if guest then
					guest:SetAttribute("TavernSeat", index)
				end
			end
		end)
		seat.Parent = folder
	end
end

---------------------------------------------------------------- den
local function serve(time)
	local since = time - host.Since
	local _, _, there = where(time)
	if host.Mood == "Idle" and #orders > 0 then
		local index = table.remove(orders, 1)
		if seats[index].Waiting then
			host.Order = index
			go("ToKeg", Tavern.Keg, nil, seats[index].Waiting)
		end
	elseif host.Mood == "ToKeg" and there then
		mood("Pour", host.Drink)
	elseif host.Mood == "Pour" and since > POUR then
		go("Carry", Tavern.Tables[Tavern.Seats[host.Order].Table].Serve, nil, host.Drink)
	elseif host.Mood == "Carry" and there then
		mood("Give", host.Drink)
		local seat = seats[host.Order]
		if seat.Player and seat.Waiting == host.Drink then
			seat.Waiting, seat.Drink, seat.Sips, seat.At = nil, host.Drink, Tavern.Sips, time
			Remotes.Effect:FireAllClients("TavernServe", { Seat = host.Order })
			showSeat(host.Order)
		end
	elseif host.Mood == "Give" and since > GIVE then
		host.Order = nil
		-- Když někdo čeká, jde rovnou pro další.
		if #orders > 0 then
			mood("Idle")
		else
			go("Return", Tavern.Home)
		end
	elseif host.Mood == "Return" and (there or #orders > 0) then
		mood("Idle")
	elseif host.Mood == "Up" and there then
		mood("Idle")
	end
end

---------------------------------------------------------------- noc
local function throwOut(player)
	local data = PlayerData.Get(player)
	noise[player] = 0
	BurglaryService.Catch(player, Tavern.Host, true)
	if data then
		-- Zámek se za ním zase zaklapne.
		for id, home in pairs(BurglaryService.Homes) do
			if home.Room == Tavern.Room and data.Homes[id] then
				data.Homes[id].Open = nil
			end
		end
	end
	task.delay(1.1, function()
		if TavernService.Inside(player) then
			HouseService.Leave(player)
		end
	end)
end

local function chase(time, people)
	local at = where(time)
	local target, far = nil, math.huge
	for player, spot in pairs(people) do
		local gap = Vector3.new(spot.X - at.X, (spot.Y - 3 - at.Y) * 2, spot.Z - at.Z).Magnitude
		if not (host.Thrown and host.Thrown[player]) and gap < far then
			target, far = player, gap
		end
	end
	if not target or time - host.Woke > GIVE_UP then
		host.Thrown = nil
		go("ToBed", Tavern.BedSide)
		return
	end
	if far < GRAB then
		host.Thrown = host.Thrown or {}
		host.Thrown[target] = true
		throwOut(target)
		host.Path, host.Start = { at, at }, time
		mood("Catch")
	elseif time - host.Start > 0.45 then
		local spot = people[target]
		go("Chase", Vector3.new(spot.X, spot.Y - 3, spot.Z), Tavern.Run)
	end
end

local function night(time, people)
	local since = time - host.Since
	local _, _, there = where(time)
	if host.Mood == "ToBed" and there then
		host.Path, host.Start = { Tavern.Bed, Tavern.Bed }, time
		mood("Sleep")
		for player in pairs(people) do
			noise[player] = 0
		end
	elseif host.Mood == "Sleep" then
		for player in pairs(people) do
			if (noise[player] or 0) >= Tavern.Wakes then
				mood("Wake")
				return
			end
		end
	elseif host.Mood == "Wake" and since > 1.4 then
		host.Path, host.Start, host.Woke, host.Thrown = { Tavern.BedSide, Tavern.BedSide }, time, time, nil
		mood("Chase")
	elseif host.Mood == "Chase" then
		chase(time, people)
	elseif host.Mood == "Catch" and since > 1.6 then
		mood("Chase")
	elseif host.Mood ~= "Sleep" and host.Mood ~= "ToBed" and host.Mood ~= "Wake" and host.Mood ~= "Catch" then
		go("ToBed", Tavern.BedSide) -- zavírací hodina
	end
end

-- Jak moc hráči uvnitř dupou. Vrací, kdo tam je a kde.
function TavernService.Listen(dt, open)
	local people = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local at = TavernService.Inside(player)
		if at then
			people[player] = at
			local before = last[player] or at
			local gap = at - before
			local speed = math.sqrt(gap.X ^ 2 + gap.Z ^ 2) / dt
			if speed < 60 and not open then
				noise[player] = Tavern.Noise(noise[player] or 0, math.max(speed, gap.Y / dt > 12 and 24 or 0), Tavern.Floor(at.Y - 3) == 1, dt)
			else
				noise[player] = 0
			end
			last[player] = at
			player:SetAttribute("TavernNoise", not open and math.floor(noise[player] + 0.5) or nil)
		elseif last[player] then
			last[player], noise[player] = nil, nil
			player:SetAttribute("TavernNoise", nil)
		end
	end
	return people
end

local wasOpen = nil
function TavernService.Step(dt)
	local time, open = now(), TavernService.IsOpen()
	local people = TavernService.Listen(dt, open)
	if wasOpen ~= open then
		if wasOpen == nil then
			-- Po startu serveru je rovnou tam, kde má být.
			local spot = open and Tavern.Home or Tavern.Bed
			host.Path, host.Start = { spot, spot }, time
			mood(open and "Idle" or "Sleep")
		elseif open then
			-- Ráno najde, kdo se mu v noci schoval v hospodě.
			for player in pairs(people) do
				throwOut(player)
			end
			host.Path, host.Start = { Tavern.BedSide, Tavern.BedSide }, time
			go("Up", Tavern.Home)
		else
			table.clear(orders)
			for index, seat in ipairs(seats) do
				if seat.Player then
					local humanoid = seat.Seat.Occupant
					if humanoid then
						humanoid.Sit = false
					end
				end
				reset(index)
			end
			for player in pairs(people) do
				Economy.Popup(player, "Barnaby: Closing time! Good night, everyone", "info")
				HouseService.Leave(player)
			end
			go("ToBed", Tavern.BedSide)
			wasOpen = open
			return -- hosté ještě odcházejí, nikdo z nich není zloděj
		end
		wasOpen = open
	end
	if open then
		serve(time)
	else
		night(time, people)
	end
end

-- Dveře: přes den se chodí volně, v noci to řeší zámek. Koho Barnaby vyhodil, toho přes den nepustí.
function TavernService.Door(player)
	if not TavernService.IsOpen() then
		return nil
	end
	if Economy.Refused(player, Tavern.Host) then
		return "No"
	end
	return "Open"
end

-- Kde Barnaby pozná svoje věci: jen když je vzhůru.
function TavernService.Spot()
	if host.Mood == "Sleep" or host.Mood == "ToBed" then
		return nil
	end
	return origin() + where(now()) + Vector3.new(0, 3, 0)
end

function TavernService.Start()
	state = Instance.new("Folder")
	state.Name = "TavernState"
	local folder = Instance.new("Folder")
	folder.Name = "TavernSeats"
	folder.Parent = workspace
	buildSeats(folder)
	state.Parent = ReplicatedStorage
	BurglaryService.Host = TavernService
	BurglaryService.Creaked = function(player)
		if noise[player] and not TavernService.IsOpen() then
			noise[player] = math.min(100, noise[player] + Tavern.Creak)
		end
	end
	while true do
		local dt = task.wait(TICK)
		TavernService.Step(dt or TICK)
	end
end

return TavernService
