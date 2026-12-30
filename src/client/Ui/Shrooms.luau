-- Pohyb hub: vznášející se jiskry, obíhající prstence, křídla motýla, dýchající bossové a jejich porážka.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BossAttacks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("BossAttacks"))
local Challenges = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Challenges"))
local Variants = require(ReplicatedStorage.Modules:WaitForChild("Variants"))
local Voices = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MushroomVoices"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Shrooms = {}

local ACTIVE_DISTANCE = 75
local HIT_SECONDS = 0.35
local DOWN_SECONDS = 0.7
local CROWN_SECONDS = 2.6
local WING_PIVOT = Vector3.new(0, 2.4, 0)
local EYES = { Vector3.new(0, 2.3, 0.1), Vector3.new(1.35, 1.7, 0.2), Vector3.new(-1.3, 2, 0.2), Vector3.new(0.8, 0.95, 0.9) }
local BUMP_DISTANCE = 6 -- jak blízko musí hráč projít, aby se houba zakývala
local WOBBLE_SECONDS = 1.3
local HOP_SECONDS = 0.42

local v = Vector3.new
local SHOULDER, HIP = v(3.4, 4.2, 2.6), v(3.8, 3.7, 0) -- klouby Útesáka, vlevo zrcadlově

Shrooms.PearlBroke = nil -- nastaví Ui/BossFx
local active = {} -- [model] = { Parts, Origin, Scale, Boss, Seed, HitAt }
local fallen = {} -- poražení bossové, kteří ještě dohrávají animaci

-- Posun jednoho kloubu v souřadnicích předlohy. Vrací nil, když se díl nehýbe.
-- look = místo hráče v souřadnicích předlohy, když je poblíž.
-- act = co právě dělá boss: { Kind, Time, Wait }, pearl = jak moc je vysunutá perla (0 až 1).
function Shrooms.Joint(joint, t, seed, look, act, pearl)
	if joint == "ClawL" or joint == "ClawR" then
		return Shrooms.Claw(joint == "ClawR" and 1 or -1, t, seed, act)
	elseif joint == "LegL" or joint == "LegR" then
		local side = joint == "LegR" and 1 or -1
		local pivot = v(HIP.X * side, HIP.Y, HIP.Z)
		return CFrame.new(pivot) * CFrame.Angles(math.sin(t * 2.4 + seed + side) * 0.05, 0, math.sin(t * 1.9 + seed + side * 1.3) * 0.03) * CFrame.new(-pivot)
	elseif joint == "Pearl" then
		local up = pearl or 0
		return CFrame.new(0, BossAttacks.PearlLift * up + math.sin(t * 3) * 0.25 * up, 0)
	end
	local eye = joint:match("^Eye(%d)")
	if eye then
		-- Oči hráče sledují. Každé se otáčí kolem svého středu a občas uhne jinam.
		local pivot = EYES[tonumber(eye)]
		local yaw, pitch = math.sin(t * 0.7 + tonumber(eye) * 2) * 0.35, 0
		if look then
			local offset = look - pivot
			yaw = math.clamp(math.atan2(offset.X, offset.Z), -1.3, 1.3)
			pitch = math.clamp(-math.atan2(offset.Y, math.sqrt(offset.X ^ 2 + offset.Z ^ 2)), -0.7, 0.7)
		end
		return CFrame.new(pivot) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.new(-pivot)
	end
	local group = joint:match("^Float(%d)")
	if group then
		local phase = t * (1.1 + tonumber(group) * 0.25) + tonumber(group) * 2.1 + seed
		return CFrame.new(math.sin(phase * 0.6) * 0.08, math.sin(phase) * 0.2, 0)
	elseif joint == "Spin" then
		return CFrame.Angles(0, t * 0.9 + seed, 0)
	elseif joint == "WingL" or joint == "WingR" then
		-- Chvíli mává, chvíli odpočívá.
		local rest = math.clamp(math.sin(t * 0.5 + seed) * 2 + 0.6, 0.15, 1)
		local flap = math.sin(t * 7 + seed) * 0.4 * rest * (joint == "WingR" and 1 or -1)
		return CFrame.new(WING_PIVOT) * CFrame.Angles(0, 0, flap) * CFrame.new(-WING_PIVOT)
	end
	return nil
end

