-- Tři varianty každé houby: obyčejná, neobvyklá a vzácná. Liší se barvou, tvarem, cenou
-- a hlavně tím, jakou má hráč při sběru šanci, že z ní dostane kus o stupeň lepší rarity.
local MushroomData = require(script.Parent:WaitForChild("MushroomData"))
local Progression = require(script.Parent:WaitForChild("Progression"))

local Variants = {}

-- Chance = váha při růstu, Luck = šance na lepší raritu při sebrání, Value a XP násobí odměnu, HP životy bosse.
Variants.Tiers = {
	{ Chance = 72, Rarity = 1, Luck = 0.04, Value = 1, XP = 1, HP = 1, Label = "Common find" },
	{ Chance = 22, Rarity = 3, Luck = 0.18, Value = 1.8, XP = 1.4, HP = 1.3, Label = "Unusual find" },
	{ Chance = 6, Rarity = 5, Luck = 0.45, Value = 4, XP = 2.2, HP = 1.7, Label = "Rare find" },
}
Variants.LuckyValue = 2.5
Variants.LuckyXP = 2
local LADDER = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

-- { jméno, odstín 0 až 1 (nil = beze změny), sytost, světlost, tvar, odstín hlavní barvy předlohy (když ho nejde poznat sám) }
local LOOKS = {
	Button = { { "Toffee button", 0.06, 1.7, 0.8, "Tall" }, { "Pearl button", 0.12, 0.35, 1.3, "Trio" } },
	Red = { { "Sunset cap", 0.08, 1, 1.1, "Wide" }, { "Midnight cap", 0.66, 0.9, 0.8, "Twin" } },
	Honey = { { "Clover honey", 0.2, 0.8, 1, "Tall" }, { "Royal honey", 0.82, 0.7, 0.95, "Wide" } },
	Morel = { { "Smoky morel", 0.07, 0.35, 0.7, "Twin" }, { "Truffle morel", 0.86, 0.75, 0.7, "Trio" } },
	Moss = { { "Autumn moss", 0.09, 1.2, 1.15, "Wide" }, { "Glowmoss", 0.45, 1.3, 1.25, "Twin" } },
	Golden = { { "Rose gold shroom", 0.97, 0.7, 1, "Tall" }, { "Platinum shroom", 0.55, 0.18, 1.1, "Trio" } },
	Click = { { "Swamp brute", 0.17, 0.9, 0.8 }, { "Crimson brute", 0.99, 1, 0.95 } },
	Iced = { { "Teal icicle", 0.47, 1, 0.95, "Tall" }, { "Violet icicle", 0.76, 0.8, 1, "Trio" } },
	Snowcap = { { "Minty snowcap", 0.43, 1.4, 1, "Wide" }, { "Aurora snowcap", 0.82, 1.6, 1, "Twin" } },
	Igloo = { { "Dawn igloo", 0.95, 1.6, 1, "Tall" }, { "Black ice igloo", 0.62, 2.2, 0.55, "Twin" } },
	Frostbell = { { "Silver bell", 0.58, 0.25, 1.15, "Tall" }, { "Northern light bell", 0.4, 1, 1, "Trio" } },
	Yeti = { { "Cave yeti", 0.08, 0.6, 0.75 }, { "Storm yeti", 0.75, 0.9, 0.85 } },
	Sun = { { "Ember sun", 0.05, 1, 1, "Wide" }, { "Eclipse sun", 0.77, 0.8, 0.75, "Tall" } },
	Cactus = { { "Barrel cactus", 0.2, 0.9, 1.05, "Wide" }, { "Moonlight cactus", 0.53, 0.9, 0.95, "Trio" } },
	Dune = { { "Red dune", 0.03, 1.2, 0.85, "Wide" }, { "White sand dune", 0.13, 0.25, 1.25, "Twin" } },
	Fossil = { { "Amber fossil", 0.1, 1.8, 1.05, "Tall" }, { "Opal fossil", 0.5, 0.8, 1.15, "Wide" } },
	Coral = { { "Sunny coral", 0.11, 1, 1.1, "Wide" }, { "Deep sea coral", 0.72, 1, 0.9, "Tall" } },
	Shell = { { "Lagoon shell", 0.47, 0.9, 1, "Wide" }, { "Mermaid shell", 0.78, 0.8, 1, "Twin" } },
	Coconut = { { "Green coconut", 0.26, 0.95, 1.35, "Tall", 0.06 }, { "Golden coconut", 0.12, 1.3, 1.9, "Twin", 0.06 } },
	Jelly = { { "Peach jelly", 0.06, 1, 1.05, "Tall" }, { "Abyss jelly", 0.69, 1.3, 0.75, "Wide" } },
	Pearl = { { "Rose pearl", 0.93, 1, 1.05, "Wide" }, { "Black pearl", 0.6, 0.9, 0.45, "Twin" } },
	Crystal = { { "Rose crystal", 0.92, 1, 1, "Tall" }, { "Emerald crystal", 0.38, 1.3, 0.9, "Trio" } },
	Candy = { { "Minty candy", 0.44, 1, 1, "Tall" }, { "Blueberry candy", 0.68, 1, 0.95, "Twin" } },
	Lantern = { { "Jade lantern", 0.4, 0.9, 0.95, "Wide" }, { "Spirit lantern", 0.55, 0.9, 1.05, "Tall" } },
	Rainbow = { { "Pastel rainbow", nil, 0.5, 1.2, "Wide" }, { "Midnight rainbow", 0.6, 1.2, 0.6, "Tall" } },
	Bog = { { "Rusty bog", 0.04, 1.2, 0.95, "Wide" }, { "Ghost bog", 0.45, 0.6, 1.3, "Trio" } },
	Toxic = { { "Acid toxic", 0.14, 1.1, 1, "Tall" }, { "Radioactive toxic", 0.93, 1.1, 1, "Twin" } },
	Eyeball = { { "Jaundiced eyeball", 0.13, 1, 1 }, { "Demon eyeball", 0.98, 1.2, 0.75 } },
	Reefback = { { "Lava reefback", 0.03, 1, 0.9, nil, 0.52 }, { "Moonlit reefback", 0.72, 1, 0.8, nil, 0.52 } },
	Witch = { { "Hedge witch", 0.08, 0.9, 0.9 }, { "Frost witch", 0.56, 0.9, 1 } },
	Blossom = { { "Lilac blossom", 0.77, 0.9, 1, "Tall" }, { "Golden blossom", 0.13, 1.4, 1, "Trio" } },
	Heart = { { "Peach heart", 0.06, 0.8, 1.1, "Wide" }, { "Midnight heart", 0.72, 0.8, 0.8, "Twin" } },
	Butterfly = { { "Monarch butterfly", 0.06, 1.3, 1 }, { "Moth butterfly", 0.35, 0.7, 0.9 } },
	Squire = { { "Bronze squire", 0.07, 2.4, 0.85, "Wide" }, { "Black squire", 0.7, 1.6, 0.45, "Tall" } },
	Tower = { { "Sandstone tower", 0.1, 2, 1, "Wide" }, { "Obsidian tower", 0.73, 1.2, 0.5, "Tall" } },
	Jewel = { { "Sapphire jewel", 0.61, 1, 0.95, "Tall", 0.93 }, { "Emerald jewel", 0.4, 1, 0.95, "Trio", 0.93 } },
	King = { { "Usurper king", 0.98, 1, 0.8 }, { "Emerald king", 0.4, 1, 0.8 } },
	Ash = { { "Warm ash", 0.04, 1.2, 1.2, "Wide" }, { "Blue flame ash", 0.56, 1.3, 1, "Trio" } },
	Lava = { { "Sulphur lava", 0.15, 1, 1.05, "Tall" }, { "Purple lava", 0.8, 1, 1, "Twin" } },
	Obsidian = { { "Red obsidian", 0.99, 2.6, 2.1, "Wide", 0.7 }, { "Green obsidian", 0.4, 2.4, 2, "Twin", 0.7 } },
	Phoenix = { { "Azure phoenix", 0.56, 1, 1, "Tall" }, { "White phoenix", 0.12, 0.35, 1.25, "Wide" } },
	Void = { { "Hollow void", 0.95, 1, 0.95, "Tall" }, { "Living void", 0.45, 1.1, 0.95, "Twin" } },
	Star = { { "Falling star", 0.04, 1, 1, "Tall" }, { "North star", 0.52, 0.8, 1.1, "Trio" } },
	Moon = { { "Blood moon", 0.01, 1.1, 0.85, "Wide" }, { "Blue moon", 0.6, 1.1, 0.95, "Tall" } },
	Planet = { { "Ice planet", 0.54, 0.8, 1, "Tall", 0.07 }, { "Jade planet", 0.38, 0.9, 0.9, "Wide", 0.07 } },
	Puffball = { { "Cocoa puffball", 0.05, 1.5, 0.75, "Wide" }, { "Violet puffball", 0.77, 1.8, 0.9, "Trio" } },
	Trumpet = { { "Copper trumpet", 0.05, 2.4, 1.7, "Tall" }, { "Midnight trumpet", 0.62, 3, 1.5, "Twin" } },
	Bracket = { { "Turkey tail", 0.55, 0.7, 0.85, "Tall", 0.07 }, { "Ruby bracket", 0.97, 1, 0.85, "Wide", 0.07 } },
	Acorncap = { { "Green acorn", 0.25, 0.9, 1.1, "Wide" }, { "Golden acorn", 0.13, 1.3, 1.7, "Twin" } },
	Snowman = { { "Grape snowman", 0.78, 1, 0.9, "Tall", 0.6 }, { "Ruby snowman", 0.98, 1, 0.95, "Trio", 0.6 } },
	Snowflake = { { "Mint snowflake", 0.43, 1.6, 1, "Wide" }, { "Lilac snowflake", 0.8, 1.6, 1, "Twin" } },
	Frozen = { { "Frozen lime", 0.28, 1, 1, "Tall", 0 }, { "Frozen berry", 0.72, 1, 1, "Wide", 0 } },
	Pinecap = { { "Blue spruce", 0.57, 1.1, 1.1, "Tall", 0.43 }, { "Pink pine", 0.92, 0.9, 1.7, "Twin", 0.43 } },
	Aurora = { { "Sunset aurora", 0.95, 1, 1, "Tall", 0.45 }, { "Solar aurora", 0.13, 1.1, 1, "Wide", 0.45 } },
	Wheel = { { "Painted wheel", 0.99, 1.4, 1.2, "Wide", 0.08 }, { "Ghost wheel", 0.52, 0.8, 1.5, "Tall", 0.08 } },
	Skullcap = { { "Sugar skull", 0.5, 3, 1, "Wide", 0.1 }, { "Cursed skull", 0.77, 3, 0.75, "Tall", 0.1 } },
	Mesa = { { "Painted mesa", 0.11, 1.1, 1.1, "Tall", 0.04 }, { "Purple mesa", 0.8, 0.8, 0.9, "Twin", 0.04 } },
	Tumble = { { "Red tumbler", 0.01, 1.1, 0.9, "Wide", 0.1 }, { "Silver tumbler", 0.55, 0.3, 1.3, "Twin", 0.1 } },
	Sombrero = { { "Fiesta sombrero", 0.9, 1, 1, "Wide", 0.11 }, { "Midnight sombrero", 0.65, 1, 0.6, "Tall", 0.11 } },
	Rattler = { { "Coral rattler", 0.99, 1.3, 1, "Tall", 0.09 }, { "Emerald rattler", 0.38, 1.1, 0.95, "Wide", 0.09 } },
	Starfish = { { "Blue starfish", 0.57, 1, 1, "Tall", 0.06 }, { "Sun starfish", 0.13, 1.1, 1.05, "Trio", 0.06 } },
	Urchin = { { "Red urchin", 0.98, 1, 1.2, "Wide", 0.74 }, { "Green urchin", 0.4, 0.9, 1.3, "Twin", 0.74 } },
	Anemone = { { "Lagoon anemone", 0.48, 1, 1, "Wide", 0.93 }, { "Violet anemone", 0.76, 1, 1, "Trio", 0.93 } },
	Crabcap = { { "Blue crab", 0.58, 1, 1, "Wide", 0.02 }, { "Golden crab", 0.12, 1, 1.05, "Twin", 0.02 } },
	Parasol = { { "Watermelon parasol", 0.97, 1, 1, "Wide", 0.52 }, { "Royal parasol", 0.75, 1, 0.9, "Tall", 0.52 } },
	Prism = { { "Rose prism", 0.92, 2, 1, "Tall", 0.55 }, { "Shadow prism", 0.7, 3, 0.6, "Twin", 0.55 } },
	Pinwheel = { { "Mint pinwheel", 0.4, 0.7, 1, "Tall", 0.78 }, { "Night pinwheel", 0.7, 1.2, 0.7, "Trio", 0.78 } },
	Bubbles = { { "Bubblegum", 0.92, 1.2, 1, "Wide", 0.57 }, { "Slime bubbles", 0.33, 1.4, 1, "Trio", 0.57 } },
	Unicorn = { { "Golden unicorn", 0.13, 1.5, 1, "Tall", 0.93 }, { "Night unicorn", 0.7, 3, 0.55, "Twin", 0.93 } },
	Cloud = { { "Storm cloud", 0.62, 1, 0.62, "Wide", 0.57 }, { "Sunset cloud", 0.93, 1.2, 1, "Trio", 0.57 } },
	Lollipop = { { "Lime lollipop", 0.27, 1, 1, "Tall", 0.94 }, { "Cola lollipop", 0.05, 1, 0.55, "Twin", 0.94 } },
	Flytrap = { { "Venom flytrap", 0.78, 1, 0.9, "Tall", 0.22 }, { "Frost flytrap", 0.52, 0.9, 1.1, "Twin", 0.22 } },
	Cauldron = { { "Love potion", 0.92, 1, 1, "Wide", 0.26 }, { "Frost potion", 0.53, 1, 1.05, "Tall", 0.26 } },
	Tentacle = { { "Crimson tentacle", 0.98, 1.2, 1, "Tall", 0.74 }, { "Abyss tentacle", 0.55, 1.3, 0.8, "Wide", 0.74 } },
	Lilypad = { { "Autumn lilypad", 0.09, 1, 1.1, "Wide", 0.27 }, { "Moon lilypad", 0.6, 0.9, 1, "Trio", 0.27 } },
	Ribs = { { "Rusty ribs", 0.04, 2.5, 0.85, "Tall", 0.13 }, { "Spirit ribs", 0.5, 2.5, 1, "Wide", 0.13 } },
	Wisp = { { "Ember wisp", 0.07, 1, 1, "Tall", 0.45 }, { "Phantom wisp", 0.79, 0.9, 1, "Wide", 0.45 } },
	Tulip = { { "Yellow tulip", 0.13, 1, 1.1, "Tall", 0.97 }, { "Black tulip", 0.8, 0.8, 0.45, "Trio", 0.97 } },
	Sakura = { { "White sakura", 0.93, 0.25, 1.1, "Wide", 0.94 }, { "Jade sakura", 0.4, 1.3, 0.9, "Tall", 0.94 } },
	Teapot = { { "Matcha teapot", 0.3, 0.9, 0.9, "Wide", 0.94 }, { "Royal teapot", 0.68, 1.3, 0.95, "Twin", 0.94 } },
	Fan = { { "Jade fan", 0.42, 1, 0.95, "Wide", 0.93 }, { "Gold fan", 0.12, 1.4, 1, "Tall", 0.93 } },
	Rose = { { "Yellow rose", 0.13, 1, 1.1, "Tall", 0.97 }, { "Blue rose", 0.6, 1, 0.95, "Twin", 0.97 } },
	Lotus = { { "Azure lotus", 0.57, 1.2, 1, "Wide", 0.92 }, { "Golden lotus", 0.12, 1.5, 1, "Trio", 0.92 } },
	Daisy = { { "Pink daisy", 0.93, 9, 0.95, "Tall", 0.75 }, { "Blue daisy", 0.58, 11, 0.95, "Trio", 0.75 } },
	Crown = { { "Silver crown", 0.6, 0.2, 1.05, "Wide", 0.12 }, { "Emerald crown", 0.4, 1, 0.9, "Tall", 0.12 } },
	Chalice = { { "Copper chalice", 0.05, 1, 0.9, "Wide", 0.11 }, { "Frost chalice", 0.54, 0.7, 1, "Tall", 0.11 } },
	Shield = { { "Crimson shield", 0.99, 1.2, 1, "Tall", 0.63 }, { "Forest shield", 0.38, 1, 0.85, "Wide", 0.63 } },
	Jester = { { "Lime jester", 0.27, 1, 1, "Tall", 0.98 }, { "Shadow jester", 0.75, 1, 0.6, "Trio", 0.98 } },
	Chest = { { "Mossy chest", 0.3, 0.9, 0.85, "Wide", 0.08 }, { "Pirate chest", 0.98, 0.9, 0.7, "Tall", 0.08 } },
	Scepter = { { "Ice scepter", 0.55, 1, 1, "Tall", 0.8 }, { "Blood scepter", 0.98, 1.1, 0.9, "Twin", 0.8 } },
	Geyser = { { "Sulphur geyser", 0.15, 1.3, 1, "Wide", 0.52 }, { "Lava geyser", 0.04, 1.8, 1, "Tall", 0.52 } },
	Ember = { { "Blue ember", 0.57, 1, 1, "Wide", 0.07 }, { "Green ember", 0.38, 1, 1, "Twin", 0.07 } },
	Dragon = { { "Swamp dragon", 0.32, 0.9, 0.8, "Wide", 0.01 }, { "Frost dragon", 0.57, 1, 1, "Tall", 0.01 } },
	Furnace = { { "Copper furnace", 0.09, 1.2, 1.1, "Wide", 0.04 }, { "Arcane furnace", 0.78, 1, 0.95, "Tall", 0.04 } },
	Torch = { { "Soul torch", 0.52, 1, 1, "Tall", 0.05 }, { "Witch torch", 0.32, 1, 0.95, "Twin", 0.05 } },
	Basalt = { { "Red basalt", 0.01, 7, 1.2, "Wide", 0.7 }, { "Jade basalt", 0.42, 7, 1.3, "Tall", 0.7 } },
	Comet = { { "Ice comet", 0.54, 1.2, 1, "Wide", 0.12 }, { "Rose comet", 0.93, 1, 1, "Tall", 0.12 } },
	Rocket = { { "Green rocket", 0.38, 1, 0.9, "Tall", 0.98 }, { "Gold rocket", 0.12, 1, 1.1, "Twin", 0.98 } },
	Ufo = { { "Red saucer", 0.98, 1.3, 1, "Wide", 0.43 }, { "Violet saucer", 0.78, 1.3, 1, "Tall", 0.43 } },
	Dish = { { "Amber dish", 0.1, 1.4, 1, "Wide", 0.7 }, { "Jade dish", 0.42, 1.3, 0.95, "Tall", 0.7 } },
	Galaxy = { { "Ember galaxy", 0.03, 1.1, 1, "Wide", 0.72 }, { "Emerald galaxy", 0.42, 1.1, 1, "Twin", 0.72 } },
	Alien = { { "Martian alien", 0.02, 1, 1, "Tall", 0.29 }, { "Nebula alien", 0.8, 1, 1, "Trio", 0.29 } },
}

