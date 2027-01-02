-- Házení slizem a žaludem u hráče: držení tlačítka ukáže oblouk a šipku v místě dopadu, puštění hodí. Kreslí i zasychající kaluže.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local FruitModels = require(Modules:WaitForChild("FruitModels"))
local Hotbar = require(Modules:WaitForChild("Hotbar"))
local Tosses = require(Modules:WaitForChild("Tosses"))
local ActionHint = require(script.Parent:WaitForChild("ActionHint"))
local Chests = require(script.Parent:WaitForChild("Chests"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Hand = require(script.Parent:WaitForChild("Hand"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Toss = {}

local New = Theme.New
local v = Vector3.new
local DOTS = 16
local SEE = 240

local folder = nil
local flying = {} -- { Id, From, Speed, Time, Start, Model }

local function plate(properties)
	properties.Material = properties.Material or Enum.Material.Neon
	properties.Anchored, properties.CanCollide, properties.CanTouch, properties.CanQuery, properties.CastShadow = true, false, false, false, false
	return New("Part", properties)
end

-- Zpráva ze serveru: info = { By, Id, From, Speed, Time, To }.
function Toss.Play(info)
	if not folder or (info.From - workspace.CurrentCamera.CFrame.Position).Magnitude > SEE then
		return
	end
	if info.By ~= Players.LocalPlayer then
		Fight.Swing({ By = info.By, Kind = "Fist", Step = 1, Seconds = 0.45, Mine = true, Quiet = true })
	end
	local model = FruitModels.Create(info.Id == "Slime" and "RawSlime" or "AcornShot")
	model:PivotTo(CFrame.new(info.From))
	model.Parent = folder
	Sounds.At("BossThrow", info.From, 1.7, 0.5)
	table.insert(flying, { Id = info.Id, From = info.From, Speed = info.Speed, Time = info.Time, To = info.To, Start = os.clock(), Model = model })
end

-- Vrací true, když věc dopadla.
function Toss.Step(item, now)
	local t = now - item.Start
	if t >= item.Time then
		item.Model:Destroy()
		if item.Id == "Slime" then
			Chests.Burst(item.To, { Tosses.Kinds.Slime.Color, Color3.fromRGB(190, 246, 150) }, 20, 13)
			Sounds.At("PorciniPlop", item.To, 0.75)
		else
			Chests.Burst(item.To, { Color3.fromRGB(185, 121, 63), Color3.fromRGB(107, 74, 48) }, 7, 7)
			Sounds.At("VoiceStone", item.To, 1.7, 0.6)
		end
		return true
	end
	item.Model:PivotTo(CFrame.new(Tosses.At(item.From, item.Speed, t)) * CFrame.Angles(t * 9, t * 5, 0))
	return false
end

-- Jak je kaluž velká a průhledná: rychle se rozlije, ke konci zaschne. Vrací { podíl velikosti, průhlednost }.
function Toss.Dry(born, ends, now)
	local grow = math.clamp((now - born) / 0.25, 0.2, 1)
	local left = math.clamp((ends - now) / math.max(0.1, ends - born), 0, 1)
	return grow * (0.55 + 0.45 * math.min(1, left * 1.8)), 0.25 + 0.7 * (1 - math.min(1, left * 1.5))
end

local function dry(now)
	for _, body in ipairs(CollectionService:GetTagged("SlimeSpot")) do
		local born, ends, radius = body:GetAttribute("Born"), body:GetAttribute("Ends"), body:GetAttribute("Radius")
		if born and ends and radius then
			local size, clear = Toss.Dry(born, ends, now)
			body.Size, body.Transparency = v(0.22, radius * 2 * size, radius * 2 * size), clear
		end
	end
end

-- action = zprávy na server, isBusy = kdy házet nejde.
function Toss.Create(_, action, isBusy)
	local self = {}
	local touch = UserInputService.TouchEnabled
	local pressed = nil -- kdy hráč zmáčkl tlačítko
	local aim = nil -- { Dots, Ring, Arrow, To }
	local state = nil
	local freeAt, eatenAt = 0, -math.huge

	local function kind()
		return Tosses.Kinds[Hand.Now]
	end
	local function count()
		return state and Hotbar.Count(state, Hand.Now) or 0
	end
	local function body()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return root and humanoid and humanoid.Health > 0 and root or nil
	end

	local function clear()
		if aim then
			for _, part in ipairs(aim.Parts) do
				part:Destroy()
			end
			aim = nil
		end
	end
	local function drop()
		pressed = nil
		clear()
	end
	self.Cancel = drop

	local function draw()
		local color = kind().Color
		local parts, dots = {}, {}
		for index = 1, DOTS do
			dots[index] = plate({ Name = "Dot", Shape = Enum.PartType.Ball, Size = Vector3.one * (0.3 + 0.2 * index / DOTS), Color = color, Transparency = 0.15, Parent = folder })
			table.insert(parts, dots[index])
		end
		local ring = plate({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = v(0.12, 1, 1), Color = color, Transparency = 0.6, Parent = folder })
		-- Šipka nad místem dopadu ukazuje dolů.
		local stem = plate({ Name = "Stem", Size = v(0.5, 1.8, 0.5), Color = Theme.Gold, Parent = folder })
		local left = plate({ Name = "HeadL", Size = v(0.5, 1.5, 0.5), Color = Theme.Gold, Parent = folder })
		local right = plate({ Name = "HeadR", Size = v(0.5, 1.5, 0.5), Color = Theme.Gold, Parent = folder })
		for _, part in ipairs({ ring, stem, left, right }) do
			table.insert(parts, part)
		end
		aim = { Parts = parts, Dots = dots, Ring = ring, Stem = stem, Left = left, Right = right }
	end

	local params = nil
	local function cast(a, b)
		return workspace:Raycast(a, b - a, params)
	end
	-- Kam hráč míří: myší, na dotyku a ovladači středem obrazovky.
	local function wanted(root)
		local camera = workspace.CurrentCamera
		local spot = touch and camera.ViewportSize * Vector2.new(0.5, 0.42) or UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(spot.X, spot.Y)
		local hit = cast(ray.Origin, ray.Origin + ray.Direction * 320)
		if hit then
			return hit.Position
		end
		local flat = v(ray.Direction.X, 0, ray.Direction.Z)
		return flat.Magnitude > 0.05 and root.Position + flat.Unit * kind().Reach - v(0, 3, 0) or nil
	end

	local function point(now)
		local root = body()
		if not root or not kind() then
			drop()
			return
		end
		if not aim then
			draw()
		end
		params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { Players.LocalPlayer.Character, folder }
		params.RespectCanCollide = true
		local to = wanted(root)
		to = to and Tosses.Clamp(Hand.Now, root.Position, to)
		if not to then
			return
		end
		aim.To = to
		local from = root.Position + v(0, 1.6, 0)
		local speed, time = Tosses.Arc(Hand.Now, from, to)
		local place, flight, normal = Tosses.Land(from, speed, time, cast)
		for index, dot in ipairs(aim.Dots) do
			dot.Position = Tosses.At(from, speed, flight * ((index - 1 + now * 2 % 1) / DOTS))
		end
		normal = normal or v(0, 1, 0)
		local side = math.abs(normal.Z) > 0.9 and v(1, 0, 0) or normal:Cross(v(0, 0, 1)).Unit
		local size = kind().Radius * 2
		aim.Ring.Size = v(0.12, size, size)
		aim.Ring.CFrame = CFrame.fromMatrix(place + normal * 0.1, normal, side)
		local face = v(workspace.CurrentCamera.CFrame.LookVector.X, 0, workspace.CurrentCamera.CFrame.LookVector.Z)
		local tip = place + v(0, 1.2 + math.sin(now * 5) * 0.35, 0)
		local base = CFrame.lookAt(tip, tip + (face.Magnitude > 0.05 and face or v(0, 0, 1)))
		aim.Stem.CFrame = base * CFrame.new(0, 1.7, 0)
		aim.Left.CFrame = base * CFrame.Angles(0, 0, math.rad(42)) * CFrame.new(0, 0.7, 0)
		aim.Right.CFrame = base * CFrame.Angles(0, 0, math.rad(-42)) * CFrame.new(0, 0.7, 0)
	end

	function self.Press()
		if kind() and count() > 0 and not isBusy() and os.clock() >= freeAt then
			pressed = os.clock()
		end
	end
	function self.Release()
		if not pressed then
			return
		end
		local to, id = aim and aim.To, Hand.Now
		local long = os.clock() - pressed >= Tosses.Hold
		drop()
		if isBusy() or not Tosses.Kinds[id] then
			return
		end
		if long and to then
			freeAt = os.clock() + Tosses.Wait
			Fight.Swing({ By = Players.LocalPlayer, Kind = "Fist", Step = 1, Seconds = 0.45, Mine = true, Quiet = true })
			action("toss", { Id = id, To = to })
			if count() <= 1 then
				Hand.Set("Fist")
			end
		elseif not long and Hotbar.Food(id) and os.clock() - eatenAt > Hotbar.EatSeconds then
			eatenAt = os.clock()
			action("eat", id)
		end
	end
	function self.Busy()
		return pressed ~= nil
	end

	Hand.OnChange(function()
		drop()
		freeAt = os.clock() + 0.15
		ActionHint.Set("Toss", nil)
	end)
	function self.Update(new)
		state = new
	end

	local function isPress(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonR2
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and isPress(input) then
			self.Press()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 and aim then
			drop() -- pravé tlačítko míření zruší
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if isPress(input) then
			self.Release()
		end
	end)

	local nextHint = 0
	function self.Tick(now)
		if pressed and (isBusy() or not kind()) then
			drop()
		elseif pressed and now - pressed >= Tosses.Hold then
			point(now)
		end
		if now > nextHint then
			nextHint = now + 0.25
			ActionHint.Set("Toss", kind() and not isBusy() and { Plain = aim and "Let go to throw" or (touch and "Hold " or "Hold the left button ") .. kind().Hint .. (Hotbar.Food(Hand.Now) and (touch and ", tap to eat" or ", click to eat") or "") } or nil)
			dry(workspace:GetServerTimeNow())
		end
		for index = #flying, 1, -1 do
			if Toss.Step(flying[index], now) then
				table.remove(flying, index)
			end
		end
	end

	function self.Start()
		folder = New("Folder", { Name = "Tosses", Parent = workspace })
		RunService.Heartbeat:Connect(function()
			self.Tick(os.clock())
		end)
	end
	return self
end

return Toss
