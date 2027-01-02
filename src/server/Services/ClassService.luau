-- Losování class a jejich schopnosti.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Classes = require(Modules:WaitForChild("Classes"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local ClassService = {}

local EARLY = 0.95 -- vyrovná výkyvy sítě
local TICK = 0.5
local ready = setmetatable({}, { __mode = "k" }) -- [hráč][klávesa] = kdy jde kouzlo znovu použít

---------------------------------------------------------------- losování
-- Bod mistrovství. Když už je plné, dostane hráč prach, prázdný roll neexistuje.
local function master(player, data, id)
	if (data.Classes[id] or 0) >= Classes.MostMastery then
		data.Dust += Classes.MasteryDust
		return { Dust = Classes.MasteryDust }
	end
	data.Classes[id] = (data.Classes[id] or 0) + 1
	return { Mastery = data.Classes[id] }
end

-- Vrací, co padlo: { Id, New = první class, Ask = musí si vybrat, Mastery nebo Dust = odměna za opakování }.
function ClassService.Roll(player, random)
	local data = PlayerData.Get(player)
	if not data or data.Rolls < 1 or data.Offer ~= "" then
		return false
	end
	data.Rolls -= 1
	local id = Classes.Roll((random or math.random)())
	local result = { Id = id }
	if data.Class == "" then
		data.Class, result.New = id, true
		data.Classes[id] = data.Classes[id] or 0
	elseif data.Class == id then
		for key, value in pairs(master(player, data, id)) do
			result[key] = value
		end
	else
		data.Offer, result.Ask = id, true
	end
	Economy.MarkDirty(player)
	return result
end

local function wait(player, key, seconds)
	ready[player] = ready[player] or {}
	ready[player][key] = os.clock() + seconds * EARLY
	player:SetAttribute("Spell" .. key, workspace:GetServerTimeNow() + seconds)
end

-- Po výměně classy se na všechna kouzla chvíli čeká.
function ClassService.Rest(player)
	local data = PlayerData.Get(player)
	for _, key in ipairs(Classes.Keys) do
		local spell = Classes.Spell(data, key)
		if spell then
			wait(player, key, spell.Wait)
		end
	end
end

-- Hráč si vybral. take = "second" uloží novou do druhého slotu (pass SecondClass). take = vzít novou, jinak si nechá starou a za roll dostane bod mistrovství.
function ClassService.Choose(player, take)
	local data = PlayerData.Get(player)
	if not data or data.Offer == "" then
		return false
	end
	local offer = data.Offer
	data.Offer = ""
	if take == "second" and Economy.HasPass(player, "SecondClass") then
		data.SecondClass = offer
		data.Classes[offer] = data.Classes[offer] or 0
		Economy.Popup(player, Classes.Get(offer).Name .. " is your second class now", "good")
	elseif take == true then
		data.Class = offer
		data.Classes[offer] = data.Classes[offer] or 0
		if data.SecondClass == offer then
			data.SecondClass = ""
		end
		ClassService.Rest(player)
		Economy.Popup(player, "You are a " .. Classes.Get(offer).Name .. " now!", "good")
	else
		local gain = master(player, data, data.Class)
		Economy.Popup(player, gain.Dust and "+" .. gain.Dust .. " magic dust" or Classes.Get(data.Class).Name .. " mastery " .. gain.Mastery, "good")
	end
	Economy.MarkDirty(player)
	return true
end

-- Rolly za každých 25 levelů. Volá se po každé změně dat hráče.
function ClassService.GrantRolls(player)
	local data = PlayerData.Get(player)
	local earned = data and Classes.LevelRolls(data.Level) or 0
	if data and earned > data.LevelRolls then
		local count = earned - data.LevelRolls
		data.LevelRolls = earned
		data.Rolls += count
		Economy.Popup(player, "You earned a free class roll! Open your character", "good")
		Economy.MarkDirty(player)
	end
end

---------------------------------------------------------------- karty kouzel
-- Rozdá tři karty, když má hráč na výběr. Zůstanou stejné, dokud si nevybere.
function ClassService.Deal(player, random)
	local data = PlayerData.Get(player)
	if not data or Classes.Owed(data) == 0 then
		return false
	end
	local mine = data.Spells[data.Class] or { Count = 0 }
	data.Spells[data.Class] = mine
	if mine.Cards then
		return false
	end
	mine.Cards = Classes.Deal(data, random or math.random)
	Economy.MarkDirty(player)
	return true
end

-- index = kolikátou kartu si vzal. "skip" = nechá si, co má, a dostane prach (až když má obě kouzla).
function ClassService.Pick(player, index)
	local data = PlayerData.Get(player)
	local mine = data and data.Spells[data.Class]
	if not mine or not mine.Cards or Classes.Owed(data) == 0 then
		return false
	end
	local spell = Classes.SpellOf(mine.Cards[index])
	if spell then
		mine[spell.Key] = spell.Id
		wait(player, spell.Key, 3)
		Economy.Popup(player, "You learned " .. spell.Name .. ". Press " .. spell.Key, "good")
	elseif index == "skip" and mine.E and mine.R then
		data.Dust += Classes.SkipDust
		Economy.Popup(player, "+" .. Classes.SkipDust .. " magic dust", "good")
	else
		return false
	end
	mine.Count, mine.Cards = (mine.Count or 0) + 1, nil
	ClassService.Deal(player)
	Economy.MarkDirty(player)
	return true
end

---------------------------------------------------------------- kouzla
local Kinds = {}

local function rootOf(player)
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

local function flatten(direction, root)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	return flat.Magnitude > 0.05 and flat.Unit or root.CFrame.LookVector
end

-- Rána kouzlem, případně s omráčením.
local function hit(player, target, spell, way)
	CombatService.Strike(player, target, spell.Power, way)
	if spell.Slow then
		CombatService.Affect(target, "Slow", spell.Slow)
	end
	if spell.Stun then
		CombatService.Affect(target, "Stun", spell.Stun)
	end
	local humanoid = spell.Leech and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * spell.Leech)
	end
end

local function heal(center, radius, share)
	for _, other in ipairs(Players:GetPlayers()) do
		local place = rootOf(other)
		local humanoid = other.Character and other.Character:FindFirstChildOfClass("Humanoid")
		if place and humanoid and humanoid.Health > 0 and (place.Position - center).Magnitude <= radius then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * share)
		end
	end
