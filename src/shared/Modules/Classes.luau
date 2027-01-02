-- Classy: šance při losování, v čem jsou dobré a jaká kouzla se v nich dají naučit.
-- Weapons = zbraně, se kterými má bonus (nil = každá), Damage = o kolik víc s nimi dává, ostatní výhody platí pořád.
-- Kouzlo na Q dává zbraň v ruce (Classes.WeaponSpells). E a R si hráč vybírá z karet: každých 20 levelů jednu ze tří, pro classu, kterou zrovna má.
-- Wait = za kolik sekund jde použít znovu, Energy = kolik stojí, Power = násobek síly zbraně.
-- Kind říká, co kouzlo dělá (ClassService): Lane = pruh před hráčem, Ring = kruh kolem něj, Arrows = střely, Cloud = mrak na místě,
-- Wall = ochrana, Rage = zuřivost, Minions = pomocníci, kteří krouží kolem hráče a útočí, Veil = neviditelnost.
-- Look = podoba (Ui/ClassFx), Color = barva, když se liší od classy. Leech = kolik životů vrátí za zásah, Slow = zpomalí na tolik sekund.
local Equipment = require(script.Parent:WaitForChild("Equipment"))

local Classes = {}

local rgb = Color3.fromRGB
local FIRE, ICE, BOLT, HOLY, BLOOD, GHOST = rgb(255, 130, 50), rgb(140, 220, 255), rgb(255, 236, 120), rgb(255, 224, 138), rgb(220, 50, 70), rgb(130, 240, 190)

Classes.FreeRolls = 3
Classes.RollEvery = 25 -- jeden roll zdarma za tolik levelů
Classes.PickEvery = 20 -- jedna karta kouzla za tolik levelů
Classes.Cards = 3
Classes.MostMastery = 10
Classes.MasteryStep = 0.015 -- o kolik class zesílí za každý bod mistrovství
Classes.MasteryDust = 25 -- co hráč dostane místo bodu, když už je mistrovství plné
Classes.SkipDust = 20 -- co dostane, když si z karet nic nevezme

-- Kouzlo Q podle zbraně v ruce.
Classes.WeaponSpells = {
	Fist = { Name = "Haymaker", Icon = "IconGlove", Text = "One big punch", Kind = "Lane", Wait = 4, Energy = 10, Range = 8, Width = 4, Power = 1.6, Push = 9, Look = "Claws" },
	Sword = { Name = "Whirl cut", Icon = "WoodSword", Text = "Spin around and cut everybody next to you", Kind = "Ring", Wait = 5, Energy = 12, Radius = 10, Power = 1.5, Push = 3, Look = "Spin" },
	Shield = { Name = "Shield bash", Icon = "LidShield", Text = "Hit with your shield and stun whoever is in front", Kind = "Lane", Wait = 6, Energy = 14, Range = 11, Width = 4.5, Power = 1.2, Push = 6, Stun = 1.4 },
	Hammer = { Name = "Heavy blow", Icon = "WoodHammer", Text = "A hard hit that knocks enemies far back", Kind = "Lane", Wait = 5, Energy = 12, Range = 12, Width = 4.5, Power = 1.5, Push = 12, Stun = 0.6 },
	Spear = { Name = "Long thrust", Icon = "WoodSpear", Text = "A fast stab that reaches very far", Kind = "Lane", Wait = 4, Energy = 12, Range = 20, Width = 2.5, Power = 1.5, Push = 3 },
	Bow = { Name = "Twin shot", Icon = "TwigBow", Text = "Two quick arrows at once", Kind = "Arrows", Wait = 4, Energy = 12, Range = 80, Power = 0.95, Arrows = { -2.5, 2.5 } },
	Staff = { Name = "Spirit bolt", Icon = "SporeStaff", Text = "A quick bolt that explodes", Kind = "Arrows", Shot = "Staff", Wait = 4, Energy = 14, Range = 65, Power = 1.5, Arrows = { 0 } },
	Daggers = { Name = "Backstab", Icon = "RustyDaggers", Text = "Dash through your enemy and stab", Kind = "Lane", Wait = 4, Energy = 12, Range = 13, Width = 3, Power = 1.9, Push = 0, Dash = 80, Shelter = 0.3, Look = "Claws" },
}

