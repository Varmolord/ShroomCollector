-- Kupovaný vzhled: barvy stop za zbraní a jak se hýbou aury. Stejné počty používá svět (Ui/LookFx) i náhled v obchodě.
local Looks = {}

local v, rgb = Vector3.new, Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
local BLOCK, BALL = Enum.PartType.Block, Enum.PartType.Ball

-- { u čepele, dál, konec }. Bits = co z čepele odlétá při seku (Ui/LookFx), Blade = jak svítí zbraň v ruce.
Looks.Trails = {
	TrailEmber = { rgb(255, 236, 170), rgb(255, 138, 46), rgb(224, 52, 26), Bits = "Flame", Tones = { rgb(255, 90, 30), rgb(255, 154, 48), rgb(255, 212, 106) } },
	TrailFrost = { rgb(240, 253, 255), rgb(127, 214, 255), rgb(47, 120, 216), Bits = "Shard", Tones = { rgb(169, 226, 255), rgb(230, 251, 255), rgb(108, 190, 250) } },
	TrailStar = { rgb(255, 246, 214), rgb(176, 140, 255), rgb(74, 92, 255), Bits = "Star", Tones = { rgb(255, 255, 255), rgb(255, 233, 168), rgb(213, 194, 255) } },
}

-- Count = kolik dílků, Part = jak vypadají, Path(index, count, t) = kde kolem středu postavy zrovna jsou.
Looks.Auras = {
	AuraFireflies = {
		Count = 9, Light = rgb(255, 226, 120),
		Part = function() return BALL, v(0.26, 0.26, 0.26), rgb(255, 236, 130), true end,
		Path = function(index, count, t)
			local angle = index / count * pi * 2 + t * (0.5 + index % 3 * 0.22)
			local reach = 2.3 + sin(t * 1.3 + index * 2) * 0.7
			return CFrame.new(cos(angle) * reach, sin(t * 0.9 + index * 1.7) * 2.2 + 0.3, sin(angle) * reach)
		end,
	},
	AuraPetals = {
		Count = 14,
		Part = function(index) return BLOCK, v(0.42, 0.06, 0.3), index % 3 == 0 and rgb(255, 232, 240) or rgb(255, 160, 196), false end,
		Path = function(index, _, t)
			local fall = (t * 0.22 + index * 0.618) % 1
			local angle = index * 2.4 + t * 0.7
			local reach = 1.7 + index % 4 * 0.45
			return CFrame.new(cos(angle) * reach, 3.4 - fall * 6.2, sin(angle) * reach) * CFrame.Angles(t * 2 + index, angle, sin(t * 3 + index) * 0.8)
		end,
	},
	AuraStardust = {
		Count = 18, Light = rgb(190, 170, 255),
		Part = function(index)
			local size = index % 3 == 0 and 0.38 or 0.22
			return BLOCK, v(size, size, size), index % 2 == 0 and rgb(255, 232, 140) or rgb(190, 160, 255), true
		end,
		Path = function(index, count, t)
			local ring = index % 2 == 0 and 1 or -1
			local angle = index / count * pi * 2 + t * 1.5 * ring
			return CFrame.Angles(0.42 * ring, 0, 0.3 * ring) * CFrame.new(cos(angle) * 2.8, 0, sin(angle) * 2.8) * CFrame.Angles(t * 2, t * 3 + index, pi / 4)
		end,
	},
}

