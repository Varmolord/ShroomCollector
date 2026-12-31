-- Načítací obrazovka. Běží jako první, proto nesmí čekat na nic ze zbytku hry a kreslí se jen z rámečků.
-- Zmizí, až klient ohlásí, že je menu hotové (atribut MenuReady), nejpozději ale po MAX_SECONDS.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local MIN_SECONDS, MAX_SECONDS = 2.5, 45
local TIP_SECONDS = 4
local FADE = 0.5
local rgb = Color3.fromRGB
local INK = rgb(28, 43, 42)
local TIPS = {
	"Mr. Porcini only buys mushrooms. Shelby takes fruit and nuts.",
	"Rare variants of a mushroom are worth much more.",
	"Old Reefback's wave can be jumped over.",
	"Careful when you chop a fallen log. Somebody may live inside.",
	"Bring warm clothes to the Frost, or stay near a campfire.",
	"Shelby gets new goods every ten minutes.",
	"Some mushrooms fight back. Read the hint above them.",
	"Bosses live in dungeons. Their attacks always come in the same order, so learn it.",
	"Red shapes on the ground show where the next hit lands. Dodge with Q.",
	"A tired boss takes much more damage. Save your energy for that moment.",
	"Trees grow back twenty minutes after you cut them down.",
	"Glowing pages on the ground are lost recipes. Pick them up.",
	"Ore is much more common in caves than on the surface.",
	"Elites share their reward between everybody who fought them.",
}
local STEPS = { "Waking up the forest...", "Planting mushrooms...", "Opening the market...", "Almost there..." }

local player = Players.LocalPlayer

local function new(class, properties, children)
	local item = Instance.new(class)
	for name, value in pairs(properties) do
		if name ~= "Parent" then
			item[name] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = item
	end
	item.Parent = properties.Parent
	return item
end

local function corner(share)
	return new("UICorner", { CornerRadius = UDim.new(share, 0) })
end

local function box(parent, color, position, size, z, round, rotation)
	return new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = size, ZIndex = z, Rotation = rotation or 0, Parent = parent }, round and { corner(round) } or nil)
end

local function text(parent, value, size, color, position, z, outline)
	return new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = value, TextSize = size, TextColor3 = color, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.new(1, -40, 0, size + 10), TextWrapped = true, ZIndex = z, Parent = parent }, outline and { new("UIStroke", { Color = INK, Thickness = outline }) } or nil)
end

