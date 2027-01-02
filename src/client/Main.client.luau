-- Spouští UI a napojuje ho na zprávy ze serveru.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ui = script.Parent:WaitForChild("Ui")
local Ambience = require(Ui:WaitForChild("Ambience"))
local Places = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Places"))
local Auras = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Auras"))
local BagPanel = require(Ui:WaitForChild("BagPanel"))
local BagTabs = require(Ui:WaitForChild("BagTabs"))
local Bees = require(Ui:WaitForChild("Bees"))
local FishingFx = require(Ui:WaitForChild("FishingFx"))
local FishingGame = require(Ui:WaitForChild("FishingGame"))
local FishShop = require(Ui:WaitForChild("FishShop"))
local Focus = require(Ui:WaitForChild("Focus"))
local Folk = require(Ui:WaitForChild("Folk"))
local Gather = require(Ui:WaitForChild("Gather"))
local GearShop = require(Ui:WaitForChild("GearShop"))
local JobPanel = require(Ui:WaitForChild("JobPanel"))
local Mood = require(Ui:WaitForChild("Mood"))
local Ask = require(Ui:WaitForChild("Ask"))
local ActionHint = require(Ui:WaitForChild("ActionHint"))
local AuraFx = require(Ui:WaitForChild("AuraFx"))
local BossBar = require(Ui:WaitForChild("BossBar"))
local ChallengeFx = require(Ui:WaitForChild("ChallengeFx"))
local BossFx = require(Ui:WaitForChild("BossFx"))
local CampBar = require(Ui:WaitForChild("CampBar"))
local CampPanel = require(Ui:WaitForChild("CampPanel"))
local Celebrate = require(Ui:WaitForChild("Celebrate"))
local WonderFx = require(Ui:WaitForChild("WonderFx"))
local FlameTree = require(Ui:WaitForChild("FlameTree"))
local Chests = require(Ui:WaitForChild("Chests"))
local Coins = require(Ui:WaitForChild("Coins"))
local Creatures = require(Ui:WaitForChild("Creatures"))
local ClassFx = require(Ui:WaitForChild("ClassFx"))
local BoardFx = require(Ui:WaitForChild("BoardFx"))
local LeaderPanel = require(Ui:WaitForChild("LeaderPanel"))
local LookFx = require(Ui:WaitForChild("LookFx"))
local PremiumShop = require(Ui:WaitForChild("PremiumShop"))
local Birds = require(Ui:WaitForChild("Birds"))
local PartyPanel = require(Ui:WaitForChild("PartyPanel"))
local PetMenu = require(Ui:WaitForChild("PetMenu"))
local PetPanel = require(Ui:WaitForChild("PetPanel"))
local PetView = require(Ui:WaitForChild("PetView"))
local Riding = require(Ui:WaitForChild("Riding"))
local ClassPanel = require(Ui:WaitForChild("ClassPanel"))
local CraftScene = require(Ui:WaitForChild("CraftScene"))
local DropFx = require(Ui:WaitForChild("DropFx"))
local Danger = require(Ui:WaitForChild("Danger"))
local Fight = require(Ui:WaitForChild("Fight"))
local DuelFx = require(Ui:WaitForChild("DuelFx"))
local Effects = require(Ui:WaitForChild("Effects"))
local Hand = require(Ui:WaitForChild("Hand"))
local Guide = require(Ui:WaitForChild("Guide"))
local Burglar = require(Ui:WaitForChild("Burglar"))
local FarmFx = require(Ui:WaitForChild("FarmFx"))
local TavernFx = require(Ui:WaitForChild("TavernFx"))
local FountainFx = require(Ui:WaitForChild("FountainFx"))
local LockPick = require(Ui:WaitForChild("LockPick"))
local Hud = require(Ui:WaitForChild("Hud"))
local MarketPanel = require(Ui:WaitForChild("MarketPanel"))
local Menu = require(Ui:WaitForChild("Menu"))
local MiniMap = require(Ui:WaitForChild("MiniMap"))
local Motion = require(Ui:WaitForChild("Motion"))
local Npcs = require(Ui:WaitForChild("Npcs"))
local Options = require(Ui:WaitForChild("Options"))
local Panels = require(Ui:WaitForChild("Panels"))
local Plates = require(Ui:WaitForChild("Plates"))
local PlayerList = require(Ui:WaitForChild("PlayerList"))
local Prompts = require(Ui:WaitForChild("Prompts"))
local QuestDialog = require(Ui:WaitForChild("QuestDialog"))
local SellPanel = require(Ui:WaitForChild("SellPanel"))
local Shrooms = require(Ui:WaitForChild("Shrooms"))
local Toss = require(Ui:WaitForChild("Toss"))
local SpellCards = require(Ui:WaitForChild("SpellCards"))
local Sounds = require(Ui:WaitForChild("Sounds"))
local Smoke = require(Ui:WaitForChild("Smoke"))
local Theme = require(Ui:WaitForChild("Theme"))
local Trader = require(Ui:WaitForChild("Trader"))
local TradePanel = require(Ui:WaitForChild("TradePanel"))
local TraderShop = require(Ui:WaitForChild("TraderShop"))
local StoneThrow = require(Ui:WaitForChild("StoneThrow"))
local Tools = require(Ui:WaitForChild("Tools"))
local Tutorial = require(Ui:WaitForChild("Tutorial"))
local Workshop = require(Ui:WaitForChild("Workshop"))
local ZoneBanner = require(Ui:WaitForChild("ZoneBanner"))
local ZoneTraders = require(Ui:WaitForChild("ZoneTraders"))

