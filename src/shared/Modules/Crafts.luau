-- Co všechno si hráč umí vyrobit a co mu k tomu chybí. Z toho kreslí záložku Crafting okno batohu (Ui/CraftTab).
local Camps = require(script.Parent:WaitForChild("Camps"))
local Cooking = require(script.Parent:WaitForChild("Cooking"))
local Homes = require(script.Parent:WaitForChild("Homes"))
local Items = require(script.Parent:WaitForChild("Items"))
local Recipes = require(script.Parent:WaitForChild("Recipes"))
local Supplies = require(script.Parent:WaitForChild("Supplies"))
local Tosses = require(script.Parent:WaitForChild("Tosses"))

local Crafts = {}

-- Place = kde se vyrábí: "World" přímo z batohu, jinak id místa na mapě. Go = kam dovede "Show me where".
Crafts.Groups = {
	{ Id = "World", Name = "Make anywhere" },
	{ Id = "Bought", Name = "Camping gear" },
	{ Id = "Kitchen", Name = "At a cooking pot", Go = "Kitchen" },
	{ Id = "Nettie", Name = "At Nettie's workbench", Go = "Nettie" },
	{ Id = "Bram", Name = "At Bram the blacksmith", Go = "Bram" },
}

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
		add({ Group = "World", Id = "SnailSlime", Name = Supplies.List.Slime.Name, Text = Supplies.List.Slime.Text, Hand = true }, Tosses.Recipe.Items)
	end
	add({ Group = "World", Id = "Lockpick", Name = Supplies.List.Lockpick.Name, Text = Supplies.List.Lockpick.Text, Hand = true }, Homes.Recipe.Items, Homes.Recipe.Supplies)
	for _, meal in ipairs(Cooking.List) do
		if meal.Known or (state.Recipes or {})[meal.Id] then
			add({ Group = "Kitchen", Id = meal.Id, Name = meal.Name, Text = meal.Text, Level = meal.Level }, meal.Items)
		end
	end
	for _, who in ipairs({ "Nettie", "Bram" }) do
		for _, recipe in ipairs(Recipes.At(who)) do
			local base = Recipes.Info(recipe.Base)
			add({ Group = who, Id = recipe.Base, Name = base.Name:sub(1, 1):upper() .. base.Name:sub(2), Text = base.Text, Coins = recipe.Coins, Level = base.Level }, recipe.Items, recipe.Supplies)
		end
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

return Crafts
