-- Jak bojují bossové. Každý útok se předem ukáže na zemi, takže se mu dá uhnout.
-- Kind: Slam = výskok a tlaková vlna kolem bosse, Throw = koule na místa, kde stojí hráči.
-- Wave = vlna, která se žene od bosse ven rychlostí Speed a dá se přeskočit, Bubble = bubliny, které hráče uvězní.
-- Wait = kolik sekund je na úhyb, Puddle = jak dlouho po dopadu zůstane louže, která ubírá životy.
-- Drop = co na místě louže leží, Hint = rada, která se během útoku ukáže u pruhu bosse.
local BossAttacks = {}

BossAttacks.RageBelow = 0.34 -- pod tímhle podílem životů se boss rozzuří
BossAttacks.RageSpeed = 0.62 -- čím se pak násobí přestávky mezi útoky
BossAttacks.ForgetSeconds = 12 -- kdo na bosse tak dlouho neklikl, toho nechá být
BossAttacks.Range = 48
BossAttacks.WaveStart = 7 -- odkud vlna vyráží
BossAttacks.JumpHeight = 4.4 -- střed postavy výš než tolik nad zemí = hráč je ve vzduchu
BossAttacks.PearlLift = 4.6 -- o kolik se léčivá perla vznese nad útes (v jednotkách předlohy)
BossAttacks.BubbleTaps = 7
BossAttacks.BubbleSeconds = 5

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
	Reefback = {
		Pause = 3.6,
		Color = rgb(126, 226, 240),
		-- Když se rozzuří, z útesu vyjede perla a léčí ho. Health je podíl jeho životů, Heal kolik doplní za sekundu.
		Pearl = { Health = 0.07, Heal = 0.015, Seconds = 12, Stun = 4 },
		Attacks = {
			{ Kind = "Wave", Damage = 18, Radius = 32, Wait = 1.3, Speed = 16, Hint = "Big wave! Jump over it" },
			{ Kind = "Throw", Damage = 12, Radius = 3.6, Wait = 1.3, Extra = 5, Puddle = 7, Drop = "MiniUrchin", Color = rgb(112, 80, 178), Hint = "Urchins! Watch your step" },
			{ Kind = "Bubble", Damage = 5, Radius = 4.6, Wait = 1.5, Extra = 2, Hint = "Bubbles! Get out of the circles" },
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

-- Kam až vlna dojela za čas t od dopadu.
function BossAttacks.WaveFront(attack, t)
	return BossAttacks.WaveStart + attack.Speed * t
end

return BossAttacks