local SHAPES = { Tall = Vector3.new(0.88, 1.28, 0.88), Wide = Vector3.new(1.22, 0.84, 1.22) }
-- Menší sourozenci rostoucí u nohy: posun (podíl šířky), velikost, natočení.
local FRIENDS = {
	Twin = { { 0.52, 0.12, 0.56, 1.9 } },
	Trio = { { 0.52, 0.1, 0.5, 1.9 }, { -0.42, 0.26, 0.38, -1.4 } },
}

function Variants.Get(id, index)
	local tier = Variants.Tiers[index] or Variants.Tiers[1]
	local look = LOOKS[id] and LOOKS[id][(Variants.Tiers[index] and index or 1) - 1]
	return tier, look and look[1] or MushroomData[id].Name
end

-- Kterou variantou houba vyroste. Luck z obchodu a Rare Hunter pomáhají i tady.
function Variants.Roll(upgrades, hasPass, roll)
	local weights, total = {}, 0
	for index, tier in ipairs(Variants.Tiers) do
		weights[index] = tier.Chance * Progression.RarityWeight(tier.Rarity, upgrades, hasPass)
		total += weights[index]
	end
	local target = roll * total
	for index, weight in ipairs(weights) do
		target -= weight
		if target <= 0 then
			return index
		end
	end
	return #weights
