-- Výbava hráče: nové kusy, nasazování, výroba a slepování u Brama, vylepšování u Velvet.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Premium = require(Modules:WaitForChild("Premium"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Interiors = require(Modules:WaitForChild("Interiors"))
local Items = require(Modules:WaitForChild("Items"))
local Professions = require(Modules:WaitForChild("Professions"))
local Recipes = require(Modules:WaitForChild("Recipes"))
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

-- Dá hráči kus výbavy. První kus svého druhu si rovnou oblékne. Vrací jeho uid, nebo nil, když už nemá místo.
-- Kolik kusů výbavy hráč uveze.
function EquipmentService.Room(player)
	return Equipment.Max + (Economy.HasPass(player, "BigChest") and Premium.ExtraGear or 0)
end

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
	local worn = Equipment.Worn(data, kind)
	-- Větší batoh si hráč nasadí rovnou, menší nebo stejný zůstane v batohu jako věc.
	local bigger = kind == "Pack" and worn ~= nil and Equipment.Space(item) > Equipment.Space(worn)
	if not worn or bigger then
		data.Worn[kind] = uid
	end
	if kind == "Pack" and not quiet then
		Economy.Popup(player, data.Worn[kind] == uid and "You put on a bigger backpack! +" .. Equipment.Space(item) .. " space" or "Your backpack is bigger. The new one is in your bag", "info")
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
	data.Worn[kind] = data.Worn[kind] ~= uid and uid or nil
	Economy.MarkDirty(player)
	return true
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
	local root = rootOf(player)
	return root ~= nil and math.abs(root.Position.Y - Interiors.Origin("Smithy").Y) < 30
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
	if not data or not recipe or not nearBram(player) then
		return false
	end
	if data.Level < Equipment.Bases[base].Level then
		Economy.Popup(player, "Bram: Come back at level " .. Equipment.Bases[base].Level .. ". This one bites", "warn")
		return false
	end
	local missing = EquipmentService.Missing(data, recipe)
	if missing then
		Economy.Popup(player, "Bram: I still need more of this: " .. missing, "warn")
		return false
	end
	if countOf(data) >= EquipmentService.Room(player) then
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
		Economy.Popup(player, "Bram: No glue, no deal. Shelby sells snail slime", "warn")
		return false
	end
	random = random or math.random
	local base = bases[math.min(#bases, math.floor(random() * #bases) + 1)]
	local wasWorn = false
	for _, uid in ipairs(uids) do
		wasWorn = wasWorn or data.Worn[Equipment.Bases[data.Gears[uid].Base].Kind] == uid
		remove(data, uid)
	end
	Economy.AddSupply(player, "Slime", -Recipes.FuseSlime)
	EquipmentService.Give(player, Equipment.Roll({ Base = base, Level = level, Rarity = rarity + 1 }, random))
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
		Economy.Popup(player, "Velvet: I need " .. (dust - data.Dust) .. " more magic dust. Bram makes it from old gear", "warn")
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

function EquipmentService.Start()
	-- Z bosse občas vypadne kus výbavy.
	Economy.OnEvent(function(player, kind)
		local data = kind == "Boss" and PlayerData.Get(player)
		if data and math.random() < 0.15 then
			EquipmentService.Give(player, Equipment.Roll({ Level = data.Level, Luck = 2, Least = 2 }))
		end
	end)
	for tag, effect in pairs({ ForgePrompt = "OpenForge", EnchantPrompt = "OpenEnchant" }) do
		for _, prompt in ipairs(CollectionService:GetTagged(tag)) do
			prompt.Triggered:Connect(function(player)
				Remotes.Effect:FireClient(player, effect)
			end)
		end
	end
end

return EquipmentService
