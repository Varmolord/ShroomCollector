-- Klikací boss: hráči mu společně ubírají HP.
-- Houbu získá ten, kdo dal nejvíc poškození, ostatní dostanou mince podle svého podílu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Progression"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local BossHandler = {}

local MIN_CLICK_INTERVAL = 0.07 -- brzda proti autoclickerům
local MIN_SHARE = 0.1

local function updateGui(model)
	local gui = model:FindFirstChild("HPGui", true)
	if not gui then
		return
	end
	local hp, maxHp = model:GetAttribute("HP"), model:GetAttribute("MaxHP")
	local bar = gui:FindFirstChild("Bar", true)
	if bar then
		bar.Size = UDim2.new(math.clamp(hp / maxHp, 0, 1), 0, 1, 0)
	end
	local hpLabel = gui:FindFirstChild("HPLabel", true)
	if hpLabel then
		hpLabel.Text = hp .. " / " .. maxHp
	end
	local rewardLabel = gui:FindFirstChild("RewardLabel", true)
	if rewardLabel then
		rewardLabel.Text = model:GetAttribute("Value") .. " coins"
	end
end

-- Rozdělí odměnu podle poškození. Vrací vítěze a tabulku mincí pro ostatní.
function BossHandler.SplitReward(damageByPlayer, maxHp, value)
	local winner, best = nil, 0
	for player, damage in pairs(damageByPlayer) do
		if damage > best then
			winner, best = player, damage
		end
	end
	local coins = {}
	for player, damage in pairs(damageByPlayer) do
		local share = damage / maxHp
		if player ~= winner and share >= MIN_SHARE then
			coins[player] = math.floor(value * share)
		end
	end
	return winner, coins
end

function BossHandler.Setup(model, mushroomId, detector, mayInteract, onDefeated)
	local area = model.PrimaryPart
	local damageByPlayer = {}
	local lastClick = {}
	local defeated = false

	updateGui(model)

	detector.MouseClick:Connect(function(player)
		local now = os.clock()
		if defeated or now - (lastClick[player] or 0) < MIN_CLICK_INTERVAL then
			return
		end
		lastClick[player] = now
		if not mayInteract(player) then
			return
		end

		local damage = Progression.ClickDamage(PlayerData.Get(player).Upgrades)
		local crit = math.random() < Progression.CritChance
		if crit then
			damage *= Progression.CritMultiplier
		end
		local hp = model:GetAttribute("HP")
		damage = math.min(damage, hp)
		hp -= damage
		damageByPlayer[player] = (damageByPlayer[player] or 0) + damage
		model:SetAttribute("HP", hp)
		updateGui(model)

		local clickSound = area:FindFirstChild("ClickSound")
		if clickSound then
			clickSound:Play()
		end
		Remotes.Effect:FireAllClients("Hit", {
			Model = model,
			Position = area.Position,
			Damage = damage,
			Crit = crit,
			By = player,
		})

		if hp > 0 then
			return
		end
		defeated = true

		local present = {}
		for attacker, dealt in pairs(damageByPlayer) do
			if PlayerData.Get(attacker) then
				present[attacker] = dealt
			end
		end
		local value = model:GetAttribute("Value")
		local winner, coins = BossHandler.SplitReward(present, model:GetAttribute("MaxHP"), value)
		for helper, amount in pairs(coins) do
			Economy.AddCoins(helper, amount)
			Economy.Emit(helper, "Boss", mushroomId, 1)
			Economy.Popup(helper, "Boss defeated! Your share is " .. amount .. " coins", "good")
		end
		if winner then
			Economy.Collect(winner, mushroomId, value, true)
			PlayerData.Get(winner).Stats.Bosses += 1
			Economy.Emit(winner, "Boss", mushroomId, 1)
			onDefeated({ winner })
		else
			onDefeated({})
		end
	end)
end

return BossHandler
