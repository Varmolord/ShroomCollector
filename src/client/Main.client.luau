-- Spouští UI a napojuje ho na zprávy ze serveru.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ui = script.Parent:WaitForChild("Ui")
local Ambience = require(Ui:WaitForChild("Ambience"))
local Barriers = require(Ui:WaitForChild("Barriers"))
local Creatures = require(Ui:WaitForChild("Creatures"))
local Effects = require(Ui:WaitForChild("Effects"))
local Hud = require(Ui:WaitForChild("Hud"))
local Npcs = require(Ui:WaitForChild("Npcs"))
local Panels = require(Ui:WaitForChild("Panels"))
local QuestDialog = require(Ui:WaitForChild("QuestDialog"))
local Trader = require(Ui:WaitForChild("Trader"))
local Trees = require(Ui:WaitForChild("Trees"))
local ZoneBanner = require(Ui:WaitForChild("ZoneBanner"))

local gui = Instance.new("ScreenGui")
gui.Name = "ShroomUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function action(name, argument)
	task.spawn(function()
		Remotes.Action:InvokeServer(name, argument)
	end)
end

local togglePanel, updatePanel = Panels.Create(gui, action)
local updateHud = Hud.Create(gui, togglePanel)
local updateBanner = ZoneBanner.Create(gui)
local popup = Effects.CreatePopups(gui)

-- Na malých displejích se celé UI zmenší, na velkých mírně zvětší.
local function rescale()
	local size = workspace.CurrentCamera.ViewportSize
	local scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.65, 1.3)
	for _, item in ipairs(gui:GetChildren()) do
		item.Scale.Scale = scale
	end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

local function onState(state)
	updateHud(state)
	updatePanel(state)
	updateBanner(state)
	Barriers.Update(state.Level)
end

Remotes.State.OnClientEvent:Connect(onState)
Remotes.Popup.OnClientEvent:Connect(popup)
Remotes.Effect.OnClientEvent:Connect(Effects.Play)
local openQuest = QuestDialog.Create(gui, action)
Remotes.Quest.OnClientEvent:Connect(function(info)
	Npcs.PlayQuest(info.Mode)
	openQuest(info)
end)
Effects.StartRainbow()
Npcs.Start()
Creatures.Start()
Trader.Start()
Ambience.Start()
Trees.Start()
rescale()

local initial = Remotes.Action:InvokeServer("ready")
if initial then
	onState(initial)
end
