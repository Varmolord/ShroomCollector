-- Žebříčky přes všechny servery: body za týden a celkově, a náhodné odměny pro nejlepší, když týden skončí.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Leaders = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Leaders"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local JobService = require(script.Parent:WaitForChild("JobService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local LeaderService = {}

local PREFIX = "Boards1_"
local WRITE_SECONDS, READ_SECONDS = 60, 13 -- jak často se zapisují body a čte další žebříček
local queue = {} -- [klíč žebříčku] = { [id hráče] = hodnota }, co ještě není zapsané
local boards = {} -- [klíč] = { { UserId, Name, Value } } od nejlepšího
local finished = {} -- [klíč skončeného týdne] = { [id hráče] = místo }
local names = {}
local stores = {}

local function keyOf(id, week)
	return id .. "_" .. (week or "all")
end

local function storeOf(key)
	stores[key] = stores[key] or DataStoreService:GetOrderedDataStore(PREFIX .. key)
	return stores[key]
end

-- Body tohohle týdne. Když mezitím začal nový, starý se odloží na vyhodnocení.
function LeaderService.Points(data)
	local week = Leaders.Week(os.time())
	local board = data.Board
	if board.Week ~= week then
		if board.Week > 0 and next(board.Points) then
			data.BoardClaim = { Week = board.Week, Points = board.Points }
		end
		data.Board = { Week = week, Points = {} }
	end
	return data.Board.Points, week
end

local function enqueue(key, player, value)
	queue[key] = queue[key] or {}
	queue[key][player.UserId] = math.floor(value)
end

