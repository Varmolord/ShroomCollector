-- Rybaření na serveru: nahození, záběr, zdolávání, prut v ruce a Finnův obchod.
-- Průběh vidí všichni (Ui/FishingFx), vlastní souboj s rybou si hraje klient (Ui/FishingGame).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Auras = require(Modules:WaitForChild("Auras"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Fishing = require(Modules:WaitForChild("Fishing"))
local Professions = require(Modules:WaitForChild("Professions"))
local Payout = require(Modules:WaitForChild("Payout"))
local Progression = require(Modules:WaitForChild("Progression"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Stock = require(Modules:WaitForChild("Stock"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local JobService = require(script.Parent:WaitForChild("JobService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local FishingService = {}

local TICK = 0.1
local TALK_DISTANCE = 40
local ARM_ANGLE = math.rad(75)

local sessions = {} -- [hráč] = { State, Spot, Start, Zone, Rod, At, Fish }

local function rootOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root and humanoid and humanoid.Health > 0 and root or nil
end

local function tell(phase, player, info)
	info = info or {}
	info.Phase, info.Player = phase, player
	Remotes.Effect:FireAllClients("Fishing", info)
end

---------------------------------------------------------------- prut v ruce
local function putAway(player)
	local character = player.Character
	local model = character and character:FindFirstChild("ShroomRod")
	if model then
		local joint, rest = model:FindFirstChild("Shoulder"), model:GetAttribute("Rest")
		if joint and joint.Value and rest then
			joint.Value.C0 = rest
		end
		model:Destroy()
	end
end

local function takeOut(player, rod)
	putAway(player)
	local character = player.Character
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local template = icons and icons:FindFirstChild(rod.Model)
	local upper = character and character:FindFirstChild("RightUpperArm")
	local torso = character and character:FindFirstChild("Torso")
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	local shoulder = upper and upper:FindFirstChild("RightShoulder") or torso and torso:FindFirstChild("Right Shoulder")
	if not template or not hand then
		return
	end
	local model = Instance.new("Model")
	model.Name = "ShroomRod"
	model:SetAttribute("Look", rod.Model)
	-- Ruka se natáhne před tělo. Starší postavy (R6) mají rameno pootočené, proto jiná osa.
	if shoulder and shoulder:IsA("Motor6D") then
		model:SetAttribute("Rest", shoulder.C0)
		local link = Instance.new("ObjectValue")
		link.Name, link.Value, link.Parent = "Shoulder", shoulder, model
		shoulder.C0 *= upper and CFrame.Angles(ARM_ANGLE, 0, 0) or CFrame.Angles(0, 0, ARM_ANGLE)
	end
	local grip = CFrame.new(0, hand.Name == "RightHand" and -0.1 or -0.95, 0) * CFrame.Angles(math.rad(-140), 0, 0)
	for _, source in ipairs(template:GetChildren()) do
		if source:IsA("BasePart") then
			local part = source:Clone()
			part.Anchored, part.Massless = false, true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1, weld.C0 = hand, part, grip * source.CFrame
			weld.Parent = part
			part.Parent = model
		end
	end
	local tip = Instance.new("Attachment")
	tip.Name = "RodTip"
	tip.CFrame = grip * CFrame.new(0, 7.4, 0)
	tip.Parent = hand
	model.Destroying:Connect(function()
		tip:Destroy()
	end)
	model.Parent = character
end

-- Prut je vidět po celou dobu, co ho hráč drží, nejen při rybaření.
function FishingService.Carry(player)
	local data, character = PlayerData.Get(player), player.Character
	local rod = data and data.Hand == "Rod" and Equipment.Rod(data) or nil
	local model = character and character:FindFirstChild("ShroomRod")
	if (model and model:GetAttribute("Look")) ~= (rod and rod.Model) then
		if rod and character:FindFirstChild("HumanoidRootPart") then
			takeOut(player, rod)
		else
			putAway(player)
		end
	end
end

---------------------------------------------------------------- průběh
local function stop(player, reason, info)
	if sessions[player] then
		sessions[player] = nil
		info = info or {}
		info.Reason = reason
		tell("End", player, info)
	end
end
FishingService.Stop = stop

function FishingService.State(player)
	return sessions[player] and sessions[player].State
end

-- Má hráč tuhle návnadu u sebe? Vrací její pravidla.
function FishingService.HasBait(data, id)
	local rules = type(id) == "string" and Fishing.BaitFor(id)
	local has = id == "Slime" and data.Slime > 0 or id ~= "Slime" and data.Inventory[id] ~= nil
	return has and rules or nil
end

function FishingService.Cast(player, spot)
	local root, data = rootOf(player), PlayerData.Get(player)
	local rod = data and data.Hand == "Rod" and Equipment.Rod(data) -- rybaří jen ten, kdo prut drží
	if sessions[player] or not root or not rod or player:GetAttribute("Bubble") or typeof(spot) ~= "Vector3" or spot.X ~= spot.X or spot.Z ~= spot.Z then
		return false
	end
	if not Fishing.CanCast(root.Position, spot, WorldMap.Height, WorldMap.WaterLevel) then
		return false
	end
	local zone = WorldMap.ZoneAt(spot.X, spot.Z)
	if not Economy.MeetsZone(player, zone) then
		return false
	end
	if Economy.BackpackCount(data) >= Progression.BackpackSize(data.Upgrades, data) then
		Economy.Popup(player, "Your backpack is full. Sell something first", "warn")
		return false
	end
	spot = Vector3.new(spot.X, WorldMap.WaterLevel, spot.Z)
	-- Návnada se spotřebuje při každém nahození. Když dojde poslední, chytá se dál bez ní.
	local bait = player:GetAttribute("Bait")
	local rules = bait and FishingService.HasBait(data, bait)
	if rules then
		if bait == "Slime" then
			Economy.AddSupply(player, "Slime", -1)
		else
			Economy.TakeOne(player, bait)
		end
		if not FishingService.HasBait(data, bait) then
			player:SetAttribute("Bait", nil)
		end
	elseif bait then
		bait = nil
		player:SetAttribute("Bait", nil)
	end
	local wait = Fishing.BiteMin + math.random() * (Fishing.BiteMax - Fishing.BiteMin)
	sessions[player] = { State = "Wait", Spot = spot, Start = root.Position, Zone = zone, Rod = rod, Bait = bait, At = os.clock() + 1 + wait / (rod.Speed * (rules and rules.Speed or 1)) }
	FishingService.Carry(player)
	tell("Cast", player, { Spot = spot, Ice = WorldMap.IsFrozen(spot.X, spot.Z) })
	return true
end

-- Jeden krok jedné výpravy. Vrátí false, když skončila.
function FishingService.Step(player, now)
	local session = sessions[player]
	local root = rootOf(player)
	if not session then
		return false
	elseif not root or player:GetAttribute("Bubble") or (root.Position - session.Start).Magnitude > Fishing.MaxWalk then
		stop(player, "left")
		return false
	elseif session.State == "Wait" and now >= session.At then
		session.State, session.At = "Bite", now + Fishing.BiteWindow
		session.Fish = Fishing.Roll(session.Zone.Id, session.Rod.Luck + Professions.Bonus(PlayerData.Get(player), "Fishing") + ((Auras.Active(player) or {}).Luck or 0), math.random(), session.Bait, math.random())
		tell("Bite", player)
	elseif session.State == "Bite" and now >= session.At + 0.3 then -- rezerva na zpoždění sítě
		stop(player, "late")
		return false
	elseif session.State == "Reel" and now >= session.At + Fishing.ReelLimit then
		stop(player, "lost")
		return false
	end
	return true
end

-- Hráč zasekl. Vrátí, jak silně bude ryba bojovat (jakou chytil, se dozví až na břehu).
function FishingService.Hook(player)
	local session = sessions[player]
	if not session then
		return false
	elseif session.State == "Wait" then
		stop(player, "early")
		return false
	elseif session.State ~= "Bite" then
		return false
	end
	session.State, session.At = "Reel", os.clock()
	tell("Reel", player)
	return Fishing.Fish[session.Fish].Fight
end

function FishingService.Land(player, caught)
	local session = sessions[player]
	if not session or session.State ~= "Reel" then
		return false
	end
	local fish = Fishing.Fish[session.Fish]
	if caught ~= true or os.clock() - session.At < Fishing.FastestReel(fish.Fight) then
		stop(player, "lost")
		return false
	end
	local size, value, share = Fishing.Weigh(fish.Id, session.Zone.Id, math.random(), session.Bait ~= nil and Fishing.BaitFor(session.Bait).Big)
	value = math.floor(value * (session.Rod.Value or 1) + 0.5)
	if not Economy.Collect(player, fish.Id, value) then
		stop(player, "lost")
		return false
	end
	local data = PlayerData.Get(player)
	local before = data.Fish[fish.Id]
	local record = before == nil or size > before
	if record then
		data.Fish[fish.Id] = size
		Economy.MarkDirty(player)
	end
	JobService.Add(player, "Fishing", 8 + fish.XP * 0.6)
	stop(player, "caught", { Id = fish.Id, Size = size, Value = value, Share = share, Record = before ~= nil and record })
	return true
end

function FishingService.Cancel(player)
	stop(player, "left")
	return true
end

---------------------------------------------------------------- Finn
local function nearFinn(player)
	local root, finn = rootOf(player), WorldMap.Finn
	return root ~= nil and (root.Position.X - finn.X) ^ 2 + (root.Position.Z - finn.Z) ^ 2 < TALK_DISTANCE ^ 2
end

function FishingService.BuyRod(player, id)
	local data, rod = PlayerData.Get(player), type(id) == "string" and Fishing.GetRod(id)
	-- Úplně základní prut má jen Shelby.
	if not data or not rod or rod.Level <= 1 or not nearFinn(player) or Economy.Refused(player, "Finn") then
		return false
	end
	if data.Level < rod.Level then
		Economy.Popup(player, "The " .. rod.Name:lower() .. " needs level " .. rod.Level, "warn")
		return false
	elseif Stock.Left(data, id, os.time()) <= 0 then
		Economy.Popup(player, "Finn: I'm still making the next one", "warn")
		return false
	elseif data.Coins < rod.Cost then
		Economy.Popup(player, "You need " .. (rod.Cost - data.Coins) .. " more coins", "warn")
		return false
	end
	if not EquipmentService.Give(player, Equipment.Roll({ Base = id, Level = data.Level, Luck = 0.5 })) then
		return false
	end
	data.Coins -= rod.Cost
	Stock.Take(data, id, os.time())
	Economy.MarkDirty(player)
	return true
end

-- Hráč si vybral návnadu na příští nahození. Nil = bez návnady.
function FishingService.ChooseBait(player, id)
	local data = PlayerData.Get(player)
	if not data or data.Hand ~= "Rod" or sessions[player] or id ~= nil and not FishingService.HasBait(data, id) then
		return false
	end
	player:SetAttribute("Bait", id)
	return true
end

function FishingService.Sell(player, picks)
	if not nearFinn(player) then
		return false
	end
	local coins = Economy.Sell(player, "Fish", nil, picks)
	if coins > 0 then
		Remotes.Effect:FireAllClients("FishSold", { Coins = coins, By = player, Plan = Payout.Plan(coins).Duration })
	end
	return coins > 0
end

function FishingService.Run()
	Economy.OnFlush(FishingService.Carry)
	for _, prompt in ipairs(CollectionService:GetTagged("FishPrompt")) do
		prompt.Triggered:Connect(function(player)
			if not Economy.Refused(player, "Finn") then
				Remotes.Effect:FireClient(player, "OpenFish")
			end
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		stop(player, "left")
	end)
	while true do
		task.wait(TICK)
		local now = os.clock()
		for player in pairs(table.clone(sessions)) do
			FishingService.Step(player, now)
		end
	end
end

return FishingService
