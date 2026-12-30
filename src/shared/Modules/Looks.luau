-- Kupovaný vzhled: barvy stop za zbraní a jak se hýbou aury. Stejné počty používá svět (Ui/LookFx) i náhled v obchodě.
local Looks = {}

local v, rgb = Vector3.new, Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
local BLOCK, BALL = Enum.PartType.Block, Enum.PartType.Ball

Looks.Trails = {
	TrailEmber = { rgb(255, 214, 92), rgb(232, 62, 30) },
	TrailFrost = { rgb(236, 252, 255), rgb(74, 160, 240) },
	TrailStar = { rgb(255, 240, 170), rgb(150, 92, 255) },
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

-- Díly aury v připravené složce. Vrací seznam dílů.
function Looks.Build(id, parent)
	local aura, parts = Looks.Auras[id], {}
	for index = 1, aura.Count do
		local shape, size, color, glows = aura.Part(index)
		local item = Instance.new("Part")
		item.Shape, item.Size, item.Color, item.Material = shape, size, color, glows and Enum.Material.Neon or Enum.Material.SmoothPlastic
		item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
		item.Parent = parent
		parts[index] = item
	end
	return parts
end

function Looks.Move(id, parts, center, t)
	local aura = Looks.Auras[id]
	for index, item in ipairs(parts) do
		item.CFrame = center * aura.Path(index, #parts, t)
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
