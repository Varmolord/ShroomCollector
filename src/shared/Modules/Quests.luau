-- Úkoly od Barkleyho a zadavatelů v biomech (QuestGivers). Příběhové jdou po sobě, mezi nimi (a po nich) nabízí opakovatelné zakázky.
local Items = require(script.Parent:WaitForChild("Items"))
local MushroomData = require(script.Parent:WaitForChild("MushroomData"))
local Progression = require(script.Parent:WaitForChild("Progression"))
local QuestGivers = require(script.Parent:WaitForChild("QuestGivers"))
local Spawning = require(script.Parent:WaitForChild("Spawning"))
local EnemyData = require(script.Parent:WaitForChild("EnemyData"))
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Quests = {}

-- Kind: Collect (přines druh v batohu, jde to i po částech), Enemy (zažeň nepřítele), Boss (poraž bosse), Earn (vydělej prodejem), Discover (objev druhy do ShroomDexu).
Quests.Story = {
	{ Kind = "Collect", Target = "Button", Goal = 10, Level = 1, Text = "Oh, a new face! My roots are stiff, so I can't pick mushrooms myself. Would you bring me some Button shrooms?" },
	{ Kind = "Earn", Goal = 300, Level = 1, Text = "Mr. Porcini in the village pays well. Sell him what you find and show me you can earn a living here." },
	{ Kind = "Collect", Target = "Blueberry", Goal = 8, Level = 1, Text = "The blueberry bushes are full this year. Bring me a few handfuls before the squirrels get them." },
	{ Kind = "Enemy", Target = "Squirrel", Goal = 3, Level = 2, Text = "Speaking of squirrels. They bite, they throw acorns, and one of them nested in my hat. Chase a few of them off, please." },
	{ Kind = "Collect", Target = "Moss", Goal = 10, Level = 2, Text = "Moss shrooms keep my bark warm in the evening. I could use a few." },
	{ Kind = "Boss", Target = "Click", Goal = 2, Level = 3, Text = "The big green ones are stubborn. Bring a weapon and step out of the red circles." },
	{ Kind = "Collect", Target = "Snowcap", Goal = 15, Level = 3, Text = "Follow the path to Frost Ridge. The Snowcaps there taste like winter." },
	{ Kind = "Discover", Goal = 8, Level = 4, Text = "I have stood here for three hundred years and still haven't seen everything. Fill your ShroomDex for me." },
	{ Kind = "Collect", Target = "Cactus", Goal = 25, Level = 6, Text = "Mushrooms with spikes? In a desert? You have to bring me some, I won't believe it otherwise." },
	{ Kind = "Collect", Target = "Shell", Goal = 20, Level = 8, Text = "I have never seen the sea. A stump does not travel much. Bring me Shell shrooms, I want to hear the waves." },
	{ Kind = "Collect", Target = "Crystal", Goal = 25, Level = 10, Text = "Rainbow Grove glows at night. I can see it from here. Bring me a little of that light." },
	{ Kind = "Collect", Target = "Toxic", Goal = 25, Level = 15, Text = "Careful with these. Do not lick your fingers." },
	{ Kind = "Boss", Target = "Witch", Goal = 1, Level = 17, Text = "Something cackles in the swamp at night and I cannot sleep. Would you have a word with the Witch shroom?" },
	{ Kind = "Collect", Target = "Blossom", Goal = 30, Level = 20, Text = "When I was a sapling, the hills were pink every spring. Bring me something to remember it by." },
	{ Kind = "Boss", Target = "King", Goal = 2, Level = 24, Text = "The King shrooms think they rule everything, not just their kingdom. Somebody should tell them otherwise." },
	{ Kind = "Collect", Target = "Lava", Goal = 30, Level = 28, Text = "I don't like fire. You understand why. But I do need Lava shrooms, so off you go." },
	{ Kind = "Collect", Target = "Star", Goal = 30, Level = 33, Text = "They say the Star shrooms fell from the sky. This is the last thing I'll ask of you. Well, almost." },
}

local REPEATABLE_TEXT = {
	"There's always work in the forest. Interested?",
	"My shelves are empty again. Could you help an old stump out?",
	"A small job, a fair reward. What do you say?",
}

-- Krátké zadání pro obrazovku, třeba "Collect 10x Moss shroom".
function Quests.Describe(quest)
	if quest.Kind == "Collect" then
		return "Bring " .. quest.Goal .. "x " .. Items.Get(quest.Target).Name
	elseif quest.Kind == "Enemy" then
		return "Chase off " .. quest.Goal .. "x " .. EnemyData[quest.Target].Name
	elseif quest.Kind == "Boss" then
		return "Defeat " .. quest.Goal .. "x " .. MushroomData[quest.Target].Name
	elseif quest.Kind == "Earn" then
		return "Earn " .. quest.Goal .. " coins by selling"
	end
	return "Discover " .. quest.Goal .. " mushrooms"
end

