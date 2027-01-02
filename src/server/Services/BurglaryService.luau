-- Vloupání do domů: čísla na dveřích, zámky, kořist uvnitř a obchodníci, kteří zloděje poznají.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Homes = require(Modules:WaitForChild("Homes"))
local Interiors = require(Modules:WaitForChild("Interiors"))
local Items = require(Modules:WaitForChild("Items"))
local Progression = require(Modules:WaitForChild("Progression"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Tavern = require(Modules:WaitForChild("Tavern"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local HouseService = require(script.Parent:WaitForChild("HouseService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local BurglaryService = {}

local DOOR, CATCH = 13, 15 -- jak blízko musí být hráč ke dveřím a jak daleko obchodník vidí
local QUICKEST = 1.2 -- rychleji zámek vylomit nejde
local ENTER_AFTER = 1.5 -- než se za hráčem otevřou dveře

local homes = {} -- [id] = { Id, Number, Room, Position, Outside, Prompt }
local picking = setmetatable({}, { __mode = "k" }) -- [hráč] = { Id, At }
local inside = setmetatable({}, { __mode = "k" }) -- [hráč] = id domu

BurglaryService.Homes = homes
-- Hospodu hlídá TavernService: Host rozhoduje o dveřích, Creaked(hráč) se volá, když zloděj něco prohledá.
BurglaryService.Host, BurglaryService.Creaked = nil, nil

---------------------------------------------------------------- čísla domů
-- Tabulka s číslem vedle dveří.
local function plate(home)
	local anchor = home.Prompt.Parent
	local spot = Interiors.Rooms[home.Room].Plate or Vector3.new(-3, 2.4, -0.6)
	local board = Instance.new("Part")
	board.Name = "HouseNumber"
	board.Size = Vector3.new(1.5, 1.5, 0.18)
	board.CFrame = anchor.CFrame * CFrame.new(spot)
	board.Color, board.Material = Color3.fromRGB(39, 64, 47), Enum.Material.SmoothPlastic
	board.Anchored, board.CanCollide, board.CanTouch, board.CanQuery = true, false, false, false
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.CanvasSize, gui.LightInfluence = Enum.NormalId.Back, Vector2.new(150, 150), 1
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	label.Text, label.TextSize, label.TextColor3 = tostring(home.Number), home.Number > 9 and 96 or 112, Color3.fromRGB(255, 227, 166)
	label.Font = Enum.Font.Merriweather
	label.Parent = gui
	gui.Parent = board
	for _, side in ipairs({ { 1.74, 0.14, 0, 0.8 }, { 1.74, 0.14, 0, -0.8 }, { 0.14, 1.74, 0.8, 0 }, { 0.14, 1.74, -0.8, 0 } }) do
		local rim = Instance.new("Part")
		rim.Name = "Rim"
		rim.Size = Vector3.new(side[1], side[2], 0.28)
		rim.CFrame = board.CFrame * CFrame.new(side[3], side[4], 0)
		rim.Color, rim.Material = Color3.fromRGB(185, 138, 69), Enum.Material.Metal
		rim.Anchored, rim.CanCollide, rim.CanTouch, rim.CanQuery = true, false, false, false
		rim.Parent = board
	end
	board.Parent = anchor.Parent
end

-- Očísluje domy od návsi ven. Číslo závisí jen na místě domu, takže po každém spuštění sedí stejně.
function BurglaryService.Number(list)
	local regions = {}
	for _, home in ipairs(list) do
		home.Region = WorldMap.ZoneAt(home.Position.X, home.Position.Z).Id
		regions[home.Region] = regions[home.Region] or {}
		table.insert(regions[home.Region], home)
	end
	for region, group in pairs(regions) do
		local x, z = 0, 0
		if region ~= "Forest" then
			for _, home in ipairs(group) do
				x += home.Position.X / #group
				z += home.Position.Z / #group
			end
		end
		for _, home in ipairs(group) do
			home.Far = math.floor(((home.Position.X - x) ^ 2 + (home.Position.Z - z) ^ 2) ^ 0.5 + 0.5)
		end
		table.sort(group, function(a, b)
			if a.Far ~= b.Far then
				return a.Far < b.Far
			elseif math.abs(a.Position.X - b.Position.X) > 1 then
				return a.Position.X < b.Position.X
			end
			return a.Position.Z < b.Position.Z
		end)
		for number, home in ipairs(group) do
			home.Number, home.Id = number, region .. number
		end
	end
	return list
end

---------------------------------------------------------------- zámky
local function near(player, home)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.Position - home.Position).Magnitude <= DOOR
end

local function recordOf(data, id)
	data.Homes[id] = data.Homes[id] or { Spots = {} }
	return data.Homes[id]
end

-- Co hráč v domě vidí. Klient podle toho věci rozestaví.
local function show(player, home)
	local data = PlayerData.Get(player)
	local record = recordOf(data, home.Id)
	local list = {}
	for index in ipairs(Homes.Spots(home.Room)) do
		local entry = record.Spots[tostring(index)]
		list[index] = entry and entry.Id or false
	end
	Remotes.Effect:FireClient(player, "Loot", { Room = home.Room, Number = home.Number, Spots = list })
end

local function go(player, home)
	local data = PlayerData.Get(player)
	Homes.Refill(recordOf(data, home.Id), home.Room, os.time(), Progression.LostScale(data.Level))
	if HouseService.Go(player, home.Room, home.Outside) then
		inside[player] = home.Id
		show(player, home)
		return true
	end
	return false
end

function BurglaryService.Enter(player, id)
	local home, data = homes[id], PlayerData.Get(player)
	if not home or not data or not near(player, home) then
		return false
	end
	local now = os.time()
	local record = recordOf(data, id)
	local host = home.Room == Tavern.Room and BurglaryService.Host
	local door = host and host.Door(player)
	if door == "Open" then
		return HouseService.Go(player, home.Room, home.Outside)
	elseif door then
		return false
	end
	local shut = Homes.ShutUntil(record)
	if shut and shut > now then
		Economy.Popup(player, "House " .. home.Number .. " is empty and bolted from inside. Try again in " .. Homes.Clock(shut - now), "warn")
		return false
	end
	if record.Open and record.Open > now then
		return go(player, home)
	elseif data.Keys[id] then
		record.Open = now + Homes.OpenFor
		Economy.MarkDirty(player)
		Remotes.Effect:FireClient(player, "LockKey", { Number = home.Number })
		return go(player, home)
	elseif Supplies.Count(data, "Lockpick") < 1 then
		Economy.Popup(player, "Locked. You have neither the key nor a lockpick", "warn")
		return false
	end
	local hard = Homes.Owners[home.Room] ~= nil
	picking[player] = { Id = id, At = os.clock() }
	Remotes.Effect:FireClient(player, "LockPick", { Id = id, Number = home.Number, Hard = hard, Door = home.Prompt.Parent.CFrame, Picks = Supplies.Count(data, "Lockpick") })
	return true
end

-- what: "Open" = zámek povolil, "Break" = šperhák se zlomil, "Stop" = hráč to vzdal.
function BurglaryService.Pick(player, what)
	local session, data = picking[player], PlayerData.Get(player)
	local home = session and homes[session.Id]
	if not home or not data then
		return false
	end
	if what == "Break" then
		if Economy.AddSupply(player, "Lockpick", -1) == 0 then
			picking[player] = nil
			return false
		end
		session.At = os.clock()
		if Supplies.Count(data, "Lockpick") < 1 then
			picking[player] = nil
		end
		return true
	end
	picking[player] = nil
	if what ~= "Open" or os.clock() - session.At < QUICKEST or not near(player, home) then
		return false
	end
	recordOf(data, home.Id).Open = os.time() + Homes.OpenFor
	Economy.AddXP(player, 20 + data.Level * 3)
	Economy.MarkDirty(player)
	task.delay(ENTER_AFTER, function()
		if PlayerData.Get(player) then
			go(player, home)
		end
	end)
	return true
end

---------------------------------------------------------------- kořist
function BurglaryService.Steal(player, index)
	local home, data = homes[inside[player] or ""], PlayerData.Get(player)
	local record = home and data and data.Homes[home.Id]
	local entry = record and type(index) == "number" and record.Spots[tostring(index)]
	if not entry or not entry.Id then
		return false
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local spot = Interiors.Origin(home.Room) + Homes.Spots(home.Room)[index].At.Position
	if not root or (root.Position - spot).Magnitude > 14 then
		return false
	end
	if home.Room == Tavern.Room and BurglaryService.Host then
		if BurglaryService.Host.IsOpen() then
			return false
		end
		BurglaryService.Creaked(player)
	end
	local id = entry.Id
	if not Economy.Collect(player, id, entry.Value) then
		return false
	end
	Homes.Mark(data.Hot, Homes.Owners[home.Room] or "House", id, 1)
	record.Spots[tostring(index)] = { Back = os.time() + Homes.Respawn(id) }
	Economy.Popup(player, "Stolen: " .. Items.Get(id).Name, "info")
	Remotes.Effect:FireClient(player, "Collect", { Position = spot, Value = 0, Id = id })
	if Homes.Spots(home.Room)[index].Look and math.random() < 0.08 then
		EquipmentService.FindScroll(player, 0) -- mezi knihami a ve skříních bývají i svitky
	end
	local shut = Homes.ShutUntil(record)
	if shut then
		record.Open = nil
		Economy.Popup(player, "Nothing left here. The house locks behind you", "info")
	end
	show(player, home)
	return true
end

---------------------------------------------------------------- obchodníci
-- Kde kdo právě stojí.
local function spotsOfMerchants()
	local list = {}
	local function put(id, spot)
		list[id] = Vector3.new(spot.X, WorldMap.Height(spot.X, spot.Z) + 3, spot.Z)
	end
	put("Porcini", WorldMap.Stands[1])
	put("Nettie", WorldMap.Nettie)
	put("Finn", WorldMap.Finn)
	put("Velvet", WorldMap.Velvet)
	for room, info in pairs(Interiors.Rooms) do
		if info.Keeper then
			list[info.Keeper.Id] = Interiors.Origin(room) + Vector3.new(info.Keeper.X, 3, info.Keeper.Z)
		end
	end
	for id, spot in pairs(WorldMap.Keepers or {}) do
		put(id, spot)
	end
	list[Tavern.Host] = BurglaryService.Host and BurglaryService.Host.Spot()
	local shelby = CollectionService:GetTagged("Trader")[1]
	if shelby then
		list.Shelby = shelby.Position
	end
	return list
end

-- Obchodník si vezme svoje věci zpátky a na čas hráče odmítá. Po každém chycení déle.
-- always = potrestá ho, i když u sebe nic nemá (chycený v cizím domě).
function BurglaryService.Catch(player, merchant, always)
	local data = PlayerData.Get(player)
	local stolen = data and data.Hot[merchant] or always and data and {}
	if not stolen then
		return false
	end
	local list, count = {}, 0
	for id, amount in pairs(table.clone(stolen)) do
		local entry = data.Inventory[id]
		local part = math.min(amount, entry and entry.Count or 0)
		if part > 0 then
			-- Značku jiných majitelů téže věci nechá být.
			Homes.Unmark({ [merchant] = stolen }, id, part)
			Economy.Take(player, id, part)
			table.insert(list, { Id = id, Count = part })
			count += part
		end
	end
	data.Hot[merchant] = nil
	if count == 0 and not always then
		return false
	end
	table.sort(list, function(a, b)
		return a.Id < b.Id
	end)
	local ban = data.Bans[merchant] or { Times = 0 }
	ban.Times += 1
	local minutes = Homes.Minutes(ban.Times)
	ban.Until = os.time() + minutes * 60
	data.Bans[merchant] = ban
	Economy.MarkDirty(player)
	Remotes.Effect:FireClient(player, "Caught", { Merchant = merchant, Items = list, Minutes = minutes, Times = ban.Times })
	return true
end

-- Zavolá se každou chvíli: kdo stojí u obchodníka s jeho věcí, je chycený.
function BurglaryService.Watch(places)
	places = places or spotsOfMerchants()
	for _, player in ipairs(Players:GetPlayers()) do
		local data = PlayerData.Get(player)
		local root = data and next(data.Hot) and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			for merchant, position in pairs(places) do
				if data.Hot[merchant] and (root.Position - position).Magnitude <= CATCH then
					BurglaryService.Catch(player, merchant)
				end
			end
		end
	end
end

-- Klíč k náhodnému domu, který hráč ještě nemá. Vrací jeho jméno.
function BurglaryService.FindKey(player, random)
	local data = PlayerData.Get(player)
	local free = {}
	for id in pairs(homes) do
		if data and not data.Keys[id] then
			table.insert(free, id)
		end
	end
	if #free == 0 then
		return nil
	end
	table.sort(free)
	local id = free[math.clamp(math.ceil((random or math.random)() * #free), 1, #free)]
	data.Keys[id] = true
	Economy.MarkDirty(player)
	return Homes.KeyName(id)
end

function BurglaryService.Register(prompts)
	local list = {}
	for _, prompt in ipairs(prompts) do
		local room = prompt:GetAttribute("Room")
		if room and Homes.CanRob(room) then
			table.insert(list, { Room = room, Prompt = prompt, Position = prompt.Parent.Position, Outside = prompt:GetAttribute("Outside") })
		end
	end
	for _, home in ipairs(BurglaryService.Number(list)) do
		homes[home.Id] = home
		home.Prompt:SetAttribute("Home", home.Id)
		home.Prompt.ObjectText = "House " .. home.Number
	end
	return list
end

function BurglaryService.Start()
	for _, home in ipairs(BurglaryService.Register(CollectionService:GetTagged("DoorPrompt"))) do
		plate(home)
	end
	HouseService.Locked = function(player, prompt)
		local id = prompt:GetAttribute("Home")
		if id then
			BurglaryService.Enter(player, id)
			return true
		end
		return false
	end
	HouseService.Left = function(player)
		inside[player] = nil
	end
	while true do
		task.wait(1)
		BurglaryService.Watch()
	end
end

return BurglaryService
