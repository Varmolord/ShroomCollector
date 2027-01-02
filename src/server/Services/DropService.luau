-- Věci, které hráč sám vyhodí z batohu. Leží na zemi v hromádce a sebrat je může kdokoli. Jak vypadají, kreslí klient (Ui/DropFx).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local Sale = require(Modules:WaitForChild("Sale"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local DeathService = require(script.Parent:WaitForChild("DeathService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local DropService = {}

DropService.Seconds = 5 * 60 -- jak dlouho hromádka vydrží
DropService.Most = 8 -- kolik hromádek může mít jeden hráč na zemi
DropService.Ahead = 4

local folder = nil
local piles = {} -- [hráč podle UserId] = kolik jich leží

-- "Apple,5;Red,2": co v hromádce je, aby to klient mohl nakreslit.
function DropService.Encode(bag)
	local list = {}
	for id, entry in pairs(bag) do
		table.insert(list, id .. "," .. entry.Count)
	end
	table.sort(list)
	return table.concat(list, ";")
end

local function nameOf(bag)
	local id, entry = next(bag)
	if not id then
		return ""
	elseif next(bag, id) then
		local count = 0
		for _, item in pairs(bag) do
			count += item.Count
		end
		return count .. " items"
	end
	return (entry.Count > 1 and entry.Count .. "x " or "") .. Items.Get(id).Name
end

local function groundAhead(character, root)
	local look = root.CFrame.LookVector
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, folder }
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
	-- Za zeď se nic neháže.
	local wall = workspace:Raycast(root.Position, flat * (DropService.Ahead + 1), params)
	local ahead = wall and math.max(0, (wall.Position - root.Position).Magnitude - 1.5) or DropService.Ahead
	local hit = workspace:Raycast(root.Position + flat * ahead + Vector3.new(0, 2, 0), Vector3.new(0, -60, 0), params)
	return hit and hit.Position or root.Position - Vector3.new(0, 3, 0)
end

local function place(player, bag, position, from)
	local owner = player.UserId
	local base = Instance.new("Part")
	base.Name = "Dropped"
	base.Size = Vector3.new(2, 1.6, 2)
	base.CFrame = CFrame.new(position + Vector3.new(0, 0.8, 0))
	base.Transparency = 1
	base.Anchored, base.CanCollide, base.CanTouch, base.CanQuery = true, false, false, false
	base:SetAttribute("Items", DropService.Encode(bag))
	base:SetAttribute("From", from)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = nameOf(bag)
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = base

	local gone = false
	local function remove()
		if not gone then
			gone = true
			piles[owner] = math.max(0, (piles[owner] or 1) - 1)
			if piles[owner] == 0 then
				piles[owner] = nil
			end
			base:Destroy()
		end
	end
	prompt.Triggered:Connect(function(finder)
		if gone or not next(bag) then
			return
		end
		local taken, left = DeathService.Empty(finder, bag)
		if taken == 0 then
			Economy.Popup(finder, "Your backpack is full. Make some room first", "warn")
			return
		end
		Remotes.Effect:FireClient(finder, "Collect", { Position = base.CFrame.Position, Value = 0 })
		if left == 0 then
			remove()
		else
			Economy.Popup(finder, "Only " .. taken .. " fit in your backpack", "info")
			prompt.ObjectText = nameOf(bag)
			base:SetAttribute("Items", DropService.Encode(bag))
		end
	end)
	base.Parent = folder
	CollectionService:AddTag(base, "Dropped")
	piles[owner] = (piles[owner] or 0) + 1
	task.delay(DropService.Seconds, remove)
	return base, prompt
end

-- list = { [id] = počet }. Všechno spadne na jednu hromádku. Vrací true, když hráč něco opravdu vyhodil.
function DropService.Drop(player, list)
	local data, picks = PlayerData.Get(player), Sale.Picks(list)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not picks or not root or not humanoid or humanoid.Health <= 0 then
		return false
	end
	if (piles[player.UserId] or 0) >= DropService.Most then
		Economy.Popup(player, "You already have a lot of things on the ground. Pick some up first", "warn")
		return false
	end
	local bag = {}
	for id, count in pairs(picks) do
		local entry = data.Inventory[id]
		if entry and Items.Get(id) then
			count = math.min(count, entry.Count)
			local value, hot = Economy.Take(player, id, count, true)
			bag[id] = { Count = count, Value = value, Hot = hot }
		end
	end
	if not next(bag) then
		return false
	end
	return true, place(player, bag, groundAhead(character, root), root.Position), bag
end

function DropService.Start()
	folder = Instance.new("Folder")
	folder.Name = "Dropped"
	folder.Parent = workspace
end

return DropService