local gui = Instance.new("ScreenGui")
gui.Name = "ShroomUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
-- Scény mají vlastní vrstvu: když běží, zbytek UI zmizí (viz Ui/Focus).
local stage = Instance.new("ScreenGui")
stage.Name = "ShroomStage"
stage.ResetOnSpawn = false
stage.DisplayOrder = 4
stage.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
stage.Parent = gui.Parent

local fishing, tools, handcraft, classPanel, petPanel, jobPanel, leaders, premium, camp, bag, sell, stones, toss, party, duel, lockpick, fountain
local function action(name, argument)
	if name == "slime" and duel.Near() then
		return -- G u jiného hráče zve do party
	end
	if name == "hand" or name == "take" then
		-- Věc z rychlé lišty do ruky. Podruhé (hand) ji zase schová.
		local id = argument
		if name == "hand" then
			id = Hand.Toggle(argument)
		else
			Hand.Set(id)
		end
		Sounds.Play("UiClick", 0.8)
		task.spawn(function()
			for _ = 1, 4 do
				if Hand.Now ~= id or Remotes.Action:InvokeServer("hold", id) then
					return
				end
				task.wait(0.25) -- moc rychle po jiné akci
			end
			Hand.Refuse()
		end)
		return
	elseif name == "useTool" then
		tools.Use(argument)
		return
	end
	if name == "openClass" then
		classPanel.Open()
		return
	elseif name == "openPremium" then
		premium.Open(argument)
		return
	elseif name == "openSell" then
		sell.Open(argument)
		return
	elseif name == "openPets" then
		petPanel.Toggle()
		return
	elseif name == "handcraft" then
		handcraft.Open(argument.Place, argument.Id)
		return
	end
	if name == "travel" then
		Guide.Go(argument) -- cestu ukáže, dojít tam musí hráč sám
		return
	end
	task.spawn(function()
		Remotes.Action:InvokeServer(name, argument)
	end)
end

-- Ztmavení pod okny. Sahá i pod horní lištu Robloxu.
local dim = Theme.New("Frame", {
	Name = "Dim",
	Position = UDim2.fromOffset(0, -100),
	Size = UDim2.new(1, 0, 1, 200),
	BackgroundColor3 = Color3.fromRGB(12, 28, 26),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 9,
	Parent = gui,
})

