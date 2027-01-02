-- Digbyho farma: kde jsou pole, co na nich v daném čase roste a co krtek Digby zrovna dělá.
-- Všechno se počítá jen ze serverového času, takže každý hráč vidí totéž a nemusí se nic posílat.
local WorldMap = require(script.Parent:WaitForChild("WorldMap"))

local Farm = {}

Farm.Rows, Farm.Plants = 3, 8 -- řádky na poli a rostliny v řádku
Farm.Fields = {
	{ Id = "Corn", Model = "CropCorn", X = 69, Z = 234 },
	{ Id = "Carrot", Model = "CropCarrot", X = 75, Z = 249 },
	{ Id = "Pumpkin", Model = "CropPumpkin", X = 84, Z = 264 },
}
Farm.Goods = { "Carrot", "Corn", "Pumpkin" } -- v pořadí, jak leží na vozíku
Farm.Costs = { Carrot = 14, Corn = 18, Pumpkin = 30 }
Farm.Cart = { X = 100, Z = 181, Yaw = 200 }
Farm.Sign = { X = 75, Z = 174, Yaw = 165 }
Farm.Scarecrow = { X = 98, Z = 241 }
Farm.Fences = {
	{ 54, 226, 90 }, { 54, 238, 90 }, { 58, 249, 90 }, { 64, 261, 90 }, { 74, 270.5, 0 }, { 86, 270.5, 0 }, { 98, 268, 24 }, { 104, 258, 78 },
}

Farm.Cycle = 360 -- jedno pole od zasetí do sklizně
local PLANT, WATER, RIPE, HARVEST = 60, 90, 300, 330 -- sázení, zalévání, kdy je zralo, sklizeň
local COUNT = Farm.Rows * Farm.Plants
Farm.Count = COUNT
local GAP = 3.3
local CROSS = 3.5 -- za kolik vteřin přejde z pole na pole

-- Střed řádku.
function Farm.Row(field, row)
	return { X = field.X, Z = field.Z + (row - 2) * 4 }
end

-- Kde stojí rostlina číslo index (1 až Count). Řádky se procházejí tam a zpátky.
function Farm.Spot(field, index)
	local row = math.ceil(index / Farm.Plants)
	local place = (index - 1) % Farm.Plants + 1
	if row % 2 == 0 then
		place = Farm.Plants + 1 - place
	end
	local spot = Farm.Row(field, row)
	return spot.X + (place - (Farm.Plants + 1) / 2) * GAP, spot.Z
end

-- Čas pole v jeho kole. Pole jsou posunutá o třetinu, aby měl Digby pořád co dělat.
function Farm.Local(fieldIndex, now)
	return (now - (fieldIndex - 1) * Farm.Cycle / #Farm.Fields) % Farm.Cycle
end

-- Jak velká je rostlina: 0 = nic tam není. Druhá hodnota: je vidět plod?
function Farm.Grown(index, t)
	local planted = (index - 0.35) / COUNT * PLANT
	local picked = HARVEST + (index - 0.35) / COUNT * (Farm.Cycle - HARVEST)
	if t < planted or t > picked then
		return 0, false
	end
	local share = math.clamp((t - planted) / (RIPE - planted), 0, 1)
	return 0.16 + 0.84 * share ^ 0.8, share > 0.72
end

-- Co Digby dělá: { Act = "Plant" | "Water" | "Harvest", Field, Index, Part = jak daleko je u jedné rostliny (0 až 1) }.
function Farm.Work(now)
	for index, field in ipairs(Farm.Fields) do
		local t = Farm.Local(index, now)
		local act, from, to = nil, 0, 0
		if t < PLANT then
			act, from, to = "Plant", 0, PLANT
		elseif t < WATER then
			act, from, to = "Water", PLANT, WATER
		elseif t >= HARVEST then
			act, from, to = "Harvest", HARVEST, Farm.Cycle
		end
		if act then
			local step = (t - from) / (to - from) * COUNT
			local plant = math.min(COUNT, math.floor(step) + 1)
			return { Act = act, Field = field, Index = plant, Part = step - (plant - 1), Since = t - from }
		end
	end
	return nil
end

-- Kde Digby stojí a kam se dívá: jde podél řádku kousek vedle něj. Mezi poli přejde během prvních vteřin.
local function standing(work)
	local part = work.Act == "Plant" and math.clamp(work.Part / 0.3, 0, 1) or work.Part
	local x, z = Farm.Spot(work.Field, work.Index)
	local px, pz = x, z
	if work.Index > 1 then
		px, pz = Farm.Spot(work.Field, work.Index - 1)
	end
	return px + (x - px) * part, pz + (z - pz) * part + 2, work.Act == "Plant" and part >= 1
end
function Farm.Stand(now)
	local work = Farm.Work(now)
	local x, z, still = standing(work)
	local nx, nz = standing(Farm.Work(now + 0.4))
	-- Na jiné pole (nebo zpátky na začátek) přejde plynule, práce na něj zatím počká.
	if work.Since < CROSS then
		local lx, lz = standing(Farm.Work(now - work.Since - 0.01))
		local share = work.Since / CROSS
		share = share * share * (3 - 2 * share)
		if (lx - x) ^ 2 + (lz - z) ^ 2 > 0.3 then
			return lx + (x - lx) * share, lz + (z - lz) * share, math.atan2(x - lx, z - lz), work, true
		end
	end
	local far = (nx - x) ^ 2 + (nz - z) ^ 2
	local yaw = math.pi -- čelem k řádku
	if not still and far > 0.05 and far < 60 then
		yaw = math.atan2(nx - x, nz - z) * 0.55 + math.pi * (nx > x and 0.45 or -0.45)
	end
	return x, z, yaw, work, not still and far > 0.02
end

Farm.Near = WorldMap.Farm
return Farm
