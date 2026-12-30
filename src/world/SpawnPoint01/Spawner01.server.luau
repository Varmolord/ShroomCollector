local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local MushroomData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MushroomData"))
local Gamepasses = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Gamepasses"))
local PlayerConfigs = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PlayerConfigs"))
local BossHandler = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("BossHandler"))
local InventoryHandler = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("InventoryHandler"))
local ShroomDexHandler = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ShroomDexHandler"))
local PlayerCountHandler = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PlayerCountHandler"))

local configModule = script.Parent:FindFirstChild("SpawnConfig01")
if not configModule then warn("❌ Chybí SpawnConfig01!") return end
local config = require(configModule)

local spawnPart = script.Parent:FindFirstChild("Spawn01")
if not spawnPart or not spawnPart:IsA("BasePart") then warn("❌ Spawn01 není platný!") return end

-- ⚙️ Pomocné funkce (scale, pozice, kolize)
local function scaleModel(model, scale)
	if not model.PrimaryPart then
		local found = model:FindFirstChild("Primary") or model:FindFirstChildWhichIsA("BasePart")
		if found then model.PrimaryPart = found else warn("❌ Nelze nastavit PrimaryPart:", model.Name) return end
	end
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Size *= scale
			part.Position = model.PrimaryPart.Position + (part.Position - model.PrimaryPart.Position) * scale
		end
	end
end

local function getRandomPositionWithin(part)
	local size = part.Size
	local center = part.Position
	local offsetX = (math.random() - 0.5) * size.X
	local offsetZ = (math.random() - 0.5) * size.Z
	local y = center.Y + size.Y / 2
	return Vector3.new(center.X + offsetX, y, center.Z + offsetZ)
end

local function isRadiusFree(center, radius)
	for _, part in ipairs(spawnPart.Parent:GetDescendants()) do
		if part:IsA("BasePart") and part.Name == "MushRadius" and part:GetAttribute("MushroomId") then
			local otherCenter = part.Position
			local otherRadius = part.Size.X / 2
			if (center - otherCenter).Magnitude < (radius + otherRadius) then
				return false
			end
		end
	end
	return true
end

-- 📊 Statistika
local function countTotalMushrooms()
	local count = 0
	for _, obj in ipairs(spawnPart:GetChildren()) do
		if obj:IsA("Model") and obj:GetAttribute("MushroomId") then
			count += 1
		end
	end
	return count
end

local function countExistingMushrooms(id)
	local count = 0
	for _, obj in ipairs(spawnPart:GetChildren()) do
		if obj:IsA("Model") and obj:GetAttribute("MushroomId") == id then
			count += 1
		end
	end
	return count
end

local function getPlayerInSpawnArea()
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		if char and char:FindFirstChild("HumanoidRootPart") then
			if (char.HumanoidRootPart.Position - spawnPart.Position).Magnitude < math.max(spawnPart.Size.X, spawnPart.Size.Z) / 2 then
				return player
			end
		end
	end
	return nil
end

local function chooseMushroom(player)
	local mushrooms = config.Mushrooms
	local weighted = {}
	local hasPass = false

	if player then
		local success, result = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, Gamepasses.RARITY_BOOST)
		end)
		hasPass = success and result
	end

	for _, entry in ipairs(mushrooms) do
		local rarity = MushroomData[entry.id].RarityLevel or 0
		local bonus = hasPass and (1 + (rarity * 0.25)) or 1
		table.insert(weighted, { id = entry.id, adjustedChance = entry.chance * bonus })
	end

	local total = 0
	for _, m in ipairs(weighted) do total += m.adjustedChance end
	local roll = math.random() * total
	local cum = 0

	for _, m in ipairs(weighted) do
		cum += m.adjustedChance
		if roll <= cum then return m.id end
	end
end

-- 🔄 GUI HP
local function updateHPGui(model)
	local gui = model:FindFirstChild("HPGui", true)
	if not gui then return end

	local hp = model:GetAttribute("HP") or 1
	local maxHp = model:GetAttribute("MaxHP") or 1
	local value = model:GetAttribute("Value") or 0
	local percent = math.clamp(hp / maxHp, 0, 1)

	local maxBar = gui:FindFirstChild("MaxBar")
	local bar = maxBar and maxBar:FindFirstChild("Bar")
	if bar then bar.Size = UDim2.new(percent, 0, 1, 0) end

	local hpLabel = gui:FindFirstChild("HPLabel")
	if hpLabel then hpLabel.Text = tostring(math.floor(percent * 100)) .. "%" end

	local rewardLabel = gui:FindFirstChild("RewardLabel")
	if rewardLabel then rewardLabel.Text = tostring(value) .. " 💰" end
