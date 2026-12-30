-- Třesení ovocných stromů, ukazatel nad nimi a padající ovoce.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FruitModels = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("FruitModels"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Trees = {}

local SHAKE_SECONDS = 0.45
local BOUNCE_SECONDS = 0.4
local BOUNCE_HEIGHT = 1.6
local FRUIT_RADIUS = 0.55

local shaking = {}
local falling = {}
local folder = nil

local function createBar(model, base)
	local fill = Theme.New("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Gold, BorderSizePixel = 0 }, { Theme.Corner(5) })
	local anchor = Theme.New("Attachment", { Parent = workspace.Terrain })
	anchor.WorldPosition = base + Vector3.new(0, 7.5, 0)
	local gui = Theme.New("BillboardGui", {
		Size = UDim2.fromOffset(150, 40),
		MaxDistance = 45,
		AlwaysOnTop = true,
		Enabled = false,
		Adornee = anchor,
		Parent = anchor,
	}, {
		Theme.Label({
			Text = "Shake it!",
			Font = Theme.Title,
			TextSize = 18,
			TextColor3 = Theme.White,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.new(1, 0, 0, 22),
		}),
		Theme.New("Frame", {
			Position = UDim2.fromOffset(10, 25),
			Size = UDim2.new(1, -20, 0, 11),
			BackgroundColor3 = Theme.Ink,
			BorderSizePixel = 0,
		}, { Theme.Corner(5), fill }),
	})
	Theme.Stroke(Theme.Ink, 2).Parent = gui:FindFirstChildOfClass("TextLabel")
	model.Destroying:Connect(function()
		anchor:Destroy()
	end)
	return gui, fill
end

local function add(model)
	local base = model:GetAttribute("Base")
	if not base then
		return
	end
	local gui, fill = nil, nil
	model:GetAttributeChangedSignal("Shake"):Connect(function()
		local progress = model:GetAttribute("Shake")
		if not gui then
			gui, fill = createBar(model, base)
		end
		gui.Enabled = progress > 0
		fill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
	end)
	model:GetAttributeChangedSignal("Shakes"):Connect(function()
		local entry = shaking[model]
		if entry then
			entry.Start = os.clock()
			return
		end
		-- Klidová poloha dílů. Zapamatuje se na začátku třesení a na konci se přesně obnoví.
		local parts = {}
		for _, item in ipairs(model:GetDescendants()) do
			if item:IsA("BasePart") then
				parts[item] = item.CFrame
			end
		end
		shaking[model] = { Start = os.clock(), Parts = parts, Base = CFrame.new(base) }
	end)
end

function Trees.Fall(info)
	if not FruitModels.Has(info.Item) then
		return
	end
	local model = FruitModels.Create(info.Item)
	model:PivotTo(CFrame.new(info.From))
	model.Parent = folder
	table.insert(falling, { Model = model, From = info.From, To = info.To + Vector3.new(0, FRUIT_RADIUS, 0), Duration = info.Duration, Start = os.clock() })
end

function Trees.Start()
	folder = Instance.new("Folder")
	folder.Name = "FallingFruit"
	folder.Parent = workspace
	CollectionService:GetInstanceAddedSignal("FruitTree"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("FruitTree"):Connect(function(model)
		shaking[model] = nil
	end)
	for _, model in ipairs(CollectionService:GetTagged("FruitTree")) do
		add(model)
	end

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for model, entry in pairs(shaking) do
			local t = (now - entry.Start) / SHAKE_SECONDS
			local sway = CFrame.identity
			if t < 1 then
				local strength = (1 - t) * 0.045
				sway = CFrame.Angles(math.sin(now * 38) * strength, 0, math.cos(now * 31) * strength)
			else
				shaking[model] = nil
			end
			-- Celý strom se kýve kolem paty kmene.
			local change = entry.Base * sway * entry.Base:Inverse()
			for item, rest in pairs(entry.Parts) do
				item.CFrame = change * rest
			end
		end

		for index = #falling, 1, -1 do
			local item = falling[index]
			local elapsed = now - item.Start
			if elapsed >= item.Duration + BOUNCE_SECONDS then
				item.Model:Destroy()
				table.remove(falling, index)
			else
				local position
				if elapsed < item.Duration then
					-- Volný pád: do strany rovnoměrně, dolů se zrychlením.
					local t = elapsed / item.Duration
					local flat = item.From:Lerp(item.To, t * 0.85)
					position = Vector3.new(flat.X, item.From.Y + (item.To.Y - item.From.Y) * t * t, flat.Z)
				else
					local t = (elapsed - item.Duration) / BOUNCE_SECONDS
					local flat = item.From:Lerp(item.To, 0.85 + 0.15 * t)
					position = Vector3.new(flat.X, item.To.Y + 4 * t * (1 - t) * BOUNCE_HEIGHT, flat.Z)
				end
				item.Model:PivotTo(CFrame.new(position) * CFrame.Angles(elapsed * 7, 0, elapsed * 5))
			end
		end
	end)
end

return Trees
