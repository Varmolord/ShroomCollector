-- Co kolem hub létá a jaký efekt dají hráči, který k nim přijde.
local Cooking = require(script.Parent:WaitForChild("Cooking"))
local Camps = require(script.Parent:WaitForChild("Camps"))
local Fountain = require(script.Parent:WaitForChild("Fountain"))
local MushroomData = require(script.Parent:WaitForChild("MushroomData"))

local Auras = {}

local rgb = Color3.fromRGB
local RAINBOW = { rgb(238, 66, 86), rgb(255, 138, 46), rgb(255, 210, 31), rgb(95, 194, 74), rgb(61, 149, 220), rgb(167, 88, 224) }

-- Efekty na hráči. Jak dlouho působí, počítá Auras.Duration.
-- Power násobí hráčovy rány, Guard ubírá z těch, které dostane, Energy násobí obnovu energie.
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
	Cozy = { Name = "Cozy", Text = "The cold can't touch you", Resist = "Cold" },
	Cool = { Name = "Cool breeze", Text = "The heat can't touch you", Resist = "Heat" },
	Guided = { Name = "Guided", Text = "You see through the fog", Resist = "Fog" },
	Rich = { Name = "Treasure hunter", Text = "Mushrooms worth +50%", Value = 1.5 },
	DrinkRoot = { Name = "Foamy moustache", Text = "Energy returns 30% faster", Energy = 1.3 },
	DrinkBerry = { Name = "Berry merry", Text = "+8% speed", Speed = 0.08 },
	DrinkMilk = { Name = "Sweet dreams", Text = "Healing", Heal = 1.5 },
	Cheers = { Name = "Good company", Text = "+20% XP from picking", XP = 1.2 },
	Chilly = { Name = "Chilly", Text = "15% slower", Speed = -0.15 },
	Muddy = { Name = "Stuck in mud", Text = "25% slower", Speed = -0.25 },
	Pulled = { Name = "Pulled by the void", Text = "20% slower", Speed = -0.2 },
	Poisoned = { Name = "Poisoned", Text = "Losing health", Damage = 3 },
	Spores = { Name = "Spores in your eyes", Text = "You can hardly see", Blind = true },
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
	Reefback = { Item = "Ball", Count = 9, Motion = "Rise", Size = 0.35, Colors = { rgb(200, 240, 255), rgb(255, 217, 238) } },
	Witch = { Item = "Ball", Count = 9, Motion = "Rise", Size = 0.35, Colors = { rgb(170, 240, 40), rgb(167, 88, 224) }, Glow = true, Status = "Poisoned" },
	Puffball = { Item = "Ball", Count = 4, Motion = "Rise", Size = 0.22, Colors = { rgb(205, 185, 142), rgb(243, 234, 214) }, Status = "Spores" },
	Trumpet = { Item = "Ball", Count = 5, Motion = "Rise", Size = 0.18, Colors = { rgb(122, 100, 116) } },
	Bracket = { Item = "MiniLeaf", Count = 5, Motion = "Fall", Size = 0.45, Colors = { rgb(217, 138, 62) } },
	Acorncap = { Item = "MiniLeaf", Count = 6, Motion = "Swarm", Size = 0.45, Colors = { rgb(201, 138, 74) }, Status = "Sugar" },
	Snowman = { Item = "MiniFlake", Count = 5, Motion = "Fall", Size = 0.42 },
	Snowflake = { Item = "MiniFlake", Count = 6, Motion = "Orbit", Size = 0.5 },
	Frozen = { Item = "MiniFlake", Count = 6, Motion = "Fall", Size = 0.4, Status = "Chilly" },
	Pinecap = { Item = "MiniStar", Count = 5, Motion = "Orbit", Size = 0.3, Status = "Cozy" },
	Aurora = { Item = "Ball", Count = 8, Motion = "Rise", Size = 0.2, Colors = { rgb(90, 255, 192), rgb(111, 208, 255), rgb(197, 138, 255) }, Glow = true, Status = "Focus" },
	Wheel = { Item = "Ball", Count = 5, Motion = "Rise", Size = 0.17, Colors = { rgb(237, 200, 136) } },
	Skullcap = { Item = "Ball", Count = 6, Motion = "Orbit", Size = 0.2, Colors = { rgb(243, 232, 207) } },
	Mesa = { Item = "Ball", Count = 5, Motion = "Orbit", Size = 0.17, Colors = { rgb(224, 138, 78) } },
	Tumble = { Item = "Ball", Count = 4, Motion = "Swarm", Size = 0.15, Colors = { rgb(214, 171, 102) } },
	Sombrero = { Item = "MiniButterfly", Count = 6, Motion = "Swarm", Size = 0.6, Colors = { rgb(255, 210, 31) }, Status = "Cool" },
	Rattler = { Item = "Ball", Count = 8, Motion = "Sink", Size = 0.2, Colors = { rgb(201, 152, 74) }, Glow = true, Status = "Poisoned" },
	Starfish = { Item = "Ball", Count = 5, Motion = "Rise", Size = 0.2, Colors = { rgb(200, 240, 255) } },
	Urchin = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.2, Colors = { rgb(160, 111, 216) } },
	Anemone = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.22, Colors = { rgb(255, 154, 200), rgb(255, 240, 106) }, Status = "Love" },
	Crabcap = { Item = "Ball", Count = 5, Motion = "Swarm", Size = 0.15, Colors = { rgb(255, 176, 138) } },
	Parasol = { Item = "MiniButterfly", Count = 4, Motion = "Swarm", Size = 0.6, Status = "Tingly" },
	Prism = { Item = "Ball", Count = 6, Motion = "Orbit", Size = 0.2, Colors = { rgb(238, 66, 86), rgb(255, 210, 31), rgb(61, 149, 220) }, Status = "Focus" },
	Pinwheel = { Item = "MiniPetal", Count = 5, Motion = "Orbit", Size = 0.4, Colors = { rgb(255, 111, 168), rgb(255, 210, 31), rgb(111, 176, 255) }, Status = "Sugar" },
	Bubbles = { Item = "Ball", Count = 4, Motion = "Rise", Size = 0.3, Colors = { rgb(159, 216, 255), rgb(255, 184, 230) } },
	Unicorn = { Item = "MiniStar", Count = 8, Motion = "Swarm", Size = 0.35, Status = "Starlight" },
	Cloud = { Item = "Ball", Count = 6, Motion = "Fall", Size = 0.2, Colors = { rgb(122, 208, 255) }, Status = "Flutter" },
	Lollipop = { Item = "Ball", Count = 5, Motion = "Orbit", Size = 0.25, Colors = { rgb(255, 79, 138), rgb(138, 92, 255) }, Status = "Sugar" },
	Flytrap = { Item = "MiniButterfly", Count = 6, Motion = "Swarm", Size = 0.5, Colors = { rgb(168, 200, 74) } },
	Cauldron = { Item = "Ball", Count = 8, Motion = "Rise", Size = 0.28, Colors = { rgb(138, 240, 58) }, Glow = true, Status = "Lucky" },
	Tentacle = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.22, Colors = { rgb(106, 74, 138) }, Status = "Muddy" },
	Lilypad = { Item = "MiniButterfly", Count = 5, Motion = "Swarm", Size = 0.6 },
	Ribs = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.22, Colors = { rgb(168, 240, 80) } },
	Wisp = { Item = "Ball", Count = 8, Motion = "Swarm", Size = 0.2, Colors = { rgb(122, 255, 216) }, Glow = true, Status = "Guided" },
	Tulip = { Item = "MiniPetal", Count = 5, Motion = "Fall", Size = 0.4, Colors = { rgb(255, 122, 148) } },
	Sakura = { Item = "MiniPetal", Count = 8, Motion = "Fall", Size = 0.45, Colors = { rgb(255, 179, 207) }, Status = "Reborn" },
	Teapot = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.22, Colors = { rgb(255, 255, 255) }, Status = "Sugar" },
	Fan = { Item = "MiniPetal", Count = 5, Motion = "Swarm", Size = 0.4 },
	Rose = { Item = "MiniPetal", Count = 6, Motion = "Fall", Size = 0.4, Colors = { rgb(232, 80, 110) }, Status = "Love" },
	Lotus = { Item = "Ball", Count = 8, Motion = "Rise", Size = 0.15, Colors = { rgb(255, 226, 122) }, Glow = true, Status = "Focus" },
	Daisy = { Item = "MiniPetal", Count = 4, Motion = "Fall", Size = 0.35, Colors = { rgb(255, 255, 255) } },
	Crown = { Item = "Ball", Count = 8, Motion = "Orbit", Size = 0.2, Colors = { rgb(255, 198, 46) }, Glow = true, Status = "Lucky" },
	Chalice = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.2, Colors = { rgb(192, 42, 122) }, Status = "Reborn" },
	Shield = { Item = "Ball", Count = 6, Motion = "Orbit", Size = 0.17, Colors = { rgb(195, 202, 214) } },
	Jester = { Item = "MiniStar", Count = 5, Motion = "Swarm", Size = 0.3, Colors = { rgb(210, 53, 74), rgb(63, 111, 216), rgb(240, 181, 46) }, Status = "Sugar" },
	Chest = { Item = "Ball", Count = 8, Motion = "Orbit", Size = 0.2, Colors = { rgb(255, 215, 94) }, Glow = true, Status = "Rich" },
	Scepter = { Item = "Ball", Count = 5, Motion = "Orbit", Size = 0.22, Colors = { rgb(192, 74, 240) }, Status = "Focus" },
	Geyser = { Item = "Ball", Count = 5, Motion = "Rise", Size = 0.3, Colors = { rgb(200, 244, 251) }, Status = "Cool" },
	Ember = { Item = "Ball", Count = 4, Motion = "Rise", Size = 0.17, Colors = { rgb(255, 154, 30) }, Status = "Burning" },
	Dragon = { Item = "Ball", Count = 8, Motion = "Rise", Size = 0.22, Colors = { rgb(255, 138, 46) }, Glow = true, Status = "Burning" },
	Furnace = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.25, Colors = { rgb(138, 128, 136) } },
	Torch = { Item = "Ball", Count = 5, Motion = "Rise", Size = 0.2, Colors = { rgb(255, 198, 46) }, Status = "Bright" },
	Basalt = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.17, Colors = { rgb(255, 122, 46) } },
	Comet = { Item = "MiniStar", Count = 5, Motion = "Swarm", Size = 0.35, Status = "Moonwalk" },
	Rocket = { Item = "Ball", Count = 6, Motion = "Fall", Size = 0.3, Colors = { rgb(216, 212, 240) }, Status = "Orbit" },
	Ufo = { Item = "Ball", Count = 8, Motion = "Rise", Size = 0.22, Colors = { rgb(138, 255, 192) }, Glow = true, Status = "Orbit" },
	Dish = { Item = "Ball", Count = 5, Motion = "Sink", Size = 0.2, Colors = { rgb(138, 154, 255) } },
	Galaxy = { Item = "MiniStar", Count = 9, Motion = "Orbit", Size = 0.35, Status = "Starlight" },
	Alien = { Item = "Ball", Count = 6, Motion = "Swarm", Size = 0.18, Colors = { rgb(122, 216, 90) }, Status = "Creepy" },
}

