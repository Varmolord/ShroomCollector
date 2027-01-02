-- Výměny mezi hráči: výzva, dvě nabídky, potvrzení obou a předání najednou. Pravidla jsou v Modules/Trades.
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Progression = require(Modules:WaitForChild("Progression"))
local Trades = require(Modules:WaitForChild("Trades"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local TradeService = {}

local asked = {} -- [oslovený] = { From, Ends }
local lastAsk = setmetatable({}, { __mode = "k" })
local trades = {} -- [hráč] = výměna { Players = { a, b }, Offers = { [hráč] = nabídka }, Yes = { [hráč] = true }, Changed = kdy }
local policies = setmetatable({}, { __mode = "k" }) -- [hráč] = smí vyměňovat věci koupené za Robux

local function find(userId)
	return type(userId) == "number" and Players:GetPlayerByUserId(userId) or nil
end

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart") or nil
end

-- V některých zemích Roblox výměnu placených věcí zakazuje. Když se to nepodaří zjistit, radši ne.
function TradeService.MayTradePaid(player)
	if policies[player] == nil then
		local ok, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if not ok then
			return false -- příště se zeptá znovu
		end
		policies[player] = type(policy) == "table" and policy.IsPaidItemTradingAllowed == true
	end
	return policies[player]
end

local function other(trade, player)
	return trade.Players[1] == player and trade.Players[2] or trade.Players[1]
end

-- Oběma pošle, jak výměna vypadá.
local function tell(trade)
	for _, player in ipairs(trade.Players) do
		local partner = other(trade, player)
		Remotes.Effect:FireClient(player, "Trade", {
			Open = true,
			UserId = partner.UserId,
			Name = partner.DisplayName,
			Paid = trade.Paid,
			Wait = math.max(0, trade.Changed + Trades.Think - os.clock()),
			Mine = { Coins = trade.Offers[player].Coins, List = Trades.Show(PlayerData.Get(player), trade.Offers[player]), Yes = trade.Yes[player] == true },
			Theirs = { Coins = trade.Offers[partner].Coins, List = Trades.Show(PlayerData.Get(partner), trade.Offers[partner]), Yes = trade.Yes[partner] == true },
		})
	end
end

function TradeService.Of(player)
	return trades[player]
end

local function close(trade, text, kind)
	for _, player in ipairs(trade.Players) do
		trades[player] = nil
		player:SetAttribute("Trading", nil)
		Remotes.Effect:FireClient(player, "Trade", { Open = false })
		if text and PlayerData.Get(player) then
			Economy.Popup(player, text, kind or "info")
		end
	end
end

-- Proč ti dva teď nemůžou měnit, nebo nil.
function TradeService.Problem(player, partner)
	local mine, theirs = rootOf(player), rootOf(partner)
	if player == partner or not PlayerData.Get(player) or not PlayerData.Get(partner) or not mine or not theirs then
		return "You can't trade with this player right now"
	elseif (mine.Position - theirs.Position).Magnitude > Trades.Reach * 1.6 then
		return "Come closer first"
	elseif trades[player] or trades[partner] then
		return "There is already a trade going on"
	end
	for _, one in ipairs({ player, partner }) do
		if one:GetAttribute("Duel") or one:GetAttribute("Sleeping") or one:GetAttribute("Bubble") or CombatService.InFight(one, 4) then
			return (one == player and "You are" or partner.DisplayName .. " is") .. " busy right now"
		end
	end
	return nil
end

function TradeService.Ask(player, userId)
	local partner, now = find(userId), os.clock()
	if not partner then
		return false
	end
	local problem = TradeService.Problem(player, partner)
	lastAsk[player] = lastAsk[player] or setmetatable({}, { __mode = "k" })
	if not problem and now - (lastAsk[player][partner] or -math.huge) < Trades.Again then
		problem = "You just asked. Give them a moment"
	elseif not problem and asked[partner] and now < asked[partner].Ends then
		problem = partner.DisplayName .. " is thinking about another trade"
	end
	if problem then
		Economy.Popup(player, problem, "warn")
		return false
	end
	lastAsk[player][partner] = now
	asked[partner] = { From = player, Ends = now + Trades.Answer }
	Remotes.Effect:FireClient(partner, "Ask", { Kind = "Trade", UserId = player.UserId, Title = player.DisplayName .. " wants to trade", Text = "Nothing changes hands until you both agree", Seconds = Trades.Answer })
	Economy.Popup(player, "You asked " .. partner.DisplayName .. " to trade", "info")
	return true
end

function TradeService.Answer(player, yes)
	local ask = asked[player]
	asked[player] = nil
	if not ask or os.clock() > ask.Ends + 1 or not ask.From:IsDescendantOf(Players) then
		return false
	end
	if yes ~= true then
		Economy.Popup(ask.From, player.DisplayName .. " does not want to trade now", "info")
		return false
	end
	local problem = TradeService.Problem(ask.From, player)
	if problem then
		Economy.Popup(player, problem, "warn")
		return false
	end
	local trade = {
		Players = { ask.From, player },
		Offers = { [ask.From] = Trades.Empty(), [player] = Trades.Empty() },
		Yes = {}, Changed = os.clock(),
		Paid = TradeService.MayTradePaid(ask.From) and TradeService.MayTradePaid(player),
	}
	if trades[ask.From] or trades[player] then
		return false -- mezitím začala jiná
	end
	for _, one in ipairs(trade.Players) do
		trades[one] = trade
		one:SetAttribute("Trading", true)
	end
	tell(trade)
	return true
end

-- Hráč změnil svou nabídku. Obě potvrzení tím padají.
function TradeService.Set(player, wish)
	local trade = trades[player]
	if not trade then
		return false
	end
	local offer = Trades.Clean(PlayerData.Get(player), wish, trade.Paid)
	if not Trades.Same(offer, trade.Offers[player]) then
		trade.Offers[player] = offer
		trade.Yes, trade.Changed = {}, os.clock()
	end
	tell(trade)
	return true
end

local function roomOf(player, data)
	local gears = 0
	for _ in pairs(data.Gears) do
		gears += 1
	end
	return { Bag = Progression.BackpackSize(data.Upgrades, data) - Economy.BackpackCount(data), Gear = EquipmentService.Room(player) - gears }
end

-- Vezme hráči všechno z nabídky a vrátí to jako balík.
local function collect(player, data, offer)
	local pack = { Coins = offer.Coins, Items = {}, Gears = {}, Pets = {} }
	data.Coins -= offer.Coins
	for id, count in pairs(offer.Items) do
		local value, hot = Economy.Take(player, id, count, true)
		table.insert(pack.Items, { Id = id, Count = count, Value = value, Hot = hot })
	end
	for uid in pairs(offer.Gears) do
		table.insert(pack.Gears, EquipmentService.Remove(data, uid))
	end
	for uid in pairs(offer.Pets) do
		table.insert(pack.Pets, data.Pets[uid])
		data.Pets[uid] = nil
		local place = table.find(data.PetsOut, uid)
		if place then
			table.remove(data.PetsOut, place)
		end
	end
	return pack
end

local function deliver(player, data, pack)
	data.Coins += pack.Coins
	for _, item in ipairs(pack.Items) do
		Economy.Put(player, item.Id, item.Count, item.Value, true, item.Hot)
	end
	for _, item in ipairs(pack.Gears) do
		EquipmentService.Give(player, item, true)
	end
	for _, pet in ipairs(pack.Pets) do
		PetService.Add(player, pet, true)
	end
	Economy.MarkDirty(player)
end

local function finish(trade)
	local a, b = trade.Players[1], trade.Players[2]
	local dataA, dataB = PlayerData.Get(a), PlayerData.Get(b)
	-- Mezi potvrzeními mohl někdo něco prodat nebo utratit. Pak se nic nepředá.
	for _, one in ipairs({ { a, dataA }, { b, dataB } }) do
		if not one[2] or not Trades.Same(Trades.Clean(one[2], trade.Offers[one[1]], trade.Paid), trade.Offers[one[1]]) then
			close(trade, "The offer is not valid anymore. Nothing was traded", "warn")
			return false
		end
	end
	for _, one in ipairs({ { a, dataA, b }, { b, dataB, a } }) do
		local problem = Trades.Problem(one[2], trade.Offers[one[1]], trade.Offers[one[3]], roomOf(one[1], one[2]))
		if problem then
			trade.Yes, trade.Changed = {}, os.clock()
			for _, player in ipairs(trade.Players) do
				Economy.Popup(player, (player == one[1] and "You do" or one[1].DisplayName .. " does") .. " not have enough room for this (" .. problem .. ")", "warn")
			end
			tell(trade)
			return false
		end
	end
	local fromA, fromB = collect(a, dataA, trade.Offers[a]), collect(b, dataB, trade.Offers[b])
	deliver(a, dataA, fromB)
	deliver(b, dataB, fromA)
	close(trade, "The trade is done!", "good")
	-- Obě strany se uloží hned, aby pád serveru nenechal věc u obou nebo u nikoho.
	task.spawn(PlayerData.Save, a)
	task.spawn(PlayerData.Save, b)
	return true
end

function TradeService.Accept(player)
	local trade = trades[player]
	if not trade or os.clock() < trade.Changed + Trades.Think - 0.2 then
		return false
	elseif Trades.IsEmpty(trade.Offers[trade.Players[1]]) and Trades.IsEmpty(trade.Offers[trade.Players[2]]) then
		return false
	end
	trade.Yes[player] = not trade.Yes[player] or nil
	if trade.Yes[trade.Players[1]] and trade.Yes[trade.Players[2]] then
		return finish(trade)
	end
	tell(trade)
	return true
end

function TradeService.Cancel(player)
	local trade = trades[player]
	if not trade then
		return false
	end
	close(trade, (player.DisplayName or player.Name) .. " ended the trade", "info")
	return true
end

-- info = { Do = Ask, Set, Accept nebo Cancel, Id, Offer }.
function TradeService.Do(player, info)
	if type(info) ~= "table" then
		return false
	elseif info.Do == "Ask" then
		return TradeService.Ask(player, info.Id)
	elseif info.Do == "Set" then
		return TradeService.Set(player, info.Offer)
	elseif info.Do == "Accept" then
		return TradeService.Accept(player)
	elseif info.Do == "Cancel" then
		return TradeService.Cancel(player)
	end
	return false
end

-- Kdo odejde moc daleko nebo umře, s tím výměna končí.
function TradeService.Check()
	for player, trade in pairs(table.clone(trades)) do
		if trades[player] == trade then
			local mine, theirs = rootOf(player), rootOf(other(trade, player))
			if not mine or not theirs or (mine.Position - theirs.Position).Magnitude > Trades.Leave then
				close(trade, "You are too far from each other. The trade is over", "info")
			end
		end
	end
end

function TradeService.Leave(player)
	asked[player] = nil
	local trade = trades[player]
	if trade then
		close(trade, (player.DisplayName or player.Name) .. " left. Nothing was traded", "info")
	end
end

function TradeService.Run()
	while true do
		task.wait(1)
		TradeService.Check()
	end
end

return TradeService