end

-- Pruh před hráčem. Speed = vlna letí a zasahuje postupně.
function Kinds.Lane(player, spell, root, direction)
	local flat = flatten(direction, root)
	for _, target in ipairs(CombatService.Lane(root.Position, flat, spell.Range, spell.Width, player)) do
		local seconds = spell.Speed and (target.Body.Position - root.Position).Magnitude / spell.Speed or 0.12
		task.delay(seconds, hit, player, target, spell, { Push = spell.Push, Direction = flat })
	end
end

-- Kruh kolem hráče, i několikrát za sebou. Další vlny jdou s hráčem.
function Kinds.Ring(player, spell, root)
	local function pulse()
		local place = rootOf(player)
		if place then
			for _, target in ipairs(CombatService.Around(place.Position, spell.Radius, player)) do
				hit(player, target, spell, { Push = spell.Push, From = place.Position })
			end
		end
	end
	pulse()
	for step = 2, spell.Pulses or 1 do
		task.delay((step - 1) * spell.Every, pulse)
	end
end

function Kinds.Arrows(player, spell, _, direction)
	for index, degrees in ipairs(spell.Arrows) do
		task.delay(0.05 + index * 0.09, function()
			if rootOf(player) then
				local turn = math.rad(degrees)
				local way = Vector3.new(direction.X * math.cos(turn) - direction.Z * math.sin(turn), direction.Y, direction.X * math.sin(turn) + direction.Z * math.cos(turn))
				CombatService.Fire(player, spell.Shot or "Bow", spell.Power, way)
			end
		end)
	end
end

-- Mrak na místě: každou půlvteřinu zraní nepřátele a případně léčí hráče.
function Kinds.Cloud(player, spell, _, _, center)
	for step = 1, spell.Seconds / TICK do
		task.delay(step * TICK, function()
			for _, target in ipairs(CombatService.Around(center, spell.Radius, player)) do
				CombatService.Strike(player, target, spell.Power, { Push = 0, Direction = Vector3.new(0, 0, 1) })
				if spell.Slow then
					CombatService.Affect(target, "Slow", spell.Slow)
				end
				if spell.Stun and step == 1 then
					CombatService.Affect(target, "Stun", spell.Stun)
				end
			end
			if spell.Heal then
				heal(center, spell.Radius, spell.Heal)
			end
		end)
	end
