-- Stavění tábora u hráče: okno se stavbami a přísadami do ohně, náhled na zemi (zelený = jde to, červený = nejde), plápolající ohně a spánek.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local CampModels = require(Modules:WaitForChild("CampModels"))
local Camps = require(Modules:WaitForChild("Camps"))
local Items = require(Modules:WaitForChild("Items"))
local Materials = require(Modules:WaitForChild("Materials"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Chests = require(script.Parent:WaitForChild("Chests"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local CampPanel = {}

local New = Theme.New
local v, rgb = Vector3.new, Color3.fromRGB
local GOOD, BAD = rgb(110, 240, 120), rgb(255, 84, 70)
local TURN = math.rad(30)
local AHEAD = 9 -- na dotyku stojí náhled tak daleko před hráčem

function CampPanel.IsHerb(id)
	return Materials.List[id] ~= nil and Materials.List[id].Herb ~= nil
end

-- Ohniště kolem v podobě, jakou chtějí společná pravidla.
function CampPanel.Fires()
	local list = {}
	for _, core in ipairs(CollectionService:GetTagged("Campfire")) do
		local pieces = {}
		for _, item in ipairs(Camps.List) do
			local count = core:GetAttribute(item.Id) or 0
			if count > 0 then
				pieces[item.Id] = {}
				for index = 1, count do
					pieces[item.Id][index] = v(core.Position.X, -9999, core.Position.Z) -- na přesném místě záleží jen serveru
				end
			end
		end
		table.insert(list, { Position = core.Position - v(0, 1.6, 0), Pieces = pieces, Core = core })
	end
	return list
end

-- Řádek s cenou: { text, má to hráč? }
function CampPanel.Cost(item, state, used)
	if item.Supply then
		local count = Supplies.Count(state, item.Supply) - (item.Keep and used or 0)
		return { { Supplies.List[item.Supply].Name .. (item.Keep and " (you keep it)" or ""), count > 0 } }
	elseif item.Any then
		return { { item.Count .. "x any herb", Camps.Has(item, state, CampPanel.IsHerb) } }
	end
	local rows = {}
	for _, need in ipairs(item.Needs) do
		local entry = state.Inventory[need[1]]
		table.insert(rows, { need[2] .. "x " .. Items.Get(need[1]).Name, entry ~= nil and entry.Count >= need[2] })
	end
	return rows
end

function CampPanel.Clock(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function CampPanel.Create(gui, action, onToggle)
	local player = Players.LocalPlayer
	local state, view = nil, { Tab = "Build", Camp = nil }
	local ghost = nil -- { Id, Model, Yaw, At, Problem }
	local self = {}

	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	self.Close = close
	window, body, side = Theme.Window(gui, { Name = "CampPanel", Title = "Camp", Icon = "MiniFlame", Set = Theme.Sets.Gold, Width = 1000, Height = 500 }, close)

	local function nearCore()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local best, bestDistance = nil, Camps.Reach
		for _, core in ipairs(root and CollectionService:GetTagged("Campfire") or {}) do
			local distance = (core.Position - root.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = core, distance
			end
		end
		return best
	end

	---------------------------------------------------------------- náhled na zemi
	local hint = New("Frame", { Name = "Placing", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(520, 112), BackgroundTransparency = 1, Visible = false, ZIndex = 8, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local why = Theme.Pill({ Name = "Why", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Parent = hint }, { Text = "", TextSize = 19, Height = 38, Outline = 2, Border = true })
	local buttons = New("Frame", { Name = "Buttons", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 58), Parent = hint }, { Theme.List("Horizontal", 10, "Center", "Center") })

	local function stop()
		if ghost then
			ghost.Model:Destroy()
			ghost = nil
		end
		hint.Visible = false
	end
	self.Cancel = stop

	local function confirm()
		if not ghost then
			return
		elseif ghost.Problem or not ghost.At then
			Motion.Shake(hint)
			Sounds.Play("UiError")
			return
		end
		local place = { Id = ghost.Id, X = ghost.At.X, Z = ghost.At.Z, Yaw = ghost.Yaw }
		stop()
		action("build", place)
	end
	local function turn()
		if ghost then
			ghost.Yaw = (ghost.Yaw + TURN) % (math.pi * 2)
			Sounds.Play("UiClick", 1.2)
		end
	end
	Theme.Button({ Name = "Place", LayoutOrder = 1, Size = UDim2.fromOffset(170, 54), Parent = buttons }, Theme.Sets.Green, { Text = "Place", TextSize = 22 }, confirm)
	Theme.Button({ Name = "Turn", LayoutOrder = 2, Size = UDim2.fromOffset(140, 54), Parent = buttons }, Theme.Sets.Blue, { Text = "Turn  [R]", TextSize = 19 }, turn)
	Theme.Button({ Name = "Cancel", LayoutOrder = 3, Size = UDim2.fromOffset(150, 54), Parent = buttons }, Theme.Sets.Grey, { Text = "Cancel  [Z]", TextSize = 19 }, stop)

	function self.Begin(id)
		stop()
		close()
		local model = CampModels.Create(id)
		for _, item in ipairs(model:GetChildren()) do
			item.CanCollide, item.CanQuery, item.CastShadow, item.Transparency, item.Material = false, false, false, 0.45, Enum.Material.SmoothPlastic
			item:SetAttribute("Rest", item.CFrame)
		end
		model.Parent = workspace
		ghost = { Id = id, Model = model, Yaw = 0 }
		hint.Visible = true
		Motion.PopIn(hint)
	end
	function self.Busy()
		return ghost ~= nil or player:GetAttribute("Sleeping") ~= nil
	end

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { workspace.Terrain }
	ray.IgnoreWater = false

	local function moveGhost()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or player:GetAttribute("Sleeping") then
			stop()
			return
		end
		local hit = nil
		if UserInputService.MouseEnabled and not UserInputService.TouchEnabled then
			local mouse = UserInputService:GetMouseLocation()
			local beam = workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)
			hit = workspace:Raycast(beam.Origin, beam.Direction * 160, ray)
		else
			local look = root.CFrame.LookVector
			local ahead = root.Position + v(look.X, 0, look.Z).Unit * AHEAD
			hit = workspace:Raycast(ahead + v(0, 30, 0), v(0, -80, 0), ray)
		end
		if not hit then
			ghost.Problem = "Point at the ground"
			why.Caption.Text = ghost.Problem
			return
		end
		local at, item = hit.Position, Camps.Get(ghost.Id)
		local fires = CampPanel.Fires()
		if item.Snap then
			local fire = Camps.FireNear(fires, at, 9)
			at = fire and fire.Position or at
		end
		ghost.At = at
		ghost.Problem = Camps.Problem(ghost.Id, at, hit.Normal, root.Position, fires) or Camps.Blocked(ghost.Id, at) and "Something is in the way" or nil
		local base, color = CFrame.new(at) * CFrame.Angles(0, ghost.Yaw, 0), ghost.Problem and BAD or GOOD
		for _, part in ipairs(ghost.Model:GetChildren()) do
			part.CFrame, part.Color = base * part:GetAttribute("Rest"), color
		end
		why.Caption.Text = ghost.Problem or item.Name .. ": looks good!"
		why.BackgroundColor3 = ghost.Problem and Theme.Sets.Crimson.Main or Theme.Sets.Green.Main
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if not ghost or processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
			confirm()
		elseif input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonL1 then
			turn()
		elseif input.KeyCode == Enum.KeyCode.Z or input.KeyCode == Enum.KeyCode.ButtonB then
			stop()
		end
	end)

	---------------------------------------------------------------- okno
	local refresh
	local function costRows(card, item, used, top)
		for index, row in ipairs(CampPanel.Cost(item, state, used)) do
			Theme.Label({ Name = "Need" .. index, Text = (row[2] and "+ " or "- ") .. row[1], TextSize = 15, TextColor3 = row[2] and Theme.Sets.Green.Light or Theme.Sets.Crimson.Light, Position = UDim2.fromOffset(14, top + (index - 1) * 20), Size = UDim2.new(1, -28, 0, 20), Parent = card })
		end
	end

	local function drawBuild()
		local core = nearCore()
		local used = player:GetAttribute("MatsUsed") or 0
		for index, item in ipairs(Camps.List) do
			local card = Theme.Block({ Name = item.Id, Position = UDim2.new((index - 1) / 4, 0, 0, 58), Size = UDim2.new(0.25, -12, 1, -58), Parent = body }, Theme.Sets.Card, 22, 0)
			local slot = New("Frame", { Name = "Slot", Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 116), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = card }, { Theme.Corner(16) })
			Icons.SpinOnHover(card, Icons.Show(item.Id, CampModels.Create(item.Id), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(112, 112), Parent = slot }))
			Theme.Label({ Name = "Title", Text = item.Name, TextSize = 20, Position = UDim2.fromOffset(14, 134), Size = UDim2.new(1, -28, 0, 24), Parent = card })
			Theme.Text({ Name = "About", Text = item.Text, TextSize = 14, TextWrapped = true, Position = UDim2.fromOffset(14, 160), Size = UDim2.new(1, -28, 0, 52), Parent = card })
			costRows(card, item, used, 216)
			local has = Camps.Has(item, state, CampPanel.IsHerb, item.Keep and used or 0)
			local ready = has and (item.Id == "Campfire" or core ~= nil)
			Theme.Button({ Name = "Build", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 50), Parent = card }, ready and Theme.Sets.Green or Theme.Sets.Grey, { Text = ready and "Build" or not has and (item.Supply and "Shelby or Nettie" or "Need more") or "Needs a fire", TextSize = 18 }, ready and function()
				self.Begin(item.Id)
			end or nil)
		end
	end

	local function drawFire(core)
		if not core then
			Theme.Text({ Name = "None", Text = "There is no campfire around. Build one and add things to it. Everybody who sits nearby gets the bonus.", TextSize = 18, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 80), Parent = body })
			return
		end
		local burning = {}
		for id, ends in (core:GetAttribute("Boosts") or ""):gmatch("(%w+),(%d+)") do
			burning[id] = tonumber(ends) - workspace:GetServerTimeNow()
		end
		for index, boost in ipairs(Camps.Boosts) do
			local card = Theme.Block({ Name = boost.Id, Position = UDim2.new((index - 1) % 3 / 3, 0, index > 3 and 0.5 or 0, index > 3 and 34 or 58), Size = UDim2.new(1 / 3, -12, 0.5, -42), Parent = body }, Theme.Sets.Card, 20, 0)
			New("Frame", { Name = "Color", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = boost.Color, BorderSizePixel = 0, Parent = card }, { Theme.Corner(13), Theme.Stroke(Theme.Ink, 2.5, true) })
			Theme.Label({ Name = "Title", Text = boost.Name, TextSize = 19, Position = UDim2.fromOffset(48, 12), Size = UDim2.new(1, -60, 0, 26), Parent = card })
			Theme.Text({ Name = "About", Text = boost.Text, TextSize = 14, TextWrapped = true, Position = UDim2.fromOffset(14, 44), Size = UDim2.new(1, -28, 0, 36), Parent = card })
			local has, left = Camps.Has(boost, state, CampPanel.IsHerb), burning[boost.Id]
			costRows(card, boost, 0, 80)
			local paid = boost.Supply == "StarPowder" and not has
			local text = left and left > 60 and "Burning " .. CampPanel.Clock(left) or paid and "Get it (Robux)" or has and "Add" or "Need more"
			Theme.Button({ Name = "Add", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -24, 0, 42), Parent = card }, Theme.Sets[left and left > 60 and "Blue" or paid and "Purple" or has and "Green" or "Grey"], { Text = text, TextSize = 17 }, not (left and left > 60) and (paid and function()
				action("openPremium", "Camp")
			end or has and function()
				action("feedFire", { Camp = core:GetAttribute("Camp"), Id = boost.Id })
			end) or nil)
		end
	end

	function refresh()
		if not state or not Motion.IsOpen(window) then
			return
		end
		for _, holder in ipairs({ body, side }) do
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
		local core = nearCore()
		for index, tab in ipairs({ { "Build", "Build" }, { "Fire", "Add to the fire" } }) do
			local on = view.Tab == tab[1]
			Theme.Button({ Name = "Tab" .. tab[1], Position = UDim2.fromOffset((index - 1) * 216, 0), Size = UDim2.fromOffset(206, 46), Parent = body }, on and Theme.Sets.Gold or Theme.Sets.Card, { Text = tab[2], TextSize = 18, Radius = 15, Lip = 5 }, function()
				view.Tab = tab[1]
				refresh()
			end)
		end
		if core then
			Theme.Pill({ Name = "Ends", Parent = side }, { Icon = "MiniFlame", Text = CampPanel.Clock((core:GetAttribute("Ends") or 0) - workspace:GetServerTimeNow()), TextSize = 22, Height = 44, Color = Theme.Coin })
		end
		if view.Tab == "Build" then
			drawBuild()
		else
			drawFire(core)
		end
	end

	function self.Open(tab)
		view.Tab = tab or "Build"
		stop()
		if not Motion.IsOpen(window) then
			Motion.Open(window)
			onToggle("Camp")
		end
		refresh()
	end
	function self.Toggle()
		if ghost then
			stop()
		elseif Motion.IsOpen(window) then
			close()
		else
			self.Open("Build")
		end
	end
	function self.Update(newState)
		state = newState
		refresh()
	end

	---------------------------------------------------------------- spánek
	local night = New("Frame", { Name = "Night", Position = UDim2.fromOffset(0, -100), Size = UDim2.new(1, 0, 1, 200), BackgroundColor3 = rgb(10, 14, 34), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 7, Parent = gui })
	local snore = Theme.Label({ Name = "Snore", Text = "Z z z", TextSize = 54, Outline = 3, Center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(400, 70), ZIndex = 8, Parent = night })
	Theme.Label({ Name = "Tip", Text = "Move to wake up. Other players can rob you while you sleep!", TextSize = 20, Outline = 2.5, Center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(700, 30), ZIndex = 8, Parent = night })
	local slept = 0
	local function sleeping()
		local on = player:GetAttribute("Sleeping") ~= nil
		slept = os.clock()
		night.Visible = true
		TweenService:Create(night, TweenInfo.new(0.8), { BackgroundTransparency = on and 0.25 or 1 }):Play()
		if not on then
			task.delay(0.8, function()
				night.Visible = player:GetAttribute("Sleeping") ~= nil
			end)
		else
			close()
		end
	end

	---------------------------------------------------------------- co běží pořád
	local asked = 0
	local hidden = {} -- tráva v ohništi, kterou hráč nevidí
	local function tick()
		local now = os.clock()
		if ghost then
			moveGhost()
		end
		if player:GetAttribute("Sleeping") then
			snore.Rotation = math.sin(now * 1.4) * 5
			snore.TextTransparency = 0.25 + math.sin(now * 1.8) * 0.25
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid and now - slept > 1 and now - asked > 0.5 and (humanoid.MoveDirection.Magnitude > 0.1 or humanoid.Jump) then
				asked = now
				action("wake")
			end
		end
		for _, prompt in ipairs(CollectionService:GetTagged("RobPrompt")) do
			if prompt:GetAttribute("Victim") == player.UserId and prompt.Enabled then
				prompt.Enabled = false -- sám sebe hráč neokrade
			end
		end
	end
	self.Tick = tick

	-- Kapradí a tráva by z ohniště trčely, kolem ohně je hráč nevidí.
	local function clearGrass(core)
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { workspace.Terrain }
		hidden[core] = {}
		for _, part in ipairs(workspace:GetPartBoundsInRadius(core.Position, Camps.SeatRing + 1, params)) do
			if part:FindFirstAncestor("Scenery") and not part.CanCollide then
				part.LocalTransparencyModifier = 1
				table.insert(hidden[core], part)
			end
		end
	end

	function self.Start()
		player:GetAttributeChangedSignal("Sleeping"):Connect(sleeping)
		CollectionService:GetInstanceAddedSignal("Campfire"):Connect(clearGrass)
		CollectionService:GetInstanceRemovedSignal("Campfire"):Connect(function(core)
			for _, part in ipairs(hidden[core] or {}) do
				part.LocalTransparencyModifier = 0
			end
			hidden[core] = nil
		end)
		for _, core in ipairs(CollectionService:GetTagged("Campfire")) do
			clearGrass(core)
		end
		RunService.RenderStepped:Connect(tick)
	end
	return self
end

function CampPanel.Play(kind, info)
	if kind == "Built" then
		Sounds.At("SackDrop", info.Position)
		Chests.Burst(info.Position + v(0, 1, 0), { rgb(206, 178, 128), rgb(150, 112, 76) }, 14, 8)
	elseif kind == "FireFed" then
		Sounds.At("BossRage", info.Position, 1.7, 0.4)
		Chests.Burst(info.Position + v(0, 2, 0), { info.Color, rgb(255, 204, 84) }, 26, 18)
	elseif kind == "Robbed" then
		Sounds.Play("AuraBad")
	end
end

return CampPanel
