-- Souboj s bossem: boss se brání těm, kdo na něj útočí. O zásahu rozhoduje server, vzhled kreslí Ui/BossFx.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossAttacks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("BossAttacks"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AuraService = require(script.Parent:WaitForChild("AuraService"))

local BossFight = {}

local FIRST_PAUSE = 1.6
local PUDDLE_TICK = 0.5
local PUDDLE_DAMAGE = 4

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
	if attack.Kind == "Slam" then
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

local function strike(players, attack, points, damage, mushroomId)
	for player in pairs(players) do
		local target = getTarget(player)
		if target then
			for _, point in ipairs(points) do
				if BossAttacks.Hits(attack, point, target.Root.Position) then
					target.Humanoid:TakeDamage(damage) -- respektuje ochranu po oživení
					Remotes.Effect:FireClient(player, "Hurt", { Position = target.Root.Position, Damage = damage })
					AuraService.Give(player, mushroomId)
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
			strike(provoked, attack, points, attack.Damage, mushroomId)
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
