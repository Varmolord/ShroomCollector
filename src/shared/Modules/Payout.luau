-- Jak vypadá výplata: od jedné mince po hromadu s pytli, podle toho, za kolik hráč prodal.
-- Offset je ve studech od středu plochy, na kterou se vyplácí (čelem k +Z).
local Payout = {}

Payout.FirstDrop = 0.6
Payout.BagStep = 0.6
Payout.CoinStep = 0.07

local v = Vector3.new

-- Do kolika mincí daný stupeň platí a co se na pult postaví.
Payout.Tiers = {
	{ Below = 20, Coins = 1, Pouches = 0, Sacks = 0 },
	{ Below = 60, Coins = 3, Pouches = 0, Sacks = 0 },
	{ Below = 150, Coins = 6, Pouches = 0, Sacks = 0 },
	{ Below = 400, Coins = 11, Pouches = 0, Sacks = 0 },
	{ Below = 1200, Coins = 9, Pouches = 1, Sacks = 0 },
	{ Below = 4000, Coins = 13, Pouches = 2, Sacks = 0 },
	{ Below = 12000, Coins = 13, Pouches = 1, Sacks = 1 },
	{ Below = 50000, Coins = 16, Pouches = 2, Sacks = 2 },
	{ Below = math.huge, Coins = 20, Pouches = 2, Sacks = 3 },
}

local SACKS = { { -1.7 }, { -2.2, -0.4 }, { -2.3, -0.5, 1.3 } }
local POUCHES = { { -1.2 }, { -2, -0.6 } }
local POUCHES_BY_SACKS = { { -0.3 }, { -1.4, 0.2 } }
-- Hromádka: kolik mincí je v každé vrstvě a jak daleko od středu.
local LAYERS = { { 7, 0.85 }, { 5, 0.55 }, { 4, 0.4 }, { 3, 0.25 }, { 1, 0 } }

function Payout.Tier(coins)
	for _, tier in ipairs(Payout.Tiers) do
		if coins < tier.Below then
			return tier
		end
	end
	return Payout.Tiers[#Payout.Tiers]
end

function Payout.Plan(coins)
	local tier = Payout.Tier(coins)
	local items, bags = {}, tier.Sacks + tier.Pouches
	local function bag(kind, x, z, scale)
		table.insert(items, { Kind = kind, Offset = v(x, 0, z), Yaw = x * -0.12, Tilt = 0, Scale = scale, Start = Payout.FirstDrop + #items * Payout.BagStep })
	end
	for index = 1, tier.Sacks do
		bag("CoinSack", SACKS[tier.Sacks][index], -0.5, 0.56)
	end
	for index = 1, tier.Pouches do
		local x = (tier.Sacks > 0 and POUCHES_BY_SACKS or POUCHES)[tier.Pouches][index]
		bag("CoinPouch", x, tier.Sacks > 0 and 0.85 or 0, 0.6)
	end

	local from = Payout.FirstDrop + bags * Payout.BagStep
	local center = bags > 0 and v(1.7, 0, 0.35) or v(0, 0, 0)
	local layer, slot = 1, 0
	for index = 1, tier.Coins do
		local count, radius = LAYERS[layer][1], LAYERS[layer][2]
		local offset
		if tier.Coins <= 3 then
			offset = v((index - (tier.Coins + 1) / 2) * 1.1, 0.08, (index % 2) * 0.2)
		else
			-- První mince vrstvy leží uprostřed jen dole, zbytek je do kruhu.
			local middle = layer == 1 and slot == 0
			local angle = slot * math.pi * 2 / (layer == 1 and count - 1 or count) + layer * 0.9
			local reach = middle and 0 or radius
			offset = center + v(math.cos(angle) * reach, 0.08 + (layer - 1) * 0.17, math.sin(angle) * reach)
		end
		table.insert(items, {
			Kind = "Coin",
			Offset = offset,
			Yaw = index * 2.4,
			Tilt = tier.Coins > 3 and math.sin(index * 1.7) * 0.16 or 0,
			Scale = 0.5,
			Start = from + (index - 1) * Payout.CoinStep,
		})
		slot += 1
		if slot >= count then
			layer, slot = math.min(layer + 1, #LAYERS), 0
		end
	end

	-- Chvíli zůstane všechno ležet, aby si hráč výplatu prohlédl, a pak to odletí k němu.
	local leave = from + tier.Coins * Payout.CoinStep + 0.9
	local last = leave
	for index, item in ipairs(items) do
		item.Leave = leave + (item.Kind == "Coin" and bags * 0.14 or 0) + (item.Kind == "Coin" and index * 0.03 or index * 0.14)
		last = math.max(last, item.Leave)
	end
	return { Items = items, Bags = bags, CoinsFrom = from, Duration = last + 0.4 }
end

return Payout
