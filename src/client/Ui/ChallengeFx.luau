-- Co houba po hráči chce: nápověda s ukazatelem nad nejbližší houbou, kruh na zemi, zorné pole a létající úlomky.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Challenges = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Challenges"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local ChallengeFx = {}

local HINT_DISTANCE = 17
local SHARD_DISTANCE = 90
local DOTS = 26
local v = Vector3.new
local COLORS = { Good = Theme.Sets.Green.Main, Bad = Theme.Sets.Crimson.Main, Info = Theme.Ink }
local RING = { Good = Color3.fromRGB(110, 235, 110), Bad = Color3.fromRGB(255, 70, 80), Info = Color3.fromRGB(120, 205, 255), Off = Color3.fromRGB(235, 245, 255) }

-- Rozmístění teček na zemi kolem houby: { úhel, vzdálenost }. angle = kam houba kouká.
function ChallengeFx.Layout(challenge, reach, angle)
	local spots = {}
	if challenge.Kind == "Gaze" then
		-- Výseč: dvě ramena a oblouk.
		for index = 1, DOTS do
			if index <= 16 then
				local side = index % 2 == 0 and 1 or -1
				table.insert(spots, { angle + side * Challenges.ViewCone, challenge.Reach * math.ceil(index / 2) / 8 })
			else
				table.insert(spots, { angle + ((index - 17) / (DOTS - 17) * 2 - 1) * Challenges.ViewCone, challenge.Reach })
			end
		end
	else
		for index = 1, DOTS do
			table.insert(spots, { index / DOTS * math.pi * 2, reach })
		end
	end
	return spots
end

local function reachOf(challenge, area)
	if challenge.Kind == "Still" then
		return challenge.Radius
	elseif challenge.Kind == "Timing" then
		return area.Size.X / 2 + 2.2
	elseif challenge.Kind == "Gaze" then
		return challenge.Reach
	end
	return nil
end

-- Houba, které se nápověda týká: nejbližší v dosahu. Zorné pole je vidět už z dálky.
local function findNearest(position)
	local best, bestScore = nil, 0
	for _, model in ipairs(CollectionService:GetTagged("Mushroom")) do
		local challenge = model:GetAttribute("Challenge") and Challenges.List[model:GetAttribute("MushroomId")]
		local area = model:FindFirstChild("Area")
		if challenge and area and not model:GetAttribute("Gone") then
			local limit = math.max(HINT_DISTANCE, (reachOf(challenge, area) or 0) + 6)
			local score = 1 - (area.Position - position).Magnitude / limit
			if score > bestScore then
				best, bestScore = model, score
			end
		end
	end
	return best
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include

local function groundAt(x, z, fallback)
	local hit = workspace:Raycast(v(x, fallback + 25, z), v(0, -60, 0), groundParams)
	return hit and hit.Position.Y or fallback
end

local function createShard(part, challenge)
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local source = challenge.Item ~= "Ball" and icons and icons:FindFirstChild(challenge.Item)
	local parts = {}
	if source then
		for _, template in ipairs(source:GetChildren()) do
			if template:IsA("BasePart") then
				local copy = template:Clone()
				table.insert(parts, { Part = copy, Offset = template.CFrame, Size = template.Size })
			end
		end
	else
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Color, ball.Material = challenge.Color or Theme.White, Enum.Material.Neon
		table.insert(parts, { Part = ball, Offset = CFrame.new(), Size = v(1.5, 1.5, 1.5) })
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range = challenge.Color or Theme.Gold, 9
	light.Parent = parts[1].Part
	-- Ikony jsou různě velké, ve světě mají mít kolem dvou studů.
	local most = 0.1
	for _, info in ipairs(parts) do
		most = math.max(most, info.Size.X, info.Size.Y)
	end
	local scale = source and 2.2 / most or 1
	for _, info in ipairs(parts) do
		info.Part.Anchored, info.Part.CanCollide, info.Part.CanTouch, info.Part.CanQuery, info.Part.CastShadow = true, false, false, false, false
		info.Part.Size = info.Size * scale
		info.Offset = CFrame.new(info.Offset.Position * scale) * info.Offset.Rotation
		info.Part.Parent = workspace.CurrentCamera
	end
	return { Parts = parts, Position = part.Position, Seed = math.random() * 6, Born = os.clock() }
end

function ChallengeFx.Create()
	-- Jedna cedulka pro celou hru, stěhuje se k houbě, u které hráč stojí.
	local anchor = Theme.New("Attachment", { Name = "ChallengePin", Parent = workspace.Terrain })
	local gui = Theme.New("BillboardGui", { Name = "ChallengeHint", Size = UDim2.fromOffset(330, 84), SizeOffset = Vector2.new(0, 0.5), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, Adornee = anchor, Parent = anchor })
	local column = Theme.New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui }, { Theme.List("Vertical", 5, "Center", "Top") })
	local bar, fill = Theme.Bar({ LayoutOrder = 1, Size = UDim2.fromOffset(190, 20), Parent = column }, Theme.Sets.Green.Main, Theme.Sets.Green.Light, 14)
	local pill = Theme.Pill({ LayoutOrder = 2, Parent = column }, { Text = "", TextSize = 18, Height = 34, Outline = 2, Border = true })
	return { Gui = gui, Anchor = anchor, Bar = bar, Fill = fill, Pill = pill }
