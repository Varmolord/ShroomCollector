-- Úly na obřích stromech: když strom padne, úl se rozbije, vyletí z něj včely a rozlije se med.
-- Med se sbírá do skleničky (Supplies.Jar). Kdo po něm šlape, lepí se.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local EnemyService = require(script.Parent:WaitForChild("EnemyService"))
local MushroomSpawner = require(script.Parent:WaitForChild("MushroomSpawner"))

local HiveService = {}

HiveService.Bees = { 4, 6 }
HiveService.Scoops = 2 -- kolik skleniček dá jedna louže
HiveService.PuddleSeconds = 240
HiveService.StickySeconds = 0.8
local PUDDLES = { { 0, 0, 7.5 }, { 6.5, 2.5, 5 }, { -4, 6, 4.4 } } -- posun a průměr louží
local CHASE_SECONDS = 25
local TICK = 0.25

local folder = nil
local puddles = {} -- [díl] = { Position, Radius, Left }

-- Kam úl dopadne: strom se překlopí, takže je od pařezu tak daleko, jak vysoko visel.
function HiveService.Landing(base, away, hive)
	local tall = hive.Y - base.Y
	return base + away * (tall + 2)
end

function HiveService.Scoop(player, body)
	local puddle = puddles[body]
	if not puddle then
		return false
	end
	if Economy.AddSupply(player, "Jar", -1) == 0 then
		Economy.Popup(player, "You need a honey jar. Nettie in the village sells them", "warn")
		return false
	end
	local item = Items.Get("BeeHoney")
	local value = math.random(item.MinValue, item.MaxValue)
	if not Economy.Collect(player, "BeeHoney", value) then
		Economy.AddSupply(player, "Jar", 1) -- plný batoh, sklenička se vrátí
		return false
	end
	Remotes.Effect:FireClient(player, "Collect", { Position = puddle.Position, Value = value, Id = "BeeHoney" })
	puddle.Left -= 1
	if puddle.Left <= 0 then
		puddles[body] = nil
		body:Destroy()
	else
		body.Size *= Vector3.new(1, 0.75, 0.75)
		puddle.Radius *= 0.75
	end
	return true
end

function HiveService.Spill(position, size)
	local ground, normal = MushroomSpawner.GroundAt(position.X, position.Z)
	if not ground then
		return nil
	end
	local body = Instance.new("Part")
	body.Name = "Honey"
	body.Shape = Enum.PartType.Cylinder
	body.Size = Vector3.new(0.35, size, size)
	-- Válec leží naplocho a kopíruje sklon země.
	local side = normal:Cross(Vector3.new(0, 0, 1)).Unit
	body.CFrame = CFrame.fromMatrix(ground + normal * 0.12, normal, side)
	body.Color, body.Material, body.Transparency, body.Reflectance = Color3.fromRGB(255, 172, 30), Enum.Material.Glass, 0.12, 0.08
	body.Anchored, body.CanCollide, body.CanTouch, body.CanQuery, body.CastShadow = true, false, false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText = "Scoop", "Spilled honey"
	prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0.7, 9, false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player)
		HiveService.Scoop(player, body)
	end)
	puddles[body] = { Position = ground, Radius = size / 2, Left = HiveService.Scoops }
	body.Parent = folder
	task.delay(HiveService.PuddleSeconds, function()
		if puddles[body] then
			puddles[body] = nil
			body:Destroy()
		end
	end)
	return body
end

-- Úl dopadl na zem. player = kdo strom pokácel, na toho jdou včely.
function HiveService.Break(player, position)
	local ground = MushroomSpawner.GroundAt(position.X, position.Z)
	if not ground then
		return 0
	end
	Remotes.Effect:FireAllClients("HiveBreak", { Position = ground })
	for _, info in ipairs(PUDDLES) do
		HiveService.Spill(ground + Vector3.new(info[1], 0, info[2]), info[3])
	end
	local came = EnemyService.Swarm(player, "Bee", ground, math.random(HiveService.Bees[1], HiveService.Bees[2]))
	if came > 0 then
		Economy.Popup(player, "The hive broke! The bees are coming for you", "warn")
		player:SetAttribute("Chased", true) -- nasadí si včelařský klobouk, když ho má
		task.delay(CHASE_SECONDS, function()
			player:SetAttribute("Chased", nil)
		end)
	end
	return came
end

function HiveService.IsSticky(position)
	for _, puddle in pairs(puddles) do
		if (puddle.Position.X - position.X) ^ 2 + (puddle.Position.Z - position.Z) ^ 2 < (puddle.Radius + 0.6) ^ 2 and math.abs(position.Y - puddle.Position.Y) < 5 then
			return true
		end
	end
	return false
end

function HiveService.Run()
	folder = Instance.new("Folder")
	folder.Name = "Honey"
	folder.Parent = workspace
	while true do
		task.wait(TICK)
		if next(puddles) then
			for _, player in ipairs(Players:GetPlayers()) do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root and HiveService.IsSticky(root.Position) then
					player:SetAttribute("Sticky", workspace:GetServerTimeNow() + HiveService.StickySeconds)
				end
			end
		end
	end
end

return HiveService
