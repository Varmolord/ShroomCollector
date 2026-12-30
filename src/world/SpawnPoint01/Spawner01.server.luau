-- Logika je ve ServerScriptService/Services/MushroomSpawner.
local Services = game:GetService("ServerScriptService"):WaitForChild("Services")
require(Services:WaitForChild("MushroomSpawner")).Start(script.Parent)
