-- Zadavatelé úkolů v biomech. Každý chce jen věci (a bosse) ze svého kraje.
-- Quests jdou po sobě, Level se přičítá k levelu zóny. Potom nabízí opakovatelné zakázky (Jobs = co u toho říká).
local QuestGivers = {}

QuestGivers.List = {
	{
		Id = "Frost", Name = "Pippa", Model = "FolkFrost", Set = "Blue", Pitch = 1.5, Height = 9,
		Quests = {
			{ Kind = "Collect", Target = "Snowcap", Goal = 12, Level = 0, Text = "Brrr, hello! I slid down here from the top and I'm starving. Could you bring me some Snowcaps?" },
			{ Kind = "Collect", Target = "Frostberry", Goal = 8, Level = 0, Text = "Frostberries pop on your tongue like tiny snowballs. Bring me a few, please!" },
			{ Kind = "Collect", Target = "Igloo", Goal = 15, Level = 1, Text = "I want to build a village. For ants. Igloo shrooms would be perfect." },
			{ Kind = "Collect", Target = "Frostbell", Goal = 6, Level = 2, Text = "When Frostbells ring, the whole ridge listens. I'd love to hear them at home." },
			{ Kind = "Boss", Target = "Yeti", Goal = 1, Level = 3, Text = "The Yeti sat on my slide and now it's flat. Please have a word with him." },
		},
		Jobs = { "The wind took my supplies again. Help a penguin out?", "Cold feet, warm heart, empty pantry. What do you say?" },
	},
	{
		Id = "Canyon", Name = "Dusty", Model = "FolkCanyon", Set = "Gold", Pitch = 0.86, Height = 8.6,
		Quests = {
			{ Kind = "Collect", Target = "Cactus", Goal = 12, Level = 0, Text = "Howdy, partner. Name's Dusty. I need Cactus shrooms, and I ain't fond of spikes." },
			{ Kind = "Collect", Target = "PricklyPear", Goal = 8, Level = 0, Text = "Prickly pears make the finest juice this side of the mesa. Mind your fingers." },
			{ Kind = "Collect", Target = "Dune", Goal = 18, Level = 1, Text = "Sand's been creepin' into town. Dune shrooms soak it right up." },
			{ Kind = "Collect", Target = "Fig", Goal = 10, Level = 1, Text = "Shake them fig trees till your arms hurt. Then bring me what falls." },
			{ Kind = "Collect", Target = "Fossil", Goal = 8, Level = 3, Text = "Found a big old bone once. Turned out to be a mushroom. I want more of those." },
		},
		Jobs = { "Sun's high, work's waiting. You in?", "Got a job for a pair of steady hands." },
	},
	{
		Id = "Beach", Name = "Captain Pell", Model = "FolkBeach", Set = "Teal", Pitch = 0.95, Height = 9,
		Quests = {
			{ Kind = "Collect", Target = "Shell", Goal = 12, Level = 0, Text = "Ahoy! My ship is still being built, but the deck needs decorating. Shell shrooms, if you please!" },
			{ Kind = "Collect", Target = "PalmNut", Goal = 10, Level = 0, Text = "A captain without coconuts is just a bird in a hat. Shake some palms for me." },
			{ Kind = "Collect", Target = "Coral", Goal = 18, Level = 1, Text = "Coral shrooms glow under water. They'd make a fine lighthouse." },
			{ Kind = "Collect", Target = "SeaGrape", Goal = 12, Level = 2, Text = "Sea grapes keep the crew healthy. The crew is me." },
			{ Kind = "Collect", Target = "Pearl", Goal = 4, Level = 4, Text = "I once dropped a Pearl shroom overboard and I still think about it. Find me another." },
			{ Kind = "Boss", Target = "Reefback", Goal = 1, Level = 4, Text = "See that reef over there? It has legs. Old Reefback sat on my first ship, so jump his waves and pop his pearl for me." },
		},
		Jobs = { "All hands on deck! That means yours.", "The tide brought me an idea. And a chore." },
	},
	{
		Id = "Grove", Name = "Willowby", Model = "FolkGrove", Set = "Purple", Pitch = 1.25, Height = 10,
		Quests = {
			{ Kind = "Collect", Target = "Crystal", Goal = 14, Level = 0, Text = "Oh, you can see me? Wonderful. My antlers are losing their glow. Crystal shrooms would help." },
			{ Kind = "Collect", Target = "Glowberry", Goal = 10, Level = 0, Text = "Glowberries light the path for lost fawns. Would you gather some with me?" },
			{ Kind = "Collect", Target = "Candy", Goal = 20, Level = 1, Text = "Something sweet for the little ones. Candy shrooms, but only a few at a time." },
			{ Kind = "Collect", Target = "Orange", Goal = 12, Level = 2, Text = "The orange trees hum when you shake them. Listen closely, then bring me the fruit." },
			{ Kind = "Collect", Target = "Lantern", Goal = 4, Level = 4, Text = "The Lantern shrooms only open for kind people. I think they'll open for you." },
		},
		Jobs = { "The grove whispers that you have a free moment.", "A little light is missing. Will you help?" },
	},
	{
		Id = "Swamp", Name = "Grandpa Moss", Model = "FolkSwamp", Set = "Green", Pitch = 0.7, Height = 8.2,
		Quests = {
			{ Kind = "Collect", Target = "Bog", Goal = 16, Level = 0, Text = "Hm? Oh... a visitor. I came out for Bog shrooms... that was on Tuesday. Or last spring." },
			{ Kind = "Collect", Target = "Cranberry", Goal = 12, Level = 0, Text = "Cranberries keep an old turtle sharp. What was I saying? Ah. Cranberries." },
			{ Kind = "Collect", Target = "Toxic", Goal = 20, Level = 1, Text = "My knees ache. Toxic shroom ointment. Do not taste it... I tasted it." },
			{ Kind = "Collect", Target = "Eyeball", Goal = 6, Level = 3, Text = "I keep losing my glasses. An Eyeball shroom could help me look for them." },
			{ Kind = "Boss", Target = "Witch", Goal = 1, Level = 4, Text = "That Witch shroom borrowed my kettle ninety years ago. I would like it back." },
		},
		Jobs = { "No rush... but do hurry.", "I would do it myself... but you'd be old by then." },
	},
	{
		Id = "Blossom", Name = "Posy", Model = "FolkBlossom", Set = "Red", Pitch = 1.75, Height = 8.4,
		Quests = {
			{ Kind = "Collect", Target = "Blossom", Goal = 18, Level = 0, Text = "Eek! Oh, you're friendly. I'm making a bouquet as big as me. Blossom shrooms, please!" },
			{ Kind = "Collect", Target = "Rosehip", Goal = 12, Level = 0, Text = "Rosehip tea at four o'clock. You're invited, if you bring the rosehips." },
			{ Kind = "Collect", Target = "Peach", Goal = 12, Level = 1, Text = "Peaches are bigger than my head. Could you carry them?" },
			{ Kind = "Collect", Target = "Heart", Goal = 20, Level = 2, Text = "I have a secret admirer! I need Heart shrooms to answer. Many, many Heart shrooms." },
			{ Kind = "Collect", Target = "Butterfly", Goal = 8, Level = 4, Text = "If I had enough Butterfly shrooms, do you think I could fly?" },
		},
		Jobs = { "My basket is empty again. Oh dear, oh dear!", "Could you help? You're ever so tall." },
	},
	{
		Id = "Kingdom", Name = "Herald Quill", Model = "FolkKingdom", Set = "Purple", Pitch = 1.1, Height = 9,
		Quests = {
			{ Kind = "Collect", Target = "Squire", Goal = 18, Level = 0, Text = "Hear ye, hear ye! The royal guard is short of recruits. Squire shrooms shall report at once!" },
			{ Kind = "Collect", Target = "Grapes", Goal = 14, Level = 0, Text = "By royal decree, the feast requires grapes. The decree does not say who ate the last ones." },
			{ Kind = "Collect", Target = "Tower", Goal = 20, Level = 1, Text = "The castle walls need repairs. Tower shrooms stack beautifully." },
			{ Kind = "Collect", Target = "Jewel", Goal = 5, Level = 3, Text = "The crown lost a jewel. I sat on it. Nobody must know. Find me new ones." },
			{ Kind = "Boss", Target = "King", Goal = 2, Level = 4, Text = "Those King shrooms are impostors! There can be only one, and he is taking a nap." },
		},
		Jobs = { "Hear ye! A humble task for a noble soul!", "By order of the crown: chores!" },
	},
	{
		Id = "Volcano", Name = "Cinder", Model = "FolkVolcano", Set = "Crimson", Pitch = 0.92, Height = 8.6,
		Quests = {
			{ Kind = "Collect", Target = "Ash", Goal = 20, Level = 0, Text = "Phew. Welcome to the mine. We use Ash shrooms as pillows. Bring me a soft pile." },
			{ Kind = "Collect", Target = "Emberberry", Goal = 14, Level = 0, Text = "Emberberries. Hottest snack there is. My lunchbox is already on fire." },
			{ Kind = "Collect", Target = "Obsidian", Goal = 22, Level = 1, Text = "My pickaxe is dull. Obsidian shrooms sharpen it in no time." },
			{ Kind = "Collect", Target = "Lava", Goal = 25, Level = 2, Text = "Lava shrooms keep the forge running. Use gloves. Trust me." },
			{ Kind = "Collect", Target = "Phoenix", Goal = 3, Level = 5, Text = "They say a Phoenix shroom never burns out. I'd like to see that myself." },
		},
		Jobs = { "The mountain's grumbling, so we'd better hurry.", "Hot work, good pay. Coming?" },
	},
	{
		Id = "Starfall", Name = "Vesper", Model = "FolkStarfall", Set = "Purple", Pitch = 1.4, Height = 9.2,
		Quests = {
			{ Kind = "Collect", Target = "Void", Goal = 22, Level = 0, Text = "Shhh. The stars are listening. Void shrooms make the night darker, and the stars brighter." },
			{ Kind = "Collect", Target = "Starberry", Goal = 14, Level = 0, Text = "Starberries fall when nobody is watching. So don't watch. Just pick." },
			{ Kind = "Collect", Target = "Moon", Goal = 22, Level = 1, Text = "I hang the moon up every evening. It's getting thin. Moon shrooms, please." },
			{ Kind = "Collect", Target = "Starfruit", Goal = 14, Level = 2, Text = "Cut a starfruit in half and make a wish. I have a long list of wishes." },
			{ Kind = "Collect", Target = "Planet", Goal = 5, Level = 4, Text = "I'm building a sky of my own. All it needs is planets." },
		},
		Jobs = { "The night is long. Shall we make it useful?", "One more light is missing from the sky." },
	},
}

local byId = {}
for _, giver in ipairs(QuestGivers.List) do
	byId[giver.Id] = giver
end
-- Barkley v prvním lese má vlastní příběh v modulu Quests.
byId.Forest = { Id = "Forest", Name = "Barkley", Model = "QuestMaster", Set = "Teal", Pitch = 1, Height = 8.8 }

function QuestGivers.Get(id)
	return byId[id] or byId.Forest
end

return QuestGivers
