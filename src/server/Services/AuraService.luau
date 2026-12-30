-- Efekty hub na hráče v okolí: který má právě kdo, a léčení nebo zranění, která z něj plynou.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Auras = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Auras"))

local AuraService = {}

local TICK = 0.5

local until_ = setmetatable({}, { __mode = "k" })

-- Nejbližší houba s efektem, v jejímž dosahu místo leží. sources = { { Id, Position, Reach } }
function AuraService.Find(sources, position)
	local best, bestDistance = nil, math.huge
	for _, source in ipairs(sources) do
		local offset = position - source.Position
		local distance = math.sqrt(offset.X ^ 2 + offset.Z ^ 2) - source.Reach
		if distance < Auras.Radius and distance < bestDistance and math.abs(offset.Y) < 18 then
			best, bestDistance = source.Id, distance
		end
	end
	return best
end

-- Kolik životů efekt za čas dt přidá (nebo ubere). Zranění nikdy nesrazí hráče pod bezpečnou hranici.
function AuraService.Health(status, health, most, dt)
	if status.Heal then
		return math.min(most, health + status.Heal * dt)
	elseif status.Damage and health > Auras.SafeHealth then
		return math.max(Auras.SafeHealth, health - status.Damage * dt)
	end
	return health
end

local function getSources()
	local sources = {}
	for _, model in ipairs(CollectionService:GetTagged("Mushroom")) do
		local area = model.PrimaryPart
		local id = model:GetAttribute("MushroomId")
		if area and Auras.StatusOf(id) and not model:GetAttribute("Gone") and model:IsDescendantOf(workspace) then
			table.insert(sources, { Id = id, Position = area.Position, Reach = area.Size.X / 2 })
		end
	end
	return sources
end

function AuraService.Run()
	while true do
		task.wait(TICK)
		local sources = getSources()
		local now = os.clock()
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local alive = root and humanoid and humanoid.Health > 0
			local id = alive and AuraService.Find(sources, root.Position)
			if id then
				until_[player] = now + Auras.StatusOf(id).Linger
				if player:GetAttribute("Aura") ~= id then
					player:SetAttribute("Aura", id)
				end
			elseif player:GetAttribute("Aura") and (not alive or now > (until_[player] or 0)) then
				player:SetAttribute("Aura", nil)
			end
			local status = alive and Auras.Active(player)
			if status then
				local health = AuraService.Health(status, humanoid.Health, humanoid.MaxHealth, TICK)
				if health ~= humanoid.Health then
					humanoid.Health = health
				end
			end
		end
	end
end

return AuraService
