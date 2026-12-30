-- Výkupní stánek u startu. Pokud ve Workspace vytvoříš vlastní model "SellStand" s ProximityPromptem,
-- použije se ten a tenhle se nepostaví.
local Economy = require(script.Parent:WaitForChild("Economy"))

local SellStand = {}

local POSITION = CFrame.new(22, 0, -2) * CFrame.Angles(0, math.rad(90), 0)

local function part(parent, name, size, offset, color, material, shape)
	local item = Instance.new("Part")
	item.Name = name
	item.Anchored = true
	item.Size = size
	item.CFrame = POSITION * offset
	item.Color = color
	item.Material = material or Enum.Material.Wood
	item.Shape = shape or Enum.PartType.Block
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Parent = parent
	return item
end

local function build()
	local model = Instance.new("Model")
	model.Name = "SellStand"

	local wood = Color3.fromRGB(133, 94, 66)
	local cream = Color3.fromRGB(245, 235, 214)
	local red = Color3.fromRGB(205, 52, 44)

	local counter = part(model, "Counter", Vector3.new(10, 3, 3), CFrame.new(0, 1.5, 0), wood)
	part(model, "CounterTop", Vector3.new(11, 0.4, 4), CFrame.new(0, 3.2, 0), cream)
	part(model, "Stem", Vector3.new(2.5, 11, 2.5), CFrame.new(0, 5.5, 4), cream, Enum.Material.SmoothPlastic)

	-- Střecha ve tvaru kloboučku: koule zploštělá meshem.
	local roof = part(model, "Roof", Vector3.new(16, 7, 14), CFrame.new(0, 11, 1.5), red, Enum.Material.SmoothPlastic)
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
		local dot = part(model, "Spot", Vector3.new(2, 2, 2), CFrame.new(spot), cream, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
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
	prompt.ActionText = "Sell all"
	prompt.ObjectText = "Mushroom stand"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter

	model.PrimaryPart = counter
	model.Parent = workspace
	return model
end

function SellStand.Start()
	local model = workspace:FindFirstChild("SellStand") or build()
	local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not prompt then
		warn("[SellStand] Your SellStand model needs a ProximityPrompt")
		return
	end
	prompt.Triggered:Connect(Economy.SellAll)
end

return SellStand
