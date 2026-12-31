-- Zvláštní místa v krajích: horké prameny, oázy, vraky, skákací zahrady, hrad, tábory lupičů a další.
-- Souřadnice jsou rovná místa kousek od cest. Sdílí je krajina (WorldMap je srovná a nic na nich nevyroste), stavitel, mapa i hra.
local Wonders = {}

-- Radius = srovnaný a volný plácek.
Wonders.List = {
	{ Id = "HotSpring1", Kind = "HotSpring", Zone = "Frost", X = -190, Z = -3246, Height = 48, Radius = 15 },
	{ Id = "HotSpring2", Kind = "HotSpring", Zone = "Frost", X = 306, Z = -2718, Height = 54.2, Radius = 15 },
	{ Id = "HotSpring3", Kind = "HotSpring", Zone = "Frost", X = -606, Z = -2830, Height = 49.8, Radius = 15 },
	{ Id = "HotSpring4", Kind = "HotSpring", Zone = "Frost", X = 642, Z = -3294, Height = 46, Radius = 15 },
	{ Id = "HotSpring5", Kind = "HotSpring", Zone = "Frost", X = -238, Z = -3966, Height = 47.7, Radius = 15 },
	{ Id = "SnowCamp1", Kind = "SnowCamp", Zone = "Frost", X = 82, Z = -3518, Height = 47.2, Radius = 32 },
	{ Id = "Oasis1", Kind = "Oasis", Zone = "Canyon", X = -3246, Z = 274, Height = 15.7, Radius = 26 },
	{ Id = "Oasis2", Kind = "Oasis", Zone = "Canyon", X = -2782, Z = -206, Height = 20, Radius = 26 },
	{ Id = "Oasis3", Kind = "Oasis", Zone = "Canyon", X = -3662, Z = -494, Height = 19.3, Radius = 26 },
	{ Id = "Mine1", Kind = "Mine", Zone = "Canyon", X = -3342, Z = 674, Height = 21.9, Radius = 30 },
	{ Id = "Shipwreck1", Kind = "Shipwreck", Zone = "Beach", X = 594, Z = 3410, Height = 4.1, Radius = 34 },
	{ Id = "Shipwreck2", Kind = "Shipwreck", Zone = "Beach", X = -558, Z = 3394, Height = 4.3, Radius = 34 },
	{ Id = "Lighthouse1", Kind = "Lighthouse", Zone = "Beach", X = -654, Z = 3138, Height = 8.6, Radius = 20 },
	{ Id = "BounceGarden1", Kind = "BounceGarden", Zone = "Grove", X = 3858, Z = 530, Height = 27.5, Radius = 27 },
	{ Id = "BounceGarden2", Kind = "BounceGarden", Zone = "Grove", X = 3650, Z = -654, Height = 35.9, Radius = 27 },
	{ Id = "BounceGarden3", Kind = "BounceGarden", Zone = "Grove", X = 2658, Z = 834, Height = 31.5, Radius = 27 },
	{ Id = "BounceGarden4", Kind = "BounceGarden", Zone = "Grove", X = 3970, Z = -78, Height = 71, Radius = 27 },
	{ Id = "StiltVillage1", Kind = "StiltVillage", Zone = "Swamp", X = 3858, Z = 2658, Height = 1.6, Radius = 52 },
	{ Id = "Shrine1", Kind = "Shrine", Zone = "Blossom", X = -3390, Z = 3330, Height = 30, Radius = 40 },
	{ Id = "Updraft1", Kind = "Updraft", Zone = "Blossom", X = -3678, Z = 2642, Height = 36.9, Radius = 10 },
	{ Id = "Updraft2", Kind = "Updraft", Zone = "Blossom", X = -3598, Z = 3586, Height = 34.1, Radius = 10 },
	{ Id = "Updraft3", Kind = "Updraft", Zone = "Blossom", X = -2990, Z = 3090, Height = 63.5, Radius = 10 },
	{ Id = "Updraft4", Kind = "Updraft", Zone = "Blossom", X = -2430, Z = 3170, Height = 75.4, Radius = 10 },
	{ Id = "Updraft5", Kind = "Updraft", Zone = "Blossom", X = -2622, Z = 3746, Height = 53.6, Radius = 10 },
	{ Id = "Updraft6", Kind = "Updraft", Zone = "Blossom", X = -2542, Z = 2594, Height = 56.1, Radius = 10 },
	{ Id = "Updraft7", Kind = "Updraft", Zone = "Blossom", X = -3118, Z = 2530, Height = 33.4, Radius = 10 },
	{ Id = "Castle1", Kind = "Castle", Zone = "Kingdom", X = 3260, Z = -3460, Height = 58, Radius = 146 },
	{ Id = "Windmill1", Kind = "Windmill", Zone = "Kingdom", X = 3826, Z = -2846, Height = 8.3, Radius = 38 },
	{ Id = "Windmill2", Kind = "Windmill", Zone = "Kingdom", X = 2546, Z = -3006, Height = 21.5, Radius = 38 },
	{ Id = "Windmill3", Kind = "Windmill", Zone = "Kingdom", X = 3506, Z = -3806, Height = 26.1, Radius = 38 },
	{ Id = "Windmill4", Kind = "Windmill", Zone = "Kingdom", X = 3186, Z = -3054, Height = 15.9, Radius = 38 },
	{ Id = "BanditCamp1", Kind = "BanditCamp", Zone = "Kingdom", X = 2642, Z = -3262, Height = 21.8, Radius = 26 },
	{ Id = "BanditCamp2", Kind = "BanditCamp", Zone = "Kingdom", X = 3650, Z = -3630, Height = 24.4, Radius = 26 },
	{ Id = "BanditCamp3", Kind = "BanditCamp", Zone = "Kingdom", X = 3970, Z = -2782, Height = 10.9, Radius = 26 },
	{ Id = "DragonNest1", Kind = "DragonNest", Zone = "Volcano", X = 7058, Z = -3886, Height = 23.7, Radius = 28 },
	{ Id = "SkyStairs1", Kind = "SkyStairs", Zone = "Starfall", X = -3934, Z = -3694, Height = 78.5, Radius = 32 },
	{ Id = "SkyStairs2", Kind = "SkyStairs", Zone = "Starfall", X = -3310, Z = -2622, Height = 99.8, Radius = 32 },
	{ Id = "SkyStairs3", Kind = "SkyStairs", Zone = "Starfall", X = -2510, Z = -2782, Height = 84.6, Radius = 32 },
}

