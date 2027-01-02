-- Co všechno si hráč umí vyrobit a co mu k tomu chybí. Z toho kreslí záložku Crafting okno batohu (Ui/CraftTab).
local Camps = require(script.Parent:WaitForChild("Camps"))
local Cooking = require(script.Parent:WaitForChild("Cooking"))
local Equipment = require(script.Parent:WaitForChild("Equipment"))
local Items = require(script.Parent:WaitForChild("Items"))
local Materials = require(script.Parent:WaitForChild("Materials"))
local Recipes = require(script.Parent:WaitForChild("Recipes"))
local Supplies = require(script.Parent:WaitForChild("Supplies"))
local Tosses = require(script.Parent:WaitForChild("Tosses"))
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Crafts = {}

-- Place = kde se vyrábí: "World" přímo z batohu, jinak id místa na mapě. Go = kam dovede "Show me where".
Crafts.Groups = {
	{ Id = "World", Name = "Make anywhere" },
	{ Id = "Bought", Name = "Buy from Shelby or Nettie", Go = "Nettie" },
	{ Id = "Kitchen", Name = "At a cooking pot", Go = "Kitchen" },
	{ Id = "Bram", Name = "At Bram the blacksmith", Go = "Bram" },
}

local homes = {}
for _, zone in ipairs(WorldMap.Zones) do
	for _, entry in ipairs(zone.Mushrooms) do
		homes[entry.id] = homes[entry.id] or zone.Name
	end
end

local function haveItem(state, id)
	local entry = state.Inventory[id]
	return entry and entry.Count or 0
end

-- Seznam { Group, Id, Name, Text, Needs = { { Id, Supply, Name, Have, Need } }, Coins, Level, Make }. Make = kolikrát to jde vyrobit hned.
function Crafts.All(state)
	local list = {}
	local function add(info, items, supplies)
		info.Needs, info.Make = {}, math.huge
		local function need(id, supply, name, have, count)
			table.insert(info.Needs, { Id = id, Supply = supply, Name = name, Have = have, Need = count })
			info.Make = math.min(info.Make, math.floor(have / count))
		end
		for _, entry in ipairs(items or {}) do
			need(entry[1], nil, Items.Get(entry[1]).Name, haveItem(state, entry[1]), entry[2])
		end
		for _, entry in ipairs(supplies or {}) do
			need(entry[1], true, Supplies.List[entry[1]].Name, Supplies.Count(state, entry[1]), entry[2])
		end
		if info.Coins then
			info.Make = math.min(info.Make, math.floor(state.Coins / info.Coins))
		end
		if info.Level and state.Level < info.Level then
			info.Make = 0
		end
		table.insert(list, info)
	end
	for _, item in ipairs(Camps.List) do
		add({ Group = item.Supply and "Bought" or "World", Id = item.Id, Name = item.Name, Text = item.Text, Fire = item.Id ~= "Campfire" }, item.Needs, item.Supply and { { item.Supply, 1 } })
	end
	if (state.Recipes or {}).Slime then
		add({ Group = "World", Id = "SnailSlime", Name = "Snail slime", Text = "Makes " .. Tosses.Recipe.Gives .. " jars. Throw it at somebody, use it as bait or as glue", Hand = true }, Tosses.Recipe.Items)
	end
	for _, meal in ipairs(Cooking.List) do
		if meal.Known or (state.Recipes or {})[meal.Id] then
			add({ Group = "Kitchen", Id = meal.Id, Name = meal.Name, Text = meal.Status.Text .. ". Lasts " .. meal.Seconds .. " seconds", Level = meal.Level }, meal.Items)
		end
	end
	for _, recipe in ipairs(Recipes.List) do
		local base = Equipment.Bases[recipe.Base]
		add({ Group = "Bram", Id = recipe.Base, Name = base.Name:sub(1, 1):upper() .. base.Name:sub(2), Text = Equipment.KindNames[base.Kind] .. ". Its rarity and stats depend on how well you make it", Coins = recipe.Coins, Level = base.Level }, recipe.Items, recipe.Supplies)
	end
	return list
end

-- Čeho je málo, jednou větou do seznamu: "2 more pebble, 4 more nails".
function Crafts.Missing(info)
	local parts = {}
	for _, need in ipairs(info.Needs) do
		if need.Have < need.Need then
			table.insert(parts, need.Need - need.Have .. " more " .. need.Name:lower())
		end
	end
	return table.concat(parts, ", ")
end

-- Kde se věc dá sehnat.
function Crafts.Where(need)
	local id = need.Id
	if need.Supply then
		return need.Name .. ": " .. (id == "Jar" and "Nettie sells them" or "Shelby sells it")
	elseif Items.IsMushroom(id) then
		return need.Name .. ": grows in " .. (homes[id] or "caves")
	elseif Materials.List[id] and Materials.List[id].Pebble then
		return "Pebbles lie on the ground around rocks"
	elseif id == "Branch" then
		return "Branches lie under trees everywhere"
	elseif id == "Honey" then
		return "Honey: get it from a beehive, you need a honey jar"
	end
	local material = Materials.List[id]
	if material then
		local best, most = nil, 0
		for _, zone in ipairs(WorldMap.Zones) do
			local share = material.Zones and material.Zones[zone.Id] or 0
			if share > most then
				best, most = zone.Name, share
			end
		end
		local how = material.Job == "Mining" and "mine it" or material.Job == "Woodcutting" and "chop trees" or "pick it"
		return need.Name .. ": " .. how .. (best and " in " .. best or "")
	elseif Items.Get(id).Fish then
		return need.Name .. ": go fishing"
	end
	return need.Name .. ": shake trees and search bushes"
end

return Crafts
