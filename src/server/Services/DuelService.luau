-- Duely: výzva, odpočet, souboj dvou hráčů v kruhu a vyhlášení vítěze. Pravidla jsou v Modules/Duels.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Duels = require(Modules:WaitForChild("Duels"))
local Progression = require(Modules:WaitForChild("Progression"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local DuelService = {}

local asked = {} -- [vyzvaný] = { From, Ends }
local lastAsk = setmetatable({}, { __mode = "k" }) -- [vyzývající] = { [vyzvaný] = kdy }
local duels = {} -- [hráč] = duel { Players = { a, b }, Center, Starts, Ends, Off = { funkce } }

local function bodyOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil
end

local function find(userId)
	return type(userId) == "number" and Players:GetPlayerByUserId(userId) or nil
end

function DuelService.Of(player)
	return duels[player]
end

-- Proč se ti dva teď nemůžou utkat, nebo nil.
function DuelService.Problem(player, other)
	local mine, theirs = bodyOf(player), bodyOf(other)
	if player == other or not PlayerData.Get(player) or not PlayerData.Get(other) or not mine or not theirs then
		return "You can't challenge this player right now"
	elseif (mine.Position - theirs.Position).Magnitude > Duels.Reach * 1.6 then
		return "Come closer first"
	elseif duels[player] or duels[other] then
		return "There is already a duel going on"
	elseif CombatService.Peaceful(player) or CombatService.Peaceful(other) then
		return "Nobody can fight by a campfire"
	end
	for _, one in ipairs({ player, other }) do
		if one:GetAttribute("Sleeping") or one:GetAttribute("Bubble") or CombatService.InFight(one, 4) then
			return (one == player and "You are" or other.DisplayName .. " is") .. " busy right now"
		end
	end
	return nil
end

function DuelService.Ask(player, userId)
	local other, now = find(userId), os.clock()
	if not other then
		return false
	end
	local problem = DuelService.Problem(player, other)
	lastAsk[player] = lastAsk[player] or setmetatable({}, { __mode = "k" })
	if not problem and now - (lastAsk[player][other] or -math.huge) < Duels.Again then
		problem = "You just asked. Give them a moment"
	elseif not problem and asked[other] and now < asked[other].Ends then
		problem = other.DisplayName .. " is thinking about another challenge"
	end
	if problem then
		Economy.Popup(player, problem, "warn")
		return false
	end
	lastAsk[player][other] = now
	asked[other] = { From = player, Ends = now + Duels.Answer }
	local data = PlayerData.Get(player)
	Remotes.Effect:FireClient(other, "Ask", { Kind = "Duel", UserId = player.UserId, Title = player.DisplayName .. " wants a duel", Text = "Level " .. data.Level .. ". Nobody loses anything", Seconds = Duels.Answer })
	Economy.Popup(player, "You challenged " .. other.DisplayName, "info")
	return true
end

function DuelService.Answer(player, yes)
	local ask = asked[player]
	asked[player] = nil
	if not ask or os.clock() > ask.Ends + 1 or not ask.From:IsDescendantOf(Players) then
		return false
	end
	if yes ~= true then
		Economy.Popup(ask.From, player.DisplayName .. " doesn't want to fight", "info")
		return false
	end
	local problem = DuelService.Problem(ask.From, player)
	if problem then
		Economy.Popup(player, problem, "warn")
		Economy.Popup(ask.From, problem, "warn")
		return false
	end
	DuelService.Begin(ask.From, player)
	return true
end

-- Soupeř je cíl jako každý nepřítel, jen ho smí trefit jediný hráč.
local function target(duel, victim, attacker)
	local root, humanoid = bodyOf(victim)
	local data = PlayerData.Get(victim)
	return CombatService.Add({
		Body = root, Radius = 1.6, Level = data.Level, Only = attacker,
		Hit = function(_, damage, crit, info)
			if duels[victim] ~= duel or os.clock() < duel.Starts then
				return 0
			end
			local mine, theirs = PlayerData.Get(attacker), PlayerData.Get(victim)
			if not mine or not theirs then
				return 0
			end
			local plain, other = Progression.Damage(mine.Level, mine), Progression.Damage(theirs.Level, theirs)
			local loss = humanoid.MaxHealth * Duels.Loss(damage / math.max(1, plain), plain, other)
			local dealt = CombatService.Hurt(victim, humanoid, loss, true)
			if dealt > 0 then
				Remotes.Effect:FireClient(attacker, "DuelHit", { Position = root.Position, Damage = math.floor(dealt + 0.5), Crit = crit })
			end
			if humanoid.Health <= 1.5 then
				DuelService.Finish(duel, attacker, "won")
			end
			return dealt
		end,
		Affect = function(effect, seconds)
			-- Omráčení i zpomalení: v duelu jde jen pomaleji chodit.
			victim:SetAttribute(effect == "Stun" and "Webbed" or "Slimed", workspace:GetServerTimeNow() + math.min(seconds, Duels.Stun))
		end,
	})
end

function DuelService.Begin(first, second)
	local a, b = bodyOf(first), bodyOf(second)
	local now = os.clock()
	local duel = { Players = { first, second }, Center = (a.Position + b.Position) / 2, Starts = now + Duels.Count, Ends = now + Duels.Count + Duels.Seconds, Off = {} }
	for index, player in ipairs(duel.Players) do
		local other = duel.Players[3 - index]
		local _, humanoid = bodyOf(player)
		duels[player], asked[player] = duel, nil
		humanoid.Health = humanoid.MaxHealth
		player:SetAttribute("Duel", other.UserId)
		table.insert(duel.Off, target(duel, player, other))
		Remotes.Effect:FireClient(player, "Duel", {
			UserId = other.UserId, Name = other.DisplayName, Level = PlayerData.Get(other).Level, Mine = PlayerData.Get(player).Level,
			Center = duel.Center, Starts = workspace:GetServerTimeNow() + Duels.Count, Ends = workspace:GetServerTimeNow() + Duels.Count + Duels.Seconds,
		})
	end
	return duel
end

-- winner = vítěz, nebo nil při remíze. how = "won", "time", "left".
function DuelService.Finish(duel, winner, how)
	if duel.Done then
		return
	end
	duel.Done = true
	for _, off in ipairs(duel.Off) do
		off()
	end
	for index, player in ipairs(duel.Players) do
		duels[player] = nil
		player:SetAttribute("Duel", nil)
		local _, humanoid = bodyOf(player)
		if humanoid then
			humanoid.Health = humanoid.MaxHealth
		end
		local data = PlayerData.Get(player)
		if data then
			CombatService.Shelter(player, 3)
			if winner == player then
				data.Stats.Duels = (data.Stats.Duels or 0) + 1
			end
			Remotes.Effect:FireClient(player, "DuelEnd", { Won = winner == player, Draw = winner == nil, How = how, Name = duel.Players[3 - index].DisplayName, Wins = data.Stats.Duels or 0 })
		end
	end
end

local function health(player)
	local _, humanoid = bodyOf(player)
	return humanoid and humanoid.Health / humanoid.MaxHealth or 0
end

function DuelService.Step()
	local done = {}
	for _, duel in pairs(table.clone(duels)) do
		if done[duel] or duel.Done then
			continue
		end
		done[duel] = true
		local a, b = duel.Players[1], duel.Players[2]
		local out = {}
		for index, player in ipairs(duel.Players) do
			local root = player:IsDescendantOf(Players) and bodyOf(player)
			local away = root and (root.Position - duel.Center).Magnitude or math.huge
			out[index] = away > Duels.Leave
		end
		if out[1] or out[2] then
			DuelService.Finish(duel, out[1] and not out[2] and b or out[2] and not out[1] and a or nil, "left")
		elseif os.clock() > duel.Ends then
			local judge = Duels.Judge(health(a), health(b))
			DuelService.Finish(duel, duel.Players[judge], "time")
		end
	end
end

function DuelService.Run()
	Players.PlayerRemoving:Connect(function(player)
		asked[player] = nil
		if duels[player] then
			DuelService.Step()
		end
	end)
	while true do
		task.wait(0.25)
		DuelService.Step()
	end
end

return DuelService
