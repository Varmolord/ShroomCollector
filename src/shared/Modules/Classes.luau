-- Classy: šance při losování, co která umí a jak se počítají její výhody.
-- Weapon = zbraň, se kterou má bonus (nil = každá), Damage = o kolik víc s ní dává, ostatní výhody platí pořád.
-- Ability: Wait = za kolik sekund jde použít znovu, Energy = kolik stojí, zbytek čte ClassService a Ui/ClassFx.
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
		Ability = { Name = "Ground slam", Text = "Smash the ground. Enemies around you are stunned", Wait = 14, Energy = 25, Radius = 14, Power = 2, Stun = 2.2 } },
	{ Id = "Scout", Name = "Scout", Rarity = "Common", Chance = 26, Weapon = "Bow", Icon = "HunterBow", Color = rgb(120, 200, 90), Damage = 0.12, Speed = 1.5,
		Perks = "+12% damage with bows, moves faster",
		Ability = { Name = "Quick volley", Text = "Leap back and fire three arrows", Wait = 10, Energy = 25, Range = 80, Power = 1.15, Arrows = { -7, 0, 7 }, Dash = -52 } },
	{ Id = "Guard", Name = "Guard", Rarity = "Uncommon", Chance = 17, Weapon = "Sword", Icon = "OakShield", Color = rgb(90, 150, 240), Damage = 0.1, Guard = 0.1,
		Perks = "+10% damage with swords, takes 10% less damage",
		Ability = { Name = "Shield wall", Text = "Everybody around you takes 60% less damage", Wait = 22, Energy = 30, Radius = 22, Seconds = 5, Guard = 0.6 } },
	{ Id = "Lancer", Name = "Lancer", Rarity = "Uncommon", Chance = 17, Weapon = "Spear", Icon = "FangSpear", Color = rgb(240, 190, 80), Damage = 0.12, Crit = 0.05,
		Perks = "+12% damage with spears, +5% critical hits",
		Ability = { Name = "Piercing charge", Text = "Dash forward through everything in your way", Wait = 11, Energy = 25, Range = 26, Width = 4, Power = 2.2, Dash = 110 } },
	{ Id = "Sporemage", Name = "Sporemage", Rarity = "Rare", Chance = 9, Weapon = "Staff", Icon = "SporeStaff", Color = rgb(170, 230, 90), Damage = 0.14, Energy = 20,
		Perks = "+14% damage with staffs, +20 energy",
		Ability = { Name = "Spore cloud", Text = "A cloud that heals players and poisons enemies", Wait = 20, Energy = 35, Radius = 13, Seconds = 6, Power = 0.35, Heal = 0.025 } },
	{ Id = "Beastfriend", Name = "Beastfriend", Rarity = "Epic", Chance = 3.5, Icon = "IconPaw", Color = rgb(196, 130, 255), Damage = 0.09, Pets = 0.35,
		Perks = "+9% damage with any weapon, pets are 35% stronger",
		Ability = { Name = "Call of the wild", Text = "You and your pet rage for 10 seconds", Wait = 26, Energy = 30, Seconds = 10, Power = 1.25 } },
	{ Id = "Moonblade", Name = "Moonblade", Rarity = "Legendary", Chance = 1.2, Weapon = "Sword", Icon = "MoonSword", Color = rgb(170, 205, 255), Damage = 0.16, Crit = 0.05,
		Perks = "+16% damage with swords, +5% critical hits",
		Ability = { Name = "Crescent", Text = "A flying crescent that cuts through everything", Wait = 10, Energy = 30, Range = 60, Width = 4.5, Power = 2.4, Speed = 80 } },
	{ Id = "MyceliumLord", Name = "Mycelium Lord", Rarity = "Mythic", Chance = 0.3, Weapon = "Staff", Icon = "CometStaff", Color = rgb(255, 90, 150), Damage = 0.18, Health = 0.08,
		Perks = "+18% damage with staffs, +8% health",
		Ability = { Name = "Grasping roots", Text = "Roots grab and crush everything around you", Wait = 20, Energy = 40, Radius = 18, Power = 1.4, Stun = 3 } },
}
local byId = {}
for _, class in ipairs(Classes.List) do
	byId[class.Id] = class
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
