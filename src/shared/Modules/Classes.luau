-- Classy: šance při losování, co která umí a jak se počítají její výhody.
-- Weapon = zbraň, se kterou má bonus (nil = každá), Damage = o kolik víc s ní dává, ostatní výhody platí pořád.
-- Spells: Q = nejslabší, E = silnější, R = ultimátní. Wait = za kolik sekund jde použít znovu, Energy = kolik stojí, Power = násobek síly zbraně.
-- Kind říká, co kouzlo dělá (ClassService): Lane = pruh před hráčem, Ring = kruh kolem něj, Arrows = střely, Cloud = mrak na místě,
-- Wall = ochrana, Rage = zuřivost. Look = zvláštní podoba (Ui/ClassFx).
local Classes = {}

local rgb = Color3.fromRGB

Classes.FreeRolls = 3
Classes.RollEvery = 25 -- jeden roll zdarma za tolik levelů
Classes.MostMastery = 10
Classes.MasteryStep = 0.015 -- o kolik class zesílí za každý bod mistrovství
Classes.MasteryDust = 25 -- co hráč dostane místo bodu, když už je mistrovství plné

Classes.List = {
	{ Id = "Bruiser", Name = "Bruiser", Rarity = "Common", Chance = 26, Weapon = "Hammer", Icon = "StoneHammer", Color = rgb(222, 120, 70), Damage = 0.12, Health = 0.12,
		Perks = "+12% damage with hammers, +12% health",
		Spells = {
			Q = { Name = "Heavy blow", Icon = "WoodHammer", Text = "A hard hit that knocks enemies far back", Kind = "Lane", Wait = 4, Energy = 12, Range = 12, Width = 4.5, Power = 1.5, Push = 11 },
			E = { Name = "Ground slam", Icon = "StoneHammer", Text = "Smash the ground. Enemies around you are stunned", Kind = "Ring", Wait = 14, Energy = 25, Radius = 14, Power = 2, Push = 5, Stun = 2.2, Look = "Slam" },
			R = { Name = "Earthbreaker", Icon = "StarHammer", Text = "Three shockwaves tear the ground open and stun everything", Kind = "Ring", Wait = 50, Energy = 45, Radius = 24, Power = 1.9, Push = 4, Stun = 3, Pulses = 3, Every = 0.55, Look = "Slam" },
		} },
	{ Id = "Scout", Name = "Scout", Rarity = "Common", Chance = 26, Weapon = "Bow", Icon = "HunterBow", Color = rgb(120, 200, 90), Damage = 0.12, Speed = 1.5,
		Perks = "+12% damage with bows, moves faster",
		Spells = {
			Q = { Name = "Twin shot", Icon = "TwigBow", Text = "Two quick arrows at once", Kind = "Arrows", Wait = 4, Energy = 12, Range = 80, Power = 0.95, Arrows = { -2.5, 2.5 } },
			E = { Name = "Quick volley", Icon = "HunterBow", Text = "Leap back and fire three arrows", Kind = "Arrows", Wait = 10, Energy = 25, Range = 80, Power = 1.15, Arrows = { -7, 0, 7 }, Dash = -52 },
			R = { Name = "Arrow storm", Icon = "MoonBow", Text = "Arrows rain down on the place you aim at", Kind = "Cloud", Wait = 50, Energy = 45, Ahead = 45, Radius = 15, Seconds = 5, Power = 0.75, Look = "Storm" },
		} },
	{ Id = "Guard", Name = "Guard", Rarity = "Uncommon", Chance = 17, Weapon = "Sword", Icon = "OakShield", Color = rgb(90, 150, 240), Damage = 0.1, Guard = 0.1,
		Perks = "+10% damage with swords, takes 10% less damage",
		Spells = {
			Q = { Name = "Shield bash", Icon = "LidShield", Text = "Hit with your shield and stun whoever is in front", Kind = "Lane", Wait = 6, Energy = 14, Range = 11, Width = 4.5, Power = 1.1, Push = 6, Stun = 1.2 },
			E = { Name = "Shield wall", Icon = "OakShield", Text = "Everybody around you takes 60% less damage", Kind = "Wall", Wait = 22, Energy = 30, Radius = 22, Seconds = 5, Guard = 0.6 },
			R = { Name = "Last stand", Icon = "KnightShield", Text = "A wave of light heals everybody near you, protects them and throws enemies away", Kind = "Wall", Wait = 60, Energy = 45, Radius = 24, Seconds = 7, Guard = 0.75, Heal = 0.4, Power = 2.4, Push = 14 },
		} },
	{ Id = "Lancer", Name = "Lancer", Rarity = "Uncommon", Chance = 17, Weapon = "Spear", Icon = "FangSpear", Color = rgb(240, 190, 80), Damage = 0.12, Crit = 0.05,
		Perks = "+12% damage with spears, +5% critical hits",
		Spells = {
			Q = { Name = "Quick thrust", Icon = "WoodSpear", Text = "A long fast stab", Kind = "Lane", Wait = 4, Energy = 12, Range = 19, Width = 2.5, Power = 1.45, Push = 3 },
			E = { Name = "Piercing charge", Icon = "FangSpear", Text = "Dash forward through everything in your way", Kind = "Lane", Wait = 11, Energy = 25, Range = 26, Width = 4, Power = 2.2, Push = 3, Dash = 110, Shelter = 0.4 },
			R = { Name = "Dragon charge", Icon = "RoyalSpear", Text = "A huge charge that stuns everything it hits", Kind = "Lane", Wait = 45, Energy = 45, Range = 46, Width = 7.5, Power = 4.4, Push = 8, Stun = 1.6, Dash = 175, Shelter = 0.7 },
		} },
	{ Id = "Sporemage", Name = "Sporemage", Rarity = "Rare", Chance = 9, Weapon = "Staff", Icon = "SporeStaff", Color = rgb(170, 230, 90), Damage = 0.14, Energy = 20,
		Perks = "+14% damage with staffs, +20 energy",
		Spells = {
			Q = { Name = "Spore bolt", Icon = "SporeStaff", Text = "A quick exploding spore", Kind = "Arrows", Shot = "Staff", Wait = 4, Energy = 14, Range = 65, Power = 1.5, Arrows = { 0 } },
			E = { Name = "Spore cloud", Icon = "ShroomA", Text = "A cloud that heals players and poisons enemies", Kind = "Cloud", Wait = 20, Energy = 35, Radius = 13, Seconds = 6, Power = 0.35, Heal = 0.025 },
			R = { Name = "Great bloom", Icon = "CrystalStaff", Text = "A giant cloud. Everybody inside heals fast, enemies choke", Kind = "Cloud", Wait = 60, Energy = 55, Radius = 25, Seconds = 8, Power = 0.6, Heal = 0.05 },
		} },
	{ Id = "Beastfriend", Name = "Beastfriend", Rarity = "Epic", Chance = 3.5, Icon = "IconPaw", Color = rgb(196, 130, 255), Damage = 0.09, Pets = 0.35,
		Perks = "+9% damage with any weapon, pets are 35% stronger",
		Spells = {
			Q = { Name = "Wild claws", Icon = "IconGlove", Text = "Slash everything right in front of you", Kind = "Lane", Wait = 4, Energy = 12, Range = 10, Width = 5.5, Power = 1.4, Push = 3, Look = "Claws" },
			E = { Name = "Call of the wild", Icon = "IconPaw", Text = "You and your pet rage for 10 seconds", Kind = "Rage", Wait = 26, Energy = 30, Seconds = 10, Power = 1.25 },
			R = { Name = "Stampede", Icon = "IconBoot", Text = "A herd of spirit beasts runs down everything ahead", Kind = "Lane", Wait = 50, Energy = 45, Range = 60, Width = 10, Power = 4, Push = 10, Stun = 1.2, Speed = 62, Look = "Herd" },
		} },
	{ Id = "Moonblade", Name = "Moonblade", Rarity = "Legendary", Chance = 1.2, Weapon = "Sword", Icon = "MoonSword", Color = rgb(170, 205, 255), Damage = 0.16, Crit = 0.05,
		Perks = "+16% damage with swords, +5% critical hits",
		Spells = {
			Q = { Name = "Moon cut", Icon = "ThornSword", Text = "A wide shining slash", Kind = "Lane", Wait = 4, Energy = 12, Range = 13, Width = 6, Power = 1.65, Push = 3, Look = "Claws" },
			E = { Name = "Crescent", Icon = "MoonSword", Text = "A flying crescent that cuts through everything", Kind = "Lane", Wait = 10, Energy = 30, Range = 60, Width = 4.5, Power = 2.4, Push = 3, Speed = 80, Look = "Crescent" },
			R = { Name = "Full moon", Icon = "IconStar", Text = "Blades of moonlight circle around you and nothing can hurt you", Kind = "Ring", Wait = 50, Energy = 50, Radius = 20, Power = 1.2, Push = 1, Pulses = 6, Every = 0.4, Shelter = 2.6, Look = "Moon" },
		} },
	{ Id = "MyceliumLord", Name = "Mycelium Lord", Rarity = "Mythic", Chance = 0.3, Weapon = "Staff", Icon = "CometStaff", Color = rgb(255, 90, 150), Damage = 0.18, Health = 0.08,
		Perks = "+18% damage with staffs, +8% health",
		Spells = {
			Q = { Name = "Thorn lance", Icon = "CometStaff", Text = "A row of thorns shoots out of the ground", Kind = "Lane", Wait = 4, Energy = 14, Range = 30, Width = 3, Power = 1.6, Push = 2, Speed = 95, Look = "Thorns" },
			E = { Name = "Grasping roots", Icon = "Roots", Text = "Roots grab and crush everything around you", Kind = "Ring", Wait = 20, Energy = 40, Radius = 18, Power = 0.93, Push = 0, Stun = 3, Pulses = 3, Every = 1, Look = "Roots" },
			R = { Name = "Mother mushroom", Icon = "GiantShroom", Text = "A giant mushroom grows, heals friends and crushes enemies with its spores", Kind = "Cloud", Wait = 60, Energy = 55, Radius = 24, Seconds = 8, Power = 0.85, Heal = 0.03, Stun = 1.5, Look = "Mother" },
		} },
}
local byId = {}
for _, class in ipairs(Classes.List) do
	byId[class.Id] = class
