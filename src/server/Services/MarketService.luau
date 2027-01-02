-- Tržiště: nabídky drží data prodávajícího (věci jsou z batohu pryč), takže se po odchodu ze hry neztratí.
-- Obchodují spolu jen hráči, kteří jsou právě na serveru. Platí se mincemi, věcmi, nebo obojím.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Items = require(Modules:WaitForChild("Items"))
local Market = require(Modules:WaitForChild("Market"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local MarketService = {}

local TALK_DISTANCE = 45

local serial = 0

local function spot()
	for _, building in ipairs(WorldMap.Buildings) do
		if building.Model == "Market" then
			return building
		end
	end
end

local function isNear(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local at = spot()
	return root ~= nil and (root.Position.X - at.X) ^ 2 + (root.Position.Z - at.Z) ^ 2 < TALK_DISTANCE ^ 2
end

-- Všechno, co se právě nabízí.
function MarketService.Listings()
	local result = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local data = PlayerData.Get(player)
		for _, offer in ipairs(data and data.Market or {}) do
			offer.At = offer.At or os.time() -- starší nabídky ještě čas neměly
			table.insert(result, { Left = Market.Left(offer, os.time()), Key = offer.Key, Id = offer.Id, Count = offer.Count, Gear = offer.Gear, Price = offer.Price, Want = offer.Want, Seller = player.UserId, Name = player.DisplayName or player.Name })
		end
	end
	return result
end

local function broadcast()
	Remotes.Effect:FireAllClients("Market", MarketService.Listings())
end

local function find(player, key)
	local data = player and PlayerData.Get(player)
	for index, offer in ipairs(data and data.Market or {}) do
		if offer.Key == key then
			return data, index, offer
		end
	end
end

function MarketService.Offer(player, info)
	local data = PlayerData.Get(player)
	if not data or not isNear(player) then
		return false
	end
	local offer = Market.Clean(data.Inventory, data.Gears, info)
	if not offer then
		return false
	end
	if #data.Market >= Market.Slots then
		Economy.Popup(player, "Your stall is full. Take something back first", "warn")
		return false
	end
	if offer.Uid then
		offer.Gear = EquipmentService.Remove(data, offer.Uid)
		offer.Uid = nil
	else
		offer.Value, offer.Hot = Economy.Take(player, offer.Id, offer.Count, true)
	end
	serial += 1
	offer.At = os.time()
	offer.Key = player.UserId .. "-" .. os.time() .. "-" .. serial
	table.insert(data.Market, offer)
	Economy.MarkDirty(player)
	broadcast()
	return true
end

-- Předá nabízenou věc hráči. False = nemá na ni místo. back = prodávající si ji bere zpátky, koupená už kradená není.
local function hand(player, offer, back)
	if offer.Gear then
		return EquipmentService.Give(player, offer.Gear, true) ~= nil
	end
	if not Economy.Put(player, offer.Id, offer.Count, offer.Value, false, back and offer.Hot or nil) then
		Economy.Popup(player, "Your backpack is full. Make some room first", "warn")
		return false
	end
	return true
end

function MarketService.TakeBack(player, key)
	local data, index, offer = find(player, key)
	if not data then
		return false
	elseif Market.Left(offer, os.time()) <= 0 and not isNear(player) then
		Economy.Popup(player, "Come to the market to pick it up", "warn")
		return false
	end
	if not hand(player, offer, true) then
		return false
	end
	table.remove(data.Market, index)
	broadcast()
	return true
end

function MarketService.Purchase(player, info)
	local data = PlayerData.Get(player)
	if not data or type(info) ~= "table" or not isNear(player) then
		return false
	end
	local seller = nil
	for _, other in ipairs(Players:GetPlayers()) do
		if other.UserId == info.Seller then
			seller = other
		end
	end
	local theirs, index, offer = find(seller, info.Key)
	if not theirs or seller == player or Market.Left(offer, os.time()) <= 0 then
		Economy.Popup(player, "Too late, that one is gone", "warn")
		return false
	end
	-- Cena, kterou hráč viděl, musí platit.
	if offer.Price ~= info.Price then
		return false
	elseif data.Coins < offer.Price then
		Economy.Popup(player, "You need " .. (offer.Price - data.Coins) .. " more coins", "warn")
		return false
	end
	local want = offer.Want
	if want then
		local entry = data.Inventory[want.Id]
		if not entry or entry.Count < want.Count then
			Economy.Popup(player, "The seller wants " .. want.Count .. "x " .. Items.Get(want.Id).Name, "warn")
			return false
		end
	end
	-- Nejdřív zaplatí věcmi, aby se kupujícímu uvolnilo místo.
	local traded = want and Economy.Take(player, want.Id, want.Count)
	if not hand(player, offer) then
		if want then
			Economy.Put(player, want.Id, want.Count, traded, true)
		end
		return false
	end
	table.remove(theirs.Market, index)
	data.Coins -= offer.Price
	Economy.MarkDirty(player)
	local name, price = Market.Name(offer), {}
	if offer.Price > 0 then
		local coins = math.max(1, math.floor(offer.Price * (1 - Market.Fee)))
		Economy.AddCoins(seller, coins)
		table.insert(price, coins .. " coins")
	end
	if want then
		-- Prodávající svou výměnu dostane, i kdyby měl zrovna plný batoh.
		Economy.Put(seller, want.Id, want.Count, traded, true)
		table.insert(price, want.Count .. "x " .. Items.Get(want.Id).Name)
	end
	Economy.Popup(player, "You got " .. (offer.Count and offer.Count > 1 and offer.Count .. "x " or "") .. name, "good")
	Economy.Popup(seller, (player.DisplayName or player.Name) .. " bought your " .. name .. " for " .. table.concat(price, " and "), "good")
	broadcast()
	return true
end

-- Hlídá, kdy nabídkám vyprší týden, a dá majiteli vědět (po připojení znovu, dokud si věc nevyzvedne).
local told = setmetatable({}, { __mode = "k" }) -- [player] = { [Key] = true }
function MarketService.Expire()
	local changed = false
	for _, player in ipairs(Players:GetPlayers()) do
		local data, fresh = PlayerData.Get(player), 0
		told[player] = told[player] or {}
		for _, offer in ipairs(data and data.Market or {}) do
			if Market.Left(offer, os.time()) <= 0 and not told[player][offer.Key] then
				told[player][offer.Key] = true
				fresh += 1
			end
		end
		if fresh > 0 then
			changed = true
			Economy.Popup(player, (fresh == 1 and "Nobody bought your offer" or fresh .. " of your offers did not sell") .. ". Pick it up at the market", "info")
		end
	end
	if changed then
		broadcast()
	end
	return changed
end

function MarketService.Run()
	task.spawn(function()
		while true do
			task.wait(20)
			MarketService.Expire()
		end
	end)
	for _, prompt in ipairs(CollectionService:GetTagged("MarketPrompt")) do
		prompt.Triggered:Connect(function(player)
			Remotes.Effect:FireClient(player, "OpenMarket", MarketService.Listings())
		end)
	end
	Players.PlayerRemoving:Connect(function()
		task.defer(broadcast)
	end)
end

return MarketService
