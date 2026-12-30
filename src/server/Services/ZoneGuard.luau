-- Hlídá zamčené zóny a cestování. Bariéru vidí jen klient, server je pojistka proti obejití.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local ZoneGuard = {}

local TOLERANCE = 5 -- o kolik studů smí být hráč za hranicí kvůli zpoždění sítě
local TRAVEL_COOLDOWN = 3
local VILLAGE = CFrame.new(0, 5, 12)

local lastSafe = setmetatable({}, { __mode = "k" })
local lastTravel = setmetatable({}, { __mode = "k" })

local function findZone(id)
	for _, zone in ipairs(WorldMap.Zones) do
		if zone.Id == id then
			return zone
		end
	end
	return nil
end

local function groundHeight(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate") }
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -500, 0), params)
	return hit and hit.Position.Y or WorldMap.Height(x, z)
end

function ZoneGuard.Travel(player, id)
	local data = PlayerData.Get(player)
	local character = player.Character
	if not data or not character or not character.PrimaryPart or type(id) ~= "string" then
		return false
	end
	local target = VILLAGE
	if id ~= "Village" then
		local zone = findZone(id)
		if not zone or zone.Distance == 0 or not Economy.MeetsZone(player, zone) then
			return false
		end
		local x, z = WorldMap.Entrance(zone, 14)
		local position = Vector3.new(x, groundHeight(x, z) + 5, z)
		target = CFrame.lookAt(position, Vector3.new(zone.X, position.Y, zone.Z))
	end
	local now = os.clock()
	if now - (lastTravel[player] or -math.huge) < TRAVEL_COOLDOWN then
		return false
	end
	lastTravel[player] = now
	-- Okolí cíle se nejdřív načte, aby hráč nepropadl terénem.
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 5)
	end)
	if character.Parent then
		character:PivotTo(target)
	end
	return true
end

function ZoneGuard.Run()
	while true do
		task.wait(0.4)
		for _, player in ipairs(Players:GetPlayers()) do
			local data = PlayerData.Get(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if data and root then
				local position = root.Position
				local zone = WorldMap.ZoneNear(position.X, position.Z, 0)
				if not zone or data.Level >= zone.Level then
					lastSafe[player] = character:GetPivot()
				else
					local depth = zone.Radius - Vector3.new(position.X - zone.X, 0, position.Z - zone.Z).Magnitude
					if depth > TOLERANCE then
						character:PivotTo(lastSafe[player] or VILLAGE)
						Economy.MeetsZone(player, zone) -- ukáže, od jakého levelu se zóna otevře
					end
				end
			end
		end
	end
end

return ZoneGuard
