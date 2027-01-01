-- Otočná postava hráče v jeho výbavě a souhrn jejích statů.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Progression = require(Modules:WaitForChild("Progression"))
local Weapons = require(Modules:WaitForChild("Weapons"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local HeroView = {}

local New = Theme.New

-- Souhrn statů postavy. Vrací seznam { název, hodnota }.
function HeroView.Totals(state)
	-- Ukazuje se síla s tasenou zbraní, i když má hráč zrovna v ruce prut.
	state = setmetatable({ Hand = "Weapon" }, { __index = state })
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
function HeroView.Copy(character)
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

-- Postava na pódiu stage, otáčí se tažením. Vrací funkci, která ji znovu oblékne.
function HeroView.Create(stage, window)
	local turn = 0.35
	local screen = New("ViewportFrame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(190, 184, 200), LightColor = Color3.fromRGB(255, 240, 214), LightDirection = Vector3.new(0.5, -1, -0.7), ZIndex = 2, Parent = stage })
	local world = New("WorldModel", { Parent = screen })
	local camera = New("Camera", { FieldOfView = 34, Parent = screen })
	screen.CurrentCamera = camera
	local middle, tall = Vector3.zero, 5

	local function aim()
		local distance = tall * 0.78 / math.tan(math.rad(17))
		local offset = Vector3.new(math.sin(turn), 0.16, -math.cos(turn)).Unit * distance
		camera.CFrame = CFrame.lookAt(middle + offset, middle)
	end
	local worn = nil
	-- state = když se od minule nic na postavě nezměnilo, zůstane, jak je. Bez něj se převlékne vždycky.
	local function dress(state)
		local character = Players.LocalPlayer.Character
		local looks = { tostring(character), tostring(state and state.Outfit) }
		for _, item in ipairs(character and state and character:GetChildren() or {}) do
			table.insert(looks, item.Name)
		end
		for kind, uid in pairs(state and state.Worn or {}) do
			table.insert(looks, kind .. uid .. tostring(state.Gears[uid] and state.Gears[uid].Level))
		end
		table.sort(looks)
		local now = table.concat(looks, ",")
		if state and now == worn then
			return
		end
		worn = state and now
		-- Stará kopie chviličku počká, než se vykreslí nová.
		for _, old in ipairs(world:GetChildren()) do
			task.delay(0.1, old.Destroy, old)
		end
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local copy = root and HeroView.Copy(character)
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
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragged and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			turn += (dragged - input.Position.X) * 0.012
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
		if window.Visible and stage.Visible and UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR1) then
			turn += (dt or 0) * 2.4
			aim()
		end
	end)

	return dress
end

return HeroView
