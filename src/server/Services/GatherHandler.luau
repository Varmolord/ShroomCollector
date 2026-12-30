-- Houba pro více hráčů: stačí stát v kruhu, dokud se neotevře.
-- Jeden hráč ji otevře za GatherSeconds, s každým dalším to jde rychleji. Houbu dostanou všichni v kruhu.
local Players = game:GetService("Players")

local Economy = require(script.Parent:WaitForChild("Economy"))

local GatherHandler = {}

local TICK = 0.25
local RING_LIGHTS = 28
local MIN_PRESENCE_SECONDS = 3 -- aby odměnu nedostal ten, kdo přiběhne na poslední chvíli

-- Kruh z malých světel, která kopírují povrch, takže funguje i na kopci.
local function createRing(model, center, radius, color, groundAt)
	for index = 1, RING_LIGHTS do
		local angle = index / RING_LIGHTS * math.pi * 2
		local x, z = center.X + math.cos(angle) * radius, center.Z + math.sin(angle) * radius
		local light = Instance.new("Part")
		light.Name = "RingLight"
		light.Shape = Enum.PartType.Ball
		light.Size = Vector3.new(1.2, 1.2, 1.2)
		light.Position = groundAt(x, z) or Vector3.new(x, center.Y, z)
		light.Anchored = true
		light.CanCollide = false
		light.CanTouch = false
		light.CanQuery = false
		light.CastShadow = false
		light.Material = Enum.Material.Neon
		light.Color = color
		light.Parent = model
	end
end

-- Nový stav odpočtu po uplynutí dt sekund. Prázdný kruh postupně chladne.
function GatherHandler.Advance(progress, playerCount, maxPlayers, dt)
	if playerCount == 0 then
		return math.max(0, progress - dt * 2)
	end
	return progress + dt * math.min(playerCount, maxPlayers)
end

function GatherHandler.Setup(model, mushroomId, data, groundPosition, groundAt, mayInteract, onDefeated)
	local value = model:GetAttribute("Value")
	local radius = data.GatherRadius
	local progress = 0
	local presence = {}

	createRing(model, groundPosition, radius, data.RarityColor, groundAt)
	model:SetAttribute("GatherSeconds", data.GatherSeconds)

	local function playersInside()
		local inside = {}
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 then
				local offset = root.Position - groundPosition
				local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
				if flat <= radius and math.abs(offset.Y) < 25 and mayInteract(player) then
					table.insert(inside, player)
				end
			end
		end
		return inside
	end

	task.spawn(function()
		while model.Parent and not model:GetAttribute("Gone") do
			local inside = playersInside()
			progress = GatherHandler.Advance(progress, #inside, data.MaxPlayers, TICK)

			local seen = {}
			for _, player in ipairs(inside) do
				seen[player] = (presence[player] or 0) + TICK
			end
			presence = seen

			-- Cedulku nad houbou podle toho kreslí klient (Ui/Plates).
			local speed = math.max(1, math.min(#inside, data.MaxPlayers))
			model:SetAttribute("Pickers", #inside)
			model:SetAttribute("Progress", math.clamp(progress / data.GatherSeconds, 0, 1))
			model:SetAttribute("SecondsLeft", math.max(0, math.ceil((data.GatherSeconds - progress) / speed)))

			if progress >= data.GatherSeconds then
				local winners = {}
				for player, seconds in pairs(presence) do
					if seconds >= MIN_PRESENCE_SECONDS and Economy.Collect(player, mushroomId, value, true) then
						table.insert(winners, player)
					end
				end
				onDefeated(winners)
				return
			end
			task.wait(TICK)
		end
	end)
end

return GatherHandler
