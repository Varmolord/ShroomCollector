-- InventoryHandler.lua
local InventoryHandler = {}

-- Cache na paměťový inventář
local inventories = {}

local function getPlayerInventory(player)
	if not inventories[player] then
		inventories[player] = {}
		print("🆕 Nový inventář vytvořen pro:", player.Name)
	end
	return inventories[player]
end

function InventoryHandler.Add(player, mushroomId, amount)
	assert(typeof(player) == "Instance" and player:IsA("Player"), "❌ Neplatný hráč")
	assert(typeof(mushroomId) == "string", "❌ mushroomId musí být string")
	amount = amount or 1

	local inv = getPlayerInventory(player)
	inv[mushroomId] = (inv[mushroomId] or 0) + amount
	local CollectSound = game:GetService("ReplicatedStorage"):FindFirstChild("Assets"):FindFirstChild("Sounds"):WaitForChild("Collect")
	if CollectSound and CollectSound:IsA("Sound") then
		CollectSound:Play()
	end
	print("➕", player.Name, "získal:", mushroomId, "(x" .. amount .. ") – Celkem:", inv[mushroomId])
end

function InventoryHandler.Remove(player, mushroomId, amount)
	assert(typeof(player) == "Instance" and player:IsA("Player"), "❌ Neplatný hráč")
	assert(typeof(mushroomId) == "string", "❌ mushroomId musí být string")
	amount = amount or 1

	local inv = getPlayerInventory(player)
	if not inv[mushroomId] then
		print("⚠️", player.Name, "nemá žádné:", mushroomId)
		return false
	end

	if inv[mushroomId] <= amount then
		print("➖", player.Name, "ztratil všechny:", mushroomId)
		inv[mushroomId] = nil
	else
		inv[mushroomId] -= amount
		print("➖", player.Name, "ztratil:", mushroomId, "(x" .. amount .. ") – Zbývá:", inv[mushroomId])
	end

	return true
end

function InventoryHandler.Get(player)
	print("📦 Inventář hráče:", player.Name)
	return getPlayerInventory(player)
end

function InventoryHandler.GetAmount(player, mushroomId)
	local inv = getPlayerInventory(player)
	local amount = inv[mushroomId] or 0
	print("🔎", player.Name, "má:", mushroomId, "(x" .. amount .. ")")
	return amount
end

function InventoryHandler.Has(player, mushroomId)
	local inv = getPlayerInventory(player)
	local has = inv[mushroomId] ~= nil
	print("❓", player.Name, "má", mushroomId .. "?", has and "✅ Ano" or "❌ Ne")
	return has
end

game.Players.PlayerRemoving:Connect(function(player)
	inventories[player] = nil
	print("🗑️ Inventář odstraněn pro hráče:", player.Name)
end)

return InventoryHandler
