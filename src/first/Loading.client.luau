-- Načítací obrazovka. Běží jako první, proto nesmí čekat na nic ze zbytku hry a kreslí se jen z rámečků.
-- Je to noční les, nad kterým se pomalu rozednívá: čím víc je načteno, tím je světleji. Po cestičce dole přitom hopká houba.
-- Zmizí, až klient ohlásí, že je menu hotové (atribut MenuReady), nejpozději ale po MAX_SECONDS.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local MIN_SECONDS, MAX_SECONDS = 2.5, 45
local TIP_SECONDS = 5
local FADE = 0.6
local rgb = Color3.fromRGB
local INK, CREAM, BRASS = rgb(11, 18, 17), rgb(255, 246, 226), rgb(184, 146, 74)
local TIPS = {
	"Bram gives every newcomer a weapon that suits their class. Go and see him first.",
	"Without a backpack you can carry only what fits in your pockets. Nettie sews them from leather.",
	"A full sword swing hurts many times more than a quick one. Wait for the little bar.",
	"The longer you draw a bow, the farther the arrow flies.",
	"Staffs take mana, the blue arc next to you. It comes back by itself.",
	"Mr. Porcini only buys mushrooms. Shelby takes fruit and nuts.",
	"Rare variants of a mushroom are worth much more.",
	"Careful when you chop a fallen log. Somebody may live inside.",
	"Bring warm clothes to the Frost, or stay near a campfire.",
	"Red shapes on the ground show where the next hit lands. Dodge with left Ctrl.",
	"Bosses live in dungeons. Their attacks always come in the same order, so learn it.",
	"Barnaby pours drinks until late at night. Then he goes to sleep, so walk softly.",
	"Old scrolls and spellbooks hide in chests. Velvet can write them on your gear.",
	"Glowing pages on the ground are lost recipes. Pick them up.",
	"Ore is much more common in caves than on the surface.",
	"Elites share their reward between everybody who fought them.",
}
local STEPS = { "Waking up the forest", "Planting mushrooms", "Lighting the lanterns", "Almost there" }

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

local function box(parent, color, position, size, z, round, rotation, clear)
	return new("Frame", { BackgroundColor3 = color, BackgroundTransparency = clear or 0, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = size, ZIndex = z, Rotation = rotation or 0, Parent = parent }, round and { new("UICorner", { CornerRadius = UDim.new(round, 0) }) } or nil)
end

local function text(parent, font, value, size, color, position, z)
	return new("TextLabel", { BackgroundTransparency = 1, Font = font, Text = value, TextSize = size, TextColor3 = color, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.new(1, 0, 0, size + 14), TextWrapped = true, ZIndex = z, Parent = parent })
end