-- Předběhl hráč někoho v týdenním žebříčku? Body se sbírají, dokud neuplyne CLIMB_SECONDS, pak dostane jednu zprávu se vším.
local CLIMB_SECONDS = 40
local climbs = setmetatable({}, { __mode = "k" }) -- [hráč] = { [žebříček] = { From = body na začátku, Next } }
function LeaderService.Notice(player, id, week, before, now)
	local rows = boards[keyOf(id, week)]
	climbs[player] = climbs[player] or {}
	local climb = climbs[player][id] or { From = before, Next = 0 }
	climbs[player][id] = climb
	if not rows or now <= before or os.clock() < climb.Next then
		return nil
	end
	local others, place, was = {}, 1, 1
	for _, row in ipairs(rows) do
		if row.UserId ~= player.UserId then
			table.insert(others, row)
			place += row.Value >= now and 1 or 0
			was += row.Value >= climb.From and 1 or 0
		end
	end
	if #others == 0 or place >= was or place > Leaders.Rows then
		return nil
	end
	climb.From, climb.Next = now, os.clock() + CLIMB_SECONDS
	-- Na tabuli jsou nejvýš čtyři řádky: kdo je nad hráčem, on a dva až tři, které nechal za sebou.
	local passed = math.min(was - place, 3)
	local first = math.max(1, place - (passed < 3 and 1 or 0))
	local shown = {}
	for index = first, math.min(#others + 1, place + passed) do
		local row = index == place and { UserId = player.UserId, Name = player.Name, Value = math.floor(now) } or others[index < place and index or index - 1]
		table.insert(shown, row)
	end
	local info = { Id = id, Rows = shown, First = first, Passed = passed }
	Remotes.Effect:FireClient(player, "BoardClimb", info)
	return info
end

function LeaderService.Add(player, id, amount)
	local data, board = PlayerData.Get(player), Leaders.Get(id)
	if not data or not board or amount <= 0 then
		return
	end
	local points, week = LeaderService.Points(data)
	local before = points[id] or 0
	points[id] = board.Best and math.max(points[id] or 0, amount) or (points[id] or 0) + amount
	enqueue(keyOf(id, week), player, points[id])
	LeaderService.Notice(player, id, week, before, points[id])
	enqueue(keyOf(id), player, board.Best and (data.Stats.Skips or points[id]) or data.Jobs[id] or 0)
end
JobService.Gained = LeaderService.Add

-- Zapíše čekající body. Co se nepovede, zkusí příště.
function LeaderService.Write()
	local work = queue
	queue = {}
	for key, values in pairs(work) do
		for userId, value in pairs(values) do
			local ok = pcall(function()
				storeOf(key):SetAsync(tostring(userId), value)
			end)
			if not ok then
				queue[key] = queue[key] or {}
				queue[key][userId] = queue[key][userId] or value
			end
		end
	end
end

local function nameOf(userId)
	if not names[userId] then
		for _, player in ipairs(Players:GetPlayers()) do
			if player.UserId == userId then
				names[userId] = player.Name
			end
		end
		if not names[userId] then
			local ok, name = pcall(function()
				return Players:GetNameFromUserIdAsync(userId)
			end)
			names[userId] = ok and name or nil
		end
	end
	return names[userId] or "Somebody"
end

local function read(key, count)
	local ok, page = pcall(function()
		return storeOf(key):GetSortedAsync(false, count):GetCurrentPage()
	end)
	return ok and page or nil
end

-- Přečte jeden žebříček do paměti.
function LeaderService.Read(id, week)
	local key = keyOf(id, week)
	local page = read(key, Leaders.Rows)
	if page then
		local rows = {}
		for index, entry in ipairs(page) do
			local userId = tonumber(entry.key)
			rows[index] = { UserId = userId, Name = nameOf(userId), Value = entry.value }
		end
		boards[key] = rows
	end
	return page ~= nil
end

-- Co ukáže okno. info = { Id, All }. Vlastní body jsou čerstvé, ostatní nanejvýš pár minut staré.
function LeaderService.Show(player, info)
	local data = PlayerData.Get(player)
	local board = type(info) == "table" and type(info.Id) == "string" and Leaders.Get(info.Id)
	if not data or not board then
		return false
	end
	local points, week = LeaderService.Points(data)
	local mine = info.All and (board.Best and data.Stats.Skips or data.Jobs[board.Id]) or not info.All and points[board.Id] or 0
	local rows = {}
	for _, row in ipairs(boards[keyOf(board.Id, not info.All and week or nil)] or {}) do
		if row.UserId ~= player.UserId then
			table.insert(rows, row)
		end
	end
	if mine > 0 then
		table.insert(rows, { UserId = player.UserId, Name = player.Name, Value = math.floor(mine) })
	end
	table.sort(rows, function(a, b)
		if a.Value ~= b.Value then
			return a.Value > b.Value
		end
		return a.UserId < b.UserId
	end)
	local place = nil
	for index, row in ipairs(rows) do
		place = row.UserId == player.UserId and index or place
	end
	local listed = place ~= nil and place <= Leaders.Rows
	for index = #rows, Leaders.Rows + 1, -1 do
		table.remove(rows, index)
	end
	return { Id = board.Id, All = info.All == true, Rows = rows, Mine = math.floor(mine), Place = listed and place or nil, Left = Leaders.Left(os.time()) }
end

---------------------------------------------------------------- odměny
-- Kdo vyhrál, smí jednou spustit konfety, které uvidí všichni kolem.
local cheers = setmetatable({}, { __mode = "k" })
function LeaderService.Cheer(player)
	if not cheers[player] then
		return false
	end
	cheers[player] = nil
	Remotes.Effect:FireAllClients("Confetti", { By = player })
	return true
end

local function give(player, data, reward)
	if reward.Kind == "Gear" and EquipmentService.Give(player, reward.Item, true) then
		return reward
	elseif reward.Kind == "Egg" and PetService.GiveEgg(player, PetService.EggFor(player)) then
		return reward
	elseif reward.Kind == "Supply" then
		Economy.AddSupply(player, reward.Id, reward.Count)
		return reward
	end
	-- Na výbavu nebo vejce už není místo: dostane mince.
	local coins = reward.Kind == "Coins" and reward.Count or 200 + data.Level * 80
	Economy.AddCoins(player, coins)
	return { Kind = "Coins", Count = coins }
end

-- Místa prvních deseti ve skončeném týdnu, nebo nil, když to teď nejde zjistit.
local function winners(id, week)
	local key = keyOf(id, week)
	if not finished[key] then
		local page = read(key, 10)
		if not page then
			return nil
		end
		finished[key] = {}
		for place, entry in ipairs(page) do
			finished[key][tonumber(entry.key)] = place
		end
	end
	return finished[key]
end

-- Vyhodnotí hráči minulý týden. Vrací seznam výher, nebo nil, když se má čekat.
function LeaderService.Claim(player, random)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	local _, week = LeaderService.Points(data)
	local claim = data.BoardClaim
	if not claim or not claim.Week or week == claim.Week + 1 and 7 * 86400 - Leaders.Left(os.time()) < Leaders.Wait then
		return nil
	end
	local won = {}
	for _, board in ipairs(Leaders.List) do
		if (claim.Points[board.Id] or 0) > 0 then
			local places = winners(board.Id, claim.Week)
			if not places then
				return nil -- úložiště neodpovídá, zkusí se to za chvíli
			end
			if places[player.UserId] then
				table.insert(won, { Id = board.Id, Place = places[player.UserId] })
			end
		end
	end
	if PlayerData.Get(player) ~= data or data.BoardClaim ~= claim then
		return nil
	end
	data.BoardClaim = {}
	for _, win in ipairs(won) do
		win.Rewards = {}
		for _, reward in ipairs(Leaders.Roll(win.Place, data.Level, random)) do
			table.insert(win.Rewards, give(player, data, reward))
		end
	end
	Economy.MarkDirty(player)
	if #won > 0 then
		cheers[player] = true
		Remotes.Effect:FireClient(player, "BoardReward", won)
	end
	return won
end

function LeaderService.Run()
	task.spawn(function()
		while true do
			task.wait(WRITE_SECONDS)
			LeaderService.Write()
			for _, player in ipairs(Players:GetPlayers()) do
				task.spawn(LeaderService.Claim, player)
			end
		end
	end)
	game:BindToClose(LeaderService.Write)
	task.wait(8)
	-- Žebříčky se čtou postupně dokola, ať se nevyčerpá limit úložiště. Týdenní dvakrát častěji než celkové.
	local turn = 0
	while true do
		turn += 1
		for index, board in ipairs(Leaders.List) do
			LeaderService.Read(board.Id, Leaders.Week(os.time()))
			if index % 2 == turn % 2 then
				task.wait(READ_SECONDS)
				LeaderService.Read(board.Id, nil)
			end
			task.wait(READ_SECONDS)
		end
	end
end

return LeaderService
