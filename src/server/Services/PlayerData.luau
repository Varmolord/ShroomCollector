-- Data hráčů: načtení, ukládání a zámek, aby stejná data neměly otevřené dva servery.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Classes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Classes"))

local PlayerData = {}

local STORE_NAME = "PlayerData_v1"
local ERA = 2 -- zvýšení čísla smaže postup všech hráčů (naposledy při předělávce na RPG)
local AUTOSAVE_SECONDS = 60
local LOCK_EXPIRES_SECONDS = 180 -- po pádu serveru se zámek sám uvolní
local LOAD_ATTEMPTS = 8
local LOAD_RETRY_SECONDS = 5

local TEMPLATE = {
	Era = ERA,
	Coins = 0,
	XP = 0,
	Level = 1,
	Inventory = {}, -- [id houby] = { Count, Value }
	Dex = {}, -- [id houby] = true
	Variants = {}, -- [id houby .. číslo varianty] = true
	Upgrades = {}, -- [id vylepšení] = úroveň
	Owned = {}, -- [id zboží od Shelbyho] = true
	Fish = {}, -- [id ryby] = největší chycená v cm
	Settings = {}, -- [id nastavení] = hodnota, chybějící mají výchozí (viz Settings)
	Tutorial = "", -- "" = nenabídnutý, start = rozehraný, done nebo skip
	Gears = {}, -- [uid] = kus výbavy (viz Equipment)
	Worn = {}, -- [druh] = uid nasazeného kusu
	GearSerial = 0,
	Starter = {}, -- [Weapon nebo Pack] = true, co už si hráč na začátku vyrobil u Brama a u Nettie
	Supplies = {}, -- [id] = počet (viz Supplies)
	Chests = {}, -- [truhla nebo kokon] = kdy ji hráč naposledy otevřel
	Hand = "Weapon", -- co drží: "Weapon" (nasazená zbraň), "Fist", "Rod" nebo druh kamínku
	Outfit = "", -- co má hráč na hlavě: "" = podle počasí (jen s passem AutoEquip, jinak nic), "None" = nic, jinak id od Nettie
	Jobs = {}, -- [profese] = zkušenosti (viz Professions)
	Recipes = {}, -- [jídlo] = true, nalezené recepty
	Class = "", -- právě zvolená class (viz Classes)
	Classes = {}, -- [class] = body mistrovství
	Spells = {}, -- [class] = { E, R = id kouzla, Count = kolik karet už vybral, Cards = rozdané karty }
	Offer = "", -- vylosovaná class, o které se hráč ještě nerozhodl
	Rolls = 3, -- kolik losování má hráč k dispozici
	LevelRolls = 0, -- kolik rollů už dostal za levely
	Pets = {}, -- [uid] = vylíhnutý pet (viz Pets)
	PetsOut = {}, -- uid petů, které má hráč venku
	PetSerial = 0,
	Eggs = {}, -- { Kind, Walked }, líhne se první v řadě
	SecondClass = "", -- druhá class s passem SecondClass
	Looks = { Trail = "", Aura = "" }, -- nasazený koupený vzhled (viz Premium)
	Claimed = {}, -- [pass] = true, už vydaní koupení peti
	Receipts = {}, -- naposledy vydané nákupy za Robux
	GiftDay = 0, -- kdy naposledy přišel dárek VIP
	Dust = 0, -- čarovný prach z rozebrané výbavy
	Scrolls = {}, -- [uid] = nalezený svitek (viz Scrolls)
	ScrollSerial = 0,
	Shelby = { Window = -1, Offers = {} }, -- co Shelby hráči zrovna nabízí
	Homes = {}, -- [dům] = { Open, Spots }, co je ve kterém domě k mání (viz Homes)
	Keys = {}, -- [dům] = true, klíče nalezené v bednách
	Hot = {}, -- [čí] = { [id věci] = počet }, kradené kusy v batohu
	Bans = {}, -- [obchodník] = { Until, Times }, kdo hráče chytil a dokdy s ním nemluví
	Stock = {}, -- [id zboží] = { Left, Back }, co má hráč u obchodníků rozkoupené (viz Stock)
	Market = {}, -- nabídky na tržišti: { Key, Id, Count, Value, Price }
	Loot = {}, -- [věc ze Shelbyho domečku] = kdy ji hráč naposledy vzal
	Seen = {}, -- [id biomu nebo postavy] = true, co už má hráč na mapě (viz Landmarks)
	Keep = {}, -- [id věci] = true, co si hráč zamkl, aby to omylem neprodal
	Slots = {}, -- ["1" až "9"] = co si hráč dal do rychlé lišty
	Slime = 0, -- skleničky šnečího slizu
	Quests = { Story = 1, Zones = {} }, -- Active = právě přijatý úkol, Zones = [biom] = kolik úkolů má hráč hotových
	Board = { Week = 0, Points = {} }, -- body do týdenních žebříčků (LeaderService)
	BoardClaim = {}, -- { Week, Points } skončeného týdne, který ještě nebyl vyhodnocený
	Stats = { Collected = 0, CoinsEarned = 0, Bosses = 0, Skips = 0, Throw = 0, Duels = 0 },
}

local profiles = {}
local pendingReleases = 0
local store = nil

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[key] = deepCopy(item)
	end
	return copy
end

