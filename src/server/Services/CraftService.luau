-- Ruční výroba na serveru: na začátku vezme suroviny, na konci podle známek za jednotlivé kroky vydá výsledek.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Cooking = require(Modules:WaitForChild("Cooking"))
local Crafting = require(Modules:WaitForChild("Crafting"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Items = require(Modules:WaitForChild("Items"))
local Professions = require(Modules:WaitForChild("Professions"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local JobService = require(script.Parent:WaitForChild("JobService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local CraftService = {}

local TALK_DISTANCE = 40

local sessions = setmetatable({}, { __mode = "k" }) -- [hráč] = { Place, Id, At }

CraftService.Pots = nil -- kotlíky u ohnišť (nastaví CampService): FindPot, TakePot a UsePot

local function inVillage(player)
	local root, spot = player.Character and player.Character:FindFirstChild("HumanoidRootPart"), WorldMap.Kitchen
	return root ~= nil and (root.Position.X - spot.X) ^ 2 + (root.Position.Z - spot.Z) ^ 2 < TALK_DISTANCE ^ 2
end

-- Vařit jde u velkého kotle ve vesnici (Cook), nebo u kotlíku nad ohněm v tábořišti (Camp).
local function nearPot(player, place)
	if place == "Camp" then
		return CraftService.Pots ~= nil and CraftService.Pots.FindPot(player) ~= nil
	end
	return inVillage(player)
end

local function takeFood(player, id, place)
	local data, meal = PlayerData.Get(player), Cooking.Get(id)
	if not data or not nearPot(player, place) then
		return false
	elseif not JobService.Knows(data, id) then
		Economy.Popup(player, "You don't know this recipe yet", "warn")
		return false
	elseif data.Level < meal.Level then
		Economy.Popup(player, "You can cook this from level " .. meal.Level, "warn")
		return false
	end
	for _, need in ipairs(meal.Items) do
		local entry = data.Inventory[need[1]]
		if not entry or entry.Count < need[2] then
			Economy.Popup(player, "You need more of this: " .. Items.Get(need[1]).Name, "warn")
			return false
		end
	end
	for _, need in ipairs(meal.Items) do
		Economy.Take(player, need[1], need[2])
	end
	return true
end

-- Hráč hodil první surovinu. Od téhle chvíle jsou pryč, i kdyby odešel.
function CraftService.Begin(player, info)
	if type(info) ~= "table" or type(info.Id) ~= "string" or not Crafting.Plan(info.Place, info.Id) then
		return false
	end
	local taken
	if info.Place ~= "Forge" then
		taken = takeFood(player, info.Id, info.Place)
	else
		taken = EquipmentService.TakeParts(player, info.Id)
	end
	if not taken then
		return false
	end
	local pot = info.Place == "Camp" and CraftService.Pots.FindPot(player) or nil
	if pot then
		CraftService.Pots.TakePot(player, pot) -- vydrží jen jedno vaření
	end
	sessions[player] = { Place = info.Place, Id = info.Id, At = os.clock(), Pot = pot }
	Economy.MarkDirty(player)
	return true
end

-- marks = známky za kroky. Vrací, jak se to povedlo: { Tier, Score, Id, Count }.
function CraftService.Finish(player, marks, random)
	local session = sessions[player]
	if not session or type(marks) ~= "table" then
		return false
	end
	local plan = Crafting.Plan(session.Place, session.Id)
	for index = 1, #plan do
		if type(marks[index]) ~= "number" or marks[index] ~= marks[index] then
			return false
		end
	end
	sessions[player] = nil
	if session.Pot then
		CraftService.Pots.UsePot(session.Pot)
	end
	local score = Crafting.Score(plan, marks)
	if os.clock() - session.At < Crafting.LeastSeconds(plan) then
		score = 0 -- rychleji to rukama nejde
	end
	local tier = Crafting.Tier(score)
	local result = { Tier = tier, Score = score }
	if session.Place ~= "Forge" then
		local meal, data = Cooking.Get(session.Id), PlayerData.Get(player)
		local job = meal.Job or "Cooking"
		result.Id, result.Count = Cooking.Result(meal, tier, session.Place == "Camp")
		if (random or math.random)() < Professions.Bonus(data, job) then
			result.Count += 1 -- zkušený kuchař z toho dostane porci navíc
		end
		data.Dex[result.Id] = true
		JobService.Add(player, job, (16 + meal.Level * 7) * (0.5 + tier * 0.25))
		Economy.Put(player, result.Id, result.Count, Items.Get(result.Id).MinValue * result.Count, true)
		Economy.AddXP(player, 12 + 6 * meal.Level * tier)
	else
		JobService.Add(player, "Smithing", (22 + Equipment.Bases[session.Id].Level * 9) * (0.5 + tier * 0.25))
		EquipmentService.Make(player, session.Id, tier, random)
	end
	Economy.MarkDirty(player)
	return result
end

function CraftService.Cancel(player)
	if sessions[player] and sessions[player].Pot then
		CraftService.Pots.UsePot(sessions[player].Pot)
	end
	sessions[player] = nil
	return true
end

function CraftService.Start()
	for _, prompt in ipairs(CollectionService:GetTagged("CookPrompt")) do
		prompt.Triggered:Connect(function(player)
			Remotes.Effect:FireClient(player, "OpenKitchen")
		end)
	end
end

return CraftService