Classes.List = {
	{ Id = "Hunter", Name = "Hunter", Rarity = "Common", Chance = 22, Weapons = { "Bow" }, Icon = "HunterBow", Color = rgb(120, 200, 90), Damage = 0.12, Speed = 1.5, Pets = 0.25, Tame = true,
		Perks = "+12% damage with bows, moves faster, pets are 25% stronger",
		E = {
			{ Name = "Quick volley", Icon = "HunterBow", Text = "Leap back and fire three arrows", Kind = "Arrows", Wait = 10, Energy = 25, Range = 80, Power = 1.15, Arrows = { -7, 0, 7 }, Dash = -52 },
			{ Name = "Call of the wild", Icon = "IconPaw", Text = "You and your pet rage for 10 seconds", Kind = "Rage", Wait = 26, Energy = 30, Seconds = 10, Power = 1.25 },
			{ Name = "Snare", Icon = "Roots", Text = "Roots hold everybody around you", Kind = "Ring", Wait = 16, Energy = 25, Radius = 15, Power = 1.2, Push = 0, Stun = 2.5, Look = "Roots" },
		},
		R = {
			{ Name = "Arrow storm", Icon = "MoonBow", Text = "Arrows rain down on the place you aim at", Kind = "Cloud", Wait = 50, Energy = 45, Ahead = 45, Radius = 15, Seconds = 5, Power = 0.75, Look = "Storm" },
			{ Name = "Stampede", Icon = "IconBoot", Text = "A herd of spirit beasts runs down everything ahead", Kind = "Lane", Wait = 50, Energy = 45, Range = 60, Width = 10, Power = 4.2, Push = 10, Stun = 1.2, Speed = 62, Look = "Herd" },
			{ Name = "Wall of arrows", Icon = "TwigBow", Text = "Nine arrows fly out like a fan", Kind = "Arrows", Wait = 45, Energy = 40, Range = 80, Power = 1.7, Arrows = { -28, -21, -14, -7, 0, 7, 14, 21, 28 } },
		},
	},
	{ Id = "Warrior", Name = "Warrior", Rarity = "Common", Chance = 22, Weapons = { "Sword" }, Icon = "WoodSword", Color = rgb(222, 120, 70), Damage = 0.12, Health = 0.12,
		Perks = "+12% damage with swords, +12% health",
		E = {
			{ Name = "War cry", Icon = "IconStar", Text = "You hit 30% harder for 9 seconds", Kind = "Rage", Wait = 24, Energy = 25, Seconds = 9, Power = 1.3 },
			{ Name = "Leaping strike", Icon = "ThornSword", Text = "Jump at your enemies and slam the ground", Kind = "Ring", Wait = 12, Energy = 25, Radius = 13, Power = 2, Push = 5, Stun = 1, Dash = 95, Look = "Slam" },
			{ Name = "Bloodthirst", Icon = "IconGlove", Text = "A wide cut. Every hit gives you health back", Kind = "Lane", Wait = 12, Energy = 25, Range = 14, Width = 7, Power = 2.1, Push = 2, Leech = 0.07, Color = BLOOD, Look = "Claws" },
		},
		R = {
			{ Name = "Blade storm", Icon = "MoonSword", Text = "Spin like a whirlwind and cut everything around", Kind = "Ring", Wait = 50, Energy = 45, Radius = 15, Power = 1.15, Push = 1, Pulses = 7, Every = 0.4, Look = "Spin" },
			{ Name = "Earthbreaker", Icon = "StarHammer", Text = "Three shockwaves tear the ground open and stun everything", Kind = "Ring", Wait = 50, Energy = 45, Radius = 24, Power = 1.9, Push = 4, Stun = 3, Pulses = 3, Every = 0.55, Look = "Slam" },
			{ Name = "Unbreakable", Icon = "KnightShield", Text = "For 8 seconds you take 70% less damage and heal", Kind = "Wall", Wait = 55, Energy = 40, Radius = 6, Seconds = 8, Guard = 0.7, Heal = 0.45 },
		},
	},
	{ Id = "Tank", Name = "Tank", Rarity = "Uncommon", Chance = 15, Weapons = { "Sword", "Hammer" }, Icon = "OakShield", Color = rgb(90, 150, 240), Damage = 0.08, Guard = 0.12, Health = 0.15,
		Perks = "+8% damage with swords and hammers, takes 12% less damage, +15% health",
		E = {
			{ Name = "Shield wall", Icon = "OakShield", Text = "Everybody around you takes 60% less damage", Kind = "Wall", Wait = 22, Energy = 30, Radius = 22, Seconds = 5, Guard = 0.6 },
			{ Name = "Ground slam", Icon = "StoneHammer", Text = "Smash the ground. Enemies around you are stunned", Kind = "Ring", Wait = 14, Energy = 25, Radius = 14, Power = 2, Push = 5, Stun = 2.2, Look = "Slam" },
			{ Name = "Ram", Icon = "IconBoot", Text = "Run forward and push everybody out of the way", Kind = "Lane", Wait = 12, Energy = 25, Range = 24, Width = 6, Power = 1.8, Push = 16, Dash = 105, Shelter = 0.5 },
		},
		R = {
			{ Name = "Last stand", Icon = "KnightShield", Text = "A wave of light heals everybody near you, protects them and throws enemies away", Kind = "Wall", Wait = 60, Energy = 45, Radius = 24, Seconds = 7, Guard = 0.75, Heal = 0.4, Power = 2.4, Push = 14 },
			{ Name = "Avalanche", Icon = "Roots", Text = "Rocks burst from the ground in a long line", Kind = "Lane", Wait = 48, Energy = 45, Range = 42, Width = 8, Power = 4, Push = 8, Stun = 2, Speed = 70, Look = "Thorns" },
			{ Name = "Thunder stomp", Icon = "StarHammer", Text = "Four stomps. Nobody around you can move", Kind = "Ring", Wait = 52, Energy = 45, Radius = 20, Power = 1.2, Push = 2, Stun = 1.5, Pulses = 4, Every = 0.7, Color = BOLT, Look = "Slam" },
		},
	},
	{ Id = "Rogue", Name = "Rogue", Rarity = "Uncommon", Chance = 12, Weapons = { "Daggers" }, Icon = "RustyDaggers", Color = rgb(190, 90, 200), Damage = 0.14, Crit = 0.06, Speed = 1,
		Perks = "+14% damage with daggers, +6% critical hits, moves faster",
		E = {
			{ Name = "Vanish", Icon = "IconStar", Text = "Disappear for 4 seconds. Nothing hurts you and your hits are 50% stronger", Kind = "Veil", Wait = 24, Energy = 30, Seconds = 4, Power = 1.5 },
			{ Name = "Fan of knives", Icon = "FangDaggers", Text = "Throw seven knives around you", Kind = "Arrows", Shot = "Knife", Wait = 11, Energy = 25, Range = 40, Power = 1, Arrows = { -45, -30, -15, 0, 15, 30, 45 } },
			{ Name = "Poison cloud", Icon = "ShroomB", Text = "A green cloud where nobody can breathe", Kind = "Cloud", Wait = 18, Energy = 28, Ahead = 24, Radius = 10, Seconds = 5, Power = 0.42, Slow = 1, Color = rgb(150, 220, 70) },
		},
		R = {
			{ Name = "Death blossom", Icon = "MoonDaggers", Text = "Dance with your blades. Nobody can touch you", Kind = "Ring", Wait = 50, Energy = 45, Radius = 15, Power = 1.1, Push = 0, Pulses = 7, Every = 0.3, Shelter = 2.2, Look = "Spin" },
			{ Name = "Shadow strike", Icon = "MoonDaggers", Text = "Fly through everybody in a long line", Kind = "Lane", Wait = 45, Energy = 45, Range = 44, Width = 7, Power = 4.6, Push = 0, Dash = 170, Shelter = 0.8, Look = "Lane" },
			{ Name = "Steal life", Icon = "IconGlove", Text = "Take the strength of everybody around you", Kind = "Ring", Wait = 50, Energy = 45, Radius = 17, Power = 3.9, Push = 0, Leech = 0.14, Color = BLOOD, Look = "Moon", Pulses = 1, Every = 0.6 },
		},
	},
	{ Id = "Paladin", Name = "Paladin", Rarity = "Uncommon", Chance = 11, Weapons = { "Hammer" }, Icon = "StoneHammer", Color = rgb(255, 206, 96), Damage = 0.12, Guard = 0.05, Health = 0.08,
		Perks = "+12% damage with hammers, takes 5% less damage, +8% health",
		E = {
			{ Name = "Healing light", Icon = "IconStar", Text = "Light heals you and your friends", Kind = "Wall", Wait = 20, Energy = 30, Radius = 18, Seconds = 3, Guard = 0.2, Heal = 0.3 },
			{ Name = "Judgement", Icon = "StoneHammer", Text = "A hammer of light falls on the place you aim at", Kind = "Cloud", Wait = 13, Energy = 28, Ahead = 32, Radius = 9, Seconds = 0.5, Power = 2.3, Stun = 1.6, Color = HOLY, Look = "Smite" },
			{ Name = "Holy ground", Icon = "IconClover", Text = "Bright ground burns enemies and heals friends", Kind = "Cloud", Wait = 20, Energy = 30, Radius = 12, Seconds = 6, Power = 0.35, Heal = 0.02, Color = HOLY },
		},
		R = {
			{ Name = "Divine shield", Icon = "KnightShield", Text = "Nothing can hurt your party for 4 seconds", Kind = "Wall", Wait = 60, Energy = 50, Radius = 20, Seconds = 4, Guard = 0.95, Heal = 0.2 },
			{ Name = "Hammer of the sun", Icon = "StarHammer", Text = "A giant hammer falls from the sky", Kind = "Cloud", Wait = 50, Energy = 45, Ahead = 40, Radius = 17, Seconds = 1, Power = 2.6, Stun = 3, Color = HOLY, Look = "Smite" },
			{ Name = "Crusade", Icon = "IconStar", Text = "You shine, hit 45% harder and protect everybody close", Kind = "Rage", Wait = 50, Energy = 40, Seconds = 14, Power = 1.45 },
		},
	},
	{ Id = "Mage", Name = "Mage", Rarity = "Rare", Chance = 6, Weapons = { "Staff" }, Icon = "CrystalStaff", Color = rgb(110, 170, 255), Damage = 0.15, Energy = 25,
		Perks = "+15% damage with staffs, +25 energy",
		E = {
			{ Name = "Frost ring", Icon = "CrystalStaff", Text = "Ice spikes freeze everybody around you", Kind = "Ring", Wait = 14, Energy = 30, Radius = 15, Power = 1.8, Push = 0, Stun = 1.6, Slow = 4, Color = ICE, Look = "Frost" },
			{ Name = "Fire trio", Icon = "CometStaff", Text = "Three exploding fireballs", Kind = "Arrows", Shot = "Staff", Wait = 11, Energy = 32, Range = 65, Power = 1.35, Arrows = { -9, 0, 9 }, Color = FIRE },
			{ Name = "Blink", Icon = "IconStar", Text = "Jump through space. Lightning stays behind you", Kind = "Lane", Wait = 9, Energy = 22, Range = 24, Width = 5, Power = 1.6, Push = 2, Dash = 130, Shelter = 0.5, Color = BOLT, Look = "Lightning" },
		},
		R = {
			{ Name = "Meteor shower", Icon = "CometStaff", Text = "Burning rocks fall on the place you aim at", Kind = "Cloud", Wait = 55, Energy = 55, Ahead = 45, Radius = 17, Seconds = 5, Power = 0.95, Color = FIRE, Look = "Meteor" },
			{ Name = "Ice age", Icon = "CrystalStaff", Text = "Everything around you freezes", Kind = "Ring", Wait = 52, Energy = 50, Radius = 25, Power = 2, Push = 0, Stun = 3.5, Slow = 7, Pulses = 2, Every = 1, Color = ICE, Look = "Frost" },
			{ Name = "Thunderstorm", Icon = "SporeStaff", Text = "Lightning strikes around you again and again", Kind = "Minions", Wait = 50, Energy = 50, Seconds = 9, Every = 0.5, Count = 2, Radius = 32, Power = 0.95, Color = BOLT, Look = "Lightning" },
		},
	},
	{ Id = "Druid", Name = "Druid", Rarity = "Rare", Chance = 5.5, Weapons = { "Staff" }, Icon = "SporeStaff", Color = rgb(140, 220, 90), Damage = 0.13, Energy = 15, Health = 0.06,
		Perks = "+13% damage with staffs, +15 energy, +6% health",
		E = {
			{ Name = "Spore cloud", Icon = "ShroomA", Text = "A cloud that heals players and poisons enemies", Kind = "Cloud", Wait = 20, Energy = 35, Radius = 13, Seconds = 6, Power = 0.35, Heal = 0.025 },
			{ Name = "Thorn lance", Icon = "Roots", Text = "A row of thorns shoots out of the ground", Kind = "Lane", Wait = 10, Energy = 25, Range = 32, Width = 4, Power = 2.1, Push = 2, Speed = 95, Look = "Thorns" },
			{ Name = "Wisps", Icon = "IconClover", Text = "Three forest wisps fight for you", Kind = "Minions", Wait = 22, Energy = 32, Seconds = 10, Every = 0.9, Count = 1, Radius = 26, Power = 0.6, Orbs = 3 },
		},
		R = {
			{ Name = "Great bloom", Icon = "GiantShroom", Text = "A giant cloud. Everybody inside heals fast, enemies choke", Kind = "Cloud", Wait = 60, Energy = 55, Radius = 25, Seconds = 8, Power = 0.6, Heal = 0.05 },
			{ Name = "Grasping roots", Icon = "Roots", Text = "Roots grab and crush everything around you", Kind = "Ring", Wait = 50, Energy = 45, Radius = 22, Power = 1.5, Push = 0, Stun = 3, Pulses = 3, Every = 1, Look = "Roots" },
			{ Name = "Spirit herd", Icon = "IconPaw", Text = "The whole forest runs with you", Kind = "Lane", Wait = 50, Energy = 45, Range = 60, Width = 12, Power = 4.2, Push = 9, Stun = 1.5, Speed = 62, Look = "Herd" },
		},
	},
	{ Id = "Necromancer", Name = "Necromancer", Rarity = "Epic", Chance = 3, Weapons = { "Staff" }, Icon = "CometStaff", Color = rgb(130, 240, 190), Damage = 0.16, Energy = 15,
		Perks = "+16% damage with staffs, +15 energy",
		E = {
			{ Name = "Lost souls", Icon = "IconStar", Text = "Four souls circle around you and attack", Kind = "Minions", Wait = 20, Energy = 32, Seconds = 11, Every = 0.7, Count = 1, Radius = 28, Power = 0.65, Orbs = 4 },
			{ Name = "Drain", Icon = "IconGlove", Text = "Suck the life out of everybody in front", Kind = "Lane", Wait = 11, Energy = 26, Range = 26, Width = 5, Power = 2, Push = 0, Leech = 0.08, Color = BLOOD },
			{ Name = "Bone prison", Icon = "Roots", Text = "Bones grow from the ground and hold your enemies", Kind = "Ring", Wait = 18, Energy = 30, Radius = 16, Power = 1.4, Push = 0, Stun = 3.2, Color = rgb(236, 230, 210), Look = "Roots" },
		},
		R = {
			{ Name = "Army of the dead", Icon = "CometStaff", Text = "Nine souls fight next to you", Kind = "Minions", Wait = 55, Energy = 55, Seconds = 14, Every = 0.5, Count = 3, Radius = 32, Power = 0.6, Orbs = 9 },
			{ Name = "Graveyard", Icon = "GiantShroom", Text = "Cold ground that drinks life and gives it to your friends", Kind = "Cloud", Wait = 58, Energy = 50, Radius = 20, Seconds = 8, Power = 0.75, Heal = 0.03, Slow = 1 },
			{ Name = "Soul wave", Icon = "MoonSword", Text = "A green wave takes the souls of everybody ahead", Kind = "Lane", Wait = 48, Energy = 45, Range = 60, Width = 9, Power = 4.4, Push = 4, Leech = 0.1, Speed = 75, Look = "Crescent" },
		},
	},
	{ Id = "Dragoon", Name = "Dragoon", Rarity = "Epic", Chance = 2, Weapons = { "Spear" }, Icon = "FangSpear", Color = rgb(240, 90, 60), Damage = 0.15, Crit = 0.05, Health = 0.06,
		Perks = "+15% damage with spears, +5% critical hits, +6% health",
		E = {
			{ Name = "Piercing charge", Icon = "FangSpear", Text = "Dash forward through everything in your way", Kind = "Lane", Wait = 11, Energy = 25, Range = 26, Width = 4, Power = 2.3, Push = 3, Dash = 110, Shelter = 0.4 },
			{ Name = "Dragon breath", Icon = "CometStaff", Text = "Fire burns everything in front of you", Kind = "Cloud", Wait = 15, Energy = 30, Ahead = 16, Radius = 9, Seconds = 3, Power = 0.65, Color = FIRE },
			{ Name = "Sky jump", Icon = "IconBoot", Text = "Jump high and land with a shockwave", Kind = "Ring", Wait = 14, Energy = 28, Radius = 15, Power = 2.1, Push = 7, Stun = 1.5, Dash = 90, Shelter = 0.7, Look = "Slam" },
		},
		R = {
			{ Name = "Dragon charge", Icon = "RoyalSpear", Text = "A huge charge that stuns everything it hits", Kind = "Lane", Wait = 45, Energy = 45, Range = 46, Width = 7.5, Power = 4.6, Push = 8, Stun = 1.6, Dash = 175, Shelter = 0.7 },
			{ Name = "Rain of fire", Icon = "CometStaff", Text = "A dragon flies over and burns the place you aim at", Kind = "Cloud", Wait = 55, Energy = 50, Ahead = 45, Radius = 18, Seconds = 5, Power = 0.95, Color = FIRE, Look = "Meteor" },
			{ Name = "Dragon heart", Icon = "IconStar", Text = "Your blood burns: 50% stronger hits for 12 seconds", Kind = "Rage", Wait = 50, Energy = 40, Seconds = 12, Power = 1.5 },
		},
	},
	{ Id = "Moonblade", Name = "Moonblade", Rarity = "Legendary", Chance = 1, Weapons = { "Sword", "Daggers" }, Icon = "MoonSword", Color = rgb(170, 205, 255), Damage = 0.17, Crit = 0.06, Speed = 1,
		Perks = "+17% damage with swords and daggers, +6% critical hits, moves faster",
		E = {
			{ Name = "Crescent", Icon = "MoonSword", Text = "A flying crescent that cuts through everything", Kind = "Lane", Wait = 10, Energy = 30, Range = 60, Width = 4.5, Power = 2.4, Push = 3, Speed = 80, Look = "Crescent" },
			{ Name = "Moonstep", Icon = "IconBoot", Text = "Step through the moonlight and cut everybody on the way", Kind = "Lane", Wait = 9, Energy = 24, Range = 28, Width = 5, Power = 2, Push = 0, Dash = 125, Shelter = 0.5, Look = "Claws" },
			{ Name = "Starlight", Icon = "IconStar", Text = "Three stars protect you and shoot at enemies", Kind = "Minions", Wait = 20, Energy = 30, Seconds = 10, Every = 0.7, Count = 1, Radius = 28, Power = 0.7, Orbs = 3 },
		},
		R = {
			{ Name = "Full moon", Icon = "IconStar", Text = "Blades of moonlight circle around you and nothing can hurt you", Kind = "Ring", Wait = 50, Energy = 50, Radius = 20, Power = 1.2, Push = 1, Pulses = 6, Every = 0.4, Shelter = 2.6, Look = "Moon" },
			{ Name = "Falling stars", Icon = "CometStaff", Text = "Stars fall on the place you aim at", Kind = "Cloud", Wait = 52, Energy = 50, Ahead = 45, Radius = 17, Seconds = 5, Power = 0.95, Look = "Meteor" },
			{ Name = "Eclipse", Icon = "MoonDaggers", Text = "Darkness hides you for 7 seconds. Your hits are 80% stronger", Kind = "Veil", Wait = 55, Energy = 45, Seconds = 7, Power = 1.8 },
		},
	},
	{ Id = "MyceliumLord", Name = "Mycelium Lord", Rarity = "Mythic", Chance = 0.5, Weapons = { "Staff" }, Icon = "CometStaff", Color = rgb(255, 90, 150), Damage = 0.2, Health = 0.1, Energy = 20,
		Perks = "+20% damage with staffs, +10% health, +20 energy",
		E = {
			{ Name = "Grasping mycelium", Icon = "Roots", Text = "Threads grab and crush everything around you", Kind = "Ring", Wait = 20, Energy = 40, Radius = 18, Power = 0.95, Push = 0, Stun = 3, Pulses = 3, Every = 1, Look = "Roots" },
			{ Name = "Spore servants", Icon = "ShroomB", Text = "Five spores fight for you", Kind = "Minions", Wait = 20, Energy = 34, Seconds = 11, Every = 0.6, Count = 1, Radius = 28, Power = 0.7, Orbs = 5 },
			{ Name = "Feast", Icon = "ShroomA", Text = "A cloud that eats enemies and feeds your friends", Kind = "Cloud", Wait = 18, Energy = 32, Ahead = 28, Radius = 13, Seconds = 5, Power = 0.55, Heal = 0.025, Slow = 1 },
		},
		R = {
			{ Name = "Mother mushroom", Icon = "GiantShroom", Text = "A giant mushroom grows, heals friends and crushes enemies with its spores", Kind = "Cloud", Wait = 60, Energy = 55, Radius = 24, Seconds = 8, Power = 0.9, Heal = 0.03, Stun = 1.5, Look = "Mother" },
			{ Name = "World of thorns", Icon = "Roots", Text = "A forest of thorns breaks the ground ahead", Kind = "Lane", Wait = 48, Energy = 48, Range = 60, Width = 12, Power = 4.8, Push = 3, Stun = 2, Speed = 90, Look = "Thorns" },
			{ Name = "One with the forest", Icon = "IconClover", Text = "The forest lends you everything: 60% stronger hits for 13 seconds", Kind = "Rage", Wait = 52, Energy = 45, Seconds = 13, Power = 1.6 },
		},
	},
}

