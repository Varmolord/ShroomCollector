-- Bublina od Útesáka (Reefback): chycený hráč se nemůže hýbat, dokud ji rychlým klikáním nerozbije.
-- Atribut Bubble na hráči říká, kolik klepnutí ještě zbývá. V bublině ho nic nezraní.
local BossAttacks = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("BossAttacks"))

local BubbleTrap = {}

local function release(player, shield)
	player:SetAttribute("Bubble", nil)
	if shield then
		shield:Destroy()
	end
end

local shields = setmetatable({}, { __mode = "k" })

function BubbleTrap.Trap(player)
	local character = player.Character
	if not character or player:GetAttribute("Bubble") then
		return false
	end
	local shield = Instance.new("ForceField")
	shield.Visible = false
	shield.Parent = character
	shields[player] = shield
	player:SetAttribute("Bubble", BossAttacks.BubbleTaps)
	-- Praskne i sama, takže v ní nikdo nezůstane viset.
	task.delay(BossAttacks.BubbleSeconds, function()
		if shields[player] == shield then
			shields[player] = nil
			release(player, shield)
		end
	end)
	return true
end

function BubbleTrap.Tap(player)
	local left = player:GetAttribute("Bubble")
	if not left then
		return false
	end
	if left > 1 then
		player:SetAttribute("Bubble", left - 1)
	else
		local shield = shields[player]
		shields[player] = nil
		release(player, shield)
	end
	return true
end

return BubbleTrap
