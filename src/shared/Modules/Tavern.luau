-- Hospoda U Ospalého šneka: kdy má otevřeno, kde se sedí, co se nalévá, kudy Barnaby chodí a jak moc hráč v noci dupe.
-- Souřadnice jsou v prostoru místnosti (střed podlahy je 0, 0, 0), stejně jako nábytek v Interiors.
local DayCycle = require(script.Parent:WaitForChild("DayCycle"))

local Interiors = require(script.Parent:WaitForChild("Interiors"))

local Tavern = {}

local v = Vector3.new
Tavern.Room = "Tavern"
Tavern.Host = "Barnaby"

-- Kde je bod světa v místnosti hospody, nebo nil, když je jinde. Uvnitř se nebojuje.
function Tavern.Within(position)
	local at, room = position - Interiors.Origin(Tavern.Room), Interiors.Rooms[Tavern.Room]
	if math.abs(at.X) < room.Width / 2 + 2 and math.abs(at.Z) < room.Depth / 2 + 2 and at.Y > -4 and at.Y < room.Height + 4 then
		return at
	end
	return nil
end

---------------------------------------------------------------- otevírací doba
Tavern.Opens, Tavern.Closes = 11, 23
function Tavern.IsOpen(clock)
	return clock >= Tavern.Opens and clock < Tavern.Closes
end
-- Za kolik skutečných sekund se otevře nebo zavře.
function Tavern.Change(now)
	local open = Tavern.IsOpen(DayCycle.Clock(now))
	local low, high = 0, 0
	repeat
		high += 20
	until Tavern.IsOpen(DayCycle.Clock(now + high)) ~= open or high > 2000
	low = high - 20
	while high - low > 1 do
		local middle = (low + high) / 2
		if Tavern.IsOpen(DayCycle.Clock(now + middle)) == open then
			low = middle
		else
			high = middle
		end
	end
	return high, open
end

---------------------------------------------------------------- stoly a nápoje
-- Serve = odkud Barnaby podává, Seats = { kde se sedí, kam se pošle korbel }.
Tavern.Tables = {
	{ X = 12, Z = 3, Serve = v(4.6, 0, 3) },
	{ X = 12, Z = 11.6, Serve = v(4.6, 0, 11.6) },
	{ X = -5, Z = 9, Serve = v(-5, 0, 4.4), Round = true },
}
Tavern.Seats = {}
for index, info in ipairs(Tavern.Tables) do
	for _, way in ipairs({ -1, 1 }) do
		for place = -1, 1 do
			if info.Round and place == 0 then
				table.insert(Tavern.Seats, { Table = index, At = v(info.X + way * 3.4, 2, info.Z - way * 0.6), Mug = v(info.X + way * 1.5, 2.92, info.Z + way * 0.5), Yaw = -way * math.pi / 2 })
			elseif not info.Round then
				table.insert(Tavern.Seats, { Table = index, At = v(info.X + place * 3, 1.8, info.Z + way * 3), Mug = v(info.X + place * 3 + 0.5, 3.06, info.Z + way * 1.15), Yaw = way > 0 and math.pi or 0 })
			end
		end
	end
end
Tavern.Sips = 5
-- Nealko, protože hru hrají i děti (pivo by podle pravidel Robloxu chtělo hodnocení pro dospělé).
Tavern.Drinks = {
	{ Id = "DrinkRoot", Name = "Root beer", Cost = 12, Model = "BeerMug", Foam = true, Color = Color3.fromRGB(196, 120, 44), Seconds = 240, Text = "Energy returns 30% faster" },
	{ Id = "DrinkBerry", Name = "Berry punch", Cost = 18, Model = "WineCup", Color = Color3.fromRGB(190, 48, 92), Seconds = 240, Text = "+8% speed" },
	{ Id = "DrinkMilk", Name = "Honey milk", Cost = 16, Model = "BeerMug", Foam = true, Color = Color3.fromRGB(250, 236, 200), Seconds = 180, Text = "Healing" },
}
function Tavern.Drink(id)
	for _, drink in ipairs(Tavern.Drinks) do
		if drink.Id == id then
			return drink
		end
	end
	return nil
