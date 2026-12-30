-- Souboj s bossem: boss se brání těm, kdo na něj útočí. O zásahu rozhoduje server, vzhled kreslí Ui/BossFx.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossAttacks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("BossAttacks"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local BubbleTrap = require(script.Parent:WaitForChild("BubbleTrap"))

local BossFight = {}

local FIRST_PAUSE = 1.6
local PUDDLE_TICK = 0.5
local PUDDLE_DAMAGE = 6
local WAVE_STEP = 0.05
local WAVE_GRACE = 0.2 -- o kolik dřív nebo později se ještě uzná výskok, vyrovná to zpoždění sítě

local function getTarget(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return { Player = player, Root = root, Humanoid = humanoid }
	end
	return nil
end

-- Kdo na bosse nedávno útočil a je dost blízko.
function BossFight.Targets(provoked, center, now)
	local result = {}
	for player, last in pairs(provoked) do
		local target = now - last <= BossAttacks.ForgetSeconds and getTarget(player)
		if target and (target.Root.Position - center).Magnitude <= BossAttacks.Range then
			table.insert(result, target)
		end
	end
	return result
end

-- Kam útok dopadne. Koule míří na hráče, ty navíc kolem nich.
function BossFight.Points(attack, center, targets, ground, random)
	if attack.Kind == "Slam" or attack.Kind == "Wave" then
		return { center }
	end
	local points = {}
	for _, target in ipairs(targets) do
		local velocity = target.Root.AssemblyLinearVelocity
		local x, z = target.Root.Position.X + velocity.X * 0.35, target.Root.Position.Z + velocity.Z * 0.35
		table.insert(points, ground(x, z) or Vector3.new(x, target.Root.Position.Y - 3, z))
	end
	local first = points[1]
	for _ = 1, first and attack.Extra or 0 do
		local angle, distance = random() * math.pi * 2, attack.Radius * (1.4 + random() * 1.4)
		local x, z = first.X + math.cos(angle) * distance, first.Z + math.sin(angle) * distance
		table.insert(points, ground(x, z) or Vector3.new(x, first.Y, z))
	end
	return points
end

local function hurt(target, damage, mushroomId)
	damage = CombatService.Hurt(target.Player, target.Humanoid, damage)
	if damage <= 0 then
		return -- uskočil
	end
	Remotes.Effect:FireClient(target.Player, "Hurt", { Position = target.Root.Position, Damage = damage })
	AuraService.Give(target.Player, mushroomId)
end

-- Jeden krok vlny. seen = { [hráč] = { Air = kdy byl naposledy ve vzduchu, Hit = kdy ho čelo minulo, Done } }.
-- Vrátí ty, které vlna smetla: neskočili ani chvíli před ní, ani těsně po ní.
function BossFight.WaveStep(attack, center, targets, t, seen, ground)
	local swept, front = {}, BossAttacks.WaveFront(attack, t)
	for _, target in ipairs(targets) do
		local state = seen[target.Player] or {}
		seen[target.Player] = state
		local position = target.Root.Position
		local floor = ground(position.X, position.Z)
		local height = position.Y - (floor and floor.Y or center.Y)
		if height > BossAttacks.JumpHeight then
			state.Air = t
		end
		local distance = math.sqrt((position.X - center.X) ^ 2 + (position.Z - center.Z) ^ 2)
		if not state.Hit and distance <= front and front <= attack.Radius then
			state.Hit = t
		end
		if state.Hit and not state.Done and t >= state.Hit + WAVE_GRACE then
			state.Done = true
			if not (state.Air and state.Air >= state.Hit - WAVE_GRACE) then
				table.insert(swept, target)
			end
		end
	end
	return swept
end

local function strike(players, attack, points, damage, mushroomId)
	for player in pairs(players) do
		local target = getTarget(player)
		if target and not player:GetAttribute("Bubble") then -- v bublině ho nic netrefí
			for _, point in ipairs(points) do
				if BossAttacks.Hits(attack, point, target.Root.Position) then
					hurt(target, damage, mushroomId)
					if attack.Kind == "Bubble" then
						BubbleTrap.Trap(player)
					end
					break
				end
			end
		end
	end
end

-- Vrátí funkci, kterou BossHandler volá při každém zásahu bosse. Boj začne prvním z nich.
function BossFight.Setup(model, mushroomId, ground)
	local style = BossAttacks.List[mushroomId]
	local provoked = {}
	local fighting = false

	local function alive()
		return model.Parent ~= nil and not model:GetAttribute("Gone") and (model:GetAttribute("HP") or 0) > 0
	end

	local function wave(attack, center)
		local seen, t = {}, 0
		while alive() and BossAttacks.WaveFront(attack, t - WAVE_GRACE) < attack.Radius + 2 do
			for _, target in ipairs(BossFight.WaveStep(attack, center, BossFight.Targets(provoked, center, os.clock()), t, seen, ground)) do
				if not target.Player:GetAttribute("Bubble") then
					hurt(target, attack.Damage, mushroomId)
				end
			end
			t += task.wait(WAVE_STEP)
		end
	end

	local function run()
		local area = model.PrimaryPart
		local center = area.Position - Vector3.new(0, area.Size.Y / 2, 0)
		local index = math.random(#style.Attacks)
		task.wait(FIRST_PAUSE)
		while alive() do
			local targets = BossFight.Targets(provoked, center, os.clock())
			if #targets == 0 then
				break
			end
			local rage = model:GetAttribute("HP") / model:GetAttribute("MaxHP") < BossAttacks.RageBelow
			if rage then
				model:SetAttribute("Rage", true)
			end
			index = index % #style.Attacks + 1
			local attack = style.Attacks[index]
			local points = BossFight.Points(attack, center, targets, ground, math.random)
			Remotes.Effect:FireAllClients("BossAttack", {
				Model = model,
				Id = mushroomId,
				Attack = index,
				Points = points,
				Look = targets[1].Root.Position,
			})
			task.wait(attack.Wait)
			if not alive() then
				break -- poražený boss už nikomu neublíží
			end
			if attack.Kind == "Wave" then
				task.spawn(wave, attack, center)
			else
				strike(provoked, attack, points, attack.Damage, mushroomId)
			end
			if attack.Puddle then
				task.spawn(function()
					for _ = 1, attack.Puddle / PUDDLE_TICK do
						task.wait(PUDDLE_TICK)
						if not alive() then
							return
						end
						strike(provoked, attack, points, PUDDLE_DAMAGE, mushroomId)
					end
				end)
			end
			task.wait(style.Pause * (rage and BossAttacks.RageSpeed or 1))
			-- Po rozbití perly je chvíli omráčený.
			while alive() and (model:GetAttribute("Stunned") or 0) > workspace:GetServerTimeNow() do
				task.wait(0.1)
			end
		end
		fighting = false
	end

	return function(player)
		provoked[player] = os.clock()
		if style and not fighting then
			fighting = true
			task.spawn(run)
		end
	end
end

return BossFight
