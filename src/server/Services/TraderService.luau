-- Šnek Shelby: chodí po lesních cestách a vykupuje ovoce, bobule a oříšky.
-- Server hýbe neviditelným tělem, model a animace si dělá každý klient (Ui/Trader).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local TraderRoute = require(Modules:WaitForChild("TraderRoute"))
local Payout = require(Modules:WaitForChild("Payout"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))

local TraderService = {}

local TICK = 0.1
local SPEED = 5
local NOTICE_DISTANCE = 16 -- na tuhle dálku se zastaví a otočí k hráči
local LEAVE_DISTANCE = 22
local MAX_WAIT = 30 -- aby ho jeden hráč nedržel na místě napořád
local PATIENCE = 20 -- jak dlouho pak jde dál, i když u něj někdo stojí
local REST_SECONDS = 12
local TRADE_DISTANCE = 26

function TraderService.NewState(points)
	local first = points[1]
	return { X = first.X, Z = first.Z, Next = 2, Wait = 0, Rest = 0, Ignore = 0, Busy = 0, FaceX = 1, FaceZ = 0 }
end

-- Posune šneka o dt sekund. near = nejbližší hráč { X, Z, Distance }, nebo nil.
function TraderService.Step(state, points, dt, near)
	state.Ignore = math.max(0, state.Ignore - dt)
	state.Busy = math.max(0, state.Busy - dt)
	state.Moving = false
	local limit = state.Greeting and LEAVE_DISTANCE or NOTICE_DISTANCE
	if state.Busy > 0 or (near and near.Distance <= limit and state.Ignore == 0) then
		state.Greeting = true
		state.Wait += dt
		if near and near.Distance > 1 then
			state.FaceX, state.FaceZ = (near.X - state.X) / near.Distance, (near.Z - state.Z) / near.Distance
		end
		if state.Wait >= MAX_WAIT and state.Busy == 0 then
			state.Ignore = PATIENCE
		end
		return
	end
	state.Greeting, state.Wait = false, 0
	if state.Rest > 0 then
		state.Rest -= dt
		return
	end
	local goal = points[state.Next]
	local dx, dz = goal.X - state.X, goal.Z - state.Z
	local distance = math.sqrt(dx * dx + dz * dz)
	local step = SPEED * dt
	state.Moving = true
	if distance <= step then
		state.X, state.Z = goal.X, goal.Z
		state.Next = state.Next % #points + 1
		if goal.Rest then
			state.Rest = REST_SECONDS
		end
		return
	end
	state.X += dx / distance * step
	state.Z += dz / distance * step
	state.FaceX, state.FaceZ = dx / distance, dz / distance
end

local function nearestPlayer(state)
	local best = nil
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local dx, dz = root.Position.X - state.X, root.Position.Z - state.Z
			local distance = math.sqrt(dx * dx + dz * dz)
			if not best or distance < best.Distance then
				best = { X = root.Position.X, Z = root.Position.Z, Distance = distance }
			end
		end
	end
	return best
end

function TraderService.Trade(player, body, state)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - body.Position).Magnitude > TRADE_DISTANCE then
		return 0
	end
	local coins = Economy.SellAll(player, "Goods")
	if coins > 0 then
		state.Busy = Payout.Plan(coins).Duration
		Remotes.Effect:FireAllClients("Sold", { Trader = true, Coins = coins, By = player })
	end
	return coins
end

function TraderService.Run()
	local points = TraderRoute.Create()
	local state = TraderService.NewState(points)

	local model = Instance.new("Model")
	model.Name = "TraderBody"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- ať je na mapě vidět z celého světa
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(4, 6, 8)
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.Transparency = 1
	body.Parent = model
	model.PrimaryPart = body
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Sell fruit and nuts"
	prompt.ObjectText = "Shelby"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player)
		TraderService.Trade(player, body, state)
	end)

	local function place()
		-- Tělo leží na zemi, čelo modelu je +Z.
		local position = Vector3.new(state.X, TraderRoute.Height(state.X, state.Z), state.Z)
		body.CFrame = CFrame.lookAt(position, position - Vector3.new(state.FaceX, 0, state.FaceZ))
		body:SetAttribute("Moving", state.Moving)
		body:SetAttribute("Greeting", state.Greeting)
	end
	TraderService.Step(state, points, 0, nil)
	place()
	CollectionService:AddTag(body, "Trader")
	model.Parent = workspace

	while true do
		task.wait(TICK)
		TraderService.Step(state, points, TICK, nearestPlayer(state))
		place()
	end
end

return TraderService