-- Dřívější classy: kdo je má uložené, dostane jejich nástupce.
Classes.Old = { Bruiser = "Paladin", Scout = "Hunter", Guard = "Tank", Lancer = "Dragoon", Sporemage = "Druid", Beastfriend = "Hunter" }

local byId, spells = {}, {}
-- Energie se sama skoro nevrací, kouzla proto stojí polovinu toho, co je napsané výš.
local function add(spell, id, key, class)
	spell.Id, spell.Key, spell.Class = id, key, class
	spell.Energy = math.ceil(spell.Energy / 2)
	spells[id] = spell
end
for kind, spell in pairs(Classes.WeaponSpells) do
	add(spell, "Weapon" .. kind, "Q")
end
for _, class in ipairs(Classes.List) do
	byId[class.Id] = class
	for _, key in ipairs({ "E", "R" }) do
		for index, spell in ipairs(class[key]) do
			add(spell, class.Id .. key .. index, key, class.Id)
		end
	end
end

Classes.Keys = { "Q", "E", "R" }

-- První zbraň od Brama: nejslabší kus druhu, který class umí nejlíp. Bez classy a pro classy na všechno meč.
function Classes.FirstWeapon(id)
	local class = Classes.Get(id)
	local kind = class and class.Weapons and class.Weapons[1] or "Sword"
	local best = nil
	for base, info in pairs(Equipment.Bases) do
		if info.Type == kind and (not best or info.Level < Equipment.Bases[best].Level) then
			best = base
		end
	end
	return best or "WoodSword"
