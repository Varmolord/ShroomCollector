-- Zvláštní místa a počasí v krajích: poklady a hnízda, zvon přání, léčivé prameny, bouře, padající kameny a hvězdy,
-- zakopané poklady na pláži a v poušti a bludičky v bažině.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local Materials = require(Modules:WaitForChild("Materials"))
local Places = require(Modules:WaitForChild("Places"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Weather = require(Modules:WaitForChild("Weather"))
local Wonders = require(Modules:WaitForChild("Wonders"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local BanditService = require(script.Parent:WaitForChild("BanditService"))
local ChestService = require(script.Parent:WaitForChild("ChestService"))
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local EnemyService = require(script.Parent:WaitForChild("EnemyService"))
local ForageService = require(script.Parent:WaitForChild("ForageService"))
local MushroomSpawner = require(script.Parent:WaitForChild("MushroomSpawner"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local WonderService = {}

local ROOF = 600
local GAS = { Reach = 6.5, Again = 9 }
WonderService.Dig = { Most = 2, Every = { 40, 75 }, Near = { 34, 90 }, Lifetime = 420, Zones = { Beach = true } }
WonderService.Wisp = { Hops = 6, Every = { 80, 160 }, Reach = 13, Step = { 22, 32 }, Lifetime = 150 }

local folder = nil
local rungAt = setmetatable({}, { __mode = "k" })
local gasAt = setmetatable({}, { __mode = "k" })
local digs, wisps = {}, {}
local nextDig, nextWisp = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local forecast = {} -- [kraj] = { Next, Until, Drop }

local function between(range)
	return range[1] + math.random() * (range[2] - range[1])
end

local function wait_(left)
	return left > 3600 and math.ceil(left / 3600) .. " h" or math.ceil(left / 60) .. " min"
end

-- Hráči, kteří jsou venku. { Player, Root, Humanoid, Data, Zone }
local function outside()
	local result = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local data = PlayerData.Get(player)
		if root and humanoid and humanoid.Health > 0 and data and root.Position.Y < ROOF then
			table.insert(result, { Player = player, Root = root, Humanoid = humanoid, Data = data, Zone = WorldMap.ZoneAt(root.Position.X, root.Position.Z).Id })
		end
	end
	return result
end

---------------------------------------------------------------- poklady, hnízda a zvon
function WonderService.Open(player, id)
	local spot, data = Wonders.Get(id), PlayerData.Get(player)
	local loot = spot and Wonders.Kinds[spot.Kind].Loot
	if not data or not loot then
		return false
	end
	if spot.Kind == "BanditCamp" and BanditService.Recover(player) then
		return true
	end
	local left = (data.Chests[id] or -math.huge) + Wonders.LootSeconds - os.time()
	if left > 0 then
		Economy.Popup(player, "It's empty. Come back in " .. wait_(left), "info")
		return false
	end
	if loot.Egg then
		if not PetService.GiveEgg(player, loot.Egg) then
			Economy.Popup(player, "You carry too many eggs already", "warn")
			return false
		end
	elseif not ChestService.Reward(player, loot.Chest) then
		return false
	end
	data.Chests[id] = os.time()
	if loot.Chest then
		Remotes.Effect:FireClient(player, "ChestOpen", { Position = Vector3.new(spot.X, spot.Height + 3, spot.Z) })
	end
	return true
end

function WonderService.Ring(player, position)
	local now = os.clock()
	Remotes.Effect:FireAllClients("Bell", { Position = position })
	if now < (rungAt[player] or -math.huge) + Wonders.Bell.Seconds then
		Economy.Popup(player, "The bell sings, but it already gave you a wish. Try it again later", "info")
		return false
	end
	rungAt[player] = now
	AuraService.Give(player, "Golden")
	Economy.Popup(player, "Your wish was heard! Mushrooms are worth more for a while", "good")
	return true
end

---------------------------------------------------------------- počasí
-- Kruhy, do kterých za chvíli něco spadne: jeden míří na hráče, ostatní kolem něj.
function WonderService.Aim(root, rain, random)
	random = random or math.random
	local circles = {}
	for index = 1, rain.Count do
		local x, z
		if index == 1 then
			local lead = root.AssemblyLinearVelocity * 0.6
			x, z = root.Position.X + lead.X + (random() - 0.5) * 5, root.Position.Z + lead.Z + (random() - 0.5) * 5
		else
			local angle, distance = random() * math.pi * 2, 10 + random() * 26
			x, z = root.Position.X + math.cos(angle) * distance, root.Position.Z + math.sin(angle) * distance
		end
		local ground = MushroomSpawner.GroundAt(x, z)
		if ground and math.abs(ground.Y - root.Position.Y) < 40 then
			table.insert(circles, { Shape = "Circle", Position = ground, Radius = rain.Radius })
		end
	end
	return circles
end

local function land(circles, rain)
	for _, circle in ipairs(circles) do
		for _, target in ipairs(outside()) do
			local offset = target.Root.Position - circle.Position
			if offset.X ^ 2 + offset.Z ^ 2 < rain.Radius ^ 2 and math.abs(offset.Y) < 9 then
				local dealt = CombatService.Hurt(target.Player, target.Humanoid, target.Humanoid.MaxHealth * rain.Damage)
				if dealt > 0 then
					Remotes.Effect:FireClient(target.Player, "Hurt", { Position = target.Root.Position, Damage = dealt })
				end
			end
		end
		for _, drop in ipairs(rain.Drop) do
			if math.random() < drop[2] then
				ForageService.Drop(drop[1], circle.Position, 40)
				break
			end
		end
	end
end

local function rainOn(zone, info)
	local rain = info.Rain
	for _, target in ipairs(outside()) do
		if target.Zone == zone and not EnemyService.IsSafe(target.Root.Position.X, target.Root.Position.Z) then
			local circles = WonderService.Aim(target.Root, rain)
			if #circles > 0 then
				Remotes.Effect:FireAllClients("Danger", { Shapes = circles, Seconds = rain.Warn, Color = rain.Color, Rock = rain.Size })
				task.delay(rain.Warn, land, circles, rain)
			end
		end
	end
end

local function tell(zone, text, kind)
	for _, target in ipairs(outside()) do
		if target.Zone == zone then
			Economy.Popup(target.Player, text, kind)
		end
	end
end

local function weather(now)
	for zone, info in pairs(Weather.List) do
		if Places.Has(zone) then
			local state = forecast[zone]
			if not state then
				state = { Next = now + between(info.Every) * 0.5 }
				forecast[zone] = state
			end
			if state.Until then
				if now >= state.Until then
					state.Until, state.Next = nil, now + between(info.Every)
					tell(zone, info.Stop, "good")
					if info.Kind == "Sandstorm" then
						for _, target in ipairs(outside()) do
							if target.Zone == zone then
								WonderService.Bury(target.Root.Position)
								WonderService.Bury(target.Root.Position)
							end
						end
					end
				elseif info.Rain and now >= state.Drop then
					state.Drop = now + info.Rain.Every
					rainOn(zone, info)
				end
			elseif now >= state.Next then
				local anyone = false
				for _, target in ipairs(outside()) do
					anyone = anyone or target.Zone == zone
				end
				if anyone then
					state.Until, state.Drop = now + info.Seconds, now + 2.5
					workspace:SetAttribute(Weather.Key(zone), workspace:GetServerTimeNow() + info.Seconds)
					tell(zone, info.Start, "warn")
				end
			end
		end
	end
end

---------------------------------------------------------------- zakopané poklady
-- Co je pod křížem: většinou drobnost z kraje, občas zásoba, výjimečně mapa k pokladu.
function WonderService.DigLoot(zone, level, random)
	random = random or math.random
	local roll = random()
	if roll < 0.04 then
		return { Supply = "Map", Count = 1 }
	elseif roll < 0.22 then
		return { Supply = ({ "Rope", "Nails", "Slime", "Pot" })[math.min(4, math.floor(random() * 4) + 1)], Count = 1 }
	elseif roll < 0.6 then
		return { Coins = math.floor((12 + level * 5) * (0.7 + random() * 0.6)) }
	end
	return { Item = zone == "Beach" and (random() < 0.5 and "CoralPiece" or "Stone") or (random() < 0.5 and "Copper" or "Iron"), Count = 2 }
end

local function dig(player, spot)
	local data = PlayerData.Get(player)
	if spot.Taken or not data then
		return
	end
	local loot = WonderService.DigLoot(spot.Zone, data.Level)
	if loot.Item then
		local got = 0
		for _ = 1, loot.Count do
			got += Economy.Collect(player, loot.Item, Materials.List[loot.Item].Value) and 1 or 0
		end
		if got == 0 then
			return -- plný batoh, poklad počká
		end
		Economy.Popup(player, "You dug up " .. got .. "x " .. Items.Get(loot.Item).Name:lower(), "good")
	elseif loot.Supply then
		if Economy.AddSupply(player, loot.Supply, loot.Count) == 0 then
			return
		end
		Economy.Popup(player, "You dug up: " .. Supplies.List[loot.Supply].Name:lower(), "good")
	else
		Economy.AddCoins(player, loot.Coins)
		Economy.Popup(player, "You dug up an old purse with " .. loot.Coins .. " coins", "good")
	end
	spot.Taken = true
	Economy.AddXP(player, 10 + data.Level * 2)
	Remotes.Effect:FireAllClients("Dug", { Position = spot.Body.Position })
	spot.Body:Destroy()
end

local function part(parent, properties)
	local item = Instance.new("Part")
	item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch = true, false, false, false
	for name, value in pairs(properties) do
		item[name] = value
	end
	item.Parent = parent
	return item
end

-- Zahrabe poklad někde poblíž a označí ho křížem.
function WonderService.Bury(origin)
	for _ = 1, 14 do
		local angle, distance = math.random() * math.pi * 2, between(WonderService.Dig.Near)
		local x, z = origin.X + math.cos(angle) * distance, origin.Z + math.sin(angle) * distance
		local ground, normal = MushroomSpawner.GroundAt(x, z)
		if ground and normal.Y > 0.9 and ground.Y > WorldMap.WaterLevel + 1.5 and WorldMap.IsClear(x, z, 4) then
			local base = CFrame.new(ground) * CFrame.Angles(0, math.random() * 3, 0)
			local body = part(folder, { Name = "DigSpot", Size = Vector3.new(5, 1, 5), CFrame = base, Transparency = 1 })
			for side = -1, 1, 2 do
				part(body, { Name = "Cross", Size = Vector3.new(4.6, 0.3, 0.9), CFrame = base * CFrame.new(0, 0.55, 0) * CFrame.Angles(0, side * math.pi / 4, 0), Color = Color3.fromRGB(200, 58, 48), Material = Enum.Material.Wood })
			end
			part(body, { Name = "Mound", Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), CFrame = base * CFrame.new(0, -2.05, 0), Color = Color3.fromRGB(222, 188, 132), Material = Enum.Material.Sand })
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText, prompt.ObjectText = "Dig", "Something is buried here"
			prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 1.4, 9, false
			prompt.Parent = body
			local spot = { Body = body, Position = ground, Zone = WorldMap.ZoneAt(x, z).Id, Ends = os.clock() + WonderService.Dig.Lifetime }
			prompt.Triggered:Connect(function(player)
				dig(player, spot)
			end)
			table.insert(digs, spot)
			return spot
		end
	end
	return nil
end

local function treasures(now)
	for index = #digs, 1, -1 do
		if digs[index].Taken or now > digs[index].Ends then
			digs[index].Body:Destroy()
			table.remove(digs, index)
		end
	end
	for _, target in ipairs(outside()) do
		if WonderService.Dig.Zones[target.Zone] and now >= (nextDig[target.Player] or 0) then
			nextDig[target.Player] = now + between(WonderService.Dig.Every)
			local close = 0
			for _, spot in ipairs(digs) do
				close += (spot.Position - target.Root.Position).Magnitude < 140 and 1 or 0
			end
			if close < WonderService.Dig.Most then
				WonderService.Bury(target.Root.Position)
			end
		end
	end
end

---------------------------------------------------------------- bludičky
-- Kam bludička uletí dál. Drží směr, aby hráče někam vedla, a nevletí do bezpečného místa ani do vody.
function WonderService.NextHop(from, heading, random)
	random = random or math.random
	for try = 1, 10 do
		local angle = heading + (random() - 0.5) * (0.8 + try * 0.35)
		local distance = between(WonderService.Wisp.Step)
		local x, z = from.X + math.cos(angle) * distance, from.Z + math.sin(angle) * distance
		local ground = MushroomSpawner.GroundAt(x, z)
		if ground and WorldMap.ZoneAt(x, z).Id == "Swamp" and WorldMap.IsClear(x, z, 3) and math.abs(ground.Y - from.Y) < 16 then
			return ground, angle
		end
	end
	return nil
end

local function startWisp(target)
	local heading = math.random() * math.pi * 2
	local ground, angle = WonderService.NextHop(target.Root.Position - Vector3.new(0, 3, 0), heading)
	if not ground then
		return
	end
	local body = part(folder, { Name = "Wisp", Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), CFrame = CFrame.new(ground + Vector3.new(0, 4.5, 0)), Color = Color3.fromRGB(150, 255, 214), Material = Enum.Material.Neon, CastShadow = false })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = body.Color, 26, 2, body
	CollectionService:AddTag(body, "Wisp")
	wisps[target.Player] = { Body = body, Ground = ground, Heading = angle, Hops = 0, Ends = os.clock() + WonderService.Wisp.Lifetime }
	Economy.Popup(target.Player, "A will-o'-the-wisp! Follow the light", "info")
end

local function finishWisp(player, wisp)
	local data = PlayerData.Get(player)
	local goods = { "Cranberry", "Blackberry", "Silver", "PitcherPlant" }
	for index = 1, 3 do
		local angle = index * 2.1
		ForageService.Drop(goods[math.random(#goods)], wisp.Ground + Vector3.new(math.cos(angle) * 3, 0, math.sin(angle) * 3), 60)
	end
	Economy.AddXP(player, 30 + data.Level * 6)
	if math.random() < 0.08 then
		PetService.GiveEgg(player, "Cave")
	end
	Economy.Popup(player, "The wisp led you to its hiding place!", "good")
	Remotes.Effect:FireAllClients("WispEnd", { Position = wisp.Body.Position })
end

local function lights(now)
	for player, wisp in pairs(wisps) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local gone = not root or not PlayerData.Get(player) or now > wisp.Ends or (root.Position - wisp.Body.Position).Magnitude > 120
		if not gone and (root.Position - wisp.Body.Position).Magnitude < WonderService.Wisp.Reach then
			wisp.Hops += 1
			local ground, heading = nil, nil
			if wisp.Hops < WonderService.Wisp.Hops then
				ground, heading = WonderService.NextHop(wisp.Ground, wisp.Heading)
			end
			if ground then
				wisp.Ground, wisp.Heading = ground, heading
				wisp.Body.CFrame = CFrame.new(ground + Vector3.new(0, 4.5, 0)) -- let mezi místy kreslí klient
			else
				if wisp.Hops >= 3 then
					finishWisp(player, wisp)
				end
				gone = true
			end
		end
		if gone then
			wisp.Body:Destroy()
			wisps[player] = nil
			nextWisp[player] = now + between(WonderService.Wisp.Every)
		end
	end
	for _, target in ipairs(outside()) do
		if target.Zone == "Swamp" and not wisps[target.Player] then
			nextWisp[target.Player] = nextWisp[target.Player] or now + between(WonderService.Wisp.Every) * 0.4
			if now >= nextWisp[target.Player] and not EnemyService.IsSafe(target.Root.Position.X, target.Root.Position.Z) then
				nextWisp[target.Player] = now + 15
				startWisp(target)
			end
		end
	end
end

---------------------------------------------------------------- prameny a jedovaté měchýřky
local function around(now, gas)
	for _, target in ipairs(outside()) do
		local position = target.Root.Position
		local spot = Wonders.At(target.Zone, position.X, position.Z)
		local heal = spot and Wonders.Kinds[spot.Kind].Heal
		if heal and target.Humanoid.Health < target.Humanoid.MaxHealth and (position.X - spot.X) ^ 2 + (position.Z - spot.Z) ^ 2 < 100 then
			target.Humanoid.Health = math.min(target.Humanoid.MaxHealth, target.Humanoid.Health + heal)
		end
		if target.Zone == "Swamp" and now >= (gasAt[target.Player] or 0) then
			for _, at in ipairs(gas) do
				if (at - position).Magnitude < GAS.Reach then
					gasAt[target.Player] = now + GAS.Again
					AuraService.Give(target.Player, "Toxic")
					Remotes.Effect:FireAllClients("GasPuff", { Position = at })
					break
				end
			end
		end
	end
end

function WonderService.Run()
	folder = Instance.new("Folder")
	folder.Name = "Wonders"
	folder.Parent = workspace
	for _, prompt in ipairs(CollectionService:GetTagged("WonderPrompt")) do
		prompt.Triggered:Connect(function(player)
			WonderService.Open(player, prompt:GetAttribute("Wonder"))
		end)
	end
	for _, prompt in ipairs(CollectionService:GetTagged("BellPrompt")) do
		prompt.Triggered:Connect(function(player)
			WonderService.Ring(player, prompt.Parent.Position)
		end)
	end
	local gas = {}
	for _, model in ipairs(CollectionService:GetTagged("GasBulbs")) do
		table.insert(gas, model:GetPivot().Position)
	end
	local nextSlow = 0
	while true do
		task.wait(0.25)
		local now = os.clock()
		weather(now)
		lights(now)
		if now >= nextSlow then
			nextSlow = now + 1
			treasures(now)
			around(now, gas)
		end
	end
end

return WonderService
