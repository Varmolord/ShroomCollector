-- Tábořiště: co si hráč může ve světě postavit, kam to smí dát, co se dá přihodit do ohně a jak rychle se u něj odpočívá.
-- Pravidla jsou společná: klient podle nich barví náhled, server podle nich stavbu povolí.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Camps = {}

local rgb = Color3.fromRGB

Camps.Seconds = 30 * 60 -- jak dlouho oheň hoří
Camps.Reach = 26 -- na tuhle dálku se dá stavět
Camps.Apart = 48 -- tak daleko od sebe musí být dvě ohniště
Camps.Around = { 4.5, 13 } -- jak daleko od ohně smí stát doplňky
Camps.Calm = 20 -- blíž k ohni se nepřátelé neodváží
Camps.Warm = 16
Camps.Peace = 20 -- v tomhle okruhu se nebojuje a nekouzlí a nikdo nikoho nezraní
Camps.Most = 16 -- ohnišť na serveru
Camps.SeatRing = 5.4

-- Needs = věci z batohu, Supply = zásoba. Keep = zásoba se nespotřebuje, jen je do konce ohně obsazená. Snap = patří přímo na oheň.
Camps.List = {
	{ Id = "Campfire", Name = "Campfire", Text = "Burns for 30 minutes. Stand by it and health and energy come back much faster", Needs = { { "Branch", 4 }, { "Pebble", 4 } }, Space = 4 },
	{ Id = "Pot", Name = "Cooking pot", Text = "Hangs over your fire. Good for one meal", Supply = "Pot", Snap = true, Most = 1, Space = 0 },
	{ Id = "Mat", Name = "Sleeping bag", Text = "Sleep anywhere and get all health and energy back in a few seconds. But you can't get up right away, so watch your pockets!", Supply = "Mat", Keep = true, Anywhere = true, Space = 2.2 },
	{ Id = "Bench", Name = "Log bench", Text = "Two can sit down by the fire. Rest is twice as fast here", Needs = { { "OakLog", 1 } }, Most = 3, Space = 2.6 },
}
local byId = {}
for _, item in ipairs(Camps.List) do
	byId[item.Id] = item
end
function Camps.Get(id)
	return byId[id]
end

-- Přísady: věci z batohu, které se pokládají na zem do kruhu kolem ohně (Offer). Bonus dostane každý, kdo je u ohně, a chvíli mu zůstane i po odchodu.
-- Položená věc tam leží, dokud její bonus hoří.
-- Any = libovolná bylina, dohromady tolik kusů. Fuel = o kolik sekund déle oheň hoří. Aura = barva jisker.
Camps.Boosts = {
	{ Id = "FireFuel", Name = "More wood", Text = "The fire burns 10 minutes longer", Needs = { { "Branch", 5 } }, Fuel = 600, Color = rgb(150, 106, 66) },
	{ Id = "FireHerbs", Name = "Herbal smoke", Text = "Everyone around heals slowly", Any = "Herb", Count = 3, Icon = "Chamomile", Color = rgb(150, 220, 140), Status = { Name = "Herbal smoke", Text = "Healing", Heal = 2 } },
	{ Id = "FireResin", Name = "Crackling pine", Text = "Everyone gets energy back 40% faster", Needs = { { "PineLog", 1 } }, Color = rgb(255, 196, 96), Status = { Name = "Crackling pine", Text = "Energy returns 40% faster", Energy = 1.4 } },
	{ Id = "FireCoal", Name = "Hot coals", Text = "Everyone hits 10% harder", Needs = { { "Coal", 2 } }, Color = rgb(255, 96, 46), Status = { Name = "Hot coals", Text = "+10% damage", Power = 1.1 } },
	{ Id = "FireGlow", Name = "Glowing sparks", Text = "Mushrooms are worth 15% more for everyone", Needs = { { "GlowBlossom", 2 } }, Color = rgb(143, 240, 224), Status = { Name = "Glowing sparks", Text = "Mushrooms worth +15%", Value = 1.15 } },
	{ Id = "FireStar", Name = "Star powder", Text = "Everyone around gets 50% more XP from everything", Supply = "StarPowder", Color = rgb(190, 160, 255), Status = { Name = "Star powder", Text = "+50% XP from everything", AllXP = 1.5 } },
}
Camps.BoostSeconds = 15 * 60 -- jak dlouho přísada hoří
Camps.StaySeconds = 240 -- jak dlouho bonus zůstane po odchodu od ohně
Camps.BoostReach = 26
Camps.Offer = { 6, 10.5 } -- jak daleko od ohně přísady leží
local boosts = {}
for _, item in ipairs(Camps.Boosts) do
	boosts[item.Id] = item
	item.Boost, item.Space, item.Most = true, 0.9, item.Fuel and 3 or 1
end
function Camps.Boost(id)
	return boosts[id]
end

-- Stavba nebo přísada.
function Camps.Piece(id)
	return byId[id] or boosts[id]
end

-- Kterou přísadou je věc z batohu nebo zásoba (bylina platí jakákoli), a kolik kusů je potřeba.
function Camps.BoostOf(id, isHerb)
	for _, item in ipairs(Camps.Boosts) do
		if item.Supply == id then
			return item, 1
		elseif item.Needs and item.Needs[1][1] == id then
			return item, item.Needs[1][2]
		elseif item.Any and isHerb(id) then
			return item, item.Count
		end
	end
	return nil
end

