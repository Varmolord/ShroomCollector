-- Testy logiky mimo Studio: lune run tests/run
local fs = require("@lune/fs")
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
		end,
		Fire = function(...)
			for _, fn in handlers do
				fn(...)
			end
		end,
	}
end

-- Tlačítka a sledování vlastností Lune samo neumí.
local activated = {}
roblox.implementProperty("GuiButton", "Activated", function(button)
	activated[button] = activated[button] or signal()
	return activated[button]
end)
roblox.implementProperty("NumberValue", "Changed", function()
	return signal()
end)

---------------------------------------------------------------- falešné prostředí Robloxu
local function newWorld()
	local world = { sent = {}, storage = {}, clock = 1000, kicked = {}, failStore = false, studio = false }
	local loaded = {}
	local Players = { inGame = {}, list = {} }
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
		},
		MarketplaceService = {
			UserOwnsGamePassAsync = function()
				return world.ownsPass == true
			end,
		},
		CollectionService = { AddTag = function() end },
		SoundService = {},
		UserInputService = { TouchEnabled = false },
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
				return children and children[key]
			end,
		})
	end
	services.ReplicatedStorage = node("src/shared", { Modules = node("src/shared/Modules"), Remotes = remotes })

	local env = {}
	for _, name in { "Instance", "Vector2", "Vector3", "CFrame", "Color3", "UDim", "UDim2", "Enum", "TweenInfo", "BrickColor" } do
		env[name] = roblox[name]
	end
	env.TweenInfo = { new = function() end }
	env.game = {
		GetService = function(_, name)
			return services[name] or error("no service " .. name)
		end,
		BindToClose = function(_, fn)
			world.onClose = fn
		end,
	}
	env.workspace = {}
	local fakeParams = { new = function() return {} end }
	env.RaycastParams, env.OverlapParams = fakeParams, fakeParams
	env.warn = function() end
	env.os = { time = function() return world.clock end, clock = function() return world.clock end }
	env.task = {
		wait = function(seconds)
			world.clock += seconds or 0
			realTask.wait()
			return seconds
		end,
		spawn = realTask.spawn,
		delay = function() end,
	}

	local function load(path)
		if loaded[path] == nil then
			local folder = path:match("(.+)/[^/]+$")
			local moduleEnv = table.clone(env)
			moduleEnv.script = { Parent = node(folder) }
			moduleEnv.require = function(target)
				return load(target.module)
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
		function player:SetAttribute() end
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
	w2.storage.player_8 = { Data = { Coins = 5 }, Lock = { Id = "mrtvy", Time = w2.clock - 500 } }
	local d = w2.join(8)
	local data = PD2.Open(d)
	check("starý zámek vyprší", data ~= nil and data.Coins == 5 and data.Level == 1 and data.Stats.Bosses == 0)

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

