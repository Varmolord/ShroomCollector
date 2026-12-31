-- Obchod brašnářky Nettie: výbava proti zimě, horku, mlze a včelám.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Gear = require(Modules:WaitForChild("Gear"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local GearShop = {}

local New = Theme.New
local CLOSE_DISTANCE = 30
-- Zásoba, počet (stejně jako GearService.Packs), název a k čemu je.
local GOODS = {
	{ "Jar", 3, "3 honey jars", "For honey from hives that fall down with a tree" },
	{ "Pot", 1, "Cooking pot", "Hang it over a campfire (N). Good for one meal" },
	{ "Mat", 1, "Sleeping mat", "Sleep by a campfire. You always get it back" },
}
local KINDS = {
	Cold = { "Cold", "Blue" },
	Heat = { "Heat", "Crimson" },
	Fog = { "Fog", "Green" },
	Bees = { "Bees", "Gold" },
}

function GearShop.Create(gui, action, onToggle)
	local state = nil
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "GearShop", Title = "Nettie", Icon = "FolkNettie", Set = Theme.Sets.Red, Width = 1000, Height = 540 }, close)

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
		local grid = New("ScrollingFrame", { Name = "Goods", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = Theme.Muted, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = body }, {
			New("UIGridLayout", { CellSize = UDim2.new(0.25, -15, 0, 204), CellPadding = UDim2.fromOffset(16, 16), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		for index, item in ipairs(Gear.List) do
			local owned = state.Owned and state.Owned[Gear.Key(item.Id)] == true
			local cell = New("Frame", { Name = item.Id, LayoutOrder = index, BackgroundTransparency = 1, Parent = grid })
			local card = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Card, 22, 0)
			local kind = KINDS[item.Kind]
			local slot = New("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = card }, { Theme.Corner(16) })
			local picture = Icons.Model("Gear" .. item.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(78, 78), Parent = slot })
			Icons.SpinOnHover(card, picture)
			Theme.Label({ Text = item.Name, TextSize = 18, TextWrapped = true, Position = UDim2.fromOffset(102, 12), Size = UDim2.new(1, -110, 0, 44), Parent = card })
			Theme.Pill({ Position = UDim2.fromOffset(102, 62), Parent = card }, { Text = kind[1], TextSize = 15, Height = 26, Back = Theme.Sets[kind[2]].Main, Outline = 2 })
			Theme.Text({ Text = item.Description, TextSize = 14, Position = UDim2.fromOffset(14, 100), Size = UDim2.new(1, -28, 0, 40), Parent = card })
			Theme.Button({ Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 50), Parent = card }, not owned and state.Coins >= item.Cost and Theme.Sets.Green or Theme.Sets.Grey, {
				Text = owned and "Owned" or Theme.Number(item.Cost),
				Icon = not owned and "Coin" or nil,
				TextSize = 21,
			}, not owned and function()
				action("buyGear", item.Id)
			end or nil)
			if opening then
				Motion.PopIn(card, 0.06 + index * 0.04)
			end
		end
		-- Zásoby, které se kupují pořád dokola.
		for index, info in ipairs(GOODS) do
			local id, pack = info[1], info[2]
			local cost = Supplies.List[id].Cost * pack
			local cell = New("Frame", { Name = id, LayoutOrder = 90 + index, BackgroundTransparency = 1, Parent = grid })
			local card = Theme.Block({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell }, Theme.Sets.Card, 22, 0)
			local slot = New("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = card }, { Theme.Corner(16) })
			Icons.SpinOnHover(card, Icons.Supply(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(78, 78), Parent = slot }))
			Theme.Label({ Text = info[3], TextSize = 18, TextWrapped = true, Position = UDim2.fromOffset(102, 12), Size = UDim2.new(1, -110, 0, 44), Parent = card })
			Theme.Pill({ Name = "Have", Position = UDim2.fromOffset(102, 62), Parent = card }, { Text = "You have " .. Supplies.Count(state, id), TextSize = 15, Height = 26 })
			Theme.Text({ Text = info[4], TextSize = 14, Position = UDim2.fromOffset(14, 100), Size = UDim2.new(1, -28, 0, 40), Parent = card })
			Theme.Button({ Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 50), Parent = card }, state.Coins >= cost and Theme.Sets.Green or Theme.Sets.Grey, { Text = Theme.Number(cost), Icon = "Coin", TextSize = 21 }, function()
				action("buySupply", id)
			end)
		end
	end

	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local spot = WorldMap.Nettie
			if window.Visible and root and Vector3.new(root.Position.X - spot.X, 0, root.Position.Z - spot.Z).Magnitude > CLOSE_DISTANCE then
				close()
			end
		end
	end)

	return {
		Open = function()
			Motion.Open(window)
			refresh(true)
			onToggle("Gear")
		end,
		Close = close,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return GearShop
