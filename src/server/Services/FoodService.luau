-- Jedení z batohu a z rychlé lišty: ovoce vrací životy, houby dají svůj efekt.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hotbar = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Hotbar"))
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local Economy = require(script.Parent:WaitForChild("Economy"))

local FoodService = {}

local HEAL_SECONDS, HEAL_STEPS = 3, 6

local lastMeal = setmetatable({}, { __mode = "k" })

-- Vrací true, když hráč něco snědl.
function FoodService.Eat(player, id)
	local food = Hotbar.Food(id)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local now = os.clock()
	if not food or not humanoid or humanoid.Health <= 0 or now - (lastMeal[player] or -math.huge) < Hotbar.EatSeconds then
		return false
	end
	if food.Heal and humanoid.Health >= humanoid.MaxHealth then
		Economy.Popup(player, "You are already at full health", "warn")
		return false
	end
	if food.Heal and CombatService.InFight(player, 4) then
		Economy.Popup(player, "Not in the middle of a fight. Get away first", "warn")
		return false
	end
	if not Economy.TakeOne(player, id) then
		return false
	end
	lastMeal[player] = now
	if food.Heal then
		-- Jídlo léčí postupně, další rána léčení přeruší.
		task.spawn(function()
			for _ = 1, HEAL_STEPS do
				if humanoid.Health <= 0 or CombatService.InFight(player, HEAL_SECONDS / HEAL_STEPS) then
					return
				end
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + food.Heal * humanoid.MaxHealth / 100 / HEAL_STEPS)
				task.wait(HEAL_SECONDS / HEAL_STEPS)
			end
		end)
	else
		AuraService.Give(player, id)
	end
	return true
end

return FoodService
