-- Všechno, co mění mince, XP, batoh a vylepšení. Běží jen na serveru.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Auras = require(Modules:WaitForChild("Auras"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Fishing = require(Modules:WaitForChild("Fishing"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Settings = require(Modules:WaitForChild("Settings"))
local Gear = require(Modules:WaitForChild("Gear"))
local Hotbar = require(Modules:WaitForChild("Hotbar"))
local Homes = require(Modules:WaitForChild("Homes"))
local Items = require(Modules:WaitForChild("Items"))
local Pets = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Pets"))
local Backpacks = require(Modules:WaitForChild("Backpacks"))
local Progression = require(Modules:WaitForChild("Progression"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Quests = require(Modules:WaitForChild("Quests"))
local Sale = require(Modules:WaitForChild("Sale"))
local Traders = require(Modules:WaitForChild("Traders"))
local TraderGoods = require(Modules:WaitForChild("TraderGoods"))
local Upgrades = require(Modules:WaitForChild("Upgrades"))
local Variants = require(Modules:WaitForChild("Variants"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local Economy = {}

local POPUP_COOLDOWN = 1.5

local dirty = {}
local listeners = {}
local passes = {}
local lastPopup = {}
local flushed = {}

-- Zavolá se vždy, když se hráči něco změnilo (batoh na zádech).
function Economy.OnFlush(listener)
	table.insert(flushed, listener)
end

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

-- Hráč nemá místo. Kdo ještě nemá batoh, dozví se, kdo mu ho dá.
function Economy.Full(player, advice)
	local data = PlayerData.Get(player)
	if data and Backpacks.For(data) == nil then
		warnPopup(player, "Your pockets are full. Nettie in the town can help you with that")
	else
		warnPopup(player, "Your backpack is full. " .. (advice or "Make some room first"))
	end
end

function Economy.BackpackCount(data)
	local count = 0
	for _, entry in pairs(data.Inventory) do
		count += entry.Count
	end
	return count
end

-- Passy koupené za Robux, id viz Premium.
function Economy.HasPass(player, id)
	return passes[player] ~= nil and passes[player][id] == true
end

function Economy.SetPass(player, id, owned)
	passes[player] = passes[player] or {}
	passes[player][id] = owned or nil
	dirty[player] = true
end

function Economy.HasRarityPass(player)
	return Economy.HasPass(player, "RARITY_BOOST")
end

function Economy.SetRarityPass(player, owned)
	Economy.SetPass(player, "RARITY_BOOST", owned)
end

-- Kdy se který dům otevře a dokdy zůstane otevřený. Co je uvnitř, se klientovi neprozrazuje.
local function houses(data)
	local list = {}
	for id, record in pairs(data.Homes) do
		list[id] = { Open = record.Open, Shut = Homes.ShutUntil(record) }
	end
	return list
end

function Economy.Snapshot(player)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	local quest = data.Quests.Active
	if quest then
		quest.Progress = Quests.Progress(quest, data.Inventory)
	end
	return {
		Coins = data.Coins,
		XP = data.XP,
		XPNeeded = Progression.XPForLevel(data.Level),
		Level = data.Level,
		Inventory = data.Inventory,
		Dex = data.Dex,
		Variants = data.Variants,
		Upgrades = data.Upgrades,
		Count = Economy.BackpackCount(data),
		Stats = { Throw = data.Stats.Throw or 0, Duels = data.Stats.Duels or 0 },
		Capacity = Progression.BackpackSize(data.Upgrades, data),
		SellMultiplier = Progression.SellMultiplier(data.Upgrades, data.Level, data),
		RarityPass = Economy.HasRarityPass(player),
		Passes = passes[player] or {},
		Looks = data.Looks,
		SecondClass = data.SecondClass,
		Quest = data.Quests.Active,
		Owned = data.Owned,
		Slime = data.Slime,
		Fish = data.Fish,
		Settings = data.Settings,
		Gears = data.Gears,
		Worn = data.Worn,
		Supplies = data.Supplies,
		Dust = data.Dust,
		Scrolls = data.Scrolls,
		Outfit = data.Outfit,
		Hand = data.Hand,
		Jobs = data.Jobs,
		Class = data.Class,
		Classes = data.Classes,
		Spells = data.Spells,
		Offer = data.Offer,
		Rolls = data.Rolls,
		Pets = data.Pets,
		PetsOut = data.PetsOut,
		Eggs = data.Eggs,
		Recipes = data.Recipes,
		Shelby = TraderGoods.Show(data.Shelby),
		Stock = data.Stock,
		Homes = houses(data),
		Keys = data.Keys,
		Hot = data.Hot,
		Bans = data.Bans,
		Slots = data.Slots,
		Keep = data.Keep,
		Loot = data.Loot,
		Seen = data.Seen,
		NewPlayer = data.Tutorial == "start" or data.Tutorial == "" and data.Stats.Collected == 0,
	}
end

-- Životy podle výbavy. Kdo byl zdravý, zůstane zdravý i po změně.
function Economy.ApplyHealth(player, data)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local most = Progression.MaxHealth(data.Level, data)
	if humanoid and humanoid.MaxHealth ~= most then
		local share = humanoid.Health / math.max(1, humanoid.MaxHealth)
		humanoid.MaxHealth = most
		humanoid.Health = share * most
	end
end

-- Přidá (nebo záporným číslem vezme) zásoby. Vrací, kolik se jich opravdu změnilo.
function Economy.AddSupply(player, id, count)
	local data = PlayerData.Get(player)
	if not data or not Supplies.List[id] then
		return 0
	end
	local before = Supplies.Count(data, id)
	local after = math.clamp(before + count, 0, Supplies.Max)
	if id == "Slime" then
		data.Slime = after
	else
		data.Supplies[id] = after > 0 and after or nil
	end
	dirty[player] = true
	return after - before
end

-- Promítne změny do leaderboardu, rychlosti postavy a UI.
function Economy.Flush()
	for player in pairs(dirty) do
		dirty[player] = nil
		local data = PlayerData.Get(player)
		if data then
			Hotbar.Settle(data)
			local leaderstats = player:FindFirstChild("leaderstats")
			if leaderstats then
				leaderstats.Coins.Value = data.Coins
				leaderstats.Level.Value = data.Level
			end
			player:SetAttribute("SpeedBonus", Progression.SpeedBonus(data.Upgrades, data))
			player:SetAttribute("JumpBonus", Equipment.Stat(data, "Jump"))
			Economy.ApplyHealth(player, data)
			Remotes.State:FireClient(player, Economy.Snapshot(player))
			for _, listener in ipairs(flushed) do
				listener(player)
			end
		end
	end
end

function Economy.MarkDirty(player)
	dirty[player] = true
end

function Economy.Forget(player)
	dirty[player] = nil
	passes[player] = nil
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
	-- Hvězdný prášek v ohni zvyšuje všechny zkušenosti, ne jen ty za sběr.
	local boost = amount > 0 and Auras.Active(player)
	data.XP += boost and boost.AllXP and math.floor(amount * boost.AllXP + 0.5) or amount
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
-- extra (jen houby): Variant = číslo varianty, Lucky = padla lepší rarita, Share = podíl na poraženém bossovi.
function Economy.Collect(player, mushroomId, value, ignoreCapacity, extra)
	local data = PlayerData.Get(player)
	local mushroom = Items.Get(mushroomId)
	if not data or not mushroom or not Economy.MeetsLevel(player, mushroomId) then
		return false
	end
	if not ignoreCapacity and Economy.BackpackCount(data) >= Progression.BackpackSize(data.Upgrades, data) then
		Economy.Full(player, "Sell your harvest at the stand")
		return false
	end

	-- Některé houby v okolí zvyšují cenu nebo zkušenosti (viz Auras).
	local status = Items.IsMushroom(mushroomId) and Auras.Active(player) or {}
	local tier, variantName = nil, nil
	if extra and Items.IsMushroom(mushroomId) then
		tier, variantName = Variants.Get(mushroomId, extra.Variant)
	end
	local lucky, share = extra and extra.Lucky, extra and extra.Share or 1
	value = math.max(1, math.floor(value * (status.Value or 1) * (lucky and Variants.LuckyValue or 1) * share + 0.5))
	local entry = data.Inventory[mushroomId] or { Count = 0, Value = 0 }
	entry.Count += 1
	entry.Value += value
	data.Inventory[mushroomId] = entry
	data.Stats.Collected += 1

	-- Dex: všechno, co hráč poprvé sebere.
	if not data.Dex[mushroomId] then
		data.Dex[mushroomId] = true
		local coins, xp = Progression.DiscoveryReward(mushroom.RarityLevel, mushroom.Level)
		Economy.AddCoins(player, coins)
		Economy.AddXP(player, xp)
		Remotes.NotifyNewMushroom:FireClient(player, mushroomId, coins, xp)
		if Items.IsMushroom(mushroomId) then
			Economy.Emit(player, "Discover", nil, 1)
		end
	end

	if tier then
		local key = Variants.Key(mushroomId, extra.Variant or 1)
		if not data.Variants[key] then
			data.Variants[key] = true
			if (extra.Variant or 1) > 1 then
				local coins = Progression.DiscoveryReward(mushroom.RarityLevel, mushroom.Level)
				Economy.AddCoins(player, coins)
				Economy.Popup(player, "New variant: " .. variantName .. "! +" .. coins .. " coins", "good")
			end
		end
		if lucky then
			Economy.Popup(player, "Lucky! Your " .. variantName .. " is " .. Variants.Better(mushroomId), "good")
		end
	end

	local xpRange = mushroom.RewardData.XP
	local bonus = (status.XP or 1) * (1 + Equipment.Stat(data, "XP") + Pets.Stat(data, "XP")) * (tier and tier.XP or 1) * (lucky and Variants.LuckyXP or 1) * share
	Economy.AddXP(player, math.max(1, math.floor(math.random(xpRange.Min, xpRange.Max) * bonus + 0.5)))
	Economy.Emit(player, "Collect", mushroomId, 1)
	dirty[player] = true
	return true
end

-- Vezme z batohu kusy jedné věci i s jejich podílem na ceně.
local function take(data, id, count)
	local entry = data.Inventory[id]
	if count >= entry.Count then
		data.Inventory[id] = nil
	else
		entry.Value = math.floor(entry.Value * (entry.Count - count) / entry.Count + 0.5)
		entry.Count -= count
	end
	-- Poctivé kusy odcházejí první, značka zmizí, až když nezbude co značit.
	local over = Homes.Stolen(data.Hot, id) - (data.Inventory[id] and data.Inventory[id].Count or 0)
	if over > 0 then
		Homes.Unmark(data.Hot, id, over)
	end
end

-- Vezme kusy z batohu (na tržiště) a vrátí jejich cenu. hotFirst = nejdřív kradené, druhá hodnota pak je { [čí] = kolik }.
function Economy.Take(player, id, count, hotFirst)
	local data = PlayerData.Get(player)
	local before = data.Inventory[id].Value
	local hot = hotFirst and Homes.Unmark(data.Hot, id, count) or nil
	take(data, id, count)
	dirty[player] = true
	return before - (data.Inventory[id] and data.Inventory[id].Value or 0), hot and next(hot) and hot or nil
end

-- Vloží kusy do batohu bez zkušeností a úkolů (koupené nebo stažené z tržiště). False = nevejdou se.
-- force = vloží je i do plného batohu. hot = { [čí] = kolik z nich je kradených }.
function Economy.Put(player, id, count, value, force, hot)
	local data = PlayerData.Get(player)
	if not data or not force and Economy.BackpackCount(data) + count > Progression.BackpackSize(data.Upgrades, data) then
		return false
	end
	local entry = data.Inventory[id] or { Count = 0, Value = 0 }
	entry.Count += count
	entry.Value += value
	data.Inventory[id] = entry
	for owner, part in pairs(hot or {}) do
		Homes.Mark(data.Hot, owner, id, part)
	end
	dirty[player] = true
	return true
end

-- Odebere jeden kus (hráč ho snědl).
function Economy.TakeOne(player, id)
	local data = PlayerData.Get(player)
	if not data or not data.Inventory[id] then
		return false
	end
	take(data, id, 1)
	dirty[player] = true
	return true
end

-- Dá věc do slotu rychlé lišty, nebo ji z něj uvolní.
function Economy.SetSlot(player, info)
	local data = PlayerData.Get(player)
	if not data or type(info) ~= "table" or not Hotbar.Assign(data.Slots, info.Slot, info.Id, data) then
		return false
	end
	-- Zbraň, která z lišty zmizela, už hráč nedrží.
	if Hotbar.Weapon(data, info.Id) and not data.Worn.Weapon then
		data.Worn.Weapon = info.Id
	elseif data.Worn.Weapon and Equipment.Drawn(data) and not Hotbar.Find(data, data.Worn.Weapon) then
		data.Hand = "Fist"
	end
	dirty[player] = true
	return true
end

-- Zamkne věc, aby se nikdy neprodala, nebo ji zase odemkne.
function Economy.SetKeep(player, id)
	local data = PlayerData.Get(player)
	if not data or type(id) ~= "string" or not Items.Get(id) then
		return false
	end
	data.Keep[id] = not data.Keep[id] or nil
	dirty[player] = true
	return true
end

-- Barkley si vezme, co k úkolu ještě chybí. Vrací počet kusů.
function Economy.Deliver(player)
	local data = PlayerData.Get(player)
	local quest = data and data.Quests.Active
	local count = quest and Quests.Reserved(quest, data.Inventory) or 0
	if count > 0 then
		take(data, quest.Target, count)
		quest.Delivered = (quest.Delivered or 0) + count
		quest.Progress = Quests.Progress(quest, data.Inventory)
		dirty[player] = true
	end
	return count
end

-- Obchodník, který hráče chytil s kradeným, s ním chvíli nemluví. Vrací true, když hráče odmítl.
function Economy.Refused(player, merchant)
	local data = PlayerData.Get(player)
	local left = data and Homes.Banned(data, merchant, os.time()) or 0
	if left <= 0 then
		return false
	end
	warnPopup(player, Homes.Merchants[merchant].Name .. ": Not after what you did. Come back in " .. Homes.Clock(left))
	return true
end

-- Proč kupec nic nekoupil.
local function refusal(data, kind, zoneId, sale)
	if sale.Stolen > 0 then
		return "This one looks stolen. I am not touching it"
	elseif sale.Kept > 0 then
		return "Those are for " .. Quests.GiverOf(data.Quests.Active).Name .. "'s quest"
	elseif sale.Locked > 0 then
		return "Everything here is locked. Unlock it in the list first"
	elseif not next(data.Inventory) then
		return "Your backpack is empty. Go pick something in the forest"
	elseif kind == "Fish" then
		return "Finn only buys fish. Cast a line and bring him some"
	elseif kind == "Goods" then
		return "Shelby only buys fruit, berries and nuts"
	elseif zoneId ~= Traders.Village then
		return Traders.List[zoneId].Name .. " only buys mushrooms from " .. Traders.ZoneName(zoneId)
	end
	return "Mr. Porcini only buys mushrooms. Shelby takes fruit and nuts, Finn takes fish"
end

-- picks = { [id] = kolik kusů }, nil = prodá se všechno, co není zamčené.
-- kind: "Mushrooms" kupuje obchodník zóny zoneId (bez ní Mr. Porcini), "Goods" (ovoce, bobule, žaludy) šnek Shelby.
function Economy.Sell(player, kind, zoneId, picks)
	local data = PlayerData.Get(player)
	if not data or (kind ~= "Mushrooms" and kind ~= "Goods" and kind ~= "Fish") then
		return 0
	end
	zoneId = Traders.List[zoneId] and zoneId or Traders.Village
	local sale = Sale.Of(data.Inventory, data.Quests.Active, kind, zoneId, picks, data.Keep, data.Hot)
	if kind == "Goods" and not picks then
		for _, id in ipairs(Items.StolenOrder) do
			if (data.Hot.Shelby or {})[id] then
				warnPopup(player, "Shelby: Funny. I have exactly the same " .. Items.Get(id).Name:lower() .. " at home")
				break
			end
		end
	end
	if sale.Count == 0 then
		warnPopup(player, refusal(data, kind, zoneId, sale))
		return 0
	end
	local multiplier = Progression.SellMultiplier(data.Upgrades, data.Level, data)
	local coins = math.floor(sale.Value * multiplier + 0.5)
	for _, line in ipairs(sale.Lines) do
		take(data, line.Id, line.Count)
	end
	Economy.AddCoins(player, coins)
	Economy.Emit(player, "Earn", nil, coins)
	local unit = kind == "Mushrooms" and "mushroom" or kind == "Fish" and "fish" or "item"
	Economy.Popup(player, "Sold " .. sale.Count .. " " .. unit .. ((sale.Count == 1 or kind == "Fish") and "" or "s") .. " for " .. coins .. " coins", "good")
	local missed = math.floor(sale.Missed * multiplier + 0.5)
	if missed > 0 then
		Economy.Popup(player, "Traders in the zones would have paid " .. missed .. " more", "info")
	end
	if sale.Kept > 0 then
		Economy.Popup(player, "Kept " .. sale.Kept .. " for " .. Quests.GiverOf(data.Quests.Active).Name .. "'s quest", "info")
	end
	return coins
end

function Economy.SellAll(player, kind, zoneId)
	return Economy.Sell(player, kind, zoneId)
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

-- Nákup výbavy u Nettie. Vzdálenost hlídá GearService.
function Economy.BuyGear(player, id)
	local data = PlayerData.Get(player)
	local item = type(id) == "string" and Gear.Get(id)
	if not data or not item or data.Owned[Gear.Key(id)] then
		return false
	end
	if data.Coins < item.Cost then
		warnPopup(player, "You need " .. (item.Cost - data.Coins) .. " more coins")
		return false
	end
	data.Coins -= item.Cost
	data.Owned[Gear.Key(id)] = true
	dirty[player] = true
	Economy.Popup(player, "Nettie: Fits you perfectly! You'll wear the " .. item.Name:lower() .. " whenever you need it", "good")
	return true
end

-- Uloží jedno nastavení z menu.
function Economy.SetSetting(player, info)
	local data = PlayerData.Get(player)
	local value = type(info) == "table" and Settings.Clean(info.Id, info.Value)
	if not data or type(info) ~= "table" or value == nil then
		return false
	end
	data.Settings[info.Id] = value
	return true
end

-- Tutorial: hráč ho začal, dokončil (jednou dostane odměnu), nebo odmítl.
local TUTORIAL_COINS = 100
function Economy.SetTutorial(player, step)
	local data = PlayerData.Get(player)
	if not data or data.Tutorial == "done" or step ~= "start" and step ~= "done" and step ~= "skip" then
		return false
	end
	if step == "done" then
		if data.Tutorial ~= "start" or data.Stats.Collected == 0 then
			return false
		end
		Economy.AddCoins(player, TUTORIAL_COINS)
		Economy.Popup(player, "Tutorial finished! Here are " .. TUTORIAL_COINS .. " coins to get you started", "good")
	end
	data.Tutorial = step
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

return Economy
