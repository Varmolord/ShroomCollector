-- Sprint: Shift na klávesnici, L3 na ovladači, tlačítko na mobilu.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Configuration = require(ReplicatedStorage:WaitForChild("ShiftSprintConfiguration"))
local Auras = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Auras"))
local ACTION = "Sprint"

local player = Players.LocalPlayer
local humanoid = script.Parent:WaitForChild("Humanoid")
local jumpPower, jumpHeight = humanoid.JumpPower, humanoid.JumpHeight
local held = false
local running = nil

local function update()
	local bonus = player:GetAttribute("SpeedBonus") or 0
	-- Efekt houby, u které hráč stál (viz Auras).
	local status = Auras.Active(player)
	local jump = 1 + (status and status.Jump or 0) + (player:GetAttribute("JumpBonus") or 0)
	humanoid.JumpPower, humanoid.JumpHeight = jumpPower * math.sqrt(jump), jumpHeight * jump
	-- V bublině od bosse se nedá chodit ani skákat.
	local free = player:GetAttribute("Bubble") == nil and 1 or 0
	humanoid.JumpPower, humanoid.JumpHeight = humanoid.JumpPower * free, humanoid.JumpHeight * free
	local slide = 1 + (player:GetAttribute("SlimeBoost") or 0) -- šnečí sliz
	local shouldRun = held and humanoid.MoveDirection.Magnitude > 0
	humanoid.WalkSpeed = ((shouldRun and Configuration.RunSpeed or Configuration.WalkSpeed) + bonus) * slide * (1 + (status and status.Speed or 0)) * (1 - (player:GetAttribute("ClimateSlow") or 0)) * (1 - (player:GetAttribute("WeatherSlow") or 0)) * (1 - (player:GetAttribute("WebSlow") or 0)) * (1 - (player:GetAttribute("BlockSlow") or 0)) * free
	if shouldRun ~= running then
		running = shouldRun
		TweenService:Create(
			workspace.CurrentCamera,
			TweenInfo.new(Configuration.TweenFovDuration, Enum.EasingStyle.Linear),
			{ FieldOfView = shouldRun and Configuration.RunFov or Configuration.WalkFov }
		):Play()
	end
end

ContextActionService:BindAction(ACTION, function(_, state)
	if player:GetAttribute("TapRun") then
		-- Jedno zmáčknutí běh zapne, druhé vypne.
		if state == Enum.UserInputState.Begin then
			held = not held
		end
	else
		held = state == Enum.UserInputState.Begin
	end
	update()
	return Enum.ContextActionResult.Pass
end, true, Configuration.RunKey, Enum.KeyCode.ButtonL3)
ContextActionService:SetTitle(ACTION, "Run")

humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(update)
player:GetAttributeChangedSignal("TapRun"):Connect(function()
	held = false
	update()
end)
player:GetAttributeChangedSignal("SpeedBonus"):Connect(update)
player:GetAttributeChangedSignal("SlimeBoost"):Connect(update)
player:GetAttributeChangedSignal("JumpBonus"):Connect(update)
player:GetAttributeChangedSignal("WebSlow"):Connect(update)
player:GetAttributeChangedSignal("BlockSlow"):Connect(update)
player:GetAttributeChangedSignal("Effects"):Connect(update)
player:GetAttributeChangedSignal("ClimateSlow"):Connect(update)
player:GetAttributeChangedSignal("WeatherSlow"):Connect(update)
player:GetAttributeChangedSignal("Bubble"):Connect(update)
player:GetAttributeChangedSignal("Aura"):Connect(update)
update()