local hud
-- Otevřené může být jen jedno okno. Každé hlásí, že se otevřelo (jméno), nebo zavřelo (nil).
local open = nil
local closers = {}
local function onToggle(source)
	return function(name)
		if name then
			local before = open
			open = source
			if before and before ~= source then
				closers[before]()
			end
		elseif open == source then
			open = nil
		end
		-- Rozhovor a ruční výroba potřebují čistou obrazovku.
		local bare = open == "Quest" or open == "Craft"
		Motion.Dim(dim, open ~= nil and not bare)
		hud.Show(not bare)
		Focus.Set("Craft", open == "Craft")
	end
end

local tutorial = Tutorial.Create(gui, function(how)
	action("tutorial", how)
end)
local menu = Menu.Create(gui, onToggle("Settings"), function(choice)
	if choice ~= nil then
		action("tutorial", choice and "start" or "skip")
	end
	if choice then
		tutorial.Start()
	end
end)
closers.Settings = menu.CloseSettings
menu.Start()
local togglePanel, updatePanel
togglePanel, updatePanel, closers.Panels = Panels.Create(gui, action, onToggle("Panels"))
-- Záložky v záhlaví přepínají mezi batohem, classou, mazlíčky a profesemi.
local function showTab(name)
	if name == "Class" then
		classPanel.Open()
	elseif name == "Pets" then
		if open ~= "Pets" then
			petPanel.Toggle()
		end
	elseif name == "Jobs" then
		if open ~= "Jobs" then
			jobPanel.Toggle()
		end
	elseif name == "Leaders" then
		leaders.Open()
	else
		bag.Open(name)
	end
end
local function openTab(name)
	Motion.Swap(function()
		showTab(name)
	end)
end
bag = BagPanel.Create(gui, action, onToggle("Bag"), { Tab = openTab, Build = function(id, item)
	camp.Begin(id, item)
end })
closers.Bag = bag.Close
sell = SellPanel.Create(gui, action, onToggle("Sell"))
closers.Sell = sell.Close
classPanel = ClassPanel.Create(gui, function(name, argument)
	return Remotes.Action:InvokeServer(name, argument)
end, onToggle("Class"), function()
	premium.Open("Rolls")
end)
closers.Class = classPanel.Close
premium = PremiumShop.Create(gui, action, onToggle("Premium"))
closers.Premium = premium.Close
local spellCards = SpellCards.Create(gui, action, onToggle("Spells"))
closers.Spells = spellCards.Close
petPanel = PetPanel.Create(gui, action, onToggle("Pets"))
closers.Pets = petPanel.Close
local petMenu = PetMenu.Create(gui, action, onToggle("PetMenu"))
closers.PetMenu = petMenu.Close
Riding.Create(gui, action)
PetView.OnOpen = petMenu.Open
PetView.OnPat = function(owner, uid)
	action("petPat", { Owner = owner, Uid = uid })
end
jobPanel = JobPanel.Create(gui, onToggle("Jobs"))
closers.Jobs = jobPanel.Close
leaders = LeaderPanel.Create(gui, function(name, argument)
	return Remotes.Action:InvokeServer(name, argument)
end, onToggle("Leaders"))
closers.Leaders = leaders.Close
for name, window in pairs({ Class = gui.Class, Pets = gui.Pets, Jobs = gui.Jobs, Leaders = gui.Leaders }) do
	BagTabs.Add(window, window.Body, name, openTab)
