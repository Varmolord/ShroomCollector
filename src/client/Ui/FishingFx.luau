-- Rybaření ve světě: splávek, vlasec, šplouchání a vytažená ryba. Vidí ho všichni hráči okolo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Fishing = require(Modules:WaitForChild("Fishing"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Coins = require(script.Parent:WaitForChild("Coins"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local FishingFx = {}

local SEE_DISTANCE = 170
local FLY_SECONDS = 0.7
local LAND_SECONDS = 0.9
local FLOAT_SCALE = 0.75
local WATER = Color3.fromRGB(206, 240, 250)

local v = Vector3.new
local folder = nil
local lines = {} -- [hráč] = { Float, Beam, Spot, Phase, Since, From, Extra }
local landing = {} -- ryby, které letí z vody k hráči

local function clear(item)
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
	return item
end

local function copy(name, scale)
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local source = icons and icons:FindFirstChild(name)
	local parts = {}
	for _, template in ipairs(source and source:GetChildren() or {}) do
		if template:IsA("BasePart") then
			local item = clear(template:Clone())
			item.Size = template.Size * scale
			item.Parent = folder
			table.insert(parts, { Part = item, Place = CFrame.new(template.CFrame.Position * scale) * template.CFrame.Rotation })
		end
	end
	return parts
end

local function place(parts, at)
	for _, info in ipairs(parts) do
		info.Part.CFrame = at * info.Place
	end
end

local function destroy(parts)
	for _, info in ipairs(parts) do
		info.Part:Destroy()
	end
end

-- Kruh na hladině a pár kapek.
local function splash(point, size, drops)
	local ring = clear(Instance.new("Part"))
	ring.Shape, ring.Material, ring.Color, ring.Transparency = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, WATER, 0.45
	ring.Size, ring.CFrame = v(0.08, 0.6, 0.6), CFrame.new(point + v(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = folder
	TweenService:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Size = v(0.04, size, size), Transparency = 1 }):Play()
	task.delay(0.7, function()
		ring:Destroy()
	end)
	for _ = 1, drops do
		local drop = clear(Instance.new("Part"))
		drop.Shape, drop.Material, drop.Color, drop.Transparency = Enum.PartType.Ball, Enum.Material.SmoothPlastic, WATER, 0.2
		drop.Size, drop.Position, drop.Parent = v(0.35, 0.35, 0.35), point, folder
		local angle = math.random() * math.pi * 2
		TweenService:Create(drop, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Position = point + v(math.cos(angle) * size * 0.35, 1 + math.random() * 1.6, math.sin(angle) * size * 0.35), Size = v(0.05, 0.05, 0.05) }):Play()
		task.delay(0.45, function()
			drop:Destroy()
		end)
	end
end

local function tipOf(player)
	local character = player.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	return hand and hand:FindFirstChild("RodTip")
end

local function drop(player)
	local line = lines[player]
	if line then
		destroy(line.Float)
		line.Anchor:Destroy()
		if line.Hole then
			line.Hole:Destroy()
		end
		lines[player] = nil
	end
end

-- Kde je splávek: letí obloukem, pohupuje se, při záběru sebou škube a při boji krouží.
function FishingFx.Float(phase, t, from, spot)
	if phase == "Cast" then
		if t < FLY_SECONDS then
			local share = t / FLY_SECONDS
			return from:Lerp(spot, share) + v(0, 4 * share * (1 - share) * 4, 0)
		end
		return spot + v(0, math.sin(t * 2.4) * 0.08, 0)
	elseif phase == "Bite" then
		return spot + v(math.sin(t * 31) * 0.12, -0.35 - math.abs(math.sin(t * 9)) * 0.35, 0)
	end
	return spot + v(math.sin(t * 2.3) * 1.5, -0.25 - math.abs(math.sin(t * 5)) * 0.25, math.sin(t * 1.7 + 1) * 1.5)
end

function FishingFx.Play(info)
	local player, now = info.Player, os.clock()
	if info.Phase == "Cast" then
		drop(player)
		if (info.Spot - workspace.CurrentCamera.CFrame.Position).Magnitude > SEE_DISTANCE then
			return
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local anchor = clear(Instance.new("Part"))
		anchor.Size, anchor.Transparency, anchor.Parent = v(0.1, 0.1, 0.1), 1, folder
		local ending = Instance.new("Attachment")
		ending.Parent = anchor
		local beam = Instance.new("Beam")
		beam.Attachment1 = ending
		beam.Color = ColorSequence.new(Color3.fromRGB(250, 250, 245))
		beam.Transparency = NumberSequence.new(0.25)
		beam.Width0, beam.Width1, beam.FaceCamera, beam.LightEmission = 0.06, 0.06, true, 0.4
		beam.Parent = anchor
		local line = { Float = copy("RodFloat", FLOAT_SCALE), Anchor = anchor, Beam = beam, Spot = info.Spot, Phase = "Cast", Since = now, From = root and root.Position + v(0, 5, 0) or info.Spot }
		if info.Ice then
			-- Zamrzlá voda: rybaří se dírou v ledu.
			local hole = clear(Instance.new("Part"))
			hole.Shape, hole.Material, hole.Color = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, Color3.fromRGB(28, 72, 104)
			hole.Size, hole.CFrame = v(0.25, 4.4, 4.4), CFrame.new(info.Spot + v(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			hole.Parent = folder
			line.Hole = hole
		end
		lines[player] = line
		Sounds.At("BossThrow", line.From, 1.7, 0.5)
		task.delay(FLY_SECONDS, function()
			if lines[player] == line then
				splash(line.Spot, 4, 4)
				Sounds.At("VoiceBubble", line.Spot, 1.2)
			end
		end)
		return
	end
	local line = lines[player]
	if not line then
		return
	end
	if info.Phase == "End" then
		if info.Reason == "caught" and info.Id then
			splash(line.Spot, 8, 9)
			Sounds.At("BossSplash", line.Spot, 1.25)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			table.insert(landing, { Parts = copy(Fishing.Fish[info.Id].Model, 0.55 + (info.Share or 0) * 0.75), From = line.Spot, Root = root, To = root and root.Position or line.Spot, Start = now })
		elseif info.Reason == "lost" or info.Reason == "late" then
			splash(line.Spot, 5, 4)
			Sounds.At("BossSplash", line.Spot, 1.6, 0.6)
		end
		drop(player)
		return
	end
	line.Phase, line.Since, line.Splash = info.Phase, now, 0
	if info.Phase == "Bite" then
		splash(line.Spot, 5, 6)
		Sounds.At("BossSplash", line.Spot, 1.5, 0.8)
	end
end

function FishingFx.PayOut(plan, player)
	local spot = WorldMap.Finn
	local base = CFrame.new(spot.X, WorldMap.WaterLevel + 3.8, spot.Z)
	for _, model in ipairs(game:GetService("CollectionService"):GetTagged("Folk")) do
		if model:GetAttribute("Giver") == "Finn" then
			base = model:GetAttribute("Origin")
		end
	end
	Coins.Drop(plan, base * CFrame.new(0, 0.2, 3.6), v(-2.2, 2.6, -1.7), player)
end

function FishingFx.Start()
	folder = Instance.new("Folder")
	folder.Name = "FishingEffects"
	folder.Parent = workspace
	Players.PlayerRemoving:Connect(drop)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for player, line in pairs(lines) do
			local t = now - line.Since
			local at = FishingFx.Float(line.Phase, t, line.From, line.Spot)
			place(line.Float, CFrame.new(at) * CFrame.Angles(math.sin(t * 3) * 0.12, 0, math.sin(t * 2.1) * 0.12))
			line.Anchor.Position = at + v(0, 0.35, 0)
			line.Beam.Attachment0 = tipOf(player)
			if line.Phase == "Reel" and t - line.Splash > 0.45 then
				line.Splash = t
				splash(v(at.X, line.Spot.Y, at.Z), 3.4, 3)
			end
		end
		for index = #landing, 1, -1 do
			local fish = landing[index]
			local share = (now - fish.Start) / LAND_SECONDS
			if share >= 1 then
				destroy(fish.Parts)
				table.remove(landing, index)
			else
				local target = fish.Root and fish.Root.Parent and fish.Root.Position or fish.To
				local at = fish.From:Lerp(target, share) + v(0, 4 * share * (1 - share) * 6.5, 0)
				place(fish.Parts, CFrame.new(at) * CFrame.Angles(0, share * 7, math.sin(now * 28) * 0.4))
			end
		end
	end)
end

return FishingFx
