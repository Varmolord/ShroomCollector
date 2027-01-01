-- Hlídá, jestli hráč splnil, co houba chce (viz Modules/Challenges). Kruhy pro víc hráčů řeší GatherHandler.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Auras = require(Modules:WaitForChild("Auras"))
local Challenges = require(Modules:WaitForChild("Challenges"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local GatherHandler = require(script.Parent:WaitForChild("GatherHandler"))

local ChallengeHandler = {}

local MIN_CLICK_INTERVAL = 0.07
local FAIL_COOLDOWN = 1.2
local TICK = 0.1

local function rootOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root and humanoid and humanoid.Health > 0 and root or nil, humanoid
end

-- Chyba: houba se brání. Zraní hráče a dá mu svůj špatný efekt.
local failedAt = setmetatable({}, { __mode = "k" })
function ChallengeHandler.Fail(player, id, position)
	local now = os.clock()
	if now - (failedAt[player] or -100) < FAIL_COOLDOWN then
		return
	end
	failedAt[player] = now
	local challenge, status = Challenges.List[id], Auras.StatusOf(id)
	local root, humanoid = rootOf(player)
	if status and (Auras.IsBad(status) or challenge.Fail) then
		AuraService.Give(player, id)
	end
	if root and challenge.Hurt then
		humanoid:TakeDamage(challenge.Hurt)
		Remotes.Effect:FireClient(player, "Hurt", { Position = root.Position, Damage = challenge.Hurt })
	end
	if challenge.Puff then
		Remotes.Effect:FireAllClients("SporePuff", { Position = position, Color = challenge.Puff })
	end
	Remotes.Effect:FireClient(player, "Failed", { Position = position, Id = id })
end

-- Jeden krok stání bez hnutí. Vrací nový čas a jestli se hráč právě pohnul.
function ChallengeHandler.Stand(seconds, inside, speed, dt)
	if not inside then
		return 0, false
	elseif speed > Challenges.MoveLimit then
		return 0, seconds > 1.5
	end
	return seconds + dt, false
end

-- ctx: Area, Spot, GroundAt, MayInteract, Detector, Win(players), Award(player), Move(position), FindSpot(origin, from)
function ChallengeHandler.Setup(model, id, ctx)
	local challenge = Challenges.List[id]
	local start = workspace:GetServerTimeNow()
	model:SetAttribute("Challenge", challenge.Kind)
	model:SetAttribute("ChallengeStart", start)
	model:SetAttribute("Progress", 0)

	local function alive()
		return model.Parent ~= nil and not model:GetAttribute("Gone")
	end
	local function age()
		return workspace:GetServerTimeNow() - start
	end
	local function loop(step)
		task.spawn(function()
			while alive() do
				task.wait(TICK)
				if alive() and step(TICK) then
					return
				end
			end
		end)
	end
	local function onClick(handler)
		local last = setmetatable({}, { __mode = "k" })
		ctx.Detector().MouseClick:Connect(function(player)
			local now = os.clock()
			if alive() and now - (last[player] or -100) >= MIN_CLICK_INTERVAL and ctx.MayInteract(player) then
				last[player] = now
				handler(player)
			end
		end)
	end
	local function progress(share)
		model:SetAttribute("Progress", math.clamp(share, 0, 1))
	end

	if challenge.Kind == "Circle" then
		GatherHandler.Setup(model, id, { GatherRadius = challenge.GatherRadius, GatherSeconds = challenge.GatherSeconds, MaxPlayers = challenge.MaxPlayers, RarityColor = ctx.Color }, ctx.Spot, ctx.GroundAt, ctx.MayInteract, ctx.Win, ctx.Award)
	elseif challenge.Kind == "Tap" then
		local count, lastTap, taps = 0, os.clock(), {}
		onClick(function(player)
			count += 1
			lastTap = os.clock()
			taps[player] = (taps[player] or 0) + 1
			progress(count / challenge.Count)
			model:SetAttribute("Tapped", (model:GetAttribute("Tapped") or 0) + 1)
			if count >= challenge.Count then
				-- Houbu dostane, kdo se nadřel nejvíc.
				local best = player
				for other, amount in pairs(taps) do
					if amount > taps[best] and other.Parent then
						best = other
					end
				end
				count = 0
				if ctx.Award(best) then
					ctx.Win({ best })
				else
					progress(0)
				end
			end
		end)
		loop(function(dt)
			if count > 0 then
				count = Challenges.Sink(count, os.clock() - lastTap, dt)
				progress(count / challenge.Count)
				if count == 0 then
					for player in pairs(taps) do
						if taps[player] >= challenge.Count / 2 then
							ChallengeHandler.Fail(player, id, ctx.Area.Position)
						end
					end
					taps = {}
				end
			end
		end)
	elseif challenge.Kind == "Timing" then
		local hits, lastCycle = 0, {}
		onClick(function(player)
			if not Challenges.Hits(challenge, age()) then
				hits = 0
				progress(0)
				ChallengeHandler.Fail(player, id, ctx.Area.Position)
				return
			end
			-- Za jedno otevření se počítá jeden zásah.
			local cycle = math.floor((age() - Challenges.Grace) / (challenge.Open + challenge.Shut))
			if lastCycle[player] == cycle then
				return
			end
			lastCycle[player] = cycle
			hits += 1
			progress(hits / challenge.Count)
			model:SetAttribute("Tapped", (model:GetAttribute("Tapped") or 0) + 1)
			if hits >= challenge.Count and ctx.Award(player) then
				ctx.Win({ player })
			end
		end)
	elseif challenge.Kind == "Gaze" then
		onClick(function(player)
			local root = rootOf(player)
			local offset = root and root.Position - ctx.Area.Position
			if not offset then
				return
			elseif Challenges.Sees(challenge, age(), offset.X, offset.Z) and Challenges.Sees(challenge, age() - Challenges.Grace, offset.X, offset.Z) then
				ChallengeHandler.Fail(player, id, ctx.Area.Position)
			elseif ctx.Award(player) then
				ctx.Win({ player })
			end
		end)
		if not challenge.Fail then
			-- Paprsek zraňuje každého, koho zasáhne.
			loop(function()
				for _, player in ipairs(Players:GetPlayers()) do
					local root = rootOf(player)
					local offset = root and root.Position - ctx.Area.Position
					if offset and math.abs(offset.Y) < 12 and Challenges.Sees(challenge, age(), offset.X, offset.Z) and Challenges.Sees(challenge, age() - 0.5, offset.X, offset.Z) and ctx.MayInteract(player) then
						ChallengeHandler.Fail(player, id, ctx.Area.Position)
					end
				end
			end)
		end
	elseif challenge.Kind == "Still" then
		local times = setmetatable({}, { __mode = "k" })
		loop(function(dt)
			local most = 0
			for _, player in ipairs(Players:GetPlayers()) do
				local root = rootOf(player)
				local offset = root and root.Position - ctx.Spot
				local inside = offset ~= nil and offset.X ^ 2 + offset.Z ^ 2 <= challenge.Radius ^ 2 and math.abs(offset.Y) < 15
				local moved
				times[player], moved = ChallengeHandler.Stand(times[player] or 0, inside, root and root.AssemblyLinearVelocity.Magnitude or 0, dt)
				if moved and times[player] == 0 then
					ChallengeHandler.Fail(player, id, ctx.Area.Position)
				end
				if times[player] >= challenge.Seconds then
					times[player] = 0
					if ctx.MayInteract(player) and ctx.Award(player) then
						ctx.Win({ player })
						return true
					end
				end
				most = math.max(most, times[player])
			end
			progress(most / challenge.Seconds)
			return false
		end)
	elseif challenge.Kind == "Hop" then
		local caught, lastCatch = 0, os.clock()
		onClick(function(player)
			if os.clock() - lastCatch < 0.45 then
				return -- je zrovna ve vzduchu
			end
			lastCatch = os.clock()
			caught += 1
			progress(caught / challenge.Count)
			local root = rootOf(player)
			local spot = caught < challenge.Count and root and ctx.FindSpot(ctx.Area.Position, root.Position)
			if spot then
				ctx.Move(spot)
			elseif ctx.Award(player) then
				ctx.Win({ player })
			end
		end)
		loop(function()
			if caught > 0 and os.clock() - lastCatch > Challenges.HopPause then
				caught = 0
				progress(0)
			end
		end)
	elseif challenge.Kind == "Shards" then
		local shards, hunter, ending = {}, nil, 0
		local function clear()
			for _, shard in ipairs(shards) do
				shard.Part:Destroy()
			end
			shards, hunter = {}, nil
			model:SetAttribute("ShardsUntil", nil)
			progress(0)
		end
		onClick(function(player)
			if hunter then
				return
			end
			hunter, ending = player, workspace:GetServerTimeNow() + challenge.Seconds
			local turn = math.random() * math.pi * 2
			for index = 1, challenge.Count do
				local angle, distance = turn + index / challenge.Count * math.pi * 2, 9 + math.random() * 8
				local x, z = ctx.Spot.X + math.cos(angle) * distance, ctx.Spot.Z + math.sin(angle) * distance
				local ground = ctx.GroundAt(x, z) or Vector3.new(x, ctx.Spot.Y, z)
				-- Neviditelný střed, vzhled kreslí klient (Ui/ChallengeFx).
				local part = Instance.new("Part")
				part.Name = "Shard"
				part.Size = Vector3.one
				part.Position = ground + Vector3.new(0, 2.6, 0)
				part.Transparency = 1
				part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
				part.Parent = model
				table.insert(shards, { Part = part, Position = part.Position })
			end
			model:SetAttribute("ShardsUntil", ending - start)
		end)
		loop(function()
			if not hunter then
				return false
			end
			for index = #shards, 1, -1 do
				-- Pomáhat můžou všichni, houbu dostane ten, kdo začal.
				for _, player in ipairs(Players:GetPlayers()) do
					local root = rootOf(player)
					local offset = root and root.Position - shards[index].Position
					if offset and offset.X ^ 2 + offset.Z ^ 2 < Challenges.ShardReach ^ 2 and math.abs(offset.Y) < 9 then
						Remotes.Effect:FireClient(player, "Shard", { Position = shards[index].Position, Pitch = 1 + (challenge.Count - #shards) * 0.08 })
						shards[index].Part:Destroy()
						table.remove(shards, index)
						progress(1 - #shards / challenge.Count)
						break
					end
				end
			end
			if #shards == 0 then
				local winner = hunter
				if winner.Parent and ctx.Award(winner) then
					ctx.Win({ winner })
					return true
				end
				clear()
			elseif workspace:GetServerTimeNow() > ending then
				ChallengeHandler.Fail(hunter, id, ctx.Area.Position)
				clear()
			end
			return false
		end)
	end
end

return ChallengeHandler
