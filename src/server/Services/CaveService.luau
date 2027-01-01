-- Jeskyně na serveru: vchody, kokony, žíly s drahokamy a truhla, kterou hlídá strážce.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Caves = require(Modules:WaitForChild("Caves"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ChestService = require(script.Parent:WaitForChild("ChestService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local EnemyService = require(script.Parent:WaitForChild("EnemyService"))
local HouseService = require(script.Parent:WaitForChild("HouseService"))
local JobService = require(script.Parent:WaitForChild("JobService"))
local PartyService = require(script.Parent:WaitForChild("PartyService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local CaveService = {}

CaveService.ChestAgain = 45 * 60 -- jak dlouho hráč čeká na další poklad ze stejné jeskyně
CaveService.CocoonAgain = 20 * 60
CaveService.VeinAgain = 240

function CaveService.Enter(player, id, outside)
	local cave, data = Caves.List[id], PlayerData.Get(player)
	if not cave or not data then
		return false
	end
	if data.Level < cave.Level then
		Economy.Popup(player, "It is too dangerous in there. Come back at level " .. cave.Level, "warn")
		return false
	end
	PartyService.Call(player, cave.Name, cave.Level, function(other)
		HouseService.Send(other, Caves.Inside(id), cave.Name, outside)
	end)
	return HouseService.Send(player, Caves.Inside(id), cave.Name, outside)
end

-- Čeká hráč ještě? key = co si vzal, seconds = za jak dlouho se to obnoví.
local function waiting(data, key, seconds)
	local left = data.Chests[key] and data.Chests[key] + seconds - os.time() or 0
	return left > 0 and left or nil
end

local function minutes(seconds)
	return math.max(1, math.ceil(seconds / 60)) .. " min"
end

function CaveService.OpenChest(player, id, random)
	local data = PlayerData.Get(player)
	if not data or not Caves.List[id] then
		return false
	end
	if EnemyService.GuardianAlive(id) then
		Economy.Popup(player, "Not while the guardian is watching. Chase it away first", "warn")
		return false
	end
	local left = waiting(data, id, CaveService.ChestAgain)
	if left then
		Economy.Popup(player, "The chest is empty. New treasure in " .. minutes(left), "info")
		return false
	end
	if not ChestService.Reward(player, 2, random) then
		return false
	end
	data.Chests[id] = os.time()
	Remotes.Effect:FireClient(player, "ChestOpen", { Position = Caves.Chest(id).Position })
	return true
end

-- V kokonu je cestovatel, zásoby, nebo jen zlý pavouk.
function CaveService.OpenCocoon(player, id, index, random)
	random = random or math.random
	local data = PlayerData.Get(player)
	local spot = data and Caves.Cocoons[id] and Caves.Cocoons[id][index]
	if not spot then
		return false
	end
	local key = id .. "Cocoon" .. index
	local left = waiting(data, key, CaveService.CocoonAgain)
	if left then
		Economy.Popup(player, "Only empty silk is left in here", "info")
		return false
	end
	data.Chests[key] = os.time()
	local roll = random()
	Remotes.Effect:FireClient(player, "CocoonOpen", { Position = Caves.Point(id, spot) })
	if roll < 0.3 then
		EnemyService.Ambush(id, "CaveSpider", Caves.Point(id, spot))
		Economy.Popup(player, "It was a trap! Angry spiders jump out", "warn")
	elseif roll < 0.65 then
		local coins = 25 + data.Level * 14
		Economy.AddCoins(player, coins)
		Economy.AddXP(player, 20 + data.Level * 6)
		Economy.Popup(player, "You freed a lost traveller! He gives you " .. coins .. " coins", "good")
	else
		local count = 2 + math.floor(random() * 3)
		Economy.AddSupply(player, "Rope", count)
		Economy.Popup(player, "Strong silk! You twist it into " .. count .. "x rope", "good")
	end
	return true
end

function CaveService.Mine(player, random)
	random = random or math.random
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	if not Equipment.Worn(data, "Pickaxe") then
		Economy.Popup(player, "You need a pickaxe for this", "warn")
		return false
	end
	local id = random() < 0.35 and "Gem" or "Nails"
	local count = id == "Gem" and 1 or 3
	if Economy.AddSupply(player, id, count) == 0 then
		Economy.Popup(player, "You can't carry any more of that", "warn")
		return false
	end
	Economy.AddXP(player, 15 + data.Level * 3)
	JobService.Add(player, "Mining", 25)
	Economy.Popup(player, "+" .. count .. " " .. Supplies.List[id].Name:lower(), "good")
	return true
end

function CaveService.Start()
	for _, prompt in ipairs(CollectionService:GetTagged("CavePrompt")) do
		prompt.Triggered:Connect(function(player)
			CaveService.Enter(player, prompt:GetAttribute("Cave"), prompt:GetAttribute("Outside"))
		end)
	end
	for _, prompt in ipairs(CollectionService:GetTagged("CaveChestPrompt")) do
		prompt.Triggered:Connect(function(player)
			CaveService.OpenChest(player, prompt:GetAttribute("Cave"))
		end)
	end
	for _, prompt in ipairs(CollectionService:GetTagged("CocoonPrompt")) do
		prompt.Triggered:Connect(function(player)
			CaveService.OpenCocoon(player, prompt:GetAttribute("Cave"), prompt:GetAttribute("Index"))
		end)
	end
	for _, prompt in ipairs(CollectionService:GetTagged("VeinPrompt")) do
		local model = prompt.Parent.Parent
		prompt.Triggered:Connect(function(player)
			if not prompt.Enabled or not CaveService.Mine(player) then
				return
			end
			-- Vytěžená žíla potemní a po čase znovu doroste.
			prompt.Enabled = false
			local function show(visible)
				for _, item in ipairs(model:GetChildren()) do
					if item:GetAttribute("Joint") == "Gem" then
						item.Transparency = visible and 0 or 1
					end
				end
				prompt.Enabled = visible
			end
			show(false)
			Remotes.Effect:FireAllClients("Mined", { Position = prompt.Parent.Position })
			task.delay(CaveService.VeinAgain, show, true)
		end)
	end
end

return CaveService
