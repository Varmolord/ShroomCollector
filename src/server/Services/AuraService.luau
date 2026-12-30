-- Efekty hub na hráče: kdo má právě které a jak dlouho ještě, a léčení nebo zranění, která z nich plynou.
-- Dobrý efekt je odměna za sebranou houbu, špatný trest za chybu (viz ChallengeHandler) nebo za zásah od bosse (viz BossFight).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Auras = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Auras"))

local AuraService = {}

local TICK = 0.5

local MAX_EFFECTS = 4
local active = setmetatable({}, { __mode = "k" }) -- [hráč] = { { Id, Until, Total } }

local function publish(player)
	local list = active[player] or {}
	local text = Auras.Encode(list)
	if (player:GetAttribute("Effects") or "") ~= text then
		player:SetAttribute("Effects", text)
	end
	-- Poslední efekt je vidět kolem postavy (Ui/AuraFx).
	local last = list[#list]
	if player:GetAttribute("Aura") ~= (last and last.Id) then
		player:SetAttribute("Aura", last and last.Id or nil)
	end
end

-- Dá hráči efekt houby, nebo mu ho prodlouží na celou dobu. Stejný druh efektu se nenásobí.
function AuraService.Give(player, id)
	local status = Auras.StatusOf(id)
	if not status then
		return
	end
	local list = active[player] or {}
	active[player] = list
	local total = Auras.Duration(id)
	local ending = workspace:GetServerTimeNow() + total
	for index, effect in ipairs(list) do
		if Auras.StatusOf(effect.Id) == status then
			if effect.Until < ending - 0.9 or effect.Id ~= id then
				effect.Id, effect.Until, effect.Total = id, math.max(ending, effect.Until), total
				table.insert(list, table.remove(list, index))
				publish(player)
			end
			return
		end
	end
	table.insert(list, { Id = id, Until = ending, Total = total })
	if #list > MAX_EFFECTS then
		table.remove(list, 1)
	end
	publish(player)
end

function AuraService.Clear(player)
	active[player] = nil
	publish(player)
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

function AuraService.Run()
	while true do
		task.wait(TICK)
		local now = workspace:GetServerTimeNow()
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local alive = root and humanoid and humanoid.Health > 0
			local list = active[player]
			if list and not alive then
				AuraService.Clear(player)
			elseif list then
				for index = #list, 1, -1 do
					if list[index].Until <= now then
						table.remove(list, index)
					end
				end
				publish(player)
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
