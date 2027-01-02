-- Souboj u hráče: ovládání, míření, pohyby rukou při útoku, stopy za zbraní, střely a výbuchy.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Stamina = require(Modules:WaitForChild("Stamina"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Looks = require(Modules:WaitForChild("Looks"))
local Stones = require(Modules:WaitForChild("Stones"))
local Tosses = require(Modules:WaitForChild("Tosses"))
local Weapons = require(Modules:WaitForChild("Weapons"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Hand = require(script.Parent:WaitForChild("Hand"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Fight = { Counts = { Swings = 0, Dodges = 0 } } -- Counts sleduje tutorial

local v, rgb = Vector3.new, Color3.fromRGB
local rad, sin, pi = math.rad, math.sin, math.pi
local SEE = 140
local ASSIST = { Near = 22, Angle = rad(38) } -- na dotyku a ovladači se míří na nejbližšího nepřítele před hráčem
local TRAILS = { rgb(236, 244, 255), rgb(150, 236, 130), rgb(120, 190, 255), rgb(206, 150, 255), rgb(255, 206, 84), rgb(255, 110, 160) }

local folder = nil
local swings = {} -- [hráč] = { Kind, Step, Start, Seconds }
local shots = {}
local dodges = {}

local function ease(t, from, to)
	t = math.clamp((t - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

---------------------------------------------------------------- pohyby
-- Natočení paže: pitch = zvednutí dopředu, yaw = do strany (kladně doleva), roll = kolem osy těla.
local function reach(pitch, yaw, roll)
	return CFrame.Angles(0, rad(yaw or 0), 0) * CFrame.Angles(rad(pitch), 0, rad(roll or 0))
end

-- Zápěstí tak, aby zbraň svírala s předloktím daný úhel: -90 = kolmo jako v pěsti, -180 = v prodloužení ruky.
local GRIP = { Sword = -62, Daggers = -66, Hammer = -58, Spear = -72, Staff = -14 } -- stejné jako GRIPS v CombatService
local function wrist(kind, angle)
	return CFrame.Angles(rad(angle - GRIP[kind]), 0, 0)
end

-- Vrátí natočení kloubů v okamžiku u (0 až 1) daného útoku a jakou mají váhu proti běžné animaci.
function Fight.Pose(kind, step, u)
	local weight = ease(u, 0, 0.12) * (1 - ease(u, 0.78, 1))
	local J = { Weight = weight }
	if kind == "Sword" and step == 3 or kind == "Hammer" then
		-- Rozmach přes hlavu a rána před sebe.
		local heavy = kind == "Hammer"
		local lift, fall = ease(u, 0, heavy and 0.34 or 0.24), ease(u, heavy and 0.36 or 0.27, heavy and 0.46 or 0.4)
		local pitch = 60 + 125 * lift - 140 * fall
		J.RightShoulder = reach(pitch, -8)
		J.RightWrist = wrist(kind, -90 - 72 * fall)
		J.RightElbow = CFrame.Angles(rad(38 * lift * (1 - fall)), 0, 0)
		J.Waist = CFrame.Angles(rad(12 * lift - 34 * fall), rad(-14 * lift + 22 * fall), 0)
		if heavy then
			J.LeftShoulder = reach(pitch - 6, -34)
			J.LeftElbow = CFrame.Angles(rad(30 * lift * (1 - fall)), 0, 0)
		end
	elseif kind == "Sword" or kind == "Fist" and step == 0 then
		-- Vodorovný sek: poprvé zprava doleva, podruhé zpátky.
		local side = step == 2 and -1 or 1
		local cut = ease(u, 0.2, 0.46)
		local from, to = -78 * side, 58 * side
		J.RightShoulder = reach(84, from + (to - from) * cut)
		J.RightWrist = kind == "Sword" and wrist(kind, -170) or nil
		J.RightElbow = CFrame.Angles(rad(26 * (1 - cut)), 0, 0)
		J.Waist = CFrame.Angles(0, rad((-34 + 72 * cut) * side), 0)
	elseif kind == "Daggers" then
		-- Kuchání: pravá, levá, pravá, levá a nakonec obě naráz.
		local cut = ease(u, 0.14, 0.42)
		local both = step == 5
		if step % 2 == 1 or both then
			J.RightShoulder = reach(82 + 18 * (1 - cut), -62 + 118 * cut)
			J.RightWrist = wrist(kind, -165)
			J.RightElbow = CFrame.Angles(rad(48 * (1 - cut)), 0, 0)
		else
			J.RightShoulder = reach(44, -10)
			J.RightElbow = CFrame.Angles(rad(84), 0, 0)
		end
		if step % 2 == 0 or both then
			J.LeftShoulder = reach(82 + 18 * (1 - cut), 62 - 118 * cut)
			J.LeftElbow = CFrame.Angles(rad(48 * (1 - cut)), 0, 0)
		else
			J.LeftShoulder = reach(44, 10)
			J.LeftElbow = CFrame.Angles(rad(84), 0, 0)
		end
		J.Waist = CFrame.Angles(rad(both and -14 * cut or 0), rad(both and 0 or (step % 2 == 1 and 1 or -1) * (-22 + 48 * cut)), 0)
	elseif kind == "Spear" then
		-- Nápřah k boku a bodnutí na délku paže.
		local pull, thrust = ease(u, 0, 0.24), ease(u, 0.26, 0.4)
		J.RightShoulder = reach(28 + 6 * pull + 58 * thrust, -6 * thrust)
		local bend = 74 * pull * (1 - thrust)
		J.RightElbow = CFrame.Angles(rad(bend), 0, 0)
		J.RightWrist = wrist(kind, -92 - (28 + 6 * pull + 58 * thrust) - bend) -- hrot míří pořád dopředu
		J.Waist = CFrame.Angles(rad(-8 * thrust), rad(-30 * pull + 54 * thrust), 0)
		J.LeftShoulder = reach(46 - 70 * thrust, 18)
	elseif kind == "Bow" then
		-- Levá drží luk před tělem, pravá po výstřelu odskočí.
		local release = ease(u, 0.05, 0.25)
		J.LeftShoulder = reach(90, 8)
		J.RightShoulder = reach(86, 42 - 74 * release)
		J.RightElbow = CFrame.Angles(rad(96 - 40 * release), 0, 0)
		J.Waist = CFrame.Angles(0, rad(-34), 0)
		J.Neck = CFrame.Angles(0, rad(34), 0)
	elseif kind == "Staff" then
		-- Hůl nahoru a prudce dopředu.
		local lift, cast = ease(u, 0, 0.24), ease(u, 0.27, 0.42)
		J.RightShoulder = reach(40 + 95 * lift - 62 * cast, -6)
		J.RightWrist = wrist(kind, -125)
		J.Waist = CFrame.Angles(rad(10 * lift - 22 * cast), rad(-16 * lift + 26 * cast), 0)
		J.LeftShoulder = reach(20 + 60 * cast, 24)
	else
		local punch = ease(u, 0.16, 0.32) * (1 - ease(u, 0.45, 0.8))
		local arm, other = step == 2 and "Left" or "Right", step == 2 and "Right" or "Left"
		local side = step == 2 and 1 or -1
		J[arm .. "Shoulder"] = reach(40 + 48 * punch, -side * 10 * punch)
		J[arm .. "Elbow"] = CFrame.Angles(rad(100 * (1 - punch)), 0, 0)
		J[other .. "Shoulder"] = reach(42, 0)
		J[other .. "Elbow"] = CFrame.Angles(rad(100), 0, 0)
		J.Waist = CFrame.Angles(0, rad(-side * 26 * punch), 0)
	end
	return J
end

-- Natahování luku a krytí štítem, dokud hráč drží tlačítko.
function Fight.Hold(what, power)
	if what == "Draw" then
		return { Weight = 1, LeftShoulder = reach(90, 8), RightShoulder = reach(86, 6 + 36 * power), RightElbow = CFrame.Angles(rad(20 + 76 * power), 0, 0), Waist = CFrame.Angles(0, rad(-34), 0), Neck = CFrame.Angles(0, rad(34), 0) }
	end
	return { Weight = 1, LeftShoulder = reach(74, -68), LeftElbow = CFrame.Angles(rad(24), 0, 0), Waist = CFrame.Angles(rad(-8), rad(-20), 0), RightShoulder = reach(12, -14) }
end

local PARENTS = { RightShoulder = "RightUpperArm", RightElbow = "RightLowerArm", RightWrist = "RightHand", LeftShoulder = "LeftUpperArm", LeftElbow = "LeftLowerArm", Waist = "UpperTorso", Neck = "Head" }

local function apply(character, pose)
	for name, wanted in pairs(pose) do
		local part = PARENTS[name] and character:FindFirstChild(PARENTS[name])
		local joint = part and part:FindFirstChild(name)
		if joint and (joint:IsA("Motor6D") or joint.ClassName == "AnimationConstraint") then
			joint.Transform = joint.Transform:Lerp(wanted, pose.Weight)
		elseif name == "RightShoulder" or name == "LeftShoulder" then
			-- Starší postavy (R6) mají ramena v trupu a pootočenou osu.
			local torso = character:FindFirstChild("Torso")
			local old = torso and torso:FindFirstChild(name == "RightShoulder" and "Right Shoulder" or "Left Shoulder")
			if old and old:IsA("Motor6D") then
				local basis = old.C0.Rotation
				old.Transform = old.Transform:Lerp(basis:Inverse() * wanted * basis, pose.Weight)
			end
		end
	end
end

---------------------------------------------------------------- efekty
local function bit(properties)
	local item = Instance.new("Part")
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
	item.Material = Enum.Material.Neon
	for key, value in pairs(properties) do
		item[key] = value
	end
	item.Parent = folder
	return item
end

local function fade(item, seconds, goal)
	goal.Transparency = 1
	TweenService:Create(item, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	task.delay(seconds, item.Destroy, item)
end

function Fight.Boom(position, radius, color)
	local ball = bit({ Shape = Enum.PartType.Ball, Size = v(1, 1, 1), Position = position, Color = color, Transparency = 0.25 })
	fade(ball, 0.35, { Size = v(radius, radius, radius) * 2 })
	for index = 1, 8 do
		local angle = index / 8 * pi * 2
		local spark = bit({ Size = v(0.4, 0.4, 0.4), Position = position, Color = color:Lerp(Color3.new(1, 1, 1), 0.4) })
		fade(spark, 0.5, { Position = position + v(math.cos(angle) * radius, 1 + index % 3 * 1.4, sin(angle) * radius), Size = v(0.05, 0.05, 0.05) })
	end
end

local function trailOf(hand, color, look)
	local top, low = hand:FindFirstChild("TrailTop"), hand:FindFirstChild("TrailLow")
	if not top or not low then
		return nil
	end
	local trail = hand:FindFirstChild("Slash")
	if not trail then
		trail = Instance.new("Trail")
		trail.Name = "Slash"
		trail.Lifetime, trail.LightEmission, trail.FaceCamera = 0.16, 0.7, false
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
		trail.Enabled = false
		trail.Parent = hand
	end
	trail.Attachment0, trail.Attachment1, trail.Color = top, low, look and ColorSequence.new({ ColorSequenceKeypoint.new(0, look[1]), ColorSequenceKeypoint.new(0.35, look[2]), ColorSequenceKeypoint.new(1, look[3]) }) or ColorSequence.new(color)
	trail.Lifetime, trail.LightEmission = look and 0.42 or 0.16, look and 1 or 0.7
	return trail
end

function Fight.Swing(info)
	if not info.By or not info.By.Character then
		return
	end
	local old = swings[info.By]
	-- Vlastní útok už běží od stisknutí, server ho jen potvrzuje.
	if info.By == Players.LocalPlayer and old and os.clock() - old.Start < 0.4 and not info.Mine then
		old.Step = info.Step
		return
	end
	swings[info.By] = { Kind = info.Kind, Step = info.Step or 1, Start = os.clock(), Seconds = math.max(0.24, info.Seconds) }
	local root = info.By.Character:FindFirstChild("HumanoidRootPart")
	if root and not info.Quiet and (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < SEE then
		local kind = Weapons.Kinds[info.Kind]
		task.delay(kind.Windup * 0.7, function()
			Sounds.At(kind.Speed and "BossThrow" or "PorciniChop", root.Position, (info.Kind == "Hammer" and 0.7 or info.Kind == "Spear" and 1.5 or 1.15) * Sounds.Vary(0.08), 0.8)
		end)
		if info.Kind == "Hammer" then
			task.delay(kind.Windup, function()
				if root.Parent then
					local spot = root.CFrame * CFrame.new(0, -2.6, -5)
					local ring = bit({ Shape = Enum.PartType.Cylinder, Size = v(0.3, 3, 3), CFrame = CFrame.new(spot.Position) * CFrame.Angles(0, 0, pi / 2), Color = rgb(255, 236, 190), Transparency = 0.35 })
					fade(ring, 0.45, { Size = v(0.1, 23, 23) })
					-- Země se vzedme: kameny vyletí z kruhu a zase spadnou.
					for index = 1, 12 do
						local angle = index / 12 * pi * 2
						local far = 2.6 + index % 3 * 1.1
						local size = 0.5 + index % 4 * 0.22
						local rock = bit({ Size = v(size, size, size), CFrame = CFrame.new(spot.Position + v(math.cos(angle) * far, -0.4, sin(angle) * far)) * CFrame.Angles(index, index * 2, 0), Color = index % 2 == 0 and rgb(122, 104, 84) or rgb(150, 132, 108), Material = Enum.Material.Slate })
						TweenService:Create(rock, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = rock.Position + v(math.cos(angle) * 1.4, 1.8 + index % 3 * 0.8, sin(angle) * 1.4) }):Play()
						task.delay(0.22, function()
							fade(rock, 0.45, { Position = spot.Position + v(math.cos(angle) * (far + 2.6), -1, sin(angle) * (far + 2.6)) })
						end)
					end
					Fight.Quake(spot.Position)
					Sounds.At("SackDrop", spot.Position, 0.6)
				end
			end)
		end
	end
end

Fight.Quake = function() end -- otřes kamery po ráně kladivem (nastaví hlavní skript)

function Fight.Shot(info)
	local offset = info.To - info.From
	if offset.Magnitude < 0.5 or (info.From - workspace.CurrentCamera.CFrame.Position).Magnitude > SEE then
		return
	end
	local staff = info.Kind == "Staff"
	local item = bit(staff and { Shape = Enum.PartType.Ball, Size = v(1.3, 1.3, 1.3), Color = rgb(170, 130, 255) } or { Size = v(0.16, 0.16, 2.6), Color = rgb(255, 240, 200), Material = Enum.Material.SmoothPlastic })
	local look = info.By and Looks.Trails[info.By:GetAttribute("LookTrail") or ""]
	if look then
		item.Color, item.Material = look[staff and 2 or 1], Enum.Material.Neon
	end
	-- Stopa za střelou. Koupený trail září jeho barvami, obyčejná střela má jen slabý bílý proužek.
	local top, low = Instance.new("Attachment"), Instance.new("Attachment")
	local wide = staff and 0.55 or look and 0.3 or 0.08
	top.Position, low.Position = v(0, wide, 0.9), v(0, -wide, 0.9)
	top.Parent, low.Parent = item, item
	local trail = Instance.new("Trail")
	trail.Name = "Slash"
	trail.Attachment0, trail.Attachment1, trail.FaceCamera = top, low, true
	trail.Lifetime, trail.LightEmission = look and 0.5 or staff and 0.3 or 0.18, look and 1 or 0.6
	trail.Color = look and ColorSequence.new({ ColorSequenceKeypoint.new(0, look[1]), ColorSequenceKeypoint.new(0.35, look[2]), ColorSequenceKeypoint.new(1, look[3]) }) or ColorSequence.new(staff and item.Color or rgb(255, 250, 236))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, look and 0.1 or 0.5), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
	trail.Parent = item
	if staff then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = item.Color, 14, 2, item
	end
	table.insert(shots, { Part = item, From = info.From, Way = offset, Start = os.clock(), Seconds = offset.Magnitude / info.Speed, Staff = staff, Hit = info.Hit, Drop = info.Drop, By = look and info.By or nil, Look = look })
end

function Fight.Dodged(info)
	local root = info.By and info.By.Character and info.By.Character:FindFirstChild("HumanoidRootPart")
	if root then
		dodges[info.By] = os.clock()
		Sounds.At("BossThrow", root.Position, 1.6, 0.6)
	end
end

function Fight.Blocked(info)
	local character = info.By and info.By.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		Sounds.At("MagnusIdle", root.Position, 1.5)
		Fight.Boom(root.Position + root.CFrame.LookVector * 2, 1.6, rgb(255, 230, 150))
	end
end

---------------------------------------------------------------- ovládání
-- Směr útoku: na myši místo pod kurzorem, jinak kam se dívá kamera. Blízký nepřítel si ránu trochu přitáhne.
function Fight.Aim(from, look, enemies, assist)
	local best, bestScore = nil, math.huge
	for _, position in ipairs(enemies) do
		local offset = position - from
		local distance = offset.Magnitude
		if distance > 0.1 and distance < assist.Near then
			local angle = math.acos(math.clamp(offset.Unit:Dot(look), -1, 1))
			if angle < assist.Angle and distance + angle * 18 < bestScore then
				best, bestScore = offset.Unit, distance + angle * 18
			end
		end
	end
	return best or look
end

function Fight.Create(gui, isBusy)
	local player = Players.LocalPlayer
	local self = { State = nil }
	local held, drawnAt, nextAttack, nextDodge, step, last, blocking = false, nil, 0, 0, 0, 0, false
	local function quick()
		return 1 + Equipment.Stat(self.State, "Haste")
	end

	-- Proužek u kurzoru: jak moc je zbraň připravená nebo luk natažený. Když není co ukazovat, není vidět.
	local cue = Theme.New("Frame", { Name = "FightCue", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(58, 9), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Visible = false, ZIndex = 30, Parent = gui }, { Theme.Corner(5), Theme.Stroke(Theme.Brass, 1.5, true) })
	local cueFill = Theme.New("Frame", { Name = "Fill", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(0, 0, 1, -4), BorderSizePixel = 0, Parent = cue }, { Theme.Corner(3) })
	local function showCue(share)
		cue.Visible = share ~= nil
		if not share then
			return
		end
		local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
		if touch then
			cue.Position = UDim2.new(0.5, 0, 0.5, 70)
		else
			local point = UserInputService:GetMouseLocation()
			cue.Position = UDim2.fromOffset(point.X, point.Y + (gui.IgnoreGuiInset and 26 or -12))
		end
		cueFill.Size = UDim2.new(math.clamp(share, 0, 1), -4 * math.clamp(share, 0, 1), 1, -4)
		cueFill.BackgroundColor3 = share >= 1 and Theme.Gold or Theme.White
	end

	local function body()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			return root, humanoid
		end
		return nil
	end

	local function enemies()
		local list = {}
		for _, item in ipairs(CollectionService:GetTagged("Enemy")) do
			table.insert(list, item.Position)
		end
		for _, model in ipairs(CollectionService:GetTagged("Mushroom")) do
			if model:GetAttribute("MaxHP") and model.PrimaryPart then
				table.insert(list, model.PrimaryPart.Position)
			end
		end
		local rival = Fight.Extra and Fight.Extra()
		if rival then
			table.insert(list, rival)
		end
		return list
	end

	local function direction(root, ranged)
		local camera = workspace.CurrentCamera
		local look = camera.CFrame.LookVector
		local mouse = UserInputService.MouseEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch
		if mouse then
			local point = UserInputService:GetMouseLocation()
			local ray = camera:ViewportPointToRay(point.X, point.Y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { player.Character, folder }
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
			look = (hit and hit.Position or ray.Origin + ray.Direction * 300) - (root.Position + v(0, ranged and 1.2 or 0, 0))
		end
		if not ranged then
			look = v(look.X, 0, look.Z)
		end
		if look.Magnitude < 0.05 then
			look = root.CFrame.LookVector
		end
		look = look.Unit
		return Fight.Aim(root.Position, look, enemies(), mouse and { Near = ranged and 0 or 14, Angle = rad(26) } or { Near = ranged and 70 or ASSIST.Near, Angle = ASSIST.Angle })
	end

	-- Klepnutí na houbu nebo strom patří sbírání, ne zbrani.
	local function overClickable()
		if not UserInputService.MouseEnabled then
			return false
		end
		local target = player:GetMouse().Target
		local detector = target and (target:FindFirstChildOfClass("ClickDetector") or target.Parent and target.Parent:FindFirstChildOfClass("ClickDetector"))
		local root = body()
		return detector ~= nil and root ~= nil and (target.Position - root.Position).Magnitude < detector.MaxActivationDistance + 4
	end

	local function kindOf()
		return self.State and Equipment.Fighting(self.State) or "Fist"
	end

	function self.Attack()
		local root = body()
		local name = kindOf()
		local kind, now = Weapons.Kinds[name], os.clock()
		if not root or now < nextAttack or blocking or isBusy() then
			return false
		end
		if kind.Mana and self.Mana() < kind.Mana then
			if now > (self.Dry or 0) then
				self.Dry = now + 0.8
				Sounds.Play("UiError")
			end
			return false
		end
		local aim = direction(root, kind.Speed ~= nil)
		local seconds = kind.Every / quick()
		local ready = Weapons.Ready(kind, (now - last) * quick())
		nextAttack = now + seconds
		if ready > 0.85 then
			step = now - last < 1.6 + math.max(seconds, kind.Ready or 0) and step % #kind.Steps + 1 or 1
		else
			step = 1
		end
		last = now
		-- Postava se otočí za ranou.
		local flat = v(aim.X, 0, aim.Z)
		if flat.Magnitude > 0.05 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
		end
		Fight.Swing({ By = player, Kind = name, Step = step, Seconds = Weapons.Swing(kind, seconds, ready), Mine = true })
		Remotes.Fight:FireServer("Attack", aim)
		Fight.Counts.Swings += 1
		return true
	end

	-- Kam hráč míří, pro schopnosti class.
	function self.Direction(ranged)
		local root = body()
		return root and direction(root, ranged)
	end

	self.Energy = function()
		return Stamina.Now(player)
	end
	self.Mana = function()
		return Stamina.ManaNow(player)
	end
	-- Bojuje hráč s holí? Pak kouzlí z many.
	self.Magic = function()
		return Weapons.Kinds[kindOf()].Mana ~= nil
	end
	-- Má na kouzlo dost many nebo energie?
	self.Affords = function(amount)
		return (self.Magic() and self.Mana() or self.Energy()) >= amount
	end

	function self.Dodge()
		local root, humanoid = body()
		local now = os.clock()
		if not root or now < nextDodge or isBusy() or player:GetAttribute("Bubble") or self.Energy() < Weapons.Energy.Dodge then
			return
		end
		nextDodge = now + Weapons.Dodge.Every
		Remotes.Fight:FireServer("Dodge")
		Fight.Counts.Dodges += 1
		self.Dash(Weapons.Dodge.Speed, Weapons.Dodge.Seconds, humanoid.MoveDirection.Magnitude > 0.1 and humanoid.MoveDirection or root.CFrame.LookVector)
	end

	-- Prudký pohyb jedním směrem. Záporná rychlost = dozadu.
	function self.Dash(speed, seconds, way)
		local root = body()
		if not root or v(way.X, 0, way.Z).Magnitude < 0.05 then
			return
		end
		way = v(way.X, 0, way.Z).Unit
		local started = os.clock()
		local connection
		connection = RunService.Heartbeat:Connect(function()
			local t = (os.clock() - started) / seconds
			if t >= 1 or not root.Parent then
				connection:Disconnect()
				return
			end
			root.AssemblyLinearVelocity = way * speed * (1 - t * 0.55) + v(0, root.AssemblyLinearVelocity.Y, 0)
		end)
	end

	function self.Block(on)
		local _, _, shield = Equipment.Fighting(self.State or {})
		on = on and shield ~= nil and body() ~= nil and not isBusy()
		if on ~= blocking then
			blocking = on
			Remotes.Fight:FireServer("Block", on)
			player:SetAttribute("BlockSlow", on and Weapons.Block.Slow or 0)
		end
	end

	-- S prutem nebo kamínkem v ruce se nemáchá.
	local function handsFull()
		return Hand.Now == "Rod" or Stones.Kinds[Hand.Now] ~= nil or Tosses.Kinds[Hand.Now] ~= nil
	end
	Hand.OnChange(function()
		held, drawnAt = false, nil
		self.Block(false)
	end)

	local function press()
		if isBusy() or handsFull() or overClickable() then
			return
		end
		held = true
		if Weapons.Kinds[kindOf()].Charge then
			if os.clock() >= nextAttack then
				drawnAt = os.clock()
				Remotes.Fight:FireServer("Draw")
			end
		else
			self.Attack()
		end
	end
	local function release()
		held = false
		if drawnAt then
			self.Attack()
			drawnAt = nil
		end
	end
	self.Press, self.Release = press, release

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local key = input.KeyCode
		if input.UserInputType == Enum.UserInputType.MouseButton1 or key == Enum.KeyCode.ButtonR2 then
			press()
		elseif key == Enum.KeyCode.LeftControl or key == Enum.KeyCode.ButtonB then
			self.Dodge()
		elseif key == Enum.KeyCode.C or key == Enum.KeyCode.ButtonL1 then
			self.Block(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local key = input.KeyCode
		if input.UserInputType == Enum.UserInputType.MouseButton1 or key == Enum.KeyCode.ButtonR2 then
			release()
		elseif key == Enum.KeyCode.C or key == Enum.KeyCode.ButtonL1 then
			self.Block(false)
		end
	end)

	-- Tlačítka pro mobil vpravo nad skokem.
	if UserInputService.TouchEnabled then
		local pad = Theme.New("Frame", { Name = "FightPad", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -150), Size = UDim2.fromOffset(200, 150), BackgroundTransparency = 1, Parent = gui }, { Theme.New("UIScale", { Name = "Scale" }) })
		local hit = Theme.Button({ Name = "Hit", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(96, 96), Parent = pad }, Theme.Sets.Crimson, { Text = "Hit", TextSize = 26, Radius = 48, Lip = 7 }, function() end)
		hit.MouseButton1Down:Connect(press)
		hit.MouseButton1Up:Connect(release)
		Theme.Button({ Name = "Dodge", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -106, 1, 0), Size = UDim2.fromOffset(68, 68), Parent = pad }, Theme.Sets.Blue, { Text = "Dash", TextSize = 18, Radius = 34, Lip = 6 }, self.Dodge)
		local block = Theme.Button({ Name = "Block", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -104), Size = UDim2.fromOffset(68, 46), Visible = false, Parent = pad }, Theme.Sets.Gold, { Text = "Block", TextSize = 17, Radius = 20, Lip = 6 }, function() end)
		block.MouseButton1Down:Connect(function()
			self.Block(true)
		end)
		block.MouseButton1Up:Connect(function()
			self.Block(false)
		end)
		self.BlockButton = block
	end

	function self.Update(state)
		self.State = state
		if self.BlockButton then
			local _, _, shield = Equipment.Fighting(state)
			self.BlockButton.Visible = shield ~= nil
		end
	end

	-- Drží se tlačítko: zbraň útočí pořád dokola.
	RunService.Heartbeat:Connect(function()
		if held and not drawnAt then
			if Weapons.Kinds[kindOf()].Charge then
				if os.clock() >= nextAttack and not isBusy() then
					drawnAt = os.clock()
					Remotes.Fight:FireServer("Draw")
				end
			elseif Weapons.Ready(Weapons.Kinds[kindOf()], (os.clock() - last) * quick()) >= 1 then
				self.Attack() -- kdo drží, seká vždycky naplno
			end
		end
		if blocking and (isBusy() or not body()) then
			self.Block(false)
		end
		self.Drawn = drawnAt and math.clamp((os.clock() - drawnAt) * quick() / Weapons.Kinds.Bow.Charge, 0, 1) or nil
		local kind, since = Weapons.Kinds[kindOf()], os.clock() - last
		local share = self.Drawn
		if not share and not handsFull() then
			if kind.Ready and since * quick() < kind.Ready + 0.15 then
				share = Weapons.Ready(kind, since * quick())
			elseif kind.Every > 1.5 and since * quick() < kind.Every + 0.15 then
				share = since * quick() / kind.Every
			end
		end
		showCue(not isBusy() and share or nil)
	end)
	return self
end

-- V ruce je vždycky jen jedna věc: s prutem, nástrojem nebo kamínkem zbraň i štít zmizí.
-- Mění se přímo Transparency. LocalTransparencyModifier si u vlastní postavy přepisuje kamera Robloxu a zbraň by se zase ukázala.
function Fight.Hide(character, hidden, tool)
	for _, name in ipairs({ "ShroomWeapon", "ShroomOffhand", "ShroomShield", "ShroomRod" }) do
		if name == "ShroomRod" then
			hidden = tool == true -- prut ustoupí jen nástroji
		end
		local model = character:FindFirstChild(name)
		if model and (model:GetAttribute("Hidden") == true) ~= hidden then
			model:SetAttribute("Hidden", hidden)
			for _, item in ipairs(model:GetDescendants()) do
				if item:IsA("BasePart") then
					if hidden then
						item:SetAttribute("Solid", item.Transparency)
					end
					item.Transparency = hidden and 1 or item:GetAttribute("Solid") or 0
				elseif item:IsA("Light") or item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Fire") then
					item.Enabled = not hidden
				end
			end
		end
	end
end

Fight.Slash = function() end -- jiskry od koupené stopy kreslí Ui/LookFx
Fight.Custom = nil -- funkce, která vrací vlastní postoj hráče (házení kamínku)
Fight.Poses = {} -- [hráč] = totéž pro kohokoli, koho vidíme (přiťuknutí v hospodě)
Fight.Extra = nil -- koho má míření brát jako nepřítele navíc (soupeř v duelu)
function Fight.Start(self)
	folder = Instance.new("Folder")
	folder.Name = "FightEffects"
	folder.Parent = workspace
	-- Po běžných animacích, aby je útok přebil.
	RunService.Stepped:Connect(function()
		local now = os.clock()
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root or (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > SEE then
				continue
			end
			Fight.Hide(character, character:FindFirstChild("ShroomRod") ~= nil or character:FindFirstChild("ShroomTool") ~= nil, character:FindFirstChild("ShroomTool") ~= nil)
			local swing = swings[player]
			local pose = nil
			if swing then
				local u = (now - swing.Start) / swing.Seconds
				if u >= 1 then
					swings[player] = nil
				else
					pose = Fight.Pose(swing.Kind, swing.Step, u)
				end
				local weapon = character:FindFirstChild("ShroomWeapon")
				local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
				local trail = hand and weapon and not Weapons.Kinds[swing.Kind].Speed and trailOf(hand, TRAILS[weapon:GetAttribute("Rarity") or 1], Looks.Trails[player:GetAttribute("LookTrail") or ""])
				if trail then
					trail.Enabled = u > 0.14 and u < 0.62
					local look = Looks.Trails[player:GetAttribute("LookTrail") or ""]
					if look and trail.Enabled then
						Fight.Slash(player, look, trail.Attachment0.WorldPosition)
					end
				end
			end
			if player:GetAttribute("Blocking") then
				pose = Fight.Hold("Block", 1)
			elseif player == Players.LocalPlayer and self.Drawn then
				pose = Fight.Hold("Draw", self.Drawn)
			end
			if player == Players.LocalPlayer and Fight.Custom then
				pose = Fight.Custom()
			end
			if Fight.Poses[player] and not pose then
				pose = Fight.Poses[player]()
			end
			if pose then
				apply(character, pose)
			end
		end
	end)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for index = #shots, 1, -1 do
			local shot = shots[index]
			local t = (now - shot.Start) / shot.Seconds
			if t >= 1 then
				if shot.Staff then
					Fight.Boom(shot.From + shot.Way, Weapons.Kinds.Staff.Blast, shot.Part.Color)
					Sounds.At("BossSplash", shot.From + shot.Way, 0.8, 0.8)
				elseif shot.Hit then
					Sounds.At("Hit", shot.From + shot.Way, 1.3)
				end
				if shot.Drop then
					-- Šíp zůstane chvíli zapíchnutý v zemi.
					shot.Part.CFrame = CFrame.lookAt(shot.From + shot.Way, shot.From + shot.Way + v(shot.Way.X, -shot.Way.Magnitude * 0.7, shot.Way.Z))
					fade(shot.Part, 1.6, {})
				else
					shot.Part:Destroy()
				end
				table.remove(shots, index)
			else
				-- Došlá síla se pozná: šíp, který nic netrefí, letí chvíli rovně a pak padá obloukem.
				local function place(time)
					local flat = shot.From + v(shot.Way.X, 0, shot.Way.Z) * time
					return shot.Drop and flat + v(0, shot.Way.Y * time ^ 2.6, 0) or shot.From + shot.Way * time
				end
				local at, ahead = place(t), place(t + 0.02)
				shot.Part.CFrame = CFrame.lookAt(at, ahead)
				if shot.By then
					Fight.Slash(shot.By, shot.Look, at)
				end
			end
		end
		-- Obláčky za úskokem.
		for player, started in pairs(dodges) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not root or now - started > Weapons.Dodge.Seconds then
				dodges[player] = nil
			else
				local puff = bit({ Shape = Enum.PartType.Ball, Size = v(1.4, 1.4, 1.4), Position = root.Position - v(0, 2.2, 0), Color = rgb(236, 244, 240), Material = Enum.Material.SmoothPlastic, Transparency = 0.4 })
				fade(puff, 0.35, { Size = v(2.6, 2.6, 2.6) })
			end
		end
	end)
end

return Fight
