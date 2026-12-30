-- Co musí hráč udělat, aby houbu získal. Každý druh se brání po svém. Pravidla počítá server (ChallengeHandler),
-- klient podle stejných funkcí ukazuje, kdy je správná chvíle.
-- Tap    = rychle klikat, než houba zase zaleze (Count klepnutí)
-- Timing = klepnout, jen když je otevřená (Open a Shut sekund, Count zásahů)
-- Still  = stát v kruhu bez hnutí (Seconds, Radius)
-- Circle = zůstat v kruhu, víc hráčů to zrychlí (GatherSeconds, GatherRadius, MaxPlayers)
-- Hop    = uskakuje, hráč ji musí dohonit a chytit (Count chycení)
-- Shards = po klepnutí se rozletí úlomky, posbírat je včas (Count, Seconds, Item)
-- Gaze   = otáčí se a kouká, sebrat jde jen za jejími zády (Turn sekund na otočku)
-- Hurt = zranění při chybě. Špatný efekt houby (jed, chlad, bahno) je trest, dobrý je odměna.
local Challenges = {}

Challenges.List = {
	Button = { Kind = "Tap", Count = 2, Hint = "Click to pull it out" },
	Red = { Kind = "Tap", Count = 4, Hint = "Click fast to pull it out" },
	Honey = { Kind = "Tap", Count = 6, Hint = "Sticky! Keep pulling" },
	Moss = { Kind = "Tap", Count = 5, Hint = "Peel it off the ground" },
	Morel = { Kind = "Still", Seconds = 3, Radius = 7, Hint = "Shy. Stand close and don't move" },
	Golden = { Kind = "Shards", Count = 6, Seconds = 14, Item = "Coin", Hint = "Click, then grab all the coins" },

	Iced = { Kind = "Tap", Count = 9, Hint = "Smash the ice before it freezes again" },
	Snowcap = { Kind = "Hop", Count = 2, Hint = "It dives into the snow. Catch it" },
	Igloo = { Kind = "Tap", Count = 14, Hint = "Break the walls down" },
	Frostbell = { Kind = "Still", Seconds = 5, Radius = 8, Hint = "Don't ring it. Stand still" },

	Sun = { Kind = "Circle", GatherSeconds = 9, GatherRadius = 9, MaxPlayers = 3, Hint = "Sunbathe in its ring" },
	Cactus = { Kind = "Timing", Open = 1.3, Shut = 1.9, Count = 1, Hurt = 9, Hint = "Click when the spikes are down" },
	Dune = { Kind = "Hop", Count = 3, Hint = "It burrows through the sand. Catch it" },
	Fossil = { Kind = "Tap", Count = 16, Hint = "Dig it out" },

	Coral = { Kind = "Tap", Count = 10, Hint = "Snap it off the reef" },
	Shell = { Kind = "Timing", Open = 1, Shut = 2.2, Count = 1, Hurt = 8, Hint = "Click when the shell is open" },
	Coconut = { Kind = "Tap", Count = 15, Hint = "Crack the coconut" },
	Jelly = { Kind = "Timing", Open = 1, Shut = 1.4, Count = 2, Hurt = 10, Hint = "Click between the shocks" },
	Pearl = { Kind = "Shards", Count = 5, Seconds = 11, Item = "Ball", Color = Color3.fromRGB(255, 246, 251), Hint = "Click, then catch the pearls" },

	Crystal = { Kind = "Shards", Count = 4, Seconds = 9, Item = "Ball", Color = Color3.fromRGB(150, 236, 246), Hint = "Click, then gather the shards" },
	Candy = { Kind = "Hop", Count = 4, Hint = "Full of sugar! Catch it" },
	Lantern = { Kind = "Still", Seconds = 7, Radius = 9, Hint = "Only opens for the calm. Don't move" },
	Rainbow = { Kind = "Circle", GatherSeconds = 60, GatherRadius = 18, MaxPlayers = 5, Hint = "Hold the ring until it opens" },

	Bog = { Kind = "Tap", Count = 18, Hint = "Pull it out of the mud" },
	Toxic = { Kind = "Timing", Open = 1.1, Shut = 2, Count = 2, Hint = "Click between the gas clouds" },
	Eyeball = { Kind = "Gaze", Turn = 6, Reach = 26, Hurt = 6, Fail = true, Hint = "Sneak up from behind" },

	Blossom = { Kind = "Still", Seconds = 5, Radius = 8, Hint = "Wait for it to bloom. Don't move" },
	Heart = { Kind = "Circle", GatherSeconds = 16, GatherRadius = 9, MaxPlayers = 4, Hint = "Stay with it. Friends make it faster" },
	Butterfly = { Kind = "Hop", Count = 5, Hint = "It flutters away. Catch it" },

	Squire = { Kind = "Timing", Open = 0.9, Shut = 1.3, Count = 3, Hurt = 12, Hint = "Strike when the shield is down" },
	Tower = { Kind = "Tap", Count = 24, Hint = "Storm the walls" },
	Jewel = { Kind = "Shards", Count = 7, Seconds = 14, Item = "Ball", Color = Color3.fromRGB(255, 120, 180), Hint = "Click, then collect the crown jewels" },

	Ash = { Kind = "Tap", Count = 20, Hint = "Shake the ash off" },
	Lava = { Kind = "Timing", Open = 0.9, Shut = 1.8, Count = 2, Hurt = 6, Hint = "Click while it cools down" },
	Obsidian = { Kind = "Tap", Count = 28, Hint = "Shatter the glass" },
	Phoenix = { Kind = "Shards", Count = 8, Seconds = 15, Item = "MiniFlame", Hint = "Click, then catch the flames" },

	Void = { Kind = "Still", Seconds = 8, Radius = 9, Hint = "Resist the pull. Don't move" },
	Star = { Kind = "Shards", Count = 8, Seconds = 13, Item = "MiniStar", Hint = "Click, then catch the falling stars" },
	Moon = { Kind = "Hop", Count = 6, Hint = "It bounces like on the moon. Catch it" },
	Planet = { Kind = "Gaze", Turn = 4.5, Reach = 24, Hurt = 10, Hint = "Dodge its beam and reach it" },
}

