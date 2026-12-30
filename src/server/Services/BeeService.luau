-- Včelí úly: hráč vybere med a rozzlobený roj ho chvíli pronásleduje. Utéct se dá sprintem nebo do vody.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Gear = require(Modules:WaitForChild("Gear"))
local Items = require(Modules:WaitForChild("Items"))
local Spawning = require(Modules:WaitForChild("Spawning"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local BeeService = {}

BeeService.AngrySeconds = 16
BeeService.Speed = 19 -- chůze je 16, sprint 25
BeeService.StingRange = 5
BeeService.StingEvery = 1.1
BeeService.StingDamage = 5
BeeService.GiveUpDistance = 75
local HONEY = { 1, 3 }
local TICK = 0.1

local swarms = {}
local folder = nil

-- Co roj udělá: "sting", "chase", nebo "leave", když hráč utekl, skočil do vody nebo včely vychladly.
function BeeService.Decide(distance, age, wet, ready)
	if age > BeeService.AngrySeconds or distance > BeeService.GiveUpDistance or wet then
		return "leave"
	elseif distance <= BeeService.StingRange then
		return ready and "sting" or "wait"
	end
	return "chase"
end

local function anger(player, position)
	for _, swarm in ipairs(swarms) do
		if swarm.Player == player then
			swarm.Start = os.clock() -- další úl včely jen rozzuří znovu
			return
		end
	end
	local body = Instance.new("Part")
	body.Name = "Bees"
	body.Size = Vector3.new(2, 2, 2)
	body.CFrame = CFrame.new(position)
	body.Anchored, body.CanCollide, body.CanTouch, body.CanQuery, body.Transparency = true, false, false, false, 1
	CollectionService:AddTag(body, "BeeSwarm")
	body.Parent = folder
	table.insert(swarms, { Player = player, Body = body, Position = position, Start = os.clock(), NextSting = os.clock() + 1 })
	player:SetAttribute("Chased", true)
end

local function setup(hive)
	local prompt = hive:FindFirstChildWhichIsA("ProximityPrompt", true)
	local honey = {}
	for _, item in ipairs(hive:GetChildren()) do
		if item:GetAttribute("Joint") == "Berries" then
			table.insert(honey, item)
		end
	end
	if not prompt then
		return
	end
	prompt.Triggered:Connect(function(player)
		if not prompt.Enabled then
			return
		end
		local item, picked = Items.Get("BeeHoney"), 0
		for _ = 1, math.random(HONEY[1], HONEY[2]) do
			local value = math.random(item.MinValue, item.MaxValue)
			if Economy.Collect(player, "BeeHoney", value) then
				picked += value
			end
		end
		if picked == 0 then
			return
		end
		local position = prompt.Parent.Position
		Remotes.Effect:FireClient(player, "Collect", { Position = position, Value = picked, Id = "BeeHoney" })
		anger(player, position)
		prompt.Enabled = false
		for _, part in ipairs(honey) do
			part.Transparency = 1
		end
		task.delay(Spawning.HiveRegrow, function()
			for _, part in ipairs(honey) do
				part.Transparency = 0
			end
			prompt.Enabled = true
		end)
	end)
end

local function update(swarm, now)
	local character = swarm.Player.Parent and swarm.Player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local goal = root.Position + Vector3.new(0, 1.5, 0)
	local offset = goal - swarm.Position
	local action = BeeService.Decide(offset.Magnitude, now - swarm.Start, root.Position.Y < WorldMap.WaterLevel + 1, now >= swarm.NextSting)
	if action == "leave" then
		return false
	elseif action == "sting" then
		swarm.NextSting = now + BeeService.StingEvery
		local data = PlayerData.Get(swarm.Player)
		local veil = data and Gear.Best(data.Owned, "Bees")
		local damage = BeeService.StingDamage / (veil and veil.Factor or 1)
		humanoid:TakeDamage(damage)
		Remotes.Effect:FireClient(swarm.Player, "Hurt", { Position = root.Position, Damage = math.ceil(damage) })
	elseif action == "chase" then
		swarm.Position += offset.Unit * math.min(offset.Magnitude, BeeService.Speed * TICK)
		swarm.Body.CFrame = CFrame.new(swarm.Position)
	end
	return true
end

function BeeService.Run()
	folder = Instance.new("Folder")
	folder.Name = "Bees"
	folder.Parent = workspace
	for _, hive in ipairs(CollectionService:GetTagged("BeeHive")) do
		setup(hive)
	end
	while true do
		task.wait(TICK)
		local now = os.clock()
		for index = #swarms, 1, -1 do
			local swarm = swarms[index]
			if not update(swarm, now) then
				swarm.Body:Destroy()
				if swarm.Player.Parent then
					swarm.Player:SetAttribute("Chased", nil)
				end
				table.remove(swarms, index)
			end
		end
	end
end

return BeeService
