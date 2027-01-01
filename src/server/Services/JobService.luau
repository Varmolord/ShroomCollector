-- Zkušenosti v profesích a recepty, které hráč našel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Cooking = require(Modules:WaitForChild("Cooking"))
local Professions = require(Modules:WaitForChild("Professions"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local JobService = {}

function JobService.Add(player, id, amount)
	local data = PlayerData.Get(player)
	if not data or not Professions.Get(id) then
		return
	end
	local before = Professions.Level(data, id)
	data.Jobs[id] = (data.Jobs[id] or 0) + math.max(0, math.floor(amount + 0.5))
	if JobService.Gained then
		JobService.Gained(player, id, math.max(0, math.floor(amount + 0.5))) -- žebříčky (LeaderService)
	end
	local after = Professions.Level(data, id)
	if after > before then
		Economy.Popup(player, Professions.Get(id).Name .. " level " .. after .. "!", "good")
		Economy.AddXP(player, 20 + after * 12)
		Remotes.Effect:FireClient(player, "JobLevel", { Job = id, Level = after })
	end
	Economy.MarkDirty(player)
end

function JobService.Knows(data, mealId)
	return Cooking.Get(mealId) ~= nil and (Cooking.Get(mealId).Known == true or data.Recipes[mealId] == true)
end

-- Naučí hráče recept, který ještě nezná. zone = jen recepty z daného kraje. Vrací jméno jídla, nebo nil.
function JobService.Learn(player, zone, random)
	local data = PlayerData.Get(player)
	local options = {}
	for _, meal in ipairs(data and Cooking.List or {}) do
		if not JobService.Knows(data, meal.Id) and (not zone or meal.Zone == zone) then
			table.insert(options, meal)
		end
	end
	if #options == 0 then
		return nil
	end
	-- Mimo svůj kraj hráč najde nejdřív ty lehčí.
	local meal = options[zone and math.min(#options, math.floor((random or math.random)() * #options) + 1) or 1]
	data.Recipes[meal.Id] = true
	Economy.Popup(player, "New recipe: " .. meal.Name .. "! Try it at the village cauldron", "good")
	Economy.MarkDirty(player)
	return meal.Name
end

return JobService
