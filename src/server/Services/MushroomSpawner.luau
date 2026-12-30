-- Pěstuje houby na jednom poli. Každá složka ve Workspace/MushroomSpawns je jedno pole.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local MushroomData = require(Modules:WaitForChild("MushroomData"))
local Progression = require(Modules:WaitForChild("Progression"))
local BossHandler = require(script.Parent:WaitForChild("BossHandler"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local GatherHandler = require(script.Parent:WaitForChild("GatherHandler"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local MushroomSpawner = {}

local CLICK_DISTANCE = 32
local PLACEMENT_ATTEMPTS = 15
local EDGE_MARGIN = 8

-- Vylosuje houbu podle šancí v configu. Druhy, které už mají na poli maximum, přeskočí.
function MushroomSpawner.Choose(entries, counts, upgrades, hasPass, roll)
	local options, total = {}, 0
	for _, entry in ipairs(entries) do
		local data = MushroomData[entry.id]
		if data and (counts[entry.id] or 0) < data.MaxSpawn then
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

local function playersOnField(field)
	local result = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and PlayerData.Get(player) then
			local offset = field.CFrame:PointToObjectSpace(root.Position)
			if math.abs(offset.X) <= field.Size.X / 2 and math.abs(offset.Z) <= field.Size.Z / 2 then
				table.insert(result, player)
			end
		end
	end
	return result
end

local function findSpot(field, container, spacing)
	for _ = 1, PLACEMENT_ATTEMPTS do
		local x = (math.random() - 0.5) * (field.Size.X - EDGE_MARGIN * 2)
		local z = (math.random() - 0.5) * (field.Size.Z - EDGE_MARGIN * 2)
		local spot = field.CFrame:PointToWorldSpace(Vector3.new(x, field.Size.Y / 2, z))
		local free = true
		for _, other in ipairs(container:GetChildren()) do
			local needed = spacing + (other:GetAttribute("Spacing") or 0)
			local offset = other:GetPivot().Position - spot
			if Vector3.new(offset.X, 0, offset.Z).Magnitude < needed then
				free = false
				break
			end
		end
		if free then
			return spot
		end
	end
	return nil
end

local function paint(model, data)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			if part.Name == "Cap" and data.CapColor then
				part.Color = data.CapColor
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

local function grow(field, container, mushroomId)
	local data = MushroomData[mushroomId]
	local template = ReplicatedStorage.Assets.Mushrooms:FindFirstChild(data.ModelName)
	if not template then
		warn("[Spawner] Missing model " .. data.ModelName)
		return
	end

	local quality = math.random()
	local scale = data.MinSize + (data.MaxSize - data.MinSize) * quality
	local spacing = data.GatherRadius or 1.5 * scale
	local spot = findSpot(field, container, spacing)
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
	model:PivotTo(model:GetPivot() + Vector3.new(0, spot.Y - stemBottom, 0))
	paint(model, data)

	local value = MushroomSpawner.Lerp(data.MinValue, data.MaxValue, quality)
	model:SetAttribute("MushroomId", mushroomId)
	model:SetAttribute("Value", value)
	model:SetAttribute("Spacing", spacing)
	for _, gui in ipairs(model:GetDescendants()) do
		if gui:IsA("BillboardGui") then
			gui.Adornee = area
			gui.StudsOffset = Vector3.new(0, area.Size.Y / 2 + 2, 0)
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

	local function tryCollect(player)
		if not taken and not model:GetAttribute("Gone") and Economy.Collect(player, mushroomId, value) then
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
			BossHandler.Setup(model, mushroomId, getDetector(), finish)
		elseif ability == "PlayerCountBoss" then
			-- Spustí se až po vložení do světa, viz níže.
			model:SetAttribute("Gather", true)
		end
	end

	model.Parent = container
	if model:GetAttribute("Gather") then
		GatherHandler.Setup(model, mushroomId, data, spot, finish)
	end

	task.delay(data.Lifetime, function()
		if not taken and model.Parent then
			despawn(model)
		end
	end)
end

function MushroomSpawner.Start(folder)
	local field = folder:WaitForChild("Spawn01")
	local config = require(folder:WaitForChild("SpawnConfig01"))
	field.Anchored = true

	local container = Instance.new("Folder")
	container.Name = "Mushrooms"
	container.Parent = folder

	while true do
		local nearby = playersOnField(field)
		-- S více hráči rostou houby rychleji, aby se dostalo na všechny.
		task.wait(math.max(config.MinCooldown, config.SpawnCooldown / math.max(1, #nearby)))

		if #nearby > 0 and #container:GetChildren() < config.MaxShroomSpawn then
			local player = nearby[math.random(#nearby)]
			local data = PlayerData.Get(player)
			if data then
				local counts = {}
				for _, model in ipairs(container:GetChildren()) do
					counts[model.Name] = (counts[model.Name] or 0) + 1
				end
				local id = MushroomSpawner.Choose(
					config.Mushrooms,
					counts,
					data.Upgrades,
					Economy.HasRarityPass(player),
					math.random()
				)
				if id then
					grow(field, container, id)
				end
			end
		end
	end
end

return MushroomSpawner
