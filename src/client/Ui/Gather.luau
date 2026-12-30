-- Těžba, kácení a sběr u hráče: nápověda nad nejbližším kamenem, bylinou nebo stromem, ovládání a padající stromy.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Equipment = require(Modules:WaitForChild("Equipment"))
local Materials = require(Modules:WaitForChild("Materials"))
local Professions = require(Modules:WaitForChild("Professions"))
local WeaponModels = require(Modules:WaitForChild("WeaponModels"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Chests = require(script.Parent:WaitForChild("Chests"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Gather = {}

local New = Theme.New
local v = Vector3.new
local EVERY = 0.72
local REACH = { Tree = 9.5, Rock = 9, Herb = 8, Page = 9 }
local FALL_SECONDS, LIE_SECONDS = 1.6, 1.4

local spots = {} -- [model] = { Position, Kind, Item }
local falling = {}
local shaken = {} -- [model stromu] = { Start, Parts }

local function watch(model, tree)
	local position = model:GetAttribute(tree and "Base" or "Spot")
	if position then
		spots[model] = { Position = position, Kind = tree and "Tree" or model:GetAttribute("Kind"), Item = model:GetAttribute(tree and "Wood" or "Item"), Wide = tree and (model:GetAttribute("Thick") or 1) or 0 }
	end
end

-- Co je hráči nejblíž. at = kde stojí. Vrací model a jeho údaje.
function Gather.Nearest(at, list)
	local best, bestInfo, bestDistance = nil, nil, math.huge
	for model, info in pairs(list) do
		local distance = math.sqrt((info.Position.X - at.X) ^ 2 + (info.Position.Z - at.Z) ^ 2)
		if distance < REACH[info.Kind] + info.Wide * 1.5 and distance < bestDistance and math.abs(info.Position.Y - at.Y) < 12 and not model:GetAttribute("Felled") then
			best, bestInfo, bestDistance = model, info, distance
		end
	end
	return best, bestInfo
end

-- Text nápovědy a jestli na to hráč stačí.
function Gather.Describe(state, info)
	if info.Kind == "Page" then
		return "Lost recipe", "Pick up", true
	end
	local item = Materials.List[info.Item]
	local level = Professions.Level(state, item.Job)
	if level < item.Level then
		return item.Name, item.Job .. " level " .. item.Level, false
	end
	local tool = Professions.Get(item.Job).Tool
	if tool and not Equipment.Worn(state, tool) then
		return item.Name, "You need " .. (tool == "Axe" and "an axe" or "a pickaxe"), false
	end
	return item.Name, info.Kind == "Tree" and "Chop" or info.Kind == "Rock" and "Mine" or "Pick", true
end

---------------------------------------------------------------- co je vidět
-- Hráč máchne nástrojem. Nástroj má v ruce jen na chvíli, zbraň se mezitím schová.
function Gather.Work(info)
	local character = info.By and info.By.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 140 then
		return
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local old = character:FindFirstChild("ShroomTool")
	if old then
		old:Destroy()
	end
	if info.Base and hand then
		local tool = WeaponModels.Build(info.Base)
		tool.Name = "ShroomTool"
		local offset = CFrame.new(0, hand.Name == "RightHand" and -0.15 or -0.95, 0) * CFrame.Angles(math.rad(-58), 0, 0) * CFrame.Angles(0, math.rad(90), 0)
		for _, item in ipairs(tool:GetChildren()) do
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1, weld.C0, weld.Parent = hand, item, offset * item.CFrame, item
			item.Anchored, item.Massless = false, true
		end
		tool.Parent = character
		task.delay(EVERY + 0.15, tool.Destroy, tool)
	end
	Fight.Swing({ By = info.By, Kind = info.Base and "Hammer" or "Fist", Step = 1, Seconds = EVERY, Mine = true, Quiet = true })
	task.delay(info.Base and EVERY * 0.42 or 0.15, function()
		Sounds.At(info.Kind == "Axe" and "PorciniChop" or info.Kind == "Pickaxe" and "VoiceStone" or "Pick", info.Position, Sounds.Vary(0.12))
		Chests.Burst(info.Position, { info.Color, info.Color:Lerp(Color3.new(1, 1, 1), 0.35) }, 6, 7)
		if info.Tree and info.Tree.Parent and not shaken[info.Tree] then
			local parts = {}
			for _, item in ipairs(info.Tree:GetDescendants()) do
				if item:IsA("BasePart") then
					parts[item] = item.CFrame
				end
			end
			shaken[info.Tree] = { Start = os.clock(), Parts = parts, Base = CFrame.new(info.Tree:GetAttribute("Base")) }
		end
	end)
end

-- Natočení padajícího stromu, t = kolik uplynulo sekund. Nejdřív se pomalu nakloní, pak zrychlí a trochu odskočí.
function Gather.FallAngle(t)
	local share = math.clamp(t / FALL_SECONDS, 0, 1)
	local angle = math.rad(86) * share ^ 3
	if t > FALL_SECONDS then
		angle -= math.rad(4) * math.max(0, math.sin((t - FALL_SECONDS) * 14)) * math.max(0, 1 - (t - FALL_SECONDS) * 3)
	end
	return angle
end

function Gather.Fall(info)
	local model = info.Model
	if not model or not model.Parent or (info.Base - workspace.CurrentCamera.CFrame.Position).Magnitude > 320 then
		return
	end
	-- Padá kopie, skutečný strom už server schoval.
	shaken[model] = nil
	local copy = Instance.new("Model")
	local parts = {}
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") and item.Name ~= "ShakePoint" and item.Size.Magnitude > 0.5 then
			local twin = item:Clone()
			twin:ClearAllChildren()
			twin.Transparency, twin.CanCollide, twin.CanQuery, twin.CanTouch, twin.Anchored = 0, false, false, false, true
			twin.Parent = copy
			parts[twin] = item.CFrame
		end
	end
	copy.Parent = workspace
	Sounds.At("TreeShake", info.Base + v(0, 6, 0), 0.7)
	local axis = v(0, 1, 0):Cross(info.Direction).Unit
	table.insert(falling, { Model = copy, Parts = parts, Base = CFrame.new(info.Base), Axis = axis, Way = info.Direction, Start = os.clock() })
end

---------------------------------------------------------------- ovládání
function Gather.Create(gui, isBusy)
	local self = { State = nil }
	local anchor = New("Attachment", { Name = "GatherHint" })
	local plate, column = Plates.Create(anchor, 260, 96, 60)
	local title = Plates.Title(column, "", 20)
	local bar, fill = Theme.Bar({ LayoutOrder = 2, Size = UDim2.fromOffset(130, 14), Parent = column }, Theme.Sets.Gold.Main, Theme.Sets.Gold.Light, 1)
	local touch = UserInputService.TouchEnabled
	local button = Theme.Button({ Name = "Work", LayoutOrder = 3, Size = UDim2.fromOffset(150, 38), Parent = column }, Theme.Sets.Wood, { Text = "", TextSize = 18, Radius = 13, Lip = 4 }, function() end)
	local caption = button:FindFirstChildWhichIsA("TextLabel", true)
	plate.Active, plate.Enabled = true, false
	plate.Parent = gui.Parent
	local target, able, held, nextWork = nil, false, false, 0

	local function press(on)
		held = on
	end
	button.MouseButton1Down:Connect(function() press(true) end)
	button.MouseButton1Up:Connect(function() press(false) end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.X or input.KeyCode == Enum.KeyCode.ButtonY) then
			press(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.X or input.KeyCode == Enum.KeyCode.ButtonY or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			press(false)
		end
	end)

	-- Jeden krok kontroly: co je poblíž a jestli hráč drží tlačítko.
	function self.Tick(at, now)
		local model, info = nil, nil
		if at and self.State and not isBusy() then
			model, info = Gather.Nearest(at, spots)
		end
		plate.Enabled = model ~= nil
		if model ~= target then
			target = model
			if model then
				anchor.Parent = workspace.Terrain
				anchor.WorldPosition = info.Position + v(0, info.Kind == "Tree" and 5.5 or info.Kind == "Rock" and 4.4 or 3.8, 0)
			end
		end
		if not model then
			return
		end
		local name, text, ready = Gather.Describe(self.State, info)
		able = ready
		title.Text = name
		if caption then
			caption.Text = ready and text .. (touch and "" or "  [X]") or text
			caption.TextColor3 = ready and Theme.White or Theme.Sets.Red.Light
		end
		local left = model:GetAttribute("Left") or 1
		bar.Visible = left < 1
		Theme.Fill(fill, left)
		if held and now >= nextWork then
			nextWork = now + EVERY
			Remotes.Fight:FireServer("Gather", model)
			if not able then
				held = false -- server vysvětlí, co chybí
			end
		end
	end
	function self.Update(state)
		self.State = state
	end
	return self
end

function Gather.Start(self)
	for _, tag in ipairs({ "WoodTree", "GatherNode" }) do
		local tree = tag == "WoodTree"
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(model)
			watch(model, tree)
		end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)
			spots[model] = nil
		end)
		for _, model in ipairs(CollectionService:GetTagged(tag)) do
			watch(model, tree)
		end
	end
	local nextLook = 0
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now > nextLook then
			nextLook = now + 0.1
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			self.Tick(root and root.Position - v(0, 3, 0), now)
		end
		for model, entry in pairs(shaken) do
			local t = now - entry.Start
			local sway = t < 0.4 and math.sin(t * 38) * 0.02 * (1 - t / 0.4) or 0
			for item, home in pairs(entry.Parts) do
				item.CFrame = sway == 0 and home or entry.Base * CFrame.Angles(sway, 0, sway * 0.7) * entry.Base:ToObjectSpace(home)
			end
			if t >= 0.4 then
				shaken[model] = nil
			end
		end
		for index = #falling, 1, -1 do
			local tree = falling[index]
			local t = now - tree.Start
			local turn = tree.Base * CFrame.fromAxisAngle(tree.Axis, Gather.FallAngle(t))
			local gone = math.clamp((t - FALL_SECONDS - LIE_SECONDS) / 0.5, 0, 1)
			for item, home in pairs(tree.Parts) do
				item.CFrame = turn * tree.Base:ToObjectSpace(home)
				item.Transparency = gone
			end
			if t > FALL_SECONDS and not tree.Landed then
				tree.Landed = true
				Sounds.At("BossSlam", tree.Base.Position + tree.Way * 8, 0.9, 0.8)
				for step = 1, 4 do
					Chests.Burst(tree.Base.Position + tree.Way * step * 5 + v(0, 1, 0), { Color3.fromRGB(150, 116, 80), Color3.fromRGB(120, 170, 90) }, 7, 8)
				end
			end
			if gone >= 1 then
				tree.Model:Destroy()
				table.remove(falling, index)
			end
		end
	end)
end

return Gather
