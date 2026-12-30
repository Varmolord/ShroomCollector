-- Obchodníci zón. Každý má vlastní pohyb v klidu, při uvítání a při prodeji, žádný se neopakuje.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local NpcRigs = require(Modules:WaitForChild("NpcRigs"))
local Payout = require(Modules:WaitForChild("Payout"))
local Traders = require(Modules:WaitForChild("Traders"))
local Coins = require(script.Parent:WaitForChild("Coins"))
local Puppet = require(script.Parent:WaitForChild("Puppet"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local ZoneTraders = {}

local ACTIVE_DISTANCE = 120
local GREET_DISTANCE = 22
local GREET_COOLDOWN = 20
local ACT_SECONDS = 3 -- uvítání i prodej
local BLINK_SECONDS = 0.15
local FLOOR = 0.5 -- postavy stojí na podlaze stánku

local v, about, put, ease = Vector3.new, Puppet.About, Puppet.Put, Puppet.Ease
local sin, cos, abs, max, min, pi = math.sin, math.cos, math.abs, math.max, math.min, math.pi
local TAU = pi * 2

local function clamp(x)
	return math.clamp(x, 0, 1)
end

local function arc(a, b, k, height)
	return a:Lerp(b, k) + v(0, 4 * k * (1 - k) * height, 0)
end

-- Natočí obě části paže tak, aby ruka došla na cíl. Vrací skutečnou polohu ruky.
local function arm(J, rig, side, target)
	local upper, fore, hand = NpcRigs.SolveArm(rig[side], target)
	J["Arm" .. side], J["Fore" .. side] = { CFrame = upper, Scale = v(1, 1, 1) }, { CFrame = fore, Scale = v(1, 1, 1) }
	return hand
end

---------------------------------------------------------------- pohyby
-- Pose(J, t, u, I, G, S, rig): J = klouby, t = čas, u = čas od začátku pohybu, I, G, S = váha klidu, uvítání a prodeje.
-- Vrací pohyb těla: y, rx, ry, rz, sx, sy a py (výška bodu otáčení), případně barvu a zmizení kůže.
-- Period = za jak dlouho se klidový pohyb opakuje. Sounds = co se kdy ozve.
local Acts = {}

-- Mrož: zahřívá si ploutve dechem / smekne čepici a ukloní se / zakousne se do mince.
Acts.Frost = {
	Period = 5,
	Sounds = { Idle = { { 0.3, "BrumboldIdle" } }, Greet = { { 0.35, "BrumboldHello" } }, Trade = { { 0.8, "BrumboldTrade" } } },
	Pose = function(J, t, u, I, G, S, rig)
		local c = abs(sin(t * 7))
		local rub = v(0.35 + c * 0.3, 3.7 + c * 0.15, 3)
		local lift = ease(u, 0.3, 0.9) - ease(u, 2.1, 2.7)
		local bite = ease(u, 0.4, 0.9) - ease(u, 2.2, 2.7)
		local nibble = bite * sin(u * 22) * 0.12
		local right = rub:Lerp(v(1.95, 6.2 + lift * 1.9, 1.4), G):Lerp(v(2.6, 3.6, 2.8):Lerp(v(0.5, 4.2 + nibble, 3.2), bite), S)
		local left = v(-rub.X, rub.Y, 3):Lerp(v(-1.9, 2.6, 2.3), G):Lerp(v(-1.6, 2.2, 2.6), S)
		local hand = arm(J, rig, "R", right)
		arm(J, rig, "L", left)
		J.Hat = about(v(0, 5.7, 0), 0, 0, -G * lift * 0.35, 1, v(1.2, 1.9, 0.3) * G * lift)
		J.Coin0 = put(hand + v(-0.1, 0.1, 0.5), S * ease(u, 0.2, 0.5), 0, 0.3, 0)
		for i = 0, 3 do
			local k = (t * 0.55 + i / 4) % 1
			J["Puff" .. i] = put(v(sin(i * 3) * 0.4 * k, 4.3 + k * 1.3, 2.8 + k * 1.9), I * sin(k * pi) * 0.95)
		end
		return { y = I * sin(t * 30) * 0.03, rx = G * lift * 0.22 + S * nibble * 0.3, rz = I * sin(t * 2) * 0.03, sx = 1 + S * bite * 0.02 }
	end,
}

-- Fenek: žongluje na létajícím koberci / zakrouží a s úklonou sklopí uši / mince krouží kolem ní.
Acts.Canyon = {
	Period = 1.2,
	Sounds = { Idle = { { 0.1, "SahraIdle" } }, Greet = { { 0.1, "SahraHello" } }, Trade = { { 0.1, "SahraTrade" } } },
	Pose = function(J, t, u, I, G, S, rig)
		for i = 0, 6 do
			J["Rug" .. i] = { CFrame = CFrame.new(0, sin(t * 4 - i * 0.8) * 0.08 * (1 + abs(i - 3) * 0.35), 0), Scale = v(1, 1, 1) }
		end
		J.Tail = about(v(0.6, 3.3, -0.9), 0, sin(t * 2.4) * 0.25, sin(t * 3) * 0.08)
		J.Scarf = about(v(-0.5, 5.4, -0.6), sin(t * 5) * 0.12, sin(t * 4) * 0.2, 0)
		local bow = G * (ease(u, 1.6, 2) - ease(u, 2.5, 2.9))
		for side, d in pairs({ R = 1, L = -1 }) do
			J["Ear" .. side] = about(v(d * 0.85, 7.35, 0), -bow * 0.5 - S * 0.1, 0, -d * (I * max(0, sin(t * 2 + d)) ^ 8 * 0.35 + bow * 0.55 - S * 0.18))
			local juggle = v(d * 1.7, 4.75 + I * sin(t * TAU / 1.2 + (d > 0 and 0 or pi)) * 0.32, 2.1)
			arm(J, rig, side, juggle:Lerp(v(d * 2.4, 4.3, 0.9), G):Lerp(v(d * 2.3, 6.2 + sin(t * 8) * 0.12, 0.9), S))
		end
		for i = 0, 5 do
			local p = (t / 1.2 + i / 3) % 1
			local right, k = p < 0.5, (p % 0.5) * 2
			local from, to = v(right and 1.7 or -1.7, 5, 2.3), v(right and -1.7 or 1.7, 5, 2.3)
			local angle = i / 6 * TAU + t * 3.4
			local around = v(cos(angle) * 2.9, 5.9 + sin(angle * 2) * 0.5, sin(angle) * 2.4 + 0.3)
			J["Coin" .. i] = put(arc(from, to, k, right and 4.2 or 3.2):Lerp(around, S), (i < 3 and 1 or S) * (1 - G), t * 8 + i, 0, 0)
		end
		return { y = sin(t * 2) * 0.28 + G * sin(clamp(u / 1.6) * pi) * 0.8, ry = G * ease(u, 0.2, 1.6) * TAU, rx = bow * 0.35, rz = sin(t * 1.4) * 0.05, py = 3 }
	end,
}

-- Chameleon: točí cukrovou hůlkou a mění barvy / zneviditelní se / houba zmizí v klobouku, vyletí mince a konfety.
Acts.Grove = {
	Period = 3,
	Sounds = { Idle = { { 0.2, "PrismaIdle" } }, Greet = { { 0.4, "PrismaHello" } }, Trade = { { 1.1, "PrismaTrade" } } },
	Pose = function(J, t, u, I, G, S, rig)
		local cross = G * (ease(u, 0.1, 0.4) - ease(u, 2.4, 2.8))
		for side, d in pairs({ R = 1, L = -1 }) do
			local roll = (1 - cross) * sin(t * (d > 0 and 1.7 or 2.2) + d) * 0.45
			J["Eye" .. side] = about(v(d * 1.15, 5.15, 1), roll, (1 - cross) * sin(t * (d > 0 and 2.3 or 1.6) + d) * 0.5 - d * cross * 0.65, 0)
		end
		J.Tail = about(v(0.7, 1, -1.3), 0, 0, sin(t * 2) * 0.12 + S * sin(u * 7) * 0.15)
		local off = S * (ease(u, 0.15, 0.55) - ease(u, 2.35, 2.75))
		local hand = arm(J, rig, "R", v(2.75, 4.3 + sin(t * 4) * 0.15, 2.4):Lerp(v(2.6, 3.2, 2.6), G):Lerp(v(-1.9, 5.4, 2.6), S * (ease(u, 0.4, 0.7) - ease(u, 1, 1.3))))
		arm(J, rig, "L", rig.L.Hand:Lerp(v(-1.3, 3.9, 3.1), off))
		J.Cane = put(hand + v(0, 0.1, 0.35), 1 - S, 0, 0, 0.15 - I * ease(u, 0.2, 1.7) * TAU)
		J.Hat = about(v(0.4, 6.4, 0.5), 0, 0, off * (pi + 0.18), 1, v(-1.75, -1.6, 2.7) * off)
		J.Snack = put(arc(v(-1.9, 5.9, 2.8), v(-1.35, 4.7, 3.2), ease(u, 0.95, 1.25), 0.6), (u > 0.55 and u < 1.25) and S or 0)
		local pop = clamp((u - 1.4) / 1.1)
		local shown = (pop > 0 and pop < 1) and S or 0
		for i = 0, 4 do
			local a = i / 5 * TAU
			J["Coin" .. i] = put(v(-1.35 + cos(a) * pop * 2.1, 4.8 + 4 * pop * (1 - pop) * (3.2 + i % 2) - pop * 1.2, 3.2 + sin(a) * pop * 1.4), shown, u * 9 + i, 0, 0)
		end
		for i = 0, 11 do
			local a, reach = i * 2.4, (1 + i % 3 * 0.5) * 0.7
			J["Conf" .. i] = put(v(-1.35 + cos(a) * pop * 2.6 * reach, 4.8 + 4 * pop * (1 - pop) * (3.6 + i % 4 * 0.5) - pop * 1.6, 3.2 + sin(a) * pop * 1.5), shown, u * 7 + i, u * 5, i)
		end
		local color = Color3.fromHSV(0.62 - 0.29 * cos(t * TAU / 8), 0.55, 0.85):Lerp(Color3.fromRGB(255, 198, 46), S * (ease(u, 1.3, 1.5) - ease(u, 2.4, 2.8)))
		return { rz = I * sin(t * TAU / 3) * 0.05, y = (u > 1.4 and u < 2.4) and S * abs(sin(u * 8)) * 0.12 or 0, Color = color, Hide = G * (ease(u, 0.5, 1) - ease(u, 1.9, 2.3)) * 0.93 }
	end,
}

-- Žabák: sleduje mouchu, chytí ji jazykem a polkne / zakuňká a vyskočí / spolkne minci a zamrká.
local CATCH = 1.72
Acts.Swamp = {
	Period = 6.5,
	Sounds = {
		Idle = { { 0.02, "CroakFly" }, { CATCH - 0.02, "CroakTongue" } },
		Greet = { { 0.25, "CroakHello" } },
		Trade = { { 0.65, "CroakTrade" } },
	},
	Pose = function(J, t, u, I, G, S, rig)
		local crouch = ease(u, 0.3, 0.9) - ease(u, 1, 1.12)
		local jt, ht = clamp((u - 1.1) / 0.75), clamp((u - 1.15) / 1.25)
		local jump = G * 4 * jt * (1 - jt)
		local hat = G * 4 * ht * (1 - ht) * 1.35 - jump * 0.55
		-- Moucha letí po kruhu a v okamžiku chycení je vpředu před ním.
		local mouth, angle = v(0, 4.15, 1.9), 0.55 - (CATCH - min(u, CATCH)) * 4.6
		local fly = v(sin(angle) * 4.1, 5.6 + sin(u * 9) * 0.35 * (1 - ease(u, CATCH - 0.3, CATCH)), cos(angle) * 3.9 + 0.3)
		local target = v(sin(0.55) * 4.1, 5.6, cos(0.55) * 3.9 + 0.3)
		local lick = I * (clamp((u - CATCH) / 0.08) - clamp((u - CATCH - 0.16) / 0.16))
		local tip, way = mouth:Lerp(target, lick), target - mouth
		local out = lick > 0.02 and 1 or 0
		J.Tongue = { CFrame = CFrame.lookAt(mouth, target) * CFrame.Angles(0, pi, 0), Scale = v(out, out, max(way.Magnitude * lick, 0.001)) }
		J.Tip = put(tip, out)
		local caught = u > CATCH + 0.08
		J.Fly = put(caught and tip or fly, u < CATCH + 0.3 and I * 1.75 or 0, 0, angle + pi / 2, sin(t * 60) * 0.35)
		local look = I * (1 - ease(u, CATCH + 0.4, CATCH + 0.7))
		local side = math.clamp(fly.X / 3.2, -1, 1)
		local gulp = S * max(0, 1 - abs(u - 1.75) * 2.6) + I * max(0, 1 - abs(u - CATCH - 0.55) * 3.2)
		local breath = (0.5 + 0.5 * sin(t * TAU / 1.5)) * 0.3 * I * (u > CATCH - 0.5 and u < CATCH + 1 and 0 or 1)
		J.Throat = about(v(0, 3.6, 0.7), 0, 0, 0, 1.05 + breath + G * crouch * 0.8 + gulp * 0.7)
		local lazy = I * clamp(1 - abs(t % 3.7 - 2) * 8) * 0.9
		J.Lids = about(v(0, 5.72, 0.9), max(lazy, gulp * 1.05) - 0.3 * look, 0, 0)
		J.Eyes = { CFrame = CFrame.new(look * side * 0.24, (fly.Z > 0 and look * 0.06 or 0) - gulp * 0.25, 0), Scale = v(1, 1, 1) }
		J.Hat = about(v(0, 6.8, -0.4), 0, G * ht * TAU, 0, 1, v(0, max(0, hat), 0))
		local hand = arm(J, rig, "R", v(2.3, 3, 2.7):Lerp(v(2.9, 2.9 + jump * 2.6, 2.2), G):Lerp(v(2.7, 3.6 + ease(u, 0.5, 0.75) * 1.4, 2.6), S))
		arm(J, rig, "L", rig.L.Hand:Lerp(v(-2.9, 2.9 + jump * 2.6, 2.2), G))
		local toss = clamp((u - 0.7) / 0.8)
		J.Coin0 = put(arc(hand + v(0, 0.5, 0), v(0, 4.3, 2), toss, 4), (toss < 1 and u > 0.15) and S or 0, u * 12, 0, 0)
		return { y = jump * 1.15 - G * crouch * 0.45, sx = 1 + G * crouch * 0.1 - jump * 0.05, sy = 1 - G * crouch * 0.16 + jump * 0.08, ry = look * side * 0.2, rx = lick * 0.14 }
	end,
}

-- Králičice: zalévá kytky a čenichá / podá ti kytici / výskok s otočkou v okvětních lístcích.
Acts.Blossom = {
	Period = 5.5,
	Sounds = { Idle = { { 0.7, "CloverIdle" } }, Greet = { { 0.3, "CloverHello" } }, Trade = { { 0.35, "CloverTrade" } } },
	Pose = function(J, t, u, I, G, S, rig)
		local pour, give = I * (ease(u, 0.4, 0.9) - ease(u, 2.3, 2.8)), G * (ease(u, 0.3, 0.9) - ease(u, 2.5, 2.9))
		local hand = arm(J, rig, "R", v(2.1, 4.3 + pour * 0.5, 2.7):Lerp(v(1.1, 3.6, 3.2), G):Lerp(v(2.5, 5.2, 1.5), S))
		arm(J, rig, "L", rig.L.Hand:Lerp(v(-0.6, 3.5 + give * 0.3, 3.3), G):Lerp(v(-2.5, 5.2, 1.5), S))
		local grip = v(2.85, 4.1, 2.4)
		local can = about(grip, pour * 0.55, 0, 0, max(0.0001, I))
		J.Can = { CFrame = CFrame.new(hand - grip) * about(grip, 0, 1.15, 0).CFrame * can.CFrame, Scale = can.Scale }
		J.Bouquet = put(v(0.25, 4.1 + give * 0.35, 4 + give * 0.5), G, -0.25 + give * 0.45, 0, sin(u * 4) * 0.08)
		for i = 0, 5 do
			local k = (t * 1.6 + i / 6) % 1
			J["Drop" .. i] = put(hand + v(2.25 + k * 0.35, 0.1 - k * k * 1.6, 1.05 + (i % 3 - 1) * 0.14), pour > 0.7 and 1.2 or 0)
		end
		local a, b = clamp((u - 0.35) / 0.7), clamp((u - 1.35) / 0.7)
		local hop = S * 4 * (a * (1 - a) + b * (1 - b))
		for i = 0, 9 do
			local angle, k = i / 10 * TAU + u, clamp((u - 0.5 - (i % 3) * 0.15) / 1.9)
			local reach = 1.6 + k * 2.2
			J["Petal" .. i] = put(v(cos(angle) * reach, 5.5 + k * (1 - k) * 9 - k * 2.5 + i % 2, sin(angle) * reach + 0.8), (k > 0 and k < 1) and S * 1.2 or 0, u * 4 + i, u * 3, i)
		end
		J.EarR = about(v(0.65, 6.2, 0), 0, 0, sin(t * 2.4) * 0.06 - max(0, sin(t * 1.7)) ^ 8 * 0.4 * I - hop * 0.3)
		J.EarL = about(v(-0.65, 6.2, 0), 0, 0, sin(t * 2.4) * 0.06 - I * max(0, sin(t * 1.1 + 2)) ^ 10 * 0.5 + hop * 0.45)
		J.Nose = { CFrame = CFrame.new(0, abs(sin(t * 11)) * 0.07 * (I + G), 0), Scale = v(1, 1, 1) }
		return { y = hop * 1.5, ry = S * ease(u, 1.35, 2.05) * TAU, rx = give * 0.16 + pour * 0.06, rz = G * sin(u * 4) * 0.05, sy = 1 + hop * 0.05 }
	end,
}

-- Kovář: třikrát uhodí do kovadliny a odpočine si / bouchne pěstmi o sebe / nakrmí houbou pec v břiše.
Acts.Volcano = {
	Period = 6.5,
	Free = { Anvil = true },
	Sounds = {
		Idle = { { 0.7, "MagnusIdle" }, { 1.7, "MagnusIdle", 1.05 }, { 2.7, "MagnusIdle", 0.95 } },
		Greet = { { 0.02, "MagnusHello" } },
		Trade = { { 1.1, "MagnusTrade" } },
	},
	Pose = function(J, t, u, I, G, S)
		local k = u < 3 and u % 1 or 0
		local up = k < 0.6 and ease(k, 0, 0.6) or 1 - ease(k, 0.6, 0.72)
		local hit = u < 3 and clamp(1 - abs(k - 0.74) * 7) * I or 0
		local gap = u < 2.2 and abs(cos(u / 2.2 * pi * 3)) or 1
		local clap, eat = 1 - gap, ease(u, 0.5, 1.2)
		local fed, bob = S * (ease(u, 1.1, 1.5) - ease(u, 2.4, 2.9)), sin(t * 2) * 0.12
		local right = v(4.1, 4.4 + up * 2, 2.4):Lerp(v(1 + gap * 2.1, 4.1, 2.9), G):Lerp(v(3.6, 4, 3):Lerp(v(0.95, 3.3, 3.2), eat - ease(u, 1.5, 2)), S)
		local left = v(-3.5, 3.3 + bob, 1.9):Lerp(v(-1 - gap * 2.1, 4.1, 2.9), G):Lerp(v(-3.4, 3.3 + fed * 1.9 + bob, 1.6), S)
		J.FistR, J.FistL = put(right, 0.92), put(left, 0.92)
		J.Hammer = put(right + v(0, 0, 0.1), I, 0, pi / 2, 1.35 - up * 1.25)
		for i = 0, 9 do
			local a = i / 10 * TAU + i
			local x = G > 0.5 and (u % 0.733 - 0.36) / 0.4 or (k - 0.72) / 0.4
			local on = x > 0 and x < 1 and ((G > 0.5 and u < 2.4) or (I > 0.5 and u < 3))
			local center = G > 0.5 and v(0, 4.2, 3.2) or v(2.8, 3.8, 3.4)
			J["Spark" .. i] = put(center + v(cos(a) * x * 2.2, sin(a * 1.7) * x * 1.3 + x * (1 - x) * 5, sin(a) * x * 1.2), on and 1.3 - x or 0)
		end
		J.Snack = put((right + v(0, 0.7, 0.2)):Lerp(v(0, 3, 1.8), ease(u, 1.15, 1.4)), u < 1.4 and S or 0)
		local flame = 1 + G * clap * 0.6 + fed * 1.1
		J.Flame = about(v(0, 6.6, 0.1), 0, t * 2, 0, v(1 + sin(t * 13) * 0.07 + fed * 0.25, flame + sin(t * 17) * 0.15, 1 + sin(t * 15) * 0.07), v(0, bob * 1.3, 0))
		J.Head = about(v(0, 5.4, 0), I * 0.1 + G * clap * 0.12 - fed * 0.2, I * 0.28, 0, 1, v(0, bob * 1.3 - hit * 0.12 + fed * 0.35, 0))
		J.Chest = about(v(0, 3.2, 0), 0, 0, 0, v(1 + fed * 0.1, 1 + fed * 0.07 + bob * 0.1, 1 + fed * 0.1))
		J.Base = about(v(0, 1.2, 0), 0, t * 0.5, 0)
		local rise = t % 3
		J.Smoke = about(v(3.6, 15.3, -1), 0, 0, sin(t * 1.3) * 0.05, 0.8 + 0.1 * rise, v(0, rise * 0.5, 0))
		return { y = -0.25 + bob * 0.6 - hit * 0.06 }
	end,
}

-- Sova: čte vznášející se knihu, krouží kolem ní planety / rozevře křídla a otočí hlavu dokola / vzlétne a sypou se hvězdy.
Acts.Starfall = {
	Period = 5,
	Sounds = { Idle = { { 3.4, "NoxIdle" } }, Greet = { { 0.5, "NoxHello" } }, Trade = { { 0.2, "NoxTrade" } } },
	Pose = function(J, t, u, I, G, S)
		local spread, fly = G * (ease(u, 0.2, 0.7) - ease(u, 2.4, 2.8)), S * (ease(u, 0.2, 0.7) - ease(u, 2.3, 2.8))
		for side, d in pairs({ R = 1, L = -1 }) do
			J["Wing" .. side] = about(v(d * 1.75, 3.75, 0.1), 0, -d * spread * 0.35, d * (I * 0.04 * sin(t * 2) + spread * (1.75 + sin(u * 10) * 0.1) + fly * (1.35 + sin(t * 17) * 0.5)))
		end
		-- Hlava jezdí po řádcích knihy.
		local reading = sin(u * TAU / 2.5)
		J.Head = about(v(0, 5, 0.1), I * 0.2, I * reading * 0.2 + G * ease(u, 0.7, 2.1) * TAU, S * sin(u * 6) * 0.12 + I * 0.05 * reading)
		local book, shown = v(0, 4 + sin(t * 2) * 0.1, 3.2), I * 0.95
		J.Book = put(book, shown, 0.75, 0, 0)
		J.Page = { CFrame = CFrame.new(book) * CFrame.Angles(0.75, 0, 0) * CFrame.new(0, 0.22, 0) * CFrame.Angles(0, 0, 0.22 + ease(u, 3.4, 4.1) * 2.7), Scale = v(1, 1, 1) * shown }
		for i = 0, 3 do
			local a, reach = t * TAU / 9 * (i % 2 == 1 and 1 or 2) + i * 1.7, 2.9 + i * 0.25 + spread * 0.9
			J["Planet" .. i] = put(v(cos(a) * reach, 5.6 + sin(a + i) * 0.7 + (i - 1.5) * 0.45 + spread * 0.6, sin(a) * reach * 0.75), 1)
		end
		for i = 0, 7 do
			local k, a = (u * 0.8 + i / 8) % 1, i * 2.4
			J["Star" .. i] = put(v(cos(a) * (1 + k * 2.6), 3.8 - k * 2.4 + k * (1 - k) * 3 + fly * 1.4, sin(a) * (1 + k) + 1.6), fly * (1 - k) * 1.2, u * 3, i, 0)
		end
		J.Globe = about(v(9.2, 3.5, 4.2), 0, t * TAU / 6, 0)
		J.Scope = about(v(3.5, 12.6, 1.6), 0, sin(t * TAU / 14) * 0.2, 0)
		return { y = fly * (1.35 + sin(t * 17) * 0.08), rz = S * sin(u * 5) * 0.06, sy = 1 + spread * 0.05 }
	end,
}

-- Chobotnice: žongluje čtyřmi mušlemi / vyletí jí klobouk a zamává všemi chapadly / chytá mince a potěšením vystříkne inkoust.
Acts.Beach = {
	Period = 4,
	Sounds = { Idle = { { 0.5, "VoiceBubble" }, { 2.5, "VoiceBubble", 1.15 } }, Greet = { { 0.2, "CloverHello", 0.8 } }, Trade = { { 0.5, "CoinTick" }, { 1.5, "BossSplash", 1.6 } } },
	Pose = function(J, t, u, I, G, S, rig)
		local toss = t * 1.1
		local function throwing(side)
			return v(side * 2.5, 4 + max(0, sin(toss * TAU + side)) * 0.5, 2.5)
		end
		local wave = sin(u * 11) * 0.7
		arm(J, rig, "R", throwing(1):Lerp(v(3.1 + wave * 0.4, 5.6, 1.6), G):Lerp(v(1.3, 3.6 + abs(sin(u * 9)) * 0.6, 3), S))
		arm(J, rig, "L", throwing(-1):Lerp(v(-3.1 + wave * 0.4, 5.6, 1.6), G):Lerp(v(-1.3, 3.6 + abs(cos(u * 9)) * 0.6, 3), S))
		for side, d in pairs({ R = 1, L = -1 }) do
			J["Tent" .. side] = about(v(d * 1.2, 2.6, 0.9), G * -0.9 - S * 0.3 + sin(t * 2.3 + d) * 0.12, sin(t * 1.7 + d) * 0.2, d * G * (0.5 + wave * 0.4))
		end
		for i = 0, 3 do
			local k = (toss * 0.5 + i / 4) % 1
			local from, to = k < 0.5 and 1 or -1, k < 0.5 and -1 or 1
			local h = k % 0.5 * 2
			J["Shell" .. i] = put(arc(v(from * 2.5, 4.5, 2.6), v(to * 2.5, 4.5, 2.6), h, 3.1), I * 1.15, t * 5 + i, t * 3, 0)
		end
		local hop = G * abs(sin(u * 5.2)) * (1 - ease(u, 2, 2.6))
		J.Hat = about(v(0, 6.7, -0.1), 0, G * u * 2.4, S * sin(u * 9) * 0.08, 1, v(0, hop * 1.7, 0))
		for i = 0, 4 do
			local k = clamp((u - 0.3 - i * 0.28) / 0.55)
			J["Coin" .. i] = put(arc(v(0, 3.2, 5), v(i % 2 == 0 and 1.3 or -1.3, 4.2, 3.1), k, 1.8), (k > 0 and k < 1) and S or 0, u * 11 + i, 0, 0)
		end
		for i = 0, 5 do
			local k, a = clamp((u - 1.5) / 0.9), i / 6 * TAU
			J["Drop" .. i] = put(v(cos(a) * k * 2, 4.4 + k * (1 - k) * 5 - k, 1.8 + k * 1.8 + sin(a) * k), (k > 0 and k < 1) and S * 1.4 or 0)
		end
		J.Eyes = about(v(0, 4.9, 1.7), 0, 0, 0, 1, v(I * sin(toss * TAU) * 0.13, I * 0.14, 0))
		local bob = sin(t * 2.6)
		return { y = bob * 0.12 + hop * 0.35, rz = I * sin(t * 1.3) * 0.07 + G * sin(u * 5.2) * 0.12, sx = 1 - bob * 0.025, sy = 1 + bob * 0.04 + S * abs(sin(u * 9)) * 0.04 }
	end,
}

-- Páv: čte královský svitek přes monokl / rozevře ocas a hluboce se ukloní / počítá mince a poletují z něj pírka.
Acts.Kingdom = {
	Period = 6,
	Sounds = { Idle = { { 1.2, "PageTurn" }, { 4.2, "PageTurn", 1.1 } }, Greet = { { 0.25, "NoxHello", 1.35 } }, Trade = { { 0.4, "CoinTick" }, { 1.1, "VoiceMagic", 1.2 } } },
	Pose = function(J, t, u, I, G, S, rig)
		local open = G * (ease(u, 0.15, 0.75) - ease(u, 2.55, 2.95)) + S * 0.55 * (ease(u, 0.9, 1.3) - ease(u, 2.5, 2.9))
		J.Fan = about(v(0, 2, -1.35), -0.9 * (1 - open), 0, G * sin(u * 16) * 0.03 * open, v(0.3 + 0.7 * open, 0.72 + 0.28 * open, 1))
		local read = v(0, 4.05 + sin(t * 1.2) * 0.08, 3)
		local bow = G * (ease(u, 0.9, 1.4) - ease(u, 2, 2.5))
		arm(J, rig, "R", v(0.95, 4, 2.9):Lerp(v(0.4, 3.4, 2.6), G):Lerp(v(1.6, 3.7 + abs(sin(u * 8)) * 0.4, 3.1), S))
		arm(J, rig, "L", v(-0.95, 4, 2.9):Lerp(v(-3, 3.6 + bow * 0.6, 0.6), G):Lerp(v(-1.5, 3.4, 3), S))
		J.Scroll = put(read, I, -0.45, 0, sin(t * 0.8) * 0.03)
		local line = (u * 0.7) % 1
		J.Head = about(v(0, 5, 0.3), I * 0.3 + bow * 0.4, I * (line - 0.5) * 0.35 + S * sin(u * 5) * 0.2, S * 0.08 * sin(u * 8))
		J.Monocle = J.Head
		J.Eyes = J.Head
		for i = 0, 4 do
			local k = clamp((u - 0.35 - i * 0.3) / 0.5)
			J["Coin" .. i] = put(v(1.7 - (i % 3) * 0.1, 3 + i * 0.12 + (1 - k) * 2.2, 3.7), u > 0.35 + i * 0.3 and S or 0, 0, 0, (1 - k) * 6)
		end
		for i = 0, 7 do
			local k, a = clamp((u - 1 - i % 3 * 0.15) / 1.7), i * 2.4
			J["Plume" .. i] = put(v(cos(a) * (1 + k * 2.6), 6.5 + k * (1 - k) * 4 - k * 3.5, -0.6 + sin(a) * (0.6 + k * 2.4)), (k > 0 and k < 1) and S * 1.3 or 0, sin(u * 5 + i), u * 2 + i, sin(u * 4 + i))
		end
		return { rx = bow * 0.42, ry = I * sin(t * 0.6) * 0.06, y = S * abs(sin(u * 8)) * 0.07, sy = 1 + open * 0.03 }
	end,
}

ZoneTraders.Acts = Acts

-- Klouby a pohyb celého těla. weight je síla uvítání nebo prodeje (phase), yaw natočení k hráči.
function ZoneTraders.Solve(zoneId, t, u, phase, weight, yaw)
	local joints = {}
	local G, S = phase == "Greet" and weight or 0, phase == "Trade" and weight or 0
	local act = Acts[zoneId]
	local body = act.Pose(joints, t, u, 1 - G - S, G, S, NpcRigs[zoneId] or NpcRigs.Merchant)
	local scale = v(body.sx or 1, (body.sy or 1) * (1 + sin(t * TAU / 2.25) * 0.01), body.sx or 1)
	local moved = about(v(0, body.py or 0, 0), body.rx or 0, (body.ry or 0) + (yaw or 0), body.rz or 0, scale, v(0, (body.y or 0) + FLOOR, 0))
	return joints, moved, body
end

---------------------------------------------------------------- přehrávání
local npcs = {}

local function start(npc, phase, now, times)
	npc.Phase, npc.Start, npc.Last, npc.Times = phase, now, -1, times or 1
end

local function add(model)
	local zoneId, origin = model:GetAttribute("Zone"), model:GetAttribute("Origin")
	if not Acts[zoneId] or not origin or npcs[model] then
		return
	end
	npcs[model] = { Zone = zoneId, Act = Acts[zoneId], Origin = origin, Parts = {}, Phase = "Idle", Start = os.clock() - math.random() * 3, Last = 0, Times = 1, NextGreet = 0, NextBlink = os.clock() + 2, Yaw = 0 }
end

local function update(model, npc, now, dt, root)
	Puppet.Collect(model, npc.Origin, npc.Parts)
	local market = model.Parent and model.Parent:FindFirstChild("Market" .. npc.Zone)
	if market then
		-- Ze stánku se hýbe jen pár dílů (dalekohled, glóbus, kouř).
		for _, item in ipairs(market:GetChildren()) do
			if item:IsA("BasePart") and item:GetAttribute("Joint") and not npc.Parts[item] then
				npc.Parts[item] = { Joint = item:GetAttribute("Joint"), Offset = npc.Origin:ToObjectSpace(item.CFrame), Size = item.Size, Clear = item:GetAttribute("Clear") or 0, Scale = v(1, 1, 1), Market = true }
			end
		end
	end

	local offset = root and npc.Origin:PointToObjectSpace(root.Position)
	local distance = offset and offset.Magnitude or math.huge
	if distance < GREET_DISTANCE and not npc.Near then
		npc.Near = true
		if npc.Phase == "Idle" and now > npc.NextGreet then
			npc.NextGreet = now + GREET_COOLDOWN
			start(npc, "Greet", now)
		end
	elseif distance > GREET_DISTANCE + 8 then
		npc.Near = false
	end

	local u = now - npc.Start
	if npc.Phase ~= "Idle" and u >= ACT_SECONDS then
		npc.Times -= 1
		if npc.Times > 0 then
			start(npc, npc.Phase, now, npc.Times) -- velká výplata trvá déle
		else
			start(npc, "Idle", now)
		end
		u = 0
	elseif npc.Phase == "Idle" and u >= npc.Act.Period then
		start(npc, "Idle", now)
		u = 0
	end
	for _, cue in ipairs(npc.Act.Sounds[npc.Phase]) do
		if npc.Last < cue[1] and u >= cue[1] then
			Sounds.At(cue[2], npc.Origin * v(0, 5, 2), cue[3])
		end
	end
	npc.Last = u

	local weight = npc.Phase == "Idle" and 0 or min(ease(u, 0, 0.3), 1 - ease(u, ACT_SECONDS - 0.25, ACT_SECONDS))
	local yaw = 0
	if npc.Phase == "Greet" and npc.Zone ~= "Volcano" and offset then
		yaw = math.clamp(math.atan2(offset.X, offset.Z), -0.45, 0.45)
	end
	npc.Yaw += (yaw - npc.Yaw) * (1 - math.exp(-dt * 5))
	if now > npc.NextBlink + BLINK_SECONDS then
		npc.NextBlink = now + 1.5 + math.random() * 4
	end
	local joints, body, extra = ZoneTraders.Solve(npc.Zone, now % 3600, u, npc.Phase, weight, npc.Yaw)
	Puppet.Apply(npc.Parts, npc.Origin, joints, body, { Blink = now > npc.NextBlink and npc.Zone ~= "Swamp", SkinColor = extra.Color, SkinHide = extra.Hide, Free = npc.Act.Free or ZoneTraders.Fixed })
end

-- Díly stánku se s tělem obchodníka nehýbou.
ZoneTraders.Fixed = { Scope = true, Globe = true, Smoke = true }
Acts.Volcano.Free.Smoke = true

-- Vrací false, když tahle postava není obchodník zóny.
function ZoneTraders.PayOut(info)
	local npc = info.Npc and npcs[info.Npc]
	if not npc then
		return false
	end
	local plan = Payout.Plan(info.Coins)
	start(npc, "Trade", os.clock(), max(1, math.floor(plan.Duration / ACT_SECONDS + 0.5)))
	Coins.Drop(plan, npc.Origin * CFrame.new(Traders.List[npc.Zone].Counter), v(0.6, 0.9, -1.6), info.By)
	return true
end

function ZoneTraders.Start()
	CollectionService:GetInstanceAddedSignal("ZoneTrader"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("ZoneTrader"):Connect(function(model)
		npcs[model] = nil
	end)
	for _, model in ipairs(CollectionService:GetTagged("ZoneTrader")) do
		add(model)
	end
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local camera = workspace.CurrentCamera.CFrame.Position
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		for model, npc in pairs(npcs) do
			if (npc.Origin.Position - camera).Magnitude < ACTIVE_DISTANCE then
				update(model, npc, now, dt, root)
			end
		end
	end)
end

return ZoneTraders
