-- Staví zvláštní místa v krajích (Wonders). Volá ho WorldBuilder a půjčuje mu své nástroje (kit).
local WonderBuilder = {}

local v, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local CYLINDER, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UP = CFrame.Angles(0, 0, math.pi / 2) -- položený válec postaví na výšku
local WOOD, WOOD2, STONE, DARK = rgb(150, 112, 76), rgb(112, 80, 54), rgb(150, 150, 158), rgb(70, 64, 72)

return function(kit)
	local create, part, surface = kit.create, kit.part, kit.surface

	local function ground(x, z)
		return CFrame.new(x, surface(x, z), z)
	end

	-- Díl zadaný vzhledem ke středu místa.
	local function at(site, x, y, z, yaw)
		return site * CFrame.new(x, y, z) * CFrame.Angles(0, yaw or 0, 0)
	end

	local function light(parent, color, range, bright)
		local item = Instance.new("PointLight")
		item.Color, item.Range, item.Brightness, item.Parent = color, range, bright or 1.2, parent
	end

	local function disc(parent, cframe, radius, height, color, material, extra)
		local properties = { Shape = CYLINDER, Size = v(height, radius * 2, radius * 2), CFrame = cframe * UP, Color = color, Material = material or M.Slate }
		for name, value in pairs(extra or {}) do
			properties[name] = value
		end
		return part(parent, properties)
	end

	local function tag(item, name, attributes)
		for key, value in pairs(attributes or {}) do
			item:SetAttribute(key, value)
		end
		kit.tag(item, name)
		return item
	end

	-- Model na zemi. Rostliny, stromy a kameny jdou stejně jako v okolní krajině sebrat a vytěžit.
	local function put(parent, spot, asset, x, z, scale, yaw, options)
		options = options or {}
		local where = ground(spot.X + x, spot.Z + z) * CFrame.new(0, options.Lift or -0.2, 0) * CFrame.Angles(0, yaw or 0, 0)
		local model = create(kit.models, asset, where, { Parent = parent, Scale = scale or 1, Colors = options.Colors })
		if not options.Keep then
			kit.nature(model, asset, spot.Zone, where, scale or 1)
		end
		return model
	end

	local function steam(parent, cframe, size, rate, color)
		local source = part(parent, { Name = "Steam", Size = size, CFrame = cframe, Transparency = 1, CanCollide = false, CanQuery = false })
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
		emitter.Rate, emitter.Color = rate, ColorSequence.new(color or rgb(255, 255, 255))
		emitter.Lifetime, emitter.Speed = NumberRange.new(3, 5), NumberRange.new(2, 4)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) })
		emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
		emitter.Parent = source
	end

	local function campfire(parent, where, scale)
		for index = 1, 9 do
			local angle = index / 9 * math.pi * 2
			part(parent, { Name = "Stone", Size = v(1.3, 1, 1) * scale, CFrame = where * CFrame.new(math.cos(angle) * 2.6 * scale, 0.3, math.sin(angle) * 2.6 * scale) * CFrame.Angles(0.2, -angle, 0), Color = STONE, Material = M.Slate })
		end
		for index = 1, 4 do
			part(parent, { Name = "Log", Shape = CYLINDER, Size = v(3.6, 0.6, 0.6) * scale, CFrame = where * CFrame.Angles(0, index * 1.6, 0) * CFrame.new(0.5, 0.8 * scale, 0) * CFrame.Angles(0, 0, 0.7), Color = WOOD2 })
		end
		local flame = part(parent, { Name = "Flame", Shape = BALL, Size = v(2, 2, 2) * scale, CFrame = where * CFrame.new(0, 1.4 * scale, 0), Color = rgb(255, 140, 46), Material = M.Neon, CanCollide = false, CastShadow = false })
		local fire = Instance.new("Fire")
		fire.Size, fire.Heat, fire.Parent = 7 * scale, 10, flame
		light(flame, flame.Color, 34, 1.8)
	end

	-- Poklad: truhla, nebo hnízdo s vejcem. Hlídá ho WonderService, každý hráč ho může vzít jednou za den.
	local function loot(parent, spot, where, name)
		local info = kit.Wonders.Kinds[spot.Kind].Loot
		local anchor
		if info.Chest then
			local chest = part(parent, { Name = "Chest", Size = v(4.6, 3.6, 3.2), CFrame = where * CFrame.new(0, 1.7, 0), Transparency = 1 })
			tag(chest, "Chest")
			anchor = kit.prompt(chest, chest.CFrame, v(4, 3, 3), "WonderPrompt", "Open", name or "Forgotten chest")
		else
			for ring = 1, 12 do
				local turn = ring / 12 * math.pi * 2
				part(parent, { Name = "Nest", Size = v(1.7, 1, 0.6), CFrame = where * CFrame.new(math.cos(turn) * 1.8, 0.5, math.sin(turn) * 1.8) * CFrame.Angles(0.2, -turn + math.pi / 2, ring % 2 * 0.4 - 0.2), Color = ring % 2 == 0 and rgb(140, 104, 68) or rgb(112, 82, 54) })
			end
			local egg = part(parent, { Name = "Egg", Shape = BALL, Size = v(1.6, 1.6, 1.6), CFrame = where * CFrame.new(0, 1, 0), Color = kit.EggColor(info.Egg), Material = M.SmoothPlastic, CanCollide = false })
			anchor = kit.prompt(parent, egg.CFrame * CFrame.new(0, 0.6, 0), v(2, 2, 2), "WonderPrompt", "Look inside", name or "Nest")
		end
		anchor:FindFirstChildOfClass("ProximityPrompt"):SetAttribute("Wonder", spot.Id)
	end

	local function sign(parent, where, lines, wide)
		part(parent, { Name = "Post", Size = v(0.7, 6, 0.7), CFrame = where * CFrame.new(0, 2.4, 0), Color = WOOD2 })
		part(parent, { Name = "Board", Size = v(wide or 8, 2.8, 0.5), CFrame = where * CFrame.new(0, 5.2, 0), Color = WOOD, Material = M.WoodPlanks })
		kit.paintText(parent, where * CFrame.new(0, 5.2, 0), v((wide or 8) - 0.6, 2.4, 0.7), lines)
	end

	local Kinds = {}

	---------------------------------------------------------------- Frost Ridge
	function Kinds.HotSpring(parent, spot, site)
		disc(parent, site, 13.4, 0.3, rgb(120, 112, 104), M.Ground)
		for index = 1, 16 do
			local angle = index / 16 * math.pi * 2
			local gap = index % 8 == 0 -- dvě nižší místa, kudy se dá vejít
			local tall = gap and 1.2 or 2.6 + index % 3 * 0.8
			part(parent, { Name = "Rim", Size = v(3, tall, 4.4), CFrame = site * CFrame.new(math.cos(angle) * 10.2, tall * 0.3, math.sin(angle) * 10.2) * CFrame.Angles(index % 2 * 0.16, -angle, 0.12), Color = index % 2 == 0 and STONE or rgb(128, 126, 138), Material = M.Slate })
		end
		disc(parent, site * CFrame.new(0, 0.2, 0), 9.4, 0.4, rgb(70, 150, 168), M.Slate)
		disc(parent, site * CFrame.new(0, 1.05, 0), 9.6, 0.5, rgb(120, 226, 236), M.Glass, { Name = "Water", Transparency = 0.35, CanCollide = false, CanQuery = false, CastShadow = false })
		local glow = part(parent, { Name = "Glow", Size = v(1, 1, 1), CFrame = site * CFrame.new(0, 2, 0), Transparency = 1, CanCollide = false, CanQuery = false })
		light(glow, rgb(120, 226, 236), 24, 0.9)
		steam(parent, site * CFrame.new(0, 1.4, 0), v(14, 0.4, 14), 9)
		for index = 1, 3 do
			local angle = index * 2.1 + spot.X
			put(parent, spot, index == 2 and "SnowBush" or "SnowRock", math.cos(angle) * 15.5, math.sin(angle) * 15.5, 0.8, index)
		end
	end

	-- Dutá kopule ze sněhových kvádrů s tunelem, dá se do ní vejít.
	local function igloo(parent, site, size)
		local white, blue = rgb(244, 250, 255), rgb(214, 232, 246)
		for layer = 0, 5 do
			local lean = (layer + 0.5) / 6 * math.pi / 2
			local radius, height = math.cos(lean) * size, math.sin(lean) * size
			local count = math.max(5, math.floor(radius * 1.9))
			for index = 1, count do
				local angle = index / count * math.pi * 2 + layer % 2 * 0.2
				local off = math.abs((angle - math.pi / 2 + math.pi) % (math.pi * 2) - math.pi) -- dveře míří k +Z
				if layer > 2 or off * radius > 2.5 then
					part(parent, { Name = "Snow", Size = v(1.3, size * 0.29, radius * 2 * math.pi / count + 0.25), CFrame = site * CFrame.new(math.cos(angle) * radius, height, math.sin(angle) * radius) * CFrame.Angles(0, -angle, 0) * CFrame.Angles(0, 0, lean), Color = (index + layer) % 2 == 0 and white or blue, Material = M.Snow })
				end
			end
		end
		disc(parent, site * CFrame.new(0, size * 0.98, 0), size * 0.32, 1, white, M.Snow)
		for index = 1, 3 do
			local z = size + index * 1.3 - 0.8
			for _, side in ipairs({ -1, 1 }) do
				part(parent, { Name = "Snow", Size = v(1, 5.4, 1.4), CFrame = site * CFrame.new(side * 2.9, 2.6, z) * CFrame.Angles(0, 0, side * 0.1), Color = index % 2 == 0 and white or blue, Material = M.Snow })
			end
			part(parent, { Name = "Snow", Size = v(6.6, 1, 1.4), CFrame = site * CFrame.new(0, 5.7, z), Color = index % 2 == 0 and blue or white, Material = M.Snow })
		end
		disc(parent, site * CFrame.new(0, 0.1, 0), size - 1, 0.3, rgb(170, 128, 92), M.Fabric)
		local lamp = part(parent, { Name = "Lamp", Shape = BALL, Size = v(1, 1, 1), CFrame = site * CFrame.new(0, size - 2.6, 0), Color = rgb(255, 206, 110), Material = M.Neon, CanCollide = false, CastShadow = false })
		light(lamp, lamp.Color, 22, 1.1)
	end

	function Kinds.SnowCamp(parent, spot, site)
		campfire(parent, site, 1.2)
		for index = 0, 2 do
			local angle = index * 2.094 + 0.5
			local x, z = math.cos(angle) * 20, math.sin(angle) * 20
			local home = ground(spot.X + x, spot.Z + z) * CFrame.Angles(0, math.atan2(-x, -z), 0)
			igloo(parent, home, 8.5)
			if index == 1 then
				loot(parent, spot, home * CFrame.new(0, 0.3, -4), "Cosy nest")
			else
				part(parent, { Name = "Bed", Size = v(6, 1, 3.4), CFrame = home * CFrame.new(-1, 0.6, -4.6), Color = rgb(122, 86, 60) })
				part(parent, { Name = "Blanket", Size = v(4.4, 0.5, 3.5), CFrame = home * CFrame.new(-1.6, 1.3, -4.6), Color = index == 0 and rgb(196, 70, 60) or rgb(74, 118, 176), Material = M.Fabric })
			end
			local seat = angle + 1.05
			part(parent, { Name = "Bench", Shape = CYLINDER, Size = v(7, 1.7, 1.7), CFrame = site * CFrame.new(math.cos(seat) * 7.6, 0.7, math.sin(seat) * 7.6) * CFrame.Angles(0, -seat + math.pi / 2, 0), Color = WOOD2 })
		end
		-- Saně s nákladem dřeva.
		local sled = at(site, 13, 0, -13, 0.7)
		for _, side in ipairs({ -1, 1 }) do
			part(parent, { Name = "Runner", Size = v(0.5, 0.5, 11), CFrame = sled * CFrame.new(side * 2, 0.5, 0), Color = WOOD2 })
			part(parent, { Name = "Runner", Size = v(0.5, 2.4, 0.5), CFrame = sled * CFrame.new(side * 2, 1.4, 5.6) * CFrame.Angles(0.5, 0, 0), Color = WOOD2 })
			part(parent, { Name = "Leg", Size = v(0.5, 1.4, 6), CFrame = sled * CFrame.new(side * 2, 1.2, 0), Color = WOOD2 })
		end
		part(parent, { Name = "Seat", Size = v(5, 0.5, 9), CFrame = sled * CFrame.new(0, 2, 0), Color = WOOD, Material = M.WoodPlanks })
		for index = -1, 1 do
			part(parent, { Name = "Log", Shape = CYLINDER, Size = v(7, 1.5, 1.5), CFrame = sled * CFrame.new(index * 1.4, 3, -0.5) * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(150, 106, 70) })
		end
		sign(parent, at(site, -4, 0, 24, 0.2), { "Snowfoot camp", "come in and warm up" }, 9)
	end

	---------------------------------------------------------------- Sun Canyon
	function Kinds.Oasis(parent, spot, site)
		disc(parent, site, 17, 0.36, rgb(126, 160, 78), M.Grass)
		for index = 1, 18 do
			local angle = index / 18 * math.pi * 2
			part(parent, { Name = "Rim", Size = v(2.4, 1.3 + index % 3 * 0.4, 4.2), CFrame = site * CFrame.new(math.cos(angle) * 11.6, 0.3, math.sin(angle) * 11.6) * CFrame.Angles(0, -angle, 0.2), Color = index % 2 == 0 and rgb(214, 170, 116) or rgb(196, 148, 98), Material = M.Sandstone })
		end
		disc(parent, site * CFrame.new(0, 0.1, 0), 11, 0.42, rgb(52, 132, 150), M.Sand)
		disc(parent, site * CFrame.new(0, 0.6, 0), 11.2, 0.4, rgb(96, 206, 220), M.Glass, { Name = "Water", Transparency = 0.35, CanCollide = false, CanQuery = false, CastShadow = false })
		for index = 1, 5 do
			local angle = index * 1.257 + spot.X
			put(parent, spot, index % 2 == 0 and "GiantPalmA" or "GiantPalmB", math.cos(angle) * 18, math.sin(angle) * 18, 0.42 + index % 3 * 0.07, index * 2)
			put(parent, spot, "PalmLow", math.cos(angle + 0.5) * 15.5, math.sin(angle + 0.5) * 15.5, 0.9, index)
			put(parent, spot, index % 2 == 0 and "Cattail" or "Hibiscus", math.cos(angle + 0.9) * 13.8, math.sin(angle + 0.9) * 13.8, 1, index)
		end
		local camp = ground(spot.X + 21, spot.Z + 13)
		put(parent, spot, "BanditTent", 21, 13, 1, -2.2, { Keep = true, Colors = { ["#7d3b3f"] = rgb(232, 170, 74), ["#8f474a"] = rgb(214, 96, 66), ["#2f2735"] = rgb(255, 226, 150), ["#fff4e0"] = rgb(214, 96, 66) } })
		for index = 1, 3 do
			part(parent, { Name = "Pillow", Size = v(2.4, 0.8, 2.4), CFrame = camp * CFrame.new(-9 + index * 2.8, 0.5, 5 - index) * CFrame.Angles(0, index, 0), Color = ({ rgb(214, 96, 66), rgb(74, 150, 160), rgb(240, 190, 90) })[index], Material = M.Fabric })
		end
	end

	function Kinds.Mine(parent, spot, site)
		put(parent, spot, "Hoodoo", -17, -20, 0.95, 0.4)
		put(parent, spot, "BoulderA", 15, -22, 1.5, 1)
		put(parent, spot, "BoulderB", 21, -12, 1.2, 2)
		-- Vchod vyztužený trámy, uvnitř tma.
		local mouth = at(site, 0, 0, -14)
		create(kit.models, "CaveMouth", mouth, { Parent = parent, Scale = 1.15, Colors = { ["#8b8f92"] = rgb(190, 108, 66) } })
		for index = 0, 2 do
			local z = 6 + index * 3
			for _, side in ipairs({ -1, 1 }) do
				part(parent, { Name = "Beam", Size = v(1.1, 11, 1.1), CFrame = mouth * CFrame.new(side * 5.4, 5.4, z) * CFrame.Angles(0, 0, side * 0.08), Color = WOOD2 })
			end
			part(parent, { Name = "Beam", Size = v(13, 1.2, 1.2), CFrame = mouth * CFrame.new(0, 11.2, z), Color = WOOD })
		end
		for index = -1, 1 do
			part(parent, { Name = "Board", Size = v(11, 1.3, 0.5), CFrame = mouth * CFrame.new(0, 5 + index * 2.6, 9.9 - index * 0.2) * CFrame.Angles(0, 0, index * 0.28), Color = WOOD, Material = M.WoodPlanks })
		end
		-- Koleje a na nich vozík se zlatem.
		for index = 0, 11 do
			part(parent, { Name = "Sleeper", Size = v(6, 0.4, 1.1), CFrame = at(site, 0, 0.1, index * 2.6 - 2, index % 3 * 0.05), Color = WOOD2 })
		end
		for _, side in ipairs({ -1, 1 }) do
			part(parent, { Name = "Rail", Size = v(0.35, 0.4, 31), CFrame = at(site, side * 1.9, 0.5, 12.5), Color = rgb(120, 108, 104), Material = M.CorrodedMetal })
		end
		local function cart(z, gold)
			local body = at(site, 0, 0, z)
			part(parent, { Name = "Cart", Size = v(4.6, 0.5, 6), CFrame = body * CFrame.new(0, 1.7, 0), Color = rgb(96, 88, 92), Material = M.Metal })
			for _, side in ipairs({ -1, 1 }) do
				part(parent, { Name = "Cart", Size = v(0.4, 3, 6.4), CFrame = body * CFrame.new(side * 2.5, 3, 0) * CFrame.Angles(0, 0, side * -0.15), Color = rgb(122, 86, 62), Material = M.WoodPlanks })
				part(parent, { Name = "Cart", Size = v(5, 3, 0.4), CFrame = body * CFrame.new(0, 3, side * 3.1), Color = rgb(122, 86, 62), Material = M.WoodPlanks })
				for _, end_ in ipairs({ -1, 1 }) do
					part(parent, { Name = "Wheel", Shape = CYLINDER, Size = v(0.4, 1.7, 1.7), CFrame = body * CFrame.new(side * 1.9, 1.3, end_ * 2), Color = DARK, Material = M.Metal })
				end
			end
			for index = 1, gold do
				part(parent, { Name = "Gold", Size = v(1.3, 1.1, 1.2), CFrame = body * CFrame.new(index % 3 - 1, 3.8 + index % 2 * 0.6, (index % 4 - 1.5) * 1.1) * CFrame.Angles(index, index * 2, 0), Color = index % 2 == 0 and rgb(255, 204, 64) or rgb(232, 160, 48), Material = M.SmoothPlastic })
			end
		end
		cart(4, 9)
		loot(parent, spot, at(site, -8, 0, 8, 0.8), "Miner's chest")
		sign(parent, at(site, 9, 0, 17, -0.4), { "Old gold mine", "closed" }, 8)
		put(parent, spot, "Skull", 12, 7, 1, 1)
		put(parent, spot, "DryBush", -14, 14, 1.2, 1)
	end

	---------------------------------------------------------------- Sunny Beach
	function Kinds.Shipwreck(parent, spot, site)
		local turn = CFrame.Angles(0, spot.X * 0.01, 0)
		create(kit.models, "Shipwreck", site * turn * CFrame.new(0, -0.6, 0), { Parent = parent, Scale = 1.1 })
		loot(parent, spot, site * turn * CFrame.new(-10, 0.9, -1) * CFrame.Angles(0, 1.6, 0), "Captain's chest")
		for index = 1, 6 do
			local angle = index * 1.05
			put(parent, spot, ({ "CoralA", "Driftwood", "CoralB", "ShellPile", "RockA", "PalmLow" })[index], math.cos(angle) * (index % 2 == 0 and 26 or 22), math.sin(angle) * (index % 2 == 0 and 25 or 19), 1.1, index)
		end
		for index = 1, 5 do
			local barrel = ground(spot.X + 12 + index * 2.7, spot.Z + 14 + index % 2 * 3)
			part(parent, { Name = "Barrel", Shape = CYLINDER, Size = v(3.4, 2.6, 2.6), CFrame = barrel * CFrame.new(0, index % 2 == 0 and 1.3 or 1.7, 0) * (index % 2 == 0 and CFrame.Angles(0, index, 0) or UP), Color = WOOD, Material = M.WoodPlanks })
			part(parent, { Name = "Hoop", Shape = CYLINDER, Size = v(0.4, 2.75, 2.75), CFrame = barrel * CFrame.new(0, index % 2 == 0 and 1.3 or 1.7, 0) * (index % 2 == 0 and CFrame.Angles(0, index, 0) or UP), Color = DARK, Material = M.Metal })
		end
	end

	function Kinds.Lighthouse(parent, spot, site)
		disc(parent, site * CFrame.new(0, 0.6, 0), 13, 1.8, rgb(168, 160, 148), M.Slate)
		for step = 0, 7 do
			disc(parent, site * CFrame.new(0, 4.4 + step * 6.2, 0), 8.2 - step * 0.45, 6.3, step % 2 == 0 and rgb(250, 246, 238) or rgb(214, 74, 60), M.SmoothPlastic)
		end
		local top = 51
		disc(parent, site * CFrame.new(0, top, 0), 9.4, 1, WOOD, M.WoodPlanks, { Name = "Gallery" })
		disc(parent, site * CFrame.new(0, top + 4.2, 0), 3.4, 7.4, rgb(255, 244, 196), M.Glass, { Transparency = 0.45, CastShadow = false })
		local lamp = part(parent, { Name = "Lamp", Shape = BALL, Size = v(3.4, 3.4, 3.4), CFrame = site * CFrame.new(0, top + 4.4, 0), Color = rgb(255, 232, 150), Material = M.Neon, CanCollide = false, CastShadow = false })
		light(lamp, lamp.Color, 60, 2)
		for layer = 0, 3 do
			disc(parent, site * CFrame.new(0, top + 8.6 + layer * 1.2, 0), 5 - layer * 1.35, 1.3, rgb(214, 74, 60), M.SmoothPlastic)
		end
		-- Dva paprsky, kterými otáčí klient.
		for side = 0, 1 do
			local way = site * CFrame.new(0, top + 4.4, 0) * CFrame.Angles(0, side * math.pi, 0)
			tag(part(parent, { Name = "Beam", Size = v(120, 1.6, 3.6), CFrame = way * CFrame.new(64, 0, 0), Color = rgb(255, 240, 180), Material = M.Neon, Transparency = 0.86, CanCollide = false, CanQuery = false, CastShadow = false }), "LighthouseBeam", { Pivot = way })
		end
		local posts, last = 16, nil
		for index = 0, posts do
			local angle = index / posts * math.pi * 2
			local post = (site * CFrame.new(math.cos(angle) * 8.9, top + 0.5, math.sin(angle) * 8.9)).Position
			if index == 0 or index == posts then
				last = nil -- tudy vede žebřík
			else
				part(parent, { Name = "Post", Size = v(0.5, 3.6, 0.5), CFrame = CFrame.new(post + v(0, 1.8, 0)), Color = DARK, Material = M.Metal })
				if last then
					kit.rope(parent, last + v(0, 3.2, 0), post + v(0, 3.2, 0))
					kit.rope(parent, last + v(0, 1.8, 0), post + v(0, 1.8, 0), 0.2)
				end
				last = post
			end
		end
		local tall = top + 2
		local ladder = Instance.new("TrussPart")
		ladder.Name, ladder.Size, ladder.Anchored, ladder.Color = "Ladder", v(2, tall, 2), true, WOOD2
		ladder.CFrame = site * CFrame.new(10.6, tall / 2 + 0.6, 0)
		ladder.Parent = parent
		part(parent, { Name = "Door", Size = v(4, 7, 0.6), CFrame = site * CFrame.new(0, 5, 8.2), Color = WOOD2, Material = M.WoodPlanks })
		loot(parent, spot, site * CFrame.new(-6.4, top + 0.5, 0) * CFrame.Angles(0, math.pi / 2, 0), "Keeper's chest")
		sign(parent, at(site, 15, 0, 5, 0.9), { "Lighthouse", "climb the ladder" }, 8)
	end

	---------------------------------------------------------------- Rainbow Grove
	local PASTEL = { rgb(255, 170, 200), rgb(170, 200, 255), rgb(176, 236, 204), rgb(255, 224, 160) }
	local function bloom(parent, where, scale)
		local model = create(kit.models, "BounceBloom", where, { Parent = parent, Scale = scale })
		local pad = part(parent, { Name = "Pad", Size = v(9.6, 1, 9.6) * scale, CFrame = where * CFrame.new(0, 2.4 * scale, 0), Transparency = 1, CanQuery = false })
		tag(pad, "BouncePad", { Radius = kit.Wonders.Bounce.Radius * scale })
		return model
	end

	local function island(parent, spot, index, colors)
		local info = kit.Wonders.Islands[spot.Kind][index]
		local where = ground(spot.X, spot.Z) * CFrame.new(info[1], info[2], info[3])
		create(kit.models, "FloatIsle", where * CFrame.Angles(0, index, 0), { Parent = parent, Scale = info[4], Colors = colors })
		-- Neviditelná rovná plocha, aby se na ostrově dalo bezpečně přistát.
		local floor = disc(parent, where * CFrame.new(0, 1.5 * info[4], 0), 12.4 * info[4], 0.6, WOOD, M.Grass, { Name = "Floor", Transparency = 1 })
		return floor.CFrame * UP:Inverse() * CFrame.new(0, 0.3, 0), info[4]
	end

	function Kinds.BounceGarden(parent, spot, site)
		for index = 0, 3 do
			local angle = index * math.pi / 2
			bloom(parent, at(site, math.cos(angle) * 12 - (index == 0 and 9 or 0), 0, math.sin(angle) * 12, index), 1)
		end
		for index = 1, 10 do
			local angle = index * 0.628 + 0.3
			put(parent, spot, ({ "Crystal", "GlowBloom", "Geode", "GlowBloom", "BigLeaf" })[index % 5 + 1], math.cos(angle) * 21, math.sin(angle) * 21, index % 5 == 2 and 0.8 or 1.4, index)
		end
		for index = 1, 3 do
			local top = island(parent, spot, index, { ["#5a5078"] = rgb(150, 130, 190), ["#6a8ac0"] = PASTEL[index] })
			if index < 3 then
				bloom(parent, top * CFrame.new(index == 1 and 2 or 0, 0, 0), 0.72)
			else
				loot(parent, spot, top, "Sky nest")
			end
		end
		sign(parent, at(site, 0, 0, 24, 0), { "Bouncy garden", "jump on a flower" }, 8.6)
	end

	---------------------------------------------------------------- Murky Swamp
	-- Vesnička na kůlech používá stejné plošiny, mosty a domky jako vesnička v korunách.
	function Kinds.StiltVillage(parent, spot, site)
		local base = site.Position.Y + 13
		local trees = { { X = spot.X, Z = spot.Z, Height = base, Deck = 12 } }
		for index = 1, 4 do
			local yaw = index * math.pi / 2 + 0.3
			table.insert(trees, { X = spot.X + math.cos(yaw) * 34, Z = spot.Z + math.sin(yaw) * 34, Height = base + (index % 2 == 0 and 2 or -1.5), Deck = 10, Yaw = yaw, Hut = index, Vine = index % 2 == 1 })
		end
		local open = { {}, {}, {}, {}, {} }
		for index = 2, 5 do
			local a, b = trees[1], trees[index]
			local angle = b.Yaw
			table.insert(open[1], { angle, 3.4 })
			table.insert(open[index], { angle + math.pi, 3.4 })
			kit.ropeBridge(parent, kit.edgeOf(a, angle, a.Deck - 0.8), kit.edgeOf(b, angle + math.pi, b.Deck - 0.8))
		end
		for index, tree in ipairs(trees) do
			create(kit.models, "GiantCypress", CFrame.new(tree.X, surface(tree.X, tree.Z, 5) - 1, tree.Z) * CFrame.Angles(0, index * 1.7, 0), { Parent = parent, Scale = 0.8 })
			if tree.Vine then
				local x, y, z, angle = kit.vine(parent, tree)
				table.insert(open[index], { angle, 3 })
				sign(parent, CFrame.new(x + math.cos(angle) * 5, y, z + math.sin(angle) * 5) * CFrame.Angles(0, -angle + math.pi / 2, 0), { "Stilt village", "climb the vine" }, 7.4)
			end
			if tree.Hut then
				table.insert(open[index], { tree.Yaw, 6.8 })
				kit.treeHut(kit.models, parent, tree)
				kit.lantern(parent, kit.edgeOf(tree, tree.Yaw - 0.85, tree.Deck - 1.4))
			end
			kit.deck(parent, tree, open[index])
		end
		loot(parent, spot, CFrame.new(kit.edgeOf(trees[1], 0.3 + math.pi / 4, 9)) * CFrame.Angles(0, 1, 0), "Witch's chest")
		kit.lantern(parent, kit.edgeOf(trees[1], 0.3 - math.pi / 4, 10.4))
	end

	---------------------------------------------------------------- Blossom Hills
	function Kinds.Shrine(parent, spot, site)
		local face = CFrame.Angles(0, math.atan2(kit.Toward(spot).X - spot.X, kit.Toward(spot).Z - spot.Z), 0)
		local home = site * face
		local RED, ROOF, CREAM, GOLD = rgb(200, 69, 58), rgb(70, 66, 82), rgb(252, 242, 224), rgb(255, 204, 84)
		for step = 0, 2 do
			part(parent, { Name = "Step", Size = v(40 - step * 5, 1.1, 34 - step * 5), CFrame = home * CFrame.new(0, 0.3 + step * 1.05, -8), Color = step % 2 == 0 and rgb(176, 176, 184) or rgb(196, 196, 200), Material = M.Slate })
		end
		local floor = 2.95
		-- Tři patra, každé menší, se zahnutou střechou. V přízemí se dá projít dovnitř.
		local y = floor
		for level = 0, 2 do
			local wide, tall = 20 - level * 5.4, 9 - level * 1.2
			for _, x in ipairs({ -1, 1 }) do
				for _, z in ipairs({ -1, 1 }) do
					part(parent, { Name = "Pillar", Shape = CYLINDER, Size = v(tall, 1.5, 1.5), CFrame = home * CFrame.new(x * (wide / 2 - 1), y + tall / 2, z * (wide / 2 - 1) - 8) * UP, Color = RED, Material = M.SmoothPlastic })
				end
			end
			if level == 0 then
				part(parent, { Name = "Wall", Size = v(wide - 2, tall, 0.7), CFrame = home * CFrame.new(0, y + tall / 2, -8 - wide / 2 + 1), Color = CREAM, Material = M.SmoothPlastic })
				for _, side in ipairs({ -1, 1 }) do
					part(parent, { Name = "Wall", Size = v(0.7, tall * 0.4, wide - 2), CFrame = home * CFrame.new(side * (wide / 2 - 1), y + tall * 0.2, -8), Color = CREAM, Material = M.SmoothPlastic })
				end
			else
				part(parent, { Name = "Room", Size = v(wide - 3, tall, wide - 3), CFrame = home * CFrame.new(0, y + tall / 2, -8), Color = CREAM, Material = M.SmoothPlastic })
				for _, side in ipairs({ -1, 1 }) do
					part(parent, { Name = "Window", Size = v(2.6, 3, wide - 2.7), CFrame = home * CFrame.new(side * (wide / 2 - 4), y + tall / 2, -8), Color = rgb(255, 222, 150), Material = M.Neon, CastShadow = false })
				end
			end
			y += tall
			for layer = 0, 3 do
				local size = wide + 9 - layer * 3.4
				part(parent, { Name = "Roof", Size = v(size, 0.9, size), CFrame = home * CFrame.new(0, y + 0.4 + layer * 0.85, -8), Color = layer % 2 == 0 and ROOF or rgb(84, 80, 98), Material = M.Slate })
			end
			for corner = 0, 3 do
				local angle = corner * math.pi / 2 + math.pi / 4
				part(parent, { Name = "Horn", Size = v(1.2, 0.8, 5), CFrame = home * CFrame.new(math.sin(angle) * (wide + 9) * 0.7, y + 1.4, math.cos(angle) * (wide + 9) * 0.7 - 8) * CFrame.Angles(0, angle, 0) * CFrame.Angles(-0.5, 0, 0), Color = ROOF, Material = M.Slate })
			end
			y += 3
		end
		part(parent, { Name = "Spire", Shape = CYLINDER, Size = v(9, 0.8, 0.8), CFrame = home * CFrame.new(0, y + 4, -8) * UP, Color = GOLD, Material = M.SmoothPlastic })
		for ring = 0, 3 do
			disc(parent, home * CFrame.new(0, y + 2.4 + ring * 1.5, -8), 1.7 - ring * 0.3, 0.4, GOLD, M.SmoothPlastic)
		end
		-- Zvon pověšený v přízemí.
		local bell = home * CFrame.new(0, floor + 5.4, -8)
		part(parent, { Name = "Hook", Shape = CYLINDER, Size = v(2.6, 0.3, 0.3), CFrame = bell * CFrame.new(0, 2.6, 0) * UP, Color = DARK, Material = M.Metal })
		for ring = 0, 4 do
			tag(disc(parent, bell * CFrame.new(0, 1.2 - ring * 0.62, 0), 1.1 + ring * 0.22, 0.66, ring % 2 == 0 and GOLD or rgb(226, 170, 62), M.Metal, { CanCollide = false }), "WishBell", { Pivot = bell * CFrame.new(0, 2, 0) })
		end
		kit.prompt(parent, bell * CFrame.new(0, -1.6, 1), v(3, 3, 3), "BellPrompt", "Ring", "Wishing bell")
		-- Alej luceren a brána.
		for index = 1, 3 do
			for _, side in ipairs({ -1, 1 }) do
				local x, z = (face * v(side * 7, 0, 10 + index * 7)).X, (face * v(side * 7, 0, 10 + index * 7)).Z
				put(parent, spot, "StoneLantern", x, z, 0.85, index, { Keep = true })
			end
			part(parent, { Name = "Tile", Size = v(7, 0.4, 4.6), CFrame = home * CFrame.new(0, 0.1, 9 + index * 6.4), Color = rgb(196, 196, 200), Material = M.Slate })
		end
		create(kit.models, "BlossomGate", home * CFrame.new(0, -0.4, 36), { Parent = parent, Scale = 1 })
		for _, side in ipairs({ -1, 1 }) do
			local offset = face * v(side * 27, 0, 14)
			put(parent, spot, "Bamboo", offset.X, offset.Z, 0.8, side)
			offset = face * v(side * 26, 0, -20)
			put(parent, spot, "Azalea", offset.X, offset.Z, 1.4, side)
		end
	end

	function Kinds.Updraft(parent, spot, site)
		local wind = kit.Wonders.Wind
		for index = 1, 8 do
			local angle = index / 8 * math.pi * 2
			part(parent, { Name = "Stone", Size = v(2, 1.6 + index % 3, 2.8), CFrame = site * CFrame.new(math.cos(angle) * 9, 0.6, math.sin(angle) * 9) * CFrame.Angles(0.1, -angle, 0.14), Color = index % 2 == 0 and rgb(196, 190, 200) or rgb(172, 166, 180), Material = M.Slate })
		end
		disc(parent, site * CFrame.new(0, 0.1, 0), 8, 0.3, rgb(255, 214, 230), M.Slate)
		tag(part(parent, { Name = "Wind", Size = v(wind.Radius * 2, wind.Height, wind.Radius * 2), CFrame = site * CFrame.new(0, wind.Height / 2, 0), Transparency = 1, CanCollide = false, CanQuery = false }), "Updraft")
	end

	---------------------------------------------------------------- Mushroom Kingdom
	function Kinds.Castle(parent, spot, site)
		local radius, count = 62, 8
		local corners = {}
		for index = 0, count - 1 do
			local angle = math.pi / 8 + index * math.pi / 4
			corners[index] = v(math.sin(angle) * radius, 0, math.cos(angle) * radius)
		end
		local function model(name, x, z, yaw, scale)
			return create(kit.models, name, at(site, x, -0.3, z, yaw), { Parent = parent, Scale = scale or 1 })
		end
		for index = 0, count - 1 do
			local a, b = corners[index], corners[(index + 1) % count]
			model(index % 2 == 0 and "CastleTowerA" or "CastleTowerB", a.X, a.Z, index)
			if index < count - 1 then
				local middle = (a + b) / 2
				model("CastleWall", middle.X, middle.Z, math.atan2(middle.X, middle.Z))
			end
		end
		-- Brána míří k +Z, kde končí cesta. Mezi ní a věžemi zbývá kousek hradby.
		local front = corners[0].Z
		model("CastleGate", 0, front, 0)
		for _, side in ipairs({ -1, 1 }) do
			part(parent, { Name = "Wall", Size = v(8, 15, 4.4), CFrame = at(site, side * 19.8, 7.2, front), Color = rgb(217, 207, 192), Material = M.Slate })
		end
		model("CastleKeep", 0, -18, 0)
		create(kit.models, "Fountain", at(site, 0, 0, 28), { Parent = parent, Scale = 0.75 })
		for _, side in ipairs({ -1, 1 }) do
			model("CastleKnight", side * 9, 46, side * -0.3, 1.1)
			model("CastleKnight", side * 9.5, 74, side * 0.2, 1.1)
			model("CastleKnight", side * 14, 9, 0, 1.1)
			for step = 0, 2 do
				kit.lantern(parent, (site * CFrame.new(side * 9, surface(spot.X + side * 9, spot.Z + 82 + step * 20) - site.Position.Y, 82 + step * 20)).Position)
			end
		end
		model("CastleTilt", 98, -44, 1.2)
		-- Městečko pod hradbami. Dveře vedou dovnitř.
		local TOWN = { { "HouseB", 28, 92 }, { "HouseA", -28, 94 }, { "CapRed", 54, 82 }, { "HouseC", -56, 84 }, { "HouseD", 80, 62 }, { "CapGold", -82, 62 }, { "HouseA", 30, 124 }, { "CapBlue", -30, 126 }, { "HouseB", 62, 112 }, { "HouseD", -64, 112 }, { "CapRed", -102, 32 }, { "HouseC", 102, 28 }, { "Inn", -100, -6 }, { "CapGold", -92, -46 } }
		for _, house in ipairs(TOWN) do
			local x, z = house[2], house[3]
			local yaw = math.atan2(math.abs(x) < 70 and -x or -x * 0.7, math.abs(x) < 70 and 0 or -z * 0.7 + 60)
			local where = CFrame.new(spot.X + x, surface(spot.X + x, spot.Z + z, 5) - 0.3, spot.Z + z) * CFrame.Angles(0, yaw, 0)
			if kit.PathDistance(spot.X + x, spot.Z + z) > 17 then
				kit.door(create(kit.models, house[1], where, { Parent = parent }), house[1], where)
			end
		end
		for index = 1, 12 do
			local angle = index / 12 * math.pi * 2 + 0.26
			if math.cos(angle) < 0.7 then
				put(parent, spot, index % 3 == 0 and "Sunflowers" or index % 3 == 1 and "BushRound" or "Tulips", math.sin(angle) * 74, math.cos(angle) * 74, 1.3, index)
			end
		end
	end

	function Kinds.Windmill(parent, spot, site)
		local face = math.atan2(kit.Toward(spot).X - spot.X, kit.Toward(spot).Z - spot.Z)
		local home = at(site, math.sin(face) * -14, -0.3, math.cos(face) * -14, face)
		local model = create(kit.models, "Windmill", home, { Parent = parent, Scale = 1 })
		for _, item in ipairs(model:GetChildren()) do
			if item:GetAttribute("Joint") == "Sails" then
				tag(item, "Sails", { Pivot = home * CFrame.new(0, 25, 11), Rest = item.CFrame })
				item.CanCollide = false
			end
		end
		-- Pole pšenice a slunečnic ve dvou pruzích před mlýnem.
		for row = 0, 3 do
			for _, side in ipairs({ -1, 1 }) do
				for step = 0, 2 do
					local offset = CFrame.Angles(0, face, 0) * v(side * (11 + step * 8.6), 0, 2 + row * 8.6)
					put(parent, spot, side == 1 and row == 3 and "Sunflowers" or "Wheat", offset.X, offset.Z, side == 1 and row == 3 and 1.1 or 0.92, face)
				end
			end
		end
		for index, info in ipairs({ { "Scarecrow", 19.6, 6.4 }, { "HayBale", -14, -14 }, { "HayBale", -18, -9 }, { "HayBale", 13, -16 }, { "Scarecrow", -19.6, 23 }, { "Well", 21, -14 } }) do
			local offset = CFrame.Angles(0, face, 0) * v(info[2], 0, info[3])
			put(parent, spot, info[1], offset.X, offset.Z, 1, face + index * 0.3, { Keep = true })
		end
	end

	function Kinds.BanditCamp(parent, spot, site)
		campfire(parent, site, 1)
		for index = 0, 2 do
			local angle = index * 1.9 + 0.6
			local x, z = math.cos(angle) * 15, math.sin(angle) * 15
			put(parent, spot, "BanditTent", x, z, 1, math.atan2(-x, -z), { Keep = true })
		end
		put(parent, spot, "BanditLoot", 6, -14, 1.1, 0.4, { Keep = true })
		loot(parent, spot, at(site, -1, 0, -13, 0.2), "Stolen goods")
		-- Ohrada ze špičatých kůlů s jedním vchodem.
		local toward = kit.Toward(spot)
		local gate = math.atan2(toward.Z - spot.Z, toward.X - spot.X)
		for index = 1, 52 do
			local angle = index / 52 * math.pi * 2
			if math.abs((angle - gate + math.pi) % (math.pi * 2) - math.pi) > 0.24 then
				local x, z = math.cos(angle) * 24, math.sin(angle) * 24
				local tall = 7 + index % 3 * 0.8
				local where = ground(spot.X + x, spot.Z + z) * CFrame.Angles(0, -angle, 0) * CFrame.Angles(0, 0, -0.08)
				part(parent, { Name = "Stake", Shape = CYLINDER, Size = v(tall, 1.5, 1.5), CFrame = where * CFrame.new(0, tall / 2 - 0.6, 0) * UP, Color = index % 2 == 0 and WOOD2 or rgb(126, 92, 62) })
				part(parent, { Name = "Tip", Shape = CYLINDER, Size = v(1.3, 0.8, 0.8), CFrame = where * CFrame.new(0, tall, 0) * UP, Color = rgb(196, 160, 116) })
			end
		end
		local way = site * CFrame.Angles(0, -gate, 0)
		for _, side in ipairs({ -1, 1 }) do
			local post = way * CFrame.new(24.6, 0, side * 5.6)
			part(parent, { Name = "Post", Size = v(1.4, 11, 1.4), CFrame = post * CFrame.new(0, 5, 0), Color = WOOD2 })
			create(kit.models, "Skull", post * CFrame.new(0, 10.6, 0) * CFrame.Angles(0, math.pi / 2, 0), { Parent = parent, Scale = 0.5 })
		end
		part(parent, { Name = "Beam", Size = v(1.2, 1.2, 13), CFrame = way * CFrame.new(24.6, 9.4, 0), Color = WOOD2 })
		part(parent, { Name = "Board", Size = v(0.5, 2.6, 7), CFrame = way * CFrame.new(24.6, 7.2, 0), Color = WOOD, Material = M.WoodPlanks })
		kit.paintText(parent, way * CFrame.new(24.6, 7.2, 0) * CFrame.Angles(0, math.pi / 2, 0), v(6.4, 2.3, 0.7), { "KEEP OUT" })
		-- Hlídková věž.
		local tower = at(site, math.cos(gate + 2.6) * 17, 0, math.sin(gate + 2.6) * 17, -gate)
		for _, x in ipairs({ -1, 1 }) do
			for _, z in ipairs({ -1, 1 }) do
				part(parent, { Name = "Leg", Size = v(0.9, 16, 0.9), CFrame = tower * CFrame.new(x * 2.8, 8, z * 2.8) * CFrame.Angles(z * 0.05, 0, x * -0.05), Color = WOOD2 })
				part(parent, { Name = "Leg", Size = v(0.6, 6, 0.6), CFrame = tower * CFrame.new(x * 2.8, 18.6, z * 2.8), Color = WOOD2 })
			end
			part(parent, { Name = "Rail", Size = v(0.4, 2.4, 6.4), CFrame = tower * CFrame.new(x * 3, 17.6, 0), Color = WOOD, Material = M.WoodPlanks })
		end
		part(parent, { Name = "Floor", Size = v(7, 0.6, 7), CFrame = tower * CFrame.new(0, 16, 0), Color = WOOD, Material = M.WoodPlanks })
		for layer = 0, 2 do
			part(parent, { Name = "Roof", Size = v(9 - layer * 2.8, 1, 9 - layer * 2.8), CFrame = tower * CFrame.new(0, 21.8 + layer, 0), Color = rgb(143, 71, 74), Material = M.Fabric })
		end
	end

	---------------------------------------------------------------- Ember Volcano
	function Kinds.DragonNest(parent, spot, site)
		for index = 1, 30 do
			local angle = index * 2.4
			local ring = 9 + index % 3 * 1.4
			part(parent, { Name = "Log", Shape = CYLINDER, Size = v(11 + index % 4 * 2, 1.7, 1.7), CFrame = site * CFrame.new(math.cos(angle) * ring, 0.9 + index % 5 * 0.75, math.sin(angle) * ring) * CFrame.Angles(0, -angle + math.pi / 2 + (index % 3 - 1) * 0.3, (index % 5 - 2) * 0.09), Color = index % 4 == 0 and rgb(92, 66, 56) or rgb(56, 48, 52) })
		end
		disc(parent, site * CFrame.new(0, 0.9, 0), 9, 1, rgb(74, 62, 62), M.Ground)
		for index, info in ipairs({ { -3, -2, 5 }, { 3.4, -3, 4.4 } }) do
			local egg = part(parent, { Name = "BigEgg", Size = v(info[3] * 0.78, info[3], info[3] * 0.78), CFrame = site * CFrame.new(info[1], 1.4 + info[3] / 2, info[2]) * CFrame.Angles(0.12, index, 0.15), Color = index == 1 and rgb(214, 74, 52) or rgb(255, 146, 60), Material = M.SmoothPlastic })
			local round = Instance.new("SpecialMesh")
			round.MeshType, round.Parent = Enum.MeshType.Sphere, egg
			light(egg, rgb(255, 110, 40), 14, 1)
		end
		loot(parent, spot, site * CFrame.new(1, 1.4, 4), "Warm nest")
		for index = 1, 9 do
			local angle = index * 0.7
			put(parent, spot, ({ "Obsidian", "Basalt", "LavaVent" })[index % 3 + 1], math.cos(angle) * 23, math.sin(angle) * 23, index % 3 == 1 and 0.55 or 0.8, index)
		end
		create(kit.models, "Skull", at(site, 14, 0, 9, 0.8), { Parent = parent, Scale = 1.6 })
		-- Strom přes hranu hnízda jako rampa.
		part(parent, { Name = "Ramp", Size = v(4, 1, 14), CFrame = site * CFrame.new(0, 2.6, 15) * CFrame.Angles(0.42, 0, 0), Color = rgb(74, 58, 54) })
		part(parent, { Name = "Ramp", Size = v(4, 1, 8), CFrame = site * CFrame.new(0, 3.2, 6.6) * CFrame.Angles(-0.5, 0, 0), Color = rgb(74, 58, 54) })
	end

	---------------------------------------------------------------- Starfall Peak
	function Kinds.SkyStairs(parent, spot, site)
		create(kit.models, "Meteor", at(site, 0, -1, 0, spot.X), { Parent = parent, Scale = 1.1 })
		for index in ipairs(kit.Wonders.Islands.SkyStairs) do
			local top = island(parent, spot, index)
			if index == #kit.Wonders.Islands.SkyStairs then
				loot(parent, spot, top, "Star nest")
				kit.lantern(parent, (top * CFrame.new(6, 0, 3)).Position)
			elseif index % 2 == 0 then
				local star = part(parent, { Name = "Star", Shape = BALL, Size = v(1, 1, 1), CFrame = top * CFrame.new(3.4, 1.4, 0), Color = rgb(255, 232, 150), Material = M.Neon, CanCollide = false, CastShadow = false })
				light(star, star.Color, 16, 1)
			end
		end
		local drift = kit.Wonders.Drift
		tag(part(parent, { Name = "Drift", Size = v(drift.Radius * 2, drift.Height, drift.Radius * 2), CFrame = site * CFrame.new(0, drift.Height / 2 - 4, 0), Transparency = 1, CanCollide = false, CanQuery = false }), "Drift")
		for index = 1, 10 do
			local angle = index * 0.628
			local glow = part(parent, { Name = "Ring", Shape = CYLINDER, Size = v(0.4, 2, 2), CFrame = site * CFrame.new(math.cos(angle) * 29, 0.3, math.sin(angle) * 29) * UP, Color = rgb(138, 255, 224), Material = M.Neon, CanCollide = false, CastShadow = false })
			glow.Transparency = 0.2
		end
		sign(parent, at(site, 0, 0, 31, 0), { "Sky stairs", "jump! you weigh nothing" }, 9)
	end

	-- Postaví všechna místa kraje.
	function WonderBuilder.Build(parent, region)
		for _, spot in ipairs(kit.Wonders.List) do
			if not region or spot.Zone == region then
				local folder = Instance.new("Folder")
				folder.Name = spot.Id
				folder.Parent = parent
				Kinds[spot.Kind](folder, spot, ground(spot.X, spot.Z))
			end
		end
		if not region or region == "Blossom" then
			-- Červené brány nad cestou.
			for _, gate in ipairs(kit.RoadGates("Blossom", 6)) do
				create(kit.models, "BlossomGate", CFrame.new(gate.X, surface(gate.X, gate.Z, 8) - 0.6, gate.Z) * CFrame.Angles(0, gate.Yaw, 0), { Parent = parent, Scale = 1.1 })
			end
		end
	end

	return WonderBuilder
end