---------------------------------------------------------------- velké aury
-- Skládají se z dílků: { tvar, velikost, barva, svítí, pohyb(t) → CFrame, průhlednost, materiál }.
-- Tvar je obyčejný díl, nebo jméno modelu z assets/source/looks.js (bez "Look"). U modelu je velikost násobek a pohyb patří jeho počátku.
-- Turns = aura se otáčí s postavou (křídla patří na záda). Nohy jsou v y = -3, záda míří k +Z.
-- Emit = částečky navíc, které umí jen svět, ne náhled v obchodě: { barvy, kolik za vteřinu, velikost, rychlost, jak dlouho, tíha }.
local function grand(id, info, build)
	local pieces = {}
	build(function(shape, size, color, glows, path, clear, material)
		table.insert(pieces, { shape, type(size) == "number" and v(size, size, size) or size, color, glows, path, clear or 0, material })
	end)
	Looks.Auras[id] = {
		Grand = true, Turns = info.Turns, Light = info.Light, Emit = info.Emit, Count = #pieces,
		Part = function(index)
			local piece = pieces[index]
			return piece[1], piece[2], piece[3], piece[4], piece[6], piece[7]
		end,
		Path = function(index, _, t)
			return pieces[index][5](t)
		end,
	}
end
local C, A = CFrame.new, CFrame.Angles
local WHITE = rgb(255, 255, 255)

-- Fénix: dvě křídla ze tří řad ohnivých per, která pomalu mávají, a hořící znak na zemi.
grand("AuraPhoenix", { Turns = true, Light = rgb(255, 150, 70), Emit = { { rgb(255, 210, 122), rgb(255, 90, 42) }, 26, 0.34, 3.4, 1.5, -2 } }, function(add)
	local tones = { { rgb(214, 48, 28), rgb(240, 84, 32) }, { rgb(248, 120, 40), rgb(255, 150, 52) }, { rgb(255, 190, 84), rgb(255, 222, 140) } }
	for _, side in ipairs({ -1, 1 }) do
		for row, info in ipairs({ { 11, 5.4, 1.55 }, { 9, 3.9, 1.4 }, { 7, 2.5, 1.2 } }) do
			for index = 1, info[1] do
				local t0 = (index - 1) / (info[1] - 1)
				local long = info[2] * (1 - 0.36 * t0 ^ 1.5) * (1 + (row == 1 and 0.08 * sin(t0 * 9) or 0))
				local spread = 0.2 + t0 * 2.05
				local function place(t)
					-- Konečky se za ramenem opožďují, mávnutí tak projde celým křídlem.
					local flap = sin(t * 2.1 - t0 * 0.9) * 0.2
					return C(side * 0.3, 1, 0.72) * A(0, -side * (0.34 + flap), 0) * C(side * t0 * 0.5, 0.45 - t0 * 1.5, row * -0.12 + index * 0.012) * A(0, 0, -side * (spread + sin(t * 2.1 - t0) * 0.05))
				end
				add("Feather", v(info[3] * (1 - t0 * 0.15) * side, long, 1), tones[row][index % 2 + 1], true, place, 0)
				if row < 3 then
					add("Quill", v(1.3, long * 0.92, 1), tones[math.min(3, row + 1)][2], true, place, 0.15)
				end
			end
		end
	end
	add("FireRing", 1, rgb(255, 160, 64), true, function(t) return C(0, -2.92, 0) * A(0, t * 0.35, 0) end, 0.15)
end)

