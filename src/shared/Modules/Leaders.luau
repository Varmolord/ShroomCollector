-- Žebříčky profesí a házení žabek: co se počítá, kdy končí týden a co dostanou nejlepší.
local Equipment = require(script.Parent:WaitForChild("Equipment"))
local Professions = require(script.Parent:WaitForChild("Professions"))
local Supplies = require(script.Parent:WaitForChild("Supplies"))

local Leaders = {}

-- Best = počítá se nejlepší výkon, ne součet.
Leaders.List = {}
for _, job in ipairs(Professions.List) do
	table.insert(Leaders.List, { Id = job.Id, Name = job.Name, Icon = job.Icon, Job = true, Unit = "points" })
end
table.insert(Leaders.List, { Id = "Skips", Name = "Stone skipping", Icon = "Pebble", Best = true, Unit = "skips" })
local byId = {}
for _, board in ipairs(Leaders.List) do
	byId[board.Id] = board
end
function Leaders.Get(id)
	return byId[id]
end

local WEEK, MONDAY = 7 * 24 * 3600, 4 * 24 * 3600 -- týden začíná v pondělí v 0:00 UTC
Leaders.Wait = 5 * 60 -- tak dlouho po konci týdne se čeká, než všechny servery zapíšou poslední body
Leaders.Rows = 50

function Leaders.Week(now)
	return math.floor((now - MONDAY) / WEEK)
end
function Leaders.Left(now)
	return (Leaders.Week(now) + 1) * WEEK + MONDAY - now
end
function Leaders.Clock(seconds)
	local days, hours = math.floor(seconds / 86400), math.floor(seconds % 86400 / 3600)
	return days > 0 and days .. " d " .. hours .. " h" or hours > 0 and hours .. " h " .. math.floor(seconds % 3600 / 60) .. " min" or math.max(1, math.ceil(seconds / 60)) .. " min"
end

-- Odměny podle umístění: kolik náhodných odměn a jak vzácná může být výbava.
Leaders.Prizes = {
	{ From = 1, To = 1, Count = 3, Rarity = 4, Text = "1st place" },
	{ From = 2, To = 3, Count = 2, Rarity = 3, Text = "2nd and 3rd" },
	{ From = 4, To = 10, Count = 1, Rarity = 2, Text = "4th to 10th" },
}
function Leaders.Prize(place)
	for _, prize in ipairs(Leaders.Prizes) do
		if place >= prize.From and place <= prize.To then
			return prize
		end
	end
	return nil
end

-- Co může padnout a jak často.
Leaders.Pool = { { "Gear", 30 }, { "Coins", 24 }, { "Egg", 12 }, { "Gem", 14 }, { "StarPowder", 10 }, { "Map", 10 } }

-- Vylosuje odměny: { { Kind = "Gear", Item } | { Kind = "Coins", Count } | { Kind = "Egg" } | { Kind = "Supply", Id, Count } }. V jedné výhře se druhy neopakují.
function Leaders.Roll(place, level, random)
	random = random or math.random
	local prize, list = Leaders.Prize(place), {}
	local pool = table.clone(Leaders.Pool)
	for _ = 1, prize and prize.Count or 0 do
		local sum = 0
		for _, entry in ipairs(pool) do
			sum += entry[2]
		end
		local target, index = random() * sum, #pool
		for at, entry in ipairs(pool) do
			target -= entry[2]
			if target <= 0 then
				index = at
				break
			end
		end
		local kind = table.remove(pool, index)[1]
		if kind == "Gear" then
			table.insert(list, { Kind = "Gear", Item = Equipment.Roll({ Level = level, Least = prize.Rarity, Luck = 2 }, random) })
		elseif kind == "Coins" then
			table.insert(list, { Kind = "Coins", Count = math.floor((150 + level * 60) * (0.8 + random() * 0.7) * prize.Count ^ 0.5 + 0.5) })
		elseif kind == "Egg" then
			table.insert(list, { Kind = "Egg" })
		else
			table.insert(list, { Kind = "Supply", Id = kind, Count = kind == "Gem" and 1 + math.floor(random() * 1.99) or 1 })
		end
	end
	return list
end

function Leaders.Name(reward)
	if reward.Kind == "Gear" then
		return Equipment.Name(reward.Item)
	elseif reward.Kind == "Coins" then
		return reward.Count .. " coins"
	elseif reward.Kind == "Egg" then
		return "a pet egg"
	end
	return (reward.Count > 1 and reward.Count .. "x " or "") .. Supplies.List[reward.Id].Name
end

function Leaders.Place(place)
	local tail = place % 100 > 10 and place % 100 < 14 and "th" or ({ "st", "nd", "rd" })[place % 10] or "th"
	return place .. tail
end

return Leaders
