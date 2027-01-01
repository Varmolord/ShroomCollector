-- Házení kamínků: spočítá dráhu, zasáhne nepřítele, který stojí v cestě, a pamatuje si nejlepší žabky hráče.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Stones = require(Modules:WaitForChild("Stones"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local LeaderService = require(script.Parent:WaitForChild("LeaderService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local StoneService = {}

StoneService.Power = 0.35
local ready = setmetatable({}, { __mode = "k" })

-- Koho kamínek cestou trefí: cíl, úsek a čas v něm. Hledá jen do prvního dotyku s vodou.
local function target(piece)
	for step = 1, math.floor(piece.Time / 0.04) do
		local found = CombatService.Around(Stones.At(piece, step * 0.04), 0.8)[1]
		if found then
			return found, step * 0.04
		end
	end
	return nil
end

-- info = { Way = směr, Id = druh kamínku, Flat = jak plochý hod byl, Show = hráč se na hod dívá filmovou kamerou a výsledek uvidí na kartě }.
function StoneService.Throw(player, info, random)
	local data = PlayerData.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not root or not humanoid or humanoid.Health <= 0 or type(info) ~= "table" or not CombatService.IsDirection(info.Way) then
		return false
	end
	local id = Stones.Kinds[info.Id] and info.Id or "Pebble"
	local now = workspace:GetServerTimeNow()
	local flat = type(info.Flat) == "number" and info.Flat == info.Flat and math.clamp(info.Flat, 0, 1) or 0
	local way = Vector3.new(info.Way.X, 0, info.Way.Z)
	if now < (ready[player] or 0) or way.Magnitude < 0.05 or not data.Inventory[id] then
		return false
	elseif root.Position.Y > 600 then
		Economy.Popup(player, "There is no room to throw here", "warn")
		return false
	end
	ready[player] = now + Stones.Wait
	player:SetAttribute("Wait" .. id, ready[player])
	Economy.TakeOne(player, id) -- kdo hodil poslední, má prázdnou ruku (Hotbar.Settle)
	way = way.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, workspace.Terrain }
	params.RespectCanCollide = true
	local pieces, skips = Stones.Throw(root.Position + Vector3.new(0, 1, 0) + way * 1.5, way, flat, WorldMap.Height, WorldMap.WaterLevel, random or math.random, function(a, b)
		return workspace:Raycast(a, b - a, params) ~= nil
	end, id)
	local hit, at = target(pieces[1])
	if hit then
		pieces, skips = { pieces[1] }, 0
		pieces[1].Time, pieces[1].End = at, "Hit"
		task.delay(at, function()
			if hit.Body.Parent then
				CombatService.Strike(player, hit, StoneService.Power * Stones.Kinds[id].Power, { Push = 8, Direction = way })
			end
		end)
	end
	local last = pieces[#pieces]
	local meters = Stones.Meters(root.Position, Stones.At(last, last.Time))
	local far = data.Stats.Throw or 0
	if skips > 0 and meters > far then
		data.Stats.Throw = meters
	end
	Remotes.Effect:FireAllClients("Stone", { By = player, Id = id, Pieces = pieces, Skips = skips, Meters = meters, Best = far, Record = skips > 0 and meters > far })
	if skips > 0 then
		local record = skips > (data.Stats.Skips or 0)
		if record then
			data.Stats.Skips = skips
		end
		LeaderService.Add(player, "Skips", skips)
		local seconds = 0
		for _, piece in ipairs(pieces) do
			seconds += piece.Time
		end
		task.delay(seconds, function()
			if PlayerData.Get(player) and info.Show then
				Economy.AddXP(player, math.min(20, skips * 2))
			elseif PlayerData.Get(player) then
				Economy.Popup(player, skips .. (skips == 1 and " skip" or " skips") .. (record and "! Your new record" or skips >= 6 and "! Great throw" or ""), "good")
				Economy.AddXP(player, math.min(20, skips * 2))
			end
		end)
	end
	return true
end

return StoneService
