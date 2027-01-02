-- Smrt: část věcí z batohu zůstane ležet na místě v odloženém batohu a sebrat je může kdokoli.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Backpacks = require(Modules:WaitForChild("Backpacks"))
local Items = require(Modules:WaitForChild("Items"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local DeathService = {}

DeathService.Lifetime = 20 * 60
DeathService.FullLevel = 33 -- od tohohle levelu se ztrácí nejvíc
DeathService.Least, DeathService.Most = 0.1, 0.6 -- nejvyšší možný podíl batohu na levelu 1 a na FullLevel

local folder = nil

-- Kolik kusů nejvýš může hráč daného levelu ztratit.
function DeathService.Limit(level, count)
	local grown = math.clamp((level - 1) / (DeathService.FullLevel - 1), 0, 1)
	return math.floor(count * (DeathService.Least + (DeathService.Most - DeathService.Least) * grown) + 0.5)
end

-- Vylosuje ztracené kusy: polovina až celý limit, každý kus má stejnou šanci. Vrací [id] = počet.
function DeathService.Choose(inventory, level, random)
	random = random or math.random
	local pool = {}
	for id, entry in pairs(inventory) do
		for _ = 1, entry.Count do
			table.insert(pool, id)
		end
	end
	table.sort(pool) -- pořadí v tabulce nesmí rozhodovat
	local limit = DeathService.Limit(level, #pool)
	local count = math.ceil(limit * (0.5 + random() * 0.5))
	local lost = {}
	for _ = 1, count do
		local index = math.min(#pool, math.floor(random() * #pool) + 1)
		local id = pool[index]
		pool[index] = pool[#pool]
		pool[#pool] = nil
		lost[id] = (lost[id] or 0) + 1
	end
	return lost, count
end

-- Kdo batoh otevře, vezme si, co se mu vejde. bag = { [id] = { Count, Value } }. Vrací počet sebraných a zbylých kusů.
function DeathService.Empty(player, bag)
	local taken, left = 0, 0
	for id, entry in pairs(bag) do
		while entry.Count > 0 do
			local value = math.floor(entry.Value / entry.Count + 0.5)
			local owner = entry.Hot and next(entry.Hot)
			if not Economy.Put(player, id, 1, value, false, owner and { [owner] = 1 } or nil) then
				break
			end
			if owner then
				entry.Hot[owner] = entry.Hot[owner] > 1 and entry.Hot[owner] - 1 or nil
			end
			entry.Count -= 1
			entry.Value -= value
			taken += 1
		end
		left += entry.Count
		if entry.Count <= 0 then
			bag[id] = nil
		end
	end
	return taken, left
end

local function groundUnder(position, character)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, folder }
	local hit = workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -80, 0), params)
	return hit and hit.Position or position - Vector3.new(0, 3, 0)
end

local function place(player, data, bag, position)
	local model = Instance.new("Model")
	model.Name = "LostPack"
	local at = CFrame.new(position) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.new(3, 3, 3)
	base.CFrame = at * CFrame.new(0, 1.5, 0)
	base.Transparency = 1
	base.Anchored, base.CanCollide, base.CanTouch, base.CanQuery = true, false, false, false
	base.Parent = model
	model.PrimaryPart = base
	-- Leží tu přesně ten batoh, který měl hráč na zádech, jen trochu nakloněný.
	local packs = ReplicatedStorage:FindFirstChild("Backpacks")
	local template = packs and packs:FindFirstChild(Backpacks.For(data.Upgrades).Model)
	local low = math.huge
	for _, source in ipairs(template and template:GetChildren() or {}) do
		if source:IsA("BasePart") then
			low = math.min(low, source.CFrame.Position.Y - source.Size.Y / 2)
		end
	end
	for _, source in ipairs(template and template:GetChildren() or {}) do
		if source:IsA("BasePart") then
			local item = source:Clone()
			item.Size = source.Size * 1.35
			item.CFrame = at * CFrame.Angles(math.rad(-14), 0, math.rad(8)) * CFrame.new((source.CFrame.Position - Vector3.new(0, low, 0)) * 1.35) * source.CFrame.Rotation
			item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
			item.Parent = model
		end
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 214, 120), 12, 1.1
	light.Parent = base

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Take the loot"
	prompt.ObjectText = (player.DisplayName or player.Name) .. "'s backpack"
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	local owner = player.UserId
	prompt.Triggered:Connect(function(finder)
		if not next(bag) then
			return
		end
		local taken, left = DeathService.Empty(finder, bag)
		if taken == 0 then
			Economy.Popup(finder, "Your backpack is full. Make some room first", "warn")
			return
		end
		Economy.Popup(finder, (finder.UserId == owner and "You got back " or "You found ") .. taken .. " item" .. (taken == 1 and "" or "s"), "good")
		Remotes.Effect:FireClient(finder, "Collect", { Position = base.Position, Value = 0 })
		if left == 0 then
			model:Destroy()
		end
	end)
	model.Parent = folder
	task.delay(DeathService.Lifetime, function()
		model:Destroy()
	end)
	return model
end

function DeathService.Lose(player, position, random)
	local data = PlayerData.Get(player)
	if not data then
		return nil
	end
	local lost, count = DeathService.Choose(data.Inventory, data.Level, random)
	if count == 0 then
		return nil
	end
	local bag = {}
	for id, pieces in pairs(lost) do
		if Items.Get(id) then
			local value, hot = Economy.Take(player, id, pieces, true)
			bag[id] = { Count = pieces, Value = value, Hot = hot }
		end
	end
	return place(player, data, bag, position), bag, count
end

local function follow(player)
	local lostAt = nil
	local function onCharacter(character)
		if lostAt then
			-- Zpátky ve vesnici: cesta k tomu, co po hráči zůstalo.
			local info = lostAt
			lostAt = nil
			task.delay(2, function()
				if player.Parent then
					Economy.Popup(player, "You dropped " .. info.Count .. " item" .. (info.Count == 1 and "" or "s") .. ". Anyone can take them for the next 20 minutes", "warn")
					if not info.Inside then
						Remotes.Effect:FireClient(player, "LostPack", { X = info.Position.X, Z = info.Position.Z })
					end
				end
			end)
		end
		local humanoid = character:WaitForChild("Humanoid", 10)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if not humanoid or not root then
			return
		end
		local last = root.Position
		humanoid.Died:Once(function()
			last = root.Parent and root.Position or last
			local ground = groundUnder(last, character)
			local _, _, count = DeathService.Lose(player, ground)
			if count then
				lostAt = { Position = ground, Count = count, Inside = ground.Y > 900 }
			end
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

function DeathService.Start()
	folder = Instance.new("Folder")
	folder.Name = "LostPacks"
	folder.Parent = workspace
	Players.PlayerAdded:Connect(follow)
	for _, player in ipairs(Players:GetPlayers()) do
		follow(player)
	end
end

return DeathService
