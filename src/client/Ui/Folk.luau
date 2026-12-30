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
local PITCH = { Velvet = 1.6, Finn = 1.18, Nettie = 1.45, Bram = 0.72, Mabel = 1.3 }

local v, about, ease = Vector3.new, Puppet.About, Puppet.Ease
local sin, cos, abs, max, pi = math.sin, math.cos, math.abs, math.max, math.pi
local ONE = v(1, 1, 1)
local GONE = { CFrame = CFrame.new(), Scale = v(0, 0, 0) }
local HEAR = 55 -- jak daleko je práce postav slyšet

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

-- Velvet: vznáší se, mává křídly a krystal jí krouží nad packou. Zdraví úklonou s rozevřenými křídly.
Acts.Velvet = { Head = 4.2, Rig = {
	R = { Shoulder = v(0.95, 3.4, 0.2), Elbow = v(2.05, 2.9, 0.8), Hand = v(2.05, 3.7, 1.9), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-0.95, 3.4, 0.2), Elbow = v(-1.95, 2.3, 0.6), Hand = v(-1.75, 2.1, 1.7), Pole = v(-0.8, -1, 0.1) },
}, Pose = function(J, t, g, bones)
	local spell = ease(sin(t * 0.55), 0.1, 0.7) * (1 - g) -- kouzlí oběma packama
	local flap = 0.12 + sin(t * 2.6) * 0.22 + g * 0.35 + spell * sin(t * 9) * 0.12
	J.WingR = about(v(0.7, 3.3, -0.7), 0, flap, 0)
	J.WingL = about(v(-0.7, 3.3, -0.7), 0, -flap, 0)
	local hand = arm(J, bones, "R", v(2.05, 3.7 + sin(t * 1.8) * 0.12, 1.9):Lerp(v(1.1, 3.9, 2.2), spell))
	arm(J, bones, "L", v(-1.75, 2.3, 1.7):Lerp(v(-1.1, 3.9, 2.2), spell):Lerp(v(-0.2, 3.2, 1.7), g))
	local orbit = v(cos(t * 2.2) * 0.25, 0.15 * sin(t * 3), sin(t * 2.2) * 0.25)
	local spot = (hand + v(0, 1.05, 0)):Lerp(v(0, 4.4, 2.7), spell) + orbit
	J.Item = about(v(2.05, 4.75, 1.9), 0, t * (1.5 + spell * 5), 0, 1 + spell * 0.35 + sin(t * 4) * 0.05, spot - v(2.05, 4.75, 1.9))
	J.Head = about(v(0, 4.2, 0), g * 0.25 + spell * 0.12, sin(t * 0.6) * 0.25 * (1 - spell) * (1 - g), sin(t * 0.9) * 0.08)
	return { y = 0.35 + sin(t * 2.6 + 1.2) * 0.18, rx = g * 0.22 }
end }

-- Rovná čára z bodu a do bodu b (vlasec, nit). Díl je studový kousek podél osy Z.
local function line(a, b)
	local gap = b - a
	if gap.Magnitude < 0.02 then
		return GONE
	end
	local up = abs(gap.X) + abs(gap.Z) < 0.01 and v(1, 0, 0) or v(0, 1, 0)
	return { CFrame = CFrame.lookAt((a + b) / 2, b, up), Scale = v(1, 1, gap.Magnitude) }
end

-- Drobky rozlétnuté z jednoho místa: t = kolik sekund od výbuchu, trvá půl sekundy.
local function burst(J, name, count, from, t, reach, height)
	for index = 1, count do
		local angle = index / count * pi * 2 + 0.4
		local alive = t > 0 and t < 0.55
		J[name .. index] = alive and Puppet.Put(from + v(cos(angle) * reach * t * 2, height * 4 * t * (0.6 - t) * (1 + index % 2 * 0.5), sin(angle) * reach * t * 2), 1 - t * 1.2) or GONE
	end
end

