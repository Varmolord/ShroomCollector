-- Spouští server hry: data hráčů, výkup a komunikaci s klientem.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Equipment = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Equipment"))
local Pets = require(ReplicatedStorage.Modules:WaitForChild("Pets"))
local Sale = require(ReplicatedStorage.Modules:WaitForChild("Sale"))
local Services = script.Parent:WaitForChild("Services")
local AuraService = require(Services:WaitForChild("AuraService"))
local BackpackService = require(Services:WaitForChild("BackpackService"))
local Economy = require(Services:WaitForChild("Economy"))
local HiveService = require(Services:WaitForChild("HiveService"))
local SlimeService = require(Services:WaitForChild("SlimeService"))
local BubbleTrap = require(Services:WaitForChild("BubbleTrap"))
local FoodService = require(Services:WaitForChild("FoodService"))
local CaveService = require(Services:WaitForChild("CaveService"))
local ChestService = require(Services:WaitForChild("ChestService"))
local CombatService = require(Services:WaitForChild("CombatService"))
local ClassService = require(Services:WaitForChild("ClassService"))
local CraftService = require(Services:WaitForChild("CraftService"))
local GatherService = require(Services:WaitForChild("GatherService"))
local DeathService = require(Services:WaitForChild("DeathService"))
local DuelService = require(Services:WaitForChild("DuelService"))
local DropService = require(Services:WaitForChild("DropService"))
local EquipmentService = require(Services:WaitForChild("EquipmentService"))
local FishingService = require(Services:WaitForChild("FishingService"))
local DiscoveryService = require(Services:WaitForChild("DiscoveryService"))
local EnemyService = require(Services:WaitForChild("EnemyService"))
local ForageService = require(Services:WaitForChild("ForageService"))
local GearService = require(Services:WaitForChild("GearService"))
local HouseService = require(Services:WaitForChild("HouseService"))
local LeaderService = require(Services:WaitForChild("LeaderService"))
local BurglaryService = require(Services:WaitForChild("BurglaryService"))
local WaresService = require(Services:WaitForChild("WaresService"))
local FarmService = require(Services:WaitForChild("FarmService"))
local TavernService = require(Services:WaitForChild("TavernService"))
local FountainService = require(Services:WaitForChild("FountainService"))
local LootService = require(Services:WaitForChild("LootService"))
local StoneService = require(Services:WaitForChild("StoneService"))
local ToolService = require(Services:WaitForChild("ToolService"))
local MarketService = require(Services:WaitForChild("MarketService"))
local MushroomSpawner = require(Services:WaitForChild("MushroomSpawner"))
local PartyService = require(Services:WaitForChild("PartyService"))
local PetService = require(Services:WaitForChild("PetService"))
local RideService = require(Services:WaitForChild("RideService"))
local PremiumService = require(Services:WaitForChild("PremiumService"))
local PlayerData = require(Services:WaitForChild("PlayerData"))
local QuestService = require(Services:WaitForChild("QuestService"))
local SellStand = require(Services:WaitForChild("SellStand"))
local TraderService = require(Services:WaitForChild("TraderService"))
local TradeService = require(Services:WaitForChild("TradeService"))
local TravelService = require(Services:WaitForChild("TravelService"))
local TunnelService = require(Services:WaitForChild("TunnelService"))
local CampService = require(Services:WaitForChild("CampService"))
local WonderService = require(Services:WaitForChild("WonderService"))
local ZoneGuard = require(Services:WaitForChild("ZoneGuard"))

local ACTION_INTERVAL = 0.1
local lastAction = {}

local function onPlayerAdded(player)
	local data = PlayerData.Open(player)
	if not data then
		return
	end

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, name in ipairs({ "Level", "Coins" }) do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Value = data[name]
		value.Parent = leaderstats
	end
	leaderstats.Parent = player

	if data.GearSerial == 0 then
		data.Starter.New = true -- začíná po novém: zbraň od Brama, batoh od Nettie
	elseif not data.Starter.New and not data.Starter.Pack then
		-- Kdo hrál dřív, než se batohy staly výbavou, nesmí přijít o místo.
		data.Starter.Weapon, data.Starter.Pack = true, true
		if not data.Worn.Pack then
			EquipmentService.Give(player, Equipment.Roll({ Base = "Satchel", Rarity = 1, Level = 1 }), true)
		end
	end
	Pets.Migrate(data)
	EquipmentService.Open(player)
	Economy.MarkDirty(player)
	PremiumService.Open(player)

	local portal = TravelService.Arrive(player)
	if type(portal) == "table" then
		local character = player.Character or player.CharacterAdded:Wait()
		character:WaitForChild("HumanoidRootPart", 10)
		task.wait() -- Roblox postavu nejdřív sám postaví na spawn
		character:PivotTo(TunnelService.Exit(portal))
	end
