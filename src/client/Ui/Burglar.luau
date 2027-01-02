-- Vloupání u hráče: nápisy u zamčených dveří, kořist rozložená po domě a karta, když zloděje chytí obchodník.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local FruitModels = require(Modules:WaitForChild("FruitModels"))
local DayCycle = require(Modules:WaitForChild("DayCycle"))
local Homes = require(Modules:WaitForChild("Homes"))
local Interiors = require(Modules:WaitForChild("Interiors"))
local Items = require(Modules:WaitForChild("Items"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Tavern = require(Modules:WaitForChild("Tavern"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Burglar = {}

local New = Theme.New

-- Co hráč u dveří může udělat. record = { Open, Shut } ze serveru.
function Burglar.Label(state, id, now)
	local record = state.Homes and state.Homes[id]
	if record and record.Shut and record.Shut > now then
		return "Locked for " .. Homes.Clock(record.Shut - now)
	elseif record and record.Open and record.Open > now then
		return "Enter"
	elseif state.Keys and state.Keys[id] then
		return "Unlock with your key"
	elseif Supplies.Count(state, "Lockpick") > 0 then
		return "Pick the lock"
	end
	return "Locked"
end

function Burglar.Create(gui, action)
	local self = {}
	local state = nil
	local folder = New("Folder", { Name = "HouseLoot", Parent = workspace })

	local function doors()
		if not state then
			return
		end
		for _, prompt in ipairs(CollectionService:GetTagged("DoorPrompt")) do
			local id = prompt:GetAttribute("Home")
			local text = id and Burglar.Label(state, id, os.time())
			if prompt:GetAttribute("Room") == Tavern.Room and Tavern.IsOpen(DayCycle.Clock(workspace:GetServerTimeNow())) then
				text = "Enter"
			end
			if text and prompt.ActionText ~= text then
				prompt.ActionText = text
			end
		end
	end

	-- Věci v domě. info = { Room, Number, Spots = { id nebo false } }. Ve skříních a sudech nejsou vidět.
	function self.Loot(info)
		folder:ClearAllChildren()
		local origin = CFrame.new(Interiors.Origin(info.Room))
		for index, spot in ipairs(Homes.Spots(info.Room)) do
			local id = info.Spots[index]
			if not id then
				continue
			end
			local at = origin * spot.At
			local anchor = New("Part", { Name = "Spot" .. index, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = at * CFrame.new(0, 0.5, 0), Transparency = 1, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Parent = folder })
			if not spot.Look and FruitModels.Has(id) then
				local model = FruitModels.Create(id, 0.9)
				local low = math.huge
				for _, piece in ipairs(model:GetChildren()) do
					low = math.min(low, piece.CFrame.Position.Y - piece.Size.Y / 2)
				end
				for _, piece in ipairs(model:GetChildren()) do
					piece.Anchored, piece.CanCollide, piece.CanTouch, piece.CanQuery = true, false, false, false
					piece.CFrame = at * CFrame.new(0, -low, 0) * piece.CFrame
				end
				model.Parent = anchor
			end
			local prompt = New("ProximityPrompt", { ActionText = spot.Look or "Steal the " .. Items.Get(id).Name:lower(), ObjectText = "", HoldDuration = spot.Look and 1.4 or 0.9, MaxActivationDistance = 7, RequiresLineOfSight = false, Parent = anchor })
			prompt.Triggered:Connect(function()
				action("steal", index)
			end)
		end
	end

	---------------------------------------------------------------- chycený zloděj
	local card = nil
	function self.Caught(info)
		if card then
			card:Destroy()
		end
		local merchant = Homes.Merchants[info.Merchant]
		local wide = math.max(470, 60 + #info.Items * 92)
		card = Theme.Brassed({ Name = "Caught", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(wide, 268), ZIndex = 20, Parent = gui }, 16)
		local mine = card
		New("UIScale", { Name = "Scale", Parent = card })
		Theme.Heading({ Name = "Title", Text = merchant.Name .. " caught you!", TextSize = 30, TextColor3 = Theme.Bad, Center = true, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 38), Parent = card })
		Theme.Text({ Name = "Line", Text = merchant.Line .. ".", TextSize = 18, TextColor3 = Theme.White, Center = true, Position = UDim2.fromOffset(28, 60), Size = UDim2.new(1, -56, 0, 46), Parent = card })
		local row = New("Frame", { Name = "Items", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 112), Size = UDim2.new(1, 0, 0, 82), Parent = card }, { Theme.List("Horizontal", 10, "Center", "Center") })
		for index, item in ipairs(info.Items) do
			if index > 8 then
				break
			end
			local box = New("Frame", { Name = item.Id, LayoutOrder = index, Size = UDim2.fromOffset(80, 80), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = row }, { Theme.Corner(10, true), Theme.Stroke(Theme.Bad, 2, true) })
			Icons.Item(item.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(62, 62), Parent = box })
			Theme.Label({ Text = "x" .. item.Count, TextSize = 17, Outline = 2, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -5, 1, -3), Size = UDim2.fromOffset(50, 19), ZIndex = 3, Parent = box })
		end
		Theme.Label({ Name = "Ban", Text = (merchant.Closed or "Shop closed for you for") .. " " .. info.Minutes .. " minutes", TextSize = 19, TextColor3 = Theme.Coin, Center = true, Position = UDim2.fromOffset(0, 206), Size = UDim2.new(1, 0, 0, 26), Parent = card })
		Theme.Label({ Name = "Next", Text = "Next time it will be longer", TextSize = 15, TextColor3 = Theme.Muted, Center = true, Position = UDim2.fromOffset(0, 232), Size = UDim2.new(1, 0, 0, 20), Parent = card })
		Motion.PopIn(card)
		Sounds.Play("UiClose", 0.7)
		task.delay(6, function()
			if card == mine then
				card:Destroy()
				card = nil
			end
		end)
	end

	function self.Update(newState)
		state = newState
		doors()
	end
	function self.Start()
		task.spawn(function()
			while true do
				task.wait(0.5)
				doors()
			end
		end)
	end
	return self
end

return Burglar
