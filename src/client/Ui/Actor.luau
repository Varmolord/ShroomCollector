-- Postava nebo věc složená z ikonového modelu (ReplicatedStorage.Icons), kterou si klient staví a hýbe s ní sám.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NpcRigs = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NpcRigs"))
local Puppet = require(script.Parent:WaitForChild("Puppet"))

local Actor = {}
Actor.__index = Actor

local ONE = Vector3.new(1, 1, 1)
Actor.Gone = { CFrame = CFrame.new(), Scale = Vector3.zero }

-- Vrací nil, dokud svět modely nemá.
function Actor.Create(name, parent, bones)
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local source = icons and icons:FindFirstChild(name)
	if not source then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = name
	for _, item in ipairs(source:GetChildren()) do
		if item:IsA("BasePart") then
			local copy = item:Clone()
			copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
			copy.Parent = model
		end
	end
	local self = setmetatable({ Model = model, Parts = {}, Bones = bones }, Actor)
	Puppet.Collect(model, CFrame.new(), self.Parts)
	model.Parent = parent
	return self
end

-- Paže na cíl v prostoru postavy, vrací skutečnou polohu ruky.
function Actor:Arm(joints, side, target)
	local upper, fore, hand = NpcRigs.SolveArm(self.Bones[side], target)
	joints["Arm" .. side], joints["Fore" .. side] = { CFrame = upper, Scale = ONE }, { CFrame = fore, Scale = ONE }
	return hand
end

function Actor:Put(at, joints, options, scale)
	Puppet.Apply(self.Parts, at, joints or {}, scale and { CFrame = CFrame.new(), Scale = ONE * scale } or nil, options or {})
end

function Actor:Paint(joint, color)
	for item, info in pairs(self.Parts) do
		if info.Joint == joint then
			item.Color = color
		end
	end
end

function Actor:Destroy()
	self.Model:Destroy()
end

return Actor
