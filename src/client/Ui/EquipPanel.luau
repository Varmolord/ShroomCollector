-- Okno postavy: otočná postava hráče, sloty kolem ní, seznam věcí do vybraného slotu a porovnání statů.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Classes = require(Modules:WaitForChild("Classes"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Gear = require(Modules:WaitForChild("Gear"))
local Progression = require(Modules:WaitForChild("Progression"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Weapons = require(Modules:WaitForChild("Weapons"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local EquipPanel = {}

local New = Theme.New
local SLOT, GAP = 60, 7
local SLOTS = { { "Weapon", "Shield", "Gloves", "Boots", "Charm" }, { "Outfit", "Pack", "Rod", "Pickaxe", "Axe" } }
local NAMES = { Outfit = "Hat" }
local STAGE = { X = 67, Width = 270, Height = 328 }

local function nameOf(kind)
	return NAMES[kind] or Equipment.KindNames[kind]
end

-- Souhrn statů postavy. Vrací seznam { název, hodnota }.
function EquipPanel.Totals(state)
	local kind = Weapons.Kinds[(Equipment.Fighting(state))]
	local function percent(value)
		return string.format("%.0f%%", value * 100)
	end
	return {
		{ "Damage", tostring(math.floor(Progression.Damage(state.Level, state) * kind.Power + 0.5)) },
		{ "Attacks / s", string.format("%.1f", (1 + Equipment.Stat(state, "Haste")) / kind.Every) },
		{ "Critical", percent(Progression.Crit(state)) },
		{ "Life steal", string.format("%.1f%%", Equipment.Stat(state, "Leech") * 100) },
		{ "Health", tostring(math.floor(Progression.MaxHealth(state.Level, state) + 0.5)) },
		{ "Energy", tostring(math.floor(Progression.MaxEnergy(state) + 0.5)) },
		{ "Block", percent(Equipment.Worn(state, "Shield") and math.min(Weapons.Block.Most, Weapons.Block.Base + Equipment.Stat(state, "Block")) or 0) },
		{ "Luck", string.format("+%.1f", Progression.Luck(state)) },
	}
end

-- Kopie postavy pro prohlížení: bez skriptů, efektů a jmenovky.
function EquipPanel.Copy(character)
	local before = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = before
	if not copy then
		return nil
	end
	for _, item in ipairs(copy:GetDescendants()) do
		if item:IsA("LuaSourceContainer") or item:IsA("Sound") or item:IsA("BillboardGui") or item:IsA("Trail") or item:IsA("ForceField") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.LocalTransparencyModifier = 0
		end
	end
	local humanoid = copy:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	return copy
end

function EquipPanel.Create(gui, action, onToggle)
	local state, view = nil, { Slot = "Weapon", Turn = 0.35 }
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "Character", Title = "Character", Icon = "IconBoot", Set = Theme.Sets.Purple, Width = 1000, Height = 540 }, close)

	-- Pódium s postavou zůstává, překresluje se jen to kolem.
	local stage = New("Frame", { Name = "Stage", Position = UDim2.fromOffset(STAGE.X, 0), Size = UDim2.fromOffset(STAGE.Width, STAGE.Height), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Active = true, Parent = body }, { Theme.Corner(24) })
	New("Frame", { Name = "Rug", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(170, 40), BackgroundColor3 = Theme.Sets.Purple.Dark, BorderSizePixel = 0, Parent = stage }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local screen = New("ViewportFrame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(190, 184, 200), LightColor = Color3.fromRGB(255, 240, 214), LightDirection = Vector3.new(0.5, -1, -0.7), ZIndex = 2, Parent = stage })
	local world = New("WorldModel", { Parent = screen })
	local camera = New("Camera", { FieldOfView = 34, Parent = screen })
	screen.CurrentCamera = camera
	local hint = Theme.Label({ Name = "Hint", Text = "Drag to turn", TextSize = 14, TextColor3 = Theme.Muted, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 18), ZIndex = 3, Parent = stage })
	local parts = New("Frame", { Name = "Parts", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = body })
	local middle, tall = Vector3.zero, 5

	local function aim()
		local distance = tall * 0.78 / math.tan(math.rad(17))
		local offset = Vector3.new(math.sin(view.Turn), 0.16, -math.cos(view.Turn)).Unit * distance
		camera.CFrame = CFrame.lookAt(middle + offset, middle)
	end
	local function dress()
		local character = Players.LocalPlayer.Character
		for _, old in ipairs(world:GetChildren()) do
			old:Destroy()
		end
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local copy = root and EquipPanel.Copy(character)
		if not copy then
			return
		end
		copy:PivotTo(CFrame.new())
		copy.Parent = world
		local at = copy:FindFirstChild("HumanoidRootPart")
		middle = at and at.Position + Vector3.new(0, -0.1, 0) or Vector3.zero
		local head = copy:FindFirstChild("Head")
		tall = head and at and math.clamp((head.Position.Y - at.Position.Y) * 2 + 2.6, 4.5, 9) or 5.6
		aim()
	end

	-- Otáčení tažením myší nebo prstem.
	local dragged = nil
	stage.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragged = input.Position.X
			hint.Visible = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragged and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			view.Turn += (dragged - input.Position.X) * 0.012
			dragged = input.Position.X
			aim()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragged = nil
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if window.Visible and UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR1) then
			view.Turn += (dt or 0) * 2.4
			aim()
		end
	end)

	local refresh
	local function select(kind, uid)
		view.Slot, view.Pick = kind, uid
		refresh()
	end

	local function drawSlots()
		for columnIndex, kinds in ipairs(SLOTS) do
			for row, kind in ipairs(kinds) do
				local place = { Name = "Slot" .. kind, Position = UDim2.fromOffset(columnIndex == 1 and 0 or STAGE.X + STAGE.Width + GAP, (row - 1) * (SLOT + GAP)), Size = UDim2.fromOffset(SLOT, SLOT), Parent = parts }
				local chosen = view.Slot == kind
				local item, uid = Equipment.Worn(state, kind)
				local hat = kind == "Outfit" and state.Outfit ~= "" and Gear.Get(state.Outfit)
				if item then
					GearView.Tile(place, item, { Selected = chosen, Size = 48 }, function()
						select(kind, uid)
					end)
				else
					local _, face = Theme.Tile(place, Theme.Sets.Slot, chosen, function()
						select(kind)
					end)
					if hat then
						Icons.Model("Gear" .. hat.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(48, 48), Parent = face })
					else
						Theme.Label({ Text = kind == "Outfit" and (state.Outfit == "None" and "No hat" or "Hat: auto") or nameOf(kind), TextSize = 12, TextWrapped = true, TextColor3 = Theme.Muted, Center = true, Size = UDim2.new(1, 0, 1, -6), Parent = face })
					end
				end
			end
		end
	end

	local function drawTotals()
		local board = New("Frame", { Name = "Totals", Position = UDim2.fromOffset(0, STAGE.Height + 10), Size = UDim2.fromOffset(404, 78), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = parts }, { Theme.Corner(18) })
		for index, info in ipairs(EquipPanel.Totals(state)) do
			local cell = New("Frame", { Name = info[1], BackgroundTransparency = 1, Position = UDim2.fromOffset(12 + (index - 1) % 4 * 98, 6 + math.floor((index - 1) / 4) * 35), Size = UDim2.fromOffset(94, 34), Parent = board })
			Theme.Label({ Text = info[1], TextSize = 13, TextColor3 = Theme.Muted, Size = UDim2.new(1, 0, 0, 14), Parent = cell })
			Theme.Label({ Name = "Value", Text = info[2], TextSize = 18, Position = UDim2.fromOffset(0, 13), Size = UDim2.new(1, 0, 0, 20), Parent = cell })
		end
	end

	local function detail()
		return New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(254, 416), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = parts }, { Theme.Corner(24), Theme.List("Vertical", 8, "Center"), Theme.Padding(16, 16) })
	end
	local function grid()
		return GearView.Grid(parts, { Name = "Choices", Position = UDim2.fromOffset(414, 22), Size = UDim2.fromOffset(280, 398) }, 3, 84)
	end

	-- Pokrývky hlavy od Nettie: podle počasí, žádná, nebo vybraná natrvalo.
	local function drawHats()
		local list = { { Id = "", Name = "Auto", Description = "Puts on whatever helps against the weather" }, { Id = "None", Name = "No hat", Description = "Your hair, your rules. Hats you own still protect you" } }
		for _, item in ipairs(Gear.List) do
			if state.Owned[Gear.Key(item.Id)] then
				table.insert(list, item)
			end
		end
		local tiles, picked = grid(), nil
		for index, item in ipairs(list) do
			if item.Id == (view.Pick or state.Outfit) then
				picked = item
			end
			local _, face = Theme.Tile({ Name = "Hat" .. item.Id, LayoutOrder = index, Parent = tiles }, Theme.Sets.Purple, item.Id == (view.Pick or state.Outfit), function()
				select("Outfit", item.Id)
			end)
			if index > 2 then
				Icons.Model("Gear" .. item.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(64, 64), Parent = face })
			else
				Theme.Label({ Text = item.Name, TextSize = 17, Center = true, Size = UDim2.new(1, 0, 1, -6), Parent = face })
			end
		end
		picked = picked or list[1]
		local frame = detail()
		Theme.Label({ Name = "GearName", LayoutOrder = 1, Text = picked.Name, TextSize = 22, Center = true, Size = UDim2.new(1, 0, 0, 30), Parent = frame })
		Theme.Text({ LayoutOrder = 2, Text = picked.Description .. ".", TextSize = 16, Center = true, Size = UDim2.new(1, 0, 0, 70), Parent = frame })
		local worn = state.Outfit == picked.Id
		Theme.Button({ Name = "Wear", LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 50), Parent = frame }, worn and Theme.Sets.Grey or Theme.Sets.Green, { Text = worn and "Selected" or "Wear it", TextSize = 21, Radius = 16, Lip = 6 }, not worn and function()
			action("outfit", picked.Id)
		end or nil)
		if #list == 2 then
			Theme.Text({ LayoutOrder = 4, Text = "Nettie in the village sells hats and scarves.", TextSize = 15, Center = true, Size = UDim2.new(1, 0, 0, 50), Parent = frame })
		end
	end

	local function drawGear()
		local kind = view.Slot
		local list = GearView.Sorted(state.Gears, function(_, item)
			return Equipment.Bases[item.Base].Kind == kind
		end)
		local worn, wornUid = Equipment.Worn(state, kind)
		if not (view.Pick and state.Gears[view.Pick]) then
			view.Pick = wornUid or list[1] and list[1].Uid
		end
		local tiles = grid()
		for index, info in ipairs(list) do
			GearView.Tile({ Name = info.Uid, LayoutOrder = index, Parent = tiles }, info.Item, { Selected = view.Pick == info.Uid, Worn = info.Uid == wornUid, Size = 64 }, function()
				select(kind, info.Uid)
			end)
		end
		for index = #list + 1, 12 do
			New("Frame", { LayoutOrder = 1000 + index, BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = tiles }, { Theme.Corner(18) })
		end
		local frame = detail()
		local item = view.Pick and state.Gears[view.Pick]
		if not item then
			Theme.Text({ LayoutOrder = 1, Text = "Nothing for this slot yet. Bram can make it, Shelby sells some, and chests and elites drop it now and then.", TextSize = 17, Center = true, Size = UDim2.new(1, 0, 0, 170), Parent = frame })
			return
		end
		local set, rarity = GearView.Rarity(item)
		local picture = Theme.Block({ LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 100), Parent = frame }, set, 18, 7)
		Icons.SpinAlways(Icons.Gear(item, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(94, 94), Parent = picture }))
		Theme.Label({ Name = "GearName", LayoutOrder = 2, Text = Equipment.Name(item), TextSize = 19, TextWrapped = true, Center = true, Size = UDim2.new(1, 0, 0, 42), Parent = frame })
		Theme.Label({ LayoutOrder = 3, Text = rarity .. ", level " .. item.Level, TextSize = 15, TextColor3 = set.Light, Center = true, Size = UDim2.new(1, 0, 0, 17), Parent = frame })
		GearView.Stats(frame, item, UDim2.new(), UDim2.fromScale(1, 0), { Size = 16, Gap = 22, LayoutOrder = 4, Compare = view.Pick ~= wornUid and worn or nil })
		local base = Equipment.Bases[item.Base]
		local text = base.Type and base.Type ~= "Shield" and Weapons.Kinds[base.Type].Text or kind == "Shield" and Equipment.Fighting(state) ~= "Sword" and "Works only together with a sword"
		if text then
			Theme.Text({ Name = "About", LayoutOrder = 5, Text = text .. ".", TextSize = 14, Center = true, Size = UDim2.new(1, 0, 0, 34), Parent = frame })
		end
		local on = view.Pick == wornUid
		Theme.Button({ Name = "Wear", LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 48), Parent = frame }, on and Theme.Sets.Grey or Theme.Sets.Green, { Text = on and "Take off" or "Equip", TextSize = 21, Radius = 16, Lip = 6 }, function()
			action("wear", view.Pick)
		end)
	end

	local function drawSupplies()
		local footer = New("Frame", { Name = "Supplies", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = parts }, { Theme.Corner(20), Theme.List("Horizontal", 6, "Center", "Center") })
		for index, id in ipairs(GearView.SupplyList) do
			GearView.Supply(footer, id, tostring(Supplies.Count(state, id)), 44, index)
		end
		GearView.Supply(footer, "Dust", tostring(state.Dust or 0), 44, 10)
		if Supplies.Count(state, "Map") > 0 then
			Theme.Button({ Name = "UseMap", LayoutOrder = 20, Size = UDim2.fromOffset(150, 44), Parent = footer }, Theme.Sets.Gold, { Text = "Read the map", TextSize = 16, Radius = 14, Lip = 5 }, function()
				action("useMap")
				close()
			end)
		end
	end

	function refresh()
		if not Motion.IsOpen(window) or not state then
			return
		end
		for _, holder in ipairs({ parts, side }) do
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
		local class = Classes.Get(state.Class)
		Theme.Button({ Name = "ClassButton", LayoutOrder = 2, Size = UDim2.fromOffset(188, 48), Parent = side }, class and Theme.Rarity[class.Rarity] or Theme.Sets.Green, { Text = (class and class.Name or "Roll class") .. ((state.Rolls or 0) > 0 and " (" .. state.Rolls .. ")" or ""), TextSize = 18, Radius = 16, Lip = 5 }, function()
			action("openClass")
		end)
		Theme.Button({ Name = "PetsButton", LayoutOrder = 3, Size = UDim2.fromOffset(100, 48), Parent = side }, Theme.Sets.Green, { Text = "Pets", TextSize = 18, Radius = 16, Lip = 5 }, function()
			action("openPets")
		end)
		Theme.Pill({ LayoutOrder = 1, Parent = side }, { Text = "Level " .. state.Level, TextSize = 21, Height = 46, Color = Theme.Gold })
		Theme.Label({ Name = "Kind", Text = nameOf(view.Slot), TextSize = 18, Position = UDim2.fromOffset(420, 0), Size = UDim2.fromOffset(260, 20), Parent = parts })
		drawSlots()
		drawTotals()
		if view.Slot == "Outfit" then
			drawHats()
		else
			drawGear()
		end
		drawSupplies()
	end

	local self = { Close = close }
	function self.Toggle()
		if Motion.IsOpen(window) then
			close()
			return
		end
		Motion.Open(window)
		refresh()
		dress()
		onToggle("Character")
	end
	function self.Select(kind, uid)
		select(kind, uid)
	end
	function self.Update(newState)
		state = newState
		if Motion.IsOpen(window) then
			refresh()
			-- Server nové věci připne na postavu o okamžik později.
			task.delay(0.35, function()
				if Motion.IsOpen(window) then
					dress()
				end
			end)
		end
	end
	return self
end

return EquipPanel