local gui = new("ScreenGui", { Name = "ShroomLoading", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local root = new("CanvasGroup", { Name = "Root", BackgroundColor3 = rgb(22, 42, 52), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })

-- Obloha odshora dolů: barva noci a barva rána, mezi nimi se přechází podle načítání.
local SKY = {
	{ rgb(14, 26, 38), rgb(64, 120, 142) }, { rgb(17, 33, 46), rgb(84, 142, 158) }, { rgb(21, 42, 54), rgb(112, 164, 168) }, { rgb(26, 52, 62), rgb(150, 186, 172) },
	{ rgb(33, 63, 70), rgb(196, 204, 168) }, { rgb(42, 76, 78), rgb(236, 210, 154) }, { rgb(54, 90, 86), rgb(250, 204, 136) }, { rgb(66, 102, 92), rgb(252, 192, 122) },
}
local sky = new("Frame", { Name = "Sky", BackgroundColor3 = rgb(255, 255, 255), BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.78), Parent = root })
local colors = new("UIGradient", { Rotation = 90, Parent = sky })
local function paintSky(dawn)
	local points = {}
	for index, pair in ipairs(SKY) do
		points[index] = ColorSequenceKeypoint.new((index - 1) / (#SKY - 1), pair[1]:Lerp(pair[2], dawn))
	end
	colors.Color = ColorSequence.new(points)
end
local stars = {}
for index = 1, 26 do
	local size = 2 + index % 3
	stars[index] = box(root, CREAM, UDim2.fromScale((index * 0.618) % 1, 0.03 + (index * 0.377) % 0.36), UDim2.fromOffset(size, size), 2, 0.5)
end
-- Slunce vychází zpoza stromů.
local sun = new("Frame", { Name = "Sun", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.72, 0.8), Size = UDim2.fromOffset(150, 150), ZIndex = 2, Parent = root })
for layer, info in ipairs({ { 4.4, 0.96 }, { 3.6, 0.95 }, { 2.9, 0.94 }, { 2.3, 0.92 }, { 1.8, 0.89 }, { 1.4, 0.84 }, { 1, 0 } }) do
	box(sun, rgb(255, 240, 200), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(info[1], info[1]), layer, 0.5, 0, info[2])
end

-- Smrk z pootočených čtverců: každé patro vykoukne zpod toho nad ním jako trojúhelník.
local layers = {}
local function pine(parent, x, height, color, list)
	local holder = new("Frame", { Name = "Pine", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(x, 1), Size = UDim2.fromOffset(height * 0.5, height), Parent = parent })
	table.insert(list, box(holder, color, UDim2.fromScale(0.5, 0.86), UDim2.new(0.09, 0, 0.34, 0), 1))
	for tier = 0, 4 do
		local wide = height * (0.3 - tier * 0.047)
		table.insert(list, box(holder, color, UDim2.fromScale(0.5, 0.7 - tier * 0.125), UDim2.fromOffset(wide, wide), 2 + tier, 0.08, 45))
	end
end
-- Tři řady lesa, každá má vlastní zem. Blízké řady jsou tmavší a při načítání se posouvají víc.
for row, info in ipairs({
	{ Top = 0.74, Count = 15, Height = 210, Night = rgb(38, 70, 70), Day = rgb(122, 158, 136), Drift = 10 },
	{ Top = 0.83, Count = 11, Height = 300, Night = rgb(24, 50, 50), Day = rgb(66, 108, 92), Drift = 24 },
	{ Top = 0.95, Count = 8, Height = 430, Night = rgb(11, 27, 27), Day = rgb(24, 52, 46), Drift = 46, Gap = true },
}) do
	local list = {}
	local holder = new("Frame", { Name = "Row" .. row, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, info.Top), Size = UDim2.new(1.1, 0, 0, info.Height), ZIndex = 2 + row * 2, Parent = root })
	for index = 1, info.Count do
		local x = (index - 0.5) / info.Count + math.sin(index * 5.3 + row) * 0.018
		-- V první řadě zůstane uprostřed průhled na nápis.
		if not info.Gap or math.abs(x - 0.5) > 0.27 then
			pine(holder, x, info.Height * (0.74 + (index * 0.37 + row * 0.2) % 0.3), info.Night, list)
		end
	end
	table.insert(list, box(root, info.Night, UDim2.fromScale(0.5, info.Top + 0.25), UDim2.new(1, 0, 0.5, 4), 2 + row * 2))
	layers[row] = { Holder = holder, List = list, Night = info.Night, Day = info.Day, Drift = info.Drift, Top = info.Top }
	-- Pruh mlhy před každou řadou.
	box(root, rgb(214, 234, 224), UDim2.fromScale(0.5, info.Top + 0.012), UDim2.fromScale(1.2, 0.035), 3 + row * 2, 0.5, 0, 0.93)
end
local flies = {}
for index = 1, 16 do
	flies[index] = box(root, rgb(255, 226, 120), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(5, 5), 10, 0.5)
end

local middle = new("Frame", { Name = "Middle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(820, 660), ZIndex = 12, Parent = root })
local scale = new("UIScale", { Parent = middle })
-- Tmavý obláček pod písmem, ať je čitelné i ráno.
local first, second = UDim2.new(0.5, 0, 0, 150), UDim2.new(0.5, 0, 0, 252)
for _, info in ipairs({ { "Forest", 118, first, CREAM }, { "Exploration", 78, second, rgb(255, 214, 128) } }) do
	text(middle, Enum.Font.Merriweather, info[1], info[2], INK, info[3] + UDim2.fromOffset(0, 5), 3).TextTransparency = 0.35
	text(middle, Enum.Font.Merriweather, info[1], info[2], info[4], info[3], 4)
end
box(middle, BRASS, UDim2.new(0.5, 0, 0, 320), UDim2.fromOffset(420, 2), 4)
box(middle, BRASS, UDim2.new(0.5, 0, 0, 320), UDim2.fromOffset(12, 12), 5, nil, 45)

-- Cestička s houbou.
local WIDE = 560
local track = box(middle, INK, UDim2.new(0.5, 0, 0, 520), UDim2.fromOffset(WIDE + 8, 14), 5, 0.5)
track.Name = "Track"
new("UIStroke", { Color = BRASS, Thickness = 1.5, Parent = track })
local fill = new("Frame", { Name = "Fill", BackgroundColor3 = rgb(227, 177, 82), BorderSizePixel = 0, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(0.06, 0, 1, -8), ZIndex = 2, Parent = track }, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
local shroom = new("Frame", { Name = "Shroom", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 514), Size = UDim2.fromOffset(62, 60), ZIndex = 6, Parent = middle })
local stem = box(shroom, CREAM, UDim2.new(0.5, 0, 0, 44), UDim2.fromOffset(28, 31), 1, 0.38)
for _, side in ipairs({ -1, 1 }) do
	box(shroom, INK, UDim2.new(0.5, side * 6 + 2, 0, 42), UDim2.fromOffset(4, 6), 2, 0.5)
end
local clip = new("Frame", { Name = "Cap", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, 0, 0, 34), ZIndex = 3, Parent = shroom })
box(clip, rgb(210, 66, 48), UDim2.new(0.5, 0, 0, 31), UDim2.fromOffset(62, 60), 1, 0.5)
for _, spot in ipairs({ { 0.5, 11, 12 }, { 0.22, 22, 9 }, { 0.78, 21, 10 } }) do
	box(clip, CREAM, UDim2.new(spot[1], 0, 0, spot[2]), UDim2.fromOffset(spot[3], spot[3] * 0.74), 2, 0.5)
end
local status = text(middle, Enum.Font.GothamBold, STEPS[1], 17, rgb(226, 236, 230), UDim2.new(0.5, 0, 0, 548), 5)
status.Name = "Step"
local tip = text(root, Enum.Font.GothamMedium, TIPS[1], 19, rgb(206, 222, 214), UDim2.new(0.5, 0, 1, -44), 14)
tip.Name, tip.Size = "Tip", UDim2.new(1, -60, 0, 50)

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

-- Obraz pro dané načtení (0 až 1) a čas.
local painted = -1
local function paint(shown, time)
	fill.Size = UDim2.new(math.clamp(shown, 0.04, 1), -8 * shown, 1, -8)
	status.Text = STEPS[math.clamp(math.floor(shown * #STEPS) + 1, 1, #STEPS)]
	local dawn = math.clamp(shown, 0, 1) ^ 1.3
	-- Přebarvuje se, jen když se svítání pohne. Dílků jsou stovky.
	if math.abs(dawn - painted) > 0.008 then
		painted = dawn
		paintSky(dawn)
		for _, star in ipairs(stars) do
			star.BackgroundTransparency = math.min(1, 0.15 + dawn * 1.5)
		end
		for _, layer in ipairs(layers) do
			local color = layer.Night:Lerp(layer.Day, dawn)
			for _, item in ipairs(layer.List) do
				item.BackgroundColor3 = color
			end
		end
	end
	sun.Position = UDim2.fromScale(0.72, 0.84 - dawn * 0.4)
	for _, layer in ipairs(layers) do
		layer.Holder.Position = UDim2.new(0.5, (0.5 - shown) * layer.Drift, layer.Top, 2)
	end
	for index, fly in ipairs(flies) do
		local swing = time * (0.25 + index % 4 * 0.07) + index * 2.1
		fly.Position = UDim2.fromScale(0.5 + math.sin(swing) * (0.16 + index * 0.02), 0.66 + math.sin(swing * 1.7 + index) * 0.12 + index % 3 * 0.05)
		fly.BackgroundTransparency = 0.25 + 0.6 * math.abs(math.sin(time * 1.6 + index))
	end
	-- Houba hopká po cestičce, při dopadu se trochu rozplácne.
	local hop = math.abs(math.sin(time * 5))
	local squash = 1 - math.min(hop * 4, 1)
	shroom.Position = UDim2.new(0.5, (math.clamp(shown, 0.04, 1) - 0.5) * WIDE, 0, 515 - hop * 15)
	shroom.Rotation = math.sin(time * 5) * 6
	stem.Size = UDim2.fromOffset(28 + squash * 4, 31 - squash * 3)
end

local start, shown = os.clock(), 0.06
local lastTip, tipIndex = start, math.random(#TIPS)
tip.Text = TIPS[tipIndex]
paint(shown, 0)
local connection
connection = RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local size = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(size.X / 900, size.Y / 720), 0.4, 1.5)
	shown += (progress() - shown) * (1 - math.exp(-dt * 3.5))
	paint(shown, now - start)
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