-- Jídla z kotlíku mají vlastní efekty, kolem hráče stoupá pára v barvě vývaru.
for _, meal in ipairs(Cooking.List) do
	Auras.Status[meal.Id] = meal.Status
	for _, id in ipairs({ meal.Id, "Fine" .. meal.Id }) do
		Auras.List[id] = { Item = "Ball", Count = 6, Motion = "Rise", Size = 0.2, Colors = { meal.Color }, Glow = meal.Glass, Status = meal.Id }
	end
end

-- Přísady do ohně: bonus mají všichni, kdo u něj sedí.
for _, boost in ipairs(Camps.Boosts) do
	if boost.Status then
		Auras.Status[boost.Id] = boost.Status
		Auras.List[boost.Id] = { Item = "Ball", Count = 4, Motion = "Rise", Size = 0.16, Colors = { boost.Color }, Glow = true, Status = boost.Id }
	end
end

-- Štěstí z kašny, pro každé procento jedno. Group = z jedné skupiny působí vždy jen ten nejsilnější.
for percent = 1, Fountain.MostLuck do
	local id = "Wish" .. percent
	Auras.Status[id] = { Name = "Fountain's luck", Text = "+" .. percent .. "% luck", Luck = percent / 100, Group = "Wish" }
	Auras.List[id] = { Item = "Ball", Count = 6, Motion = "Orbit", Size = 0.17, Colors = { rgb(255, 215, 94), rgb(190, 236, 255) }, Glow = true, Status = id }
