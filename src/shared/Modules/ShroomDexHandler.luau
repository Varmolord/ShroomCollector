local ShroomDexHandler = {}

local Remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local Players = game:GetService("Players")
local PlayerConfigs = require(game.ReplicatedStorage.Modules:WaitForChild("PlayerConfigs"))

local notifyEvent = Remotes:WaitForChild("NotifyNewMushroom")

-- 🧠 Vnitřní paměť hráčů
local dexData = {}

function ShroomDexHandler.Get(player)
	local userId = player.UserId
	dexData[userId] = dexData[userId] or {}
	return dexData[userId]
end

function ShroomDexHandler.Has(player, mushroomId)
	local dex = ShroomDexHandler.Get(player)
	return dex[mushroomId] == true
end

function ShroomDexHandler.Add(player, mushroomId)
	local dex = ShroomDexHandler.Get(player)
	if dex[mushroomId] then
		-- ❌ Už objeveno
		return false
	end

	dex[mushroomId] = true
	print("📘 [ShroomDex] Nově objevená houba:", mushroomId, "hráčem:", player.Name)

	-- 🎁 ODMĚNY
	local config = PlayerConfigs:Get(player)
	local coinReward = 100
	local xpReward = 1000

	if config then
		config.Coins = (config.Coins or 0) + coinReward
		config.XP = (config.XP or 0) + xpReward

		print("💰", player.Name, "získal", coinReward, "coinů za objevení houby:", mushroomId)
		print("✨", player.Name, "získal", xpReward, "XP za objevení houby:", mushroomId)
	end

	-- 📢 Notifikace hráči
	notifyEvent:FireClient(player, mushroomId, coinReward, xpReward)

	return true
end

return ShroomDexHandler
