-- Pěstuje houby kolem hráčů. Kde nikdo není, tam nic neroste a staré houby se uklidí.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Equipment = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Equipment"))
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Progression = require(Modules:WaitForChild("Progression"))
local Auras = require(Modules:WaitForChild("Auras"))
local Challenges = require(Modules:WaitForChild("Challenges"))
local Spawning = require(Modules:WaitForChild("Spawning"))
local Variants = require(Modules:WaitForChild("Variants"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local BossHandler = require(script.Parent:WaitForChild("BossHandler"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local ChallengeHandler = require(script.Parent:WaitForChild("ChallengeHandler"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local MushroomSpawner = {}

local PICK_DISTANCE = 16
local HOP_MIN, HOP_MAX = 9, 16 -- jak daleko houba uskočí
local PLACEMENT_ATTEMPTS = 12
local MIN_DISTANCE, MAX_DISTANCE = 14, 80 -- jak daleko od hráče houby rostou
local NEARBY_RADIUS = 100
local FAST_COOLDOWN = 0.6 -- když je kolem hráče prázdno, třeba po příchodu do zóny
local FAST_BELOW = 5
local ZONE_LIMIT = 170
local CLEANUP_DISTANCE = 170
local MIN_FLATNESS = 0.75 -- na strmých svazích houby nerostou
local LOOK_AROUND = 55 -- houby rostou i za hranicí zóny, když hráč stojí u ní a dívá se dovnitř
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
	local hit = workspace:Raycast(Vector3.new(x, 700, z), Vector3.new(0, -900, 0), groundParams)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position, hit.Normal
	end
	return nil
end

local sceneryParams = OverlapParams.new()
sceneryParams.FilterType = Enum.RaycastFilterType.Include

-- Houby rostou jen v lese: ne ve vesnici ani kousek za ní a ne na cestách.
MushroomSpawner.VillageEdge, MushroomSpawner.PathEdge = 12, 12
function MushroomSpawner.MayGrow(x, z, spacing)
	return not WorldMap.InTown(x, z, MushroomSpawner.VillageEdge) and WorldMap.Path(x, z) >= MushroomSpawner.PathEdge + math.min(spacing, 6) and WorldMap.IsClear(x, z, math.min(spacing, 6))
end

-- Odkud se hledá místo. Hráči ve vesnici rostou houby na kraji lesa tím směrem, kde zrovna je, ať je najde hned za domy.
function MushroomSpawner.Origin(position)
	local edge = MushroomSpawner.VillageEdge + 26
	if not WorldMap.InTown(position.X, position.Z, edge) then
		return position
	end
	local dx, dz = position.X - WorldMap.Town.X, position.Z - WorldMap.Town.Z
	local away = math.sqrt(dx * dx + dz * dz)
	if away < 1 then
		dx, dz, away = 0, 1, 1
	end
	local wanted = math.max(away, WorldMap.Town.Radius)
	while WorldMap.InTown(WorldMap.Town.X + dx / away * wanted, WorldMap.Town.Z + dz / away * wanted, edge) do
		wanted += 6
	end
	return Vector3.new(WorldMap.Town.X + dx / away * wanted, position.Y, WorldMap.Town.Z + dz / away * wanted)
end

local function findSpot(origin, zone, container, spacing)
	for _ = 1, PLACEMENT_ATTEMPTS do
		local angle = math.random() * math.pi * 2
		local distance = MIN_DISTANCE + (MAX_DISTANCE - MIN_DISTANCE) * math.sqrt(math.random())
		local x, z = origin.X + math.cos(angle) * distance, origin.Z + math.sin(angle) * distance
		if WorldMap.GrowingAreaAt(x, z) == zone and MushroomSpawner.MayGrow(x, z, spacing) then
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
			if free and #workspace:GetPartBoundsInRadius(spot, math.max(3, spacing * 0.75), sceneryParams) == 0 then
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

-- Vymění původní díly houby za její vlastní model. Area se zvuky a efekty zůstává a přizpůsobí se nové velikosti.
local function dress(model, mushroomId, spot, turn, variant)
	local looks = ReplicatedStorage:FindFirstChild("Mushrooms")
	local original = looks and looks:FindFirstChild(mushroomId)
	if not original then
		return
	end
	local look = Variants.Build(original, mushroomId, variant)
	local area = model.PrimaryPart
	local top = spot.Y
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part ~= area then
			top = math.max(top, part.Position.Y + part.Size.Y / 2)
		end
	end
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part ~= area then
			part:Destroy()
		end
	end
	local height, width = look:GetAttribute("Height"), look:GetAttribute("Width")
	local scale = (top - spot.Y) / math.max(height, width * 0.85)
	-- Každá roste trochu jinak nakloněná.
	local lean = CFrame.Angles((math.random() - 0.5) * 0.16, 0, (math.random() - 0.5) * 0.16)
	local origin = CFrame.new(spot - Vector3.new(0, 0.12 * scale, 0)) * CFrame.Angles(0, turn, 0) * lean
	for _, template in ipairs(look:GetChildren()) do
		if template:IsA("BasePart") then
			local part = template:Clone()
			part.Size = template.Size * scale
			part.CFrame = origin * CFrame.new(template.CFrame.Position * scale) * template.CFrame.Rotation
			part.Parent = model
		end
	end
	area.Size = Vector3.new(width * 0.9, height, width * 0.9) * scale
	area.CFrame = origin * CFrame.new(0, height * scale / 2, 0)
	model:SetAttribute("LookOrigin", origin)
	model:SetAttribute("LookScale", scale)
	for _, part in ipairs(look:GetChildren()) do
		if part:GetAttribute("Joint") == "Pearl" and part.Size.Y > 1 then
			model:SetAttribute("PearlHeight", part.Position.Y)
		end
	end
	look:Destroy()
end

-- Čím víc hráčů je poblízku, tím víc životů elita dostane.
local function bossCrowd(spot)
	local count = 0
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and flatDistance(root.Position, spot) < 120 then
			count += 1
		end
	end
	return 1 + 0.6 * math.max(0, count - 1)
end

local function grow(origin, zone, container, mushroomId, variant)
	local data = MushroomData[mushroomId]
	local challenge, tier = Challenges.List[mushroomId], Variants.Get(mushroomId, variant)
	local template = ReplicatedStorage.Assets.Mushrooms:FindFirstChild(data.ModelName)
	if not template then
		warn("[Spawner] Missing model " .. data.ModelName)
		return
	end

	local quality = math.random()
	local scale = data.MinSize + (data.MaxSize - data.MinSize) * quality
	local spacing = challenge and challenge.GatherRadius or 1.5 * scale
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
	local turn = math.random() * math.pi * 2
	model:PivotTo(CFrame.new(spot) * CFrame.Angles(0, turn, 0))
	local stemBottom = stem.Position.Y - stem.Size.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(0, spot.Y - stemBottom - 0.15 * scale, 0))
	paint(model, data)
	dress(model, mushroomId, spot, turn, variant)
	if data.Glow and model:GetAttribute("LookOrigin") then
		local light = Instance.new("PointLight")
		light.Color = data.CapColor
		light.Range = data.Glow
		light.Parent = area
	end

	local value = math.floor(MushroomSpawner.Lerp(data.MinValue, data.MaxValue, quality) * zone.ValueMultiplier * tier.Value + 0.5)
	model:SetAttribute("MushroomId", mushroomId)
	model:SetAttribute("Variant", variant)
	model:SetAttribute("Value", value)
	model:SetAttribute("Spacing", spacing)
	-- Cedulky kreslí klient (Ui/Plates), původní z modelu nejsou potřeba.
	for _, gui in ipairs(model:GetDescendants()) do
		if gui:IsA("BillboardGui") then
			gui:Destroy()
		end
	end
	CollectionService:AddTag(model, "Mushroom")
	if data.RainbowColor then
		CollectionService:AddTag(model, "RainbowMushroom")
	end

	local taken = false
	local function finish(winners)
		taken = true
		-- Poražený boss se u hráčů ještě efektně rozplácne (Ui/Shrooms).
		if model:GetAttribute("MaxHP") and model:GetAttribute("LookOrigin") then
			Remotes.Effect:FireAllClients("BossDown", { Id = mushroomId, Variant = variant, Origin = model:GetAttribute("LookOrigin"), Scale = model:GetAttribute("LookScale"), NoPearl = model:GetAttribute("Pearl") == 0 })
		end
		model:SetAttribute("Gone", true)
		for _, winner in ipairs(winners) do
			Remotes.Effect:FireClient(winner, "Collect", {
				Position = area.Position,
				Value = value,
				Id = mushroomId,
			})
		end
		model:Destroy()
	end

	local function mayInteract(player)
		return Economy.MeetsZone(player, zone) and Economy.MeetsLevel(player, mushroomId)
	end

	-- Předá houbu hráči. share = jeho podíl na poraženém bossovi. Vrací cenu, nebo nil, když se nevešla do batohu.
	local function award(player, share)
		local lucky = math.random() < tier.Luck
		if taken or not Economy.Collect(player, mushroomId, value, share ~= nil or (challenge and challenge.Kind == "Circle"), { Variant = variant, Lucky = lucky, Share = share }) then
			return nil
		end
		local status = Auras.StatusOf(mushroomId)
		if not share and status and not Auras.IsBad(status) and not challenge.Fail then
			AuraService.Give(player, mushroomId) -- dobrý efekt je odměna
		end
		return math.floor(value * (share or 1) * (lucky and Variants.LuckyValue or 1) + 0.5)
	end

	local function getDetector(distance)
		local detector = area:FindFirstChildOfClass("ClickDetector") or Instance.new("ClickDetector")
		detector.MaxActivationDistance = distance or PICK_DISTANCE
		detector.Parent = area
		return detector
	end

	model.Parent = container
	if data.MinHP and not challenge then
		-- Elity se poráží zbraní. Zbytky starého klikání z modelu by jen překážely míření.
		for _, item in ipairs(model:GetDescendants()) do
			if item:IsA("ClickDetector") or item.Name == "ClickSound" then
				item:Destroy()
			end
		end
		local hp = math.floor(MushroomSpawner.Lerp(data.MinHP, data.MaxHP, quality) * tier.HP * Progression.BossHealth * bossCrowd(spot) + 0.5)
		model:SetAttribute("HP", hp)
		model:SetAttribute("MaxHP", hp)
		BossHandler.Setup(model, mushroomId, data.Level, mayInteract, finish, groundAt, award)
	else
		ChallengeHandler.Setup(model, mushroomId, {
			Area = area,
			Spot = spot,
			Color = data.RarityColor,
			GroundAt = groundAt,
			MayInteract = mayInteract,
			Detector = getDetector,
			Award = award,
			Win = finish,
			-- Kam uskočí: pryč od hráče, na volné rovné místo ve stejné zóně.
			FindSpot = function(from, threat)
				local away = math.atan2(from.Z - threat.Z, from.X - threat.X)
				for attempt = 1, 10 do
					local angle = away + (math.random() - 0.5) * (1 + attempt * 0.35)
					local distance = HOP_MIN + math.random() * (HOP_MAX - HOP_MIN)
					local x, z = from.X + math.cos(angle) * distance, from.Z + math.sin(angle) * distance
					local ground, normal = groundAt(x, z)
					if ground and normal.Y >= MIN_FLATNESS and WorldMap.GrowingAreaAt(x, z) == zone and MushroomSpawner.MayGrow(x, z, 6) and #workspace:GetPartBoundsInRadius(ground, 3, sceneryParams) == 0 then
						return ground
					end
				end
				return nil
			end,
			Move = function(target)
				local before = model:GetAttribute("LookOrigin") or area.CFrame
				local shift = target - spot
				spot = target
				for _, part in ipairs(model:GetDescendants()) do
					if part:IsA("BasePart") then
						part.CFrame += shift
					end
				end
				model:SetAttribute("LookOrigin", before + shift)
			end,
		})
	end

	local function expire()
		if taken or not model.Parent then
			return
		end
		-- Zraněný boss uprostřed souboje nezmizí, dá hráčům čas ho dorazit.
		local hp, most = model:GetAttribute("HP"), model:GetAttribute("MaxHP")
		if hp and hp < most and os.clock() - (model:GetAttribute("LastHit") or 0) < 40 then
			task.delay(20, expire)
			return
		end
		despawn(model)
	end
	task.delay(data.Lifetime, expire)
end

local function getPlayers()
	local result = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local data = PlayerData.Get(player)
		if root and data and root.Position.Y < 900 then -- výš jsou jen domy a jeskyně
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
				if flatDistance(info.Position, position) < CLEANUP_DISTANCE or flatDistance(MushroomSpawner.Origin(info.Position), position) < CLEANUP_DISTANCE then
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
	local origin = MushroomSpawner.Origin(info.Position)
	for _, model in ipairs(container:GetChildren()) do
		counts[model.Name] = (counts[model.Name] or 0) + 1
		total += 1
		if flatDistance(model:GetPivot().Position, origin) < NEARBY_RADIUS then
			nearby += 1
		end
	end
	if nearby < Spawning.Zones[zone.Id].Mushrooms.Nearby and total < ZONE_LIMIT then
		local hasPass = Economy.HasRarityPass(info.Player)
		-- Štěstí z talismanu se počítá jako další úrovně vylepšení.
		local upgrades = { Luck = (info.Data.Upgrades.Luck or 0) + Progression.Luck(info.Data), Boost = (Auras.Active(info.Player) or {}).Luck }
		local id = MushroomSpawner.Choose(zone.Mushrooms, counts, upgrades, hasPass, math.random())
		if id then
			grow(origin, zone, container, id, Variants.Roll(upgrades, hasPass, math.random()))
		end
	end
	return nearby < FAST_BELOW and FAST_COOLDOWN or Spawning.Zones[zone.Id].Mushrooms.Every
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
			local angle = math.random() * math.pi * 2
			local zone = WorldMap.ZoneAt(info.Position.X + math.cos(angle) * LOOK_AROUND, info.Position.Z + math.sin(angle) * LOOK_AROUND)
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
