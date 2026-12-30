local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local remote = ReplicatedStorage.Remotes:WaitForChild("GetShroomDex")

-- Pošli požadavek na data
remote:FireServer()

-- Když server odpoví
remote.OnClientEvent:Connect(function(dexData)
	print("📘 Obdržen ShroomDex:")
	for id, unlocked in pairs(dexData) do
		print("-", id, unlocked and "✅ objeveno" or "❌ neznámé")
	end

	-- Tady by se normálně načetlo GUI
	-- TODO: zobrazit do ScrollFrame atd.
end)