end

-- 🍄 Spawner
local function spawnMushroom()
	local player = getPlayerInSpawnArea()
	if not player then print("⏸️ Nikdo není na spawnu.") return end
	if config.MaxShroomSpawn and countTotalMushrooms() >= config.MaxShroomSpawn then
		print("⛔ Max počet dosažen:", config.MaxShroomSpawn) return
	end

	local mushroomId = chooseMushroom(player)
	local data = MushroomData[mushroomId]
	if not data then return end
	if countExistingMushrooms(mushroomId) >= (data.MaxSpawn or math.huge) then
		print("⛔ Max spawn dosažen:", mushroomId) return
	end

	local scale = math.random() * (data.MaxSize - data.MinSize) + data.MinSize
	local modelTemplate = ReplicatedStorage.Assets.Mushrooms:FindFirstChild(data.ModelName)
	if not modelTemplate then warn("❌ Model nenalezen:", data.ModelName) return end

	local testClone = modelTemplate:Clone()
	testClone.Parent = Workspace
	scaleModel(testClone, scale)
	local stemPart = testClone:FindFirstChild("Stem", true)
	if not stemPart then warn("❌ Model nemá Stem část:", mushroomId) testClone:Destroy() return end

	local offsetY = spawnPart.Position.Y - ((stemPart.Position.Y - (stemPart.Size.Y / 2)) - testClone:GetModelCFrame().Position.Y)
	testClone:Destroy()

	local finalCFrame
	for _ = 1, 10 do
		local pos = getRandomPositionWithin(spawnPart)
		local tryCFrame = CFrame.new(pos.X, offsetY, pos.Z)
		local tempClone = modelTemplate:Clone()
		scaleModel(tempClone, scale)
		tempClone.Parent = Workspace
		tempClone:SetPrimaryPartCFrame(tryCFrame)

		local mushRadius = tempClone:FindFirstChild("MushRadius", true)
		if mushRadius then
			mushRadius.Size = data.DefaultSizes.MushRadius * scale
			if isRadiusFree(mushRadius.Position, mushRadius.Size.X / 2) then
				finalCFrame = tryCFrame
				tempClone:Destroy()
				break
			end
		end
		tempClone:Destroy()
	end

	if not finalCFrame then warn("❌ Kolize – žádné volné místo:", mushroomId) return end

	local clone = modelTemplate:Clone()
	clone.Name = mushroomId
	clone.Parent = spawnPart
	scaleModel(clone, scale)
	clone:SetPrimaryPartCFrame(finalCFrame)

	-- 🎨 Barvy modelu (Cap a Stem)
	for _, part in ipairs(clone:GetDescendants()) do
		if part:IsA("BasePart") then
			if part.Name == "Cap" and data.CapColor then part.Color = data.CapColor end
			if part.Name == "Stem" and data.StemColor then part.Color = data.StemColor end
		end
	end
	
	-- 🌈 DUHOVÝ EFEKT (pouze pokud RainbowColor je true)
	if data.RainbowColor then
		task.spawn(function()
			while clone and clone.Parent do
				local t = tick() * 2 -- rychlost cyklu
				local r = math.abs(math.sin(t))
				local g = math.abs(math.sin(t + 2))
				local b = math.abs(math.sin(t + 4))
				local color = Color3.new(r, g, b)

				for _, part in ipairs(clone:GetDescendants()) do
					if part:IsA("BasePart") and part.Name == "Cap" then
						part.Color = color
					end
				end

				task.wait(0.1)
			end
		end)
	end

	local area = clone:FindFirstChild("Area")
	if area then
		area.Size = data.DefaultSizes.Area * scale
		area.Transparency = 1
		area.CanTouch = true
		area.CanQuery = true
		area.CanCollide = false
	end

	clone:SetAttribute("MushroomId", mushroomId)
	clone:SetAttribute("Value", math.random(data.MinValue or 1, data.MaxValue or 1))

	if data.MinHP and data.MaxHP then
		local hp = math.random(data.MinHP, data.MaxHP)
		clone:SetAttribute("HP", hp)
		clone:SetAttribute("MaxHP", hp)
		print("🧪 HP nastaveno:", hp)
	end

	if data.Lifetime then
		task.delay(data.Lifetime, function()
			if clone and clone.Parent then
				local area = clone:FindFirstChild("Area")
				local sound = area and area:FindFirstChildWhichIsA("Sound")
				local DespawnEffect = area and area:FindFirstChild("Despawn")

				if sound then
					print("🔊 Zvuk přehrán při zničení houby")
					sound:Play()
				end

				if DespawnEffect and DespawnEffect:IsA("ParticleEmitter") then
					DespawnEffect.Enabled = true
					DespawnEffect:Emit(15)
				end

				task.wait(sound and sound.TimeLength or 0.5)

				if DespawnEffect then
					DespawnEffect.Enabled = false -- 🛑 vypni efekt před zničením modelu
				end

				clone:Destroy()
			end
		end)
	end





	if area and data.Abilities then
		for _, ability in ipairs(data.Abilities) do
			if ability == "Clickable" then
				local detector = area:FindFirstChild("ClickDetector") or Instance.new("ClickDetector")
				detector.MaxActivationDistance = 32
				detector.Parent = area
				detector.MouseClick:Connect(function(plr)
					print("🎯 Klik na obyčejnou houbu:", mushroomId)
					InventoryHandler.Add(plr, mushroomId)
					if ShroomDexHandler.Add(plr, mushroomId) then
						print("📘 Nová houba objevena:", mushroomId)
					end
					clone:Destroy()
				end)

			elseif ability == "ClickBoss" then
				local clickable = clone:FindFirstChild("ClickablePart") or area
				local detector = clickable:FindFirstChild("ClickDetector") or Instance.new("ClickDetector")
				detector.Name = "ClickDetector"
				detector.MaxActivationDistance = 32
				detector.Parent = clickable

				if BossHandler and typeof(BossHandler.Setup) == "function" then
					print("📦 BossHandler načten z Modules!")
					BossHandler.Setup(clone)
					updateHPGui(clone)
				else
					warn("❌ BossHandler nebyl správně načten nebo nemá Setup")
				end

			elseif ability == "Touchable" then
				if area:IsA("BasePart") then
					local touchedPlayers = {}
					area.Touched:Connect(function(hit)
						local player = Players:GetPlayerFromCharacter(hit.Parent)
						if player and not touchedPlayers[player] then
							touchedPlayers[player] = true
							print("👣 Dotyk na houbu:", mushroomId)
							InventoryHandler.Add(player, mushroomId)
							if ShroomDexHandler.Add(player, mushroomId) then
								print("📘 Nová houba objevena:", mushroomId)
							end
							clone:Destroy()
						end
					end)
				else
					warn("❌ Area není BasePart u houby:", mushroomId)
				end

			elseif ability == "PlayerCountBoss" then
				if PlayerCountHandler and typeof(PlayerCountHandler.Setup) == "function" then
					print("📦 PlayerCountHandler načten!")

					local gui = clone:FindFirstChild("PlayerGui", true)
					if gui then
						local countLabel = gui:FindFirstChild("PlayerCount", true)
						local maxBar = gui:FindFirstChild("MaxBar", true)
						local bar = maxBar and maxBar:FindFirstChild("Bar")
						local rewardLabel = gui:FindFirstChild("RewardLabel", true)

						local maxPlayers = data.MaxPlayers or 1

						-- 🧮 Inicializace GUI textu
						if countLabel then
							countLabel.Text = "0 / " .. tostring(maxPlayers)
							print("🧮 PlayerCount Label nastaven na: 0 / " .. tostring(maxPlayers))
						else
							warn("⚠️ Nenalezen PlayerCountLabel v GUI pro:", mushroomId)
						end

						-- 📏 Inicializace šířky baru na 0 (neviditelný začátek)
						if bar then
							bar.Size = UDim2.new(0, 0, 1, 0)
							print("📏 Bar.Size nastaven na 0 (neviditelný)")
						else
							warn("⚠️ Nenalezen Bar v MaxBar pro:", mushroomId)
						end

						-- 💰 Zobrazení hodnoty odměny
						if rewardLabel then
							local rewardValue = clone:GetAttribute("Value") or data.MaxValue or 0
							rewardLabel.Text = tostring(rewardValue) .. " 💰"
							print("💰 RewardLabel nastaven na:", rewardValue)
						else
							warn("⚠️ Nenalezen RewardLabel v GUI pro:", mushroomId)
						end
					else
						warn("⚠️ Nenalezen PlayerGui v modelu houby:", mushroomId)
					end

					-- 🧠 Zavolání vlastního handleru pro živou logiku
					PlayerCountHandler.Setup(clone, mushroomId, data)
				else
					warn("❌ PlayerCountHandler nebyl načten nebo nemá funkci Setup!")
				end
			end




		end
	end



	print("✅ Houba spawnuta:", mushroomId)
	print("🧪 HP před setupem:", clone:GetAttribute("HP"))
end
-- ⏱️ Spouštěcí smyčka
while true do
	task.wait(config.SpawnCooldown or 10)
	spawnMushroom()
end
