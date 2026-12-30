-- Co kolem hub létá a jaký efekt dají hráči, který k nim přijde.
local MushroomData = require(script.Parent:WaitForChild("MushroomData"))

local Auras = {}

local rgb = Color3.fromRGB
local RAINBOW = { rgb(238, 66, 86), rgb(255, 138, 46), rgb(255, 210, 31), rgb(95, 194, 74), rgb(61, 149, 220), rgb(167, 88, 224) }

-- Efekty na hráči. Jak dlouho působí, počítá Auras.Duration.
-- Heal a Damage jsou životy za sekundu, Speed a Jump přídavek (0.2 = o 20 %), Value a XP násobí odměnu za sběr.
Auras.Status = {
	Love = { Name = "In love", Text = "Healing", Heal = 3 },
	Reborn = { Name = "Phoenix warmth", Text = "Fast healing", Heal = 6 },
	Sugar = { Name = "Sugar rush", Text = "+20% speed", Speed = 0.2 },
	Flutter = { Name = "Butterflies", Text = "Higher jumps", Jump = 0.5 },
	Moonwalk = { Name = "Moonwalk", Text = "Much higher jumps", Jump = 1.2 },
	Orbit = { Name = "In orbit", Text = "Faster, higher jumps", Speed = 0.12, Jump = 0.8 },
	Colorful = { Name = "Colourful", Text = "+12% speed", Speed = 0.12 },
	Tingly = { Name = "Tingly", Text = "Higher jumps", Jump = 0.35 },
	Creepy = { Name = "Being watched", Text = "You want to run", Speed = 0.15 },
	Lucky = { Name = "Golden touch", Text = "Mushrooms worth +25%", Value = 1.25 },
	Focus = { Name = "Clear mind", Text = "+50% XP from picking", XP = 1.5 },
	Starlight = { Name = "Starlight", Text = "+100% XP from picking", XP = 2 },
	Bright = { Name = "Glowing", Text = "You light up the dark", Light = rgb(255, 184, 77) },
	Chilly = { Name = "Chilly", Text = "15% slower", Speed = -0.15 },
	Muddy = { Name = "Stuck in mud", Text = "25% slower", Speed = -0.25 },
	Pulled = { Name = "Pulled by the void", Text = "20% slower", Speed = -0.2 },
	Poisoned = { Name = "Poisoned", Text = "Losing health", Damage = 3 },
	Burning = { Name = "Too hot", Text = "Losing health", Damage = 4 },
}
Auras.Radius = 9 -- od kraje houby
Auras.SafeHealth = 20 -- pod tolik životů houby hráče nedostanou

