-- Digbyho farma u hráče: krtek Digby sází, zalévá a sklízí pole a plodiny rostou před očima. Vše podle Modules/Farm.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Farm = require(Modules:WaitForChild("Farm"))
local FruitModels = require(Modules:WaitForChild("FruitModels"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Actor = require(script.Parent:WaitForChild("Actor"))
local Puppet = require(script.Parent:WaitForChild("Puppet"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local FarmFx = {}

local v, ease, about = Vector3.new, Puppet.Ease, Puppet.About
local rgb = Color3.fromRGB
local SEE = 190
local BONES = {
	R = { Shoulder = v(1.35, 3.7, 0.2), Elbow = v(2.2, 2.9, 0.7), Hand = v(1.9, 2.9, 1.8), Pole = v(0.8, -1, 0.1) },
	L = { Shoulder = v(-1.35, 3.7, 0.2), Elbow = v(-2.1, 2.8, 0.7), Hand = v(-1.7, 2.8, 1.8), Pole = v(-0.8, -1, 0.1) },
}

-- Postoj Digbyho: work z Farm.Stand, moving = jde. Vrací klouby, pohyb těla, polohu nástroje a váhu kapek nebo hlíny.
function FarmFx.Pose(actor, t, work, moving)
	local J, lean, bob = {}, 0, moving and math.abs(math.sin(t * 9)) * 0.18 or 0
	local tool, strength = nil, 0
	if work.Act == "Plant" then
		-- Kopne motykou, pustí semínko a přihrne hlínu levačkou.
		local u = work.Part
		local dig = moving and 0 or ease(u, 0.3, 0.42) - ease(u, 0.46, 0.52)
		local hit = ease(u, 0.5, 0.54) * (1 - ease(u, 0.6, 0.7))
		local sow = ease(u, 0.66, 0.76) * (1 - ease(u, 0.92, 1))
		lean = hit * 0.28 + sow * 0.4
		local hand = actor:Arm(J, "R", v(1.7, 3.1, 1.7):Lerp(v(1.5, 5.4, 0.9), dig):Lerp(v(1.2, 2.2, 2.3), hit))
		tool = CFrame.new(hand) * CFrame.Angles(0.5 - dig * 1.1 + hit * 1.25, 0, 0.1)
		actor:Arm(J, "L", v(-1.5, 2.7, 1.7):Lerp(v(-0.5, 1.5, 2.4 + math.sin(t * 12) * 0.25), sow))
		strength = hit > 0.5 and 1 or 0
	elseif work.Act == "Water" then
		local sway = math.sin(t * 2.4) * 0.25
		local hand = actor:Arm(J, "R", v(1.1 + sway, 3.3, 2.1))
		actor:Arm(J, "L", v(-0.4 + sway, 3.1, 2.1))
		tool = CFrame.new(hand) * CFrame.Angles(0.5, 0, 0) * CFrame.new(0, -1.9, 0)
		lean, strength = 0.1, 1
	else
		-- Sehne se, zabere a vytáhne.
		local u = work.Part
		local down = ease(u, 0.1, 0.35) * (1 - ease(u, 0.5, 0.7))
		for side, way in pairs({ R = 1, L = -1 }) do
			actor:Arm(J, side, v(way * 1.3, 2.9, 1.8):Lerp(v(way * 0.45, 1.3, 2.4), down))
		end
		lean = down * 0.5
	end
	J.Head = about(v(0, 4.4, 0.1), lean * 0.3, math.sin(t * 0.7) * 0.12, math.sin(t * 1.3) * 0.04)
	return J, CFrame.new(0, bob, 0) * CFrame.Angles(lean, 0, moving and math.sin(t * 9) * 0.05 or 0), tool, strength
end

function FarmFx.Start()
	local folder = nil
	local digby, hoe, can, drops, plants = nil, nil, nil, {}, {}
	local flying, lastPick, step, ground = {}, nil, 0, WorldMap.Height(Farm.Near.X, Farm.Near.Z)
	local centre = v(Farm.Near.X, 0, Farm.Near.Z)
	local only = RaycastParams.new()
	only.FilterType = Enum.RaycastFilterType.Include
	only.FilterDescendantsInstances = { workspace.Terrain }
	local function height(x, z)
		local hit = workspace:Raycast(v(x, ground + 30, z), v(0, -60, 0), only)
		return hit and hit.Position.Y or ground
	end
	local function open()
		folder = Instance.new("Folder")
		folder.Name = "FarmFx"
		digby = Actor.Create("FolkDigby", folder, BONES)
		if not digby then
			folder:Destroy()
			folder = nil
			return
		end
		hoe, can = Actor.Create("Hoe", folder), Actor.Create("WateringCan", folder)
		for index = 1, 10 do
			local drop = Instance.new("Part")
			drop.Name, drop.Shape, drop.Material = "Drop", Enum.PartType.Ball, Enum.Material.SmoothPlastic
			drop.Anchored, drop.CanCollide, drop.CanTouch, drop.CanQuery, drop.CastShadow = true, false, false, false, false
			drop.Size, drop.Transparency, drop.Parent = v(0.18, 0.18, 0.18), 1, folder
			drops[index] = drop
		end
		for fieldIndex, field in ipairs(Farm.Fields) do
			for index = 1, Farm.Count do
				local x, z = Farm.Spot(field, index)
				table.insert(plants, { Field = fieldIndex, Index = index, At = CFrame.new(x, height(x, z) + 0.28, z) * CFrame.Angles(0, index * 2.4, 0), Shown = -1 })
			end
		end
		folder.Parent = workspace
	end
	local function close()
		folder:Destroy()
		folder, digby, hoe, can = nil, nil, nil, nil
		drops, plants, flying = {}, {}, {}
	end
	-- Jedna rostlina: malá je klíček, větší už svůj vlastní model.
	local function grow(plant, now)
		local field = Farm.Fields[plant.Field]
		local size, ripe = Farm.Grown(plant.Index, Farm.Local(plant.Field, now))
		local kind = size <= 0 and "" or size < 0.34 and "CropSprout" or field.Model
		if plant.Kind ~= kind then
			if plant.Actor then
				plant.Actor:Destroy()
				plant.Actor = nil
			end
			plant.Kind, plant.Shown = kind, -1
			if kind ~= "" then
				plant.Actor = Actor.Create(kind, folder)
			end
		end
		if plant.Actor and (math.abs(size - plant.Shown) > 0.03 or plant.Ripe ~= ripe) then
			plant.Shown, plant.Ripe = size, ripe
			plant.Actor:Put(plant.At, { Crop = not ripe and Actor.Gone or nil }, {}, kind == "CropSprout" and size * 3.6 or size)
		end
	end
	local function pick(work, t)
		local x, z = Farm.Spot(work.Field, work.Index)
		local model = FruitModels.Create(work.Field.Id, work.Field.Id == "Pumpkin" and 1 or 0.7)
		for _, item in ipairs(model:GetChildren()) do
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
			item:SetAttribute("Rest", item.CFrame)
		end
		model.Parent = folder
		table.insert(flying, { Model = model, From = v(x, height(x, z) + 1, z), Start = t })
		Sounds.At("PorciniPlop", v(x, ground, z), 1.1 + math.random() * 0.2, 0.5)
	end

	RunService.Heartbeat:Connect(function()
		local eye = workspace.CurrentCamera.CFrame.Position
		local near = (v(eye.X, 0, eye.Z) - centre).Magnitude < SEE and eye.Y < 500
		if near and not folder then
			open()
		elseif not near and folder then
			close()
		end
		if not folder then
			return
		end
		local now = workspace:GetServerTimeNow()
		local x, z, yaw, work, moving = Farm.Stand(now)
		local joints, body, tool, strength = FarmFx.Pose(digby, now, work, moving)
		local origin = CFrame.new(x, height(x, z), z) * CFrame.Angles(0, yaw, 0) * body
		digby:Put(origin, joints, { Blink = now % 3.7 < 0.13 })
		hoe:Put(tool and work.Act == "Plant" and origin * tool or CFrame.new(0, -500, 0))
		can:Put(tool and work.Act == "Water" and origin * tool or CFrame.new(0, -500, 0))
		for index, drop in ipairs(drops) do
			local u = (now * 1.9 + index / #drops) % 1
			if strength > 0 and work.Act == "Water" then
				local spout = origin * tool * v(math.sin(index * 2.4) * 0.2, 1.4, 2.1)
				drop.Color, drop.Transparency = rgb(130, 200, 232), 0.25
				drop.Position = spout + origin.LookVector * -u * 0.9 + v(0, -u * u * 3.2, 0)
			elseif strength > 0 then
				local px, pz = Farm.Spot(work.Field, work.Index)
				local angle = index * 2.4
				drop.Color, drop.Transparency = rgb(107, 74, 51), 0
				drop.Position = v(px + math.cos(angle) * u * 1.1, ground + 0.5 + u * (1 - u) * 3.4, pz + math.sin(angle) * u * 1.1)
			else
				drop.Transparency = 1
			end
		end
		-- Rostliny stačí přepočítat po několika, rostou pomalu.
		for _ = 1, 6 do
			step = step % #plants + 1
			grow(plants[step], now)
		end
		if work.Act == "Harvest" and work.Part > 0.4 and lastPick ~= work.Index then
			lastPick = work.Index
			pick(work, now)
		end
		for index = #flying, 1, -1 do
			local item = flying[index]
			local u = (now - item.Start) / 0.9
			if u >= 1 then
				item.Model:Destroy()
				table.remove(flying, index)
			else
				local at = CFrame.new(item.From:Lerp(origin.Position + v(0, 2.4, 0), u) + v(0, u * (1 - u) * 9, 0)) * CFrame.Angles(0, u * 5, u * 2)
				for _, piece in ipairs(item.Model:GetChildren()) do
					piece.CFrame = at * piece:GetAttribute("Rest")
					piece.Transparency = ease(u, 0.85, 1)
				end
			end
		end
	end)
end

return FarmFx
