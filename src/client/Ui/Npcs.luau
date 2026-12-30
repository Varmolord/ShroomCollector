-- Animace postav: dýchání, mrkání, hraní s mincí, drbání, mávání a vyplácení (mince a pytle kreslí Coins).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NpcRigs = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NpcRigs"))
local Payout = require(ReplicatedStorage.Modules:WaitForChild("Payout"))
local Coins = require(script.Parent:WaitForChild("Coins"))
local Porcini = require(script.Parent:WaitForChild("Porcini"))
local Puppet = require(script.Parent:WaitForChild("Puppet"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local ZoneTraders = require(script.Parent:WaitForChild("ZoneTraders"))

local Npcs = {}

local ACTIVE_DISTANCE = 110 -- dál od kamery postavy stojí
local GREET_DISTANCE = 20
local GREET_COOLDOWN = 25
local BLINK_SECONDS = 0.16

local v = Vector3.new
local npcs = {}

local function ease(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Plynulý náběh na začátku a návrat na konci animace.
local function envelope(t, duration, fade)
	return ease(t / fade) * ease((duration - t) / fade)
end

---------------------------------------------------------------- jednotlivé animace
-- Každá dostane pózu (cíle rukou, naklonění klobouku a těla), čas a délku a pózu upraví.
local Actions = {}

Actions.CoinFlip = {
	Duration = 3.6,
	Play = function(pose, t)
		-- Tři hody za sebou, před každým ruka lehce klesne.
		local cycle = (t % 1.2) / 1.2
		local flight = math.clamp((cycle - 0.2) / 0.65, 0, 1)
		local dip = math.sin(math.clamp(cycle / 0.2, 0, 1) * math.pi) * 0.3
		pose.R += v(0, -dip, 0)
		pose.ItemOffset = v(0, 4 * flight * (1 - flight) * 2.3, 0)
		pose.ItemSpin = flight * math.pi * 6
		pose.Hat = CFrame.Angles(-math.sin(flight * math.pi) * 0.07, 0, 0)
	end,
}

Actions.CoinRoll = {
	Duration = 4,
	Play = function(pose, t, rig, weight)
		-- Prohlíží si minci zblízka a otáčí ji v prstech.
		pose.R = pose.R:Lerp(v(1.5, 4.1, 2.9), weight)
		pose.ItemSpin = t * 3.2 * weight
		pose.Body = CFrame.Angles(0.05 * weight, 0.12 * weight, 0)
	end,
}

Actions.Scratch = {
	Duration = 3.2,
	Play = function(pose, t, rig, weight)
		-- Drbe se pod kloboukem a klobouk se přitom viklá.
		local rub = math.sin(t * 17) * 0.17
		pose.L = pose.L:Lerp(v(-2.05, 4.75 + rub, 1.35), weight)
		pose.Hat = CFrame.Angles(0.03 * weight, 0, (0.1 + rub * 0.25) * weight)
		pose.Body = CFrame.Angles(0, 0.08 * weight, 0.03 * weight)
	end,
}

Actions.Glasses = {
	Duration = 2.2,
	Play = function(pose, t, rig, weight)
		local push = math.sin(math.clamp((t - 0.7) / 0.5, 0, 1) * math.pi) * 0.16
		pose.L = pose.L:Lerp(v(-0.85, 3.9 + push, 2.15), weight)
		pose.Body = CFrame.Angles(-0.04 * weight, 0, 0)
	end,
}

Actions.Beard = {
	Duration = 3.4,
	Play = function(pose, t, rig, weight)
		-- Zamyšleně si hladí knír.
		pose.L = pose.L:Lerp(v(-0.75 + math.sin(t * 4) * 0.35, 2.75 - math.abs(math.sin(t * 4)) * 0.25, 2.5), weight)
		pose.Body = CFrame.Angles(0.05 * weight, -0.1 * weight, 0)
	end,
}

Actions.LookAround = {
	Duration = 4,
	Play = function(pose, t, rig, weight)
		pose.Body = CFrame.Angles(0, math.sin(t / 4 * math.pi * 2) * 0.3 * weight, 0)
	end,
}

Actions.Wave = {
	Duration = 2.4,
	Play = function(pose, t, rig, weight)
		pose.L = pose.L:Lerp(v(-3 + math.sin(t * 11) * 0.5, 4.9, 1.5), weight)
		pose.Body = CFrame.Angles(0, 0, -0.05 * weight)
		pose.Hat = CFrame.Angles(0, 0, -0.06 * weight)
	end,
}

Actions.PayOut = {
	Duration = 2.6,
	Play = function(pose, t, rig, weight)
		-- Sáhne na pult, vysází mince a spokojeně pokývne.
		pose.R = pose.R:Lerp(v(1.2 - math.min(t, 1.4) * 0.9, 2.45 + math.abs(math.sin(t * 9)) * 0.25, 2.95), weight)
		pose.L = pose.L:Lerp(v(-1.4, 2.5, 2.8), weight)
		pose.HideItem = weight > 0.3
		local nod = math.sin(math.clamp((t - 1.5) / 0.7, 0, 1) * math.pi * 2)
		pose.Body = CFrame.Angles((0.1 + nod * 0.05) * weight, 0, 0)
	end,
}

Actions.GiveScroll = {
	Duration = 2.4,
	Play = function(pose, t, rig, weight)
		pose.R = pose.R:Lerp(v(1.6, 3.1, 3.3), weight)
		pose.Body = CFrame.Angles(0.1 * weight, 0, 0)
	end,
}

Actions.Cheer = {
	Duration = 2.2,
	Play = function(pose, t, rig, weight)
		local bounce = math.abs(math.sin(t * 7))
		pose.L = pose.L:Lerp(v(-2.7, 5 + bounce * 0.3, 1.2), weight)
		pose.R = pose.R:Lerp(v(2.7, 5 + bounce * 0.3, 1.2), weight)
		pose.Lift = bounce * 0.35 * weight
	end,
}

Npcs.Actions = Actions

local IDLE = {
	Merchant = { "CoinFlip", "CoinFlip", "CoinRoll", "Scratch", "Glasses", "LookAround" },
	QuestMaster = { "Scratch", "Beard", "Beard", "LookAround" },
}

---------------------------------------------------------------- přehrávání
local function play(npc, name)
	npc.Action, npc.ActionStart = Actions[name], os.clock()
end

local function add(model)
	local rig = NpcRigs[model.Name]
	local origin = model:GetAttribute("Origin")
	if not rig or not origin or npcs[model] then
		return
	end
	-- Mr. Porcini má na pultu houby a kuchyň, se kterými pracuje.
	local bench = model.Name == "Merchant" and model.Parent and model.Parent:FindFirstChild("Bench")
	local stand = origin * CFrame.new(-Porcini.Origin)
	npcs[model] = {
		Bench = bench,
		BenchParts = {},
		Stand = stand,
		Work = bench and Porcini.new(function(name, point)
			Sounds.At(name, stand * point, Sounds.Vary(0.1))
		end),
		Rig = rig,
		Origin = origin,
		Scale = model:GetAttribute("Scale") or 1,
		Idle = IDLE[model.Name],
		Parts = {},
		Seed = math.random() * 10,
		NextIdle = os.clock() + 1 + math.random() * 4,
		NextBlink = os.clock() + math.random() * 4,
		NextGreet = 0,
		Near = false,
	}
end

-- Díly se kvůli streamování světa mohou objevit později, proto se hledají průběžně.
local function collectParts(model, npc)
	for _, item in ipairs(model:GetChildren()) do
		if item:IsA("BasePart") and not npc.Parts[item] then
			npc.Parts[item] = {
				Joint = item:GetAttribute("Joint") or "Body",
				Offset = npc.Origin:ToObjectSpace(item.CFrame),
				Size = item.Size,
			}
		end
	end
end

local function scaled(cframe, scale)
	return CFrame.new(cframe.Position * scale) * cframe.Rotation
end

function Npcs.RestPose(rig)
	return {
		R = rig.R.Hand,
		L = rig.L.Hand,
		Hat = CFrame.new(),
		Body = CFrame.new(),
		ItemOffset = v(0, 0, 0),
		ItemSpin = 0,
		Lift = 0,
	}
end

-- Posun každého kloubu oproti klidové poloze.
function Npcs.Joints(rig, pose, body, hatSway)
	local armR, foreR, handR = NpcRigs.SolveArm(rig.R, pose.R)
	local armL, foreL = NpcRigs.SolveArm(rig.L, pose.L)
	local itemCenter = rig.Item + (handR - rig.R.Hand) + pose.ItemOffset
	return {
		Body = body,
		ArmR = body * armR,
		ForeR = body * foreR,
		ArmL = body * armL,
		ForeL = body * foreL,
		Hat = body * CFrame.new(rig.Hat) * hatSway * pose.Hat * CFrame.new(-rig.Hat),
		Item = body * CFrame.new(itemCenter) * CFrame.Angles(pose.ItemSpin, 0, 0) * CFrame.new(-rig.Item),
	}
end

local function update(model, npc, now, dt, distanceToPlayer)
	local rig = npc.Rig
	if distanceToPlayer < GREET_DISTANCE and not npc.Near then
		npc.Near = true
		if now > npc.NextGreet and not npc.Action and not (npc.Work and npc.Work.Busy) then
			npc.NextGreet = now + GREET_COOLDOWN
			play(npc, "Wave")
			Sounds.At(model.Name == "Merchant" and "PorciniHello" or "BarkleyHello", npc.Origin.Position + v(0, 4, 0))
		end
	elseif distanceToPlayer > GREET_DISTANCE + 8 then
		npc.Near = false
	end
	if npc.Work and npc.Work.Busy then
		npc.NextIdle = now + 2
	elseif not npc.Action and now > npc.NextIdle then
		play(npc, npc.Idle[math.random(#npc.Idle)])
	end

	local breath = math.sin(now * 1.9 + npc.Seed)
	local pose = Npcs.RestPose(rig)
	pose.R += v(0, breath * 0.05, 0)
	if npc.Action then
		local t = now - npc.ActionStart
		if t >= npc.Action.Duration then
			npc.Action = nil
			npc.NextIdle = now + 2 + math.random() * 5
		else
			npc.Action.Play(pose, t, rig, envelope(t, npc.Action.Duration, 0.45))
		end
	end

	-- Tělo dýchá a naklání se od paty, ruce, klobouk i oči jedou s ním.
	local body = CFrame.new(0, breath * 0.04 + pose.Lift, 0) * CFrame.Angles(0, 0, math.sin(now * 0.8 + npc.Seed) * 0.012) * pose.Body
	if npc.Work then
		-- Během obsluhy zákazníka práce počká.
		npc.Work:Update(dt, npc.Paying and npc.Action ~= nil)
		if not npc.Action then
			npc.Paying = false
		end
		body = npc.Work:Body() * body
		pose.R, pose.L = npc.Work:HandTarget("R", pose.R, body), npc.Work:HandTarget("L", pose.L, body)
		pose.HideItem = pose.HideItem or npc.Work.Busy
	end
	local hatSway = CFrame.Angles(breath * 0.012, 0, math.sin(now * 1.1 + npc.Seed) * 0.015)
	local joints = Npcs.Joints(rig, pose, body, hatSway)

	if npc.Work then
		local hands = {}
		for _, side in ipairs({ "R", "L" }) do
			local _, _, hand = NpcRigs.SolveArm(rig[side], pose[side])
			hands[side] = body * hand + Porcini.Origin
		end
		Puppet.Collect(npc.Bench, npc.Stand, npc.BenchParts)
		Puppet.Apply(npc.BenchParts, npc.Stand, npc.Work:Joints(hands), nil, {})
	end

	if now > npc.NextBlink + BLINK_SECONDS then
		npc.NextBlink = now + 1.5 + math.random() * 4
	end
	local blink = now > npc.NextBlink
	for item, info in pairs(npc.Parts) do
		if item.Parent then
			item.CFrame = npc.Origin * scaled(joints[info.Joint] or body, npc.Scale) * info.Offset
			if info.Joint == "Eyes" then
				item.Size = blink and v(info.Size.X, info.Size.Y * 0.12, info.Size.Z) or info.Size
			elseif info.Joint == "Item" then
				item.LocalTransparencyModifier = pose.HideItem and 1 or 0
			end
		else
			npc.Parts[item] = nil
		end
	end
end

---------------------------------------------------------------- výplata
-- Pytle zvedá zpod pultu oběma rukama, mince potom vysází jednou.
function Npcs.Payment(plan)
	local payOut = Actions.PayOut.Play
	return {
		Duration = plan.Duration,
		Play = function(pose, t, rig, weight)
			local bagTime = t - Payout.FirstDrop + Payout.BagStep / 2
			if plan.Bags > 0 and bagTime < plan.Bags * Payout.BagStep then
				local cycle = math.clamp(bagTime % Payout.BagStep / Payout.BagStep, 0, 1)
				local lift = bagTime < 0 and 0 or math.sin(cycle * math.pi)
				local y, z = 2.1 + lift * 1.5, 2 + lift * 1.1
				pose.R = pose.R:Lerp(v(1.1, y, z), weight)
				pose.L = pose.L:Lerp(v(-1.1, y, z), weight)
				pose.HideItem = weight > 0.3
				pose.Body = CFrame.Angles((0.16 - lift * 0.2) * weight, 0, 0)
				pose.Hat = CFrame.Angles(-lift * 0.08 * weight, 0, 0)
				return
			end
			payOut(pose, math.max(0, t - plan.CoinsFrom + 0.3), rig, weight)
		end,
	}
end

function Npcs.PayOut(info)
	if ZoneTraders.PayOut(info) then
		return
	end
	local npc = info.Npc and npcs[info.Npc]
	if not npc then
		return
	end
	if npc.Work then
		npc.Work:Interrupt()
		npc.Paying = true
	end
	local plan = Payout.Plan(info.Coins)
	npc.Action, npc.ActionStart = Npcs.Payment(plan), os.clock()
	Coins.Drop(plan, npc.Origin * CFrame.new(0, 1.62, 3.45), v(0.6, 0.9, -1.6), info.By)
end

local QUEST_ACTIONS = { offer = "GiveScroll", claim = "Cheer", progress = "Beard" }

function Npcs.PlayQuest(mode)
	for model, npc in pairs(npcs) do
		if model.Name == "QuestMaster" and QUEST_ACTIONS[mode] then
			play(npc, QUEST_ACTIONS[mode])
		end
	end
end

function Npcs.Start()
	CollectionService:GetInstanceAddedSignal("Npc"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Npc"):Connect(function(model)
		npcs[model] = nil
	end)
	for _, model in ipairs(CollectionService:GetTagged("Npc")) do
		add(model)
	end

	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local camera = workspace.CurrentCamera.CFrame.Position
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		for model, npc in pairs(npcs) do
			if (npc.Origin.Position - camera).Magnitude < ACTIVE_DISTANCE then
				collectParts(model, npc)
				update(model, npc, now, dt, root and (root.Position - npc.Origin.Position).Magnitude or math.huge)
			end
		end
	end)
end

return Npcs