end

-- Pití z hospody a přiťuknutí (délku říká server).
for _, id in ipairs({ "DrinkRoot", "DrinkBerry", "DrinkMilk", "Cheers" }) do
	Auras.List[id] = { Item = "Ball", Count = 5, Motion = "Rise", Size = 0.15, Colors = { rgb(255, 246, 223), rgb(229, 160, 44) }, Glow = false, Status = id }
end

function Auras.StatusOf(mushroomId)
	local aura = Auras.List[mushroomId]
	return aura and aura.Status and Auras.Status[aura.Status]
end

-- Škodí efekt hráči?
function Auras.IsBad(status)
	return status.Blind == true or status.Damage ~= nil or (status.Speed or 0) < 0
end

-- Jak dlouho efekt působí po tom, co hráč od houby odejde. Čím vzácnější (a u bossů těžší) houba, tím déle.
function Auras.Duration(mushroomId)
	if Camps.Boost(mushroomId) then
		return Camps.StaySeconds
	end
	local _, _, long = Cooking.Of(mushroomId)
	if long then
		return long
	end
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
	local result, text = {}, player:GetAttribute("Effects") or ""
	if text == "" then
		return result
	end
	local now = workspace:GetServerTimeNow()
	for id, ending, total in text:gmatch("(%w+),([%d%.]+),(%d+)") do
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
			elseif name == "Value" or name == "XP" or name == "AllXP" or name == "Power" or name == "Energy" then
				sum[name] = math.max(sum[name] or 1, value)
			elseif name == "Luck" then
				sum.Luck = math.max(sum.Luck or 0, value)
			elseif name == "Guard" then
				sum.Guard = math.max(sum.Guard or 0, value)
			end
		end
	end
	if sum.Speed then
		sum.Speed = math.clamp(sum.Speed, -0.45, 0.45)
	end
	return sum
end

-- Chrání právě nějaký efekt hráče před zimou, horkem nebo mlhou?
function Auras.Resists(player, kind)
	for _, effect in ipairs(Auras.Effects(player)) do
		if effect.Status.Resist == kind then
			return true
		end
	end
	return false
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
