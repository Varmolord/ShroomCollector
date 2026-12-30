-- Zadavatelé úkolů v biomech a brašnářka Nettie. Každý si v klidu dělá něco svého a každý jinak zdraví.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NpcRigs = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NpcRigs"))
local QuestGivers = require(ReplicatedStorage.Modules:WaitForChild("QuestGivers"))
local Puppet = require(script.Parent:WaitForChild("Puppet"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Folk = {}

local ACTIVE_DISTANCE = 110
local GREET_DISTANCE = 20
local GREET_SECONDS = 2.6
local GREET_COOLDOWN = 22
local PITCH = { Finn = 1.18, Nettie = 1.45, Bram = 0.72, Mabel = 1.3 }

local v, about, ease = Vector3.new, Puppet.About, Puppet.Ease
local sin, cos, abs, max, pi = math.sin, math.cos, math.abs, math.max, math.pi
local ONE = v(1, 1, 1)

-- Kostra paží odpovídá funkci arms v assets/source/folk.js: x = šířka ramen, y = jejich výška.
local function rig(x, y)
	return {
		R = { Shoulder = v(x, y, 0.2), Elbow = v(x + 1.1, y - 0.5, 0.8), Hand = v(x + 1.1, y + 0.3, 1.9), Pole = v(0.8, -1, 0.1) },
		L = { Shoulder = v(-x, y, 0.2), Elbow = v(-x - 1, y - 1.1, 0.6), Hand = v(-x - 0.8, y - 1.3, 1.7), Pole = v(-0.8, -1, 0.1) },
	}
end

local function arm(J, bones, side, target)
	local upper, fore, hand = NpcRigs.SolveArm(bones[side], target)
	J["Arm" .. side], J["Fore" .. side] = { CFrame = upper, Scale = ONE }, { CFrame = fore, Scale = ONE }
	return hand
end

-- Věc v ruce se drží ruky: posune se s ní a otočí kolem ní.
local function hold(J, bones, side, target, rx, ry, rz)
	local rest = bones[side].Hand
	local hand = arm(J, bones, side, target)
	J.Item = about(rest, rx, ry, rz, 1, hand - rest)
	return hand
end

-- Pose(J, t, g, bones): J = klouby, t = čas, g = váha pozdravu 0 až 1. Vrací pohyb těla { y, rx, ry, rz }.
local Acts = {}

-- Tučňačka: přešlapuje zimou, klepe se a pohupuje lucerničkou. Zdraví poskakováním.
Acts.Frost = { Head = 4.6, Rig = rig(1.35, 3.7), Pose = function(J, t, g, bones)
	local shiver = sin(t * 34) * 0.018 * (sin(t * 0.6) > 0 and 1 or 0)
	hold(J, bones, "R", v(2.45, 4 + sin(t * 2.1) * 0.08, 1.9), 0, 0, sin(t * 2.1) * 0.22)
	arm(J, bones, "L", v(-2.15, 2.4, 1.7):Lerp(v(-2.5, 5.6 + sin(t * 13) * 0.4, 1), g))
	J.Head = about(v(0, 4.6, 0), 0, sin(t * 0.7) * 0.3 * (1 - g), shiver)
	J.Scarf = about(v(0.7, 4.4, 1.5), sin(t * 2.6) * 0.12, 0, sin(t * 1.9) * 0.1)
	return { y = g * abs(sin(t * 9)) * 0.55, rz = sin(t * 4.2) * 0.06 + shiver }
end }

-- Pásovec: točí lasem. Zdraví smeknutím klobouku.
Acts.Canyon = { Head = 4.4, Rig = rig(1.15, 3.5), Pose = function(J, t, g, bones)
	local up = max(0, sin(t * 0.5)) * (1 - g)
	local hand = v(2.25, 3.8, 1.9):Lerp(v(2, 6.4, 0.8) + v(cos(t * 9) * 0.25, 0, sin(t * 9) * 0.25), up)
	hold(J, bones, "R", hand, up * 1.35, t * 9 * (up > 0.05 and 1 or 0), 0)
	arm(J, bones, "L", v(-1.95, 2.2, 1.7):Lerp(v(-0.9, 6.2, 1.2), g))
	J.Head = about(v(0, 4.4, 0), 0.1 + g * (0.3 + sin(t * 5) * 0.08), sin(t * 0.5) * 0.25 * (1 - g), 0)
	return { y = 0, rz = sin(t * 1.1) * 0.03, rx = g * 0.16 }
end }

-- Pelikán: rozhlíží se po obzoru, občas si přiloží dalekohled. Zdraví máváním křídel.
Acts.Beach = { Head = 5.4, Pose = function(J, t, g)
	local look = ease(sin(t * 0.45), 0.35, 0.75) * (1 - g)
	local flap = g * sin(t * 15) * 0.7
	J.ArmR = about(v(1.4, 3.6, 0), 0, 0, g * 0.9 + flap)
	J.ArmL = about(v(-1.4, 3.6, 0), look * -0.6, 0, -g * 0.9 - flap - look * 0.4)
	J.Item = about(v(-1.5, 3.3, 1.2), look * -0.1, look * 0.1, 0, 1, v(1 * look, 2.95 * look, 1.2 * look))
	J.Head = about(v(0, 5.4, 0.5), sin(t * 1.3) * 0.05, sin(t * 0.6) * 0.55 * (1 - look) * (1 - g), 0)
	return { y = g * 0.35 * abs(sin(t * 7.5)), rz = sin(t * 0.9) * 0.05 }
end }

-- Laň: ladně se pohupuje a zvedá hůl s krystalem. Zdraví hlubokou úklonou.
Acts.Grove = { Head = 4.6, Rig = rig(0.95, 3.7), Pose = function(J, t, g, bones)
	local raise = ease(sin(t * 0.7), 0.2, 0.8)
	hold(J, bones, "R", v(2.05, 4 + raise * 0.9, 1.9), 0, 0, sin(t * 0.7) * 0.06)
	arm(J, bones, "L", v(-1.75, 2.4, 1.7):Lerp(v(0.1, 3.3, 1.6), g))
	J.Head = about(v(0, 4.6, 0), g * 0.35, sin(t * 0.55) * 0.22 * (1 - g), sin(t * 0.8) * 0.09)
	return { y = 0, rx = g * 0.32, rz = sin(t * 0.8) * 0.045 }
end }

-- Želvák: pomalu usíná a trhnutím se probudí. Zdraví rozvážným kývnutím.
Acts.Swamp = { Head = 3.9, Rig = rig(1.25, 3.2), Pose = function(J, t, g, bones)
	local nap = t % 9
	local droop = ease(nap, 1, 6.6) * (1 - ease(nap, 6.7, 6.9)) * (1 - g)
	local jolt = ease(nap, 6.7, 6.85) * (1 - ease(nap, 6.9, 7.8)) * (1 - g)
	hold(J, bones, "R", v(2.35, 3.5, 1.9), 0, 0, 0)
	arm(J, bones, "L", v(-2.05, 1.9, 1.7):Lerp(v(-2.2, 4.4 + sin(t * 3) * 0.25, 1.8), g))
	J.Head = about(v(0, 3.9, 0.4), droop * 0.75 - jolt * 0.35 + g * (0.2 + sin(t * 3) * 0.2), 0, droop * 0.12, 1, v(0, -droop * 0.35, droop * 0.1))
	return { y = 0, rx = droop * 0.08, rz = sin(t * 0.6) * 0.025 }
end }

-- Myška: čichá, hrabe se v košíku a nadskakuje. Zdraví zběsilým máváním.
Acts.Blossom = { Head = 4, Rig = rig(0.85, 3.1), Pose = function(J, t, g, bones)
	local sniff = sin(t * 0.8) > 0.2 and sin(t * 19) * 0.05 or 0
	local dig = ease(sin(t * 0.8 + pi), 0.3, 0.7) * (1 - g)
	hold(J, bones, "R", v(1.95, 3.3 + sin(t * 2.4) * 0.07, 1.9), sin(t * 2.4) * 0.1, 0, 0)
	arm(J, bones, "L", v(-1.65, 1.8, 1.7):Lerp(v(1.1, 3.5 + sin(t * 11) * 0.15, 2.1), dig):Lerp(v(-1.9 + sin(t * 18) * 0.5, 5.4, 1), g))
	J.Head = about(v(0, 4, 0), sniff + dig * 0.28, dig * -0.35, sniff * 0.6)
	return { y = abs(sin(t * 3)) * 0.06 + g * abs(sin(t * 10)) * 0.4, ry = sin(t * 1.3) * 0.08 }
end }

-- Kohout: nafoukne se a zatroubí fanfáru. Zdraví, jako by vítal krále.
Acts.Kingdom = { Head = 4.7, Rig = rig(1.05, 3.7), Pose = function(J, t, g, bones)
	local cycle = t % 7
	local blow = max(ease(cycle, 4, 4.5) * (1 - ease(cycle, 5.9, 6.4)), g)
	local toot = blow * abs(sin(t * 8)) * 0.12
	hold(J, bones, "R", v(2.15, 3.6, 1.8):Lerp(v(0.35, 5.15 + toot, 1.7), blow), blow * -0.15, 0, 0)
	arm(J, bones, "L", v(-1.85, 2.4, 1.7):Lerp(v(-2.4, 3.2, 0.2), blow))
	J.Head = about(v(0, 4.7, 0), -blow * 0.28 + (1 - blow) * sin(t * 6) * 0.05, (1 - blow) * sin(t * 0.9) * 0.4, 0)
	return { y = 0, rx = -blow * 0.1, sx = 1 + blow * 0.05 + toot * 0.3 }
end }

-- Mlok: máchne krumpáčem a otře si čelo. Zdraví krumpáčem nad hlavou.
Acts.Volcano = { Head = 4.3, Rig = rig(1.1, 3.5), Pose = function(J, t, g, bones)
	local cycle = t % 5.5
	local lift = ease(cycle, 0.4, 1.3) * (1 - ease(cycle, 1.4, 1.65)) * (1 - g)
	local wipe = ease(cycle, 2.8, 3.3) * (1 - ease(cycle, 4.4, 4.9)) * (1 - g)
	local hit = ease(cycle, 1.62, 1.68) * (1 - ease(cycle, 1.7, 2.1)) * (1 - g)
	hold(J, bones, "R", v(2.2, 3.8, 1.9):Lerp(v(1.9, 6, 0.6), max(lift, g)), -lift * 0.9 + hit * 0.8 + g * sin(t * 6) * 0.2, 0, 0)
	arm(J, bones, "L", v(-1.9, 2.2, 1.7):Lerp(v(-0.4 + sin(t * 9) * 0.3, 5.7, 1.5), wipe))
	J.Head = about(v(0, 4.3, 0), hit * 0.2 - wipe * 0.12, sin(t * 0.7) * 0.2, 0)
	return { y = -hit * 0.12, rx = hit * 0.2 - lift * 0.1 }
end }

-- Netopýrka: rozevírá křídla a hvězda jí krouží u ruky. Zdraví zabalením do křídel a rozevřením.
Acts.Starfall = { Head = 4.2, Rig = rig(0.95, 3.4), Pose = function(J, t, g, bones)
	local open = 0.15 + 0.2 * sin(t * 0.9) + g * (0.55 * sin(t * 4))
	local hand = arm(J, bones, "R", v(2.05, 3.7 + sin(t * 1.4) * 0.15, 1.9))
	J.Item = about(v(2.05, 2.3, 1.9), 0, t * 1.4, 0, 1 + sin(t * 3) * 0.06, hand - bones.R.Hand + v(sin(t * 1.4) * 0.3, 0.3 * sin(t * 2), cos(t * 1.4) * 0.3))
	arm(J, bones, "L", v(-1.75, 2.1, 1.7):Lerp(v(-2.2, 4.8, 1.2), g))
	J.WingR = about(v(0.9, 4, -0.2), 0, -open, 0)
	J.WingL = about(v(-0.9, 4, -0.2), 0, open, 0)
	J.Head = about(v(0, 4.2, 0), -0.1 + sin(t * 0.6) * 0.08, sin(t * 0.45) * 0.3 * (1 - g), 0)
	return { y = 0.12 + sin(t * 1.8) * 0.12 }
end }

-- Nettie: šije batoh jehlou. Zdraví, zvedne ho a pyšně ukáže.
Acts.Nettie = { Head = 4.1, Rig = {
	R = { Shoulder = v(1.2, 3.4, 0.3), Elbow = v(2.2, 3, 1), Hand = v(1.8, 3.6, 2.2), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.2, 3.4, 0.3), Elbow = v(-2.1, 2.6, 0.9), Hand = v(-1.4, 2.7, 2.2), Pole = v(-0.8, -1, 0.1) },
}, Pose = function(J, t, g, bones)
	local stitch = (t * 1.1) % 1
	local pull = ease(stitch, 0.1, 0.55) * (1 - ease(stitch, 0.7, 0.98)) * (1 - g)
	hold(J, bones, "R", v(0.1, 2.9, 2.9):Lerp(v(2, 4.4, 2.3), pull):Lerp(v(2, 5, 1.6), g), 0, 0, -0.4 + pull * 0.6)
	local hand = arm(J, bones, "L", v(-1.4, 2.7 + sin(t * 2) * 0.04, 2.2):Lerp(v(-1.2, 4.2, 2.5), g))
	J.Work = about(v(-0.9, 2.6, 2.7), g * -0.1, g * sin(t * 4) * 0.25, 0, 1, hand - bones.L.Hand)
	J.Head = about(v(0, 4.1, 0), 0.2 * (1 - g) - pull * 0.08, -0.12 * (1 - g), sin(t * 0.9) * 0.05)
	return { y = 0, rz = sin(t * 1.2) * 0.02 }
end }
-- Bram: buší kladivem a utírá si čelo. Zdraví kladivem nad hlavou.
Acts.Bram = { Head = 4.6, Rig = {
	R = { Shoulder = v(1.5, 3.9, 0.2), Elbow = v(2.8, 3.6, 0.9), Hand = v(2.9, 5, 1.7), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.5, 3.9, 0.2), Elbow = v(-2.5, 2.8, 0.8), Hand = v(-1.9, 2.7, 2.3), Pole = v(-0.8, -1, 0.1) },
}, Pose = function(J, t, g, bones)
	local beat = t % 1.5
	local lift = (ease(beat, 0.1, 0.8) - ease(beat, 0.85, 0.98)) * (1 - g)
	hold(J, bones, "R", v(2.6, 3.6, 2.4):Lerp(v(2.7, 5.7, 1), lift):Lerp(v(2.6, 6.2 + sin(t * 7) * 0.2, 0.8), g), 0.9 - lift * 1.3 - g * 0.9, 0, 0)
	arm(J, bones, "L", v(-1.9, 2.7, 2.3):Lerp(v(-2.6, 3, 0.9), g))
	J.Head = about(v(0, 4.6, 0), 0.16 * (1 - g) - lift * 0.1, 0.1 * (1 - g), 0)
	return { y = 0, rx = 0.05 * (1 - lift) * (1 - g), rz = sin(t * 0.9) * 0.02 }
end }

