-- Všechno, co mění mince, XP, batoh a vylepšení. Běží jen na serveru.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Auras = require(Modules:WaitForChild("Auras"))
local Gamepasses = require(Modules:WaitForChild("Gamepasses"))
local Items = require(Modules:WaitForChild("Items"))
local Progression = require(Modules:WaitForChild("Progression"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local TraderGoods = require(Modules:WaitForChild("TraderGoods"))
local Upgrades = require(Modules:WaitForChild("Upgrades"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local Economy = {}

local POPUP_COOLDOWN = 1.5

local dirty = {}
local listeners = {}
local rarityPass = {}
local lastPopup = {}

-- Události pro úkoly: "Collect", "Boss", "Enemy", "Discover" a "Earn".
function Economy.OnEvent(listener)
	table.insert(listeners, listener)
end

function Economy.Emit(player, kind, target, amount)
	for _, listener in ipairs(listeners) do
		listener(player, kind, target, amount)
	end
end

function Economy.Popup(player, text, kind)
	Remotes.Popup:FireClient(player, text, kind or "info")
end

-- Hlášky, které by se jinak opakovaly při každém dotyku nebo kliknutí.
local function warnPopup(player, text)
	local now = os.clock()
	if now - (lastPopup[player] or 0) >= POPUP_COOLDOWN then
		lastPopup[player] = now
		Economy.Popup(player, text, "warn")
	end
end

function Economy.BackpackCount(data)
	local count = 0
	for _, entry in pairs(data.Inventory) do
		count += entry.Count
	end
	return count
end

function Economy.HasRarityPass(player)
	return rarityPass[player] == true
end

function Economy.SetRarityPass(player, owned)
	rarityPass[player] = owned
	dirty[player] = true
end

function Economy.CheckGamepasses(player)
	local ok, owned = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, Gamepasses.RARITY_BOOST)
	end)
	if ok and owned and PlayerData.Get(player) then
		Economy.SetRarityPass(player, true)
	end
end

function Economy.Snapshot(player)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	return {
		Coins = data.Coins,
		XP = data.XP,
		XPNeeded = Progression.XPForLevel(data.Level),
		Level = data.Level,
		Inventory = data.Inventory,
		Dex = data.Dex,
		Upgrades = data.Upgrades,
		Count = Economy.BackpackCount(data),
		Capacity = Progression.BackpackSize(data.Upgrades, data.Owned),
		SellMultiplier = Progression.SellMultiplier(data.Upgrades, data.Level),
		RarityPass = Economy.HasRarityPass(player),
		Quest = data.Quests.Active,
		Owned = data.Owned,
		Slime = data.Slime,
	}
end

-- Promítne změny do leaderboardu, rychlosti postavy a UI.
function Economy.Flush()
	for player in pairs(dirty) do
		dirty[player] = nil
		local data = PlayerData.Get(player)
		if data then
			local leaderstats = player:FindFirstChild("leaderstats")
			if leaderstats then
				leaderstats.Coins.Value = data.Coins
				leaderstats.Level.Value = data.Level
			end
			player:SetAttribute("SpeedBonus", Progression.SpeedBonus(data.Upgrades))
			Remotes.State:FireClient(player, Economy.Snapshot(player))
		end
	end
end

function Economy.MarkDirty(player)
	dirty[player] = true
end

function Economy.Forget(player)
	dirty[player] = nil
	rarityPass[player] = nil
	lastPopup[player] = nil
end

function Economy.AddCoins(player, amount)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	data.Coins += amount
	data.Stats.CoinsEarned += amount
	dirty[player] = true
end

function Economy.AddXP(player, amount)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	data.XP += amount
	-- Postup oslaví klient (Ui/Celebrate).
	while data.XP >= Progression.XPForLevel(data.Level) do
		data.XP -= Progression.XPForLevel(data.Level)
		data.Level += 1
	end
	dirty[player] = true
end

-- Smí hráč s touhle houbou něco dělat?
function Economy.MeetsLevel(player, mushroomId)
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	local mushroom = Items.Get(mushroomId)
	if data.Level < mushroom.Level then
		warnPopup(player, "Reach level " .. mushroom.Level .. " to collect the " .. mushroom.Name)
		return false
	end
	return true
end

-- Zóny se odemykají levelem hráče.
function Economy.MeetsZone(player, zone)
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	if data.Level < zone.Level then
		warnPopup(player, zone.Name .. " unlocks at level " .. zone.Level)
		return false
	end
	return true
end

-- Přidá houbu do batohu. Odměny za bosse (ignoreCapacity) se vejdou vždycky.
function Economy.Collect(player, mushroomId, value, ignoreCapacity)
	local data = PlayerData.Get(player)
	local mushroom = Items.Get(mushroomId)
	if not data or not mushroom or not Economy.MeetsLevel(player, mushroomId) then
		return false
	end
	if not ignoreCapacity and Economy.BackpackCount(data) >= Progression.BackpackSize(data.Upgrades, data.Owned) then
		warnPopup(player, "Your backpack is full. Sell your harvest at the stand")
		return false
	end

	-- Některé houby v okolí zvyšují cenu nebo zkušenosti (viz Auras).
	local status = Items.IsMushroom(mushroomId) and Auras.Active(player) or {}
	value = math.floor(value * (status.Value or 1) + 0.5)
	local entry = data.Inventory[mushroomId] or { Count = 0, Value = 0 }
	entry.Count += 1
	entry.Value += value
	data.Inventory[mushroomId] = entry
	data.Stats.Collected += 1

	-- Do ShroomDexu patří jen houby, ne lesní plody a žaludy.
	if Items.IsMushroom(mushroomId) and not data.Dex[mushroomId] then
		data.Dex[mushroomId] = true
		local coins, xp = Progression.DiscoveryReward(mushroom.RarityLevel, mushroom.Level)
		Economy.AddCoins(player, coins)
		Economy.AddXP(player, xp)
		Remotes.NotifyNewMushroom:FireClient(player, mushroomId, coins, xp)
		Economy.Emit(player, "Discover", nil, 1)
	end

	local xpRange = mushroom.RewardData.XP
	Economy.AddXP(player, math.floor(math.random(xpRange.Min, xpRange.Max) * (status.XP or 1) + 0.5))
	Economy.Emit(player, "Collect", mushroomId, 1)
	dirty[player] = true
	return true
end

-- Kdo co vykupuje: "Mushrooms" pan Porcini na stánku, "Goods" (ovoce, bobule, žaludy) šnek Shelby.
local BUYERS = {
	Mushrooms = { Unit = "mushroom", Nothing = "Mr. Porcini only buys mushrooms. Shelby the snail trades fruit and nuts" },
	Goods = { Unit = "item", Nothing = "Shelby only buys fruit, berries and nuts. Take mushrooms to Mr. Porcini" },
}

-- Shelbyho ztracené věci se s ostatními neprodávají, aby je hráč nestřelil omylem.
local function wants(kind, id)
	if kind == "Mushrooms" then
		return Items.IsMushroom(id)
	end
	return not Items.IsMushroom(id) and not Items.Get(id).Lost
end

function Economy.SellAll(player, kind)
	local data = PlayerData.Get(player)
	local buyer = BUYERS[kind]
	if not data or not buyer then
		return 0
	end
	local count, value = 0, 0
	for id, entry in pairs(data.Inventory) do
		if wants(kind, id) then
			count += entry.Count
			value += entry.Value
		end
	end
	if count == 0 then
		warnPopup(player, next(data.Inventory) and buyer.Nothing or "Your backpack is empty. Go pick something in the forest")
		return 0
	end
	local coins = math.floor(value * Progression.SellMultiplier(data.Upgrades, data.Level) + 0.5)
	for id in pairs(table.clone(data.Inventory)) do
		if wants(kind, id) then
			data.Inventory[id] = nil
		end
	end
	Economy.AddCoins(player, coins)
	Economy.Emit(player, "Earn", nil, coins)
	Economy.Popup(player, "Sold " .. count .. " " .. buyer.Unit .. (count == 1 and "" or "s") .. " for " .. coins .. " coins", "good")
	return coins
end

function Economy.Buy(player, upgradeId)
	local data = PlayerData.Get(player)
	if not data or type(upgradeId) ~= "string" or not Upgrades.List[upgradeId] then
		return false
	end
	local level = data.Upgrades[upgradeId] or 0
	local cost = Upgrades.Cost(upgradeId, level)
	if not cost then
		return false
	end
	if data.Coins < cost then
		warnPopup(player, "You need " .. (cost - data.Coins) .. " more coins")
		return false
	end
	data.Coins -= cost
	data.Upgrades[upgradeId] = level + 1
	dirty[player] = true
	return true
end

-- Nákup u šneka Shelbyho. Vzdálenost hlídá TraderService.
function Economy.BuyGood(player, id)
	local data = PlayerData.Get(player)
	local item = type(id) == "string" and TraderGoods.Get(id)
	if not data or not item or not TraderGoods.Status(item, data) then
		return false
	end
	if data.Coins < item.Cost then
		warnPopup(player, "You need " .. (item.Cost - data.Coins) .. " more coins")
		return false
	end
	data.Coins -= item.Cost
	if item.Stack then
		data.Slime += 1
	else
		data.Owned[id] = true
	end
	dirty[player] = true
	return true
end

-- Shelbyho ztracená věc: vrácení vynese dvojnásobek mincí a sklenici slizu, drzý prodej jen její cenu.
function Economy.SettleLost(player, id, giveBack)
	local data = PlayerData.Get(player)
	local item = type(id) == "string" and Items.Goods[id]
	local entry = data and item and item.Lost and data.Inventory[id]
	if not entry then
		return 0
	end
	local value = entry.Value
	data.Inventory[id] = nil
	local coins = math.floor(value * Progression.LostScale(data.Level) * (giveBack and 2 or 1) + 0.5)
	if giveBack then
		data.Slime = math.min(TraderGoods.MaxSlime, data.Slime + entry.Count)
		Economy.Popup(player, "Shelby: " .. item.Thanks, "good")
	else
		Economy.Popup(player, "Shelby: Funny, I used to have one just like that...", "info")
	end
	Economy.AddCoins(player, coins)
	Economy.Emit(player, "Earn", nil, coins)
	return coins
end

local slimeUntil = setmetatable({}, { __mode = "k" })

-- Otevře skleničku slizu: na minutu zrychlí chůzi i běh.
function Economy.UseSlime(player)
	local data = PlayerData.Get(player)
	local now = workspace:GetServerTimeNow()
	if not data or data.Slime <= 0 or (slimeUntil[player] or 0) > now then
		return false
	end
	data.Slime -= 1
	local ending = now + TraderGoods.SlimeSeconds
	slimeUntil[player] = ending
	player:SetAttribute("SlimeUntil", ending)
	player:SetAttribute("SlimeBoost", TraderGoods.SlimeBoost)
	task.delay(TraderGoods.SlimeSeconds, function()
		if slimeUntil[player] == ending then
			player:SetAttribute("SlimeBoost", 0)
		end
	end)
	dirty[player] = true
	return true
end

return Economy