end

function Classes.Get(id)
	return byId[id]
end

function Classes.SpellOf(id)
	return spells[id]
end

-- Kouzlo, které má hráč pod klávesou, nebo nil. Q je podle zbraně v ruce, E a R podle vybraných karet.
function Classes.Spell(data, key)
	if not data then
		return nil
	elseif key == "Q" then
		local kind, _, shield = Equipment.Fighting(data)
		return Classes.WeaponSpells[shield and "Shield" or kind]
	end
	local picked = (key == "E" or key == "R") and byId[data.Class] and (data.Spells or {})[data.Class]
	return picked and spells[picked[key]] or nil
end

-- Kolik karet si hráč ještě může vybrat pro classu, kterou má.
function Classes.Owed(data)
	local picked = data and byId[data.Class] and ((data.Spells or {})[data.Class] or {})
	return picked and math.max(0, math.floor(data.Level / Classes.PickEvery) - (picked.Count or 0)) or 0
end

-- Na jakém levelu si hráč vybere kouzlo pro danou klávesu.
function Classes.Unlock(key)
	return key == "E" and Classes.PickEvery or key == "R" and Classes.PickEvery * 2 or 1
end

-- Tři karty na výběr: nejdřív kouzla na E, pak na R, potom se míchají ta, která hráč nemá. random = funkce vracející 0 až 1.
function Classes.Deal(data, random)
	local class = byId[data.Class]
	local picked = class and ((data.Spells or {})[data.Class] or {})
	local pool = {}
	for _, key in ipairs({ "E", "R" }) do
		if not (not picked.E and key == "R" or picked.E and not picked.R and key == "E") then
			for _, spell in ipairs(class[key]) do
				if picked[key] ~= spell.Id then
					table.insert(pool, spell.Id)
				end
			end
		end
	end
	local cards = {}
	while #cards < Classes.Cards and #pool > 0 do
		table.insert(cards, table.remove(pool, math.min(#pool, math.floor(random() * #pool) + 1)))
	end
	return cards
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
	local own = class.Weapons == nil or table.find(class.Weapons, weapon) ~= nil
	return 1 + (own and class.Damage or 0) + Classes.Mastery(data) * Classes.MasteryStep
end

-- Kolik rollů zdarma už hráč za levely mohl dostat.
function Classes.LevelRolls(level)
	return math.floor(level / Classes.RollEvery)
end

-- Převede uložená data ze starých class na nové. Vrací true, když se něco změnilo.
function Classes.Migrate(data)
	local changed = false
	for _, field in ipairs({ "Class", "SecondClass", "Offer" }) do
		local new = Classes.Old[data[field]]
		if new then
			data[field], changed = new, true
		end
	end
	for old, new in pairs(Classes.Old) do
		local points = data.Classes[old]
		if points then
			data.Classes[old], changed = nil, true
			data.Classes[new] = math.min(Classes.MostMastery, math.max(points, data.Classes[new] or 0))
		end
	end
	if data.SecondClass == data.Class then
		data.SecondClass = ""
	end
	if data.Offer == data.Class then
		data.Offer = ""
	end
	return changed
end

return Classes
