local Players = game:GetService("Players")
local PlayerConfigs = require(game.ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PlayerConfigs"))
local InventoryHandler = require(game.ReplicatedStorage:WaitForChild("Modules"):WaitForChild("InventoryHandler"))
local ShroomDexHandler = require(game.ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ShroomDexHandler"))

local module = {}

function module.Setup(clone, mushroomId, data)
	local mushRadius = clone:FindFirstChild("MushRadius")
	if not mushRadius or not mushRadius:IsA("BasePart") then
		warn("❌ MushRadius není BasePart u houby:", mushroomId)
		return
	end

	local gui = clone:FindFirstChild("PlayerGui", true)
	local label = gui and gui:FindFirstChild("PlayerCount", true)
	local timerLabel = gui and gui:FindFirstChild("Timer", true)
	local maxBar = gui and gui:FindFirstChild("MaxBar", true)
	local bar = maxBar and maxBar:FindFirstChild("Bar")

	local maxPlayers = data.MaxPlayers or 1
	local timeoutSeconds = 60
	local rewarded = false

	local touchingPlayers = {} -- [Player] = true
	local stayTimes = {}       -- [Player] = os.clock()
	local activeCountdownPlayer = nil

	-- 📊 GUI aktualizace
	local function updateUI()
		local count = 0
		for _ in pairs(touchingPlayers) do count += 1 end

		if label then
			label.Text = count .. " / " .. tostring(maxPlayers) .. " players"
		end

		if bar then
			local percent = math.clamp(count / maxPlayers, 0, 1)
			bar.Size = UDim2.new(percent, 0, 1, 0)
		end
	end

	-- 🎁 Odměna
	local function reward(playerWinner)
		if rewarded or not clone or not clone.Parent then return end
		rewarded = true

		if playerWinner then
			InventoryHandler.Add(playerWinner, mushroomId)
			if ShroomDexHandler.Add(playerWinner, mushroomId) then end
		end

		for player in pairs(touchingPlayers) do
			if player ~= playerWinner then
				local config = PlayerConfigs:Get(player)
				if config and data.RewardData then
					local coins = math.random(data.RewardData.Coins.Min, data.RewardData.Coins.Max)
					local xp = math.random(data.RewardData.XP.Min, data.RewardData.XP.Max)
					config.Coins = (config.Coins or 0) + coins
					config.XP = (config.XP or 0) + xp
				end
			end
		end

		clone:Destroy()
	end

	-- ⏱️ Countdown pro jednoho hráče
	local function startCountdown(player)
		if activeCountdownPlayer or not timerLabel then return end
		activeCountdownPlayer = player
		timerLabel.Visible = true

		for i = timeoutSeconds, 0, -1 do
			if not touchingPlayers[player] then
				timerLabel.Visible = false
				timerLabel.Text = ""
				activeCountdownPlayer = nil
				return
			end

			-- Timer se ruší pokud je víc hráčů než 1
			local currentCount = 0
			for _ in pairs(touchingPlayers) do currentCount += 1 end
			if currentCount > 1 then
				timerLabel.Visible = false
				timerLabel.Text = ""
				activeCountdownPlayer = nil
				return
			end

			timerLabel.Text = tostring(i) .. "s"  -- 🕒 Ukazuje čas s "s"
			task.wait(1)
		end

		if touchingPlayers[player] then
			reward(player)
		end
	end


	-- 🧲 Dotyk
	mushRadius.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and not touchingPlayers[player] then
			touchingPlayers[player] = true
			stayTimes[player] = os.clock()
			updateUI()

			local count = 0
			for _ in pairs(touchingPlayers) do count += 1 end

			if count == maxPlayers then
				-- 👑 Vyhodnotit vítěze
				local longestPlayer
				local earliest = math.huge

				for plr, start in pairs(stayTimes) do
					if start < earliest then
						earliest = start
						longestPlayer = plr
					end
				end

				if longestPlayer then
					reward(longestPlayer)
				end
			elseif count == 1 then
				startCountdown(player)
			end
		end
	end)

	-- 🧼 Konec dotyku
	mushRadius.TouchEnded:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and touchingPlayers[player] then
			touchingPlayers[player] = nil
			stayTimes[player] = nil
			updateUI()

			if activeCountdownPlayer == player and timerLabel then
				timerLabel.Visible = false
				timerLabel.Text = ""
				activeCountdownPlayer = nil
			end
		end
	end)
end

return module