-- Doplní do uložených dat položky, které přibyly v novější verzi hry.
local function reconcile(data, template)
	for key, default in pairs(template) do
		if data[key] == nil then
			data[key] = deepCopy(default)
		elseif type(default) == "table" and type(data[key]) == "table" then
			reconcile(data[key], default)
		end
	end
	return data
end

local function keyFor(userId)
	return "player_" .. userId
end

local function getStore()
	if not store then
		store = DataStoreService:GetDataStore(STORE_NAME)
	end
	return store
end

local function tryLoad(userId, session)
	local loaded = nil
	local ok, err = pcall(function()
		getStore():UpdateAsync(keyFor(userId), function(old)
			loaded = nil
			old = old or {}
			-- Data z dřívější éry hry se zahodí a hráč začíná znovu od levelu 1.
			if old.Data and old.Data.Era ~= ERA then
				old.Data = nil
			end
			local lock = old.Lock
			if lock and os.time() - lock.Time < LOCK_EXPIRES_SECONDS then
				return nil -- data má otevřená jiná relace
			end
			loaded = reconcile(old.Data or {}, TEMPLATE)
			if Classes.Migrate(loaded) then
				loaded.Rolls += 1 -- classy se změnily, ať si hráč může vybrat znovu
			end
			return { Data = loaded, Lock = { Id = session, Time = os.time() } }
		end)
	end)
	if not ok then
		return nil, tostring(err)
	end
	return loaded, loaded == nil and "locked" or nil
end

local function save(profile, release)
	if not profile.Persistent then
		return true
	end
	while profile.Saving do
		task.wait(0.1)
	end
	if profile.Released then
		return true
	end
	profile.Saving = true
	local lostLock = false
	local ok, err
	for attempt = 1, release and 3 or 1 do
		ok, err = pcall(function()
			getStore():UpdateAsync(keyFor(profile.UserId), function(old)
				lostLock = not (old and old.Lock and old.Lock.Id == profile.Session)
				if lostLock then
					return nil
				end
				return {
					Data = profile.Data,
					Lock = if release then nil else { Id = profile.Session, Time = os.time() },
				}
			end)
		end)
		if ok then
			break
		end
		if attempt < 3 and release then
			task.wait(2)
		end
	end
	profile.Saving = false
	if release then
		profile.Released = true
	end
	if not ok then
		warn("[PlayerData] Save failed for " .. profile.UserId .. ": " .. tostring(err))
	end
	return ok and not lostLock, lostLock
end

local function load(player)
	local session = HttpService:GenerateGUID(false)
	local reason
	for attempt = 1, LOAD_ATTEMPTS do
		local data
		data, reason = tryLoad(player.UserId, session)
		if data then
			return { Data = data, Session = session, UserId = player.UserId, Persistent = true }
		end
		if reason ~= "locked" and RunService:IsStudio() then
			warn("[PlayerData] Saving is off in Studio (" .. reason .. "). Progress will not be kept.")
			warn("[PlayerData] Turn on Game Settings > Security > Enable Studio Access to API Services.")
			return { Data = deepCopy(TEMPLATE), Session = session, UserId = player.UserId, Persistent = false }
		end
		if not player:IsDescendantOf(Players) then
			return nil
		end
		if attempt < LOAD_ATTEMPTS then
			task.wait(LOAD_RETRY_SECONDS)
		end
	end
	return nil, reason
end

function PlayerData.Get(player)
	local profile = profiles[player]
	return profile and profile.Data
end

function PlayerData.Open(player)
	local profile, reason = load(player)
	if not profile then
		-- Hráče radši odpojíme, než abychom mu přepsali postup prázdnými daty.
		if player:IsDescendantOf(Players) then
			warn("[PlayerData] Load failed for " .. player.UserId .. ": " .. tostring(reason))
			player:Kick("We couldn't load your progress. Your data is safe, please rejoin in a minute.")
		end
		return nil
	end
	if not player:IsDescendantOf(Players) then
		save(profile, true)
		return nil
	end
	profiles[player] = profile
	return profile.Data
end

function PlayerData.Close(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	profiles[player] = nil
	pendingReleases += 1
	save(profile, true)
	pendingReleases -= 1
end

-- Uloží data a pustí je jinému serveru (přenos do jiného place). Když se uložení nepovede, data zůstanou otevřená tady.
function PlayerData.Release(player)
	local profile = profiles[player]
	if not profile then
		return false
	end
	profiles[player] = nil
	pendingReleases += 1
	local ok = save(profile, true)
	pendingReleases -= 1
	if not ok and player:IsDescendantOf(Players) then
		profile.Released = false
		profiles[player] = profile
	end
	return ok
end

-- Uloží hráče hned. Vrací, jestli se to povedlo.
function PlayerData.Save(player)
	local profile = profiles[player]
	return profile ~= nil and save(profile, false) == true
end

function PlayerData.SaveAll()
	for player, profile in pairs(table.clone(profiles)) do
		task.spawn(function()
			local _, lostLock = save(profile, false)
			if lostLock and profiles[player] == profile then
				profiles[player] = nil
				player:Kick("Your progress was opened on another server. Please rejoin.")
			end
		end)
	end
end

function PlayerData.Start()
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			PlayerData.SaveAll()
		end
	end)

	game:BindToClose(function()
		for player in pairs(table.clone(profiles)) do
			task.spawn(PlayerData.Close, player)
		end
		local deadline = os.clock() + 25
		while pendingReleases > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return PlayerData
