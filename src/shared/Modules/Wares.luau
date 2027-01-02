-- Co si obchodníci sami vyrobí a odloží kolem sebe: na trám, o barel, na parapet, na sušák. Hráč to koupí rovnou odtamtud, bez okna.
-- Zboží: { Item = kus výbavy } nebo { Id = věc do batohu }, k tomu Cost.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(script.Parent:WaitForChild("Equipment"))
local Fishing = require(script.Parent:WaitForChild("Fishing"))
local FruitModels = require(script.Parent:WaitForChild("FruitModels"))
local Items = require(script.Parent:WaitForChild("Items"))
local MealModels = require(script.Parent:WaitForChild("MealModels"))
local WeaponModels = require(script.Parent:WaitForChild("WeaponModels"))

local Wares = {}

Wares.Extra = 1.2 -- hotový kus stojí o něco víc než vyrobený doma

-- Every = za kolik sekund začne další kus, Done = kdy v tom kole leží na svém místě, First = kolik jich je na začátku.
-- Kinds a Ids = z čeho se losuje, Size = velikost vystavené věci.
-- Slots = místa na tom, co u domu už stojí, v prostoru domu: At = kde věc je, Way = jak tam je (Hang visí, Stand stojí, Lean se opírá),
-- From = odkud ji tam obchodník dá, Via = kudy k tomu místu jde.
Wares.Shops = {
	-- Háky na trámu v zadní stěně přístřešku, barel s vodou a hranice dřeva.
	Bram = { Name = "Bram", Every = 56, Done = 40, First = 3, Kinds = { Weapon = 6, Shield = 3, Gloves = 2, Pickaxe = 2, Axe = 2 }, Ids = { Horseshoe = 4 }, Size = 3.1, Slots = {} },
	-- Stůl pod pavlačí.
	Nettie = { Name = "Nettie", Every = 76, Done = 59.9, First = 2, Kinds = { Gloves = 3, Boots = 4, Pack = 4 }, Ids = {}, Size = 1.9, Slots = {} },
	-- Parapet arkýře.
	Mabel = { Name = "Mabel", Every = 84, Done = 65.9, First = 2, Kinds = { Charm = 2 }, Ids = { BerryTea = 3, NettleTonic = 3, CandyPotion = 2, FineBerryTea = 1 }, Size = 1.35, Slots = {} },
	-- Sušák na ryby.
	Finn = { Name = "Finn", Every = 78, Done = 60.9, First = 4, Kinds = {}, Ids = { FishMinnow = 4, FishTrout = 4, FishCapcarp = 2, FishPerch = 2, FishChar = 1 }, Size = 2.2, Slots = {} },
}
do
	local v = Vector3.new
	local function add(id, at, way, from, via)
		table.insert(Wares.Shops[id].Slots, { At = at, Way = way, From = from, Via = via or {} })
	end
	for index = 0, 2 do
		add("Bram", CFrame.new(19.9 + index * 1.75, 7.9, -4.75), "Hang", v(19.9 + index * 1.75, 0, -1.7), { v(19.9, 0, 0) })
	end
	add("Bram", CFrame.new(22.4, 0.3, 4.3) * CFrame.Angles(math.rad(-16), 0, 0), "Lean", v(20.3, 0, 1.6))
	add("Bram", CFrame.new(12.9, 3.1, 4.6) * CFrame.Angles(0, math.rad(90), 0), "Stand", v(15.6, 0, 4))
	for index = 0, 2 do
		add("Nettie", CFrame.new(3.4 + index * 2, 3.1, 14), "Stand", v(3.4 + index * 2, 0, 17), { v(-4, 0, 15.8), v(1, 0, 17) })
	end
	for index, angle in ipairs({ -0.8, -0.25, 0.3, 0.85 }) do
		local function around(reach, height, turn)
			return v(5.6 + math.sin(turn) * reach, height, 8.6 + math.cos(turn) * reach)
		end
		local via = {}
		for step = 1, index - 1 do
			via[step] = around(7.6, 0, ({ -0.8, -0.25, 0.3 })[step])
		end
		add("Mabel", CFrame.new(around(4.3, 3.66, angle)) * CFrame.Angles(0, angle, 0), "Stand", around(7.3, 0, angle), via)
	end
	for index = 0, 5 do
		add("Finn", CFrame.new(-9.6 + index * 1.05, 6.1, 9.5), "Hang", v(math.max(-9.2, -9.6 + index * 1.05), 1.18, 11.1), { v(0, 1.18, 24.4), v(0, 1.18, 13), v(-2.4, 1.18, 10.9) })
	end
end

