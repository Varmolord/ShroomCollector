-- Profese: co hráč umí a jak se v tom zlepšuje. Zkušenosti jsou v datech jako Jobs[id], level se z nich počítá.
local Professions = {}

Professions.Max = 50

-- Perk = co dá každý level, Step = o kolik.
Professions.List = {
	{ Id = "Mining", Name = "Mining", Icon = "StonePickaxe", Set = "Grey", Tool = "Pickaxe", Step = 0.012, Perk = "chance for double ore", Text = "Break rocks and ore veins with a pickaxe. Caves are full of them." },
	{ Id = "Woodcutting", Name = "Woodcutting", Icon = "StoneAxe", Set = "Wood", Tool = "Axe", Step = 0.012, Perk = "chance for double wood", Text = "Cut down trees with an axe. A stump stays behind and the tree grows back." },
	{ Id = "Herbalism", Name = "Herbalism", Icon = "Chamomile", Set = "Green", Step = 0.012, Perk = "chance for double herbs", Text = "Pick wild herbs and turn them into bandages and potions." },
	{ Id = "Cooking", Name = "Cooking", Icon = "MushroomSoup", Set = "Gold", Step = 0.01, Perk = "chance for one more portion", Text = "Cook at the village cauldron. Recipes are hidden all over the world." },
	{ Id = "Smithing", Name = "Smithing", Icon = "WoodHammer", Set = "Red", Step = 0.06, Perk = "luck when making gear", Text = "Make weapons, tools and gear at Bram's smithy." },
	{ Id = "Fishing", Name = "Fishing", Icon = "RodWillow", Set = "Blue", Step = 0.015, Perk = "luck with rare fish", Text = "Catch fish anywhere there is water. Finn buys them." },
}
local byId = {}
for _, job in ipairs(Professions.List) do
	byId[job.Id] = job
end

function Professions.Get(id)
	return byId[id]
end

-- Kolik zkušeností stojí postup z daného levelu na další.
function Professions.Need(level)
	return math.floor(45 * level ^ 1.55 + 0.5)
end

-- Vrací level, kolik zkušeností má hráč v rozdělaném levelu a kolik jich ten level potřebuje.
function Professions.Level(data, id)
	local xp, level = data and data.Jobs and data.Jobs[id] or 0, 1
	while level < Professions.Max and xp >= Professions.Need(level) do
		xp -= Professions.Need(level)
		level += 1
	end
	return level, xp, Professions.Need(level)
end

-- Výhoda z levelu, na začátku nula.
function Professions.Bonus(data, id)
	return (Professions.Level(data, id) - 1) * byId[id].Step
end

return Professions
