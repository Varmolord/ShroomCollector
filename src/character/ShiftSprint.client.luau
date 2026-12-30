-- Sprint: Shift na klávesnici, L3 na ovladači, tlačítko na mobilu.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Configuration = require(ReplicatedStorage:WaitForChild("ShiftSprintConfiguration"))
local ACTION = "Sprint"

local player = Players.LocalPlayer
local humanoid = script.Parent:WaitForChild("Humanoid")
local held = false
local running = nil

local function update()
	local bonus = player:GetAttribute("SpeedBonus") or 0
	local slide = 1 + (player:GetAttribute("SlimeBoost") or 0) -- šnečí sliz
	local shouldRun = held and humanoid.MoveDirection.Magnitude > 0
	humanoid.WalkSpeed = ((shouldRun and Configuration.RunSpeed or Configuration.WalkSpeed) + bonus) * slide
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
	held = state == Enum.UserInputState.Begin
	update()
	return Enum.ContextActionResult.Pass
end, true, Configuration.RunKey, Enum.KeyCode.ButtonL3)
ContextActionService:SetTitle(ACTION, "Run")

humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(update)
player:GetAttributeChangedSignal("SpeedBonus"):Connect(update)
player:GetAttributeChangedSignal("SlimeBoost"):Connect(update)
update()
