-- Ovocné stromy: hráči klikáním roztřesou strom a s trochou štěstí z něj něco spadne.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local Spawning = require(Modules:WaitForChild("Spawning"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local ForageService = require(script.Parent:WaitForChild("ForageService"))
local MushroomSpawner = require(script.Parent:WaitForChild("MushroomSpawner"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local FruitTreeService = {}

local SHAKES = { 9, 14 } -- kolik kliknutí strom vydrží, pokaždé jinak
local MIN_CLICK_INTERVAL = 0.08
local CLICK_DISTANCE = 22
local PROMPT_DISTANCE = 12
local DECAY_AFTER = 0.9 -- když hráč přestane klikat, strom se po chvíli uklidní
local DECAY_PER_SECOND = 0.45
local DROP_CHANCE = 0.8
local DROP_COUNT = { 1, 5 }
local RETRY_SECONDS = 2
local GRAVITY = 70
local TICK = 0.1

local active = {}

-- Kolik ovoce spadne. Náhoda se předává zvenku kvůli testům.
function FruitTreeService.Roll(chanceRoll, countRoll)
	if chanceRoll > DROP_CHANCE then
		return 0
	end
	return DROP_COUNT[1] + math.floor(countRoll * (DROP_COUNT[2] - DROP_COUNT[1] + 1) * 0.999)
end

-- Postup třesení po uplynutí dt sekund bez kliknutí.
function FruitTreeService.Decay(progress, idle, dt)
	if idle < DECAY_AFTER then
		return progress
	end
	return math.max(0, progress - DECAY_PER_SECOND * dt)
end

local function setVisible(fruit, visible)
	for _, item in ipairs(fruit:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Transparency = visible and 0 or 1
		end
	end
end

local function dropFruit(tree, fruit, from)
	local base = tree.Base
	local angle, distance = math.random() * math.pi * 2, 4.5 + math.random() * 5
	local x, z = base.X + math.cos(angle) * distance, base.Z + math.sin(angle) * distance
	local ground = MushroomSpawner.GroundAt(x, z)
	if not ground then
		return
	end
	local delay = math.random() * 0.5 -- ať nespadne všechno naráz
	local duration = math.sqrt(2 * math.max(2, from.Y - ground.Y) / GRAVITY)
	task.delay(delay, function()
		if fruit then
			setVisible(fruit, false)
		end
		Remotes.Effect:FireAllClients("FruitFall", { Item = tree.Fruit, From = from, To = ground, Duration = duration })
		task.wait(duration + 0.4) -- 0,4 s poskakování na zemi
		ForageService.Drop(tree.Fruit, ground)
	end)
end

local function finish(tree, player)
	tree.Progress = 0
	tree.Model:SetAttribute("Shake", 0)
	local count = FruitTreeService.Roll(math.random(), math.random())
	if count == 0 then
		tree.ReadyAt = os.clock() + RETRY_SECONDS
		tree.Needed = math.random(SHAKES[1], SHAKES[2])
		Economy.Popup(player, "Nothing fell this time. Try again", "info")
		return
	end

	tree.ReadyAt = os.clock() + Spawning.TreeRegrow
	tree.Prompt.Enabled = false
	for index = 1, count do
		local fruit = tree.Fruits[index]
		local from = fruit and fruit:GetPivot().Position or tree.Base + Vector3.new(0, 11, 0)
		dropFruit(tree, fruit, from)
	end
	task.delay(1.2, function()
		for _, fruit in ipairs(tree.Fruits) do
			setVisible(fruit, false)
		end
	end)
	task.delay(Spawning.TreeRegrow, function()
		if not tree.Model:GetAttribute("Felled") then
			for _, fruit in ipairs(tree.Fruits) do
				setVisible(fruit, true)
			end
		end
		tree.Needed = math.random(SHAKES[1], SHAKES[2])
		tree.Prompt.Enabled = not tree.Model:GetAttribute("Felled")
	end)
end

local function shake(tree, player)
	local now = os.clock()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not PlayerData.Get(player) or tree.Model:GetAttribute("Felled") or now - (tree.LastClick[player] or 0) < MIN_CLICK_INTERVAL then
		return
	end
	local offset = root.Position - tree.Base
	if Vector3.new(offset.X, 0, offset.Z).Magnitude > CLICK_DISTANCE then
		return
	end
	tree.LastClick[player] = now
	if now < tree.ReadyAt then
		return
	end
	tree.LastShake = now
	tree.Progress += 1 / tree.Needed
	if tree.Progress >= 0.999 then
		finish(tree, player)
		active[tree] = nil
	else
		tree.Model:SetAttribute("Shake", tree.Progress)
		active[tree] = true
	end
	-- Každé kliknutí stromem zatřese, i když se ukazatel zrovna vynuloval.
	tree.Model:SetAttribute("Shakes", (tree.Model:GetAttribute("Shakes") or 0) + 1)
end

local function setup(model)
	local fruitId = model:GetAttribute("Fruit")
	local base = model:GetAttribute("Base")
	if not base or not Items.Get(fruitId) then
		return
	end
	local tree = {
		Model = model,
		Fruit = fruitId,
		Base = base,
		Fruits = {},
		Progress = 0,
		Needed = math.random(SHAKES[1], SHAKES[2]),
		ReadyAt = 0,
		LastShake = 0,
		LastClick = setmetatable({}, { __mode = "k" }),
	}
	for _, item in ipairs(model:GetChildren()) do
		if item:IsA("Model") then
			table.insert(tree.Fruits, item)
		end
	end

	local detector = Instance.new("ClickDetector")
	detector.MaxActivationDistance = CLICK_DISTANCE
	detector.Parent = model
	detector.MouseClick:Connect(function(player)
		shake(tree, player)
	end)

	-- Tlačítko pro klávesnici a mobil, mačká se opakovaně stejně jako klikání.
	local anchor = Instance.new("Part")
	anchor.Name = "ShakePoint"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(base + Vector3.new(0, 4, 0))
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Shake (tap repeatedly)"
	prompt.ObjectText = Items.Get(fruitId).Tree
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	anchor.Parent = model
	tree.Prompt = prompt
	prompt.Triggered:Connect(function(player)
		shake(tree, player)
	end)
end

function FruitTreeService.Run()
	for _, model in ipairs(CollectionService:GetTagged("FruitTree")) do
		setup(model)
	end
	while true do
		task.wait(TICK)
		local now = os.clock()
		for tree in pairs(active) do
			local progress = FruitTreeService.Decay(tree.Progress, now - tree.LastShake, TICK)
			if progress ~= tree.Progress then
				tree.Progress = progress
				tree.Model:SetAttribute("Shake", progress)
			end
			if progress == 0 then
				active[tree] = nil
			end
		end
	end
end

return FruitTreeService
