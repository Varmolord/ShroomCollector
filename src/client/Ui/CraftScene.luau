-- Ruční výroba zblízka: vlastní scéna s kotlíkem nebo výhní, kde hráč suroviny opravdu hází, míchá, kuje a skládá.
-- Pravidla úkonů a známky počítá Modules/Crafting, výsledek vydává server (CraftService).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Cooking = require(Modules:WaitForChild("Cooking"))
local Crafting = require(Modules:WaitForChild("Crafting"))
local CraftProps = require(Modules:WaitForChild("CraftProps"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Items = require(Modules:WaitForChild("Items"))
local Recipes = require(Modules:WaitForChild("Recipes"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local CraftScene = {}

local New = Theme.New
local v, rgb = Vector3.new, Color3.fromRGB
local ORIGIN = CFrame.new(0, 4200, 0) -- vysoko nad mapou i nad jeskyněmi
local FOV = 50
-- Odkud se kamera dívá při kterém úkonu. End = hotová věc, ta je vlevo, aby vpravo zbylo místo na hodnocení.
local VIEW = {
	Cook = {
		Start = { v(-13, 6, 16), v(1, 5, -3) },
		Add = { v(-2.8, 9.8, 12.2), v(-2.8, 2.1, 0.5) },
		Grind = { v(-7.2, 7.6, 12), v(-5.9, 1, 1.9) },
		Heat = { v(7.6, 6.8, 12), v(1.8, 2.5, 0.8) },
		Stir = { v(0.6, 10, 8.2), v(0, 3.2, 0.2) },
		Fill = { v(4.4, 6.8, 13.6), v(3.6, 2.1, 4.3) },
		End = { v(5.6, 5.4, 14), v(6, 3.7, 4.6) },
	},
	Forge = {
		Start = { v(-12, 7.5, 16), v(1, 4, -2) },
		Add = { v(-4.4, 9.8, 13), v(-4.6, 2, 0.4) },
		AddBench = { v(-2.7, 10.2, 13), v(-2.6, 2.3, 1.6) },
		Grind = { v(-0.9, 10, 15), v(-0.9, 1.7, 3) },
		Heat = { v(-8.4, 6.2, 6.6), v(-5.2, 2.6, -2.3) },
		Strike = { v(2.2, 7.4, 9.4), v(0, 3.7, 0.9) },
		Stitch = { v(0, 10, 7.4), v(0, 2.9, 1) },
		Glue = { v(1.6, 7.6, 9.6), v(0, 3.2, 1) },
		Quench = { v(9.6, 7.8, 6.2), v(5.2, 3.6, -1.5) },
		Fit = { v(-0.4, 11, 11), v(-0.5, 2.8, 2) },
		End = { v(2, 7.6, 11.4), v(2.4, 6.8, 1) },
	},
}
local TROPHY = { Cook = v(3.7, 3.9, 5), Forge = v(0, 7.3, 1.4) } -- kde se na konci vznáší hotová věc, vždycky vysoko nad stolem i kovadlinou
local LIFT = 4.4 -- v jaké výšce se nese to, co hráč drží
-- Místa ve scéně.
local PLACES = {
	Cook = { Pot = v(0, 3.4, 0), Mortar = v(-5.4, 1, 3.8), Bellows = v(5.8, 0.9, 0.9), Dish = v(3.7, 0.3, 5), Tray = v(-6.6, 0.4, -0.8) },
	Camp = { Pot = v(0, 3.4, 0), Dish = v(3.7, 0.55, 5), Tray = v(-6.6, 0.75, -0.8) },
	Forge = { Furnace = v(-6.2, 1.6, -2.6), Bench = v(0, 3, 1), Anvil = v(0, 3.25, 1), Mortar = v(3.6, 2.3, 5.2), Bellows = v(-2.6, 0.9, -3), Barrel = v(5.8, 3, -1.6), Tray = v(-5.4, 2.3, 4.4), Jar = v(4.6, 3, 1.4) },
}
local DECOYS = { "Red", "Moss", "Morel", "Blueberry", "Acorn", "Walnut", "Apple", "Button" }
local HEATS = { rgb(74, 74, 82), rgb(150, 34, 24), rgb(255, 96, 28), rgb(255, 190, 70), rgb(255, 246, 220) }

-- Barva rozžhaveného kovu, heat 0 až 1.
function CraftScene.Glow(heat)
	local place = math.clamp(heat, 0, 1) * (#HEATS - 1)
	local index = math.min(#HEATS - 1, math.floor(place) + 1)
	return HEATS[index]:Lerp(HEATS[index + 1], place - index + 1)
end

---------------------------------------------------------------- kamera
-- Vlastní převod mezi scénou a obrazovkou, ať sedí i s kroužky v UI. size = rozměr obrazovky v bodech.
function CraftScene.Project(camera, size, point)
	local offset = camera:PointToObjectSpace(point)
	local scale = size.Y / 2 / math.tan(math.rad(FOV / 2)) / math.max(0.1, -offset.Z)
	return Vector2.new(size.X / 2 + offset.X * scale, size.Y / 2 - offset.Y * scale)
end

-- Kam na vodorovné rovině ve výšce height míří bod obrazovky.
function CraftScene.Reach(camera, size, screen, height)
	local tall = math.tan(math.rad(FOV / 2))
	local direction = camera:VectorToWorldSpace(v((screen.X - size.X / 2) / (size.Y / 2) * tall, (size.Y / 2 - screen.Y) / (size.Y / 2) * tall, -1))
	if direction.Y > -0.02 then
		direction = v(direction.X, -0.02, direction.Z)
	end
	return camera.Position + direction * ((height - camera.Position.Y) / direction.Y)
end

---------------------------------------------------------------- věci ve scéně
-- Model libovolné velikosti, který se dá posouvat, natáčet a zvětšovat celý. size = jak velký má být.
function CraftScene.Prop(model, size, parent)
	local low, high = v(math.huge, math.huge, math.huge), v(-math.huge, -math.huge, -math.huge)
	local parts = {}
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			-- Obrys natočeného dílu.
			local frame, half = item.CFrame, item.Size / 2
			local x, y, z = frame.XVector * half.X, frame.YVector * half.Y, frame.ZVector * half.Z
			local reach = v(math.abs(x.X) + math.abs(y.X) + math.abs(z.X), math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y), math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z))
			low, high = low:Min(frame.Position - reach), high:Max(frame.Position + reach)
			table.insert(parts, { Item = item, Frame = frame, Size = item.Size, Color = item.Color, Material = item.Material, Clear = item.Transparency })
		end
	end
	local middle, extent = (low + high) / 2, high - low
	local unit = size / math.max(extent.X, extent.Y, extent.Z, 0.01)
	for _, info in ipairs(parts) do
		info.Item.Anchored, info.Item.CanCollide, info.Item.CanTouch, info.Item.CanQuery = true, false, false, false
		info.Frame = CFrame.new((info.Frame.Position - middle) * unit) * info.Frame.Rotation
		info.Size *= unit
	end
	model.Parent = parent
	local prop = { Model = model, Parts = parts, Extent = extent * unit, At = CFrame.new(), Scale = 1 }
	function prop.Put(at, scale)
		scale = scale or prop.Scale
		prop.At, prop.Scale = at, scale
		for _, info in ipairs(parts) do
			info.Item.CFrame = at * (CFrame.new(info.Frame.Position * scale) * info.Frame.Rotation)
			info.Item.Size = info.Size * scale
		end
	end
	-- share = jak moc je díl zbarvený danou barvou.
	function prop.Tint(color, share, neon)
		for _, info in ipairs(parts) do
			info.Item.Color = info.Color:Lerp(color, share)
			info.Item.Material = neon and Enum.Material.Neon or info.Material
		end
	end
	function prop.Fade(clear)
		for _, info in ipairs(parts) do
			info.Item.Transparency = math.max(info.Clear, clear)
		end
	end
	function prop.Destroy()
		model:Destroy()
	end
	return prop
end

---------------------------------------------------------------- scéna
local function block(parent, size, at, color, material, shape)
	local item = Instance.new("Part")
	item.Shape = shape or Enum.PartType.Block
	item.Size, item.CFrame, item.Color, item.Material = size, at, color, material or Enum.Material.SmoothPlastic
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
	item.Parent = parent
	return item
end

local function room(stage, place)
	if place == "Camp" then
		-- Mýtina pod širým nebem. Večer na ni svítí jen oheň a slabé světlo, ať je na suroviny vidět.
		CraftProps.Build("Camp", ORIGIN, stage)
		for _, info in ipairs({ { v(2, 12, 11), 0.45, 34 }, { v(-9, 8, 6), 0.25, 24 } }) do
			local lamp = block(stage, v(0.4, 0.4, 0.4), ORIGIN * CFrame.new(info[1]), rgb(255, 255, 255))
			lamp.Transparency = 1
			New("PointLight", { Color = rgb(255, 222, 180), Range = info[3], Brightness = info[2], Parent = lamp })
		end
		return
	end
	if #CraftProps.Build(place == "Cook" and "Kitchen" or "Forge", ORIGIN, stage):GetChildren() > 0 then
		-- Střecha a stěna za kamerou zastíní slunce, scéna tak vypadá ve dne i v noci stejně.
		for _, shade in ipairs({ { v(64, 1, 64), v(0, 17.5, 8) }, { v(64, 40, 1), v(0, 0, 36) }, { v(1, 40, 64), v(-28, 0, 8) }, { v(1, 40, 64), v(28, 0, 8) } }) do
			block(stage, shade[1], ORIGIN * CFrame.new(shade[2]), rgb(58, 46, 40)).CastShadow = true
		end
		for _, info in ipairs(place == "Cook" and { { v(2, 11, 9), 0.55, 34 }, { v(9, 9, -3), 0.35, 22 }, { v(-9, 7, 6), 0.25, 22 } } or { { v(2, 12, 9), 0.5, 34 }, { v(14, 9, -3), 0.35, 22 }, { v(-7, 9, 9), 0.25, 24 } }) do
			local lamp = block(stage, v(0.4, 0.4, 0.4), ORIGIN * CFrame.new(info[1]), rgb(255, 255, 255))
			lamp.Transparency = 1
			New("PointLight", { Color = rgb(255, 232, 198), Range = info[3], Brightness = info[2], Parent = lamp })
		end
		return
	end
	-- Dokud v balíčku není nová místnost, stačí jednoduchá.
	local wood = place == "Cook"
	local floor, wall = wood and rgb(122, 92, 66) or rgb(96, 92, 94), wood and rgb(214, 184, 138) or rgb(128, 120, 118)
	for index = -9, 8 do
		block(stage, v(2.5, 0.5, 26), ORIGIN * CFrame.new(index * 2.52, -0.25, 0), floor:Lerp(rgb(60, 44, 34), index % 2 * 0.14), wood and Enum.Material.Wood or Enum.Material.Slate)
		for row = 0, 4 do
			block(stage, v(2.5, 2.4, 0.5), ORIGIN * CFrame.new(index * 2.52 + row % 2 * 1.2, 1.2 + row * 2.42, -8), wall:Lerp(rgb(80, 64, 52), (index * 3 + row * 5) % 4 * 0.05), wood and Enum.Material.Wood or Enum.Material.Slate)
		end
	end
	-- Police s nádobím a dvě okna.
	block(stage, v(14, 0.4, 1.6), ORIGIN * CFrame.new(0, 7.4, -7.2), rgb(98, 62, 40), Enum.Material.Wood)
	for index = 1, 7 do
		local color = ({ rgb(214, 90, 80), rgb(110, 170, 96), rgb(240, 196, 80), rgb(96, 140, 210), rgb(200, 130, 220) })[index % 5 + 1]
		block(stage, v(1 + index % 3 * 0.25, 0.9, 0.9), ORIGIN * CFrame.new(-7.6 + index * 1.9, 8.1 + index % 3 * 0.12, -7.1) * CFrame.Angles(0, 0, math.pi / 2), color, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	end
	for _, side in ipairs({ -1, 1 }) do
		block(stage, v(3.4, 4, 0.2), ORIGIN * CFrame.new(side * 11, 6, -7.6), rgb(190, 226, 240), Enum.Material.Neon)
		block(stage, v(0.3, 4.2, 0.3), ORIGIN * CFrame.new(side * 11, 6, -7.4), rgb(98, 62, 40), Enum.Material.Wood)
		block(stage, v(3.8, 0.3, 0.4), ORIGIN * CFrame.new(side * 11, 8.1, -7.4), rgb(98, 62, 40), Enum.Material.Wood)
		block(stage, v(3.8, 0.3, 0.4), ORIGIN * CFrame.new(side * 11, 3.9, -7.4), rgb(98, 62, 40), Enum.Material.Wood)
	end
	local lamp = block(stage, v(0.4, 0.4, 0.4), ORIGIN * CFrame.new(0, 13, 7), rgb(255, 255, 255))
	lamp.Transparency = 1
	New("PointLight", { Color = rgb(255, 236, 206), Range = 34, Brightness = 1.5, Parent = lamp })
end

local function at(offset)
	return ORIGIN * CFrame.new(offset)
end
local function flat(a, b)
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

---------------------------------------------------------------- úkony
-- Každý úkon: Start, Press, Drag, Release a Update. Update vrátí známku, jakmile je hotovo. run = celá rozdělaná výroba.
local Acts = {}

local TARGETS = { Pot = "Pot", Furnace = "Furnace", Bench = "Bench" }
-- Surovina na tácu pod prstem.
local function grab(run, point)
	local best, bestDistance = nil, 1.5
	for _, piece in ipairs(run.Pieces) do
		local distance = piece.Home and flat(point, piece.Prop.At.Position) or math.huge
		if distance < bestDistance then
			best, bestDistance = piece, distance
		end
	end
	return best
end

-- Pustil hráč surovinu nad cílem? Stačí, když na něj míří na obrazovce, kamera se dívá ze strany.
local function over(run, high, target, reach)
	local goal = (ORIGIN * CFrame.new(target)).Position
	return flat(high, goal) <= reach or run.Aim ~= nil and flat(run.Aim(goal.Y), goal) <= reach * 0.85
end

local function throwIn(run, piece, target)
	-- Odletí obloukem do cíle a tam zmizí.
	piece.Home = nil
	table.insert(run.Flights, { Prop = piece.Prop, From = piece.Prop.At.Position, To = (ORIGIN * CFrame.new(target)).Position, Start = run.Clock, Seconds = 0.32, Gone = true, Done = function()
		run.Splash(target, Items.Get(piece.Id).CapColor)
	end })
end

Acts.Add = {
	Start = function(run, step)
		step.Mistakes, step.Thrown = 0, 0
	end,
	Press = function(run, step, point)
		run.Held = grab(run, point)
		if run.Held then
			Sounds.Play("UiHover", 0.8)
		end
	end,
	Drag = function(run, _, _, high)
		if run.Held then
			run.Held.Prop.Put(CFrame.new(high) * CFrame.Angles(0, run.Clock * 2, 0), 1.15)
		end
	end,
	Release = function(run, step, _, high)
		local piece = run.Held
		run.Held = nil
		if not piece then
			return
		end
		local target = run.Places[TARGETS[step.To]]
		if not over(run, high, target, 3.1) then
			return -- pustil ho vedle, vrátí se na tác
		end
		if piece.Id ~= step.Item or run.Ground[piece.Id] == false then
			step.Mistakes += 1
			Sounds.Play("UiError")
			run.Say(piece.Id ~= step.Item and "That is not the right one!" or "Grind it first!", "Bad")
			return
		end
		if not run.Begun and not run.Begin() then
			return
		end
		step.Thrown += 1
		throwIn(run, piece, target)
	end,
	Update = function(run, step)
		if step.Thrown >= step.Count and #run.Flights == 0 then
			run.Mixed += 1
			step.Note = "Wrong"
			return Crafting.AddMark(step.Mistakes)
		end
		return nil
	end,
}

Acts.Grind = {
	Start = function(run, step)
		step.Hits, step.In, step.Mistakes, step.Bob = 0, 0, 0, 0
		run.Ground[step.Item] = false
	end,
	Press = function(run, step, point)
		if step.Loaded then
			step.Hits += 1
			step.Bob = 1
			Sounds.Play("PorciniChop", 1.3 + step.Hits * 0.05)
			run.Dust((ORIGIN * CFrame.new(run.Places.Mortar)).Position, Items.Get(step.Item).CapColor)
			return
		end
		Acts.Add.Press(run, step, point)
	end,
	Drag = Acts.Add.Drag,
	Release = function(run, step, _, high)
		local piece = run.Held
		run.Held = nil
		if not piece or not over(run, high, run.Places.Mortar, 2.4) then
			return
		end
		if piece.Id ~= step.Item then
			step.Mistakes += 1
			Sounds.Play("UiError")
			run.Say("That is not the right one!", "Bad")
			return
		end
		if not run.Begun and not run.Begin() then
			return
		end
		-- Do hmoždíře jde celá hromádka naráz.
		for _, other in ipairs(run.Pieces) do
			if other.Id == step.Item and other.Home then
				throwIn(run, other, run.Places.Mortar)
				step.In += 1
			end
		end
		step.Loaded = true
	end,
	Update = function(run, step, dt)
		step.Bob = math.max(0, step.Bob - dt * 6)
		run.Pestle.Put((ORIGIN * CFrame.new(run.Places.Mortar + v(0.2, step.Loaded and 1 - step.Bob * 0.8 + 0.25 or 1.7, 0))) * CFrame.Angles(math.rad(8), run.Clock, math.rad(12)))
		if step.Hits >= step.Count then
			-- Z hromádky je prášek zpátky na tácu, teď už se smí hodit dál.
			run.Ground[step.Item] = true
			run.Refill(step.Item)
			step.Note = "Wrong"
			return Crafting.AddMark(step.Mistakes)
		end
		return nil
	end,
}

Acts.Heat = {
	Start = function(run, step)
		step.State = Crafting.HeatStart()
		step.State.Heat = math.max(0.15, run.Heat * 0.5)
		run.Gauge("Heat", step.Low, step.High)
	end,
	Update = function(run, step, dt)
		local mark = Crafting.HeatStep(step.State, step, dt, run.Down)
		run.Heat, run.Pump = step.State.Heat, run.Down
		run.Level(step.State.Heat, step.State.Good / step.Seconds, step.State.Inside)
		if step.State.Heat > step.High + 0.1 and run.Clock > (step.Warned or 0) then
			step.Warned = run.Clock + 1.6
			run.Say(run.Camp and "It boils over! Stop blowing" or run.Place == "Cook" and "It boils over! Let the fire rest" or "Too hot! Let it cool down", "Bad")
			Sounds.Play("VoiceBubble", 0.8)
		end
		step.Note = (step.State.Hot or 0) >= (step.State.Cold or 0) and "Hot" or "Cold"
		return mark
	end,
}

Acts.Stir = {
	Start = function(run, step)
		step.State = Crafting.StirStart()
		run.Gauge(nil)
	end,
	Update = function(run, step, dt)
		local turn = 0
		if run.Down and run.Point then
			local pot = (ORIGIN * CFrame.new(run.Places.Pot)).Position
			local angle = math.atan2(run.Point.Z - pot.Z, run.Point.X - pot.X)
			if flat(run.Point, pot) > 0.35 then
				if step.Angle then
					-- Kladně = po směru hodin při pohledu shora, tedy doprava.
					turn = (angle - step.Angle + math.pi) % (math.pi * 2) - math.pi
				end
				step.Angle = angle
				run.Spoon = angle
			end
		else
			step.Angle = nil
		end
		run.Swirl = (run.Swirl or 0) * (1 - dt * 1.5) + turn * 0.6
		local before = math.floor(step.State.Turned / math.pi / 2)
		local mark = Crafting.StirStep(step.State, step, dt, turn)
		if math.floor(step.State.Turned / math.pi / 2) > before then
			Sounds.Play("PorciniStir", 1 + before * 0.05)
		end
		run.Rounds(step.State.Turned / (step.Rounds * math.pi * 2), math.min(step.Rounds, math.floor(step.State.Turned / math.pi / 2)) .. " / " .. step.Rounds)
		if step.State.Fast and run.Clock > (step.Warned or 0) then
			step.Warned = run.Clock + 1.5
			run.Say("Slower, it splashes out!", "Bad")
		end
		step.Note = (step.State.TooFast or 0) >= (step.State.TooSlow or 0) and "TooFast" or "TooSlow"
		return mark
	end,
}

-- Kování a šití: společné kroužky, liší se jen tím, co se při ráně děje.
local function rhythm(strike)
	return {
		Start = function(run, step)
			step.Begin, step.Next, step.Sum = run.Clock + 0.5, 1, 0 -- než přijede kamera
			step.Faults = { Early = 0, Late = 0, Missed = 0 }
			step.Spots = {}
			for index = 1, step.Count do
				step.Spots[index] = strike.Spot(run, step, index)
			end
		end,
		Press = function(run, step)
			local offset = run.Clock - step.Begin - Crafting.HitTime(step, step.Next)
			if step.Next > step.Count or offset < -0.45 then
				return -- na tenhle kroužek je ještě brzy
			end
			local mark = Crafting.HitMark(offset)
			step.Sum += mark
			if mark < 1 then
				local side = offset < 0 and "Early" or "Late"
				step.Faults[side] += 1 - mark
			end
			strike.Hit(run, step, step.Next, mark)
			run.Grade(step.Spots[step.Next], mark)
			step.Next += 1
		end,
		Update = function(run, step)
			local time = run.Clock - step.Begin
			if step.Next <= step.Count and time - Crafting.HitTime(step, step.Next) > 0.24 then
				run.Grade(step.Spots[step.Next], 0) -- kroužek propásl
				step.Faults.Missed += 1
				step.Next += 1
			end
			run.Circle(step.Next <= step.Count and step.Spots[step.Next], (Crafting.HitTime(step, step.Next) - time) / Crafting.RingSeconds)
			strike.Update(run, step)
			if step.Next > step.Count then
				run.Circle(nil)
				step.Note = "Missed"
				for side, loss in pairs(step.Faults) do
					if loss > step.Faults[step.Note] then
						step.Note = side
					end
				end
				return step.Sum / step.Count
			end
			return nil
		end,
	}
end

Acts.Strike = rhythm({
	Spot = function(run, step, index)
		-- Rány putují po kovu sem a tam.
		local across = math.sin(index * 2.1) * 1.35
		return (ORIGIN * CFrame.new(run.Places.Anvil + v(across, 0.35, math.cos(index * 1.7) * 0.25))).Position
	end,
	Hit = function(run, step, index, mark)
		run.Swing = { Start = run.Clock, Spot = step.Spots[index] }
		run.Shape = math.min(1, run.Shape + (0.35 + 0.65 * mark) / 16)
		Sounds.Play("VoiceBell", mark >= 0.75 and 0.75 or 0.55)
		run.Sparks(step.Spots[index], mark >= 1 and 14 or mark > 0 and 7 or 2)
	end,
	Update = function(run, step)
		run.Heat = math.max(0.3, run.Heat - 0.0009)
	end,
})

Acts.Stitch = rhythm({
	Spot = function(run, step, index)
		-- Stehy obíhají obrys věci.
		local angle = -math.pi / 2 + (index - 0.5) / step.Count * math.pi * 2
		return (ORIGIN * CFrame.new(run.Places.Bench + v(math.cos(angle) * 1.9, 0.5, math.sin(angle) * 1.25))).Position
	end,
	Hit = function(run, step, index, mark)
		run.Shape = math.min(1, run.Shape + 1 / step.Count)
		Sounds.Play("PorciniPick", 1.2 + index * 0.03)
		local spot, before = step.Spots[index], step.Spots[(index - 2) % step.Count + 1]
		-- Nit od minulého stehu.
		local thread = block(run.Stage, v(0.12, 0.12, (spot - before).Magnitude), CFrame.lookAt((spot + before) / 2, spot), mark >= 0.75 and rgb(255, 224, 130) or rgb(214, 90, 80))
		table.insert(run.Threads, thread)
	end,
	Update = function() end,
})

Acts.Fill = {
	Start = function(run, step)
		step.State = Crafting.FillStart()
		run.Gauge(step.What, step.Low, step.High)
	end,
	Update = function(run, step, dt)
		local mark = Crafting.FillStep(step.State, step, dt, run.Down)
		run.Level(step.State.Level, nil, step.State.Level >= step.Low and step.State.Level <= step.High)
		run.Fill = { What = step.What, Level = step.State.Level, On = run.Down }
		if run.Down and run.Clock > (step.Noise or 0) then
			step.Noise = run.Clock + 0.35
			Sounds.Play(step.What == "Quench" and "BossSplash" or "VoiceBubble", 1 + step.State.Level * 0.5)
		end
		if mark then
			run.Fill.On = false
			step.Note = step.State.Level >= 1 and "Spill" or step.State.Level > step.High and "Over" or "Under"
		end
		return mark
	end,
}

Acts.Fit = {
	Start = function(run, step)
		step.Placed = 0
		run.Split(step.Count)
	end,
	Press = function(run, _, point)
		local best, bestDistance = nil, 2
		for _, piece in ipairs(run.Fits) do
			local distance = piece.Placed and math.huge or flat(point, piece.Position)
			if distance < bestDistance then
				best, bestDistance = piece, distance
			end
		end
		run.HeldFit = best
	end,
	Drag = function(run, _, _, high)
		if run.HeldFit then
			run.HeldFit.Move(high)
		end
	end,
	Release = function(run, step, _, high)
		local piece = run.HeldFit
		run.HeldFit = nil
		if not piece then
			return
		end
		if flat(high, piece.Goal) < 1.7 then
			piece.Placed = true
			piece.Move(piece.Goal)
			step.Placed += 1
			Sounds.Play("PorciniPlace", 1 + step.Placed * 0.15)
			run.Sparks(piece.Goal, 6)
		else
			piece.Move(piece.Home)
		end
	end,
	Update = function(_, step)
		return step.Placed >= step.Count and 1 or nil
	end,
}
CraftScene.Acts = Acts

---------------------------------------------------------------- obrazovka
local function overlay(gui)
	local screen = New("ScreenGui", { Name = "Craft", ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 6, Enabled = false, Parent = gui.Parent })
	local ui = { Screen = screen }
	local scale = New("UIScale", { Name = "Scale" })
	-- Nahoře co se má dělat a tečka za každý krok.
	local head = Theme.Brassed({ Name = "Head", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.fromOffset(560, 86), Parent = screen }, 14)
	New("UIScale", { Name = "Scale", Parent = head })
	ui.Title = Theme.Label({ Name = "Title", Text = "", TextSize = 15, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 18), Parent = head })
	ui.Task = Theme.Heading({ Name = "Task", Text = "", TextSize = 25, TextColor3 = Theme.Coin, TextTruncate = Enum.TextTruncate.AtEnd, Center = true, Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -24, 0, 34), Parent = head })
	ui.Tip = Theme.Label({ Name = "Tip", Text = "", TextSize = 16, Center = true, Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 22), Parent = head })
	ui.List = New("Frame", { Name = "List", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, 10), Size = UDim2.new(1, 0, 0, 20), Parent = head }, { Theme.List("Horizontal", 9, "Center", "Center") })
	ui.Shout = Theme.Label({ Name = "Shout", Text = "", TextSize = 32, Outline = 3.5, Center = true, Position = UDim2.new(0, -100, 1, 40), Size = UDim2.new(1, 200, 0, 40), Parent = head })
	ui.Head = head

	-- Dole ukazatel tepla nebo hladiny se zeleným pásmem, nad ním kolik už je hotovo.
	local gauge = Theme.Brassed({ Name = "Gauge", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(460, 44), Visible = false, Parent = screen }, 13)
	New("UIScale", { Name = "Scale", Parent = gauge })
	local inside = New("Frame", { Name = "Inside", BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, ClipsDescendants = true, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -14), Parent = gauge }, { Theme.Corner(8, true) })
	ui.GaugeFill = New("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Parent = inside }, { Theme.Corner(8, true) })
	ui.GaugeZone = New("Frame", { Name = "Zone", BackgroundColor3 = Theme.Sets.Green.Light, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 2, Size = UDim2.fromScale(0.2, 1), Parent = inside })
	ui.GaugeMark = New("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 8, 1, 12), BackgroundColor3 = Theme.White, BorderSizePixel = 0, ZIndex = 3, Parent = inside }, { Theme.Corner(4, true), Theme.Stroke(Theme.Ink, 2, true) })
	ui.Gauge = gauge
	local done, doneFill, doneText = Theme.Bar({ Name = "Done", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -84), Size = UDim2.fromOffset(300, 28), Visible = false, Parent = screen }, Theme.Gold)
	Theme.Stroke(Theme.Brass, 2, true).Parent = done
	New("UIScale", { Name = "Scale", Parent = done })
	ui.Done, ui.DoneFill, ui.DoneText = done, doneFill, doneText

	-- Kroužek na kování a šití.
	local target = New("Frame", { Name = "Target", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = Theme.White, BackgroundTransparency = 0.55, BorderSizePixel = 0, Visible = false, Parent = screen }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Theme.Stroke(Theme.White, 4, true) })
	ui.RingStroke = Theme.Stroke(Theme.Gold, 6, true)
	ui.Ring = New("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, Parent = target }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), ui.RingStroke })
	ui.Target = target
	ui.Leave = Theme.Button({ Name = "Leave", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 66), Size = UDim2.fromOffset(110, 48), Parent = screen }, Theme.Sets.Crimson, { Text = "Leave", TextSize = 21, Radius = 16, Lip = 6 }, function()
		ui.OnLeave()
	end)
	New("UIScale", { Name = "Scale", Parent = ui.Leave })
	return ui
