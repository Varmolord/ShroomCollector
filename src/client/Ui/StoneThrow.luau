-- Házení kamínků u hráče: ručička, která se musí zastavit uprostřed, let kamínku a kruhy na vodě.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Stones = require(Modules:WaitForChild("Stones"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Chests = require(script.Parent:WaitForChild("Chests"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local StoneThrow = {}

local New = Theme.New
local v = Vector3.new
local SEE = 260
local GIVE_UP = 6 -- za kolik sekund hráč kamínek zase schová
local WIDE = 320

local flying = {} -- { Pieces, Index, Start, Part }
local folder = nil

local function ring(position, size)
	local disc = Instance.new("Part")
	disc.Shape, disc.Size, disc.Material, disc.Color, disc.Transparency = Enum.PartType.Cylinder, v(0.06, 1, 1), Enum.Material.Neon, Color3.fromRGB(226, 244, 255), 0.35
	disc.Anchored, disc.CanCollide, disc.CanTouch, disc.CanQuery, disc.CastShadow = true, false, false, false, false
	disc.CFrame = CFrame.new(position.X, WorldMap.WaterLevel + 0.1, position.Z) * CFrame.Angles(0, 0, math.pi / 2)
	disc.Parent = folder
	TweenService:Create(disc, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = v(0.03, size, size), Transparency = 1 }):Play()
	task.delay(0.9, disc.Destroy, disc)
end

local WATER = { Color3.fromRGB(226, 244, 255), Color3.fromRGB(150, 205, 235) }
local function touch(kind, position, index)
	if kind == "Skip" then
		ring(position, 9)
		Chests.Burst(position, WATER, 7, 8)
		Sounds.At("BossSplash", position, 1.7 + index * 0.06, 0.5)
	elseif kind == "Sink" then
		ring(position, 14)
		Chests.Burst(position, WATER, 16, 12)
		Sounds.At("PorciniPlop", position, 0.8)
	else
		Chests.Burst(position, { Color3.fromRGB(168, 172, 174), Color3.fromRGB(128, 124, 126) }, 6, 6)
		Sounds.At("VoiceStone", position, 1.5, 0.6)
	end
end

-- Zpráva ze serveru: info = { By, Pieces, Skips }.
function StoneThrow.Play(info)
	local first = info.Pieces[1]
	if not folder or (first.From - workspace.CurrentCamera.CFrame.Position).Magnitude > SEE then
		return
	end
	local stone = Instance.new("Part")
	stone.Size, stone.Color, stone.Material = v(0.75, 0.26, 0.6), Color3.fromRGB(168, 172, 174), Enum.Material.Slate
	stone.Anchored, stone.CanCollide, stone.CanTouch, stone.CanQuery = true, false, false, false
	stone.CFrame = CFrame.new(first.From)
	stone.Parent = folder
	if info.By and info.By ~= Players.LocalPlayer then
		Fight.Swing({ By = info.By, Kind = "Fist", Step = 1, Seconds = 0.45, Mine = true, Quiet = true })
	end
	Sounds.At("BossThrow", first.From, 1.9, 0.5)
	table.insert(flying, { Pieces = info.Pieces, Index = 1, Start = os.clock(), Part = stone })
end

-- Posune jeden letící kamínek. Vrací true, když doletěl.
function StoneThrow.Step(stone, now)
	local piece = stone.Pieces[stone.Index]
	while piece and now - stone.Start >= piece.Time do
		touch(piece.End, Stones.At(piece, piece.Time), stone.Index)
		stone.Start += piece.Time
		stone.Index += 1
		piece = stone.Pieces[stone.Index]
	end
	if not piece then
		return true
	end
	stone.Part.CFrame = CFrame.new(Stones.At(piece, now - stone.Start)) * CFrame.Angles(0.12, now * 24, 0)
	return false
end

-- fight = míření, action = zprávy na server, isBusy = kdy házet nejde.
function StoneThrow.Create(gui, fight, action, isBusy)
	local self = {}
	local started, freeAt = nil, 0
	local root = New("Frame", { Name = "StoneThrow", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -226), Size = UDim2.fromOffset(WIDE, 62), BackgroundTransparency = 1, Visible = false, ZIndex = 8, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local track = Theme.Brassed({ Name = "Track", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 30), Parent = root }, 8)
	-- Čím blíž ke středu, tím plošší hod.
	for _, zone in ipairs({ { 0.92, Theme.Sets.Crimson.Main }, { 0.56, Theme.Gold }, { 0.2, Theme.Sets.Green.Main } }) do
		New("Frame", { Name = "Zone", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(zone[1], 0, 0, 14), BackgroundColor3 = zone[2], BorderSizePixel = 0, Parent = track }, { Theme.Corner(5) })
	end
	local needle = New("Frame", { Name = "Needle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.04, 0.5), Size = UDim2.fromOffset(6, 34), BackgroundColor3 = Theme.White, BorderSizePixel = 0, ZIndex = 3, Parent = track }, { Theme.Corner(3), Theme.Stroke(Theme.Ink, 2, true) })
	Theme.Label({ Name = "Hint", Text = UserInputService.TouchEnabled and "Tap when it is in the middle" or "Click when it is in the middle", TextSize = 16, Outline = 2, Center = true, Size = UDim2.new(1, 0, 0, 24), Parent = root })

	-- Kamínek v ruce. Jmenuje se jako nástroj, takže zbraň mezitím zmizí (viz Fight.Hide).
	local function hold(on)
		local character = Players.LocalPlayer.Character
		local old = character and character:FindFirstChild("ShroomTool")
		if old then
			old:Destroy()
		end
		local hand = on and character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
		if hand then
			local tool = New("Model", { Name = "ShroomTool" })
			local stone = New("Part", { Size = v(0.75, 0.26, 0.6), Color = Color3.fromRGB(168, 172, 174), Material = Enum.Material.Slate, CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, Parent = tool })
			New("Weld", { Part0 = hand, Part1 = stone, C0 = CFrame.new(0, hand.Name == "RightHand" and -0.2 or -1, -0.25), Parent = stone })
			tool.Parent = character
		end
	end

	local function stop()
		started = nil
		task.delay(0.3, function()
			if not started then
				hold(false)
			end
		end)
		root.Visible = false
		freeAt = os.clock() + 0.25 -- stejné kliknutí už nesmí máchnout zbraní
	end
	self.Cancel = stop

	function self.Busy()
		return started ~= nil or os.clock() < freeAt
	end

	local function throw()
		local direction = fight.Direction(true)
		local flat = Stones.Flat(Stones.Needle(os.clock() - started))
		stop()
		if direction then
			Fight.Swing({ By = Players.LocalPlayer, Kind = "Fist", Step = 1, Seconds = 0.45, Mine = true, Quiet = true })
			action("throw", { Way = direction, Flat = flat })
		end
	end

	-- Poprvé vezme kamínek do ruky, podruhé ho hodí.
	function self.Use()
		if started then
			throw()
		elseif not isBusy() and os.clock() >= freeAt then
			started = os.clock()
			hold(true)
			root.Visible = true
			Motion.PopIn(root)
		end
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		local kind = input.UserInputType
		if started and not processed and os.clock() - started > 0.15 and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonR2) then
			throw()
		end
	end)

	function self.Tick(now)
		if started then
			needle.Position = UDim2.fromScale(0.5 + Stones.Needle(now - started) * 0.46, 0.5)
			if now - started > GIVE_UP then
				stop()
			end
		end
		for index = #flying, 1, -1 do
			if StoneThrow.Step(flying[index], now) then
				flying[index].Part:Destroy()
				table.remove(flying, index)
			end
		end
	end

	function self.Start()
		folder = New("Folder", { Name = "Stones", Parent = workspace })
		RunService.RenderStepped:Connect(function()
			self.Tick(os.clock())
		end)
	end
	return self
end

return StoneThrow
