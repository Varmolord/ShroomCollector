-- Co Mr. Porcini dělá u pultu, když zrovna neobsluhuje: přerovnává houby, krájí, vaří polévku, ochutnává a leští.
-- Není to smyčka. Každá práce mění věci na pultu a ty tak zůstanou, dokud je zase nevezme do ruky.
local Porcini = {}
Porcini.__index = Porcini

local v = Vector3.new

-- Kde věci stojí v modelu Bench (assets/source/stall.js). Souřadnice jsou od středu stánku, pult je ve výšce 2.76.
local HOME = {
	Good1 = v(-4.8, 2.76, 3.3), Good2 = v(-3.85, 2.76, 3.3), Good3 = v(-2.9, 2.76, 3.3),
	Good4 = v(2.95, 2.76, 3.3), Good5 = v(3.95, 2.76, 3.3), Good6 = v(4.9, 2.76, 3.3),
	Knife = v(-0.15, 2.94, 2.85), Fresh = v(-1.2, 2.92, 3.4), Lid = v(1.6, 4.26, 3.35),
}
local SLOTS = { HOME.Good1, HOME.Good2, HOME.Good3, HOME.Good4, HOME.Good5, HOME.Good6 }
local HEIGHT = { 1.45, 1.25, 1.6, 1.05, 1.3, 1.7 } -- výška hub: Red, Honey, Morel, Button, Moss, Golden
local BOARD, POT = v(-1.2, 2.92, 3.4), v(1.6, 4.05, 3.35)
local PIECES, STEAM, SHINES = 6, 5, 5
Porcini.Origin = v(0, 1.15, -0.2) -- kde ve stánku postava stojí
Porcini.HOME, Porcini.SLOTS = HOME, SLOTS

-- Která houba má kdy stát na kterém místě. Sousední pořadí se liší jen o jednu až tři výměny, ať u toho není věčnost.
local LAYOUTS = {
	{ 1, 2, 3, 4, 5, 6 },
	{ 6, 2, 3, 4, 5, 1 },
	{ 6, 2, 5, 4, 3, 1 },
	{ 4, 2, 5, 6, 3, 1 },
}
Porcini.LAYOUTS = LAYOUTS
local DAY = { "Cook", "Arrange", "Taste", "Polish", "Eat", "Arrange" }
local PAUSE = { 4, 9 } -- jak dlouho mezi pracemi odpočívá
local COOK_SECONDS = 16

local WALK_SPEED = 3.4
local WALK_LIMIT = 2.7
local ARM_SIDE = 2 -- jak daleko od těla je ruce pohodlně
local UNDER = v(1.3, 1.5, 2) -- pod pultem, odkud věci vytahuje