end

function Kinds.Wall(player, spell, root)
	local ends = workspace:GetServerTimeNow() + spell.Seconds
	for _, other in ipairs(Players:GetPlayers()) do
		local place = rootOf(other)
		if place and (place.Position - root.Position).Magnitude <= spell.Radius then
			other:SetAttribute("WallUntil", ends)
			other:SetAttribute("WallShare", spell.Guard)
		end
	end
	if spell.Heal then
		heal(root.Position, spell.Radius, spell.Heal)
	end
	if spell.Power then
		for _, target in ipairs(CombatService.Around(root.Position, spell.Radius, player)) do
			hit(player, target, spell, { Push = spell.Push, From = root.Position })
		end
	end
end

function Kinds.Rage(player, spell)
	player:SetAttribute("RageUntil", workspace:GetServerTimeNow() + spell.Seconds)
	player:SetAttribute("RagePower", spell.Power)
end

-- Pomocníci: každých Every sekund zaútočí na nejbližší nepřátele kolem hráče.
function Kinds.Minions(player, spell)
	for step = 1, math.floor(spell.Seconds / spell.Every) do
		task.delay(step * spell.Every, function()
			local place = rootOf(player)
			if not place then
				return
			end
			local near = CombatService.Around(place.Position, spell.Radius, player)
			table.sort(near, function(a, b)
				return (a.Body.Position - place.Position).Magnitude < (b.Body.Position - place.Position).Magnitude
			end)
			for index = 1, math.min(spell.Count, #near) do
				local target = near[index]
				Remotes.Effect:FireAllClients("Minion", { By = player, Spell = spell.Id, Step = step + index, To = target.Body.Position })
				hit(player, target, spell, { Push = 1, From = place.Position })
			end
		end)
	end
end

-- Zmizí: nic ho nezasáhne a jeho rány jsou silnější.
function Kinds.Veil(player, spell)
	CombatService.Shelter(player, spell.Seconds)
	player:SetAttribute("VeilUntil", workspace:GetServerTimeNow() + spell.Seconds)
	Kinds.Rage(player, spell)
end
ClassService.Kinds = Kinds

-- Kde mrak vznikne: u hráče, nebo na místě, kam míří (na zemi, do vzdálenosti Ahead).
local function centerOf(player, spell, root, direction)
	if not spell.Ahead then
		return root.Position
	end
	local flat = flatten(direction, root)
	local down = -direction.Y / math.max(0.05, math.sqrt(direction.X ^ 2 + direction.Z ^ 2))
	local far = down > 0.02 and math.clamp(3 / down, 8, spell.Ahead) or spell.Ahead
	-- Když je blíž nepřítel, mrak padne na něj.
	local near = nil
	for _, target in ipairs(CombatService.Lane(root.Position, flat, spell.Ahead, spell.Radius * 0.6, player)) do
		local distance = (target.Body.Position - root.Position).Magnitude
		near = (near == nil or distance < near) and distance or near
	end
	return root.Position + flat * (near or far)
end

function ClassService.Use(player, direction, key)
	local data = PlayerData.Get(player)
	local spell = Classes.Spell(data, key)
	local root = rootOf(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not spell or not root or not humanoid or humanoid.Health <= 0 or not CombatService.IsDirection(direction) or player:GetAttribute("Bubble") or CombatService.Peaceful(player) then
		return false
	elseif os.clock() < (ready[player] and ready[player][key] or 0) or not CombatService.Spend(player, spell.Energy) then
		return false
	end
	wait(player, key, spell.Wait)
	direction = direction.Unit
	local center = centerOf(player, spell, root, direction)
	Remotes.Effect:FireAllClients("Ability", { By = player, Class = data.Class, Spell = spell.Id, Position = root.Position, Direction = direction, Center = center })
	if spell.Shelter then
		CombatService.Shelter(player, spell.Shelter) -- chvíli ho nic nezasáhne
	end
	Kinds[spell.Kind](player, spell, root, direction, center)
	return true
end

function ClassService.Start()
	Economy.OnFlush(ClassService.GrantRolls)
	Economy.OnFlush(ClassService.Deal)
	Remotes.Fight.OnServerEvent:Connect(function(player, what, value, key)
		if what == "Spell" then
			ClassService.Use(player, value, key)
		end
	end)
end

return ClassService