-- Mráz: koruna z ledových krystalů za zády, střepy u nohou, sněhová vločka na zemi a sníh.
grand("AuraFrost", { Turns = true, Light = rgb(140, 210, 255), Emit = { { rgb(240, 252, 255), rgb(150, 214, 255) }, 22, 0.24, 1.2, 2.6, 1.4 } }, function(add)
	local ice = { rgb(160, 218, 255), rgb(112, 188, 248), rgb(206, 240, 255) }
	for index = 0, 14 do
		local share = (index / 14 - 0.5) * 2
		local long = 4.3 - math.abs(share) * 2.1 + index % 2 * 0.9
		local angle = share * 1.78
		local function place(t)
			return C(0, 0.9, 1 + index % 2 * 0.25) * A(0, 0, -angle) * C(0, 1.25 + sin(t * 1.6 + index) * 0.08, 0)
		end
		add("Shard", v(2.3, long, 2.3), ice[index % 3 + 1], false, place, 0.18, Enum.Material.Glass)
		add("Shard", v(0.9, long * 0.9, 0.9), rgb(190, 232, 255), true, place, 0.25)
	end
	for index = 1, 9 do
		local long = 1 + index % 3 * 0.6
		add("Shard", v(1.9, long, 1.9), ice[index % 3 + 1], false, function(t)
			return A(0, index / 9 * pi * 2 + t * 0.3, 0) * C(0, -3.1, 2.5) * A(0.5, 0, 0)
		end, 0.12, Enum.Material.Glass)
	end
	for index = 1, 7 do
		add("Shard", v(1.3, 1, 1.3), ice[3], true, function(t)
			return A(0, index / 7 * pi * 2 - t * 0.9, 0) * C(0, sin(t * 1.4 + index * 2) * 0.7, 2.6) * A(t + index, 0, 0.5) * C(0, -0.5, 0)
		end, 0.2)
	end
	add("FrostRing", 1, rgb(150, 218, 255), true, function(t) return C(0, -2.92, 0) * A(0, -t * 0.25, 0) end, 0.2)
end)

-- Galaxie: nakloněný disk se třemi rameny, hvězdami a čtyřmi planetami.
grand("AuraGalaxy", { Light = rgb(160, 140, 255), Emit = { { rgb(255, 255, 255), rgb(185, 166, 255) }, 10, 0.16, 0.5, 2.4, 0 } }, function(add)
	local tones = { WHITE, rgb(205, 190, 255), rgb(150, 220, 255), rgb(255, 176, 230) }
	local glow = { rgb(130, 96, 255), rgb(84, 160, 255), rgb(214, 104, 232) }
	local tilt = C(0, 0.2, 0) * A(0.42, 0, 0.2)
	for arm = 0, 2 do
		add("Arm", v(1, 1, 1), glow[arm + 1], true, function(t) return tilt * A(0, arm * 2.094 + t * 0.9, 0) end, 0.45)
		add("Arm", v(0.94, 1.6, 0.94), tones[arm + 2], true, function(t) return tilt * A(0, arm * 2.094 + t * 0.9 + 0.05, 0) end, 0.72)
		for index = 1, 11 do
			local share = index / 11
			local reach = 1.5 + share * 3.2
			local size = (0.62 - share * 0.24) * (index % 3 == 0 and 1.35 or 0.8)
			add("Star", size, tones[(index + arm) % 4 + 1], true, function(t)
				-- Model ramene má úhel opačně než osa otáčení.
				local angle = reach * 0.95 + sin(index * 5) * 0.16
				return tilt * A(0, arm * 2.094 + t * 0.9, 0) * C(cos(angle) * reach, sin(index * 7.3) * 0.2, sin(angle) * reach) * A(sin(t * 2 + index) * 0.4, t + index, 0)
			end)
		end
	end
	for index, planet in ipairs({ { 0.95, rgb(224, 152, 92), 3.3, 0.5 }, { 0.62, rgb(92, 172, 232), 4.5, 0.36 }, { 0.72, rgb(196, 112, 214), 3.9, -0.32 }, { 0.46, rgb(231, 226, 214), 2.5, 0.7 } }) do
		local function place(t)
			local angle = index * 1.8 + t * planet[4]
			return tilt * C(cos(angle) * planet[3], 0.25, sin(angle) * planet[3])
		end
		add(BALL, planet[1], planet[2], false, place)
		if index == 1 then
			add("Halo", v(0.82, 0.82, 1.6), rgb(255, 226, 176), true, function(t) return place(t) * A(pi / 2 - 0.45, 0.3, 0) end, 0.1)
			add("Halo", v(0.66, 0.66, 1.6), rgb(255, 196, 130), true, function(t) return place(t) * A(pi / 2 - 0.45, 0.3, 0) end, 0.3)
		end
	end
end)

