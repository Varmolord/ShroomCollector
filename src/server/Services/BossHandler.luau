-- Klikací boss: hráči mu společně ubírají HP.
-- Odměna se rozdělí mezi všechny přesně podle toho, kolik kdo dal poškození.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossAttacks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("BossAttacks"))
local Progression = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Progression"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BossFight = require(script.Parent:WaitForChild("BossFight"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local BossHandler = {}

local MIN_CLICK_INTERVAL = 0.07 -- brzda proti autoclickerům
local MIN_SHARE = 0.02 -- za jedno náhodné klepnutí odměna není
local BOARD_SIZE = 5
local HEAL_TICK = 0.5
local PEARL_TARGET = 1.7 -- kolikrát je klikací plocha perly větší než perla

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

-- O kolik se boss za dt sekund vyléčí. Nikdy nepřekročí plné životy.
function BossHandler.Heal(hp, most, rate, dt)
	return math.min(most, hp + math.max(1, math.floor(most * rate * dt + 0.5)))
end

function BossHandler.Setup(model, mushroomId, detector, mayInteract, onDefeated, groundAt, award)
	local area = model.PrimaryPart
	local damageByPlayer = {}
	local lastClick = {}
	local defeated = false
	local provoke = BossFight.Setup(model, mushroomId, groundAt)
	local pearl = BossAttacks.List[mushroomId] and BossAttacks.List[mushroomId].Pearl

	-- Jeden zásah hráče do bosse nebo do perly. Vrací poškození a jestli byl kritický, nebo nil, když se nepočítá.
	local function swing(player)
		local now = os.clock()
		if defeated or now - (lastClick[player] or 0) < MIN_CLICK_INTERVAL then
			return nil
		end
		lastClick[player] = now
		if player:GetAttribute("Bubble") or not mayInteract(player) then
			return nil
		end
		local damage = Progression.ClickDamage(PlayerData.Get(player).Upgrades, PlayerData.Get(player))
		local crit = math.random() < Progression.Crit(PlayerData.Get(player))
		return crit and damage * Progression.CritMultiplier or damage, crit
	end

	local function score(player, damage)
		damageByPlayer[player] = (damageByPlayer[player] or 0) + damage
		provoke(player)
		local rows, total = BossHandler.Rank(damageByPlayer), 0
		for _, row in ipairs(rows) do
			total += row.Damage
		end
		model:SetAttribute("Dealt", total)
		model:SetAttribute("Board", BossHandler.Encode(rows))
	end

	local function raisePearl()
		local info = pearl
		pearl = nil -- vysune se jen jednou
		local shape = nil
		for _, part in ipairs(model:GetChildren()) do
			if part:GetAttribute("Joint") == "Pearl" and (not shape or part.Size.X > shape.Size.X) then
				shape = part
			end
		end
		if not shape then
			return -- bez nového modelu by hráči neměli na co klikat
		end
		local scale = model:GetAttribute("LookScale") or 1
		local target = Instance.new("Part")
		target.Name = "PearlTarget"
		target.Shape = Enum.PartType.Ball
		target.Size = shape.Size * PEARL_TARGET
		target.Position = model:GetAttribute("LookOrigin") * (Vector3.new(0, model:GetAttribute("PearlHeight") + BossAttacks.PearlLift, 0) * scale)
		target.Transparency, target.Anchored, target.CanCollide, target.CanTouch = 1, true, false, false
		local most = math.max(5, math.floor(model:GetAttribute("MaxHP") * info.Health + 0.5))
		model:SetAttribute("PearlMax", most)
		model:SetAttribute("Pearl", most)
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = detector.MaxActivationDistance
		click.MouseClick:Connect(function(player)
			local left = model:GetAttribute("Pearl") or 0
			if left <= 0 then
				return
			end
			local damage, crit = swing(player)
			if not damage then
				return
			end
			damage = math.min(damage, left)
			score(player, damage)
			model:SetAttribute("Pearl", left - damage)
			Remotes.Effect:FireAllClients("Hit", { Model = model, Position = target.Position, Damage = damage, Crit = crit, By = player })
			if left - damage <= 0 then
				model:SetAttribute("Stunned", workspace:GetServerTimeNow() + info.Stun)
				target:Destroy()
			end
		end)
		click.Parent = target
		target.Parent = model
		task.spawn(function()
			for _ = 1, info.Seconds / HEAL_TICK do
				task.wait(HEAL_TICK)
				if defeated or not model.Parent or model:GetAttribute("Gone") or model:GetAttribute("Pearl") <= 0 then
					return
				end
				model:SetAttribute("HP", BossHandler.Heal(model:GetAttribute("HP"), model:GetAttribute("MaxHP"), info.Heal, HEAL_TICK))
			end
			model:SetAttribute("Pearl", nil) -- síla došla, perla se schová zpátky
			target:Destroy()
		end)
	end

	detector.MouseClick:Connect(function(player)
		local damage, crit = swing(player)
		if not damage then
			return
		end
		local hp = model:GetAttribute("HP")
		damage = math.min(damage, hp)
		hp -= damage
		model:SetAttribute("HP", hp)
		score(player, damage)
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
			if pearl and hp / model:GetAttribute("MaxHP") < BossAttacks.RageBelow then
				raisePearl()
			end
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
