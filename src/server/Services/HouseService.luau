-- Dveře domů: přenesou hráče dovnitř a zase zpátky k domu, ze kterého přišel. V posteli a u krbu si odpočine.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Places = require(Modules:WaitForChild("Places"))
local Interiors = require(Modules:WaitForChild("Interiors"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local HouseService = {}

local FADE = 0.35 -- než se hráč přenese, obrazovka stihne ztmavnout

local back = setmetatable({}, { __mode = "k" }) -- [hráč] = kam se vrátí
local moving = setmetatable({}, { __mode = "k" })

local function send(player, target, title)
	if moving[player] or not player.Character then
		return false
	end
	moving[player] = true
	Remotes.Effect:FireClient(player, "Door", { Title = title })
	task.delay(FADE, function()
		moving[player] = nil
		-- Místnost je daleko, musí se hráči nejdřív načíst.
		pcall(function()
			player:RequestStreamAroundAsync(target.Position, 2)
		end)
		if player.Character then
			player.Character:PivotTo(target)
		end
	end)
	return true
end

-- Přenese hráče kamkoli dovnitř a zapamatuje si, kam se pak vrátí.
function HouseService.Send(player, target, title, outside)
	back[player] = outside
	return send(player, target, title)
end

-- Přenese hráče na jiné místo venku (tunely mezi kraji).
function HouseService.Move(player, target, title)
	return send(player, target, title)
end

function HouseService.Enter(player, room, outside)
	if not Interiors.Rooms[room] then
		return false
	end
	-- Zamčeno: bez klíče se dovnitř nesmí.
	local key = Interiors.Rooms[room].Key
	local data = key and PlayerData.Get(player)
	if key and not (data and data.Inventory[key]) then
		Economy.Popup(player, "Locked. The keyhole has a tiny snail carved around it", "warn")
		return false
	end
	return HouseService.Go(player, room, outside)
end

-- Dovnitř bez ptaní na klíč (zámek už řeší BurglaryService).
function HouseService.Go(player, room, outside)
	back[player] = outside
	return send(player, Interiors.Inside(room), Interiors.Rooms[room].Name)
end

-- Locked(hráč, nabídka) vrací true, když si dveře vzal na starost zámek. Left(hráč) se volá při odchodu z domu.
HouseService.Locked, HouseService.Left = nil, nil

function HouseService.Leave(player)
	if HouseService.Left then
		HouseService.Left(player)
	end
	return send(player, back[player] or Places.HomeFrame())
end

function HouseService.Start()
	for _, prompt in ipairs(CollectionService:GetTagged("DoorPrompt")) do
		prompt.Triggered:Connect(function(player)
			local room = prompt:GetAttribute("Room")
			if HouseService.Locked and HouseService.Locked(player, prompt) then
				return
			elseif room then
				HouseService.Enter(player, room, prompt:GetAttribute("Outside"))
			else
				HouseService.Leave(player)
			end
		end)
	end
	-- Kladkový výtah ve vesničce v korunách.
	for _, prompt in ipairs(CollectionService:GetTagged("LiftPrompt")) do
		prompt.Triggered:Connect(function(player)
			HouseService.Move(player, prompt:GetAttribute("Target"), "Rope lift")
		end)
	end
	for _, prompt in ipairs(CollectionService:GetTagged("ShopPrompt")) do
		prompt.Triggered:Connect(function(player)
			if not Economy.Refused(player, "Mabel") then
				Remotes.Effect:FireClient(player, "OpenShop")
			end
		end)
	end
	for _, prompt in ipairs(CollectionService:GetTagged("RestPrompt")) do
		prompt.Triggered:Connect(function(player)
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				humanoid.Health = humanoid.MaxHealth
				Economy.Popup(player, "You feel rested. Health restored", "good")
			end
		end)
	end
end

return HouseService