end
Tavern.CheersSeconds = 300

---------------------------------------------------------------- kudy se chodí
Tavern.Loft = 10 -- výška patra
Tavern.Home = v(8, 0, -11.4) -- za pultem
Tavern.Keg = v(2.6, 0, -12.8) -- u sudů, tady čepuje
Tavern.Bed = v(-4, 10, -13.4) -- jeho postel
Tavern.BedSide = v(0.4, 10, -9)
Tavern.Walk, Tavern.Run = 9, 17.5
local STAIRS = { Down = v(-20.7, 0, 8), Up = v(-20.7, 10, -7.4) }
Tavern.Stairs = STAIRS
-- Nábytek jako obdélníky { x, z, půl šířky, půl hloubky }.
local BLOCKS = {
	[0] = { { 8, -8, 5.4, 1.6 }, { 8, -16.8, 3, 1.2 }, { 0, -15.6, 1.3, 1.3 }, { -3, -15.2, 1.3, 1.3 }, { 15, -15.4, 1.3, 1.3 }, { 12, 3, 5.1, 3.6 }, { 12, 11.6, 5.1, 3.6 }, { -9, -15.6, 3.4, 2 }, { -5, 9, 2.6, 2.6 }, { -8.4, 9.6, 1, 1 }, { -1.6, 8.4, 1, 1 }, { -20.9, 0.2, 2.4, 6.3 } },
	[1] = { { 19, -13.4, 2.7, 4.3 }, { 11, -13.4, 2.7, 4.3 }, { 15, -15.8, 2, 1.2 }, { 3, -16, 3, 1.5 }, { -4, -13.4, 2.7, 4.3 } },
}
local CELL, BODY = 1.5, 0.9 -- políčko sítě a půl šířky medvěda
local AREA = { [0] = { -21.6, 21.6, -16.6, 16.2 }, [1] = { -21.6, 21.6, -16.6, -7 } }

local function blocked(floor, x, z)
	local area = AREA[floor]
	if x < area[1] or x > area[2] or z < area[3] or z > area[4] then
		return true
	end
	for _, block in ipairs(BLOCKS[floor]) do
		if math.abs(x - block[1]) < block[3] + BODY and math.abs(z - block[2]) < block[4] + BODY then
			return true
		end
	end
	return false
end
Tavern.Blocked = blocked

local function clear(floor, a, b)
	local far = (b - a).Magnitude
	for step = 0, math.ceil(far / 0.1) do
		local at = a:Lerp(b, math.min(1, step * 0.1 / math.max(far, 0.01)))
		if blocked(floor, at.X, at.Z) then
			return false
		end
	end
	return true
end

local function snap(floor, at)
	if not blocked(floor, at.X, at.Z) then
		return at
	end
	for reach = 0.5, 9, 0.5 do
		for turn = 0, 15 do
			local angle = turn / 16 * math.pi * 2
			local x, z = at.X + math.cos(angle) * reach, at.Z + math.sin(angle) * reach
			if not blocked(floor, x, z) then
				return v(x, at.Y, z)
			end
		end
	end
	return at
end

