-- Jak bojují bossové. Každý útok se předem ukáže na zemi, takže se mu dá uhnout.
-- Kind: Slam = výskok a tlaková vlna kolem bosse, Throw = koule na místa, kde stojí hráči.
-- Wait = kolik sekund je na úhyb, Puddle = jak dlouho po dopadu zůstane louže, která ubírá životy.
local BossAttacks = {}

BossAttacks.RageBelow = 0.34 -- pod tímhle podílem životů se boss rozzuří
BossAttacks.RageSpeed = 0.62 -- čím se pak násobí přestávky mezi útoky
BossAttacks.ForgetSeconds = 12 -- kdo na bosse tak dlouho neklikl, toho nechá být
BossAttacks.Range = 48

local rgb = Color3.fromRGB

BossAttacks.List = {
	Click = {
		Pause = 4.2,
		Color = rgb(120, 220, 90),
		Attacks = {
			{ Kind = "Slam", Damage = 14, Radius = 13, Wait = 1.3 },
			{ Kind = "Throw", Damage = 10, Radius = 4.5, Wait = 1.3, Extra = 0 },
		},
	},
	Yeti = {
		Pause = 3.8,
		Color = rgb(214, 240, 255),
		Attacks = {
			{ Kind = "Throw", Damage = 14, Radius = 5, Wait = 1.25, Extra = 2 },
			{ Kind = "Slam", Damage = 20, Radius = 16, Wait = 1.25 },
			{ Kind = "Throw", Damage = 14, Radius = 5, Wait = 1.25, Extra = 2 },
		},
	},
	King = {
		Pause = 3.4,
		Color = rgb(255, 198, 46),
		Attacks = {
			{ Kind = "Throw", Damage = 18, Radius = 5, Wait = 1.15, Extra = 4 },
			{ Kind = "Slam", Damage = 26, Radius = 19, Wait = 1.2 },
		},
	},
	Witch = {
		Pause = 3.4,
		Color = rgb(170, 240, 40),
		Attacks = {
			{ Kind = "Throw", Damage = 14, Radius = 6, Wait = 1.2, Extra = 2, Puddle = 4 },
			{ Kind = "Throw", Damage = 14, Radius = 6, Wait = 1.2, Extra = 1, Puddle = 4 },
			{ Kind = "Slam", Damage = 24, Radius = 17, Wait = 1.2 },
		},
	},
}

-- Zasáhne útok hráče? Výskok ve správnou chvíli tlakovou vlnu přeskočí.
function BossAttacks.Hits(attack, point, position)
	local dx, dz = position.X - point.X, position.Z - point.Z
	if math.sqrt(dx * dx + dz * dz) > attack.Radius then
		return false
	end
	local height = position.Y - point.Y -- střed postavy je asi 3 studs nad zemí
	return height > -6 and height < (attack.Kind == "Slam" and 5.5 or 9)
end

return BossAttacks