end
hud = Hud.Create(gui, function(name)
	if name == "Settings" then
		menu.OpenSettings()
		return
	end
	if name == "Dex" then
		hud.SeenDex()
	end
	if name == "Bag" then
		bag.Toggle()
		return
	elseif name == "Premium" then
		premium.Open()
		return
	elseif name == "Jobs" then
		jobPanel.Toggle()
		return
	elseif name == "Party" then
		party.Toggle()
		return
	end
	togglePanel(name)
end, action)
camp = CampPanel.Create(gui, action)
party = PartyPanel.Create(gui, function(what, id)
	action("party", { Do = what, Id = id })
end, onToggle("Party"))
closers.Party = party.Close
local ask = Ask.Create(gui, function(kind, yes)
	if kind == "Duel" then
		action("duelAnswer", yes)
	elseif kind == "Trade" then
		action("tradeAnswer", yes)
	else
		action("party", { Do = kind == "Party" and "Answer" or "Follow", Yes = yes })
	end
end)
local trade = TradePanel.Create(gui, action, onToggle("Trade"))
closers.Trade = trade.Close
local shop = TraderShop.Create(gui, action, onToggle("Trader"))
closers.Trader = shop.Close
local gearShop = GearShop.Create(gui, action, onToggle("Gear"))
closers.Gear = gearShop.Close
local fishShop = FishShop.Create(gui, action, onToggle("Fish"))
closers.Fish = fishShop.Close
local market = MarketPanel.Create(gui, action, onToggle("Market"))
closers.Market = market.Close
local forge = Workshop.Create(gui, "Forge", action, onToggle("Forge"))
closers.Forge = forge.Close
local enchant = Workshop.Create(gui, "Enchant", action, onToggle("Enchant"))
closers.Enchant = enchant.Close
local kitchen = Workshop.Create(gui, "Kitchen", action, onToggle("Kitchen"))
closers.Kitchen = kitchen.Close
-- Ruční výroba čeká na odpověď serveru, proto jde mimo obyčejné akce.
handcraft = CraftScene.Create(gui, function(name, argument)
	return Remotes.Action:InvokeServer(name, argument)
end, onToggle("Craft"))
closers.Craft = handcraft.Close
ActionHint.Create(gui)
fishing = FishingGame.Create(gui)
fishing.Covered = function()
	return open ~= nil
end
local openQuest, closeQuest = QuestDialog.Create(gui, action, onToggle("Quest"))
closers.Quest = closeQuest
Guide.Create(gui)
local updateBanner = ZoneBanner.Create(gui)
local popup = Effects.CreatePopups(gui)
local blind = Smoke.Create(gui)
tools = Tools.Create(gui, popup, action)
local celebrate = Celebrate.Create(gui, action)
Effects.Hud = hud
local campBar
lockpick = LockPick.Create(stage, function(what)
	action("lock", what)
end, function(show)
	Focus.Set("Lock", not show)
end)
fountain = FountainFx.Create(gui, action, onToggle("Fountain"), function(show)
	Focus.Set("Wish", not show)
end)
closers.Fountain = fountain.Close
local burglar = Burglar.Create(gui, action)
local tavern = TavernFx.Create(gui, action)
Fight.Quake = function(point)
	BossFx.Quake(point, 1.1)