-- Klepeto se otáčí v rameni. Před vlnou se obě zvednou a prásknou do země, ježky hází pravým, u bublin se rozevřou.
function Shrooms.Claw(side, t, seed, act)
	local lift, spread = math.sin(t * 1.5 + seed + side) * 0.07, math.sin(t * 1.1 + seed) * 0.05
	if act then
		local time, wait = act.Time, act.Wait
		local back = 1 - math.clamp((time - wait) / 0.35, 0, 1)
		if act.Kind == "Wave" then
			local strike = wait - 0.16
			if time < strike then
				lift = -0.6 * math.sin(math.min(time / (wait * 0.5), 1) * math.pi / 2)
			else
				lift = -0.6 + 2.1 * math.min((time - strike) / 0.16, 1)
				lift *= back
			end
		elseif act.Kind == "Throw" and side == 1 then
			local release = wait * 0.35
			lift = time < release and -0.7 * math.sin(time / release * math.pi / 2) or math.max(0, 1.1 - (time - release) * 2.2)
		elseif act.Kind == "Bubble" then
			local open = math.sin(math.min(time / (wait * 0.4), 1) * math.pi / 2) * back
			lift, spread = lift + math.sin(time * 26) * 0.05 * open, 0.5 * open
		end
	end
	local pivot = v(SHOULDER.X * side, SHOULDER.Y, SHOULDER.Z)
	return CFrame.new(pivot) * CFrame.Angles(lift, 0, -spread * side) * CFrame.new(-pivot)
end

-- Boss dýchá, kolébá se a po zásahu sebou škubne dozadu.
function Shrooms.Boss(t, seed, sinceHit)
	local pose = CFrame.new(0, math.abs(math.sin(t * 1.6 + seed)) * 0.06, 0) * CFrame.Angles(0, math.sin(t * 0.7 + seed) * 0.12, math.sin(t * 1.6 + seed) * 0.03)
	if sinceHit and sinceHit < HIT_SECONDS then
		local power = 1 - sinceHit / HIT_SECONDS
		pose *= CFrame.Angles(-0.28 * power, 0, math.sin(sinceHit * 45) * 0.14 * power)
	end
	return pose
end

-- Póza při útoku. t je čas od začátku, wait kdy útok dopadne.
function Shrooms.AttackPose(kind, t, wait)
	if t > wait + 0.35 then
		return nil
	end
	if kind == "Slam" then
		if t < wait * 0.55 then
			-- Přikrčí se a třese se.
			local crouch = math.sin(math.min(t / (wait * 0.4), 1) * math.pi / 2)
			return CFrame.new(math.sin(t * 50) * 0.05 * crouch, -0.35 * crouch, 0) * CFrame.Angles(0.12 * crouch, 0, 0)
		elseif t < wait then
			local jump = (t - wait * 0.55) / (wait * 0.45)
			return CFrame.new(0, -0.35 * (1 - jump) + 4 * jump * (1 - jump) * 2.6, 0) * CFrame.Angles(-0.2 * math.sin(jump * math.pi), 0, 0)
		end
		local settle = 1 - (t - wait) / 0.35
		return CFrame.new(0, -0.4 * settle, 0) * CFrame.Angles(0, 0, math.sin((t - wait) * 40) * 0.06 * settle)
	end
	if kind == "Wave" then
		-- Vzepře se dozadu a dopadne.
		if t < wait then
			local rear = math.sin(math.min(t / (wait * 0.6), 1) * math.pi / 2)
			return CFrame.new(0, 0.5 * rear, 0) * CFrame.Angles(-0.2 * rear, 0, math.sin(t * 40) * 0.012 * rear)
		end
		local settle = 1 - (t - wait) / 0.35
		return CFrame.new(0, -0.3 * settle, 0) * CFrame.Angles(0.14 * settle, 0, 0)
	elseif kind == "Bubble" then
		local puff = math.sin(math.clamp(t / wait, 0, 1) * math.pi)
		return CFrame.new(0, 0.35 * puff + math.sin(t * 22) * 0.05 * puff, 0) * CFrame.Angles(-0.12 * puff, 0, 0)
	end
	-- Hod: nápřah dozadu, prudký švih dopředu a návrat.
	local release = wait * 0.35
	if t < release then
		return CFrame.Angles(-0.38 * math.sin(t / release * math.pi / 2), 0, 0)
	end
	local after = math.clamp((t - release) / 0.55, 0, 1)
	return CFrame.Angles(after < 0.25 and -0.38 + after / 0.25 * 0.75 or 0.37 * (1 - (after - 0.25) / 0.75), 0, 0)
end

