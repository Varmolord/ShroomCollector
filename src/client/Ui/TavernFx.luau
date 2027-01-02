-- Hospoda u hráče: Barnaby (chodí, čepuje, spí a honí zloděje), korbely na stolech, přiťuknutí, panel hosta a měřič hluku.
-- Stav posílá server jako atributy složky TavernState, cesty a časy jsou v Modules/Tavern.
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local DayCycle = require(Modules:WaitForChild("DayCycle"))
local Homes = require(Modules:WaitForChild("Homes"))
local Interiors = require(Modules:WaitForChild("Interiors"))
local Tavern = require(Modules:WaitForChild("Tavern"))
local Actor = require(script.Parent:WaitForChild("Actor"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Puppet = require(script.Parent:WaitForChild("Puppet"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local TavernFx = {}

local New = Theme.New
local v, ease, about, rgb = Vector3.new, Puppet.Ease, Puppet.About, Color3.fromRGB
local sin, abs, pi = math.sin, math.abs, math.pi
local BONES = {
	R = { Shoulder = v(1.75, 4.3, 0.2), Elbow = v(2.7, 3.3, 0.8), Hand = v(2.3, 3.4, 2.1), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.75, 4.3, 0.2), Elbow = v(-2.6, 3.2, 0.8), Hand = v(-2.1, 3.3, 2.1), Pole = v(-0.8, -1, 0.1) },
}
local NECK = v(0, 5, 0.1)
local SIP, CLINK, SLIDE = 1.5, 2.1, 0.85

---------------------------------------------------------------- Barnabyho postoje
-- mood a since (vteřiny od začátku), t = čas, walking = jde, noise = hluk 0 až 100. Vrací klouby, polohu těla a podnos (nebo nil).
function TavernFx.Pose(actor, mood, since, t, walking, noise)
	local J, body, tray = {}, CFrame.new(), nil
	local nod, look, tilt = 0, sin(t * 0.6) * 0.2, sin(t * 0.9) * 0.04
	local step = walking and sin(t * 8) or 0
	if mood == "Sleep" then
		-- Leží na zádech, břicho se zvedá. Když je hluk, převaluje se.
		local restless = noise > Tavern.Stirs and 1 or 0
		local breath = sin(t * 1.5)
		body = CFrame.new(0, 4.2, 3.4) * CFrame.Angles(-pi / 2, restless * sin(t * 5) * 0.16, 0)
		actor:Arm(J, "R", v(1.1, 3.1 + breath * 0.1, 2.3))
		actor:Arm(J, "L", v(-1.1, 3.1 + breath * 0.1, 2.3))
		J.Head = about(NECK, 0.1 + breath * 0.04, restless * sin(t * 4) * 0.35, 0.12)
		return J, body, nil, 1 + breath * 0.012
	elseif mood == "Wake" then
		local up = ease(since, 0.25, 0.8)
		body = CFrame.new(0, 4.2 - up * 1.4, 3.4 - up * 2) * CFrame.Angles(-pi / 2 * (1 - up), 0, 0)
		actor:Arm(J, "R", v(1.8, 3.2, 1.9):Lerp(v(2.3, 6.3, 0.9), up))
		actor:Arm(J, "L", v(-1.8, 3.2, 1.9):Lerp(v(-2.3, 6.3, 0.9), up))
		J.Head = about(NECK, -0.1, sin(t * 7) * 0.4 * up, 0)
		return J, body, nil, 1
	elseif mood == "Chase" then
		local run = sin(t * 15)
		body = CFrame.new(0, abs(run) * 0.35, 0) * CFrame.Angles(0.2, 0, run * 0.1)
		actor:Arm(J, "R", v(1.5, 4.9 + run * 0.4, 2.3))
		actor:Arm(J, "L", v(-1.5, 4.9 - run * 0.4, 2.3))
		J.Head = about(NECK, -0.15, 0, run * 0.08)
		return J, body, nil, 1
	elseif mood == "Catch" then
		local shake = sin(since * 16) * 0.1 * (1 - ease(since, 0.9, 1.4))
		actor:Arm(J, "R", v(0.9, 4.4 + shake * 3, 2.7))
		actor:Arm(J, "L", v(-0.9, 4.4 + shake * 3, 2.7))
		J.Head = about(NECK, 0.15, 0, shake)
		return J, CFrame.Angles(0.08, 0, shake), nil, 1
	elseif mood == "Pour" then
		-- Drží korbel pod pípou a druhou packou otáčí kohoutkem.
		local fill = ease(since, 0.4, 2.8)
		actor:Arm(J, "R", v(0.6, 3.9 + sin(t * 3) * 0.06, 2.5))
		local hand = actor:Arm(J, "L", v(-0.7, 2.9, 2.5))
		nod, look = 0.3, 0
		tray = { Mug = CFrame.new(hand + v(0.2, -0.3, 0.55)), Fill = fill }
	elseif mood == "Carry" or mood == "Give" then
		local give = mood == "Give" and ease(since, 0.05, 0.4) * (1 - ease(since, 0.8, 1.3)) or 0
		local hand = actor:Arm(J, "R", v(1.9, 4.9 + abs(step) * 0.08, 1.7):Lerp(v(0.9, 3.5, 2.6), give))
		actor:Arm(J, "L", v(-1.9, 2.8 + step * 0.3, 1.4 - step * 0.4):Lerp(v(-0.5, 3.4, 2.7), give))
		tray = { Tray = CFrame.new(hand + v(0, 0.55, 0.1)) * CFrame.Angles(0, 0, step * 0.05), Full = mood == "Carry" }
		nod = give * 0.25
	elseif walking then
		actor:Arm(J, "R", v(1.9, 2.8 - step * 0.3, 1.4 + step * 0.4))
		actor:Arm(J, "L", v(-1.9, 2.8 + step * 0.3, 1.4 - step * 0.4))
	else
		-- Za pultem leští desku velkými kruhy.
		local rub = t * 2.2
		actor:Arm(J, "R", v(1.1 + math.cos(rub) * 0.7, 3.5, 2.2 + sin(rub) * 0.35))
		actor:Arm(J, "L", v(-1.6, 3.4, 2.1))
		nod, look = 0.12, math.cos(rub) * 0.12
	end
	J.Head = about(NECK, nod, look, tilt)
	return J, CFrame.new(0, abs(step) * 0.16, 0) * CFrame.Angles(0, 0, step * 0.05), tray, 1
end

-- Kam se dívá, když stojí.
function TavernFx.Facing(mood, at, yaw)
	if mood == "Idle" or mood == "Sleep" or mood == "Wake" then
		return 0
	elseif mood == "Pour" then
		return math.atan2(0 - at.X, -15.6 - at.Z)
	elseif mood == "Give" then
		local best, far = nil, math.huge
		for _, info in ipairs(Tavern.Tables) do
			local gap = (info.Serve - at).Magnitude
			if gap < far then
				best, far = info, gap
			end
		end
		return math.atan2(best.X - at.X, best.Z - at.Z)
	end
	return yaw
end

---------------------------------------------------------------- korbely
-- Poloha korbelu místa index v prostoru místnosti. move = { Kind, At (čas začátku), Other }.
function TavernFx.Mug(index, move, now, headOf)
	local seat = Tavern.Seats[index]
	local rest = CFrame.new(seat.Mug) * CFrame.Angles(0, seat.Yaw + 0.7, 0)
	if not move then
		return rest
	end
	local t = now - move.At
	if move.Kind == "Slide" then
		-- Barnaby ho pošle po stole až k hostovi.
		local info = Tavern.Tables[seat.Table]
		local u = 1 - (1 - math.clamp(t / SLIDE, 0, 1)) ^ 3
		local from = info.Round and v(info.X, seat.Mug.Y, info.Z - 2) or v(info.X - 4.6, seat.Mug.Y, info.Z + math.sign(seat.Mug.Z - info.Z) * 0.6)
		return CFrame.new(from:Lerp(seat.Mug, u)) * CFrame.Angles(0, seat.Yaw + 0.7 + (1 - u) * 5, 0)
	end
	local toward = CFrame.Angles(0, seat.Yaw, 0)
	local mouth = headOf(index) or seat.At + v(0, 3.4, 0) + toward * v(0, 0, 0.9)
	if move.Kind == "Sip" then
		local up = ease(t, 0, 0.35) * (1 - ease(t, SIP - 0.4, SIP))
		local tip = ease(t, 0.35, 0.6) * (1 - ease(t, 0.95, 1.1))
		local at = seat.Mug:Lerp(mouth + toward * v(0, -0.75 + tip * 0.2, 0.95), up)
		return CFrame.new(at) * toward * CFrame.Angles(-tip * 1.15, 0, 0) * CFrame.Angles(0, 0.7 * (1 - up) + pi / 2 * up, 0)
	end
	-- Přiťuknutí: oba korbely se sejdou uprostřed, cvaknou o sebe a odskočí, pak si oba lokou.
	local other = Tavern.Seats[move.Other]
	local middle = (seat.Mug + other.Mug) / 2 + v(0, 2, 0)
	local way = seat.Mug - other.Mug
	way = way.Magnitude > 0.1 and way.Unit or v(0, 0, 1)
	local lift = ease(t, 0, 0.45) * (1 - ease(t, CLINK - 0.5, CLINK))
	local apart = 0.58 + 1.1 * (1 - ease(t, 0.45, 0.62)) + 0.45 * ease(t, 0.64, 0.9)
	local at = seat.Mug:Lerp(middle + way * apart, lift)
	local lean = ease(t, 0.45, 0.62) * (1 - ease(t, 0.66, 0.95)) * 0.42
	local axis = v(0, 1, 0):Cross(-way)
	return CFrame.new(at) * CFrame.fromAxisAngle(axis.Unit, lean) * CFrame.Angles(0, seat.Yaw + 0.7, 0)
end

function TavernFx.Create(gui, action)
	local self = {}
	local player = Players.LocalPlayer
	local origin = Interiors.Origin(Tavern.Room)
	local folder = New("Folder", { Name = "TavernFx", Parent = workspace })
	local state, bear, tray, pour = nil, nil, nil, nil
	local mugs = {} -- [místo] = { Actor, Drink, Move }
	local shown = { Yaw = 0 }
	local foam = {}

	local function headOf(index)
		for _, other in ipairs(Players:GetPlayers()) do
			if other:GetAttribute("TavernSeat") == index then
				local head = other.Character and other.Character:FindFirstChild("Head")
				return head and head.Position - origin
			end
		end
		return nil
	end

	-- Bublina nad Barnabym: "z" když spí, vykřičník, když ho něco vzbudí.
	local bubble = New("Part", { Name = "Bubble", Size = v(0.2, 0.2, 0.2), Transparency = 1, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Parent = folder })
	local board = New("BillboardGui", { Name = "Gui", Size = UDim2.fromScale(4, 2), AlwaysOnTop = false, MaxDistance = 90, Parent = bubble })
	local words = Theme.Heading({ Name = "Text", Text = "", TextSize = 40, TextColor3 = Theme.White, Outline = 4, Center = true, Size = UDim2.fromScale(1, 1), Parent = board })
	words.TextScaled = true

	local function splash(at)
		for index = 1, 12 do
			local angle = index / 12 * pi * 2
			local part = New("Part", { Name = "Foam", Shape = Enum.PartType.Ball, Size = v(0.22, 0.22, 0.22), Color = index % 3 == 0 and rgb(229, 160, 44) or rgb(255, 248, 228), Material = Enum.Material.SmoothPlastic, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Position = at, Parent = folder })
			table.insert(foam, { Part = part, From = at, Way = v(math.cos(angle) * 2.4, 4 + index % 4, sin(angle) * 2.4), Start = os.clock() })
		end
	end

	---------------------------------------------------------------- panel hosta
	local panel = Theme.Brassed({ Name = "TavernPanel", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(480, 148), Visible = false, Parent = gui }, 14)
	Theme.Heading({ Name = "Title", Text = "The Sleepy Snail", TextSize = 20, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 26), Parent = panel })
	local hint = Theme.Label({ Name = "Hint", Text = "", TextSize = 15, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(200, 8), Size = UDim2.new(1, -216, 0, 26), Parent = panel })
	local menu = New("Frame", { Name = "Menu", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 40), Size = UDim2.new(1, -24, 0, 96), Parent = panel }, { Theme.List("Horizontal", 9, "Center", "Center") })
	for index, drink in ipairs(Tavern.Drinks) do
		local button = New("TextButton", { Name = drink.Id, LayoutOrder = index, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(146, 94), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = menu }, { Theme.Corner(10, true), Theme.Stroke(Theme.Edge, 2, true), New("UIScale", { Name = "Scale" }) })
		Icons.Model(drink.Model, { Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(46, 46), Parent = button })
		Theme.Label({ Name = "Name", Text = drink.Name, TextSize = 16, TextColor3 = Theme.White, Position = UDim2.fromOffset(52, 6), Size = UDim2.new(1, -56, 0, 22), Parent = button })
		Icons.Model("Coin", { Position = UDim2.fromOffset(52, 30), Size = UDim2.fromOffset(18, 18), Parent = button })
		Theme.Label({ Name = "Cost", Text = tostring(drink.Cost), TextSize = 16, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(74, 29), Size = UDim2.new(1, -78, 0, 20), Parent = button })
		Theme.Text({ Name = "Text", Text = drink.Text, TextSize = 13, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(6, 54), Size = UDim2.new(1, -12, 0, 36), Parent = button })
		button.Activated:Connect(function()
			action("tavernOrder", drink.Id)
		end)
	end
	local acts = New("Frame", { Name = "Acts", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 52), Size = UDim2.new(1, -24, 0, 70), Visible = false, Parent = panel }, { Theme.List("Horizontal", 12, "Center", "Center") })
	local function act(name, text, color, what)
		local button = New("TextButton", { Name = name, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(200, 54), BackgroundColor3 = color, BorderSizePixel = 0, Parent = acts }, { Theme.Corner(10, true), Theme.Stroke(Theme.Edge, 2, true), New("UIScale", { Name = "Scale" }) })
		Theme.Label({ Name = "Name", Text = text, TextSize = 20, TextColor3 = Theme.White, Outline = 2, Center = true, Size = UDim2.fromScale(1, 1), Parent = button })
		button.Activated:Connect(function()
			action(what)
		end)
		return button
	end
	act("Sip", "Take a sip", rgb(132, 92, 40), "tavernSip")
	act("Clink", "Clink mugs", rgb(47, 106, 98), "tavernClink")

	---------------------------------------------------------------- hluk
	local meter = Theme.Brassed({ Name = "TavernNoise", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.fromOffset(330, 92), Visible = false, Parent = gui }, 14)
	local told = Theme.Label({ Name = "Text", Text = "Barnaby is asleep upstairs", TextSize = 17, TextColor3 = Theme.White, Center = true, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 22), Parent = meter })
	local bar = New("Frame", { Name = "Bar", Position = UDim2.fromOffset(18, 36), Size = UDim2.new(1, -36, 0, 12), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = meter }, { Theme.Corner(6, true) })
	local fill = New("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Teal, BorderSizePixel = 0, Parent = bar }, { Theme.Corner(6, true) })
	local sneak = New("TextButton", { Name = "Sneak", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(190, 28), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = meter }, { Theme.Corner(8, true), Theme.Stroke(Theme.Edge, 2, true) })
	local sneakText = Theme.Label({ Name = "Name", Text = "Ctrl  Sneak", TextSize = 16, TextColor3 = Theme.White, Center = true, Size = UDim2.fromScale(1, 1), Parent = sneak })
	local function setSneak(on)
		if (player:GetAttribute("Sneak") == true) ~= on then
			player:SetAttribute("Sneak", on or nil)
			sneak.BackgroundColor3 = on and rgb(47, 106, 98) or Theme.PanelDark
			sneakText.Text = on and "Sneaking" or "Ctrl  Sneak"
		end
	end
	sneak.Activated:Connect(function()
		setSneak(player:GetAttribute("Sneak") ~= true)
	end)
	local bound = false
	local function bind(on)
		if bound == on then
			return
		end
		bound = on
		if on then
			ContextActionService:BindAction("TavernSneak", function(_, input)
				if input == Enum.UserInputState.Begin then
					setSneak(true)
				elseif input == Enum.UserInputState.End then
					setSneak(false)
				end
				return Enum.ContextActionResult.Pass
			end, false, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB)
		else
			ContextActionService:UnbindAction("TavernSneak")
			setSneak(false)
		end
	end

	-- Panel a měřič podle toho, jestli hráč sedí nebo se plíží.
	function self.Refresh()
		local index = player:GetAttribute("TavernSeat")
		local seat = index and state and state:GetAttribute("Seat" .. index) or ""
		local id, rest = seat:match("^(%w+),(%w+)$")
		panel.Visible = index ~= nil
		if index then
			menu.Visible, acts.Visible = id == nil, id ~= nil and id ~= "Wait"
			hint.Text = id == "Wait" and "Barnaby is on his way with your " .. Tavern.Drink(rest).Name:lower() or id and rest .. " sips left" or "Jump to stand up"
		end
		local noise = player:GetAttribute("TavernNoise")
		meter.Visible = noise ~= nil
		bind(noise ~= nil)
		if noise then
			local mood = state and state:GetAttribute("Mood")
			local awake = mood ~= "Sleep"
			fill.Size = UDim2.fromScale(awake and 1 or noise / 100, 1)
			fill.BackgroundColor3 = (awake or noise > 80) and Theme.Bad or noise > Tavern.Stirs and Theme.Coin or Theme.Teal
			told.Text = (mood == "Chase" or mood == "Catch" or mood == "Wake") and "Barnaby is awake! Run!" or mood == "ToBed" and "Barnaby is still going to bed" or noise > Tavern.Stirs and "He is turning in his bed..." or "Barnaby is asleep upstairs"
		end
	end

	---------------------------------------------------------------- dveře
	local function hours()
		local left, open = Tavern.Change(workspace:GetServerTimeNow())
		for _, sign in ipairs(CollectionService:GetTagged("TavernHours")) do
			local on = (sign.Name == "HoursOpen") == open
			for _, item in ipairs(sign:GetChildren()) do
				if item:IsA("BasePart") then
					if item.Name == "Text" then
						for _, face in ipairs(item:GetChildren()) do
							face.Enabled = on
						end
					else
						item.Transparency = on and 0 or 1
					end
				end
			end
		end
		for _, prompt in ipairs(CollectionService:GetTagged("DoorPrompt")) do
			if prompt:GetAttribute("Room") == Tavern.Room then
				prompt.ObjectText = (open and "The Sleepy Snail, closes in " or "Closed, opens in ") .. Homes.Clock(left)
			end
		end
	end

	---------------------------------------------------------------- zprávy
	local function move(index, kind, other)
		local mug = mugs[index]
		if mug then
			mug.Move = { Kind = kind, At = os.clock(), Other = other }
		end
	end
	local function guest(index)
		for _, other in ipairs(Players:GetPlayers()) do
			if other:GetAttribute("TavernSeat") == index then
				return other
			end
		end
		return nil
	end
	-- Ruka zvednutá ke korbelu.
	local function raise(index, seconds, high)
		local who, began = guest(index), os.clock()
		if who then
			Fight.Poses[who] = function()
				local t = os.clock() - began
				if t > seconds then
					Fight.Poses[who] = nil
					return nil
				end
				local up = ease(t, 0, 0.35) * (1 - ease(t, seconds - 0.4, seconds))
				return { Weight = up, RightShoulder = CFrame.Angles(math.rad(high), 0, math.rad(-14)), RightElbow = CFrame.Angles(math.rad(high > 80 and 20 or 85), 0, 0) }
			end
		end
	end
	function self.Serve(info)
		mugs[info.Seat] = mugs[info.Seat] or {}
		mugs[info.Seat].Arrive = os.clock()
		Sounds.At("PorciniPlace", origin + Tavern.Seats[info.Seat].Mug, 1, 0.8)
	end
	function self.Sip(info)
		move(info.Seat, "Sip")
		raise(info.Seat, SIP, 62)
		task.delay(0.45, Sounds.At, "PorciniSlurp", origin + Tavern.Seats[info.Seat].Mug, 1.1, 0.8)
	end
	function self.Clink(info)
		move(info.A, "Clink", info.B)
		move(info.B, "Clink", info.A)
		raise(info.A, CLINK, 96)
		raise(info.B, CLINK, 96)
		local at = origin + (Tavern.Seats[info.A].Mug + Tavern.Seats[info.B].Mug) / 2 + v(0, 3, 0)
		task.delay(0.62, function()
			splash(at)
			Sounds.At("CoinDrop", at, 1.7, 1)
			Sounds.At("VoiceBell", at, 1.5, 0.7)
		end)
	end

	---------------------------------------------------------------- snímek
	local function drawMugs(now)
		for index in ipairs(Tavern.Seats) do
			local id, sips = (state:GetAttribute("Seat" .. index) or ""):match("^(Drink%w+),(%d+)$")
			local mug = mugs[index]
			if not id then
				-- Dopito: korbel zmizí, až ho host položí.
				if mug and mug.Actor and not (mug.Move and now - mug.Move.At < SIP) then
					mug.Actor:Destroy()
					mugs[index] = nil
				end
			elseif not mug or mug.Drink ~= id then
				if mug and mug.Actor then
					mug.Actor:Destroy()
				end
				local drink = Tavern.Drink(id)
				local arrive = mug and mug.Arrive
				mug = { Actor = Actor.Create(drink.Model, folder), Drink = id, Move = arrive and now - arrive < 1 and { Kind = "Slide", At = arrive } or nil }
				if not mug.Actor then
					return
				end
				mug.Actor:Paint("Beer", drink.Color)
				mugs[index] = mug
			end
			if mug and mug.Actor then
				local long = mug.Move and (mug.Move.Kind == "Sip" and SIP or mug.Move.Kind == "Slide" and SLIDE or CLINK)
				if mug.Move and now - mug.Move.At > long then
					mug.Move = nil
				end
				local full = (tonumber(sips) or 0) / Tavern.Sips
				local drop = v(0, -0.62 * (1 - full), 0)
				mug.Actor:Put(CFrame.new(origin) * TavernFx.Mug(index, mug.Move, now, headOf), {
					Beer = { CFrame = CFrame.new(0, 0.25 * (1 - math.max(0.08, full)), 0), Scale = v(1, math.max(0.08, full), 1) },
					Foam = { CFrame = CFrame.new(drop), Scale = v(1, 1, 1) * (full > 0 and 1 or 0) },
				})
			end
		end
	end

	local function drawBear(now, dt)
		local time = workspace:GetServerTimeNow()
		local mood = state:GetAttribute("Mood") or "Idle"
		if shown.Text ~= state:GetAttribute("Path") then
			shown.Text = state:GetAttribute("Path")
			shown.Path = Tavern.Read(shown.Text or "")
		end
		if #shown.Path < 2 then
			return
		end
		local at, yaw, there = Tavern.Along(shown.Path, (time - state:GetAttribute("Start")) * state:GetAttribute("Speed"))
		local walking = not there and mood ~= "Sleep" and mood ~= "Wake"
		if not walking then
			yaw = TavernFx.Facing(mood, at, yaw)
		end
		local turn = (yaw - shown.Yaw + pi) % (pi * 2) - pi
		shown.Yaw += turn * math.min(1, dt * 9)
		-- Kvůli nové cestě při honičce neposkočí, dojede tam plynule.
		shown.At = shown.At and (shown.At - at).Magnitude < 6 and shown.At:Lerp(at, math.min(1, dt * 14)) or at
		local since = time - (state:GetAttribute("Since") or time)
		local noise = player:GetAttribute("TavernNoise") or 0
		local joints, body, carry, scale = TavernFx.Pose(bear, mood, since, now, walking, noise)
		local base = CFrame.new(origin + shown.At) * CFrame.Angles(0, shown.Yaw, 0) * body
		bear:Put(base, joints, { Blink = mood == "Sleep" or now % 4.1 < 0.14 }, scale)
		local drink = Tavern.Drink(state:GetAttribute("Drink") or "")
		local hidden = CFrame.new(0, -500, 0)
		tray:Put(carry and carry.Tray and base * carry.Tray or hidden)
		if drink and pour.Name ~= drink.Id then
			if pour.Actor then
				pour.Actor:Destroy()
			end
			pour = { Name = drink.Id, Actor = Actor.Create(drink.Model, folder) }
			if pour.Actor then
				pour.Actor:Paint("Beer", drink.Color)
			end
		end
		if pour.Actor then
			local place = carry and (carry.Mug and base * carry.Mug or carry.Full and base * carry.Tray * CFrame.new(0, 0.1, 0))
			local full = carry and carry.Fill or 1
			pour.Actor:Put(place or hidden, { Beer = { CFrame = CFrame.new(0, 0.25 * (1 - math.max(0.05, full)), 0), Scale = v(1, math.max(0.05, full), 1) }, Foam = full < 0.9 and Actor.Gone or nil })
		end
		-- Bublina a zvuky.
		if mood == "Sleep" then
			local loud = noise > Tavern.Stirs
			words.Text = loud and "?" or ("z"):rep(1 + math.floor(now * 0.9) % 3)
			words.TextColor3 = loud and Theme.Coin or Theme.White
			bubble.Position = origin + shown.At + v(1.2 + sin(now) * 0.3, 5.4 + (now * 0.9 % 1) * 0.8, -2.6)
			if now - (shown.Snore or 0) > 4.2 then
				shown.Snore = now
				Sounds.At("BrumboldIdle", origin + shown.At, 0.55, loud and 0.3 or 0.8)
			end
		elseif mood == "Wake" or mood == "Chase" then
			words.Text, words.TextColor3 = "!", Theme.Bad
			bubble.Position = base.Position + v(0, 9.4, 0)
		else
			words.Text = ""
		end
		if shown.Mood ~= mood then
			shown.Mood = mood
			if mood == "Wake" then
				Sounds.At("BrumboldHello", origin + shown.At, 0.62, 1.3)
			elseif mood == "Catch" then
				Sounds.At("BrumboldTrade", origin + shown.At, 0.6, 1.2)
			elseif mood == "Pour" then
				Sounds.At("PorciniStir", origin + shown.At, 1.3, 0.7)
			end
		end
	end

	local function wipe()
		if bear then
			bear:Destroy()
			tray:Destroy()
			if pour.Actor then
				pour.Actor:Destroy()
			end
			bear, tray, pour = nil, nil, nil
		end
		for index, mug in pairs(mugs) do
			if mug.Actor then
				mug.Actor:Destroy()
			end
			mugs[index] = nil
		end
		words.Text = ""
		shown = { Yaw = 0 }
	end

	function self.Step(dt)
		state = state or ReplicatedStorage:FindFirstChild("TavernState")
		local near = (workspace.CurrentCamera.CFrame.Position - origin).Magnitude < 70
		if not state or not near then
			wipe()
			return
		end
		if not bear then
			bear, tray, pour = Actor.Create("FolkBarnaby", folder, BONES), Actor.Create("ServeTray", folder), {}
			if not bear or not tray then
				bear = nil
				return -- svět ještě nemá nové modely
			end
		end
		local now = os.clock()
		drawBear(now, dt)
		drawMugs(now)
		for index = #foam, 1, -1 do
			local drop = foam[index]
			local t = now - drop.Start
			if t > 0.8 then
				drop.Part:Destroy()
				table.remove(foam, index)
			else
				drop.Part.Position = drop.From + drop.Way * t - v(0, 11 * t * t, 0)
			end
		end
	end

	-- Když je dole vidět rychlá lišta, panel hosta jí uhne nahoru.
	function self.Lift(bar)
		TweenService:Create(panel, TweenInfo.new(0.25), { Position = UDim2.new(0.5, 0, 1, bar and -150 or -24) }):Play()
	end

	function self.Start()
		RunService.RenderStepped:Connect(self.Step)
		task.spawn(function()
			while true do
				self.Refresh()
				hours()
				task.wait(0.25)
			end
		end)
	end
	return self
end

return TavernFx
