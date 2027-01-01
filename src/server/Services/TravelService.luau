-- Cesta do kraje, který leží v jiném place: počká se na ostatní u tunelu, uloží se postup a celá skupina se přenese spolu.
-- Data se před odchodem uvolní, aby je druhý server mohl hned otevřít. Když se přenos nepovede, hráč zůstane, kde byl.
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Parties = require(Modules:WaitForChild("Parties"))
local Places = require(Modules:WaitForChild("Places"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PartyService = require(script.Parent:WaitForChild("PartyService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local TravelService = {}

TravelService.Gather = 1.5 -- jak dlouho tunel čeká na ostatní, aby skončili na stejném serveru
TravelService.Tries = 3
TravelService.Pause = 2
TravelService.Patience = 45 -- když se hráč do téhle doby nepřenese, zůstává

local MOST = 50 -- víc hráčů najednou Roblox nepřenese
local LIST_AGAIN = 30 -- po kolika sekundách se neúspěšné hledání place zopakuje

local groups = {} -- [kraj] = skupina, která u tunelu zrovna čeká
local leaving = setmetatable({}, { __mode = "k" }) -- [hráč] = { Tries, Portal }
local known, listedAt = nil, -math.huge

local function listPlaces()
	local list = {}
	local pages = AssetService:GetGamePlacesAsync()
	while true do
		for _, item in ipairs(pages:GetCurrentPage()) do
			table.insert(list, { Name = item.Name, PlaceId = item.PlaceId })
		end
		if pages.IsFinished then
			break
		end
		pages:AdvanceToNextPageAsync()
	end
	return list
end

-- PlaceId kraje, nebo nil, když pro něj hra ještě place nemá.
function TravelService.Find(zoneId)
	if not (known and known[zoneId]) and os.clock() - listedAt > LIST_AGAIN then
		listedAt = os.clock()
		local ok, result = pcall(listPlaces)
		if ok then
			known = Places.Sort(result)
		else
			warn("[TravelService] The list of places is not available: " .. tostring(result))
		end
	end
	return known and known[zoneId] or Places.Ids[zoneId]
end

function TravelService.IsLeaving(player)
	return leaving[player] ~= nil
end

local function hold(player, on)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = on
	end
end

-- Přenos se nepovedl: data se znovu otevřou a hráč se vrátí před tunel.
local function restore(player)
	local info = leaving[player]
	if not info or not player:IsDescendantOf(Players) then
		leaving[player] = nil
		return
	end
	if not PlayerData.Get(player) and not PlayerData.Open(player) then
		return -- odpojený, postup má uložený
	end
	leaving[player] = nil
	if player.Character then
		player.Character:PivotTo(info.Back)
	end
	hold(player, false)
	Remotes.Effect:FireClient(player, "TravelOver")
	Economy.Popup(player, "The tunnel is blocked right now. Try again in a moment", "warn")
	Economy.MarkDirty(player)
end

local function teleport(placeId, players, from)
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData({ From = from, Parties = PartyService.Pack(players) })
	for attempt = 1, TravelService.Tries do
		local ok, problem = pcall(function()
			TeleportService:TeleportAsync(placeId, players, options)
		end)
		if ok then
			return true
		end
		warn("[TravelService] Teleport failed: " .. tostring(problem))
		if attempt < TravelService.Tries then
			task.wait(TravelService.Pause)
		end
	end
	return false
end

local function depart(zoneId, group)
	groups[zoneId] = nil
	-- Postupy se ukládají najednou, přenese se jen ten, komu se to povedlo.
	local waiting, ready = #group.Players, {}
	for _, player in ipairs(group.Players) do
		task.spawn(function()
			if PlayerData.Release(player) and player:IsDescendantOf(Players) then
				table.insert(ready, player)
			else
				restore(player)
			end
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait(0.05)
	end
	if #ready == 0 then
		return
	end
	if not teleport(group.PlaceId, ready, group.From) then
		for _, player in ipairs(ready) do
			task.spawn(restore, player)
		end
		return
	end
	task.wait(TravelService.Patience)
	for _, player in ipairs(ready) do
		if leaving[player] and leaving[player].Group == group then
			task.spawn(restore, player)
		end
	end
end

-- Pošle hráče do jiného kraje. back = kam se postaví, kdyby to nevyšlo.
function TravelService.Go(player, zoneId, back)
	if leaving[player] then
		return false
	end
	local zone = WorldMap.Zone(zoneId)
	local placeId = TravelService.Find(zoneId)
	if not placeId then
		Economy.Popup(player, "The tunnel to " .. zone.Name .. " is still being dug. Come back later", "info")
		return false
	end
	local group = groups[zoneId]
	if not group or #group.Players >= MOST then
		group = { Players = {}, PlaceId = placeId, From = Places.Here() }
		groups[zoneId] = group
		-- Vůdce počká na zbytek party, ostatním vyskočí výzva jít za ním.
		local wait_ = PartyService.Call(player, zone.Name, zone.Level, function(other)
			local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			TravelService.Go(other, zoneId, root and root.CFrame or back)
		end) and Parties.Wait or TravelService.Gather
		task.spawn(function()
			local started = os.clock()
			task.wait(TravelService.Gather)
			while os.clock() - started < wait_ and PartyService.Pending(player) do
				task.wait(0.2)
			end
			depart(zoneId, group)
		end)
	end
	leaving[player] = { Tries = 0, Back = back, Group = group }
	table.insert(group.Players, player)
	hold(player, true)
	Remotes.Effect:FireClient(player, "Travel", { Title = zone.Name })
	return true
end

-- Volá se, jakmile má hráč otevřená data. Kdo přišel tunelem, vyjde z toho správného.
-- Kdo se připojil rovnou k někomu do kraje nad svůj level, jde domů do lesa.
function TravelService.Arrive(player)
	local here, data = Places.Here(), PlayerData.Get(player)
	if not here or not data then
		return nil
	end
	local ok, joined = pcall(function()
		return player:GetJoinData()
	end)
	-- Údaje z teleportu jdou přes klienta, proto se z nich bere jen to, ze které strany hráč přišel.
	local sent = ok and joined and joined.TeleportData
	local from = type(sent) == "table" and sent.From or nil
	PartyService.Arrive(player, type(sent) == "table" and sent.Parties or nil)
	if data.Level < WorldMap.Zone(here).Level and not (RunService:IsStudio() and not from) then
		TravelService.Go(player, Places.Start, Places.HomeFrame())
		return "home"
	end
	for _, portal in ipairs(WorldMap.Portals) do
		if portal.From == here and portal.To == from then
			return portal
		end
	end
	return nil
end

function TravelService.Start()
	-- Přenos může selhat i potom, co se zdárně odeslal.
	TeleportService.TeleportInitFailed:Connect(function(player, result, problem, placeId, options)
		local info = leaving[player]
		if not info then
			return
		end
		info.Tries += 1
		warn("[TravelService] " .. player.Name .. ": " .. tostring(result) .. " " .. tostring(problem))
		if info.Tries >= TravelService.Tries then
			restore(player)
			return
		end
		task.wait(result == Enum.TeleportResult.Flooded and 15 or TravelService.Pause)
		if leaving[player] == info and player:IsDescendantOf(Players) then
			local ok = pcall(function()
				TeleportService:TeleportAsync(placeId, { player }, options)
			end)
			if not ok then
				restore(player)
			end
		end
	end)
end

return TravelService