-- Zakývání, když kolem houby někdo projde. angle = směr k hráči, houba se od něj odkloní a zhoupne zpátky.
function Shrooms.Wobble(t, angle)
	if t >= WOBBLE_SECONDS then
		return nil
	end
	local lean = math.exp(-3.2 * t) * math.sin(t * 13) * 0.3
	return CFrame.new(0, math.abs(math.sin(t * 13)) * math.exp(-4 * t) * 0.12, 0) * CFrame.Angles(-math.cos(angle) * lean, 0, math.sin(angle) * lean)
end

-- Pohyb podle toho, co houba po hráči chce. tapped = jak dávno ji někdo zatáhl, facing = kam míří její předek.
function Shrooms.Challenge(challenge, t, progress, tapped, facing)
	local pose_ = nil
	if challenge.Kind == "Timing" then
		-- Zavřená je zalezlá v zemi, chvíli před otevřením se zachvěje.
		local open, left = Challenges.IsOpen(challenge, t)
		local length = open and challenge.Open or challenge.Shut
		local edge = math.clamp((length - left) / 0.16, 0, 1)
		local down = open and 1 - edge or edge
		local shake = not open and left < 0.45 and math.sin(t * 55) * 0.05 or 0
		pose_ = CFrame.new(shake, -0.95 * down, 0)
	elseif challenge.Kind == "Gaze" then
		pose_ = CFrame.Angles(0, Challenges.LookAngle(challenge, t) - facing, 0)
	elseif challenge.Kind == "Tap" and progress > 0 then
		pose_ = CFrame.new(0, progress * 0.45, 0) -- pomalu leze ze země
	elseif challenge.Kind == "Shards" and progress > 0 then
		pose_ = CFrame.Angles(0, t * 5, 0)
	end
	if tapped and tapped < 0.3 then
		local power = 1 - tapped / 0.3
		pose_ = (pose_ or CFrame.new()) * CFrame.new(0, math.sin(tapped / 0.3 * math.pi) * 0.3, 0) * CFrame.Angles(math.sin(tapped * 50) * 0.16 * power, 0, math.cos(tapped * 43) * 0.16 * power)
	end
	return pose_
end

-- Skok na nové místo. shift = o kolik je staré místo jinde (v jednotkách předlohy), t = 0 až 1.
function Shrooms.Hop(shift, t)
	local left = 1 - t * t * (3 - 2 * t)
	return CFrame.new(shift * left + v(0, math.sin(t * math.pi) * 2.6, 0)) * CFrame.Angles(0, t * math.pi * 2, 0)
end

local function track(model)
	local origin, scale = model:GetAttribute("LookOrigin"), model:GetAttribute("LookScale")
	if not origin then
		return nil
	end
	local boss = model:GetAttribute("MaxHP") ~= nil
	local parts = {}
	for _, part in ipairs(model:GetChildren()) do
		local joint = part:GetAttribute("Joint")
		if part:IsA("BasePart") and part ~= model.PrimaryPart and part.Name ~= "Area" and part.Name ~= "PearlTarget" and part.Name ~= "RingLight" then
			local offset = origin:ToObjectSpace(part.CFrame)
			table.insert(parts, { Part = part, Joint = joint or "Body", Position = offset.Position / scale, Rotation = offset.Rotation })
		end
	end
	return { Parts = parts, Origin = origin, Scale = scale, Boss = boss, Seed = math.random() * 10 }
end

local function pose(entry, body, t, look)
	-- Když houba stojí, hýbou se jen klouby. Po dokývání se ještě jednou srovná celá.
	local whole = body ~= nil or entry.Moved
	entry.Moved = body ~= nil
	for _, info in ipairs(entry.Parts) do
		if info.Joint == "Body" and not whole then
			continue
		end
		local moved = Shrooms.Joint(info.Joint, t, entry.Seed, look, entry.Act, entry.Pearl)
		local place = CFrame.new(info.Position) * info.Rotation
		if moved then
			place = moved * place
		end
		if body then
			place = body * place
		end
		info.Part.CFrame = entry.Origin * CFrame.new(place.Position * entry.Scale) * place.Rotation
	end
end

-- Zásah bosse. Vrací false, když ho neanimujeme (starý model bez kloubů).
function Shrooms.Hit(model)
	local entry = active[model]
	if entry and entry.Boss then
		entry.HitAt = os.clock()
		return true
	end
	return false
end

-- Boss útočí. look = místo, na které se při tom otočí.
function Shrooms.Attack(model, kind, wait, look)
	local entry = active[model]
	if entry then
		entry.Attack = { Kind = kind, Wait = wait, Start = os.clock() }
		local offset = entry.Origin:PointToObjectSpace(look)
		entry.Turn = math.atan2(offset.X, offset.Z)
	end
end