end

-- Prodej: info = { Kind, Zone, Items = { [id] = počet } }. Bez Items se prodá všechno, co není zamčené.
local function sell(player, info)
	if type(info) ~= "table" then
		return false
	end
	local picks = nil
	if info.Items ~= nil then
		picks = Sale.Picks(info.Items)
		if not picks then
			return false
		end
	end
	if info.Kind == "Mushrooms" then
		return SellStand.Sell(player, info.Zone, picks) > 0
	elseif info.Kind == "Goods" then
		return TraderService.Sell(player, picks) > 0
	elseif info.Kind == "Fish" then
		return FishingService.Sell(player, picks)
	end
	return false
end

Remotes.Action.OnServerInvoke = function(player, action, argument)
	if action == "ready" then
		return Economy.Snapshot(player)
	end
	local now = os.clock()
	if now - (lastAction[player] or 0) < ACTION_INTERVAL then
		return false
	end
	lastAction[player] = now
	if action == "buy" then
		return Economy.Buy(player, argument)
	elseif action == "quest" then
		return QuestService.Respond(player, argument)
	elseif action == "dropQuest" then
		return QuestService.Drop(player)
	elseif action == "buyGear" then
		return GearService.Buy(player, argument)
	elseif action == "buyJars" then
		return GearService.BuyJars(player)
	elseif action == "buySupply" then
		return GearService.BuySupply(player, argument)
	elseif action == "build" then
		return CampService.Build(player, argument)
	elseif action == "thank" then
		return CampService.Thank(player, argument)
	elseif action == "wake" then
		return CampService.GetUp(player)
	elseif action == "duel" then
		return DuelService.Ask(player, argument)
	elseif action == "duelAnswer" then
		return DuelService.Answer(player, argument)
	elseif action == "trade" then
		return TradeService.Do(player, argument)
	elseif action == "tradeAnswer" then
		return TradeService.Answer(player, argument)
	elseif action == "party" then
		return PartyService.Do(player, argument)
	elseif action == "sell" then
		return sell(player, argument)
	elseif action == "keep" then
		return Economy.SetKeep(player, argument)
	elseif action == "throw" then
		return StoneService.Throw(player, argument)
	elseif action == "board" then
		return LeaderService.Show(player, argument)
	elseif action == "tavernOrder" then
		return TavernService.Order(player, argument)
	elseif action == "tavernSip" then
		return TavernService.Sip(player)
	elseif action == "tavernClink" then
		return TavernService.Clink(player)
	elseif action == "boardCheer" then
		return LeaderService.Cheer(player)
	elseif action == "drop" then
		return DropService.Drop(player, argument)
	elseif action == "buyOffer" then
		return TraderService.Buy(player, argument)
	elseif action == "returnLost" or action == "sellLost" then
		return TraderService.SettleLost(player, argument, action == "returnLost")
	elseif action == "cast" then
		return FishingService.Cast(player, argument)
	elseif action == "hook" then
		return FishingService.Hook(player)
	elseif action == "land" then
		return FishingService.Land(player, argument)
	elseif action == "buyRod" then
		return FishingService.BuyRod(player, argument)
	elseif action == "eat" then
		return FoodService.Eat(player, argument)
	elseif action == "tool" then
		return ToolService.Use(player, argument)
	elseif action == "marketOffer" then
		return MarketService.Offer(player, argument)
	elseif action == "marketBack" then
		return MarketService.TakeBack(player, argument)
	elseif action == "marketBuy" then
		return MarketService.Purchase(player, argument)
	elseif action == "hold" then
		local done = EquipmentService.Hold(player, argument)
		if done and argument ~= "Rod" then
			FishingService.Cancel(player)
		end
		return done
	elseif action == "wear" then
		return EquipmentService.Wear(player, argument)
	elseif action == "outfit" then
		return GearService.SetOutfit(player, argument)
	elseif action == "rollClass" then
		return ClassService.Roll(player)
	elseif action == "chooseClass" then
		return ClassService.Choose(player, argument)
	elseif action == "pickSpell" then
		return ClassService.Pick(player, argument)
	elseif action == "swapClass" then
		return PremiumService.SwapClass(player)
	elseif action == "look" then
		return PremiumService.Look(player, argument)
	elseif action == "testBuy" then
		return PremiumService.Test(player, argument)
	elseif action == "callPet" then
		return PetService.Call(player, argument)
	elseif action == "petFirst" then
		return PetService.First(player, argument)
	elseif action == "petPat" then
		return PetService.Pat(player, argument)
	elseif action == "petFeed" then
		return PetService.Feed(player, argument)
	elseif action == "petTack" then
		return RideService.Tack(player, argument)
	elseif action == "petRide" then
		return RideService.Toggle(player, argument)
	elseif action == "petTame" then
		return PetService.Tame(player, argument)
	elseif action == "releasePet" then
		return PetService.Release(player, argument)
	elseif action == "craftBegin" then
		return CraftService.Begin(player, argument)
	elseif action == "craftFinish" then
		return CraftService.Finish(player, argument)
	elseif action == "craftCancel" then
		return CraftService.Cancel(player)
	elseif action == "fuse" then
		return EquipmentService.Fuse(player, argument)
	elseif action == "breakDown" then
		return EquipmentService.BreakDown(player, argument)
	elseif action == "writeScroll" then
		return EquipmentService.Write(player, argument)
	elseif action == "magic" then
		return EquipmentService.Magic(player, argument)
	elseif action == "buyPack" then
		return GearService.BuyPack(player, argument)
	elseif action == "enchant" then
		return EquipmentService.Enchant(player, argument)
	elseif action == "useMap" then
		return ChestService.UseMap(player)
	elseif action == "bait" then
		return FishingService.ChooseBait(player, argument)
	elseif action == "slot" then
		return Economy.SetSlot(player, argument)
	elseif action == "tutorial" then
		return Economy.SetTutorial(player, argument)
	elseif action == "setting" then
		return Economy.SetSetting(player, argument)
	elseif action == "popBubble" then
		return BubbleTrap.Tap(player)
	elseif action == "toss" then
		return SlimeService.Toss(player, argument)
	elseif action == "makeSlime" then
		return SlimeService.Make(player)
	elseif action == "makeLockpick" then
		return SlimeService.MakeLockpick(player)
	elseif action == "wish" then
		return FountainService.Wish(player, argument)
	elseif action == "lock" then
		return BurglaryService.Pick(player, argument)
	elseif action == "steal" then
		return BurglaryService.Steal(player, argument)
	end
	return false