local gui = new("ScreenGui", { Name = "ShroomLoading", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local root = new("CanvasGroup", { Name = "Root", BackgroundColor3 = rgb(126, 196, 180), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })

-- Krajina: slunce, kopce ve třech vrstvách a mezi nimi stromy.
box(root, rgb(255, 240, 196), UDim2.fromScale(0.78, 0.2), UDim2.fromOffset(150, 150), 1, 0.5)
for _, hill in ipairs({
	{ 0.2, 0.92, 0.9, 0.7, rgb(92, 164, 146), 2 }, { 0.85, 0.95, 0.9, 0.75, rgb(92, 164, 146), 2 },
	{ 0.5, 1.06, 1.1, 0.7, rgb(62, 128, 108), 4 }, { 0.02, 1.08, 0.7, 0.62, rgb(38, 92, 78), 6 }, { 0.98, 1.1, 0.8, 0.62, rgb(38, 92, 78), 6 },
}) do
	box(root, hill[5], UDim2.fromScale(hill[1], hill[2]), UDim2.fromScale(hill[3], hill[4]), hill[6], 0.5)
end
box(root, rgb(26, 64, 55), UDim2.fromScale(0.5, 1), UDim2.new(1, 0, 0.26, 0), 7)
for index, tree in ipairs({ { 0.06, 0.66, 1.2 }, { 0.15, 0.71, 0.9 }, { 0.24, 0.72, 0.7 }, { 0.8, 0.72, 0.75 }, { 0.88, 0.69, 1 }, { 0.96, 0.65, 1.3 } }) do
	local dark = index % 2 == 0 and rgb(30, 78, 66) or rgb(26, 70, 59)
	local holder = new("Frame", { Name = "Tree", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(tree[1], tree[2] + 0.18), Size = UDim2.fromOffset(120 * tree[3], 260 * tree[3]), ZIndex = 6, Parent = root })
	box(holder, rgb(58, 44, 38), UDim2.fromScale(0.5, 0.8), UDim2.fromScale(0.14, 0.4), 1)
	for layer = 0, 2 do
		box(holder, dark, UDim2.fromScale(0.5, 0.62 - layer * 0.18), UDim2.fromScale(0.98 - layer * 0.24, 0.3), 2 + layer, 0.5)
	end
end

local middle = new("Frame", { Name = "Middle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 640), ZIndex = 10, Parent = root })
local scale = new("UIScale", { Parent = middle })

-- Muchomůrka, která při načítání poskakuje.
local shroom = new("Frame", { Name = "Shroom", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 250), Size = UDim2.fromOffset(230, 210), ZIndex = 3, Parent = middle })
local stem = box(shroom, INK, UDim2.new(0.5, 0, 0, 158), UDim2.fromOffset(98, 104), 1, 0.36)
box(stem, rgb(255, 240, 214), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -12, 1, -12), 2, 0.34)
for _, side in ipairs({ -1, 1 }) do
	local eye = box(shroom, INK, UDim2.new(0.5, side * 17, 0, 158), UDim2.fromOffset(13, 19), 4, 0.5)
	box(eye, rgb(255, 255, 255), UDim2.fromScale(0.62, 0.3), UDim2.fromOffset(5, 6), 5, 0.5)
	box(shroom, rgb(255, 176, 160), UDim2.new(0.5, side * 31, 0, 172), UDim2.fromOffset(14, 9), 4, 0.5)
end
local clip = new("Frame", { Name = "Cap", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, 0, 0, 126), ZIndex = 6, Parent = shroom })
box(clip, INK, UDim2.new(0.5, 0, 0, 114), UDim2.fromOffset(230, 226), 1, 0.5)
box(clip, rgb(232, 85, 59), UDim2.new(0.5, 0, 0, 114), UDim2.fromOffset(216, 212), 2, 0.5)
for _, spot in ipairs({ { 0.5, 44, 42 }, { 0.24, 78, 32 }, { 0.77, 74, 36 }, { 0.52, 98, 22 } }) do
	box(clip, rgb(255, 246, 226), UDim2.new(spot[1], 0, 0, spot[2]), UDim2.fromOffset(spot[3], spot[3] * 0.76), 3, 0.5)
end
box(shroom, INK, UDim2.new(0.5, 0, 0, 123), UDim2.fromOffset(230, 12), 7, 0.5)

text(middle, "Shroom", 104, INK, UDim2.new(0.5, 0, 0, 319), 4, 7)
text(middle, "Shroom", 104, rgb(255, 112, 92), UDim2.new(0.5, 0, 0, 312), 5, 7)
text(middle, "Collector", 80, INK, UDim2.new(0.5, 0, 0, 405), 6, 7)
text(middle, "Collector", 80, rgb(255, 246, 226), UDim2.new(0.5, 0, 0, 398), 7, 7)

local track = box(middle, INK, UDim2.new(0.5, 0, 0, 498), UDim2.fromOffset(520, 40), 5, 0.5)
track.Name = "Track"
local inside = new("Frame", { Name = "Inside", BackgroundTransparency = 1, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), ZIndex = 2, Parent = track })
local fill = new("Frame", { Name = "Fill", BackgroundColor3 = rgb(245, 169, 28), BorderSizePixel = 0, Size = UDim2.fromScale(0.06, 1), Parent = inside }, {
	corner(0.5),
	new("Frame", { Name = "Shine", BackgroundColor3 = rgb(255, 211, 106), BorderSizePixel = 0, Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(1, -16, 0.22, 0) }, { corner(0.5) }),
})
local status = text(middle, STEPS[1], 21, rgb(255, 255, 255), UDim2.new(0.5, 0, 0, 497), 8, 2.5)
status.Name = "Step"
local tip = text(middle, TIPS[1], 22, rgb(222, 240, 230), UDim2.new(0.5, 0, 0, 556), 5, 2.5)
tip.Name = "Tip"

ReplicatedFirst:RemoveDefaultLoadingScreen()
gui.Parent = player:WaitForChild("PlayerGui")

-- Jak daleko načítání je, podle toho, co už opravdu dorazilo.
local function progress()
	if player:GetAttribute("MenuReady") then
		return 1
	end
	local done = 0.08
	if game:IsLoaded() then
		done += 0.37
	end
	for _, name in ipairs({ "Modules", "Icons", "Mushrooms" }) do
		if ReplicatedStorage:FindFirstChild(name) then
			done += 0.1
		end
	end
	if player.Character then
		done += 0.13
	end
	return done
end

local start, shown = os.clock(), 0.06
local lastTip, tipIndex = start, math.random(#TIPS)
tip.Text = TIPS[tipIndex]
local connection
connection = RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local size = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(size.X / 860, size.Y / 700), 0.4, 1.4)
	shown += (progress() - shown) * (1 - math.exp(-dt * 3.5))
	fill.Size = UDim2.fromScale(math.clamp(shown, 0.06, 1), 1)
	status.Text = STEPS[math.clamp(math.floor(shown * #STEPS) + 1, 1, #STEPS)]
	-- Poskok: při dopadu se houba trochu rozplácne.
	local hop = math.abs(math.sin((now - start) * 3.4))
	local squash = 1 - math.min(hop * 4, 1)
	shroom.Position = UDim2.new(0.5, 0, 0, 250 - hop * 26)
	shroom.Rotation = math.sin((now - start) * 1.7) * 4
	stem.Size = UDim2.fromOffset(98 + squash * 10, 104 - squash * 8)
	if now - lastTip > TIP_SECONDS then
		lastTip, tipIndex = now, tipIndex % #TIPS + 1
		tip.Text = TIPS[tipIndex]
	end
end)

while true do
	local waited = os.clock() - start
	if player:GetAttribute("MenuReady") and waited > MIN_SECONDS and shown > 0.97 or waited > MAX_SECONDS then
		break
	end
	task.wait(0.1)
end
TweenService:Create(root, TweenInfo.new(FADE), { GroupTransparency = 1 }):Play()
task.wait(FADE)
connection:Disconnect()
gui:Destroy()
