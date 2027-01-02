-- Zima, horko a výbava. Počítá výdrž hráčů, připíná jim na hlavu, co si vybrali, a prodává u Nettie.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Auras = require(Modules:WaitForChild("Auras"))
local Camps = require(Modules:WaitForChild("Camps"))
local Climate = require(Modules:WaitForChild("Climate"))
local DayCycle = require(Modules:WaitForChild("DayCycle"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Gear = require(Modules:WaitForChild("Gear"))
local Pets = require(Modules:WaitForChild("Pets"))
local Stock = require(Modules:WaitForChild("Stock"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Weather = require(Modules:WaitForChild("Weather"))
local Wonders = require(Modules:WaitForChild("Wonders"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local GearService = {}

GearService.Fires = {} -- ohniště hráčů (CampService)

local TICK = 0.5
local TALK_DISTANCE = 40
local HEAD_SIZE = 1.2 -- na tak velkou hlavu jsou modely stavěné

local states = setmetatable({}, { __mode = "k" }) -- [hráč] = { Comfort, Warned }

-- Je hráč na místě, kde si odpočine? U obchodníka a zadavatele úkolů, v horku i ve vodě.
function GearService.HasRelief(x, y, z, kind)
	if kind == "Heat" and y < WorldMap.WaterLevel + 1 then
		return true
	end
	for _, fire in ipairs(kind == "Cold" and GearService.Fires or {}) do
		if (fire.Position.X - x) ^ 2 + (fire.Position.Z - z) ^ 2 < Camps.Warm ^ 2 then
			return true
		end
	end
	local spot = Wonders.At(WorldMap.ZoneAt(x, z).Id, x, z, 6) -- horký pramen, oáza, tábor u ohně
	if spot and Wonders.Kinds[spot.Kind].Relief == kind then
		return true
	end
	for _, stand in ipairs(WorldMap.Stands) do
		if (stand.X - x) ^ 2 + (stand.Z - z) ^ 2 < Climate.CampRadius ^ 2 then
			return true
		end
	end
	for _, giver in pairs(WorldMap.Givers) do
		if (giver.X - x) ^ 2 + (giver.Z - z) ^ 2 < Climate.CampRadius ^ 2 then
			return true
		end
	end
	return false
end

-- Co má mít hráč v zóně na sobě: id výbavy, nebo nil.
function GearService.Choose(owned, zoneId, chased)
	if chased then
		local veil = Gear.Best(owned, "Bees")
		if veil then
			return veil.Id
		end
	end
	local info = Climate.Zones[zoneId]
	local item = info and Gear.Best(owned, info.Kind) or zoneId == "Swamp" and Gear.Best(owned, "Fog")
	return item and item.Id or nil
end

-- Co má hráč opravdu na hlavě (id nebo nil). Chrání jen to, co je nasazené. Samo se to mění jen s passem AutoEquip.
function GearService.Wearing(player, data, zoneId)
	if data.Outfit ~= "" then
		return data.Owned[Gear.Key(data.Outfit)] and data.Outfit or nil
	end
	return Economy.HasPass(player, "AutoEquip") and GearService.Choose(data.Owned, zoneId, player:GetAttribute("Chased")) or nil
end

local function wear(character, id)
	local old = character:FindFirstChild("ShroomGear")
	if (old and old:GetAttribute("Gear")) == id then
		return
	end
	if old then
		old:Destroy()
	end
	local head = character:FindFirstChild("Head")
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local template = id and icons and icons:FindFirstChild("Gear" .. id)
	if not template or not head then
		return
	end
	local model = Instance.new("Model")
	model.Name = "ShroomGear"
	model:SetAttribute("Gear", id)
	local scale = math.clamp(head.Size.Y / HEAD_SIZE, 0.7, 1.6)
	local front = head.CFrame * CFrame.Angles(0, math.pi, 0) -- modely jsou čelem k +Z
	for _, source in ipairs(template:GetChildren()) do
		if source:IsA("BasePart") then
			local part = source:Clone()
			part.Size = source.Size * scale
			part.CFrame = front * CFrame.new(source.CFrame.Position * scale) * source.CFrame.Rotation
			part.Anchored, part.Massless = false, true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = head, part
			weld.Parent = part
			part.Parent = model
		end
	end
	model.Parent = character
end

local function update(player)
	local data = PlayerData.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not root or not humanoid then
		return
	end
	local state = states[player] or { Comfort = 100 }
	states[player] = state
	local position = root.Position
	local zone = WorldMap.ZoneAt(position.X, position.Z)
	local hat = GearService.Wearing(player, data, zone.Id)
	wear(character, hat)
	local onHead = hat and { [Gear.Key(hat)] = true } or {}

	if humanoid.Health <= 0 then
		state.Comfort = 100
	end
	local info = Climate.At(zone.Id, DayCycle.Night(DayCycle.Clock(workspace:GetServerTimeNow())))
	local item = info and Gear.Best(onHead, info.Kind)
	local relief = info ~= nil and (Auras.Resists(player, info.Kind) or info.Kind == "Cold" and Pets.Has(data, "Warm") or GearService.HasRelief(position.X, position.Y - 3, position.Z, info.Kind))
	-- Vánice ochladí dvakrát rychleji, písečná bouře naopak zakryje slunce.
	local storm = Weather.Active(zone.Id, workspace:GetServerTimeNow()) and Weather.List[zone.Id] or nil
	relief = relief or storm ~= nil and storm.Kind == "Sandstorm"
	state.Comfort = Climate.Step(state.Comfort, info, (item and item.Factor or 1) * (storm and storm.Kind == "Blizzard" and 0.5 or 1), relief, TICK)
	player:SetAttribute("WeatherSlow", storm and storm.Slow or 0)
	if info then
		state.Kind = info.Kind
		if not item and not relief and state.Comfort < 85 and state.Warned ~= zone.Id then
			state.Warned = zone.Id
			local owned = Gear.Best(data.Owned, info.Kind)
			Economy.Popup(player, owned and "Press B and put on your " .. owned.Name:lower() .. ", you need it here!" or info.Text, "warn")
		end
		if state.Comfort <= 0 and humanoid.Health > 0 then
			humanoid:TakeDamage(Climate.Damage * TICK)
		end
	end
	player:SetAttribute("Climate", state.Kind)
	player:SetAttribute("Comfort", math.floor(state.Comfort + 0.5))
	player:SetAttribute("ClimateSlow", info and state.Comfort < Climate.SlowBelow and Climate.Slow or 0)
end

-- id = co má mít hráč pořád na hlavě, "" = podle počasí (jen s passem AutoEquip), "None" = nic.
function GearService.SetOutfit(player, id)
	local data = PlayerData.Get(player)
	if not data or type(id) ~= "string" or id ~= "" and id ~= "None" and not (Gear.Get(id) and data.Owned[Gear.Key(id)]) then
		return false
	end
	if id == "" and not Economy.HasPass(player, "AutoEquip") then
		return false
	end
	data.Outfit = id
	Economy.MarkDirty(player)
	return true
end

local function isAtNettie(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local nettie = WorldMap.Nettie
	return root ~= nil and (root.Position.X - nettie.X) ^ 2 + (root.Position.Z - nettie.Z) ^ 2 <= TALK_DISTANCE ^ 2
end

-- Co se u Nettie kupuje pořád dokola a po kolika kusech.
GearService.Packs = { Jar = 3, Pot = 1, Mat = 1, Blanket = 1, Saddle = 1, Bridle = 1, Stirrups = 1 }
function GearService.BuySupply(player, id)
	local data, pack = PlayerData.Get(player), type(id) == "string" and GearService.Packs[id]
	if not data or not pack or not isAtNettie(player) or Economy.Refused(player, "Nettie") then
		return false
	end
	local cost = Supplies.List[id].Cost * pack
	if Stock.Left(data, id, os.time()) <= 0 then
		Economy.Popup(player, "Nettie: All gone. Come back in a while", "warn")
		return false
	elseif data.Coins < cost then
		Economy.Popup(player, "Not enough coins", "warn")
		return false
	elseif Economy.AddSupply(player, id, pack) == 0 then
		return false
	end
	data.Coins -= cost
	Stock.Take(data, id, os.time())
	Economy.MarkDirty(player)
	return true
end

function GearService.BuyJars(player)
	return GearService.BuySupply(player, "Jar")
end

function GearService.Buy(player, id)
	if not isAtNettie(player) or Economy.Refused(player, "Nettie") then
		return false
	end
	return Economy.BuyGear(player, id)
end

-- Batoh od Nettie: obyčejný kus, s každým dalším levelem umí ušít lepší.
function GearService.BuyPack(player, base)
	local data, info = PlayerData.Get(player), type(base) == "string" and Equipment.Bases[base]
	if not data or not info or info.Kind ~= "Pack" or not isAtNettie(player) or Economy.Refused(player, "Nettie") then
		return false
	end
	local cost = Equipment.PackCost(base)
	if data.Level < info.Level or Stock.Left(data, base, os.time()) <= 0 then
		return false
	elseif data.Coins < cost then
		Economy.Popup(player, "You need " .. (cost - data.Coins) .. " more coins", "warn")
		return false
	end
	if not EquipmentService.Give(player, Equipment.Roll({ Base = base, Level = math.max(info.Level, data.Level), Luck = 0 })) then
		return false
	end
	data.Coins -= cost
	Stock.Take(data, base, os.time())
	Economy.MarkDirty(player)
	return true
end

function GearService.Run()
	for _, prompt in ipairs(CollectionService:GetTagged("GearPrompt")) do
		prompt.Triggered:Connect(function(player)
			if EquipmentService.Starter(player, "Pack") then
				return -- první batoh si hráč ušije sám
			end
			if not Economy.Refused(player, "Nettie") then
				Remotes.Effect:FireClient(player, "OpenGear")
			end
		end)
	end
	while true do
		task.wait(TICK)
		for _, player in ipairs(Players:GetPlayers()) do
			update(player)
		end
	end
end

return GearService
