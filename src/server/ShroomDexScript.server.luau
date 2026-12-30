local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local ShroomDexHandler = require(game.ReplicatedStorage.Modules:WaitForChild("ShroomDexHandler"))
local remote = ReplicatedStorage.Remotes:WaitForChild("GetShroomDex")

remote.OnServerEvent:Connect(function(player)
	local dex = ShroomDexHandler.Get(player)
	remote:FireClient(player, dex)
end)
