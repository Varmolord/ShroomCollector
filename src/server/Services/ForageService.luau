-- Keře s plody a věci ležící na zemi (třeba žaludy po veverkách).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local FruitModels = require(Modules:WaitForChild("FruitModels"))
local Items = require(Modules:WaitForChild("Items"))
local Materials = require(Modules:WaitForChild("Materials"))
local Spawning = require(Modules:WaitForChild("Spawning"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))

local ForageService = {}

local HANDFULS = 2 -- kolik hrstí borůvek dá jeden keř
local DROP_SECONDS = 45
local MAX_DROPS = 120

local drops = nil

local function roll(id)
	local item = Items.Get(id)
	return math.random(item.MinValue, item.MaxValue)
end

local function showCollect(player, position, id, value)
	Remotes.Effect:FireClient(player, "Collect", { Position = position, Value = value, Id = id })
end

local function setupBush(bush)
	local prompt = bush:FindFirstChildWhichIsA("ProximityPrompt", true)
	local berries = bush:FindFirstChild("Berries")
	local id = bush:GetAttribute("Item") or "Blueberry"
	if not prompt or not berries or not Items.Get(id) then
		return
	end
	prompt.Triggered:Connect(function(player)
		if not prompt.Enabled then
			return
		end
		local picked = 0
		for _ = 1, HANDFULS do
			local value = roll(id)
			if Economy.Collect(player, id, value) then
				picked += value
			end
		end
		if picked == 0 then
			return -- plný batoh, keř zůstává
		end
		showCollect(player, berries.Position, id, picked)
		prompt.Enabled = false
		berries.Transparency = 1
		task.delay(Spawning.BushRegrow, function()
			berries.Transparency = 0
			prompt.Enabled = true
		end)
	end)
end

-- Položí na zem předmět, který sebere první hráč, co na něj šlápne.
function ForageService.Drop(id, position, seconds)
	if #drops:GetChildren() >= MAX_DROPS then
		drops:GetChildren()[1]:Destroy()
	end
	local item = Items.Get(id)
	local value = roll(id)
	local anchor = Instance.new("Part")
	anchor.Name = id
	anchor.Size = Vector3.new(3.5, 3, 3.5)
	anchor.CFrame = CFrame.new(position + Vector3.new(0, 1.2, 0))
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false

	local creatures = ReplicatedStorage:FindFirstChild("Creatures")
	local template = creatures and creatures:FindFirstChild(id)
	if FruitModels.Has(id) or Materials.Has(id) then
		local model = FruitModels.Has(id) and FruitModels.Create(id) or Materials.Create(id)
		model:PivotTo(CFrame.new(position + Vector3.new(0, 0.8, 0)) * CFrame.Angles(math.random() - 0.5, math.random() * 6, math.random() - 0.5))
		model.Parent = anchor
	elseif template then
		local model = template:Clone()
		model:PivotTo(CFrame.new(position + Vector3.new(0, 0.35, 0)) * CFrame.Angles(math.rad(75), math.random() * 6, 0))
		model.Parent = anchor
	else
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.new(1, 1, 1)
		ball.CFrame = CFrame.new(position + Vector3.new(0, 0.5, 0))
		ball.Color = item.CapColor
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanQuery = false
		ball.Parent = anchor
	end

	local taken = false
	anchor.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and not taken and Economy.Collect(player, id, value) then
			taken = true
			showCollect(player, anchor.Position, id, value)
			anchor:Destroy()
		end
	end)
	anchor.Parent = drops
	task.delay(seconds or DROP_SECONDS, function()
		anchor:Destroy()
	end)
end

function ForageService.Start()
	drops = Instance.new("Folder")
	drops.Name = "Drops"
	drops.Parent = workspace
	for _, bush in ipairs(CollectionService:GetTagged("BerryBush")) do
		setupBush(bush)
	end
end

return ForageService
