-- Mince, měšce a pytle: dopadnou na pult (nebo na zem), chvíli leží a odletí k hráči.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Coins = {}

-- Zavolá se, když mince nebo pytel doletí k hráči: Coins.Arrived(player, kind, position).
Coins.Arrived = nil

local FALL_SECONDS = 0.3
local FLY_SECONDS = 0.45
local FALLBACK = { Coin = Vector3.new(1, 1, 0.16), CoinPouch = Vector3.new(1.2, 1.2, 1.2), CoinSack = Vector3.new(1.8, 1.8, 1.8) }

local v = Vector3.new
local active = {}
local folder = nil

local function create(item)
	local creatures = ReplicatedStorage:FindFirstChild("Creatures")
	local template = creatures and creatures:FindFirstChild(item.Kind)
	if template then
		local model = template:Clone()
		model:ScaleTo(item.Scale)
		-- Je to jen efekt: hráč tím projde a nic ho neodstrčí.
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = true, false, false, false, true
			end
		end
		return model
	end
	-- Než se naimportují nové modely, poslouží jednoduchý zlatý díl.
	local model = Instance.new("Model")
	local part = Instance.new("Part")
	part.Size = FALLBACK[item.Kind]
	part.Color = item.Kind == "Coin" and Color3.fromRGB(255, 191, 31) or Color3.fromRGB(165, 98, 47)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = model
	model.PrimaryPart = part
	return model
end

-- Poloha věci v čase t od začátku výplaty. target je místo hráče, nebo nil. Vrací nil, když věc doletěla.
function Coins.Pose(item, t, base, from, target)
	local isCoin = item.Kind == "Coin"
	local lying = CFrame.Angles(0, item.Yaw, 0) * CFrame.Angles(isCoin and item.Tilt - math.pi / 2 or 0, 0, 0)
	local fall = (t - item.Start) / FALL_SECONDS
	if fall < 1 then
		fall = math.max(fall, 0)
		local position = from:Lerp(item.Offset, fall) + v(0, 4 * fall * (1 - fall) * (isCoin and 0.8 or 0.5), 0)
		return base * CFrame.new(position) * CFrame.Angles(isCoin and (1 - fall) * 7 or 0, 0, 0) * lying
	end
	local rest = base * CFrame.new(item.Offset)
	if t < item.Leave then
		-- Těžký pytel po dopadu ještě poskočí a zakolébá se.
		local settle = t - item.Start - FALL_SECONDS
		if not isCoin and settle < 0.35 then
			local fade = 1 - settle / 0.35
			return rest * CFrame.new(0, math.abs(math.sin(settle * 18)) * 0.14 * fade, 0) * lying * CFrame.Angles(0, 0, math.sin(settle * 22) * 0.12 * fade)
		end
		return rest * lying
	end
	local fly = (t - item.Leave) / FLY_SECONDS
	if fly >= 1 or not target then
		return nil
	end
	local position = rest.Position:Lerp(target, fly * fly) + v(0, 4 * fly * (1 - fly) * 1.6, 0)
	return CFrame.new(position) * base.Rotation * lying * CFrame.Angles(fly * 9, fly * 3, 0)
end

-- base je střed plochy, from je místo (vůči ní), odkud postava peníze podává.
function Coins.Drop(plan, base, from, player)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "CoinEffects"
		folder.Parent = workspace
		RunService.RenderStepped:Connect(Coins.Update)
	end
	local now = os.clock()
	for _, item in ipairs(plan.Items) do
		table.insert(active, { Item = item, Begin = now, Base = base, From = from, Player = player })
	end
end

function Coins.Update()
	local now = os.clock()
	for index = #active, 1, -1 do
		local entry = active[index]
		local t = now - entry.Begin
		if t >= entry.Item.Start then
			local character = entry.Player and entry.Player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local pose = Coins.Pose(entry.Item, t, entry.Base, entry.From, root and root.Position)
			if pose then
				if not entry.Model then
					entry.Model = create(entry.Item)
					entry.Model.Parent = folder
				end
				entry.Model:PivotTo(pose)
				if not entry.Landed and t >= entry.Item.Start + FALL_SECONDS then
					entry.Landed = true
					Sounds.At(entry.Item.Kind == "Coin" and "CoinDrop" or "SackDrop", pose.Position, Sounds.Vary())
				end
			else
				if entry.Model then
					entry.Model:Destroy()
				end
				if Coins.Arrived and root then
					Coins.Arrived(entry.Player, entry.Item.Kind, root.Position)
				end
				table.remove(active, index)
			end
		end
	end
end

return Coins
