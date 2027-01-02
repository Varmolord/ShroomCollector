-- Místa a postavy na mapě: kde stojí, čím se zabývají a jak blízko se k nim musí přijít, aby se na mapě objevily.
local Canopy = require(script.Parent:WaitForChild("Canopy"))
local Caves = require(script.Parent:WaitForChild("Caves"))
local QuestGivers = require(script.Parent:WaitForChild("QuestGivers"))
local Traders = require(script.Parent:WaitForChild("Traders"))
local Wonders = require(script.Parent:WaitForChild("Wonders"))
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Landmarks = {}

Landmarks.SeeDistance = 42
Landmarks.Order = {}
local byId = {}

local function add(info)
	byId[info.Id] = info
	table.insert(Landmarks.Order, info)
end

local function door(model)
	for _, building in ipairs(WorldMap.Buildings) do
		if building.Model == model then
			local yaw = math.rad(building.Yaw)
			return building.X + math.sin(yaw) * 9, building.Z + math.cos(yaw) * 9
		end
	end
end

local stand = WorldMap.Stands[1]
add({ Id = "Porcini", Name = "Mr. Porcini", Role = "Mushroom merchant", Text = "Buys every mushroom, pays full price for the ones from the forest.", Icon = "Merchant", Set = "Gold", Zone = "Forest", X = stand.X, Z = stand.Z })
-- Moving = jeho polohu hlásí značka "Trader" ve světě, X a Z platí jen do té doby.
add({ Id = "Shelby", Name = "Shelby", Role = "Fruit and nut trader", Text = "Buys fruit, berries and nuts. He wanders from place to place, so the map always shows where he is now.", Icon = "Trader", Set = "Teal", Moving = true, X = 0, Z = 30 })
add({ Id = "Nettie", Name = "Nettie", Role = "Leatherworker", Text = "Sells clothes and gear against cold, heat, fog and bees.", Icon = "FolkNettie", Set = "Red", Zone = "Forest", X = WorldMap.Nettie.X, Z = WorldMap.Nettie.Z })
add({ Id = "Finn", Name = "Finn", Role = "Fisherman", Text = "Sells fishing rods and buys every fish you catch.", Icon = "FolkFinn", Set = "Blue", Zone = "Forest", X = WorldMap.Finn.X, Z = WorldMap.Finn.Z })
do
	local x, z = WorldMap.Keepers.Mabel.X, WorldMap.Keepers.Mabel.Z
	add({ Id = "Mabel", Name = "Mabel", Role = "Upgrades and luck", Text = "Sells upgrades: a bigger bag, stronger clicks, speed and luck.", Icon = "FolkMabel", Set = "Purple", Zone = "Forest", X = x, Z = z })
	x, z = WorldMap.Keepers.Bram.X, WorldMap.Keepers.Bram.Z
	add({ Id = "Bram", Name = "Bram", Role = "Blacksmith", Text = "Crafts gear from what you find, glues three pieces into a better one and grinds old gear into magic dust.", Icon = "FolkBram", Set = "Crimson", Zone = "Forest", X = x, Z = z })
end
do
	local x, z = door("Market")
	add({ Id = "Market", Name = "Market", Role = "Trade with players", Text = "Put your things on a stall and buy from other players. Nobody asks where they came from.", Icon = "Stall", Set = "Gold", Zone = "Forest", X = x, Z = z })
end
add({ Id = "Barkley", Name = "Barkley", Role = "Quests", Text = "The old stump always has work for you. His quests pay well.", Icon = "QuestMaster", Set = "Blue", Zone = "Forest", X = WorldMap.QuestCamp.X, Z = WorldMap.QuestCamp.Z })
for index = 2, #WorldMap.Stands do
	local spot = WorldMap.Stands[index]
	local info = Traders.List[spot.Zone]
	add({ Id = "Trader" .. spot.Zone, Name = info.Name, Role = "Mushroom trader", Text = "Pays full price for mushrooms from " .. Traders.ZoneName(spot.Zone) .. ".", Icon = "Trader" .. spot.Zone, Set = info.Set, Zone = spot.Zone, X = spot.X, Z = spot.Z })