local function ease(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function Porcini.new(play)
	local self = setmetatable({}, Porcini)
	self.Play = play or function() end -- zvuk: play(name, point)
	self.Time = 0
	self.Items = {}
	for name, home in pairs(HOME) do
		self.Items[name] = { Position = home, Rotation = CFrame.new(), Scale = 1, Shown = name ~= "Fresh" }
	end
	for _, name in ipairs({ "Ladle", "Bowl", "Cloth" }) do
		self.Items[name] = { Position = v(0, 0, 0), Rotation = CFrame.new(), Scale = 1, Shown = false }
	end
	for index = 0, PIECES - 1 do
		self.Items["Piece" .. index] = { Position = BOARD, Rotation = CFrame.new(), Scale = 1, Shown = false }
	end
	self.Order = table.clone(LAYOUTS[1])
	self.Layout = 1
	self.Hands = { R = { Weight = 0 }, L = { Weight = 0 } }
	self.Shift, self.ShiftGoal, self.Walk = 0, 0, 0
	self.Lean, self.LeanGoal, self.Dip, self.DipGoal, self.Nod = 0, 0, 0, 0, 0
	self.Boil, self.BoilGoal = 0, 0 -- jak moc se kouří z hrnce
	self.Shine = nil
	self.Next, self.Wait = 1, 3
	self.Busy = false
	return self
end

---------------------------------------------------------------- základní pohyby (volají se uvnitř práce, každý počká, až doběhne)
function Porcini:Rest(seconds)
	while seconds > 0 do
		seconds -= coroutine.yield()
	end
end

-- Přejde za pultem na dané místo.
function Porcini:Go(x)
	self.ShiftGoal = math.clamp(x, -WALK_LIMIT, WALK_LIMIT)
	while math.abs(self.Shift - self.ShiftGoal) > 0.05 do
		coroutine.yield()
	end
end

-- Dovede ruku na místo ve stánku. point nil = zpátky do klidu. rise je výška oblouku.
function Porcini:Reach(side, point, seconds, rise)
	local hand = self.Hands[side]
	hand.Leaving = nil
	local from, weight = hand.Point or point, hand.Weight
	local t = 0
	while t < seconds do
		t += coroutine.yield()
		local k = ease(t / seconds)
		if point then
			hand.Point = from:Lerp(point, k) + v(0, 4 * k * (1 - k) * (rise or 0), 0)
			hand.Weight = weight + (1 - weight) * k
		else
			hand.Weight = weight * (1 - k)
		end
	end
	if not point then
		hand.Point = nil
	end
end

-- grip = kde vůči ruce věc visí.
function Porcini:Take(side, name, grip)
	local item = self.Items[name]
	item.Held, item.Grip, item.Shown = side, grip, true
end

function Porcini:Release(name, position)
	local item = self.Items[name]
	item.Held = nil
	item.Position = position or item.Position
end

local function sideOf(x)
	return x < 0 and "L" or "R"
end

local function sign(side)
	return side == "R" and 1 or -1
end

function Porcini:Approach(side, x)
	self:Go(x - sign(side) * ARM_SIDE)
end

-- Vezme houbu a postaví ji jinam. Přes půlku pultu si ji podá z ruky do ruky.
function Porcini:Carry(index, target)
	local name = "Good" .. index
	local item = self.Items[name]
	local grip = v(0, -HEIGHT[index] * 0.86, 0.12)
	local side, goal = sideOf(item.Position.X), sideOf(target.X)
	self:Approach(side, item.Position.X)
	self.LeanGoal = 0.12
	self:Reach(side, item.Position - grip, 0.45, 0.15)
	self:Rest(0.08)
	item.Goal = target -- kam patří, kdyby ho vyrušil zákazník
	self:Take(side, name, grip)
	self.Play("PorciniPick", item.Position)
	if side ~= goal then
		self.LeanGoal = 0
		self.ShiftGoal = 0
		local middle = v(0, 5.1, 2.9)
		self:Reach(side, middle, 0.7, 0.5)
		self:Reach(goal, middle + v(sign(goal) * 0.45, 0, 0), 0.35)
		if item.Held then
			self:Take(goal, name, grip + v(sign(side) * 0.45, 0, 0))
		end
		self.Hands[side].Leaving = true
	end
	self:Approach(goal, target.X)
	self.LeanGoal = 0.12
	local held = item.Grip or grip
	self:Reach(goal, target - held, 0.55, 0.7)
	self:Release(name, target)
	item.Goal = nil
	self.Play("PorciniPlace", target)
	self.Hands[goal].Leaving = true
	self.LeanGoal = 0
	self:Rest(0.1)
end

-- Vytáhne něco zpod pultu (nebo to tam schová). Ruka přitom zmizí za deskou.
function Porcini:Fetch(side, name, grip)
	local under = v(self.Shift + sign(side) * UNDER.X, UNDER.Y, UNDER.Z)
	self:Reach(side, under, 0.4)
	self:Take(side, name, grip)
	self:Rest(0.12)
end

function Porcini:Stow(side, name)
	local under = v(self.Shift + sign(side) * UNDER.X, UNDER.Y, UNDER.Z)
	self:Reach(side, under, 0.45)
	self.Items[name].Shown, self.Items[name].Held = false, nil
	self:Rest(0.1)
	self:Reach(side, nil, 0.4)
end

-- Sundá pokličku pravou, předá ji levé a ta ji drží stranou.
local LID_GRIP = v(0, -0.45, 0)
function Porcini:OpenPot()
	self:Go(0)
	self:Reach("R", HOME.Lid - LID_GRIP, 0.45, 0.2)
	self:Take("R", "Lid", LID_GRIP)
	self.Play("PorciniLid", HOME.Lid)
	self:Reach("R", v(0.1, 5.4, 2.9), 0.6, 0.3)
	self:Reach("L", v(-0.1, 5.4, 2.9), 0.35)
	self:Take("L", "Lid", LID_GRIP)
	self:Reach("L", v(-2.3, 4.6, 2.3), 0.5)
end

function Porcini:ClosePot()
	self:Go(0)
	self:Reach("L", v(-0.1, 5.4, 2.9), 0.5)
	self:Reach("R", v(0.1, 5.4, 2.9), 0.35)
	self:Take("R", "Lid", LID_GRIP)
	self.Hands.L.Leaving = true
	self:Reach("R", HOME.Lid - LID_GRIP, 0.55, 0.3)
	self:Release("Lid", HOME.Lid)
	self.Play("PorciniLid", HOME.Lid)
end

---------------------------------------------------------------- práce
local Jobs = {}
Porcini.Jobs = Jobs

-- Přerovná houby na pultu. Prohazuje je po dvou, jednu vždy odloží stranou doprostřed.
function Jobs.Arrange(self)
	self.Layout = self.Layout % #LAYOUTS + 1
	local goal = LAYOUTS[self.Layout]
	local spare = v(0.35, 2.76, 3.3)
	for slot = 1, #SLOTS do
		local wanted = goal[slot]
		if self.Order[slot] ~= wanted then
			local other, from = self.Order[slot], table.find(self.Order, wanted)
			self:Carry(other, spare)
			self:Carry(wanted, SLOTS[slot])
			self:Carry(other, SLOTS[from])
			self.Order[slot], self.Order[from] = wanted, other
		end
	end
	-- Krok zpátky, ruce v bok a spokojené pokývnutí.
	self.Hands.L.Leaving, self.Hands.R.Leaving = true, true
	self:Go(0)
	self:Rest(0.3)
	self.Play("PorciniMmm", v(0, 5, 2))
	self.Nod = 1
	self:Rest(1.2)
end

-- Nakrájí čerstvou houbu a dá vařit polévku. Vaří se dál, i když už dělá něco jiného.
function Jobs.Cook(self)
	self:Go(-1.2)
	self.DipGoal = 1
	self:Rest(0.7)
	local fresh = self.Items.Fresh
	fresh.Scale, fresh.Rotation = 1, CFrame.new()
	self.Hands.L.Point = v(-2.2, 1.6, 2.2)
	self.Hands.L.Weight = 1
	self:Take("L", "Fresh", v(0, -1.1, 0.12))
	self.DipGoal = 0
	self:Reach("L", v(-2, 5.2, 2.7), 0.7)
	self:Rest(0.5) -- prohlédne si ji
	self.LeanGoal = 0.12
	self:Reach("L", BOARD - fresh.Grip + v(-0.1, 0, 0), 0.5, 0.2)
	self:Release("Fresh", BOARD)
	self.Play("PorciniPlace", BOARD)

	-- Nůž a krájení: houba se zkracuje a přibývají kousky.
	local knife = self.Items.Knife
	self:Reach("L", BOARD + v(-0.6, 0.75, -0.25), 0.3)
	self:Reach("R", HOME.Knife + v(0, 0.12, 0), 0.45, 0.2)
	self:Take("R", "Knife", v(0, -0.12, 0))
	for cut = 0, PIECES - 1 do
		local x = BOARD.X + 0.45 - cut * 0.12
		self:Reach("R", v(x, BOARD.Y + 1.45, 2.75), 0.17)
		self:Reach("R", v(x, BOARD.Y + 0.28, 2.75), 0.09)
		self.Play("PorciniChop", BOARD)
		fresh.Scale = math.max(0.02, 1 - (cut + 1) / PIECES)
		fresh.Shown = cut < PIECES - 1
		local piece = self.Items["Piece" .. cut]
		piece.Shown, piece.Scale = true, 1
		piece.Position = BOARD + v(0.15 + (cut % 3) * 0.26 - cut * 0.02, 0.07 + math.floor(cut / 3) * 0.08, -0.25 + (cut % 2) * 0.42)
		piece.Rotation = CFrame.Angles(0, cut * 1.3, 0)
	end
	self:Reach("R", HOME.Knife + v(0, 0.12, 0), 0.4, 0.4)
	self:Release("Knife", HOME.Knife)
	self.LeanGoal = 0
	self.Hands.L.Leaving = true

	self:OpenPot()
	-- Shrne kousky do dlaně a hodí je do hrnce.
	self:Go(-1)
	self:Reach("R", BOARD + v(0.4, 0.5, 0), 0.5, 0.3)
	for index = 0, PIECES - 1 do
		self:Take("R", "Piece" .. index, v(math.cos(index) * 0.28, -0.35 + index % 2 * 0.1, math.sin(index) * 0.28))
	end
	self.Play("PorciniPick", BOARD)
	self.ShiftGoal = 0
	self:Reach("R", POT + v(0, 1.5, 0), 0.8, 0.5)
	for index = 0, PIECES - 1 do
		local piece = self.Items["Piece" .. index]
		piece.Held = nil
		piece.Drop = 0.06 * index
	end
	self:Rest(0.75)
	self.BoilGoal = 0.6
	self:Stir(3.4)
	self:ClosePot()
	self.Cooked = self.Time + COOK_SECONDS
	self.BoilGoal = 1
end

-- Zamíchá naběračkou. Pokličku přitom drží v levé.
function Porcini:Stir(seconds)
	self:Fetch("R", "Ladle", v(0, -1.7, 0))
	self:Reach("R", POT + v(0.35, 1.65, 0), 0.6, 1.1)
	local t = 0
	while t < seconds do
		t += coroutine.yield()
		local angle = t * 4.2
		self.Hands.R.Point = POT + v(math.cos(angle) * 0.38, 1.6, math.sin(angle) * 0.38)
		if math.floor(t / 1.1) ~= math.floor((t - 0.016) / 1.1) then
			self.Play("PorciniStir", POT)
		end
	end
	self:Reach("R", POT + v(0.2, 2.6, -0.5), 0.35)
	self:Stow("R", "Ladle")
end

-- Zvedne pokličku, vyvalí se pára, ochutná a nabere si misku.
function Jobs.Taste(self)
	while self.Cooked and self.Time < self.Cooked do
		self:Rest(0.5)
	end
	self:OpenPot()
	self.Boil = 1.9
	self:Rest(0.4)
	self:Fetch("R", "Ladle", v(0, -1.7, 0))
	self:Reach("R", POT + v(0.1, 1.6, 0), 0.6, 1.1)
	self:Rest(0.25)
	-- K ústům a nahnout.
	local ladle = self.Items.Ladle
	self:Reach("R", v(1, 5.9, 2.35), 0.7, 0.3)
	ladle.Turn = -0.9
	self.Play("PorciniSlurp", v(0, 4.5, 2))
	self:Rest(0.9)
	ladle.Turn = nil
	self.Nod, self.Shine = 1, { At = v(0, 6.2, 2.4), Start = self.Time }
	self.Play("PorciniMmm", v(0, 5, 2))
	self:Rest(1)
	self:Stow("R", "Ladle")
	self:ClosePot()
	self.BoilGoal = 0.25
	self:Go(-0.6)
	self:Fetch("L", "Bowl", v(0, -0.45, 0.35))
	self.LeanGoal = 0.12
	self:Reach("L", BOARD + v(0, 0.45, -0.35), 0.7, 0.6)
	self:Release("Bowl", BOARD)
	self.Items.Bowl.Steaming = true
	self.Play("PorciniPlace", BOARD)
	self.LeanGoal = 0
	self.Cooked = nil
end

-- Vychladlou polévku vypije oběma rukama.
function Jobs.Eat(self)
	local bowl = self.Items.Bowl
	if not bowl.Shown then
		return
	end
	self:Go(-1.2)
	self.LeanGoal = 0.12
	self.Hands.R.Point = self.Hands.R.Point or v(0.6, 5, 2.4)
	self:Reach("R", BOARD + v(0.62, 0.35, 0), 0.5)
	self:Reach("L", BOARD + v(-0.62, 0.35, 0), 0.4)
	self:Take("L", "Bowl", v(0.62, -0.35, 0))
	self.LeanGoal = 0
	local t = 0
	while t < 0.8 do -- obě ruce zvedají misku současně
		t += coroutine.yield()
		local at = BOARD:Lerp(v(-1.2, 4.15, 2.6), ease(t / 0.8))
		self.Hands.R.Point, self.Hands.L.Point = at + v(0.62, 0.35, 0), at + v(-0.62, 0.35, 0)
	end
	bowl.Turn = -0.55
	bowl.Steaming = false
	self.Play("PorciniSlurp", v(-1.2, 4.5, 2))
	self:Rest(1.5)
	bowl.Turn = nil
	self.Nod, self.Shine = 1, { At = v(-1.2, 6.2, 2.4), Start = self.Time }
	self.Play("PorciniMmm", v(-1.2, 5, 2))
	self.Hands.R.Leaving = true
	self:Rest(0.9)
	self:Stow("L", "Bowl")
	self.BoilGoal = 0
end

-- Vyleští nejcennější houbu, až se zaleskne, a vrátí ji na místo.
function Jobs.Polish(self)
	local index = 6
	local item = self.Items["Good" .. index]
	local place = item.Position
	local side = sideOf(place.X)
	local other = side == "R" and "L" or "R"
	local grip = v(0, -HEIGHT[index] * 0.45, 0.35)
	self:Approach(side, place.X)
	self.LeanGoal = 0.12
	self:Reach(side, place - grip, 0.5, 0.2)
	item.Goal = place
	self:Take(side, "Good" .. index, grip)
	self.Play("PorciniPick", place)
	self.LeanGoal = 0
	self.ShiftGoal = 0
	local hold = v(sign(side) * 0.7, 4.6, 2.6)
	self:Reach(side, hold, 0.8, 0.4)
	self:Go(0)
	self:Fetch(other, "Cloth", v(0, 0, 0.42))
	local spot = hold + v(-sign(side) * 0.55, 0.35, 0.1)
	self:Reach(other, spot, 0.5)
	for round = 1, 3 do
		self.Play("PorciniPolish", hold)
		local t = 0
		while t < 0.75 do
			t += coroutine.yield()
			local angle = t / 0.75 * math.pi * 4
			self.Hands[other].Point = spot + v(math.cos(angle) * 0.2, math.sin(angle) * 0.26, 0)
		end
		item.Rotation = CFrame.Angles(0, round * 1.2, 0)
	end
	self.Shine = { At = hold + v(0, 0.9, 0.5), Start = self.Time }
	self.Play("VoiceMagic", hold)
	self:Stow(other, "Cloth")
	self:Reach(side, hold + v(0, 0.7, 0.2), 0.4) -- podívá se na ni proti světlu
	self:Rest(0.8)
	self:Approach(side, place.X)
	self.LeanGoal = 0.12
	self:Reach(side, place - grip, 0.6, 0.6)
	self:Release("Good" .. index, place)
	item.Goal = nil
	self.Play("PorciniPlace", place)
	self.LeanGoal = 0
end

---------------------------------------------------------------- chod
-- Přišel zákazník: co drží, dá na své místo, a práci dodělá potom.
function Porcini:Interrupt()
	for _, item in pairs(self.Items) do
		if item.Held and item.Goal then
			item.Held, item.Position = nil, item.Goal
		end
	end
	self.Paused = true
end

function Porcini:Update(dt, paused)
	self.Time += dt
	self.Paused = paused == true
	if not paused then
		if not self.Job then
			self.Wait -= dt
			if self.Wait <= 0 then
				local job = Jobs[DAY[self.Next]]
				self.Next = self.Next % #DAY + 1
				self.Busy = true
				self.Job = coroutine.create(function()
					job(self)
				end)
			end
		end
		if self.Job then
			local fine, message = coroutine.resume(self.Job, dt)
			if not fine then
				warn("Mr. Porcini se spletl: " .. tostring(message))
			end
			if not fine or coroutine.status(self.Job) == "dead" then
				self.Job, self.Busy = nil, false
				self.ShiftGoal, self.LeanGoal, self.DipGoal = 0, 0, 0
				self.Hands.R.Leaving, self.Hands.L.Leaving = true, true
				self.Wait = PAUSE[1] + (PAUSE[2] - PAUSE[1]) * math.random()
			end
		end
	end

	local goal = paused and 0 or self.ShiftGoal
	local step = math.clamp(goal - self.Shift, -WALK_SPEED * dt, WALK_SPEED * dt)
	self.Shift += step
	local walking = math.abs(step) > 0.0001 and 1 or 0
	self.Walk += (walking - self.Walk) * math.min(1, dt * 10)
	local soft = 1 - math.exp(-dt * 8)
	self.Lean += ((paused and 0 or self.LeanGoal) - self.Lean) * soft
	self.Dip += ((paused and 0 or self.DipGoal) - self.Dip) * soft
	self.Nod = math.max(0, self.Nod - dt / 1.1)
	self.Boil += (self.BoilGoal - self.Boil) * (1 - math.exp(-dt * 1.2))
	self.Shown = (self.Shown or 0) + ((paused and 0 or 1) - (self.Shown or 0)) * (1 - math.exp(-dt * 9))
	for _, hand in pairs(self.Hands) do
		if hand.Leaving then
			hand.Weight = math.max(0, hand.Weight - dt * 2.6)
			if hand.Weight <= 0 then
				hand.Leaving, hand.Point = nil, nil
			end
		end
	end
	for index = 0, PIECES - 1 do
		local piece = self.Items["Piece" .. index]
		if piece.Drop then
			piece.Drop -= dt
			if piece.Drop < 0 then
				piece.Position += v((POT.X - piece.Position.X) * dt * 6, dt * piece.Drop * 26, (POT.Z - piece.Position.Z) * dt * 6)
				if piece.Position.Y < POT.Y then
					piece.Drop, piece.Shown = nil, false
					self.Play("PorciniPlop", POT)
				end
			end
		end
	end
end

-- Pohyb celého těla v prostoru postavy.
function Porcini:Body()
	local waddle = math.sin(self.Time * 11) * self.Walk
	return CFrame.new(self.Shift, math.abs(waddle) * 0.12 - self.Dip * 2.2 - self.Lean * 4, 0)
		* CFrame.Angles(self.Lean * 1.3 + math.sin(self.Nod * math.pi * 4) * 0.07 * math.min(1, self.Nod * 3), 0, waddle * 0.05)
end

-- Kam mají ruce sahat (v prostoru těla). rest je klidová poloha.
function Porcini:HandTarget(side, rest, body)
	local hand = self.Hands[side]
	if not hand.Point then
		return rest
	end
	local target = body:PointToObjectSpace(hand.Point - Porcini.Origin)
	return rest:Lerp(target, ease(hand.Weight) * (self.Shown or 1))
end

-- Rozmístí věci na pultu. hands = skutečné polohy rukou v prostoru stánku.
function Porcini:Joints(hands)
	local joints = {}
	local function set(name, position, rotation, scale, home)
		scale = v(1, 1, 1) * scale
		joints[name] = { CFrame = CFrame.new(position) * rotation * CFrame.new(-(home or v(0, 0, 0)) * scale), Scale = scale }
	end
	for name, item in pairs(self.Items) do
		local rotation = item.Rotation
		if item.Held then
			local tilt = CFrame.Angles(item.Turn and item.Turn * (name == "Bowl" and 1 or 0.4) or 0, 0, name == "Ladle" and (item.Turn and -1.2 or 0) or 0)
			rotation = tilt * rotation
			item.Position = hands[item.Held] + (item.Turn and tilt * item.Grip or item.Grip)
		end
		-- Po vyrušení věc na své místo doklouže, neskočí.
		item.Seen = item.Held and item.Position or (item.Seen and item.Shown and item.Seen:Lerp(item.Position, 0.35) or item.Position)
		set(name, item.Seen, rotation, item.Shown and item.Scale or 0, HOME[name])
	end
	-- Poklička na vroucím hrnci poskakuje.
	local lid = self.Items.Lid
	if not lid.Held and self.Boil > 0.3 then
		local hop = math.max(0, math.sin(self.Time * 13)) * math.max(0, math.sin(self.Time * 2.3)) * 0.12 * self.Boil
		set("Lid", HOME.Lid + v(0, hop, 0), CFrame.Angles(0, 0, math.sin(self.Time * 21) * hop * 0.6), 1, HOME.Lid)
	end
	for index = 0, STEAM - 1 do
		local bowl = index >= 3 and self.Items.Bowl.Steaming
		local k = (self.Time * 0.45 + index / STEAM) % 1
		local from = bowl and BOARD + v(0, 0.45, 0) or POT + v(0, 0.35, 0)
		local strength = bowl and 0.55 or self.Boil
		set("Steam" .. index, from + v(math.sin(k * 5 + index * 2) * 0.3, k * (bowl and 1.4 or 2.4), math.cos(index * 3) * 0.2), CFrame.Angles(0, index + k, 0), math.sin(k * math.pi) * strength * 0.9)
	end
	local shine = self.Shine
	local age = shine and math.min(1, (self.Time - shine.Start) / 1.1) or 1
	for index = 0, SHINES - 1 do
		local angle = index / SHINES * math.pi * 2 + 0.5
		set("Shine" .. index, (shine and shine.At or POT) + v(math.cos(angle), math.sin(angle), 0) * (0.4 + age), CFrame.Angles(0, 0, age * 4), age < 1 and math.sin(age * math.pi) * 1.5 or 0)
	end
	return joints
end

return Porcini