-- Odpočinek: podíl z plného zdraví a energie za sekundu.
Camps.Stand, Camps.StandReach = { Health = 0.02, Energy = 0.04 }, 14 -- vestoje u ohně bez lavičky
Camps.WarmUp = 60 -- jak dlouho musí hráč u ohně být, než dostane bonusy od přísad
Camps.Rest = { Health = 0.04, Energy = 0.08, Calm = 6 } -- Calm = kolik sekund po boji se ještě neodpočívá
-- Spánek: Seconds = za jak dlouho je hráč úplně odpočatý (u ohně to trvá 25 s), Least = dřív se nezvedne,
-- Safe = první chvíli ho nikdo neokrade, StealAgain = potom má na tak dlouho klid, Hold = jak dlouho zloděj drží klávesu.
Camps.Sleep = { Seconds = 6, Least = 20, Safe = 3, StealAgain = 600, Hold = 3 }

-- Co okradený spáč ztratí: { { Id, Count } }. Malý kousek z několika hromádek, výbava, mince a zvláštní věci jsou v bezpečí.
Camps.StealShare, Camps.StealKinds, Camps.StealMost = 0.08, 3, 5
function Camps.Loot(inventory, allowed, random)
	random = random or math.random
	local ids = {}
	for id, entry in pairs(inventory) do
		if entry.Count > 0 and allowed(id) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	local result, total = {}, 0
	while #ids > 0 and #result < Camps.StealKinds and total < Camps.StealMost do
		local id = table.remove(ids, math.min(#ids, math.floor(random() * #ids) + 1))
		local count = math.min(math.max(1, math.floor(inventory[id].Count * Camps.StealShare)), Camps.StealMost - total)
		table.insert(result, { Id = id, Count = count })
		total += count
	end
	return result
end

local function flat(a, b)
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

-- Ohniště, ke kterému doplněk na daném místě patří. fires = { { Position, Pieces = { [druh] = { polohy } } } }
function Camps.FireNear(fires, at, reach)
	local best, bestDistance = nil, reach
	for _, fire in ipairs(fires) do
		local distance = flat(fire.Position, at)
		if distance <= bestDistance then
			best, bestDistance = fire, distance
		end
	end
	return best
end

-- Proč tam věc nejde postavit, nebo nil. from = kde stojí hráč, normal = sklon země. Druhá hodnota je oheň, ke kterému patří.
function Camps.Problem(id, at, normal, from, fires)
	local item = Camps.Piece(id)
	if not item then
		return "You can't build this"
	elseif from.Y > 600 then
		return "You can only build outside"
	elseif flat(at, from) > Camps.Reach then
		return "Too far away"
	end
	if item.Snap then
		local fire = Camps.FireNear(fires, at, 9)
		if not fire then
			return "It has to hang over a campfire"
		elseif #(fire.Pieces[id] or {}) >= item.Most then
			return "There is already one over this fire"
		end
		return nil, fire
	end
	if at.Y < WorldMap.WaterLevel + 1 then
		return "Not in the water"
	elseif normal.Y < 0.9 then
		return "The ground is too steep"
	elseif item.Anywhere then
		-- Spát se dá kdekoli, jen ne přímo v ohni.
		local fire = Camps.FireNear(fires, at, 4.5)
		return fire and "Too close to the fire" or nil
	elseif not WorldMap.IsClear(at.X, at.Z, item.Space) then
		return "Not on a road or near buildings"
	end
	if id == "Campfire" then
		if Camps.FireNear(fires, at, Camps.Apart) then
			return "Too close to another campfire"
		end
		return nil
	end
	local ring = item.Boost and Camps.Offer or Camps.Around
	local fire = Camps.FireNear(fires, at, ring[2])
	if not fire then
		return item.Boost and "Put it in the circle around a campfire" or "Put it next to a campfire"
	elseif flat(fire.Position, at) < (item.Boost and ring[1] or ring[1] + item.Space * 0.6) then
		return "Too close to the fire"
	elseif #(fire.Pieces[id] or {}) >= item.Most then
		return item.Boost and not item.Fuel and "This is already burning here" or "No more fit around this fire"
	end
	for kind, places in pairs(fire.Pieces) do
		for _, place in ipairs(Camps.Piece(kind).Snap and {} or places) do
			if flat(place, at) < item.Space + Camps.Piece(kind).Space then
				return "Something is already there"
			end
		end
	end
	return nil, fire
end

-- Stojí na místě strom, kámen nebo stavba? Tráva a kapradí nevadí.
function Camps.Blocked(id, at)
	local item = Camps.Piece(id)
	if item.Snap then
		return false
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { workspace.Terrain }
	for _, part in ipairs(workspace:GetPartBoundsInRadius(at + Vector3.new(0, item.Space * 0.8, 0), item.Space, params)) do
		if part.CanCollide and part.Transparency < 1 and not part:FindFirstAncestorWhichIsA("Model"):FindFirstChildOfClass("Humanoid") then
			return true
		end
	end
	return false
end

-- Je místo v klidném okruhu kolem některého ohně?
function Camps.Peaceful(fires, at)
	for _, fire in ipairs(fires) do
		if flat(fire.Position, at) <= Camps.Peace and math.abs(fire.Position.Y - at.Y) < 30 then
			return true
		end
	end
	return false
end

-- Má hráč z čeho stavět nebo co přihodit? data = data hráče nebo přehled u klienta. used = kolik spacáků už má rozložených.
function Camps.Has(item, data, isHerb, used)
	if item.Supply then
		return (data.Supplies and data.Supplies[item.Supply] or 0) - (used or 0) > 0
	end
	if item.Any then
		local count = 0
		for id, entry in pairs(data.Inventory) do
			count += isHerb(id) and entry.Count or 0
		end
		return count >= item.Count
	end
	for _, need in ipairs(item.Needs) do
		if not data.Inventory[need[1]] or data.Inventory[need[1]].Count < need[2] then
			return false
		end
	end
	return true
end

return Camps