end

function ChallengeFx.Show(hint, challenge, t, progress, untilTime)
	local text, tone = Challenges.Describe(challenge, t, progress, untilTime)
	hint.Pill.Caption.Text = text
	hint.Pill.BackgroundColor3 = COLORS[tone]
	hint.Bar.Visible = progress > 0
	hint.Fill.Size = UDim2.fromScale(math.max(progress, 0.06), 1)
	return tone
end

function ChallengeFx.Start()
	groundParams.FilterDescendantsInstances = { workspace.Terrain }
	local hint = ChallengeFx.Create()
	local folder = Instance.new("Folder")
	folder.Name = "ChallengeDots"
	folder.Parent = workspace
	local dots = {}
	for index = 1, DOTS do
		local dot = Instance.new("Part")
		dot.Shape = Enum.PartType.Ball
		dot.Size = v(0.75, 0.75, 0.75)
		dot.Material = Enum.Material.Neon
		dot.Anchored, dot.CanCollide, dot.CanTouch, dot.CanQuery, dot.CastShadow = true, false, false, false, false
		dot.Transparency = 1
		dot.Parent = folder
		dots[index] = dot
	end

	local nearest, wasOpen = nil, nil
	local shards = {}
	task.spawn(function()
		while true do
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			nearest = root and findNearest(root.Position)
			local seen = {}
			for _, model in ipairs(CollectionService:GetTagged("Mushroom")) do
				if root and model:GetAttribute("ShardsUntil") then
					for _, part in ipairs(model:GetChildren()) do
						if part.Name == "Shard" and (part.Position - root.Position).Magnitude < SHARD_DISTANCE then
							seen[part] = true
							shards[part] = shards[part] or createShard(part, Challenges.List[model:GetAttribute("MushroomId")])
						end
					end
				end
			end
			for part, shard in pairs(shards) do
				if not seen[part] then
					for _, info in ipairs(shard.Parts) do
						info.Part:Destroy()
					end
					shards[part] = nil
				end
			end
			task.wait(0.12)
		end
	end)

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for part, shard in pairs(shards) do
			local t = now + shard.Seed
			local pop = math.min(1, (now - shard.Born) * 4)
			local place = CFrame.new(shard.Position + v(0, math.sin(t * 3) * 0.35 + (1 - pop) * 3, 0)) * CFrame.Angles(0, t * 2.6, 0)
			for _, info in ipairs(shard.Parts) do
				info.Part.CFrame = place * info.Offset
				info.Part.Transparency = part.Parent and 0 or 1
			end
		end

		local model = nearest
		local area = model and model.Parent and not model:GetAttribute("Gone") and model:FindFirstChild("Area")
		hint.Gui.Enabled = area ~= nil and model:GetAttribute("Challenge") ~= "Circle"
		if not area then
			for _, dot in ipairs(dots) do
				dot.Transparency = 1
			end
			return
		end
		local challenge = Challenges.List[model:GetAttribute("MushroomId")]
		local t = workspace:GetServerTimeNow() - (model:GetAttribute("ChallengeStart") or 0)
		local progress = model:GetAttribute("Progress") or 0
		hint.Anchor.WorldPosition = area.Position + v(0, area.Size.Y / 2 + 4.6, 0)
		local tone = ChallengeFx.Show(hint, challenge, t, progress, model:GetAttribute("ShardsUntil"))
		if challenge.Kind == "Timing" then
			local open = Challenges.IsOpen(challenge, t)
			if open and wasOpen == false then
				Sounds.At("UiPopup", area.Position, 1.5)
			end
			wasOpen = open
		else
			wasOpen = nil
		end

		local reach = reachOf(challenge, area)
		local spots = reach and ChallengeFx.Layout(challenge, reach, challenge.Kind == "Gaze" and Challenges.LookAngle(challenge, t) or 0) or {}
		local low = area.Position.Y - area.Size.Y / 2
		for index, dot in ipairs(dots) do
			local spot = spots[index]
			dot.Transparency = spot and 0.15 or 1
			if spot then
				local x, z = area.Position.X + math.sin(spot[1]) * spot[2], area.Position.Z + math.cos(spot[1]) * spot[2]
				dot.Position = v(x, groundAt(x, z, low) + 0.3, z)
				if challenge.Kind == "Still" then
					dot.Color = index / DOTS <= progress and RING.Good or RING.Off
				else
					dot.Color = challenge.Kind == "Gaze" and RING.Bad or RING[tone]
				end
			end
		end
	end)
end

return ChallengeFx