-- Co to je. Relief = chrání před zimou nebo horkem, Safe = nechodí sem nepřátelé, Loot = co je schované uvnitř (jednou za den),
-- Clear = o kolik dál od kraje smí stát obří strom, aby koruna nepřekážela skákání a výhledu,
-- Icon a Set = značka na mapě (bez Icon na mapě není).
Wonders.Kinds = {
	HotSpring = { Name = "Hot spring", Role = "Warm water", Text = "Sit down in the hot water. The frost can't reach you here and it slowly heals you.", Icon = "MiniFlake", Set = "Blue", Relief = "Cold", Heal = 4 },
	SnowCamp = { Name = "Snowfoot camp", Role = "Igloos and a campfire", Text = "Hunters built these igloos. Warm yourself by the fire and look inside, one of them hides a nest.", Icon = "SnowBush", Set = "Blue", Relief = "Cold", Safe = true, Loot = { Egg = "Frost" } },
	Oasis = { Clear = 6, Name = "Oasis", Role = "Shade and water", Text = "Palm trees and cool water in the middle of the desert. The heat can't hurt you here.", Icon = "PalmLow", Set = "Teal", Relief = "Heat" },
	Mine = { Name = "Old gold mine", Role = "Abandoned mine", Text = "The miners left in a hurry. They forgot one of the carts.", Icon = "Chest", Set = "Gold", Loot = { Chest = 1 } },
	Shipwreck = { Name = "Shipwreck", Role = "Old ship", Text = "A storm threw this ship on the beach a long time ago. Is there anything left below the deck?", Icon = "Chest", Set = "Teal", Loot = { Chest = 1 } },
	Lighthouse = { Clear = 16, Name = "Lighthouse", Role = "Lookout", Text = "Climb the ladder all the way up. You can see the whole beach from there.", Icon = "Chest", Set = "Red", Loot = { Chest = 1 } },
	BounceGarden = { Clear = 26, Name = "Bouncy garden", Role = "Flowers you can jump on", Text = "Jump on the big flowers! They throw you up to the floating islands. There is a nest on the highest one.", Icon = "BounceBloom", Set = "Purple", Loot = { Egg = "Forest" } },
	StiltVillage = { Name = "Stilt village", Role = "Houses above the swamp", Text = "Houses on tall trees and rope bridges between them. Your feet stay dry here.", Icon = "Chest", Set = "Green", Safe = true, Loot = { Chest = 1 } },
	Shrine = { Name = "Petal shrine", Role = "Wishing bell", Text = "Ring the bell and make a wish. It answers everyone once in a while.", Icon = "BlossomGate", Set = "Red", Safe = true },
	Updraft = { Clear = 24, Name = "Updraft" },
	Castle = { Clear = 8, Name = "Mushroom castle", Role = "Seat of the king", Text = "High walls, purple mushroom towers and a whole town around them. Bandits don't dare to come here.", Icon = "CastleTowerA", Set = "Purple", Safe = true },
	Windmill = { Clear = 6, Name = "Windmill", Role = "Farm", Text = "Fields of wheat and sunflowers. You can harvest both.", Icon = "Windmill", Set = "Gold" },
	BanditCamp = { Name = "Bandit camp", Role = "Watch out!", Text = "The bandits hide everything they stole here. If they robbed you, your things are in their loot pile.", Icon = "FoeBandit", Set = "Crimson", Loot = { Chest = 1 } },
	DragonNest = { Name = "Dragon nest", Role = "Something lives here", Text = "A nest made of burnt logs. The eggs are still warm.", Icon = "LavaVent", Set = "Red", Loot = { Egg = "Cave" } },
	SkyStairs = { Clear = 18, Name = "Sky stairs", Role = "Floating islands", Text = "You weigh almost nothing here. Jump from island to island all the way to the top.", Icon = "FloatIsle", Set = "Purple", Loot = { Egg = "Star" } },
}
Wonders.LootSeconds = 20 * 60 * 60

