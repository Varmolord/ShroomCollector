-- Na ledu to klouže a v pavučině se vázne.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Caves = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Caves"))
local Tosses = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Tosses"))

local player = Players.LocalPlayer
local character = script.Parent
local humanoid = character:WaitForChild("Humanoid")
local root = character:WaitForChild("HumanoidRootPart")

local GRIP = 1.7 -- čím menší, tím déle trvá rozjezd i zastavení
local glide = nil

RunService.Heartbeat:Connect(function(dt)
	local slow = Caves.Slow(root.Position)
	-- Pavučina od bosse drží ještě chvíli po zásahu.
	if (player:GetAttribute("Webbed") or 0) > workspace:GetServerTimeNow() then
		slow = Caves.WebSlow
	end
	-- Rozlitý med lepí na podrážky.
	if (player:GetAttribute("Sticky") or 0) > workspace:GetServerTimeNow() then
		slow = math.max(slow or 0, 0.55)
	end
	-- Sliz od Shelbyho nebo hozený.
	if (player:GetAttribute("Slimed") or 0) > workspace:GetServerTimeNow() then
		slow = math.max(slow or 0, Tosses.Slow)
	end
	if player:GetAttribute("WebSlow") ~= slow then
		player:SetAttribute("WebSlow", slow)
	end
	if humanoid.FloorMaterial ~= Enum.Material.Ice or humanoid.Health <= 0 then
		glide = nil
		return
	end
	local velocity = root.AssemblyLinearVelocity
	local wanted = humanoid.MoveDirection * humanoid.WalkSpeed
	glide = (glide or Vector3.new(velocity.X, 0, velocity.Z)):Lerp(wanted, 1 - math.exp(-dt * GRIP))
	root.AssemblyLinearVelocity = Vector3.new(glide.X, velocity.Y, glide.Z)
end)
