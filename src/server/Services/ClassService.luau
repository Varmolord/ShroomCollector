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
local ready = setmetatable({}, { __mode = "k" }) -- [hráč] = kdy jde schopnost znovu použít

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

-- Po výměně classy se na schopnost chvíli čeká.
function ClassService.Rest(player)
	local class = Classes.Get(PlayerData.Get(player).Class)
	ready[player] = os.clock() + class.Ability.Wait * EARLY
	player:SetAttribute("AbilityReady", workspace:GetServerTimeNow() + class.Ability.Wait)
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

---------------------------------------------------------------- schopnosti
local Abilities = {}

local function side(direction)
	return Vector3.new(-direction.Z, 0, direction.X)
end

function Abilities.Bruiser(player, info, root)
	for _, target in ipairs(CombatService.Around(root.Position, info.Radius)) do
		CombatService.Strike(player, target, info.Power, { Push = 5, From = root.Position })
		CombatService.Affect(target, "Stun", info.Stun)
	end
end

function Abilities.Scout(player, info, _, direction)
	for index, degrees in ipairs(info.Arrows) do
		task.delay(0.1 + index * 0.11, function()
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root then
				local turn = math.rad(degrees)
				local way = Vector3.new(direction.X * math.cos(turn) - direction.Z * math.sin(turn), direction.Y, direction.X * math.sin(turn) + direction.Z * math.cos(turn))
				CombatService.Fire(player, "Bow", info.Power, way)
			end
		end)
	end
end

function Abilities.Guard(_, info, root)
	local ends = workspace:GetServerTimeNow() + info.Seconds
	for _, other in ipairs(Players:GetPlayers()) do
		local place = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if place and (place.Position - root.Position).Magnitude <= info.Radius then
			other:SetAttribute("WallUntil", ends)
		end
	end
end

local function lane(player, info, root, direction)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	flat = flat.Magnitude > 0.05 and flat.Unit or root.CFrame.LookVector
	for _, target in ipairs(CombatService.Lane(root.Position, flat, info.Range, info.Width)) do
		local wait = info.Speed and (target.Body.Position - root.Position).Magnitude / info.Speed or 0.12
		task.delay(wait, CombatService.Strike, player, target, info.Power, { Push = 3, Direction = flat })
	end
end

function Abilities.Lancer(player, info, root, direction)
	CombatService.Shelter(player, 0.4) -- během výpadu ho nic nezasáhne
	lane(player, info, root, direction)
end

function Abilities.Moonblade(player, info, root, direction)
	lane(player, info, root, direction)
end

function Abilities.Sporemage(player, info, root)
	local center = root.Position
	for step = 1, info.Seconds / TICK do
		task.delay(step * TICK, function()
			for _, target in ipairs(CombatService.Around(center, info.Radius)) do
				CombatService.Strike(player, target, info.Power, { Push = 0, Direction = Vector3.new(0, 0, 1) })
			end
			for _, other in ipairs(Players:GetPlayers()) do
				local place = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				local humanoid = other.Character and other.Character:FindFirstChildOfClass("Humanoid")
				if place and humanoid and humanoid.Health > 0 and (place.Position - center).Magnitude <= info.Radius then
					humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * info.Heal)
				end
			end
		end)
	end
end

function Abilities.Beastfriend(player, info)
	player:SetAttribute("RageUntil", workspace:GetServerTimeNow() + info.Seconds)
end

function Abilities.MyceliumLord(player, info, root)
	for _, target in ipairs(CombatService.Around(root.Position, info.Radius)) do
		CombatService.Affect(target, "Stun", info.Stun)
		for step = 0, 2 do
			task.delay(step * info.Stun / 3, CombatService.Strike, player, target, info.Power / 1.5, { Push = 0, Direction = Vector3.new(0, 0, 1) })
		end
	end
end
ClassService.Abilities = Abilities

function ClassService.Use(player, direction)
	local data = PlayerData.Get(player)
	local class = data and Classes.Get(data.Class)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local now = os.clock()
	if not class or not root or not humanoid or humanoid.Health <= 0 or not CombatService.IsDirection(direction) or player:GetAttribute("Bubble") or now < (ready[player] or 0) then
		return false
	end
	local info = class.Ability
	if not CombatService.Spend(player, info.Energy) then
		return false
	end
	ready[player] = now + info.Wait * EARLY
	player:SetAttribute("AbilityReady", workspace:GetServerTimeNow() + info.Wait)
	direction = direction.Unit
	Remotes.Effect:FireAllClients("Ability", { By = player, Class = class.Id, Position = root.Position, Direction = direction })
	Abilities[class.Id](player, info, root, direction)
	return true
end

function ClassService.Start()
	Economy.OnFlush(ClassService.GrantRolls)
	Remotes.Fight.OnServerEvent:Connect(function(player, what, value)
		if what == "Ability" then
			ClassService.Use(player, value)
		end
	end)
end

return ClassService