Challenges.TapPause = 0.9 -- po jaké pauze začne houba zalézat zpátky
Challenges.TapSink = 4 -- kolik klepnutí za sekundu se přitom ztratí
Challenges.HopPause = 9 -- když ji hráč tak dlouho nechytí, uklidní se a začíná se znovu
Challenges.Grace = 0.22 -- zpoždění sítě se hráči odpouští
Challenges.ViewCone = math.rad(62) -- polovina úhlu, který vidí Gaze
Challenges.ShardReach = 4.5
Challenges.MoveLimit = 2.5 -- rychlost, od které se hráč počítá jako v pohybu

-- Je houba v čase t (od svého vyrůstání) otevřená? Vrací i kolik sekund to ještě potrvá.
function Challenges.IsOpen(challenge, t)
	local cycle = challenge.Open + challenge.Shut
	local phase = t % cycle
	if phase < challenge.Shut then
		return false, challenge.Shut - phase
	end
	return true, cycle - phase
end

-- Rozhodnutí o klepnutí s ohledem na zpoždění: platí, když byla otevřená teď nebo před chviličkou.
function Challenges.Hits(challenge, t)
	return Challenges.IsOpen(challenge, t) or Challenges.IsOpen(challenge, math.max(0, t - Challenges.Grace))
end

-- Kam se houba v čase t dívá (úhel kolem svislé osy). Občas se zastaví, aby byl pohyb čitelný.
function Challenges.LookAngle(challenge, t)
	local share = t / challenge.Turn
	return (share + math.sin(share * math.pi * 4) * 0.05) * math.pi * 2
end

-- Vidí houba na místo posunuté o x, z?
function Challenges.Sees(challenge, t, x, z)
	if x * x + z * z > challenge.Reach ^ 2 then
		return false
	end
	local difference = (math.atan2(x, z) - Challenges.LookAngle(challenge, t) + math.pi) % (math.pi * 2) - math.pi
	return math.abs(difference) < Challenges.ViewCone
end

-- Kolik klepnutí zbude po dt sekundách, když od posledního uběhlo idle sekund.
function Challenges.Sink(count, idle, dt)
	return idle > Challenges.TapPause and math.max(0, count - Challenges.TapSink * dt) or count
end

-- Stav pro nápis nad houbou: text a barva ("Good", "Bad", "Info").
function Challenges.Describe(challenge, t, progress, active)
	if challenge.Kind == "Timing" then
		local open = Challenges.IsOpen(challenge, t)
		return open and "Now!" or "Wait...", open and "Good" or "Bad"
	elseif challenge.Kind == "Shards" and active then
		return "Hurry! " .. math.max(0, math.ceil(active - t)) .. " s", "Bad"
	end
	return challenge.Hint, progress > 0 and "Good" or "Info"
end

return Challenges
