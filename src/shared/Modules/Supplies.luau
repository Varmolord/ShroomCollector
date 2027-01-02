-- Zásoby od Shelbyho a z beden: lepidlo, provázky a hřebíky na výrobu, mapa k truhle. Sliz se počítá zvlášť (data.Slime).
local Supplies = {}

Supplies.Max = 99
Supplies.Order = { "Slime", "Rope", "Nails", "Gem", "Map", "Jar", "Pot", "Mat", "StarPowder" }
Supplies.List = {
	Slime = { Name = "Snail slime", Text = "Hold it and throw: whoever steps in it slows down. Also bait and glue", Cost = 90, Color = Color3.fromRGB(126, 217, 87) },
	Rope = { Name = "Snail-spun rope", Text = "For crafting at Bram's", Cost = 120, Color = Color3.fromRGB(214, 180, 120) },
	Nails = { Name = "Crooked nails", Text = "For crafting at Bram's", Cost = 60, Color = Color3.fromRGB(160, 172, 184) },
	Gem = { Name = "Moon gem", Text = "Rare. The best crafts need one", Cost = 2600, Color = Color3.fromRGB(170, 140, 255) },
	Jar = { Name = "Glass jar", Text = "For spilled honey and for the slime Shelby leaves behind. Nettie sells them", Cost = 40, Color = Color3.fromRGB(200, 232, 240) },
	Pot = { Name = "Cooking pot", Text = "Hang it over your campfire. Good for one meal", Cost = 180, Color = Color3.fromRGB(96, 92, 104) },
	Mat = { Name = "Sleeping bag", Text = "Sleep anywhere. All health and energy back in a few seconds, but you can't get up for 20 seconds and others can rob you", Cost = 900, Color = Color3.fromRGB(92, 128, 168) },
	StarPowder = { Name = "Star powder", Text = "Put it by a campfire. Everyone around gets 50% more XP", Cost = 0, Color = Color3.fromRGB(190, 160, 255) },
	Map = { Name = "Treasure map", Text = "Leads you to the nearest chest", Cost = 900, Color = Color3.fromRGB(240, 220, 170) },
}

-- Kolik jich hráč má. data = data hráče nebo přehled u klienta.
function Supplies.Count(data, id)
	if id == "Slime" then
		return data.Slime or 0
	end
	return data.Supplies and data.Supplies[id] or 0
end

return Supplies