-- Item = model z ReplicatedStorage.Icons nebo "Ball", Motion:
-- Rise stoupá, Fall padá, Orbit krouží, Swarm poletuje, Sink se vtahuje dovnitř.
Auras.List = {
	Button = { Item = "Ball", Count = 4, Motion = "Rise", Size = 0.16, Colors = { rgb(245, 235, 214) } },
	Honey = { Item = "MiniBee", Count = 4, Motion = "Swarm", Size = 0.75 },
	Red = { Item = "Ball", Count = 5, Motion = "Rise", Size = 0.18, Colors = { rgb(255, 244, 224), rgb(255, 150, 140) } },
	Golden = { Item = "Ball", Count = 9, Motion = "Orbit", Size = 0.2, Colors = { rgb(255, 215, 94) }, Glow = true, Status = "Lucky" },
	Moss = { Item = "MiniLeaf", Count = 4, Motion = "Swarm", Size = 0.5 },
	Morel = { Item = "MiniLeaf", Count = 4, Motion = "Fall", Size = 0.45, Colors = { rgb(196, 128, 62), rgb(222, 164, 82) } },
	Iced = { Item = "MiniFlake", Count = 6, Motion = "Orbit", Size = 0.5, Status = "Chilly" },
	Snowcap = { Item = "MiniFlake", Count = 8, Motion = "Fall", Size = 0.42 },
	Igloo = { Item = "MiniFlake", Count = 5, Motion = "Fall", Size = 0.42 },
	Frostbell = { Item = "MiniFlake", Count = 6, Motion = "Swarm", Size = 0.45, Status = "Chilly" },
	Sun = { Item = "Ball", Count = 7, Motion = "Orbit", Size = 0.2, Colors = { rgb(255, 210, 31), rgb(255, 157, 46) }, Glow = true },
	Cactus = { Item = "MiniButterfly", Count = 2, Motion = "Swarm", Size = 0.7, Colors = { rgb(255, 210, 31) } },
	Dune = { Item = "Ball", Count = 10, Motion = "Orbit", Size = 0.17, Colors = { rgb(237, 200, 136), rgb(217, 164, 90) } },
	Fossil = { Item = "Ball", Count = 4, Motion = "Rise", Size = 0.2, Colors = { rgb(203, 184, 148) } },
	Crystal = { Item = "Ball", Count = 6, Motion = "Orbit", Size = 0.18, Colors = { rgb(168, 236, 246), rgb(201, 168, 240) }, Glow = true, Status = "Focus" },
	Candy = { Item = "Ball", Count = 7, Motion = "Orbit", Size = 0.32, Colors = { rgb(255, 111, 168), rgb(122, 208, 255), rgb(255, 210, 31), rgb(155, 224, 122) }, Status = "Sugar" },
	Lantern = { Item = "Ball", Count = 7, Motion = "Swarm", Size = 0.18, Colors = { rgb(255, 226, 122) }, Glow = true, Status = "Bright" },
	Rainbow = { Item = "Ball", Count = 12, Motion = "Orbit", Size = 0.32, Colors = RAINBOW, Glow = true, Status = "Colorful" },
	Bog = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.32, Colors = { rgb(143, 163, 82) }, Status = "Muddy" },
	Toxic = { Item = "Ball", Count = 8, Motion = "Rise", Size = 0.3, Colors = { rgb(170, 240, 40) }, Glow = true, Status = "Poisoned" },
	Jelly = { Item = "Ball", Count = 7, Motion = "Rise", Size = 0.3, Colors = { rgb(200, 255, 240), rgb(255, 154, 192) }, Status = "Tingly" },
	Eyeball = { Item = "Ball", Count = 5, Motion = "Swarm", Size = 0.14, Colors = { rgb(40, 40, 46) }, Status = "Creepy" },
	Blossom = { Item = "MiniPetal", Count = 9, Motion = "Fall", Size = 0.45 },
	Heart = { Item = "MiniHeart", Count = 12, Motion = "Rise", Size = 0.6, Status = "Love" },
	Butterfly = { Item = "MiniButterfly", Count = 6, Motion = "Swarm", Size = 0.75, Status = "Flutter" },
	Ash = { Item = "Ball", Count = 7, Motion = "Fall", Size = 0.17, Colors = { rgb(90, 87, 94), rgb(255, 122, 46) } },
	Lava = { Item = "Ball", Count = 9, Motion = "Rise", Size = 0.22, Colors = { rgb(255, 106, 24), rgb(255, 181, 46) }, Glow = true, Status = "Burning" },
	Obsidian = { Item = "Ball", Count = 5, Motion = "Orbit", Size = 0.24, Colors = { rgb(74, 64, 104) } },
	Phoenix = { Item = "Ball", Count = 10, Motion = "Orbit", Size = 0.24, Colors = { rgb(255, 122, 30), rgb(255, 198, 46), rgb(232, 50, 30) }, Glow = true, Status = "Reborn" },
	Void = { Item = "Ball", Count = 10, Motion = "Sink", Size = 0.24, Colors = { rgb(182, 156, 255), rgb(74, 52, 128) }, Glow = true, Status = "Pulled" },
	Star = { Item = "MiniStar", Count = 7, Motion = "Orbit", Size = 0.5, Status = "Starlight" },
	Moon = { Item = "MiniStar", Count = 6, Motion = "Swarm", Size = 0.4, Status = "Moonwalk" },
	Planet = { Item = "Ball", Count = 5, Motion = "Orbit", Size = 0.45, Colors = { rgb(216, 220, 240), rgb(143, 208, 232), rgb(255, 196, 138) }, Status = "Orbit" },
	Coral = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.2, Colors = { rgb(200, 240, 255) } },
	Shell = { Item = "Ball", Count = 5, Motion = "Orbit", Size = 0.17, Colors = { rgb(255, 241, 221), rgb(255, 201, 168) } },
	Coconut = { Item = "MiniLeaf", Count = 4, Motion = "Fall", Size = 0.55 },
	Pearl = { Item = "Ball", Count = 8, Motion = "Orbit", Size = 0.2, Colors = { rgb(255, 246, 251) }, Glow = true, Status = "Lucky" },
	Squire = { Item = "MiniStar", Count = 3, Motion = "Orbit", Size = 0.35, Colors = { rgb(220, 226, 240) } },
	Tower = { Item = "MiniPetal", Count = 5, Motion = "Fall", Size = 0.35, Colors = { rgb(255, 198, 46), rgb(167, 88, 224) } },
	Jewel = { Item = "Ball", Count = 8, Motion = "Swarm", Size = 0.2, Colors = { rgb(255, 179, 214), rgb(255, 198, 46) }, Glow = true, Status = "Focus" },
	Click = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.3, Colors = { rgb(216, 240, 184) } },
	Yeti = { Item = "MiniFlake", Count = 12, Motion = "Fall", Size = 0.7, Status = "Chilly" },
	King = { Item = "Ball", Count = 9, Motion = "Orbit", Size = 0.35, Colors = { rgb(255, 198, 46) }, Glow = true },
	Witch = { Item = "Ball", Count = 9, Motion = "Rise", Size = 0.35, Colors = { rgb(170, 240, 40), rgb(167, 88, 224) }, Glow = true, Status = "Poisoned" },
}

