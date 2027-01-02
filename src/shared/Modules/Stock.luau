-- Sklady obchodníků: kolik kusů od každé věci mají a za jak dlouho doplní, když se vyprodá.
-- Každý hráč má svůj sklad, takže mu zboží nikdo nevykoupí před nosem.
local Fishing = require(script.Parent:WaitForChild("Fishing"))

local Stock = {}

-- Max = kolik nákupů vydrží, Refill = za kolik sekund se vyprodaná věc vrátí v plném počtu.
-- Základní věci na výrobu se vrací rychle, hotová výbava pomalu.
Stock.Goods = {
	Jar = { Max = 6, Refill = 90 },
	Pot = { Max = 3, Refill = 180 },
	Mat = { Max = 1, Refill = 900 },
}
for _, pack in ipairs({ "Satchel", "TrailPack", "LeafPack", "CanvasPack", "CapPack", "GrandPack" }) do
	Stock.Goods[pack] = { Max = 1, Refill = 600 } -- batohy od Nettie
end
for _, id in ipairs({ "Blanket", "Saddle", "Bridle", "Stirrups" }) do
	Stock.Goods[id] = { Max = 1, Refill = 600 } -- výstroj pro koně
end
for index, rod in ipairs(Fishing.Rods) do
	Stock.Goods[rod.Id] = { Max = index <= 2 and 2 or 1, Refill = 300 + index * 300 }
end
-- Shelby má množství přímo v nabídce. Zásoby mu dojdou jen na chvíli, výbava a vzácnosti až do nového zboží.
Stock.Trader = { Slime = 120, Rope = 120, Nails = 120, Pot = 180, Mat = 300 }

-- Kolik kusů id má obchodník pro hráče právě teď a kdy doplní (nil, když má co prodávat).
function Stock.Left(data, id, now)
	local rule, entry = Stock.Goods[id], data.Stock and data.Stock[id]
	if not rule then
		return 0
	elseif not entry or entry.Back and now >= entry.Back then
		return rule.Max
	end
	return math.clamp(entry.Left, 0, rule.Max), entry.Back
end

-- Jeden prodaný kus. S posledním se rozběhne časovač.
function Stock.Take(data, id, now)
	local left = Stock.Left(data, id, now) - 1
	data.Stock = data.Stock or {}
	data.Stock[id] = { Left = left, Back = left <= 0 and now + Stock.Goods[id].Refill or nil }
end

-- To samé pro jednu nabídku u Shelbyho.
function Stock.OfferLeft(offer, now)
	if offer.Back and now >= offer.Back then
		return offer.Full, nil
	end
	return offer.Left, offer.Back
end

function Stock.TakeOffer(offer, now)
	offer.Full = offer.Full or offer.Left
	offer.Left = Stock.OfferLeft(offer, now) - 1
	local refill = offer.Kind == "Supply" and Stock.Trader[offer.Id]
	offer.Back = offer.Left <= 0 and refill and now + refill or nil
end

-- Zbývající čas jako 7:05.
function Stock.Clock(seconds)
	local left = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", left // 60, left % 60)
end

return Stock
