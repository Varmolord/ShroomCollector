-- Obchodníci si sami vyrábějí zboží a odkládají ho kolem sebe (viz Wares.Shops). Kdo k němu přijde, koupí konkrétní kus rovnou tam.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Wares = require(Modules:WaitForChild("Wares"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local WaresService = {}

local stands = {} -- [obchodník] = { House, Model, Slots = { [místo] = { Good, Model, At } } }
WaresService.Stands = stands

-- Level, pro který se vyrábí: náhodný hráč na serveru, ať je na stojanu něco pro každého.
local function level()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local data = PlayerData.Get(player)
		if data then
			table.insert(list, data.Level)
		end
	end
	return #list > 0 and list[math.random(1, #list)] or 1
end

local function clear(stand, slot)
	local entry = stand.Slots[slot]
	if entry and entry.Model then
		entry.Model:Destroy()
	end
	stand.Slots[slot] = nil
end

-- Kam příští kus přijde: na volné místo, nebo místo toho, co tam visí nejdéle (toho si odnesl pocestný).
function WaresService.NextSlot(id)
	local stand, oldest = stands[id], nil
	for index in ipairs(Wares.Shops[id].Slots) do
		local entry = stand.Slots[index]
		if not entry then
			return index
		elseif not oldest or entry.At < stand.Slots[oldest].At then
			oldest = index
		end
	end
	return oldest
end

function WaresService.Buy(player, id, slot)
	local stand, data = stands[id], PlayerData.Get(player)
	local entry = stand and data and stand.Slots[slot]
	if not entry or Economy.Refused(player, id) then
		return false
	end
	local good = entry.Good
	if data.Coins < good.Cost then
		Economy.Popup(player, "You need " .. (good.Cost - data.Coins) .. " more coins", "warn")
		return false
	end
	if good.Item then
		if not EquipmentService.Give(player, table.clone(good.Item)) then
			return false
		end
	elseif not Economy.Put(player, good.Id, 1, math.floor(good.Cost / 1.5)) then
		Economy.Popup(player, "Your backpack is full. Make some room first", "warn")
		return false
	else
		Economy.Popup(player, "You bought the " .. Wares.Name(good.Id), "good")
	end
	data.Coins -= good.Cost
	Economy.MarkDirty(player)
	clear(stand, slot)
	return true
end

-- Vystaví hotový kus.
function WaresService.Put(id, slot, good)
	local stand, shop = stands[id], Wares.Shops[id]
	clear(stand, slot)
	local look = Wares.Look(good)
	local entry = { Good = good, At = os.clock() }
	stand.Slots[slot] = entry
	local at = stand.House * shop.Slots[slot].At
	local model = Wares.Build(look)
	if model then
		model.Name = "Ware"
		local size = Wares.Place(model, CFrame.new(), Wares.SizeOf(id, look))
		local spot = stand.House * Wares.Spot(id, slot, look, size)
		at = CFrame.new(spot.Position)
		for _, item in ipairs(model:GetDescendants()) do
			if item:IsA("BasePart") then
				item.CFrame = spot * item.CFrame
			end
		end
	else
		model = Instance.new("Model")
	end
	local anchor = Instance.new("Part")
	anchor.Name = "Prompt"
	anchor.Size, anchor.CFrame, anchor.Transparency = Vector3.new(1.4, 1.6, 1.2), at, 1
	anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = true, false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Buy " .. Wares.Name(look) .. " for"
	prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0.4, 8, false
	prompt:SetAttribute("Cost", good.Cost)
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(player)
		WaresService.Buy(player, id, slot)
	end)
	anchor.Parent = model
	entry.Model = model
	model.Parent = stand.Model
	return entry
end

-- Jedno kolo práce: napřed se řekne, co vzniká a kam to přijde (klient to hraje), pak to na stojanu opravdu je.
local function work(id)
	local shop = Wares.Shops[id]
	while true do
		local good, slot = Wares.Roll(id, level()), WaresService.NextSlot(id)
		local stand = stands[id]
		stand.Model:SetAttribute("Work", Wares.Look(good))
		stand.Model:SetAttribute("Slot", slot)
		stand.Model:SetAttribute("WorkAt", workspace:GetServerTimeNow())
		task.wait(shop.Done)
		WaresService.Put(id, slot, good)
		task.wait(shop.Every - shop.Done)
	end
end

function WaresService.Start()
	for _, model in ipairs(CollectionService:GetTagged("Wares")) do
		local id = model:GetAttribute("Shop")
		if Wares.Shops[id] then
			stands[id] = { House = model:GetAttribute("House"), Model = model, Slots = {} }
			-- Pár kusů už mají hotových.
			for slot = 1, Wares.Shops[id].First do
				WaresService.Put(id, slot, Wares.Roll(id, slot * 3))
			end
			task.spawn(work, id)
		end
	end
end

return WaresService