-- Cesta po jednom podlaží: do šířky po síti políček, potom se narovná.
local function across(floor, from, to)
	from, to = snap(floor, from), snap(floor, to)
	if clear(floor, from, to) then
		return { from, to }
	end
	local function cell(at)
		return math.floor(at.X / CELL + 0.5), math.floor(at.Z / CELL + 0.5)
	end
	local function key(x, z)
		return x * 1000 + z
	end
	local sx, sz = cell(from)
	local gx, gz = cell(to)
	local came, queue, head = { [key(sx, sz)] = false }, { { sx, sz } }, 1
	local found = nil
	while queue[head] and not found do
		local x, z = queue[head][1], queue[head][2]
		head += 1
		for dx = -1, 1 do
			for dz = -1, 1 do
				local nx, nz = x + dx, z + dz
				if (dx ~= 0 or dz ~= 0) and came[key(nx, nz)] == nil then
					local goal = nx == gx and nz == gz
					if goal or not blocked(floor, nx * CELL, nz * CELL) and (dx == 0 or dz == 0 or not blocked(floor, x * CELL, nz * CELL) and not blocked(floor, nx * CELL, z * CELL)) then
						came[key(nx, nz)] = { x, z }
						table.insert(queue, { nx, nz })
						if goal then
							found = { nx, nz }
						end
					end
				end
			end
		end
	end
	if not found then
		return { from, to }
	end
	local raw = { to }
	local step = came[key(found[1], found[2])]
	while step do
		local before = came[key(step[1], step[2])]
		if before then
			table.insert(raw, 1, v(step[1] * CELL, from.Y, step[2] * CELL))
		end
		step = before
	end
	table.insert(raw, 1, from)
	local path, index = { raw[1] }, 1
	while index < #raw do
		local far = index + 1
		for try = #raw, index + 2, -1 do
			if clear(floor, raw[index], raw[try]) then
				far = try
				break
			end
		end
		table.insert(path, raw[far])
		index = far
	end
	return path
end

function Tavern.Floor(y)
	return y > Tavern.Loft - 3 and 1 or 0
end

-- Body cesty odkudkoli kamkoli, i po schodech.
function Tavern.Path(from, to)
	local a, b = Tavern.Floor(from.Y), Tavern.Floor(to.Y)
	from, to = v(from.X, a * Tavern.Loft, from.Z), v(to.X, b * Tavern.Loft, to.Z)
	if a == b then
		return across(a, from, to)
	end
	local first = across(a, from, a == 1 and STAIRS.Up or STAIRS.Down)
	local second = across(b, b == 1 and STAIRS.Up or STAIRS.Down, to)
	for _, point in ipairs(second) do
		table.insert(first, point)
	end
	return first
end

function Tavern.Length(path)
	local sum = 0
	for index = 2, #path do
		sum += (path[index] - path[index - 1]).Magnitude
	end
	return sum
end

-- Kde na cestě je po ujití along studů: místo, směr a jestli už došel.
function Tavern.Along(path, along)
	for index = 2, #path do
		local gap = path[index] - path[index - 1]
		if along < gap.Magnitude then
			return path[index - 1] + gap * (along / gap.Magnitude), math.atan2(gap.X, gap.Z), false
		end
		along -= gap.Magnitude
	end
	local last, before = path[#path], path[#path - 1] or path[#path]
	local way = last - before
	return last, math.atan2(way.X, way.Z), true
end

-- Cesta jako text do atributu a zpátky.
function Tavern.Write(path)
	local list = {}
	for _, point in ipairs(path) do
		table.insert(list, string.format("%.1f,%.1f,%.1f", point.X, point.Y, point.Z))
	end
	return table.concat(list, ";")
end
function Tavern.Read(text)
	local path = {}
	for x, y, z in text:gmatch("(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)") do
		table.insert(path, v(tonumber(x), tonumber(y), tonumber(z)))
	end
	return path
end

---------------------------------------------------------------- hluk
Tavern.Wakes, Tavern.Stirs = 100, 55 -- kdy se Barnaby probudí a kdy se začne převalovat
Tavern.Creak = 14 -- hledání ve skříni
Tavern.Sneak = 0.55 -- o kolik plížení zpomalí
-- Kolik hluku přibude za dt při rychlosti speed (studů za sekundu). Nahoře u postele je každý krok slyšet víc.
function Tavern.Noise(noise, speed, upstairs, dt)
	local add
	if speed < 1.5 then
		add = -16
	elseif speed < 9.5 then
		add = -3
	elseif speed < 20 then
		add = 13
	else
		add = 34
	end
	if add > 0 and upstairs then
		add *= 1.7
	elseif add == -3 and upstairs then
		add = 2
	end
	return math.clamp(noise + add * dt, 0, 100)
end

return Tavern