function Quests.Reward(level, share)
	local coins = math.floor(80 * level ^ 1.6 * share / 10 + 0.5) * 10
	local xp = math.floor(40 * level ^ 1.4 * share / 5 + 0.5) * 5
	return coins, xp
end

-- Sbírací úkoly počítají, co má hráč právě v batohu, a k tomu, co už Barkleymu odevzdal.
function Quests.InBag(quest, inventory)
	local entry = quest.Kind == "Collect" and inventory[quest.Target]
	return entry and entry.Count or 0
end

function Quests.Progress(quest, inventory)
	if quest.Kind ~= "Collect" then
		return quest.Progress
	end
	return math.min(quest.Goal, (quest.Delivered or 0) + Quests.InBag(quest, inventory))
end

-- Kolik kusů z batohu patří k úkolu. Ty se u obchodníků neprodají.
function Quests.Reserved(quest, inventory)
	return math.min(Quests.InBag(quest, inventory), math.max(0, quest.Goal - (quest.Delivered or 0)))
end

local function create(source, story, share)
	local coins, xp = Quests.Reward(source.Level, share)
	return {
		Kind = source.Kind,
		Target = source.Target,
		Goal = source.Goal,
		Story = story,
		Text = source.Text,
		Coins = coins,
		XP = xp,
		Progress = 0,
	}
end

-- Další úkol pro hráče. Když na příběhový ještě nemá level, dostane náhodnou zakázku.
function Quests.Next(storyIndex, playerLevel, random)
	local story = Quests.Story[storyIndex]
	if story and playerLevel >= story.Level then
		return create(story, storyIndex, 1)
	end
	local options = {}
	for id, mushroom in pairs(MushroomData) do
		-- Jen druhy blízko hráčova levelu, vzácné a bosse vynechat.
		if mushroom.Level <= playerLevel and mushroom.Level >= playerLevel / 3 and mushroom.RarityLevel <= 4 and not mushroom.MinHP then
			table.insert(options, id)
		end
	end
	table.sort(options)
	local id = options[random(#options)] or "Button"
	return create({
		Kind = "Collect",
		Target = id,
		Goal = 10 + 5 * random(4),
		Level = playerLevel,
		Text = REPEATABLE_TEXT[random(#REPEATABLE_TEXT)],
	}, nil, 0.5)
end

local zones = {}
for _, zone in ipairs(WorldMap.Zones) do
	zones[zone.Id] = zone
end

-- Co se v zóně dá nasbírat na zakázku: její houby kromě bossů a nejvzácnějších a plody jejích keřů.
local function jobTargets(zone, playerLevel)
	local options = {}
	for _, entry in ipairs(zone.Mushrooms) do
		local mushroom = MushroomData[entry.id]
		if mushroom.RarityLevel <= 4 and not mushroom.MinHP and mushroom.Level <= playerLevel then
			table.insert(options, entry.id)
		end
	end
	for _, plant in ipairs(Spawning.Zones[zone.Id].Plants) do
		local id = Spawning.Bushes[plant[1]]
		if id and Items.Get(id).Level <= playerLevel then
			table.insert(options, id)
		end
	end
	return options
end

-- Další úkol zadavatele v biomu. progress = kolik jeho úkolů už hráč splnil.
function Quests.NextAt(giverId, progress, playerLevel, random)
	local giver, zone = QuestGivers.Get(giverId), zones[giverId]
	local story = giver.Quests[progress + 1]
	local quest
	if story and playerLevel >= zone.Level + story.Level then
		quest = create({ Kind = story.Kind, Target = story.Target, Goal = story.Goal, Text = story.Text, Level = zone.Level + story.Level }, progress + 1, 1)
	else
		local foe = nil
		for kind, enemy in pairs(EnemyData) do
			foe = enemy.Zones[giverId] and enemy.PeacefulBelow < 900 and kind or foe -- plachá zvířata nikomu nic nedělají
		end
		if foe and random(3) == 1 then
			quest = create({ Kind = "Enemy", Target = foe, Goal = 2 + random(4), Level = math.min(playerLevel, zone.Level + 6), Text = "Those " .. (EnemyData[foe].Name:lower() .. "s"):gsub("fs$", "ves") .. " are getting too bold. Would you chase a few of them away?" }, nil, 0.5)
			quest.Giver = giverId
			return quest
		end
		local options = jobTargets(zone, playerLevel)
		local id = options[random(#options)]
		local bush = not Items.IsMushroom(id)
		quest = create({
			Kind = "Collect",
			Target = id,
			Goal = bush and 4 + 2 * random(4) or 8 + 4 * random(4),
			Level = math.min(playerLevel, zone.Level + 6),
			Text = giver.Jobs[random(#giver.Jobs)],
		}, nil, 0.5)
	end
	quest.Giver = giverId
	return quest
end

function Quests.GiverOf(quest)
	return QuestGivers.Get(quest.Giver or "Forest")
end

return Quests