end
local fight = Fight.Create(gui, function()
	-- Při otevřeném okně, s prutem v ruce ani u ohně se nebojuje.
	return open ~= nil or campBar.Peace() or Focus.Calm or Focus.Covered() or fishing.Busy() or camp.Busy() or stones.Busy() or toss.Busy() or lockpick.Busy() or fountain.Busy()
end)
toss = Toss.Create(gui, action, function()
	return open ~= nil or campBar.Peace() or Focus.Calm or Focus.Covered() or fishing.Busy() or camp.Busy() or duel.Busy()
end)
stones = StoneThrow.Create(stage, fight, action, function()
	return open ~= nil or Focus.Calm or Focus.Covered() or fishing.Busy() or camp.Busy() or duel.Busy()
end, function(show)
	Focus.Set("Stone", not show)
end)
-- Předběhnutí v žebříčku a oslava odměn.
local boardFx = BoardFx.Create(stage, {
	Busy = function()
		return open ~= nil or Focus.Covered() or Focus.Busy("Board") or fishing.Busy() or camp.Busy() or duel.Busy() or toss.Busy()
	end,
	Focus = function(on)
		Focus.Set("Board", on)
	end,
	Cheer = function()
		action("boardCheer")
	end,
	Reward = leaders.Reward,
	Hurt = function()
		return hud.Hurt ~= nil and os.clock() - hud.Hurt < 6
	end,
})
duel = DuelFx.Create(gui, {
	Ask = function(userId)
		action("duel", userId)
	end,
	Invite = function(userId)
		party.Invited(userId)
		action("party", { Do = "Invite", Id = userId })
	end,
	Trade = function(userId)
		action("trade", { Do = "Ask", Id = userId })
	end,
	-- Když je na F něco ke sbírání nebo hráč zrovna něco dělá, nabídky u lidí se neukazují.
	Free = function()
		return open == nil and not Focus.Covered() and not Focus.Busy() and not fishing.Busy() and not camp.Busy() and not stones.Busy() and not stones.Offering() and ActionHint.Current == nil
	end,
})
Fight.Extra = duel.Rival
local ability = ClassFx.Create(gui, fight, function()
	return open ~= nil or lockpick.Busy() or fountain.Busy() or stones.Filming() or campBar.Peace() or Focus.Calm or Focus.Covered() or fishing.Busy() or camp.Busy()
end, spellCards.Open)
campBar = CampBar.Create(gui, function()
	return open ~= nil or Focus.Covered() or fishing.Busy() or camp.Busy() or stones.Busy()
end, ability.Hide, { Build = camp.Begin, Buy = function()
	premium.Open("Camp")
end, Say = function(text)
	popup(text, "good")
end })
Danger.Create(gui)
local gather = Gather.Create(gui, function()
	return open ~= nil or Focus.Covered() or fishing.Busy() or camp.Busy() or Prompts.Busy() or stones.Offering() or stones.Filming() or lockpick.Busy() or fountain.Busy()
end)
fishing.Blocked = function()
	return gather.Near == true or Prompts.Busy() or stones.Offering() or stones.Filming() -- F sbírá, když je co
end
local bossBar = BossBar.Create(gui)
local miniMap = MiniMap.Create(gui)
PlayerList.Create(gui)
Effects.Bosses = bossBar
Coins.Arrived = function(player, kind, position)
	if player == Players.LocalPlayer then
		hud.CoinArrived(kind, position)
	end
end

-- Na malých displejích se UI zmenší, na velkých mírně zvětší. Okna se navíc musí vejít na výšku celá.
local WINDOWS = { Fountain = true, PanelBag = true, PanelShop = true, PanelDex = true, PanelMap = true, TraderShop = true, GearShop = true, FishShop = true, Market = true, Forge = true, Enchant = true, SellPanel = true, Leaders = true, Jobs = true, Class = true, Pets = true, Party = true, PremiumShop = true, Kitchen = true, SpellCards = true }
local function rescale()
	local size = workspace.CurrentCamera.ViewportSize
	local hudScale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.65, 1.3)
	local panelScale = math.clamp(math.min(size.X / 1120, (size.Y - 58) / 680), 0.4, 1.4)
	gui:SetAttribute("PanelScale", panelScale)
	stage:SetAttribute("PanelScale", panelScale)
	for _, item in ipairs(stage:GetChildren()) do
		Motion.SetScale(item, hudScale)
	end
	menu.Rescale(math.clamp(math.min(size.X / 860, size.Y / 640), 0.42, 1.35), panelScale)
	for _, item in ipairs(gui:GetChildren()) do
		Motion.SetScale(item, WINDOWS[item.Name] and panelScale or hudScale)
	end
	ActionHint.Layout(gui, size.Y, hudScale)
	hud.PlaceQuest(hudScale)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