-- Nettie: na stolku sešívá kus kůže, steh po stehu. Z hotové kůže je brašna, tu zvedne a pyšně ukáže. Zdraví mávnutím.
local STITCHES, STITCH_SECONDS = 8, 1.15
local SEAM = v(-0.62, 2.5, 2.75)
Acts.Nettie = { Head = 4.1, Free = { Leather = true }, Rig = {
	R = { Shoulder = v(1.2, 3.4, 0.3), Elbow = v(2.2, 3, 1), Hand = v(1.8, 3.6, 2.2), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.2, 3.4, 0.3), Elbow = v(-2.1, 2.6, 0.9), Hand = v(-1.4, 2.7, 2.2), Pole = v(-0.8, -1, 0.1) },
}, Pose = function(J, t, g, bones)
	local cycle = t % 16
	local sewing = STITCHES * STITCH_SECONDS
	local done = math.min(STITCHES, math.floor(cycle / STITCH_SECONDS))
	local u = cycle < sewing and cycle % STITCH_SECONDS / STITCH_SECONDS or 1
	local hole = SEAM + v(done * 0.24, 0, 0)
	-- Jehla: zapíchnout, projet kůží, vytáhnout nit nahoru.
	local down = ease(u, 0, 0.28) * (1 - ease(u, 0.42, 0.88))
	local tip = (hole + v(0.55, 1.35, 0.1)):Lerp(hole - v(0, 0.12, 0), down)
	local show = ease(cycle, sewing + 0.5, sewing + 1.4) * (1 - ease(cycle, 13.6, 14.3))
	local bag = v(0.1, 2.9, 2.8):Lerp(v(0.1, 4.05, 3.1), show)
	local work = cycle > sewing + 0.3 and cycle < 14.4
	local needle = work and 0 or 1
	local hand = arm(J, bones, "R", (tip + v(0, 1.15, -0.1)):Lerp(bag + v(1.05, -0.1, -0.35), work and 1 or 0))
	J.Item = about(bones.R.Hand, 0, 0, 0, needle, hand - bones.R.Hand)
	local eye = hand + v(0, -0.15, 0.1)
	J.Thread = not work and done > 0 and line(SEAM + v((done - 0.5) * 0.24, 0.02, 0), eye) or GONE
	arm(J, bones, "L", v(-0.95, 2.75, 2.55):Lerp(bag + v(-1.05, -0.1, -0.35), work and 1 or 0):Lerp(v(-2.1, 5.2 + sin(t * 13) * 0.35, 1), g))
	-- Hotová kůže se promění v brašnu a na stůl přijde nová.
	local leather = (1 - ease(cycle, sewing + 0.1, sewing + 0.4)) + ease(cycle, 14.7, 15.4)
	J.Leather = { CFrame = CFrame.new(SEAM + v(0.84, -0.06, 0)), Scale = v(leather, 1, leather) }
	for index = 1, STITCHES do
		local sewn = index <= done and leather > 0.9 and cycle < 14
		J["Stitch" .. index] = sewn and Puppet.Put(SEAM + v((index - 0.5) * 0.24, 0.02, 0), 1) or GONE
	end
	local pop = work and ease(cycle, sewing + 0.3, sewing + 0.6) * (1 - ease(cycle, 14, 14.4)) or 0
	J.Work = about(v(-0.9, 2.6, 2.7), 0, show * sin(t * 2.2) * 0.35, 0, pop, bag - v(-0.9, 2.6, 2.7))
	J.Head = about(v(0, 4.1, 0), 0.3 * (1 - show) * (1 - g) - down * 0.05, 0.06 * (done - 4) * 0.4 * (1 - show), show * sin(t * 2.2) * 0.1)
	return { y = show * abs(sin(t * 5)) * 0.1, rx = 0.05 * (1 - show), rz = sin(t * 1.2) * 0.015 }
end, Beats = { { 16, 14.1, "PackNew", 1.2 } } }
-- Bram: kove na kovadlině, od žhavého kusu lítají jiskry, a po čtyřech ranách si odfoukne. Zdraví kladivem nad hlavou.
local INGOT = v(1.4, 3.45, 4.1)
Acts.Bram = { Head = 4.6, Free = { Spark1 = true, Spark2 = true, Spark3 = true, Spark4 = true, Spark5 = true, Spark6 = true }, Rig = {
	R = { Shoulder = v(1.5, 3.9, 0.2), Elbow = v(2.8, 3.6, 0.9), Hand = v(2.9, 5, 1.7), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.5, 3.9, 0.2), Elbow = v(-2.5, 2.8, 0.8), Hand = v(-1.9, 2.7, 2.3), Pole = v(-0.8, -1, 0.1) },
}, Pose = function(J, t, g, bones)
	local cycle = t % 8
	local working = cycle < 5.6
	local beat = working and cycle % 1.4 or 0
	local lift = working and (ease(beat, 0.1, 0.85) - ease(beat, 0.95, 1.06)) * (1 - g) or 0
	local rest = ease(cycle, 5.7, 6.3) * (1 - ease(cycle, 7.4, 8)) * (1 - g)
	local grip = v(1.45, 3.95, 2):Lerp(v(2.2, 5.6, 0.9), lift):Lerp(v(2.3, 3.4, 1.9), rest):Lerp(v(2.6, 6.2 + sin(t * 7) * 0.2, 0.8), g)
	hold(J, bones, "R", grip, 1.55 - lift * 1.9 - rest * 0.5 - g * 1.5, 0, 0)
	arm(J, bones, "L", v(-1.2, 3.3, 2.5):Lerp(v(-0.5 + sin(t * 8) * 0.25, 5.9, 1.9), rest):Lerp(v(-2.6, 3, 0.9), g))
	burst(J, "Spark", 6, INGOT, working and g < 0.1 and cycle >= 1.4 and beat + 0.34 or working and g < 0.1 and beat - 1.06 or -1, 1.5, 1.6)
	J.Head = about(v(0, 4.6, 0), 0.2 * (1 - g) * (1 - rest) - lift * 0.1, -0.12 * (1 - g), 0)
	return { y = 0, rx = 0.06 * (1 - lift) * (1 - g), rz = sin(t * 0.9) * 0.015 }