-- Mabel: protřepává lektvar a hypnotizuje ho pohledem. Zdraví zamrskáním ocasu a packou.
Acts.Mabel = { Head = 4.3, Rig = {
	R = { Shoulder = v(1, 3.4, 0.2), Elbow = v(2.1, 2.9, 0.8), Hand = v(2.1, 3.7, 1.9), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1, 3.4, 0.2), Elbow = v(-2, 2.3, 0.6), Hand = v(-1.8, 2.1, 1.7), Pole = v(-0.8, -1, 0.1) },
}, Pose = function(J, t, g, bones)
	local shake = sin(t * 0.9) > 0.1 and sin(t * 21) * 0.13 or 0
	hold(J, bones, "R", v(1.6, 3.9 + shake, 2.2), 0, 0, shake * 1.4)
	arm(J, bones, "L", v(-1.5 + sin(t * 2) * 0.3, 3.2 + cos(t * 2) * 0.2, 2.1):Lerp(v(-1.9, 5.3 + sin(t * 12) * 0.25, 1), g))
	J.Tail = about(v(0, 0.9, -1), 0, sin(t * 1.6) * 0.45 + g * sin(t * 9) * 0.3, 0)
	J.Head = about(v(0, 4.3, 0), 0.05, -0.18 * (1 - g), sin(t * 1.1) * 0.08)
	return { y = 0, rz = sin(t * 1.1) * 0.035 }