local function bossPose(model, entry, now, dt)
	-- Rozzuřený boss dýchá rychleji.
	local t = now * (model:GetAttribute("Rage") and 2.2 or 1)
	local pose_ = Shrooms.Boss(t, entry.Seed, entry.HitAt and now - entry.HitAt)
	if entry.Attack then
		local attack = Shrooms.AttackPose(entry.Attack.Kind, now - entry.Attack.Start, entry.Attack.Wait)
		if attack then
			pose_ = attack * pose_
			entry.Act = { Kind = entry.Attack.Kind, Time = now - entry.Attack.Start, Wait = entry.Attack.Wait }
		else
			entry.Act = nil
			entry.Attack = nil
		end
	end
	if (model:GetAttribute("Stunned") or 0) > workspace:GetServerTimeNow() then
		pose_ = CFrame.new(0, -0.7, 0) * CFrame.Angles(0.06, math.sin(now * 5) * 0.12, math.sin(now * 3.5) * 0.1) * pose_ -- motá se mu hlava
	end
	-- Perla: vysunutá léčí, rozbitá zmizí.
	local pearl = model:GetAttribute("Pearl")
	local up = pearl and pearl > 0 and 1 or 0
	entry.Pearl = (entry.Pearl or up) + (up - (entry.Pearl or up)) * (1 - math.exp(-dt * 4))
	if pearl == 0 and not entry.Broken then
		entry.Broken = true
		for _, info in ipairs(entry.Parts) do
			if info.Joint == "Pearl" then
				if info.Part.Size.Y > 1 and Shrooms.PearlBroke then
					Shrooms.PearlBroke(info.Part.Position)
				end
				info.Part.Transparency = 1
			end
		end
	end
	-- K cíli se otáčí nejkratší cestou.
	local difference = ((entry.Turn or 0) - (entry.Yaw or 0) + math.pi) % (math.pi * 2) - math.pi
	entry.Yaw = (entry.Yaw or 0) + difference * (1 - math.exp(-dt * 7))
	return CFrame.Angles(0, entry.Yaw, 0) * pose_
end

