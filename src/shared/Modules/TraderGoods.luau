-- Co prodává šnek Shelby. Once = jen jednou, Stack = dá se jich mít víc, Soon = ještě není v prodeji.
local TraderGoods = {}

TraderGoods.PackSpace = 15
TraderGoods.SlimeSeconds = 60
TraderGoods.SlimeBoost = 0.3 -- o kolik je hráč na slizu rychlejší
TraderGoods.MaxSlime = 20

TraderGoods.List = {
	{ Id = "TrailPack", Name = "Trail pack", Description = "+15 backpack space", Icon = "IconBigPack", Cost = 2500, Once = true },
	{ Id = "WillowRod", Name = "Willow rod", Description = "Catch your first fish in rivers and lakes", Icon = "IconRod", Cost = 1200, Once = true, Soon = true },
	{ Id = "Slime", Name = "Snail slime", Description = "My own recipe. Slide 30% faster for one minute", Icon = "IconSlime", Cost = 90, Stack = true },
}

function TraderGoods.Get(id)
	for _, item in ipairs(TraderGoods.List) do
		if item.Id == id then
			return item
		end
	end
	return nil
end

-- Dá se zboží koupit? Když ne, vrátí i důvod na tlačítko. data = data hráče nebo jejich přehled pro klienta.
function TraderGoods.Status(item, data)
	if item.Soon then
		return false, "Coming soon"
	elseif item.Once and data.Owned and data.Owned[item.Id] then
		return false, "Owned"
	elseif item.Stack and (data.Slime or 0) >= TraderGoods.MaxSlime then
		return false, "Full"
	end
	return true
end

return TraderGoods
