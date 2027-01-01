-- Pravidla duelů dvou hráčů. Nikdo nic neztratí, po duelu mají oba plné zdraví.
local Duels = {}

Duels.Reach = 16 -- na tuhle dálku jde hráče vyzvat
Duels.Answer = 15 -- kolik sekund má druhý na odpověď
Duels.Again = 8 -- za jak dlouho jde stejného hráče vyzvat znovu
Duels.Count = 3 -- odpočet
Duels.Seconds = 120
Duels.Ring, Duels.Leave = 45, 60 -- poloměr kruhu a jak daleko od středu se duel vzdává
Duels.Hit = 0.085 -- kolik zdraví vezme obyčejná rána stejně silného soupeře
Duels.Stun = 1.2 -- nejdelší zpomalení od kouzla

-- Kolik z plného zdraví rána vezme. share = síla rány vůči obyčejné ráně útočníka, mine a theirs = síla obou hráčů.
-- Rozdíl levelů je znát, ale nerozhodne sám.
function Duels.Loss(share, mine, theirs)
	return Duels.Hit * share * math.clamp((mine / math.max(1, theirs)) ^ 0.5, 0.6, 1.6)
end

-- Kdo vyhrál, když došel čas: kdo má větší díl zdraví. 0 = remíza, 1 = první, 2 = druhý.
function Duels.Judge(first, second)
	if math.abs(first - second) < 0.02 then
		return 0
	end
	return first > second and 1 or 2
end

return Duels
