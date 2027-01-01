-- Houba se brání: když hráč klikne ve špatnou chvíli, vyfoukne oblak spor nebo poryv větru (viz Challenges: Puff, Gust).
-- Kdo je v oblaku, má chvíli spory v očích (efekt se Status.Blind) a skoro nevidí.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Chests = require(script.Parent:WaitForChild("Chests"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Smoke = {}

local New = Theme.New
local SEE = 180
local BLOBS = 9
local CLEAR = 1.2 -- poslední vteřinu se pohled zase vyjasní

local function keys(...)
	local list = {}
	for index, pair in ipairs({ ... }) do
		list[index] = NumberSequenceKeypoint.new(pair[1], pair[2])
	end
	return NumberSequence.new(list)
end

-- Velký oblak kouře, vidí ho všichni okolo.
function Smoke.Puff(position, color)
	if (position - workspace.CurrentCamera.CFrame.Position).Magnitude > SEE then
		return
	end
	local part = New("Part", { Name = "SporePuff", Size = Vector3.one, Position = position + Vector3.new(0, 2, 0), Transparency = 1, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false })
	local light = color:Lerp(Color3.new(1, 1, 1), 0.35)
	local cloud = New("ParticleEmitter", { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(light, color:Lerp(Color3.new(0, 0, 0), 0.25)), Size = keys({ 0, 2.5 }, { 0.25, 9 }, { 1, 14 }), Transparency = keys({ 0, 0.1 }, { 0.5, 0.35 }, { 1, 1 }), Lifetime = NumberRange.new(2.2, 4), Speed = NumberRange.new(5, 15), Drag = 3, SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), LightInfluence = 0.6, Rate = 0, Parent = part })
	local dust = New("ParticleEmitter", { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(light), Size = keys({ 0, 0.5 }, { 1, 0 }), Lifetime = NumberRange.new(1.5, 3), Speed = NumberRange.new(8, 20), Drag = 2, Acceleration = Vector3.new(0, 1.5, 0), SpreadAngle = Vector2.new(180, 180), Rate = 0, Parent = part })
	part.Parent = workspace
	cloud:Emit(46)
	dust:Emit(36)
	Chests.Burst(position + Vector3.new(0, 1, 0), { color, light }, 14, 12)
	Sounds.At("PorciniPlop", position, 0.55)
	task.delay(4.5, part.Destroy, part)
end

-- Poryv větru odhodí hráče od houby.
function Smoke.Gust(position, color)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	Chests.Burst(position + Vector3.new(0, 2, 0), { color, Color3.new(1, 1, 1) }, 22, 9)
	Sounds.At("BossThrow", position, 1.3, 0.8)
	if root then
		local way = root.Position - position
		way = Vector3.new(way.X, 0, way.Z)
		way = way.Magnitude > 0.1 and way.Unit or Vector3.new(0, 0, 1)
		root.AssemblyLinearVelocity = way * 62 + Vector3.new(0, 34, 0)
	end
end

-- Jak moc hráč nevidí: 1 = skoro nic, 0 = jasno.
function Smoke.Cover(left)
	return math.clamp(left / CLEAR, 0, 1)
end

-- Kouř přes obrazovku, ale pod ostatním UI. Vrací funkci(efekty hráče), která se volá pořád dokola.
function Smoke.Create(gui)
	local color = Color3.fromRGB(150, 132, 164)
	local root = New("Frame", { Name = "Spores", Position = UDim2.fromOffset(0, -100), Size = UDim2.new(1, 0, 1, 200), BackgroundColor3 = color, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = -5, Parent = gui })
	local blobs = {}
	for index = 1, BLOBS do
		blobs[index] = New("Frame", { Name = "Blob", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.5 + index % 3 * 0.14, 0.7 + index % 2 * 0.2), BackgroundColor3 = color:Lerp(index % 2 == 0 and Color3.new(1, 1, 1) or Color3.fromRGB(70, 52, 92), 0.3), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = root }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	end
	local blur = New("BlurEffect", { Name = "SporeBlur", Size = 0, Enabled = false, Parent = Lighting })
	return function(effects)
		local left = 0
		for _, effect in ipairs(effects) do
			left = effect.Status.Blind and math.max(left, effect.Left) or left
		end
		local cover = Smoke.Cover(left)
		root.Visible, blur.Enabled = cover > 0, cover > 0
		if cover > 0 then
			local now = os.clock()
			blur.Size = 30 * cover
			root.BackgroundTransparency = 1 - 0.72 * cover
			for index, blob in ipairs(blobs) do
				blob.Position = UDim2.fromScale(0.5 + math.sin(now * 0.35 + index * 2.1) * 0.5, 0.5 + math.cos(now * 0.28 + index * 1.3) * 0.42)
				blob.BackgroundTransparency = 1 - 0.34 * cover
			end
		end
	end
end

return Smoke