---------------------------------------------------------------- porážka
function Shrooms.Down(info)
	local looks = ReplicatedStorage:FindFirstChild("Mushrooms")
	local look = looks and looks:FindFirstChild(info.Id)
	look = look and Variants.Build(look, info.Id, info.Variant)
	if not look or (info.Origin.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > ACTIVE_DISTANCE * 2 then
		return
	end
	local model = look
	local parts = {}
	for _, part in ipairs(model:GetChildren()) do
		if info.NoPearl and part:GetAttribute("Joint") == "Pearl" then
			part:Destroy() -- perlu už hráči rozbili
		elseif part:IsA("BasePart") then
			part.Anchored = true
			table.insert(parts, { Part = part, Crown = part:GetAttribute("Joint") == "Crown" or part:GetAttribute("Joint") == "Pearl", Position = part.CFrame.Position, Rotation = part.CFrame.Rotation, Size = part.Size })
		end
	end
	model.Parent = workspace
	table.insert(fallen, { Model = model, Parts = parts, Origin = info.Origin, Scale = info.Scale, Start = os.clock(), Side = math.random() < 0.5 and 1 or -1 })
end

-- Tělo se zatočí a zmenší do země, koruna (nebo klobouk) odletí, dopadne vedle a po chvíli zmizí.
function Shrooms.DownPose(part, t, side)
	if not part.Crown then
		local share = math.clamp(t / DOWN_SECONDS, 0, 1)
		local size = 1 - share * share
		local turn = CFrame.Angles(0, share * share * 7, math.sin(share * 9) * 0.2)
		return turn * CFrame.new(part.Position * size) * part.Rotation, size
	end
	local flight = math.clamp(t / 0.9, 0, 1)
	local height = part.Position.Y * (1 - flight) + 4 * flight * (1 - flight) * 3.2 + 0.35 * flight
	local spot = v(part.Position.X + side * flight * 3, height, part.Position.Z + flight * 1.5)
	local size = 1 - math.clamp((t - CROWN_SECONDS + 0.3) / 0.3, 0, 1)
	return CFrame.new(spot) * CFrame.Angles(flight * math.pi * 2 * side, 0, flight * 0.35 * side) * part.Rotation, size
end

local function updateFallen(now)
	for index = #fallen, 1, -1 do
		local entry = fallen[index]
		local t = now - entry.Start
		if t > CROWN_SECONDS then
			entry.Model:Destroy()
			table.remove(fallen, index)
		else
			for _, info in ipairs(entry.Parts) do
				local place, size = Shrooms.DownPose(info, t, entry.Side)
				info.Part.Transparency = size <= 0.02 and 1 or 0
				info.Part.Size = info.Size * entry.Scale * math.max(size, 0.02)
				info.Part.CFrame = entry.Origin * CFrame.new(place.Position * entry.Scale) * place.Rotation
			end
		end
	end
end

function Shrooms.Start()
	-- Jednou za chvíli se vybere, co je blízko. Hýbe se jen to.
	task.spawn(function()
		while true do
			local camera = workspace.CurrentCamera.CFrame.Position
			local near = {}
			for _, model in ipairs(CollectionService:GetTagged("Mushroom")) do
				local origin = model:GetAttribute("LookOrigin")
				if origin and not model:GetAttribute("Gone") and (origin.Position - camera).Magnitude < ACTIVE_DISTANCE then
					near[model] = true
					-- Se streamováním se díly mohou objevit až po chvíli, proto se počet hlídá.
					local count = #model:GetChildren()
					if not active[model] or active[model].Count ~= count then
						local before = active[model]
						active[model] = track(model)
						active[model].Count = count
						if before then
							-- Už rozpohybované díly si nechají původní klidovou polohu.
							local known = {}
							for _, info in ipairs(before.Parts) do
								known[info.Part] = info
							end
							for slot, info in ipairs(active[model].Parts) do
								active[model].Parts[slot] = known[info.Part] or info
							end
							for _, key in ipairs({ "Seed", "HitAt", "Attack", "Turn", "Yaw", "Act", "Pearl", "Broken", "Hop", "Tapped", "TapAt", "Moved" }) do
								active[model][key] = before[key]
							end
						end
					end
				end
			end
			for model in pairs(active) do
				if not near[model] then
					active[model] = nil
				end
			end
			task.wait(0.4)
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local moving = root and root.AssemblyLinearVelocity.Magnitude > 3
		for model, entry in pairs(active) do
			local origin = model:GetAttribute("LookOrigin")
			if origin and origin ~= entry.Origin then
				entry.Hop = { Shift = origin:PointToObjectSpace(entry.Origin.Position) / entry.Scale, Start = now }
				entry.Origin = origin
				Sounds.At("BossThrow", origin.Position, 1.9, 0.5)
			end
			local look = root and entry.Origin:PointToObjectSpace(root.Position + v(0, 1.5, 0)) / entry.Scale
			local distance = root and (root.Position - entry.Origin.Position).Magnitude or math.huge
			local body = nil
			if entry.Boss then
				body = bossPose(model, entry, now, dt)
			else
				local close = distance < BUMP_DISTANCE + entry.Scale * 1.5 and moving
				if close and not entry.Close then
					entry.Wobble, entry.Side = now, math.atan2(look.X, look.Z)
					local voice = Voices[model:GetAttribute("MushroomId")]
					if voice then
						-- Velké houby zní hlouběji.
						Sounds.At(voice, entry.Origin.Position, math.clamp(1.25 - entry.Scale * 0.12, 0.75, 1.25) * Sounds.Vary(), 0.8)
					end
				end
				entry.Close = close
				body = entry.Wobble and Shrooms.Wobble(now - entry.Wobble, entry.Side)
				local challenge = model:GetAttribute("Challenge") and Challenges.List[model:GetAttribute("MushroomId")]
				if challenge then
					local tapped = model:GetAttribute("Tapped")
					if tapped ~= entry.Tapped then
						entry.Tapped, entry.TapAt = tapped, now
						Sounds.At("Hit", entry.Origin.Position, 0.9 + (model:GetAttribute("Progress") or 0) * 0.8, 0.7)
					end
					local front = entry.Origin:VectorToWorldSpace(v(0, 0, 1))
					local t = workspace:GetServerTimeNow() - (model:GetAttribute("ChallengeStart") or 0)
					local act = Shrooms.Challenge(challenge, t, model:GetAttribute("Progress") or 0, entry.TapAt and now - entry.TapAt, math.atan2(front.X, front.Z))
					body = act and body and act * body or act or body
					look = challenge.Kind ~= "Gaze" and look or nil
				end
				if entry.Hop then
					local share = (now - entry.Hop.Start) / HOP_SECONDS
					if share >= 1 then
						entry.Hop = nil
					else
						body = Shrooms.Hop(entry.Hop.Shift, share)
					end
				end
			end
			pose(entry, body, now, distance < 40 and look or nil)
		end
		updateFallen(now)
	end)
end

return Shrooms