local hunter = false -- jen Hunter umí ochočovat
local function onState(state)
	hunter = state.Class == "Hunter"
	Hand.Update(state)
	Options.Load(state.Settings)
	menu.Update(state)
	if Places.Has("Forest") then
		tutorial.Update(state) -- tutorial vede po vesnici
	end
	-- Teď už je co ukázat, načítací obrazovka (ReplicatedFirst) může zmizet.
	Players.LocalPlayer:SetAttribute("MenuReady", true)
	hud.Update(state)
	miniMap.Update(state)
	updatePanel(state)
	shop.Update(state)
	gearShop.Update(state)
	fishShop.Update(state)
	market.Update(state)
	forge.Update(state)
	enchant.Update(state)
	kitchen.Update(state)
	bag.Update(state)
	sell.Update(state)
	jobPanel.Update(state)
	classPanel.Update(state)
	spellCards.Update(state)
	petPanel.Update(state)
	petMenu.Update(state)
	trade.Update(state)
	premium.Update(state)
	ability.Update(state)
	campBar.Update(state)
	stones.Update(state)
	toss.Update(state)
	gather.Update(state)
	fight.Update(state)
	fishing.Update(state)
	tools.Update(state)
	burglar.Update(state)
	fountain.Update(state)
	-- Brýle do mlhy pomáhají, jen když je má hráč na hlavě (nebo si je nasadí samy).
	Mood.Owned = state.Outfit == "" and state.Passes.AutoEquip and state.Owned or { ["Gear" .. state.Outfit] = true }
	updateBanner(state)
	celebrate.Update(state)
	Prompts.Update(state)
end

Remotes.State.OnClientEvent:Connect(onState)
Remotes.Popup.OnClientEvent:Connect(popup)
Remotes.NotifyNewMushroom.OnClientEvent:Connect(celebrate.Found)
Remotes.Effect.OnClientEvent:Connect(function(kind, info)
	if kind == "Travel" then
		Guide.Remember()
	end
	if kind == "OpenTrader" then
		shop.Open()
	elseif kind == "OpenShop" then
		togglePanel("Shop")
	elseif kind == "OpenGear" then
		gearShop.Open()
	elseif kind == "OpenMarket" then
		market.Open(info)
	elseif kind == "Market" then
		market.Listings(info)
	elseif kind == "StarterCraft" then
		handcraft.Open("Forge", info.Id)
	elseif kind == "OpenForge" then
		forge.Open()
	elseif kind == "OpenKitchen" then
		kitchen.Open(info and info.X and info or nil)
	elseif kind == "OpenFountain" then
		fountain.Ask()
	elseif kind == "Wish" then
		fountain.Wish(info)
	elseif kind == "LockPick" then
		lockpick.Open(info)
	elseif kind == "LockKey" then
		Sounds.Play("QuestDone", 1.25)
		popup("The key fits. House " .. info.Number .. " is open", "good")
	elseif kind == "Loot" then
		burglar.Loot(info)
	elseif kind == "Caught" then
		burglar.Caught(info)
	elseif kind == "Toss" then
		Toss.Play(info)
	elseif kind == "Stone" then
		StoneThrow.Play(info)
	elseif kind == "Ask" then
		ask.Show(info)
	elseif kind == "Party" then
		party.Set(info)
	elseif kind == "Duel" then
		duel.Begin(info)
	elseif kind == "DuelEnd" then
		duel.End(info)
	elseif kind == "Thanked" then
		Sounds.Play("QuestDone", 1.2)
	elseif kind == "DuelHit" then
		duel.Hit(info)
	elseif kind == "BoardReward" then
		boardFx.Won(info)
	elseif kind == "BoardClimb" then
		boardFx.Climb(info)
	elseif kind == "TavernServe" then
		tavern.Serve(info)
	elseif kind == "TavernSip" then
		tavern.Sip(info)
	elseif kind == "TavernClink" then
		tavern.Clink(info)
	elseif kind == "Confetti" then
		BoardFx.Confetti(info)
	elseif kind == "OpenSell" then
		sell.Open(info)
	elseif kind == "OpenEnchant" then
		enchant.Open()
	elseif kind == "EggHatch" then
		celebrate.Pet(info.Pet, info)
	elseif kind == "Trade" then
		trade.Show(info)
	elseif kind == "TameTry" then
		Creatures.Tried(info)
	elseif kind == "PetLove" then
		PetView.Love(info)
	elseif kind == "EggFound" then
		Sounds.Play("NewMushroom")
	elseif kind == "NewGear" then
		celebrate.Gear(info.Item)
	elseif kind == "NewScroll" then
		celebrate.Scroll(info.Scroll)
	elseif kind == "OpenFish" then
		fishShop.Open()
	else
		if kind == "EnemyHit" and info.By == Players.LocalPlayer and info.Body then
			hud.Fighting(info.Body)
			Focus.Wake(8)
		end
		Effects.Play(kind, info)
	end
end)
Remotes.Quest.OnClientEvent:Connect(function(info)
	if (info.Talking or "Forest") == "Forest" and info.Mode ~= "busy" then
		Npcs.PlayQuest(info.Mode)
	end
	openQuest(info)
end)
Sounds.Start()
Guide.Start()
Effects.StartRainbow()
Npcs.Start()
Folk.Start()
Bees.Start()
ZoneTraders.Start()
Creatures.Tamer = function()
	return hunter
