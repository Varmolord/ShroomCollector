-- Sprint: Shift na klávesnici, L3 na ovladači, tlačítko na mobilu. Sprint i skok ubírají energii (Modules/Stamina).
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Configuration = require(ReplicatedStorage:WaitForChild("ShiftSprintConfiguration"))
local Auras = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Auras"))
local Stamina = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Stamina"))
local Tack = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Tack"))
local Tavern = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Tavern"))
local Fight = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fight")
local ACTION = "Sprint"

local player = Players.LocalPlayer
local humanoid = script.Parent:WaitForChild("Humanoid")
local jumpPower, jumpHeight = humanoid.JumpPower, humanoid.JumpHeight
local held = false
local running = nil
local tired = false -- energie došla, sprint i skok počkají, než se kousek vrátí
local empty = false

local function update()
	local bonus = player:GetAttribute("SpeedBonus") or 0
	-- Efekt houby, u které hráč stál (viz Auras).
	local status = Auras.Active(player)
	local jump = 1 + (status and status.Jump or 0) + (player:GetAttribute("JumpBonus") or 0)
	humanoid.JumpPower, humanoid.JumpHeight = jumpPower * math.sqrt(jump), jumpHeight * jump
	-- V bublině od bosse se nedá chodit ani skákat.
	local free = player:GetAttribute("Bubble") == nil and 1 or 0
	local able = empty and 0 or free
	humanoid.JumpPower, humanoid.JumpHeight = humanoid.JumpPower * able, humanoid.JumpHeight * able
	local sneak = player:GetAttribute("Sneak") == true
	-- Na koni se jede krokem nebo tryskem a unaví se jen kůň. Kůň bez otěží si jde svým tempem.
	local horse = player:GetAttribute("Ride") and (player:GetAttribute("RideSpeed") or 1) or nil
	local wild = horse and player:GetAttribute("RideFree")
	local shouldRun = held and (horse ~= nil or not tired) and not sneak and not wild and humanoid.MoveDirection.Magnitude > 0
	local pace = horse and (wild and Tack.Stroll or (shouldRun and Tack.Gallop or Tack.Walk) * horse) or shouldRun and Configuration.RunSpeed or Configuration.WalkSpeed
	humanoid.WalkSpeed = (pace + (horse and 0 or bonus)) * (1 + (status and status.Speed or 0)) * (1 - (player:GetAttribute("ClimateSlow") or 0)) * (1 - (player:GetAttribute("WeatherSlow") or 0)) * (1 - (player:GetAttribute("WebSlow") or 0)) * (1 - (player:GetAttribute("BlockSlow") or 0)) * (sneak and 1 - Tavern.Sneak or 1) * free
	if shouldRun ~= running then
		running = shouldRun
		Fight:FireServer("Run", shouldRun and not horse)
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
player:GetAttributeChangedSignal("JumpBonus"):Connect(update)
player:GetAttributeChangedSignal("Ride"):Connect(update)
player:GetAttributeChangedSignal("RideFree"):Connect(update)
player:GetAttributeChangedSignal("RideSpeed"):Connect(update)
player:GetAttributeChangedSignal("WebSlow"):Connect(update)
player:GetAttributeChangedSignal("BlockSlow"):Connect(update)
player:GetAttributeChangedSignal("Effects"):Connect(update)
player:GetAttributeChangedSignal("ClimateSlow"):Connect(update)
player:GetAttributeChangedSignal("WeatherSlow"):Connect(update)
player:GetAttributeChangedSignal("Bubble"):Connect(update)
player:GetAttributeChangedSignal("Sneak"):Connect(update)
player:GetAttributeChangedSignal("Aura"):Connect(update)
update()

humanoid.StateChanged:Connect(function(_, new)
	if new == Enum.HumanoidStateType.Jumping then
		Fight:FireServer("Jump")
	end
end)
humanoid.Died:Connect(function()
	held = false
	update()
end)
while script.Parent and humanoid.Health > 0 do
	local energy = Stamina.Now(player)
	local wasTired, wasEmpty = tired, empty
	tired = energy < (tired and Stamina.Again or 0.5)
	empty = energy < Stamina.Jump
	if tired ~= wasTired or empty ~= wasEmpty then
		update()
	end
	task.wait(0.1)
end