end

PremiumService.Start(Players)
TravelService.Start()

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	lastAction[player] = nil
	TradeService.Leave(player)
	PlayerData.Close(player)
	Economy.Forget(player)
end)

PlayerData.Start()
BackpackService.Start()
SellStand.Start()
QuestService.Start()
ForageService.Start()
HouseService.Start()
LootService.Start()
FountainService.Start()
WaresService.Start()
FarmService.Start()
task.spawn(TavernService.Start)
ChestService.FindKey = BurglaryService.FindKey
task.spawn(BurglaryService.Start)
EquipmentService.Start()
CaveService.Start()
DeathService.Start()
DropService.Start()
CombatService.Start()
CraftService.Start()
ClassService.Start()
task.spawn(ChestService.Run)
task.spawn(MushroomSpawner.Run)
task.spawn(ZoneGuard.Run)
task.spawn(TunnelService.Run)
task.spawn(EnemyService.Run)
task.spawn(GatherService.Run)
task.spawn(TraderService.Run)
task.spawn(AuraService.Run)
task.spawn(GearService.Run)
task.spawn(HiveService.Run)
task.spawn(SlimeService.Run)
task.spawn(FishingService.Run)
task.spawn(DiscoveryService.Run)
task.spawn(MarketService.Run)
task.spawn(PetService.Run)
task.spawn(WonderService.Run)
task.spawn(CampService.Run)
task.spawn(DuelService.Run)
task.spawn(PartyService.Run)
task.spawn(TradeService.Run)
task.spawn(LeaderService.Run)

while true do
	task.wait(0.1)
	Economy.Flush()
end