end }
-- Finn: pohupuje prutem, občas prudce zasekne. Zdraví packou s rybou nad hlavou.
Acts.Finn = { Head = 5.2, Rig = {
	R = { Shoulder = v(1.1, 4, 0.2), Elbow = v(2.2, 3.4, 0.8), Hand = v(2.3, 4.1, 1.8), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.1, 4, 0.2), Elbow = v(-2.1, 2.9, 0.6), Hand = v(-2.2, 2.6, 1.9), Pole = v(-0.8, -1, 0.1) },
}, Pose = function(J, t, g, bones)
	local cycle = t % 8
	local tug = ease(cycle, 5, 5.15) * (1 - ease(cycle, 5.5, 6.4)) * (1 - g)
	hold(J, bones, "R", v(2.3, 4 + sin(t * 1.7) * 0.08 + tug * 0.7, 1.8 - tug * 0.5), sin(t * 1.7) * 0.05 - tug * 0.5, 0, 0)
	arm(J, bones, "L", v(-2.2, 2.6 + sin(t * 1.3) * 0.06, 1.9):Lerp(v(-2.2, 5.4 + sin(t * 10) * 0.35, 1.2), g))
	J.Head = about(v(0, 5.2, 0), -tug * 0.15, sin(t * 0.5) * 0.3 * (1 - g) * (1 - tug), sin(t * 0.9) * 0.05)
	return { y = tug * 0.1 + g * abs(sin(t * 8)) * 0.25, rx = -tug * 0.12, rz = sin(t * 1.1) * 0.03 }
