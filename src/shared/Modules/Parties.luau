-- Party: kdo v ní je a kdo ji vede. Čistá pravidla bez Robloxu, aby se dala zkoušet.
local Parties = {}

Parties.Most = 4
Parties.Answer = 30 -- kolik sekund platí pozvánka
Parties.Follow = 20 -- a kolik výzva jít za vůdcem
Parties.Wait = 9 -- jak dlouho tunel čeká na zbytek party

-- members = seznam hráčů, leader = jeden z nich. Vrací nového vůdce po odchodu who, nebo nil, když party končí.
function Parties.Without(party, who)
	local index = table.find(party.Members, who)
	if not index then
		return party.Leader
	end
	table.remove(party.Members, index)
	if #party.Members < 2 then
		return nil
	end
	if party.Leader == who then
		party.Leader = party.Members[1]
	end
	return party.Leader
end

-- Proč player nemůže pozvat target, nebo nil. mine a theirs = jejich party.
function Parties.Problem(player, target, mine, theirs)
	if player == target then
		return "You can't invite yourself"
	elseif mine and mine.Leader ~= player then
		return "Only the party leader can invite"
	elseif mine and theirs == mine then
		return "You are already in the same party"
	elseif theirs then
		return "This player is already in a party"
	elseif mine and #mine.Members >= Parties.Most then
		return "Your party is full"
	end
	return nil
end

return Parties
