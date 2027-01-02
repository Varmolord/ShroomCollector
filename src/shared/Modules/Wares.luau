-- Co si obchodníci sami vyrobí a vystaví vedle sebe na stojan. Hráč to koupí rovnou ze stojanu, bez okna.
-- Zboží: { Item = kus výbavy } nebo { Id = věc do batohu }, k tomu Cost.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(script.Parent:WaitForChild("Equipment"))
local FruitModels = require(script.Parent:WaitForChild("FruitModels"))
local Items = require(script.Parent:WaitForChild("Items"))
local WeaponModels = require(script.Parent:WaitForChild("WeaponModels"))

local Wares = {}

Wares.Extra = 1.2 -- hotový kus stojí o něco víc než vyrobený doma

-- Every = za kolik sekund začne další kus, Done = kdy v tom kole leží na stojanu, Kinds a Ids = z čeho se losuje.
-- Slots = místa na stojanu vůči jeho středu, Size = velikost věci na něm.
Wares.Shops = {
	Bram = { Name = "Bram", Every = 60, Done = 42, First = 3, Kinds = { Weapon = 6, Shield = 3, Gloves = 2, Pickaxe = 2, Axe = 2 }, Ids = { Horseshoe = 4 }, Size = 3.1, Slots = {} },
	Nettie = { Name = "Nettie", Every = 72, Done = 59.3, First = 2, Kinds = { Gloves = 3, Boots = 4, Pack = 4 }, Ids = {}, Size = 1.9, Slots = {} },
	Mabel = { Name = "Mabel", Every = 80, Done = 65.3, First = 3, Kinds = { Charm = 2 }, Ids = { BerryTea = 3, NettleTonic = 3, CandyPotion = 2, FineBerryTea = 1 }, Size = 1.5, Slots = {} },
}
for index = 1, 5 do
	Wares.Shops.Bram.Slots[index] = CFrame.new((index - 3) * 1.75, 3.5, 0.5)
end
for index = 1, 4 do
	Wares.Shops.Nettie.Slots[index] = CFrame.new((index - 2.5) * 2.1, 4, 0)
	Wares.Shops.Mabel.Slots[index] = CFrame.new((index - 2.5) * 1.8, 3.8, 0)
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

-- Jak velká věc na stojanu je (podkova je malá).
function Wares.SizeOf(shopId, look)
	return look == "Horseshoe" and 1.5 or Wares.Shops[shopId].Size
end

-- Kde přesně věc na stojanu je: u kováře visí, na stole stojí. height = jak je vysoká.
function Wares.Spot(shopId, slot, height)
	local at = Wares.Shops[shopId].Slots[slot]
	return shopId == "Bram" and at or CFrame.new(at.X, 3.03 + height / 2, at.Z)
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
		end
		local icons = ReplicatedStorage:FindFirstChild("Icons")
		local source = icons and (icons:FindFirstChild(look) or icons:FindFirstChild("MushCauldron"))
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
