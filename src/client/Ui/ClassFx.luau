-- Schopnosti class u hráče: klávesa Z, první místo na kouzla nad rychlými sloty, tlačítko s odpočtem a efekty ve světě.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Classes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Classes"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local ClassFx = {}

local New = Theme.New
local v = Vector3.new
local SEE = 160
local KEYS = { "Z", "X", "C", "V" } -- klávesy na kouzla

local folder = nil
local moving = {} -- co letí nebo drží na hráči: { Update = function(t) -> hotovo?, Start }

local function part(properties)
	local item = Instance.new("Part")
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
	item.Material = Enum.Material.Neon
	for key, value in pairs(properties) do
		item[key] = value
	end
	item.Parent = folder
	return item
end

local function fade(item, seconds, goal)
	goal.Transparency = 1
	TweenService:Create(item, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	task.delay(seconds, item.Destroy, item)
end

local function wave(position, radius, color)
	local ring = part({ Shape = Enum.PartType.Cylinder, Size = v(0.5, 3, 3), CFrame = CFrame.new(position - v(0, 2.7, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Transparency = 0.25 })
	fade(ring, 0.5, { Size = v(0.15, radius * 2, radius * 2) })
end

-- Dokud se nevrátí true, volá se každý snímek.
local function run(update)
	table.insert(moving, { Update = update, Start = os.clock() })
end

local Shows = {}

function Shows.Bruiser(info, class)
	Sounds.At("BossSlam", info.Position)
	wave(info.Position, class.Ability.Radius, class.Color)
	for index = 1, 12 do
		local angle = index / 12 * math.pi * 2
		local at = info.Position + v(math.cos(angle) * class.Ability.Radius * 0.6, -3, math.sin(angle) * class.Ability.Radius * 0.6)
		local rock = part({ Size = v(1.6, 3, 1.6), CFrame = CFrame.new(at - v(0, 2, 0)) * CFrame.Angles(0.5, angle, 0.3), Color = Color3.fromRGB(128, 112, 98), Material = Enum.Material.Slate })
		TweenService:Create(rock, TweenInfo.new(0.16, Enum.EasingStyle.Back), { CFrame = CFrame.new(at + v(0, 1.4, 0)) * CFrame.Angles(0.5, angle, 0.3) }):Play()
		task.delay(0.6, fade, rock, 0.4, { Size = v(0.5, 0.5, 0.5) })
	end
end

function Shows.Scout(info)
	Sounds.At("BossThrow", info.Position, 1.7)
end

function Shows.Guard(info, class)
	Sounds.At("MagnusIdle", info.Position, 0.9)
	local radius = class.Ability.Radius
	local dome = part({ Shape = Enum.PartType.Ball, Size = v(2, 2, 2), Position = info.Position, Color = class.Color, Transparency = 0.7, Material = Enum.Material.ForceField })
	TweenService:Create(dome, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = v(radius, radius, radius) * 2 }):Play()
	task.delay(class.Ability.Seconds, fade, dome, 0.4, {})
end

function Shows.Lancer(info, class)
	Sounds.At("BossThrow", info.Position, 0.9)
	local flat = v(info.Direction.X, 0, info.Direction.Z).Unit
	local middle = info.Position + flat * class.Ability.Range / 2
	local beam = part({ Size = v(class.Ability.Width, 0.4, class.Ability.Range), CFrame = CFrame.lookAt(middle, middle + flat), Color = class.Color, Transparency = 0.35 })
	fade(beam, 0.45, { Size = v(0.2, 0.2, class.Ability.Range) })
end

function Shows.Sporemage(info, class)
	Sounds.At("VoiceBubble", info.Position, 0.7)
	local radius, spores = class.Ability.Radius, {}
	for index = 1, 34 do
		local size = 0.35 + index % 4 * 0.3
		spores[index] = part({ Shape = Enum.PartType.Ball, Size = v(size, size, size), Position = info.Position, Color = class.Color:Lerp(Color3.new(1, 1, 1), index % 3 * 0.2), Transparency = 0.25 })
	end
	local ground = part({ Shape = Enum.PartType.Cylinder, Size = v(0.2, radius * 2, radius * 2), CFrame = CFrame.new(info.Position - v(0, 2.8, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = class.Color, Transparency = 0.75 })
	run(function(t)
		local over = t > class.Ability.Seconds
		for index, spore in ipairs(spores) do
			if over then
				spore:Destroy()
			else
				local reach = radius * math.sqrt((index * 0.618) % 1) * math.min(1, t * 3)
				local angle = index * 2.4 + t * (0.5 + index % 3 * 0.25)
				spore.Position = info.Position + v(math.cos(angle) * reach, -2 + (index * 0.37 + t * 0.9) % 1 * 5, math.sin(angle) * reach)
			end
		end
		if over then
			ground:Destroy()
		end
		return over
	end)
end

function Shows.Beastfriend(info, class)
	Sounds.At("BossRage", info.Position, 1.5)
	wave(info.Position, 9, class.Color)
	local bits = {}
	for index = 1, 10 do
		bits[index] = part({ Size = v(0.5, 0.5, 0.5), Position = info.Position, Color = index % 2 == 0 and class.Color or Color3.fromRGB(255, 120, 90) })
	end
	run(function(t)
		local root = info.By.Character and info.By.Character:FindFirstChild("HumanoidRootPart")
		local over = t > class.Ability.Seconds or not root
		for index, item in ipairs(bits) do
			if over then
				item:Destroy()
			else
				local angle = index / #bits * math.pi * 2 + t * 4
				item.CFrame = CFrame.new(root.Position + v(math.cos(angle) * 2.6, -2.5 + (index * 0.31 + t) % 1 * 5, math.sin(angle) * 2.6)) * CFrame.Angles(t * 3, t * 5, 0)
			end
		end
		return over
	end)
end

function Shows.Moonblade(info, class)
	Sounds.At("PorciniChop", info.Position, 0.7)
	local flat = v(info.Direction.X, 0, info.Direction.Z).Unit
	local pieces = {}
	for index = 1, 9 do
		local bend = (index - 5) / 4
		pieces[index] = { Item = part({ Size = v(1.5, 0.35, 1.7 - math.abs(bend) * 1.1), Color = class.Color, Transparency = 0.1 }), Offset = CFrame.new(bend * class.Ability.Width, 0, bend * bend * 2.6) * CFrame.Angles(0, -bend * 0.9, 0) }
	end
	run(function(t)
		local far = t * class.Ability.Speed
		local over = far > class.Ability.Range
		local at = CFrame.lookAt(info.Position + flat * far, info.Position + flat * (far + 1))
		for _, piece in ipairs(pieces) do
			if over then
				piece.Item:Destroy()
			else
				piece.Item.CFrame = at * piece.Offset
			end
		end
		return over
	end)
end

function Shows.MyceliumLord(info, class)
	Sounds.At("TreeShake", info.Position, 0.6)
	wave(info.Position, class.Ability.Radius, class.Color)
	for index = 1, 22 do
		local angle = index * 2.4
		local reach = class.Ability.Radius * math.sqrt(index / 22) * 0.95
		local at = info.Position + v(math.cos(angle) * reach, -3, math.sin(angle) * reach)
		local tall = 2.5 + index % 4
		local lean = CFrame.Angles(math.sin(index) * 0.5, angle, math.cos(index) * 0.5)
		local root = part({ Size = v(0.7, 0.4, 0.7), CFrame = CFrame.new(at) * lean, Color = index % 3 == 0 and class.Color or Color3.fromRGB(236, 224, 210), Material = index % 3 == 0 and Enum.Material.Neon or Enum.Material.SmoothPlastic })
		TweenService:Create(root, TweenInfo.new(0.2 + index * 0.01, Enum.EasingStyle.Back), { Size = v(0.5, tall, 0.5), CFrame = CFrame.new(at) * lean * CFrame.new(0, tall / 2, 0) }):Play()
		task.delay(class.Ability.Stun, fade, root, 0.4, { Size = v(0.1, 0.3, 0.1) })
	end
end
ClassFx.Shows = Shows

-- Omráčenému nepříteli krouží kolem hlavy hvězdičky.
function ClassFx.Stun(body)
	local ends = body:GetAttribute("Stunned") or 0
	if not folder or ends <= workspace:GetServerTimeNow() then
		return
	end
	local stars = {}
	for index = 1, 4 do
		stars[index] = part({ Shape = Enum.PartType.Ball, Size = v(0.5, 0.5, 0.5), Position = body.Position, Color = Color3.fromRGB(255, 224, 96) })
	end
	run(function(t)
		local over = not body.Parent or workspace:GetServerTimeNow() > ends
		for index, star in ipairs(stars) do
			if over then
				star:Destroy()
			else
				local angle = index / #stars * math.pi * 2 + t * 6
				star.Position = body.Position + v(math.cos(angle) * 1.7, body.Size.Y / 2 + 0.6, math.sin(angle) * 1.7)
			end
		end
		return over
	end)
end

function ClassFx.Show(info)
	local class = Classes.Get(info.Class)
	if class and folder and (info.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < SEE then
		Shows[info.Class](info, class)
	end
end

---------------------------------------------------------------- ovládání
-- fight = ovládání souboje (míření a úskoky), isBusy = kdy se schopnosti nepoužívají.
function ClassFx.Create(gui, fight, isBusy)
	local player = Players.LocalPlayer
	local self = {}
	local touch = UserInputService.TouchEnabled
	local row = not touch and gui:FindFirstChild("Status") and gui.Status:FindFirstChild("Spells") or nil
	local button, face = Theme.Button({ Name = "Ability", LayoutOrder = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -230, 1, -172), Size = UDim2.fromOffset(58, 58), Visible = false, Parent = row or gui }, Theme.Sets.Slot, { Radius = 14, Lip = 3 }, function()
		self.Use()
	end)
	if not row then
		New("UIScale", { Name = "Scale", Parent = button })
	end
	-- Zbylá místa čekají na další kouzla. Ukážou se až hráči, který má classu.
	local empty = {}
	for index = 2, row and #KEYS or 1 do
		empty[index - 1] = New("Frame", { Name = "Empty" .. index, LayoutOrder = index, Size = UDim2.fromOffset(58, 58), BackgroundColor3 = Theme.Base, BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false, Parent = row }, { Theme.Corner(14), Theme.Stroke(Theme.Edge, 2, true) })
		Theme.Label({ Name = "Key", Text = KEYS[index], TextSize = 14, TextColor3 = Theme.Muted, Outline = 1.5, Position = UDim2.fromOffset(6, 1), Size = UDim2.fromOffset(20, 18), Parent = empty[index - 1] })
	end
	local shade = New("Frame", { Name = "Shade", BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 3, Parent = face }, { Theme.Corner(14) })
	local count = Theme.Label({ Name = "Count", Text = "", TextSize = 24, Outline = 3, Center = true, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = face })
	if not touch then
		Theme.Label({ Name = "Key", Text = KEYS[1], TextSize = 14, Outline = 2, Position = UDim2.fromOffset(6, 1), Size = UDim2.fromOffset(20, 18), ZIndex = 4, Parent = face })
	end
	local shown, picture, class = nil, nil, nil

	function self.Update(state)
		class = Classes.Get(state.Class)
		button.Visible = class ~= nil
		for _, slot in ipairs(empty) do
			slot.Visible = class ~= nil
		end
		if class and shown ~= class.Id then
			shown = class.Id
			if picture then
				picture:Destroy()
			end
			Theme.Paint(face, Theme.Rarity[class.Rarity])
			picture = Icons.Model(class.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromOffset(48, 48), ZIndex = 2, Parent = face })
		end
	end

	-- Kolik sekund zbývá, než půjde schopnost znovu použít.
	function self.Left()
		return math.max(0, (player:GetAttribute("AbilityReady") or 0) - workspace:GetServerTimeNow())
	end

	function self.Use()
		if not class or isBusy() or self.Left() > 0 or fight.Energy() < class.Ability.Energy then
			Motion.Shake(button)
			return false
		end
		local direction = fight.Direction(class.Weapon == "Bow")
		if not direction then
			return false
		end
		if class.Ability.Dash then
			fight.Dash(class.Ability.Dash, 0.24, direction)
		end
		Motion.Bump(face, 0.15)
		Remotes.Fight:FireServer("Ability", direction)
		return true
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode[KEYS[1]] or input.KeyCode == Enum.KeyCode.ButtonR1) then
			self.Use()
		end
	end)
	function self.Tick()
		if class then
			local left = self.Left()
			shade.Size = UDim2.fromScale(1, math.clamp(left / class.Ability.Wait, 0, 1))
			count.Text = left > 0 and tostring(math.ceil(left)) or ""
		end
	end
	return self
end

function ClassFx.Start(self)
	folder = New("Folder", { Name = "AbilityEffects", Parent = workspace })
	RunService.RenderStepped:Connect(function()
		self.Tick()
		for index = #moving, 1, -1 do
			if moving[index].Update(os.clock() - moving[index].Start) then
				table.remove(moving, index)
			end
		end
	end)
end

return ClassFx
