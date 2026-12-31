-- Nákupy za Robux: vydání zboží, dárek VIP, vzhled a druhá class. Co se prodává, je v Premium.
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Classes = require(Modules:WaitForChild("Classes"))
local Premium = require(Modules:WaitForChild("Premium"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ClassService = require(script.Parent:WaitForChild("ClassService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local PremiumService = {}

local DAY = 24 * 60 * 60
local RECEIPTS = 80 -- kolik posledních nákupů si hra pamatuje, aby žádný nevydala dvakrát
local VILLAGE = WorldMap.HubRadius + 30

---------------------------------------------------------------- co hráč vlastní
-- Vydá pety z passů, na které hráč ještě nárok nevyužil.
local function claimPets(player, data)
	for _, item in ipairs(Premium.In("Pet")) do
		if Economy.HasPass(player, item.Id) and not data.Claimed[item.Id] then
			data.Claimed[item.Id] = true
			data.PetSerial += 1
			local stats = {}
			for index, stat in ipairs(item.Stats) do
				stats[index] = { stat[1], stat[2] }
			end
			local pet = { Kind = item.Pet, Skin = item.Skin, Level = 1, XP = 0, Stats = stats }
			data.Pets["p" .. data.PetSerial] = pet
			if #data.PetsOut == 0 then
				data.PetsOut = { "p" .. data.PetSerial }
			end
			Remotes.Effect:FireClient(player, "EggHatch", { Pet = pet, Bought = true })
			Economy.MarkDirty(player)
		end
	end
end

function PremiumService.Gift(player, data, now)
	if not Economy.HasPass(player, "Vip") or math.floor(now / DAY) <= data.GiftDay then
		return false
	end
	data.GiftDay = math.floor(now / DAY)
	data.Dust += Premium.Gift.Dust
	Economy.AddSupply(player, "Slime", Premium.Gift.Slime)
	Economy.Popup(player, "Your daily VIP gift: " .. Premium.Gift.Dust .. " magic dust and " .. Premium.Gift.Slime .. " " .. Supplies.List.Slime.Name:lower(), "good")
	Economy.MarkDirty(player)
	return true
end

-- Promítne passy a vzhled na hráče. Volá se po každé změně jeho dat.
function PremiumService.Apply(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	claimPets(player, data)
	PremiumService.Gift(player, data, os.time())
	local function set(name, value)
		if player:GetAttribute(name) ~= value then
			player:SetAttribute(name, value)
		end
	end
	set("SecondPet", Economy.HasPass(player, "SecondPet") or nil)
	set("Vip", Economy.HasPass(player, "Vip") or nil)
	for _, slot in ipairs({ "Trail", "Aura" }) do
		local id = data.Looks[slot]
		set("Look" .. slot, id and id ~= "" and Economy.HasPass(player, id) and id or nil)
	end
end

-- Nasadí koupený vzhled, nebo ho sundá, když už ho hráč má na sobě.
function PremiumService.Look(player, id)
	local data = PlayerData.Get(player)
	local item = type(id) == "string" and Premium.Get(id)
	if not data or not item or item.Tab ~= "Trail" and item.Tab ~= "Aura" or not Economy.HasPass(player, id) then
		return false
	end
	data.Looks[item.Tab] = data.Looks[item.Tab] ~= id and id or ""
	Economy.MarkDirty(player)
	return true
end

---------------------------------------------------------------- nákupy
function PremiumService.GivePass(player, item)
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	Economy.SetPass(player, item.Id, true)
	if item.Tab == "Trail" or item.Tab == "Aura" then
		data.Looks[item.Tab] = item.Id
	end
	Economy.Popup(player, "Thank you! " .. item.Name .. " is yours", "good")
	Economy.MarkDirty(player)
	return true
end

function PremiumService.GiveProduct(player, item)
	local data = PlayerData.Get(player)
	if item.Supply then
		data.Supplies[item.Supply] = (data.Supplies[item.Supply] or 0) + item.Count -- koupené se nesmí ztratit ani přes strop
		Economy.Popup(player, "Thank you! " .. item.Name .. " is in your supplies. Add it to any campfire", "good")
		Economy.MarkDirty(player)
		return
	end
	data.Rolls += item.Rolls
	Economy.Popup(player, "Thank you! You have " .. data.Rolls .. " class roll" .. (data.Rolls == 1 and "" or "s"), "good")
	Economy.MarkDirty(player)
end

-- Roblox volá tak dlouho, dokud nákup nepotvrdíme. Potvrdí se až ve chvíli, kdy je vydané zboží opravdu uložené.
function PremiumService.Receipt(player, receipt)
	local data = player and PlayerData.Get(player)
	local item = Premium.Find(receipt.ProductId, true)
	if not data or not item then
		return false
	end
	local key = tostring(receipt.PurchaseId)
	if not table.find(data.Receipts, key) then
		PremiumService.GiveProduct(player, item)
		table.insert(data.Receipts, key)
		if #data.Receipts > RECEIPTS then
			table.remove(data.Receipts, 1)
		end
	end
	return PlayerData.Save(player) == true
end

-- Ve Studiu jde vyzkoušet i zboží, které ještě nemá číslo. Ve hře tahle cesta nefunguje.
function PremiumService.Test(player, id)
	local item = type(id) == "string" and Premium.Get(id)
	if not RunService:IsStudio() or not item or Premium.Number(id) then
		return false
	end
	if item.Product then
		PremiumService.GiveProduct(player, item)
		return true
	end
	return PremiumService.GivePass(player, item)
end

---------------------------------------------------------------- druhá class
-- Prohodí obě classy. Jde to jen ve vesnici, aby se nedalo přepínat uprostřed boje.
function PremiumService.SwapClass(player)
	local data = PlayerData.Get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not data or data.SecondClass == "" or not Economy.HasPass(player, "SecondClass") or not root then
		return false
	end
	local position = root.Position
	if position.Y > 1000 or position.X ^ 2 + position.Z ^ 2 > VILLAGE ^ 2 then
		Economy.Popup(player, "You can switch your class only in the village", "warn")
		return false
	end
	data.Class, data.SecondClass = data.SecondClass, data.Class
	ClassService.Rest(player)
	Economy.Popup(player, "You are a " .. Classes.Get(data.Class).Name .. " now!", "good")
	Economy.MarkDirty(player)
	return true
end

-- Smí hráč kupovat náhodné věci? V některých zemích ne. Když se to nepodaří zjistit, radši ne.
function PremiumService.CheckPolicy(player)
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	local allowed = ok and type(policy) == "table" and policy.ArePaidRandomItemsRestricted == false
	player:SetAttribute("PaidRolls", allowed or nil)
	return allowed
end

function PremiumService.Open(player)
	PremiumService.CheckPolicy(player)
	for _, item in ipairs(Premium.List) do
		local number = not item.Product and Premium.Number(item.Id)
		for _ = 1, number and 3 or 0 do
			local ok, owned = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, number)
			end)
			if ok then
				if owned and PlayerData.Get(player) then
					Economy.SetPass(player, item.Id, true)
				end
				break
			end
			task.wait(2)
		end
	end
end

function PremiumService.Start(players)
	Economy.OnFlush(PremiumService.Apply)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, number, purchased)
		local item = purchased and Premium.Find(number, false)
		if item then
			PremiumService.GivePass(player, item)
		end
	end)
	MarketplaceService.ProcessReceipt = function(receipt)
		local granted = PremiumService.Receipt(players:GetPlayerByUserId(receipt.PlayerId), receipt)
		return granted and Enum.ProductPurchaseDecision.PurchaseGranted or Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return PremiumService