local function pick(list, random)
	local total, names = 0, {}
	for name, weight in pairs(list) do
		total += weight
		table.insert(names, name)
	end
	table.sort(names)
	local roll = random() * total
	for _, name in ipairs(names) do
		roll -= list[name]
		if roll <= 0 then
			return name
		end
	end
	return names[#names]
end

-- Co obchodník vyrobí příště pro hráče kolem daného levelu.
function Wares.Roll(shopId, level, random)
	random = random or math.random
	local shop = Wares.Shops[shopId]
	local all = {}
	for name, weight in pairs(shop.Kinds) do
		all["Kind" .. name] = weight
	end
	for name, weight in pairs(shop.Ids) do
		all["Id" .. name] = weight
	end
	local choice = pick(all, random)
	local id = choice:match("^Id(.+)")
	if id then
		local item = Items.Get(id)
		return { Id = id, Cost = math.max(10, math.floor(item.MaxValue * 1.5 / 10 + 0.5) * 10) }
	end
	local kind, bases = choice:match("^Kind(.+)"), {}
	for base, info in pairs(Equipment.Bases) do
		if info.Kind == kind and info.Level <= level + 2 then
			bases[base] = info.Level + 4 -- lepší kusy častěji
		end
	end
	local base = next(bases) and pick(bases, random)
	if not base then
		return Wares.Roll(shopId, level + 5, random)
	end
	local item = Equipment.Roll({ Base = base, Level = math.max(level, Equipment.Bases[base].Level), Luck = 1 }, random)
	return { Item = item, Cost = math.floor(Equipment.Worth(item) * Wares.Extra / 10 + 0.5) * 10 }
end

-- Jak velká vystavená věc je (podkova je malá).
function Wares.SizeOf(shopId, look)
	return look == "Horseshoe" and 1.3 or Wares.Shops[shopId].Size
end

-- Jak se věc na místo natočí: meče a dýky visí čepelí dolů, ryby hlavou dolů.
local function turned(look)
	local base = Equipment.Bases[look]
	if Fishing.Fish[look] then
		return CFrame.Angles(0, 0, -math.pi / 2)
	elseif base and (base.Type == "Sword" or base.Type == "Daggers") then
		return CFrame.Angles(0, 0, math.pi)
	end
	return CFrame.new()
end

-- Střed vystavené věci v prostoru domu. extent = rozměry připraveného modelu (viz Place).
function Wares.Spot(shopId, slot, look, extent)
	local place = Wares.Shops[shopId].Slots[slot]
	local turn = place.Way == "Stand" and CFrame.new() or turned(look)
	local height = Fishing.Fish[look] and extent.X or extent.Y
	return place.At * CFrame.new(0, place.Way == "Hang" and -height / 2 or height / 2, 0) * turn
end

-- Totéž z pohledu obchodníka: kam věc přijde a kudy k tomu dojde. house a home = kde stojí dům a kde obchodník.
function Wares.Seat(shopId, slot, look, extent, house, home)
	local place = Wares.Shops[shopId].Slots[slot]
	local function near(point)
		local spot = home:PointToObjectSpace(house * point)
		return Vector3.new(spot.X, 0, spot.Z)
	end
	local path = { Vector3.zero }
	for _, point in ipairs(place.Via) do
		table.insert(path, near(point))
	end
	table.insert(path, near(place.From))
	local look2 = near(place.At.Position) - path[#path]
	return { At = home:ToObjectSpace(house * Wares.Spot(shopId, slot, look, extent)), Path = path, Facing = math.atan2(look2.X, look2.Z) }
end

-- Z čeho se dělá model: základ výbavy, nebo věc.
function Wares.Look(good)
	return good.Item and good.Item.Base or good.Id
end

function Wares.Name(look)
	local base = Equipment.Bases[look]
	return base and base.Name or Items.Get(look).Name:lower()
end

-- Samotný model podle jména (viz Look).
function Wares.Build(look)
	local base = Equipment.Bases[look]
	if not base then
		if FruitModels.Has(look) then
			return FruitModels.Create(look, 1)
		elseif Items.Get(look).Meal then
			return MealModels.Build(look)
		end
		local icons, fish = ReplicatedStorage:FindFirstChild("Icons"), Fishing.Fish[look]
		local source = icons and icons:FindFirstChild(fish and fish.Model or look)
		return source and source:Clone() or nil
	elseif WeaponModels.Has(base.Icon) then
		return WeaponModels.Build(base.Icon)
	end
	local icons = ReplicatedStorage:FindFirstChild("Icons")
	local source = icons and icons:FindFirstChild(base.Icon)
	local model = source and source:Clone()
	local largest = nil
	for _, item in ipairs(model and model:GetDescendants() or {}) do
		if item:IsA("BasePart") and (not largest or item.Size.X * item.Size.Y * item.Size.Z > largest.Size.X * largest.Size.Y * largest.Size.Z) then
			largest = item
		end
	end
	if largest and base.Tint then
		largest.Color = base.Tint
	end
	return model
end

-- Postaví model středem na místo at a zvětší ho tak, aby měl největší rozměr size.
function Wares.Place(model, at, size)
	local low, high, parts = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge), {}
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			local frame, half = item.CFrame, item.Size / 2
			local x, y, z = frame.XVector * half.X, frame.YVector * half.Y, frame.ZVector * half.Z
			local reach = Vector3.new(math.abs(x.X) + math.abs(y.X) + math.abs(z.X), math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y), math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z))
			low, high = low:Min(frame.Position - reach), high:Max(frame.Position + reach)
			table.insert(parts, item)
		end
	end
	local middle, extent = (low + high) / 2, high - low
	local unit = size / math.max(extent.X, extent.Y, extent.Z, 0.01)
	for _, item in ipairs(parts) do
		item.CFrame = at * (CFrame.new((item.CFrame.Position - middle) * unit) * item.CFrame.Rotation)
		item.Size *= unit
		item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
	end
	return extent * unit
end

return Wares
