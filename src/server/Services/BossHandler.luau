-- Klikací boss: hráči mu společně ubírají HP.
-- Odměna se rozdělí mezi všechny přesně podle toho, kolik kdo dal poškození.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Progression"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BossFight = require(script.Parent:WaitForChild("BossFight"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local BossHandler = {}

local MIN_CLICK_INTERVAL = 0.07 -- brzda proti autoclickerům
local MIN_SHARE = 0.02 -- za jedno náhodné klepnutí odměna není
local BOARD_SIZE = 5

-- Pořadí podle poškození s podílem každého hráče. Podíly dohromady dají 1.
function BossHandler.Rank(damageByPlayer)
	local total, rows = 0, {}
	for _, damage in pairs(damageByPlayer) do
		total += damage
	end
	for player, damage in pairs(damageByPlayer) do
		table.insert(rows, { Player = player, Damage = damage, Share = damage / total })
	end
	table.sort(rows, function(a, b)
		return a.Damage > b.Damage
	end)
	return rows
end

-- Pro Boss UI: "userId:poškození;userId:poškození" od nejlepšího.
function BossHandler.Encode(rows)
	local parts = {}
	for index = 1, math.min(BOARD_SIZE, #rows) do
		table.insert(parts, rows[index].Player.UserId .. ":" .. rows[index].Damage)
	end
	return table.concat(parts, ";")
end

function BossHandler.Setup(model, mushroomId, detector, mayInteract, onDefeated, groundAt, award)
	local area = model.PrimaryPart
	local damageByPlayer = {}
	local lastClick = {}
	local defeated = false
	local provoke = BossFight.Setup(model, mushroomId, groundAt)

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
		provoke(player)
		model:SetAttribute("HP", hp)
		model:SetAttribute("Board", BossHandler.Encode(BossHandler.Rank(damageByPlayer)))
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
		-- Každý dostane z hodnoty i zkušeností přesně takový díl, jaký udělal poškození.
		local rows, winners, board = BossHandler.Rank(present), {}, {}
		for _, row in ipairs(rows) do
			local earned = 0
			if row.Share >= MIN_SHARE then
				earned = award(row.Player, row.Share) or 0
				PlayerData.Get(row.Player).Stats.Bosses += 1
				Economy.Emit(row.Player, "Boss", mushroomId, 1)
				table.insert(winners, row.Player)
			end
			table.insert(board, { Name = row.Player.DisplayName or row.Player.Name, UserId = row.Player.UserId, Damage = row.Damage, Share = row.Share, Value = earned })
		end
		local result = { Id = mushroomId, Variant = model:GetAttribute("Variant"), Board = board }
		for player in pairs(present) do
			Remotes.Effect:FireClient(player, "BossResult", result)
		end
		onDefeated(winners)
	end)
end

return BossHandler
