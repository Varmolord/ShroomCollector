-- Jízda na koni u mého hráče: posed, ovládání a tlačítko na sesednutí. Kůň bez úplné výstroje se řídí sám a hráč se jen veze.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Riding = {}

local SIT = { R15 = "rbxassetid://2506281703", R6 = "rbxassetid://178130996" } -- výchozí posed postav z Robloxu
local ROAM = 70 -- jak daleko od místa, kde hráč nasedl, se kůň zatoulá

local function controls()
	local ok, result = pcall(function()
		return require(Players.LocalPlayer.PlayerScripts.PlayerModule):GetControls()
	end)
	return ok and result or nil
end

-- Kam si kůň půjde sám: nový směr, když minulý vypršel, narazil nebo je moc daleko. Vrací směr (nula = zastaví se a pase) a na jak dlouho.
function Riding.Wander(position, home, blocked, random)
	local away = Vector3.new(position.X - home.X, 0, position.Z - home.Z)
	if away.Magnitude > ROAM then
		return -away.Unit, 4
	elseif not blocked and random() < 0.35 then
		return Vector3.zero, 2 + random() * 3
	end
	local angle = random() * math.pi * 2
	return Vector3.new(math.cos(angle), 0, math.sin(angle)), 2.5 + random() * 4
end

-- Před koněm je voda, hluboká strž nebo zeď?
local function blocked(root, way, params)
	local ahead = root.Position + way * 9
	local wall = workspace:Raycast(root.Position, way * 8, params)
	local ground = workspace:Raycast(ahead + Vector3.new(0, 4, 0), Vector3.new(0, -24, 0), params)
	return wall ~= nil or ground == nil or ground.Material == Enum.Material.Water or math.abs(ground.Position.Y - (root.Position.Y - 6)) > 7 or WorldMap.InTown(ahead.X, ahead.Z) and not WorldMap.InTown(root.Position.X, root.Position.Z)
end

function Riding.Create(gui, action)
	local player = Players.LocalPlayer
	local touch = UserInputService.TouchEnabled
	local button = Theme.Button({ Name = "GetOff", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -236), Size = UDim2.fromOffset(170, 42), Visible = false, ZIndex = 6, Parent = gui }, Theme.Sets.Panel, { Text = touch and "Get off" or "X  Get off", TextSize = 18, Radius = 14, Lip = 4 }, function()
		action("petRide", player:GetAttribute("Ride"))
	end)
	local track, free, home, way, till = nil, false, nil, Vector3.zero, 0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local function seat(on)
		if track then
			track:Stop(0.2)
			track = nil
		end
		local humanoid = on and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local pose = Instance.new("Animation")
			pose.AnimationId = humanoid.RigType == Enum.HumanoidRigType.R15 and SIT.R15 or SIT.R6
			local ok, loaded = pcall(animator.LoadAnimation, animator, pose)
			if ok and loaded then
				track = loaded
				-- Nad chůzí, ale pod sekáním a střelbou.
				track.Priority, track.Looped = Enum.AnimationPriority.Movement, true
				track:Play(0.2)
			end
		end
	end

	local function setFree(on)
		if on == free then
			return
		end
		free = on
		local control = controls()
		if control then
			if on then
				control:Disable()
			else
				control:Enable()
			end
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		home, way, till = root and root.Position, Vector3.zero, 0
	end

	local function sync()
		local on = player:GetAttribute("Ride") ~= nil
		button.Visible = on
		seat(on)
		setFree(on and player:GetAttribute("RideFree") == true)
	end
	player:GetAttributeChangedSignal("Ride"):Connect(sync)
	player:GetAttributeChangedSignal("RideFree"):Connect(function()
		setFree(player:GetAttribute("Ride") ~= nil and player:GetAttribute("RideFree") == true)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.X and player:GetAttribute("Ride") then
			action("petRide", player:GetAttribute("Ride"))
		end
	end)
	RunService.Heartbeat:Connect(function()
		if not free then
			return
		end
		local character = player.Character
		local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or not home then
			return
		end
		params.FilterDescendantsInstances = { character }
		local stuck = way.Magnitude > 0 and blocked(root, way, params)
		if os.clock() > till or stuck then
			local seconds
			way, seconds = Riding.Wander(root.Position, home, stuck, math.random)
			till = os.clock() + (stuck and 0.6 or seconds)
		end
		humanoid:Move(way)
	end)
end

return Riding
