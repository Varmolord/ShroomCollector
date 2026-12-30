local BossHandler = {}

function BossHandler.Setup(bossModel)
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local TweenService = game:GetService("TweenService")

	local playerConfigs = require(ReplicatedStorage.Modules:WaitForChild("PlayerConfigs"))
	local InventoryHandler = require(ReplicatedStorage.Modules:WaitForChild("InventoryHandler"))
	local ShroomDexHandler = require(ReplicatedStorage.Modules:WaitForChild("ShroomDexHandler"))

	local clickable = bossModel:FindFirstChild("Area")
	if not clickable then
		warn("❌ Nebyl nalezen Area part!")
		return
	end

	local detector = clickable:FindFirstChild("ClickDetector")
	if not detector then
		warn("❌ ClickDetector nenalezen v Area!")
		return
	end

	local hpGui = bossModel:FindFirstChild("HPGui", true)
	if not hpGui then
		warn("❌ HPGui chybí")
		return
	end

	local function updateHPGui()
		local currentHp = bossModel:GetAttribute("HP") or 0
		local maxHp = bossModel:GetAttribute("MaxHP") or 1
		local value = bossModel:GetAttribute("Value") or 0
		local percent = math.clamp(currentHp / maxHp, 0, 1)

		local maxBar = hpGui:FindFirstChild("MaxBar")
		local bar = maxBar and maxBar:FindFirstChild("Bar")
		if bar then bar.Size = UDim2.new(percent, 0, 1, 0) end

		local hpLabel = bar and bar:FindFirstChild("HPLabel")
		if hpLabel then hpLabel.Text = tostring(math.floor(percent * 100)) .. "%" end

		local rewardLabel = hpGui:FindFirstChild("RewardLabel")
		if rewardLabel then rewardLabel.Text = tostring(value) .. " 💰" end
	end

	-- 🔁 Otřesová animace
	local function shakePart(part)
		local original = part.CFrame
		local offset = CFrame.new(math.random(-1, 1) * 0.2, math.random(-1, 1) * 0.2, 0)

		local shakeTween = TweenService:Create(part, TweenInfo.new(0.05), {CFrame = original * offset})
		local returnTween = TweenService:Create(part, TweenInfo.new(0.05), {CFrame = original})

		shakeTween:Play()
		shakeTween.Completed:Connect(function()
			returnTween:Play()
		end)
	end

	detector.MouseClick:Connect(function(player)
		print("🧪 Klik detekován hráčem:", player.Name)
		local currentHp = bossModel:GetAttribute("HP")
		local maxHp = bossModel:GetAttribute("MaxHP")
		local ClickSound = clickable:FindFirstChild("ClickSound")
		if ClickSound and ClickSound:IsA("Sound") then
			ClickSound:Play()
		end
		if not currentHp or not maxHp then return end

		local config = playerConfigs:Get(player)
		local dmg = config and config.ClickDamage or 1

		print("🖱️ Klik od hráče:", player.Name, "(x" .. dmg .. ")")
		print("Aktuální HP před:", currentHp)

		local newHp = math.clamp(currentHp - dmg, 0, maxHp)
		bossModel:SetAttribute("HP", newHp)

		print("HP po:", newHp)

		-- 🎬 Spusť otřes animaci na Area
		shakePart(clickable)

		-- ✨ Efekt kliknutí (např. jiskry)
		local clickEffect = clickable:FindFirstChild("Click")
		if clickEffect and clickEffect:IsA("ParticleEmitter") then
			clickEffect:Emit(dmg) -- tolik částic, kolik je DMG (kliků)
		else
			warn("⚠️ ClickEffect není nastaven nebo není ParticleEmitter.")
		end

		updateHPGui()

		if newHp <= 0 then
			print("✅ Boss byl poražen!")

			local mushroomId = bossModel:GetAttribute("MushroomId")
			if mushroomId then
				print("🎒 Přidávám do inventáře:", mushroomId)
				InventoryHandler.Add(player, mushroomId)

				if ShroomDexHandler.Add(player, mushroomId) then
					print("📘 Hráč získal novou houbu do ShroomDexu:", mushroomId)
				end
			else
				warn("❗ MushroomId nebyl nalezen u bossModelu!")
			end

			bossModel:Destroy()
		end
	end)
end

return BossHandler
