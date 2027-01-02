-- Testy logiky mimo Studio: lune run tests/run
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local realTask = require("@lune/task")

local passed, failed = 0, 0
local function check(name, condition)
	if condition then
		passed += 1
	else
		failed += 1
		print("FAIL: " .. name)
	end
end

local function signal()
	local handlers = {}
	return {
		Connect = function(_, fn)
			table.insert(handlers, fn)
			return { Disconnect = function() end }
		end,
		Fire = function(...)
			for _, fn in handlers do
				fn(...)
			end
		end,
	}
end

-- Posun celého modelu Lune také neumí.
roblox.implementMethod("Model", "PivotTo", function(model, target)
	local change = target * model.PrimaryPart.CFrame:Inverse()
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CFrame = change * item.CFrame
		end
	end
end)

-- Tlačítka a sledování vlastností Lune samo neumí.
local activated = {}
roblox.implementProperty("GuiButton", "Activated", function(button)
	activated[button] = activated[button] or signal()
	return activated[button]
end)
roblox.implementProperty("NumberValue", "Changed", function()
	return signal()
end)
local guiSignals = {}
for class, names in { ProximityPrompt = { "Triggered" }, GuiObject = { "MouseEnter", "MouseLeave", "InputBegan" }, TextBox = { "FocusLost", "Focused" }, GuiButton = { "MouseButton1Down", "MouseButton1Up" }, Instance = { "Destroying" } } do
	for _, name in names do
		roblox.implementProperty(class, name, function(item)
			guiSignals[item] = guiSignals[item] or {}
			guiSignals[item][name] = guiSignals[item][name] or signal()
			return guiSignals[item][name]
		end)
	end
end

---------------------------------------------------------------- falešné prostředí Robloxu
-- Modely pro ikony, jako by je připravil WorldBuilder.
local icons = nil
local function iconFolder()
	if not icons then
		icons = roblox.Instance.new("Folder")
		local Manifest = luau.load(fs.readFile("src/tools/ModelManifest.luau"), { environment = { Vector3 = roblox.Vector3 } })()
		for name, asset in Manifest do
			local model = roblox.Instance.new("Model")
			model.Name = name
			for _, info in asset.Parts do
				local part = roblox.Instance.new("Part")
				part.Size, part.CFrame, part.Color = info.Size, roblox.CFrame.new(info.Center), roblox.Color3.fromHex(info.Color)
				part:SetAttribute("Joint", info.Joint or "Body")
				part.Parent = model
			end
			model.Parent = icons
		end
	end
	return icons
end

-- Nasadí hráči v testu obyčejný batoh. Bez něj unese jen to, co se mu vejde do kapes.
function giveBag(data)
	data.Gears.bag, data.Worn.Pack = { Base = "Satchel", Rarity = 1, Level = 1, Stats = {} }, "bag"
end

local function newWorld()
	local world = { sent = {}, storage = {}, clock = 1000, kicked = {}, failStore = false, studio = false, teleports = {} }
	local loaded = {}
	local Players = { inGame = {}, list = {}, LocalPlayer = {} }
	function Players:GetPlayers()
		return self.list
	end

	local store = {}
	function store:UpdateAsync(key, fn)
		if world.failStore then
			error("store down")
		end
		local function copy(v)
			if type(v) ~= "table" then
				return v
			end
			local r = {}
			for k, x in v do
				r[k] = copy(x)
			end
			return r
		end
		local result = fn(copy(world.storage[key]))
		if result ~= nil then
			world.storage[key] = copy(result)
		end
		return result
	end

	local remotes = setmetatable({}, {
		__index = function(_, name)
			return {
				FireClient = function(_, player, ...)
					table.insert(world.sent, { name, player, ... })
				end,
				FireAllClients = function() end,
			}
		end,
	})

	local guid = 0
	local services = {
		DataStoreService = {
			GetDataStore = function()
				return store
			end,
		},
		HttpService = {
			GenerateGUID = function()
				guid += 1
				return "guid" .. guid
			end,
		},
		Players = Players,
		RunService = {
			IsStudio = function()
				return world.studio
			end,
			Heartbeat = signal(),
			RenderStepped = signal(),
		},
		MarketplaceService = {
			UserOwnsGamePassAsync = function()
				return world.ownsPass == true
			end,
		},
		CollectionService = { AddTag = function() end, GetTagged = function() return {} end, HasTag = function(_, item, tag) return item.Tag == tag end },
		SoundService = { GetAttribute = function() end },
		ContentProvider = {},
		Lighting = roblox.Instance.new("Lighting"),
		UserInputService = { TouchEnabled = false, InputBegan = signal(), InputChanged = signal(), InputEnded = signal() },
		ProximityPromptService = {},
		StarterGui = { SetCoreGuiEnabled = function() end },
		ReplicatedFirst = { RemoveDefaultLoadingScreen = function() end },
		TeleportService = {
			TeleportInitFailed = signal(), SetTeleportGui = function() end, SetTeleportSetting = function() end, GetTeleportSetting = function() end,
			GetLocalPlayerTeleportData = function() return world.arrival end,
			TeleportAsync = function(_, placeId, players, options)
				if world.failTeleport then error("teleport down") end
				local free = true
				for _, player in players do
					free = free and (world.storage["player_" .. player.UserId] or {}).Lock == nil
				end
				table.insert(world.teleports, { placeId, players, options and options.Data, free })
			end,
		},
		AssetService = {
			GetGamePlacesAsync = function()
				return { IsFinished = true, GetCurrentPage = function() return world.places or {} end }
			end,
		},
		TweenService = {
			Create = function(_, item, _, goal)
				return {
					Play = function()
						for k, v in goal do
							item[k] = v
						end
					end,
				}
			end,
		},
	}

	local function node(folder, children)
		return setmetatable({}, {
			__index = function(_, key)
				if key == "WaitForChild" then
					return function(_, name)
						return children and children[name] or { module = folder .. "/" .. name .. ".luau" }
					end
				end
				if key == "FindFirstChild" then
					return function(_, name)
						return children and children[name]
					end
				end
				return children and children[key]
			end,
		})
	end
	services.ReplicatedStorage = node("src/shared", { Icons = iconFolder(), Modules = node("src/shared/Modules"), Remotes = remotes })

	local env = {}
	for _, name in { "Instance", "Vector2", "Vector3", "CFrame", "Color3", "UDim", "UDim2", "Enum", "TweenInfo", "BrickColor", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "Font" } do
		env[name] = roblox[name]
	end
	env.TweenInfo = { new = function(seconds) return { Time = seconds or 1 } end }
	env.game = {
		GetService = function(_, name)
			return services[name] or error("no service " .. name)
		end,
		BindToClose = function(_, fn)
			world.onClose = fn
		end,
	}
	env.workspace = { GetServerTimeNow = function() return world.clock end, GetAttribute = function(_, name) return name == "Region" and world.region or nil end }
	local fakeParams = { new = function() return {} end }
	env.RaycastParams, env.OverlapParams = fakeParams, fakeParams
	env.warn = function() end
	env.os = { time = function() return world.clock end, clock = function() return world.clock end, date = function() return { hour = 21, min = 34, sec = 12, wday = 4, day = 30, month = 12 } end }
	env.task = {
		wait = function(seconds)
			world.clock += seconds or 0
			world.waits = (world.waits or 0) + 1
			if world.waits > 5000 then
				coroutine.yield() -- nekonečné smyčky UI v testu uspíme
			end
			realTask.wait()
			return seconds
		end,
		spawn = function(fn, ...)
			return realTask.spawn(fn, ...)
		end,
		delay = function(seconds, fn) if seconds == 0.05 then fn() end end, -- staré věci po překreslení okna (Theme.Clear)
	}

	local function load(path)
		if loaded[path] == nil then
			local folder = path:match("(.+)/[^/]+$")
			local moduleEnv = table.clone(env)
			moduleEnv.script = { Parent = node(folder) }
			moduleEnv.require = function(target)
				return load(type(target) == "table" and target.module or world.modulePaths[target.Name])
			end
			local data = path:gsub("%.luau$", ".json")
			if fs.isFile(data) then
				loaded[path] = serde.decode("json", fs.readFile(data))
				return loaded[path]
			end
			loaded[path] = luau.load(fs.readFile(path), { debugName = path, environment = moduleEnv })()
		end
		return loaded[path]
	end
	world.load, world.env, world.services = load, env, services

	function world.join(id)
		local player = { UserId = id, Name = "P" .. id }
		function player:IsDescendantOf()
			return Players.inGame[player] == true
		end
		function player:Kick(reason)
			world.kicked[player] = reason
			Players.inGame[player] = nil
		end
		function player:FindFirstChild() end
		local attributes = {}
		function player:SetAttribute(name, value) attributes[name] = value end
		function player:GetAttribute(name) return attributes[name] end
		Players.inGame[player] = true
		table.insert(Players.list, player)
		return player
	end
	function world.leave(player)
		Players.inGame[player] = nil
	end
	return world
end

local S = "src/server/Services/"
local V0 = roblox.Vector3.new

---------------------------------------------------------------- ukládání
do
	local w = newWorld()
	local PD = w.load(S .. "PlayerData.luau")
	local a, b = w.join(1), w.join(2)
	PD.Open(a)
	PD.Open(b)
	PD.Get(a).Coins = 500
	check("hráči nesdílejí data", PD.Get(b).Coins == 0)
	w.leave(a)
	PD.Close(a)
	check("zámek se po odchodu uvolní", w.storage.player_1.Lock == nil)
	local again = w.join(1)
	PD.Open(again)
	check("postup se načte zpět", PD.Get(again).Coins == 500)

	-- Druhý server drží data: hráč nesmí dostat prázdný profil.
	local w2 = newWorld()
	w2.storage.player_9 = { Data = { Coins = 77 }, Lock = { Id = "jiny", Time = w2.clock + 1e6 } }
	local PD2 = w2.load(S .. "PlayerData.luau")
	local c = w2.join(9)
	check("zamčená data se neotevřou", PD2.Open(c) == nil and w2.kicked[c] ~= nil)
	check("zamčená data zůstanou nedotčená", w2.storage.player_9.Data.Coins == 77 and w2.storage.player_9.Lock.Id == "jiny")

	-- Starý zámek po pádu serveru vyprší a chybějící položky se doplní.
	w2.storage.player_8 = { Data = { Era = 2, Coins = 5 }, Lock = { Id = "mrtvy", Time = w2.clock - 500 } }
	local d = w2.join(8)
	local data = PD2.Open(d)
	check("starý zámek vyprší", data ~= nil and data.Coins == 5 and data.Level == 1 and data.Stats.Bosses == 0)

	-- Postup z doby před RPG se smaže.
	w2.storage.player_7 = { Data = { Coins = 5000, Level = 40, Gears = { g1 = {} }, Market = { {} } } }
	local g = w2.join(7)
	local fresh = PD2.Open(g)
	check("stará éra začíná od nuly", fresh.Coins == 0 and fresh.Level == 1 and next(fresh.Gears) == nil and #fresh.Market == 0)
	w2.leave(g)
	PD2.Close(g)
	check("a stará data jsou přepsaná", w2.storage.player_7.Data.Level == 1 and w2.storage.player_7.Data.Era == 2)

	-- Výpadek úložiště.
	local w3 = newWorld()
	w3.failStore = true
	local PD3 = w3.load(S .. "PlayerData.luau")
	local e = w3.join(3)
	check("při výpadku se hráč odpojí", PD3.Open(e) == nil and w3.kicked[e] ~= nil)
	w3.studio = true
	local f = w3.join(4)
	check("ve Studiu se dá hrát bez ukládání", PD3.Open(f) ~= nil and w3.kicked[f] == nil)

	-- Jiný server mezitím data převzal: starší verze je nesmí přepsat.
	w.storage.player_2.Lock = { Id = "novy", Time = w.clock }
	w.storage.player_2.Data.Coins = 999
	PD.SaveAll()
	realTask.wait(0.05)
	check("ztracený zámek nic nepřepíše", w.storage.player_2.Data.Coins == 999)
	check("ztracený zámek hráče odpojí", w.kicked[b] ~= nil and PD.Get(b) == nil)
end

---------------------------------------------------------------- places
do
	local w = newWorld()
	local Places, WM = w.load("src/shared/Modules/Places.luau"), w.load("src/shared/Modules/WorldMap.luau")
	check("bez rozdělení stojí všechny kraje v jednom place", Places.Here() == nil and Places.Has("Frost") and Places.Has("Forest"))
	local sorted = Places.Sort({ { Name = "ShroomCollector", PlaceId = 1 }, { Name = "Shroom Collector - frost ridge", PlaceId = 2 }, { Name = "Sun Canyon", PlaceId = 3 } })
	check("places se poznají podle jména", sorted.Forest == 1 and sorted.Frost == 2 and sorted.Canyon == 3 and sorted.Beach == nil)
	check("nejasný start se nehádá", Places.Sort({ { Name = "A", PlaceId = 1 }, { Name = "B", PlaceId = 2 } }).Forest == nil)
	for _, zone in WM.Zones do
		w.region = zone.Id
		local x, z = Places.Home()
		check("kraj má kde začít " .. zone.Id, WM.ZoneAt(x, z) == zone and Places.Has(zone.Id) and (zone.Id == "Forest" or not Places.Has("Forest")))
		if zone.Id ~= "Forest" then
			local entry = Places.Entry(zone.Id)
			check("domů se chodí tunelem z nižšího kraje " .. zone.Id, entry.Level < zone.Level and entry.From == zone.Id)
		end
	end

	-- Cesta mezi dvěma servery nad stejným úložištěm.
	w.region = "Forest"
	w.places = { { Name = "ShroomCollector", PlaceId = 11 }, { Name = "Frost Ridge", PlaceId = 22 } }
	local later = {}
	w.env.task.delay = function(_, fn, ...) table.insert(later, table.pack(fn, ...)) end
	local function flush()
		local list = later
		later = {}
		for _, item in list do realTask.spawn(item[1], table.unpack(item, 2, item.n)) end
		realTask.wait(0.1)
	end
	w.env.Instance = { new = function(class)
		if class == "TeleportOptions" then
			return { SetTeleportData = function(self, data) self.Data = data end }
		end
		return roblox.Instance.new(class)
	end }
	local PD, Travel, Tunnel = w.load(S .. "PlayerData.luau"), w.load(S .. "TravelService.luau"), w.load(S .. "TunnelService.luau")
	-- Čekání na přenos v testu neběží, hráči prostě odejdou.
	Travel.Patience = 0
	local function portal(id) for _, item in WM.Portals do if item.Id == id then return item end end end
	local a, b, c = w.join(1), w.join(2), w.join(3)
	for _, player in { a, b, c } do PD.Open(player) end
	PD.Get(a).Level, PD.Get(b).Level, PD.Get(c).Level = 5, 5, 1
	PD.Get(a).Coins = 321
	check("bez levelu se tunelem neprojde", not Tunnel.Enter(c, portal("ForestFrost")) and not Travel.IsLeaving(c))
	check("tunel do kraje bez place je zavřený", not Tunnel.Enter(a, portal("ForestGrove")) and not Travel.IsLeaving(a))
	w.clock += 10
	PD.Get(a).Level = 5
	check("tunel vezme hráče", Tunnel.Enter(a, portal("ForestFrost")) and Travel.IsLeaving(a))
	check("a počká na kamaráda", Tunnel.Enter(b, portal("ForestFrost")) and #w.teleports == 0)
	check("dvakrát najednou odejít nejde", not Travel.Go(a, "Frost"))
	flush()
	local sent = w.teleports[1]
	check("skupina odejde spolu do správného place", #w.teleports == 1 and sent[1] == 22 and #sent[2] == 2 and sent[3].From == "Forest")
	check("data jsou uložená a volná pro druhý server", sent[4] and w.storage.player_1.Data.Coins == 321)
	realTask.wait(0.1)
	check("kdo se nepřenesl, dostane data zpátky", PD.Get(a) ~= nil and PD.Get(a).Coins == 321 and not Travel.IsLeaving(a))

	w.clock += 10
	w.failTeleport = true
	check("další pokus", Tunnel.Enter(a, portal("ForestFrost")))
	flush()
	realTask.wait(0.2)
	check("neúspěšný přenos nechá hráče ve hře i s postupem", #w.teleports == 1 and PD.Get(a) ~= nil and PD.Get(a).Coins == 321 and not Travel.IsLeaving(a) and w.kicked[a] == nil)
	w.failTeleport = false
	w.clock += 10
	w.failStore = true
	Tunnel.Enter(a, portal("ForestFrost"))
	flush()
	realTask.wait(0.2)
	check("bez uložení se nikam nejde", #w.teleports == 1 and PD.Get(a) ~= nil and PD.Get(a).Coins == 321)
	w.failStore = false

	-- Příchod na druhé straně.
	w.region = "Frost"
	function a:GetJoinData() return { TeleportData = { From = "Forest" } } end
	function c:GetJoinData() return {} end
	function b:GetJoinData() return { TeleportData = { From = 5 } } end
	PD.Get(a).Level = 5
	check("vyjde se správným tunelem", Travel.Arrive(a).Id == "FrostForest")
	check("cizí údaje z teleportu nic nerozbijí", Travel.Arrive(b) == nil)
	check("kdo nemá level, jde domů", Travel.Arrive(c) == "home" and Travel.IsLeaving(c))
	flush()
	check("a míří do startovního place", w.teleports[#w.teleports][1] == 11)
end

---------------------------------------------------------------- ekonomika
do
	local w = newWorld()
	local PD, E = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau")
	local p = w.join(1)
	local data = PD.Open(p)
	giveBag(data)
	check("sběr červené houby", E.Collect(p, "Red", 10) and data.Inventory.Red.Count == 1)
	check("odměna za objev jen jednou", data.Coins == 20 and E.Collect(p, "Red", 10) and data.Coins == 20)
	check("houba nad úroveň se nedá sebrat", not E.Collect(p, "Rainbow", 500))
	for _ = 1, 40 do
		E.Collect(p, "Red", 10)
	end
	check("batoh má limit", data.Inventory.Red.Count == 20)
	local before = data.Coins
	local expected = math.floor(200 * w.load("src/shared/Modules/Progression.luau").SellMultiplier({}, data.Level) + 0.5)
	check("prodej", E.SellAll(p, "Mushrooms") == expected and data.Coins == before + expected and next(data.Inventory) == nil)
	check("prázdný batoh nic nevydělá", E.SellAll(p, "Mushrooms") == 0)
	data.Coins = 80
	check("nákup", E.Buy(p, "Backpack") and data.Coins == 0 and data.Upgrades.Backpack == 1)
	check("nákup bez peněz", not E.Buy(p, "Backpack") and data.Upgrades.Backpack == 1)
	check("neplatné vstupy od klienta", not E.Buy(p, "Hack") and not E.Buy(p, nil) and not E.Buy(p, {}))
	data.Coins, data.Upgrades.Speed = 1e12, 12
	check("maximum vylepšení", not E.Buy(p, "Speed") and data.Coins == 1e12)
	data.Level, data.XP = 1, 0
	E.AddXP(p, 100000)
	check("víc úrovní najednou", data.Level > 10 and data.XP >= 0)
end

---------------------------------------------------------------- spawner, boss, společná houba
do
	local w = newWorld()
	local Spawner = w.load(S .. "MushroomSpawner.luau")
	local Boss = w.load(S .. "BossHandler.luau")
	local Gather = w.load(S .. "GatherHandler.luau")
	local WorldMap = w.load("src/shared/Modules/WorldMap.luau")
	local MushroomData = w.load("src/shared/Modules/MushroomData.luau")
	local config = WorldMap.Zones[1]

	local function sample(upgrades, pass, counts)
		local result = {}
		for i = 1, 20000 do
			local id = Spawner.Choose(config.Mushrooms, counts or {}, upgrades, pass, (i - 0.5) / 20000)
			result[id] = (result[id] or 0) + 1
		end
		return result
	end
	local base, lucky, pass = sample({}, false), sample({ Luck = 15 }, false), sample({}, true)
	check("spawnují se všechny druhy", base.Red and base.Moss and base.Click and base.Golden)
	check("štěstí přidá vzácné houby", lucky.Golden > base.Golden * 1.5 and lucky.Red < base.Red)
	check("gamepass přidá vzácné houby", pass.Golden > base.Golden)
	check("plný druh se přeskočí", sample({}, false, { Red = 60 }).Red == nil)
	local full = {}
	for _, entry in config.Mushrooms do
		full[entry.id] = entry.max
	end
	check(
		"plné pole nic nevybere",
		Spawner.Choose(config.Mushrooms, full, {}, false, 0.5) == nil
	)

	for _, zone in WorldMap.Zones do
		local reachable = false
		for _, entry in zone.Mushrooms do
			check("houba v zóně existuje: " .. entry.id, MushroomData[entry.id] ~= nil)
			reachable = reachable or MushroomData[entry.id].Level <= zone.Level
		end
		check("v zóně jde hned něco sbírat: " .. zone.Id, reachable)
	end
	local function onBridge(x, z)
		for _, bridge in WorldMap.Bridges do
			local mx, mz = (bridge.From.X + bridge.To.X) / 2, (bridge.From.Z + bridge.To.Z) / 2
			if math.sqrt((x - mx) ^ 2 + (z - mz) ^ 2) < 25 then return true end
		end
		return false
	end
	local areas = {}
	for _, zone in WorldMap.Zones do
		areas[zone.Id] = zone.Area
		check("střed zóny leží v zóně: " .. zone.Id, WorldMap.ZoneAt(zone.X, zone.Z) == zone and WorldMap.Height(zone.X, zone.Z) > WorldMap.WaterLevel)
		if zone.Distance > 0 then
			local x, z = WorldMap.Entrance(zone, 12)
			check("vstup vede do zóny: " .. zone.Id, WorldMap.ZoneAt(x, z) == zone)
			-- Cesta do zóny nesmí vést skrz zónu, která se otevírá až později.
			local blocked = false
			for along = 0, zone.Distance, 5 do
				local px, pz = WorldMap.PathPoint(zone.Path, along)
				blocked = blocked or WorldMap.ZoneAt(px, pz).Level > zone.Level
			end
			check("cesta do " .. zone.Id .. " nevede skrz zamčenou zónu", not blocked)
			check("zóna není malá: " .. zone.Id, zone.Area > 2.5e6)
		end
	end
	check("les je aspoň třikrát větší než dřív a největší ze všech", areas.Forest > 3 * math.pi * 380 ^ 2 and areas.Forest >= math.max(areas.Frost, areas.Beach))
	check("v bažině jsou tůně", (function()
		local pools = 0
		for x = 2950, 3450, 12 do
			for z = 2950, 3450, 12 do
				if WorldMap.Height(x, z) < WorldMap.WaterLevel - 1 then
					pools += 1
				end
			end
		end
		return pools > 40
	end)())
	check("ve vesnici nic neroste", WorldMap.GrowingAreaAt(10, 10) == nil)
	do
		local Rule, open = w.load(S .. "MushroomSpawner.luau"), 0
		for x = -400, 400, 10 do
			for z = -400, 400, 10 do
				if Rule.MayGrow(x, z, 3) then
					open += 1
					if WorldMap.InTown(x, z, 12) or WorldMap.Path(x, z) < 12 then check("houba roste ve vesnici nebo na cestě", false) end
				end
			end
		end
		check("v lese zbývá dost místa pro houby", open > 2000)
		local edge = Rule.Origin(roblox.Vector3.new(30, 4, -40))
		check("z vesnice se hledá na kraji lesa", not WorldMap.InTown(edge.X, edge.Z, 37) and edge.Magnitude < 260 and edge.Z < 0 and Rule.Origin(roblox.Vector3.new(500, 4, 0)).X == 500)
	end
	check("hned za vesnicí rostou lesní houby", WorldMap.GrowingAreaAt(-200, 60).Id == "Forest")
	-- Kraje jsou oddělené světy, chodí se mezi nimi tunely.
	local TunnelS, PDt = w.load(S .. "TunnelService.luau"), w.load(S .. "PlayerData.luau")
	check("tunely vedou tam i zpátky", #WorldMap.Portals == 26)
	for _, portal in WorldMap.Portals do
		local name, half = portal.Id, WorldMap.Zone(portal.From)
		check("tunel leží ve svém kraji " .. name, WorldMap.ZoneAt(portal.X, portal.Z).Id == portal.From and portal.Pair.From == portal.To and portal.Pair.To == portal.From and portal.Pair.Pair == portal)
		local exit = TunnelS.Exit(portal)
		check("kdo z tunelu vyjde, nespadne do něj zpátky " .. name, TunnelS.At(exit.Position) == nil and WorldMap.Path(exit.X, exit.Z) < 8)
		check("do otvoru se dojde po rovině " .. name, TunnelS.At(roblox.Vector3.new(portal.X, WorldMap.Height(portal.X, portal.Z) + 3, portal.Z)) == portal and math.abs(WorldMap.Height(portal.Out.X, portal.Out.Z) - portal.Height) < 5)
		check("za tunelem je skála " .. name, WorldMap.Height(portal.X - portal.Nx * 32, portal.Z - portal.Nz * 32) > portal.Height + 20)
		check("u tunelu nic neroste " .. name, not WorldMap.IsClear(portal.X, portal.Z, 2) and not WorldMap.IsClear(portal.Out.X, portal.Out.Z, 2) and half ~= nil)
	end
	local Cycle, MoodUi = w.load("src/shared/Modules/DayCycle.luau"), w.load("src/client/Ui/Mood.luau")
	local before, jump = Cycle.Clock(0), 0
	for second = 1, 900 do
		local clock = Cycle.Clock(second)
		jump = math.max(jump, (clock - before) % 24)
		before = clock
	end
	check("čas běží plynule", jump < 0.1)
	check("v poledne je den a o půlnoci noc", Cycle.Night(12) == 0 and Cycle.Night(0) == 1 and Cycle.Night(18.5) > 0 and Cycle.Night(18.5) < 1)
	for _, zone in WorldMap.Zones do
		check("zóna má svou náladu: " .. zone.Id, MoodUi.Zones[zone.Id] ~= nil and MoodUi.Mix(zone.Id, 1, { GearGoggles = zone.Id == "Swamp" or nil }).Density < 0.62)
	end
	-- Každý brod přes řeku musí mít most a most musí ležet nad vodou.
	check("řeky mají mosty", #WorldMap.Bridges >= 4)
	for index, bridge in WorldMap.Bridges do
		check("most " .. index .. " je nad vodou", bridge.From.Height > WorldMap.WaterLevel + 2 and bridge.To.Height > WorldMap.WaterLevel + 2)
		check("most " .. index .. " není moc strmý", math.abs(bridge.From.Height - bridge.To.Height) < 16)
	end
	for index, path in WorldMap.Paths do
		local wet, steepest, previous = 0, 0, nil
		for along = 0, path.Stop do
			local x, z = WorldMap.PathPoint(path, along)
			if WorldMap.Height(x, z) < WorldMap.WaterLevel then
				wet += onBridge(x, z) and 0 or 1
			end
			local height = WorldMap.Height(x, z)
			if previous and not onBridge(x, z) and WorldMap.ZoneAt(x, z) == WorldMap.ZoneAt(WorldMap.PathPoint(path, along - 1)) then
				steepest = math.max(steepest, math.abs(height - previous))
			end
			previous = height
		end
		check("cesta nevede vodou bez mostu: " .. path.Name .. " " .. wet, wet == 0)
		check("cesta je schůdná: " .. path.Name .. " " .. steepest, steepest < 1)
	end
	-- Ani vedlejší cesty nevedou vodou, přes řeku je vždycky most.
	do
		local wet = {}
		for _, points in WorldMap.Roads do
			for index = 1, #points - 1 do
				local a, b = points[index], points[index + 1]
				for part = 0, 2 do
					local x, z = a.X + (b.X - a.X) * part / 3, a.Z + (b.Z - a.Z) * part / 3
					if WorldMap.Height(x, z) < WorldMap.WaterLevel and not onBridge(x, z) then table.insert(wet, WorldMap.ZoneAt(x, z).Id .. " " .. math.floor(x) .. " " .. math.floor(z)) end
				end
			end
		end
		check("žádná cesta nevede vodou: " .. table.concat(wet, ", "), #wet == 0)
	end
	local placed = {}
	for _, zone in WorldMap.Zones do
		for _, entry in zone.Mushrooms do
			placed[entry.id] = true
		end
	end
	for id, mushroom in MushroomData do
		check("druh někde roste: " .. id, placed[id])
		check("druh má platné rozsahy: " .. id, mushroom.MinValue < mushroom.MaxValue and mushroom.RewardData.XP.Min < mushroom.RewardData.XP.Max)
	end
	check("vesnice je rovná", math.abs(WorldMap.Height(0, 0)) < 0.01 and math.abs(WorldMap.Height(30, 25)) < 0.01)
	-- Po obvodu krajů jsou hory (nebo moře), nikde se nedá vyhlédnout do prázdna.
	for _, zone in WorldMap.Zones do
		local gaps = 0
		for step = -95, 95 do
			local side = zone.Half * step / 100
			for _, at in { { side, 30 - zone.Half }, { side, zone.Half - 30 }, { 30 - zone.Half, side }, { zone.Half - 30, side } } do
				local height = WorldMap.Height(zone.CX + at[1], zone.CZ + at[2])
				gaps += (zone.Id ~= "Beach" or at[2] < 0) and height > WorldMap.WaterLevel and height < 60 and WorldMap.RiverDistance(zone.CX + at[1], zone.CZ + at[2]) > 130 and 1 or 0
			end
		end
		check("kraj je uzavřený: " .. zone.Id .. " " .. gaps, gaps == 0)
	end
	check("v zimě jsou hory", WorldMap.Height(WorldMap.Zones[2].X, WorldMap.Zones[2].Z) > 40)

	local ranks = Boss.Rank({ [{ UserId = 1 }] = 35, [{ UserId = 2 }] = 60, [{ UserId = 3 }] = 5 })
	check("odměna za bosse podle podílu", ranks[1].Player.UserId == 2 and ranks[1].Share == 0.6 and ranks[2].Share == 0.35 and ranks[3].Share == 0.05)
	check("pořadí se přenese do Boss UI", (function() local rows = w.load("src/client/Ui/BossBar.luau").Parse(Boss.Encode(ranks)); return #rows == 3 and rows[1].UserId == 2 and rows[1].Damage == 60 end)())
	local grows = {}
	for _, zone in WorldMap.Zones do
		for _, entry in zone.Mushrooms do
			check("houba roste jen v jednom biomu: " .. entry.id, grows[entry.id] == nil)
			grows[entry.id] = zone.Id
		end
	end
	for id in MushroomData do check("houba někde roste: " .. id, grows[id] ~= nil) end

	check("sám za 60 s", Gather.Advance(59.75, 1, 5, 0.25) == 60)
	check("ve třech třikrát rychleji", Gather.Advance(0, 3, 5, 1) == 3)
	check("prázdný kruh chladne", Gather.Advance(1, 0, 5, 1) == 0)
	print("vzorek spawnu bez vylepšení:", base.Red, base.Moss, base.Click, base.Golden)

end

---------------------------------------------------------------- UI se sestaví ve všech stavech
do
	local w = newWorld()
	local gui = roblox.Instance.new("ScreenGui")
	local Panels, Hud = w.load("src/client/Ui/Panels.luau"), w.load("src/client/Ui/Hud.luau")
	local Theme = w.load("src/client/Ui/Theme.luau")
	local bought = nil
	local toggle, update = Panels.Create(gui, function(_, id)
		bought = id
	end)
	local hud = Hud.Create(gui, toggle, function() end)
	local state = {
		Coins = 1234567, XP = 30, XPNeeded = 100, Level = 3, Count = 20, Capacity = 20, SellMultiplier = 1.2,
		Inventory = { Red = { Count = 17, Value = 200 }, Iced = { Count = 1, Value = 70 }, Blueberry = { Count = 1, Value = 12 }, Acorn = { Count = 1, Value = 20 } },
		Dex = { Red = true, Iced = true }, Upgrades = { Speed = 12 }, RarityPass = false,
	}
	state.Quest = { Kind = "Collect", Target = "Red", Goal = 20, Progress = 17 }
	hud.Update(state)
	check("úkol je vidět", gui.Quest.Visible and not gui.QuestTab.Visible)
	activated[gui.Quest:FindFirstChild("Hide", true)].Fire()
	hud.Update(state)
	check("úkol jde schovat", not gui.Quest.Visible and gui.QuestTab.Visible)
	activated[gui.QuestTab].Fire()
	check("úkol jde zase ukázat", gui.Quest.Visible and not gui.QuestTab.Visible)
	hud.UpdateHealth(100, 100)
	hud.UpdateHealth(42, 100)
	check("životy a místo v batohu jsou vidět", gui.Vitals.Left.Health.Text == "42" and gui.Hud.Purse.Pack.Text == "Bag 20 / 20")
	check("oblouk jen když není plný", Hud.Missing(42, 100) and not Hud.Missing(100, 100))
	hud.UpdateHealth(42, 100) hud.UpdateEnergy(100, 100)
	check("každý oblouk se ukazuje zvlášť", gui.Vitals.Left:IsA("CanvasGroup") and gui.Vitals.Right.Energy.Text == "100")
	hud.UpdateTarget({ Name = "Grumpy Squirrel", Level = 7, Model = "Squirrel", HP = 12, MaxHP = 90 })
	check("nepřítel nahoře", gui.Target.Visible and gui.Target.Board.Title.Text == "Grumpy Squirrel")
	hud.TickTarget(roblox.Vector3.zero)
	check("bez boje zmizí", not gui.Target.Visible)
	do
		local MiniMap = w.load("src/client/Ui/MiniMap.luau")
		local mini = MiniMap.Create(gui)
		mini.Update({ Seen = { Porcini = true } })
		mini.Place(roblox.Vector3.new(0, 5, 0), 1)
		check("minimapa zná kraj", mini.Root.Place.Caption.Text == "Mosswood Forest" and mini.Root.Plate.View.Land.Visible)
		mini.Place(roblox.Vector3.new(0, 1500, 0), 1)
		check("uvnitř mapu neukazuje", mini.Root.Place.Caption.Text == "Inside" and not mini.Root.Plate.View.Land.Visible)
		check("body drží v kruhu", MiniMap.Spot(10, 0, 0, 0) ~= nil and MiniMap.Spot(400, 0, 0, 0) == nil)
	end
	check("okna mají tlačítka, obchod ne", gui.Hud:FindFirstChild("Bag") and gui.Hud:FindFirstChild("Map") and gui.Hud:FindFirstChild("Settings") and not gui.Hud:FindFirstChild("Shop"))
	check("plody jsou samy v lište", gui.Status.Slot1.Face.Count.Text == "1" and gui.Status.Slot2.Face.Count.Text == "1" and gui.Status.Slot3.Face.Count.Text == "")
	update(state)
	local Motion = w.load("src/client/Ui/Motion.luau")
	local function window(name) return gui:FindFirstChild("Panel" .. name) end
	for _, name in { "Shop", "Dex", "Map" } do
		toggle(name)
		check("panel " .. name, Motion.IsOpen(window(name)) and #window(name).Body:GetDescendants() > 20)
	end
	check("otevřené je jen jedno okno", not Motion.IsOpen(window("Dex")) and not Motion.IsOpen(window("Shop")))
	toggle("Shop")
	activated[window("Shop"):FindFirstChild("Merchant", true)].Fire()
	check("tlačítko nákupu", bought == "Merchant")
	toggle("Dex")
	activated[window("Dex"):FindFirstChild("Void", true)].Fire()
	check("neobjevená houba se neprozradí", window("Dex").Body.Detail:FindFirstChildWhichIsA("TextLabel").Text == "Undiscovered")
	-- Mapa: neobjevené se neukazuje, přiblížení, výběr postavy a cesta k ní.
	state.Seen = { Forest = true, Nettie = true, Shelby = true }
	update(state)
	toggle("Map")
	local map = window("Map").Body.Map
	local pins, land = map.Window.Pins, map.Clip.Ground
	check("les není v cestování dvakrát", pins:FindFirstChild("Forest") == nil)
	check("na mapě jsou jen objevené postavy", pins:FindFirstChild("Nettie") and pins:FindFirstChild("Shelby") and not pins:FindFirstChild("Finn") and not pins:FindFirstChild("TraderFrost"))
	check("tunel do neobjeveného kraje je bez jména", pins.Frost:FindFirstChild("Caption", true).Text == "? ? ?")
	activated[pins.Grove].Fire()
	check("do neznámého kraje se cestovat nedá", window("Map"):FindFirstChild("Travel", true) == nil and window("Map").Body.Detail.Title.Text == "Undiscovered place")
	check("výběr mapu nepřestaví", window("Map").Body.Map == map)
	state = table.clone(state)
	state.Seen = { Forest = true, Nettie = true, Shelby = true, Grove = true, Frost = true }
	state.Level = 5
	update(state)
	check("po objevení má jméno", pins.Frost:FindFirstChild("Caption", true).Text == "Frost Ridge")
	check("zamčený kraj ukazuje level", window("Map"):FindFirstChild("Locked", true) ~= nil)
	local UIS, V3 = w.services.UserInputService, roblox.Vector3.new
	local Beat = w.services.RunService.Heartbeat
	local buttons = map.Buttons
	check("zdálky nejsou postavy vidět, jen Shelby", not pins.Nettie.Visible and pins.Shelby.Visible and pins.Village.Visible)
	for _ = 1, 8 do activated[buttons.In].Fire() end
	for _ = 1, 60 do Beat.Fire(0.05) end
	check("přiblížení ukáže detaily", land.Size.X.Scale > 8 and pins.Nettie.Visible and not pins.Village.Visible and #land.Fine:GetChildren() > 0)
	for _ = 1, 12 do activated[buttons.Out].Fire() end
	for _ = 1, 80 do Beat.Fire(0.05) end
	check("oddálení skončí na celé mapě", math.abs(land.Size.X.Scale - 1) < 0.01 and math.abs(land.Position.X.Scale) < 0.01)
	activated[pins.Village].Fire()
	activated[window("Map").Body.Detail.Scroll.People.Nettie].Fire()
	for _ = 1, 60 do Beat.Fire(0.05) end
	check("klepnutí na známou postavu k ní přiblíží", window("Map").Body.Detail.Title.Text == "Nettie" and land.Size.X.Scale > 5)
	activated[window("Map"):FindFirstChild("Travel", true)].Fire()
	check("cestování k postavě", bought == "Nettie")
	toggle("Map")
	activated[pins.Village].Fire()
	activated[window("Map"):FindFirstChild("Travel", true)].Fire()
	check("cestování do vesnice", bought == "Village")
	check("po cestě se mapa zavře", not Motion.IsOpen(window("Map")))
	state.Seen = nil
	state.Inventory, state.RarityPass = {}, true
	update(state)
	toggle("Dex")
	do
		local one, two = window("Dex"), window("Map")
		Motion.Close(one) Motion.Close(two)
		Motion.Open(one)
		Motion.Swap(function() Motion.Open(two) Motion.Close(one) end)
		check("záložky se přepnou hned a bez animace", two.Visible and Motion.IsOpen(two) and not one.Visible and not Motion.IsOpen(one))
		Motion.Close(two)
		Motion.Open(one)
	end
	-- Každá věc, která může být v batohu, má barvu vzácnosti a jde nakreslit.
	do
		local BV, TH, IT = w.load("src/client/Ui/BagView.luau"), w.load("src/client/Ui/Theme.luau"), w.load("src/shared/Modules/Items.luau")
		for _, id in BV.Order do
			check("věc jde nakreslit do batohu: " .. id, rawget(TH.Rarity, IT.Get(id).Rarity) ~= nil and pcall(BV.Tile, { Name = id, Parent = roblox.Instance.new("Frame") }, id, { Count = 1 }, function() end))
		end
	end
	-- Kolečko a tažení: místo pod myší zůstane na místě a pohled neujede za okraj.
	do
		local lone = w.load("src/client/Ui/MapView.luau").Create({ Size = roblox.UDim2.fromOffset(500, 500), Parent = gui })
		lone.Bounds = function() return roblox.Vector2.new(100, 50), roblox.Vector2.new(500, 500) end
		local Input = roblox.Enum.UserInputType
		local function under(px, py) return lone.X + (px - 0.5) / lone.Zoom, lone.Y + (py - 0.5) / lone.Zoom end
		local x, y = under(0.7, 0.4)
		for _ = 1, 5 do UIS.InputChanged.Fire({ UserInputType = Input.MouseWheel, Position = V3(450, 250, 1) }) end
		local x2, y2 = under(0.7, 0.4)
		check("kolečko přibližuje k myši", lone.Zoom > 3 and math.abs(x - x2) < 1e-6 and math.abs(y - y2) < 1e-6)
		UIS.InputChanged.Fire({ UserInputType = Input.MouseWheel, Position = V3(20, 250, 1) })
		check("mimo mapu kolečko nic nedělá", math.abs(lone.Zoom - 1.28 ^ 5) < 1e-6)
		guiSignals[lone.Frame.Window.Surface].InputBegan.Fire({ UserInputType = Input.MouseButton1, Position = V3(300, 300, 0) })
		UIS.InputChanged.Fire({ UserInputType = Input.MouseMovement, Position = V3(300, 300, 0) })
		local before = lone.X
		UIS.InputChanged.Fire({ UserInputType = Input.MouseMovement, Position = V3(250, 300, 0) })
		check("tažení posouvá mapu", math.abs(lone.X - before - 0.1 / lone.Zoom) < 1e-6)
		for step = 1, 60 do UIS.InputChanged.Fire({ UserInputType = Input.MouseMovement, Position = V3(250 - step * 50, 300, 0) }) end
		check("za okraj to nejde", lone.X <= 1 - 0.5 / lone.Zoom + 1e-9)
		UIS.InputEnded.Fire({ UserInputType = Input.MouseButton1 })
		local stay = lone.X
		UIS.InputChanged.Fire({ UserInputType = Input.MouseMovement, Position = V3(900, 300, 0) })
		check("po puštění se nehýbe", lone.X == stay)
		-- V jiném kraji mapa ukazuje jen jeho cedulky tunelů a místa.
		local WM = w.load("src/shared/Modules/WorldMap.luau")
		local list = { { Id = "Village", Name = "Village", Level = 1, Color = roblox.Color3.new() } }
		for _, zone in WM.Zones do if zone.Distance > 0 then table.insert(list, zone) end end
		local seen = { Nettie = true, TraderFrost = true, Kingdom = true }
		lone.Show(list, { Level = 5, Seen = seen }, "Village", function() end)
		local pinned = lone.Frame.Window.Pins
		check("mapa lesa ukazuje čtyři tunely a vesnici", pinned:FindFirstChild("Frost") and pinned:FindFirstChild("Canyon") and pinned:FindFirstChild("Beach") and pinned:FindFirstChild("Grove") and pinned:FindFirstChild("Village") and not pinned:FindFirstChild("Kingdom") and pinned:FindFirstChild("Nettie") and not pinned:FindFirstChild("TraderFrost"))
		check("mapa se přepne na jiný kraj", lone.SetZone(WM.Zone("Frost")) and not lone.SetZone(WM.Zone("Frost")) and lone.Zone().Id == "Frost")
		lone.Show(list, { Level = 5, Seen = seen }, "Frost", function() end)
		check("mapa zimy ukazuje jen zimu", pinned:FindFirstChild("Village") and pinned:FindFirstChild("Kingdom") and pinned:FindFirstChild("Starfall") and not pinned:FindFirstChild("Canyon") and not pinned:FindFirstChild("Nettie") and pinned:FindFirstChild("TraderFrost"))
		lone.SetZone(WM.Zone("Forest"))
		lone.Frame:Destroy()
	end
	-- Prodej: peněženka čeká na mince a nakonec ukazuje přesně to, co server.
	local Payout = w.load("src/shared/Modules/Payout.luau")
	hud.StartSale(Payout.Plan(900), 900)
	state.Coins += 900
	hud.Update(state)
	check("mince v letu", gui.Flights ~= nil)
	-- Shelbyho obchod.
	local goods = {}
	local shop = w.load("src/client/Ui/TraderShop.luau").Create(gui, function(name, id) goods[name] = id or true end)
	state.Inventory = { Blueberry = { Count = 3, Value = 40 }, Red = { Count = 1, Value = 9 } }
	state.Owned, state.Slime, state.Coins = {}, 0, 5000
	state.Gears, state.Worn = {}, {}
	state.Shelby = { Window = 1, Offers = w.load("src/shared/Modules/TraderGoods.luau").Roll(12) }
	state.Shelby.Offers[2].Left = 0
	shop.Update(state)
	shop.Open()
	local stall = gui.TraderShop
	activated[stall:FindFirstChild("Buy1", true)].Fire()
	check("nákup z nabídky", goods.buyOffer == 1 and stall:FindFirstChild("Clock", true) ~= nil)
	check("vyprodané se nekupuje", activated[stall:FindFirstChild("Buy2", true)] == nil)
	check("houby u Shelbyho nejsou", stall:FindFirstChild("Red", true) == nil and stall:FindFirstChild("Blueberry", true) ~= nil)
	activated[stall:FindFirstChild("SellAll", true)].Fire()
	check("prodej plodů", goods.sell.Kind == "Goods" and goods.sell.Items == nil and not Motion.IsOpen(stall))
	local openQuest = w.load("src/client/Ui/QuestDialog.luau").Create(gui, function(name) goods.quest = name end)
	openQuest({ Mode = "offer", Text = "Hello", Task = "Collect 10x Red shroom", Kind = "Collect", Target = "Red", Progress = 0, Goal = 10, Coins = 5, XP = 5 })
	activated[gui.QuestDialog:FindFirstChild("Confirm", true)].Fire()
	check("přijetí úkolu v dialogu", goods.quest == "quest" and not Motion.IsOpen(gui.QuestDialog))
	check("formát čísel", Theme.Number(1234567) == "1.2M" and Theme.Number(12500) == "12,500" and Theme.Number(999) == "999")
	w.load("src/client/Ui/Effects.luau").CreatePopups(gui)("Test", "good")
end

---------------------------------------------------------------- biomy: podnebí, výbava, včely, zadavatelé, efekty
do
	local w = newWorld()
	w.services.CollectionService.GetTagged = function() return {} end
	local M = "src/shared/Modules/"
	local PD, E, Q = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau"), w.load(S .. "QuestService.luau")
	local Climate, Gear, Givers, Quests = w.load(M .. "Climate.luau"), w.load(M .. "Gear.luau"), w.load(M .. "QuestGivers.luau"), w.load(M .. "Quests.luau")
	local Map, Items, Mushrooms, Spawning = w.load(M .. "WorldMap.luau"), w.load(M .. "Items.luau"), w.load(M .. "MushroomData.luau"), w.load(M .. "Spawning.luau")
	local Auras, Fruits, Manifest = w.load(M .. "Auras.luau"), w.load(M .. "FruitModels.luau"), w.load("src/tools/ModelManifest.luau")
	local GS, Foes, Enemies = w.load(S .. "GearService.luau"), w.load(M .. "EnemyData.luau"), w.load(S .. "EnemyService.luau")

	-- Podnebí
	local frost = Climate.At("Frost", 0)
	local function lasts(info, factor)
		local comfort, seconds = 100, 0
		while comfort > 0 and seconds < 5000 do
			comfort, seconds = Climate.Step(comfort, info, factor, false, 0.5), seconds + 0.5
		end
		return seconds
	end
	check("zima dojde za daný čas", math.abs(lasts(frost, 1) - frost.Seconds) < 1)
	check("šála pomáhá a čepice víc", lasts(frost, 2.5) > lasts(frost, 1) * 2.4 and lasts(frost, 7) > lasts(frost, 2.5) * 2)
	check("u ohně se hráč zahřeje", Climate.Step(50, frost, 1, true, 1) > 50 and Climate.Step(99, nil, 1, false, 5) == 100)
	check("v noci poušť nepálí, sopka ano", Climate.At("Canyon", 1) == nil and Climate.At("Canyon", 0) ~= nil and Climate.At("Volcano", 1) ~= nil and Climate.At("Forest", 0) == nil)
	check("z obchodu se dá dojít aspoň kousek", GS.HasRelief(Map.Givers.Frost.X, 5, Map.Givers.Frost.Z, "Cold") and not GS.HasRelief(9999, 5, 0, "Cold") and GS.HasRelief(9999, -20, 0, "Heat") and not GS.HasRelief(9999, -20, 0, "Cold"))

	-- Výbava
	local p = w.join(1)
	local data = PD.Open(p)
	local root = { Position = roblox.Vector3.new(500, 5, 500) }
	p.Character = { FindFirstChild = function() return root end }
	data.Coins = 100000
	check("na dálku Nettie neprodá", not GS.Buy(p, "Scarf"))
	root.Position = roblox.Vector3.new(Map.Nettie.X, 5, Map.Nettie.Z)
	for _, item in Gear.List do
		local before = data.Coins
		check("koupě výbavy: " .. item.Id, GS.Buy(p, item.Id) and data.Coins == before - item.Cost and not GS.Buy(p, item.Id))
		check("výbava má model: " .. item.Id, Manifest["Gear" .. item.Id] ~= nil)
	end
	check("neplatná výbava", not GS.Buy(p, "Hack") and not GS.Buy(p, nil) and not GS.Buy(p, {}))
	check("nosí se to nejlepší pro dané místo", GS.Choose(data.Owned, "Frost") == "FurHat" and GS.Choose(data.Owned, "Volcano") == "IceCrown" and GS.Choose(data.Owned, "Swamp") == "Firefly" and GS.Choose(data.Owned, "Forest") == nil and GS.Wearing(p, { Outfit = "", Owned = data.Owned }, "Frost") == nil and GS.Wearing(p, { Outfit = "Scarf", Owned = data.Owned }, "Frost") == "Scarf" and GS.Choose(data.Owned, "Forest", true) == "Veil")

	-- Včely
	check("klobouk zeslabí žihadla", Enemies.Bite(Foes.Bee, { Owned = {} }) == Foes.Bee.BiteDamage and Enemies.Bite(Foes.Bee, data) == Foes.Bee.BiteDamage and Enemies.Bite(Foes.Bee, data, "Veil") == Foes.Bee.BiteDamage / 4 and Enemies.Bite(Foes.Ant, data) == Foes.Ant.BiteDamage)
	check("včelám se dá utéct sprintem, ne chůzí", Foes.Bee.ChaseSpeed > 16 and Foes.Bee.ChaseSpeed < 25)
	local coins = data.Coins
	do
		-- Sklad: po vyprodání běží časovač, pak je zase plno.
		local St = w.load("src/shared/Modules/Stock.luau")
		local store = { Stock = {} }
		for index = 1, St.Goods.Jar.Max do
			check("sklad ubývá", St.Left(store, "Jar", 100) == St.Goods.Jar.Max + 1 - index)
			St.Take(store, "Jar", 100)
		end
		local left, back = St.Left(store, "Jar", 101)
		check("vyprodáno běží odpočet", left == 0 and back == 100 + St.Goods.Jar.Refill and St.Left(store, "Jar", back - 1) == 0 and St.Left(store, "Jar", back) == St.Goods.Jar.Max)
		check("výbava se doplňuje déle než věci na výrobu", St.Goods.BambooRod.Refill > St.Goods.Pot.Refill and St.Goods.Mat.Refill > St.Goods.Jar.Refill and St.Clock(125) == "2:05")
		local rope, sword = { Kind = "Supply", Id = "Rope", Left = 1 }, { Kind = "Gear", Left = 1 }
		St.TakeOffer(rope, 50)
		St.TakeOffer(sword, 50)
		check("Shelby doplní zásoby, výbavu ne", St.OfferLeft(rope, 60) == 0 and St.OfferLeft(rope, 50 + St.Trader.Rope) == 1 and St.OfferLeft(sword, 99999) == 0)
		data.Stock = { Jar = { Left = 0, Back = os.time() + 60 } }
		check("vyprodané skleničky nejdou koupit", not GS.BuyJars(p) and data.Coins == coins)
		data.Stock = {}
	end
	check("skleničky se kupují po třech", GS.BuyJars(p) and data.Supplies.Jar == 3 and data.Coins == coins - 120)
	data.Coins = 5
	check("bez mincí nic", not GS.BuyJars(p) and data.Supplies.Jar == 3)
	data.Coins = coins
	for index = 1, 12 do
		check("včela se drží roje", w.load("src/client/Ui/Bees.luau").Path(index, index * 7.3).Magnitude < 6.5)
	end

	-- Co kde roste
	local grows = {}
	for zone, info in Spawning.Zones do
		grows[zone] = {}
		for _, plant in info.Plants do
			grows[zone][plant[1]] = true
			check("rostlina má model: " .. plant[1], Manifest[plant[1]] ~= nil or Fruits ~= nil)
		end
	end
	for bush, id in Spawning.Bushes do
		check("keř má plod: " .. bush, Items.Get(id) ~= nil and (id == "Blueberry" or Fruits.Has(id)))
	end

	-- Zadavatelé: jeden pro každou zónu a chtějí jen to, co v jejich kraji opravdu je.
	local Folk = w.load("src/client/Ui/Folk.luau")
	for _, zone in Map.Zones do
		if zone.Id ~= "Forest" then
			local giver = Givers.Get(zone.Id)
			check("zóna má zadavatele: " .. zone.Id, giver ~= nil and giver.Id == zone.Id and Map.Givers[zone.Id] ~= nil and Manifest[giver.Model] ~= nil and Folk.Acts[zone.Id] ~= nil)
			check("zadavatel stojí ve své zóně: " .. zone.Id, Map.ZoneAt(Map.Givers[zone.Id].X, Map.Givers[zone.Id].Z).Id == zone.Id)
			for index, quest in giver.Quests do
				local fine = quest.Target == "BeeHoney" and (Spawning.Hives[zone.Id] or 0) > 0 or quest.Kind == "Boss" and zone.Boss ~= nil
				for _, spawn in zone.Mushrooms or {} do
					fine = fine or spawn.id == quest.Target
				end
				for bush, id in Spawning.Bushes do
					fine = fine or id == quest.Target and grows[zone.Id][bush] == true
				end
				for _, fruit in w.load(M .. "Materials.luau").TreeFruit do fine = fine or fruit == quest.Target end
				check("úkol je z vlastního kraje: " .. zone.Id .. " " .. index .. " " .. quest.Target, fine)
			end
		end
	end
	do
		local spot = Map.Givers.Frost
		root.Position = roblox.Vector3.new(spot.X, 5, spot.Z)
		data.Level, data.Inventory, data.Quests.Active = 40, {}, nil
		giveBag(data)
		Q.Talk(p, "Frost")
		check("úkol od tučňačky", Q.Respond(p, "Frost") and data.Quests.Active.Giver == "Frost" and data.Quests.Active.Target == "Snowcap")
		check("jinému zadavateli úkol odevzdat nejde", not Q.Respond(p, "Forest") and not Q.Respond(p, "Swamp") and not Q.Respond(p, {}))
		data.Upgrades = {}
		for _ = 1, data.Quests.Active.Goal do E.Collect(p, "Snowcap", 5) end
		check("odměna od tučňačky a další úkol v pořadí", Q.Respond(p, "Frost") and data.Quests.Zones.Frost == 1 and data.Quests.Story == 1)
		check("další úkol", Q.Respond(p, "Frost") and data.Quests.Active.Target == "Frostberry")
		check("úkolu se jde vzdát", Q.Drop(p) and data.Quests.Active == nil and not Q.Drop(p) and data.Quests.Zones.Frost == 1)
	end

	-- Postavy: klouby jsou na modelu, nic neuletí a každá se hýbe jinak.
	local seen = {}
	for id in Folk.Acts do
		local model = Manifest["Folk" .. id] and (id == "Velvet" or id == "Nettie" or id == "Bram" or id == "Mabel" or id == "Finn") and "Folk" .. id or Givers.Get(id).Model
		local known = { Eyes = true }
		for _, info in Manifest[model].Parts do known[info.Joint or "Body"] = true end
		-- Drobnosti, které k postavě přidá WorldBuilder.
		for name in ("Thread Leather OldLine Bobber Line Fish Ring Tongs Grip Ladle Pour"):gmatch("%S+") do known[name] = true end
		for index = 1, 8 do for _, name in { "Stitch", "Spark", "Drop", "Tail" } do known[name .. index] = true end end
		local trace, ok, lost = "", true, ""
		for step = 0, 90 do
			local joints, body = Folk.Solve(id, step / 9, step % 30 / 30, 0.3)
			for name, joint in joints do
				if not known[name] then lost ..= name .. " " end
				local at = joint.CFrame.Position
				ok = ok and at.X == at.X and at.Magnitude < 25
			end
			trace ..= string.format("%.1f %.2f ", joints.Head.CFrame.Position.Magnitude * 10, body.CFrame.Position.Y)
		end
		check("postava má klouby: " .. id .. " " .. lost, lost == "")
		check("postavě nic neuletí: " .. id, ok)
		check("postava se hýbe po svém: " .. id, seen[trace] == nil)
		seen[trace] = true
	end

	-- Efekty: trvají podle vzácnosti a šéfové víc.
	check("vzácnější houba působí déle", Auras.Duration("Witch") > Auras.Duration("Toxic") and Auras.Duration("Toxic") > 3)
	do
		-- Klik ve špatnou chvíli má následek: oblak spor, nebo poryv větru.
		local Ch, Smoke = w.load("src/shared/Modules/Challenges.luau"), w.load("src/client/Ui/Smoke.luau")
		for id, challenge in Ch.List do
			if challenge.Kind == "Timing" then
				local status = Auras.StatusOf(id)
				check("chyba u houby má následek: " .. id, challenge.Hurt or challenge.Gust or status and Auras.IsBad(status))
			end
		end
		check("spory oslepí na pár vteřin", Ch.List.Puffball.Puff and Auras.StatusOf("Puffball").Blind and Auras.Duration("Puffball") >= 4 and Auras.Duration("Puffball") <= 8)
		check("ke konci se pohled vyjasní", Smoke.Cover(5) == 1 and Smoke.Cover(0.6) == 0.5 and Smoke.Cover(0) == 0)
		local screen = roblox.Instance.new("ScreenGui")
		local blind = Smoke.Create(screen)
		blind({ { Status = Auras.StatusOf("Puffball"), Left = 3 } })
		local dark = screen.Spores.Visible
		blind({})
		check("kouř přes obrazovku se ukáže a zmizí", dark and not screen.Spores.Visible)
	end
	check("špatné efekty se poznají", Auras.IsBad(Auras.StatusOf("Witch")) and not Auras.IsBad(Auras.StatusOf("Heart")))

	-- Obrazovka: odpočet, pruh zimy, obchod a rozhovor s někým jiným.
	local gui = roblox.Instance.new("ScreenGui")
	local hud = w.load("src/client/Ui/Hud.luau").Create(gui, function() end, function() end)
	local now = w.env.workspace:GetServerTimeNow()
	p:SetAttribute("Effects", Auras.Encode({ { Id = "Witch", Until = now + 20, Total = 40 }, { Id = "Golden", Until = now + 5, Total = 30 } }))
	check("efekty se načtou", #Auras.Effects(p) == 2)
	hud.UpdateEffects(Auras.Effects(p))
	hud.UpdateEffects({ { Id = "FireStar", Status = Auras.StatusOf("FireStar"), Left = 200, Total = 240, Until = now + 200 }, { Id = "FireCoal", Status = Auras.StatusOf("FireCoal"), Left = 200, Total = 240, Until = now + 200 } })
	check("bonus od ohně má ikonu věci, která ho dala", gui.Status.Effects.FireStar.Plate.Icon:GetAttribute("Icon") == "StarPowder" and gui.Status.Effects.FireCoal.Plate.Icon:GetAttribute("Fruit") == "Coal")
	local function who(id) return id == 7 and { UserId = 7, DisplayName = "Nikol" } or nil end
	hud.UpdateThanks("FireStar,7", who)
	check("nabídne se poděkování", gui.Status.Thank.Visible and gui.Status.Thank.Caption.Text == "Thank Nikol for the star powder")
	hud.UpdateThanks("FireStar,8", who)
	check("kdo odešel, tomu se neděkuje", not gui.Status.Thank.Visible)
	hud.UpdateEffects({})
	hud.UpdateThanks("FireStar,7", who)
	check("bez bonusu taky ne", not gui.Status.Thank.Visible)
	hud.UpdateComfort("Cold", 60)
	check("pruh zimy je vidět", gui:FindFirstChild("Comfort", true).Visible)
	hud.UpdateComfort("Heat", 0)
	hud.UpdateComfort("Heat", 100)
	check("plná výdrž se neukazuje", not gui:FindFirstChild("Comfort", true).Visible)
	local sent = {}
	local shop = w.load("src/client/Ui/GearShop.luau").Create(gui, function(name, id) sent[name] = id or true end, function() end)
	shop.Update({ Coins = 1000, Owned = { GearScarf = true } })
	shop.Open()
	activated[gui.GearShop:FindFirstChild("StrawHat", true):FindFirstChild("Buy", true)].Fire()
	check("nákup u Nettie", sent.buyGear == "StrawHat")
	sent.buyGear = nil
	for _, id in { "Scarf", "Firefly" } do
		local button = activated[gui.GearShop:FindFirstChild(id, true):FindFirstChild("Buy", true)]
		if button then button.Fire() end
	end
	check("koupené se znovu nekupuje", sent.buyGear ~= "Scarf")
	for _, id in Items.GoodsOrder do
		check("věc nemá stejné id jako houba: " .. id, Mushrooms[id] == nil and Items.Get(id).Name ~= nil)
	end
	local open = w.load("src/client/Ui/QuestDialog.luau").Create(gui, function(name, id) sent[name] = id or true end)
	open({ Mode = "offer", Giver = "Swamp", Talking = "Swamp", Text = "Hm", Task = "x", Kind = "Collect", Target = "Red", Progress = 0, Goal = 10, Coins = 5, XP = 5 })
	check("v dialogu je správné jméno", gui.QuestDialog:FindFirstChild("Speaker", true).Text == Givers.Get("Swamp").Name)
	activated[gui.QuestDialog:FindFirstChild("Confirm", true)].Fire()
	check("úkol jde správné postavě", sent.quest == "Swamp")
	open({ Mode = "busy", Giver = "Frost", Talking = "Swamp", Text = "Hm", Task = "x", Kind = "Collect", Target = "Red", Progress = 0, Goal = 10, Coins = 5, XP = 5 })
	activated[gui.QuestDialog:FindFirstChild("Drop", true)].Fire()
	check("vzdát úkol z dialogu", sent.dropQuest == true)
end

---------------------------------------------------------------- postavy a tvorové
do
	local w = newWorld()
	local V, CF = roblox.Vector3.new, roblox.CFrame.new
	local Manifest = luau.load(fs.readFile("src/tools/ModelManifest.luau"), { environment = { Vector3 = roblox.Vector3 } })()
	local Traders, Puppet = w.load("src/shared/Modules/Traders.luau"), w.load("src/client/Ui/Puppet.luau")
	check("Shelby má ulitu a Inka schované mušle", not Traders.IsLoose("Shell") and Traders.IsLoose("Shell2"))
	for _, info in Manifest.Trader.Parts do
		check("na Shelbym nic nechybí: " .. (info.Joint or "Body"), not Traders.IsLoose(info.Joint))
	end
	local model = roblox.Instance.new("Model")
	local function add(name, clear, joint)
		local part = roblox.Instance.new("Part")
		part.Name, part.Size, part.CFrame, part.Transparency = name, V(4, 6, 4), CF(0, 3, 0), clear
		part:SetAttribute("Joint", joint)
		part.Parent = model
		return part
	end
	local solid, body, coin = add("Solid", 1), add("Coat", 0), add("Coin", 1, "Coin1")
	local parts = {}
	Puppet.Collect(model, CF(), parts)
	check("neviditelná zábrana zůstane neviditelná", parts[solid] == nil and parts[body] ~= nil and parts[coin] ~= nil)
	local Creatures, Squirrel = w.load("src/client/Ui/Creatures.luau"), w.load("src/client/Ui/Squirrel.luau")
	local joints = {}
	for _, info in Manifest.Squirrel.Parts do joints[info.Joint or "Body"] = true end
	for _, action in { "Eat", "Throw", "Bite", "none" } do
		for step = 0, 30 do
			local pose = Squirrel.Pose(step * 0.2, step / 30, step * 0.13, action ~= "none" and action or nil, step * 0.03)
			for joint, at in pose do
				check("veverka má kloub " .. joint, (joints[joint] or joint:find("^Ear") ~= nil) and at.Position.Magnitude < 12)
			end
			for joint in joints do
				check("kloub veverky se hýbe: " .. joint, joint == "Nut" or pose[joint] ~= nil)
			end
		end
	end
	check("veverka v klidu jí a při útoku ne", Creatures.SquirrelAction(nil, 0, 3) == "Eat" and Creatures.SquirrelAction(nil, 0, 1) == nil and Creatures.SquirrelAction("Throw", 0.2, 9) == "Throw")
	local Enemies = w.load("src/shared/Modules/EnemyData.luau")
	check("kanec je větší a silnější než veverka", Enemies.Boar.Body > 1.2 and Enemies.Boar.HP > Enemies.Squirrel.HP * 2 and Enemies.Boar.BiteDamage > Enemies.Squirrel.BiteDamage and Enemies.Boar.ChaseSpeed < 25)
end

---------------------------------------------------------------- vloupání do domů
do
	local w = newWorld()
	local M, S = "src/shared/Modules/", "src/server/Services/"
	w.env.task.delay = function(_, fn) fn() end
	local Homes, Interiors, Items, Fruits = w.load(M .. "Homes.luau"), w.load(M .. "Interiors.luau"), w.load(M .. "Items.luau"), w.load(M .. "FruitModels.luau")
	local PD, E, Houses, Burglary, Market = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau"), w.load(S .. "HouseService.luau"), w.load(S .. "BurglaryService.luau"), w.load(S .. "MarketService.luau")
	local Slime, Death = w.load(S .. "SlimeService.luau"), w.load(S .. "DeathService.luau")
	for _, id in Items.HouseholdOrder do
		check("věc z domácnosti má model: " .. id, Fruits.Has(id) and #Fruits.Create(id):GetChildren() >= 4 and Items.Category(id) == "Items")
	end
	for room, owner in Homes.Owners do
		check("majitel domu existuje: " .. room, Homes.Merchants[owner] ~= nil)
	end
	for id, merchant in Homes.Merchants do
		for _, item in merchant.Goods do check("zboží obchodníka existuje: " .. id .. " " .. item, Items.Get(item) ~= nil) end
	end
	check("laciná věc za minutu, vzácná skoro za hodinu", Homes.Respawn("BreadLoaf") < 700 and Homes.Respawn("Worm") == 60 and Homes.Respawn("JewelBox") == 3600 and Homes.Respawn("Goblet") > Homes.Respawn("OldBook"))
	local robbable = 0
	for room, info in Interiors.Rooms do
		if Homes.CanRob(room) then
			robbable += 1
			local list = Homes.Spots(room)
			check("v domě je co hledat: " .. room, #list >= 2 and #list <= Homes.Most)
			for index, spot in list do
				local x, z = spot.At.Position.X, spot.At.Position.Z
				check("kořist leží uvnitř: " .. room .. index, math.abs(x) < info.Width / 2 and math.abs(z) < info.Depth / 2)
			end
		end
	end
	check("vykrást jde většina domů", robbable == 18)

	local p, q = w.join(1), w.join(2)
	PD.Open(p)
	PD.Open(q)
	local data, other = PD.Get(p), PD.Get(q)
	local here = V0(0, 3, 0)
	local function body() return { PivotTo = function() end, FindFirstChild = function(_, name) return name == "HumanoidRootPart" and { Position = here } or nil end, FindFirstChildOfClass = function() return nil end } end
	p.Character, q.Character = body(), body()
	local CFrame = roblox.CFrame
	local function prompt(room, x, z)
		local attributes = { Room = room, Outside = CFrame.new(x, 3, z) }
		return { Parent = { Position = V0(x, 4, z), CFrame = CFrame.new(x, 4, z) }, GetAttribute = function(_, name) return attributes[name] end, SetAttribute = function(_, name, value) attributes[name] = value end }
	end
	local doors = { prompt("HomeCottage", 60, 0), prompt("Tannery", -40, 0), prompt("Townhouse", 0, 90), prompt("Cottage", 10, 10), prompt("Stable", 5, 5) }
	Burglary.Register(doors)
	check("domy mají čísla od návsi ven", doors[2]:GetAttribute("Home") == "Forest1" and doors[1]:GetAttribute("Home") == "Forest2" and doors[3]:GetAttribute("Home") == "Forest3" and doors[1].ObjectText == "House 2")
	check("chaloupka ani stáj zámek nemají", doors[4]:GetAttribute("Home") == nil and doors[5]:GetAttribute("Home") == nil)
	local function last(kind)
		for index = #w.sent, 1, -1 do
			if w.sent[index][1] == "Effect" and w.sent[index][3] == kind then return w.sent[index][4] end
		end
	end
	check("z dálky se dveře neotevřou", not Burglary.Enter(p, "Forest1"))
	here = V0(-40, 3, 4)
	check("bez šperháku zamčeno", not Burglary.Enter(p, "Forest1") and last("LockPick") == nil)
	data.Inventory = { Branch = { Count = 1, Value = 5 } }
	data.Supplies.Nails = 2
	check("šperháky z hřebíků a větvičky", Slime.MakeLockpick(p) and data.Supplies.Lockpick == 2 and data.Supplies.Nails == nil and data.Inventory.Branch == nil and not Slime.MakeLockpick(p))
	check("zámek jde zkusit", Burglary.Enter(p, "Forest1") and last("LockPick").Number == 1 and last("LockPick").Hard)
	check("moc rychle to nejde", not Burglary.Pick(p, "Open"))
	Burglary.Enter(p, "Forest1")
	check("zlomený šperhák je pryč", Burglary.Pick(p, "Break") and data.Supplies.Lockpick == 1)
	w.clock += 3
	check("zámek povolí a hráč je uvnitř", Burglary.Pick(p, "Open") and last("Loot") ~= nil and last("Loot").Room == "Tannery" and data.Homes.Forest1.Open ~= nil)
	local count = #Homes.Spots("Tannery")
	check("všude něco je", #last("Loot").Spots == count)
	here = Interiors.Origin("Tannery") + V0(0, 3, 0)
	local near = function(index) here = Interiors.Origin("Tannery") + Homes.Spots("Tannery")[index].At.Position end
	check("nesmysl ukrást nejde", not Burglary.Steal(p, 99) and not Burglary.Steal(p, "x") and not Burglary.Steal(q, 1))
	for index = 1, count do
		near(index)
		check("krádež " .. index, Burglary.Steal(p, index) and not Burglary.Steal(p, index))
	end
	local stolen = 0
	for _, part in data.Hot.Nettie do stolen += part end
	check("všechno je označené jako Nettiino", stolen == count)
	check("vybraný dům je zavřený", data.Homes.Forest1.Open == nil and Homes.ShutUntil(data.Homes.Forest1) > w.env.os.time())
	here = V0(-40, 3, 4)
	check("do vybraného domu to nejde", not Burglary.Enter(p, "Forest1"))
	for _, entry in data.Homes.Forest1.Spots do entry.Back = w.env.os.time() - 1 end
	check("s první novou věcí zase ano", Burglary.Enter(p, "Forest1"))

	-- Kradené nikdo nekoupí, na tržišti značka zmizí až u kupce.
	data.Inventory = { Blueberry = { Count = 5, Value = 50 }, OldBook = { Count = 1, Value = 55 } }
	data.Hot = { House = { Blueberry = 3, OldBook = 1 } }
	check("prodají se jen poctivé", E.SellAll(p, "Goods") > 0 and data.Inventory.Blueberry.Count == 3 and data.Inventory.OldBook.Count == 1 and Homes.Stolen(data.Hot, "Blueberry") == 3)
	check("kradené zůstalo", E.SellAll(p, "Goods") == 0)
	local value, hot = E.Take(p, "Blueberry", 2, true)
	check("značka jde s věcí", value == 20 and hot.House == 2 and Homes.Stolen(data.Hot, "Blueberry") == 1)
	E.Put(q, "Blueberry", 2, value)
	check("kupec ji má čistou", Homes.Stolen(other.Hot, "Blueberry") == 0)
	local bag = { Blueberry = { Count = 2, Value = 20, Hot = { House = 1 } } }
	Death.Empty(q, bag)
	check("sebrané ze země zůstává kradené", other.Inventory.Blueberry.Count == 4 and Homes.Stolen(other.Hot, "Blueberry") == 1)

	-- Nettie pozná svoje věci a pokaždé se zlobí déle.
	data.Inventory = { LeatherRoll = { Count = 3, Value = 480 }, Plate = { Count = 1, Value = 30 } }
	data.Hot, data.Bans = { Nettie = { LeatherRoll = 2 }, House = { Plate = 1 } }, {}
	local stand = { Nettie = V0(0, 3, 0) }
	here = V0(40, 3, 0)
	Burglary.Watch(stand)
	check("zdálky zloděje nevidí", data.Hot.Nettie ~= nil)
	here = V0(6, 3, 0)
	Burglary.Watch(stand)
	check("zblízka ho chytí a vezme si jen svoje", data.Hot.Nettie == nil and data.Inventory.LeatherRoll.Count == 1 and data.Inventory.Plate.Count == 1 and data.Hot.House.Plate == 1)
	check("deset minut zavřeno", last("Caught").Minutes == 10 and last("Caught").Items[1].Count == 2 and math.abs(Homes.Banned(data, "Nettie", w.env.os.time()) - 600) <= 1 and E.Refused(p, "Nettie") and not E.Refused(p, "Finn") and not E.Refused(q, "Nettie"))
	data.Hot.Nettie = { LeatherRoll = 1 }
	Burglary.Watch(stand)
	check("podruhé dvacet", last("Caught").Minutes == 20 and data.Bans.Nettie.Times == 2 and Homes.Minutes(9) == 60)
	data.Bans.Nettie.Until = w.env.os.time() - 1
	check("pak je zase otevřeno", not E.Refused(p, "Nettie"))

	-- Klíč z bedny.
	here = V0(60, 3, 4)
	data.Supplies.Lockpick = nil
	local name = Burglary.FindKey(p, function() return 0.5 end)
	check("klíč k domu 2", name == "Key to house 2" and data.Keys.Forest2 and Homes.KeyName("Kingdom4") == "Key to house 4 (Kingdom)")
	check("s klíčem rovnou dovnitř", Burglary.Enter(p, "Forest2") and last("LockKey").Number == 2 and last("Loot").Room == "HomeCottage")
	Burglary.FindKey(p)
	Burglary.FindKey(p)
	check("všechny klíče už má", Burglary.FindKey(p) == nil)

	-- Nápisy u dveří a pravidla zámku.
	local Burglar, Lock = w.load("src/client/Ui/Burglar.luau"), w.load("src/client/Ui/LockPick.luau")
	check("nápisy", Burglar.Label({ Homes = { A = { Shut = 160 } } }, "A", 100) == "Locked for 1:00" and Burglar.Label({ Homes = { A = { Open = 160 } } }, "A", 100) == "Enter" and Burglar.Label({ Keys = { A = true } }, "A", 1) == "Unlock with your key" and Burglar.Label({ Supplies = { Lockpick = 1 } }, "A", 1) == "Pick the lock" and Burglar.Label({}, "A", 1) == "Locked")
	check("šperhák sedí jen na svém místě", Lock.Fit(0.5, 0.5) == 1 and Lock.Fit(1.1, 0.5) < 0.6 and Lock.Fit(3, 0.5) == 0 and Lock.Fit(0.66, 0.5, true) < 1 and Lock.Fit(0.66, 0.5) == 1)
	local function try(fit)
		local lock, time = { Turn = 0, Strain = 0 }, 0
		while time < 9 do
			time += 1 / 60
			local result = Lock.Step(lock, fit, true, 1 / 60)
			if result then return result, time end
		end
	end
	local good, goodTime = try(1)
	local bad, badTime = try(0.3)
	check("dobře chycený se otočí, špatně praskne", good == "Open" and goodTime > 1.3 and bad == "Break" and badTime < 1.5)
	local lock = { Turn = 0.5, Strain = 0.5 }
	for _ = 1, 60 do Lock.Step(lock, 1, false, 1 / 60) end
	check("puštěný zámek se vrátí", lock.Turn == 0 and lock.Strain == 0)
end

---------------------------------------------------------------- zboží na stojanech
do
	local w = newWorld()
	local M, S = "src/shared/Modules/", "src/server/Services/"
	local root = roblox.Instance.new("Folder")
	pcall(roblox.implementMethod, "Folder", "GetServerTimeNow", function() return w.clock end)
	w.env.workspace = root
	w.env.task.spawn = function() end
	local C = roblox.CFrame
	local displays = {}
	local HOMES = { Bram = C.new(17.6, 0.4, 1.4), Nettie = C.new(-7, 0.2, 15), Mabel = C.new(-1, 0.2, 15.4), Finn = C.new(-3.8, 1.18, 26) * C.Angles(0, math.rad(90), 0) }
	for id, home in HOMES do
		local model = roblox.Instance.new("Model")
		model:SetAttribute("Shop", id)
		model:SetAttribute("House", C.new(100, 2, 50))
		model:SetAttribute("Home", C.new(100, 2, 50) * home)
		table.insert(displays, model)
	end
	w.services.CollectionService.GetTagged = function(_, tag) return tag == "Wares" and displays or {} end
	local Wares, Forging, Equipment, Items = w.load(M .. "Wares.luau"), w.load(M .. "Forging.luau"), w.load(M .. "Equipment.luau"), w.load(M .. "Items.luau")
	local PD, E, Service, Homes = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau"), w.load(S .. "WaresService.luau"), w.load(M .. "Homes.luau")
	for id, shop in Wares.Shops do
		local kinds = {}
		for level = 1, 60, 3 do
			for _ = 1, 12 do
				local good = Wares.Roll(id, level)
				check("zboží dává smysl: " .. id, good.Cost >= 10 and good.Cost % 10 == 0 and (good.Item and Equipment.Valid(good.Item) and shop.Kinds[Equipment.Bases[good.Item.Base].Kind] ~= nil and good.Cost > Equipment.Worth(good.Item) or good.Id and Items.Get(good.Id) ~= nil))
				check("zboží má model a jméno: " .. Wares.Look(good), (id == "Finn" or Wares.Build(Wares.Look(good)) ~= nil) and #Wares.Name(Wares.Look(good)) > 2)
				kinds[Wares.Look(good)] = true
			end
		end
		local count = 0
		for _ in kinds do count += 1 end
		check("pokaždé něco jiného: " .. id, count >= 4)
		check("kus je na stojanu dřív, než začne další", shop.Done < shop.Every and #shop.Slots > shop.First)
	end
	-- Nikdo neskáče, k věcem dojde na dosah a hotový kus skončí přesně tam, kam ho server položí.
	local HOUSE = C.new(100, 2, 50)
	for id, shop in Wares.Shops do
		local bram = id == "Bram"
		local stand = bram and Forging.Stand or function(t, seat) return Forging.Visit(id, t, seat) end
		for slot in shop.Slots do
			local look = bram and "WoodSword" or next(shop.Ids) or "TrailPack"
			local seat = Wares.Seat(id, slot, look, roblox.Vector3.new(1, 1.5, 0.5), HOUSE, HOUSE * HOMES[id])
			local place, turn = stand(0, seat)
			local smooth, step = true, 1 / 30
			for t = step, shop.Every - step, step do
				local p, a = stand(t, seat)
				local delta = (a - turn + math.pi) % (math.pi * 2) - math.pi
				smooth = smooth and p.X == p.X and (p - place).Magnitude < 0.5 and math.abs(delta) < 0.5
				place, turn = p, a
			end
			check("neskáče: " .. id .. " " .. slot, smooth and place.Magnitude < 0.01)
			local at = bram and Forging.Ware(shop.Done - 0.01, seat) or Forging.Parcel(id, shop.Done, seat)
			local goal = HOUSE * Wares.Spot(id, slot, look, roblox.Vector3.new(1, 1.5, 0.5))
			check("věc skončí na svém místě: " .. id .. " " .. slot, at ~= nil and (HOUSE * HOMES[id] * at.Position - goal.Position).Magnitude < 0.1)
			local reach = seat.Path[#seat.Path] - seat.At.Position
			check("dosáhne tam: " .. id .. " " .. slot, math.sqrt(reach.X ^ 2 + reach.Z ^ 2) < 3.9)
		end
		check("časy sedí: " .. id, shop.Every == (bram and Forging.Plan[#Forging.Plan][2] or Forging.Bring[id].Every))
	end
	check("napřed ingot, pak věc, žhne a vychladne", Forging.Shape(8).Ingot and not Forging.Shape(29).Ingot and Forging.Shape(30.7).Grow > 0.9 and Forging.Glow(6) > 0.9 and Forging.Glow(35) == 0)
	-- Nákup.
	Service.Start()
	local p = w.join(71)
	PD.Open(p)
	local data = PD.Get(p)
	check("na začátku něco visí", Service.Stands.Bram.Slots[3] ~= nil and Service.NextSlot("Bram") == 4)
	local good = { Item = Equipment.Roll({ Base = "WoodSword", Level = 1, Luck = 0 }), Cost = 200 }
	Service.Put("Bram", 1, good)
	data.Coins = 150
	check("bez peněz nic", not Service.Buy(p, "Bram", 1) and data.Coins == 150)
	data.Coins = 500
	data.Bans.Bram = { Until = w.env.os.time() + 100, Count = 1 }
	local refused = E.Refused(p, "Bram")
	check("zloději neprodá", not refused or not Service.Buy(p, "Bram", 1))
	data.Bans = {}
	local before = 0
	for _ in data.Gears do before += 1 end
	check("koupí konkrétní kus", Service.Buy(p, "Bram", 1) and data.Coins == 300)
	local after, found = 0, false
	for _, item in data.Gears do after += 1 found = found or item.Base == "WoodSword" and item.Level == good.Item.Level end
	check("má ho u sebe a na stojanu chybí", after == before + 1 and found and Service.Stands.Bram.Slots[1] == nil and not Service.Buy(p, "Bram", 1))
	check("volné místo se doplní první", Service.NextSlot("Bram") == 1)
	Service.Put("Bram", 1, { Id = "Horseshoe", Cost = 180 })
	check("podkova do batohu", Service.Buy(p, "Bram", 1) and (data.Inventory.Horseshoe or {}).Count == 1 and data.Coins == 120)
	check("nesmysl neprojde", not Service.Buy(p, "Nikdo", 1) and not Service.Buy(p, "Bram", 99))
end

---------------------------------------------------------------- kašna přání
do
	local w = newWorld()
	local root = roblox.Instance.new("Folder")
	pcall(roblox.implementMethod, "Folder", "GetServerTimeNow", function() return w.clock end)
	w.env.workspace = root
	w.env.task.delay = function(_, fn) fn() end
	local M, S = "src/shared/Modules/", "src/server/Services/"
	local F, Auras, PD, Wish, Progression = w.load(M .. "Fountain.luau"), w.load(M .. "Auras.luau"), w.load(S .. "PlayerData.luau"), w.load(S .. "FountainService.luau"), w.load(M .. "Progression.luau")
	local low, lowTime = F.Luck(25, 1)
	local top, topTime = F.Luck(F.Full(1), 1)
	check("nejmíň 3 % na minutu, nejvíc 25 % na 5 minut", low == 3 and lowTime == 60 and top == 25 and topTime == 300)
	local more, longer = F.Luck(999999, 1)
	check("víc už to nejde", more == 25 and longer == 300 and F.Luck(10, 1) == 0)
	check("vyšší level platí víc", F.Full(20) > F.Full(1) and F.Luck(1000, 20) < 25)
	local before = 0
	for coins = 25, 2000, 25 do
		local percent = F.Luck(coins, 3)
		check("víc mincí, víc štěstí", percent >= before)
		before = percent
	end
	check("nesmysly neprojdou", F.Clean("x") == nil and F.Clean(-5) == nil and F.Clean(0 / 0) == nil and F.Clean(99.7) == 99)
	for _ = 1, 200 do
		local spot = F.Spot(math.random).Position
		local reach = math.sqrt(spot.X ^ 2 + spot.Z ^ 2)
		check("mince leží na dně nádrže", reach > 2.6 and reach < 6.7 and spot.Y > 1 and spot.Y < 1.4)
	end
	for _, stream in F.Streams do
		local foot = F.Foot(stream)
		local last = nil
		for step = 0, 40 do
			local at, size, share = F.Bead(stream, 0, step * 0.05)
			check("voda neteče pod hladinu ani mimo kašnu", at.Position.Y > stream.To - 0.1 and math.sqrt(at.Position.X ^ 2 + at.Position.Z ^ 2) < 7.4 and size.Z > 0)
			if last and share > last.Share and share > 0.6 and last.Share > 0.6 then check("voda padá dolů", at.Position.Y < last.Y) end
			last = { Share = share, Y = at.Position.Y }
		end
		check("proud dopadne do vody", math.abs(foot.Y - stream.To) < 0.01 and math.sqrt(foot.X ^ 2 + foot.Z ^ 2) < 6.9)
	end
	local origin = roblox.CFrame.new(-18, 0, -12)
	w.services.CollectionService.GetTagged = function(_, tag) return tag == "Fountain" and { { GetAttribute = function(_, name) return name == "Origin" and origin or 1 end } } or {} end
	Wish.Start()
	local p = w.join(1)
	PD.Open(p)
	local data, here = PD.Get(p), V0(-18, 3, 0)
	p.Parent = true
	p.Character = { FindFirstChild = function() return { Position = here } end }
	data.Coins, data.Level = 500, 1
	check("na víc nemá", not Wish.Wish(p, 600) and data.Coins == 500)
	here = V0(60, 3, 0)
	check("z dálky ne", not Wish.Wish(p, 100))
	here = V0(-18, 3, 0)
	check("hod do kašny", Wish.Wish(p, 100) and data.Coins == 400 and Wish.Count() == F.Pieces(100))
	local percent = F.Luck(100, 1)
	local active = Auras.Active(p)
	check("štěstí působí", active ~= nil and math.abs(active.Luck - percent / 100) < 0.001)
	check("hned znovu ne", not Wish.Wish(p, 100))
	w.clock += 10
	check("slabší přání silnější nepřebije", Wish.Wish(p, 25) and math.abs(Auras.Active(p).Luck - percent / 100) < 0.001 and data.Coins == 375)
	check("štěstí přidá jen vzácným", Progression.RarityWeight(1, { Boost = 0.25 }) == 1 and Progression.RarityWeight(4, { Boost = 0.25 }) == 1.25)
	Wish.Fill(origin, 1, 500)
	check("na dně jich není nekonečně", Wish.Count() == F.Shown)
	w.clock += 10
	data.Coins = 3
	check("jedna mince jde hodit vždycky", Wish.Wish(p, 1) and data.Coins == 2 and F.Luck(1, 1, 0.01) == 3 and F.Luck(1, 1, 0.9) == 0)
	local Fx = w.load("src/client/Ui/FountainFx.luau")
	check("postoj při hodu začíná i končí v klidu", Fx.Pose(0).Weight == 0 and Fx.Pose(0.7).Weight == 1 and Fx.Pose(5).Weight == 0)
end

---------------------------------------------------------------- seznam itemů
do
	local w = newWorld()
	local M = "src/shared/Modules/"
	local Book = w.load(M .. "Book.luau")
	local names, ids = {}, {}
	-- Slova, která by prozradila, k čemu věc je, kde se bere nebo kdo ji kupuje.
	local tells = { "sell", "buy", "bought", "market", "craft", "recipe for", "bait", "used ", "use it", "use this", "health", "energy", "heals", "damage", "speed", " xp", "nettie", "shelby", "bram", "velvet improves", "finn", "trader", "merchant", "found in", "grows in", "level", "%d" }
	for _, item in Book.List do
		check("item je úplný: " .. tostring(item.Id), type(item.Id) == "string" and #item.Name > 1 and #item.Text > 8 and #item.Text <= 90 and type(item.Image) == "string" and #item.Image > 0 and type(item.Price) == "number" and item.Price >= 0 and type(item.Kind) == "string")
		check("item je v seznamu jednou: " .. item.Id, not ids[item.Id] and not names[item.Name:lower()])
		check("popis končí bez tečky a jméno začíná velkým: " .. item.Id, not item.Text:find("[%.!]$") and item.Name:sub(1, 1) == item.Name:sub(1, 1):upper())
		ids[item.Id], names[item.Name:lower()] = item, item.Id
		for _, word in tells do
			check("popis nic neprozrazuje: " .. item.Id .. " (" .. word .. ")", not item.Text:lower():find(word))
		end
	end
	-- Každá věc ve hře je v seznamu, pod stejným jménem a cenou, a v seznamu není nic navíc.
	local used = {}
	local function same(id, entry, price, lower)
		local item = ids[id]
		used[id] = true
		check("všude stejné jméno a popis: " .. id, item ~= nil and entry.Text == item.Text and entry.Name == (lower and Book.Lower(id) or item.Name) and (not price or price == item.Price))
	end
	local Items, Supplies, Equipment, Gear, Camps, Packs, Fishing = w.load(M .. "Items.luau"), w.load(M .. "Supplies.luau"), w.load(M .. "Equipment.luau"), w.load(M .. "Gear.luau"), w.load(M .. "Camps.luau"), w.load(M .. "Backpacks.luau"), w.load(M .. "Fishing.luau")
	for id, item in Items.Goods do same(id, item, item.MinValue) check("cena má rozpětí: " .. id, item.MaxValue >= item.MinValue) end
	for id, mushroom in w.load(M .. "MushroomData.luau") do same(id, mushroom, mushroom.MinValue) end
	for id, info in Supplies.List do same(info.Tack and "Tack" .. id or id, info, info.Cost) end
	for id, base in Equipment.Bases do same(id, base, nil, true) end
	for _, rod in Fishing.Rods do same(rod.Id, rod, rod.Cost) end
	for _, item in Gear.List do same("Gear" .. item.Id, item, item.Cost) end
	for _, item in Camps.List do same(item.Id, item) end
	for id, info in w.load(M .. "Pets.luau").List do check("pet má jméno ze seznamu: " .. id, ids["Pet" .. id] ~= nil and info.Name == ids["Pet" .. id].Name and info.Model == ids["Pet" .. id].Image) used["Pet" .. id] = true end
	used.Dust, used.HouseKey = true, true
	for id, info in w.load(M .. "Tack.luau").List do used["Tack" .. id], used[id] = true, true check("výstroj má jméno ze seznamu: " .. id, info.Title == ids["Tack" .. id].Name and info.Cost == ids["Tack" .. id].Price) end
	for id in ids do check("v seznamu není nic, co ve hře neexistuje: " .. id, used[id] == true) end
	-- Obrázek v seznamu je ten, který se opravdu kreslí.
	for id, base in Equipment.Bases do check("obrázek výbavy: " .. id, base.Icon == ids[id].Image) end
	for id, fish in Fishing.Fish do check("obrázek ryby: " .. id, fish.Model == ids[id].Image) end
	-- Jména se nikde nepíšou podruhé rukou.
	for _, root in { "src/client", "src/client/Ui", "src/server/Services", "src/shared/Modules" } do
		for _, file in fs.readDir(root) do
			if file:sub(-5) == ".luau" and file ~= "Premium.luau" and file ~= "Variants.luau" then
				for text in fs.readFile(root .. "/" .. file):gmatch('Name = "([^"]+)"') do
					check("jméno itemu je jen v Catalog.json: " .. file .. " " .. text, not (text:find(" ") and names[text:lower()]))
				end
			end
		end
	end
end

---------------------------------------------------------------- rychlá lišta, jídlo a tutorial
do
	local w = newWorld()
	local M = "src/shared/Modules/"
	local Hotbar, Auras, WorldMap, Route = w.load(M .. "Hotbar.luau"), w.load(M .. "Auras.luau"), w.load(M .. "WorldMap.luau"), w.load(M .. "Route.luau")
	check("jíst jde jen dobré věci", Hotbar.Food("Apple").Heal == 18 and Hotbar.Food("Golden").Status ~= nil and not Hotbar.Food("Toxic") and not Hotbar.Food("Red") and not Hotbar.Food("LostWatch") and not Hotbar.Food("Rod") and not Hotbar.Food(nil) and not Hotbar.Food("Hack"))
	local bag = { Gears = { g1 = { Base = "WillowRod", Rarity = 1, Level = 1, Stats = { { "Bite", 0.2, 0 } } } }, Worn = { Rod = "g1" }, Slime = 2, Inventory = { Apple = { Count = 3 }, Golden = { Count = 1 }, Blueberry = { Count = 5 } }, Slots = {} }
	local memory = {}
	local slots = Hotbar.Layout(bag, memory)
	check("lišta se plní sama", slots[1].Id == "Rod" and slots[2].Id == "Slime" and slots[3].Id == "Blueberry" and slots[4].Id == "Apple" and slots[5] == nil)
	bag.Inventory.Blueberry = nil
	slots = Hotbar.Layout(bag, memory)
	check("věci neskáčou z místa", slots[3] == nil and slots[4].Id == "Apple")
	check("houbu tam dá hráč", Hotbar.Assign(bag.Slots, 4, "Golden"))
	slots = Hotbar.Layout(bag, memory)
	check("ruční má přednost", slots[4].Id == "Golden" and slots[3].Id == "Apple")
	check("prohození", Hotbar.Assign(bag.Slots, 7, "Rod") and Hotbar.Assign(bag.Slots, 4, "Rod") and bag.Slots["4"] == "Rod" and bag.Slots["7"] == "Golden")
	check("uvolnění", Hotbar.Assign(bag.Slots, 7, "Golden") and bag.Slots["7"] == nil)
	for _, bad in { { 0, "Apple" }, { 10, "Apple" }, { 1.5, "Apple" }, { "1", "Apple" }, { 1, "Toxic" }, { 1, nil }, { 0 / 0, "Apple" } } do
		check("špatný slot se odmítne", not Hotbar.Assign(bag.Slots, bad[1], bad[2]))
	end

	-- Jedení na serveru.
	local PD, E, F = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau"), w.load(S .. "FoodService.luau")
	local p = w.join(1)
	PD.Open(p)
	local data = PD.Get(p)
	local humanoid = { Health = 90, MaxHealth = 100 }
	p.Character = { FindFirstChildOfClass = function() return humanoid end, FindFirstChild = function() end }
	data.Inventory = { Apple = { Count = 2, Value = 50 }, Golden = { Count = 1, Value = 90 }, Toxic = { Count = 1, Value = 9 } }
	w.clock += 10
	local hungry = humanoid.Health
	check("jablko vyléčí", F.Eat(p, "Apple") and humanoid.Health > hungry and data.Inventory.Apple.Count == 1 and data.Inventory.Apple.Value == 25)
	humanoid.Health = 100
	check("hned další sousto ne", not F.Eat(p, "Golden"))
	w.clock += 3
	check("při plném zdraví se ovoce neplýtvá", not F.Eat(p, "Apple") and data.Inventory.Apple.Count == 1)
	check("houba dá efekt", F.Eat(p, "Golden") and data.Inventory.Golden == nil and (p:GetAttribute("Effects") or ""):find("Golden") ~= nil)
	w.clock += 3
	check("jed a cizí věci se nejedí", not F.Eat(p, "Toxic") and not F.Eat(p, "Pear") and not F.Eat(p, nil) and not F.Eat(p, {}))
	check("slot se uloží", E.SetSlot(p, { Slot = 3, Id = "Apple" }) and E.Snapshot(p).Slots["3"] == "Apple" and not E.SetSlot(p, "x") and not E.SetSlot(p, {}))

	-- Tutorial na serveru: odměna jednou a jen po opravdovém sběru.
	data.Stats.Collected, data.Tutorial, data.Coins = 0, "", 0
	check("nový hráč se pozná", E.Snapshot(p).NewPlayer == true)
	check("odměna není zadarmo", not E.SetTutorial(p, "done") and E.SetTutorial(p, "start") and not E.SetTutorial(p, "done") and data.Coins == 0)
	data.Stats.Collected = 3
	check("rozehraný tutorial se nabídne znovu", E.Snapshot(p).NewPlayer == true)
	check("dokončení se odmění jednou", E.SetTutorial(p, "done") and data.Coins == 100 and not E.SetTutorial(p, "done") and not E.SetTutorial(p, "start") and data.Coins == 100 and E.Snapshot(p).NewPlayer == false)
	data.Tutorial = ""
	check("kdo už sbíral, nabídku nedostane", E.Snapshot(p).NewPlayer == false)

	-- Objevování: les hned, postavy až zblízka, kraj až s levelem.
	local Landmarks, D = w.load(M .. "Landmarks.luau"), w.load(S .. "DiscoveryService.luau")
	local zones, ids = {}, {}
	for _, zone in WorldMap.Zones do zones[zone.Id] = true end
	for _, info in Landmarks.Order do
		check("místo je na souši a má jiné id než kraj: " .. info.Id, not zones[info.Id] and not ids[info.Id] and (info.Moving or info.X == info.X and math.abs(info.X) < 7600) and Landmarks.Get(info.Id) == info)
		ids[info.Id] = true
		if not info.Moving then
			-- Do jiného kraje vede trasa přes tunely, za každým se hledá nová.
			local points, tunnels = Route.Create(0, 20, info.Id), 0
			while points.Portal and tunnels < 6 do
				local portal, stop = points.Portal, points[#points]
				tunnels += 1
				if math.sqrt((stop.X - portal.X) ^ 2 + (stop.Z - portal.Z) ^ 2) > 8 then check("trasa končí v tunelu " .. portal.Id, false) end
				points = Route.Create(portal.Pair.Out.X, portal.Pair.Out.Z, info.Id)
			end
			local stop = points[#points]
			check("cesta dovede k: " .. info.Id, math.sqrt((stop.X - info.X) ^ 2 + (stop.Z - info.Z) ^ 2) < 9)
		end
	end
	check("na mapě mají místo všichni", #Landmarks.Order >= 24 and ids.TraderFrost and ids.GiverStarfall and ids.Mabel)
	data.Seen, data.Level = {}, 1
	local V9 = roblox.Vector3.new
	D.Look(p, V9(0, 5, 0), {})
	check("na začátku jen les", data.Seen.Forest and not data.Seen.Finn and not data.Seen.Shelby)
	D.Look(p, V9(WorldMap.Finn.X, 5, WorldMap.Finn.Z + 20), { Shelby = V9(300, 0, 300) })
	check("Finn se objeví zblízka", data.Seen.Finn and not data.Seen.Shelby and not data.Seen.Nettie)
	D.Look(p, V9(290, 5, 300), { Shelby = V9(300, 0, 300) })
	check("Shelby tam, kde právě je", data.Seen.Shelby == true)
	local frost = WorldMap.Zones[2]
	for _, zone in WorldMap.Zones do if zone.Id == "Frost" then frost = zone end end
	local fx, fz = WorldMap.Entrance(frost, 60)
	data.Level = 1
	D.Look(p, V9(fx, 5, fz), {})
	check("kraj bez levelu se neobjeví", not data.Seen.Frost)
	data.Level = 50
	D.Look(p, V9(fx, 1500, fz), {})
	check("uvnitř domu se neobjevuje", not data.Seen.Frost)
	D.Look(p, V9(fx, 5, fz), {})
	check("s levelem ano", data.Seen.Frost and E.Snapshot(p).Seen.Frost == true)
	local far = Route.Create(0, 20, "Shelby", { X = 60, Z = 40 })
	check("k Shelbymu vede cesta tam, kde je", math.abs(far[#far].X - 60) < 8 and math.abs(far[#far].Z - 40) < 8)

	-- Cesta k Barkleymu.
	local points = Route.Create(5, 5, "Barkley")
	local last = points and points[#points]
	check("k Barkleymu vede cesta", last ~= nil and #points > 10 and math.sqrt((last.X - WorldMap.QuestCamp.X) ^ 2 + (last.Z - WorldMap.QuestCamp.Z) ^ 2) < 20)

	-- Průchod tutorialem u hráče.
	local V = roblox.Vector3.new
	local waiting = {}
	w.env.task.delay = function(_, fn) table.insert(waiting, fn) end
	w.env.task.spawn = function() end
	local function settle()
		local list = waiting
		waiting = {}
		for _, fn in list do fn() end
	end
	w.services.CollectionService.GetTagged = function() return {} end
	w.env.workspace = roblox.Instance.new("Folder")
	local Tutorial, Motion, Guide = w.load("src/client/Ui/Tutorial.luau"), w.load("src/client/Ui/Motion.luau"), w.load("src/client/Ui/Guide.luau")
	local led, ended = nil, nil
	Guide.Go = function(id) led = id Guide.Target = id end
	Guide.Stop = function() Guide.Target = nil end
	check("kompas ukazuje správně", math.abs(Tutorial.Bearing(V(0, 0, -1), V(5, 0, 0)) - 90) < 0.01 and math.abs(Tutorial.Bearing(V(0, 0, -1), V(0, 0, -5))) < 0.01 and math.abs(Tutorial.Bearing(V(0, 0, -1), V(-5, 0, 0)) + 90) < 0.01)
	local gui = roblox.Instance.new("ScreenGui")
	local open = nil
	Motion.IsOpen = function(window) return window.Name == open end
	for _, name in { "PanelBag", "PanelShop", "PanelMap" } do local f = roblox.Instance.new("Frame") f.Name = name f.Parent = gui end
	local tutorial = Tutorial.Create(gui, function(how) ended = how end)
	local state = { Level = 1, Coins = 0, Count = 0, Inventory = {} }
	tutorial.Update(state)
	tutorial.Start()
	local card, look = gui.Tutorial, V(0, 0, -1)
	local at = V(0, 5, 0)
	local function tick() tutorial.Tick(at, look) end
	local function finished(title)
		tick()
		check("krok hotový: " .. title, card.Title.Text == "Well done!")
		settle()
	end
	tick()
	check("začíná chůzí", card.Visible and card.Title.Text == "Take a walk")
	at = V(500, 5, 0)
	tick()
	check("teleport není chůze", card.Title.Text == "Take a walk")
	for _ = 1, 5 do at += V(9, 0, 0) tick() end
	settle()
	check("po chůzi volba classy", card.Title.Text == "Find out who you are")
	state = table.clone(state)
	state.Class = "Hunter"
	tutorial.Update(state)
	finished("class")
	tick()
	check("pak pro zbraň k Bramovi", card.Title.Text == "Forge your first weapon" and w.env.workspace:FindFirstChild("TutorialMarker") ~= nil and card.Compass.Visible)
	state = table.clone(state)
	state.Gears, state.Worn, state.Hand = { g1 = { Base = "TwigBow", Rarity = 1, Level = 1, Stats = {} } }, { Weapon = "g1" }, "Weapon"
	tutorial.Update(state)
	finished("zbraň")
	check("souboj vysvětlí zbraň, kterou hráč má", card.Title.Text == "Learn to fight" and card.Text.Text:find("draw your bow") ~= nil)
	local Fight = w.load("src/client/Ui/Fight.luau")
	Fight.Counts.Swings = 5
	tick()
	check("bez úskoku krok souboje nekončí", card.Title.Text == "Learn to fight")
	Fight.Counts.Dodges = 1
	finished("souboj")
	state = table.clone(state)
	state.Gears.g2, state.Worn.Pack = { Base = "Satchel", Rarity = 1, Level = 1, Stats = {} }, "g2"
	check("pak batoh od Nettie", card.Title.Text == "Sew a backpack")
	tutorial.Update(state)
	finished("batoh od Nettie")
	check("a teprve potom houby", card.Title.Text == "Pick 3 mushrooms")
	state = table.clone(state)
	state.Inventory, state.Count = { Red = { Count = 3, Value = 30 } }, 3
	tutorial.Update(state)
	finished("houby")
	open = "PanelBag"
	finished("batoh")
	open = nil
	state = table.clone(state)
	state.Coins = 20 -- odměna za objev není prodej
	tutorial.Update(state)
	tick()
	check("objev se nepočítá jako prodej", card.Title.Text == "Sell your mushrooms")
	state = table.clone(state)
	state.Coins, state.Count, state.Inventory = 60, 0, {}
	tutorial.Update(state)
	finished("prodej")
	open = "PanelShop"
	at = V(0, 3000, 0)
	finished("obchod")
	open = nil
	tick()
	check("uvnitř domu se neukazuje cesta ven", led == nil and not card.Compass.Visible)
	at = V(10, 5, 10)
	tick()
	check("k Barkleymu vedou šipky", led == "Barkley" and card.Title.Text == "Get your first quest")
	state = table.clone(state)
	state.Quest = { Kind = "Collect", Target = "Button", Goal = 10, Progress = 0 }
	tutorial.Update(state)
	finished("úkol")
	open = "PanelMap"
	finished("mapa")
	check("tutorial skončí", ended == "done" and card.Title.Text == "You are ready!")
	settle()
	check("karta zmizí", not card.Visible and not tutorial.Running)
	tutorial.Start()
	activated[card.Skip].Fire()
	check("jde přeskočit", ended == "skip" and not card.Visible)
end

---------------------------------------------------------------- Shelbyho věci, domeček a tržiště
do
	local w = newWorld()
	local M = "src/shared/Modules/"
	local Items, Hotbar, Fruits, Interiors, WorldMap, Market = w.load(M .. "Items.luau"), w.load(M .. "Hotbar.luau"), w.load(M .. "FruitModels.luau"), w.load(M .. "Interiors.luau"), w.load(M .. "WorldMap.luau"), w.load(M .. "Market.luau")
	local PD, E = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau")
	local Tool, Loot, Houses, Shops = w.load(S .. "ToolService.luau"), w.load(S .. "LootService.luau"), w.load(S .. "HouseService.luau"), w.load(S .. "MarketService.luau")
	check("věcí od Shelbyho je dost", #Items.LostOrder == 12 and #Items.StolenOrder == 5)
	for _, list in { Items.LostOrder, Items.StolenOrder } do
		for _, id in list do
			check("předmět má model a kategorii: " .. id, Fruits.Has(id) and Items.Category(id) == "Items" and #Fruits.Create(id):GetChildren() >= 4)
		end
	end
	local order = {}
	for _, id in Items.GoodsOrder do
		check("věc je v seznamu jen jednou: " .. id, not order[id])
		order[id] = true
	end
	for id in Items.Goods do check("věc je v seznamu: " .. id, order[id] == true) end
	for id in Hotbar.Tools do check("nástroj existuje: " .. id, id:find("Pebble") or Items.Goods[id] and (Items.Goods[id].Lost or Items.Goods[id].Stolen) and Hotbar.CanHold(id)) end
	check("kradené a ponožka do lišty nepatří", not Hotbar.CanHold("StolenVase") and not Hotbar.CanHold("LostSock"))

	local p, other = w.join(1), w.join(2)
	PD.Open(p)
	PD.Open(other)
	local data = PD.Get(p)
	giveBag(data) giveBag(PD.Get(other))
	local function lastPopup(who)
		for index = #w.sent, 1, -1 do
			if w.sent[index][1] == "Popup" and w.sent[index][2] == who then return w.sent[index][3] end
		end
	end
	check("bez věci se nic nestane", not Tool.Use(p, "LostMug") and not Tool.Use(p, "Hack") and not Tool.Use(p, nil))
	data.Inventory = { LostMug = { Count = 1, Value = 60 }, LostCoin = { Count = 1, Value = 90 }, LostLantern = { Count = 1, Value = 90 }, LostWatch = { Count = 1, Value = 90 } }
	check("čaj zahřeje a chvíli chladne", Tool.Use(p, "LostMug") and (p:GetAttribute("Effects") or ""):find("Pinecap") and not Tool.Use(p, "LostMug"))
	w.clock += 200
	check("pak jde znovu a hrnek nezmizí", Tool.Use(p, "LostMug") and data.Inventory.LostMug.Count == 1)
	check("mince: panna nosí štěstí", Tool.Use(p, "LostCoin", 0.2) and p:GetAttribute("Effects"):find("Golden") ~= nil)
	check("lucerna se zapne a vypne", Tool.Use(p, "LostLantern") and p:GetAttribute("Lantern") == true)
	w.clock += 2
	check("lucerna podruhé zhasne", Tool.Use(p, "LostLantern") and not p:GetAttribute("Lantern"))
	check("hodinky řeší klient", not Tool.Use(p, "LostWatch"))

	-- Domeček na klíč a kradení.
	check("domeček stojí v lese a volno kolem něj je", WorldMap.ZoneAt(WorldMap.Cottage.X, WorldMap.Cottage.Z).Id == "Forest" and not WorldMap.IsClear(WorldMap.Cottage.X, WorldMap.Cottage.Z, 0) and math.abs(WorldMap.Height(WorldMap.Cottage.X, WorldMap.Cottage.Z) - WorldMap.Cottage.Height) < 0.5)
	p.Character = { PivotTo = function() end, FindFirstChild = function() return { Position = V0(11, 5, 90) } end }
	other.Character = p.Character
	check("bez klíče zamčeno", not Houses.Enter(p, "Cottage", nil) and lastPopup(p):find("Locked") ~= nil)
	data.Inventory.LostKey = { Count = 1, Value = 70 }
	check("s klíčem dovnitř", Houses.Enter(p, "Cottage", nil))
	check("ostatní domy klíč nechtějí", Houses.Enter(other, "Store", nil))
	local wanted = {}
	for _, info in Interiors.Rooms.Cottage.Loot do wanted[info[1]] = true end
	for _, id in Items.StolenOrder do check("věc k ukradení leží v domečku: " .. id, wanted[id]) end
	data.Coins = 0
	w.clock += 100000
	check("krádež", Loot.Steal(p, "StolenVase", 0.5) and data.Inventory.StolenVase.Count == 1 and data.Inventory.StolenVase.Value == 560)
	check("podruhé hned ne", not Loot.Steal(p, "StolenVase", 0.5) and not Loot.Steal(p, "Apple", 0.5) and not Loot.Steal(p, nil))
	local before = data.Inventory.StolenVase.Count
	E.SellAll(p, "Goods") E.SellAll(p, "Mushrooms") E.SellAll(p, "Fish")
	check("obchodníci kradené nevezmou", data.Inventory.StolenVase.Count == before and lastPopup(p) ~= nil)
	check("vrátit Shelbymu jako ztracené to taky nejde", E.SettleLost(p, "StolenVase", true) == 0)
	w.clock += Loot.Again + 1
	check("po čase je tam nová", Loot.Steal(p, "StolenVase", 0.5) and data.Inventory.StolenVase.Count == 2)

	-- Tržiště.
	local theirs = PD.Get(other)
	theirs.Coins, theirs.Inventory = 5000, {}
	data.Coins, data.Inventory = 0, { StolenVase = { Count = 2, Value = 1200 }, Apple = { Count = 10, Value = 100 } }
	for _, bad in { { Id = "StolenVase", Count = 3, Price = 5 }, { Id = "StolenVase", Count = 0, Price = 5 }, { Id = "StolenVase", Count = 1, Price = 0 }, { Id = "StolenVase", Count = 1, Price = 0 / 0 }, { Id = "Hack", Count = 1, Price = 5 }, { Id = "StolenVase", Count = 1, Price = 1e12 }, { Count = 1, Price = 1 }, "x", nil } do
		check("špatná nabídka se odmítne", not Shops.Offer(p, bad))
	end
	check("nabídka vezme věc z batohu", Shops.Offer(p, { Id = "StolenVase", Count = 1, Price = 900 }) and data.Inventory.StolenVase.Count == 1 and data.Inventory.StolenVase.Value == 600 and #data.Market == 1)
	local offer = Shops.Listings()[1]
	check("nabídku všichni vidí", offer.Id == "StolenVase" and offer.Price == 900 and offer.Seller == 1)
	check("sám od sebe se nekupuje", not Shops.Purchase(p, { Seller = 1, Key = offer.Key, Price = 900 }))
	check("se změněnou cenou se nekoupí", not Shops.Purchase(other, { Seller = 1, Key = offer.Key, Price = 1 }))
	theirs.Coins = 100
	check("bez peněz taky ne", not Shops.Purchase(other, { Seller = 1, Key = offer.Key, Price = 900 }) and theirs.Coins == 100)
	theirs.Coins = 5000
	check("nákup přesune věc i mince", Shops.Purchase(other, { Seller = 1, Key = offer.Key, Price = 900 }) and theirs.Coins == 4100 and theirs.Inventory.StolenVase.Value == 600 and data.Coins == 855 and #data.Market == 0)
	check("dvakrát se to neprodá", not Shops.Purchase(other, { Seller = 1, Key = offer.Key, Price = 900 }) and theirs.Coins == 4100)
	check("stažení vrátí všechno", Shops.Offer(p, { Id = "Apple", Count = 4, Price = 50 }) and data.Inventory.Apple.Count == 6 and Shops.TakeBack(p, data.Market[1].Key) and data.Inventory.Apple.Count == 10 and data.Inventory.Apple.Value == 100 and not Shops.TakeBack(p, "nic"))
	check("cizí nabídku stáhnout nejde", Shops.Offer(p, { Id = "Apple", Count = 1, Price = 50000 }) and not Shops.TakeBack(other, data.Market[1].Key))
	check("nikdo cizí nekupuje", Shops.Visit == nil and #data.Market == 1)
	-- Výměna věc za věc a prodej výbavy.
	local Gear = w.load(M .. "Equipment.luau")
	for _, bad in { { Id = "Apple", Count = 1, Want = { Id = "Hack", Count = 1 } }, { Id = "Apple", Count = 1, Want = { Id = "Red", Count = 0 } }, { Id = "Apple", Count = 1, Want = "x" }, { Uid = "g99", Price = 5 }, { Uid = 5, Price = 5 } } do
		check("špatná výměna se odmítne", not Shops.Offer(p, bad))
	end
	check("výměna bez mincí", Shops.Offer(p, { Id = "Apple", Count = 2, Want = { Id = "Red", Count = 3 } }))
	local swap = data.Market[#data.Market]
	local coinsBefore, applesBefore = data.Coins, data.Inventory.Apple.Count
	check("bez té věci se nevymění", not Shops.Purchase(other, { Seller = 1, Key = swap.Key, Price = 0 }) and theirs.Inventory.Apple == nil)
	theirs.Inventory.Red = { Count = 5, Value = 50 }
	check("výměna proběhne", Shops.Purchase(other, { Seller = 1, Key = swap.Key, Price = 0 }) and theirs.Inventory.Apple.Count == 2 and theirs.Inventory.Red.Count == 2 and data.Inventory.Red.Count == 3 and data.Coins == coinsBefore and data.Inventory.Apple.Count == applesBefore)
	data.Gears, data.Worn = { g1 = Gear.Roll({ Base = "MudBoots", Rarity = 3, Level = 5 }) }, { Boots = "g1" }
	local boots = data.Gears.g1
	check("výbava na pult", Shops.Offer(p, { Uid = "g1", Price = 700 }) and next(data.Gears) == nil and data.Worn.Boots == nil)
	swap = data.Market[#data.Market]
	check("výbavu dostane kupec i se staty", Shops.Purchase(other, { Seller = 1, Key = swap.Key, Price = 700 }) and (function() for _, item in theirs.Gears do return item == boots end end)())
	for _ = 1, 9 do Shops.Offer(p, { Id = "Apple", Count = 1, Price = 50000 }) end
	do -- po týdnu nabídka zmizí a majitel si věc musí vyzvednout
		local offer = data.Market[1]
		local real = w.env.os.time
		check("nová nabídka platí týden", Market.Left(offer, offer.At) == Market.Seconds and Market.Time(Market.Seconds) == "7 days")
		offer.At -= Market.Seconds + 5
		local listed = nil
		for _, one in Shops.Listings() do if one.Key == offer.Key then listed = one end end
		check("prošlá nabídka je označená", listed.Left == 0)
		check("prošlou nikdo nekoupí", not Shops.Purchase(other, { Seller = 1, Key = offer.Key, Price = offer.Price }))
		check("majitel dostane zprávu jednou", Shops.Expire() and not Shops.Expire())
		offer.At += Market.Seconds + 5
	end
	check("pult má jen pár míst", #data.Market == Market.Slots)
	other.Character = { FindFirstChild = function() return { Position = V0(400, 5, 400) } end }
	check("zdálky se neobchoduje", not Shops.Offer(other, { Id = "StolenVase", Count = 1, Price = 5 }))
	PD.Close(p)
	w.inTest = true
	local saved = nil
	for _, value in w.storage do if value.Data and value.Data.Market and #value.Data.Market == Market.Slots or value.Market then saved = value end end
	check("nabídky zůstanou uložené", saved ~= nil)

	-- Klient: hodinky, kompas a okno tržiště.
	local Tools, Options, Motion = w.load("src/client/Ui/Tools.luau"), w.load("src/client/Ui/Options.luau"), w.load("src/client/Ui/Motion.luau")
	check("světové strany", Tools.Wind(0, -10) == "north" and Tools.Wind(10, 0) == "east" and Tools.Wind(-7, 7) == "south-west")
	local near = Tools.Unknown({ Porcini = true }, 1, 26, -6)
	check("kompas hledá nejbližší neznámé", near and near.Id ~= "Porcini" and near.Zone == "Forest")
	local seen = {}
	for _, info in w.load(M .. "Landmarks.luau").Order do seen[info.Id] = true end
	check("kdo zná všechno, nemá co hledat", Tools.Unknown(seen, 99, 0, 0) == nil)
	w.services.Players.LocalPlayer = { UserId = 2, GetAttribute = function() end, SetAttribute = function() end }
	w.env.task.delay = function() end
	local gui, said, sent = roblox.Instance.new("ScreenGui"), nil, {}
	local tools = Tools.Create(gui, function(text) said = text end, function(name, id) sent[name] = id end)
	tools.Update({ Inventory = { LostWatch = { Count = 1 }, LostKey = { Count = 1 }, LostMug = { Count = 1 } }, Seen = {}, Level = 1 })
	check("hodinky jsou nejdřív schované", not gui.Clock.Visible)
	tools.Use("LostWatch")
	check("hodinky ukazují skutečný čas", gui.Clock.Visible and gui.Clock.Plate.Digits.Text == "21:34" and gui.Clock.Plate.Date.Text == "Wed 30 December" and gui.Clock.Face.Minute.Rotation > 200)
	tools.Update({ Inventory = { LostKey = { Count = 1 }, LostMug = { Count = 1 } }, Seen = {}, Level = 1 })
	check("bez hodinek hodiny zmizí", not gui.Clock.Visible)
	tools.Use("LostKey")
	check("klíč napoví", said:find("snail") ~= nil)
	tools.Use("LostMug")
	check("čaj pošle serveru", sent.tool == "LostMug")
	local panel = w.load("src/client/Ui/MarketPanel.luau").Create(gui, function(name, info) sent[name] = info end, function() end)
	panel.Update({ Coins = 1000, Level = 1, Upgrades = {}, Inventory = { StolenVase = { Count = 2, Value = 1200 }, Red = { Count = 30, Value = 300 } } })
	panel.Open({ { Key = "a", Id = "Apple", Count = 3, Price = 90, Seller = 1, Name = "Adam" }, { Key = "b", Id = "Red", Count = 1, Price = 9, Seller = 2, Name = "Me" }, { Key = "c", Id = "Apple", Count = 10, Price = 200, Seller = 3, Name = "Nikol" }, { Key = "d", Id = "Apple", Count = 1, Price = 0, Want = { Id = "Red", Count = 2 }, Seller = 4, Name = "Tom" } })
	local market = gui.Market.Body
	check("stejná věc od víc hráčů je v přehledu jednou", market.Goods:FindFirstChild("Apple") and not market.Goods:FindFirstChild("Red") and market.Goods.Apple:FindFirstChild("Sellers", true).Text == "3 sellers" and market.Goods.Apple:FindFirstChild("Value", true).Text == "20 each")
	activated[market.Goods.Apple.Open].Fire()
	check("prodejci od nejlevnějšího, výměna nakonec", market.Offers.c.LayoutOrder == 1 and market.Offers.a.LayoutOrder == 2 and market.Offers.d.LayoutOrder == 3 and market.Offers.c.Seller.Text == "Nikol" and market.Offers.c.Amount.Text == "10 pieces" and market.Offers.c.Each.Text == "20 for one")
	activated[market.Head.BackToAll].Fire()
	check("a zpátky na všechno zboží", market:FindFirstChild("Goods") and not market:FindFirstChild("Offers"))
	activated[market.Goods.Apple.Open].Fire()
	activated[gui.Market.Body.Offers.a:FindFirstChild("Buy", true)].Fire()
	check("koupit", sent.marketBuy.Key == "a" and sent.marketBuy.Price == 90 and sent.marketBuy.Seller == 1)
	activated[gui.Market.Body.TabStall].Fire()
	check("můj pult ukáže moje nabídky", gui.Market.Body.Mine.List:FindFirstChild("b") ~= nil)
	activated[gui.Market.Body.Mine.List.b.Back].Fire()
	check("stáhnout", sent.marketBack == "b")
	activated[gui.Market.Body.Bag.StolenVase].Fire()
	activated[gui.Market.Body.Detail.Count.Less].Fire()
	activated[gui.Market.Body.Detail.Price.More].Fire()
	activated[gui.Market.Body.Detail.Offer].Fire()
	check("vystavit za vlastní cenu", sent.marketOffer.Id == "StolenVase" and sent.marketOffer.Count == 1 and sent.marketOffer.Price == 231)
end

---------------------------------------------------------------- úvodní obrazovka a nastavení
do
	local w = newWorld()
	local Settings = w.load("src/shared/Modules/Settings.luau")
	check("nastavení se hlídá", Settings.Clean("Music", 99) == 10 and Settings.Clean("Music", -3) == 0 and Settings.Clean("Music", "x") == nil and Settings.Clean("Music", 0 / 0) == nil and Settings.Clean("Shake", 1) == nil and Settings.Clean("Shake", false) == false and Settings.Clean("Hack", true) == nil and Settings.Clean(nil, 1) == nil)
	check("vypnuté nastavení se nepřepíše výchozím", Settings.Get({ Shake = false }, "Shake") == false and Settings.Get({}, "Shake") == true and Settings.Get(nil, "Music") == 7)
	local PD, E = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau")
	local p = w.join(1)
	PD.Open(p)
	check("nastavení se uloží", E.SetSetting(p, { Id = "Shake", Value = false }) and E.SetSetting(p, { Id = "Music", Value = 3 }) and not E.SetSetting(p, { Id = "Coins", Value = 3 }) and not E.SetSetting(p, "x") and not E.SetSetting(p, nil))
	check("nastavení dojde klientovi", E.Snapshot(p).Settings.Shake == false and E.Snapshot(p).Settings.Music == 3)

	local WorldMap = w.load("src/shared/Modules/WorldMap.luau")
	local playerGui = roblox.Instance.new("Folder")
	p.WaitForChild = function() return playerGui end
	w.services.Players.LocalPlayer = p
	local bound, sent = {}, {}
	w.services.RunService.BindToRenderStep = function(_, name, _, fn) bound[name] = fn end
	w.services.RunService.UnbindFromRenderStep = function(_, name) bound[name] = nil end
	w.services.ReplicatedStorage.Remotes.Action = nil
	w.env.workspace.CurrentCamera = {}
	w.env.game.CreatorId = 0
	local Menu, Options = w.load("src/client/Ui/Menu.luau"), w.load("src/client/Ui/Options.luau")
	local hud, toggles, started = roblox.Instance.new("ScreenGui"), {}, false
	local menu = Menu.Create(hud, function(name) table.insert(toggles, name or "closed") end, function(choice) started = choice == nil and "plain" or choice end)
	local gui = playerGui.ShroomMenu
	menu.Start()
	check("nastavení má ozubené kolečko i bez importu", gui.SettingsWindow.Emblem:FindFirstChildOfClass("Model") ~= nil and #gui.SettingsWindow.Emblem:FindFirstChildOfClass("Model"):GetChildren() == 11)
	check("v menu je HUD schovaný a kamera ukazuje vesnici", not hud.Enabled and bound.ShroomMenuCamera ~= nil and w.services.ProximityPromptService.Enabled == false)
	local buttons = {}
	for _, item in gui.Title:GetDescendants() do if item:IsA("TextButton") then table.insert(buttons, item.Name) end end
	check("v menu je jen Play", table.concat(buttons, " ") == "Play" and not gui:FindFirstChild("CreditsWindow") and not gui:FindFirstChild("HelpWindow"))
	menu.Update({ NewPlayer = true })
	Options.Load({ Shake = false, Music = 3 })
	local rows = gui.SettingsWindow.Body
	check("uložené nastavení je vidět", rows.Shake:FindFirstChild("Caption", true).Text == "Off" and rows.Music.Level.Value.Text == "30%")
	activated[rows.Shake.Switch].Fire()
	activated[rows.Music.More].Fire()
	check("nastavení jde změnit", Options.Get("Shake") == true and Options.Get("Music") == 4 and rows.Music.Level.Value.Text == "40%")
	activated[rows.TapRun.Switch].Fire()
	check("běh na jedno zmáčknutí se předá postavě", p:GetAttribute("TapRun") == true)
	Options.Load({ Music = 9 })
	check("pozdější stav nastavení nepřepíše", Options.Get("Music") == 4)
	-- Kamera nesmí vjet do domků ani pod zem.
	for step = 0, 700 do
		local from, to = Menu.CameraAt(step * 0.2, WorldMap.Height)
		check("kamera je nad zemí", from.Y > WorldMap.Height(from.X, from.Z) + 10 and (to - from).Magnitude > 20)
		for _, building in WorldMap.Buildings do
			check("kamera se vyhne stavbě " .. building.Model, building.Model == "Fountain" or (building.X - from.X) ^ 2 + (building.Z - from.Z) ^ 2 > 11 ^ 2)
		end
	end
	w.env.task.delay = function(_, fn) fn() end
	activated[gui.Title.Play].Fire()
	check("nováček dostane nabídku tutorialu", gui.Ask.Visible and not gui.Title.Visible and not started and not hud.Enabled)
	activated[gui.Ask.Yes].Fire()
	check("ano spustí hru s tutorialem", started == true and not gui.Ask.Visible)
	check("Play spustí hru", hud.Enabled and not gui.Title.Visible and not gui.Shade.Visible and bound.ShroomMenuCamera == nil and w.services.ProximityPromptService.Enabled == true)
	menu.OpenSettings()
	check("nastavení jde otevřít i ze hry", gui.SettingsWindow.Visible and not gui.Title.Visible and toggles[1] == "Settings")
	menu.CloseSettings()
	check("a zase zavřít", toggles[2] == "closed" and not gui.Title.Visible)

	-- Načítací obrazovka se postaví a po ohlášení menu zmizí.
	w.env.task.delay = function() end
	w.env.game.IsLoaded = function() return true end
	w.env.workspace.CurrentCamera = nil
	p:SetAttribute("MenuReady", true)
	local source = fs.readFile("src/first/Loading.client.luau")
	local env = table.clone(w.env)
	local frames = {}
	w.services.RunService.RenderStepped = { Connect = function(_, fn) table.insert(frames, fn) return { Disconnect = function() frames = {} end } end }
	env.task = { wait = function(t) w.clock += t or 0; for _, fn in frames do fn(0.1) end end }
	local seen = false
	env.TweenInfo = { new = function() seen = playerGui:FindFirstChild("ShroomLoading") ~= nil; return { Time = 1 } end }
	luau.load(source, { debugName = "Loading", environment = env })()
	check("načítání se ukáže a zmizí", seen and playerGui:FindFirstChild("ShroomLoading") == nil and #frames == 0)
end

---------------------------------------------------------------- rybaření
do
	local w = newWorld()
	local V = roblox.Vector3.new
	local F, Map, Items = w.load("src/shared/Modules/Fishing.luau"), w.load("src/shared/Modules/WorldMap.luau"), w.load("src/shared/Modules/Items.luau")
	local Manifest = luau.load(fs.readFile("src/tools/ModelManifest.luau"), { environment = { Vector3 = V and roblox.Vector3 } })()
	local Theme = w.load("src/client/Ui/Theme.luau")
	local kinds = {}
	for _, id in F.Order do
		local fish = F.Fish[id]
		check("ryba má model a barvu: " .. id, Manifest[fish.Model] ~= nil and Theme.Rarity[fish.Rarity] ~= nil and Items.Category(id) == "Fish" and Items.Get(id).Icon == fish.Model)
		if fish.Zone then kinds[fish.Zone] = (kinds[fish.Zone] or 0) + 1 end
	end
	for index, rod in F.Rods do
		local last = F.Rods[index - 1]
		check("prut má model: " .. rod.Id, Manifest[rod.Model] ~= nil)
		check("dražší prut je lepší: " .. rod.Id, not last or rod.Cost > last.Cost and rod.Control > last.Control and rod.Speed > last.Speed and rod.Luck > last.Luck and rod.Level >= last.Level)
	end
	for _, zone in Map.Zones do
		check("biom má aspoň tři vlastní ryby: " .. zone.Id, (kinds[zone.Id] or 0) >= 3)
		local rare = { 0, 0 }
		for pass, luck in { 0, F.Rods[#F.Rods].Luck } do
			for step = 1, 4000 do
				local fish = F.Fish[F.Roll(zone.Id, luck, (step - 0.5) / 4000)]
				check("ryba patří do biomu", fish.Zone == nil or fish.Zone == zone.Id)
				check("na rybu v biomu stačí level", fish.Level <= zone.Level)
				if fish.RarityLevel >= 3 then rare[pass] += 1 end
			end
		end
		check("lepší prut dá víc vzácných: " .. zone.Id, rare[2] > rare[1] * 1.4 and rare[1] > 100)
		-- V každém biomu jde někde nahodit ze břehu.
		local found, rng = 0, 7
		for step = 1, 6000 do
			if found >= 3 then break end
			local angle, away = step * 2.399, math.sqrt(step / 6000) * 900
			local x, z = zone.X + math.cos(angle) * away, zone.Z + math.sin(angle) * away
			local height = Map.Height(x, z)
			if height > Map.WaterLevel + 0.5 and height < Map.WaterLevel + 12 and Map.ZoneAt(x, z) == zone then
				for turn = 0, 7 do
					local a = turn * math.pi / 4
					local at = V(x, height + 3, z)
					local spot = F.FindSpot(at, V(math.cos(a), 0, math.sin(a)), Map.Height, Map.WaterLevel)
					if spot and Map.ZoneAt(spot.X, spot.Z) == zone then
						found += 1
						check("server nahození uzná", F.CanCast(at, spot, Map.Height, Map.WaterLevel))
						break
					end
				end
			end
		end
		check("v biomu je kde rybařit: " .. zone.Id, found >= 3)
	end
	for step = 0, 10 do
		local size, value = F.Weigh("FishTrout", "Forest", step / 10)
		check("délka ryby je v mezích", size >= 25 and size <= 55 and value >= 1)
	end
	local _, small = F.Weigh("FishGolden", "Forest", 0.5)
	local _, big = F.Weigh("FishGolden", "Starfall", 0.5)
	check("zlatý kapr má cenu podle biomu", big > small * 20)

	-- Souboj: šikovný hráč rybu vytáhne, kdo nic nedělá nebo jen drží, ten ne.
	local function fight(rod, level, brain)
		local caught, total = 0, 0
		for seed = 1, 60 do
			local rng = seed * 7919 % 233280
			local function random() rng = (rng * 9301 + 49297) % 233280; return rng / 233280 end
			local reel, result = F.NewReel(rod, level), nil
			for _ = 1, 60 * 40 do
				result = F.Reel(reel, brain(reel), 1 / 60, random)
				if result then break end
			end
			if result == "caught" then
				caught += 1
				total += reel.Time
				check("rychleji než na serverový limit to nejde", reel.Time >= F.FastestReel(level))
			end
		end
		return caught / 60, total / math.max(1, caught)
	end
	-- Reaguje se zpožděním a nepřesně, asi jako člověk.
	local function human(delay)
		local seen = {}
		return function(reel)
			if reel.Time < 0.02 then seen = {} end
			table.insert(seen, reel.Fish - reel.Zone - reel.Speed * 0.3)
			return (seen[#seen - delay] or 0) > 0
		end
	end
	local willow, star = F.Rods[1], F.Rods[#F.Rods]
	local easy, seconds = fight(willow, 1, human(12))
	local hard, hardSeconds = fight(willow, 4, human(12))
	local best = fight(star, 4, human(12))
	check("běžnou rybu začátečník chytí", easy > 0.8 and seconds < 9)
	check("lepší prut pomůže s těžkou rybou", best > hard and best > 0.75)
	check("bez hraní se ryba nechytí", fight(willow, 1, function() return false end) < 0.12 and fight(willow, 1, function() return true end) < 0.12)
	print(string.format("rybaření: běžná %.0f %% za %.1f s, epická %.0f %% za %.1f s, s nejlepším prutem %.0f %%", easy * 100, seconds, hard * 100, hardSeconds, best * 100))

	-- Celá výprava na serveru.
	local PD, E, FS = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau"), w.load(S .. "FishingService.luau")
	w.env.typeof = function(value) return type(value) == "userdata" and "Vector3" or type(value) end
	local p = w.join(1)
	PD.Open(p)
	local data = PD.Get(p)
	local root = { Position = V(Map.Finn.X, -1, Map.Finn.Z) }
	p.Character = { FindFirstChild = function(_, name) return name == "HumanoidRootPart" and root or nil end, FindFirstChildOfClass = function() return { Health = 100 } end }
	p.DisplayName = "Adam"
	local spot = F.FindSpot(root.Position, V(0, 0, -1), Map.Height, Map.WaterLevel)
	check("z mola jde nahodit", spot ~= nil)
	check("rybárna stojí na břehu a molo nad hloubkou", Map.Height(14, -84) > Map.WaterLevel + 1 and Map.Height(14, -110) < Map.WaterLevel - 3)
	check("bez prutu to nejde", not FS.Cast(p, spot))
	E.SetPass(p, "AutoEquip", true)
	data.Coins = 1000
	check("prut u Finna", not FS.BuyRod(p, "WillowRod") and not FS.BuyRod(p, "BambooRod") and not FS.BuyRod(p, "Hack") and data.Coins == 1000)
	do
		local Gear, Service = w.load("src/shared/Modules/Equipment.luau"), w.load(S .. "EquipmentService.luau")
		data.Level, data.Coins = 20, 50000
		check("lepší pruty prodává Finn", FS.BuyRod(p, "BambooRod") and FS.BuyRod(p, "BambooRod") and data.Coins < 50000 and Gear.Rod(data).Id == "BambooRod")
		data.Gears, data.Worn = {}, {}
		check("první kus se rovnou nasadí", Service.Give(p, Gear.Roll({ Base = "WillowRod", Rarity = 1, Level = 1 })) ~= nil and Gear.Rod(data).Id == "WillowRod")
		data.Level, data.Coins = 1, 700
		check("s prutem jen v batohu se nerybaří", not FS.Cast(p, spot) and not FS.ChooseBait(p, nil))
		p.SetAttribute = p.SetAttribute or function() end
		check("prut do ruky", Service.Hold(p, "Rod") and data.Hand == "Rod" and not Service.Hold(p, "Pebble") and not Service.Hold(p, "Hack") and not Service.Hold(p, 5))
	end
	check("na souš se nenahazuje", not FS.Cast(p, V(0, 0, -60)) and not FS.Cast(p, "x"))
	check("nahození", FS.Cast(p, spot) and FS.State(p) == "Wait" and not FS.Cast(p, spot))
	check("moc brzký zásek rybu vyplaší", FS.Hook(p) == false and FS.State(p) == nil)
	FS.Cast(p, spot)
	local function walk(seconds)
		for _ = 1, seconds * 10 do w.clock += 0.1; if not FS.Step(p, w.clock) or FS.State(p) == "Bite" then break end end
	end
	walk(20)
	check("ryba zabere", FS.State(p) == "Bite")
	local level = FS.Hook(p)
	check("zásek", type(level) == "number" and FS.State(p) == "Reel")
	check("hned vytáhnout nejde", not FS.Land(p, true) and FS.State(p) == nil and next(data.Inventory) == nil)
	FS.Cast(p, spot); walk(20); FS.Hook(p)
	w.clock += 8
	check("úlovek je v batohu", FS.Land(p, true) == true and E.BackpackCount(data) == 1 and next(data.Fish) ~= nil)
	local id = next(data.Inventory)
	check("je to ryba z lesa a Shelby ji nechce", (F.Fish[id].Zone == "Forest" or F.Fish[id].Zone == nil) and E.SellAll(p, "Goods") == 0 and E.SellAll(p, "Mushrooms") == 0)
	check("Finn ji koupí", FS.Sell(p) and E.BackpackCount(data) == 0 and data.Coins > 700)
	FS.Cast(p, spot); walk(20); w.clock += 3; FS.Step(p, w.clock)
	check("kdo nezasekne, o rybu přijde", FS.State(p) == nil)
	FS.Cast(p, spot)
	root.Position += V(9, 0, 0)
	FS.Step(p, w.clock)
	check("kdo odejde, sbalí prut", FS.State(p) == nil)

	-- Návnady.
	root.Position -= V(9, 0, 0)
	local attributes = {}
	p.GetAttribute = function(_, name) return attributes[name] end
	p.SetAttribute = function(_, name, value) attributes[name] = value end
	check("co je návnada", F.BaitFor("Worm") == F.Baits.Worm and F.BaitFor("FishMinnow") == F.Baits.Small and F.BaitFor("FishCapcarp") == nil and F.BaitFor("FishBoot") == nil and F.BaitFor("Small") == nil and F.BaitFor("Red") == nil)
	data.Inventory = { Worm = { Count = 2, Value = 6 }, FishMinnow = { Count = 1, Value = 30 }, Red = { Count = 1, Value = 5 } }
	data.Slime = 1
	check("hráč vidí, co může dát na háček", #F.BaitsOf(data) == 3 and F.BaitsOf(data)[1].Id == "Worm")
	check("cizí návnada nejde", not FS.ChooseBait(p, "FishPerch") and not FS.ChooseBait(p, "Red") and not FS.ChooseBait(p, 5) and attributes.Bait == nil)
	check("červík se vybere a spotřebuje", FS.ChooseBait(p, "Worm") and FS.Cast(p, spot) and data.Inventory.Worm.Count == 1 and attributes.Bait == "Worm")
	FS.Stop(p, "left") FS.Cast(p, spot) FS.Stop(p, "left")
	check("poslední kus a návnada se odloží", data.Inventory.Worm == nil and attributes.Bait == nil)
	check("sliz funguje pořád", FS.ChooseBait(p, "Slime") and FS.Cast(p, spot) and data.Slime == 0)
	FS.Stop(p, "left")
	check("bez návnady", FS.ChooseBait(p, nil) and FS.Cast(p, spot) and data.Inventory.FishMinnow.Count == 1)
	FS.Stop(p, "left")
	do
		local function share(bait)
			local good, size = 0, 0
			for index = 1, 2000 do
				local fish = F.Fish[F.Roll("Forest", 0, (index - 0.5) / 2000, bait, 1)]
				good += fish.RarityLevel >= 3 and 1 or 0
				size += select(3, F.Weigh("FishTrout", "Forest", (index - 0.5) / 2000, bait ~= nil and F.BaitFor(bait).Big))
			end
			return good / 2000, size / 2000
		end
		local plain, usual = share(nil)
		local small, big = share("FishMinnow")
		check("na rybku berou vzácnější a větší ryby, ale pomaleji", small > plain * 2 and big > usual * 1.3 and F.Baits.Small.Speed < 1 and F.Baits.Worm.Speed > 1)
	end
	data.Inventory, data.Slime = {}, 0

	-- Obrazovky.
	w.services.Players.LocalPlayer = p
	local gui, sent = roblox.Instance.new("ScreenGui"), {}
	local shop = w.load("src/client/Ui/FishShop.luau").Create(gui, function(name, value) sent[name] = value or true end, function() end)
	local state = { Coins = 5000, Level = 8, Owned = {}, Slime = 2, Gears = { g1 = { Base = "WillowRod", Rarity = 1, Level = 1, Stats = { { "Bite", 0.2, 0 } } } }, Worn = { Rod = "g1" }, Inventory = { FishTrout = { Count = 2, Value = 90 }, Red = { Count = 1, Value = 5 } }, SellMultiplier = 1, Fish = { FishTrout = 44 } }
	shop.Update(state)
	shop.Open()
	check("Finn vykupuje jen ryby", gui.FishShop:FindFirstChild("FishTrout", true) ~= nil and gui.FishShop:FindFirstChild("Red", true) == nil)
	activated[gui.FishShop:FindFirstChild("BambooRod", true):FindFirstChild("Buy", true)].Fire()
	check("prut se dá koupit", sent.buyRod == "BambooRod")
	activated[gui.FishShop:FindFirstChild("Choose", true)].Fire()
	check("dá se vybrat, co prodat", sent.openSell.Kind == "Fish")
	activated[gui.FishShop:FindFirstChild("SellAll", true)].Fire()
	check("ryby se dají prodat", sent.sell.Kind == "Fish")
	local Game, Fx = w.load("src/client/Ui/FishingGame.luau"), w.load("src/client/Ui/FishingFx.luau")
	local ui = Game.Create(gui)
	ui.Update(state)
	ui.Phase({ Phase = "Cast" })
	local Hint = w.load("src/client/Ui/ActionHint.luau")
	check("čeká se na záběr", gui.Fishing.Note.Visible and Hint.Current.Text == "stop fishing" and not gui.Fishing.Baits.Visible)
	ui.Phase({ Phase = "Bite" })
	check("záběr je vidět", gui.Fishing.Alarm.Visible and Hint.Current.Text == "pull!")
	ui.Phase({ Phase = "End", Reason = "caught", Id = "FishTrout", Size = 51, Value = 60, Record = true })
	check("karta úlovku", gui.CatchCard:FindFirstChild("Size", true).Text == "51 cm" and gui.CatchCard:FindFirstChild("Record", true) ~= nil and not gui.Fishing.Alarm.Visible)
	check("po výlovu se nic nenabízí", Hint.Current == nil)
	Hint.Create(gui)
	Hint.Set("Gather", { Text = "mine copper ore", Progress = 0.5 })
	check("nápověda uprostřed", gui.Action.Visible and gui.Action:FindFirstChild("Caption", true).Text == "to mine copper ore" and gui.Action:FindFirstChild("Track", true).Visible)
	Hint.Set("Gather", { Plain = "You need an axe for this", Text = "x", Bad = true })
	check("když něco chybí, klávesa se nenabízí", not gui.Action:FindFirstChild("Key", true).Visible and gui.Action:FindFirstChild("Caption", true).Text == "You need an axe for this")
	Hint.Set("Gather", nil)
	check("a zase zmizí", not gui.Action.Visible)
	do
		-- Zbraň zmizí, když má hráč v ruce něco jiného, a pak se vrátí taková, jaká byla.
		local Fight = w.load("src/client/Ui/Fight.luau")
		local character, weapon = roblox.Instance.new("Model"), roblox.Instance.new("Model")
		weapon.Name, weapon.Parent = "ShroomWeapon", character
		local blade, glass = roblox.Instance.new("Part"), roblox.Instance.new("Part")
		blade.Transparency, glass.Transparency = 0, 0.5
		blade.Parent, glass.Parent = weapon, weapon
		Fight.Hide(character, true)
		check("zbraň je schovaná", blade.Transparency == 1 and glass.Transparency == 1)
		Fight.Hide(character, true)
		Fight.Hide(character, false)
		check("a vrátí se", blade.Transparency == 0 and math.abs(glass.Transparency - 0.5) < 0.001)
	end
	for _, phase in { "Cast", "Bite", "Reel" } do
		for step = 0, 40 do
			check("splávek zůstává u svého místa", (Fx.Float(phase, 0.8 + step * 0.13, V(0, 0, 0), V(20, -4, 0)) - V(20, -4, 0)).Magnitude < 2.6)
		end
	end
end

---------------------------------------------------------------- sbírání jako výzva, varianty a Boss UI
do
	local w = newWorld()
	local M = "src/shared/Modules/"
	local threads = {}
	w.env.task.spawn = function(fn) local thread = coroutine.create(fn); table.insert(threads, thread); assert(coroutine.resume(thread)) end
	w.env.task.wait = function() return coroutine.yield() end
	local function run(seconds)
		for _ = 1, math.floor(seconds / 0.1 + 0.5) do
			w.clock += 0.1
			for _, thread in threads do
				if coroutine.status(thread) == "suspended" then assert(coroutine.resume(thread)) end
			end
		end
	end
	local Challenges, Variants, Data = w.load(M .. "Challenges.luau"), w.load(M .. "Variants.luau"), w.load(M .. "MushroomData.luau")
	local Handler, Auras, Manifest = w.load(S .. "ChallengeHandler.luau"), w.load(M .. "Auras.luau"), w.load("src/tools/ModelManifest.luau")
	local p, friend = w.join(1), w.join(2)
	local hurt = 0
	local function body(player)
		local root = { Position = V0(0, 3, 0), AssemblyLinearVelocity = V0(0, 0, 0) }
		local humanoid = { Health = 100, TakeDamage = function(_, amount) hurt += amount end }
		player.Character = { FindFirstChild = function() return root end, FindFirstChildOfClass = function() return humanoid end }
		return root
	end
	p.Parent, friend.Parent = w.services.Players, w.services.Players
	local root, other = body(p), body(friend)
	other.Position = V0(500, 3, 500)

	-- Každá houba, která není boss, má výzvu, a všechny druhy výzev jdou splnit i pokazit.
	local kinds = {}
	for id, info in Data do
		local challenge = Challenges.List[id]
		local boss = table.find(info.Abilities, "Elite") ~= nil
		check("houba nejde sebrat jen tak: " .. id, boss == (challenge == nil))
		check("houba má tři varianty: " .. id, Variants.Looks[id] ~= nil and #Variants.Looks[id] == 2)
		if challenge then
			kinds[challenge.Kind] = true
			check("úlomky mají model: " .. id, challenge.Kind ~= "Shards" or challenge.Item == "Ball" or Manifest[challenge.Item] ~= nil)
		end
	end
	local folder = roblox.Instance.new("Folder")
	local function start(id, full)
		local model = roblox.Instance.new("Model")
		model.Parent = folder
		local area = roblox.Instance.new("Part")
		area.Name, area.Position, area.Size, area.Parent = "Area", V0(0, 2, 0), V0(3, 4, 3), model
		local game_ = { Model = model, Hops = 0 }
		Handler.Setup(model, id, {
			Area = area, Spot = V0(0, 0, 0), Color = roblox.Color3.new(1, 1, 1),
			GroundAt = function(x, z) return V0(x, 0, z), V0(0, 1, 0) end,
			MayInteract = function() return true end,
			Detector = function() return { MouseClick = { Connect = function(_, fn) game_.Click = fn end } } end,
			Award = function(player) if full then return nil end game_.Winner = player return 10 end,
			Win = function() model:SetAttribute("Gone", true); model.Parent = nil end,
			FindSpot = function() return V0(10, 0, 0) end,
			Move = function() game_.Hops += 1 end,
		})
		return game_
	end
	for id, challenge in Challenges.List do
		root.Position, root.AssemblyLinearVelocity = V0(2, 3, 0), V0(0, 0, 0)
		local try = start(id)
		check("bez snahy houba není: " .. id, try.Winner == nil)
		if challenge.Kind == "Tap" or challenge.Kind == "Hop" then
			for _ = 1, challenge.Count do
				check("výzva neskončí předčasně: " .. id, try.Winner == nil)
				run(challenge.Kind == "Hop" and 0.6 or 0.1)
				try.Click(p)
			end
		elseif challenge.Kind == "Timing" then
			for _ = 1, 200 do
				if try.Winner then break end
				run(0.1)
				if Challenges.IsOpen(challenge, w.clock - try.Model:GetAttribute("ChallengeStart")) then try.Click(p) end
			end
		elseif challenge.Kind == "Gaze" then
			for _ = 1, 100 do
				if try.Winner then break end
				run(0.1)
				local t = w.clock - try.Model:GetAttribute("ChallengeStart")
				local angle = Challenges.LookAngle(challenge, t) + math.pi
				root.Position = V0(math.sin(angle) * 5, 3, math.cos(angle) * 5)
				if t > 1 then try.Click(p) end
			end
		elseif challenge.Kind == "Still" then
			run(challenge.Seconds + 0.5)
		elseif challenge.Kind == "Shards" then
			try.Click(p)
			for _, part in try.Model:GetChildren() do
				if part.Name == "Shard" then
					root.Position = part.Position
					run(0.1)
				end
			end
		else
			run(challenge.GatherSeconds * 4)
			check("kruh měří čas: " .. id, (try.Model:GetAttribute("Progress") or 0) > 0)
			continue
		end
		check("výzva jde splnit: " .. id, try.Winner == p)
	end
	check("jsou tu všechny druhy výzev", kinds.Tap and kinds.Timing and kinds.Still and kinds.Circle and kinds.Hop and kinds.Shards and kinds.Gaze)

	-- Chyby
	root.Position = V0(2, 3, 0)
	run(5)
	hurt = 0
	local cactus = start("Cactus")
	run(0.6)
	cactus.Click(p)
	check("kaktus píchne", hurt == Challenges.List.Cactus.Hurt and cactus.Winner == nil)
	run(5)
	local toxic = start("Toxic")
	run(0.6)
	toxic.Click(p)
	check("jedovatá houba otráví", Auras.Effects(p)[1] ~= nil and Auras.Effects(p)[1].Id == "Toxic")
	local iced = start("Iced")
	for _ = 1, 5 do run(0.1); iced.Click(p) end
	local before = iced.Model:GetAttribute("Progress")
	run(3)
	check("houba zaleze zpátky", before > 0.5 and iced.Model:GetAttribute("Progress") == 0 and iced.Winner == nil)
	local bell = start("Frostbell")
	run(3)
	root.AssemblyLinearVelocity = V0(10, 0, 0)
	run(0.2)
	check("pohyb zruší čekání", bell.Model:GetAttribute("Progress") == 0)
	root.AssemblyLinearVelocity = V0(0, 0, 0)
	run(3)
	check("po pohybu se čeká znovu", bell.Winner == nil)
	run(3)
	check("a pak se povede", bell.Winner == p)
	local star = start("Star")
	star.Click(p)
	run(Challenges.List.Star.Seconds + 0.5)
	check("pozdě posbírané úlomky zmizí", star.Winner == nil and #star.Model:GetChildren() == 1 and star.Model:GetAttribute("ShardsUntil") == nil)
	local packed = start("Button", true)
	for _ = 1, 4 do run(0.1); packed.Click(p) end
	check("s plným batohem houba zůstane", packed.Winner == nil and packed.Model.Parent ~= nil)

	-- Varianty
	local counts = { 0, 0, 0 }
	for index = 1, 10000 do counts[Variants.Roll({}, false, (index - 0.5) / 10000)] += 1 end
	check("varianty jsou různě vzácné", counts[1] > counts[2] * 3 and counts[2] > counts[3] * 3 and counts[3] > 400)
	local better = 0
	for index = 1, 10000 do better += Variants.Roll({ Luck = 15 }, true, (index - 0.5) / 10000) == 3 and 1 or 0 end
	check("štěstí pomáhá i variantám", better > counts[3] * 1.5)
	check("vzácnější varianta má větší šanci na lepší raritu", Variants.Tiers[1].Luck < Variants.Tiers[2].Luck and Variants.Tiers[2].Luck < Variants.Tiers[3].Luck and Variants.Better("Moss") == "Rare" and Variants.Better("Golden") == "Mythic")
	local names = {}
	for id in Data do
		local look = roblox.Instance.new("Model")
		look:SetAttribute("Height", 5)
		look:SetAttribute("Width", 4)
		for index, color in { roblox.Color3.fromRGB(220, 60, 50), roblox.Color3.fromRGB(240, 230, 210) } do
			local part = roblox.Instance.new("Part")
			part.Name, part.Size, part.Color, part.CFrame, part.Parent = "Part" .. index, V0(3, 2, 3), color, roblox.CFrame.new(0, 5 - index * 2, 0), look
		end
		local prints = {}
		for index = 1, 3 do
			local _, name = Variants.Get(id, index)
			check("jméno varianty je jedinečné: " .. name, names[name] == nil)
			names[name] = true
			local model = Variants.Build(look, id, index)
			local sum = #model:GetChildren() .. ""
			for _, part in model:GetChildren() do sum ..= part.Color:ToHex() .. string.format("%.2f", part.Size.Y) end
			check("varianta vypadá jinak: " .. name, prints[sum] == nil)
			prints[sum] = true
		end
	end

	-- Podíl z bosse a lepší rarita v batohu
	local PD, E = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau")
	local data = PD.Open(p)
	data.Level = 40
	E.Collect(p, "King", 1000, true, { Variant = 1, Share = 0.6 })
	check("podíl z bosse je podle poškození", data.Inventory.King.Value == 600)
	data.Dex.Red = true
	E.Collect(p, "Red", 100, true, { Variant = 3, Lucky = true })
	check("lepší rarita zvedne cenu a varianta se zapíše", data.Inventory.Red.Value == 250 and data.Variants.Red3 == true)

	-- Obrazovka
	local gui = roblox.Instance.new("ScreenGui")
	w.services.Players.LocalPlayer = p
	p.DisplayName = "Adam"
	local bar = w.load("src/client/Ui/BossBar.luau").Create(gui)
	local boss = roblox.Instance.new("Model")
	for name, value in { MushroomId = "King", Variant = 2, HP = 300, MaxHP = 1000, Board = "2:400;1:300" } do boss:SetAttribute(name, value) end
	bar.Show(boss)
	check("pruh bosse je vidět", gui.BossBar.Visible and gui.BossBar.Title.Text == "Usurper king" and gui.BossBar.Board.Row2.Visible and not gui.BossBar.Board.Row3.Visible)
	bar.Show(nil)
	check("pruh bosse zmizí", not gui.BossBar.Visible)
	local result = bar.Result({ Id = "King", Variant = 1, Board = { { Name = "Nikol", UserId = 2, Damage = 700, Share = 0.7, Value = 2100 }, { Name = "Adam", UserId = 1, Damage = 300, Share = 0.3, Value = 900 } } })
	check("výsledek ukáže podíly", result.Card.Place1.Percent.Text == "70%" and result.Card.Place2.Player.Text == "Adam (you)")
	local Fx, Shrooms = w.load("src/client/Ui/ChallengeFx.luau"), w.load("src/client/Ui/Shrooms.luau")
	for id, challenge in Challenges.List do
		for step = 0, 40 do
			local text, tone = Challenges.Describe(challenge, step * 0.21, 0.5, nil)
			check("nápověda má text: " .. id, #text > 2 and (tone == "Good" or tone == "Bad" or tone == "Info"))
			local pose = Shrooms.Challenge(challenge, step * 0.21, step / 40, step / 100, 0)
			check("houba při výzvě neuletí: " .. id, pose == nil or pose.Position.Magnitude < 1.6)
		end
		check("tečky kolem houby: " .. id, #Fx.Layout(challenge, 5, 1) == 26)
	end
	check("skok skončí na novém místě", Shrooms.Hop(V0(8, 0, 3), 1).Position.Magnitude < 0.01 and (Shrooms.Hop(V0(8, 0, 3), 0).Position - V0(8, 0, 3)).Magnitude < 0.01)
	Fx.Show(Fx.Create(), Challenges.List.Toxic, 1, 0.5, nil)
end

---------------------------------------------------------------- domy a nepřátelé
do
	local w = newWorld()
	local M = "src/shared/Modules/"
	local Interiors, Map, Manifest = w.load(M .. "Interiors.luau"), w.load(M .. "WorldMap.luau"), w.load("src/tools/ModelManifest.luau")
	local seen = {}
	for _, building in Map.Buildings do
		if building.Model ~= "Fountain" and building.Model ~= "Market" then
			seen[building.Model] = true
			check("dílna nestojí na cestě ani ve vodě: " .. building.Model, Map.Path(building.X, building.Z) > 16 and Map.RiverDistance(building.X, building.Z) > 30)
		end
	end
	for index, id in Interiors.Order do
		local room = Interiors.Rooms[id]
		local inside = Interiors.Inside(id).Position - Interiors.Origin(id)
		check("místnosti jsou nad sebou", index == 1 or Interiors.Origin(id).Y - Interiors.Origin(Interiors.Order[index - 1]).Y > room.Height + 20)
		for _, item in room.Items do
			local info = Manifest["Furn" .. item[1]]
			check("nábytek existuje: " .. item[1], info ~= nil)
			local reach = 0
			for _, part in info.Parts do reach = math.max(reach, math.min(part.Size.X, part.Size.Z) / 2) end
			local x, z = item[2], item[3]
			local edge = room.Round and room.Round - math.sqrt(x * x + z * z) or math.min(room.Width / 2 - math.abs(x), room.Depth / 2 - math.abs(z))
			check("nábytek je v místnosti: " .. id .. " " .. item[1], edge > 0.5)
			-- Patro: nahoře jen nad podlahou patra, dole nic u schodů.
			local loft = room.Loft
			if loft and item[6] then
				check("nahoře stojí na patře: " .. id .. " " .. item[1], item[6] == loft.Y and z + reach < loft.Edge + 0.6)
			elseif loft then
				check("schody jsou volné: " .. id .. " " .. item[1], Interiors.Flat[item[1]] or x - math.min(reach, 2) > 5 - room.Width / 2 or z < loft.Edge - 1)
			end
			check("u dveří je volno: " .. id .. " " .. item[1], Interiors.Flat[item[1]] or math.sqrt((x - inside.X) ^ 2 + (z - inside.Z) ^ 2) > 5)
		end
	end
	-- Dveře tam a zpět
	local delayed = {}
	w.env.task.delay = function(_, fn) table.insert(delayed, fn) end
	local HS = w.load(S .. "HouseService.luau")
	local p, place = w.join(1), nil
	p.Character = { PivotTo = function(_, target) place = target end }
	check("neznámý dům nejde otevřít", not HS.Enter(p, "Castle"))
	local outside = roblox.CFrame.new(5, 3, 7)
	check("vstup do domu", HS.Enter(p, "Tavern", outside) and not HS.Enter(p, "Tavern", outside))
	delayed[1]()
	check("hráč je uvnitř", Interiors.Contains(place.Position))
	HS.Leave(p)
	delayed[2]()
	check("hráč se vrátí před stejný dům", place == outside)

	-- Nepřátelé
	local Foes, ES, Spawning, Items = w.load(M .. "EnemyData.luau"), w.load(S .. "EnemyService.luau"), w.load(M .. "Spawning.luau"), w.load(M .. "Items.luau")
	local Creatures, Auras = w.load("src/client/Ui/Creatures.luau"), w.load(M .. "Auras.luau")
	for _, zone in Map.Zones do
		check("v zóně žijí nepřátelé: " .. zone.Id, #ES.Kinds(zone.Id) >= 1 and Spawning.Zones[zone.Id].Enemies ~= nil)
	end
	for kind, foe in Foes do
		check("kořist existuje: " .. kind, foe.Loot == nil and next(foe.Zones) == nil or Items.Get(foe.Loot) ~= nil)
		check("nepřítel nezabije na jednu ránu a dá se utéct: " .. kind, foe.BiteDamage < w.load(M .. "Progression.luau").MaxHealth(foe.Level, nil) * 0.42 and foe.Level >= 1 and foe.ChaseSpeed < 25)
		check("trest nepřítele je špatný efekt: " .. kind, foe.Effect == nil or Auras.IsBad(Auras.StatusOf(foe.Effect)))
		if foe.Model and next(foe.Zones) then
			check("nepřítel má model: " .. kind, Manifest[foe.Model] ~= nil)
			local model = roblox.Instance.new("Model")
			local base = roblox.Instance.new("Part")
			base.CFrame, base.Parent = roblox.CFrame.new(), model
			model.PrimaryPart = base
			for _, info in Manifest[foe.Model].Parts do
				local part = roblox.Instance.new("Part")
				part.Size, part.CFrame = info.Size, roblox.CFrame.new(info.Center)
				part:SetAttribute("Joint", info.Joint)
				part.Parent = model
			end
			local shape = foe.Model:match("^Pet(%a+)$")
			if shape then
				local joints = w.load(M .. "PetJoints.luau")[shape]
				check("zvíře má klouby peta: " .. kind, joints ~= nil and joints.FR ~= nil and joints.BR ~= nil and joints.Head ~= nil)
				continue
			end
			local rig = Creatures.Rig(model)
			check("nepřítel má klouby: " .. kind, rig ~= nil and rig.Groups.LegA ~= nil and rig.Groups.Head ~= nil)
			for joint, group in rig.Groups do
				for step = 0, 20 do
					local pose = Creatures.Joint(joint, step * 0.13, step * 0.4, step % 3 / 2, step % 5 / 4)
					check("kloub nepřítele neuletí", pose.Position.Magnitude < 0.01 and group.Pivot.Magnitude < 8)
				end
			end
		end
	end
	check("bez hodu se nehází", ES.Decide(Foes.Wolf, 20, 0, false, true, true) == "chase" and ES.Decide(Foes.Crab, 20, 0, false, true, true) == "throw")
	check("u obchodníků je klid", ES.IsSafe(Map.Stands[2].X, Map.Stands[2].Z) and ES.IsSafe(Map.Givers.Swamp.X, Map.Givers.Swamp.Z))
	local Quests = w.load(M .. "Quests.luau")
	for _, zone in Map.Zones do
		if zone.Id ~= "Forest" then
			local quest = Quests.NextAt(zone.Id, 99, 40, function() return 1 end)
			check("zakázka na nepřítele: " .. zone.Id, quest.Kind == "Enemy" and #Quests.Describe(quest) > 10 and Foes[quest.Target].Zones[zone.Id])
		end
	end
end

---------------------------------------------------------------- výbava, výroba a vylepšování
do
	local w = newWorld()
	local M = "src/shared/Modules/"
	local Gear, Recipes, Supplies, Items, Map = w.load(M .. "Equipment.luau"), w.load(M .. "Recipes.luau"), w.load(M .. "Supplies.luau"), w.load(M .. "Items.luau"), w.load(M .. "WorldMap.luau")
	local Progression, F = w.load(M .. "Progression.luau"), w.load(M .. "Fishing.luau")
	-- Losování: vzácnější kusy jsou opravdu vzácnější a mají v průměru lepší staty.
	local counts, quality = {}, {}
	for _ = 1, 20000 do
		local item = Gear.Roll({ Level = 30 })
		counts[item.Rarity] = (counts[item.Rarity] or 0) + 1
		quality[item.Rarity] = (quality[item.Rarity] or 0) + item.Stats[1][2]
		check("kus je v pořádku", Gear.Valid(item) and #item.Stats == Gear.Rarities[item.Rarity].Count or #item.Stats < 4)
	end
	for index = 2, 6 do
		check("vyšší rarita padá míň", counts[index] < counts[index - 1])
		check("vyšší rarita má lepší staty", quality[index] / counts[index] > quality[index - 1] / counts[index - 1])
	end
	check("mýtický je opravdu vzácný", counts[6] < 160)
	print(string.format("rarity: %.1f / %.1f / %.1f / %.1f / %.1f / %.2f %%", counts[1] / 200, counts[2] / 200, counts[3] / 200, counts[4] / 200, counts[5] / 200, counts[6] / 200))
	for _, id in Gear.Order do
		for rarity = 1, 6 do
			local item = Gear.Roll({ Base = id, Rarity = rarity, Level = 40 })
			check("každý základ jde vyrobit v každé raritě: " .. id, Gear.Valid(item) and #Gear.Name(item) > 4 and Gear.Worth(item) > 0 and Gear.Dust(item) >= 1)
		end
	end
	for _, recipe in Recipes.List do
		check("recept má skutečný základ", Gear.Bases[recipe.Base] ~= nil)
		for _, need in recipe.Items do check("surovina existuje: " .. need[1], Items.Get(need[1]) ~= nil) end
		for _, need in recipe.Supplies do check("zásoba existuje", Supplies.List[need[1]] ~= nil) end
	end
	for _, kind in Gear.Kinds do check("i začátečník má co najít", #Gear.Pool(1, kind) >= 1) end

	local PD, E, ES = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau"), w.load(S .. "EquipmentService.luau")
	local p = w.join(1)
	PD.Open(p)
	local data = PD.Get(p)
	data.Level = 10
	local size, damage = Progression.BackpackSize(data.Upgrades, data), Progression.Attack(data.Level, data)
	do
		-- Bez passu si hráč výbavu nasazuje sám, zbraň k tomu patří do lišty.
		local Hotbar = w.load("src/shared/Modules/Hotbar.luau")
		local keep = { table.clone(data.Gears), table.clone(data.Worn), table.clone(data.Slots) }
		local bow = ES.Give(p, { Base = "HunterBow", Rarity = 2, Level = 5, Stats = { { "Power", 0.5, 0 } } })
		check("nic se nenasadí samo", data.Worn.Weapon == nil and Hotbar.Find(data, bow) == nil and not ES.Hold(p, bow))
		check("nasazená zbraň je v liště a v ruce", ES.Wear(p, bow) and data.Worn.Weapon == bow and Hotbar.Find(data, bow) == 1 and data.Hand == "Weapon" and Gear.Fighting(data) == "Bow")
		local power = Progression.Attack(data.Level, data)
		check("prázdné ruce bojují pěstmi", ES.Hold(p, "Fist") and Gear.Fighting(data) == "Fist" and Progression.Attack(data.Level, data) < power)
		local sword = ES.Give(p, { Base = "WoodSword", Rarity = 1, Level = 1, Stats = { { "Power", 0.5, 0 } } })
		check("dvě zbraně v liště se střídají", ES.Wear(p, sword) and Hotbar.Find(data, sword) == 2 and Gear.Fighting(data) == "Sword" and ES.Hold(p, bow) and Gear.Fighting(data) == "Bow" and Hotbar.Layout(data, {})[2].Id == sword)
		check("z lišty ven = pryč z ruky", E.SetSlot(p, { Slot = 1, Id = bow }) and data.Hand == "Fist" and not ES.Hold(p, bow))
		data.Inventory.FlatPebble = { Count = 1, Value = 6 }
		check("kamínek v ruce", ES.Hold(p, "FlatPebble") and data.Hand == "FlatPebble")
		data.Inventory.FlatPebble = nil
		Hotbar.Settle(data)
		check("když dojde, ruka je prázdná", data.Hand == "Fist")
		data.Gears, data.Worn, data.Slots, data.Hand = keep[1], keep[2], keep[3], "Weapon"
		E.SetPass(p, "AutoEquip", true)
	end
	local pack = ES.Give(p, { Base = "TrailPack", Rarity = 6, Level = 35, Stats = { { "Space", 1, 0 } } })
	-- Menší batoh zůstane jako věc, větší se nasadí sám a starý nikam nezmizí.
	do
		local small = ES.Give(p, { Base = "TrailPack", Rarity = 1, Level = 1, Stats = { { "Space", 0, 0 } } })
		check("menší batoh se sám nenasadí", small ~= nil and PD.Get(p).Worn.Pack == pack and PD.Get(p).Gears[small] ~= nil)
		PD.Get(p).Worn.Pack = small
		local big = ES.Give(p, { Base = "TrailPack", Rarity = 6, Level = 35, Stats = { { "Space", 1, 0 } } })
		check("větší batoh se nasadí sám", PD.Get(p).Worn.Pack == big and PD.Get(p).Gears[small] ~= nil)
		PD.Get(p).Worn.Pack, PD.Get(p).Gears[small], PD.Get(p).Gears[big] = pack, nil, nil
	end
	ES.Give(p, { Base = "BarkGloves", Rarity = 6, Level = 35, Stats = { { "Damage", 1, 0 }, { "Crit", 1, 0 } } })
	check("nasazený batoh přidá místo", Progression.BackpackSize(data.Upgrades, data) == size + 90 + Progression.BaseBackpack - Progression.Pockets)
	check("rukavice přidají sílu", math.abs(Progression.Attack(data.Level, data) - damage - 16) < 0.01 and Progression.Crit(data) > Progression.CritChance)
	check("sundat a nasadit", ES.Wear(p, pack) and Progression.BackpackSize(data.Upgrades, data) == size and ES.Wear(p, pack) and data.Worn.Pack == pack and not ES.Wear(p, "g99") and not ES.Wear(p, {}))

	-- Bram.
	local root = { Position = roblox.Vector3.new(Map.Keepers.Bram.X, 3, Map.Keepers.Bram.Z) }
	p.Character = { FindFirstChild = function(_, name) return name == "HumanoidRootPart" and root or nil end, FindFirstChildOfClass = function() return nil end }
	data.Coins, data.Inventory, data.Slime, data.Supplies = 1000, { Moss = { Count = 5, Value = 50 }, Acorn = { Count = 4, Value = 40 } }, 3, {}
	local Craft, Rules = w.load(S .. "CraftService.luau"), w.load(M .. "Crafting.luau")
	local plan = Rules.Plan("Forge", "GardenGloves")
	local perfect = {}
	for index = 1, #plan do perfect[index] = 1 end
	local before = 0
	for _ in data.Gears do before += 1 end
	check("výroba vezme suroviny hned", Craft.Begin(p, { Place = "Forge", Id = "GardenGloves" }) and data.Coins == 850 and data.Inventory.Moss == nil and data.Inventory.Acorn.Count == 1 and data.Slime == 2)
	check("bez surovin to nejde", not Craft.Begin(p, { Place = "Forge", Id = "GardenGloves" }) and not Craft.Begin(p, { Place = "Forge", Id = "Hack" }) and not Craft.Begin(p, "x") and not Craft.Begin(p, { Place = "Cook", Id = "MushroomSoup" }) and data.Coins == 850)
	check("nesmyslné známky neprojdou", not Craft.Finish(p, "x") and not Craft.Finish(p, {}) and not Craft.Finish(p, { 0 / 0 }))
	w.clock += 60
	local done = Craft.Finish(p, perfect)
	local after, best = 0, 0
	for _, item in data.Gears do after += 1 if item.Base == "GardenGloves" then best = item.Rarity end end
	check("dokonalá práce dá aspoň vzácnou věc", done and done.Tier == 4 and after == before + 1 and best >= 3 and not Craft.Finish(p, perfect))
	-- Kotlík.
	root.Position = roblox.Vector3.new(Map.Kitchen.X, 5, Map.Kitchen.Z)
	data.Inventory = { Button = { Count = 9, Value = 90 }, Acorn = { Count = 5, Value = 50 } }
	check("bez receptu se nevaří", not Craft.Begin(p, { Place = "Cook", Id = "AppleStew" }) and w.load(S .. "JobService.luau").Learn(p, "Forest", function() return 0 end) ~= nil and next(data.Recipes) ~= nil)
	check("vaření", Craft.Begin(p, { Place = "Cook", Id = "MushroomSoup" }) and data.Inventory.Button.Count == 5 and data.Inventory.Acorn.Count == 3)
	check("podvodně rychlé vaření se nepovede", (function() local r = Craft.Finish(p, { 1, 1, 1, 1, 1, 1 }) return r and r.Tier == 1 and data.Inventory.MushroomSoup.Count == 1 end)())
	Craft.Begin(p, { Place = "Cook", Id = "MushroomSoup" })
	w.clock += 60
	check("skvělá polévka", (function() local r = Craft.Finish(p, { 1, 1, 1, 1, 1, 1 }, function() return 0.999 end) return r.Tier == 4 and r.Count == 3 and data.Inventory.FineMushroomSoup.Count == 3 and data.Jobs.Cooking > 0 end)())
	check("jídlo jde sníst a vydrží déle", w.load(M .. "Hotbar.luau").Food("FineMushroomSoup").Status.Heal == 4 and w.load(M .. "Auras.luau").Duration("FineMushroomSoup") == 40)
	root.Position = roblox.Vector3.new(Map.Keepers.Bram.X, 3, Map.Keepers.Bram.Z)
	data.Gears, data.Worn = {}, {}
	local three = {}
	for index = 1, 3 do three[index] = ES.Give(p, Gear.Roll({ Kind = "Boots", Rarity = 2, Level = 10 })) end
	check("dvakrát stejný kus slepit nejde", not ES.Fuse(p, { three[1], three[1], three[2] }) and not ES.Fuse(p, { three[1], three[2] }) and not ES.Fuse(p, "x"))
	check("tři slepí ve vzácnější", ES.Fuse(p, three) and data.Slime == 0 and (function() local uid, item = next(data.Gears); return item.Rarity == 3 and next(data.Gears, uid) == nil and data.Worn.Boots == uid end)())
	local uid = next(data.Gears)
	check("rozebrání dá prach", ES.BreakDown(p, uid) and data.Dust == 5 and next(data.Gears) == nil and data.Worn.Boots == nil and not ES.BreakDown(p, uid))

	do -- začátek s holýma rukama: Bram a Nettie dají první výbavu, každý jednou
		local q = w.join(77)
		PD.Open(q)
		local mine = PD.Get(q)
		mine.Class = "Hunter"
		check("nováček nic nemá", next(mine.Gears) == nil and Progression.BackpackSize(mine.Upgrades, mine) == Progression.Pockets)
		local body = { Position = roblox.Vector3.new(Map.Keepers.Bram.X, 3, Map.Keepers.Bram.Z) }
		q.Character = { FindFirstChild = function() return body end }
		check("batoh se u Brama nešije", ES.Starter(q, "Weapon") and not Craft.Begin(q, { Place = "Forge", Id = "Satchel" }))
		check("první zbraň se vyrobí zadarmo", Craft.Begin(q, { Place = "Forge", Id = "TwigBow" }) and mine.Coins == 0 and Craft.Finish(q, { 1, 1, 1, 1, 1, 1, 1, 1 }) ~= false)
		check("k zbrani dá Bram nářadí", Gear.Worn(mine, "Weapon").Base == "TwigBow" and Gear.Worn(mine, "Pickaxe") ~= nil and Gear.Worn(mine, "Axe") ~= nil and not ES.Starter(q, "Weapon"))
		check("druhá už něco stojí", not Craft.Begin(q, { Place = "Forge", Id = "TwigBow" }))
		body.Position = roblox.Vector3.new(Map.Nettie.X, 3, Map.Nettie.Z)
		check("batoh si ušije u Nettie", ES.Starter(q, "Pack") and Craft.Begin(q, { Place = "Forge", Id = "Satchel" }) and Craft.Finish(q, { 1, 1, 1, 1, 1 }) ~= false and Gear.Worn(mine, "Pack").Base == "Satchel" and Progression.BackpackSize(mine.Upgrades, mine) >= Progression.BaseBackpack)
		check("druhý batoh už zadarmo není", not ES.Starter(q, "Pack") and not Craft.Begin(q, { Place = "Forge", Id = "Satchel" }))
	end

	-- Velvet.
	local charm = ES.Give(p, { Base = "CloverCharm", Rarity = 2, Level = 5, Stats = { { "Luck", 0.3, 0 } } })
	data.Coins, data.Dust = 50000, 500
	check("vylepšuje se jen u Velvet", not ES.Enchant(p, { Uid = charm, Stat = 1 }))
	root.Position = roblox.Vector3.new(Map.Velvet.X, 5, Map.Velvet.Z)
	local luck = Gear.Stat(data, "Luck")
	check("vylepšení zvedne stat", ES.Enchant(p, { Uid = charm, Stat = 1 }) and Gear.Stat(data, "Luck") > luck and data.Coins < 50000 and data.Dust < 500)
	check("špatný stat nic nestojí", not ES.Enchant(p, { Uid = charm, Stat = 4 }) and not ES.Enchant(p, { Uid = charm }) and not ES.Enchant(p, nil))
	for _ = 1, 10 do ES.Enchant(p, { Uid = charm, Stat = 1 }) end
	check("má to strop", data.Gears[charm].Stats[1][3] == Gear.MaxPlus)
	-- Svitky.
	local SC = w.load(M .. "Scrolls.luau")
	local flaws, tiers = 0, { 0, 0, 0 }
	for _ = 1, 400 do
		local one = SC.Roll(1)
		tiers[one.Tier] += 1
		flaws += one.Gains[#one.Gains][2] < 0 and 1 or 0
		check("vylosovaný svitek je platný", SC.Valid(one) and one.Gains[1][2] > 0)
	end
	check("svitky mají háčky a různé druhy", flaws > 80 and flaws < 300 and tiers[1] > tiers[2] and tiers[2] > tiers[3] and tiers[3] > 0)
	for _, info in SC.List do
		for _, kind in info.Kinds do
			check("druh výbavy existuje: " .. info.Id, (function() for _, base in Gear.Bases do if base.Kind == kind then return true end end end)())
		end
		for _, id in { info.Good[1], info.Good[2], info.Bad[1], info.Bad[2] } do check("stat svitku existuje: " .. info.Id, Gear.Stats[id] ~= nil) end
	end
	data.Coins, data.Dust = 50000, 500
	data.Scrolls = { a = { Id = "Clover", Tier = 1, Gains = { { "Luck", 0.2 }, { "Value", -0.1 } } }, b = { Id = "Fury", Tier = 1, Gains = { { "Power", 0.2 } } }, c = { Id = "Clover", Tier = 2, Gains = { { "Luck", 0.3 } } }, d = { Id = "Owl", Tier = 1, Gains = { { "XP", 0.2 } } }, e = { Id = "Gilt", Tier = 3, Gains = { { "Value", 0.2 } } } }
	local before, worth = Gear.Stat(data, "Luck"), Gear.Stat(data, "Value")
	root.Position += roblox.Vector3.new(300, 0, 0)
	check("svitek píše jen Velvet", not ES.Write(p, { Uid = charm, Scroll = "a" }))
	root.Position -= roblox.Vector3.new(300, 0, 0)
	check("cizí kouzlo na amulet nejde", not ES.Write(p, { Uid = charm, Scroll = "b" }) and data.Coins == 50000)
	check("svitek přidá i ubere", ES.Write(p, { Uid = charm, Scroll = "a" }) and Gear.Stat(data, "Luck") > before and Gear.Stat(data, "Value") < worth and data.Scrolls.a == nil and data.Dust == 494)
	check("stejné kouzlo dvakrát nejde", not ES.Write(p, { Uid = charm, Scroll = "c" }))
	local lucky, loss = Gear.Stat(data, "Luck"), Gear.Stat(data, "Value")
	check("za prach je silnější a háček menší", ES.Magic(p, { Uid = charm, Index = 1 }) and Gear.Stat(data, "Luck") > lucky and Gear.Stat(data, "Value") > loss and data.Dust < 494)
	for _ = 1, 9 do ES.Magic(p, { Uid = charm, Index = 1 }) end
	check("zesílení má strop", data.Gears[charm].Magic[1].Plus == SC.MaxPlus)
	check("vejdou se tři", ES.Write(p, { Uid = charm, Scroll = "d" }) and ES.Write(p, { Uid = charm, Scroll = "e" }) and Gear.Valid(data.Gears[charm]))
	data.Scrolls.f = { Id = "Clover", Tier = 1, Gains = { { "Luck", 0.2 } } }
	check("čtvrté ne", not ES.Write(p, { Uid = charm, Scroll = "f" }) and data.Scrolls.f ~= nil)
	check("spálení uvolní místo", ES.Magic(p, { Uid = charm, Index = 2, Burn = true }) and #data.Gears[charm].Magic == 2 and not ES.Magic(p, { Uid = charm, Index = 7 }) and not ES.Magic(p, nil))
	data.Scrolls = {}
	for _ = 1, SC.Carry + 5 do ES.FindScroll(p, 0) end
	check("svitků je nejvýš daný počet", (function() local n = 0 for _ in data.Scrolls do n += 1 end return n end)() == SC.Carry)
	for _ = 1, 80 do ES.Give(p, Gear.Roll({ Level = 1 }), true) end
	local total = 0
	for _ in data.Gears do total += 1 end
	check("výbavy je nejvýš daný počet", total == Gear.Max)

	-- Návnada.
	for _ = 1, 300 do
		local id = F.Roll("Forest", 0, math.random())
		check("bez slizu slizová ryba nezabere", id ~= "FishGulper")
	end
	check("na sliz ano", F.Roll("Forest", 0, 0.5, "Slime", 0.1) == "FishGulper" and F.Roll("Forest", 0, 0.5, "Slime", 0.99) ~= "FishGulper")

	-- Okna.
	w.services.Players.LocalPlayer = p
	w.env.task.delay = function() end
	local gui, sent = roblox.Instance.new("ScreenGui"), {}
	local Workshop = w.load("src/client/Ui/Workshop.luau")
	local function act(name, value) sent[name] = value end
	local forge, enchant = Workshop.Create(gui, "Forge", act, function() end), Workshop.Create(gui, "Enchant", act, function() end)
	local gears = {}
	for index = 1, 9 do gears["g" .. index] = Gear.Roll({ Level = 20, Rarity = (index - 1) // 3 + 1 }) end
	local state = { Coins = 99999, Level = 12, Slime = 9, Dust = 99, Supplies = { Rope = 9, Nails = 9 }, Inventory = { Moss = { Count = 9, Value = 9 }, Acorn = { Count = 9, Value = 9 } }, Gears = gears, Worn = { [Gear.Bases[gears.g9.Base].Kind] = "g9" }, Upgrades = {} }
	forge.Update(state); enchant.Update(state)
	forge.Open()
	activated[gui.Forge.Body.Detail.Craft].Fire()
	check("okno výroby", sent.handcraft.Place == "Forge" and sent.handcraft.Id == Recipes.List[1].Base)
	forge.Tab("Fuse")
	for _, id in { "g1", "g2", "g3" } do activated[gui.Forge.Body.Shelf:FindFirstChild(id)].Fire() end
	check("lepí se jen stejná rarita", gui.Forge.Body.Shelf:FindFirstChild("g5") == nil)
	activated[gui.Forge.Body.Detail.Fuse].Fire()
	check("okno lepení", #sent.fuse == 3)
	forge.Tab("Break")
	activated[gui.Forge.Body.Shelf.g9].Fire()
	check("nasazený kus se nerozebere", activated[gui.Forge.Body.Detail.Break] == nil)
	activated[gui.Forge.Body.Shelf.g1].Fire()
	activated[gui.Forge.Body.Detail.Break].Fire()
	check("okno rozebírání", sent.breakDown == "g1")
	enchant.Open()
	activated[gui.Enchant.Body.Detail:FindFirstChild("Improve", true)].Fire()
	check("okno vylepšení", sent.enchant.Uid == "g9" and sent.enchant.Stat == 1)
	gears.g9 = Gear.Roll({ Base = "CloverCharm", Level = 20, Rarity = 5 })
	gears.g9.Magic = { { Id = "Owl", Tier = 1, Gains = { { "XP", 0.2 } }, Plus = 1 } }
	state.Scrolls = { s1 = { Id = "Clover", Tier = 3, Gains = { { "Luck", 0.5 }, { "Health", -0.2 } } }, s2 = { Id = "Fury", Tier = 1, Gains = { { "Power", 0.2 } } } }
	enchant.Update(state)
	enchant.Tab("Scrolls")
	activated[gui.Enchant.Body.Shelf.g9].Fire()
	activated[gui.Enchant.Body.Found.s1].Fire()
	activated[gui.Enchant.Body.Detail.Write].Fire()
	check("okno svitků píše", sent.writeScroll.Uid == "g9" and sent.writeScroll.Scroll == "s1")
	activated[gui.Enchant.Body.Detail.Slot1.Stronger].Fire()
	check("okno svitků zesiluje", sent.magic.Index == 1 and not sent.magic.Burn)
	activated[gui.Enchant.Body.Detail.Slot1.Burn].Fire()
	check("spálení se ptá", not sent.magic.Burn)
	activated[gui.Enchant.Body.Detail.Slot1.Burn].Fire()
	check("a pak spálí", sent.magic.Burn == true)
end

---------------------------------------------------------------- souboj, bossové v dungeonech a okno postavy
do
	local w = newWorld()
	local M, V, CFr = "src/shared/Modules/", roblox.Vector3.new, roblox.CFrame
	local Weapons, Models, Gear, Progression = w.load(M .. "Weapons.luau"), w.load(M .. "WeaponModels.luau"), w.load(M .. "Equipment.luau"), w.load(M .. "Progression.luau")
	local Foes, Bosses, Data = w.load(M .. "EnemyData.luau"), w.load(M .. "DungeonBosses.luau"), w.load(M .. "MushroomData.luau")
	for _, base in Weapons.Bases do
		check("zbraň má model a základ: " .. base[1], Models.Has(base[1]) and Gear.Bases[base[1]] ~= nil and #Models.Build(base[1]):GetChildren() >= 3 and Models.Tip(base[1]) > 0.5)
	end
	-- Žádný druh zbraně nesmí být o moc lepší než ostatní.
	local low, high = math.huge, 0
	for _, id in Weapons.Order do
		local kind = Weapons.Kinds[id]
		local sum = 0
		for _, step in kind.Steps do sum += step end
		local dps = kind.Power * sum / #kind.Steps / (math.max(kind.Every, kind.Ready or 0) + (kind.Charge or 0))
		low, high = math.min(low, dps), math.max(high, dps)
	end
	check("zbraně jsou vyvážené", high / low < 1.7)
	local sword, bow, ahead = Weapons.Kinds.Sword, Weapons.Kinds.Bow, V(0, 0, -1)
	check("meč sekne před sebe, ne za sebe", Weapons.Reaches(sword, V(0, 0, 0), ahead, V(0, 0, -5), 1) and not Weapons.Reaches(sword, V(0, 0, 0), ahead, V(0, 0, 7), 1) and not Weapons.Reaches(sword, V(0, 0, 0), ahead, V(0, 0, -40), 1))
	for _, id in { "Sword", "Spear" } do
		local kind = Weapons.Kinds[id]
		local quick = Weapons.Ready(kind, kind.Every)
		check("rychlé klikání se nevyplatí: " .. id, Weapons.Force(kind, 1) == 1 and Weapons.Force(kind, quick) / kind.Every < 0.75 / kind.Ready and Weapons.Tire(kind, quick) < kind.Tire * 0.5)
	end
	check("kladivo unaví nejvíc na ránu, dýky nejméně", Weapons.Tire(Weapons.Kinds.Hammer, 1) > 3 * Weapons.Tire(sword, 1) and Weapons.Tire(Weapons.Kinds.Daggers, 1) / Weapons.Kinds.Daggers.Every < Weapons.Tire(sword, 1) / sword.Ready)
	check("natažený luk dostřelí dál a unaví víc", Weapons.Reach(bow, 1) > 5 * Weapons.Reach(bow, 0) and Weapons.Reach(bow, 0.5) < Weapons.Reach(bow, 1) and Weapons.Tire(bow, 1) > Weapons.Tire(bow, 0.1))
	check("natažený luk bolí víc", Weapons.Draw(bow, 5) > Weapons.Draw(bow, 0) * 1.8)

	-- Server: rychlost, energie, úskok, štít, zásahy.
	w.env.workspace = { GetAttribute = function() end, FindFirstChild = function() return nil end, Raycast = function() return nil end, GetServerTimeNow = function() return w.clock end }
	w.env.RaycastParams = { new = function() return {} end }
	local PD, Combat = w.load(S .. "PlayerData.luau"), w.load(S .. "CombatService.luau")
	local p = w.join(1)
	PD.Open(p)
	local data = PD.Get(p)
	data.Level = 5
	w.env.task.delay = function(_, fn) fn() end
	local human = { Health = 100, MaxHealth = 100 }
	function human:TakeDamage(amount) self.Health -= amount end
	local root = { Position = V(0, 3, 0) }
	local character = { FindFirstChild = function(_, name) return name == "HumanoidRootPart" and root or nil end, FindFirstChildOfClass = function() return human end }
	p.Character = character
	local function foe(x, z, level)
		local target = { Body = { Position = V(x, 3, z) }, Radius = 1.5, Level = level or 5, Taken = 0, Count = 0 }
		target.Hit = function(_, damage) target.Taken += damage target.Count += 1 return damage end
		target.Off = Combat.Add(target)
		return target
	end
	local near, behind, far = foe(0, -4), foe(0, 9), foe(0, -30)
	data.Gears = { a = { Base = "ThornSword", Rarity = 3, Level = 10, Stats = { { "Power", 0.5, 0 }, { "Leech", 1, 0 } } }, b = { Base = "OakShield", Rarity = 3, Level = 10, Stats = { { "Block", 0.5, 0 } } }, c = { Base = "HunterBow", Rarity = 3, Level = 10, Stats = { { "Power", 0.5, 0 } } } }
	for uid, item in data.Gears do check("pokusná zbraň existuje: " .. uid, Gear.Bases[item.Base] ~= nil) end
	data.Worn = { Weapon = "a", Shield = "b" }
	human.Health = 50
	w.clock += 5
	check("rána mečem zasáhne jen toho vpředu", Combat.Attack(p, ahead) and near.Count == 1 and behind.Count == 0 and far.Count == 0 and human.Health > 50)
	check("dvě rány hned po sobě ne", not Combat.Attack(p, ahead) and near.Count == 1)
	check("podvržený směr nic neudělá", not Combat.Attack(p, "x") and not Combat.Attack(p, V(0, 0, 0)) and not Combat.Attack(p, V(0, 0, -50)) and not Combat.Attack(p, V(0 / 0, 0, 0)))
	data.Worn.Weapon = "c"
	w.clock += 5
	near.Off()
	Combat.Draw(p)
	w.clock += 3
	Combat.Attack(p, ahead)
	local strong = far.Taken
	w.clock += 3
	Combat.Attack(p, ahead)
	check("natažený šíp doletí, sotva natažený spadne dřív", strong > 0 and far.Count == 1)
	check("silnější nepřítel ustojí víc", Weapons.Gap(5, 20) < Weapons.Gap(5, 5) and Weapons.Gap(20, 5) >= Weapons.Gap(5, 5))
	data.Worn.Weapon = "a"
	w.clock += 10
	human.Health = 100
	check("úskok ránu mine", Combat.Dodge(p) and Combat.Hurt(p, human, 30) == 0 and human.Health == 100 and not Combat.Dodge(p))
	w.clock += 1
	check("bez úskoku rána bolí", Combat.Hurt(p, human, 30) == 30 and human.Health == 70 and Combat.InFight(p, 4))
	check("štít ránu ztlumí", Combat.Block(p, true) and Combat.Hurt(p, human, 30) < 15 and not Combat.Attack(p, ahead))
	Combat.Block(p, false)
	w.clock += 20
	local count = 0
	for _ = 1, 12 do w.clock += 0.8 count += Combat.Dodge(p) and 1 or 0 end
	check("energie dojde", count >= 5 and count < 12)

	-- Tvrdost: slabý nepřítel na své úrovni vydrží několik ran, ale ne věčnost.
	for kind, info in Foes do
		local hit = Progression.Attack(info.Level, { Worn = {}, Gears = {} }) * 1.4
		local hits = info.HP / hit
		check("nepřítel vydrží přiměřeně: " .. kind .. string.format(" %.0f", hits), info.Guardian and hits > 100 or not info.Guardian and hits > 3 and hits < 45)
	end

	-- Bossové: každý útok jde včas vidět a vyhnout se mu, pořadí je pevné.
	for id, boss in Bosses.List do
		check("boss má nepřítele: " .. id, Foes[id].Guardian == true)
		for index, phase in boss.Phases do
			local rests, attacks = 0, 0
			for _, attack in phase.Attacks do
				if attack.Kind == "Rest" then
					rests += 1
					check("odpočinek má čas na rány", attack.Seconds >= 2)
				else
					attacks += 1
					check("na úhyb je čas: " .. id .. " " .. attack.Kind, attack.Wait * phase.Speed >= 0.45 and (attack.Kind == "Summon" or attack.Damage < 45))
					if attack.Kind == "Summon" then check("přivolaný existuje", Foes[attack.Enemy] ~= nil) end
				end
			end
			check("fáze má útoky i odpočinek: " .. id .. index, rests >= 1 and attacks >= 3 and (index == 1 and phase.Below == 1 or phase.Below < boss.Phases[index - 1].Below))
		end
		check("fáze se poznají", Bosses.Phase(boss, 1) == 1 and Bosses.Phase(boss, boss.Phases[2].Below) == 2 and Bosses.Phase(boss, 0.01) == 3)
	end
	local origin = V(0, 0, 0)
	check("kruh", Bosses.Hits({ Shape = "Circle", Position = origin, Radius = 5 }, V(4, 3, 0)) and not Bosses.Hits({ Shape = "Circle", Position = origin, Radius = 5 }, V(6, 3, 0)))
	local cone = { Shape = "Cone", Position = origin, Direction = V(0, 0, -1), Radius = 20, Angle = 45 }
	check("výseč", Bosses.Hits(cone, V(3, 3, -10)) and not Bosses.Hits(cone, V(0, 3, 10)) and not Bosses.Hits(cone, V(12, 3, -5)))
	local lane = { Shape = "Line", Position = origin, Direction = V(1, 0, 0), Length = 30, Width = 8 }
	check("čára", Bosses.Hits(lane, V(20, 3, 3)) and not Bosses.Hits(lane, V(20, 3, 6)) and not Bosses.Hits(lane, V(-9, 3, 0)) and not Bosses.Hits(lane, V(40, 3, 0)))
	local fan = Bosses.Shapes(Bosses.List.BroodMother.Phases[1].Attacks[4], origin, V(0, 0, -1), { V(0, 0, -20) }, math.random)
	check("mezi pavučinami je místo", #fan == 3 and (function() for x = -20, 20 do local safe = true for _, shape in fan do safe = safe and not Bosses.Hits(shape, V(x, 3, -20)) end if safe then return true end end end)())
	local Danger = w.load("src/client/Ui/Danger.luau")
	for _, shape in { cone, lane, { Shape = "Circle", Position = origin, Radius = 5 } } do
		-- Nakreslený tvar musí sedět s tím, co opravdu zraňuje.
		for _, piece in Danger.Pieces(shape, 1) do
			check("varování leží v zásahu: " .. shape.Shape, Bosses.Hits(shape, piece[2].Position + V(0, 2, 0)))
		end
		check("varování má dost dílků", #Danger.Pieces(shape, 0.5) == #Danger.Pieces(shape, 1))
	end

	-- Celý boj: hlava bosse na falešných hodinách, vzor útoků se opakuje stejně a mrtvý boss skončí.
	local Boss, Caves = w.load(S .. "DungeonBoss.luau"), w.load(M .. "Caves.luau")
	local function fightOnce(kind, share)
		local cave = Caves.List[kind == "BroodMother" and "WebCave" or "FrostCave"]
		local hall = cave.Halls[cave.Guardian.Hall]
		local home = cave.Origin + V(hall[1], 0, hall[2])
		local body = roblox.Instance.new("Part")
		body.Position = home
		body.Name, body.Size, body.Parent = kind, V(6, 8, 6), roblox.Instance.new("Folder")
		body:SetAttribute("HP", 1000)
		body:SetAttribute("MaxHP", 1000)
		local enemy = { Kind = kind, Cave = kind == "BroodMother" and "WebCave" or "FrostCave", Data = Foes[kind], Body = body, Position = home, Facing = V(0, 0, 1), Attackers = {} }
		local target = { Player = p, Root = { Position = home + V(0, 3, 14) }, Humanoid = { FloorMaterial = Enum and Enum.Material.Grass or roblox.Enum.Material.Grass, Health = 100 }, Cave = enemy.Cave }
		local log, started, hurts, farthest = {}, w.clock, 0, 0
		w.env.task.wait = function(seconds)
			w.clock += seconds or 0.05
			local pattern = body:GetAttribute("Pattern")
			if pattern and pattern ~= log[#log] then table.insert(log, pattern) end
			if body:GetAttribute("Fighting") and share then body:SetAttribute("HP", math.floor(body:GetAttribute("MaxHP") * share)) end
			farthest = math.max(farthest, (V(enemy.Position.X, 0, enemy.Position.Z) - V(home.X, 0, home.Z)).Magnitude)
			if w.clock - started > 60 then enemy.Dead = true end
			return seconds or 0.05
		end
		w.env.task.spawn = function(fn, ...) end
		Boss.Run(enemy, { Targets = function() return { target } end, Hurt = function() hurts += 1 return 10 end, Slow = function() end, Summon = function() end })
		return log, hurts, body, farthest, hall[3]
	end
	for kind, boss in Bosses.List do
		for index, share in { 1, 0.5, 0.1 } do
			local log, hurts, body, farthest, size = fightOnce(kind, share)
			local right = #log > 5
			for place, pattern in log do right = right and pattern == (place - 1) % #boss.Phases[index].Attacks + 1 end
			check("pořadí útoků je pevné: " .. kind .. index .. " " .. table.concat(log, ","), right and body:GetAttribute("Phase") == index)
			check("kdo stojí na místě, dostává rány: " .. kind, hurts >= 3)
			check("boss neopustí síň", farthest < size)
		end
	end

	-- Póza útoku nesmí být nesmyslná a okno postavy se sestaví.
	local w2 = newWorld()
	w2.services.CollectionService.GetTagged = function() return {} end
	local Fight = w2.load("src/client/Ui/Fight.luau")
	for _, kind in { "Fist", "Sword", "Hammer", "Spear", "Bow", "Staff" } do
		for step = 1, 3 do
			check("útok začíná a končí plynule", Fight.Pose(kind, step, 0).Weight < 0.01 and Fight.Pose(kind, step, 1).Weight < 0.01 and Fight.Pose(kind, step, 0.5).Weight > 0.9 and Fight.Pose(kind, step, 0.5).RightShoulder ~= nil)
		end
	end
	-- Kam míří zbraň ve chvíli zásahu: paže a zápěstí složené dohromady (úchop viz GRIPS).
	for kind, info in { Sword = { -62, 1, 0.33 }, Spear = { -72, 1, 0.42 }, Hammer = { -58, 1, 0.5 } } do
		local pose = Fight.Pose(kind, info[2], info[3])
		local way = (pose.RightShoulder * (pose.RightElbow or CFr.new()) * pose.RightWrist * CFr.Angles(math.rad(info[1]), 0, 0)):VectorToWorldSpace(V(0, 1, 0))
		check("zbraň při zásahu míří před hráče: " .. kind, way.Z < -0.55 and math.abs(way.Y) < 0.75)
	end
	check("míření si vybere nepřítele před hráčem", (Fight.Aim(origin, ahead, { V(2, 0, -9), V(0, 0, 5) }, { Near = 20, Angle = 0.7 }) - V(2, 0, -9).Unit).Magnitude < 0.01 and Fight.Aim(origin, ahead, { V(9, 0, 1) }, { Near = 20, Angle = 0.7 }) == ahead)
	local hero = w2.join(1)
	hero.Character = nil
	w2.services.Players.LocalPlayer = hero
	w2.env.task.delay = function() end
	local gui, sent = roblox.Instance.new("ScreenGui"), {}
	w2.services.CollectionService.GetTagged = function() return {} end
	local View = w2.load("src/client/Ui/BagView.luau")
	local Bag = w2.load("src/client/Ui/BagPanel.luau")
	local built, tab = nil, nil
	local panel = Bag.Create(gui, function(name, value) sent[name] = value end, function() end, { Build = function(id) built = id end, Tab = function(name) tab = name end })
	local state = { Level = 12, Coins = 5, Slime = 2, Dust = 3, Supplies = { Map = 1, Mat = 1 }, Inventory = { Apple = { Count = 5, Value = 90 }, Red = { Count = 30, Value = 300 }, Branch = { Count = 9, Value = 9 }, Pebble = { Count = 2, Value = 2 } }, Count = 46, Capacity = 50, SellMultiplier = 1, Gears = data.Gears, Worn = { Weapon = "a" }, Upgrades = {}, Owned = { GearScarf = true }, Outfit = "" }
	panel.Update(state)
	panel.Toggle()
	local box = gui.PanelBag.Body.Parts
	local function tiles() return box.Middle.Tiles end
	local function empty()
		local count = 0
		for _, item in tiles():GetChildren() do count += item.Name == "Empty" and 1 or 0 end
		return count
	end
	check("okno postavy má všechny sloty", box:FindFirstChild("SlotWeapon") and box:FindFirstChild("SlotOutfit") and box:FindFirstChild("SlotShield") and box:FindFirstChild("Totals"))
	check("prázdná místa jen opravdu volná", empty() == 4)
	state.Count = 50
	panel.Update(state)
	check("plný batoh nemá žádné prázdné místo", empty() == 0 and box.Middle.Space.Count.Text:find("Bag full") ~= nil)
	check("volných nikdy není víc než míst", View.Free({ Count = 60, Capacity = 50 }, 3, 42) == 0 and View.Free({ Count = 0, Capacity = 500 }, 3, 42) == 39 and View.Free({ Count = 0, Capacity = 500 }, 60, 42) == 0)
	activated[tiles().c].Fire()
	activated[box.Detail.Wear].Fire()
	check("zbraň jde nasadit", sent.wear == "c")
	activated[box.SlotOutfit].Fire()
	activated[tiles().Scarf].Fire()
	activated[box.Detail.Wear].Fire()
	check("oblečení jde vybrat", sent.outfit == "Scarf")
	activated[box.Middle.Filters.Food].Fire()
	check("filtr jídla", tiles():FindFirstChild("Apple") and not tiles():FindFirstChild("Red") and empty() == 0)
	activated[tiles().Apple].Fire()
	activated[box.Detail.Eat].Fire()
	check("jídlo jde sníst", sent.eat == "Apple")
	activated[box.Detail.Slot].Fire()
	activated[box.Detail.Picture.Slots.Slot4].Fire()
	check("a dát do rychlé lišty", sent.slot.Slot == 4 and sent.slot.Id == "Apple")
	activated[box.Detail.Amount.More].Fire()
	activated[box.Detail.Drop].Fire()
	check("zahodí se zvolený počet", sent.drop.Apple == 2)
	activated[box.Middle.Filters.All].Fire()
	activated[box.Middle.Space.Many].Fire()
	activated[tiles().Red].Fire()
	activated[tiles().Branch].Fire()
	activated[box.Detail.Rows.Red.Amount.Less].Fire()
	activated[tiles().Branch].Fire()
	activated[box.Detail.Drop].Fire()
	check("zahodit jde víc věcí najednou", sent.drop.Red == 29 and sent.drop.Branch == nil and sent.drop.Apple == nil)
	activated[tiles().Branch].Fire()
	check("větve patří k ohni, jinde položit nejdou", box.Detail:FindFirstChild("Place") == nil)
	local Camp = w2.load("src/client/Ui/CampPanel.luau")
	local near = Camp.Near
	Camp.Near = function() return {} end
	panel.Update(state)
	activated[box.Detail.Place].Fire()
	check("u ohně ano", built == "FireFuel")
	panel.Open("Craft")
	check("výroba ukazuje, kolik chybí", box.Detail.Title.Text == "Campfire" and box.Detail.Needs.Pebble.Count.Text == "2 / 4" and box.Detail.Needs.Pebble.More.Text == "2 more" and box.Detail.Needs.Branch.More.Text == "Enough" and activated[box.Detail.Build] == nil)
	state.Inventory.Pebble.Count = 4
	panel.Update(state)
	activated[box.Detail.Build].Fire()
	check("a postaví se rovnou z batohu", built == "Campfire" and not w2.load("src/client/Ui/Motion.luau").IsOpen(gui.PanelBag))
	panel.Open("Craft", "StonePickaxe")
	activated[box.Detail.Show].Fire()
	check("ke kováři ukáže cestu", sent.travel == "Bram")
	panel.Open("Bag")
	activated[gui.PanelBag.Tabs.Jobs].Fire()
	check("záložky vedou do ostatních oken", tab == "Jobs")
	local Crafts = w2.load("src/shared/Modules/Crafts.luau")
	for _, info in Crafts.All(state) do
		check("u výroby je vidět, co chybí: " .. info.Id, #info.Needs > 0 and info.Name ~= "" and (info.Make > 0 or Crafts.Missing(info) ~= "" or info.Coins ~= nil or info.Level ~= nil))
	end
	Camp.Near = near
end

---------------------------------------------------------------- ruční výroba
do
	local w = newWorld()
	local M, V, V2 = "src/shared/Modules/", roblox.Vector3.new, roblox.Vector2.new
	local Crafting, Cooking, Recipes, Items, Props = w.load(M .. "Crafting.luau"), w.load(M .. "Cooking.luau"), w.load(M .. "Recipes.luau"), w.load(M .. "Items.luau"), w.load(M .. "CraftProps.luau")
	local all = {}
	for _, meal in Cooking.List do
		table.insert(all, { "Cook", meal.Id })
		local needed, added = {}, {}
		for _, need in meal.Items do check("surovina jídla existuje a je dostupná: " .. need[1], Items.Get(need[1]) ~= nil and Items.Get(need[1]).Level <= meal.Level + 1) needed[need[1]] = true end
		for _, step in meal.Steps do if step[1] == "Add" then added[step[2]] = true end end
		for id in needed do check("každá surovina se použije: " .. meal.Id, added[id]) end
		for id in added do check("nehází se nic navíc: " .. meal.Id, needed[id]) end
		check("jídlo má efekt a jméno", #meal.Status.Text > 4 and Items.Get(meal.Id).Meal and Items.Get("Fine" .. meal.Id).Meal and Items.Category(meal.Id) == "Meals")
	end
	for _, recipe in Recipes.List do table.insert(all, { "Forge", recipe.Base }) end
	for _, recipe in Recipes.Tack do table.insert(all, { "Forge", recipe.Base }) end
	for _, one in all do
		local plan = Crafting.Plan(one[1], one[2])
		check("postup existuje: " .. one[2], #plan >= 4 and #plan <= 12)
		check("neděje se to samo", Crafting.LeastSeconds(plan) > 2.5 and Crafting.LeastSeconds(plan) < 60)
	end
	check("neznámý recept nemá postup", Crafting.Plan("Cook", "FineMushroomSoup") == nil and Crafting.Plan("Hack", "x") == nil and Crafting.Plan("Forge", {}) == nil)
	check("známky", Crafting.Tier(0) == 1 and Crafting.Tier(0.6) == 2 and Crafting.Tier(0.8) == 3 and Crafting.Tier(1) == 4)
	for id in Props.List do check("vybavení se postaví: " .. id, #Props.Build(id, roblox.CFrame.new()):GetChildren() >= 1) end

	-- Celá výroba rukama falešného hráče: šikovný dostane skvělou známku, nešika špatnou.
	w.services.GuiService = { GetGuiInset = function() return V2(0, 0) end }
	local Scene = w.load("src/client/Ui/CraftScene.luau")
	local size = V2(1280, 720)
	local camera = roblox.CFrame.lookAt(V(0, 10, 13), V(0, 2, 0))
	local point = V(3, 4.4, 1)
	local screen = Scene.Project(camera, size, point)
	check("obrazovka a scéna si odpovídají", (Scene.Reach(camera, size, screen, 4.4) - point).Magnitude < 0.01)
	local function craft(place, id, skill)
		local w3 = newWorld()
		local stageHolder = roblox.Instance.new("Workspace")
		local cam = roblox.Instance.new("Camera")
		w3.env.workspace = stageHolder
		cam.Parent = stageHolder
		stageHolder.CurrentCamera = cam
		cam.ViewportSize = size
		w3.services.Players.LocalPlayer = { Character = nil }
		w3.env.task.spawn = function(fn) fn() end
		w3.services.GuiService = { GetGuiInset = function() return V2(0, 0) end }
		local gui = roblox.Instance.new("ScreenGui")
		gui.Parent = roblox.Instance.new("Folder")
		local got = {}
		local Scene3 = w3.load("src/client/Ui/CraftScene.luau")
		local scene = Scene3.Create(gui, function(name, value) got[name] = value or true if name == "craftBegin" then return true end return { Tier = 2, Score = 0.7, Id = place == "Cook" and id or nil, Count = 2 } end, function(name) got.Toggle = name or "none" end)
		scene.Open(place, id)
		local origin = V(0, 4200, 0)
		local function to(what, spot) scene.Pointer(what, Scene3.Project(scene.Run.Camera, size, spot)) end
		local time, angle = 0, 0
		while scene.Run and not scene.Run.Ended and time < 240 do
			local run = scene.Run
			local step = run.Plan[run.Index]
			if run.Clock > (run.Rest or 0) then
				if step.Kind == "Add" or step.Kind == "Grind" and not step.Loaded then
					if #run.Flights == 0 then
						local target = step.Kind == "Grind" and run.Places.Mortar or run.Places[step.To]
						local wrong = skill < 0.5 and step.Mistakes < 2
						for _, piece in run.Pieces do
							if piece.Home and (piece.Id == step.Item) ~= wrong then
								to("Move", piece.Prop.At.Position)
								local low = piece.Prop.At.Position
								scene.Pointer("Down", Scene3.Project(run.Camera, size, V(low.X, origin.Y + run.Places.Tray.Y + 0.5, low.Z)))
								to("Move", origin + V(target.X, 4.4, target.Z))
								to("Up", origin + V(target.X, 4.4, target.Z))
								break
							end
						end
					end
				elseif step.Kind == "Grind" then
					to("Down", origin + run.Places.Mortar) to("Up", origin + run.Places.Mortar)
				elseif step.Kind == "Heat" then
					local want = skill >= 0.5 and step.State.Heat + (step.State.Speed or 0) * 0.16 < (step.Low + step.High) / 2 or skill < 0.5 and math.floor(time / 1.5) % 2 == 0
					if want ~= run.Down then to(want and "Down" or "Up", origin + run.Places.Bellows) end
				elseif step.Kind == "Stir" then
					angle += (skill >= 0.5 and 6 or 15) * step.Way / 30
					local spot = origin + run.Places.Pot + V(math.cos(angle) * 1.5, 0, math.sin(angle) * 1.5)
					to("Move", spot)
					if not run.Down then to("Down", spot) end
				elseif step.Kind == "Strike" or step.Kind == "Stitch" then
					local offset = run.Clock - step.Begin - Crafting.HitTime(step, step.Next)
					if skill >= 0.5 and offset >= -0.02 or skill < 0.5 and offset >= 0.17 and step.Next % 2 == 0 then to("Down", origin) to("Up", origin) end
				elseif step.Kind == "Fill" then
					local stop = skill >= 0.5 and step.State.Level >= 0.74 or step.State.Level >= 0.42 and skill < 0.5
					if run.Down == stop then to(stop and "Up" or "Down", origin) end
				elseif step.Kind == "Fit" then
					for _, piece in run.Fits do
						if not piece.Placed then
							scene.Pointer("Down", Scene3.Project(run.Camera, size, V(piece.Position.X, origin.Y + 3.5, piece.Position.Z)))
							to("Move", V(piece.Goal.X, origin.Y + 4.4, piece.Goal.Z))
							to("Up", V(piece.Goal.X, origin.Y + 4.4, piece.Goal.Z))
							break
						end
					end
				end
			end
			if scene.Run then scene.Step(1 / 30) end
			time += 1 / 30
		end
		return got, scene, time, gui
	end
	for _, one in { { "Cook", "MushroomSoup" }, { "Cook", "LemonCooler" }, { "Cook", "StarElixir" }, { "Forge", "WoodSword" }, { "Forge", "OakShield" }, { "Forge", "TwigBow" }, { "Forge", "TrailPack" }, { "Forge", "Satchel" }, { "Forge", "Saddle" }, { "Forge", "Horseshoes" }, { "Forge", "MoonSword" } } do
		local plan = Crafting.Plan(one[1], one[2])
		local got, scene, time, gui = craft(one[1], one[2], 1)
		local good = got.craftFinish and Crafting.Score(plan, got.craftFinish) or 0
		check("šikovný hráč výrobu zvládne: " .. one[2] .. string.format(" %.2f za %.0f s", good, time), got.craftBegin ~= nil and got.craftFinish ~= nil and #got.craftFinish == #plan and good > 0.92 and time > Crafting.LeastSeconds(plan) and time < 110)
		local screenGui = gui.Parent.Craft
		local card = screenGui:FindFirstChild("Result")
		check("hodnocení má řádek za každý krok a chválu", card ~= nil and card:FindFirstChild("Row" .. #plan) ~= nil and card.Tips:FindFirstChild("Tip1") ~= nil)
		check("hotová věc je vidět a vznáší se", scene.Run.Trophy ~= nil and scene.Run.Glory ~= nil)
		check("ukáže se výsledek", screenGui:FindFirstChild("Result") ~= nil and got.Toggle == "Craft")
		activated[screenGui.Result.Ok].Fire()
		check("scéna se po sobě uklidí", scene.Run == nil and not screenGui.Enabled and got.Toggle == "none" and got.craftCancel == nil)
		local bad, clumsy, _, badGui = craft(one[1], one[2], 0)
		local advice = Crafting.Advice(plan, bad.craftFinish, clumsy.Run.Notes, 2)
		check("nešika dostane dvě různé rady", #advice == 2 and advice[1].Text ~= advice[2].Text and badGui.Parent.Craft.Result.Tips.Tip2.Text == advice[2].Text)
		local poor = bad.craftFinish and Crafting.Score(plan, bad.craftFinish) or 1
		check("nešika dostane horší známku: " .. one[2] .. string.format(" %.2f", poor), poor < 0.72)
	end
end

---------------------------------------------------------------- profese
do
	local w = newWorld()
	local M, V = "src/shared/Modules/", roblox.Vector3.new
	local Jobs, Mats, Items, Map, Caves, Recipes, Cooking, Gear = w.load(M .. "Professions.luau"), w.load(M .. "Materials.luau"), w.load(M .. "Items.luau"), w.load(M .. "WorldMap.luau"), w.load(M .. "Caves.luau"), w.load(M .. "Recipes.luau"), w.load(M .. "Cooking.luau"), w.load(M .. "Equipment.luau")
	check("level profese", Jobs.Level({ Jobs = {} }, "Mining") == 1 and Jobs.Level({ Jobs = { Mining = Jobs.Need(1) } }, "Mining") == 2 and Jobs.Level({ Jobs = { Mining = 1e9 } }, "Mining") == Jobs.Max and Jobs.Bonus({}, "Mining") == 0)
	for _, id in Mats.Order do
		local info = Mats.List[id]
		check("materiál je úplný: " .. id, Items.Get(id).Material and Items.Category(id) == "Materials" and #Mats.Create(id):GetChildren() >= 2 and Jobs.Get(info.Job) ~= nil)
	end
	local listed = 0
	for _ in Mats.List do listed += 1 end
	check("seznam materiálů sedí", listed == #Mats.Order)
	for asset, wood in Mats.Trees do check("strom dává dřevo: " .. asset, Mats.List[wood].Hits ~= nil) end
	for asset, id in Mats.Nature do check("z krajiny se něco získá: " .. asset, Mats.List[id] ~= nil and (Mats.List[id].Job ~= "Woodcutting" or Mats.List[id].Hand)) end
	for _, zone in Map.Zones do check("kmen v zóně dává dřevo: " .. zone.Id, Mats.List[Mats.Wood("Log", zone.Id)].Hits ~= nil) end
	check("zvláštní kraje mají zvláštní dřevo", Mats.Wood("GiantOakA", "Forest") == "OakLog" and Mats.Wood("GiantBeechA", "Forest") == "BeechLog" and Mats.Wood("GiantOakA", "Grove") == "GlowLog" and Mats.Wood("GiantSpruceA", "Starfall") == "StarLog" and Mats.Wood("Skull", "Canyon") == nil)
	check("nejbližší místo na kmeni", (Mats.Closest(V(0, 0, 0), V(10, 0, 0), V(6, 0, 3)) - V(6, 0, 0)).Magnitude < 0.01 and (Mats.Closest(V(0, 0, 0), V(10, 0, 0), V(60, 0, 3)) - V(10, 0, 0)).Magnitude < 0.01 and Mats.Closest(V(1, 0, 0), nil, V(6, 0, 3)) == V(1, 0, 0))
	for _, zone in Map.Zones do
		local rocks, herbs = 0, 0
		for _, info in Mats.In(zone.Id) do if Mats.List[info[1]].Rock then rocks += 1 else herbs += 1 end end
		check("v kraji je co těžit i sbírat: " .. zone.Id, rocks >= 1 and herbs >= 1 and Mats.Pick(zone.Id, 0.5) ~= nil)
	end
	-- Všechno potřebné na výrobu se dá někde získat a recepty mají kde ležet.
	local zones = {}
	for _, zone in Map.Zones do zones[zone.Id] = zone.Level end
	for _, meal in Cooking.List do check("recept se dá najít: " .. meal.Id, meal.Known or zones[meal.Zone] ~= nil and zones[meal.Zone] <= meal.Level + 1) end
	for _, base in { "WoodAxe", "WoodPickaxe" } do
		for _, need in Recipes.Get(base).Items do check("na první nástroj stačí začátečník", Mats.List[need[1]].Level == 1) end
	end

	local PD = w.load(S .. "PlayerData.luau")
	w.services.CollectionService.AddTag = function() end
	local gathering = roblox.Instance.new("Folder")
	w.env.workspace = gathering
	w.services.CollectionService.GetTagged = function() return {} end
	local Drops, delayed = {}, {}
	w.env.task.delay = function(seconds, fn, ...) table.insert(delayed, { seconds, fn, ... }) end
	local Forage, Spawner, G = w.load(S .. "ForageService.luau"), w.load(S .. "MushroomSpawner.luau"), w.load(S .. "GatherService.luau")
	Forage.Drop = function(id) table.insert(Drops, id) end
	Spawner.GroundAt = function(x, z) return V(x, Map.Height(x, z), z), V(0, 1, 0) end
	local stop = w.env.task.wait
	w.env.task.wait = function() error("stop") end
	w.env.typeof = roblox.typeof or typeof
	pcall(G.Run)
	w.env.task.wait = stop
	local p = w.join(1)
	PD.Open(p)
	local data = PD.Get(p)
	local root = { Position = V(0, 3, 0) }
	p.Character = { HumanoidRootPart = root, FindFirstChild = function() return root end, FindFirstChildOfClass = function() return { Health = 100 } end }
	local tired = 0
	w.load(S .. "CombatService.luau").Tire = function(_, amount) tired += amount return 1 end
	local rock = G.AddNode("Copper", V(5, 0, 0), "Forest")
	check("bez krumpáče to nejde", not G.Work(p, rock))
	data.Gears = { a = Gear.Roll({ Base = "WoodPickaxe", Rarity = 1, Level = 1 }), b = Gear.Roll({ Base = "WoodAxe", Rarity = 1, Level = 1 }) }
	data.Worn = { Pickaxe = "a", Axe = "b" }
	local hits = 0
	for _ = 1, 30 do w.clock += 1 if rock.Parent and G.Work(p, rock) then hits += 1 end end
	check("kámen se rozpadne po několika ranách " .. hits, hits >= 3 and hits <= 6 and rock.Parent == nil and data.Inventory.Copper.Count >= 2 and data.Jobs.Mining > 0)
	local hard = G.AddNode("Iron", V(5, 0, 0), "Canyon")
	w.clock += 1
	check("na železo je potřeba level", not G.Work(p, hard))
	data.Jobs.Mining = 1e6
	check("zkušený horník může", (function() w.clock += 1 return G.Work(p, hard) end)() and not G.Work(p, hard))
	root.Position = V(80, 3, 0)
	w.clock += 1
	check("z dálky se netěží", not G.Work(p, hard) and not G.Work(p, "x") and not G.Work(p, nil))
	root.Position = V(0, 3, 0)
	-- Strom: spadne, nechá pařez a po dvaceti minutách je zpátky.
	local tagged = {}
	w.services.CollectionService.HasTag = function(_, item, tag) return tag == "Nature" and tagged[item] == true end
	local function scene(kind, item, base, more)
		local model = roblox.Instance.new("Model")
		local solid, soft = roblox.Instance.new("Part"), roblox.Instance.new("Part")
		solid.Transparency, solid.CanCollide, solid.Parent = 0, true, model
		soft.Transparency, soft.CanCollide, soft.Parent = 0, false, model
		model.Parent = gathering
		for name, value in { Kind = kind, Item = item, Base = base, Thick = 1, Girth = 2, Zone = "Forest" } do model:SetAttribute(name, value) end
		for name, value in more or {} do model:SetAttribute(name, value) end
		tagged[model] = true
		return model, solid, soft
	end
	local function work(model)
		local hits = 0
		for _ = 1, 60 do w.clock += 1 if G.Work(p, model) then hits += 1 end end
		return hits
	end
	local Swarms, Broken = {}, {}
	w.load(S .. "EnemyService.luau").Swarm = function(_, kind, _, count) table.insert(Swarms, { kind, count }) return count end
	w.load(S .. "HiveService.luau").Break = function(_, position) table.insert(Broken, position) end
	local tree, trunk, crown = scene("Tree", "OakLog", V(6, 0, 0), { Girth = 4, Fruit = "Acorn", Hive = V(6, 17, 3) })
	hits = work(tree)
	check("obr padne po mnoha ranách " .. hits, hits >= 12 and hits <= 26 and tree:GetAttribute("Felled") == true and trunk.Transparency == 1 and not trunk.CanCollide)
	check("práce s nástrojem unavuje " .. tired, tired >= 24)
	check("zůstane pařez", gathering:FindFirstChild("Gathering"):FindFirstChild("Stump") ~= nil)
	local regrow = nil
	for _, info in delayed do if info[1] < 5 then info[2](table.unpack(info, 3)) elseif info[1] == 1200 then regrow = info end end
	local logs = 0
	for _, id in Drops do logs += id == "OakLog" and 1 or 0 end
	check("na zemi leží dřevo, větve a žaludy", logs >= 5 and table.find(Drops, "Branch") ~= nil and table.find(Drops, "Acorn") ~= nil)
	check("s kmenem spadne i úl", #Broken == 1)
	local entry = { Base = V(6, 0, 0), Girth = 4 }
	check("nevyroste pod hráčem", G.IsOccupied(entry, { V(9, 3, 0) }) and not G.IsOccupied(entry, { V(40, 3, 0) }) and not G.IsOccupied(entry, {}))
	root.Position = V(60, 3, 0)
	w.services.Players.GetPlayers = function() return { p } end
	regrow[2](table.unpack(regrow, 3))
	check("po dvaceti minutách strom doroste", tree:GetAttribute("Felled") == nil and trunk.Transparency == 0 and trunk.CanCollide and not crown.CanCollide and gathering.Gathering:FindFirstChild("Stump") == nil)
	root.Position = V(0, 3, 0)
	-- Dlouhý kmen se dá sekat z kteréhokoli konce a dřeva dá málo.
	table.clear(Drops)
	table.clear(delayed)
	local log = scene("Fallen", "OakLog", V(18, 0, 4), { Along = V(18, 0, 0), Girth = 1.8 })
	hits = work(log)
	logs = 0
	for _, id in Drops do logs += id == "OakLog" and 1 or 0 end
	check("spadlý kmen dá jen trochu dřeva " .. hits, hits >= 3 and hits <= 9 and logs == 1 and log:GetAttribute("Felled"))
	table.clear(Swarms)
	check("mravenci vylezou jen někdy", G.Bugs(p, "Forest", V(0, 0, 0), function() return 0.9 end) == 0 and #Swarms == 0 and G.Bugs(p, "Forest", V(0, 0, 0), function() return 0.1 end) == 2 and Swarms[1][1] == "Ant" and G.Bugs(p, "Volcano", V(0, 0, 0), function() return 0.1 end) == 2 and Swarms[2][1] == "FireAnt")
	data.Inventory = {}
	local stone = scene("Rock", "Stone", V(4, 0, 0), { Thick = 1.4 })
	hits = work(stone)
	check("každý kámen jde vytěžit " .. hits, hits >= 3 and data.Inventory.Stone.Count >= 2 and stone:GetAttribute("Felled"))
	data.Inventory = {}
	giveBag(data)
	data.Inventory = {}
	local tower = scene("Rock", "Stone", V(4, 0, 0), { Thick = 1, Girth = 6, Endless = true })
	work(tower)
	check("skalní úkaz se dá těžit pořád", data.Inventory.Stone.Count >= 12 and not tower:GetAttribute("Felled"))
	data.Inventory, data.Worn.Pickaxe = {}, nil
	local small = scene("Rock", "Pebble", V(4, 0, 0))
	w.clock += 1
	check("kamínky jdou sebrat rukou", G.Work(p, small) and data.Inventory.Pebble.Count >= 1)
	data.Inventory, data.Worn.Pickaxe = {}, "a"
	local flower, petal = scene("Herb", "Bluebell", V(4, 0, 0))
	w.clock += 1
	check("každá květina jde utrhnout", G.Work(p, flower) and data.Inventory.Bluebell.Count >= 1 and petal.Transparency == 1 and not G.Work(p, flower))
	-- List s receptem.
	local before = 0
	for _ in data.Recipes do before += 1 end
	local page = G.AddNode("Page", V(4, 0, 0), "Forest")
	w.clock += 1
	check("list naučí nový recept", G.Work(p, page) and page.Parent == nil and (function() local now = 0 for _ in data.Recipes do now += 1 end return now == before + 1 end)())
	-- Kde se věci objevují.
	local found = { Rock = 0, Herb = 0, Page = 0 }
	for step = 1, 60 do
		w.clock += 3
		local model = G.Populate(V(-420, 5, 60), w.clock)
		if model then
			found[model:GetAttribute("Kind")] += 1
			local spot = model:GetAttribute("Spot")
			check("nic neroste na cestě ani ve vodě", Map.IsClear(spot.X, spot.Z, 4) and spot.Y > Map.WaterLevel + 1)
		end
	end
	check("kolem hráče jsou kameny i byliny, ale ne přehršel", found.Rock >= 5 and found.Herb >= 5 and found.Rock + found.Herb < 40)
	local inCave = 0
	for _ = 1, 40 do
		w.clock += 3
		local model = G.Populate(Caves.Inside("WebCave").Position + V(-12, 0, -70), w.clock)
		if model then
			inCave += 1
			local spot = model:GetAttribute("Spot")
			check("ruda v jeskyni stojí u stěny na podlaze", Caves.Ground("WebCave", spot.X, spot.Z, 2) ~= nil and Caves.Room("WebCave", spot.X, spot.Z) < 8.1 and model:GetAttribute("Kind") == "Rock")
		end
	end
	check("v jeskyni je rudy dost", inCave >= 7)

	-- Klient.
	local w2 = newWorld()
	w2.services.CollectionService.GetTagged = function() return {} end
	local Ga = w2.load("src/client/Ui/Gather.luau")
	check("strom padá čím dál rychleji a zůstane ležet", Ga.FallAngle(0) == 0 and Ga.FallAngle(1.5) < math.rad(20) and math.deg(Ga.FallAngle(3)) > 80 and math.deg(Ga.FallAngle(7)) > 80)
	local near, far = roblox.Instance.new("Model"), roblox.Instance.new("Model")
	local best = Ga.Nearest(V(0, 0, 0), { [near] = { Position = V(5, 0, 0), Kind = "Rock", Wide = 0 }, [far] = { Position = V(50, 0, 0), Kind = "Rock", Wide = 0 } })
	check("nabídne se nejbližší kámen", best == near)
	local long = roblox.Instance.new("Model")
	local found, _, spot = Ga.Nearest(V(14, 0, 3), { [long] = { Position = V(0, 0, 0), Along = V(16, 0, 0), Kind = "Fallen", Wide = 2 } })
	check("u kmene se počítá nejbližší místo", found == long and math.abs(spot.X - 14) < 0.01)

	-- Úl na zemi: med do skleničky, bez ní nic, a kdo do něj šlápne, lepí se.
	local w5 = newWorld()
	local space = roblox.Instance.new("Folder")
	w5.env.workspace = space
	local PD5, Hive, Ground, Swarm = w5.load(S .. "PlayerData.luau"), w5.load(S .. "HiveService.luau"), w5.load(S .. "MushroomSpawner.luau"), w5.load(S .. "EnemyService.luau")
	Ground.GroundAt = function(x, z) return V(x, 0, z), V(0, 1, 0) end
	Swarm.Swarm = function(_, kind, _, count) return kind == "Bee" and count or 0 end
	w5.env.task.wait = function() error("stop") end
	pcall(Hive.Run)
	local keeper = w5.join(5)
	PD5.Open(keeper)
	local goods = PD5.Get(keeper)
	check("úl spadne tam, kam strom", (Hive.Landing(V(0, 0, 0), V(1, 0, 0), V(0, 17, 0)) - V(19, 0, 0)).Magnitude < 0.01)
	check("z úlu vyletí včely", Hive.Break(keeper, V(0, 0, 0)) >= 4 and #space.Honey:GetChildren() == 3 and keeper:GetAttribute("Chased"))
	check("med lepí jen toho, kdo v něm stojí", Hive.IsSticky(V(1, 3, 0)) and not Hive.IsSticky(V(40, 3, 0)) and not Hive.IsSticky(V(1, 30, 0)))
	local puddle = space.Honey:GetChildren()[1]
	check("bez skleničky med nenabere", not Hive.Scoop(keeper, puddle) and goods.Inventory.BeeHoney == nil)
	goods.Supplies.Jar = 5
	check("se skleničkou ano a louže dojde", Hive.Scoop(keeper, puddle) and Hive.Scoop(keeper, puddle) and not Hive.Scoop(keeper, puddle) and goods.Inventory.BeeHoney.Count == 2 and goods.Supplies.Jar == 3 and #space.Honey:GetChildren() == 2)

	-- Sliz: stopa za Shelbym zasychá, lepí a dá se nabrat; hod spotřebuje sklenici.
	do
		local Sl, TO, Co = w5.load(S .. "SlimeService.luau"), w5.load(M .. "Tosses.luau"), w5.load(S .. "CombatService.luau")
		pcall(Sl.Run)
		pcall(roblox.implementMethod, "Folder", "GetServerTimeNow", function() return 0 end)
		local state = { X = 100, Z = 0, FaceX = 1, FaceZ = 0, Moving = true }
		local made = {}
		for _ = 1, 30 do state.X += 1 local body = Sl.Follow(state) if body then table.insert(made, body) end end
		check("stopa vzniká jen za chůze", #made >= 8 and #made <= 12 and (function() state.Moving = false state.X += 9 return Sl.Follow(state) == nil end)())
		check("stopa je za šnekem", Sl.At(V(100 + 1 - TO.Trail.Behind, 3, 0)) ~= nil and Sl.At(V(140, 3, 0)) == nil)
		goods.Supplies.Jar = nil
		check("sliz bez skleničky nenabere", not Sl.Scoop(keeper, made[3]))
		goods.Supplies.Jar = 1
		check("se skleničkou ano, skvrna zmizí", Sl.Scoop(keeper, made[3]) and goods.Inventory.RawSlime.Count == 1 and not Sl.Scoop(keeper, made[3]))
		local shape = w5.load("src/client/Ui/Toss.luau")
		local full, old = { shape.Dry(0, 10, 1) }, { shape.Dry(0, 10, 9.8) }
		check("kaluž zasychá", full[1] > old[1] and full[2] < old[2] and old[2] <= 1)
	end

	-- Ptáci: sedí nahoře na větvích, létají plynule a mají místa na všech stromech.
	local Birds, Perches = w2.load("src/client/Ui/Birds.luau"), w2.load(M .. "Perches.luau")
	for asset in Mats.Trees do check("na stromě je kde sedět: " .. asset, Perches[asset] ~= nil and #Perches[asset] >= 4 and Perches[asset][1].Y > 15) end
	for _, zone in Map.Zones do
		local day = 0
		for _, kind in Birds.Zones[zone.Id] do day += Birds.Kinds[kind].Night and 0 or 1 end
		check("v kraji žijí ptáci: " .. zone.Id, day >= 1)
	end
	for kind in Birds.Kinds do check("pták má model: " .. kind, #Birds.Build(kind) >= 11) end
	local from, to, last, jump = V(0, 50, 0), V(60, 70, 30), V(0, 50, 0), 0
	for step = 1, 100 do local at = Birds.Flight(from, to, step / 100, 12) jump = math.max(jump, (at - last).Magnitude) last = at end
	check("let začne a skončí na větvi a neskáče", (last - to).Magnitude < 0.01 and (Birds.Flight(from, to, 0, 12) - from).Magnitude < 0.01 and jump < 2)
	check("hejno krouží nad korunami", (function() for t = 0, 200, 5 do for index = 1, 7 do if Birds.Circle(V(0, 0, 0), index, t).Y < 118 then return false end end end return true end)())
	local _, text, ready = Ga.Describe({ Jobs = {}, Gears = {}, Worn = {} }, { Kind = "Tree", Item = "OakLog" })
	check("řekne, že chybí sekera", not ready and text == "You need an axe for this" and select(2, Ga.Describe({ Jobs = {}, Gears = {}, Worn = {} }, { Kind = "Herb", Item = "Branch" })) == "pick up the branch" and select(2, Ga.Describe({ Jobs = {}, Gears = {}, Worn = {} }, { Kind = "Rock", Item = "Pebble" })) == "pick up the pebble")
	local gui = roblox.Instance.new("ScreenGui")
	w2.services.Players.LocalPlayer = { Character = nil }
	w2.env.task.spawn = function() end
	local panel = w2.load("src/client/Ui/JobPanel.luau").Create(gui, function() end)
	panel.Update({ Jobs = { Mining = 500 } })
	panel.Toggle()
	local kitchen = w2.load("src/client/Ui/Workshop.luau").Create(gui, "Kitchen", function(name, value) panel[name] = value end, function() end)
	kitchen.Update({ Level = 40, Coins = 0, Recipes = { AppleStew = true }, Inventory = { Button = { Count = 9, Value = 9 }, Acorn = { Count = 9, Value = 9 } } })
	kitchen.Open()
	for _, meal in Cooking.List do
		activated[gui.Kitchen.Body.Shelf[meal.Id]].Fire()
		check("neznámý recept se neprozradí: " .. meal.Id, (gui.Kitchen.Body.Detail.Dish.Text == "Unknown recipe") == not (meal.Known or meal.Id == "AppleStew"))
	end
	activated[gui.Kitchen.Body.Shelf.MushroomSoup].Fire()
	activated[gui.Kitchen.Body.Detail.Cook].Fire()
	check("z kuchařky se jde vařit", panel.handcraft.Place == "Cook" and panel.handcraft.Id == "MushroomSoup")
	check("okno profesí", #gui.Jobs.Body:GetChildren() == #Jobs.List and gui.Jobs.Body.Mining.Level.Text ~= "Level 1" and gui.Jobs.Body.Cooking.Level.Text == "Level 1")
end

---------------------------------------------------------------- classy a peti
do
	local w = newWorld()
	local M, V = "src/shared/Modules/", roblox.Vector3.new
	local Classes, Pets, Looks, Progression, Foes = w.load(M .. "Classes.luau"), w.load(M .. "Pets.luau"), w.load(M .. "PetModels.luau"), w.load(M .. "Progression.luau"), w.load(M .. "EnemyData.luau")
	local sum = 0
	for _, class in Classes.List do sum += class.Chance end
	check("šance class dají 100 %", math.abs(sum - 100) < 1e-9 and Classes.Roll(0) == "Hunter" and Classes.Roll(0.99999) == "MyceliumLord")
	local counts = {}
	for step = 0, 9999 do local id = Classes.Roll((step + 0.5) / 10000) counts[id] = (counts[id] or 0) + 1 end
	for _, class in Classes.List do check("class padá, jak slibuje: " .. class.Id, math.abs(counts[class.Id] / 100 - class.Chance) < 0.02) end

	w.env.workspace = { GetAttribute = function() end, FindFirstChild = function() return nil end, Raycast = function() return nil end, GetServerTimeNow = function() return w.clock end }
	w.env.task.delay = function(_, fn, ...) fn(...) end
	local PD, Combat, Service, Economy = w.load(S .. "PlayerData.luau"), w.load(S .. "CombatService.luau"), w.load(S .. "ClassService.luau"), w.load(S .. "Economy.luau")
	local p = w.join(1)
	PD.Open(p)
	local data = PD.Get(p)
	local function always(value) return function() return value end end
	local first = Service.Roll(p, always(0))
	check("první roll rovnou dá classu", first.New and data.Class == "Hunter" and data.Rolls == 2 and data.Offer == "")
	local again = Service.Roll(p, always(0))
	check("stejná class dá mistrovství", again.Mastery == 1 and data.Classes.Hunter == 1 and data.Rolls == 1)
	local other = Service.Roll(p, always(0.3))
	check("jiná class se nabídne", other.Ask and data.Offer == "Warrior" and data.Class == "Hunter" and data.Rolls == 0)
	data.Rolls = 1
	check("bez rozhodnutí se nelosuje", Service.Roll(p, always(0)) == false and data.Rolls == 1)
	check("nechat si starou dá mistrovství", Service.Choose(p, false) and data.Class == "Hunter" and data.Classes.Hunter == 2 and data.Offer == "" and not Service.Choose(p, true))
	data.Classes.Hunter = Classes.MostMastery
	local dust = data.Dust
	check("plné mistrovství dá prach", Service.Roll(p, always(0)).Dust == Classes.MasteryDust and data.Dust == dust + Classes.MasteryDust and data.Classes.Hunter == Classes.MostMastery)
	check("bez rollů nic", Service.Roll(p, always(0)) == false)
	data.Level = 24
	Service.GrantRolls(p)
	local none = data.Rolls
	data.Level = 50
	Service.GrantRolls(p)
	Service.GrantRolls(p)
	check("roll každých 25 levelů, jen jednou", none == 0 and data.Rolls == 2 and data.LevelRolls == 2)
	Service.Roll(p, always(0.3))
	Service.Choose(p, true)
	check("nová class se vezme a mistrovství staré zůstane", data.Class == "Warrior" and data.Classes.Warrior == 0 and data.Classes.Hunter == Classes.MostMastery)

	-- Schopnosti: každá něco udělá, má odpočet a stojí energii.
	local human = { Health = 100, MaxHealth = 100 }
	function human:TakeDamage(amount) self.Health -= amount end
	local root = { Position = V(0, 3, 0), CFrame = roblox.CFrame.new(0, 3, 0) }
	p.Character = { FindFirstChild = function(_, name) return name == "HumanoidRootPart" and root or nil end, FindFirstChildOfClass = function() return human end }
	local function foe(x, z)
		local target = { Body = { Position = V(x, 3, z) }, Radius = 1.5, Level = 50, Taken = 0, Count = 0, Effects = {} }
		target.Hit = function(_, damage) target.Taken += damage target.Count += 1 return damage end
		target.Affect = function(kind, seconds) target.Effects[kind] = seconds end
		target.Off = Combat.Add(target)
		return target
	end
	-- Karty: od levelu 20, napřed E, pak R, potom se mění.
	data.Class, data.Level, data.Spells = "Mage", 19, {}
	check("do levelu 20 karty nejsou", not Service.Deal(p) and Classes.Spell(data, "E") == nil and Classes.Spell(data, "Q") ~= nil)
	data.Level = 45
	check("rozdají se tři kouzla na E", Service.Deal(p, always(0)) and #data.Spells.Mage.Cards == 3 and Classes.SpellOf(data.Spells.Mage.Cards[1]).Key == "E" and not Service.Deal(p))
	local want = data.Spells.Mage.Cards[2]
	check("cizí kartu si nevezme", not Service.Pick(p, 7) and not Service.Pick(p, "MageE1") and not Service.Pick(p, "skip"))
	check("vybere si a hned přijdou karty na R", Service.Pick(p, 2) and Classes.Spell(data, "E").Id == want and Classes.SpellOf(data.Spells.Mage.Cards[1]).Key == "R")
	check("druhou taky a dál nic", Service.Pick(p, 1) and Classes.Spell(data, "R") ~= nil and data.Spells.Mage.Cards == nil and not Service.Pick(p, 1))
	data.Level = 60
	Service.Deal(p)
	local owned = false
	for _, id in data.Spells.Mage.Cards do owned = owned or id == data.Spells.Mage.E or id == data.Spells.Mage.R end
	dust = data.Dust
	check("od levelu 60 se dá měnit, nebo si nechat prach", not owned and #data.Spells.Mage.Cards == 3 and Service.Pick(p, "skip") and data.Dust == dust + Classes.SkipDust and Classes.Owed(data) == 0)
	data.Class = "Druid"
	check("jiná classa si vybírá od začátku", Classes.Owed(data) == 3 and Classes.Spell(data, "E") == nil and Service.Deal(p))
	do
		local old = { Class = "Guard", SecondClass = "Scout", Offer = "Beastfriend", Classes = { Guard = 4, Scout = 2, Beastfriend = 5 } }
		check("staré classy se převedou", Classes.Migrate(old) and old.Class == "Tank" and old.SecondClass == "Hunter" and old.Offer == "Hunter" and old.Classes.Tank == 4 and old.Classes.Hunter == 5 and old.Classes.Guard == nil and not Classes.Migrate(old))
		local WM, W, E2 = w.load(M .. "WeaponModels.luau"), w.load(M .. "Weapons.luau"), w.load(M .. "Equipment.luau")
		for _, kind in W.Order do check("zbraň má kouzlo: " .. kind, Classes.WeaponSpells[kind] ~= nil and WM.Has(Classes.WeaponSpells[kind].Icon)) end
		local bag = { Gears = { a = { Base = "MoonDaggers", Rarity = 1, Level = 24, Stats = {} }, b = { Base = "WoodSword", Rarity = 1, Level = 1, Stats = {} }, c = { Base = "LidShield", Rarity = 1, Level = 1, Stats = {} } }, Worn = { Weapon = "a", Shield = "c" } }
		local stab = Classes.Spell(bag, "Q").Name
		bag.Worn.Weapon = "b"
		local bash = Classes.Spell(bag, "Q").Name
		bag.Worn.Shield = nil
		check("Q je podle zbraně", stab == "Backstab" and bash == "Shield bash" and Classes.Spell(bag, "Q").Name == "Whirl cut")
	end
	local Shows = w.load("src/client/Ui/ClassFx.luau").Shows
	local tries = {}
	for kind, spell in Classes.WeaponSpells do table.insert(tries, { spell, kind }) end
	for _, class in Classes.List do
		for _, key in { "E", "R" } do
			check("tři kouzla na výběr: " .. class.Id .. key, #class[key] == 3)
			for _, spell in class[key] do table.insert(tries, { spell, class = class.Id }) end
		end
	end
	local FI = w.load(M .. "Equipment.luau")
	local fighting = FI.Fighting
	for _, try in tries do
		local spell = try[1]
		data.Class = try.class or ""
		data.Spells = { [data.Class] = { [spell.Key] = spell.Id } }
		FI.Fighting = function() return try[2] == "Shield" and "Sword" or try[2] or "Fist", nil, try[2] == "Shield" and {} or nil end
		for _, name in { "RageUntil", "WallUntil", "VeilUntil" } do p:SetAttribute(name, nil) end
		w.clock += 200
		human.Health = 50
		Combat.Refresh(p, 1)
		math.randomseed(5)
		local near, far = foe(0, -6), foe(0, -200)
		check("špatný směr ani klávesa kouzlo nespustí", not Service.Use(p, "x", spell.Key) and not Service.Use(p, V(0, 0, 0), spell.Key) and not Service.Use(p, V(0, 0, -1), "Z") and not Service.Use(p, V(0, 0, -1), nil))
		local purse = try[2] == "Staff" and Combat.ManaOf or Combat.EnergyOf -- s holí se kouzlí z many
		local before = purse(p)
		check("kouzlo funguje: " .. spell.Name, Service.Use(p, V(0, 0, -1), spell.Key) and purse(p) <= before - spell.Energy + 0.01 and p:GetAttribute("Spell" .. spell.Key) > w.clock)
		check("kouzlo má odpočet: " .. spell.Name, not Service.Use(p, V(0, 0, -1), spell.Key) and far.Count == 0)
		check("kouzlo má podobu: " .. spell.Name, Shows[spell.Look or spell.Kind] ~= nil)
		if spell.Kind == "Wall" then
			check("štítová zeď chrání", Combat.Hurt(p, human, 30) <= 30 * (1 - spell.Guard) + 1)
		elseif spell.Kind == "Rage" or spell.Kind == "Veil" then
			check("zuřivost trvá", p:GetAttribute("RageUntil") > w.clock and p:GetAttribute("RagePower") > 1)
		elseif not (spell.Kind == "Arrows" and not table.find(spell.Arrows, 0)) then
			check("kouzlo zraní nepřítele: " .. spell.Name, near.Count >= 1 and near.Taken > 0)
			check("omráčení a zpomalení: " .. spell.Name, (not spell.Stun or near.Effects.Stun == spell.Stun) and (not spell.Slow or near.Effects.Slow == spell.Slow))
		end
		check("léčení: " .. spell.Name, not (spell.Heal or spell.Leech) or human.Health > 50)
		check("čím silnější, tím delší čekání: " .. spell.Name, spell.Key == "Q" and spell.Wait >= 4 and spell.Wait <= 6 or spell.Key == "E" and spell.Wait >= 9 and spell.Wait <= 26 or spell.Key == "R" and spell.Wait >= 45)
		near.Off() far.Off()
	end
	FI.Fighting = fighting
	data.Class, data.Spells = "Hunter", {}
	-- Sprint energii ubírá, chůze vrací, skok kousek stojí.
	do
		local Stamina = w.load("src/shared/Modules/Stamina.luau")
		w.clock += 100
		p:SetAttribute("WallUntil", nil)
		Combat.Refresh(p, 1)
		local full, most = Combat.EnergyOf(p)
		check("energie je plná", full == most and Combat.Run(p, true) and p:GetAttribute("Running") == true)
		w.clock += 4
		local left = Combat.EnergyOf(p)
		check("sprint ubírá energii", left < most - 8 and math.abs(Stamina.Now(p) - left) < 0.5)
		w.clock += 60
		check("energie nejde pod nulu", Combat.EnergyOf(p) == 0 and not Combat.Spend(p, 5))
		Combat.Run(p, false)
		w.clock += 2
		local before = Combat.EnergyOf(p)
		check("sama od sebe se za chůze nevrací", before == 0 and p:GetAttribute("Running") == nil)
		check("vyčerpaný hráč má poloviční sílu", Combat.Tire(p, 2) == Stamina.Weak)
		do
			local _, body = p.Character:FindFirstChild("HumanoidRootPart"), p.Character:FindFirstChildOfClass("Humanoid")
			local was = { body.Health, body.MaxHealth, body.MoveDirection }
			body.MaxHealth, body.Health, body.MoveDirection = 100, 50, V(1, 0, 0)
			w.clock += 20
			check("za chůze se neodpočívá", not Combat.Breathe(p, 0.5) and body.Health == 50)
			body.MoveDirection = V(0, 0, 0)
			Combat.Breathe(p, 0.5)
			w.clock += 3
			check("vestoje velmi pomalu", Combat.Breathe(p, 0.5) and p:GetAttribute("Idle") == true and body.Health > 50 and body.Health < 51)
			w.clock += 20
			local now = Combat.EnergyOf(p)
			check("i energie", now > 10 and now < 30 and math.abs(Stamina.Now(p) - now) < 0.5)
			check("ve spacáku a u ohně aspoň desetkrát rychleji", w.load("src/shared/Modules/Camps.luau").Rest.Health >= Stamina.Idle.Health * 10)
			body.Health, body.MaxHealth, body.MoveDirection = was[1], was[2], was[3]
			Combat.Refresh(p, 0.5)
		end
		before = Combat.EnergyOf(p)
		check("skok stojí energii", Combat.Jump(p) and math.abs(Combat.EnergyOf(p) - before + Stamina.Jump) < 0.01 and not Combat.Jump(p))
		Combat.Refresh(p, 1)
	end
	local plain, strong = { Level = 20, Gears = {}, Worn = {} }, nil
	for _, class in Classes.List do
		strong = { Level = 20, Gears = {}, Worn = {}, Class = class.Id, Classes = {} }
		check("class hráče neoslabí: " .. class.Id, Progression.Damage(20, strong) >= Progression.Damage(20, plain) and Progression.MaxHealth(20, strong) >= Progression.MaxHealth(20, plain))
	end

	-- Peti: vejce, líhnutí, růst, pomoc.
	for id in Pets.List do
		local info = Pets.List[id]
		check("pet má model a je v pořadí: " .. id, Looks.Has(id) and w.load("src/tools/ModelManifest.luau")[info.Model] ~= nil and #Looks.Build(id):GetChildren() >= 2 and table.find(Pets.Order, id) ~= nil)
		check("pet útočí a má co jíst: " .. id, info.Power > 0 and info.Every > 0.5 and info.Reach > 10 and ({ Bite = true, Swoop = true, Fire = true, Ice = true, Star = true, Spore = true })[info.Attack] and #info.Loves >= 2 and #info.Perk > 10)
		for _, food in info.Loves do check("oblíbené jídlo existuje: " .. id .. " " .. food, Pets.Taste(id, food) == 2) end
		-- Každý kloub modelu má bod otáčení a póza ho neodtrhne od těla.
		if info.Model ~= "Squirrel" then
			local joints = w.load(M .. "PetJoints.luau")[id]
			for _, part in w.load("src/tools/ModelManifest.luau")[info.Model].Parts do
				if part.Joint ~= "Body" and not joints[part.Joint] then check("kloub má střed: " .. id .. " " .. tostring(part.Joint), false) end
			end
			local fine = true
			for t = 0, 60 do
				local state = { T = t * 0.37, Stride = t * 0.9, Pace = (t % 5) / 4, Rest = t % 9, Act = (t % 3) / 2, Joy = (t % 4) / 4, Eat = (t % 6) / 6, Mood = t % 4 + 1, Fly = info.Fly ~= nil }
				for name, pose in Looks.Pose(id, state) do
					local pivot = joints[name] or roblox.Vector3.zero
					local away = (pose * pivot - pivot).Magnitude
					fine = fine and away == away and away < joints.Size.Y
				end
			end
			check("póza drží pohromadě: " .. id, fine)
		end
	end
	for id, egg in Pets.Eggs do
		local total, seen = 0, {}
		for _, info in egg.Odds do total += info[2] end
		for step = 0, 999 do
			local number, turn = step / 1000, 0
			local pet = Pets.Hatch(id, function() turn += 1 return turn == 1 and number or (number * 7 + turn * 0.37) % 1 end)
			seen[pet.Kind] = (seen[pet.Kind] or 0) + 1
			if not (Pets.Valid(pet) and (not pet.Stats[2] or pet.Stats[1][1] ~= pet.Stats[2][1]) and pet.Stats[1][2] >= 0.25 and pet.Stats[1][2] <= 1) then check("pet je v pořádku", false) end
		end
		local right = total == 100
		for _, info in egg.Odds do right = right and math.abs(seen[info[1]] / 10 - info[2]) < 0.2 end
		check("vejce dodrží šance: " .. id, right and #Looks.Egg(id):GetChildren() > 5)
	end
	local rolled, groups, whole = 0, {}, 0
	for _, entry in Pets.Roll do rolled += entry[2] groups[entry[1]] = true end
	for _, entry in Pets.RarityOdds() do whole += entry[2] end
	check("pet roll má všechny pety a šance dají 100 %", math.abs(rolled - 100) < 1e-6 and math.abs(whole - 100) < 1e-6 and #Pets.Roll == #Pets.Order and groups.Dragon and groups.Chicken)
	for _, egg in Pets.Eggs do for _, info in egg.Odds do check("fantasy a koně se z vajec nelíhnou", Pets.List[info[1]].Group ~= "Fantasy" and Pets.List[info[1]].Group ~= "Horse") end end
	local weak, strong = Pets.New("Dog", function() return 0.5 end, 1), Pets.New("Dog", function() return 0.5 end, 6)
	check("vzácnější pet dává větší rány a má víc statů", Pets.Power(strong) > Pets.Power(weak) * 2.5 and #strong.Stats > #weak.Stats)
	local joy = Pets.Power(weak)
	Pets.Tire(weak, 1e6)
	check("zanedbaný pet je slabší", weak.Food == 0 and weak.Love == 0 and Pets.MoodIndex(weak) == 1 and Pets.Power(weak) < joy * 0.9)
	check("pet sní jen, co mu chutná", not Pets.Feed(weak, "Stone") and not Pets.Feed(weak, "Nic") and Pets.Feed(weak, "Apple") and math.abs(weak.Food - 0.2) < 1e-9 and Pets.Feed(weak, "BreadLoaf") and weak.Food > 0.6)
	local old = { Pets = { a = { Kind = "MoonMoth", Level = 7, XP = 1, Stats = {} }, b = { Kind = "Dragonling", Skin = "Ghost", Level = 2, XP = 0, Stats = {} }, c = { Kind = "Nic", Level = 1, XP = 0, Stats = {} } }, PetsOut = { "c", "a" } }
	Pets.Migrate(old)
	check("dřívější peti se promění", old.Pets.a.Kind == "Lynx" and old.Pets.a.Level == 7 and Pets.Valid(old.Pets.a) and old.Pets.b.Kind == "Dragon" and old.Pets.b.Paid and old.Pets.c == nil and #old.PetsOut == 1)
	local grown = { Rarity = 1, Food = 1, Love = 1, Kind = "Squirrel", Level = 1, XP = 0, Stats = { { "Damage", 1 }, { "Health", 1 } } }
	local small = Pets.ValueOf(grown, grown.Stats[1])
	check("pet roste jen do stropu", Pets.Grow(grown, Pets.Need(1)) == 1 and grown.Level == 2 and Pets.Grow(grown, 1e9) == Pets.MaxLevel - 2 and grown.Level == Pets.MaxLevel and Pets.ValueOf(grown, grown.Stats[1]) > small * 3)
	check("staty peta se počítají jen venku", Progression.MaxHealth(1, { Pets = { a = grown }, PetsOut = { "a" }, Gears = {}, Worn = {} }) > 130 and Progression.MaxHealth(1, { Pets = { a = grown }, PetsOut = {}, Gears = {}, Worn = {} }) == 100)
	check("neznámý pet nic nerozbije", #Pets.Out({ Pets = { a = { Kind = "Ghost" } }, PetsOut = { "a", "b" } }) == 0)

	local drops = {}
	w.services.CollectionService.AddTag = function() end
	local PetS, Forage = w.load(S .. "PetService.luau"), w.load(S .. "ForageService.luau")
	data.Chests.Nest1 = nil
	check("první vejce je jisté a jen jednou", PetS.FirstEgg(p) and not PetS.FirstEgg(p) and #data.Eggs == 1)
	check("chůze líhne", PetS.Walk(p, 100, always(0)) == nil and data.Eggs[1].Walked == 100)
	local pet = PetS.Walk(p, 1e5, always(0))
	check("první pet jde rovnou ven", pet.Kind == "Squirrel" and #data.Eggs == 0 and #data.PetsOut == 1 and data.Pets[data.PetsOut[1]] == pet and PetS.Walk(p, 100) == nil)
	check("hnízdo dá vejce jednou za čas", PetS.Nest(p, "Nest1") and not PetS.Nest(p, "Nest1") and #data.Eggs == 1 and data.Eggs[1].Kind == "Forest")
	data.Eggs = {}
	for _ = 1, Pets.MaxEggs do PetS.GiveEgg(p, "Star") end
	check("vejce mají strop", not PetS.GiveEgg(p, "Star") and not PetS.GiveEgg(p, "Nope"))
	data.Eggs[3].Kind = "Cave"
	check("pořadí líhnutí jde změnit", PetS.First(p, 3) and data.Eggs[1].Kind == "Cave" and not PetS.First(p, 99) and not PetS.First(p, "x"))
	local moth = PetS.Walk(p, 1e5, always(0.99))
	local mine, new = data.PetsOut[1], nil
	for uid, item in data.Pets do if item == moth then new = uid end end
	check("venku je jen jeden", PetS.Call(p, new) and #data.PetsOut == 1 and data.PetsOut[1] == new and not PetS.Call(p, "nic"))
	p:SetAttribute("SecondPet", true)
	check("s druhým místem dva", PetS.Call(p, mine) and #data.PetsOut == 2)
	PetS.Publish(p)
	check("ostatní vidí pety", select(2, p:GetAttribute("Pets"):gsub(":", "")) == 10)
	check("peta venku nejde pustit", not PetS.Release(p, mine) and PetS.Call(p, mine) and PetS.Release(p, mine) and data.Pets[mine] == nil and not PetS.Release(p, mine))
	check("první peti nesmí překročit počet", (function()
		for index = 1, Pets.Max do data.Pets["x" .. index] = { Kind = "Owl", Rarity = 1, Level = 1, XP = 0, Stats = {} } end
		data.Eggs = { { Kind = "Star", Walked = 0 } }
		local none = PetS.Walk(p, 1e5, always(0)) == nil and #data.Eggs == 1
		data.Pets = {}
		return none and PetS.Walk(p, 1e5, always(0)) ~= nil
	end)())
	-- Dráček pomáhá jen proti tomu, s kým hráč bojuje.
	local dragon = { Rarity = 3, Food = 1, Love = 1, Kind = "Dragon", Level = 10, XP = 0, Stats = {} }
	data.Pets, data.PetsOut, data.Class = { d = dragon }, { "d" }, "Warrior"
	w.clock += 100
	local calm = foe(0, -10)
	check("pet si sám nezačíná", not PetS.Help(p, "d", dragon, w.clock) and calm.Count == 0)
	Combat.Strike(p, calm, 1, { Push = 0, From = root.Position })
	check("pet pomůže a pak čeká", PetS.Help(p, "d", dragon, w.clock) and calm.Count == 2 and not PetS.Help(p, "d", dragon, w.clock))
	local base = PetS.Strength(p, data, dragon)
	data.Class = "Hunter"
	check("Beastfriend má silnější pety", PetS.Strength(p, data, dragon) > base * 1.2)
	w.clock += 100
	check("na starý boj pet zapomene", not PetS.Help(p, "d", dragon, w.clock))
	calm.Off()
	-- Péče: hladit smí kdokoli u něj, krmit jen majitel.
	do
		local friend = w.join(7)
		PD.Open(friend)
		friend.Character = p.Character
		dragon.Love, dragon.Food = 0.2, 0.2
		check("pohladit jde i cizího peta, ale ne pořád dokola", PetS.Pat(friend, { Owner = p, Uid = "d" }, 1000) and dragon.Love > 0.3 and not PetS.Pat(friend, { Owner = p, Uid = "d" }, 1005) and PetS.Pat(p, { Uid = "d" }, 1005) and PetS.Pat(friend, { Owner = p, Uid = "d" }, 1020))
		check("doma schovaného peta pohladit nejde", not PetS.Pat(friend, { Uid = "d" }, 2000) and not PetS.Pat(p, "x") and not PetS.Pat(p, { Uid = 5 }))
		data.Inventory = { Apple = { Count = 2, Value = 30 }, Stone = { Count = 1, Value = 1 } }
		check("krmí se z batohu", PetS.Feed(p, { Uid = "d", Item = "Apple" }) and data.Inventory.Apple.Count == 1 and dragon.Food > 0.35 and not PetS.Feed(p, { Uid = "d", Item = "Stone" }) and not PetS.Feed(p, { Uid = "d", Item = "Cherry" }) and not PetS.Feed(friend, { Uid = "d", Item = "Apple" }))
		dragon.Food = 1
		check("sytý pet nežere", not PetS.Feed(p, { Uid = "d", Item = "Apple" }) and data.Inventory.Apple.Count == 1)
		local hungry = dragon.Food
		PetS.Tire(p, 600)
		check("venku pet vyhládne", dragon.Food < hungry)
		-- Ochočování: čím zvíře nalákat.
		data.Inventory = { Apple = { Count = 2, Value = 30 }, Acorn = { Count = 1, Value = 12 }, Stone = { Count = 3, Value = 3 }, Plum = { Count = 1, Value = 9 } }
		data.Keep = {}
		check("na kance platí nejlíp žalud", PetS.Lure(data, "Boar") == "Acorn")
		data.Keep = { Acorn = true }
		check("zamčené se nenabídne, vezme se nejlevnější", PetS.Lure(data, "Boar") == "Plum" and PetS.TameChance("Boar", 2) > PetS.TameChance("Boar", 1) and PetS.TameChance("Bear", 1) < PetS.TameChance("Bunny", 1))
		check("ryby kance nezajímají", PetS.Lure({ Inventory = { FishTrout = { Count = 1 } }, Keep = {} }, "Boar") == nil)
		check("ochočit jde jen skutečné zvíře", not PetS.Tame(p, nil) and not PetS.Tame(p, roblox.Instance.new("Part")))
		data.Keep, data.Inventory = {}, {}
	end
	-- Koně: výstroj a jízda.
	do
		local Ride, Tack = w.load(S .. "RideService.luau"), w.load(M .. "Tack.luau")
		local horse = Pets.New("Horse", function() return 0.5 end, 2)
		local human = { Health = 100, HipHeight = 2, Sit = false, Parent = true }
		local where = { Position = V(0, 5, 0) }
		local before = p.Character
		p.Character = { FindFirstChild = function() return where end, FindFirstChildOfClass = function() return human end }
		data.Pets, data.PetsOut, data.Supplies = { h = horse, d = dragon }, { "h" }, { Saddle = 1, Blanket = 1, Stirrups = 1, Bridle = 1, Horseshoes = 1 }
		check("bez sedla se nejezdí", not Ride.Toggle(p, "h") and not Ride.Toggle(p, "d") and p:GetAttribute("Ride") == nil)
		check("drak výstroj nenosí", not Ride.Tack(p, { Uid = "d", Id = "Saddle" }) and not Ride.Tack(p, { Uid = "h", Id = "Nic" }) and not Ride.Tack(p, "x"))
		check("sedlo jde z batohu na koně", Ride.Tack(p, { Uid = "h", Id = "Saddle" }) and horse.Tack.Saddle and data.Supplies.Saddle == nil)
		check("jen se sedlem si kůň chodí, kam chce", Ride.Toggle(p, "h") and p:GetAttribute("Ride") == "h" and p:GetAttribute("RideFree") == true and human.HipHeight > 4)
		for _, id in { "Blanket", "Stirrups", "Bridle" } do Ride.Tack(p, { Uid = "h", Id = id }) end
		local slow = p:GetAttribute("RideSpeed")
		Ride.Tack(p, { Uid = "h", Id = "Horseshoes" })
		check("s celou výstrojí jde řídit a podkovy zrychlí", p:GetAttribute("RideFree") == nil and p:GetAttribute("RideSpeed") > slow * 1.1 and #Tack.Of(horse) == 5)
		where.Position = V(0, 2000, 0)
		Ride.Step(p)
		check("do domu na koni ne", p:GetAttribute("Ride") == nil and human.HipHeight == 2)
		where.Position = V(0, 5, 0)
		Ride.Toggle(p, "h")
		data.PetsOut = {}
		Ride.Step(p)
		check("když kůň odejde, jezdec sesedne", p:GetAttribute("Ride") == nil and not Ride.Riding(p))
		data.PetsOut = { "h" }
		Ride.Toggle(p, "h")
		check("sundané sedlo shodí i jezdce", Ride.Tack(p, { Uid = "h", Id = "Saddle" }) and p:GetAttribute("Ride") == nil and data.Supplies.Saddle == 1)
		PetS.Publish(p)
		check("ostatní vidí i výstroj", p:GetAttribute("Pets"):sub(-38) == "Blanket+Stirrups+Bridle+Horseshoes" or p:GetAttribute("Pets"):find("Blanket+Stirrups+Bridle+Horseshoes", 1, true) ~= nil)
		p.Character = before
		data.Supplies = {}
	end
	for id, foe in Foes do if foe.Tames then check("z divokého zvířete je pet: " .. id, Pets.List[foe.Tames] ~= nil and Pets.List[foe.Tames].Group ~= "Fantasy") end end
	-- Veverka nosí věci ze země.
	w.env.workspace.FindFirstChild = nil
	local held = roblox.Instance.new("Folder")
	w.env.workspace = held
	local w3 = newWorld()
	w3.env.workspace = held
	local Forage2, PD3 = w3.load(S .. "ForageService.luau"), w3.load(S .. "PlayerData.luau")
	roblox.implementProperty("BasePart", "Touched", function() return signal() end)
	Forage2.Start()
	local q = w3.join(2)
	PD3.Open(q)
	Forage2.Drop("Acorn", V(10, 0, 0))
	check("veverka přinese jen to, co je blízko", not Forage2.Fetch(q, V(100, 0, 0), 30) and Forage2.Fetch(q, V(0, 0, 0), 30) and PD3.Get(q).Inventory.Acorn.Count == 1 and not Forage2.Fetch(q, V(0, 0, 0), 30))

	-- Klient.
	local w2 = newWorld()
	local gui, sent, answer = roblox.Instance.new("ScreenGui"), {}, { Id = "Tank", New = true }
	w2.env.task.delay = function(_, fn, ...) table.insert(sent, { fn, ... }) end
	local hero = w2.join(1)
	w2.services.Players.LocalPlayer = hero
	local asked = {}
	local Panel = w2.load("src/client/Ui/ClassPanel.luau")
	check("šance se píšou celé", Panel.Chance(26) == "26%" and Panel.Chance(3.5) == "3.5%" and Panel.Chance(0.3) == "0.3%")
	local panel = Panel.Create(gui, function(name, value) table.insert(asked, { name, value }) return answer end, function() end)
	local state = { Level = 3, Class = "", Classes = {}, Offer = "", Rolls = 3, Dust = 0 }
	panel.Update(state)
	panel.Open()
	local body = gui.Class.Body
	check("šance jsou v okně dřív, než hráč losuje", body.Odds.MyceliumLord.Chance.Text == "0.5%" and body.Odds.Hunter.Chance.Text == "22%")
	w2.env.task.spawn = function(fn, ...) if type(fn) == "function" then local thread = coroutine.create(fn) coroutine.resume(thread, ...) end end
	activated[body.Roll].Fire()
	check("losuje se přes server a roztočí se pás", asked[1][1] == "rollClass" and body.Reel:GetAttribute("Spin") == true)
	state = { Level = 3, Class = "Tank", Classes = { Tank = 0 }, Offer = "", Rolls = 2, Dust = 0 }
	panel.Update(state)
	check("výsledek se během točení neprozradí", body.Reel:GetAttribute("Spin") == true and body:FindFirstChild("Mine") == nil)
	for _, later in sent do later[1](table.unpack(later, 2)) end
	check("po dotočení je class v okně", body:FindFirstChild("Mine") and body.Reel:GetAttribute("Spin") == false)
	panel.Update({ Level = 3, Class = "Tank", Classes = { Tank = 2 }, Offer = "Dragoon", Rolls = 1, Dust = 0 })
	activated[body.Take].Fire()
	activated[body.Keep].Fire()
	check("hráč si vybere", asked[2][1] == "chooseClass" and asked[2][2] == true and asked[3][2] == false)

	do
		local picks = {}
		local cards = w2.load("src/client/Ui/SpellCards.luau").Create(gui, function(_, value) table.insert(picks, value) end, function() end)
		local owned = { Level = 20, Class = "Rogue", Classes = {}, Spells = { Rogue = { Count = 0, Cards = { "RogueE2", "RogueE1", "RogueE3" } } } }
		cards.Update({ Level = 3, Class = "Rogue", Spells = {} })
		check("bez karet tlačítko není", not gui.NewSpell.Visible)
		cards.Update(owned)
		check("s kartami svítí", gui.NewSpell.Visible and not gui.SpellCards.Visible)
		activated[gui.NewSpell].Fire()
		check("tři karty", gui.SpellCards.Visible and gui.SpellCards.Cards.Card2.SpellName.Text == "Vanish" and not gui.NewSpell.Visible and gui.SpellCards.Later:FindFirstChild("Skip") == nil)
		activated[gui.SpellCards.Cards.Card2.Take].Fire()
		check("kartu si vezme", picks[1] == 2 and not gui.SpellCards.Visible)
	end
	local PetP, PetV = w2.load("src/client/Ui/PetPanel.luau"), w2.load("src/client/Ui/PetView.luau")
	local acts = {}
	local petPanel = PetP.Create(gui, function(name, value) acts[name] = value end, function() end)
	petPanel.Update({ Pets = {}, PetsOut = {}, Eggs = {} })
	petPanel.Toggle()
	check("prázdné okno poradí, kde vzít vejce", gui.Pets.Body.Eggs:FindFirstChild("NoEggs") ~= nil)
	petPanel.Update({ Pets = { a = grown, b = dragon }, PetsOut = { "a" }, Eggs = { { Kind = "Forest", Walked = 900 }, { Kind = "Star", Walked = 0 } } })
	local pets = gui.Pets.Body
	activated[pets.List.b].Fire()
	activated[pets.Detail.Release].Fire()
	check("vypuštění se napřed zeptá", acts.releasePet == nil)
	activated[pets.Detail.Release].Fire()
	check("a pak pustí", acts.releasePet == "b")
	activated[pets.List.b].Fire()
	activated[pets.Detail.Call].Fire()
	check("pet jde zavolat", acts.callPet == "b")
	activated[pets.Eggs.Egg2].Fire()
	check("u vejce jsou šance", pets.Detail:FindFirstChild("OddsLynx") ~= nil and pets.Detail.First ~= nil)
	activated[pets.Detail.First].Fire()
	check("vejce jde upřednostnit", acts.petFirst == 2)
	local parsed = PetV.Parse("p1:Owl:3:2:4:,p2:Horse:12:5:1:Saddle+Bridle,p3:Ghost:1")
	check("peti se přečtou z atributu", #parsed == 2 and parsed[1].Mood == 4 and parsed[2].Kind == "Horse" and parsed[2].Level == 12 and parsed[2].Rarity == 5 and #parsed[2].Tack == 2 and #PetV.Parse(nil) == 0 and #PetV.Parse("") == 0)

	-- Pohyb za hráčem: běhací pet za ním, létající vedle, oba na opačných stranách.
	local spot = roblox.CFrame.new(0, 3, 0)
	check("peti si nepřekážejí", PetV.Spot(spot, 1).X > 0 and PetV.Spot(spot, 2).X < 0 and PetV.Spot(spot, 1).Z > 0)
	local leap = PetV.Leap(V(0, 0, 0), V(0, 0, -20), 0.45, 4, false)
	check("výpad doskočí k cíli a vrátí se", leap.Z < -14 and leap.Z > -20 and leap.Y > 0 and PetV.Leap(V(0, 0, 0), V(0, 0, -20), 1, 4, false).Magnitude < 0.01)
	-- Péče o peta.
	local menuActs = {}
	local care = w2.load("src/client/Ui/PetMenu.luau").Create(gui, function(name, value) menuActs[name] = value end, function() end)
	local mine = { Pets = { b = dragon }, PetsOut = { "b" }, Eggs = {}, Keep = { Plum = true }, Inventory = { Apple = { Count = 3 }, Emberberry = { Count = 1 }, Plum = { Count = 9 }, Stone = { Count = 2 } } }
	care.Update(mine)
	care.Open("b")
	local plate = gui.PetMenu.Body.Right
	check("okno péče ukáže náladu a jen to, co pet sní", plate.Care.Mood.Text ~= "" and plate.Table.Food:FindFirstChild("Apple") and plate.Table.Food.Emberberry.LayoutOrder == 1 and not plate.Table.Food:FindFirstChild("Plum") and not plate.Table.Food:FindFirstChild("Stone"))
	activated[plate.Table.Food.Apple].Fire()
	check("kliknutím se krmí", menuActs.petFeed.Uid == "b" and menuActs.petFeed.Item == "Apple")
	activated[plate.Pet].Fire()
	check("tlačítko hladí", menuActs.petPat.Uid == "b")
	local steed = Pets.New("PaintHorse", function() return 0.4 end, 3)
	steed.Tack = { Saddle = true }
	care.Update({ Pets = { k = steed }, PetsOut = { "k" }, Inventory = {}, Supplies = { Bridle = 1 }, Keep = {} })
	care.Open("k")
	plate = gui.PetMenu.Body.Right
	check("kůň má místa na výstroj", plate.Tack.Saddle:FindFirstChild("State", true).Text == "On" and plate.Tack.Bridle:FindFirstChild("State", true).Text == "Put on" and plate.Tack.Blanket:FindFirstChild("State", true).Text == "Missing")
	activated[plate.Tack.Bridle].Fire()
	activated[plate.Ride].Fire()
	check("výstroj se nasadí a nasedne se", menuActs.petTack.Id == "Bridle" and menuActs.petRide == "k")
	local Riding = w2.load("src/client/Ui/Riding.luau")
	local way, seconds = Riding.Wander(V(100, 0, 0), V(0, 0, 0), false, function() return 0.5 end)
	check("zatoulaný kůň se vrací", way.X < -0.99 and seconds > 1 and Riding.Wander(V(5, 0, 0), V(0, 0, 0), false, function() return 0.1 end).Magnitude == 0 and math.abs(Riding.Wander(V(5, 0, 0), V(0, 0, 0), true, function() return 0.1 end).Magnitude - 1) < 1e-6)
end

---------------------------------------------------------------- obchod za Robux
do
	local w = newWorld()
	local M = "src/shared/Modules/"
	local Premium, Ids, Looks, Map, Pets, PetLooks = w.load(M .. "Premium.luau"), w.load(M .. "Gamepasses.luau"), w.load(M .. "Looks.luau"), w.load(M .. "WorldMap.luau"), w.load(M .. "Pets.luau"), w.load(M .. "PetModels.luau")
	local V = roblox.Vector3.new
	for _, item in Premium.List do
		check("zboží má číslo v seznamu: " .. item.Id, Ids[item.Id] ~= nil and (item.Price or item.Id == "RARITY_BOOST") and not item.Coins)
		check("zboží má vzhled: " .. item.Id, (item.Tab ~= "Trail" or Looks.Trails[item.Id]) and (item.Tab ~= "Aura" or Looks.Auras[item.Id]) and (item.Tab ~= "Pet" or item.Id == "PetRoll" or PetLooks.Has(item.Pet) and Pets.List[item.Pet].Group == "Fantasy"))
	end
	for _, tab in Premium.Tabs do check("záložka se vejde: " .. tab.Id, #Premium.Offered(tab.Id, 0) >= 2 and #Premium.Offered(tab.Id, 0) <= 8) end
	do
		local seen = {}
		for turn = 0, 2 do
			local list, left = Premium.Rotation("Aura", turn * Premium.RotateSeconds + 10)
			check("v obchodě jsou dvě velké aury", #list == 2 and list[1] ~= list[2] and left == Premium.RotateSeconds - 10)
			for _, item in list do seen[item.Id] = true end
		end
		local count = 0
		for _ in seen do count += 1 end
		check("za tři střídání se ukážou všechny", count == 6)
		check("koupená aura v nabídce zůstane", #Premium.Offered("Aura", 10, { AuraPhoenix = true, AuraStorm = true }) >= 6)
	end
	for _, zone in Map.Zones do
		local kinds, sizes = Premium.HunterOdds(zone.Mushrooms, 3)
		for _, rows in { kinds, sizes } do
			local without, with = 0, 0
			for _, row in rows do without += row[2] with += row[3] end
			check("šance Rare Hunter dají 100 %: " .. zone.Id, math.abs(without - 100) < 1e-6 and math.abs(with - 100) < 1e-6 and rows[#rows][3] >= rows[#rows][2])
		end
	end
	for id, aura in Looks.Auras do
		local fine = true
		for t = 0, 60 do for index = 1, aura.Count do fine = fine and aura.Path(index, aura.Count, t * 0.31).Position.Magnitude < 7.4 end end
		check("aura zůstane u hráče: " .. id, fine)
	end

	w.env.task.delay = function() end
	w.studio = true
	w.services.PolicyService = { GetPolicyInfoForPlayerAsync = function() return w.policy end }
	w.services.MarketplaceService.PromptGamePassPurchaseFinished = signal()
	local PD, E, Shop, Class, Gear = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau"), w.load(S .. "PremiumService.luau"), w.load(S .. "ClassService.luau"), w.load(S .. "EquipmentService.luau")
	local p = w.join(1)
	PD.Open(p)
	local data = PD.Get(p)
	check("bez odpovědi o pravidlech se rolly neprodávají", not Shop.CheckPolicy(p) and p:GetAttribute("PaidRolls") == nil)
	w.policy = { ArePaidRandomItemsRestricted = true }
	check("kde nesmí, tam ne", not Shop.CheckPolicy(p))
	w.policy = { ArePaidRandomItemsRestricted = false }
	check("kde smí, tam ano", Shop.CheckPolicy(p) and p:GetAttribute("PaidRolls") == true)

	Ids.Roll5 = 555
	local receipt = { ProductId = 555, PurchaseId = "a1", PlayerId = 1 }
	w.failStore = true
	check("neuložený nákup se nepotvrdí", not Shop.Receipt(p, receipt) and data.Rolls == 8)
	w.failStore = false
	check("a podruhé se nevydá znovu", Shop.Receipt(p, receipt) and Shop.Receipt(p, receipt) and data.Rolls == 8)
	check("neznámý nákup ani hráč nic", not Shop.Receipt(p, { ProductId = 1, PurchaseId = "b" }) and not Shop.Receipt(nil, receipt))
	check("založené zboží nejde vzít zkušebně", not Shop.Test(p, "Roll5") and data.Rolls == 8)
	check("nezaložené jde ve Studiu", Shop.Test(p, "Roll1") and data.Rolls == 9)
	w.studio = false
	check("ve hře zkusit nejde", not Shop.Test(p, "Vip") and not E.HasPass(p, "Vip"))
	w.studio = true

	w.clock += 3 * 86400
	local dust = data.Dust
	Shop.Test(p, "Vip")
	Shop.Apply(p)
	Shop.Apply(p)
	check("VIP dárek jednou denně", p:GetAttribute("Vip") and data.Dust == dust + Premium.Gift.Dust and data.Slime >= Premium.Gift.Slime)
	Ids.PetDragon, Ids.PetRoll = 777, 778
	local bought = { ProductId = 777, PurchaseId = "drak", PlayerId = 1 }
	check("koupený drak přijde jednou, legendární", Shop.Receipt(p, bought) and Shop.Receipt(p, bought) and #data.PetsOut == 1 and Pets.Count(data) == 1 and data.Pets[data.PetsOut[1]].Kind == "Dragon" and data.Pets[data.PetsOut[1]].Rarity == Premium.PetRarity and data.Pets[data.PetsOut[1]].Paid)
	check("pet roll dá nějakého peta", Shop.Receipt(p, { ProductId = 778, PurchaseId = "roll", PlayerId = 1 }) and Pets.Count(data) == 2)
	local PetS = w.load(S .. "PetService.luau")
	local uid = data.PetsOut[1]
	PetS.Publish(p)
	PetS.Call(p, uid)
	check("koupeného peta nejde omylem pustit", p:GetAttribute("Pets"):find(uid .. ":Dragon:1:5", 1, true) == 1 and not PetS.Release(p, uid))
	check("nekoupený vzhled nejde nasadit", not Shop.Look(p, "TrailEmber") and not Shop.Look(p, "Vip") and not Shop.Look(p, 3))
	Shop.Test(p, "TrailEmber")
	Shop.Apply(p)
	local on = p:GetAttribute("LookTrail")
	Shop.Look(p, "TrailEmber")
	Shop.Apply(p)
	check("vzhled se nasadí a sundá", on == "TrailEmber" and p:GetAttribute("LookTrail") == nil)
	local before = Gear.Room(p)
	Shop.Test(p, "BigChest")
	check("větší truhla", Gear.Room(p) == before + Premium.ExtraGear)

	data.Class, data.Offer = "Tank", "Dragoon"
	Class.Choose(p, "second")
	check("bez passu druhá class není", data.SecondClass == "" and data.Class == "Tank")
	Shop.Test(p, "SecondClass")
	data.Offer = "Hunter"
	Class.Choose(p, "second")
	local root = { Position = V(500, 5, 0) }
	p.Character = { FindFirstChild = function() return root end }
	check("přepnout jde jen ve vesnici", data.SecondClass == "Hunter" and not Shop.SwapClass(p))
	root.Position = V(5, 5, 0)
	check("ve vesnici se prohodí", Shop.SwapClass(p) and data.Class == "Hunter" and data.SecondClass == "Tank" and p:GetAttribute("SpellQ") > w.clock)
	local snapshot = E.Snapshot(p)
	check("klient ví, co hráč má", snapshot.Passes.Vip and snapshot.Passes.TrailEmber and snapshot.SecondClass == "Tank" and snapshot.Looks.Trail == "")

	-- Okno.
	local w2 = newWorld()
	local hero, gui, asked, prompted = w2.join(1), roblox.Instance.new("ScreenGui"), {}, nil
	hero.Character = nil
	w2.services.Players.LocalPlayer = hero
	w2.services.MarketplaceService.GetProductInfo = function() return { PriceInRobux = 210 } end
	w2.services.MarketplaceService.PromptProductPurchase = function(_, _, number) prompted = number end
	w2.env.task.spawn = function(fn, ...) fn(...) end
	w2.load(M .. "Gamepasses.luau").Roll5 = 555
	local Window = w2.load("src/client/Ui/PremiumShop.luau")
	local shop = Window.Create(gui, function(name, value) asked[name] = value end, function() end)
	local state = { Level = 5, Upgrades = { Luck = 2 }, Passes = { TrailFrost = true }, Looks = { Trail = "", Aura = "" }, Rolls = 0 }
	shop.Update(state)
	shop.Open()
	local shopBody = gui.PremiumShop.Body
	check("u Rare Hunter jsou čísla", shopBody.Detail:FindFirstChild("Odds") ~= nil and #shopBody.Detail.Odds:GetChildren() > 15)
	shop.Open("Rolls")
	check("kde se rolly neprodávají, tam není tlačítko", shopBody.Detail:FindFirstChild("Buy") == nil and shopBody.Detail:FindFirstChild("Odds") ~= nil)
	hero:SetAttribute("PaidRolls", true)
	activated[shopBody.List.Roll5].Fire()
	check("cena je z Robloxu", shopBody.List.Roll5:FindFirstChild("Price", true).Text == "210 Robux")
	activated[shopBody.Detail.Buy].Fire()
	check("nákup otevře okno Robloxu", prompted == 555)
	shop.Open("Trail")
	shop.Tick()
	activated[shopBody.List.TrailFrost].Fire()
	activated[shopBody.Detail.Buy].Fire()
	check("koupená stopa se nasadí", asked.look == "TrailFrost")
	shop.Open("Aura")
	shop.Tick()
	check("nezaložené zboží je Coming soon", Window.Offer(Premium.Get("AuraPetals"), state, true, false) == "Coming soon" and select(3, Window.Offer(Premium.Get("AuraPetals"), state, true, false)) == nil)
	shop.Open("Pet")
	check("procenta nevypadají jako nula", Window.Percent(0.3) == "0.30%" and Window.Percent(0.012) == "0.012%" and Window.Percent(26) == "26.0%")
end

---------------------------------------------------------------- ztracený batoh
do
	local w = newWorld()
	local PD, Death = w.load(S .. "PlayerData.luau"), w.load(S .. "DeathService.luau")
	check("čím vyšší level, tím větší ztráta", Death.Limit(1, 100) == 10 and Death.Limit(17, 100) == 35 and Death.Limit(33, 100) == 60 and Death.Limit(99, 100) == 60 and Death.Limit(1, 3) == 0)
	local bag = { Red = { Count = 40, Value = 400 }, Apple = { Count = 60, Value = 600 } }
	for level = 1, 40 do
		local lost, count = Death.Choose(bag, level)
		local sum = 0
		for id, pieces in lost do sum += pieces; check("neztratí se víc, než hráč má", pieces <= bag[id].Count) end
		check("ztráta je v mezích", sum == count and count <= Death.Limit(level, 100) and count >= math.floor(Death.Limit(level, 100) / 2))
	end
	check("prázdný batoh", select(2, Death.Choose({}, 30)) == 0)
	local p, finder = w.join(1), w.join(2)
	PD.Open(p); PD.Open(finder)
	w.env.workspace = { GetAttribute = function() end }
	local data = PD.Get(p)
	giveBag(data) giveBag(PD.Get(finder))
	data.Level, data.Inventory = 33, { Red = { Count = 40, Value = 400 }, Apple = { Count = 60, Value = 600 } }
	w.env.task.delay = function() end
	local model, left, count = Death.Lose(p, roblox.Vector3.new(5, 0, 5))
	local kept = (data.Inventory.Red and data.Inventory.Red.Count or 0) + (data.Inventory.Apple and data.Inventory.Apple.Count or 0)
	check("co se ztratí, zmizí z batohu", count >= 30 and kept == 100 - count and model.Name == "LostPack")
	local taken, rest = Death.Empty(finder, left)
	check("nálezce vezme, co unese", taken == 20 and rest == count - 20 and PD.Get(finder).Inventory ~= nil)
	PD.Get(finder).Upgrades.Backpack = 20
	taken, rest = Death.Empty(finder, left)
	check("a vrátí se pro zbytek", rest == 0 and taken == count - 20 and next(left) == nil)
	local value = 0
	for _, entry in PD.Get(finder).Inventory do value += entry.Value end
	check("cena se neztratí", math.abs(value - count * 10) <= 2)
end

---------------------------------------------------------------- jeskyně a truhly
do
	local w = newWorld()
	w.services.CollectionService.GetTagged = function() return {} end
	local M = "src/shared/Modules/"
	local V = roblox.Vector3.new
	local Caves, Map, Foes, Land, Manifest = w.load(M .. "Caves.luau"), w.load(M .. "WorldMap.luau"), w.load(M .. "EnemyData.luau"), w.load(M .. "Landmarks.luau"), w.load("src/tools/ModelManifest.luau")
	for _, id in Caves.Order do
		local cave, spot = Caves.List[id], Map.Caves[id]
		check("vchod stojí ve své zóně a na suchu", Map.ZoneAt(spot.X, spot.Z).Id == cave.Zone and Map.Height(spot.X, spot.Z) > Map.WaterLevel + 3 and math.abs(Map.Height(spot.X, spot.Z) - spot.Height) < 1)
		local a = math.rad(spot.Yaw)
		check("před vchodem je rovno", math.abs(Map.Height(spot.X + math.sin(a) * 13, spot.Z + math.cos(a) * 13) - spot.Height) < 3)
		check("vchod neblokuje cestu", Map.Path(spot.X, spot.Z) > spot.Space + 5 and not Map.IsClear(spot.X, spot.Z, 2))
		check("vchod je na mapě", Land.Get(id) ~= nil and Land.Get(id).Zone == cave.Zone)
		for _, tunnel in cave.Tunnels do
			local from, to = cave.Halls[tunnel[1]], cave.Halls[tunnel[2]]
			for step = 0, 20 do
				local x, z = from[1] + (to[1] - from[1]) * step / 20, from[2] + (to[2] - from[2]) * step / 20
				check("chodbou se projde", Caves.Ground(id, cave.Origin.X + x, cave.Origin.Z + z) ~= nil and Caves.Ceiling(id, cave.Origin.X + x, cave.Origin.Z + z) > 11)
			end
		end
		local far = cave.Origin + V(150, 0, 0)
		check("ve skále se nechodí", Caves.Ground(id, far.X, far.Z) == nil and Caves.Ceiling(id, far.X, far.Z) == 0)
		check("poloha se pozná", Caves.At(Caves.Inside(id).Position) == id and Caves.At(V(0, 5, 0)) == nil and Caves.At(V(0, 1300, 0)) == nil)
		for _, list in { Caves.Webs[id] or {}, Caves.Cocoons[id] or {}, Caves.Veins[id] or {} } do
			for _, place in list do check("věc stojí na podlaze", Caves.Room(id, cave.Origin.X + place[1], cave.Origin.Z + place[2]) > 2) end
		end
		check("truhla je v poslední síni", Caves.Ground(id, Caves.Chest(id).X, Caves.Chest(id).Z) ~= nil)
		for _, kind in cave.Kinds do check("obyvatel má model: " .. kind, Manifest[Foes[kind].Model] ~= nil) end
		check("strážce má model", Manifest[Foes[cave.Guardian.Kind].Model] ~= nil and Foes[cave.Guardian.Kind].Guardian)
	end
	check("domy jsou pod jeskyněmi", w.load(M .. "Interiors.luau").Origin("Cottage").Y + 100 < Caves.List.WebCave.Origin.Y)
	check("pavučina brzdí", Caves.Slow(Caves.Point("WebCave", Caves.Webs.WebCave[1]) + V(0, 3, 0)) > 0.4 and Caves.Slow(V(0, 3, 0)) == 0)
	check("led je jen v zimní jeskyni", Caves.IsIce("FrostCave", 14, -84) and not Caves.IsIce("WebCave", -12, -78))

	-- Klouby zvířat odpovídají modelům.
	local Beasts = w.load("src/client/Ui/CaveBeasts.luau")
	for name, pose in Beasts do
		local joints = pose(1.3, 2, 0.6, 0.5, 0.2)
		for _, info in Manifest[name].Parts do
			check("kloub existuje: " .. name .. " " .. tostring(info.Joint), info.Joint == nil or joints[info.Joint] ~= nil)
		end
	end

	-- Odměny.
	w.env.workspace = { GetAttribute = function() end }
	local PD, E = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau")
	local Chest, Cave = w.load(S .. "ChestService.luau"), w.load(S .. "CaveService.luau")
	local p = w.join(1)
	PD.Open(p)
	local data = PD.Get(p)
	data.Level = 12
	check("truhla dá aspoň vzácnou věc", Chest.Reward(p, 3) and (function() local _, item = next(data.Gears); return item.Rarity >= 3 end)() and data.Coins > 1000 and data.Slime >= 2)
	check("poklad v jeskyni", Cave.OpenChest(p, "WebCave") and not Cave.OpenChest(p, "WebCave") and not Cave.OpenChest(p, "Hack"))
	check("kokon s provazem", Cave.OpenCocoon(p, "WebCave", 1, function() return 0.9 end) and data.Supplies.Rope >= 2 and not Cave.OpenCocoon(p, "WebCave", 1) and not Cave.OpenCocoon(p, "WebCave", 99))
	data.Gears, data.Worn = {}, {} -- z truhly mohl náhodou vypadnout krumpáč
	check("bez krumpáče žíla nejde", not Cave.Mine(p, function() return 0.1 end))
	data.Gears.pick, data.Worn.Pickaxe = w.load(M .. "Equipment.luau").Roll({ Base = "WoodPickaxe", Rarity = 1, Level = 1 }), "pick"
	check("žíla s drahokamem", Cave.Mine(p, function() return 0.1 end) and data.Supplies.Gem >= 1)
	data.Level = 1
	check("nezkušený dovnitř nesmí", not Cave.Enter(p, "WebCave") and not Cave.Enter(p, "Hack"))
	-- Náhodná místa: nikdy ne ve vesnici, na cestě nebo ve vodě a pokaždé jinde.
	local Spawner = w.load(S .. "MushroomSpawner.luau")
	Spawner.GroundAt = function(x, z) return V(x, Map.Height(x, z), z), V(0, 1, 0) end
	local seen, found = {}, 0
	for _ = 1, 30 do
		local ground, zone = Chest.FindPlace(8, {})
		if ground then
			found += 1
			seen[math.floor(ground.X / 50) .. " " .. math.floor(ground.Z / 50)] = true
			check("truhla je v dostupné zóně", zone.Level <= 8 and ground.Y > Map.WaterLevel + 1 and Map.IsClear(ground.X, ground.Z, 4))
		end
	end
	local places = 0
	for _ in seen do places += 1 end
	check("truhly jsou pokaždé jinde", found >= 28 and places > 20)
	local near = Chest.FindPlace(8, { { X = 0, Z = 0 } }, { X = 0, Z = 0, Radius = 420 })
	check("mapa najde místo v okolí", near ~= nil and near.Magnitude > 110 and near.Magnitude < 460)
end

---------------------------------------------------------------- úkoly
do
	local w = newWorld()
	w.services.CollectionService.GetTagged = function() return {} end
	local PD, E = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau")
	local Q, Quests = w.load(S .. "QuestService.luau"), w.load("src/shared/Modules/Quests.luau")
	local MushroomData = w.load("src/shared/Modules/MushroomData.luau")
	local Items, EnemyData = w.load("src/shared/Modules/Items.luau"), w.load("src/shared/Modules/EnemyData.luau")
	Q.Start()
	local p = w.join(1)
	local data = PD.Open(p)
	giveBag(data)
	local camp = w.load("src/shared/Modules/WorldMap.luau").QuestCamp
	local root = { Position = roblox.Vector3.new(camp.X, 5, camp.Z) }
	p.Character = { FindFirstChild = function() return root end }

	Q.Talk(p)
	check("nabídka se bez přijetí nepočítá", data.Quests.Active == nil)
	root.Position = roblox.Vector3.new(0, 5, 0)
	check("na dálku úkol přijmout nejde", not Q.Respond(p) and data.Quests.Active == nil)
	root.Position = roblox.Vector3.new(camp.X, 5, camp.Z)
	check("přijetí úkolu", Q.Respond(p) and data.Quests.Active.Target == "Button")
	E.Collect(p, "Red", 5)
	check("jiná houba se nepočítá", data.Quests.Active.Progress == 0)
	check("nedokončený úkol nejde odevzdat", not Q.Respond(p))
	for _ = 1, 12 do
		E.Collect(p, "Button", 5)
	end
	check("postup nepřeteče", data.Quests.Active.Progress == 10)
	local coins = data.Coins
	-- Co hráč prodá, to Barkley nedostane. Věci k úkolu se ale omylem neprodají.
	local kept = data.Inventory.Button.Count
	E.SellAll(p, "Mushrooms")
	check("prodej nechá věci pro Barkleyho", kept == 12 and data.Inventory.Button.Count == 10 and data.Inventory.Red == nil)
	data.Inventory.Button.Count = 4
	E.Snapshot(p)
	check("bez věcí v batohu postup klesne", data.Quests.Active.Progress == 4)
	check("odevzdání po částech", Q.Respond(p) and data.Inventory.Button == nil and data.Quests.Active.Delivered == 4 and data.Quests.Active.Progress == 4)
	check("s prázdnýma rukama odměna není", not Q.Respond(p) and data.Quests.Active ~= nil)
	for _ = 1, 8 do
		E.Collect(p, "Button", 5)
	end
	coins = data.Coins
	check("odměna", Q.Respond(p) and data.Coins > coins and data.Quests.Story == 2 and data.Quests.Active == nil)
	check("Barkley si vezme jen, co chybělo", data.Inventory.Button.Count == 2)
	local after = data.Coins
	Q.Respond(p) -- přijme další nabídku, ne druhou odměnu
	check("odměna jen jednou", data.Coins == after and data.Quests.Active.Kind == "Earn")

	-- Lesní plody: jdou do batohu a prodat, ale ne do ShroomDexu.
	local dexBefore = 0
	for _ in data.Dex do dexBefore += 1 end
	data.Inventory = {}
	check("borůvky jdou do batohu", E.Collect(p, "Blueberry", 12) and data.Inventory.Blueberry.Count == 1)
	check("borůvky jsou v Dexu v kategorii ovoce", data.Dex.Blueberry == true and Items.Category("Blueberry") == "Fruit" and Items.Category("King") == "Bosses" and Items.Category("LostKey") == "Items")
	E.Collect(p, "Red", 10)
	check("Porcini kupuje jen houby", E.SellAll(p, "Mushrooms") >= 3 and data.Inventory.Red == nil and data.Inventory.Blueberry.Count == 1)
	check("Porcini borůvky nechce", E.SellAll(p, "Mushrooms") == 0 and data.Inventory.Blueberry.Count == 1)
	E.Collect(p, "Red", 10)
	check("Shelby kupuje jen plody", E.SellAll(p, "Goods") >= 4 and data.Inventory.Blueberry == nil and data.Inventory.Red.Count == 1)
	do
		local TS = w.load(S .. "TraderService.luau")
		local Goods, Gear = w.load("src/shared/Modules/TraderGoods.luau"), w.load("src/shared/Modules/Equipment.luau")
		data.Coins, data.Owned, data.Slime = 3000, {}, 0
		check("na dálku se u Shelbyho nenakoupí", not TS.Buy(p, 1) and TS.Sell(p) == 0 and data.Coins == 3000)
		for _ = 1, 200 do
			local offers = Goods.Roll(math.random(1, 40))
			local slime, rod = 0, 0
			for _, offer in offers do
				slime += offer.Id == "Slime" and 1 or 0
				rod += offer.Item and offer.Item.Base == "WillowRod" and 1 or 0
				check("zboží má cenu a dá se koupit", offer.Cost > 0 and offer.Cost == math.floor(offer.Cost) and offer.Left >= 1 and (offer.Kind == "Supply" or Gear.Valid(offer.Item)))
			end
			check("sliz a první prut jsou vždycky", #offers == Goods.Offers and slime == 1 and rod >= 1)
		end
		check("zásoby se točí po deseti minutách", TS.Restock(p, 6000) and #data.Shelby.Offers == Goods.Offers and not TS.Restock(p, 6599) and TS.Restock(p, 6600) and Goods.Left(6000) == 600 and Goods.Clock(6595) == "0:05")
		data.Slime = 1
		local Slime, TO = w.load("src/server/Services/SlimeService.luau"), w.load("src/shared/Modules/Tosses.luau")
		data.Inventory = { StolenRecipe = { Count = 1, Value = 500 }, RawSlime = { Count = 1, Value = 20 }, Moss = { Count = 2, Value = 20 } }
		check("bez receptu sliz nevyrobí", not Slime.Make(p) and data.Slime == 1)
		check("recept se přečte jednou", Slime.Learn(p) and data.Recipes.Slime and data.Inventory.StolenRecipe == nil and not Slime.Learn(p))
		check("sliz z nabraného slizu a mechu", Slime.Make(p) and data.Slime == 1 + TO.Recipe.Gives and data.Inventory.RawSlime == nil and data.Inventory.Moss.Count == 1 and not Slime.Make(p))
		local Crafts = w.load("src/shared/Modules/Crafts.luau")
		local state = { Coins = 0, Level = 1, Inventory = data.Inventory, Supplies = {}, Gears = {}, Recipes = { Slime = true } }
		local function craft() for _, info in Crafts.All(state) do if info.Id == "SnailSlime" then return info end end return nil end
		check("v záložce je až s receptem", craft() ~= nil and craft().Make == 0 and (function() state.Recipes = {} return craft() == nil end)())
		do
			local V = roblox.Vector3.new
			local from, to = V(0, 10, 0), V(30, 4, 40)
			local speed, time = TO.Arc("Slime", from, to)
			check("oblouk trefí cíl", (TO.At(from, speed, time) - to).Magnitude < 0.01)
			local far = TO.Clamp("Slime", V(0, 0, 0), V(0, 2, 500))
			check("dál než na dosah se nehodí", math.abs(far.Z - TO.Kinds.Slime.Reach) < 0.01 and far.Y == 2 and TO.Clamp("Slime", V(0, 0, 0), V(0, 5, 0)) == nil)
			local at, flight = TO.Land(from, speed, time, function(a, b) return b.X > 15 and { Position = V(15, 9, 20), Normal = V(-1, 0, 0) } or nil end)
			check("zeď let zastaví", at.X == 15 and flight < time)
			local H = w.load("src/shared/Modules/Hotbar.luau")
			check("sliz i žalud jdou do ruky", H.Hand({ Slime = 2, Inventory = {} }, "Slime") == "Slime" and H.Hand({ Slime = 0, Inventory = {} }, "Slime") == nil and H.Hand({ Slime = 0, Inventory = { Acorn = { Count = 1 } } }, "Acorn") == "Acorn" and H.Hand({ Inventory = { Apple = { Count = 1 } } }, "Apple") == nil)
		end
	end
	do
		local TS = w.load(S .. "TraderService.luau")
		data.Inventory, data.Slime, data.Coins, data.Level, data.XP = {}, 0, 0, 1, 0
		local Fruits = w.load("src/shared/Modules/FruitModels.luau")
		check("při většině třepání nic nevypadne", TS.RollLost({ X = 0, Z = 0, FaceX = 1, FaceZ = 0 }, 0.5, 0.5, 0) == nil)
		for _, pick in { 0, 0.4, 1 } do
			local id, x, z = TS.RollLost({ X = 0, Z = 0, FaceX = 1, FaceZ = 0 }, 0.1, pick, 0)
			check("ztracená věc má model a leží vedle", Fruits.Has(id) and Items.Get(id).Lost and math.sqrt(x * x + z * z) > 4)
		end
		E.Collect(p, "LostWatch", 100)
		data.Coins = 0
		check("ztracená věc se neprodá omylem", E.SellAll(p, "Goods") == 0 and E.SellAll(p, "Mushrooms") == 0 and data.Inventory.LostWatch.Count == 1)
		check("vrácení odmění", E.SettleLost(p, "LostWatch", true) == 200 and data.Coins == 200 and data.Slime == 1 and data.Inventory.LostWatch == nil)
		check("vrátit jde jen jednou", E.SettleLost(p, "LostWatch", true) == 0 and data.Coins == 200)
		E.Collect(p, "LostKey", 100)
		check("drzý prodej vynese míň", (function() local got = E.SettleLost(p, "LostKey", false); if got ~= 100 then print("klic", got, data.Slime) end return got == 100 and data.Slime == 1 end)())
		E.Collect(p, "Blueberry", 10)
		check("obyčejné věci vrátit nejdou", E.SettleLost(p, "Blueberry", true) == 0 and E.SettleLost(p, nil, true) == 0 and E.SettleLost(p, {}, true) == 0)
		data.Inventory = { Red = { Count = 1, Value = 10 } }
	end
	check("neznámý kupec nic nekoupí", E.SellAll(p) == 0 and data.Inventory.Red.Count == 1)
	E.SellAll(p, "Mushrooms")

	data.Quests.Active = { Kind = "Enemy", Target = "Squirrel", Goal = 1, Progress = 0, Coins = 1, XP = 1 }
	E.Emit(p, "Enemy", "Squirrel", 1)
	check("zahnaná veverka se počítá do úkolu", data.Quests.Active.Progress == 1)

	local Fruits = w.load("src/shared/Modules/FruitModels.luau")
	for _, id in { "Apple", "Pear", "Plum", "Walnut", "Cherry" } do
		check("ovoce jde sebrat a má model: " .. id, E.Collect(p, id, 10) and Fruits.Has(id))
		check("model ovoce se vytvoří: " .. id, Fruits.Create(id).PrimaryPart ~= nil)
	end
	E.SellAll(p, "Goods")

	-- Animace postav: ruce dosáhnou na cíl a paže se nenatahují.
	local Rigs, Npcs = w.load("src/shared/Modules/NpcRigs.luau"), w.load("src/client/Ui/Npcs.luau")
	for _, name in { "Merchant", "QuestMaster" } do
		local rig = Rigs[name]
		local shoulder, elbow, hand = Rigs.SolveArm(rig.R, rig.R.Hand)
		check("klidová póza ruky sedí: " .. name, (hand - rig.R.Hand).Magnitude < 0.05)
		for action, info in Npcs.Actions do
			for step = 0, 20 do
				local t = info.Duration * step / 20
				local pose = Npcs.RestPose(rig)
				info.Play(pose, t, rig, 1)
				for _, side in { "R", "L" } do
					local a, f = Rigs.SolveArm(rig[side], pose[side])
					local joined = (a * rig[side].Elbow - f * rig[side].Elbow).Magnitude
					if joined > 0.02 or (a * rig[side].Shoulder - rig[side].Shoulder).Magnitude > 0.02 then
						check("paže drží pohromadě: " .. name .. " " .. action, false)
					end
				end
			end
		end
	end

	-- Obchodníci zón: každý pohyb se dá spočítat, nic neuletí a žádní dva se nehýbou stejně.
	do
		local Zones, Traders, Manifest = w.load("src/client/Ui/ZoneTraders.luau"), w.load("src/shared/Modules/Traders.luau"), w.load("src/tools/ModelManifest.luau")
		local Map2, Data2 = w.load("src/shared/Modules/WorldMap.luau"), w.load("src/shared/Modules/MushroomData.luau")
		local prints = {}
		for _, stand in Map2.Stands do
			check("stánek má obchodníka: " .. stand.Zone, Traders.List[stand.Zone] ~= nil)
			if stand.Zone ~= "Forest" then
				local known = {}
				for _, info in Manifest["Trader" .. stand.Zone].Parts do known[info.Joint or "Body"] = true end
				for _, info in Manifest["Market" .. stand.Zone].Parts do known[info.Joint or "Body"] = true end
				for _, phase in { "Idle", "Greet", "Trade" } do
					local print_ = ""
					for step = 0, 30 do
						local joints, body = Zones.Solve(stand.Zone, 5 + step / 10, step / 10, phase, phase == "Idle" and 0 or 1, 0)
						for name, joint in joints do
							if not known[name] then check("kloub je na modelu: " .. stand.Zone .. " " .. name, false) end
							if joint.CFrame.Position.Magnitude > 60 or joint.CFrame.X ~= joint.CFrame.X then check("kloub neuletí: " .. stand.Zone .. " " .. name .. " " .. phase, false) end
						end
						local names, sum = {}, 0
						for name in joints do table.insert(names, name) end
						table.sort(names)
						for index, name in names do
							local at = joints[name].CFrame.Position
							sum += index * (at.X + at.Y * 2 + at.Z * 3)
						end
						print_ ..= string.format("%.1f %.1f ", body.CFrame.Position.Y, sum)
					end
					check("pohyb je jedinečný: " .. stand.Zone .. " " .. phase, prints[print_] == nil)
					prints[print_] = true
				end
			end
		end
		check("místní platí plnou cenu, Porcini za cizí míň", Traders.Rate("Blossom", "Heart") == 1 and Traders.Rate("Forest", "Heart") == 0.7 and Traders.Rate("Frost", "Heart") == nil and Traders.Rate("Forest", "Red") == 1)
		for id in Data2 do
			check("každou houbu někdo koupí za plnou cenu: " .. id, #Traders.Best(id) > 0)
		end

		-- Mr. Porcini: odpracuje několik dní, nic neupustí a houby jsou vždy na některém z míst.
		local Porcini = w.load("src/client/Ui/Porcini.luau")
		local work = Porcini.new()
		local worst, orders, busy, finished, missed = 0, {}, 0, 0, {}
		local was, miss = false, { R = 0, L = 0 }
		-- Měří se ve chvíli, kdy věc bere nebo pokládá.
		for _, name in { "Take", "Release" } do
			local original = Porcini[name]
			Porcini[name] = function(self, first, second, ...)
				local side = name == "Take" and first or self.Items[first].Held
				if self == work and side and miss[side] > 0.5 then
					local key = name .. " " .. (name == "Take" and second or first) .. " " .. side
					missed[key] = math.max(missed[key] or 0, miss[side])
				end
				worst = self == work and side and math.max(worst, miss[side]) or worst
				return original(self, first, second, ...)
			end
		end
		for frame = 1, 60 * 420 do
			work:Update(1 / 60, false)
			local body = work:Body()
			local hands = {}
			for _, side in { "R", "L" } do
				local target = work:HandTarget(side, Rigs.Merchant[side].Hand, body)
				local _, _, hand = Rigs.SolveArm(Rigs.Merchant[side], target)
				hands[side] = body * hand + Porcini.Origin
				miss[side] = (hand - target).Magnitude
			end
			for name, joint in work:Joints(hands) do
				if joint.CFrame.Position.Magnitude > 60 then check("věc na pultu neuletí: " .. name, false) end
			end
			busy += work.Busy and 1 or 0
			if was and not work.Busy then
				finished += 1
				orders[table.concat(work.Order)] = true
				for slot, index in work.Order do
					check("houba stojí na svém místě", (work.Items["Good" .. index].Position - Porcini.SLOTS[slot]).Magnitude < 0.01)
				end
			end
			was = work.Busy
		end
		for key, value in missed do print("nedosáhl:", key, value) end
		local kinds = 0
		for _ in orders do kinds += 1 end
		print(string.format("Porcini: prací %d, pořadí %d, v práci %.0f %%, ruka mine nejvýš o %.2f", finished, kinds, busy / 252, worst))
		check("Porcini stihne všechny práce a střídá pořadí", finished >= 9 and kinds >= 3)
		check("Porcini na věci dosáhne", worst < 0.9)
		-- Zákazník ho vyruší uprostřed přenášení.
		local other = Porcini.new()
		other.Next, other.Wait = 2, 0
		for _ = 1, 150 do other:Update(1 / 60, false); other:Joints({ R = V0(2, 4, 2), L = V0(-2, 4, 2) }) end
		other:Interrupt()
		for _ = 1, 200 do other:Update(1 / 60, true) end
		for _ = 1, 60 * 60 do other:Update(1 / 60, false); other:Joints({ R = V0(2, 4, 2), L = V0(-2, 4, 2) }) end
		-- Kontroluje se mezi pracemi, jinak může mít houbu zrovna v ruce.
		local guard = 0
		while other.Busy and guard < 6000 do
			guard += 1
			other:Update(1 / 60, false)
			other:Joints({ R = V0(2, 4, 2), L = V0(-2, 4, 2) })
		end
		check("po vyrušení se nezasekne", not other.Busy)
		for slot, index in other.Order do
			check("po vyrušení práci dokončí", (other.Items["Good" .. index].Position - Porcini.SLOTS[slot]).Magnitude < 0.01)
		end
	end

	-- Cesta místo teleportu: vede od hráče do cíle bez velkých mezer.
	do
		local Route2, Map2 = w.load("src/shared/Modules/Route.luau"), w.load("src/shared/Modules/WorldMap.luau")
		for _, zone in Map2.Zones do
			if zone.Distance > 0 then
				for _, from in { { 0, 0 }, { 200, -150 }, { -300, 260 }, { Map2.Zones[2].PlaceX, Map2.Zones[2].PlaceZ } } do
					local points = Route2.Create(from[1], from[2], zone.Id)
					local gap = 0
					for index = 2, #points do
						gap = math.max(gap, math.sqrt((points[index].X - points[index - 1].X) ^ 2 + (points[index].Z - points[index - 1].Z) ^ 2))
					end
					local last = points[#points]
					for _ = 1, 6 do
						if not points.Portal then break end
						local out = points.Portal.Pair.Out
						points = Route2.Create(out.X, out.Z, zone.Id)
						last = points[#points]
					end
					check("cesta vede do zóny " .. zone.Id, Map2.ZoneAt(last.X, last.Z) == zone and gap < 9)
				end
			end
		end
		local home = Route2.Create(0, -500, "Village")
		check("cesta vede i do vesnice", math.sqrt(home[#home].X ^ 2 + home[#home].Z ^ 2) < 40)
		check("neznámé místo cestu nemá", Route2.Create(0, 0, "Hack") == nil)
		local _, away, left = Route2.Locate(home, 0, -500)
		check("zbývající vzdálenost", away < 1 and left > 400 and left < 1100)
		local Packs, Manifest, Gear = w.load("src/shared/Modules/Backpacks.luau"), w.load("src/tools/ModelManifest.luau"), w.load("src/shared/Modules/Equipment.luau")
		local seen = {}
		for _, pack in Packs.List do
			check("batoh má vlastní model: " .. pack.Base, Manifest[pack.Model] ~= nil and not seen[pack.Model] and Packs.For({ Gears = { a = { Base = pack.Base } }, Worn = { Pack = "a" } }).Model == pack.Model and Gear.PackCost(pack.Base) > 0)
			seen[pack.Model] = true
		end
		check("bez batohu není na zádech nic", Packs.For({ Gears = {}, Worn = {} }) == nil and Packs.List[1].Base == Packs.First)
	end

	-- Výplata: čím víc hráč vydělá, tím víc toho na pultu přistane, a nic nepřečnívá.
	local Payout, Coins = w.load("src/shared/Modules/Payout.luau"), w.load("src/client/Ui/Coins.luau")
	local V, CF = roblox.Vector3.new, roblox.CFrame.new
	local weightBefore = 0
	for _, coins in { 1, 40, 100, 300, 900, 3000, 9000, 40000, 5e6 } do
		local tier, plan = Payout.Tier(coins), Payout.Plan(coins)
		local weight = tier.Coins + tier.Pouches * 20 + tier.Sacks * 100
		check("větší výdělek, větší výplata: " .. coins, weight > weightBefore)
		weightBefore = weight
		local fits = #plan.Items == tier.Coins + tier.Pouches + tier.Sacks
		for _, item in plan.Items do
			fits = fits and math.abs(item.Offset.X) <= 3.1 and math.abs(item.Offset.Z) <= 1.4 and item.Offset.Y < 1.2 and item.Leave > item.Start + 0.4 and item.Leave < plan.Duration + 0.4
			fits = fits and Coins.Pose(item, item.Leave + 0.2, CF(), V(0, 1, 0), V(0, 0, 9)) ~= nil and Coins.Pose(item, item.Leave + 1, CF(), V(0, 1, 0), V(0, 0, 9)) == nil
		end
		check("výplata se vejde na pult: " .. coins, fits)
		check("výplata netrvá věčnost: " .. coins, plan.Duration < 8)
	end
	check("za jednu houbu jediná mince", #Payout.Plan(8).Items == 1)

	-- Shelby: obejde všechny cesty, nespadne do řeky, u hráče se zastaví a otočí se k němu.
	local Map, Route, TS = w.load("src/shared/Modules/WorldMap.luau"), w.load("src/shared/Modules/TraderRoute.luau"), w.load(S .. "TraderService.luau")
	local points = Route.Create()
	local wet, steep, jump, locked = 0, 0, 0, 0
	for index, point in points do
		local other = points[index % #points + 1]
		local distance = math.sqrt((point.X - other.X) ^ 2 + (point.Z - other.Z) ^ 2)
		if distance > 9 then jump += 1 end
		for part = 0, 5 do
			local x, z = point.X + (other.X - point.X) * part / 6, point.Z + (other.Z - point.Z) * part / 6
			local here, ahead = Route.Height(x, z), Route.Height(x + (other.X - point.X) / 6, z + (other.Z - point.Z) / 6)
			if here < Map.WaterLevel + 1 then wet += 1 end
			if math.abs(ahead - here) > 2 then steep += 1 end
			local zone = Map.ZoneAt(x, z)
			if zone and zone.Level > 1 then locked += 1 end
		end
	end
	print("trasa tradera:", #points, "bodů, mokrých", wet, "příkrých", steep, "skoků", jump)
	check("trader nejde vodou", wet == 0)
	check("trader neskáče po srázech", steep == 0)
	check("trasa je souvislá", jump == 0)
	check("trader zůstává v dosahu nováčků", locked == 0)
	local state = TS.NewState(points)
	for _ = 1, 100 do TS.Step(state, points, 0.1, nil) end
	check("trader chodí", state.Moving and (state.X ~= points[1].X or state.Z ~= points[1].Z))
	local x = state.X
	TS.Step(state, points, 0.1, { X = state.X, Z = state.Z + 10, Distance = 10 })
	check("u hráče zastaví a otočí se", not state.Moving and state.Greeting and state.X == x and state.FaceZ > 0.99)
	for _ = 1, 910 do TS.Step(state, points, 0.1, { X = state.X, Z = state.Z + 10, Distance = 10 }) end
	check("nečeká věčně", state.Ignore > 0 and state.Moving)
	local TraderUi = w.load("src/client/Ui/Trader.luau")
	for name, info in TraderUi.Actions do
		local pose = TraderUi.RestPose()
		info.Play(pose, info.Duration / 2, 1)
		check("animace tradera: " .. name, TraderUi.Joints(pose).Head ~= nil)
	end
	local greet = TraderUi.RestPose()
	TraderUi.Actions.Greet.Play(greet, 1, 1)
	check("při uvítání mrkne jedním okem", greet.WinkRight and not greet.Closed)

	-- Každý druh houby má vlastní model a animace ho nikam neodnesou.
	do
		local Manifest, Data = w.load("src/tools/ModelManifest.luau"), w.load("src/shared/Modules/MushroomData.luau")
		local ShroomsUi = w.load("src/client/Ui/Shrooms.luau")
		local species = 0
		for id, info in Data do
			species += 1
			check("houba má model: " .. id, Manifest["Mush" .. id] ~= nil)
			check("houba má platné údaje: " .. id, info.MinValue < info.MaxValue and info.Level >= 1 and info.Name ~= nil)
		end
		for name, asset in Manifest do
			if name:sub(1, 4) == "Mush" then
				check("model patří k druhu: " .. name, Data[name:sub(5)] ~= nil)
				for _, part in asset.Parts do
					local joint = part.Joint
					check("kloub je známý: " .. name, joint == nil or joint == "Crown" or ShroomsUi.Joint(joint, 1, 0) ~= nil)
				end
			end
		end
		for step = 0, 26 do
			local place, size = ShroomsUi.DownPose({ Crown = true, Position = V(0, 4, 0), Rotation = CF() }, step / 10, 1)
			check("koruna nespadne pod zem", place.Position.Y > 0.2 and size >= 0 and size <= 1)
		end
		check("boss po zásahu ucukne", ShroomsUi.Boss(0, 0, 0.01) ~= ShroomsUi.Boss(0, 0, nil))
		print("druhů hub:", species)
		-- Efekty kolem hub.
		local Auras, AS = w.load("src/shared/Modules/Auras.luau"), w.load(S .. "AuraService.luau")
		for id in Data do
			local aura = Auras.List[id]
			check("kolem houby něco létá: " .. id, aura ~= nil and (aura.Item == "Ball" or Manifest[aura.Item] ~= nil) and (aura.Colors ~= nil or aura.Item ~= "Ball"))
			check("efekt existuje: " .. id, aura.Status == nil or Auras.Status[aura.Status] ~= nil)
			for step = 0, 40 do
				local offset, _, size = Auras.Path(aura.Motion, step % aura.Count + 1, aura.Count, step * 0.77, 2, 5)
				check("drobnosti zůstávají u houby: " .. id, offset.Magnitude < 11 and offset.Y > 0 and size >= 0 and size <= 1)
			end
		end
		check("láska léčí", AS.Health(Auras.Status.Love, 50, 100, 1) == 53 and AS.Health(Auras.Status.Love, 99, 100, 1) == 100)
		check("jed nezabije", AS.Health(Auras.Status.Poisoned, 21, 100, 5) == 20 and AS.Health(Auras.Status.Poisoned, 10, 100, 5) == 10)
		data.Inventory = {}
		p:SetAttribute("Effects", Auras.Encode({ { Id = "Golden", Until = w.env.workspace:GetServerTimeNow() + 5, Total = 38 } }))
		E.Collect(p, "Red", 100)
		check("zlatý dotek zvedne cenu", data.Inventory.Red.Value == 125)
		p:SetAttribute("Effects", "")
		check("bez efektu nic nepůsobí", Auras.Active(p) == nil)
		check("zakývání houby skončí", ShroomsUi.Wobble(0.1, 0) ~= nil and ShroomsUi.Wobble(5, 0) == nil)
		-- Každý zvuk, který hra pouští, v souboru opravdu je.
		local Bank = w.load("src/shared/Modules/SoundBank.luau")
		local used = 0
		for _, file in fs.readDir("src/client/Ui") do
			local text = fs.readFile("src/client/Ui/" .. file)
			for _, pattern in { 'Sounds%.At%("(%w+)"', 'Sounds%.Play%("(%w+)"', 'self%.Play%("(%w+)"', '{ [%d%.]+, "(%w+)"', 'CATCH %- 0%.02, "(%w+)"' } do
				for name in text:gmatch(pattern) do
					used += 1
					check("zvuk existuje: " .. name, Bank[name] ~= nil)
				end
			end
		end
		check("zvuky se opravdu používají", used > 60)
		local Voices, SoundsUi = w.load("src/shared/Modules/MushroomVoices.luau"), w.load("src/client/Ui/Sounds.luau")
		for id in Data do
			check("houba má hlas: " .. id, Bank[Voices[id]] ~= nil)
		end
		for _, zone in w.load("src/shared/Modules/WorldMap.luau").Zones do
			check("zóna má pozadí: " .. zone.Id, Bank[SoundsUi.Background[zone.Id][1]].Loop == true)
		end
		-- Souboj s bossem.
		local BA, BF = w.load("src/shared/Modules/BossAttacks.luau"), w.load(S .. "BossFight.luau")
		for id, info in Data do
			local isBoss = table.find(info.Abilities, "Elite") ~= nil
			check("každý boss umí bojovat: " .. id, isBoss == (BA.List[id] ~= nil))
		end
		for id, style in BA.List do
			for _, attack in style.Attacks do
				check("útok jde přežít i uhnout: " .. id, attack.Damage < 45 and attack.Wait >= 1.1 and (attack.Radius < 20 or attack.Kind == "Wave"))
				for step = 0, 30 do
					local t = attack.Wait * step / 20
					local pose = ShroomsUi.AttackPose(attack.Kind, t, attack.Wait)
					check("póza útoku nevyletí", pose == nil or (pose.Position.Magnitude < 3))
				end
			end
		end
		local slam = BA.List.Click.Attacks[1]
		check("vlna zasáhne stojícího", BA.Hits(slam, V(0, 0, 0), V(5, 3, 0)))
		check("vlna nezasáhne vzdáleného", not BA.Hits(slam, V(0, 0, 0), V(14, 3, 0)))
		check("vlna jde přeskočit", not BA.Hits(slam, V(0, 0, 0), V(5, 7, 0)))
		local function person(x, health)
			local root = { Position = V(x, 3, 0), AssemblyLinearVelocity = V(0, 0, 0) }
			return { Character = { FindFirstChild = function() return root end, FindFirstChildOfClass = function() return { Health = health } end } }
		end
		local near, far, dead, old = person(10, 100), person(90, 100), person(5, 0), person(8, 100)
		local targets = BF.Targets({ [near] = 100, [far] = 100, [dead] = 100, [old] = 80 }, V(0, 0, 0), 101)
		check("boss míří jen na útočníky poblíž", #targets == 1 and targets[1].Player == near)
		local king = BA.List.King.Attacks[1]
		-- Útesák: vlna jde přeskočit, bublina prasknout, perla je nad tělem a léčí jen omezeně.
		local reef, wave = BA.List.Reefback, BA.List.Reefback.Attacks[1]
		local flat = function(x, z) return V(x, 0, z) end
		local function ride(jumpAt, distance)
			local seen, hits, dude = {}, 0, { Player = {}, Root = { Position = V(distance, 3, 0) } }
			for step = 0, 60 do
				local t = step * 0.05
				local since = jumpAt and t - jumpAt or -1
				dude.Root.Position = V(distance, 3 + (since > 0 and since < 0.7 and 28 * since * (0.7 - since) * 2 or 0), 0)
				hits += #BF.WaveStep(wave, V(0, 0, 0), { dude }, t, seen, flat)
			end
			return hits
		end
		check("vlna smete stojícího jednou", ride(nil, 15) == 1 and ride(nil, 4) == 1)
		check("vlna jde přeskočit", ride((15 - BA.WaveStart) / wave.Speed - 0.35, 15) == 0)
		check("moc brzký skok nepomůže", ride(0, 28) == 1)
		check("za okraj vlna nedosáhne", ride(nil, wave.Radius + 3) == 0)
		check("vlna je pomalejší než sprint hráče", wave.Speed < 25)
		local FxB = w.load("src/client/Ui/BossFx.luau")
		check("vlna naroste a zmizí", FxB.WaveHeight(18, 32) > 2.5 and FxB.WaveHeight(32, 32) < 0.6)
		for _, joint in { "ClawL", "ClawR", "LegL", "LegR", "Pearl" } do
			local found = false
			for _, info in Manifest.MushReefback.Parts do found = found or info.Joint == joint end
			check("krab má kloub " .. joint, found)
		end
		for _, kind in { "Wave", "Throw", "Bubble" } do
			for step = 0, 40 do
				local tip = ShroomsUi.Joint("ClawR", 1, 0, nil, { Kind = kind, Time = step * 0.045, Wait = 1.4 }) * V(5.6, 12.6, 4.9)
				check("klepeto nezajede hluboko do země: " .. kind, tip.Y > -1.5 and tip.Magnitude < 25)
			end
		end
		check("klepeto práskne dolů", (ShroomsUi.Joint("ClawR", 1, 0, nil, { Kind = "Wave", Time = 1.4, Wait = 1.4 }) * V(5.6, 12.6, 4.9)).Y < 3)
		local top, ball = 0, 0
		for _, info in Manifest.MushReefback.Parts do
			if info.Joint == "Pearl" and info.Size.Y > 1 then ball = info.Center.Y elseif not (info.Joint and info.Joint:find("Float")) then top = math.max(top, info.Center.Y + info.Size.Y / 2) end
		end
		check("vysunutá perla vyčnívá nad tělo a jde na ni kliknout", ball + BA.PearlLift > top + 0.8)
		check("ježek má model", Manifest.MiniUrchin ~= nil)
		check("perla nevyléčí bosse celého", BA.RageBelow + reef.Pearl.Heal * reef.Pearl.Seconds < 0.6)
		-- Celý souboj na falešném modelu.
		do
			local BW = newWorld()
			local PDB, Bubble, Handler = BW.load(S .. "PlayerData.luau"), BW.load(S .. "BubbleTrap.luau"), BW.load(S .. "BossHandler.luau")
			local hero = BW.join(5)
			PDB.Open(hero)
			hero.DisplayName = "Hero"
			local model, area, orb = roblox.Instance.new("Model"), roblox.Instance.new("Part"), roblox.Instance.new("Part")
			model.Parent = roblox.Instance.new("Folder")
			area.Name, area.Size, area.Position, area.Parent, model.PrimaryPart = "Area", V(16, 12, 16), V(0, 6, 0), model, area
			orb.Size, orb.Parent = V(2, 2, 2), model
			orb:SetAttribute("Joint", "Pearl")
			for name, value in { HP = 100, MaxHP = 100, LookScale = 0.9, PearlHeight = 11.3, LookOrigin = CF() } do model:SetAttribute(name, value) end
			local clicks, orbClicks = nil, nil
			local Combat = BW.load(S .. "CombatService.luau")
			Combat.Add = function(target)
				local fn = function(player) target.Hit(player, 7, false, { Push = 0, Direction = V(0, 0, 1) }) end
				if target.Body == area then clicks = fn else orbClicks = fn end
				return function() end
			end
			local winners, stop = nil, false
			BW.env.task.spawn = function() stop = true end -- souboj i léčení běží na pozadí, tady nejsou potřeba
			Handler.Setup(model, "Reefback", 8, function() return true end, function(list) winners = list end, flat, function() return 5 end)
			local function hit(fn) BW.clock += 0.2; fn(hero) end
			for _ = 1, 400 do if model:GetAttribute("Pearl") then break end hit(clicks) end
			check("perla se vysune, když se krab rozzuří", (model:GetAttribute("Pearl") or 0) > 0 and model:GetAttribute("HP") < 34 and model:FindFirstChild("PearlTarget") ~= nil and stop)
			check("plocha perly je nad tělem", model.PearlTarget.Position.Y > 13)
			local before = model:GetAttribute("HP")
			check("léčení přidá život a nepřeteče", Handler.Heal(20, 100, 0.015, 0.5) == 21 and Handler.Heal(100, 100, 0.015, 0.5) == 100)
			hero.Character = roblox.Instance.new("Model")
			check("bublina hráče chytí jen jednou", Bubble.Trap(hero) and not Bubble.Trap(hero) and hero:GetAttribute("Bubble") == BA.BubbleTaps)
			hit(clicks)
			check("z bubliny se na bosse útočit nedá", model:GetAttribute("HP") == before)
			for _ = 1, BA.BubbleTaps do Bubble.Tap(hero) end
			check("bublina praskne", hero:GetAttribute("Bubble") == nil and #hero.Character:GetChildren() == 0 and not Bubble.Tap(hero))
			for _ = 1, 100 do if model:GetAttribute("Pearl") == 0 then break end hit(orbClicks) end
			check("rozbitá perla bosse omráčí", model:GetAttribute("Pearl") == 0 and model:GetAttribute("Stunned") > BW.clock and model:FindFirstChild("PearlTarget") == nil and model:GetAttribute("HP") == before)
			for _ = 1, 100 do if winners then break end hit(clicks) end
			check("krab jde porazit a odměna přijde", winners and winners[1] == hero and model:GetAttribute("Dealt") > 100)
		end
		check("koulí je víc než hráčů", #BF.Points(king, V(0, 0, 0), targets, function(x, z) return V(x, 0, z) end, math.random) == 1 + king.Extra)
	end

	local Enemy = w.load(S .. "EnemyService.luau")
	local sq = EnemyData.Squirrel
	check("veverka žije jen v lese", sq.Zones.Forest and next(sq.Zones, next(sq.Zones)) == nil)
	local D = Enemy.Decide
	check("veverka bez hráče se toulá", D(sq, nil, 0, false, true, true) == "wander")
	check("veverka na dálku hází", D(sq, 20, 0, false, true, true) == "throw")
	check("bez žaludu pronásleduje", D(sq, 20, 0, false, true, false) == "chase")
	check("zblízka kouše", D(sq, 4, 0, false, true, true) == "bite")
	check("mezi kousnutími čeká", D(sq, 4, 0, false, false, true) == "wait")
	check("daleko od domova se vrací", D(sq, 4, 100, false, true, true) == "return")
	check("do vesnice neútočí", D(sq, 4, 0, true, true, true) == "wander")
	check("vesnice i tábor jsou bezpečné", Enemy.IsSafe(0, 0) and Enemy.IsSafe(195, -45) and not Enemy.IsSafe(-200, -200))
	check("veverce se dá utéct sprintem", sq.ChaseSpeed < 25 and sq.ChaseSpeed > 16)

	for _, story in Quests.Story do
		local item = story.Target and Items.Get(story.Target)
		check("příběhový úkol má platný cíl", story.Target == nil or item ~= nil or EnemyData[story.Target] ~= nil)
		check("příběhový úkol jde splnit na svém levelu", not item or item.Level <= story.Level)
		check("popis úkolu jde vypsat", #Quests.Describe(story) > 5)
		check("bossové úkoly míří na bosse", story.Kind ~= "Boss" or MushroomData[story.Target].MinHP ~= nil)
	end
	for level = 1, 60 do
		local quest = Quests.Next(99, level, function(n) return n end)
		check("zakázka jde splnit na levelu " .. level, MushroomData[quest.Target].Level <= level and quest.Coins > 0)
	end
	check("bez levelu přijde zakázka místo příběhu", Quests.Next(#Quests.Story, 5, function() return 1 end).Story == nil)

	local gui = roblox.Instance.new("ScreenGui")
	local answered = nil
	local open = w.load("src/client/Ui/QuestDialog.luau").Create(gui, function(name) answered = name end)
	open({ Mode = "offer", Text = "Test", Task = "Collect 10x Red shroom", Kind = "Collect", Target = "Red", Progress = 0, Goal = 10, Coins = 100, XP = 50 })
	local dialog = gui:FindFirstChild("QuestDialog")
	check("dialog se otevře", dialog.Visible)
	for button, event in activated do
		local alive, matches = pcall(function()
			return button:IsDescendantOf(dialog) and button.Name == "Confirm"
		end)
		if alive and matches then
			event.Fire()
		end
	end
	check("přijetí v dialogu", answered == "quest" and not dialog:GetAttribute("Open"))
end

---------------------------------------------------------------- divy krajů
do
	local w = newWorld()
	local Wonders, WorldMap = w.load("src/shared/Modules/Wonders.luau"), w.load("src/shared/Modules/WorldMap.luau")
	local zones, ids = {}, {}
	for _, spot in Wonders.List do
		check("místo má popis a jedinečné jméno: " .. spot.Id, Wonders.Kinds[spot.Kind] ~= nil and not ids[spot.Id])
		ids[spot.Id], zones[spot.Zone] = true, (zones[spot.Zone] or 0) + 1
		local zone = WorldMap.ZoneAt(spot.X, spot.Z)
		check("místo leží ve svém kraji mezi horami: " .. spot.Id, zone.Id == spot.Zone and WorldMap.IsInside(spot.X, spot.Z, zone, 150))
		local low, high = math.huge, -math.huge
		for turn = 0, 330, 30 do
			local x, z = spot.X + math.cos(math.rad(turn)) * spot.Radius * 0.9, spot.Z + math.sin(math.rad(turn)) * spot.Radius * 0.9
			low, high = math.min(low, WorldMap.Height(x, z)), math.max(high, WorldMap.Height(x, z))
			if spot.Kind ~= "Castle" then check("cesta nevede stavbou " .. spot.Id, WorldMap.Path(x, z) > 8) end
		end
		check("místo je rovné a suché: " .. spot.Id .. " " .. math.floor(high - low), high - low < (spot.Kind == "Castle" and 9 or 2) and low > WorldMap.WaterLevel + 2)
		check("nic tam neroste", not WorldMap.IsClear(spot.X, spot.Z, 2))
	end
	for _, zone in WorldMap.Zones do
		check("každý kraj má něco zvláštního: " .. zone.Id, zone.Id == "Forest" or (zones[zone.Id] or 0) >= 1)
	end
	-- Skákání: z květiny se na další ostrov opravdu dá doletět.
	for kind, islands in Wonders.Islands do
		local last = { 0, 0, 0 }
		for _, info in islands do
			local rise = info[2] - last[2]
			local gravity = kind == "SkyStairs" and Wonders.Drift.Gravity or Wonders.Gravity
			local speed = kind == "SkyStairs" and 50 or Wonders.Launch(Wonders.Bounce.Height)
			local top = speed * speed / (2 * gravity)
			check("na ostrov se dá vyskočit " .. kind .. " " .. math.floor(top) .. "/" .. rise, top > rise + 2)
			local air = speed / gravity + math.sqrt(2 * (top - rise) / gravity)
			local gap = math.sqrt((info[1] - last[1]) ^ 2 + (info[3] - last[3]) ^ 2) - 12 * info[4]
			check("a doletět " .. math.floor(gap), last[2] == 0 or gap < air * 15)
			last = info
		end
	end

	-- Úleva, bezpečí a počasí.
	local Gear = w.load("src/server/Services/GearService.luau")
	local spring = Wonders.Get("HotSpring1")
	check("pramen zahřeje, ale před horkem nechrání", Gear.HasRelief(spring.X, spring.Height, spring.Z, "Cold") and not Gear.HasRelief(spring.X, spring.Height, spring.Z, "Heat"))
	local Enemy = w.load("src/server/Services/EnemyService.luau")
	local castle = Wonders.Get("Castle1")
	check("na hradě je klid", Enemy.IsSafe(castle.X + 90, castle.Z))
	local Weather, Items = w.load("src/shared/Modules/Weather.luau"), w.load("src/shared/Modules/Items.luau")
	for zone, info in Weather.List do
		for _, drop in info.Rain and info.Rain.Drop or {} do
			check("co spadne z nebe, jde sebrat: " .. drop[1], Items.Get(drop[1]) ~= nil)
		end
	end
	local Service = w.load("src/server/Services/WonderService.luau")
	local kinds = {}
	for step = 0, 200 do
		local loot = Service.DigLoot(step % 2 == 0 and "Beach" or "Canyon", 12, function() step = (step * 7919 + 13) % 1009 return step / 1009 end)
		check("pod křížem vždycky něco je", loot.Coins and loot.Coins < 120 or loot.Item and Items.Get(loot.Item) ~= nil or w.load("src/shared/Modules/Supplies.luau").List[loot.Supply] ~= nil)
		kinds[loot.Coins and "c" or loot.Item and "i" or "s"] = true
	end
	check("a pokaždé něco jiného", kinds.c and kinds.i and kinds.s)
	local Fx = w.load("src/client/Ui/WonderFx.luau")
	local speed, height = 0, 0
	for _ = 1, 600 do speed = Fx.Lift(speed, height, 1 / 60) height += speed / 60 end
	check("vítr vynese hráče nahoru a tam ho nechá viset", height > 85 and height < Wonders.Wind.Height + 3 and math.abs(speed) < 4)
end

---------------------------------------------------------------- tábořiště
do
	local w = newWorld()
	local M, S = "src/shared/Modules/", "src/server/Services/"
	local V, CF = roblox.Vector3.new, roblox.CFrame
	local Camps, Models, WorldMap, Items = w.load(M .. "Camps.luau"), w.load(M .. "CampModels.luau"), w.load(M .. "WorldMap.luau"), w.load(M .. "Items.luau")
	local Supplies, Auras = w.load(M .. "Supplies.luau"), w.load(M .. "Auras.luau")
	for _, item in Camps.List do
		check("stavba má model a cenu: " .. item.Id, #Models.Create(item.Id):GetChildren() > 3 and (item.Supply and Supplies.List[item.Supply] or item.Needs))
		for _, need in item.Needs or {} do check("surovina existuje " .. need[1], Items.Get(need[1]) ~= nil) end
	end
	for _, boost in Camps.Boosts do
		check("přísada leží na zemi a má model: " .. boost.Id, #Models.Create(boost.Id):GetChildren() >= 4)
		check("přísada něco dělá: " .. boost.Id, boost.Fuel or Auras.StatusOf(boost.Id) == boost.Status and Auras.Duration(boost.Id) == Camps.StaySeconds)
		for _, need in boost.Needs or {} do check("přísada existuje " .. need[1], Items.Get(need[1]) ~= nil) end
	end

	-- Kam se smí stavět. Volné místo v lese najde sám test.
	local x, z
	for step = 0, 4000 do
		local tx, tz = 300 + step % 60 * 9, 300 + step // 60 * 9
		if WorldMap.IsClear(tx, tz, 16) and WorldMap.Height(tx, tz) > WorldMap.WaterLevel + 4 then x, z = tx, tz break end
	end
	check("v lese je volné místo", x ~= nil)
	local up, here = V(0, 1, 0), V(x, WorldMap.Height(x, z), z)
	local from = here + V(6, 3, 0)
	check("na volném místě to jde", Camps.Problem("Campfire", here, up, from, {}) == nil)
	check("na svahu, daleko, v domě a na návsi ne", Camps.Problem("Campfire", here, V(0.6, 0.8, 0), from, {}) and Camps.Problem("Campfire", here, up, from + V(40, 0, 0), {}) and Camps.Problem("Campfire", here, up, V(x, 1500, z), {}) and Camps.Problem("Campfire", V(5, 0, 5), up, V(5, 3, 5), {}))
	local fire = { Position = here, Pieces = {} }
	check("dva ohně vedle sebe ne", Camps.Problem("Campfire", here + V(20, 0, 0), up, from, { fire }) ~= nil)
	check("kotlík chce oheň, spacák ne", Camps.Problem("Pot", here, up, from, {}) ~= nil and Camps.Problem("Mat", here, up, from, {}) == nil and Camps.Problem("Mat", here, V(0.6, 0.8, 0), from, {}) ~= nil)
	check("klidný okruh", Camps.Peaceful({ { Position = here } }, here + V(15, 0, 0)) and not Camps.Peaceful({ { Position = here } }, here + V(25, 0, 0)) and not Camps.Peaceful({}, here))
	local near = here + V(8, 0, 0)
	check("u ohně jdou postavit", Camps.Problem("Pot", here + V(3, 0, 0), up, from, { fire }) == nil and select(2, Camps.Problem("Bench", near, up, from, { fire })) == fire and Camps.Problem("Mat", near, up, from, { fire }) == nil)
	fire.Pieces = { Pot = { here }, Mat = { near } }
	check("druhý kotlík ne a spát v ohni taky ne", Camps.Problem("Pot", here, up, from, { fire }) and Camps.Problem("Mat", here + V(2, 0, 0), up, from, { fire }) and Camps.Problem("Mat", here + V(0, 0, 8), up, from, { fire }) == nil)

	-- Server: stavění, placení, přísady, spánek a krádež.
	local PlayerData, Economy, Camp, Combat = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau"), w.load(S .. "CampService.luau"), w.load(S .. "CombatService.luau")
	w.load(S .. "MushroomSpawner.luau").GroundAt = function(a, b) return V(a, here.Y, b), up end
	Camps.Blocked = function() return false end
	local function someone(id, at)
		local player = w.join(id)
		local root = { Position = at, Anchored = false }
		local human = { Health = 40, MaxHealth = 100, MoveDirection = V(0, 0, 0) }
		player.Character = { PivotTo = function(_, to) root.Position = to.Position end, FindFirstChild = function(_, name) return name == "HumanoidRootPart" and root or nil end, FindFirstChildOfClass = function(_, name) return name == "Humanoid" and human or nil end }
		local attributes = {}
		player.GetAttribute = function(_, name) return attributes[name] end
		player.SetAttribute = function(_, name, value) attributes[name] = value end
		return player, PlayerData.Open(player), root, human
	end
	local owner, mine, root, human = someone(931, from)
	local info = { Id = "Campfire", X = x, Z = z, Yaw = 1 }
	check("bez dřeva a kamínků oheň nejde", not Camp.Build(owner, info) and #Camp.Fires == 0)
	mine.Inventory = { Branch = { Count = 20, Value = 80 }, Pebble = { Count = 6, Value = 18 }, Chamomile = { Count = 2, Value = 20 }, SilkPeony = { Count = 4, Value = 700 }, Red = { Count = 60, Value = 600 } }
	check("nesmysly od klienta server odmítne", not Camp.Build(owner, nil) and not Camp.Build(owner, { Id = "Campfire", X = 0 / 0, Z = 1 }) and not Camp.Build(owner, { Id = "Castle", X = x, Z = z }) and not Camp.Build(owner, { Id = "Campfire", X = "a", Z = z }))
	check("oheň se postaví a zaplatí", Camp.Build(owner, info) and #Camp.Fires == 1 and mine.Inventory.Branch.Count == 16 and mine.Inventory.Pebble.Count == 2)
	local built = Camp.Fires[1]
	check("hoří půl hodiny a sednout si bez lavičky nejde", math.abs(built.Ends - w.clock - 1800) < 1 and #built.Seats == 0 and built.Prompt.Enabled == false)
	check("u ohně je teplo a bezpečno", w.load(S .. "GearService.luau").HasRelief(x + 5, here.Y, z, "Cold") and w.load(S .. "EnemyService.luau").IsSafe(x + 5, z) and not w.load(S .. "EnemyService.luau").IsSafe(x + 60, z + 60))
	check("kotlík bez kotlíku nejde", not Camp.Build(owner, { Id = "Pot", X = x, Z = z }))
	mine.Supplies = { Pot = 1, Mat = 1, StarPowder = 1 }
	check("kotlík se zavěsí a spotřebuje", Camp.Build(owner, { Id = "Pot", X = x, Z = z }) and mine.Supplies.Pot == nil and built.Pot ~= nil)
	check("u ohně se nebojuje a nikdo se nezraní", Combat.Peaceful(owner) and not Combat.Attack(owner, V(0, 0, -1)) and Combat.Hurt(owner, human, 30) == 0)

	-- Vaření nad vlastním ohněm: kotlík vydrží jednou.
	local Craft = w.load(S .. "CraftService.luau")
	mine.Inventory.Button, mine.Inventory.Acorn = { Count = 8, Value = 80 }, { Count = 4, Value = 40 }
	check("velký recept u ohně nejde", not Craft.Begin(owner, { Place = "Cook", Id = "MushroomSoup" }) and not Craft.Begin(owner, { Place = "Camp", Id = "StarElixir" }))
	check("vařit jde i v lese", Craft.Begin(owner, { Place = "Camp", Id = "MushroomSoup" }))
	check("obsazený kotlík už nikdo nevezme", Camp.FindPot(owner) == nil)
	w.clock += 60
	local soup = Craft.Finish(owner, { 1, 1, 1, 1, 1, 1 })
	check("polévka je hotová a kotlík pryč", soup and soup.Id:find("MushroomSoup") and built.Pot == nil and built.Pieces.Pot == nil and not Craft.Begin(owner, { Place = "Camp", Id = "MushroomSoup" }))

	-- Přísady: bonus má každý okolo.
	local friend, theirs, friendRoot = someone(932, here + V(4, 3, 4))
	theirs.Level = 5
	local function put(who, id, dx, dz, held) return Camp.Build(who, { Id = id, X = x + dx, Z = z + dz, Item = held }) end
	check("přísada patří jen do kruhu kolem ohně", not put(owner, "FireHerbs", 3, 0) and not put(owner, "FireHerbs", 0, 14) and Camps.Problem("FireHerbs", here + V(0, 0, 8), up, from, {}) ~= nil)
	check("vezme se vybraná bylina, zbytek od nejlevnějších", put(owner, "FireHerbs", 0, 8, "SilkPeony") and mine.Inventory.SilkPeony.Count == 1 and mine.Inventory.Chamomile.Count == 2)
	check("leží tam a hoří", #built.Offers == 1 and built.Offers[1].Model.Parent == built.Folder and built.Core:GetAttribute("Boosts"):find("FireHerbs") ~= nil)
	check("stejná přísada se nepřidává dvakrát", not put(owner, "FireHerbs", 0, -8) and mine.Inventory.SilkPeony.Count == 1)
	check("prášek se spotřebuje", put(owner, "FireStar", -8, 0) and mine.Supplies.StarPowder == nil)
	w.clock += 100
	check("dřevo oheň prodlouží, ale ne přes půl hodiny", put(owner, "FireFuel", 0, -8) and built.Ends - w.clock == 1800 and mine.Inventory.Branch.Count == 11 and not put(owner, "FireFuel", 5, -6))
	Camp.Step(w.clock)
	local soon = friend:GetAttribute("WarmAt")
	check("bonus až po chvíli u ohně", not (friend:GetAttribute("Effects") or ""):find("Fire") and soon and math.abs(soon - w.clock - Camps.WarmUp) < 1)
	local sore = friend.Character:FindFirstChildOfClass("Humanoid")
	sore.Health = 40
	w.clock += 30
	Camp.Step(w.clock)
	check("vestoje u ohně se odpočívá, na lavičce rychleji", sore.Health == 42 and Camps.Rest.Health > Camps.Stand.Health and not (friend:GetAttribute("Effects") or ""):find("Fire"))
	w.clock += 31
	Camp.Step(w.clock)
	check("odpočet zmizí", friend:GetAttribute("WarmAt") == nil)
	check("bonus mají i ostatní", (friend:GetAttribute("Effects") or ""):find("FireStar") ~= nil and (friend:GetAttribute("Effects") or ""):find("FireHerbs") ~= nil)
	check("poděkovat jde jen za cizí dárek", (friend:GetAttribute("FireFrom") or ""):find("FireStar," .. owner.UserId) ~= nil and owner:GetAttribute("FireFrom") == nil and not Camp.Thank(owner, "FireStar") and not Camp.Thank(friend, "Hack") and not Camp.Thank(friend, nil))
	owner.IsDescendantOf = function() return true end
	check("a jen jednou", Camp.Thank(friend, "FireStar") and not Camp.Thank(friend, "FireStar") and not (friend:GetAttribute("FireFrom") or ""):find("FireStar"))
	w.clock += 21
	Camp.Step(w.clock)
	check("nabídka se za stejný prášek nevrátí", not (friend:GetAttribute("FireFrom") or ""):find("FireStar") and not Camp.Thank(friend, "FireStar"))
	local before = theirs.XP
	Economy.AddXP(friend, 10)
	check("a dostávají víc zkušeností", theirs.XP - before == 15)
	check("oheň hoří aspoň tak dlouho jako přísada", built.Ends >= w.clock + Camps.BoostSeconds - 1)
	check("z dálky přikládat nejde", (function() friendRoot.Position = here + V(90, 0, 0) return not put(friend, "FireFuel", 5, -6) end)())
	friendRoot.Position = here + V(9, 3, 1)

	-- Spánek a krádež. Spacák jde rozložit i daleko od ohně.
	root.Position = here + V(200, 3, 0)
	local bed = { Id = "Mat", X = x + 204, Z = z }
	check("hráč usne i daleko od ohně a spacák mu zůstane", Camp.Build(owner, bed) and owner:GetAttribute("Sleeping") ~= nil and root.Anchored and mine.Supplies.Mat == 1 and not Camp.Build(owner, bed))
	check("tam klidný okruh není", not Combat.Peaceful(owner))
	for _ = 1, 8 do w.clock += 1 Camp.Step(w.clock) end
	check("za chvilku je úplně zdravý", human.Health == 100)
	check("hned se nezvedne", not Camp.GetUp(owner) and owner:GetAttribute("Sleeping") ~= nil)
	check("spánek je rychlejší než oheň", 1 / Camps.Sleep.Seconds > Camps.Rest.Health and 1 / Camps.Sleep.Seconds > Camps.Rest.Energy and Camps.Sleep.Least > Camps.Sleep.Seconds)
	friendRoot.Position = root.Position + V(4, 0, 0)
	local red, rest = mine.Inventory.Red.Count, 0
	theirs.Inventory = {}
	check("sám sebe neokrade", not Camp.Steal(owner, owner))
	check("spáče jde okrást a krádež ho vzbudí", Camp.Steal(friend, owner) and owner:GetAttribute("Sleeping") == nil and not root.Anchored)
	for _, entry in theirs.Inventory do rest += entry.Count end
	check("zloděj má jen pár věcí " .. rest, rest >= 1 and rest <= Camps.StealMost and mine.Coins >= 0 and mine.Inventory.Red.Count >= red - Camps.StealMost)
	w.clock += 10
	Camp.Build(owner, bed)
	w.clock += 10
	check("podruhé hned nejde", not Camp.Steal(friend, owner))
	w.clock += Camps.Sleep.Least
	check("potom už vstát jde", Camp.GetUp(owner) and owner:GetAttribute("Sleeping") == nil and not root.Anchored)
	root.Position = from
	for _ = 1, 40 do
		local loot, total = Camps.Loot({ A = { Count = 1 }, B = { Count = 500 }, C = { Count = 30 }, D = { Count = 9 }, Key = { Count = 1 } }, function(id) return id ~= "Key" end), 0
		for _, piece in loot do total += piece.Count check("zvláštní věci jsou v bezpečí", piece.Id ~= "Key") end
		check("krade se s mírou " .. total, total >= 1 and total <= Camps.StealMost)
	end
	check("prázdné kapsy", #Camps.Loot({}, function() return true end) == 0)
	built.Ends += 2000
	w.clock += Camps.BoostSeconds + 1
	Camp.Step(w.clock)
	check("dohořelé přísady zmizí a uvolní místo", #built.Offers == 0 and #(built.Pieces.FireStar or {}) == 0 and built.Core:GetAttribute("FireStar") == nil and next(built.Boosts) == nil)
	w.clock = built.Ends + 1
	Camp.Step(w.clock)
	check("oheň dohoří a všechno zmizí", #Camp.Fires == 0 and mine.Supplies.Mat == 1 and not Combat.Peaceful(owner))

	-- Lišta u ohně místo kouzel.
	do
		local Bar, Panel = w.load("src/client/Ui/CampBar.luau"), w.load("src/client/Ui/CampPanel.luau")
		local has = { Supplies = { Mat = 1 }, Inventory = { Branch = { Count = 5 }, Coal = { Count = 2 } } }
		local list = Bar.List(has)
		check("v liště je spacák, prášek, dřevo a co hráč má", #list == 4 and list[1].Id == "Mat" and list[1].Ready and list[2].Id == "FireStar" and not list[2].Ready and list[3].Ready and list[4].Id == "FireCoal")
		check("zbývající čas přísady", Bar.Ends("FireCoal,800;FireStar,500", "FireStar") == 500 and Bar.Ends("FireCoal,800", "FireStar") == nil and Bar.Ends(nil, "FireStar") == nil)
		local gui, hidden, began, said = roblox.Instance.new("ScreenGui"), nil, nil, nil
		local status = roblox.Instance.new("Frame") status.Name, status.Parent = "Status", gui
		local spells = roblox.Instance.new("Frame") spells.Name, spells.Parent = "Spells", status
		local bar = Bar.Create(gui, function() return false end, function(on) hidden = on end, { Build = function(id) began = id end, Buy = function() began = "buy" end, Say = function(text) said = text end })
		local warmAt = w.env.workspace:GetServerTimeNow() + 42
		w.services.Players.LocalPlayer = { GetAttribute = function() return warmAt end }
		bar.Update(has)
		local core = { Position = V(0, 0, 0), GetAttribute = function(_, name) return name == "Boosts" and "FireCoal,99999999999" or nil end }
		Panel.Peaceful = function() return core end
		bar.Check()
		check("odpočet k bonusům", gui.CampWarm.Visible and gui.CampWarm.Caption.Text:find("0:42") ~= nil)
		check("u ohně kouzla zmizí a je vidět lišta", hidden == true and bar.Peace() and gui.Status.CampBar.Visible and said ~= nil)
		activated[gui.Status.CampBar.Mat].Fire()
		check("spacák se dá použít", began == "Mat")
		began = nil
		activated[gui.Status.CampBar.FireCoal].Fire()
		check("co hoří, podruhé nejde", began == nil)
		activated[gui.Status.CampBar.FireStar].Fire()
		check("chybějící prášek nabídne obchod", began == "buy")
		Panel.Peaceful = function() return nil end
		bar.Check()
		check("pryč od ohně se kouzla vrátí", hidden == false and not bar.Peace() and not gui.Status.CampBar.Visible)
	end

	-- Koupený prášek se neztratí ani s plnou zásobou.
	w.services.PolicyService = {}
	mine.Supplies.StarPowder = Supplies.Max
	w.load(S .. "PremiumService.luau").GiveProduct(owner, w.load(M .. "Premium.luau").Get("StarPowder5"))
	check("koupený prášek se vždycky připíše", mine.Supplies.StarPowder == Supplies.Max + 5)
end

---------------------------------------------------------------- výměny mezi hráči
do
	local w = newWorld()
	local M, S, V = "src/shared/Modules/", "src/server/Services/", roblox.Vector3.new
	w.env.task.spawn = function(fn, ...) fn(...) end
	w.policy = { IsPaidItemTradingAllowed = true }
	local PD, Trade, Trades, Pets, Gear = w.load(S .. "PlayerData.luau"), nil, w.load(M .. "Trades.luau"), w.load(M .. "Pets.luau"), w.load(M .. "Equipment.luau")
	local policies = {}
	w.services.PolicyService = { GetPolicyInfoForPlayerAsync = function(_, player) return policies[player] or w.policy end }
	Trade = w.load(S .. "TradeService.luau")
	local people = {}
	w.services.Players.GetPlayerByUserId = function(_, id) return people[id] end
	local function someone(id, x)
		local player = w.join(id)
		local root, human, attributes = { Position = V(x, 3, 0) }, { Health = 100 }, {}
		player.Character = { FindFirstChild = function() return root end, FindFirstChildOfClass = function() return human end }
		player.GetAttribute = function(_, name) return attributes[name] end
		player.SetAttribute = function(_, name, value) attributes[name] = value end
		player.IsDescendantOf = function() return true end
		player.DisplayName = "P" .. id
		people[player.UserId] = player
		local data = PD.Open(player)
		giveBag(data)
		return player, data, root
	end
	local a, dataA, rootA = someone(801, 0)
	local b, dataB, rootB = someone(802, 5)
	local function open()
		w.clock += 30
		return Trade.Do(a, { Do = "Ask", Id = b.UserId }) and Trade.Answer(b, true)
	end
	local function agree() w.clock += 5 Trade.Do(a, { Do = "Accept" }) return Trade.Do(b, { Do = "Accept" }) end
	check("bez výzvy se nemění", not Trade.Do(a, { Do = "Set", Offer = {} }) and not Trade.Do(a, { Do = "Accept" }) and not Trade.Answer(b, true) and not Trade.Do(a, { Do = "Ask", Id = a.UserId }) and not Trade.Do(a, "x"))
	rootB.Position = V(200, 3, 0)
	check("z dálky ne", not open())
	rootB.Position = V(5, 3, 0)
	check("odmítnout jde", (function() w.clock += 30 return Trade.Do(a, { Do = "Ask", Id = b.UserId }) and not Trade.Answer(b, false) and Trade.Of(a) == nil end)())
	check("po přijetí se otevře oběma", open() and Trade.Of(a) == Trade.Of(b) and Trade.Of(a) ~= nil and a:GetAttribute("Trading"))

	dataA.Coins, dataA.Inventory = 500, { Apple = { Count = 5, Value = 100 }, Plum = { Count = 2, Value = 20 } }
	dataA.Keep = { Plum = true }
	dataA.Pets, dataA.PetsOut = { p1 = Pets.New("Dog", math.random, 4), p2 = Pets.New("Dragon", math.random, 5) }, { "p1" }
	dataA.Pets.p2.Paid = true
	dataA.Gears.g7 = Gear.Roll({ Base = "WoodSword", Rarity = 3, Level = 2 })
	dataB.Coins, dataB.Inventory, dataB.Pets, dataB.PetsOut = 90, {}, {}, {}
	local wish = { Coins = 9999, Items = { Apple = 3, Plum = 1, Nic = 4, Stone = 2 }, Gears = { bag = true, g7 = true, x = true }, Pets = { p1 = true, p2 = true, zz = true } }
	local clean = Trades.Clean(dataA, wish, false)
	check("nabídnout jde jen to, co hráč má a smí dát", clean.Coins == 500 and clean.Items.Apple == 3 and clean.Items.Plum == nil and clean.Items.Nic == nil and clean.Gears.g7 and not clean.Gears.bag and clean.Pets.p1 and not clean.Pets.p2)
	check("nesmysly nevadí", Trades.IsEmpty(Trades.Clean(dataA, "x", true)) and Trades.IsEmpty(Trades.Clean(dataA, { Coins = -5, Items = 3, Gears = "a", Pets = { 1, 2 } }, true)) and Trades.Clean(dataA, { Coins = 0 / 0 }, true).Coins == 0 and Trades.Clean(dataA, { Items = { Apple = 1e9 } }, true).Items.Apple == 5)
	Trade.Do(a, { Do = "Set", Offer = { Coins = 200, Items = { Apple = 3 }, Gears = { g7 = true }, Pets = { p1 = true } } })
	Trade.Do(b, { Do = "Set", Offer = { Coins = 90 } })
	check("hned po změně potvrdit nejde", not Trade.Do(a, { Do = "Accept" }))
	w.clock += 5
	Trade.Do(a, { Do = "Accept" })
	check("jedno potvrzení nestačí", Trade.Of(a).Yes[a] and dataA.Coins == 500 and dataB.Coins == 90)
	Trade.Do(b, { Do = "Set", Offer = { Coins = 10 } })
	check("změna nabídky zruší souhlas", not Trade.Of(a).Yes[a] and not Trade.Do(b, { Do = "Accept" }))
	Trade.Do(b, { Do = "Set", Offer = { Coins = 90 } })
	local dog = dataA.Pets.p1
	check("po souhlasu obou se všechno předá najednou", agree() and dataA.Coins == 390 and dataB.Coins == 200 and dataA.Inventory.Apple.Count == 2 and dataA.Inventory.Apple.Value == 40 and dataB.Inventory.Apple.Count == 3 and dataB.Inventory.Apple.Value == 60 and dataA.Gears.g7 == nil and dataA.Pets.p1 == nil and #dataA.PetsOut == 0 and Pets.Count(dataB) == 1 and Trade.Of(a) == nil and not b:GetAttribute("Trading"))
	local got = nil
	for _, pet in dataB.Pets do got = pet end
	check("pet je pořád ten samý", got == dog and got.Rarity == 4)
	local sword = 0
	for _, item in dataB.Gears do sword += item.Base == "WoodSword" and item.Rarity == 3 and 1 or 0 end
	check("meč má druhý hráč jen jednou", sword == 1)

	-- Kdo mezitím utratí, co slíbil, nic nedostane.
	open()
	Trade.Do(a, { Do = "Set", Offer = { Coins = 300 } })
	Trade.Do(b, { Do = "Set", Offer = { Items = { Apple = 3 } } })
	dataA.Coins = 100
	agree()
	check("slib, který už neplatí, výměnu zruší", Trade.Of(a) == nil and dataA.Coins == 100 and dataB.Inventory.Apple.Count == 3)
	-- Plný batoh.
	open()
	dataB.Inventory.Apple = { Count = 20, Value = 200 }
	Trade.Do(a, { Do = "Set", Offer = { Items = { Apple = 2 } } })
	Trade.Do(b, { Do = "Set", Offer = { Coins = 1 } })
	agree()
	check("do plného batohu se nic nepošle", Trade.Of(a) ~= nil and dataA.Inventory.Apple.Count == 2 and not Trade.Of(a).Yes[a])
	rootB.Position = V(300, 3, 0)
	Trade.Check()
	check("kdo odejde, ukončí výměnu", Trade.Of(a) == nil and Trade.Of(b) == nil)
	rootB.Position = V(5, 3, 0)
	open()
	Trade.Leave(b)
	check("odpojení výměnu zruší", Trade.Of(a) == nil)
	-- Koupení peti jen tam, kde to Roblox dovolí oběma.
	open()
	Trade.Do(a, { Do = "Set", Offer = { Pets = { p2 = true } } })
	check("koupeného peta jde dát, když smí oba", Trade.Of(a).Paid and Trade.Of(a).Offers[a].Pets.p2)
	Trade.Do(a, { Do = "Cancel" })
	local c, _, _ = someone(803, 3)
	policies[c] = { IsPaidItemTradingAllowed = false }
	w.clock += 30
	check("když jeden nesmí, nejde to", Trade.Do(a, { Do = "Ask", Id = c.UserId }) and Trade.Answer(c, true) and not Trade.Of(a).Paid and (function() Trade.Do(a, { Do = "Set", Offer = { Pets = { p2 = true } } }) return next(Trade.Of(a).Offers[a].Pets) == nil end)())

	-- Okno výměny.
	local w2 = newWorld()
	local later = {}
	w2.env.task.delay = function(_, fn, ...) table.insert(later, { fn, ... }) end
	w2.env.task.spawn = function() end
	w2.services.Players.LocalPlayer = { UserId = 1, Character = nil }
	local gui, sent = roblox.Instance.new("ScreenGui"), {}
	local panel = w2.load("src/client/Ui/TradePanel.luau").Create(gui, function(name, value) table.insert(sent, { name, value }) end, function() end)
	local state = { Coins = 1000, Inventory = { Apple = { Count = 4 }, Plum = { Count = 1 } }, Keep = { Plum = true }, Gears = {}, Worn = {}, Pets = { k = dog }, PetsOut = {} }
	panel.Update(state)
	panel.Show({ Open = true, UserId = 5, Name = "Pepa", Paid = true, Wait = 0, Mine = { Coins = 0, List = {}, Yes = false }, Theirs = { Coins = 70, List = { { Kind = "Pet", Key = "q", Pet = dog } }, Yes = false } })
	local body = gui.Trade.Body
	check("vidí, co druhý nabízí", body.Theirs.Who.Text == "Pepa gives" and body.Theirs.Slots.Slot1:IsA("TextButton") and body.Theirs.Coins.Value.Text == "70" and body.Shelf.Grid:FindFirstChild("Apple") and not body.Shelf.Grid:FindFirstChild("Plum"))
	activated[body.Shelf.Grid.Apple].Fire()
	activated[gui.Trade.Body.Shelf.Grid.Apple].Fire()
	for _, job in later do job[1](table.unpack(job, 2)) end
	local last = sent[#sent]
	check("klikání se pošle najednou", last[1] == "trade" and last[2].Do == "Set" and last[2].Offer.Items.Apple == 2 and #sent == 1)
	activated[gui.Trade.Body.Accept].Fire()
	check("souhlas odejde na server", sent[#sent][2].Do == "Accept")
	activated[gui.Trade.Body.Shelf.Amount].Fire()
	activated[gui.Trade.Body.Shelf.Grid.Apple].Fire()
	check("všechny kusy jedním kliknutím", gui.Trade.Body.Shelf:FindFirstChild("Grid") == nil)
	activated[gui.Trade.Body.Cancel].Fire()
	check("zavřením se výměna ruší", sent[#sent][2].Do == "Cancel")
end

---------------------------------------------------------------- duely a party
do
	local w = newWorld()
	local M, S, V = "src/shared/Modules/", "src/server/Services/", roblox.Vector3.new
	local Duels, Parties = w.load(M .. "Duels.luau"), w.load(M .. "Parties.luau")
	check("silnější bere víc, ale ne všechno", Duels.Loss(1, 10, 10) == Duels.Hit and Duels.Loss(1, 1000, 1) <= Duels.Hit * 1.6 and Duels.Loss(1, 1, 1000) >= Duels.Hit * 0.6 and Duels.Loss(4, 10, 10) < 0.5)
	check("po čase vyhrává víc zdraví", Duels.Judge(0.5, 0.2) == 1 and Duels.Judge(0.1, 0.2) == 2 and Duels.Judge(0.5, 0.505) == 0)
	local test = { Leader = "a", Members = { "a", "b", "c" } }
	check("zve jen vůdce a jen volné", Parties.Problem("a", "d", test, nil) == nil and Parties.Problem("b", "d", test, nil) and Parties.Problem("a", "b", test, test) and Parties.Problem("a", "d", test, {}) and Parties.Problem("a", "a") and Parties.Problem("x", "y") == nil)
	check("po odchodu vůdce vede další", Parties.Without(test, "a") == "b" and #test.Members == 2 and Parties.Without(test, "c") == nil)

	local PD, Duel, Party, Combat = w.load(S .. "PlayerData.luau"), w.load(S .. "DuelService.luau"), w.load(S .. "PartyService.luau"), w.load(S .. "CombatService.luau")
	local people, seen = {}, {}
	w.env.ReplicatedStorageSeen = seen
	local function someone(id, x)
		local player = w.join(id)
		local root = { Position = V(x, 3, 0), CFrame = roblox.CFrame.new(x, 3, 0) }
		local human = { Health = 100, MaxHealth = 100 }
		human.TakeDamage = function(self, damage) self.Health -= damage end
		player.Character = { FindFirstChild = function(_, name) return name == "HumanoidRootPart" and root or nil end, FindFirstChildOfClass = function(_, name) return name == "Humanoid" and human or nil end, PivotTo = function() end }
		local attributes = {}
		player.GetAttribute = function(_, name) return attributes[name] end
		player.SetAttribute = function(_, name, value) attributes[name] = value end
		player.IsDescendantOf = function() return not player.Gone end
		player.DisplayName = "P" .. id
		people[player.UserId] = player
		PD.Open(player).Level = 20
		return player, root, human
	end
	local a, rootA, humanA = someone(701, 0)
	local b, rootB, humanB = someone(702, 6)
	local c, rootC = someone(703, 9)
	local d = someone(704, 12)
	w.services.Players.GetPlayerByUserId = function(_, id) return people[id] end
	check("sám sebe ani nikoho hráč nevyzve", not Duel.Ask(a, a.UserId) and not Duel.Ask(a, 99) and not Duel.Ask(a, "x") and not Duel.Answer(b, true))
	rootB.Position = V(200, 3, 0)
	check("z dálky ne", not Duel.Ask(a, b.UserId))
	rootB.Position = V(6, 3, 0)
	check("výzva a odmítnutí", Duel.Ask(a, b.UserId) and not Duel.Answer(b, false) and Duel.Of(a) == nil and not Duel.Ask(a, b.UserId))
	w.clock += 20
	check("výzva a přijetí", Duel.Ask(a, b.UserId) and Duel.Answer(b, true) and Duel.Of(a) ~= nil and Duel.Of(a) == Duel.Of(b) and a:GetAttribute("Duel") == b.UserId)
	check("třetí se nepřipojí", not Duel.Ask(c, a.UserId))
	local function swing(who, way) w.clock += 3 return #Combat.Around(who.Character:FindFirstChild("HumanoidRootPart").Position, 12, who) end
	check("cíl je jen soupeř a jen pro soupeře", #Combat.Around(V(3, 3, 0), 20, a) == 1 and #Combat.Around(V(3, 3, 0), 20, c) == 0 and #Combat.Around(V(3, 3, 0), 20) == 0 and #Combat.Lane(V(0, 3, 0), V(1, 0, 0), 20, 4, a) == 1)
	local rival = Combat.Around(V(3, 3, 0), 20, a)[1]
	Combat.Strike(a, rival, 1, { Push = 0, Direction = V(1, 0, 0) })
	check("při odpočtu se nezraní", humanB.Health == 100)
	w.clock += 4
	check("nikdo cizí během duelu neublíží", Combat.Hurt(a, humanA, 50) == 0 and humanA.Health == 100)
	Combat.Strike(c, rival, 1, { Push = 0, Direction = V(1, 0, 0) })
	check("třetí hráč netrefí", humanB.Health == 100)
	local hits = 0
	while Duel.Of(a) and hits < 200 do
		Combat.Strike(a, rival, 1, { Push = 0, Direction = V(1, 0, 0) })
		hits += 1
		check("duel nezabije", humanB.Health >= 1)
	end
	check("duel trvá rozumně dlouho " .. hits, hits >= 5 and hits <= 30)
	check("po duelu jsou oba zdraví a vítěz má bod", humanB.Health == 100 and humanA.Health == 100 and PD.Get(a).Stats.Duels == 1 and PD.Get(b).Stats.Duels == 0 and a:GetAttribute("Duel") == nil and #Combat.Around(V(3, 3, 0), 20, a) == 0)
	w.clock += 20
	Duel.Ask(a, b.UserId) Duel.Answer(b, true)
	w.clock += 5
	rootA.Position = V(300, 3, 0)
	Duel.Step()
	check("kdo uteče, prohrál", Duel.Of(a) == nil and PD.Get(b).Stats.Duels == 1)
	rootA.Position = V(0, 3, 0)
	w.clock += 20
	Duel.Ask(a, b.UserId) Duel.Answer(b, true)
	w.clock += Duels.Seconds + 10
	Duel.Step()
	check("po vypršení času duel končí", Duel.Of(a) == nil and Duel.Of(b) == nil)

	-- Party.
	check("nesmysly", not Party.Do(a, nil) and not Party.Do(a, { Do = "Hack" }) and not Party.Do(a, { Do = "Invite", Id = a.UserId }) and not Party.Do(a, { Do = "Kick", Id = b.UserId }) and not Party.Do(a, { Do = "Answer", Yes = true }))
	check("pozvání a přijetí", Party.Do(a, { Do = "Invite", Id = b.UserId }) and Party.Of(a) == nil and Party.Do(b, { Do = "Answer", Yes = true }) and Party.Of(a) == Party.Of(b) and Party.Of(a).Leader == a and a:GetAttribute("Party") == b:GetAttribute("Party"))
	check("člen nezve ani nevyhazuje", not Party.Do(b, { Do = "Invite", Id = c.UserId }) and not Party.Do(b, { Do = "Kick", Id = a.UserId }) and not Party.Do(b, { Do = "Lead", Id = b.UserId }))
	check("vůdce předá vedení", Party.Do(a, { Do = "Lead", Id = b.UserId }) and Party.Of(a).Leader == b and Party.Do(b, { Do = "Invite", Id = c.UserId }) and Party.Do(c, { Do = "Answer", Yes = true }) and #Party.Of(a).Members == 3)
	local went = {}
	check("za vůdcem jde, kdo chce", Party.Call(b, "Cave", 5, function(who) went[who] = true end) and not Party.Call(a, "Cave", 5, function() end) and Party.Pending(b) and Party.Do(a, { Do = "Follow", Yes = true }) and not Party.Do(c, { Do = "Follow", Yes = false }) and went[a] and not went[c] and not Party.Pending(b))
	PD.Get(c).Level = 2
	check("nízký level nejde", Party.Call(b, "Cave", 5, function() end) and not Party.Do(c, { Do = "Follow", Yes = true }))
	humanA.Health = 50
	Party.Step()
	check("zdraví vidí ostatní", a:GetAttribute("PartyHealth") == 0.5 and a:GetAttribute("PartyPlace") == "Mosswood Forest")
	local pack = Party.Pack({ a, b, d })
	check("do jiného place jde party jednou", #pack == 1 and #pack[1].Members == 3 and pack[1].Leader == b.UserId)
	check("vyhození", Party.Do(b, { Do = "Kick", Id = c.UserId }) and Party.Of(c) == nil and #Party.Of(b).Members == 2)
	check("když zbyde jeden, party končí", Party.Do(b, { Do = "Leave" }) and Party.Of(a) == nil and Party.Of(b) == nil and a:GetAttribute("Party") == nil)
	pack[1].Id = ("x"):rep(36)
	check("po teleportu se party složí, cizí se nevetře", Party.Arrive(a, pack) and Party.Arrive(b, pack) and Party.Of(a) == Party.Of(b) and Party.Of(a).Leader == b and Party.Arrive(d, pack) == nil and Party.Arrive(d, "x") == nil and Party.Of(d) == nil)

	-- Okna.
	local w2 = newWorld()
	local gui = roblox.Instance.new("ScreenGui")
	local hudFrame = roblox.Instance.new("Frame") hudFrame.Name, hudFrame.Parent = "Hud", gui
	w2.services.Players.LocalPlayer = { UserId = 1, DisplayName = "Me", GetAttribute = function() return nil end }
	local friend = { UserId = 2, DisplayName = "Nikol", Name = "Nikol", GetAttribute = function(_, name) return name == "PartyHealth" and 0.3 or nil end, FindFirstChild = function() return nil end }
	w2.services.Players.GetPlayerByUserId = function(_, id) return id == 2 and friend or nil end
	w2.services.Players.GetPlayers = function() return { w2.services.Players.LocalPlayer, friend } end
	w2.env.task.spawn = function() end
	local sent = {}
	local panel = w2.load("src/client/Ui/PartyPanel.luau").Create(gui, function(what, id) sent[what] = id or true end, function() end)
	panel.Toggle()
	activated[gui.Party.Body.People.Nikol.Invite].Fire()
	check("pozvat jde z okna", sent.Invite == 2 and gui.Party.Body.People.Nikol.Invite:FindFirstChild("Caption", true).Text == "Sent" and not gui.Hud.PartyRow.Visible)
	panel.Set({ Leader = 1, Members = { { UserId = 1, Name = "Me", Level = 9, Class = "Hunter" }, { UserId = 2, Name = "Nikol", Level = 12 } } })
	check("avatary se zdravím jsou nad mincemi", gui.Hud.PartyRow.Visible and gui.Hud.PartyRow.Face2.Track.Fill.Size.X.Scale > 0.29 and gui.Hud.PartyRow.Face2.Track.Fill.Size.X.Scale < 0.31 and gui.Hud.PartyRow.Face1:FindFirstChild("Crown") and not gui.Hud.PartyRow.Face2:FindFirstChild("Crown"))
	activated[gui.Party.Body.Place2.Kick].Fire()
	activated[gui.Party.Body.Place2.Lead].Fire()
	check("vůdce vyhazuje a předává", sent.Kick == 2 and sent.Lead == 2 and not gui.Party.Body.Place1:FindFirstChild("Kick"))
	panel.Set({ Leader = 2, Members = { { UserId = 1, Name = "Me" }, { UserId = 2, Name = "Nikol" } } })
	check("člen nevyhazuje", not gui.Party.Body.Place2:FindFirstChild("Kick") and gui.Party.Body:FindFirstChild("Leave"))
	panel.Set({ Members = {} })
	check("bez party avatary zmizí", not gui.Hud.PartyRow.Visible)
	local replies = {}
	local ask = w2.load("src/client/Ui/Ask.luau").Create(gui, function(kind, yes) table.insert(replies, { kind, yes }) end)
	ask.Show({ Kind = "Duel", UserId = 2, Title = "Nikol wants a duel", Text = "x", Seconds = 15 })
	ask.Show({ Kind = "Party", UserId = 2, Title = "Party", Text = "x", Seconds = 15 })
	activated[gui.Ask.Yes].Fire()
	check("výzvy jdou jedna po druhé", replies[1][1] == "Duel" and replies[1][2] == true and gui.Ask.Visible and gui.Ask.Title.Text == "Party")
	activated[gui.Ask.No].Fire()
	check("a pak zmizí", replies[2][2] == false and not gui.Ask.Visible and not ask.Busy())
	local Fx = w2.load("src/client/Ui/DuelFx.luau")
	check("odpočet", Fx.Count(2.4) == "3" and Fx.Count(0.2) == "1" and Fx.Count(-0.2) == "Fight!" and Fx.Count(-2) == "")
end

---------------------------------------------------------------- zakládání places
do
	local w = newWorld()
	local made, allow = {}, true
	w.services.AssetService = {
		GetGamePlacesAsync = function() return { IsFinished = true, GetCurrentPage = function() return { { Name = "Shroom Collector", PlaceId = 1 }, { Name = "Frost Ridge", PlaceId = 2 } } end } end,
		CreatePlaceAsync = function(_, name) if not allow then error("403") end table.insert(made, name) return 100 + #made end,
	}
	w.env.print, w.env.warn = function() end, function() end
	w.env.task.wait = function() end
	local Maker, WM = w.load("src/tools/PlaceMaker.luau"), w.load("src/shared/Modules/WorldMap.luau")
	check("založí jen kraje, které chybí", Maker.Run() == #WM.Zones - 2 and #made == #WM.Zones - 2 and not table.find(made, "Frost Ridge") and not table.find(made, "Mosswood Forest"))
	allow = false
	check("po odmítnutí se zastaví", Maker.Run() == 0)
end

---------------------------------------------------------------- strom z plamene
do
	local w = newWorld()
	local Tree, Mood = w.load("src/client/Ui/FlameTree.luau"), w.load("src/client/Ui/Mood.luau")
	local parts, seen = w.load("src/tools/ModelManifest.luau").FlameTree.Parts, {}
	for _, info in parts do
		seen[info.Joint] = true
		local size = Tree.Grow(info.Joint, 0)
		check("na začátku strom není: " .. info.Joint, size <= 0.001)
		check("a pak je celý: " .. info.Joint, math.abs(Tree.Grow(info.Joint, 4.2) - 1) < 0.001)
		check("svítí: " .. info.Joint, info.Glow == true)
	end
	for index = 1, 8 do check("větev i listí " .. index, seen["Bough" .. index] and seen["Leaf" .. index]) end
	check("hoří jen s práškem", Tree.Burning("FireHerbs,900;FireStar,500", 499) and not Tree.Burning("FireStar,500", 501) and not Tree.Burning("FireHerbs,900", 1) and not Tree.Burning(nil, 1))
	check("po dohoření jde do země", Tree.Age(0, 100, 100) == 4.2 and Tree.Age(0, 100, 102.6) < 0.001)
	check("tma jen u ohně", Tree.Shade(10) == 1 and Tree.Shade(70) == 0 and Tree.Shade(44) > 0.3 and Tree.Shade(44) < 0.7)
	check("stmívání jde k nejbližší půlnoci", Mood.Dusk(14, 0) == 14 and Mood.Dusk(14, 1) == 0 and Mood.Dusk(18, 0.5) == 21 and Mood.Dusk(6, 0.5) == 3)
end

---------------------------------------------------------------- prodej a zahazování
do
	local w = newWorld()
	local S, M, V = "src/server/Services/", "src/shared/Modules/", roblox.Vector3.new
	local Sale = w.load(M .. "Sale.luau")
	local bag = { Red = { Count = 10, Value = 100 }, Button = { Count = 4, Value = 20 }, Apple = { Count = 3, Value = 30 } }
	local picked = Sale.Of(bag, nil, "Mushrooms", "Forest", { Red = 3 })
	check("prodají se jen označené kusy", picked.Count == 3 and picked.Value == 30 and #picked.Lines == 1)
	check("víc než hráč má prodat nejde", Sale.Of(bag, nil, "Mushrooms", "Forest", { Red = 99 }).Count == 10)
	check("zamčené se neprodá ani označené", Sale.Of(bag, nil, "Mushrooms", "Forest", { Red = 3 }, { Red = true }).Count == 0 and Sale.Of(bag, nil, "Mushrooms", "Forest", nil, { Red = true }).Count == 4 and Sale.Of(bag, nil, "Mushrooms", "Forest", nil, { Red = true }).Locked == 10)
	local quest = { Kind = "Collect", Target = "Red", Goal = 8, Progress = 0 }
	check("věci na úkol zůstanou", Sale.Of(bag, quest, "Mushrooms", "Forest", { Red = 10 }).Count == 2)
	check("nesmysl od klienta", Sale.Picks(nil) == nil and Sale.Picks({}) == nil and Sale.Picks({ Red = -1 }) == nil and Sale.Picks({ Red = 0 / 0 }) == nil and Sale.Picks({ Red = "5" }) == nil and Sale.Picks({ [1] = 5 }) == nil and Sale.Picks({ Red = math.huge }) == nil and Sale.Picks({ Red = 2.7 }).Red == 2)

	w.env.workspace = setmetatable({ Raycast = function(_, from, way) return way.Y < -1 and { Position = V(from.X, 0, from.Z) } or nil end, GetServerTimeNow = function() return w.clock end, GetAttribute = function() end }, { __index = function() return nil end })
	w.env.RaycastParams = { new = function() return {} end }
	w.services.CollectionService.AddTag = function() end
	local PD, E, Drop = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau"), w.load(S .. "DropService.luau")
	local p = w.join(41)
	local data = PD.Open(p)
	data.Inventory = { Red = { Count = 10, Value = 100 }, Button = { Count = 4, Value = 20 }, Apple = { Count = 3, Value = 30 } }
	E.SetKeep(p, "Button")
	check("zámek se uloží", data.Keep.Button == true and not E.SetKeep(p, "Hack") and not E.SetKeep(p, nil))
	local coins = E.Sell(p, "Mushrooms", "Forest", { Red = 4, Button = 4, Apple = 3 })
	check("server prodá jen to, co smí", coins > 0 and data.Inventory.Red.Count == 6 and data.Inventory.Button.Count == 4 and data.Inventory.Apple.Count == 3)
	check("prodat všechno nechá zamčené být", E.SellAll(p, "Mushrooms", "Forest") > 0 and data.Inventory.Red == nil and data.Inventory.Button.Count == 4)
	check("jen zamčené: vysvětlí proč", E.SellAll(p, "Mushrooms", "Forest") == 0)
	E.SetKeep(p, "Button")
	check("odemčení", data.Keep.Button == nil)

	-- Zahození a sebrání.
	local root = { Position = V(0, 3, 0), CFrame = roblox.CFrame.new(0, 3, 0) }
	p.Character = { FindFirstChild = function(_, name) return name == "HumanoidRootPart" and root or nil end, FindFirstChildOfClass = function() return { Health = 50 } end }
	check("zahodit jde jen to, co hráč má", not Drop.Drop(p, { Golden = 1 }) and not Drop.Drop(p, "x") and not Drop.Drop(p, { Apple = -2 }))
	local done, pile, prompt, inside = nil, nil, nil, nil
	done, pile, inside = Drop.Drop(p, { Apple = 2, Button = 99 })
	check("věci leží na zemi", done and data.Inventory.Apple.Count == 1 and data.Inventory.Button == nil and inside.Button.Count == 4 and pile:GetAttribute("Items") == "Apple,2;Button,4")
	prompt = pile:FindFirstChildOfClass("ProximityPrompt")
	local finder = w.join(42)
	local theirs = PD.Open(finder)
	theirs.Inventory = {}
	guiSignals[prompt].Triggered.Fire(finder)
	check("sebere je kdokoli i s cenou", theirs.Inventory.Apple.Count == 2 and theirs.Inventory.Apple.Value == 20 and theirs.Inventory.Button.Value == 20 and next(inside) == nil)
	guiSignals[prompt].Triggered.Fire(finder)
	check("podruhé už nic", theirs.Inventory.Apple.Count == 2)
	data.Inventory.Apple = { Count = 50, Value = 500 }
	local made = 0
	for _ = 1, 20 do made += Drop.Drop(p, { Apple = 1 }) and 1 or 0 end
	check("hromádek má jeden hráč omezeně", made == Drop.Most and data.Inventory.Apple.Count == 50 - made)
	local Fx = w.load("src/client/Ui/DropFx.luau")
	local list = Fx.Parse("Apple,5;Red,2")
	check("klient pozná, co nakreslit", #list == 2 and list[1].Id == "Apple" and list[2].Count == 2 and #Fx.Parse(nil) == 0 and Fx.Spot(1, 3).Magnitude == 0 and (Fx.Spot(2, 3) - Fx.Spot(3, 3)).Magnitude > 1)

	-- Okno prodeje.
	local w2 = newWorld()
	local gui, sent = roblox.Instance.new("ScreenGui"), {}
	w2.services.Players.LocalPlayer = {}
	w2.env.task.spawn = function() end
	local panel = w2.load("src/client/Ui/SellPanel.luau").Create(gui, function(name, value) sent[name] = value end, function() end)
	local state = { Coins = 5, SellMultiplier = 1, Keep = { Golden = true }, Inventory = { Red = { Count = 10, Value = 100 }, Golden = { Count = 1, Value = 400 }, Apple = { Count = 3, Value = 30 } } }
	panel.Update(state)
	panel.Open({ Kind = "Mushrooms", Zone = "Forest" })
	local body = gui.SellPanel.Body
	check("nabídne jen houby", body.Cards:FindFirstChild("Red") and not body.Cards:FindFirstChild("Apple") and body:FindFirstChild("Leaves") and activated[body.Cards.Golden] == nil)
	check("bez označení se neprodává", activated[body.Marked.SellMarked] == nil)
	activated[body.Cards.Red].Fire()
	activated[body.Marked.Rows.Red.Amount.Less].Fire()
	check("cena označených", body.Marked.Total.Caption.Text == "90")
	activated[body.Marked.SellMarked].Fire()
	check("odejde jen označené", sent.sell.Items.Red == 9 and sent.sell.Kind == "Mushrooms" and sent.sell.Zone == "Forest")
	activated[body.Cards.Golden:FindFirstChild("Keep", true)].Fire()
	check("zámek jde odemknout", sent.keep == "Golden")
	activated[body.Marked.SellAll].Fire()
	check("prodat všechno", sent.sell.Items == nil)
	panel.Open({ Kind = "Goods" })
	check("Shelby chce ovoce", gui.SellPanel.Title.Text == "Shelby" and body.Cards:FindFirstChild("Apple") and not body.Cards:FindFirstChild("Red"))
end

---------------------------------------------------------------- kamínky a žebříčky
do
	local w = newWorld()
	local S, M, V = "src/server/Services/", "src/shared/Modules/", roblox.Vector3.new
	local Stones, Leaders, Materials = w.load(M .. "Stones.luau"), w.load(M .. "Leaders.luau"), w.load(M .. "Materials.luau")
	check("kamínky i větvičky se sbírají rukou", Materials.Nature.SmallStones == "Pebble" and Materials.Nature.Twigs == "Branch" and Materials.List.Branch.Hand and Materials.List.Pebble.Hand and Materials.List.Branch.Hits == 1)
	local function average(flat, height, ground)
		local sum, seed = 0, 7
		local function random() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
		for _ = 1, 200 do sum += select(2, Stones.Throw(V(0, height, 0), V(0, 0, -1), flat, function() return ground or -20 end, -4, random)) end
		return sum / 200
	end
	check("plochý hod skáče, vysoký ne", average(1, 1) > 6 and average(0.7, 1) > 1.5 and average(0.7, 1) < 5 and average(0, 1) == 0)
	check("z útesu a na zemi žabky nejsou", average(1, 30) == 0 and average(1, 1, -2) == 0)
	local pieces, skips = Stones.Throw(V(0, 1, 0), V(0, 0, -1), 1, function() return -20 end, -4, function() return 0.5 end)
	local joined = true
	for index = 2, #pieces do joined = joined and (Stones.At(pieces[index - 1], pieces[index - 1].Time) - pieces[index].From).Magnitude < 1.5 and pieces[index - 1].End == "Skip" end
	check("dráha navazuje a končí ve vodě", joined and #pieces == skips + 1 and pieces[#pieces].End == "Sink")
	check("překážka hod zastaví", select(2, Stones.Throw(V(0, 1, 0), V(0, 0, -1), 1, function() return -20 end, -4, math.random, function(_, b) return b.Z < -10 end)) == 0)
	-- Voda před hráčem: najde ji i kousek stranou, louži a řeku v dálce ne.
	local function pond(x, z) return z < -6 and z > -90 and math.abs(x) < 40 and -12 or 4 end
	local found = Stones.Water(V(0, 3, 0), V(0.3, -0.2, -1), pond, 0)
	check("u vody se nabídne hod", found and found.Way.Z < -0.8 and found.Start <= 8 and found.Length > 70)
	check("zády, z kopce a u louže ne", Stones.Water(V(0, 3, 0), V(0, 0, 1), pond, 0) == nil and Stones.Water(V(0, 40, 0), V(0, 0, -1), pond, 0) == nil and Stones.Water(V(0, 3, 0), V(0, 0, -1), function(_, z) return z < -3 and z > -12 and -12 or 4 end, 0) == nil)
	-- Druhy kamínků: lehký a hladký doletí dál, těžký blíž.
	local function far(id, flat)
		local sum, most = 0, 0
		for _ = 1, 300 do
			local parts = Stones.Throw(V(0, 1, 0), V(0, 0, -1), flat, function() return -20 end, -4, math.random, nil, id)
			local meters = Stones.Meters(V(0, 0, 0), Stones.At(parts[#parts], parts[#parts].Time))
			sum, most = sum + meters, math.max(most, meters)
		end
		return sum / 300, most
	end
	local reach = {}
	for _, id in Stones.Order do
		reach[id] = far(id, 0.8)
		check("kamínek je i věc do batohu: " .. id, Materials.List[id].Pebble ~= nil and #Materials.Create(id):GetChildren() == 2)
	end
	check("lehčí a hladší letí dál", reach.HeavyPebble < reach.Pebble and reach.Pebble < reach.LightPebble and reach.Pebble < reach.FlatPebble and reach.FlatPebble < reach.MoonPebble and reach.GlassPebble < reach.MoonPebble and reach.Pebble < reach.GlassPebble)
	local picks = {}
	for index = 0, 999 do local id = Stones.Pick("Beach", index / 1000) picks[id] = (picks[id] or 0) + 1 end
	check("na pláži je nejvíc skleněných", picks.GlassPebble > 120 and Stones.Pick("Nowhere", 0) == "Pebble" and Stones.Pick(nil, 0.9999) == "MoonPebble")
	check("metry", Stones.Meters(V(0, 0, 0), V(0, 9, -30)) == 10)
	do
		local Show = w.load("src/client/Ui/StoneThrow.luau")
		local marks = Show.Marks(60)
		check("měřítko končí u druhého břehu", #marks == 5 and marks[2][1] == 10 and marks[2][2] and not marks[1][2])
		local scene = { Feet = V(0, 0, 0), Way = V(0, 0, -1), Right = V(1, 0, 0) }
		for _, stage in { "Aim", "Throw", "Fly", "Card" } do
			local from, look, view = Show.Camera(scene, stage, 1, V(0, 1, -20), 60)
			check("kamera se má kam dívat: " .. stage, (from - look).Magnitude > 3 and view > 40 and view < 65)
		end
		check("postoj se na konci uvolní", Show.Pose(2).Weight == 1 and Show.Pose(4, 2.5).Weight == 0)
	end
	check("uprostřed je nejlepší", Stones.Flat(0) == 1 and Stones.Flat(0.95) == 0 and Stones.Flat(0.4) == Stones.Flat(-0.4) and math.abs(Stones.Needle(0) + 1) < 0.001)

	check("týden končí v pondělí v noci", os.date("!%A %H:%M", 1798813417 + Leaders.Left(1798813417)) == "Monday 00:00" and Leaders.Week(1798813417 + Leaders.Left(1798813417)) == Leaders.Week(1798813417) + 1)
	check("místa", Leaders.Place(1) == "1st" and Leaders.Place(2) == "2nd" and Leaders.Place(3) == "3rd" and Leaders.Place(11) == "11th" and Leaders.Place(23) == "23rd")
	local kinds = {}
	for _ = 1, 300 do
		local seen = {}
		local list = Leaders.Roll(1, 20)
		check("první dostane tři různé odměny", #list == 3)
		for _, item in list do
			local key = item.Kind == "Supply" and item.Id or item.Kind
			check("neopakují se a mají jméno", not seen[key] and #Leaders.Name(item) > 3)
			check("výbava je vzácná", item.Kind ~= "Gear" or item.Item.Rarity >= 4)
			seen[key], kinds[key] = true, true
		end
	end
	for _, entry in Leaders.Pool do check("všechno může padnout: " .. entry[1], kinds[entry[1]]) end
	check("jedenáctý nic", #Leaders.Roll(11, 20) == 0 and #Leaders.Roll(10, 20) == 1)

	-- Server: body, zápis, pořadí a odměny po konci týdne.
	local ordered, broken = {}, false
	w.services.DataStoreService.GetOrderedDataStore = function(_, name)
		ordered[name] = ordered[name] or {}
		local store = ordered[name]
		return {
			SetAsync = function(_, key, value) if broken then error("down") end store[key] = value end,
			GetSortedAsync = function(_, _, count)
				if broken then error("down") end
				local list = {}
				for key, value in store do table.insert(list, { key = key, value = value }) end
				table.sort(list, function(a, b) return a.value > b.value end)
				for index = #list, count + 1, -1 do list[index] = nil end
				return { GetCurrentPage = function() return list end }
			end,
		}
	end
	w.services.Players.GetNameFromUserIdAsync = function(_, id) return "Hero" .. id end
	w.clock = 1798813417
	local PD, Board, Jobs = w.load(S .. "PlayerData.luau"), w.load(S .. "LeaderService.luau"), w.load(S .. "JobService.luau")
	local one, two = w.join(51), w.join(52)
	local first, second = PD.Open(one), PD.Open(two)
	first.Level, second.Level = 20, 20
	Jobs.Add(one, "Fishing", 300) Jobs.Add(two, "Fishing", 100) Jobs.Add(two, "Mining", 50)
	Board.Add(two, "Skips", 7) Board.Add(two, "Skips", 4)
	check("žabky: platí nejlepší hod", first.Board.Points.Skips == nil and second.Board.Points.Skips == 7)
	broken = true
	Board.Write()
	broken = false
	Board.Write()
	local week = Leaders.Week(w.clock)
	check("po výpadku se body dopíšou", ordered["Boards1_Fishing_" .. week]["51"] == 300 and ordered["Boards1_Fishing_all"]["51"] == 300 and ordered["Boards1_Skips_" .. week]["52"] == 7)
	ordered["Boards1_Fishing_" .. week]["99"] = 200
	Board.Read("Fishing", week)
	-- Předběhnutí: dvojka přeskočí jedničku i hrdinu 99, zpráva přijde jednou a ukáže, koho nechal za sebou.
	local sent = {}
	w.load(S .. "LeaderService.luau")
	local climb = Board.Notice(two, "Fishing", week, 100, 250)
	check("předběhl jednoho", climb ~= nil and climb.Passed == 1 and climb.First == 1 and #climb.Rows == 3 and climb.Rows[2].UserId == two.UserId and climb.Rows[3].UserId == 99)
	check("hned znovu ne", Board.Notice(two, "Fishing", week, 250, 400) == nil)
	w.clock += 60
	local top = Board.Notice(two, "Fishing", week, 400, 500)
	check("na první místo", top ~= nil and top.First == 1 and top.Rows[1].UserId == two.UserId and top.Passed == 1)
	w.clock += 60
	check("kdo nikoho nepředběhl, nic nedostane", Board.Notice(two, "Fishing", week, 500, 600) == nil and Board.Notice(two, "Skips", 1, 0, 5) == nil)
	check("konfety jen po výhře", not Board.Cheer(two))
	local shown = Board.Show(two, { Id = "Fishing" })
	check("pořadí i s vlastním místem", #shown.Rows == 3 and shown.Rows[1].UserId == 51 and shown.Rows[2].Name == "Hero99" and shown.Place == 3 and shown.Mine == 100)
	check("nesmysly", not Board.Show(two, { Id = "Hack" }) and not Board.Show(two, nil))
	check("během týdne se nic nerozdává", Board.Claim(one) == nil)
	w.clock += Leaders.Left(w.clock) + 30
	check("hned po konci se čeká na ostatní servery", Board.Claim(one) == nil and next(first.Board.Points) == nil)
	w.clock += Leaders.Wait
	broken = true
	check("bez úložiště odměna počká", Board.Claim(one) == nil and first.BoardClaim.Week == week)
	broken = false
	local coins, gems = first.Coins, first.Supplies.Gem or 0
	local won = Board.Claim(one)
	check("první místo v rybaření", #won == 1 and won[1].Id == "Fishing" and won[1].Place == 1 and #won[1].Rewards == 3)
	check("a podruhé už nic", Board.Claim(one) == nil and first.BoardClaim.Week == nil)
	check("konfety jednou", Board.Cheer(one) and not Board.Cheer(one))
	local other = Board.Claim(two)
	check("víc žebříčků najednou", #other == 3)
	Jobs.Add(one, "Fishing", 10)
	check("nový týden začíná od nuly", first.Board.Points.Fishing == 10 and first.Jobs.Fishing == 310)

	-- Hod ze serveru.
	w.env.workspace = { Raycast = function() return nil end, GetServerTimeNow = function() return w.clock end }
	w.env.RaycastParams = { new = function() return {} end }
	local Throw = w.load(S .. "StoneService.luau")
	w.load(M .. "WorldMap.luau").Height = function() return -20 end
	one.Character = { FindFirstChild = function(_, name) return name == "HumanoidRootPart" and { Position = V(0, 0, 0) } or nil end, FindFirstChildOfClass = function() return { Health = 50 } end }
	one.SetAttribute = function() end
	first.Inventory = { Pebble = { Count = 3, Value = 9 } }
	check("nesmyslný hod", not Throw.Throw(one, nil) and not Throw.Throw(one, { Way = V(5, 0, 0), Flat = 1 }) and not Throw.Throw(one, { Way = V(0, 1, 0), Flat = 1 }) and first.Inventory.Pebble.Count == 3)
	check("hod spotřebuje kamínek a zapíše rekord", Throw.Throw(one, { Way = V(0, 0, -1), Flat = 1 }, function() return 0.5 end) and first.Inventory.Pebble.Count == 2 and first.Stats.Skips >= 5 and first.Board.Points.Skips == first.Stats.Skips)
	first.Inventory.HeavyPebble = { Count = 1, Value = 5 }
	w.clock += 5
	check("těžký kamínek ubere ten správný a žabek udělá míň", Throw.Throw(one, { Way = V(0, 0, -1), Flat = 1, Id = "HeavyPebble" }, function() return 0.5 end) and first.Inventory.HeavyPebble == nil and first.Inventory.Pebble.Count == 2)
	w.clock += 5
	check("co nemá, nehodí", not Throw.Throw(one, { Way = V(0, 0, -1), Flat = 1, Id = "MoonPebble" }))
	Throw.Throw(one, { Way = V(0, 0, -1), Flat = 1, Id = "Hack" }, function() return 0.5 end)
	check("dva hody naráz ne", first.Inventory.Pebble.Count == 1 and not Throw.Throw(one, { Way = V(0, 0, -1), Flat = 1 }))

	-- Okno.
	local w2 = newWorld()
	w2.services.Players.LocalPlayer = { UserId = 51 }
	w2.env.task.spawn = function(fn) coroutine.resume(coroutine.create(fn)) end
	w2.env.task.wait = function() coroutine.yield() end
	local gui, asked = roblox.Instance.new("ScreenGui"), nil
	local panel = w2.load("src/client/Ui/LeaderPanel.luau").Create(gui, function(_, query) asked = query return { Id = query.Id, All = query.All, Rows = { { UserId = 51, Name = "Me", Value = 900 }, { UserId = 2, Name = "Nikol", Value = 40 } }, Mine = 900, Place = 1 } end, function() end)
	panel.Open("Fishing")
	local middle = gui.Leaders.Body.Middle
	check("okno ukáže pořadí", asked.Id == "Fishing" and middle.Rows.Row2.Player.Text == "Nikol" and middle.Mine.Place.Text == "You are 1st")
	activated[middle.All].Fire()
	check("celkové pořadí ukazuje level", asked.All == true and gui.Leaders.Body.Middle.Rows.Row1.Value.Text:find("Level") ~= nil)
	panel.Reward({ { Id = "Skips", Place = 2, Rewards = { { Kind = "Coins", Count = 50 } } } })
	check("výhra je vidět", gui.BoardReward.List.WinSkips.Text == "2nd place in stone skipping")
	activated[gui.BoardReward.Great].Fire()
	check("a jde zavřít", gui:FindFirstChild("BoardReward") == nil)
	-- Předběhnutí na tabuli a chytrá lišta.
	local Fx, Focus = w2.load("src/client/Ui/BoardFx.luau"), w2.load("src/client/Ui/Focus.luau")
	local start, finish = Fx.Rows(4, 2, 2, 0), Fx.Rows(4, 2, 2, 5)
	check("na začátku je dole, na konci nahoře", start[2].Y == 198 and start[3].Y == 66 and start[4].Y == 132 and math.abs(finish[2].Y - 66) < 0.5 and math.abs(finish[3].Y - 132) < 0.5 and math.abs(finish[4].Y - 198) < 0.5 and finish[2].Scale == 1)
	local function see(change)
		local base = { Smart = true, Foe = 999, Moving = 5, Still = 0, Awake = -1 }
		for key, value in change do base[key] = value end
		return Focus.Wants(base, true)
	end
	check("při chůzi lišta zmizí", not see({}) and see({ Moving = 0.5 }) and see({ Moving = 0, Still = 2 }))
	check("v boji a po použití je zpátky", see({ Foe = 20 }) and see({ Hurt = true }) and see({ Awake = 2 }) and see({ Pointer = true }) and see({ Window = true }) and see({ Smart = false }))
	check("v hospodě se lišta ukáže jen po čísle", not see({ Calm = true, Picked = -1, Hurt = true, Still = 9 }) and see({ Calm = true, Picked = 2 }) and see({ Calm = true, Picked = -1, Window = true }))
	local hud = roblox.Instance.new("ScreenGui")
	local function put(name, parent) local f = roblox.Instance.new("Frame") f.Name = name f.Parent = parent return f end
	local map, quest, column = put("MiniMap", hud), put("Quest", hud), put("Hud", hud)
	put("Purse", column) put("Bag", column)
	hud.Parent = roblox.Instance.new("Folder")
	local hid = nil
	Focus.Quiet(hud, true, function(on) hid = on end)
	check("v hospodě zůstanou jen mince", hid == true and not hud:FindFirstChild("MiniMap") and not hud:FindFirstChild("Quest") and column:FindFirstChild("Purse") ~= nil and not column:FindFirstChild("Bag"))
	Focus.Quiet(hud, false, function(on) hid = on end)
	check("a venku je všechno zpátky", hid == false and map.Parent == hud and quest.Parent == hud and column:FindFirstChild("Bag") ~= nil)
end

---------------------------------------------------------------- hospoda a farma
do
	local w = newWorld()
	local M, S = "src/shared/Modules/", "src/server/Services/"
	local Tavern, Farm, Day, Interiors, Map = w.load(M .. "Tavern.luau"), w.load(M .. "Farm.luau"), w.load(M .. "DayCycle.luau"), w.load(M .. "Interiors.luau"), w.load(M .. "WorldMap.luau")
	local V = roblox.Vector3.new
	check("otevřeno je přes den", Tavern.IsOpen(12) and Tavern.IsOpen(22.9) and not Tavern.IsOpen(23) and not Tavern.IsOpen(5))
	local left, open = Tavern.Change(0)
	check("odpočet do otevření sedí", open == false and Tavern.IsOpen(Day.Clock(left + 1)) and not Tavern.IsOpen(Day.Clock(left - 3)))
	check("čtrnáct míst k sezení", #Tavern.Seats == 14)
	-- Barnaby dojde všude a neprochází nábytkem.
	local room = Interiors.Rooms.Tavern
	local function walk(from, to)
		local path = Tavern.Path(from, to)
		local far = Tavern.Length(path)
		for along = 0, far, 0.4 do
			local at = Tavern.Along(path, along)
			local onStairs = at.X < -17
			check("cesta je v místnosti", math.abs(at.X) < room.Width / 2 and math.abs(at.Z) < room.Depth / 2)
			check("cesta nevede nábytkem " .. tostring(at), onStairs or not Tavern.Blocked(Tavern.Floor(at.Y), at.X, at.Z) or not Tavern.Blocked(Tavern.Floor(at.Y), at.X + 0.05, at.Z + 0.05))
		end
		local last, _, there = Tavern.Along(path, far + 1)
		check("dojde až tam", there and (last - to).Magnitude < 4)
		return path
	end
	for _, info in Tavern.Tables do
		walk(Tavern.Home, Tavern.Keg)
		walk(Tavern.Keg, info.Serve)
		walk(info.Serve, Tavern.Home)
	end
	check("do postele se jde po schodech", #walk(Tavern.Home, Tavern.BedSide) > 3)
	walk(Tavern.BedSide, V(18, 0, 15))
	walk(Tavern.BedSide, V(8, 10, -8))
	local path = Tavern.Path(Tavern.Home, Tavern.BedSide)
	local read = Tavern.Read(Tavern.Write(path))
	check("cesta přežije zápis do atributu", #read == #path and (read[3] - path[3]).Magnitude < 0.2)
	-- Hluk: plížení ho neprobudí, chůze po chvíli ano, sprint hned.
	local function until_(speed, up)
		local noise, t = 0, 0
		while noise < Tavern.Wakes and t < 60 do
			noise = Tavern.Noise(noise, speed, up, 0.2)
			t += 0.2
		end
		return t
	end
	check("plížení je bezpečné", until_(7.2, false) >= 60 and until_(0, true) >= 60)
	check("chůze a sprint ho vzbudí", until_(16, false) < 9 and until_(16, true) < 5 and until_(24, false) < 3.5)

	-- Farma: Digby má pořád co dělat, neskáče a plodiny rostou jen mezi setím a sklizní.
	local lx, lz = Farm.Stand(0)
	for t = 0.1, Farm.Cycle, 0.1 do
		local x, z, _, work = Farm.Stand(t)
		check("Digby nepřeskakuje " .. t, math.sqrt((x - lx) ^ 2 + (z - lz) ^ 2) < 2.6 and work ~= nil)
		lx, lz = x, z
	end
	check("po zasetí roste", Farm.Grown(1, 0) == 0 and Farm.Grown(1, 30) > 0.16 and select(2, Farm.Grown(1, 30)) == false)
	check("před sklizní je zralo", Farm.Grown(24, 320) == 1 and select(2, Farm.Grown(24, 320)) == true and Farm.Grown(1, 359) == 0)

	-- Město: domy mají kolem sebe místo, kašna je uprostřed a nic tam neroste.
	local all = {}
	for _, list in { Map.Buildings, Map.Houses } do
		for _, house in list do table.insert(all, house) end
	end
	for i, a in all do
		for j = i + 1, #all do
			local b = all[j]
			local pair = a.Model .. " a " .. b.Model
			local gap = math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) - a.Radius - b.Radius
			check("mezera mezi domy: " .. pair, gap > (pair:find("Shrine") and 4 or 10))
		end
		check("v domě neroste houba", Map.GrowingAreaAt(a.X, a.Z) == nil)
	end
	check("kašna přesně uprostřed", Map.Buildings[#Map.Buildings].Model == "Fountain" and Map.Buildings[#Map.Buildings].X == 0 and Map.Buildings[#Map.Buildings].Z == 0)
	for angle = 0, 350, 10 do
		for far = 0, 105, 15 do
			local x, z = Map.Town.X + math.cos(math.rad(angle)) * far, Map.Town.Z + math.sin(math.rad(angle)) * far
			check("ve městě nic neroste", Map.GrowingAreaAt(x, z) == nil)
		end
	end

	-- Služba: objednávka, obsluha, přiťuknutí a noční lupič.
	local PD, E = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau")
	local T = w.load(S .. "TavernService.luau")
	local one, two = w.join(81), w.join(82)
	PD.Open(one) PD.Open(two)
	local data = PD.Get(one)
	w.clock = 0
	repeat w.clock += 5 until Tavern.IsOpen(Day.Clock(w.clock + 60)) and Tavern.IsOpen(Day.Clock(w.clock))
	local base = Interiors.Origin("Tavern")
	local function stand(player, x, y, z)
		local root = { Position = base + V(x, y + 3, z) }
		player.Character = { FindFirstChild = function(_, name) return name == "HumanoidRootPart" and root or nil end, FindFirstChildOfClass = function() return { Health = 100 } end, PivotTo = function(_, at) root.Position = at.Position end }
		return root
	end
	stand(one, 12, 0, 7)
	T.Step(0.2)
	check("přes den stojí za pultem", T.Host.Mood == "Idle" and (T.Where(w.clock) - Tavern.Home).Magnitude < 0.1)
	check("dveře jsou otevřené", T.Door(one) == "Open")
	for index in Tavern.Seats do T.Seats[index] = { Seat = {} } end
	T.Seats[4].Player, T.Seats[5].Player = one, two
	data.Coins = 5
	check("bez peněz se nenalévá", not T.Order(one, "DrinkRoot"))
	data.Coins = 100
	check("objednávka zaplatí", T.Order(one, "DrinkRoot") and data.Coins == 88 and not T.Order(one, "DrinkMilk"))
	PD.Get(two).Coins = 100
	T.Order(two, "DrinkBerry")
	for _ = 1, 260 do w.clock += 0.2 T.Step(0.2) end
	check("Barnaby donesl oběma", T.Seats[4].Drink == "DrinkRoot" and T.Seats[5].Drink == "DrinkBerry")
	check("přiťuknou si", T.Clink(one) and not T.Clink(one) and (one:GetAttribute("Effects") or ""):find("Cheers") ~= nil and (two:GetAttribute("Effects") or ""):find("Cheers") ~= nil)
	for _ = 1, Tavern.Sips do w.clock += 2 T.Sip(one) end
	check("dopito", T.Seats[4].Drink == nil and not T.Sip(one))
	T.Seats[4].Player, T.Seats[5].Player = nil, nil
	repeat w.clock += 1 until not Tavern.IsOpen(Day.Clock(w.clock))
	one.Character, two.Character = nil, nil
	T.Step(0.2)
	for _ = 1, 200 do w.clock += 0.2 T.Step(0.2) end
	check("po zavření jde spát", T.Host.Mood == "Sleep" and T.Spot() == nil and T.Door(one) == nil)
	local root = stand(one, 0, 0, 14)
	data.Hot.Barnaby = { Goblet = 1 }
	data.Inventory.Goblet = { Count = 1, Value = 10 }
	local way = 1
	local caught = false
	for _ = 1, 250 do
		w.clock += 0.2
		if not caught then
			root.Position += V(way * 3.2, 0, 0)
			if math.abs(root.Position.X) > 15 then way = -way end
		end
		T.Step(0.2)
		caught = caught or data.Bans.Barnaby ~= nil
	end
	check("dupání ho probudí, chytí a vezme si věci", caught and data.Inventory.Goblet == nil and data.Hot.Barnaby == nil)
	check("a zase usne", T.Host.Mood ~= "Idle")
	repeat w.clock += 1 until Tavern.IsOpen(Day.Clock(w.clock))
	check("příští den ho nepustí", data.Bans.Barnaby.Until <= w.env.os.time() or T.Door(one) == "No")
end

---------------------------------------------------------------- stavitel světa
do
	local w = newWorld()
	local seed = 1
	local random = {}
	function random:NextNumber(a, b)
		seed = (seed * 16807) % 2147483647
		return (a or 0) + ((b or 1) - (a or 0)) * seed / 2147483647
	end
	function random:NextInteger(a, b)
		return math.floor(self:NextNumber(a, b + 0.999))
	end
	local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame
	local storage, world = Instance.new("Folder"), Instance.new("Folder")
	local function module(path)
		return { Clone = function() return { module = path } end }
	end
	w.env.Random = { new = function(from) seed = from or 1 return random end } -- stejné číslo dá vždy stejný svět
	w.env.Region3 = roblox.Region3
	w.env.print = function() end
	local warned = nil
	w.env.warn = function(text) warned = text end
	w.services.Lighting = Instance.new("Lighting")
	w.services.ChangeHistoryService = { TryBeginRecording = function() return nil end }
	w.services.ServerStorage = setmetatable({ ModelManifest = module("src/tools/ModelManifest.luau"), BuildStamp = module("src/tools/BuildStamp.luau"), WonderBuilder = module("src/tools/WonderBuilder.luau") }, {
		__index = function(_, key)
			if key == "FindFirstChild" then return function(_, name) return storage:FindFirstChild(name) end end
			if key == "GetChildren" then return function() return storage:GetChildren() end end
		end,
	})
	w.modulePaths = { Farm = "src/shared/Modules/Farm.luau", Fountain = "src/shared/Modules/Fountain.luau", HouseData = "src/shared/Modules/HouseData.luau", TraderRoute = "src/shared/Modules/TraderRoute.luau", WorldMap = "src/shared/Modules/WorldMap.luau", FruitModels = "src/shared/Modules/FruitModels.luau", Traders = "src/shared/Modules/Traders.luau", Items = "src/shared/Modules/Items.luau", QuestGivers = "src/shared/Modules/QuestGivers.luau", Spawning = "src/shared/Modules/Spawning.luau", Caves = "src/shared/Modules/Caves.luau", CraftProps = "src/shared/Modules/CraftProps.luau", Cooking = "src/shared/Modules/Cooking.luau", Materials = "src/shared/Modules/Materials.luau", Interiors = "src/shared/Modules/Interiors.luau", Canopy = "src/shared/Modules/Canopy.luau", Places = "src/shared/Modules/Places.luau", Wonders = "src/shared/Modules/Wonders.luau", Pets = "src/shared/Modules/Pets.luau" }
	local replicated, modulesFolder, mapModule = Instance.new("Folder"), Instance.new("Folder"), Instance.new("ModuleScript")
	modulesFolder.Name, mapModule.Name = "Modules", "WorldMap"
	mapModule.Parent, modulesFolder.Parent = modulesFolder, replicated
	local fruitModule = Instance.new("ModuleScript")
	fruitModule.Name = "FruitModels"
	fruitModule.Parent = modulesFolder
	local traderModule = Instance.new("ModuleScript")
	traderModule.Name = "Traders"
	traderModule.Parent = modulesFolder
	local routeModule = Instance.new("ModuleScript")
	routeModule.Name = "TraderRoute"
	routeModule.Parent = modulesFolder
	for _, name in { "Farm", "Items", "QuestGivers", "Spawning", "Interiors", "HouseData", "Caves", "CraftProps", "Cooking", "Materials", "Canopy", "Places", "Wonders", "Pets" } do
		local extra = Instance.new("ModuleScript")
		extra.Name = name
		extra.Parent = modulesFolder
	end
	w.services.ReplicatedStorage = replicated
	local chunks, water, badSize = 0, 0, 0
	local serde = require("@lune/serde")
	w.services.HttpService = { JSONEncode = function(_, data) return serde.encode("json", data) end, JSONDecode = function(_, text) return serde.decode("json", text) end }
	local function digest(list) return serde.hash("sha256", table.concat(list, ";")):sub(1, 10) end
	local stamp = { Terrain = {}, Scenery = "" } -- otisk toho, co stavitel opravdu zapsal
	local filled = 0
	local terrain = {
		Clear = function() end,
		SetMaterialColor = function() end,
		FillBlock = function() filled += 1 end,
		CountCells = function() return 123 end,
		WriteVoxels = function(_, region, _, materials, occupancy)
			chunks += 1
			local corner = region.CFrame.Position - region.Size / 2
			local key = corner.Y > 2800 and "FrostCave" or corner.Y > 1000 and "WebCave" or stamp.Key(corner.X + 1, corner.Z + 1)
			local short, rows = {}, { tostring(region.Size) }
			for ix, plane in materials do
				for iy, row in plane do
					local cells = {}
					for iz, material in row do
						short[material] = short[material] or material.Name
						cells[iz] = short[material] .. math.floor(occupancy[ix][iy][iz] * 250 + 0.5)
					end
					table.insert(rows, table.concat(cells, " "))
				end
			end
			stamp.Terrain[key] = digest(rows)
			local size = region.Size / 4
			if #materials ~= size.X or #materials[1] ~= size.Y or #materials[1][1] ~= size.Z then
				badSize += 1
			end
			for _, plane in materials do
				for _, row in plane do
					for _, material in row do
						if material == roblox.Enum.Material.Water then
							water += 1
						end
					end
				end
			end
		end,
	}
	w.env.workspace = setmetatable({ Terrain = terrain }, {
		__index = function(_, key)
			if key == "FindFirstChild" then return function(_, name) return world:FindFirstChild(name) end end
			if key == "GetChildren" then return function() return world:GetChildren() end end
			if key == "GetAttribute" then return function() return w.region end end
			if key == "SetAttribute" then return function(_, _, value) w.region = value end end
			if key == "Raycast" then
				return function(_, from)
					local height = w.load("src/shared/Modules/WorldMap.luau").Height(from.X, from.Z)
					return { Position = Vector3.new(from.X, height + 0.7, from.Z), Normal = Vector3.new(0, 1, 0) }
				end
			end
		end,
	})
	local Builder = w.load("src/tools/WorldBuilder.luau")
	stamp.Key = Builder.ChunkKey
	local Manifest = w.load("src/tools/ModelManifest.luau")
	local MushroomData = w.load("src/shared/Modules/MushroomData.luau")
	local WorldMap = w.load("src/shared/Modules/WorldMap.luau")

	do -- rozcestníky: žádné dva na jednom místě a nejvýš čtyři šipky
		local signs = Builder.PlanSigns()
		for index, one in signs do
			check("na sloupu je pár šipek", #one.Names >= 1 and #one.Names <= 4)
			for other = index + 1, #signs do check("sloupy se nepřekrývají", (one.X - signs[other].X) ^ 2 + (one.Z - signs[other].Z) ^ 2 > 15 ^ 2) end
		end
		-- Lampa visí na rameni, které míří k cestě.
		for _, lamp in Builder.PlanLamps() do
			local function road(reach) local x, z = lamp.X + math.cos(lamp.Turn) * reach, lamp.Z - math.sin(lamp.Turn) * reach return math.min(WorldMap.Path(x, z), WorldMap.Street(x, z), math.max(0, math.sqrt(x * x + z * z) - 20)) end
			check("lampa svítí na cestu", road(2) < road(-2) + 0.01)
		end
	end
	Builder.Build()
	check("bez modelů se svět nezačne přestavovat", warned ~= nil and chunks == 0)

	-- Import s jiným měřítkem, posunutím a otočením, bez použitelných jmen.
	local frame = CFrame.new(37, 12, -80) * CFrame.Angles(0, math.rad(180), 0)
	local function import(scale)
		local pack = Instance.new("Model")
		local function add(center, size)
			local item = Instance.new("MeshPart")
			item.Name = "####"
			item.Size = size * scale
			item.CFrame = frame * CFrame.new(center * scale)
			item.Parent = pack
		end
		for _, at in { Vector3.new(0, 0, 0), Vector3.new(100, 0, 0), Vector3.new(0, 0, 100) } do
			add(at, Vector3.new(2, 2, 2))
		end
		for _, asset in Manifest do
			for _, info in asset.Parts do
				add(asset.Origin + info.Center, info.Size)
			end
		end
		return pack
	end
	for _, scale in { 1, 0.28, 3.6 } do
		local models, problem = Builder.PrepareModels(import(scale))
		check("import v měřítku " .. scale .. ": " .. tostring(problem), models ~= nil)
		if models then
			local template = models.Oak:GetChildren()[1]
			local info = Manifest.Oak.Parts[1]
			local offset = template:GetAttribute("Offset")
			check("rozměry a poloha sedí", (template.Size - info.Size).Magnitude < 0.05 and (offset.Position - info.Center).Magnitude < 0.05)
			storage:ClearAllChildren()
			models.Parent = storage
		end
	end

	local heights = {}
	for name, asset in Manifest do
		local top = 0
		for _, info in asset.Parts do
			top = math.max(top, info.Center.Y + info.Size.Y / 2)
		end
		heights[name] = top
	end
	local tallestMushroom, shortestTree = 0, math.huge
	for _, mushroom in MushroomData do
		tallestMushroom = math.max(tallestMushroom, 2.4 * mushroom.MaxSize)
	end
	for name, info in Builder.Assets do
		if info.Tree then
			shortestTree = math.min(shortestTree, heights[info.Model or name] * info.Scale[1])
		elseif name:find("Shroom") then
			tallestMushroom = math.max(tallestMushroom, heights[name] * info.Scale[2])
		end
	end
	check("každý strom je vyšší než každá houba", shortestTree > tallestMushroom)
	print(string.format("nejnižší strom %.1f, nejvyšší houba %.1f", shortestTree, tallestMushroom))

	check("ve vesnici je dost domů", #Builder.PlanHouses() >= 7)
	print("domů:", #Builder.PlanHouses())
	for _, house in Builder.PlanHouses() do
		check("dům má vnitřek: " .. house.Model, house.Model == "Stable" or w.load("src/shared/Modules/Interiors.luau").Rooms[house.Model] ~= nil)
	end
	local props = Builder.PlanProps(random)
	local kinds, forest, meshes, regions = {}, 0, 0, {}
	for _, prop in props do
		kinds[prop.Asset] = (kinds[prop.Asset] or 0) + 1
		local info = Builder.Assets[prop.Asset]
		meshes += #Manifest[info.Model or prop.Asset].Parts + (info.Fruit and 26 or 0)
		regions[prop.Biome] = (regions[prop.Biome] or 0) + #Manifest[info.Model or prop.Asset].Parts + (info.Fruit and 26 or 0)
		if prop.Biome == "Forest" then forest += 1 end
	end
	for id, count in regions do
		print("dílů v kraji " .. id .. ": " .. count)
		check("kraj je hustý, ale unesitelný: " .. id, count > 9000 and count < 72000)
	end
	for name in Builder.Assets do
		check("na mapě je " .. name, (kinds[name] or 0) > 0)
	end
	local bushes, hives, tunnels, gates = 0, 0, 0, 0
	for _, prop in props do
		bushes += Builder.Assets[prop.Asset].Fruit and 1 or 0
		hives += prop.Hive and 1 or 0
		if prop.OnPath then
			if prop.Asset == "HollowLogA" then tunnels += 1 else gates += 1 end
			local at = prop.CFrame.Position
			check("brána stojí na cestě", WorldMap.Path(at.X, at.Z) < 2.5 and prop.Biome == "Forest")
		end
		check("malé stromy, velké houby a ruiny jsou pryč", not Builder.Assets[prop.Asset].Tree or prop.Asset:find("^Giant") ~= nil)
	end
	-- Vesnička v korunách a vyhlídky: nic velkého jim neroste do cesty a lana někam vedou.
	local Canopy = w.load("src/shared/Modules/Canopy.luau")
	local blocked = 0
	for _, prop in props do
		local at, info = prop.CFrame.Position, Builder.Assets[prop.Asset]
		if (info.Tree or info.Radius >= 9) and not Canopy.IsFree(at.X, at.Z, 0) and not prop.OnPath then blocked += 1 end
	end
	check("ve vesničce nestojí cizí strom ani skála " .. blocked, blocked == 0)
	for _, list in { Canopy.Trees, Canopy.Lookouts } do
		for index, tree in list do
			check("strom vesničky stojí v lese mimo cestu", WorldMap.ZoneAt(tree.X, tree.Z).Id == "Forest" and WorldMap.Path(tree.X, tree.Z) > 12 and WorldMap.RiverDistance(tree.X, tree.Z) > 14)
			if tree.Vine then
				local x, z = Canopy.VineSpot(tree)
				check("liána vede k plošině a není moc dlouhá", tree.Height - WorldMap.Height(x, z) > 20 and tree.Height - WorldMap.Height(x, z) < 62 and WorldMap.Height(x, z) > WorldMap.WaterLevel + 1)
			end
		end
	end
	for _, pair in Canopy.Bridges do
		local a, b = Canopy.Trees[pair[1]], Canopy.Trees[pair[2]]
		local gap = math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) - a.Deck - b.Deck
		check("po mostě se dá vyjít", gap > 8 and math.abs(a.Height - b.Height) / gap < 0.36)
	end
	check("na mapě jsou keře s ovocem", bushes > 60 and #Builder.FruitSpots(random) >= 8)
	check("úly visí na stromech " .. hives, hives == 56)
	check("cesta vede dutým kmenem i pod kořeny", tunnels >= 1 and gates >= 2)
	print("keřů s ovocem:", bushes, "úlů:", hives, "tunelů:", tunnels, "bran:", gates)

	-- Skutečný povrch je jinde, než říká výpočet, a je nakloněný: květina musí stát na něm.
	local slope = Vector3.new(0.3, 1, -0.2).Unit
	local function fakeGround(x, z)
		return Vector3.new(x, 20 - (x * slope.X + z * slope.Z) / slope.Y, z), slope
	end
	local flower = Builder.Settle({ Asset = "Tulips", Scale = 1.5, CFrame = CFrame.new(5, 3, 7) * CFrame.Angles(0, 1, 0) }, fakeGround)
	check("květina stojí na povrchu", (flower.Position - (fakeGround(5, 7))).Magnitude < 0.01)
	check("květina se naklání se svahem", flower.UpVector:Dot(slope) > 0.999 and flower.RightVector:Cross(flower.UpVector):Dot(-flower.LookVector) > 0.99)
	local tree = Builder.Settle({ Asset = "GiantOakA", Scale = 1, CFrame = CFrame.new(5, 3, 7) }, fakeGround)
	check("strom zůstává svislý", tree.UpVector.Y > 0.999 and tree.Position.Y < (fakeGround(5, 7)).Y)
	local rock = Builder.Settle({ Asset = "RockA", Scale = 1, CFrame = CFrame.new(5, 3, 7) }, fakeGround)
	check("kámen není utopený v zemi", rock.Position.Y > (fakeGround(5, 7)).Y)
	local cabin, foundation = Builder.Settle({ Asset = "Cabin", Scale = 1, CFrame = CFrame.new(5, 3, 7) }, fakeGround)
	check("srub nemá zasypanou podlahu", foundation ~= nil and cabin.Position.Y >= (fakeGround(-4, 14)).Y)
	local lily = Builder.Settle({ Asset = "Lily", Scale = 1, CFrame = CFrame.new(5, -3.6, 7) }, fakeGround)
	check("leknín zůstává na hladině", math.abs(lily.Position.Y + 3.6) < 0.01)

	local floating = 0
	for _, prop in props do
		local at = prop.CFrame.Position
		if Builder.Assets[prop.Asset].Tree and at.Y - 1.2 * prop.Scale > WorldMap.Height(at.X, at.Z) then
			floating += 1
		end
	end
	check("žádný strom nevisí ve vzduchu", floating == 0)
	-- Stavby patří jen do své zóny a stejné nestojí vedle sebe.
	local home = { Cabin = "Canyon", Wagon = "Canyon", Well = "Canyon", Fence = "Canyon", Skull = "Canyon", DryBush = "Canyon", GiantAcacia = "Canyon", GiantPalmA = "Beach", HollowLogA = nil, GiantStar = "Starfall", Hoodoo = "Canyon", Wheat = "Kingdom", IceArch = "Frost", SeaStack = "Beach", ShellPile = "Beach", HayBale = "Kingdom", IceSpikes = "Frost", GlowBloom = "Grove" }
	local strays, onPath, close = 0, 0, 0
	for index, prop in props do
		local at = prop.CFrame.Position
		if home[prop.Asset] and prop.Biome ~= home[prop.Asset] then
			strays += 1
				end
		if WorldMap.Path(at.X, at.Z) < WorldMap.PathClearance and not prop.OnPath then
			onPath += 1
		end
		if prop.Asset == "Cabin" or prop.Asset == "Wagon" then
			check(prop.Asset .. " stojí na rovném místě", math.abs(WorldMap.Height(at.X + 6, at.Z) - WorldMap.Height(at.X - 6, at.Z)) < 6)
			for other = index + 1, #props do
				if props[other].Asset == prop.Asset and (props[other].CFrame.Position - at).Magnitude < 125 then
					close += 1
				end
			end
		end
	end
	check("věci z jedné zóny nejsou v jiné", strays == 0)
	check("na cestě nic nestojí", onPath == 0)
	check("stejné stavby nestojí vedle sebe", close == 0)
	local pathX, pathZ = WorldMap.PathPoint(WorldMap.Paths[1], 120)
	check("houby nerostou na cestě", not WorldMap.IsClear(pathX, pathZ, 2) and WorldMap.IsClear(pathX + 25, pathZ, 2))
	check("srub i vozík na mapě jsou", kinds.Cabin >= 2 and kinds.Wagon >= 1 and kinds.Well == 1)
	check("v lese leží staré kmeny", kinds.HollowLogA >= 6 and kinds.HollowLogB >= 6 and kinds.FallenGiant >= 4 and kinds.OldStump >= 10 and kinds.BrokenTreeA + kinds.BrokenTreeB >= 12)
	check("v krajině jsou skalní úkazy i kamínky", kinds.RockArch >= 5 and kinds.RockTower >= 7 and kinds.BalancedRock >= 8 and kinds.SmallStones > 60 and kinds.BoulderA >= 20)
	check("les je hustý a rostou v něm obři", forest > 2200 and kinds.GiantOakA + kinds.GiantOakB + kinds.GiantBeechA + kinds.GiantBeechB + kinds.GiantKapokA + kinds.GiantFigA + kinds.GiantTwin > 250)
	do
		local open, giants = kinds.GiantOakHollow + kinds.GiantOakCross + kinds.GiantOakStilt, 0
		for kind, number in kinds do giants += Builder.Assets[kind] and Builder.Assets[kind].Tree and kind:sub(1, 5) == "Giant" and number or 0 end
		print("průchozí stromy:", kinds.GiantOakHollow, kinds.GiantOakCross, kinds.GiantOakStilt, "z", giants, "větviček:", kinds.Twigs, "kamínků:", kinds.SmallStones)
		check("průchozích stromů je málo, ale od každého pár", open / giants < 0.05 and kinds.GiantOakHollow >= 3 and kinds.GiantOakCross >= 3 and kinds.GiantOakStilt >= 3)
	end
	check("sekvoje v lese nejsou", kinds.Sequoia == nil)
	check("počet dílů je únosný", meshes < 400000 and kinds.BerryBush >= 12)
	print("kulis:", #props, "z toho v lese:", forest, "dílů:", meshes, "obrů:", kinds.GiantOakA + kinds.GiantOakB + kinds.GiantOakHollow + kinds.GiantBeechA + kinds.GiantBeechB + kinds.GiantSpruceA + kinds.GiantSpruceB, "kmenů:", kinds.Log + kinds.Uprooted, "kořenů:", kinds.Roots, "borůvek:", kinds.BerryBush)

	-- Starší sada modelů nesmí stavbu rozbít v půlce.
	local kept = storage:FindFirstChild("ShroomModels")
	local group = kept.Cabin
	group.Parent, warned = nil, nil
	Builder.Build()
	check("zastaralé modely se poznají předem", warned ~= nil and warned:find("Cabin") ~= nil and warned:find("ShroomPack.glb") ~= nil and chunks == 0)
	-- Malý import jen s chybějícím modelem stačí, ostatní zůstanou z minula.
	local oak = kept.Oak
	local pack = Instance.new("Model")
	pack.Parent = world
	local function add(center, size)
		local item = Instance.new("MeshPart")
		item.Size, item.CFrame, item.Parent = size, CFrame.new(5, 6, 7) * CFrame.new(center), pack
	end
	for _, at in { Vector3.new(0, 0, 0), Vector3.new(100, 0, 0), Vector3.new(0, 0, 100) } do add(at, Vector3.new(2, 2, 2)) end
	for _, info in Manifest.Cabin.Parts do add(Manifest.Cabin.Origin + info.Center, info.Size) end
	local merged = Builder.GetModels()
	check("stačí doimportovat jen nový model", merged == kept and kept:FindFirstChild("Cabin") ~= nil and kept.Oak == oak and pack.Parent == nil)
	-- Modely připravené starší verzí hry nemají otisk, ale znovu importovat se kvůli tomu nemusí.
	for _, item in kept:GetChildren() do item:SetAttribute("Hash", nil) end
	check("dřív připravené modely se uznají", Builder.GetModels() == kept and kept.Oak:GetAttribute("Hash") == Manifest.Oak.Hash)
	kept.Oak:SetAttribute("Hash", "jine")
	check("změněný tvar se pozná", Builder.GetModels() == nil)
	kept.Oak:SetAttribute("Hash", Manifest.Oak.Hash)

	-- Co se přestaví.
	local now, aim = { Cells = 5, Props = 9 }, { Terrain = { A = "1", B = "2", WebCave = "3" }, Scenery = "x" }
	local same = { Terrain = { A = "1", B = "2", WebCave = "3" }, Scenery = "x", Cells = 5, Props = 9, Flattened = { "B" } }
	local function changes(edit)
		local old = table.clone(same)
		for key, value in edit do old[key] = value end
		local result = Builder.Changes(old, aim, now)
		local list = {}
		for key in result.Terrain == "all" and {} or result.Terrain do table.insert(list, key) end
		table.sort(list)
		return result.Terrain == "all" and "all" or table.concat(list, " "), result.Scenery
	end
	local function is(edit, terrainKeys, scenery)
		local a, b = changes(edit)
		return a == terrainKeys and b == scenery
	end
	check("beze změny zůstane terén i les", is({}, "", false))
	check("změněný kus terénu se zapíše sám", is({ Terrain = { A = "0", B = "2", WebCave = "3" } }, "A", false))
	check("změna pod stavbou usadí les znovu", is({ Terrain = { A = "1", B = "0", WebCave = "3" } }, "B", true))
	check("jiný půdorys mapy postaví všechno znovu", Builder.Changes({ Terrain = { A = "1", B = "2", WebCave = "3", Old = "4" }, Scenery = "x", Cells = 5, Props = 9 }, aim, now).Terrain == "all")
	check("nový les vrátí plácky do původního stavu", is({ Scenery = "y" }, "B", true) and is({ Props = 8 }, "B", true))
	check("smazaný nebo upravený terén se postaví celý", is({ Cells = 4 }, "all", true) and Builder.Changes(nil, aim, now).Terrain == "all")
	local before = chunks
	Builder.FillTerrain(terrain, { Forest3_4 = true, Volcano8_8 = true })
	check("zapíšou se jen vybrané kusy", chunks == before + 2 and stamp.Terrain.Forest3_4 ~= nil and stamp.Terrain.Volcano8_8 ~= nil and filled == 2)
	Builder.FillCaves(terrain, { WebCave = true })
	check("i jeskyně zvlášť", chunks == before + 3 and stamp.Terrain.WebCave ~= nil and stamp.Terrain.FrostCave == nil)
	chunks = 0

	local archive = Instance.new("Folder")
	archive.Name = "OldMap"
	archive.Parent = storage
	local source, lastLine = fs.readFile("src/tools/WorldBuilder.luau"), 1
	for before in source:sub(1, (source:find("new.Parent = workspace", 1, true))):gmatch("\n") do
		lastLine += 1
	end
	local note = Instance.new("StringValue")
	note.Name, note.Value, note.Parent = "WorldStamp", "", storage
	local planted, plant = nil, Builder.BuildScenery
	Builder.BuildScenery = function(...)
		local flattened
		planted, flattened = plant(...)
		return planted, flattened
	end
	local _, err = xpcall(Builder.Build, function(message)
		return tostring(message) .. debug.traceback()
	end)
	-- Úplně poslední krok (vložení do workspace) v testu nejde, všechno před ním proběhnout musí.
	check("stavba dojde až na konec: " .. tostring(err), tostring(err):find('WorldBuilder.luau"]:' .. lastLine, 1, true) ~= nil)
	local creatures = replicated:FindFirstChild("Creatures")
	check("předlohy tvorů se připraví", creatures and creatures.Squirrel.PrimaryPart ~= nil and creatures.Acorn.PrimaryPart ~= nil)
	local wrong = 0
	for _, prop in props do
		if prop.Biome == "Frost" and Builder.Assets[prop.Asset].Tree and not prop.Asset:find("Snow") and prop.Asset ~= "GiantFrozen" then
			wrong += 1
		end
	end
	check("ve sněhu rostou jen zasněžené jehličnany", wrong == 0)
	-- Druhé spuštění beze změny: terén ani les se nedotkne, vymění se jen vesnice a okolí.
	local home = Instance.new("Folder")
	home.Name, home.Parent = "World", world
	planted.Parent = home
	local oldPlaces = Instance.new("Folder")
	oldPlaces.Name, oldPlaces.Parent = "Places", home
	local target = w.load("src/tools/BuildStamp.luau")
	note.Value = serde.encode("json", { Terrain = target.Terrain, Scenery = target.Scenery, Cells = 123, Props = #planted:GetChildren(), Flattened = {} })
	local written, trees = chunks, planted:GetChildren()[1]
	Builder.Build()
	check("podruhé se terén ani les nestaví", chunks == written and home.Scenery == planted and trees.Parent == planted and oldPlaces.Parent == nil and #home.Places:GetChildren() > 20)
	check("otisk se uloží", serde.decode("json", note.Value).Scenery == target.Scenery)

	-- Jeden kraj v samostatném place: jen jeho terén, les, lidé a tunely.
	do
		warned = nil
		Builder.Build("Narnia")
		check("neznámý kraj se nestaví", warned ~= nil and warned:find("Narnia") ~= nil and w.region == nil)
		local Places = w.load("src/shared/Modules/Places.luau")
		local part = Builder.StampFor(target, "Frost")
		local keys, bad = 0, 0
		for key, hash in part.Terrain do
			keys += 1
			if hash ~= target.Terrain[key] or not (key == "FrostCave" or key:match("^Frost%d")) then bad += 1 end
		end
		check("otisk kraje má jen jeho terén", keys == 82 and bad == 0 and part.Scenery ~= target.Scenery)
		check("přechod na jeden kraj postaví všechno znovu", Builder.Changes({ Terrain = target.Terrain, Scenery = target.Scenery, Cells = 123, Props = 1 }, part, { Cells = 123, Props = 1 }).Terrain == "all")
		local before = chunks
		Builder.FillTerrain(terrain, nil, "Frost")
		Builder.FillCaves(terrain, nil, "Frost")
		check("zapíše se jen terén kraje", chunks - before == 82)
		chunks = before
		for _, id in { "Frost", "Forest" } do
			w.region = id
			local alien, planned = 0, Builder.PlanProps(w.env.Random.new(7), id)
			for _, prop in planned do
				local at = prop.CFrame.Position
				if prop.Biome ~= id or WorldMap.ZoneAt(at.X, at.Z).Id ~= id then alien += 1 end
			end
			check("les jen v kraji " .. id .. " " .. #planned, #planned > 600 and alien == 0)
			local places = Builder.BuildPlaces(kept, id)
			local outside, tunnels = 0, 0
			for _, item in places:GetChildren() do
				if item.Name:find("^Tunnel") then tunnels += 1 end
				local base = item:IsA("BasePart") and item or item:IsA("Model") and item.PrimaryPart
				local at = base and base.CFrame.Position
				if at and at.Y < 900 and WorldMap.ZoneAt(at.X, at.Z).Id ~= id then outside += 1 end
			end
			check("stavby jen v kraji " .. id, outside == 0 and tunnels == (id == "Frost" and 3 or 4))
			local spawn = places:FindFirstChild("VillageSpawn")
			local x, z = Places.Home()
			check("hráč začíná v kraji " .. id, spawn and math.abs(spawn.CFrame.X - x) < 3 and math.abs(spawn.CFrame.Z - z) < 3)
			check("vesnice je jen v lese " .. id, (places:FindFirstChild("VillageLamp") ~= nil) == (id == "Forest") and (places:FindFirstChild("Canopy") ~= nil) == (id == "Forest") and (#places.Interiors:GetChildren() > 0) == (id == "Forest"))
			places:Destroy()
		end
		w.region = nil
	end

	-- Otisk musí odpovídat tomu, co se opravdu postaví, jinak by Studio změnu přeskočilo.
	local rows = {}
	for _, item in planted:GetDescendants() do
		local row = { item.ClassName, item.Name }
		if item:IsA("BasePart") then
			for _, value in { item.CFrame:GetComponents() } do table.insert(row, string.format("%.2f", value)) end
			for _, value in { item.Size.X, item.Size.Y, item.Size.Z, item.Transparency } do table.insert(row, string.format("%.2f", value)) end
			table.insert(row, item.Color:ToHex() .. item.Material.Name .. tostring(item.CanCollide) .. tostring(item.CastShadow))
		end
		local keys = {}
		for key, value in item:GetAttributes() do table.insert(keys, key .. "=" .. tostring(value)) end
		table.sort(keys)
		table.insert(row, table.concat(keys, ","))
		table.insert(rows, table.concat(row, " "))
	end
	local used = { BeeHive = Manifest.BeeHive.Hash }
	for _, prop in props do
		local name = Builder.Assets[prop.Asset].Model or prop.Asset
		used[name] = Manifest[name].Hash
	end
	local shapes = {}
	for name, hash in used do table.insert(shapes, name .. hash) end
	table.sort(shapes)
	stamp.Scenery = digest({ digest(rows), digest(shapes) })
	local process = require("@lune/process")
	if process.env.STAMP then
		local keys, lines = {}, { "-- Otisk terénu a lesa, podle něj stavitel pozná, co se změnilo. Obnoví ho testy: STAMP=1 lune run tests/run.luau", "return {", "\tScenery = \"" .. stamp.Scenery .. "\",", "\tTerrain = {" }
		for key in stamp.Terrain do table.insert(keys, key) end
		table.sort(keys)
		for _, key in keys do table.insert(lines, "\t\t" .. key .. " = \"" .. stamp.Terrain[key] .. "\",") end
		fs.writeFile("src/tools/BuildStamp.luau", table.concat(lines, "\n") .. "\n\t},\n}\n")
	else
		local saved, wrong, count = w.load("src/tools/BuildStamp.luau"), 0, 0
		for key, hash in stamp.Terrain do count += 1 wrong += saved.Terrain[key] ~= hash and 1 or 0 end
		check("otisk terénu je aktuální (jinak STAMP=1): " .. wrong, wrong == 0 and count == 852)
		check("otisk lesa je aktuální (jinak STAMP=1)", saved.Scenery == stamp.Scenery and #planted:GetChildren() > 9000)
	end
	check("terén se zapíše celý", chunks == 852 and badSize == 0)
	check("v řekách a jezerech je voda", water > 3000)
end

print(passed .. " passed, " .. failed .. " failed")
if failed > 0 then
	error("tests failed")
end
require("@lune/process").exit(0)
