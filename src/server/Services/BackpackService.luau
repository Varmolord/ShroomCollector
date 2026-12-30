-- Připne hráčům na záda batoh podle jejich vylepšení. Dělá to server, aby ho viděli i ostatní.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Backpacks = require(Modules:WaitForChild("Backpacks"))
local Progression = require(Modules:WaitForChild("Progression"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local BackpackService = {}

local worn = setmetatable({}, { __mode = "k" }) -- [player] = { Key, Character }

-- Co má mít hráč na zádech: modely a o kolik je batoh nafouklý.
function BackpackService.Describe(data)
	local item = Backpacks.For(data.Upgrades)
	local full = Backpacks.Fullness(Economy.BackpackCount(data), Progression.BackpackSize(data.Upgrades, data))
	return item, Equipment.Worn(data, "Pack") ~= nil, full
end

local function attach(torso, model, template, scale)
	-- Záda jsou na straně +Z trupu, batoh je postavený stejně.
	local back = torso.CFrame * CFrame.new(0, 0, torso.Size.Z / 2 - 0.05)
	for _, source in ipairs(template:GetChildren()) do
		if source:IsA("BasePart") then
			local part = source:Clone()
			part.Size = source.Size * scale
			part.CFrame = back * CFrame.new(source.CFrame.Position * scale) * source.CFrame.Rotation
			part.Anchored, part.Massless = false, true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = torso, part
			weld.Parent = part
			part.Parent = model
		end
	end
end

function BackpackService.Update(player)
	local data = PlayerData.Get(player)
	local character = player.Character
	local folder = ReplicatedStorage:FindFirstChild("Backpacks")
	local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
	if not data or not folder or not torso or not character.Parent then
		return
	end
	local item, trail, full = BackpackService.Describe(data)
	local key = item.Model .. (trail and "+" or "") .. full
	local before = worn[player]
	local old = character:FindFirstChild("ShroomPack")
	if old and before and before.Character == character and before.Key == key then
		return
	end
	local template = folder:FindFirstChild(item.Model)
	if not template then
		return
	end
	local model = Instance.new("Model")
	model.Name = "ShroomPack"
	local size = math.clamp(torso.Size.X / 2, 0.7, 1.4)
	attach(torso, model, template, size * (1 + 0.04 * full))
	local roll = trail and folder:FindFirstChild(Backpacks.Trail)
	if roll then
		attach(torso, model, roll, size * (1 + 0.04 * full))
	end
	if old then
		old:Destroy()
	end
	model.Parent = character
	worn[player] = { Key = key, Character = character, Model = item.Model }
	if before and before.Model ~= item.Model then
		Remotes.Effect:FireClient(player, "NewPack")
		Economy.Popup(player, "New backpack: " .. item.Name .. "!", "good")
	end
end

function BackpackService.Start()
	Economy.OnFlush(BackpackService.Update)
	local function follow(player)
		player.CharacterAppearanceLoaded:Connect(function()
			task.wait(0.2) -- trup má po načtení vzhledu konečnou velikost
			worn[player] = worn[player] and { Model = worn[player].Model }
			BackpackService.Update(player)
		end)
	end
	Players.PlayerAdded:Connect(follow)
	for _, player in ipairs(Players:GetPlayers()) do
		follow(player)
	end
end

return BackpackService