---------------------------------------------------------------- ekonomika
do
	local w = newWorld()
	local PD, E = w.load(S .. "PlayerData.luau"), w.load(S .. "Economy.luau")
	local p = w.join(1)
	local data = PD.Open(p)
	check("sběr červené houby", E.Collect(p, "Red", 10) and data.Inventory.Red.Count == 1)
	check("odměna za objev jen jednou", data.Coins == 50 and E.Collect(p, "Red", 10) and data.Coins == 50)
	check("houba nad úroveň se nedá sebrat", not E.Collect(p, "Rainbow", 500))
	for _ = 1, 40 do
		E.Collect(p, "Red", 10)
	end
	check("batoh má limit", data.Inventory.Red.Count == 20)
	local before = data.Coins
	local expected = math.floor(200 * (1 + 0.02 * (data.Level - 1)) + 0.5)
	check("prodej", E.SellAll(p) == expected and data.Coins == before + expected and next(data.Inventory) == nil)
	check("prázdný batoh nic nevydělá", E.SellAll(p) == 0)
	data.Coins = 60
	check("nákup", E.Buy(p, "Click") and data.Coins == 0 and data.Upgrades.Click == 1)
	check("nákup bez peněz", not E.Buy(p, "Click") and data.Upgrades.Click == 1)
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
	check("spawnují se všechny druhy", base.Red and base.Iced and base.Click and base.Rainbow)
	check("štěstí přidá vzácné houby", lucky.Rainbow > base.Rainbow * 1.5 and lucky.Red < base.Red)
	check("gamepass přidá vzácné houby", pass.Rainbow > base.Rainbow)
	check("plný druh se přeskočí", sample({}, false, { Red = 25 }).Red == nil)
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
		-- Od vesnice až k zóně musí jít dojít.
		local previous, steepest = 0, 0
		for distance = 0, zone.Distance - zone.Radius do
			local height = WorldMap.Height(zone.DirX * distance, zone.DirZ * distance)
			steepest = math.max(steepest, math.abs(height - previous))
			previous = height
		end
		check("cesta je schůdná: " .. zone.Id, steepest < 0.8)
	end
	for index, zone in WorldMap.Zones do
		for other = index + 1, #WorldMap.Zones do
			local b = WorldMap.Zones[other]
			local gap = math.sqrt((zone.X - b.X) ^ 2 + (zone.Z - b.Z) ^ 2) - zone.Radius - b.Radius
			check("zóny se nepřekrývají: " .. zone.Id .. " a " .. b.Id, gap > 0)
			-- Cesta do zóny nesmí vést skrz bariéru jiné zóny.
			for distance = 0, b.Distance - b.Radius, 5 do
				local inside = WorldMap.ZoneAt(b.DirX * distance, b.DirZ * distance)
				check("cesta do " .. b.Id .. " nevede skrz zamčenou zónu", inside == nil or inside == b or inside.Level == 1)
			end
		end
	end
	check("v bažině jsou tůně", (function()
		local pools = 0
		for x = -540, -260, 6 do
			for z = 280, 560, 6 do
				if WorldMap.Height(x, z) < WorldMap.WaterLevel - 1 then
					pools += 1
				end
			end
		end
		return pools > 40
	end)())
	check("ve vesnici nic neroste", WorldMap.GrowingAreaAt(10, 10) == nil)
	check("mezi zónami rostou běžné houby", WorldMap.GrowingAreaAt(0, 600) == WorldMap.Wilds)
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
	check("vesnice je rovná", math.abs(WorldMap.Height(0, 0)) < 0.01 and math.abs(WorldMap.Height(40, 30)) < 0.01)
	check("okraj světa uzavírají hory", WorldMap.Height(0, -850) > 50 and WorldMap.Height(850, 0) > 50)

	local winner, coins = Boss.SplitReward({ a = 60, b = 35, c = 5 }, 100, 200)
	check("odměna za bosse podle podílu", winner == "a" and coins.b == 70 and coins.c == nil and coins.a == nil)

	check("sám za 60 s", Gather.Advance(59.75, 1, 5, 0.25) == 60)
	check("ve třech třikrát rychleji", Gather.Advance(0, 3, 5, 1) == 3)
	check("prázdný kruh chladne", Gather.Advance(1, 0, 5, 1) == 0)
	print("vzorek spawnu bez vylepšení:", base.Red, base.Iced, base.Click, base.Rainbow)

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
	local updateHud = Hud.Create(gui, toggle)
	local state = {
		Coins = 1234567, XP = 30, XPNeeded = 100, Level = 3, Count = 20, Capacity = 20, SellMultiplier = 1.2,
		Inventory = { Red = { Count = 19, Value = 200 }, Iced = { Count = 1, Value = 70 } },
		Dex = { Red = true, Iced = true }, Upgrades = { Speed = 12 }, RarityPass = false,
	}
	updateHud(state)
	update(state)
	local window = gui:FindFirstChild("Panel")
	for _, name in { "Bag", "Shop", "Dex", "Map" } do
		toggle(name)
		check("panel " .. name, window.Visible and #window:GetDescendants() > 20)
	end
	toggle("Shop")
	activated[window:FindFirstChild("Click", true)].Fire()
	check("tlačítko nákupu", bought == "Click")
	toggle("Map")
	activated[window:FindFirstChild("Village", true)].Fire()
	check("cestování do vesnice", bought == "Village")
	check("zamčená zóna nemá aktivní tlačítko", activated[window:FindFirstChild("Volcano", true)] == nil)
	toggle("Map")
	check("panel se zavře", not window.Visible)
	state.Inventory, state.RarityPass = {}, true
	update(state)
	toggle("Bag")
	check("formát čísel", Theme.Number(1234567) == "1.2M" and Theme.Number(12500) == "12,500" and Theme.Number(999) == "999")
	w.load("src/client/Ui/Effects.luau").CreatePopups(gui)("Test", "good")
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
	local chunks, water, badSize = 0, 0, 0
	local terrain = roblox.Instance.new("Folder")
	local fakeTerrain = setmetatable({
		Clear = function() end,
		SetMaterialColor = function() end,
		WriteVoxels = function(_, region, _, materials, occupancy)
			chunks += 1
			local size = region.Size / 4
			if #materials ~= size.X or #materials[1] ~= size.Y or #materials[1][1] ~= size.Z or #occupancy ~= size.X then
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
	}, {})
	local world = roblox.Instance.new("Folder")
	local storage = roblox.Instance.new("Folder")
	w.env.Random = { new = function() return random end }
	w.env.Region3 = roblox.Region3
	w.env.print = function() end
	w.services.ServerStorage = storage
	w.services.ChangeHistoryService = {
		TryBeginRecording = function() return nil end,
	}
	w.services.ReplicatedStorage = {
		Modules = { WorldMap = { Clone = function() return { module = "src/shared/Modules/WorldMap.luau" } end } },
		FindFirstChild = function() end,
	}
	local plate = roblox.Instance.new("Part")
	plate.Name = "Baseplate"
	plate.Parent = world
	w.env.workspace = { Terrain = fakeTerrain, FindFirstChild = function(_, name) return world:FindFirstChild(name) end }
	local parented = nil
	local realNew = roblox.Instance.new
	w.env.Instance = { new = function(class)
		local item = realNew(class)
		if class == "Folder" and not parented then
			parented = item
		end
		return item
	end }
	local Builder = w.load("src/tools/WorldBuilder.luau")
	local props = Builder.PlanProps(random)
	local kinds = {}
	for _, prop in props do
		kinds[prop.Kind] = (kinds[prop.Kind] or 0) + 1
	end
	check("počet kulis je rozumný", #props > 500 and #props < 1800)
	check("každá zóna má své kulisy", kinds.SnowPine and kinds.Cactus and kinds.Crystal and kinds.LeafTree and kinds.GiantMushroom and kinds.DeadTree and kinds.CherryTree and kinds.Spire)
	w.env.workspace.Terrain = fakeTerrain
	local ok, err = pcall(Builder.Build)
	-- Složku World nejde v testu vložit do falešného workspace, zbytek stavby proběhnout musí.
	check("stavba světa: " .. tostring(err), ok or tostring(err):find("lune_roblox::instance::Instance") ~= nil)
	check("terén se zapíše celý", chunks == 49 and badSize == 0)
	check("jezírko má vodu", water > 100)
	check("stará mapa se archivuje, nemaže", storage:FindFirstChild("OldMap") and storage.OldMap:FindFirstChild("Baseplate") ~= nil)
	print("kulis:", #props)
end

print(passed .. " passed, " .. failed .. " failed")
if failed > 0 then
	error("tests failed")
end
