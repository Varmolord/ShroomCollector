-- Rychlá lišta: co v ní může být, co jídlo umí a jak se věci rozloží do devíti slotů.
local Auras = require(script.Parent:WaitForChild("Auras"))
local Fishing = require(script.Parent:WaitForChild("Fishing"))
local Items = require(script.Parent:WaitForChild("Items"))

local Hotbar = {}

Hotbar.Size = 9
Hotbar.EatSeconds = 2 -- pauza mezi sousty
-- Kolik životů ovoce vrátí.
Hotbar.Heal = { Blueberry = 8, Acorn = 6, Plum = 12, Apple = 18, Pear = 20, Walnut = 22, Cherry = 45 }

-- Co se stane po snědení: { Heal } u ovoce, { Status } u hub s dobrým efektem. Nil = jíst se to nedá.
function Hotbar.Food(id)
	if type(id) ~= "string" then
		return nil
	elseif Hotbar.Heal[id] then
		return { Heal = Hotbar.Heal[id] }
	end
	local status = Items.IsMushroom(id) and Auras.StatusOf(id)
	return status and not Auras.IsBad(status) and { Status = status } or nil
end

function Hotbar.CanHold(id)
	return id == "Rod" or id == "Slime" or Hotbar.Food(id) ~= nil
end

function Hotbar.Count(state, id)
	if id == "Rod" then
		return Fishing.BestRod(state.Owned) and 1 or 0
	elseif id == "Slime" then
		return state.Slime or 0
	end
	local entry = state.Inventory[id]
	return entry and entry.Count or 0
end

-- Sem se samy zařadí jen věci, kterých není škoda. Houby si hráč musí do lišty dát z batohu.
local AUTO = { "Rod", "Slime" }
for _, id in ipairs(Items.GoodsOrder) do
	if Hotbar.Heal[id] then
		table.insert(AUTO, id)
	end
end

-- Vrací [slot] = { Id, Count, Pinned }. memory = kde co bylo minule, aby věci neskákaly z místa na místo.
function Hotbar.Layout(state, memory)
	local slots, placed = {}, {}
	for slot = 1, Hotbar.Size do
		local id = (state.Slots or {})[tostring(slot)]
		if id and Hotbar.CanHold(id) and not placed[id] then
			slots[slot] = { Id = id, Count = Hotbar.Count(state, id), Pinned = true }
			placed[id] = true
		end
	end
	local waiting = {}
	for _, id in ipairs(AUTO) do
		local count = Hotbar.Count(state, id)
		if count > 0 and not placed[id] then
			local old = memory[id]
			if old and not slots[old] then
				slots[old] = { Id = id, Count = count }
			else
				table.insert(waiting, { Id = id, Count = count })
			end
		end
	end
	for _, item in ipairs(waiting) do
		for slot = 1, Hotbar.Size do
			if not slots[slot] then
				slots[slot] = item
				memory[item.Id] = slot
				break
			end
		end
	end
	return slots
end

-- Přesune věc do slotu. Co v něm bylo, jde na její staré místo. Druhé kliknutí na stejný slot věc uvolní.
function Hotbar.Assign(saved, slot, id)
	if type(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > Hotbar.Size or not Hotbar.CanHold(id) then
		return false
	end
	local key, old = tostring(slot), nil
	for other, item in pairs(saved) do
		if item == id then
			old = other
		end
	end
	if old == key then
		saved[key] = nil
		return true
	end
	if old then
		saved[old] = saved[key]
	end
	saved[key] = id
	return true
end

return Hotbar