function Auras.StatusOf(mushroomId)
	local aura = Auras.List[mushroomId]
	return aura and aura.Status and Auras.Status[aura.Status]
end

-- Škodí efekt hráči?
function Auras.IsBad(status)
	return status.Damage ~= nil or (status.Speed or 0) < 0
end

-- Jak dlouho efekt působí po tom, co hráč od houby odejde. Čím vzácnější (a u bossů těžší) houba, tím déle.
function Auras.Duration(mushroomId)
	local status, data = Auras.StatusOf(mushroomId), MushroomData[mushroomId]
	local seconds = Auras.IsBad(status) and 3 + 2 * data.RarityLevel or 8 + 5 * data.RarityLevel
	return math.floor(seconds * (data.MinHP and 1.5 or 1) + 0.5)
end

-- Efekty se hráči posílají jako text "id,konec,délka;id,konec,délka", konec je serverový čas.
function Auras.Encode(effects)
	local parts = {}
	for _, effect in ipairs(effects) do
		table.insert(parts, string.format("%s,%.1f,%d", effect.Id, effect.Until, effect.Total))
	end
	return table.concat(parts, ";")
end

-- Právě působící efekty: { Id, Status, Left, Total, Until }.
function Auras.Effects(player)
	local result = {}
	local now = workspace:GetServerTimeNow()
	for id, ending, total in (player:GetAttribute("Effects") or ""):gmatch("(%w+),([%d%.]+),(%d+)") do
		local left = tonumber(ending) - now
		if left > 0 and Auras.StatusOf(id) then
			table.insert(result, { Id = id, Status = Auras.StatusOf(id), Left = left, Total = tonumber(total), Until = tonumber(ending) })
		end
	end
	return result
end

-- Všechny efekty dohromady: rychlosti, skoky, léčení a zranění se sčítají, násobiče berou ten vyšší. Bez efektu nil.
function Auras.Active(player)
	local effects = Auras.Effects(player)
	if #effects == 0 then
		return nil
	end
	local sum = {}
	for _, effect in ipairs(effects) do
		for name, value in pairs(effect.Status) do
			if name == "Speed" or name == "Jump" or name == "Heal" or name == "Damage" then
				sum[name] = (sum[name] or 0) + value
			elseif name == "Value" or name == "XP" then
				sum[name] = math.max(sum[name] or 1, value)
			end
		end
	end
	if sum.Speed then
		sum.Speed = math.clamp(sum.Speed, -0.45, 0.45)
	end
	return sum
end

-- Kde je drobnost číslo index v čase t. radius a height popisují houbu (nebo hráče). Vrací posun, natočení a velikost 0 až 1.
function Auras.Path(motion, index, count, t, radius, height)
	local share = index / count
	local turn = share * math.pi * 2
	if motion == "Rise" or motion == "Fall" then
		local life = (t * 0.28 + share + (index * 0.37) % 1) % 1
		local reach = radius * (0.55 + 0.45 * math.sin(index * 5.3) ^ 2)
		local angle = turn * 2.4 + math.sin(t * 0.9 + index) * 0.35
		local up = motion == "Rise" and life or 1 - life
		local size = math.min(1, life * 6, (1 - life) * 4)
		return Vector3.new(math.cos(angle) * reach, 0.2 + up * height * 1.35, math.sin(angle) * reach), math.sin(t * 1.6 + index) * 0.6 + angle, size
	elseif motion == "Orbit" then
		local angle = turn + t * 1.1
		return Vector3.new(math.cos(angle) * radius * 1.15, height * (0.55 + 0.28 * math.sin(t * 1.3 + index * 1.9)), math.sin(angle) * radius * 1.15), -angle, 1
	elseif motion == "Sink" then
		local life = (t * 0.4 + share) % 1
		local angle = turn + life * 5
		local reach = radius * 1.5 * (1 - life)
		return Vector3.new(math.cos(angle) * reach, height * (0.75 + 0.25 * math.sin(index * 3) * (1 - life)), math.sin(angle) * reach), angle, math.min(1, life * 5, (1 - life) * 5)
	end
	-- Swarm: poletuje sem a tam po nepravidelných smyčkách.
	local a, b = t * (0.9 + (index % 3) * 0.2) + index * 2.4, t * 1.7 + index * 1.3
	local x, z = math.cos(a) * radius * 1.1 + math.sin(b) * 0.5, math.sin(a) * radius * 1.1 + math.cos(b * 0.8) * 0.5
	return Vector3.new(x, height * (0.6 + 0.35 * math.sin(b * 0.7 + index)), z), -a, 1
end

return Auras
