-- Hlava bosse v dungeonu: jde fázemi a v pevném pořadí provádí útoky z modulu DungeonBosses.
-- Tělo mu dává EnemyService, tvary na zemi a pohyby kreslí klient (Ui/Danger).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Bosses = require(Modules:WaitForChild("DungeonBosses"))
local Caves = require(Modules:WaitForChild("Caves"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local DungeonBoss = {}

local STEP = 1 / 20

local function flat(vector)
	return Vector3.new(vector.X, 0, vector.Z)
end

-- enemy = tělo z EnemyService, tools = { Targets(), Hurt(target, damage), Summon(kind, position) }.
function DungeonBoss.Run(enemy, tools)
	local boss, cave = Bosses.List[enemy.Kind], Caves.List[enemy.Cave]
	local hall = cave.Halls[cave.Guardian.Hall]
	local body, home = enemy.Body, enemy.Position
	local phase, index, quiet = 0, 0, 0

	local function alive()
		return not enemy.Dead and body.Parent ~= nil
	end
	-- Hráči, kteří jsou v jeho síni, nejbližší první.
	local function inHall()
		local result = {}
		for _, target in ipairs(tools.Targets()) do
			if target.Cave == enemy.Cave and flat(target.Root.Position - home).Magnitude < hall[3] + 6 then
				table.insert(result, target)
			end
		end
		table.sort(result, function(a, b)
			return (a.Root.Position - enemy.Position).Magnitude < (b.Root.Position - enemy.Position).Magnitude
		end)
		return result
	end
	local function onFloor(position)
		return Vector3.new(position.X, home.Y, position.Z)
	end
	-- Boss nikdy nevyjde ze své síně.
	local function keepIn(position)
		local offset = flat(position - home)
		local most = hall[3] - 10
		return onFloor(home + (offset.Magnitude > most and offset.Unit * most or offset))
	end
	local function face(target)
		local offset = flat(target.Root.Position - enemy.Position)
		if offset.Magnitude > 0.5 then
			enemy.Facing = offset.Unit
		end
	end
	local function act(name, seconds)
		body:SetAttribute("ActSeconds", seconds)
		body:SetAttribute("ActKind", name)
		body:SetAttribute("Act", (body:GetAttribute("Act") or 0) + 1)
	end
	local function hitAll(shapes, attack)
		for _, target in ipairs(inHall()) do
			for _, shape in ipairs(shapes) do
				if Bosses.Hits(shape, target.Root.Position) then
					if tools.Hurt(target, attack.Damage) > 0 and attack.Slow then
						tools.Slow(target, attack.Slow)
					end
					break
				end
			end
		end
	end

	local function ring(attack)
		local center, seen, reach = enemy.Position, {}, 6
		Remotes.Effect:FireAllClients("DangerRing", { Position = center, Reach = attack.Reach, Speed = attack.Speed, Color = boss.Color })
		while alive() and reach < attack.Reach do
			reach += attack.Speed * task.wait(STEP)
			for _, target in ipairs(inHall()) do
				local offset = target.Root.Position - center
				local state = seen[target.Player] or {}
				seen[target.Player] = state
				-- Stačí být ve vzduchu chvíli kolem toho, kdy vlna projde (vyrovná zpoždění sítě).
				if target.Humanoid.FloorMaterial == Enum.Material.Air or offset.Y > Bosses.JumpHeight + 2.5 then
					state.Air = os.clock()
				end
				if not state.Passed and flat(offset).Magnitude <= reach then
					state.Passed = os.clock()
				end
				if state.Passed and not state.Done and os.clock() - state.Passed > 0.18 then
					state.Done = true
					if not state.Air or state.Air < state.Passed - 0.22 then
						tools.Hurt(target, attack.Damage)
					end
				end
			end
		end
	end

	local function perform(attack, speed)
		local targets = inHall()
		if #targets == 0 then
			return
		end
		local wait = (attack.Wait or 0) * speed
		body:SetAttribute("Hint", attack.Hint)
		if attack.Kind == "Rest" then
			enemy.Resting = true
			body:SetAttribute("Resting", true)
			local ends = os.clock() + attack.Seconds
			while alive() and os.clock() < ends do
				task.wait(STEP)
			end
			enemy.Resting = false
			body:SetAttribute("Resting", nil)
			return
		end
		face(targets[1])
		act(attack.Act, wait)
		if attack.Kind == "Ring" or attack.Kind == "Summon" then
			task.wait(wait)
			if not alive() then
				return
			elseif attack.Kind == "Ring" then
				task.spawn(ring, attack)
			else
				for number = 1, attack.Count do
					local angle = number / attack.Count * math.pi * 2
					tools.Summon(attack.Enemy, keepIn(enemy.Position + Vector3.new(math.cos(angle) * 12, 0, math.sin(angle) * 12)))
				end
			end
			return
		end
		local places = {}
		for number, target in ipairs(targets) do
			places[number] = onFloor(target.Root.Position)
		end
		if attack.Leap then
			places[1] = keepIn(places[1])
		end
		local shapes = Bosses.Shapes(attack, enemy.Position, enemy.Facing, places, math.random)
		Remotes.Effect:FireAllClients("Danger", { Shapes = shapes, Seconds = wait, Color = boss.Color, Ice = cave.Zone == "Frost", Falling = attack.Kind == "Rain" })
		-- Skok začíná až v druhé polovině přípravy, do té doby je vidět, kam boss míří.
		local from, started = enemy.Position, os.clock()
		while alive() and os.clock() - started < wait do
			if attack.Leap then
				local share = math.clamp(((os.clock() - started) / wait - 0.45) / 0.55, 0, 1)
				enemy.Position = from:Lerp(places[1], share)
				enemy.Lift = math.sin(share * math.pi) * 14
			end
			task.wait(STEP)
		end
		enemy.Lift = nil
		if not alive() then
			return
		end
		if attack.Charge then
			local goal, struck = keepIn(enemy.Position + enemy.Facing * attack.Length), {}
			local start, length = enemy.Position, flat(goal - enemy.Position).Magnitude
			local travelled = 0
			while alive() and travelled < length do
				travelled = math.min(length, travelled + 62 * task.wait(STEP))
				enemy.Position = start:Lerp(goal, length > 0 and travelled / length or 1)
				for _, target in ipairs(inHall()) do
					if not struck[target.Player] and flat(target.Root.Position - enemy.Position).Magnitude < attack.Width / 2 + 2 then
						struck[target.Player] = true
						tools.Hurt(target, attack.Damage)
					end
				end
			end
			Remotes.Effect:FireAllClients("DangerHit", { Position = enemy.Position, Radius = 8, Color = boss.Color })
			return
		end
		hitAll(shapes, attack)
	end

	while alive() do
		local targets = inHall()
		if #targets == 0 then
			quiet += STEP * 4
			task.wait(STEP * 4)
			if quiet > Bosses.ResetSeconds and (phase > 0 or enemy.Position ~= home) then
				-- Síň je prázdná: vyléčí se, vrátí a příště začne znovu od první fáze.
				phase, index = 0, 0
				enemy.Position, enemy.Attackers = home, {}
				body:SetAttribute("HP", body:GetAttribute("MaxHP"))
				body:SetAttribute("Fighting", nil)
			end
			continue
		end
		quiet = 0
		if not body:GetAttribute("Fighting") then
			body:SetAttribute("Fighting", true)
			-- Víc hráčů, víc životů.
			local most = math.floor(enemy.Data.HP * (1 + 0.65 * (#targets - 1)))
			body:SetAttribute("MaxHP", most)
			body:SetAttribute("HP", most)
			task.wait(1.2)
			continue
		end
		local now = Bosses.Phase(boss, body:GetAttribute("HP") / body:GetAttribute("MaxHP"))
		if now ~= phase then
			phase, index = now, 0
			body:SetAttribute("Phase", phase)
			if phase > 1 then
				Remotes.Effect:FireAllClients("BossPhase", { Position = body.Position, Phase = phase })
				act("Roar", 0.9)
				task.wait(1.3)
			end
		end
		local info = boss.Phases[phase]
		index = index % #info.Attacks + 1
		body:SetAttribute("Pattern", index)
		perform(info.Attacks[index], info.Speed)
		-- Krátká pauza: natočí se a popojde k nejbližšímu hráči.
		local ends = os.clock() + boss.Pause * info.Speed
		while alive() and os.clock() < ends do
			local dt = task.wait(STEP)
			local nearest = inHall()[1]
			if nearest then
				face(nearest)
				local offset = flat(nearest.Root.Position - enemy.Position)
				if offset.Magnitude > 12 then
					enemy.Position = keepIn(enemy.Position + offset.Unit * enemy.Data.ChaseSpeed * dt)
				end
			end
		end
	end
end

return DungeonBoss
