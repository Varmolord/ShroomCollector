-- Stavění tábora u hráče: pokládání staveb a přísad z batohu (viz Ui/BagPanel a Ui/CraftTab), náhled na zemi (zelený = jde to, červený = nejde), plápolající ohně a spánek.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local CampModels = require(Modules:WaitForChild("CampModels"))
local Camps = require(Modules:WaitForChild("Camps"))
local Materials = require(Modules:WaitForChild("Materials"))
local Chests = require(script.Parent:WaitForChild("Chests"))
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

-- Ohniště, u kterého hráč stojí.
function CampPanel.Near()
	local player = Players.LocalPlayer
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

-- Ohniště, v jehož klidném okruhu hráč stojí. Uvnitř se nebojuje a místo kouzel jsou v HUDu věci k ohni (Ui/CampBar).
function CampPanel.Peaceful()
	local player = Players.LocalPlayer
	if player.GetAttribute and player:GetAttribute("Duel") then
		return nil
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	for _, core in ipairs(root and CollectionService:GetTagged("Campfire") or {}) do
		if Camps.Peaceful({ core }, root.Position) then
			return core
		end
	end
	return nil
end

-- Dva kruhy z teček na zemi: odkud a kam se smí pokládat.
function CampPanel.Ring(center, ring, ray)
	local folder = New("Folder", { Name = "CampRing" })
	for _, radius in ipairs(ring) do
		local count = math.floor(radius * 4.2)
		for index = 1, count do
			local angle = index / count * math.pi * 2
			local spot = center + v(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			local hit = workspace:Raycast(spot + v(0, 12, 0), v(0, -30, 0), ray)
			local dot = Instance.new("Part")
			dot.Name, dot.Size, dot.Material, dot.Color, dot.Transparency = "Dot", v(0.34, 0.12, 0.9), Enum.Material.Neon, Theme.Coin, 0.25
			dot.Anchored, dot.CanCollide, dot.CanTouch, dot.CanQuery, dot.CastShadow = true, false, false, false, false
			dot.CFrame = CFrame.new(hit and hit.Position + v(0, 0.08, 0) or spot) * CFrame.Angles(0, -angle, 0)
			dot.Parent = folder
		end
	end
	folder.Parent = workspace
	return folder
end

function CampPanel.Create(gui, action)
	local player = Players.LocalPlayer
	local ghost = nil -- { Id, Model, Yaw, At, Problem }
	local self = {}

	---------------------------------------------------------------- náhled na zemi
	local hint = New("Frame", { Name = "Placing", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -192), Size = UDim2.fromOffset(520, 112), BackgroundTransparency = 1, Visible = false, ZIndex = 8, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local why = Theme.Pill({ Name = "Why", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Parent = hint }, { Text = "", TextSize = 19, Height = 38, Outline = 2, Border = true })
	local buttons = New("Frame", { Name = "Buttons", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 58), Parent = hint }, { Theme.List("Horizontal", 10, "Center", "Center") })

	local function stop()
		if ghost then
			ghost.Model:Destroy()
			if ghost.Ring then
				ghost.Ring:Destroy()
			end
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
		local place = { Id = ghost.Id, X = ghost.At.X, Z = ghost.At.Z, Yaw = ghost.Yaw, Item = ghost.Item }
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
	Theme.Button({ Name = "Cancel", LayoutOrder = 3, Size = UDim2.fromOffset(150, 54), Parent = buttons }, Theme.Sets.Grey, { Text = "Cancel  [N]", TextSize = 19 }, stop)

	-- id = stavba nebo přísada, held = kterou bylinu hráč drží.
	function self.Begin(id, held)
		stop()
		local model = CampModels.Create(id)
		for _, item in ipairs(model:GetChildren()) do
			item.CanCollide, item.CanQuery, item.CastShadow, item.Transparency, item.Material = false, false, false, 0.45, Enum.Material.SmoothPlastic
			item:SetAttribute("Rest", item.CFrame)
		end
		model.Parent = workspace
		ghost = { Id = id, Item = held, Model = model, Yaw = 0 }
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
		local at, item = hit.Position, Camps.Piece(ghost.Id)
		local fires = CampPanel.Fires()
		if item.Snap then
			local fire = Camps.FireNear(fires, at, 9)
			at = fire and fire.Position or at
		end
		ghost.At = at
		-- Kam se věc smí položit, ukážou dva svítící kruhy kolem nejbližšího ohně.
		local home = not item.Snap and not item.Anywhere and ghost.Id ~= "Campfire" and Camps.FireNear(fires, root.Position, Camps.Reach) or nil
		if home ~= nil and ghost.Home ~= home.Core then
			ghost.Home = home.Core
			if ghost.Ring then
				ghost.Ring:Destroy()
			end
			ghost.Ring = CampPanel.Ring(home.Position, item.Boost and Camps.Offer or { Camps.Around[1] + item.Space * 0.6, Camps.Around[2] }, ray)
		end
		ghost.Problem = Camps.Problem(ghost.Id, at, hit.Normal, root.Position, fires) or Camps.Blocked(ghost.Id, at) and "Something is in the way" or nil
		local base, color = CFrame.new(at) * CFrame.Angles(0, ghost.Yaw, 0), ghost.Problem and BAD or GOOD
		for _, part in ipairs(ghost.Model:GetChildren()) do
			part.CFrame, part.Color = base * part:GetAttribute("Rest"), color
		end
		why.Caption.Text = ghost.Problem or item.Anywhere and "You can sleep here" or item.Name .. ": looks good!"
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
		elseif input.KeyCode == Enum.KeyCode.N or input.KeyCode == Enum.KeyCode.ButtonB then
			stop()
		end
	end)

	---------------------------------------------------------------- spánek
	local night = New("Frame", { Name = "Night", Position = UDim2.fromOffset(0, -100), Size = UDim2.new(1, 0, 1, 200), BackgroundColor3 = rgb(10, 14, 34), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 7, Parent = gui })
	local snore = Theme.Label({ Name = "Snore", Text = "Z z z", TextSize = 54, Outline = 3, Center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(400, 70), ZIndex = 8, Parent = night })
	local tip = Theme.Label({ Name = "Tip", Text = "", TextSize = 20, Outline = 2.5, Center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(700, 30), ZIndex = 8, Parent = night })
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
			local left = (player:GetAttribute("SleepUntil") or 0) - workspace:GetServerTimeNow()
			tip.Text = (left > 0 and "You can get up in " .. math.ceil(left) .. " s." or "Move to get up.") .. " Other players can rob you while you sleep!"
			if humanoid and left <= 0 and now - slept > 1 and now - asked > 0.5 and (humanoid.MoveDirection.Magnitude > 0.1 or humanoid.Jump) then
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
