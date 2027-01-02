-- Jízda na koni: nasazení výstroje, nasednutí a sesednutí. Postava zůstává chodící, jen stojí výš, koně pod ni kreslí Ui/PetView.
-- Hráč má za jízdy atributy Ride = uid koně, RideFree = true, když kůň jde, kam chce, a RideSpeed = násobek rychlosti.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Pets = require(Modules:WaitForChild("Pets"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Tack = require(Modules:WaitForChild("Tack"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local RideService = {}

local ROOF = 1000 -- dovnitř domů a do jeskyní koně nemohou

local riding = setmetatable({}, { __mode = "k" }) -- [hráč] = { Uid, Humanoid, Hip }

local function horseOf(player, uid)
	local data = PlayerData.Get(player)
	local pet = data and type(uid) == "string" and data.Pets[uid]
	if not Pets.Valid(pet) or not Pets.List[pet.Kind].Mount then
		return nil
	end
	return pet, data
end

local function out(player, data, uid)
	local place = table.find(data.PetsOut, uid)
	return place ~= nil and place <= (player:GetAttribute("SecondPet") and 2 or 1)
end

-- Nasadí kus výstroje z batohu, nebo ho sundá zpátky. info = { Uid, Id }.
function RideService.Tack(player, info)
	if type(info) ~= "table" or type(info.Id) ~= "string" or not Tack.List[info.Id] then
		return false
	end
	local pet, data = horseOf(player, info.Uid)
	if not pet then
		return false
	end
	pet.Tack = pet.Tack or {}
	if pet.Tack[info.Id] then
		if Economy.AddSupply(player, info.Id, 1) == 0 then
			return false
		end
		pet.Tack[info.Id] = nil
		if riding[player] and riding[player].Uid == info.Uid and not Tack.CanSit(pet) then
			RideService.Stop(player)
		end
	else
		if Supplies.Count(data, info.Id) < 1 then
			return false
		end
		Economy.AddSupply(player, info.Id, -1)
		pet.Tack[info.Id] = true
	end
	RideService.Refresh(player)
	Economy.MarkDirty(player)
	return true
end

-- Jak se právě jede: podle výstroje a nálady.
function RideService.Refresh(player)
	local ride = riding[player]
	local pet = ride and horseOf(player, ride.Uid)
	if pet then
		player:SetAttribute("RideFree", not Tack.CanSteer(pet) or nil)
		player:SetAttribute("RideSpeed", (Tack.Has(pet, "Horseshoes") and Tack.Shoes or 1) * (0.9 + 0.15 * Pets.Mood(pet)))
	end
end

function RideService.Start(player, uid)
	local pet, data = horseOf(player, uid)
	local character = player.Character
	local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
	if not pet or not out(player, data, uid) or not root or not humanoid or humanoid.Health <= 0 or riding[player] then
		return false
	elseif not Tack.CanSit(pet) then
		Economy.Popup(player, "You need a saddle to sit on a horse", "warn")
		return false
	elseif root.Position.Y > ROOF or humanoid.Sit then
		return false
	end
	riding[player] = { Uid = uid, Humanoid = humanoid, Hip = humanoid.HipHeight }
	humanoid.HipHeight += Tack.Lift(Pets.ScaleOf(pet.Kind, pet.Level))
	player:SetAttribute("Ride", uid)
	RideService.Refresh(player)
	if player:GetAttribute("RideFree") then
		local names = {}
		for _, id in ipairs(Tack.Missing(pet)) do
			table.insert(names, Tack.List[id].Name)
		end
		Economy.Popup(player, "Your horse goes where it wants. To steer it you still need: " .. table.concat(names, ", "), "info")
	end
	return true
end

function RideService.Stop(player)
	local ride = riding[player]
	if not ride then
		return false
	end
	riding[player] = nil
	if ride.Humanoid.Parent then
		ride.Humanoid.HipHeight = ride.Hip
	end
	player:SetAttribute("Ride", nil)
	player:SetAttribute("RideFree", nil)
	player:SetAttribute("RideSpeed", nil)
	return true
end

-- Nasedne, nebo sesedne.
function RideService.Toggle(player, uid)
	if riding[player] then
		return RideService.Stop(player)
	end
	return RideService.Start(player, uid)
end

-- Hlídá, jestli se ještě jede: kůň odešel domů, hráč umřel, vešel do domu nebo si sedl.
function RideService.Step(player)
	local ride = riding[player]
	if not ride then
		return
	end
	local pet, data = horseOf(player, ride.Uid)
	local character = player.Character
	local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
	if not pet or not out(player, data, ride.Uid) or not Tack.CanSit(pet) or not root or humanoid ~= ride.Humanoid or humanoid.Health <= 0 or humanoid.Sit or root.Position.Y > ROOF then
		RideService.Stop(player)
	end
end

function RideService.Riding(player)
	return riding[player] ~= nil
end

return RideService
