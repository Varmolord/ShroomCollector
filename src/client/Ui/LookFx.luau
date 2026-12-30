-- Kupovaný vzhled ve světě: aury kolem postav a zlatá jmenovka VIP. Stopy za zbraní kreslí Ui/Fight.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Looks = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Looks"))
local Options = require(script.Parent:WaitForChild("Options"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local LookFx = {}

local SEE = 110

local folder = nil
local auras, plates = {}, {} -- [hráč] = ...

local function dropAura(player)
	if auras[player] then
		for _, item in ipairs(auras[player].Parts) do
			item:Destroy()
		end
		auras[player] = nil
	end
end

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
			if Looks.Auras[id].Light then
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Brightness, light.Parent = Looks.Auras[id].Light, 12, 0.9, parts[1]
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
	folder = Instance.new("Folder")
	folder.Name = "Looks"
	folder.Parent = workspace
	RunService.RenderStepped:Connect(function()
		for _, aura in pairs(auras) do
			if aura.Root.Parent then
				Looks.Move(aura.Id, aura.Parts, CFrame.new(aura.Root.Position), os.clock())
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