end, Beats = { { 1.4, 1.05, "MagnusIdle", 1.1, 0.5 } } }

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
-- Finn doopravdy rybaří: nahodí vedle mola, čeká, splávek se potopí, zasekne, vytáhne rybu a hodí ji do kyblíku.
-- V kyblíku přibývají ocásky, po třetí rybě ho vyprázdní. Zdraví mávnutím volnou packou.
local FINN_CYCLE = 17
local ROD_TIP = v(2.3, 10, 4)
local BUCKET = v(-1.75, 0, 2.55) -- stejné místo má ve WorldBuilderu
local FINN_FREE = { Bobber = true, Line = true, Fish = true, Ring = true, Tail1 = true, Tail2 = true, Tail3 = true }
for index = 1, 6 do
	FINN_FREE["Drop" .. index] = true
end
Acts.Finn = { Head = 5.2, Free = FINN_FREE, Rig = {
	R = { Shoulder = v(1.1, 4, 0.2), Elbow = v(2.2, 3.4, 0.8), Hand = v(2.3, 4.1, 1.8), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.1, 4, 0.2), Elbow = v(-2.1, 2.9, 0.6), Hand = v(-2.2, 2.6, 1.9), Pole = v(-0.8, -1, 0.1) },
}, Pose = function(J, t, g, bones)
	local c = t % FINN_CYCLE
	-- turn = kam prut ukazuje do strany (kladně k vodě), lean = jak moc je skloněný dopředu.
	local windup = ease(c, 0.2, 0.8) * (1 - ease(c, 0.85, 1.05))
	local strike = ease(c, 9, 9.15) * (1 - ease(c, 11.4, 12.2))
	local fight = c > 9.15 and c < 11.2 and 1 or 0
	local swing = ease(c, 11.2, 12.3) * (1 - ease(c, 13.6, 14.6))
	local turn = 1.15 - swing * 2.12
	local lean = 0.32 - windup * 0.95 - strike * 0.4 + swing * 0.3 + fight * sin(t * 26) * 0.05 + sin(t * 1.4) * 0.02
	local rest = bones.R.Hand
	local hand = arm(J, bones, "R", v(2.35, 3.9, 1.5):Lerp(v(1.9, 4.5, 1.9), swing) + v(0, strike * 0.5 + windup * 0.7, -windup * 0.6))
	J.Item = { CFrame = CFrame.new(hand) * CFrame.Angles(0, turn, 0) * CFrame.Angles(lean, 0, 0) * CFrame.new(-rest), Scale = ONE }
	-- Volná packa: odpočívá na boku, při souboji pomáhá, pak přidrží rybu nad kyblíkem.
	local guide = ease(c, 11.9, 12.4) * (1 - ease(c, 13, 13.6))
	arm(J, bones, "L", v(-1.9, 2.5, 1.2):Lerp(hand + v(-0.5, -0.55, 0.2), fight * strike):Lerp(BUCKET + v(-0.35, 2.9, -0.35), guide):Lerp(v(-2.2, 5.5 + sin(t * 11) * 0.35, 1), g))
	local happy = ease(c, 13, 13.3) * (1 - ease(c, 14.6, 15))
	J.Head = about(v(0, 5.2, 0), 0.12 * fight + guide * 0.3 + sin(t * 0.8) * 0.03, (1 - g) * ((c < 11.2 and 0.45 or 0) * (1 - ease(c, 10.6, 11.2)) - guide * 0.4), sin(t * 0.9) * 0.05)
	J.OldLine = GONE
	return { y = happy * abs(sin(t * 8)) * 0.25, rx = -strike * 0.08, rz = sin(t * 1.1) * 0.02 - fight * strike * 0.06 }