end
Creatures.OnTame = function(body)
	action("petTame", body)
end
Creatures.Start()
Fight.Start(fight)
Gather.Start(gather)
ClassFx.Start(ability)
campBar.Start()
duel.Start()
party.Start()
game:GetService("RunService").Heartbeat:Connect(ask.Tick)
PetView.Start()
DropFx.Start()
Birds.Start()
LookFx.Start()
Danger.Start()
Trader.Start()
Ambience.Start()
camp.Start()
WonderFx.Start()
FlameTree.Start()
task.spawn(Mood.Start)
Chests.Start()
Plates.Start()
Shrooms.Start()
BossFx.Start()
bossBar.Start()
ChallengeFx.Start()
FishingFx.Start()
fishing.Start()
stones.Start()
boardFx.Start()
Focus.Watch(gui, {
	Hud = hud,
	Smart = function()
		return Options.Get("Smart")
	end,
	Window = function()
		return open ~= nil or tutorial.Running == true or duel.Busy()
	end,
	Hide = ability.Hide,
	Moved = tavern.Lift,
})
lockpick.Start()
fountain.Start()
burglar.Start()
tavern.Start()
if Places.Has("Forest") then
	FarmFx.Start()
end
miniMap.Start()
tools.Start()
AuraFx.Start()
-- Efekty hub a výdrž v zimě a horku se na obrazovce obnovují průběžně.
task.spawn(function()
	local player = Players.LocalPlayer
	while true do
		hud.UpdateEffects(Auras.Effects(player))
		blind(Auras.Effects(player))
		hud.UpdateThanks(player:GetAttribute("FireFrom"), function(userId)
			return Players:GetPlayerByUserId(userId)
		end)
		hud.UpdateHand(Hand.Now)
		hud.UpdateEnergy(fight.Energy())
		local mana, manaMost = fight.Mana()
		hud.UpdateMana(mana, manaMost, fight.Magic() and Hand.Now == "Weapon")
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			hud.UpdateHealth(humanoid.Health, humanoid.MaxHealth)
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			hud.TickTarget(root.Position)
		end
		hud.UpdateComfort(player:GetAttribute("Climate"), player:GetAttribute("Comfort") or 100)
		task.wait(0.2)
	end
end)
Prompts.Start()
toss.Start()

local initial = Remotes.Action:InvokeServer("ready")
if initial then
	onState(initial)
end
