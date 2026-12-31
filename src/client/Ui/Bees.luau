-- Klidné včely kroužící kolem úlů na stromech. Rozzlobené jsou obyčejní nepřátelé (Ui/Creatures).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Bees = {}

local SEE_DISTANCE = 90
local CALM = 6 -- kolik včel je u úlu
local v = Vector3.new
local groups = {} -- [úl] = { Bees, Center }
local folder = nil

-- Kde je včela číslo index v čase t kolem středu.
function Bees.Path(index, t)
	local speed, reach = 1.5, 4
	local a, b = t * speed * (0.8 + index % 3 * 0.17) + index * 2.4, t * speed * 0.7 + index * 1.7
	return v(math.cos(a) * reach * (0.6 + 0.4 * math.sin(b)), math.sin(b * 1.3) * reach * 0.45, math.sin(a) * reach * (0.6 + 0.4 * math.cos(b))), -a
end

local function create(count)
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local source = icons and icons:FindFirstChild("MiniBee")
	local bees = {}
	for index = 1, source and count or 0 do
		local parts = {}
		for _, template in ipairs(source:GetChildren()) do
			if template:IsA("BasePart") then
				local part = template:Clone()
				part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
				part.Parent = folder
				table.insert(parts, { Part = part, Offset = template.CFrame, Joint = template:GetAttribute("Joint") })
			end
		end
		bees[index] = parts
	end
	return bees
end

local function remove(key)
	for _, parts in ipairs(groups[key].Bees) do
		for _, info in ipairs(parts) do
			info.Part:Destroy()
		end
	end
	groups[key] = nil
end

local function refresh()
	local camera = workspace.CurrentCamera.CFrame.Position
	local keep = {}
	for _, hive in ipairs(CollectionService:GetTagged("BeeHive")) do
		local spot = hive:GetAttribute("Spot")
		local standing = hive.Parent and not hive.Parent:GetAttribute("Felled")
		if spot and standing and (spot - camera).Magnitude < SEE_DISTANCE then
			keep[hive] = true
			groups[hive] = groups[hive] or { Bees = create(CALM), Center = spot, NextBuzz = 0 }
		end
	end
	for key in pairs(groups) do
		if not keep[key] then
			remove(key)
		end
	end
end

function Bees.Start()
	folder = Instance.new("Folder")
	folder.Name = "BeeVisuals"
	folder.Parent = workspace
	task.spawn(function()
		while true do
			refresh()
			task.wait(0.3)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for _, group in pairs(groups) do
			if now > group.NextBuzz then
				group.NextBuzz = now + 3 + math.random() * 3
				Sounds.At("VoiceBuzz", group.Center)
			end
			for index, parts in ipairs(group.Bees) do
				local offset, yaw = Bees.Path(index, now)
				local place = CFrame.new(group.Center + offset) * CFrame.Angles(0, yaw, 0)
				for _, info in ipairs(parts) do
					local pose = info.Offset
					if info.Joint == "WingL" or info.Joint == "WingR" then
						pose = CFrame.Angles(0, 0, math.sin(now * 40 + index) * 0.7 * (info.Joint == "WingR" and 1 or -1)) * pose
					end
					info.Part.CFrame = place * pose
				end
			end
		end
	end)
end

return Bees
