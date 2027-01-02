-- Založí places pro všechny kraje, které hra ještě nemá. Každý je kopie tohohle place a jmenuje se jako kraj, takže ho tunely samy najdou.
-- Spouští se ve spuštěné zveřejněné hře: F9, záložka Log, Server a dole do řádku:
-- require(game.ServerStorage.PlaceMaker).Run()
-- Předtím musí být u place zapnuté kopírování jako šablona (Creator Dashboard > Places > Permissions).
-- Krajinu si pak každý place postaví ve Studiu: require(game.ServerStorage.WorldBuilder:Clone()).Build("Frost")
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Places = require(Modules:WaitForChild("Places"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))

local PlaceMaker = {}

PlaceMaker.Pause = 3 -- sekundy mezi dvěma places, ať Roblox neodmítá

local function existing()
	local list = {}
	local pages = AssetService:GetGamePlacesAsync()
	while true do
		for _, item in ipairs(pages:GetCurrentPage()) do
			table.insert(list, { Name = item.Name, PlaceId = item.PlaceId })
		end
		if pages.IsFinished then
			return list
		end
		pages:AdvanceToNextPageAsync()
	end
end

-- Kraje, pro které hra zatím place nemá. Startovní kraj je tenhle place.
function PlaceMaker.Missing(list)
	local have, missing = {}, {}
	for _, item in ipairs(list) do
		local id = Places.Match(item.Name)
		if id then
			have[id] = true
		end
	end
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Id ~= Places.Start and not have[zone.Id] then
			table.insert(missing, zone)
		end
	end
	return missing
end

function PlaceMaker.Run()
	local missing = PlaceMaker.Missing(existing())
	if #missing == 0 then
		print("[PlaceMaker] Every region already has its place.")
		return 0
	end
	local made = 0
	for index, zone in ipairs(missing) do
		local ok, result = pcall(function()
			return AssetService:CreatePlaceAsync(zone.Name, game.PlaceId, zone.Name .. ", a region of Forest Exploration")
		end)
		if not ok then
			-- Další by dopadly stejně, nemá smysl zkoušet je všechny.
			warn("[PlaceMaker] " .. zone.Name .. " could not be created: " .. tostring(result))
			warn("[PlaceMaker] Check that this place may be copied as a template (Creator Dashboard > Places > Permissions).")
			break
		end
		made += 1
		print("[PlaceMaker] " .. index .. " / " .. #missing .. "  " .. zone.Name .. "  PlaceId " .. tostring(result) .. '  then in Studio: Build("' .. zone.Id .. '")')
		task.wait(PlaceMaker.Pause)
	end
	return made
end

return PlaceMaker
