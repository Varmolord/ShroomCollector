-- Truhly: model s víkem, jiskření, cinkání, když je hráč blízko, a otevření s rozletem mincí.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Chests = {}

local v = Vector3.new
local ACTIVE, HEAR = 160, 70
local HINGE = v(0, 2.3, -1.45)
local SPARKS = 7
local COLORS = { Color3.fromRGB(255, 226, 122), Color3.fromRGB(255, 194, 31), Color3.fromRGB(127, 216, 255), Color3.fromRGB(255, 120, 160) }

local folder = nil
local chests = {}
local bursts = {} -- rozlétlé kousky pokladu

-- Víko v daném okamžiku: 0 zavřené, 1 otevřené.
function Chests.Lid(open)
	return CFrame.new(HINGE) * CFrame.Angles(-1.75 * open, 0, 0) * CFrame.new(-HINGE)
end

local function bit(size, color)
	local item = Instance.new("Part")
	item.Size, item.Color, item.Material = v(size, size, size), color, Enum.Material.Neon
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = true, false, false, false, false
	item.Parent = folder
	return item
end

local function add(body)
	local creatures = ReplicatedStorage:FindFirstChild("Creatures")
	local template = creatures and creatures:FindFirstChild("Chest")
	if chests[body] or not template then
		return
	end
	local model = template:Clone()
	local base = body.CFrame * CFrame.new(0, -body.Size.Y / 2 + 0.05, 0)
	local parts = {}
	for _, item in ipairs(model:GetChildren()) do
		if item:IsA("BasePart") then
			table.insert(parts, { Part = item, Offset = item.CFrame, Lid = item:GetAttribute("Joint") == "Lid" })
			item.CFrame = base * item.CFrame
		end
	end
	model.Parent = folder
	local chest = { Body = body, Base = base, Parts = parts, Model = model, Open = 0, Goal = 0, Sparks = {}, NextRing = 0 }
	for index = 1, SPARKS do
		chest.Sparks[index] = bit(0.16, COLORS[index % #COLORS + 1])
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = COLORS[1], 14, 0.9
	light.Parent = chest.Sparks[1]
	body:GetAttributeChangedSignal("Open"):Connect(function()
		chest.Goal = 1
	end)
	chests[body] = chest
end

local function remove(body)
	local chest = chests[body]
	if chest then
		chest.Model:Destroy()
		for _, item in ipairs(chest.Sparks) do
			item:Destroy()
		end
		chests[body] = nil
	end
end

-- Kousky vyletí obloukem do stran. count = kolik, height = jak vysoko.
function Chests.Burst(position, colors, count, height)
	for index = 1, count do
		local angle = index / count * math.pi * 2 + math.random()
		local speed = 4 + math.random() * 7
		table.insert(bursts, { Part = bit(0.25 + math.random() * 0.3, colors[index % #colors + 1]), From = position, Way = v(math.cos(angle) * speed, height * (0.7 + math.random() * 0.6), math.sin(angle) * speed), Start = os.clock() })
	end
end

function Chests.Opened(info)
	Sounds.At("LevelUp", info.Position)
	Chests.Burst(info.Position + v(0, 1.5, 0), COLORS, 26, 16)
	for _, chest in pairs(chests) do
		if (chest.Body.Position - info.Position).Magnitude < 6 then
			chest.Goal = 1
			-- Jeskynní truhla se zase zavře.
			task.delay(6, function()
				chest.Goal = chest.Body:GetAttribute("Open") and 1 or 0
			end)
		end
	end
end

function Chests.Start()
	folder = Instance.new("Folder")
	folder.Name = "ChestVisuals"
	folder.Parent = workspace
	CollectionService:GetInstanceAddedSignal("Chest"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Chest"):Connect(remove)
	for _, body in ipairs(CollectionService:GetTagged("Chest")) do
		add(body)
	end
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local camera = workspace.CurrentCamera.CFrame.Position
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		for body, chest in pairs(chests) do
			if (body.Position - camera).Magnitude > ACTIVE then
				continue
			end
			if math.abs(chest.Goal - chest.Open) > 0.002 then
				chest.Open += (chest.Goal - chest.Open) * (1 - math.exp(-dt * 7))
				local lid = Chests.Lid(chest.Open)
				for _, info in ipairs(chest.Parts) do
					if info.Lid then
						info.Part.CFrame = chest.Base * lid * info.Offset
					end
				end
			end
			for index, item in ipairs(chest.Sparks) do
				local t = (now * 0.45 + index / SPARKS) % 1
				local angle = index * 2.4 + now * 0.7
				item.CFrame = chest.Base * CFrame.new(math.cos(angle) * 2.4, 0.6 + t * 4.4, math.sin(angle) * 2) * CFrame.Angles(now, now * 1.3, 0)
				item.Transparency = 1 - math.sin(t * math.pi) * 0.85
			end
			-- Čím blíž hráč je, tím častěji truhla zacinká.
			local distance = root and (root.Position - body.Position).Magnitude or math.huge
			if distance < HEAR and now > chest.NextRing and chest.Goal == 0 then
				chest.NextRing = now + 1.2 + distance / 22
				Sounds.At("GuideDone", body.Position, 1.5, 0.35)
			end
		end
		for index = #bursts, 1, -1 do
			local item = bursts[index]
			local t = now - item.Start
			if t > 1.3 then
				item.Part:Destroy()
				table.remove(bursts, index)
			else
				item.Part.CFrame = CFrame.new(item.From + item.Way * t - v(0, 19 * t * t, 0)) * CFrame.Angles(t * 9, t * 7, 0)
				item.Part.Transparency = math.max(0, t - 0.8) * 2
			end
		end
	end)
end

return Chests
