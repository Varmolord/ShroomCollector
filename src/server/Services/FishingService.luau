-- Rybaření na serveru: nahození, záběr, zdolávání, prut v ruce a Finnův obchod.
-- Průběh vidí všichni (Ui/FishingFx), vlastní souboj s rybou si hraje klient (Ui/FishingGame).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Fishing = require(Modules:WaitForChild("Fishing"))
local Payout = require(Modules:WaitForChild("Payout"))
local Progression = require(Modules:WaitForChild("Progression"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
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

---------------------------------------------------------------- průběh
local function stop(player, reason, info)
	if sessions[player] then
		sessions[player] = nil
		putAway(player)
		info = info or {}
		info.Reason = reason
		tell("End", player, info)
	end
end
FishingService.Stop = stop

function FishingService.State(player)
	return sessions[player] and sessions[player].State
end

function FishingService.Cast(player, spot)
	local root, data = rootOf(player), PlayerData.Get(player)
	local rod = data and Fishing.BestRod(data.Owned)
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
	if Economy.BackpackCount(data) >= Progression.BackpackSize(data.Upgrades, data.Owned) then
		Economy.Popup(player, "Your backpack is full. Sell something first", "warn")
		return false
	end
	spot = Vector3.new(spot.X, WorldMap.WaterLevel, spot.Z)
	local wait = Fishing.BiteMin + math.random() * (Fishing.BiteMax - Fishing.BiteMin)
	sessions[player] = { State = "Wait", Spot = spot, Start = root.Position, Zone = zone, Rod = rod, At = os.clock() + 1 + wait / rod.Speed }
	takeOut(player, rod)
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
		session.Fish = Fishing.Roll(session.Zone.Id, session.Rod.Luck, math.random())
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
	local size, value, share = Fishing.Weigh(fish.Id, session.Zone.Id, math.random())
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
	return nearFinn(player) and Economy.BuyRod(player, id)
end

function FishingService.Sell(player)
	if not nearFinn(player) then
		return false
	end
	local coins = Economy.SellAll(player, "Fish")
	if coins > 0 then
		Remotes.Effect:FireAllClients("FishSold", { Coins = coins, By = player, Plan = Payout.Plan(coins).Duration })
	end
	return coins > 0
end

function FishingService.Run()
	for _, prompt in ipairs(CollectionService:GetTagged("FishPrompt")) do
		prompt.Triggered:Connect(function(player)
			Remotes.Effect:FireClient(player, "OpenFish")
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
