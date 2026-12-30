-- Šnečí sliz: zelená stopa za každým, kdo právě klouže, a odpočet pro místního hráče.
local Players = game:GetService("Players")
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Slime = {}

local GREEN = Color3.fromRGB(126, 217, 87)
local trails = {}

local function createTrail(root)
	local left, right = Instance.new("Attachment"), Instance.new("Attachment")
	left.Name, right.Name = "SlimeLeft", "SlimeRight"
	left.Position, right.Position = Vector3.new(-0.9, -2.8, 0.4), Vector3.new(0.9, -2.8, 0.4)
	left.Parent, right.Parent = root, root
	local trail = Instance.new("Trail")
	trail.Name = "SlimeTrail"
	trail.Attachment0, trail.Attachment1 = left, right
	trail.Color = ColorSequence.new(GREEN)
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	trail.Lifetime = 1.6
	trail.LightInfluence = 0.6
	trail.Parent = root
	return { trail, left, right, Root = root }
end

local function remove(player)
	for _, item in ipairs(trails[player] or {}) do
		item:Destroy()
	end
	trails[player] = nil
end

function Slime.Start(onTick)
	Players.PlayerRemoving:Connect(remove)
	task.spawn(function()
		while true do
			local now = workspace:GetServerTimeNow()
			for _, player in ipairs(Players:GetPlayers()) do
				local left = (player:GetAttribute("SlimeUntil") or 0) - now
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local trail = trails[player]
				if trail and (left <= 0 or trail.Root ~= root) then
					remove(player)
				end
				if left > 0 and root and not trails[player] then
					trails[player] = createTrail(root)
					Sounds.At("SlimeUse", root.Position)
				end
				if player == Players.LocalPlayer then
					onTick(math.max(0, left))
				end
			end
			task.wait(0.25)
		end
	end)
end

return Slime
