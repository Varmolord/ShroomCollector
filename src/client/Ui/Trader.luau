-- Vzhled a animace šneka Shelbyho. Kde je a kam jde, určuje server (TraderService).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TraderGoods = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("TraderGoods"))
local Payout = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Payout"))
local Coins = require(script.Parent:WaitForChild("Coins"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Trader = {}

local ACTIVE_DISTANCE = 170
local BLINK_SECONDS = 0.14
local NAME_HEIGHT = 8.2
local NECK = Vector3.new(0, 1, 2)
local PACK = Vector3.new(0, 1.1, -0.9)

local v = Vector3.new
local trader = nil

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }

local function ease(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function envelope(t, duration, fade)
	return ease(t / fade) * ease((duration - t) / fade)
end

---------------------------------------------------------------- animace
-- Každá upravuje pózu: Head a Pack jsou natočení krku a batohu, Lift a Stretch se týkají celého těla.
local Actions = {}

-- Uvítání: natáhne se k hráči, nakloní hlavu a mrkne jedním okem.
Actions.Greet = {
	Duration = 2.4,
	Play = function(pose, t, weight)
		pose.Head *= CFrame.Angles(-0.12 * weight, 0, 0.2 * weight)
		pose.HeadLift = 0.25 * weight
		pose.WinkRight = t > 0.8 and t < 1.35
		if t > 1.5 then
			pose.Head *= CFrame.Angles(math.sin((t - 1.5) * 9) * 0.1 * weight, 0, 0)
		end
	end,
}

Actions.LookAround = {
	Duration = 4.5,
	Play = function(pose, t, weight)
		pose.Head *= CFrame.Angles(0, math.sin(t / 4.5 * math.pi * 2) * 0.7 * weight, 0)
	end,
}

-- Schová se do ulity a opatrně vykoukne.
Actions.Peek = {
	Duration = 3.4,
	Play = function(pose, t, weight)
		local hidden = ease(t / 0.35) * (1 - ease((t - 1.5) / 1.2))
		pose.HeadBack = 1.9 * hidden
		pose.HeadLift = -0.9 * hidden
		pose.Closed = hidden > 0.6
		pose.Pack *= CFrame.Angles(math.sin(t * 20) * 0.02 * hidden, 0, math.sin(t * 24) * 0.03 * hidden)
	end,
}

-- Natřese si batoh, aby mu líp seděl.
Actions.ShakePack = {
	Duration = 2,
	Play = function(pose, t, weight)
		pose.Pack *= CFrame.Angles(0, 0, math.sin(t * 15) * 0.1 * weight)
		pose.PackLift = math.abs(math.sin(t * 7.5)) * 0.25 * weight
		pose.Head *= CFrame.Angles(0.06 * weight, 0, math.sin(t * 15) * -0.05 * weight)
	end,
}

Actions.Yawn = {
	Duration = 3,
	Play = function(pose, t, weight)
		pose.Head *= CFrame.Angles(-0.35 * weight, 0, 0)
		pose.HeadLift = 0.35 * weight
		pose.Closed = t > 0.7 and t < 2.2
	end,
}

Trader.Actions = Actions
local IDLE = { "LookAround", "LookAround", "Peek", "Yawn" } -- třepání batohem řídí server, může při něm něco vypadnout

-- Obchod: otočí se k batohu, hrabe v něm, vysype peníze před sebe a spokojeně pokývne.
function Trader.Payment(plan)
	return {
		Duration = plan.Duration,
		Play = function(pose, t, weight)
			local nod = ease((t - (plan.Duration - 1.3)) / 0.3)
			local rummage = (1 - nod) * weight
			pose.Head *= CFrame.Angles(0.12 * rummage, 1.15 * rummage, math.sin(t * 11) * 0.06 * rummage)
			pose.Pack *= CFrame.Angles(-0.12 * rummage, 0, math.sin(t * 17) * 0.05 * rummage)
			pose.PackLift = math.abs(math.sin(t * 8)) * 0.12 * rummage
			pose.Head *= CFrame.Angles(math.sin((t - plan.Duration) * 9) * 0.14 * nod * weight, 0, 0)
			pose.Closed = nod > 0.5 and t < plan.Duration - 0.5
		end,
	}
end

function Trader.RestPose()
	return { Head = CFrame.new(), Pack = CFrame.new(), HeadLift = 0, HeadBack = 0, PackLift = 0, Lift = 0 }
end

-- Posun každého kloubu oproti klidové poloze.
function Trader.Joints(pose)
	local head = CFrame.new(0, pose.HeadLift, -pose.HeadBack) * CFrame.new(NECK) * pose.Head * CFrame.new(-NECK)
	return {
		Body = CFrame.new(),
		Head = head,
		LidL = head,
		LidR = head,
		Shell = CFrame.new(0, pose.PackLift, 0) * CFrame.new(PACK) * pose.Pack * CFrame.new(-PACK),
	}
end

---------------------------------------------------------------- model
local function build(body)
	local creatures = ReplicatedStorage:FindFirstChild("Creatures") or ReplicatedStorage:WaitForChild("Creatures", 10)
	local template = creatures and creatures:FindFirstChild("Trader")
	local model
	if template then
		model = template:Clone()
	else
		-- Dokud nejsou naimportované nové modely, chodí po mapě aspoň jednoduchý šnek.
		model = Instance.new("Model")
		for _, info in ipairs({
			{ v(3, 1, 8), v(0, 0.5, 0), Color3.fromRGB(195, 156, 104), "Body" },
			{ v(4, 5, 5), v(0, 3.5, -0.9), Color3.fromRGB(207, 90, 50), "Shell" },
			{ v(2, 2, 2), v(0, 3.4, 3.7), Color3.fromRGB(217, 185, 138), "Head" },
		}) do
			local part = Instance.new("Part")
			part.Size, part.CFrame, part.Color = info[1], CFrame.new(info[2]), info[3]
			part.Shape = info[4] == "Shell" and Enum.PartType.Ball or Enum.PartType.Block
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part:SetAttribute("Joint", info[4])
			part.Parent = model
		end
	end
	-- Hráč jím projde, aby ho chodící šnek nemohl odtlačit.
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = true, false, false, false, true
		end
	end
	model.Name = "Shelby"
	local parts = {}
	for _, item in ipairs(model:GetChildren()) do
		if item:IsA("BasePart") then
			table.insert(parts, { Part = item, Offset = item.CFrame, Size = item.Size, Joint = item:GetAttribute("Joint") or "Body" })
		end
	end
	model.Parent = workspace
	return parts, model
end

local function play(action)
	trader.Action, trader.ActionStart = action, os.clock()
end

-- Server zná jen vypočtenou výšku, tady se srovná podle skutečného terénu. Nad řekou platí výška mostu.
local function groundUnder(position)
	local hit = workspace:Raycast(position + v(0, 5, 0), v(0, -14, 0), groundParams)
	if not hit or position.Y - hit.Position.Y > 2 then
		return position.Y
	end
	return hit.Position.Y
end

local function update(dt)
	local body = trader.Body
	local goal = body.CFrame
	local camera = workspace.CurrentCamera.CFrame.Position
	if (goal.Position - camera).Magnitude > ACTIVE_DISTANCE then
		trader.CFrame = nil
		return
	end
	local now = os.clock()
	-- Server posílá polohu desetkrát za sekundu, tady se vyhladí. Otáčí se pomalu, je to šnek.
	local current = trader.CFrame or goal
	local position = current.Position:Lerp(goal.Position, 1 - math.exp(-dt * 6))
	position = v(position.X, current.Position.Y + (groundUnder(v(position.X, goal.Position.Y, position.Z)) - current.Position.Y) * (1 - math.exp(-dt * 8)), position.Z)
	local rotation = current.Rotation:Lerp(goal.Rotation, 1 - math.exp(-dt * 3))
	trader.CFrame = CFrame.new(position) * rotation
	trader.Pin.WorldPosition = position + v(0, NAME_HEIGHT, 0)

	local moving, greeting = body:GetAttribute("Moving"), body:GetAttribute("Greeting")
	if greeting and not trader.Greeting and not trader.Action then
		play(Actions.Greet)
		Sounds.At("ShelbyHello", trader.CFrame.Position)
	end
	trader.Greeting = greeting
	if not trader.Action and now > trader.NextIdle then
		play(Actions[moving and "LookAround" or IDLE[math.random(#IDLE)]])
	end

	local pose = Trader.RestPose()
	trader.Walk += ((moving and 1 or 0) - trader.Walk) * (1 - math.exp(-dt * 4))
	local wave = math.sin(now * 4.2)
	pose.Head = CFrame.Angles(wave * 0.05 * trader.Walk, 0, math.sin(now * 1.3) * 0.03)
	pose.HeadLift = math.sin(now * 1.8) * 0.06
	pose.Pack = CFrame.Angles(math.cos(now * 4.2) * 0.025 * trader.Walk, 0, math.sin(now * 2.1) * 0.035 * trader.Walk)
	if trader.Action then
		local t = now - trader.ActionStart
		if t >= trader.Action.Duration then
			trader.Action = nil
			trader.NextIdle = now + 3 + math.random() * 5
		else
			trader.Action.Play(pose, t, envelope(t, trader.Action.Duration, 0.4))
		end
	end

	-- Hlavou sleduje hráče, který u něj stojí.
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local look = 0
	if root and (root.Position - position).Magnitude < 20 then
		local offset = trader.CFrame:PointToObjectSpace(root.Position)
		look = math.clamp(math.atan2(offset.X, offset.Z), -0.9, 0.9)
	end
	trader.Look += (look - trader.Look) * (1 - math.exp(-dt * 4))
	pose.Head = CFrame.Angles(0, trader.Look, 0) * pose.Head

	if now > trader.NextBlink + BLINK_SECONDS then
		trader.NextBlink = now + 1.5 + math.random() * 4
	end
	local closed = pose.Closed or now > trader.NextBlink
	local joints = Trader.Joints(pose)
	-- Noha se při lezení vlní: natahuje se a smršťuje.
	local stretch = 1 + wave * 0.05 * trader.Walk
	for _, info in ipairs(trader.Parts) do
		if info.Joint == "Body" then
			info.Part.Size = v(info.Size.X / math.sqrt(stretch), info.Size.Y, info.Size.Z * stretch)
		elseif info.Joint == "LidL" then
			info.Part.Transparency = closed and 0 or 1
		elseif info.Joint == "LidR" then
			info.Part.Transparency = (closed or pose.WinkRight) and 0 or 1
		end
		info.Part.CFrame = trader.CFrame * (joints[info.Joint] or joints.Body) * info.Offset
	end
end

function Trader.PayOut(info)
	if not trader or not trader.CFrame then
		return
	end
	local plan = Payout.Plan(info.Coins)
	play(Trader.Payment(plan))
	-- Peníze padají z batohu na zem před šneka.
	local base = trader.CFrame * CFrame.new(0, 0, 6)
	base = CFrame.new(0, groundUnder(base.Position) - base.Position.Y + 0.05, 0) * base
	Coins.Drop(plan, base, v(1.8, 4, -6), info.By)
end

-- Poděkování za nákup: mrkne a pokývne.
function Trader.Thank()
	if trader then
		play(Actions.Greet)
		Sounds.At("ShelbyHello", trader.CFrame.Position)
	end
end

function Trader.Start()
	local function add(body)
		local parts, model = build(body)
		-- Jmenovka visí na připínáčku nad batohem, který se hýbe plynule s modelem.
		local pin = Instance.new("Attachment")
		pin.Name = "ShelbyPin"
		pin.Parent = workspace.Terrain
		pin.WorldPosition = body.Position + v(0, NAME_HEIGHT, 0)
		Plates.Person(pin, { Name = "Shelby", Role = "Fruit and nut trader", Icon = "IconBerries", Set = "Teal", Clock = function()
			return "New goods in " .. TraderGoods.Clock(os.time())
		end })
		body:GetAttributeChangedSignal("Shake"):Connect(function()
			if trader and trader.CFrame then
				Sounds.At("TreeShake", trader.CFrame.Position + v(0, 3, 0), 1.3, 0.6)
				play(Actions.ShakePack)
			end
		end)
		trader = {
			Body = body,
			Parts = parts,
			Model = model,
			Pin = pin,
			Walk = 0,
			Look = 0,
			NextIdle = os.clock() + 4,
			NextBlink = os.clock() + 2,
		}
	end
	CollectionService:GetInstanceAddedSignal("Trader"):Connect(add)
	for _, body in ipairs(CollectionService:GetTagged("Trader")) do
		task.spawn(add, body)
	end
	RunService.RenderStepped:Connect(function(dt)
		if trader and trader.Body.Parent then
			update(dt)
		end
	end)
end

return Trader
