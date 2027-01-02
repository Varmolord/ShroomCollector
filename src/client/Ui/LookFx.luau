-- Kupovaný vzhled ve světě: aury kolem postav a zlatá jmenovka VIP. Stopy za zbraní kreslí Ui/Fight.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Looks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Looks"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Options = require(script.Parent:WaitForChild("Options"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local LookFx = {}

local SEE = 110

local folder = nil
local auras, plates = {}, {} -- [hráč] = ...
local bits = {} -- plamínky, střepy a hvězdy, které odlétají od zbraně

local function dropAura(player)
	if auras[player] then
		for _, item in ipairs(auras[player].Parts) do
			item:Destroy()
		end
		if auras[player].Emit then
			auras[player].Emit:Destroy()
		end
		auras[player] = nil
	end
end

-- Částečky kolem velkých aur.
local function emitter(info, root)
	local item = Instance.new("ParticleEmitter")
	item.Name = "LookEmit"
	item.Color = ColorSequence.new(info[1][1], info[1][2])
	item.Rate, item.Size = info[2], NumberSequence.new({ NumberSequenceKeypoint.new(0, info[3]), NumberSequenceKeypoint.new(1, 0) })
	item.Speed, item.Lifetime = NumberRange.new(info[4] * 0.5, info[4]), NumberRange.new(info[5] * 0.6, info[5])
	item.Acceleration, item.SpreadAngle = Vector3.new(0, -info[6], 0), Vector2.new(180, 180)
	item.LightEmission, item.Rotation = 0.8, NumberRange.new(0, 360)
	item.Parent = root
	return item
end

-- Co odletí od čepele. kind = Flame, Shard, Star.
function LookFx.Bit(look, at, way)
	local tone = look.Tones[math.random(1, #look.Tones)]
	local shape, grow, seconds, drift, turn
	local size = 0.7 + math.random() * 0.7
	local along = CFrame.lookAt(Vector3.zero, way.Magnitude > 0.05 and way or Vector3.new(0, 0, 1)).Rotation
	if look.Bits == "Flame" then
		shape, grow, seconds, drift = "Flame", Vector3.new(1.1, 1.35, 1) * size, 0.45, Vector3.new(0, 3.6, 0)
		turn = along * CFrame.Angles(0, math.pi / 2, math.random() * 1.2 - 0.6)
	elseif look.Bits == "Shard" then
		shape, grow, seconds, drift = "Shard", Vector3.new(1.5, 1.5, 1.5) * size, 0.5, Vector3.new(0, -3, 0)
		turn = along * CFrame.Angles(math.pi / 2 + math.random() * 1.2 - 0.6, math.random() * 3, 0)
	else
		shape, grow, seconds, drift = "Star", Vector3.new(1, 1, 1) * size * 1.3, 0.55, Vector3.new(0, 0.6, 0)
		turn = CFrame.Angles(math.random() * 3, math.random() * 3, 0)
	end
	local part = Looks.Piece(shape, grow, tone, true)
	part.CFrame = CFrame.new(at) * turn
	part.Parent = folder
	table.insert(bits, { Part = part, At = part.CFrame, Size = part.Size, Start = os.clock(), Seconds = seconds, Drift = drift })
end
-- Volá se každý snímek seku, tip = poloha čepele.
function LookFx.Slash(player, look, tip)
	local last = LookFx.Tips[player]
	LookFx.Tips[player] = tip
	if last and folder and (tip - last).Magnitude > 0.35 and (tip - last).Magnitude < 9 and #bits < 160 then
		for index = 1, math.min(3, math.ceil((tip - last).Magnitude / 1.1)) do
			LookFx.Bit(look, last:Lerp(tip, index / 3) + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.5, tip - last)
		end
	end
end
LookFx.Tips = setmetatable({}, { __mode = "k" })

local function dropPlate(player)
	if plates[player] then
		plates[player].Gui:Destroy()
		plates[player] = nil
	end
end

local function plate(player, head)
	local gui, column = Plates.Create(head, 300, 62, 80)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
	local title = Plates.Title(column, player.DisplayName, 22)
	title.TextColor3 = Theme.Coin
	Theme.Pill({ LayoutOrder = 2, Parent = column }, { Icon = "IconStar", Text = "VIP", TextSize = 15, Height = 26, Back = Theme.Sets.Gold.Main, Outline = 2, Border = true })
	gui.Parent = head
	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- jméno by tam bylo dvakrát
	end
	return { Gui = gui, Head = head }
end

local function refresh()
	local camera = workspace.CurrentCamera.CFrame.Position
	local seen = {}
	for _, player in ipairs(Players:GetPlayers()) do
		seen[player] = true
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local head = player.Character and player.Character:FindFirstChild("Head")
		local near = root ~= nil and (root.Position - camera).Magnitude < SEE
		local id = near and Options.Get("Sparkles") and player:GetAttribute("LookAura") or nil
		if auras[player] and (auras[player].Id ~= id or auras[player].Root ~= root) then
			dropAura(player)
		end
		if id and Looks.Auras[id] and not auras[player] then
			local parts = Looks.Build(id, folder)
			auras[player] = { Id = id, Root = root, Parts = parts }
			if Looks.Auras[id].Emit then
				auras[player].Emit = emitter(Looks.Auras[id].Emit, root)
			end
			if Looks.Auras[id].Light then
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Brightness, light.Parent = Looks.Auras[id].Light, Looks.Auras[id].Grand and 18 or 12, 0.9, parts[1]
			end
		end
		local wanted = player:GetAttribute("Vip") and head or nil
		if plates[player] and plates[player].Head ~= wanted then
			dropPlate(player)
		end
		if wanted and not plates[player] then
			plates[player] = plate(player, head)
		end
	end
	for player in pairs(auras) do
		if not seen[player] then
			dropAura(player)
		end
	end
	for player in pairs(plates) do
		if not seen[player] then
			dropPlate(player)
		end
	end
end

function LookFx.Start()
	Fight.Slash = LookFx.Slash
	folder = Instance.new("Folder")
	folder.Name = "Looks"
	folder.Parent = workspace
	RunService.RenderStepped:Connect(function()
		for _, aura in pairs(auras) do
			if aura.Root.Parent then
				Looks.Move(aura.Id, aura.Parts, Looks.Auras[aura.Id].Turns and aura.Root.CFrame or CFrame.new(aura.Root.Position), os.clock())
			end
		end
		local now = os.clock()
		for index = #bits, 1, -1 do
			local bit = bits[index]
			local u = (now - bit.Start) / bit.Seconds
			if u >= 1 then
				bit.Part:Destroy()
				table.remove(bits, index)
			else
				bit.Part.Size = bit.Size * math.max(0.05, 1 - u * u)
				bit.Part.CFrame = bit.At + bit.Drift * u * bit.Seconds
				bit.Part.Transparency = u * u
			end
		end
	end)
	task.spawn(function()
		while true do
			refresh()
			task.wait(0.5)
		end
	end)
end

return LookFx