end

Classes.Keys = { "Q", "E", "R" }

-- Kouzlo classy pod klávesou, nebo nil.
function Classes.Spell(id, key)
	local class = byId[id]
	return class and type(key) == "string" and class.Spells[key] or nil
end

-- Energie se sama skoro nevrací, kouzla proto stojí polovinu toho, co je napsané výš.
for _, class in ipairs(Classes.List) do
	for _, spell in pairs(class.Spells) do
		spell.Energy = math.ceil((spell.Energy or 0) / 2)
	end
end

function Classes.Get(id)
	return byId[id]
end

-- random = číslo 0 až 1. Šance dávají dohromady přesně 100 %.
function Classes.Roll(random)
	local target = random * 100
	for _, class in ipairs(Classes.List) do
		target -= class.Chance
		if target < 0 then
			return class.Id
		end
	end
	return Classes.List[1].Id
end

function Classes.Mastery(data, id)
	return math.min(Classes.MostMastery, data and data.Classes and data.Classes[id or data.Class] or 0)
end

-- Výhoda classy, kterou hráč právě má: Health, Speed, Guard, Crit, Energy, Pets.
function Classes.Bonus(data, stat)
	local class = data and byId[data.Class]
	return class and class[stat] or 0
end

-- Násobič poškození s danou zbraní. Mistrovství platí s každou.
function Classes.Damage(data, weapon)
	local class = data and byId[data.Class]
	if not class then
		return 1
	end
	local own = class.Weapon == nil or class.Weapon == weapon
	return 1 + (own and class.Damage or 0) + Classes.Mastery(data) * Classes.MasteryStep
end

-- Kolik rollů zdarma už hráč za levely mohl dostat.
function Classes.LevelRolls(level)
	return math.floor(level / Classes.RollEvery)
end

return Classes
