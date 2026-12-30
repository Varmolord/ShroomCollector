-- Výkup hub. Stánky s obchodníkem staví WorldBuilder a označuje je tagem "SellPrompt".
-- Dokud svět není postavený, vytvoří se jednoduché náhradní stánky z dílů.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))
local Traders = require(ReplicatedStorage.Modules:WaitForChild("Traders"))
local Economy = require(script.Parent:WaitForChild("Economy"))

local SellStand = {}

local function part(parent, origin, name, size, offset, color, material, shape)
	local item = Instance.new("Part")
	item.Name = name
	item.Anchored = true
	item.Size = size
	item.CFrame = origin * offset
	item.Color = color
	item.Material = material or Enum.Material.Wood
	item.Shape = shape or Enum.PartType.Block
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Parent = parent
	return item
end

local function build(origin)
	local model = Instance.new("Model")
	model.Name = "SellStand"

	local wood = Color3.fromRGB(133, 94, 66)
	local cream = Color3.fromRGB(245, 235, 214)
	local red = Color3.fromRGB(205, 52, 44)

	local counter = part(model, origin, "Counter", Vector3.new(10, 3, 3), CFrame.new(0, 1.5, 0), wood)
	part(model, origin, "CounterTop", Vector3.new(11, 0.4, 4), CFrame.new(0, 3.2, 0), cream)
	part(model, origin, "Stem", Vector3.new(2.5, 11, 2.5), CFrame.new(0, 5.5, 4), cream, Enum.Material.SmoothPlastic)

	-- Střecha ve tvaru kloboučku: koule zploštělá meshem.
	local roof = part(model, origin, "Roof", Vector3.new(16, 7, 14), CFrame.new(0, 11, 1.5), red, Enum.Material.SmoothPlastic)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = roof
	roof.CanCollide = false
	for _, spot in ipairs({
		Vector3.new(-4, 13.2, -1.5),
		Vector3.new(1, 13.8, -1.5),
		Vector3.new(5, 12.8, 0),
		Vector3.new(-1.5, 14.2, 2.5),
	}) do
		local dot = part(model, origin, "Spot", Vector3.new(2, 2, 2), CFrame.new(spot), cream, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		dot.CanCollide = false
	end

	local sign = Instance.new("BillboardGui")
	sign.Name = "Sign"
	sign.Size = UDim2.fromScale(14, 3)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
	sign.MaxDistance = 250
	sign.Adornee = roof
	sign.Parent = roof
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = "Sell Mushrooms"
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Parent = sign
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(61, 43, 38)
	stroke.Thickness = 3
	stroke.Parent = label

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Sell mushrooms"
	prompt.ObjectText = "Mr. Porcini"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter

	model.PrimaryPart = counter
	model.Parent = workspace
	return model
end

function SellStand.Start()
	local prompts = CollectionService:GetTagged("SellPrompt")
	if #prompts > 0 then
		for _, prompt in ipairs(prompts) do
			local stand = prompt:FindFirstAncestor("SellStand")
			local zoneId = stand and stand:GetAttribute("Zone") or Traders.Village
			local npc = stand and (stand:FindFirstChild("Trader" .. zoneId) or stand:FindFirstChild("Merchant"))
			prompt.Triggered:Connect(function(player)
				local coins = Economy.SellAll(player, "Mushrooms", zoneId)
				if coins > 0 and npc then
					Remotes.Effect:FireAllClients("Sold", { Npc = npc, Coins = coins, By = player })
				end
			end)
		end
		return
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Baseplate") }
	for _, stand in ipairs(WorldMap.Stands) do
		local hit = workspace:Raycast(Vector3.new(stand.X, 300, stand.Z), Vector3.new(0, -500, 0), params)
		local height = hit and hit.Position.Y or stand.Height
		local model = build(CFrame.new(stand.X, height, stand.Z) * CFrame.Angles(0, math.rad(stand.Yaw), 0))
		model:FindFirstChildWhichIsA("ProximityPrompt", true).Triggered:Connect(function(player)
			Economy.SellAll(player, "Mushrooms", stand.Zone)
		end)
	end
end

return SellStand