end, After = function(J, t, body, water)
	local c = t % FINN_CYCLE
	water = water or -3
	local caught = math.floor(t / FINN_CYCLE) % 4 -- kolik ryb je v kyblíku na začátku kola, čtvrté kolo začíná znovu
	local function place(point)
		return body.CFrame * (point * body.Scale)
	end
	local tip = place(J.Item.CFrame * ROD_TIP)
	local spot = v(6.6, water, -0.8)
	local hanging = tip - v(0, 1.6, 0)
	local float
	if c < 1 then
		float = hanging
	elseif c < 1.9 then
		local s = (c - 1) / 0.9
		float = hanging:Lerp(spot, s) + v(0, sin(s * pi) * 2.6, 0)
	elseif c < 11.2 then
		-- Pohupuje se, dvakrát ho ryba oťukne a pak zmizí pod vodou.
		local nibble = (c > 7 and c < 7.25 or c > 7.9 and c < 8.15) and 0.22 or 0
		local under = ease(c, 8.75, 8.95)
		float = spot + v(0, 0.1 + sin(t * 2.6) * 0.05 - nibble - under * 0.75, 0) + v(cos(t * 5), 0, sin(t * 4)) * (under * 0.7)
	else
		float = spot:Lerp(hanging, ease(c, 11.2, 12))
	end
	J.Bobber = Puppet.Put(float, 0.75)
	J.Line = line(tip, float)
	-- Ryba visí na vlasci hlavou nahoru, nad kyblíkem se pustí.
	local drop = ease(c, 12.75, 13.05)
	if c > 11.2 and c < 13.05 then
		local held = float - v(0, 1.15, 0)
		J.Fish = Puppet.Put(held:Lerp(BUCKET + v(0, 0.9, 0), drop), 0.85, 0, sin(t * 9) * 0.5, sin(t * 21) * 0.28 * (1 - drop))
	else
		J.Fish = GONE
	end
	local inside = caught >= 3 and (c < 13.05 and (c < 0.6 and 3 or 0) or 1) or caught + (c >= 13.05 and 1 or 0)
	for index = 1, 3 do
		local angle = index * 2.1
		J["Tail" .. index] = index <= inside and Puppet.Put(BUCKET + v(cos(angle) * 0.32, 1.3 + abs(sin(t * 1.7 + index)) * 0.06, sin(angle) * 0.32), 0.9, sin(angle) * 0.35, angle, sin(t * (c > 13 and c < 14.5 and 22 or 3) + index * 2) * 0.16) or GONE
	end
	-- Kola a kapky na hladině při dopadu, záběru a vytažení.
	local since = c >= 11.2 and c - 11.2 or c >= 8.8 and c - 8.8 or c >= 1.9 and c - 1.9 or -1
	J.Ring = since >= 0 and since < 0.8 and { CFrame = CFrame.new(spot + v(0, 0.06, 0)) * CFrame.Angles(0, 0, pi / 2), Scale = v(0.6 + since * 3, 1, 0.6 + since * 3) } or GONE
	burst(J, "Drop", 6, spot, since, 1.3, 1.5)
end, Beats = { { FINN_CYCLE, 1.9, "BossSplash", 1.7, 0.4 }, { FINN_CYCLE, 8.8, "BossSplash", 1.6, 0.5 }, { FINN_CYCLE, 11.2, "BossSplash", 1.35, 0.7 }, { FINN_CYCLE, 13.05, "PorciniPlop", 1 } } }
Folk.Acts = Acts

-- Poloha všech kloubů v daném čase.
-- water = hladina vody pod postavou (jen Finn).
function Folk.Solve(id, t, greet, yaw, water)
	local act = Acts[id]
	local J = {}
	local info = act.Pose(J, t, greet, act.Rig)
	-- Hlava i oči se otáčejí za hráčem.
	local head = J.Head or about(v(0, act.Head, 0))
	J.Head = { CFrame = CFrame.new(0, act.Head, 0) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, -act.Head, 0) * head.CFrame, Scale = head.Scale }
	J.Eyes = J.Head
	local breathe = 1 + sin(t * 1.9) * 0.012
	local body = about(v(0, 0, 0), info.rx, info.ry, info.rz, v(info.sx or 1, breathe, info.sx or 1), v(0, info.y or 0, 0))
	if act.After then
		act.After(J, t, body, water)
	end
	return J, body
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
	local act, t = Acts[npc.Id], now % 3600 + npc.Seed
	-- Zvuky práce: { délka kola, kdy v něm zazní, zvuk, výška, hlasitost }.
	if offset and offset.Magnitude < HEAR and npc.Time then
		for _, beat in ipairs(act.Beats or {}) do
			if npc.Time % beat[1] < beat[2] and t % beat[1] >= beat[2] and t - npc.Time < 1 then
				Sounds.At(beat[3], npc.Origin.Position + v(0, 3, 0), beat[4], beat[5])
			end
		end
	end
	npc.Time = t
	local joints, body = Folk.Solve(npc.Id, t, greet, npc.Yaw, model:GetAttribute("Water"))
	Puppet.Apply(npc.Parts, npc.Origin, joints, body, { Blink = now > npc.NextBlink, Free = act.Free })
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
