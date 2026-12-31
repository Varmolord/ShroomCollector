-- Bossové v dungeonech u hráče: varovné tvary na zemi, vlny, padající kusy a pruh života s radou, co se děje.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Bosses = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("DungeonBosses"))
local EnemyData = require(ReplicatedStorage.Modules:WaitForChild("EnemyData"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Danger = {}

local New = Theme.New
local v = Vector3.new
local FLOOR = 0.25 -- jak vysoko nad podlahou se varování kreslí
local WARN = Color3.fromRGB(255, 70, 50)

local folder = nil
local warnings, rings = {}, {}

local function flatPart(size, cframe, color, transparency, shape)
	local item = Instance.new("Part")
	item.Shape = shape or Enum.PartType.Block
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
	item.Material, item.Size, item.CFrame, item.Color, item.Transparency = Enum.Material.Neon, size, cframe, color, transparency
	item.Parent = folder
	return item
end

-- Kousky, ze kterých se tvar poskládá: { velikost, poloha, druh }. fill = jak velká část už je zaplněná.
function Danger.Pieces(shape, fill)
	local pieces = {}
	if shape.Shape == "Circle" then
		table.insert(pieces, { v(0.12, shape.Radius * 2 * fill, shape.Radius * 2 * fill), CFrame.new(shape.Position + v(0, FLOOR, 0)) * CFrame.Angles(0, 0, math.pi / 2), "Disc" })
		return pieces
	end
	local start = shape.Position + v(0, FLOOR, 0)
	if shape.Shape == "Line" then
		local length = shape.Length * fill
		local way = CFrame.lookAt(start, start + shape.Direction)
		table.insert(pieces, { v(shape.Width, 0.12, length), way * CFrame.new(0, 0, -length / 2), "Block" })
		return pieces
	end
	-- Výseč z úzkých pruhů.
	local count = math.max(5, math.ceil(shape.Angle / 7))
	local length = shape.Radius * fill
	for index = 1, count do
		local degrees = -shape.Angle + (index - 0.5) / count * shape.Angle * 2
		local direction = Bosses.Turn(shape.Direction, degrees)
		local width = 2 * shape.Radius * math.tan(math.rad(shape.Angle / count))
		-- Trojúhelník ze dvou klínů by byl přesnější, pruh zúžený o třetinu ale stačí a je levnější.
		local way = CFrame.lookAt(start, start + direction)
		table.insert(pieces, { v(width * fill * 0.72, 0.12, length * 0.62), way * CFrame.new(0, 0, -length * 0.69), "Block" })
		table.insert(pieces, { v(width * fill * 0.34, 0.12, length * 0.4), way * CFrame.new(0, 0, -length * 0.2), "Block" })
	end
	return pieces
end

local function draw(shape, fill, color, transparency)
	local items = {}
	for _, piece in ipairs(Danger.Pieces(shape, fill)) do
		table.insert(items, flatPart(piece[1], piece[2], color, transparency, piece[3] == "Disc" and Enum.PartType.Cylinder or nil))
	end
	return items
end

function Danger.Show(info)
	local camera = workspace.CurrentCamera.CFrame.Position
	for _, shape in ipairs(info.Shapes) do
		if (shape.Position - camera).Magnitude > 220 then
			continue
		end
		local warning = { Shape = shape, Start = os.clock(), Seconds = math.max(0.1, info.Seconds), Base = draw(shape, 1, WARN, 0.72), Fill = draw(shape, 0.02, WARN, 0.35), Color = info.Color }
		if info.Falling then
			-- Nad kruhem visí kus, který spadne přesně ve chvíli zásahu.
			local template = ReplicatedStorage:FindFirstChild("Creatures") and ReplicatedStorage.Creatures:FindFirstChild(info.Ice and "IceCrystals" or "Cocoon")
			if template then
				warning.Drop = template:Clone()
				warning.Drop.Parent = folder
			end
		end
		if info.Rock then
			-- Kámen ze sopky nebo hvězda letí šikmo z velké výšky.
			warning.Drop = Instance.new("Model")
			for index = 0, 5 do
				local size = info.Rock * (1 - index * 0.14)
				local piece = flatPart(v(size, size, size), CFrame.new(v(0.35, 1, 0.2) * index * info.Rock * 0.8), index == 0 and info.Color:Lerp(Color3.new(1, 1, 1), 0.35) or info.Color, index * 0.15, Enum.PartType.Ball)
				piece.Parent = warning.Drop
				warning.Drop.PrimaryPart = warning.Drop.PrimaryPart or piece
			end
			warning.Drop.Parent, warning.Rock = folder, true
		end
		table.insert(warnings, warning)
	end
	if not info.Rock then
		Sounds.Play("BossWarn", 1.1)
	end
end

local function burst(position, radius, color)
	local disc = flatPart(v(0.3, radius, radius), CFrame.new(position + v(0, FLOOR, 0)) * CFrame.Angles(0, 0, math.pi / 2), color, 0.2, Enum.PartType.Cylinder)
	TweenService:Create(disc, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = v(0.1, radius * 2.4, radius * 2.4), Transparency = 1 }):Play()
	task.delay(0.35, disc.Destroy, disc)
end

function Danger.Hit(info)
	burst(info.Position, info.Radius, info.Color)
	Sounds.At("BossSlam", info.Position)
end

function Danger.Ring(info)
	if (info.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 220 then
		return
	end
	local ring = { Center = info.Position, Reach = info.Reach, Speed = info.Speed, Start = os.clock(), Parts = {} }
	for index = 1, 36 do
		ring.Parts[index] = flatPart(v(1, 1.6, 1.1), CFrame.new(info.Position), info.Color, 0.25)
	end
	table.insert(rings, ring)
	Sounds.At("BossSlam", info.Position)
end

---------------------------------------------------------------- pruh bosse
function Danger.Create(gui)
	local root = New("Frame", { Name = "DungeonBoss", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(620, 140), BackgroundTransparency = 1, Visible = false, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local medallion = New("Frame", { Name = "Face", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(94, 94), BackgroundColor3 = Theme.Sets.Purple.Dark, BorderSizePixel = 0, ZIndex = 3, Parent = root }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Theme.Stroke(Theme.Ink, 4, true) })
	local title = Theme.Label({ Name = "Title", Text = "", TextSize = 28, Outline = 3, Position = UDim2.fromOffset(106, 0), Size = UDim2.new(1, -230, 0, 34), Parent = root })
	local pips = New("Frame", { Name = "Phases", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(100, 24), BackgroundTransparency = 1, Parent = root }, { Theme.List("Horizontal", 7, "Right", "Center") })
	local bar, fill, label = Theme.Bar({ Name = "Health", Position = UDim2.fromOffset(82, 38), Size = UDim2.new(1, -82, 0, 38), Parent = root }, Theme.Sets.Purple.Main, Theme.Sets.Purple.Light, 21)
	Theme.Stroke(Theme.Ink, 3, true).Parent = bar
	-- Čárky, kde začíná další fáze.
	local marks = {}
	local hint = Theme.Pill({ Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 30, 0, 86), Visible = false, Parent = root }, { Text = "", TextSize = 21, Height = 40, Back = Theme.Sets.Crimson.Main, Outline = 2, Border = true })
	local shown, face = nil, nil

	local self = {}
	function self.Show(body)
		if body ~= shown then
			shown = body
			root.Visible = body ~= nil
			if not body then
				return
			end
			local boss = Bosses.List[body.Name]
			title.Text = boss.Name .. "  Lv " .. EnemyData[body.Name].Level
			if face then
				face:Destroy()
			end
			face = Icons.Model(EnemyData[body.Name].Model, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(104, 104), ZIndex = 4, Parent = medallion })
			for _, item in ipairs(marks) do
				item:Destroy()
			end
			marks = {}
			for index, phase in ipairs(boss.Phases) do
				table.insert(marks, New("Frame", { Name = "Pip" .. index, LayoutOrder = index, Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = pips }, { Theme.Corner(10), Theme.Stroke(Theme.Sets.Purple.Light, 2.5, true) }))
				if index > 1 then
					table.insert(marks, New("Frame", { Name = "Mark" .. index, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(phase.Below, 0), Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, ZIndex = 2, Parent = bar.Inside }))
				end
			end
			Motion.PopIn(root)
		end
		if not body then
			return
		end
		local hp, most = body:GetAttribute("HP") or 0, body:GetAttribute("MaxHP") or 1
		label.Text = Theme.Number(hp) .. " / " .. Theme.Number(most)
		Theme.Fill(fill, hp / most)
		local phase = body:GetAttribute("Phase") or 1
		for index = 1, #Bosses.List[body.Name].Phases do
			pips["Pip" .. index].BackgroundColor3 = index < phase and Theme.Sets.Grey.Main or index == phase and Theme.Sets.Purple.Light or Theme.Ink
		end
		local text, resting = body:GetAttribute("Hint"), body:GetAttribute("Resting") == true
		if hint.Caption.Text ~= (text or "") then
			hint.Caption.Text = text or ""
			if text then
				Motion.Bump(hint, 0.12)
			end
		end
		hint.Visible = text ~= nil
		hint.BackgroundColor3 = resting and Theme.Sets.Green.Main or Theme.Sets.Crimson.Main
	end
	Danger.Bar = self
	return self
end

function Danger.Start()
	folder = Instance.new("Folder")
	folder.Name = "Danger"
	folder.Parent = workspace
	local nextLook = 0
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for index = #warnings, 1, -1 do
			local warning = warnings[index]
			local t = (now - warning.Start) / warning.Seconds
			if t >= 1 then
				for _, list in ipairs({ warning.Base, warning.Fill }) do
					for _, item in ipairs(list) do
						item:Destroy()
					end
				end
				if warning.Drop then
					warning.Drop:Destroy()
				end
				local shape = warning.Shape
				local middle = shape.Shape == "Circle" and shape.Position or shape.Position + shape.Direction * (shape.Length or shape.Radius) * 0.5
				burst(middle, shape.Shape == "Line" and shape.Width or shape.Radius * (shape.Shape == "Cone" and 0.6 or 1), warning.Color)
				Sounds.At("BossSlam", middle, 1.15, 0.8)
				table.remove(warnings, index)
			else
				-- Výplň roste, zásah přijde přesně ve chvíli, kdy tvar zaplní.
				for order, piece in ipairs(Danger.Pieces(warning.Shape, math.max(0.02, t))) do
					local item = warning.Fill[order]
					item.Size, item.CFrame = piece[1], piece[2] + v(0, 0.06, 0)
				end
				if warning.Rock then
					warning.Drop:PivotTo(CFrame.new(warning.Shape.Position + v(0.35, 1, 0.2) * 130 * (1 - t)))
				elseif warning.Drop then
					warning.Drop:PivotTo(CFrame.new(warning.Shape.Position + v(0, 30 * (1 - t * t), 0)) * CFrame.Angles(math.pi, now, 0))
				end
			end
		end
		for index = #rings, 1, -1 do
			local ring = rings[index]
			local reach = 6 + (now - ring.Start) * ring.Speed
			local over = reach > ring.Reach
			for order, item in ipairs(ring.Parts) do
				if over then
					item:Destroy()
				else
					local angle = order / #ring.Parts * math.pi * 2
					item.Size = v(2 * math.pi * reach / #ring.Parts * 1.05, 1.7, 1.2)
					item.CFrame = CFrame.new(ring.Center) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.9, -reach)
					item.Transparency = 0.25 + 0.6 * math.max(0, reach / ring.Reach - 0.75) * 4 * 0.6
				end
			end
			if over then
				table.remove(rings, index)
			end
		end
		-- Který boss je zrovna u hráče.
		if Danger.Bar and now > nextLook then
			nextLook = now + 0.1
			local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			local near = nil
			for _, body in ipairs(root and CollectionService:GetTagged("Enemy") or {}) do
				if Bosses.List[body.Name] and body:GetAttribute("Fighting") and (body.Position - root.Position).Magnitude < 110 then
					near = body
				end
			end
			Danger.Bar.Show(near)
		end
	end)
end

return Danger
