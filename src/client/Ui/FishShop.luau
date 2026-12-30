-- Finnův obchod na molu: vlevo výkup ryb, vpravo pruty.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Fishing = require(Modules:WaitForChild("Fishing"))
local Items = require(Modules:WaitForChild("Items"))
local Sale = require(Modules:WaitForChild("Sale"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local FishShop = {}

local New = Theme.New
local CLOSE_DISTANCE = 30
local TOP = Fishing.Rods[#Fishing.Rods]
local STATS = {
	{ "Control", "Green", function(rod) return (rod.Control - 0.16) / (TOP.Control - 0.16) end },
	{ "Speed", "Blue", function(rod) return rod.Speed / TOP.Speed end },
	{ "Luck", "Gold", function(rod) return (rod.Luck + 0.12) / (TOP.Luck + 0.12) end },
}

function FishShop.Create(gui, action, onToggle)
	local state = nil
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "FishShop", Title = "Finn", Icon = "FolkFinn", Set = Theme.Sets.Blue, Width = 1060, Height = 560 }, close)

	local function renderSell()
		local panel = New("Frame", { Name = "Sell", Size = UDim2.new(0, 270, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24), Theme.Padding(18, 16) })
		Theme.Label({ Text = "Sell your catch", TextSize = 24, Center = true, Size = UDim2.new(1, 0, 0, 30), Parent = panel })
		local slots = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = Theme.Muted, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Position = UDim2.fromOffset(-6, 42), Size = UDim2.new(1, 12, 1, -124), Parent = panel }, {
			New("UIGridLayout", { CellSize = UDim2.fromOffset(104, 92), CellPadding = UDim2.fromOffset(10, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local value = Sale.Of(state.Inventory, state.Quest, "Fish").Value
		for index, id in ipairs(Items.FishOrder) do
			local entry = state.Inventory[id]
			if entry then
				local slot = Theme.Block({ Name = id, LayoutOrder = index, Parent = slots }, Theme.Rarity[Items.Get(id).Rarity], 18, 6)
				Icons.Item(id, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(84, 74), Parent = slot })
				Theme.Label({ Text = "x" .. entry.Count, TextSize = 20, Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -7), Size = UDim2.fromOffset(60, 22), Parent = slot })
			end
		end
		if value > 0 then
			local coins = math.floor(value * state.SellMultiplier + 0.5)
			Theme.Button({ Name = "SellFish", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 62), Parent = panel }, Theme.Sets.Gold, { Text = "Sell all " .. Theme.Number(coins), Icon = "Coin", TextSize = 23 }, function()
				action("sellFish")
				close()
			end)
		else
			Theme.Text({ Text = "No fish in your backpack. Stand by the water, press F to cast and wait for a bite.", TextSize = 16, Center = true, Position = UDim2.fromOffset(0, 130), Size = UDim2.new(1, 0, 0, 100), Parent = panel })
		end
	end

	local function renderRods(opening)
		local shelf = New("Frame", { Name = "Rods", Position = UDim2.fromOffset(288, 0), Size = UDim2.new(1, -288, 1, 0), BackgroundTransparency = 1, Parent = body }, {
			New("UIGridLayout", { CellSize = UDim2.new(1 / 3, -10, 0.5, -7), CellPadding = UDim2.fromOffset(15, 14), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local used = Fishing.BestRod(state.Owned)
		for index, rod in ipairs(Fishing.Rods) do
			local owned = state.Owned and state.Owned[rod.Id] == true
			local unlocked = state.Level >= rod.Level
			local cell = New("Frame", { Name = rod.Id, LayoutOrder = index, BackgroundTransparency = 1, Parent = shelf })
			local card = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Card, 22, 0)
			local slot = New("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(92, 92), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = card }, { Theme.Corner(16) })
			local picture = Icons.Model(rod.Model, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(90, 90), Parent = slot })
			Icons.SpinOnHover(card, picture)
			Theme.Label({ Text = rod.Name, TextSize = 18, Position = UDim2.fromOffset(110, 10), Size = UDim2.new(1, -114, 0, 22), Parent = card })
			for line, stat in ipairs(STATS) do
				local y = 36 + (line - 1) * 22
				Theme.Label({ Text = stat[1], TextSize = 13, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(110, y), Size = UDim2.fromOffset(52, 16), Parent = card })
				local _, fill = Theme.Bar({ Position = UDim2.fromOffset(162, y + 2), Size = UDim2.new(1, -174, 0, 13), Parent = card }, Theme.Sets[stat[2]].Main, Theme.Sets[stat[2]].Light, 1)
				Theme.Fill(fill, stat[3](rod))
			end
			Theme.Text({ Text = rod.Description, TextSize = 14, Center = true, Position = UDim2.fromOffset(12, 108), Size = UDim2.new(1, -24, 0, 36), Parent = card })
			local text = owned and (used == rod and "In use" or "Owned") or unlocked and Theme.Number(rod.Cost) or "Level " .. rod.Level
			Theme.Button({ Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 48), Parent = card }, not owned and unlocked and state.Coins >= rod.Cost and Theme.Sets.Green or Theme.Sets.Grey, {
				Text = text,
				Icon = not owned and unlocked and "Coin" or nil,
				TextSize = 21,
			}, not owned and function()
				action("buyRod", rod.Id)
			end or nil)
			if opening then
				Motion.PopIn(card, 0.06 + index * 0.04)
			end
		end
	end

	local function refresh(opening)
		if not Motion.IsOpen(window) or not state then
			return
		end
		for _, holder in ipairs({ body, side }) do
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
		Theme.Pill({ Parent = side }, { Icon = "Coin", Text = Theme.Number(state.Coins), TextSize = 26, Height = 48, Color = Theme.Coin })
		renderSell()
		renderRods(opening == true)
	end

	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local spot = WorldMap.Finn
			if window.Visible and root and Vector3.new(root.Position.X - spot.X, 0, root.Position.Z - spot.Z).Magnitude > CLOSE_DISTANCE then
				close()
			end
		end
	end)

	return {
		Open = function()
			Motion.Open(window)
			refresh(true)
			onToggle("Fish")
		end,
		Close = close,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return FishShop