-- Skákání: jak vysoko květina vyhodí. Vítr: jak rychle zvedá a kam až. Drift = gravitace u nebeských schodů.
Wonders.Gravity = 196.2
Wonders.Bounce = { Radius = 5.2, Height = 42 }
Wonders.Wind = { Radius = 9, Height = 95, Speed = 46, Glide = 7, Fall = 13 }
Wonders.Drift = { Radius = 46, Height = 130, Gravity = 62 }
Wonders.Bell = { Seconds = 600, Status = "Lucky" }

-- Kde jsou ostrovy skákací zahrady a nebeských schodů vzhledem ke středu: { x, výška, z, velikost }.
Wonders.Islands = {
	BounceGarden = { { 13, 27, 0, 0.62 }, { -4, 54, 13, 0.62 }, { -12, 81, -6, 0.7 } },
	SkyStairs = {},
}
for index = 0, 8 do
	local angle = index * 0.85
	table.insert(Wonders.Islands.SkyStairs, { math.cos(angle) * 21, 11 + index * 10.5, math.sin(angle) * 21, index == 8 and 0.85 or 0.5 })
end
-- Rychlost, která hráče vynese do dané výšky.
function Wonders.Launch(height)
	return math.sqrt(2 * Wonders.Gravity * height)
end

local byZone, byId = {}, {}
for _, spot in ipairs(Wonders.List) do
	byZone[spot.Zone] = byZone[spot.Zone] or {}
	table.insert(byZone[spot.Zone], spot)
	byId[spot.Id] = spot
end

function Wonders.In(zone)
	return byZone[zone] or {}
end

function Wonders.Get(id)
	return byId[id]
end

-- Místo, na kterém bod leží, nebo nil. margin = o kolik dál od kraje se ještě počítá.
function Wonders.At(zone, x, z, margin)
	for _, spot in ipairs(byZone[zone] or {}) do
		if (spot.X - x) ^ 2 + (spot.Z - z) ^ 2 < (spot.Radius + (margin or 0)) ^ 2 then
			return spot
		end
	end
	return nil
end

return Wonders
