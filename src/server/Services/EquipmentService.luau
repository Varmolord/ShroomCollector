-- Výbava hráče: nové kusy, nasazování, výroba a slepování u Brama, vylepšování u Velvet.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Premium = require(Modules:WaitForChild("Premium"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Hotbar = require(Modules:WaitForChild("Hotbar"))
local Items = require(Modules:WaitForChild("Items"))
local Professions = require(Modules:WaitForChild("Professions"))
local Recipes = require(Modules:WaitForChild("Recipes"))
local Backpacks = require(Modules:WaitForChild("Backpacks"))
local Classes = require(Modules:WaitForChild("Classes"))
local Scrolls = require(Modules:WaitForChild("Scrolls"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local EquipmentService = {}

local TALK_DISTANCE = 40

local function countOf(data)
	local count = 0
	for _ in pairs(data.Gears) do
		count += 1
	end
	return count
end

-- Kolik kusů výbavy hráč uveze.
function EquipmentService.Room(player)
	return Equipment.Max + (Economy.HasPass(player, "BigChest") and Premium.ExtraGear or 0)
end

-- Je nový kus lepší než ten nasazený? U batohu rozhoduje místo, zbraň musí být stejného druhu.
local function better(item, worn)
	local base, other = Equipment.Bases[item.Base], worn and Equipment.Bases[worn.Base]
	if not worn then
		return true
	elseif base.Kind == "Pack" then
		return Equipment.Space(item) > Equipment.Space(worn)
	end
	return (base.Kind ~= "Weapon" or base.Type == other.Type) and Equipment.Worth(item) > Equipment.Worth(worn)
end

-- Dá hráči kus výbavy. Nasazuje si ho sám, jen s passem AutoEquip (a na úplném začátku) se lepší kus oblékne hned.
-- Vrací jeho uid, nebo nil, když už nemá místo.
function EquipmentService.Give(player, item, quiet)
	local data = PlayerData.Get(player)
	if not data or not Equipment.Valid(item) then
		return nil
	end
	if countOf(data) >= EquipmentService.Room(player) then
		Economy.Popup(player, "You carry too much gear. Break some down at Bram's", "warn")
		return nil
	end
	data.GearSerial += 1
	local uid = "g" .. data.GearSerial
	data.Gears[uid] = item
	local kind = Equipment.Bases[item.Base].Kind
	if (quiet or Economy.HasPass(player, "AutoEquip")) and better(item, (Equipment.Worn(data, kind))) then
		if kind == "Weapon" and data.Worn.Weapon then
			Hotbar.Unpin(data, data.Worn.Weapon)
		end
		data.Worn[kind] = uid
		if kind == "Weapon" then
			Hotbar.Pin(data, uid)
		end
	elseif not quiet then
		Economy.Popup(player, "New gear is in your bag. Press B to put it on", "info")
	end
	if not quiet then
		Remotes.Effect:FireClient(player, "NewGear", { Item = item })
	end
	Economy.MarkDirty(player)
	return uid
end

-- Nasadí kus, nebo ho sundá, když už na hráči je.
function EquipmentService.Wear(player, uid)
	local data = PlayerData.Get(player)
	local item = data and type(uid) == "string" and data.Gears[uid]
	if not item then
		return false
	end
	local kind = Equipment.Bases[item.Base].Kind
	if kind == "Weapon" then
		-- Zbraň patří do rychlé lišty, jinak by ji nešlo vzít do ruky.
		if Hotbar.Find(data, uid) then
			Hotbar.Unpin(data, uid)
			if data.Worn.Weapon == uid then
				data.Worn.Weapon = nil
			end
		elseif Hotbar.Pin(data, uid) then
			data.Worn.Weapon, data.Hand = uid, "Weapon"
		else
			Economy.Popup(player, "Your quick bar is full. Make some room first", "warn")
			return false
		end
	else
		data.Worn[kind] = data.Worn[kind] ~= uid and uid or nil
	end
	Economy.MarkDirty(player)
	return true
end

-- Hráč bere věc z rychlé lišty do ruky: uid zbraně, "Rod", druh kamínku nebo "Fist".
function EquipmentService.Hold(player, id)
	local data = PlayerData.Get(player)
	local hand = data and type(id) == "string" and Hotbar.Hand(data, id)
	if not hand then
		return false
	end
	data.Hand = hand
	if hand == "Weapon" then
		data.Worn.Weapon = id
	end
	player:SetAttribute("Blocking", nil)
	Economy.MarkDirty(player)
	return true
end

-- Po připojení: nasazená zbraň ze starších uložení ještě v liště není.
function EquipmentService.Open(player)
	local data = PlayerData.Get(player)
	if data and data.Worn.Weapon and not Hotbar.Pin(data, data.Worn.Weapon) then
		data.Worn.Weapon = nil
	end
end

local function remove(data, uid)
	local item = data.Gears[uid]
	data.Gears[uid] = nil
	for kind, worn in pairs(data.Worn) do
		if worn == uid then
			data.Worn[kind] = nil
		end
	end
	return item
end
EquipmentService.Remove = remove

local function rootOf(player)
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

local function nearBram(player)
	local root, spot = rootOf(player), WorldMap.Keepers.Bram
	return root ~= nil and (root.Position.X - spot.X) ^ 2 + (root.Position.Z - spot.Z) ^ 2 < TALK_DISTANCE ^ 2
end

local function nearNettie(player)
	local root, spot = rootOf(player), WorldMap.Nettie
	return root ~= nil and (root.Position.X - spot.X) ^ 2 + (root.Position.Z - spot.Z) ^ 2 < TALK_DISTANCE ^ 2
end

local function nearVelvet(player)
	local root, spot = rootOf(player), WorldMap.Velvet
	return root ~= nil and (root.Position.X - spot.X) ^ 2 + (root.Position.Z - spot.Z) ^ 2 < TALK_DISTANCE ^ 2
end

local function pay(player, data, coins)
	if data.Coins < coins then
		Economy.Popup(player, "You need " .. (coins - data.Coins) .. " more coins", "warn")
		return false
	end
	return true
end

-- Co si má nováček vyrobit jako první: u Brama zbraň ke své classe, u Nettie batoh. Nil = už to má.
local function firstBase(data, what)
	if data.Starter[what] then
		return nil
	end
	return what == "Weapon" and Classes.FirstWeapon(data.Class) or Backpacks.First
end

-- Vyrábí hráč právě svůj první kus? Suroviny dá mistr, mince nechce.
local function starterOf(data, base)
	for _, what in ipairs({ "Weapon", "Pack" }) do
		if firstBase(data, what) == base then
			return what
		end
	end
	return nil
end

-- Nováček přišel k mistrovi: rovnou začne vyrábět. Kdo od práce odejde, může přijít znovu.
function EquipmentService.Starter(player, what)
	local data = PlayerData.Get(player)
	local base = data and firstBase(data, what)
	if not base then
		return false
	end
	Economy.Popup(player, what == "Weapon" and "Bram: Nobody goes into that forest with empty hands. Here is the metal, you hammer" or "Nettie: Carrying it all in your pockets? Here is some leather, dear. Sew your own", "good")
	Remotes.Effect:FireClient(player, "StarterCraft", { Id = base })
	return true
end


---------------------------------------------------------------- Bram
-- Chybí hráči něco na výrobu? Vrátí jméno první chybějící věci.
function EquipmentService.Missing(data, recipe)
	for _, need in ipairs(recipe.Items) do
		local entry = data.Inventory[need[1]]
		if not entry or entry.Count < need[2] then
			return Items.Get(need[1]).Name
		end
	end
	for _, need in ipairs(recipe.Supplies) do
		if Supplies.Count(data, need[1]) < need[2] then
			return Supplies.List[need[1]].Name
		end
	end
	return nil
end

-- Vezme suroviny a mince na výrobu (viz CraftService). False = něco chybí.
function EquipmentService.TakeParts(player, base)
	local data, recipe = PlayerData.Get(player), Recipes.Get(base)
	local first = data and starterOf(data, base)
	if first then
		return first == "Pack" and nearNettie(player) or first == "Weapon" and nearBram(player)
	end
	local who = recipe and recipe.At or "Bram"
	if not data or not recipe or recipe == Recipes.First or not (who == "Nettie" and nearNettie or nearBram)(player) then
		return false
	end
	if data.Level < Recipes.Info(base).Level then
		Economy.Popup(player, who .. ": Come back at level " .. Recipes.Info(base).Level .. ". This one bites", "warn")
		return false
	end
	local missing = EquipmentService.Missing(data, recipe)
	if missing then
		Economy.Popup(player, who .. ": I still need more of this: " .. missing, "warn")
		return false
	end
	if not recipe.Tack and countOf(data) >= EquipmentService.Room(player) then
		Economy.Popup(player, "You carry too much gear. Break some down first", "warn")
		return false
	end
	if not pay(player, data, recipe.Coins) then
		return false
	end
	data.Coins -= recipe.Coins
	for _, need in ipairs(recipe.Items) do
		Economy.Take(player, need[1], need[2])
	end
	for _, need in ipairs(recipe.Supplies) do
		Economy.AddSupply(player, need[1], -need[2])
	end
	return true
end

-- Hotový kus. tier = jak se ruční práce povedla (viz Crafting.Tiers), čím líp, tím vzácnější věci padají.
function EquipmentService.Make(player, base, tier, random)
	local data = PlayerData.Get(player)
	if Recipes.Get(base).Tack then
		-- Výstroj pro koně nemá raritu. Kdo se vytáhl, má slušnou šanci, že materiál vystačil na dva kusy.
		local count = tier == #Recipes.Luck and (random or math.random)() < 0.3 and 2 or 1
		Economy.AddSupply(player, base, count)
		return base
	end
	local first = starterOf(data, base)
	if first then
		-- První kus si hráč hned nasadí, k zbrani dostane i nářadí.
		data.Starter[first] = true
		local item = Equipment.Roll({ Base = base, Level = 1, Luck = Recipes.Luck[tier], Least = Recipes.Least[tier] }, random)
		local uid = EquipmentService.Give(player, item, true)
		for _, tool in ipairs(first == "Weapon" and { "WoodPickaxe", "WoodAxe" } or {}) do
			EquipmentService.Give(player, Equipment.Roll({ Base = tool, Rarity = 1, Level = 1 }), true)
		end
		Remotes.Effect:FireClient(player, "NewGear", { Item = item })
		return uid
	end
	return EquipmentService.Give(player, Equipment.Roll({ Base = base, Level = data.Level, Luck = Recipes.Luck[tier] + Professions.Bonus(data, "Smithing"), Least = Recipes.Least[tier] }, random))
end

-- Slepí tři kusy stejné rarity v jeden o stupeň vzácnější.
function EquipmentService.Fuse(player, uids, random)
	local data = PlayerData.Get(player)
	if not data or not nearBram(player) or type(uids) ~= "table" or #uids ~= Recipes.FuseCount then
		return false
	end
	local rarity, level, bases, seen = nil, 1, {}, {}
	for _, uid in ipairs(uids) do
		local item = type(uid) == "string" and data.Gears[uid]
		if not item or seen[uid] or rarity and item.Rarity ~= rarity then
			return false
		end
		seen[uid], rarity, level = true, item.Rarity, math.max(level, item.Level)
		table.insert(bases, item.Base)
	end
	if rarity >= #Equipment.Rarities then
		return false
	end
	if data.Slime < Recipes.FuseSlime then
		Economy.Popup(player, "Bram: No glue, no deal. You need snail slime", "warn")
		return false
	end
	random = random or math.random
	local base = bases[math.min(#bases, math.floor(random() * #bases) + 1)]
	-- Kouzla ze svitků přejdou na nový kus, pokud na něj patří a vejdou se.
	local made = Equipment.Roll({ Base = base, Level = level, Rarity = rarity + 1 }, random)
	local wasWorn = false
	for _, uid in ipairs(uids) do
		for _, magic in ipairs(data.Gears[uid].Magic or {}) do
			if not Scrolls.Problem(made, Equipment.Bases[base].Kind, magic) then
				made.Magic = made.Magic or {}
				table.insert(made.Magic, magic)
			end
		end
		wasWorn = wasWorn or data.Worn[Equipment.Bases[data.Gears[uid].Base].Kind] == uid
		remove(data, uid)
	end
	Economy.AddSupply(player, "Slime", -Recipes.FuseSlime)
	EquipmentService.Give(player, made)
	return true
end

-- Rozebere kus na čarovný prach, kterým se vylepšuje.
function EquipmentService.BreakDown(player, uid)
	local data = PlayerData.Get(player)
	local item = data and type(uid) == "string" and data.Gears[uid]
	if not item or not nearBram(player) then
		return false
	end
	remove(data, uid)
	local dust = Equipment.Dust(item)
	data.Dust += dust
	Economy.Popup(player, Equipment.Name(item) .. " turned into " .. dust .. " magic dust", "good")
	Economy.MarkDirty(player)
	return true
end

---------------------------------------------------------------- Velvet
function EquipmentService.Enchant(player, info)
	local data = PlayerData.Get(player)
	if not data or type(info) ~= "table" or type(info.Uid) ~= "string" or not nearVelvet(player) then
		return false
	end
	local item = data.Gears[info.Uid]
	local stat = item and type(info.Stat) == "number" and item.Stats[info.Stat]
	local coins, dust = nil, nil
	if stat then
		coins, dust = Equipment.EnchantCost(item, stat)
	end
	if not coins then
		return false
	end
	if data.Dust < dust then
		Economy.Popup(player, "Velvet: I need " .. (dust - data.Dust) .. " more magic dust", "warn")
		return false
	end
	if not pay(player, data, coins) then
		return false
	end
	data.Coins -= coins
	data.Dust -= dust
	stat[3] += 1
	Remotes.Effect:FireAllClients("Enchanted", { By = player })
	Economy.MarkDirty(player)
	return true
end

-- Svitky: nalezený se uloží, u Velvet se za mince a prach napíše na výbavu. Lepší místo = vyšší luck.
function EquipmentService.FindScroll(player, luck, random)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	local count = 0
	for _ in pairs(data.Scrolls) do
		count += 1
	end
	if count >= Scrolls.Carry then
		Economy.Popup(player, "You carry too many scrolls. Take some to Velvet", "warn")
		return nil
	end
	local scroll = Scrolls.Roll(luck, random)
	data.ScrollSerial += 1
	data.Scrolls["s" .. data.ScrollSerial] = scroll
	Economy.Popup(player, "You found a " .. Scrolls.Name(scroll):sub(1, 1):lower() .. Scrolls.Name(scroll):sub(2) .. "! Velvet can read it", "good")
	Remotes.Effect:FireClient(player, "NewScroll", { Scroll = scroll })
	Economy.MarkDirty(player)
	return scroll
end

-- info = { Uid, Scroll }
function EquipmentService.Write(player, info)
	local data = PlayerData.Get(player)
	if not data or type(info) ~= "table" or type(info.Uid) ~= "string" or type(info.Scroll) ~= "string" or not nearVelvet(player) then
		return false
	end
	local item, scroll = data.Gears[info.Uid], data.Scrolls[info.Scroll]
	if not item or not scroll then
		return false
	end
	local problem = Scrolls.Problem(item, Equipment.Bases[item.Base].Kind, scroll)
	if problem then
		Economy.Popup(player, "Velvet: " .. problem, "warn")
		return false
	end
	local coins, dust = Scrolls.WriteCost(scroll)
	if data.Dust < dust then
		Economy.Popup(player, "Velvet: I need " .. (dust - data.Dust) .. " more magic dust", "warn")
		return false
	elseif not pay(player, data, coins) then
		return false
	end
	data.Coins -= coins
	data.Dust -= dust
	data.Scrolls[info.Scroll] = nil
	item.Magic = item.Magic or {}
	table.insert(item.Magic, { Id = scroll.Id, Tier = scroll.Tier, Gains = scroll.Gains, Plus = 0 })
	Remotes.Effect:FireAllClients("Enchanted", { By = player })
	Economy.MarkDirty(player)
	return true
end

-- Zesílí kouzlo za prach, nebo ho spálí (Burn), aby udělalo místo jinému. info = { Uid, Index, Burn }
function EquipmentService.Magic(player, info)
	local data = PlayerData.Get(player)
	if not data or type(info) ~= "table" or type(info.Uid) ~= "string" or type(info.Index) ~= "number" or not nearVelvet(player) then
		return false
	end
	local item = data.Gears[info.Uid]
	local magic = item and item.Magic and item.Magic[info.Index]
	if not magic then
		return false
	end
	if info.Burn == true then
		table.remove(item.Magic, info.Index)
		if #item.Magic == 0 then
			item.Magic = nil
		end
		Economy.MarkDirty(player)
		return true
	end
	local dust = Scrolls.PlusCost(magic)
	if not dust then
		return false
	elseif data.Dust < dust then
		Economy.Popup(player, "Velvet: I need " .. (dust - data.Dust) .. " more magic dust", "warn")
		return false
	end
	data.Dust -= dust
	magic.Plus = (magic.Plus or 0) + 1
	Remotes.Effect:FireAllClients("Enchanted", { By = player })
	Economy.MarkDirty(player)
	return true
end

function EquipmentService.Start()
	-- Z bosse občas vypadne kus výbavy.
	Economy.OnEvent(function(player, kind)
		local data = kind == "Boss" and PlayerData.Get(player)
		if data and math.random() < 0.3 then
			EquipmentService.FindScroll(player, 2)
		end
		if data and math.random() < 0.15 then
			EquipmentService.Give(player, Equipment.Roll({ Level = data.Level, Luck = 2, Least = 2 }))
		end
	end)
	local owners = { ForgePrompt = "Bram", EnchantPrompt = "Velvet" }
	for tag, effect in pairs({ ForgePrompt = "OpenForge", EnchantPrompt = "OpenEnchant" }) do
		for _, prompt in ipairs(CollectionService:GetTagged(tag)) do
			prompt.Triggered:Connect(function(player)
				if tag == "ForgePrompt" and EquipmentService.Starter(player, "Weapon") then
					return -- poprvé dá Bram nováčkovi zbraň, kovat se bude příště
				end
				if not Economy.Refused(player, owners[tag]) then
					Remotes.Effect:FireClient(player, effect)
				end
			end)
		end
	end
end

return EquipmentService
