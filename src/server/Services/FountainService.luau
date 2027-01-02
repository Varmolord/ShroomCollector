-- Kašna přání: hráč do ní hodí mince a na pár minut má víc štěstí. Mince zůstanou ležet na dně, nikdo je už nesebere.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Fountain = require(Modules:WaitForChild("Fountain"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AuraService = require(script.Parent:WaitForChild("AuraService"))
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local FountainService = {}

local PAUSE = 3.5 -- než jde hodit znovu

local thrownAt = setmetatable({}, { __mode = "k" })
local coins = {} -- mince na dně od nejstarší
local folder = nil

-- Kašna, u které hráč stojí, a jeho tělo.
local function nearest(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	for _, model in ipairs(root and CollectionService:GetTagged("Fountain") or {}) do
		local origin = model:GetAttribute("Origin")
		if (root.Position - origin.Position).Magnitude <= Fountain.Near + 4 then
			return origin, root, model
		end
	end
	return nil
end

-- Přidá mince na dno. Hodně starých ustoupí novým, ať jich tam nejsou tisíce.
function FountainService.Fill(origin, scale, count, random)
	for _ = 1, count do
		local spot = Fountain.Spot(random or math.random)
		local coin = Instance.new("Part")
		coin.Name = "FountainCoin"
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.09, 0.62, 0.62) * scale
		coin.CFrame = origin * (CFrame.new(spot.Position * scale) * spot.Rotation) * CFrame.Angles(0, 0, math.pi / 2)
		coin.Color, coin.Material = Color3.fromRGB(255, 198, 46):Lerp(Color3.fromRGB(214, 142, 30), (random or math.random)() * 0.6), Enum.Material.SmoothPlastic
		coin.Anchored, coin.CanCollide, coin.CanTouch, coin.CanQuery, coin.CastShadow = true, false, false, false, false
		coin.Parent = folder
		table.insert(coins, coin)
	end
	while #coins > Fountain.Shown do
		table.remove(coins, 1):Destroy()
	end
end

function FountainService.Count()
	return #coins
end

-- amount = kolik mincí hráč zadal.
function FountainService.Wish(player, amount)
	local data, count = PlayerData.Get(player), Fountain.Clean(amount)
	local origin, root, model = nearest(player)
	if not data or not count or not origin or os.clock() - (thrownAt[player] or -math.huge) < PAUSE then
		return false
	end
	if data.Coins < count then
		Economy.Popup(player, "You need " .. (count - data.Coins) .. " more coins", "warn")
		return false
	end
	thrownAt[player] = os.clock()
	data.Coins -= count
	Economy.MarkDirty(player)
	local percent, seconds = Fountain.Luck(count, data.Level)
	local scale = model:GetAttribute("Scale") or 1
	local way = Vector3.new(root.Position.X - origin.Position.X, 0, root.Position.Z - origin.Position.Z)
	way = way.Magnitude > 0.1 and way.Unit or Vector3.new(0, 0, 1)
	-- Dopadne do nádrže na hráčovu stranu.
	local to = origin.Position + way * 5.6 * scale + Vector3.new(0, 2.65 * scale, 0)
	Remotes.Effect:FireAllClients("Wish", { By = player, Coins = count, Percent = percent, Seconds = seconds, To = to, Pieces = math.min(5, Fountain.Pieces(count)) })
	task.delay(Fountain.Throw + Fountain.Fly, function()
		FountainService.Fill(origin, scale, Fountain.Pieces(count))
		if player.Parent then
			AuraService.Give(player, "Wish" .. percent, seconds)
		end
	end)
	return true, percent, seconds
end

function FountainService.Start()
	folder = Instance.new("Folder")
	folder.Name = "FountainCoins"
	folder.Parent = workspace
	for _, prompt in ipairs(CollectionService:GetTagged("FountainPrompt")) do
		prompt.Triggered:Connect(function(player)
			Remotes.Effect:FireClient(player, "OpenFountain")
		end)
	end
end

return FountainService
