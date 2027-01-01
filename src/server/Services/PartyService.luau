-- Party: pozvánky, role vůdce, zdraví členů pro HUD a společné cesty do jeskyní a do jiných krajů. Pravidla jsou v Modules/Parties.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Classes = require(Modules:WaitForChild("Classes"))
local Parties = require(Modules:WaitForChild("Parties"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local PartyService = {}

local parties = {} -- [hráč] = { Id, Leader, Members = { hráč } }
local byId = {}
local invites = {} -- [pozvaný] = { From, Ends }
local follows = {} -- [hráč] = { Party, Ends, Go = function(player) }

function PartyService.Of(player)
	return parties[player]
end

local function find(userId)
	return type(userId) == "number" and Players:GetPlayerByUserId(userId) or nil
end

-- Co o party ví klient.
local function tell(party)
	local list = {}
	for _, member in ipairs(party.Members) do
		local data = PlayerData.Get(member)
		local class = data and Classes.Get(data.Class)
		table.insert(list, { UserId = member.UserId, Name = member.DisplayName, Level = data and data.Level or 1, Class = class and class.Name or nil })
	end
	for _, member in ipairs(party.Members) do
		Remotes.Effect:FireClient(member, "Party", { Leader = party.Leader.UserId, Members = list })
	end
end
PartyService.Tell = tell

local function say(party, text, kind, except)
	for _, member in ipairs(party.Members) do
		if member ~= except then
			Economy.Popup(member, text, kind or "info")
		end
	end
end

local function out(player)
	parties[player], follows[player] = nil, nil
	player:SetAttribute("Party", nil)
	player:SetAttribute("PartyHealth", nil)
	player:SetAttribute("PartyPlace", nil)
	Remotes.Effect:FireClient(player, "Party", { Members = {} })
end

local function join(party, player)
	table.insert(party.Members, player)
	parties[player] = party
	player:SetAttribute("Party", party.Id)
end

local function create(id, leader)
	local party = { Id = id, Leader = leader, Members = {} }
	byId[id] = party
	join(party, leader)
	return party
end

-- Hráč odejde, nebo ho vyhodí. Když zbyde jediný, party končí.
function PartyService.Remove(player, text)
	local party = parties[player]
	if not party then
		return false
	end
	local led = party.Leader == player
	local leader = Parties.Without(party, player)
	out(player)
	if not leader then
		byId[party.Id] = nil
		for _, member in ipairs(table.clone(party.Members)) do
			out(member)
			Economy.Popup(member, text .. ". The party is over", "info")
		end
		return true
	end
	say(party, text .. (led and ". " .. leader.DisplayName .. " leads the party now" or ""))
	tell(party)
	return true
end

function PartyService.Invite(player, userId)
	local other = find(userId)
	if not other or not PlayerData.Get(other) then
		return false
	end
	local problem = Parties.Problem(player, other, parties[player], parties[other])
	if not problem and invites[other] and os.clock() < invites[other].Ends then
		problem = other.DisplayName .. " already has an invitation"
	end
	if problem then
		Economy.Popup(player, problem, "warn")
		return false
	end
	invites[other] = { From = player, Ends = os.clock() + Parties.Answer }
	Remotes.Effect:FireClient(other, "Ask", { Kind = "Party", UserId = player.UserId, Title = player.DisplayName .. " invites you to a party", Text = "Explore caves and other lands together", Seconds = Parties.Answer })
	Economy.Popup(player, "Invitation sent to " .. other.DisplayName, "info")
	return true
end

function PartyService.Answer(player, yes)
	local invite = invites[player]
	invites[player] = nil
	if not invite or os.clock() > invite.Ends + 1 or not invite.From:IsDescendantOf(Players) then
		return false
	end
	if yes ~= true then
		Economy.Popup(invite.From, player.DisplayName .. " said no", "info")
		return false
	end
	local problem = Parties.Problem(invite.From, player, parties[invite.From], parties[player])
	if problem then
		Economy.Popup(player, "This invitation is not valid anymore", "warn")
		return false
	end
	local party = parties[invite.From] or create(HttpService:GenerateGUID(false), invite.From)
	join(party, player)
	say(party, player.DisplayName .. " joined the party", "good")
	tell(party)
	return true
end

-- Vyhodit nebo předat vedení smí jen vůdce.
local function member(player, userId)
	local party, other = parties[player], find(userId)
	if party and party.Leader == player and other ~= player and other and parties[other] == party then
		return party, other
	end
	return nil
end

function PartyService.Kick(player, userId)
	local party, other = member(player, userId)
	if not party then
		return false
	end
	PartyService.Remove(other, other.DisplayName .. " was removed from the party")
	Economy.Popup(other, "You were removed from the party", "warn")
	return true
end

function PartyService.Lead(player, userId)
	local party, other = member(player, userId)
	if not party then
		return false
	end
	party.Leader = other
	say(party, other.DisplayName .. " leads the party now")
	tell(party)
	return true
end

---------------------------------------------------------------- společné cesty
-- Vůdce někam jde. Ostatním vyskočí, jestli chtějí za ním. go(hráč) je tam dostane, level = kdo tam smí.
-- Vrací, jestli se má na koho čekat.
function PartyService.Call(player, name, level, go)
	local party = parties[player]
	if not party or party.Leader ~= player then
		return false
	end
	local some = false
	for _, other in ipairs(party.Members) do
		local data = PlayerData.Get(other)
		if other ~= player and data then
			if data.Level < level then
				Economy.Popup(other, player.DisplayName .. " is going to " .. name .. ". You need level " .. level, "info")
			else
				some = true
				follows[other] = { Party = party, Ends = os.clock() + Parties.Follow, Go = go }
				Remotes.Effect:FireClient(other, "Ask", { Kind = "Follow", UserId = player.UserId, Title = player.DisplayName .. " is going to " .. name, Text = "Do you want to go too?", Seconds = Parties.Follow })
			end
		end
	end
	return some
end

function PartyService.Follow(player, yes)
	local follow = follows[player]
	follows[player] = nil
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if yes ~= true or not follow or os.clock() > follow.Ends + 1 or parties[player] ~= follow.Party or not humanoid or humanoid.Health <= 0 or player:GetAttribute("Duel") or player:GetAttribute("Sleeping") then
		return false
	end
	follow.Go(player)
	return true
end

-- Čeká se ještě na něčí odpověď, jestli půjde za vůdcem?
function PartyService.Pending(player)
	for _, follow in pairs(follows) do
		if follow.Party == parties[player] and os.clock() < follow.Ends then
			return true
		end
	end
	return false
end

-- Do jiného place se pošle, kdo k sobě patří. Číslo party se nedá uhodnout, takže se za cizího člena nikdo nevydá.
function PartyService.Pack(list)
	local result, seen = {}, {}
	for _, player in ipairs(list) do
		local party = parties[player]
		if party and not seen[party] then
			seen[party] = true
			local ids = {}
			for _, other in ipairs(party.Members) do
				table.insert(ids, other.UserId)
			end
			table.insert(result, { Id = party.Id, Leader = party.Leader.UserId, Members = ids })
		end
	end
	return result
end

-- Hráč dorazil z jiného place. sent = co poslal Pack.
function PartyService.Arrive(player, sent)
	for _, info in ipairs(type(sent) == "table" and sent or {}) do
		if type(info) == "table" and type(info.Id) == "string" and #info.Id == 36 and type(info.Members) == "table" and table.find(info.Members, player.UserId) and not parties[player] then
			local party = byId[info.Id]
			if party and #party.Members < Parties.Most then
				join(party, player)
			elseif not party then
				-- První dorazil: party zatím čeká na ostatní.
				party = create(info.Id, player)
				task.delay(40, function()
					if byId[info.Id] == party and #party.Members < 2 then
						byId[info.Id] = nil
						out(party.Members[1])
					end
				end)
			end
			if party and parties[player] == party then
				if info.Leader == player.UserId then
					party.Leader = player
				end
				tell(party)
			end
			return party
		end
	end
	return nil
end

---------------------------------------------------------------- příkazy a zdraví členů
-- info = { Do, Id, Yes }.
function PartyService.Do(player, info)
	if type(info) ~= "table" then
		return false
	elseif info.Do == "Invite" then
		return PartyService.Invite(player, info.Id)
	elseif info.Do == "Answer" then
		return PartyService.Answer(player, info.Yes)
	elseif info.Do == "Follow" then
		return PartyService.Follow(player, info.Yes)
	elseif info.Do == "Kick" then
		return PartyService.Kick(player, info.Id)
	elseif info.Do == "Lead" then
		return PartyService.Lead(player, info.Id)
	elseif info.Do == "Leave" then
		return PartyService.Remove(player, player.DisplayName .. " left the party")
	end
	return false
end

function PartyService.Step()
	for player in pairs(parties) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		player:SetAttribute("PartyHealth", humanoid and math.floor(humanoid.Health / math.max(1, humanoid.MaxHealth) * 100 + 0.5) / 100 or 0)
		player:SetAttribute("PartyPlace", root and (root.Position.Y > 600 and "Inside" or WorldMap.ZoneAt(root.Position.X, root.Position.Z).Name) or nil)
	end
end

function PartyService.Run()
	Players.PlayerRemoving:Connect(function(player)
		invites[player] = nil
		PartyService.Remove(player, player.DisplayName .. " left")
	end)
	while true do
		task.wait(0.4)
		PartyService.Step()
	end
end

return PartyService
