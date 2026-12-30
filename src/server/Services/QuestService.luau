-- Rozhovor se zadavatelem úkolů, počítání postupu a odměny.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Items"))
local QuestGivers = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("QuestGivers"))
local Quests = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Quests"))
local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local QuestService = {}

local TALK_DISTANCE = 45

local offers = setmetatable({}, { __mode = "k" })

local function countDex(data)
	local count = 0
	for id in pairs(data.Dex) do
		if Items.IsMushroom(id) then
			count += 1
		end
	end
	return count
end

local function isNear(player, giverId)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local camp = WorldMap.Givers[giverId]
	return Vector3.new(root.Position.X - camp.X, 0, root.Position.Z - camp.Z).Magnitude <= TALK_DISTANCE
end

-- talking = s kým hráč mluví, úkol může mít od někoho jiného.
local function send(player, mode, quest, ready, talking)
	Remotes.Quest:FireClient(player, {
		Giver = quest.Giver or "Forest",
		Talking = talking or quest.Giver or "Forest",
		Mode = mode,
		Text = quest.Text,
		Task = Quests.Describe(quest),
		Kind = quest.Kind,
		Target = quest.Target,
		Progress = quest.Progress,
		Goal = quest.Goal,
		Coins = quest.Coins,
		XP = quest.XP,
		Ready = ready, -- kolik kusů u sebe hráč má k odevzdání
	})
end

function QuestService.Talk(player, giverId)
	giverId = giverId or "Forest"
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local active = data.Quests.Active
	if active then
		active.Progress = Quests.Progress(active, data.Inventory)
		if (active.Giver or "Forest") ~= giverId then
			send(player, "busy", active, 0, giverId)
			return
		end
		send(player, active.Progress >= active.Goal and "claim" or "progress", active, Quests.Reserved(active, data.Inventory))
		return
	end
	-- Nabídka zůstává stejná, dokud ji hráč nepřijme, aby si nešlo úkol vybírat opakovaným mluvením.
	offers[player] = offers[player] or {}
	local offer = offers[player][giverId]
	if not offer or not offer.Story then
		local nextQuest
		if giverId == "Forest" then
			nextQuest = Quests.Next(data.Quests.Story, data.Level, math.random)
		else
			nextQuest = Quests.NextAt(giverId, data.Quests.Zones[giverId] or 0, data.Level, math.random)
		end
		if not offer or nextQuest.Story then
			offer = nextQuest
		end
	end
	offers[player][giverId] = offer
	send(player, "offer", offer)
end

-- Hráč se vzdá rozdělaného úkolu, aby mohl vzít jiný. Co už odevzdal, propadne.
function QuestService.Drop(player)
	local data = PlayerData.Get(player)
	local active = data and data.Quests.Active
	if not active then
		return false
	end
	data.Quests.Active = nil
	Economy.MarkDirty(player)
	Economy.Popup(player, Quests.GiverOf(active).Name .. "'s quest dropped. You can take it again later", "info")
	return true
end

-- Hráč potvrdil dialog: přijme nabídku, nebo si vyzvedne odměnu.
function QuestService.Respond(player, giverId)
	giverId = type(giverId) == "string" and WorldMap.Givers[giverId] and giverId or "Forest"
	local data = PlayerData.Get(player)
	if not data or not isNear(player, giverId) then
		return false
	end
	if data.Quests.Active and (data.Quests.Active.Giver or "Forest") ~= giverId then
		return false
	end
	local name = QuestGivers.Get(giverId).Name
	local active = data.Quests.Active
	if active then
		-- Věci k úkolu si Barkley opravdu vezme. Když jich je málo, počká na zbytek.
		active.Progress = Quests.Progress(active, data.Inventory)
		local delivered = Economy.Deliver(player)
		if active.Progress < active.Goal then
			if delivered > 0 then
				Economy.Popup(player, name .. " took " .. delivered .. ". " .. (active.Goal - active.Progress) .. " more to go", "good")
			end
			return delivered > 0
		end
		data.Quests.Active = nil
		if active.Story then
			if giverId == "Forest" then
				data.Quests.Story = active.Story + 1
			else
				data.Quests.Zones[giverId] = active.Story
			end
		end
		Economy.AddCoins(player, active.Coins)
		Economy.AddXP(player, active.XP)
		Economy.Popup(player, "Quest reward: " .. active.Coins .. " coins and " .. active.XP .. " XP", "good")
		Economy.Emit(player, "Quest", giverId, 1)
		QuestService.Talk(player, giverId)
		return true
	end
	local offer = offers[player] and offers[player][giverId]
	if not offer then
		return false
	end
	offers[player][giverId] = nil
	if offer.Kind == "Discover" then
		offer.Progress = math.min(offer.Goal, countDex(data))
	end
	offer.Progress = Quests.Progress(offer, data.Inventory)
	data.Quests.Active = offer
	Economy.MarkDirty(player)
	Economy.Popup(player, "New quest: " .. Quests.Describe(offer), "good")
	return true
end

function QuestService.OnEvent(player, kind, target, amount)
	local data = PlayerData.Get(player)
	local quest = data and data.Quests.Active
	if not quest or quest.Kind ~= kind or quest.Target ~= target then
		return
	end
	if kind == "Collect" then
		quest.Progress = Quests.Progress(quest, data.Inventory)
	elseif quest.Progress < quest.Goal then
		quest.Progress = math.min(quest.Goal, quest.Progress + amount)
	end
	Economy.MarkDirty(player)
	-- Hláška přijde jen jednou, i když hráč sbírá dál.
	if quest.Progress >= quest.Goal and not quest.Announced then
		quest.Announced = true
		Economy.Popup(player, "Quest complete! Return to " .. Quests.GiverOf(quest).Name .. " for your reward", "good")
	end
end

function QuestService.Start()
	Economy.OnEvent(QuestService.OnEvent)
	for _, prompt in ipairs(CollectionService:GetTagged("QuestPrompt")) do
		prompt.Triggered:Connect(function(player)
			QuestService.Talk(player, prompt:GetAttribute("Giver"))
		end)
	end
end

return QuestService