-- Sakura: dvě kvetoucí větve obtočené za zády a okvětní lístky ve spirále.
grand("AuraSakura", { Turns = true, Light = rgb(255, 176, 208), Emit = { { rgb(255, 214, 228), rgb(255, 156, 196) }, 8, 0.2, 0.8, 2.6, 1 } }, function(add)
	local petal = { rgb(255, 208, 224), rgb(255, 179, 207), rgb(255, 230, 239), rgb(255, 157, 192) }
	for _, side in ipairs({ -1, 1 }) do
		-- Levá větev je pravá otočená kolem svislé osy a posunutá zpátky za záda.
		local function put(t)
			local sway = A(0, 0, sin(t * 0.8) * 0.02)
			return side > 0 and sway or C(0, 0, 2.4) * A(0, pi, 0) * sway
		end
		add("Branch", 1, rgb(104, 62, 74), false, put, 0, Enum.Material.Wood)
		add("BloomA", 1, petal[side > 0 and 2 or 4], false, put)
		add("BloomB", 1, petal[side > 0 and 3 or 1], false, put)
	end
	for index = 1, 26 do
		add("Petal", 0.42 + index % 3 * 0.08, petal[index % 4 + 1], index % 5 == 0, function(t)
			local fall = (t * 0.11 + index / 26) % 1
			local angle = fall * 13 + index * 0.4
			local reach = 3.4 - fall * 1.1
			return C(cos(angle) * reach, 4 - fall * 7, sin(angle) * reach) * A(t * 2 + index, angle, sin(t * 3 + index))
		end)
	end
end)

-- Příliv: tři dvojité pásy vody se točí kolem těla a za hlavou visí srpek měsíce.
grand("AuraTide", { Turns = true, Light = rgb(110, 236, 226), Emit = { { rgb(214, 255, 251), rgb(95, 230, 224) }, 20, 0.22, 2, 1.4, 3 } }, function(add)
	local tones = { rgb(28, 150, 196), rgb(40, 196, 194), rgb(60, 168, 220) }
	for band = 0, 2 do
		local function turn(t)
			return C(0, sin(t * 1.3 + band * 2) * 0.16, 0) * A(0, -band * 2.094 - t * 1.5, 0)
		end
		add("WaveA", 1, tones[band + 1], true, turn, 0.32)
		add("WaveB", v(1.03, 1, 1.03), rgb(214, 255, 250), true, turn, 0.18)
	end
	local function sky(t)
		return C(0, 2.5, 1.6) * A(0, pi, sin(t * 0.6) * 0.06)
	end
	add("Moon", 2.5, rgb(196, 246, 238), true, sky, 0.05)
	add("Halo", v(2.85, 2.85, 2.2), rgb(110, 226, 220), true, sky, 0.35)
	for index = 1, 10 do
		add("Star", index % 5 == 0 and 0.7 or 0.36, rgb(234, 255, 251), true, function(t)
			return sky(t) * A(0, 0, index / 10 * pi * 2 + t * 0.15) * C(0, 2.85, 0) * A(0, 0, -t * 0.15 - index / 10 * pi * 2)
		end)
	end
end)

