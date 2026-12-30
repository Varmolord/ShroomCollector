-- Tržiště: nabídky drží data prodávajícího (věci jsou z batohu pryč), takže se po odchodu ze hry neztratí.
-- Kupovat se dá od hráčů, kteří jsou právě na serveru. Kradené zboží se jinde neprodá.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local Market = require(Modules:WaitForChild("Market"))
local Progression = require(Modules:WaitForChild("Progression"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local MarketService = {}

local TALK_DISTANCE = 45
local VISITORS = { "A travelling hedgehog", "A mysterious mole", "A very rich frog", "Somebody in a long coat", "A badger with a list" }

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
			table.insert(result, { Key = offer.Key, Id = offer.Id, Count = offer.Count, Price = offer.Price, Seller = player.UserId, Name = player.DisplayName or player.Name })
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
	local offer = Market.Clean(data.Inventory, info)
	if not offer then
		return false
	end
	if #data.Market >= Market.Slots then
		Economy.Popup(player, "Your stall is full. Take something back first", "warn")
		return false
	end
	offer.Value = Economy.Take(player, offer.Id, offer.Count)
	serial += 1
	offer.Key = player.UserId .. "-" .. os.time() .. "-" .. serial
	table.insert(data.Market, offer)
	Economy.MarkDirty(player)
	broadcast()
	return true
end

function MarketService.TakeBack(player, key)
	local data, index, offer = find(player, key)
	if not data then
		return false
	end
	if not Economy.Put(player, offer.Id, offer.Count, offer.Value) then
		Economy.Popup(player, "Your backpack is full. Make some room first", "warn")
		return false
	end
	table.remove(data.Market, index)
	broadcast()
	return true
end

local function paid(seller, offer)
	local coins = math.max(1, math.floor(offer.Price * (1 - Market.Fee)))
	Economy.AddCoins(seller, coins)
	return coins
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
	if not theirs or seller == player then
		Economy.Popup(player, "Too late, that one is gone", "warn")
		return false
	end
	-- Cena, kterou hráč viděl, musí platit.
	if offer.Price ~= info.Price or data.Coins < offer.Price then
		if data.Coins < offer.Price then
			Economy.Popup(player, "You need " .. (offer.Price - data.Coins) .. " more coins", "warn")
		end
		return false
	end
	if not Economy.Put(player, offer.Id, offer.Count, offer.Value) then
		Economy.Popup(player, "Your backpack is full. Make some room first", "warn")
		return false
	end
	table.remove(theirs.Market, index)
	data.Coins -= offer.Price
	Economy.MarkDirty(player)
	local name = Items.Get(offer.Id).Name
	local coins = paid(seller, offer)
	Economy.Popup(player, "You bought " .. offer.Count .. "x " .. name, "good")
	Economy.Popup(seller, (player.DisplayName or player.Name) .. " bought your " .. name .. " for " .. coins .. " coins", "good")
	broadcast()
	return true
end

-- Kolemjdoucí si vybere jednu nabídku, která není moc drahá. pick = náhoda 0 až 1.
function MarketService.Visit(pick)
	local fair = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local data = PlayerData.Get(player)
		for _, offer in ipairs(data and data.Market or {}) do
			local worth = offer.Value * Progression.SellMultiplier(data.Upgrades, data.Level)
			if offer.Price <= worth * Market.VisitorPays + 1 then
				table.insert(fair, { player, offer })
			end
		end
	end
	local chosen = fair[math.clamp(math.ceil(pick * #fair), 1, math.max(1, #fair))]
	if not chosen then
		return false
	end
	local seller, offer = chosen[1], chosen[2]
	local data, index = find(seller, offer.Key)
	table.remove(data.Market, index)
	local coins = paid(seller, offer)
	Economy.Popup(seller, VISITORS[math.random(#VISITORS)] .. " bought your " .. Items.Get(offer.Id).Name .. " for " .. coins .. " coins", "good")
	broadcast()
	return true
end

function MarketService.Run()
	for _, prompt in ipairs(CollectionService:GetTagged("MarketPrompt")) do
		prompt.Triggered:Connect(function(player)
			Remotes.Effect:FireClient(player, "OpenMarket", MarketService.Listings())
		end)
	end
	Players.PlayerRemoving:Connect(function()
		task.defer(broadcast)
	end)
	while true do
		task.wait(Market.VisitorMin + math.random() * (Market.VisitorMax - Market.VisitorMin))
		MarketService.Visit(math.random())
	end
end

return MarketService
