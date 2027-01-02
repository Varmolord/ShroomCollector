-- Sliz: stopa za Shelbym, která pomalu zasychá a dá se nabrat do skleničky, výroba slizu a házení (i žaludem).
-- Kdo do slizu šlápne, zpomalí, ať je to hráč, nebo nepřítel.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Homes = require(Modules:WaitForChild("Homes"))
local Items = require(Modules:WaitForChild("Items"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Tosses = require(Modules:WaitForChild("Tosses"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local ForageService = require(script.Parent:WaitForChild("ForageService"))
local MushroomSpawner = require(script.Parent:WaitForChild("MushroomSpawner"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local SlimeService = {}

local TICK = 0.25
local LEFT = 60 -- jak dlouho hozený žalud leží na zemi

local folder = nil
local spots = {} -- [díl] = { Position, Radius, Ends }
local ready = setmetatable({}, { __mode = "k" })
local last = nil -- kde Shelby nechal poslední skvrnu

local function remove(body)
	spots[body] = nil
	body:Destroy()
end

-- Nabere sliz ze země do skleničky.
function SlimeService.Scoop(player, body)
	local spot = spots[body]
	if not spot then
		return false
	end
	if Economy.AddSupply(player, "Jar", -1) == 0 then
		Economy.Popup(player, "You need a glass jar", "warn")
		return false
	end
	local item = Items.Get("RawSlime")
	local value = math.random(item.MinValue, item.MaxValue)
	if not Economy.Collect(player, "RawSlime", value) then
		Economy.AddSupply(player, "Jar", 1)
		return false
	end
	Remotes.Effect:FireClient(player, "Collect", { Position = spot.Position, Value = value, Id = "RawSlime" })
	remove(body)
	return true
end

-- Kaluž na zemi. Zasychání kreslí klient (Ui/Toss) podle atributů.
function SlimeService.Spot(position, normal, radius, seconds, scoop)
	normal = normal or Vector3.new(0, 1, 0)
	local body = Instance.new("Part")
	body.Name, body.Shape = "Slime", Enum.PartType.Cylinder
	body.Size = Vector3.new(0.22, radius * 2, radius * 2)
	local side = math.abs(normal.Z) > 0.9 and Vector3.new(1, 0, 0) or normal:Cross(Vector3.new(0, 0, 1)).Unit
	body.CFrame = CFrame.fromMatrix(position + normal * 0.07, normal, side)
	body.Color, body.Material, body.Transparency = Tosses.Kinds.Slime.Color, Enum.Material.Glass, 0.25
	body.Anchored, body.CanCollide, body.CanTouch, body.CanQuery, body.CastShadow = true, false, false, false, false
	local now = workspace:GetServerTimeNow()
	body:SetAttribute("Born", now)
	body:SetAttribute("Ends", now + seconds)
	body:SetAttribute("Radius", radius)
	spots[body] = { Position = position, Radius = radius, Ends = now + seconds }
	body.Parent = folder
	CollectionService:AddTag(body, "SlimeSpot")
	if scoop then
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText, prompt.ObjectText = "Scoop", "Shelby's slime"
		prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0.7, 6, false
		prompt.Parent = body
		prompt.Triggered:Connect(function(player)
			SlimeService.Scoop(player, body)
		end)
	end
	return body
end

-- Shelby se pohnul. state = { X, Z, FaceX, FaceZ, Moving }.
function SlimeService.Follow(state)
	if not state.Moving then
		return nil
	end
	local trail = Tosses.Trail
	local x, z = state.X - state.FaceX * trail.Behind, state.Z - state.FaceZ * trail.Behind
	if last and (last.X - x) ^ 2 + (last.Z - z) ^ 2 < trail.Step ^ 2 then
		return nil
	end
	last = { X = x, Z = z, Count = (last and last.Count or 0) + 1 }
	local ground, normal = MushroomSpawner.GroundAt(x, z)
	-- Nabrat jde každá třetí skvrna, jinak by se nabídky překrývaly.
	return ground and SlimeService.Spot(ground, normal, trail.Radius, trail.Seconds, last.Count % 3 == 0) or nil
end

-- Stojí na slizu? Vrací kaluž.
function SlimeService.At(position)
	for _, spot in pairs(spots) do
		if (spot.Position.X - position.X) ^ 2 + (spot.Position.Z - position.Z) ^ 2 < (spot.Radius + 0.4) ^ 2 and math.abs(position.Y - spot.Position.Y) < 5 then
			return spot
		end
	end
	return nil
end

-- Hráč si přečetl ukradený recept: od teď umí sliz vyrábět.
function SlimeService.Learn(player)
	local data = PlayerData.Get(player)
	if not data or not data.Inventory.StolenRecipe then
		return false
	elseif data.Recipes.Slime then
		Economy.Popup(player, "You know this recipe by heart already", "info")
		return false
	end
	Economy.TakeOne(player, "StolenRecipe")
	data.Recipes.Slime = true
	Economy.Popup(player, "You can make snail slime now", "good")
	Economy.MarkDirty(player)
	return true
end

function SlimeService.Make(player)
	local data = PlayerData.Get(player)
	if not data or not data.Recipes.Slime then
		return false
	end
	for _, need in ipairs(Tosses.Recipe.Items) do
		local entry = data.Inventory[need[1]]
		if not entry or entry.Count < need[2] then
			Economy.Popup(player, "You don't have everything you need for this", "warn")
			return false
		end
	end
	if Economy.AddSupply(player, "Slime", Tosses.Recipe.Gives) == 0 then
		Economy.Popup(player, "You can't carry any more of that", "warn")
		return false
	end
	for _, need in ipairs(Tosses.Recipe.Items) do
		Economy.Take(player, need[1], need[2])
	end
	Economy.AddXP(player, 6)
	Economy.Popup(player, "You made " .. Tosses.Recipe.Gives .. " jars of snail slime", "good")
	Economy.MarkDirty(player)
	return true
end

-- Šperháky: z hřebíků a větvičky rovnou v batohu.
function SlimeService.MakeLockpick(player)
	local data = PlayerData.Get(player)
	local recipe = Homes.Recipe
	if not data then
		return false
	end
	for _, need in ipairs(recipe.Items) do
		if (data.Inventory[need[1]] and data.Inventory[need[1]].Count or 0) < need[2] then
			Economy.Popup(player, "You don't have everything you need for this", "warn")
			return false
		end
	end
	for _, need in ipairs(recipe.Supplies) do
		if Supplies.Count(data, need[1]) < need[2] then
			Economy.Popup(player, "You don't have everything you need for this", "warn")
			return false
		end
	end
	if Economy.AddSupply(player, "Lockpick", recipe.Gives) == 0 then
		Economy.Popup(player, "You can't carry any more of that", "warn")
		return false
	end
	for _, need in ipairs(recipe.Items) do
		Economy.Take(player, need[1], need[2])
	end
	for _, need in ipairs(recipe.Supplies) do
		Economy.AddSupply(player, need[1], -need[2])
	end
	Economy.Popup(player, "You made " .. recipe.Gives .. " lockpicks", "good")
	return true
end

---------------------------------------------------------------- hod
local function land(player, id, position, normal)
	local kind = Tosses.Kinds[id]
	if kind.Seconds then
		SlimeService.Spot(position, normal, kind.Radius, kind.Seconds)
		return
	end
	local hit = CombatService.Around(position, kind.Radius, player)[1]
	if hit then
		CombatService.Strike(player, hit, kind.Power, { Push = 6, From = position })
	elseif WorldMap.Height(position.X, position.Z) >= WorldMap.WaterLevel then
		ForageService.Drop(id, position, LEFT) -- kdo se netrefil, může si pro něj dojít
	end
end

-- info = { Id, To = kam hráč mířil }.
function SlimeService.Toss(player, info)
	local data = PlayerData.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local kind = type(info) == "table" and type(info.Id) == "string" and Tosses.Kinds[info.Id]
	local to = kind and info.To
	if not data or not root or not humanoid or humanoid.Health <= 0 or typeof(to) ~= "Vector3" or to ~= to or (to - root.Position).Magnitude > 400 then
		return false
	end
	local id, now = info.Id, workspace:GetServerTimeNow()
	local has = id == "Slime" and data.Slime > 0 or id ~= "Slime" and data.Inventory[id] ~= nil
	if not has or now < (ready[player] or 0) or player:GetAttribute("Bubble") then
		return false
	elseif CombatService.Peaceful(player) then
		Economy.Popup(player, "Nobody throws things by a campfire", "warn")
		return false
	end
	local from = root.Position + Vector3.new(0, 1.6, 0)
	to = Tosses.Clamp(id, root.Position, to)
	if not to then
		return false
	end
	ready[player] = now + Tosses.Wait
	if id == "Slime" then
		Economy.AddSupply(player, "Slime", -1)
	else
		Economy.TakeOne(player, id)
	end
	Economy.MarkDirty(player)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide, params.IgnoreWater = true, false
	local speed, time = Tosses.Arc(id, from, to)
	local position, flight, normal = Tosses.Land(from, speed, time, function(a, b)
		return workspace:Raycast(a, b - a, params)
	end)
	Remotes.Effect:FireAllClients("Toss", { By = player, Id = id, From = from, Speed = speed, Time = flight, To = position })
	task.delay(flight, function()
		-- Ze stěny sliz steče na zem pod ní.
		if normal and normal.Y < 0.5 then
			local down = workspace:Raycast(position + normal * 0.6, Vector3.new(0, -60, 0), params)
			position, normal = down and down.Position or position, down and down.Normal or nil
		end
		land(player, id, position, normal)
	end)
	return true
end

function SlimeService.Step(now)
	for body, spot in pairs(spots) do
		if now >= spot.Ends then
			remove(body)
		elseif spot.Radius > 3 then
			for _, target in ipairs(CombatService.Around(spot.Position, spot.Radius)) do
				CombatService.Affect(target, "Slow", 1)
			end
		end
	end
	if next(spots) then
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and SlimeService.At(root.Position) then
				player:SetAttribute("Slimed", now + Tosses.SlowSeconds)
			end
		end
	end
end

function SlimeService.Run()
	folder = Instance.new("Folder")
	folder.Name = "Slime"
	folder.Parent = workspace
	while true do
		task.wait(TICK)
		SlimeService.Step(workspace:GetServerTimeNow())
	end
end

return SlimeService