-- Bouře: šest runových kamenů, mrak nad hlavou a blesky, které z něj šlehají.
grand("AuraStorm", { Light = rgb(190, 160, 255), Emit = { { rgb(255, 232, 166), rgb(199, 166, 255) }, 14, 0.2, 2.4, 0.9, 0 } }, function(add)
	for index = 1, 6 do
		local function place(t)
			return A(0, index / 6 * pi * 2 + t * 0.55, 0) * C(0, 0.3 + sin(t * 1.2 + index * 2) * 0.4, 3) * A(0.06, 0, sin(index) * 0.16)
		end
		add("Rune", 1.05, index % 2 == 0 and rgb(86, 84, 102) or rgb(104, 100, 118), false, place, 0, Enum.Material.Slate)
		add(({ "SigilA", "SigilB", "SigilC" })[index % 3 + 1], v(0.95, 0.95, 1), rgb(255, 210, 96), true, function(t) return place(t) * C(0, 0, 0.24) end)
	end
	add("Cloud", v(1.1, 1, 1.1), rgb(74, 70, 104), false, function(t) return C(0, 4.5, 0.3) * A(0, t * 0.15, 0) end, 0.04)
	add("Cloud", v(0.8, 0.8, 0.8), rgb(112, 98, 156), false, function(t) return C(0.2, 5, 0.2) * A(0, 2 - t * 0.2, 0) end, 0.04)
	-- Každý blesk žije chvilku a pak uhodí jinde.
	for bolt = 0, 2 do
		for layer = 1, 2 do
			add("Bolt", layer == 1 and v(1, 1.08, 1) or v(1.14, 1.1, 2.6), layer == 1 and WHITE or rgb(168, 120, 255), true, function(t)
				local clock = t * 0.9 + bolt * 0.37
				if clock % 1 > 0.2 then
					return C(0, 4.2, 0), true -- druhá hodnota: teď není vidět
				end
				return A(0, math.floor(clock) * 2.1 + bolt * 2.4, 0) * C(0, 4.2, 2.6)
			end, layer == 1 and 0 or 0.6)
		end
	end
end)

local offsets = setmetatable({}, { __mode = "k" }) -- kde má model svůj počátek

local function shapeOf(name)
	local icons = game:GetService("ReplicatedStorage"):FindFirstChild("Icons")
	local model = icons and icons:FindFirstChild("Look" .. name)
	return model and model:FindFirstChildWhichIsA("BasePart")
end
Looks.ShapeOf = shapeOf

-- Dílek daného tvaru. Bez modelů z balíčku (starý svět) je to jen kvádřík.
function Looks.Piece(shape, size, color, glows, clear, material)
	local item, source
	if type(shape) == "string" then
		source = shapeOf(shape)
		if source then
			item = source:Clone()
			local grow = v(math.abs(size.X), size.Y, size.Z)
			item.Size = source.Size * grow
			offsets[item] = CFrame.new(source.CFrame.Position * size) * source.CFrame.Rotation
		else
			item, size = Instance.new("Part"), size * 0.3
			item.Size = v(math.abs(size.X), size.Y, size.Z)
		end
	else
		item = Instance.new("Part")
		item.Shape, item.Size = shape, size
	end
	item.Color, item.Material = color, glows and Enum.Material.Neon or material or Enum.Material.SmoothPlastic
	item.Transparency = clear or 0
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
	return item
end

-- Díly aury v připravené složce. Vrací seznam dílů.
function Looks.Build(id, parent)
	local aura, parts = Looks.Auras[id], {}
	for index = 1, aura.Count do
		local item = Looks.Piece(aura.Part(index))
		item.Parent = parent
		parts[index] = item
	end
	return parts
end

function Looks.Move(id, parts, center, t)
	local aura = Looks.Auras[id]
	for index, item in ipairs(parts) do
		local place, hidden = aura.Path(index, #parts, t)
		local at = center * place
		if hidden ~= nil or item:GetAttribute("Clear") then
			item:SetAttribute("Clear", item:GetAttribute("Clear") or item.Transparency)
			item.Transparency = hidden and 1 or item:GetAttribute("Clear")
		end
		item.CFrame = offsets[item] and at * offsets[item] or at
	end
end

-- Náhled stopy v obchodě: oblouk z dílků, jaký zbraň nakreslí při seku. t běží pořád dokola.
Looks.ArcCount = 16
function Looks.Arc(index, t)
	local swing = (t * 0.7) % 1 * 1.5 -- třetinu času se nic neděje
	local place = index / Looks.ArcCount
	local seen = place < swing and math.clamp(1 - (swing - place) * 1.6, 0, 1) or 0
	local angle = -0.4 + place * pi * 1.05
	return CFrame.Angles(0.35, angle, 0) * CFrame.new(0, 0.3, -3), seen
end

return Looks
