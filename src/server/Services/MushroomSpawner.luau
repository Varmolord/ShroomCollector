-- Pěstuje houby kolem hráčů. Kde nikdo není, tam nic neroste a staré houby se uklidí.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Progression = require(Modules:WaitForChild("Progression"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local BossHandler = require(script.Parent:WaitForChild("BossHandler"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local GatherHandler = require(script.Parent:WaitForChild("GatherHandler"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local MushroomSpawner = {}

local CLICK_DISTANCE = 32
local PLACEMENT_ATTEMPTS = 12
local MIN_DISTANCE, MAX_DISTANCE = 14, 80 -- jak daleko od hráče houby rostou
local NEARBY_RADIUS = 100
local NEARBY_TARGET = 22 -- kolik hub má mít hráč kolem sebe
local COOLDOWN = 2
local FAST_COOLDOWN = 0.4 -- když je kolem hráče prázdno, třeba po příchodu do zóny
local FAST_BELOW = 8
local ZONE_LIMIT = 70
local CLEANUP_DISTANCE = 170
local MIN_FLATNESS = 0.75 -- na strmých svazích houby nerostou
local VISIBLE_MARGIN = 60 -- houby rostou i za bariérou, když hráč stojí u ní a dívá se dovnitř
local LABEL_SIZE = UDim2.fromOffset(180, 135) -- cedulka nad bossem a společnou houbou
local LABEL_DISTANCE = 40 -- ze kolika studů od kamery je vidět
local TICK = 0.2

-- Vylosuje houbu podle šancí v configu. Druhy, které už mají v zóně maximum, přeskočí.
function MushroomSpawner.Choose(entries, counts, upgrades, hasPass, roll)
	local options, total = {}, 0
	for _, entry in ipairs(entries) do
		local data = MushroomData[entry.id]
		if data and (counts[entry.id] or 0) < (entry.max or data.MaxSpawn) then
			local weight = entry.chance * Progression.RarityWeight(data.RarityLevel, upgrades, hasPass)
			total += weight
			table.insert(options, { id = entry.id, weight = weight })
		end
	end
	local target = roll * total
	for _, option in ipairs(options) do
		target -= option.weight
		if target <= 0 then
			return option.id
		end
	end
	return options[#options] and options[#options].id
end

-- Větší houba má vyšší hodnotu i HP. Quality je 0 až 1.
function MushroomSpawner.Lerp(min, max, quality)
	return math.floor(min + (max - min) * quality + 0.5)
end

local function flatDistance(a, b)
	local offset = a - b
	return Vector3.new(offset.X, 0, offset.Z).Magnitude
end

-- Povrch na daných souřadnicích. Počítá se jen terén a původní podlaha, ne stromy ani postavy.
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include

local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -500, 0), groundParams)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position, hit.Normal
	end
	return nil
end

local sceneryParams = OverlapParams.new()
sceneryParams.FilterType = Enum.RaycastFilterType.Include

local function findSpot(origin, zone, container, spacing)
	for _ = 1, PLACEMENT_ATTEMPTS do
		local angle = math.random() * math.pi * 2
		local distance = MIN_DISTANCE + (MAX_DISTANCE - MIN_DISTANCE) * math.sqrt(math.random())
		local x, z = origin.X + math.cos(angle) * distance, origin.Z + math.sin(angle) * distance
		if WorldMap.GrowingAreaAt(x, z) == zone and WorldMap.IsClear(x, z, math.min(spacing, 6)) then
			local spot, normal = groundAt(x, z)
			local free = spot ~= nil and normal.Y >= MIN_FLATNESS
			if free then
				for _, other in ipairs(container:GetChildren()) do
					if flatDistance(other:GetPivot().Position, spot) < spacing + (other:GetAttribute("Spacing") or 0) then
						free = false
						break
					end
				end
			end
			if free and #workspace:GetPartBoundsInRadius(spot, 3, sceneryParams) == 0 then
				return spot
			end
		end
	end
	return nil
end

local function paint(model, data)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			if part.Name == "Cap" and data.CapColor then
				part.Color = data.CapColor
				if data.CapMaterial then
					part.Material = data.CapMaterial
				end
				if data.Glow then
					local light = Instance.new("PointLight")
					light.Color = data.CapColor
					light.Range = data.Glow
					light.Parent = part
				end
			elseif part.Name == "Stem" and data.StemColor then
				part.Color = data.StemColor
			end
		end
	end
end

local function despawn(model)
	if model:GetAttribute("Gone") then
		return
	end
	model:SetAttribute("Gone", true)
	local area = model.PrimaryPart
	local sound = area:FindFirstChild("Sound")
	local effect = area:FindFirstChild("Despawn")
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Transparency = 1
		elseif item:IsA("BillboardGui") or (item:IsA("ParticleEmitter") and item ~= effect) then
			item.Enabled = false
		elseif item:IsA("ClickDetector") then
			item.MaxActivationDistance = 0
		end
	end
	if sound then
		sound:Play()
	end
	if effect then
		effect:Emit(15)
	end
	task.delay(2, function()
		model:Destroy()
	end)
end

local function grow(origin, zone, container, mushroomId)
	local data = MushroomData[mushroomId]
	local template = ReplicatedStorage.Assets.Mushrooms:FindFirstChild(data.ModelName)
	if not template then
		warn("[Spawner] Missing model " .. data.ModelName)
		return
	end

	local quality = math.random()
	local scale = data.MinSize + (data.MaxSize - data.MinSize) * quality
	local spacing = data.GatherRadius or 1.5 * scale
	local spot = findSpot(origin, zone, container, spacing)
	if not spot then
		return
	end

	local model = template:Clone()
	model.Name = mushroomId
	local area = model:FindFirstChild("Area")
	local stem = model:FindFirstChild("Stem", true)
	if not area or not stem then
		warn("[Spawner] Model " .. data.ModelName .. " needs Area and Stem parts")
		model:Destroy()
		return
	end
	model.PrimaryPart = area
	-- MushRadius sloužil starému spawneru a neviditelně by blokoval klikání.
	local oldRadius = model:FindFirstChild("MushRadius")
	if oldRadius then
		oldRadius:Destroy()
	end

	-- Šablony mají vlastní uložené měřítko, takže zvětšujeme vzhledem k němu.
	model:ScaleTo(template:GetScale() * scale)
	model:PivotTo(CFrame.new(spot) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	local stemBottom = stem.Position.Y - stem.Size.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(0, spot.Y - stemBottom - 0.15 * scale, 0))
	paint(model, data)

	local value = math.floor(MushroomSpawner.Lerp(data.MinValue, data.MaxValue, quality) * zone.ValueMultiplier + 0.5)
	model:SetAttribute("MushroomId", mushroomId)
	model:SetAttribute("Value", value)
	model:SetAttribute("Spacing", spacing)
	for _, gui in ipairs(model:GetDescendants()) do
		if gui:IsA("BillboardGui") then
			local nameLabel = gui:FindFirstChild("Name")
			if nameLabel and nameLabel:IsA("TextLabel") then
				nameLabel.Text = data.Name
			end
			gui.Adornee = area
			gui.StudsOffset = Vector3.new(0, area.Size.Y / 2 + 2, 0)
			gui.Size = LABEL_SIZE
			gui.MaxDistance = LABEL_DISTANCE
			-- Obrysy mají pevnou tloušťku v pixelech, proto se zmenší spolu s cedulkou.
			for _, stroke in ipairs(gui:GetDescendants()) do
				if stroke:IsA("UIStroke") then
					stroke.Thickness = math.max(1, stroke.Thickness * 0.45)
				end
			end
		end
	end
	if data.RainbowColor then
		CollectionService:AddTag(model, "RainbowMushroom")
	end

	local taken = false
	local function finish(winners)
		taken = true
		model:SetAttribute("Gone", true)
		for _, winner in ipairs(winners) do
			Remotes.Effect:FireClient(winner, "Collect", {
				Position = area.Position,
				Value = value,
				Color = data.CapColor,
			})
		end
		model:Destroy()
	end

	local function mayInteract(player)
		return Economy.MeetsZone(player, zone) and Economy.MeetsLevel(player, mushroomId)
	end

	local function tryCollect(player)
		if not taken and mayInteract(player) and not model:GetAttribute("Gone") and Economy.Collect(player, mushroomId, value) then
			finish({ player })
		end
	end

	local function getDetector()
		local detector = area:FindFirstChildOfClass("ClickDetector") or Instance.new("ClickDetector")
		detector.MaxActivationDistance = CLICK_DISTANCE
		detector.Parent = area
		return detector
	end

	for _, ability in ipairs(data.Abilities) do
		if ability == "Clickable" then
			getDetector().MouseClick:Connect(tryCollect)
		elseif ability == "Touchable" then
			area.Touched:Connect(function(hit)
				local player = Players:GetPlayerFromCharacter(hit.Parent)
				if player then
					tryCollect(player)
				end
			end)
		elseif ability == "ClickBoss" then
			local hp = MushroomSpawner.Lerp(data.MinHP, data.MaxHP, quality)
			model:SetAttribute("HP", hp)
			model:SetAttribute("MaxHP", hp)
			BossHandler.Setup(model, mushroomId, getDetector(), mayInteract, finish)
		elseif ability == "PlayerCountBoss" then
			-- Spustí se až po vložení do světa, viz níže.
			model:SetAttribute("Gather", true)
		end
	end

	model.Parent = container
	if model:GetAttribute("Gather") then
		GatherHandler.Setup(model, mushroomId, data, spot, groundAt, mayInteract, finish)
	end

	task.delay(data.Lifetime, function()
		if not taken and model.Parent then
			despawn(model)
		end
	end)
end

local function getPlayers()
	local result = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local data = PlayerData.Get(player)
		if root and data then
			table.insert(result, { Player = player, Position = root.Position, Data = data })
		end
	end
	return result
end

local function cleanup(containers, players)
	for _, container in pairs(containers) do
		for _, model in ipairs(container:GetChildren()) do
			local position = model:GetPivot().Position
			local near = false
			for _, info in ipairs(players) do
				if flatDistance(info.Position, position) < CLEANUP_DISTANCE then
					near = true
					break
				end
			end
			if not near then
				model:SetAttribute("Gone", true)
				model:Destroy()
			end
		end
	end
end

local function spawnFor(info, zone, container)
	local counts, nearby, total = {}, 0, 0
	for _, model in ipairs(container:GetChildren()) do
		counts[model.Name] = (counts[model.Name] or 0) + 1
		total += 1
		if flatDistance(model:GetPivot().Position, info.Position) < NEARBY_RADIUS then
			nearby += 1
		end
	end
	if nearby < (zone.NearbyTarget or NEARBY_TARGET) and total < (zone.Limit or ZONE_LIMIT) then
		local hasPass = Economy.HasRarityPass(info.Player)
		local id = MushroomSpawner.Choose(zone.Mushrooms, counts, info.Data.Upgrades, hasPass, math.random())
		if id then
			grow(info.Position, zone, container, id)
		end
	end
	return nearby < FAST_BELOW and FAST_COOLDOWN or COOLDOWN
end

function MushroomSpawner.Run()
	local ground = { workspace.Terrain }
	for _, name in ipairs({ "Baseplate", "MushroomSpawns" }) do
		table.insert(ground, workspace:FindFirstChild(name))
	end
	groundParams.FilterDescendantsInstances = ground
	sceneryParams.FilterDescendantsInstances = { workspace:FindFirstChild("World") }

	local root = Instance.new("Folder")
	root.Name = "Mushrooms"
	root.Parent = workspace
	local containers = {}
	local function addContainer(zone)
		local container = Instance.new("Folder")
		container.Name = zone.Id
		container.Parent = root
		containers[zone.Id] = container
	end
	addContainer(WorldMap.Wilds)
	for _, zone in ipairs(WorldMap.Zones) do
		addContainer(zone)
	end

	local nextSpawn = setmetatable({}, { __mode = "k" })
	local nextCleanup = 0
	while true do
		task.wait(TICK)
		local now = os.clock()
		local players = getPlayers()
		if now >= nextCleanup then
			nextCleanup = now + 5
			cleanup(containers, players)
		end
		for _, info in ipairs(players) do
			local x, z = info.Position.X, info.Position.Z
			local zone = WorldMap.ZoneNear(x, z, VISIBLE_MARGIN) or WorldMap.GrowingAreaAt(x, z)
			if zone and now >= (nextSpawn[info.Player] or 0) then
				nextSpawn[info.Player] = now + spawnFor(info, zone, containers[zone.Id])
			end
		end
	end
end

MushroomSpawner.GroundAt = groundAt

-- Volal ho skript Spawner01 z první verze mapy. Zůstává prázdný, aby nehlásil chybu, dokud se svět nepostaví.
function MushroomSpawner.Start() end

return MushroomSpawner