end
for _, zone in ipairs(WorldMap.Zones) do
	local spot = WorldMap.Givers[zone.Id]
	if spot and zone.Id ~= "Forest" then
		local info = QuestGivers.Get(zone.Id)
		add({ Id = "Giver" .. zone.Id, Name = info.Name, Role = "Quests", Text = "Has quests for everyone who visits " .. zone.Name .. ".", Icon = info.Model, Set = info.Set, Zone = zone.Id, X = spot.X, Z = spot.Z })
	end
end

for _, house in ipairs(WorldMap.Houses) do
	if house.Model == "Tavern" then
		add({ Id = "Tavern", Name = "The Sleepy Snail", Role = "Tavern", Text = "Barnaby the bear serves drinks here from late morning until night. Then he goes to sleep upstairs, so walk softly.", Icon = "FolkBarnaby", Set = "Teal", Zone = "Forest", X = house.X, Z = house.Z })
	end
end
add({ Id = "Farm", Name = "Digby's farm", Role = "Fresh vegetables", Text = "Digby the mole plants corn, carrots and pumpkins all day long.", Icon = "FolkDigby", Set = "Gold", Zone = "Forest", X = WorldMap.Farm.X, Z = WorldMap.Farm.Z, See = 70 })

add({ Id = "Cottage", Name = "Lonely cottage", Role = "Locked door", Text = "A pretty little house with a golden snail on the roof. Nobody answers and the keyhole is tiny.", Icon = "Trader", Set = "Teal", Zone = "Forest", X = WorldMap.Cottage.X, Z = WorldMap.Cottage.Z, See = 48 })

add({ Id = "Canopy", Name = "Canopy village", Role = "Houses in the trees", Text = "Climb the winding stairs or take the lift and walk between the treetops on rope bridges. Birds are your neighbours here.", Icon = "FernBig", Set = "Green", Zone = "Forest", X = Canopy.Village.X, Z = Canopy.Village.Z, See = 80 })

add({ Id = "Velvet", Name = "Velvet", Role = "Enchanter", Text = "A moth who loves shiny things. She improves the stats of your gear for coins and magic dust.", Icon = "FolkVelvet", Set = "Purple", Zone = "Forest", X = WorldMap.Velvet.X, Z = WorldMap.Velvet.Z })
add({ Id = "Kitchen", Name = "Village cauldron", Role = "Cooking", Text = "Cook soups and potions here. They heal you and make you stronger in a fight.", Icon = "MushCauldron", Set = "Gold", Zone = "Forest", X = WorldMap.Kitchen.X, Z = WorldMap.Kitchen.Z })
for _, id in ipairs(Caves.Order) do
	local cave, spot = Caves.List[id], WorldMap.Caves[id]
	add({ Id = id, Name = cave.Name, Role = "Cave, level " .. cave.Level, Text = cave.Text, Icon = cave.Icon, Set = cave.Set, Zone = cave.Zone, X = spot.X, Z = spot.Z, See = 52 })
end

for _, spot in ipairs(Wonders.List) do
	local info = Wonders.Kinds[spot.Kind]
	if info.Icon then
		add({ Id = spot.Id, Name = info.Name, Role = info.Role, Text = info.Text, Icon = info.Icon, Set = info.Set, Zone = spot.Zone, X = spot.X, Z = spot.Z, See = spot.Radius + 34 })
	end
end

function Landmarks.Get(id)
	return byId[id]
end

-- Co hráč z daného místa vidí poprvé. seen = už objevené, moving = [id] = poloha pohyblivých postav.
function Landmarks.Discover(seen, x, z, level, moving)
	local found = {}
	local zone = WorldMap.ZoneAt(x, z)
	if not seen[zone.Id] and level >= zone.Level then
		table.insert(found, zone.Id)
	end
	for _, info in ipairs(Landmarks.Order) do
		if not seen[info.Id] then
			local px, pz = info.X, info.Z
			if info.Moving then
				local body = moving and moving[info.Id]
				px, pz = body and body.X or math.huge, body and body.Z or math.huge
			end
			if (px - x) ^ 2 + (pz - z) ^ 2 < (info.See or Landmarks.SeeDistance) ^ 2 then
				table.insert(found, info.Id)
			end
		end
	end
	return found
end

return Landmarks