end }
Folk.Acts = Acts

-- Poloha všech kloubů v daném čase.
function Folk.Solve(id, t, greet, yaw)
	local act = Acts[id]
	local J = {}
	local info = act.Pose(J, t, greet, act.Rig)
	-- Hlava i oči se otáčejí za hráčem.
	local head = J.Head or about(v(0, act.Head, 0))
	J.Head = { CFrame = CFrame.new(0, act.Head, 0) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, -act.Head, 0) * head.CFrame, Scale = head.Scale }
	J.Eyes = J.Head
	local breathe = 1 + sin(t * 1.9) * 0.012
	return J, about(v(0, 0, 0), info.rx, info.ry, info.rz, v(info.sx or 1, breathe, info.sx or 1), v(0, info.y or 0, 0))
end

local folk = {}

local function add(model)
	local id, origin = model:GetAttribute("Giver"), model:GetAttribute("Origin")
	if Acts[id] and origin and not folk[model] then
		folk[model] = { Id = id, Origin = origin, Parts = {}, Seed = #model:GetChildren() * 0.7, Greet = -100, NextGreet = 0, Yaw = 0, NextBlink = 0 }
	end
end

local function update(model, npc, now, dt, root)
	Puppet.Collect(model, npc.Origin, npc.Parts)
	local offset = root and npc.Origin:PointToObjectSpace(root.Position)
	local near = offset ~= nil and offset.Magnitude < GREET_DISTANCE
	if near and not npc.Near and now > npc.NextGreet then
		npc.Greet, npc.NextGreet = now, now + GREET_COOLDOWN
		Sounds.At("BarkleyHello", npc.Origin.Position + v(0, 4, 0), PITCH[npc.Id] or QuestGivers.Get(npc.Id).Pitch)
	end
	npc.Near = near
	local yaw = near and offset.Z > -2 and math.clamp(math.atan2(offset.X, offset.Z), -0.7, 0.7) or 0
	npc.Yaw += (yaw - npc.Yaw) * (1 - math.exp(-dt * 5))
	local since = now - npc.Greet
	local greet = ease(since, 0, 0.35) * (1 - ease(since, GREET_SECONDS - 0.4, GREET_SECONDS))
	if now > npc.NextBlink + 0.15 then
		npc.NextBlink = now + 1.6 + math.random() * 4
	end
	local joints, body = Folk.Solve(npc.Id, now % 3600 + npc.Seed, greet, npc.Yaw)
	Puppet.Apply(npc.Parts, npc.Origin, joints, body, { Blink = now > npc.NextBlink })
end

function Folk.Start()
	CollectionService:GetInstanceAddedSignal("Folk"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Folk"):Connect(function(model)
		folk[model] = nil
	end)
	for _, model in ipairs(CollectionService:GetTagged("Folk")) do
		add(model)
	end
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local camera = workspace.CurrentCamera.CFrame.Position
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		for model, npc in pairs(folk) do
			if (npc.Origin.Position - camera).Magnitude < ACTIVE_DISTANCE then
				update(model, npc, now, dt, root)
			end
		end
	end)
end

return Folk
