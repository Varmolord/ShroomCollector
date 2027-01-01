-- Věci ležící na zemi, které někdo vyhodil z batohu: vyletí od hráče, dopadnou a pomalu se točí.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Icons = require(script.Parent:WaitForChild("Icons"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local DropFx = {}

local v = Vector3.new
local SHOW, FLY = 5, 0.45 -- kolik druhů věcí je vidět, jak dlouho letí
local SIZE, FAR = 1.5, 140
local piles = {} -- [část] = { Start, From, Things = { { Model, Spot } } }
local folder = nil

-- "Apple,5;Red,2" -> { { Id, Count } }
function DropFx.Parse(text)
	local list = {}
	for id, count in (text or ""):gmatch("(%w+),(%d+)") do
		table.insert(list, { Id = id, Count = tonumber(count) })
	end
	return list
end

-- Kam která věc na hromádce patří: první doprostřed, ostatní kolem.
function DropFx.Spot(index, count)
	if index == 1 then
		return v(0, 0, 0)
	end
	local angle = (index - 2) / math.max(1, count - 1) * math.pi * 2
	return v(math.cos(angle) * 1.15, 0, math.sin(angle) * 1.15)
end

local function clear(pile)
	for _, thing in ipairs(pile.Things) do
		thing.Model:Destroy()
	end
	pile.Things = {}
end

local function fill(part, pile)
	clear(pile)
	local list = DropFx.Parse(part:GetAttribute("Items"))
	local count = math.min(SHOW, #list)
	for index = 1, count do
		local model = Icons.TakeModel(Icons.Item(list[index].Id, {}))
		if model then
			local _, size = model:GetBoundingBox()
			model:ScaleTo(model:GetScale() * SIZE / math.max(0.1, size.X, size.Y, size.Z))
			for _, item in ipairs(model:GetDescendants()) do
				if item:IsA("BasePart") then
					item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
				end
			end
			model.Parent = folder
			table.insert(pile.Things, { Model = model, Spot = DropFx.Spot(index, count) })
		end
	end
end

local function add(part)
	if piles[part] then
		return
	end
	local pile = { Start = os.clock(), From = part:GetAttribute("From") or part.Position, Things = {} }
	piles[part] = pile
	fill(part, pile)
	Sounds.At("SackDrop", part.Position, 1.25)
	part:GetAttributeChangedSignal("Items"):Connect(function()
		if piles[part] == pile then
			fill(part, pile)
		end
	end)
end

function DropFx.Start()
	folder = Instance.new("Folder")
	folder.Name = "DroppedThings"
	folder.Parent = workspace
	CollectionService:GetInstanceAddedSignal("Dropped"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Dropped"):Connect(function(part)
		if piles[part] then
			clear(piles[part])
			piles[part] = nil
		end
	end)
	for _, part in ipairs(CollectionService:GetTagged("Dropped")) do
		add(part)
	end
	RunService.RenderStepped:Connect(function()
		local now, camera = os.clock(), workspace.CurrentCamera.CFrame.Position
		for part, pile in pairs(piles) do
			if (part.Position - camera).Magnitude < FAR then
				local t = math.clamp((now - pile.Start) / FLY, 0, 1)
				for index, thing in ipairs(pile.Things) do
					local rest = part.Position + thing.Spot + v(0, 0.15 + math.sin(now * 2 + index) * 0.12, 0)
					local at = t < 1 and pile.From:Lerp(rest, t) + v(0, math.sin(t * math.pi) * 2.2, 0) or rest
					thing.Model:PivotTo(CFrame.new(at) * CFrame.Angles(0, now * 0.9 + index, 0))
				end
			end
		end
	end)
end

return DropFx