end

---------------------------------------------------------------- celá výroba
function CraftScene.Create(gui, action, onToggle)
	local ui = overlay(gui)
	local self = { Run = nil, Screen = ui.Screen }
	local run = nil
	local connections = {}

	local function size()
		return workspace.CurrentCamera.ViewportSize
	end
	local function cameraAt(place, what)
		local view = VIEW[place][what]
		return CFrame.lookAt((ORIGIN * CFrame.new(view[1])).Position, (ORIGIN * CFrame.new(view[2])).Position)
	end
	-- Který záběr patří ke kroku.
	local function viewOf(step)
		if not step then
			return "End"
		elseif step.Kind == "Add" and step.To == "Bench" then
			return "AddBench"
		end
		return VIEW[run.Place][step.Kind == "Fill" and step.What or step.Kind] and (step.Kind == "Fill" and step.What or step.Kind) or step.Kind
	end

	local function rescale()
		local screen = size()
		local scale = math.clamp(math.min(screen.X / 1280, screen.Y / 720), 0.5, 1.35)
		for _, item in ipairs({ ui.Head, ui.Gauge, ui.Done, ui.Leave }) do
			item.Scale.Scale = scale
		end
	end

	local function drawPage()
		for _, item in ipairs(ui.List:GetChildren()) do
			if item:IsA("GuiObject") then
				item:Destroy()
			end
		end
		for index in ipairs(run.Plan) do
			local mark, now = run.Marks[index], index == run.Index
			local color = mark and (mark >= 0.9 and Theme.Sets.Green.Light or mark >= 0.6 and Theme.Gold or Theme.Sets.Red.Light) or now and Theme.Coin or Theme.Base
			local wide = now and 20 or 15
			New("Frame", { Name = "Step" .. index, LayoutOrder = index, Size = UDim2.fromOffset(wide, wide), BackgroundColor3 = color, BorderSizePixel = 0, Parent = ui.List }, { Theme.Corner(10, true), Theme.Stroke(now and Theme.White or Theme.Brass, 2, true) })
		end
	end

	-- Co se ve scéně hýbe samo.
	local function bits(count, spot, color, speed, life, glow)
		for index = 1, count do
			local angle, lift = math.random() * math.pi * 2, 0.5 + math.random()
			local item = block(run.Stage, v(0.18, 0.18, 0.18) * (0.6 + math.random()), CFrame.new(spot), color, glow and Enum.Material.Neon or nil)
			table.insert(run.Bits, { Item = item, Speed = v(math.cos(angle), lift * 1.6, math.sin(angle)) * speed, Start = run.Clock, Life = life * (0.6 + math.random() * 0.6), From = spot, Weight = 9 })
		end
	end

	local function setupRun(where, id)
		local plan = Crafting.Plan(where, id)
		-- U ohniště platí stejná pravidla jako u kotle, jen je všechno menší a chybí hmoždíř s měchem.
		local camp = where == "Camp"
		local place = camp and "Cook" or where
		local stage = New("Folder", { Name = "CraftStage", Parent = workspace })
		run = {
			Place = place, Camp = camp, Wide = camp and 0.56 or 1, Id = id, Plan = plan, Index = 0, Marks = {}, Places = PLACES[where], Stage = stage, Clock = 0, Pieces = {}, Flights = {}, Bits = {}, Threads = {}, Fits = {},
			Ground = {}, Heat = 0.15, Shape = 0, Mixed = 0, Down = false, Swirl = 0, Camera = cameraAt(place, "Start"), View = cameraAt(place, "Start"), Notes = {},
		}
		self.Run = run
		room(stage, where)
		local meal = place == "Cook" and Cooking.Get(id)
		run.Color = meal and meal.Color
		local needs = place == "Cook" and meal.Items or Recipes.Get(id).Items
		run.Mixes = 0
		for _, step in ipairs(plan) do
			run.Mixes += step.Kind == "Add" and 1 or 0
		end

		local spots = run.Places
		CraftProps.Build("Tray", at(spots.Tray - v(0, 0.4, 0)), stage)
		run.Lids = {}
		local bellows = nil
		if not camp then
			CraftProps.Build("Mortar", at(spots.Mortar - v(0, 1, 0)), stage, 1.15)
			run.Pestle = CraftScene.Prop(CraftProps.Build("Pestle", CFrame.new(), nil), 2.7, stage)
			run.Pestle.Put(at(spots.Mortar + v(0.6, 1.1, 0)) * CFrame.Angles(0, 0, math.rad(-28)))
			bellows = CraftProps.Build("Bellows", at(spots.Bellows - v(0, 0.9, 0)) * CFrame.Angles(0, math.rad(place == "Cook" and 78 or 62), 0), stage, 1.15)
		end
		for _, item in ipairs(bellows and bellows:GetChildren() or {}) do
			if item.Name == "Lid" or item.Name == "Bag" then
				table.insert(run.Lids, { Item = item, Home = item.CFrame, Size = item.Size, Bag = item.Name == "Bag" })
			end
		end
		run.Flames = {}
		local fireAt = place == "Cook" and v(0, 0.7, 0) or spots.Furnace + v(0, 0, 0.8)
		for index = 1, 9 do
			local angle = index / 9 * math.pi * 2
			run.Flames[index] = block(stage, v(0.7, 1.2, 0.7), CFrame.new(), index % 3 == 0 and rgb(255, 226, 120) or index % 3 == 1 and rgb(255, 150, 40) or rgb(255, 92, 30), Enum.Material.Neon, Enum.PartType.Ball)
			run.Flames[index]:SetAttribute("Angle", angle)
			local cone = CraftProps.Build("Flame", CFrame.new(), stage):FindFirstChildWhichIsA("BasePart")
			if cone then
				cone.Color, cone.Material, cone.CastShadow = run.Flames[index].Color, Enum.Material.Neon, false
				cone:SetAttribute("Angle", angle)
				cone:SetAttribute("Cone", true)
				run.Flames[index]:Destroy()
				run.Flames[index] = cone
			end
		end
		run.FireAt = fireAt
		run.Light = New("PointLight", { Color = rgb(255, 150, 70), Range = 22, Brightness = 1, Parent = run.Flames[1] })

		if place == "Cook" then
			CraftProps.Build("Hearth", at(v(0, 0, 0)), stage, camp and 0.72 or 1)
			local pot = CraftProps.Build(camp and "Kettle" or "Pot", at(v(0, 0, 0)), stage)
			run.Liquid = pot:FindFirstChild("Liquid")
			local waves = CraftProps.Build("Liquid", at(v(0, 3.47, 0)), stage, run.Wide)
			for index = 1, 6 do
				local wave = waves:FindFirstChild("Wave" .. index)
				if wave then
					run.Waves = run.Waves or {}
					run.Waves[index] = { Item = wave, Home = wave.CFrame }
				end
			end
			if run.Waves then
				run.Liquid.Transparency = 1
				run.Foam = {}
				for index = 1, 16 do
					local wide = (0.22 + index % 4 * 0.09) * (camp and 0.7 or 1)
					run.Foam[index] = block(stage, v(0.12, wide, wide), CFrame.new(), rgb(255, 255, 255), nil, Enum.PartType.Cylinder)
				end
			end
			run.Ladle = CraftScene.Prop(CraftProps.Build("Ladle", CFrame.new(), nil), camp and 4.2 or 5, stage)
			run.Bubbles = {}
			for index = 1, 12 do
				run.Bubbles[index] = block(stage, v(0.4, 0.4, 0.4), CFrame.new(), rgb(255, 255, 255), nil, Enum.PartType.Ball)
			end
			run.Dish = CraftProps.Build(meal.Glass and "Bottle" or "Bowl", at(spots.Dish - v(0, 0.3, 0)), stage, meal.Glass and 1.15 or 1.35)
			run.Drink = block(stage, v(0.1, 1, 1), at(spots.Dish) * CFrame.Angles(0, 0, math.pi / 2), meal.Color, nil, Enum.PartType.Cylinder)
			run.Drink.Transparency = 1
			run.Stream = block(stage, v(1, 0.35, 0.35), at(spots.Dish), meal.Color, Enum.Material.Neon, Enum.PartType.Cylinder)
			run.Stream.Transparency = 1
		else
			CraftProps.Build("Furnace", at(spots.Furnace - v(0, 1.6, 0)), stage)
			run.Metal = plan[1].To == "Furnace"
			if run.Metal then
				CraftProps.Build("Anvil", at(spots.Anvil - v(0, 3.22, 0)), stage)
				CraftProps.Build("Barrel", at(spots.Barrel - v(0, 3, 0)), stage)
				run.Hammer = CraftScene.Prop(CraftProps.Build("Hammer", CFrame.new(), nil), 3.4, stage)
				run.Blank = block(stage, v(1.6, 0.9, 1.4), at(spots.Furnace), HEATS[1], Enum.Material.Neon)
				run.Blank.Transparency = 1
			else
				CraftProps.Build("Bench", at(spots.Bench - v(0, 2.84, 0)), stage, 1)
				CraftProps.Build("SlimeJar", at(spots.Jar - v(1.8, 0.2, 0)), stage, 0.9)
				run.Stream = block(stage, v(1, 0.4, 0.4), at(spots.Bench), rgb(126, 217, 87), nil, Enum.PartType.Cylinder)
				run.Stream.Transparency = 1
			end
			run.Piece = CraftScene.Prop(Icons.TakeModel(Icons.Gear(id, {})) or Instance.new("Model"), 4, stage)
			run.Piece.Fade(1)
		end

		-- Pára: nad kotlem pořád, nad sudem jen při kalení.
		local steamAt = block(stage, v(2.4, 0.2, 2.4), at(place == "Cook" and v(0, 3.8, 0) or (spots.Barrel + v(0, 0.1, 0))), rgb(255, 255, 255))
		steamAt.Transparency = 1
		run.Steam = New("ParticleEmitter", {
			Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(rgb(246, 244, 238)), Rate = 0, Speed = NumberRange.new(2, 4), Lifetime = NumberRange.new(1.2, 2.2), SpreadAngle = Vector2.new(14, 14),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 3) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.3, 0.62), NumberSequenceKeypoint.new(1, 1) }), Parent = steamAt,
		})

		-- Tác: suroviny z receptu a mezi nimi dvě, které tam nepatří.
		local shown, piles = {}, {}
		for _, need in ipairs(needs) do
			table.insert(piles, { need[1], math.min(3, need[2]) })
			shown[need[1]] = true
		end
		for _, decoy in ipairs(DECOYS) do
			if not shown[decoy] and #piles < #needs + 2 then
				table.insert(piles, math.random(#piles + 1), { decoy, 1 })
				shown[decoy] = true
			end
		end
		run.Piles = {}
		for index, pile in ipairs(piles) do
			local column, row = (index - 1) % 3, math.floor((index - 1) / 3)
			run.Piles[pile[1]] = { Spot = spots.Tray + v(-2.1 + column * 2.1, 0.75, -0.8 + row * 1.7), Count = pile[2] }
			run.Refill = nil
		end
		function run.Refill(item)
			local pile = run.Piles[item]
			for number = 1, pile.Count do
				local model = Icons.TakeModel(Icons.Item(item, {}))
				if model then
					local prop = CraftScene.Prop(model, run.Ground[item] and 0.8 or 1.45, stage)
					local home = at(pile.Spot + v((number - 2) * 0.32, (number - 1) * 0.12, (number % 2) * 0.35)) * CFrame.Angles(0, number * 1.7, 0)
					if run.Ground[item] then
						prop.Tint(Items.Get(item).CapColor, 0.8)
					end
					prop.Put(home, 1)
					table.insert(run.Pieces, { Id = item, Prop = prop, Home = home })
				end
			end
		end
		for item in pairs(run.Piles) do
			run.Refill(item)
		end

		------------------------------------------------ co úkony potřebují od scény
		function run.Begin()
			run.Begun = true
			task.spawn(function()
				if action("craftBegin", { Place = where, Id = id }) ~= true and self.Run == run then
					self.Close()
				end
			end)
			return true
		end
		function run.Say(text, tone)
			ui.Shout.Text, ui.Shout.Visible = text, true
			ui.Shout.TextColor3 = tone == "Bad" and Theme.Sets.Red.Light or Theme.Sets.Green.Light
			run.Quiet = run.Clock + 1.6
			Motion.Bump(ui.Shout, 0.15)
		end
		function run.Splash(target, color)
			local spot = (ORIGIN * CFrame.new(target)).Position
			Sounds.Play(place == "Cook" and "PorciniPlop" or "PorciniPlace", Sounds.Vary(0.15))
			bits(9, spot, place == "Cook" and run.Liquid.Color:Lerp(rgb(255, 255, 255), 0.3) or color, 4.5, 0.6)
			run.Ripple = run.Clock
		end
		function run.Dust(spot, color)
			bits(6, spot, color, 3, 0.5)
		end
		function run.Sparks(spot, count)
			bits(count, spot, rgb(255, 214, 110), 9, 0.45, true)
		end
		function run.Gauge(what, low, high)
			ui.Gauge.Visible = what ~= nil
			if what then
				ui.GaugeZone.Position, ui.GaugeZone.Size = UDim2.fromScale(low, 0), UDim2.fromScale(high - low, 1)
				ui.GaugeFill.BackgroundColor3 = what == "Heat" and rgb(255, 138, 46) or what == "Quench" and rgb(92, 176, 226) or what == "Glue" and rgb(126, 217, 87) or run.Color
			end
		end
		function run.Level(level, share, inside)
			ui.GaugeFill.Size = UDim2.fromScale(level, 1)
			ui.GaugeMark.Position = UDim2.fromScale(level, 0.5)
			ui.GaugeZone.BackgroundTransparency = inside and 0.2 or 0.5
			if share then
				run.Rounds(share, math.floor(math.clamp(share, 0, 1) * 100) .. " %")
			end
		end
		function run.Rounds(share, text)
			ui.Done.Visible = true
			Theme.Fill(ui.DoneFill, math.clamp(share, 0, 1))
			ui.DoneText.Text = text
		end
		function run.Circle(spot, left)
			ui.Target.Visible = spot ~= nil and spot ~= false
			if ui.Target.Visible then
				local place2d = CraftScene.Project(run.Camera, size(), spot)
				ui.Target.Position = UDim2.fromOffset(place2d.X, place2d.Y)
				ui.Target.Visible = left < 1
				local wide = 46 + 120 * math.max(0, left)
				ui.Ring.Size = UDim2.fromOffset(wide, wide)
				ui.RingStroke.Color = math.abs(left) < 0.12 and Theme.Sets.Green.Light or Theme.Gold
			end
		end
		function run.Grade(_, mark)
			run.Say(mark >= 1 and "Perfect!" or mark >= 0.7 and "Good" or mark > 0 and "Sloppy" or "Miss", mark >= 0.7 and "Good" or "Bad")
		end
		-- Rozloží hotovou věc na kusy podle výšky, každý se musí dotáhnout na svůj stín.
		function run.Split(count)
			run.Piece.Fade(1)
			for _, thread in ipairs(run.Threads) do
				thread:Destroy()
			end
			if run.Blank then
				run.Blank.Transparency = 1
			end
			local center = at((run.Places.Anvil or run.Places.Bench) + v(0, 0.55, 0))
			local lay = center * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, 0, math.rad(-90))
			local ghost = CraftScene.Prop(Icons.TakeModel(Icons.Gear(id, {})) or Instance.new("Model"), 4.6, stage)
			ghost.Tint(rgb(20, 24, 30), 1)
			ghost.Put(lay)
			ghost.Fade(0.62)
			run.Ghost = ghost
			local whole = CraftScene.Prop(Icons.TakeModel(Icons.Gear(id, {})) or Instance.new("Model"), 4.6, stage)
			whole.Put(lay)
			table.sort(whole.Parts, function(a, b)
				return a.Frame.Position.Y < b.Frame.Position.Y
			end)
			run.Whole = whole
			local each = math.max(1, math.ceil(#whole.Parts / count))
			for index = 1, count do
				local group, middle = {}, Vector3.zero
				for number = (index - 1) * each + 1, math.min(#whole.Parts, index * each) do
					table.insert(group, whole.Parts[number].Item)
					middle += whole.Parts[number].Item.CFrame.Position
				end
				local goal = #group > 0 and middle / #group or center.Position
				local homes = {}
				for number, item in ipairs(group) do
					homes[number] = CFrame.new(-goal) * item.CFrame
				end
				local piece = { Goal = goal, Home = at((run.Places.Anvil or run.Places.Bench) + v(({ -4.6, 3.4, -0.6 })[(index - 1) % 3 + 1], 0.4, ({ 2.2, 3, 4.4 })[(index - 1) % 3 + 1])).Position }
				function piece.Move(position)
					piece.Position = position
					for number, item in ipairs(group) do
						item.CFrame = CFrame.new(position) * homes[number]
					end
				end
				piece.Move(piece.Home)
				table.insert(run.Fits, piece)
			end
		end
	end

	local function nextStep()
		run.Index += 1
		ui.Gauge.Visible, ui.Done.Visible, ui.Target.Visible = false, false, false
		run.Fill, run.Pump = nil, false
		local step = run.Plan[run.Index]
		drawPage()
		run.View = cameraAt(run.Place, viewOf(step))
		if not step then
			return
		end
		ui.Task.Text, ui.Tip.Text = step.Text, step.Tip
		Motion.Bump(ui.Task, 0.08)
		Acts[step.Kind].Start(run, step)
	end

	-- Hotová věc vyletí nad stůl, otáčí se v paprscích a všechno rozdělané kolem zmizí, aby na ni bylo dobře vidět.
	local function present()
		run.Glory = run.Clock
		for _, prop in ipairs({ run.Piece or false, run.Ghost or false, run.Whole or false, run.Hammer or false, run.Ladle or false }) do
			if prop then
				prop.Fade(1)
			end
		end
		for _, item in ipairs({ run.Blank or false, run.Stream or false }) do
			if item then
				item.Transparency = 1
			end
		end
		for _, thread in ipairs(run.Threads) do
			thread:Destroy()
		end
		if run.Dish then
			run.Drink.Transparency = 1
			run.Dish:Destroy()
		end
		run.Steam.Rate = 0
		local cook = run.Place == "Cook"
		run.Trophy = CraftScene.Prop(Icons.TakeModel(cook and Icons.Item(run.Id, {}) or Icons.Gear(run.Id, {})) or Instance.new("Model"), cook and 3.2 or 4.6, run.Stage)
		run.Flip = not cook and Equipment.Bases[run.Id].Kind == "Shield"
		run.Rays = {}
		for index = 1, 12 do
			local ray = block(run.Stage, v(0.16 + index % 2 * 0.22, 4.4, 0.05), CFrame.new(), rgb(255, 222, 140), Enum.Material.Neon)
			ray.CastShadow = false
			run.Rays[index] = ray
		end
		local lamp = block(run.Stage, v(0.2, 0.2, 0.2), at(TROPHY[run.Place] + v(0.6, 1.6, 3.4)), rgb(255, 255, 255))
		lamp.Transparency = 1
		New("PointLight", { Color = rgb(255, 246, 226), Range = 11, Brightness = 0.7, Parent = lamp })
	end

	local function finish()
		run.Ended = true
		ui.Head.Visible, ui.Leave.Visible = false, false
		present()
		local mine = run
		task.spawn(function()
			local result = action("craftFinish", run.Marks)
			if self.Run ~= mine then
				return
			end
			if type(result) ~= "table" then
				self.Close()
				return
			end
			self.Result(result)
		end)
	end

	-- Hodnocení: stupeň a hvězdy, známka za každý krok a nejvýš dvě rady, co příště zlepšit.
	function self.Result(result)
		local plan, marks = run.Plan, run.Marks
		local rows = math.min(30, 270 / #plan)
		local advice = Crafting.Advice(plan, marks, run.Notes, 2)
		local tipsAt = 190 + rows * #plan
		local tall = tipsAt + 34 + math.max(1, #advice) * 44 + 84
		local card = Theme.Brassed({ Name = "Result", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -36, 0.5, 0), Size = UDim2.fromOffset(470, tall), ZIndex = 10, Parent = ui.Screen }, 18)
		local screen = size()
		New("UIScale", { Name = "Scale", Scale = math.clamp(math.min(screen.X / 1280, screen.Y / (tall + 50)), 0.4, 1.35), Parent = card })
		run.Card = card
		Theme.Heading({ Name = "Tier", Text = Crafting.Tiers[result.Tier], TextSize = 40, TextColor3 = result.Tier >= 3 and Theme.Coin or Theme.White, Center = true, Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 48), Parent = card })
		for index = 1, 4 do
			local star = Icons.Model("IconStar", { Name = "Star" .. index, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (index - 2.5) * 54, 0, 88), Size = UDim2.fromOffset(50, 50), Parent = card })
			star.ImageTransparency, star.ImageColor3 = index <= result.Tier and 0 or 0.7, index <= result.Tier and rgb(255, 255, 255) or rgb(70, 84, 80)
			if index <= result.Tier then
				Motion.PopIn(star, index * 0.15)
			end
		end
		local base = Equipment.Bases[run.Id]
		local name = result.Id and result.Count .. "x " .. Items.Get(result.Id).Name or base.Name:sub(1, 1):upper() .. base.Name:sub(2)
		Theme.Label({ Name = "What", Text = name, TextSize = 21, Center = true, Position = UDim2.fromOffset(0, 116), Size = UDim2.new(1, 0, 0, 26), Parent = card })
		local goal = Crafting.NextTier(result.Tier)
		local score = math.floor(result.Score * 100)
		Theme.Label({ Name = "Score", Text = score .. " %" .. (goal and ", " .. Crafting.Tiers[result.Tier + 1] .. " needs " .. goal .. " %" or ""), TextSize = 16, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(0, 142), Size = UDim2.new(1, 0, 0, 22), Parent = card })
		New("Frame", { Name = "Line", BackgroundColor3 = Theme.Track, BorderSizePixel = 0, Position = UDim2.fromOffset(20, 174), Size = UDim2.new(1, -40, 0, 2), Parent = card })
		for index, step in ipairs(plan) do
			local mark = math.clamp(marks[index], 0, 1)
			local color = mark >= Crafting.Flawless and Theme.Sets.Green.Light or mark >= 0.7 and Theme.Coin or mark >= 0.4 and rgb(240, 160, 80) or Theme.Sets.Red.Light
			local row = New("Frame", { Name = "Row" .. index, BackgroundTransparency = 1, Position = UDim2.fromOffset(26, 182 + (index - 1) * rows), Size = UDim2.new(1, -52, 0, rows), Parent = card })
			Theme.Label({ Name = "Step", Text = step.Text, TextSize = math.min(16, rows * 0.62), TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -170, 1, 0), Parent = row })
			local track = New("Frame", { Name = "Track", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -160, 0.5, 0), Size = UDim2.fromOffset(88, 9), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = row }, { Theme.Corner(5, true) })
			New("Frame", { Name = "Fill", Size = UDim2.fromScale(math.max(0.06, mark), 1), BackgroundColor3 = color, BorderSizePixel = 0, Parent = track }, { Theme.Corner(5, true) })
			Theme.Label({ Name = "Word", Text = Crafting.Word(mark), TextSize = math.min(16, rows * 0.62), TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 64, 1, 0), Parent = row })
		end
		local tips = New("Frame", { Name = "Tips", Position = UDim2.fromOffset(20, tipsAt + 4), Size = UDim2.new(1, -40, 0, 30 + math.max(1, #advice) * 44), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = card }, { Theme.Corner(12, true) })
		Theme.Label({ Name = "Head", Text = #advice > 0 and "Next time" or "Flawless work", TextSize = 18, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 22), Parent = tips })
		if #advice == 0 then
			Theme.Text({ Name = "Tip1", Text = "Every step was perfect. There is nothing to improve.", TextSize = 16, TextColor3 = Theme.White, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 40), Parent = tips })
		end
		for index, tip in ipairs(advice) do
			Theme.Text({ Name = "Tip" .. index, Text = tip.Text, TextSize = 16, TextColor3 = Theme.White, Position = UDim2.fromOffset(14, 30 + (index - 1) * 44), Size = UDim2.new(1, -28, 0, 40), Parent = tips })
		end
		Theme.Button({ Name = "Ok", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(200, 48), Parent = card }, Theme.Sets.Green, { Text = "Take it", TextSize = 23, Radius = 14, Lip = 5 }, self.Close)
		Sounds.Play(result.Tier >= 3 and "NewMushroom" or "QuestDone")
		Motion.PopIn(card, 0.5)
	end

	---------------------------------------------------------------- každý snímek
	local function animate(dt)
		local clock, spots = run.Clock, run.Places
		-- Kamera plynule přejíždí k tomu, co se zrovna dělá.
		run.Camera = run.Camera:Lerp(run.View, 1 - math.exp(-dt * (run.Clock < 1.2 and 3.4 or 5)))
		if run.Glory then
			local since = clock - run.Glory
			local up = math.min(1, since / 0.7)
			up = 1 - (1 - up) ^ 3
			local goal = TROPHY[run.Place]
			local spot = goal - v(0, 2 * (1 - up), 0) + v(0, math.sin(since * 1.8) * 0.1, 0)
			-- Štít má líc na druhé straně než meč.
			run.Trophy.Put(at(spot) * CFrame.Angles(0, math.sin(since * 0.9) * 0.75 + (run.Flip and math.pi or 0), 0), 0.5 + up * 0.5)
			local back = CFrame.lookAt(at(goal).Position, run.Camera.Position) * CFrame.new(0, 0, 2.2)
			for index, ray in ipairs(run.Rays) do
				ray.Transparency = 1 - up * (index % 2 == 0 and 0.2 or 0.12)
				ray.CFrame = back * CFrame.Angles(0, 0, index / 12 * math.pi * 2 + since * 0.25) * CFrame.new(0, 3.4, 0)
			end
			if clock > (run.Glitter or 0) then
				run.Glitter = clock + 0.16
				bits(1, at(goal + v(math.sin(clock * 7) * 1.8, math.cos(clock * 5) * 1.5, 0.6)).Position, rgb(255, 232, 160), 1.2, 0.8, true)
			end
		end
		-- Oheň podle tepla.
		for index, flame in ipairs(run.Flames) do
			local angle = flame:GetAttribute("Angle")
			local flicker = 0.75 + 0.25 * math.sin(clock * (9 + index) + index * 2)
			local tall = (0.5 + run.Heat * 1.9) * flicker
			local wide = run.Place == "Cook" and 1.9 or 0.95
			flame.Size = v(0.5 + run.Heat * 0.5, tall, 0.5 + run.Heat * 0.5)
			local reach = wide * (index % 2 == 0 and 1 or 0.5)
			if flame:GetAttribute("Cone") then
				-- Kužely u kotle olizují dno dokola, ve výhni stojí na uhlí.
				reach = run.Place == "Cook" and (index % 2 == 0 and 2.55 or 2) * run.Wide or reach
				tall *= 1.15
				flame.Size = v(0.75 + run.Heat * 0.45, tall, 0.75 + run.Heat * 0.45)
				flame.CFrame = at(run.FireAt + v(math.cos(angle) * reach, tall * 0.5 - 0.35, math.sin(angle) * reach)) * CFrame.Angles(math.sin(clock * 5 + index) * 0.14, index, math.cos(clock * 4 + index) * 0.14)
			else
				flame.CFrame = at(run.FireAt + v(math.cos(angle) * reach, tall * 0.4, math.sin(angle) * reach))
			end
		end
		run.Light.Brightness = (0.35 + run.Heat * 1.1) * (run.Camp and 2 or 1)
		if run.Camp and run.Pump and clock > (run.Blown or 0) then
			run.Blown = clock + 0.09 -- jak hráč fouká, lítají jiskry
			bits(1, at(v(math.sin(clock * 9) * 1.2, 1, math.cos(clock * 7) * 1.2)).Position, rgb(255, 170, 70), 2.6, 0.7, true)
		end
		-- Měch se stlačuje, dokud hráč drží.
		run.Squeeze = (run.Squeeze or 0) + ((run.Pump and 0.5 + 0.5 * math.sin(clock * 11) or 0) - (run.Squeeze or 0)) * math.min(1, dt * 14)
		for _, lid in ipairs(run.Lids) do
			lid.Item.CFrame = lid.Home * CFrame.new(0, -run.Squeeze * (lid.Bag and 0.3 or 0.6), 0)
			if lid.Bag then
				lid.Item.Size = lid.Size * v(1 + run.Squeeze * 0.12, 1 - run.Squeeze * 0.55, 1)
			end
		end
		-- Suroviny, které hráč pustil, se vracejí na místo.
		for _, piece in ipairs(run.Pieces) do
			if piece.Home and piece ~= run.Held then
				piece.Prop.Put(piece.Prop.At:Lerp(piece.Home, math.min(1, dt * 12)), 1)
			end
		end
		for index = #run.Flights, 1, -1 do
			local flight = run.Flights[index]
			local t = math.min(1, (clock - flight.Start) / flight.Seconds)
			flight.Prop.Put(CFrame.new(flight.From:Lerp(flight.To, t) + v(0, math.sin(t * math.pi) * 1.1, 0)) * CFrame.Angles(t * 5, t * 3, 0), 1 - t * 0.45)
			if t >= 1 then
				flight.Done()
				flight.Prop.Destroy()
				table.remove(run.Flights, index)
			end
		end
		for index = #run.Bits, 1, -1 do
			local item = run.Bits[index]
			local t = clock - item.Start
			if t > item.Life then
				item.Item:Destroy()
				table.remove(run.Bits, index)
			else
				item.Item.CFrame = CFrame.new(item.From + item.Speed * t - v(0, item.Weight * t * t, 0)) * CFrame.Angles(t * 8, t * 6, 0)
				item.Item.Transparency = (t / item.Life) ^ 2
			end
		end

		if run.Place == "Cook" then
			local share = run.Mixed / math.max(1, run.Mixes)
			local color = rgb(120, 170, 200):Lerp(run.Color, share)
			run.Liquid.Color = run.Liquid.Color:Lerp(color, math.min(1, dt * 3))
			local wobble = run.Ripple and math.max(0, 1 - (clock - run.Ripple) * 2) or 0
			run.Liquid.CFrame = at(v(0, 3.42 + math.sin(clock * 20) * wobble * 0.08, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			run.Whirl = (run.Whirl or 0) + run.Swirl * dt * 14
			run.Steam.Rate = 5 + run.Heat * 16
			if run.Waves then
				-- Po hozené surovině běží od středu vlna, při míchání se uprostřed udělá vír, ve varu se hladina třese.
				local since, spin = run.Ripple and clock - run.Ripple or 9, math.min(1, math.abs(run.Swirl) * 1.6)
				run.Spin = (run.Spin or 0) + (spin - (run.Spin or 0)) * math.min(1, dt * 4)
				for index, wave in ipairs(run.Waves) do
					local out = (index - 0.5) * 0.4 * run.Wide
					local high = math.sin(clock * 2.2 + index * 1.1) * 0.03 + math.max(0, run.Heat - 0.6) * 0.22 * math.sin(clock * (13 + index) + index * 2)
					high += since < 1.3 and math.sin(since * 13 - out * 4.4) * 0.17 * (1 - since / 1.3) or 0
					high += run.Spin * (-0.36 * math.exp(-out * out * 0.8) + 0.12 * out / 2.3)
					wave.Item.CFrame = at(v(0, 3.47 + high, 0)) * CFrame.Angles(0, -run.Whirl * (1.5 - out * 0.35) * 0.5, 0) * (at(v(0, 3.47, 0)):Inverse() * wave.Home)
					wave.Item.Color = run.Liquid.Color:Lerp(rgb(255, 255, 255), index % 2 * 0.07)
				end
				for index, foam in ipairs(run.Foam) do
					local out = (0.5 + index * 7 % 10 / 10 * 1.5) * run.Wide
					local angle = index * 2.4 + run.Whirl * (1.5 - out * 0.35) * 0.5
					foam.Color = run.Liquid.Color:Lerp(rgb(255, 246, 224), 0.55)
					foam.Transparency = run.Mixed > 0 and 0 or 1
					foam.CFrame = at(v(math.cos(angle) * out, 3.54 + run.Spin * (-0.36 * math.exp(-out * out * 0.8) + 0.05 * out), math.sin(angle) * out)) * CFrame.Angles(0, 0, math.pi / 2)
				end
			end
			for index, bubble in ipairs(run.Bubbles) do
				local life = (clock * (0.5 + run.Heat * 1.4) + index * 0.37) % 1
				local angle, reach = index * 2.4 + run.Whirl, (0.4 + index % 4 * 0.5) * run.Wide
				local wide = math.max(0.02, (run.Heat - 0.3) * 0.95 * run.Wide) * math.sin(life * math.pi) * (0.7 + index % 3 * 0.25)
				bubble.Size = v(wide, wide, wide)
				bubble.Color = run.Liquid.Color:Lerp(rgb(255, 255, 255), 0.45)
				bubble.CFrame = at(v(math.cos(angle) * reach, 3.46 + life * 0.18, math.sin(angle) * reach))
			end
			-- Vařečka: míchá, nebo při nalévání nabírá nad miskou.
			local fill = run.Fill
			if fill then
				local tilt = fill.On and 62 or 18
				run.LadleTilt = (run.LadleTilt or 18) + (tilt - (run.LadleTilt or 18)) * math.min(1, dt * 9)
				run.Ladle.Put(at(spots.Dish + v(0.4, 5.2, -0.2)) * CFrame.Angles(0, 0, math.rad(-run.LadleTilt)) * CFrame.new(0, 1.4, 0))
				run.Stream.Transparency = fill.On and 0 or 1
				run.Stream.Size = v(3.1, 0.3, 0.3)
				run.Stream.CFrame = at(spots.Dish + v(0, 1.9, 0)) * CFrame.Angles(0, 0, math.pi / 2)
				local glass = Cooking.Get(run.Id).Glass
				local tall = math.max(0.08, fill.Level * (glass and 2 or 1.35))
				run.Drink.Transparency = fill.Level > 0.02 and 0 or 1
				if glass then
					run.Drink.Size = v(tall, 1.9, 1.9)
					run.Drink.CFrame = at(spots.Dish + v(0, tall / 2 - 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2)
				else
					-- V misce je vidět jen hladina, s výškou se rozšiřuje.
					local wide = 1.7 + math.sqrt(fill.Level) * 2
					run.Drink.Size = v(0.12, wide, wide)
					run.Drink.CFrame = at(spots.Dish + v(0, 0.35 + fill.Level * 1.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
				end
			elseif not run.Ended then
				local angle = run.Spoon or 0.6
				run.Ladle.Put(at(v(math.cos(angle) * 1.1 * run.Wide, run.Camp and 4.9 or 5.2, math.sin(angle) * 1.1 * run.Wide)) * CFrame.Angles(math.sin(angle) * 0.3, 0, -math.cos(angle) * 0.3))
			end
			return
		end

		-- Kovárna.
		local step = run.Plan[run.Index]
		local kind = step and step.Kind
		if run.Metal then
			local glow = CraftScene.Glow(run.Heat)
			local fill = run.Fill
			local flatten = v(1.6, 0.9, 1.4):Lerp(v(4.1, 0.28, 0.95), run.Shape)
			if fill then
				-- Hotový tvar se noří do sudu a chladne do skutečných barev.
				run.Blank.Transparency = 1
				run.Piece.Fade(0)
				run.Piece.Tint(glow, math.max(0, 1 - fill.Level * 1.15), fill.Level < 0.5)
				run.Steam.Rate = fill.On and 60 or 0
				run.Dip = (run.Dip or 0) + ((fill.On and 1 or 0) - (run.Dip or 0)) * math.min(1, dt * 8)
				local type = Equipment.Bases[run.Id].Type
				local down = (type == "Sword" or type == "Daggers" or type == "Spear") and math.rad(-135) or 0 -- čepelí napřed
				run.Hammer.Fade(1)
				run.Piece.Put(at(spots.Barrel + v(0, 3.6 - run.Dip * 2.4, 0)) * CFrame.Angles(0, 0, down))
				if fill.On then
					bits(1, (ORIGIN * CFrame.new(spots.Barrel + v(0, 0.3, 0))).Position, rgb(236, 244, 248), 3.4, 0.9)
				end
			elseif kind == "Strike" then
				run.Blank.Transparency = 0
				run.Blank.Color, run.Blank.Size = glow, flatten
				run.Blank.CFrame = at(spots.Anvil + v(0, flatten.Y / 2, 0))
				local swing = run.Swing
				local t = swing and (clock - swing.Start) / 0.22 or 1
				local spot = swing and t < 1 and swing.Spot or step.Spots[math.min(step.Next, step.Count)]
				local lift = t < 1 and (1 - math.sin(math.min(1, t) * math.pi)) * 2.4 or 2.4
				run.Hammer.Put(CFrame.new(spot + v(0, 0.75 + lift, 0)) * CFrame.Angles(math.rad(lift * 12), 0, 0))
				run.Hammer.Fade(0)
			elseif kind == "Heat" or kind == "Add" then
				run.Hammer.Fade(1)
				run.Blank.Transparency = run.Mixed > 0 and 0 or 1
				run.Blank.Color, run.Blank.Size = glow, flatten * 0.62
				run.Blank.CFrame = at(spots.Furnace + v(0, 0.35, 0.9))
			elseif kind == "Fit" then
				run.Hammer.Fade(1)
				run.Piece.Fade(1)
			end
		else
			local fill = run.Fill
			if kind == "Stitch" or fill then
				run.Piece.Fade(kind == "Stitch" and 0.55 - run.Shape * 0.55 or 0)
				run.Piece.Put(at(spots.Bench + v(0, 0.35, 0)) * CFrame.Angles(math.rad(-90), 0, 0), 0.78)
			end
			run.Stream.Transparency = fill and fill.On and 0 or 1
			if fill then
				run.Stream.Size = v(2.6, 0.4, 0.4)
				run.Stream.CFrame = at(spots.Bench + v(math.sin(clock * 3) * 1.2, 1.6, 0)) * CFrame.Angles(0, 0, math.pi / 2)
				run.Piece.Tint(rgb(126, 217, 87), fill.Level * 0.25)
			end
		end
	end

	function self.Step(dt)
		if not run then
			return
		end
		run.Clock += dt
		if run.Quiet and run.Clock > run.Quiet then
			run.Quiet, ui.Shout.Visible = nil, false
		end
		local step = run.Plan[run.Index]
		if step and not run.Ended and run.Clock > (run.Rest or 0) then
			local mark = Acts[step.Kind].Update(run, step, dt)
			if mark then
				run.Marks[run.Index] = mark
				run.Notes[run.Index] = step.Note
				run.Held, run.Down = nil, false
				if step.Kind ~= "Add" and step.Kind ~= "Fit" and step.Kind ~= "Grind" then
					run.Say(mark >= 0.92 and "Perfect!" or mark >= 0.7 and "Nice" or mark >= 0.4 and "It will do" or "Oh well...", mark >= 0.7 and "Good" or "Bad")
				end
				Sounds.Play("GuideDone", 0.9 + mark * 0.3)
				run.Rest = run.Clock + 0.35
				nextStep()
				if not run.Plan[run.Index] then
					finish()
				end
			end
		end
		animate(dt)
	end

	---------------------------------------------------------------- ovládání
	-- screen = bod na obrazovce. Down při stisku, Move při pohybu, Up při puštění.
	function self.Pointer(what, screen)
		local step = run and not run.Ended and run.Plan[run.Index]
		if not step or run.Clock <= (run.Rest or 0) then
			if run and what == "Up" then
				run.Down = false
			end
			return
		end
		local act = Acts[step.Kind]
		local low = CraftScene.Reach(run.Camera, size(), screen, ORIGIN.Position.Y + (step.Kind == "Stir" and 3.4 or step.Kind == "Fit" and 3.5 or run.Places.Tray.Y + 0.5))
		function run.Aim(height)
			return CraftScene.Reach(run.Camera, size(), screen, height)
		end
		local high = CraftScene.Reach(run.Camera, size(), screen, ORIGIN.Position.Y + LIFT)
		run.Point = low
		if what == "Down" then
			run.Down = true
			if act.Press then
				act.Press(run, step, low, high)
			end
		elseif what == "Up" then
			run.Down = false
			if act.Release then
				act.Release(run, step, low, high)
			end
		elseif run.Down and act.Drag then
			act.Drag(run, step, low, high)
		end
	end

	local function isPress(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	local function pointOf(input)
		local inset = GuiService:GetGuiInset()
		return Vector2.new(input.Position.X + inset.X, input.Position.Y + inset.Y)
	end

	local function freeze(on)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			root.Anchored = on
		end
	end

	function self.Open(place, id)
		if run then
			return
		end
		setupRun(place, id)
		rescale()
		ui.Title.Text = place ~= "Forge" and Cooking.Get(id).Name or Equipment.Bases[id].Name:sub(1, 1):upper() .. Equipment.Bases[id].Name:sub(2)
		ui.Shout.Visible = false
		ui.Head.Visible, ui.Leave.Visible = true, true
		ui.Screen.Enabled = true
		onToggle("Craft")
		freeze(true)
		local camera = workspace.CurrentCamera
		run.Before = { camera.CameraType, camera.FieldOfView }
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, FOV
		connections = {
			RunService.RenderStepped:Connect(function(dt)
				if run then
					-- Kamera se nastavuje pokaždé, protože ji můžou hýbat i jiné efekty.
					workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
					workspace.CurrentCamera.CFrame, workspace.CurrentCamera.FieldOfView = run.Camera, FOV
					self.Step(math.min(dt or 0, 0.1))
				end
			end),
			UserInputService.InputBegan:Connect(function(input, processed)
				if not processed and isPress(input) then
					self.Pointer("Move", pointOf(input))
					self.Pointer("Down", pointOf(input))
				elseif not processed and input.KeyCode == Enum.KeyCode.Space then
					self.Pointer("Down", UserInputService:GetMouseLocation())
				end
			end),
			UserInputService.InputChanged:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
					self.Pointer("Move", pointOf(input))
				end
			end),
			UserInputService.InputEnded:Connect(function(input)
				if isPress(input) then
					self.Pointer("Up", pointOf(input))
				elseif input.KeyCode == Enum.KeyCode.Space then
					self.Pointer("Up", UserInputService:GetMouseLocation())
				end
			end),
		}
		nextStep()
	end

	function self.Close()
		if not run then
			return
		end
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		connections = {}
		local camera = workspace.CurrentCamera
		camera.CameraType, camera.FieldOfView = run.Before[1], run.Before[2]
		if run.Card then
			run.Card:Destroy()
		end
		run.Stage:Destroy()
		local begun, ended = run.Begun, run.Ended
		run, self.Run = nil, nil
		ui.Screen.Enabled = false
		freeze(false)
		if begun and not ended then
			action("craftCancel")
		end
		onToggle(nil)
	end

	-- Odchod uprostřed práce: poprvé jen varuje, že suroviny propadnou.
	function ui.OnLeave()
		if run and run.Begun and not run.Ended and not run.Asked then
			run.Asked = true
			run.Say("Leave now and you lose the ingredients. Press again", "Bad")
			return
		end
		self.Close()
	end

	return self
end

return CraftScene
