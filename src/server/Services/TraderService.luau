-- Šnek Shelby: chodí po lesních cestách a vykupuje ovoce, bobule a oříšky.
-- Server hýbe neviditelným tělem, model a animace si dělá každý klient (Ui/Trader).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local Places = require(Modules:WaitForChild("Places"))
local TraderRoute = require(Modules:WaitForChild("TraderRoute"))
local Payout = require(Modules:WaitForChild("Payout"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Stock = require(Modules:WaitForChild("Stock"))
local TraderGoods = require(Modules:WaitForChild("TraderGoods"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local EquipmentService = require(script.Parent:WaitForChild("EquipmentService"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local ForageService = require(script.Parent:WaitForChild("ForageService"))
local SlimeService = require(script.Parent:WaitForChild("SlimeService"))

local TraderService = {}

local TICK = 0.1
local SPEED = 5
local NOTICE_DISTANCE = 16 -- na tuhle dálku se zastaví a otočí k hráči
local LEAVE_DISTANCE = 22
local MAX_WAIT = 90 -- aby ho jeden hráč nedržel na místě napořád
local PATIENCE = 20 -- jak dlouho pak jde dál, i když u něj někdo stojí
local REST_SECONDS = 12
local TRADE_DISTANCE = 26
local SHAKE_EVERY = { 18, 40 } -- po kolika sekundách si natřese batoh
local LOST_CHANCE = 0.22 -- jak často mu při tom něco vypadne
local LOST_SECONDS = 180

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

local current = nil -- { Body, State } šneka, který právě chodí po mapě

local function isNear(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return current ~= nil and root ~= nil and (root.Position - current.Body.Position).Magnitude <= TRADE_DISTANCE
end

-- Nové zboží, když od minula uplynul čas. Každý hráč má nabídku podle svého levelu.
function TraderService.Restock(player, now)
	local data = PlayerData.Get(player)
	local window = TraderGoods.Window(now or os.time())
	if data and data.Shelby.Window ~= window then
		data.Shelby = { Window = window, Offers = TraderGoods.Roll(data.Level) }
		Economy.MarkDirty(player)
		return true
	end
	return false
end

-- index = kolikátá věc v nabídce.
function TraderService.Buy(player, index)
	local data = PlayerData.Get(player)
	if not data or not isNear(player) or TraderService.Restock(player) then
		return false
	end
	local offer = type(index) == "number" and data.Shelby.Offers[index]
	if not offer or Stock.OfferLeft(offer, os.time()) <= 0 then
		return false
	end
	if data.Coins < offer.Cost then
		Economy.Popup(player, "You need " .. (offer.Cost - data.Coins) .. " more coins", "warn")
		return false
	end
	if offer.Kind == "Gear" then
		if not EquipmentService.Give(player, table.clone(offer.Item)) then
			return false
		end
	elseif Economy.AddSupply(player, offer.Id, 1) == 0 then
		Economy.Popup(player, "You can't carry any more of that", "warn")
		return false
	end
	data.Coins -= offer.Cost
	Stock.TakeOffer(offer, os.time())
	Economy.MarkDirty(player)
	Remotes.Effect:FireAllClients("Bought", { By = player })
	return true
end

-- Hráč mu vrátil (nebo prodal) věc, která mu vypadla.
function TraderService.SettleLost(player, id, giveBack)
	if not isNear(player) then
		return false
	end
	local coins = Economy.SettleLost(player, id, giveBack)
	if coins == 0 then
		return false
	end
	current.State.Busy = Payout.Plan(coins).Duration
	Remotes.Effect:FireAllClients("Sold", { Trader = true, Coins = coins, By = player })
	return true
end

-- Občas si natřese batoh a někdy z něj něco vypadne. Vrátí, co a kam spadne, nebo nil.
function TraderService.RollLost(state, chance, pick, side)
	if chance >= LOST_CHANCE then
		return nil
	end
	local id = Items.LostOrder[math.clamp(math.ceil(pick * #Items.LostOrder), 1, #Items.LostOrder)]
	local turn = side < 0.5 and 1 or -1
	-- Vedle a kousek za ním, aby to hned nezašlápl.
	return id, state.X - state.FaceX * 3 + state.FaceZ * 5 * turn, state.Z - state.FaceZ * 3 - state.FaceX * 5 * turn
end

local function shakePack(body, state)
	body:SetAttribute("Shake", (body:GetAttribute("Shake") or 0) + 1)
	local id, x, z = TraderService.RollLost(state, math.random(), math.random(), math.random())
	if not id then
		return
	end
	task.delay(0.9, function()
		local ground = Vector3.new(x, TraderRoute.Height(x, z), z)
		Remotes.Effect:FireAllClients("FruitFall", { Item = id, From = body.Position + Vector3.new(0, 5, 0), To = ground, Duration = 0.7 })
		task.wait(0.7)
		ForageService.Drop(id, ground, LOST_SECONDS)
	end)
end

function TraderService.Sell(player, picks)
	if not isNear(player) then
		return 0
	end
	local coins = Economy.Sell(player, "Goods", nil, picks)
	if coins > 0 then
		current.State.Busy = Payout.Plan(coins).Duration
		Remotes.Effect:FireAllClients("Sold", { Trader = true, Coins = coins, By = player })
	end
	return coins
end

function TraderService.Run()
	if not Places.Has("Forest") then
		return -- Shelby chodí jen po lese
	end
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
	prompt.ActionText = "Trade"
	prompt.ObjectText = "Shelby"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player)
		if Economy.Refused(player, "Shelby") then
			return
		end
		TraderService.Restock(player)
		Remotes.Effect:FireClient(player, "OpenTrader")
	end)

	current = { Body = body, State = state }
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

	local nextCheck = 0
	local nextShake = os.clock() + SHAKE_EVERY[1]
	while true do
		task.wait(TICK)
		local near = nearestPlayer(state)
		TraderService.Step(state, points, TICK, near)
		place()
		SlimeService.Follow(state)
		-- Kdo u něj zrovna stojí, uvidí nové zboží hned.
		if os.clock() > nextCheck then
			nextCheck = os.clock() + 1
			for _, player in ipairs(Players:GetPlayers()) do
				if isNear(player) then
					TraderService.Restock(player)
				end
			end
		end
		-- Třepe se jen tam, kde to někdo uvidí.
		if os.clock() > nextShake and state.Busy == 0 and near and near.Distance < 90 then
			nextShake = os.clock() + SHAKE_EVERY[1] + math.random() * (SHAKE_EVERY[2] - SHAKE_EVERY[1])
			shakePack(body, state)
		end
	end
end

return TraderService
