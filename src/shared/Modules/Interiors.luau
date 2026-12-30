-- Vnitřky domů. Místnosti stojí vysoko nad vesnicí (nikdo je zvenku nevidí) a hráč se do nich přenese dveřmi.
-- Items = { nábytek, x, z, natočení ve stupních, velikost }. Střed místnosti je 0, 0, zadní stěna je na -Z a dveře na +Z.
local Interiors = {}

local rgb = Color3.fromRGB
Interiors.BaseHeight = 1200
Interiors.Step = 70

-- Door = kde jsou na domě dveře, vztaženo k jeho středu (dům je čelem k +Z).
Interiors.Rooms = {
	HouseA = { Name = "Cosy house", Door = 6, Width = 32, Depth = 26, Height = 15, Wall = rgb(241, 228, 200), Floor = rgb(150, 104, 66), Items = {
		{ "Fireplace", 0, -10.6 }, { "Rug", 0, -1 }, { "Table", 8, 1 }, { "Stool", 4.6, 1.6 }, { "Stool", 11.4, 0.4 }, { "Bed", -12.5, -7.6 }, { "Shelf", 9.5, -11.6 }, { "Plant", 14, 10.6 }, { "Dresser", -14.4, 4, 90 }, { "Barrel", -14, 10.6 },
	} },
	HouseB = { Name = "Bookworm's house", Door = 5.5, Width = 30, Depth = 26, Height = 16, Wall = rgb(214, 224, 226), Floor = rgb(122, 86, 60), Items = {
		{ "Shelf", -9, -11.6 }, { "Shelf", -3.6, -11.6 }, { "Shelf", 1.8, -11.6 }, { "Shelf", 7.2, -11.6 }, { "Rug", 0, -1 }, { "Table", 0, -1 }, { "Stool", 0, 3 }, { "Stool", -3.6, -1 }, { "Bed", 12, -2, 0 }, { "Plant", -13, 10.4 }, { "Fireplace", -13, 0, 90, 0.85 },
	} },
	HouseC = { Name = "Family house", Door = 6, Width = 38, Depth = 28, Height = 16, Wall = rgb(238, 212, 170), Floor = rgb(142, 96, 60), Items = {
		{ "LongTable", 5, -2 }, { "Fireplace", 0, -11.6 }, { "Bed", -16, -8.6 }, { "Bed", -10, -8.6 }, { "Bed", 16, -8.6, 0, 0.8 }, { "Shelf", 9, -12.6 }, { "Dresser", -17.4, 3, 90 }, { "Plant", 17, 11.4 }, { "Barrel", -17, 11 }, { "Barrel", -14.2, 11.6, 0, 0.8 }, { "Rug", -9, 3 },
	} },
	HouseD = { Name = "Gardener's house", Door = 5.5, Width = 30, Depth = 26, Height = 15, Wall = rgb(222, 234, 204), Floor = rgb(150, 112, 74), Items = {
		{ "Plant", -13, -11 }, { "Plant", -9.6, -11.4, 40, 1.25 }, { "Plant", 13, -11, 80, 1.2 }, { "Plant", -13, 10.4, 20 }, { "Plant", 13, 10.4, 60 }, { "Bed", 10, -7.4 }, { "Fireplace", -2, -10.6 }, { "Table", -7, 2 }, { "Stool", -10.4, 2.6 }, { "Rug", 3, 1 }, { "Dresser", 13.4, 3, -90 },
	} },
	CapRed = { Name = "Toadstool cottage", Door = 6.3, Round = 15, Width = 30, Depth = 30, Height = 15, Wall = rgb(246, 232, 208), Floor = rgb(160, 110, 74), Items = {
		{ "Fireplace", 0, -12.2 }, { "Rug", 0, 0 }, { "Bed", -9.4, -5.6, 40 }, { "Table", 7.4, -2 }, { "Stool", 4.4, -0.4 }, { "Stool", 10, 0.6 }, { "Plant", 10.6, 6.6 }, { "Dresser", -11.8, 4.4, 110 },
	} },
	CapGold = { Name = "Golden cap cottage", Door = 5.6, Round = 14, Width = 28, Depth = 28, Height = 14, Wall = rgb(248, 226, 176), Floor = rgb(140, 92, 56), Items = {
		{ "Fireplace", 0, -11.2, 0, 0.9 }, { "Rug", 0, 0 }, { "Table", 0, 0 }, { "Stool", -3.6, 0.4 }, { "Stool", 3.6, 0.4 }, { "Bed", 8.4, -5.4, -40 }, { "Shelf", -10, -5, 65, 0.9 }, { "Plant", -9.6, 6.4 },
	} },
	CapBlue = { Name = "Blue cap cottage", Door = 5.1, Round = 14, Width = 28, Depth = 28, Height = 14, Wall = rgb(214, 224, 244), Floor = rgb(126, 92, 72), Items = {
		{ "Bed", 0, -8 }, { "Shelf", -8.8, -7, 50, 0.9 }, { "Fireplace", 9.8, -5.4, -60, 0.9 }, { "Rug", 0, 1 }, { "Table", -7, 3 }, { "Stool", -4, 4.6 }, { "Plant", 9.4, 6.8 },
	} },
	Inn = { Name = "The Sleepy Snail Inn", Door = 7.1, Width = 44, Depth = 32, Height = 17, Wall = rgb(236, 210, 164), Floor = rgb(124, 80, 50), Items = {
		{ "Counter", -10, -9 }, { "Potions", -10, -14.8 }, { "Barrel", -18, -13.4 }, { "Barrel", -20.4, -10.4 }, { "Barrel", -2.6, -14 }, { "LongTable", 10, -6 }, { "LongTable", 10, 5 }, { "Fireplace", 10, -13.6 }, { "Table", -13, 4 }, { "Stool", -16.4, 4.6 }, { "Stool", -9.6, 4.4 }, { "Plant", 20.4, 13 }, { "Plant", -20.4, 13 }, { "Rug", -2, 6 },
	} },
	Tannery = { Name = "Nettie's workshop", Door = 6.3, Round = 15, Width = 30, Depth = 30, Height = 15, Wall = rgb(228, 200, 162), Floor = rgb(118, 78, 50), Items = {
		{ "Workbench", 0, -9.6 }, { "Hides", -9.6, -6.6, 45 }, { "Hides", 9.6, -6.6, -45 }, { "Barrel", 12, 1.6 }, { "Barrel", 11.4, 4.6, 0, 0.8 }, { "Shelf", -12.6, 2.6, 95, 0.9 }, { "Rug", 0, 1 }, { "Stool", 0, -5.4 },
	} },
	Smithy = { Name = "Bram's smithy", Door = 5.6, Width = 34, Depth = 28, Height = 17, Wall = rgb(150, 142, 138), Floor = rgb(108, 102, 98), Stone = true, Items = {
		{ "Hearth", -9, -10.6 }, { "Anvil", -4, -1 }, { "Rack", 6, -13.4 }, { "Counter", 9, -4, 0, 0.85 }, { "Barrel", -15, -2 }, { "Barrel", -15, 1.4 }, { "Workbench", 14, 5, -90 }, { "Rack", -16.4, 7, 90, 0.8 },
	}, Keeper = { Id = "Bram", X = -5.6, Z = -5.1 } },
	Store = { Name = "Mabel's lucky charms", Door = 6.6, Width = 34, Depth = 28, Height = 16, Wall = rgb(226, 208, 240), Floor = rgb(130, 88, 70), Items = {
		{ "Potions", -9, -13 }, { "Potions", 0, -13 }, { "Potions", 9, -13 }, { "Counter", 0, -5 }, { "Rug", 0, 5 }, { "Shelf", -15.6, 1, 90 }, { "Shelf", 15.6, 1, -90 }, { "Plant", 14.6, 11.4 }, { "Plant", -14.6, 11.4 },
	}, Keeper = { Id = "Mabel", X = 0, Z = -8.6 } },
	Fishery = { Name = "Finn's fishery", Door = 5.1, Width = 30, Depth = 26, Height = 15, Wall = rgb(207, 220, 214), Floor = rgb(140, 108, 78), Items = {
		{ "Counter", 0, -5 }, { "Barrel", -12.6, -10 }, { "Barrel", -9.8, -10.6, 0, 0.8 }, { "Barrel", 12.6, -10 }, { "Shelf", 6, -11.6 }, { "Fireplace", -13, 0, 90, 0.85 }, { "Rug", 0, 3 }, { "Table", 9, 3 }, { "Stool", 5.6, 3.6 }, { "Stool", 12.4, 2.4 }, { "Workbench", -3, -11 },
	} },
	-- Shelbyho domeček v lese. Odemyká ho Starý klíč, Loot = co se tam dá vzít: { věc, x, z }.
	Cottage = { Name = "A very small, very slow house", Key = "LostKey", Door = 6.7, Width = 28, Depth = 26, Height = 13, Wall = rgb(244, 226, 190), Floor = rgb(122, 84, 58), Items = {
		{ "Bed", 0, -8 }, { "Rug", 0, 0 }, { "Fireplace", -9, -3.4, 68, 0.8 }, { "Shelf", 8.6, -5.4, -56, 0.8 }, { "Table", -5.6, 4.4, 0, 0.8 }, { "Stool", -8.4, 5.4 }, { "Plant", 6.6, 8 }, { "Barrel", 9.8, 3.4, 0, 0.8 },
	}, Loot = { { "StolenTeapot", -5.6, 4.4 }, { "StolenPortrait", 5.2, -9 }, { "StolenVase", 8.4, 0.2 }, { "StolenSnail", 0, 3.2 }, { "StolenRecipe", -5.2, -8.6 } } },
}

Interiors.Order = { "HouseA", "HouseB", "HouseC", "HouseD", "CapRed", "CapGold", "CapBlue", "Inn", "Tannery", "Smithy", "Store", "Fishery", "Cottage" }
Interiors.Flat = { Rug = true, Lamp = true, Window = true, Door = true, Stool = true } -- přes tohle se dá projít

-- Střed podlahy místnosti ve světě.
function Interiors.Origin(id)
	return Vector3.new(0, Interiors.BaseHeight + (table.find(Interiors.Order, id) - 1) * Interiors.Step, 0)
end

-- Kam se hráč postaví, když vejde: kousek za dveře, čelem dovnitř.
function Interiors.Inside(id)
	local room = Interiors.Rooms[id]
	return CFrame.new(Interiors.Origin(id) + Vector3.new(0, 3.2, (room.Round or room.Depth / 2) - 5))
end

-- Je bod uvnitř některé místnosti?
function Interiors.Contains(position)
	return position.Y > Interiors.BaseHeight - 30
end

return Interiors
