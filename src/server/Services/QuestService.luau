-- Rozhovor se zadavatelem úkolů, počítání postupu a odměny.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
	for _ in pairs(data.Dex) do
		count += 1
	end
	return count
end

local function isNearCamp(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local camp = WorldMap.QuestCamp
	return Vector3.new(root.Position.X - camp.X, 0, root.Position.Z - camp.Z).Magnitude <= TALK_DISTANCE
end

local function send(player, mode, quest)
	Remotes.Quest:FireClient(player, {
		Mode = mode,
		Text = quest.Text,
		Task = Quests.Describe(quest),
		Kind = quest.Kind,
		Target = quest.Target,
		Progress = quest.Progress,
		Goal = quest.Goal,
		Coins = quest.Coins,
		XP = quest.XP,
	})
end

function QuestService.Talk(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local active = data.Quests.Active
	if active then
		send(player, active.Progress >= active.Goal and "claim" or "progress", active)
		return
	end
	-- Nabídka zůstává stejná, dokud ji hráč nepřijme, aby si nešlo úkol vybírat opakovaným mluvením.
	local offer = offers[player]
	if not offer or not offer.Story then
		local nextQuest = Quests.Next(data.Quests.Story, data.Level, math.random)
		if not offer or nextQuest.Story then
			offer = nextQuest
		end
	end
	offers[player] = offer
	send(player, "offer", offer)
end

-- Hráč potvrdil dialog: přijme nabídku, nebo si vyzvedne odměnu.
function QuestService.Respond(player)
	local data = PlayerData.Get(player)
	if not data or not isNearCamp(player) then
		return false
	end
	local active = data.Quests.Active
	if active then
		if active.Progress < active.Goal then
			return false
		end
		data.Quests.Active = nil
		if active.Story then
			data.Quests.Story = active.Story + 1
		end
		Economy.AddCoins(player, active.Coins)
		Economy.AddXP(player, active.XP)
		Economy.Popup(player, "Quest reward: " .. active.Coins .. " coins and " .. active.XP .. " XP", "good")
		QuestService.Talk(player)
		return true
	end
	local offer = offers[player]
	if not offer then
		return false
	end
	offers[player] = nil
	if offer.Kind == "Discover" then
		offer.Progress = math.min(offer.Goal, countDex(data))
	end
	data.Quests.Active = offer
	Economy.MarkDirty(player)
	Economy.Popup(player, "New quest: " .. Quests.Describe(offer), "good")
	return true
end

function QuestService.OnEvent(player, kind, target, amount)
	local data = PlayerData.Get(player)
	local quest = data and data.Quests.Active
	if not quest or quest.Kind ~= kind or quest.Target ~= target or quest.Progress >= quest.Goal then
		return
	end
	quest.Progress = math.min(quest.Goal, quest.Progress + amount)
	Economy.MarkDirty(player)
	if quest.Progress >= quest.Goal then
		Economy.Popup(player, "Quest complete! Return to Barkley for your reward", "good")
	end
end

function QuestService.Start()
	Economy.OnEvent(QuestService.OnEvent)
	for _, prompt in ipairs(CollectionService:GetTagged("QuestPrompt")) do
		prompt.Triggered:Connect(QuestService.Talk)
	end
end

return QuestService