end

-- O stupeň lepší rarita, než jakou houba obvykle má.
function Variants.Better(id)
	return LADDER[(table.find(LADDER, MushroomData[id].Rarity) or 1) + 1]
end

function Variants.Key(id, index)
	return id .. index
end

local function dominant(model)
	local best, bestScore = 0, -1
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			local hue, saturation, value = part.Color:ToHSV()
			local score = saturation * value * (part.Size.X * part.Size.Y + part.Size.Z * part.Size.Y + part.Size.X * part.Size.Z)
			if score > bestScore then
				best, bestScore = hue, score
			end
		end
	end
	return best
end

-- Nový model v barvách a tvaru varianty. look = předloha z ReplicatedStorage.Mushrooms, ta se nemění.
function Variants.Build(look, id, index)
	local model = look:Clone()
	local info = LOOKS[id] and LOOKS[id][(index or 1) - 1]
	if not info then
		return model
	end
	local shift = info[2] and info[2] - (info[6] or dominant(look)) or 0
	local jointed = false
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			local hue, saturation, value = part.Color:ToHSV()
			if saturation > 0.16 or info[2] == nil then
				part.Color = Color3.fromHSV((hue + shift) % 1, math.clamp(saturation * info[3], 0, 1), math.clamp(value * info[4], 0.06, 1))
			elseif info[4] < 0.7 and value > 0.3 then
				part.Color = Color3.fromHSV(info[2], math.min(0.3, saturation + 0.12), value * (0.35 + info[4] * 0.65))
			end
			local joint = part:GetAttribute("Joint")
			jointed = jointed or (joint ~= nil and (joint:match("^Eye") or joint:match("^Wing")) ~= nil)
		end
	end
	if jointed then
		return model -- klouby mají pevné středy, proto se mění jen barvy
	end
	local height, width = look:GetAttribute("Height") or 4, look:GetAttribute("Width") or 4
	local stretch = SHAPES[info[5]]
	if stretch then
		for _, part in ipairs(model:GetChildren()) do
			if part:IsA("BasePart") then
				part.Size = part.Size * stretch
				part.CFrame = CFrame.new(part.CFrame.Position * stretch) * part.CFrame.Rotation
			end
		end
		model:SetAttribute("Height", height * stretch.Y)
		model:SetAttribute("Width", width * stretch.X)
	end
	local originals = model:GetChildren()
	for _, friend in ipairs(FRIENDS[info[5]] or {}) do
		local place = CFrame.new(friend[1] * width, 0, friend[2] * width) * CFrame.Angles(0, friend[4], 0)
		for _, part in ipairs(originals) do
			if part:IsA("BasePart") then
				local copy = part:Clone()
				copy.Size = part.Size * friend[3]
				copy.CFrame = place * CFrame.new(part.CFrame.Position * friend[3]) * part.CFrame.Rotation
				copy:SetAttribute("Joint", nil)
				copy.Parent = model
			end
		end
	end
	return model
end

Variants.Looks = LOOKS

return Variants
