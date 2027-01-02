-- Vnitřky domů. Místnosti stojí vysoko nad vesnicí (nikdo je zvenku nevidí) a hráč se do nich přenese dveřmi.
-- Items = { nábytek, x, z, natočení ve stupních, velikost }. Střed místnosti je 0, 0, zadní stěna je na -Z a dveře na +Z.
local HouseData = require(script.Parent:WaitForChild("HouseData"))

local Interiors = {}

local rgb = Color3.fromRGB
Interiors.BaseHeight = 1200
Interiors.Step = 70

-- Loft = patro nad zadní částí místnosti: { Y = výška podlahy, Edge = kde končí (Z) }. Vede na něj schodiště podél levé zdi.
-- Šestá hodnota u nábytku je výška, ve které stojí (podlaha patra).
Interiors.Rooms = {
	HomeCottage = { Name = "Cosy cottage", Width = 32, Depth = 30, Height = 19, Wall = rgb(241, 228, 200), Floor = rgb(150, 104, 66), Loft = { Y = 9.5, Edge = -3 }, Items = {
		{ "Fireplace", 2, -12.6, 0, 0.55 }, { "Rug", 3, 3 }, { "Table", 9, 3 }, { "Stool", 5.6, 3.6 }, { "Stool", 12.4, 2.4 }, { "Shelf", 10.5, -13.6 }, { "Dresser", -7, -13.3 }, { "Barrel", 14, 12 }, { "Bed", 11, -9, 0, 1, 9.5 }, { "Trunk", 3, -12.6, 0, 1, 9.5 }, { "Plant", -5, -12.6, 0, 1, 9.5 },
	} },
	Townhouse = { Name = "Bookworm's house", Width = 30, Depth = 30, Height = 20, Wall = rgb(214, 224, 226), Floor = rgb(122, 86, 60), Loft = { Y = 9.5, Edge = -2 }, Items = {
		{ "Shelf", -3.6, -13.6 }, { "Shelf", 2, -13.6 }, { "Shelf", 7.6, -13.6 }, { "Rug", 2, 3 }, { "Table", 3, 3 }, { "Stool", 3, 7 }, { "Stool", -0.8, 3 }, { "Dresser", 13.3, 2, -90 }, { "Plant", 12.6, 12 }, { "Bed", 10, -9.4, 0, 1, 9.5 }, { "Wardrobe", 2, -13, 0, 1, 9.5 }, { "Shelf", -5, -13.6, 0, 1, 9.5 },
	} },
	Farmhouse = { Name = "Farmer's house", Width = 38, Depth = 30, Height = 16, Wall = rgb(238, 212, 170), Floor = rgb(142, 96, 60), Items = {
		{ "LongTable", 5, -1 }, { "Fireplace", 0, -12.6 }, { "Bed", -16, -9.4 }, { "Bed", -10, -9.4 }, { "Shelf", 9, -13.6 }, { "Wardrobe", 15.2, -13 }, { "Dresser", -17.3, 3, 90 }, { "Plant", 17, 12.4 }, { "Barrel", -17, 12 }, { "Barrel", -14.2, 12.6, 0, 0.8 }, { "Stool", 5, 5 }, { "Rug", -8, 3 },
	} },
	Stonehouse = { Name = "Old soldier's house", Width = 32, Depth = 30, Height = 20, Wall = rgb(168, 162, 154), Floor = rgb(120, 92, 70), Stone = true, Loft = { Y = 9.5, Edge = -2 }, Items = {
		{ "Rack", 0, -14.3 }, { "Armor", 7, -12.6 }, { "Trunk", 12.4, -12.6 }, { "Rug", 3, 3 }, { "Table", 8, 4 }, { "Stool", 4.6, 4.6 }, { "Stool", 11.4, 3.4 }, { "Barrel", 14, 12 }, { "Dresser", -6, -13.3 }, { "Bed", 11, -9.4, 0, 1, 9.5 }, { "Wardrobe", 3, -13, 0, 1, 9.5 }, { "Armor", -4, -12.6, 0, 1, 9.5 },
	} },
	Watchtower = { Name = "Watchtower", Round = 15, Width = 30, Depth = 30, Height = 17, Wall = rgb(172, 168, 162), Floor = rgb(126, 92, 72), Stone = true, Items = {
		{ "Bed", -9.4, -5.6, 40 }, { "Table", 6.6, -1 }, { "Stool", 3.4, 0 }, { "Shelf", 0, -12.9 }, { "Trunk", 9.4, -8, -45 }, { "Rack", -11.4, 4, 110, 0.8 }, { "Barrel", 11, 5.6 }, { "Rug", 0, 2 },
	} },
	Tavern = { Name = "The Sleepy Snail", Width = 46, Depth = 36, Height = 21, Wall = rgb(236, 210, 164), Floor = rgb(124, 80, 50), Loft = { Y = 10, Edge = -6 }, Items = {
		{ "Counter", 8, -8 }, { "Potions", 8, -16.8 }, { "Barrel", 0, -15.6 }, { "Barrel", -3, -15.2 }, { "Barrel", 15, -15.4 }, { "LongTable", 12, 3 }, { "LongTable", 12, 11.6 }, { "Fireplace", -9, -15.6, 0, 0.6 }, { "Table", -5, 9 }, { "Stool", -8.4, 9.6 }, { "Stool", -1.6, 8.4 }, { "Rug", 0, 1 }, { "Bed", 19, -13.4, 0, 1, 10 }, { "Bed", 11, -13.4, 0, 1, 10 }, { "Trunk", 15, -15.8, 0, 0.8, 10 }, { "Wardrobe", 3, -16, 0, 1, 10 }, { "Bed", -4, -13.4, 0, 1, 10 },
	} },
	Bakery = { Name = "Bakery", Width = 32, Depth = 28, Height = 16, Wall = rgb(246, 232, 204), Floor = rgb(156, 112, 74), Items = {
		{ "Hearth", 7, -9.4 }, { "Workbench", -6, -10.6 }, { "Counter", -3, -1 }, { "Shelf", -13.4, -12.6 }, { "Shelf", 14.6, 2, -90 }, { "Barrel", -14, -3 }, { "Barrel", -14, 0.4 }, { "Table", -9, 8 }, { "Stool", -5.6, 8.6 }, { "Plant", 13.6, 11.4 },
	} },
	Manor = { Name = "Mayor's manor", Width = 48, Depth = 36, Height = 23, Wall = rgb(242, 230, 208), Floor = rgb(116, 72, 48), Loft = { Y = 10.5, Edge = -5 }, Items = {
		{ "Fireplace", 8, -15.6, 0, 0.64 }, { "LongTable", 11, 5 }, { "Stool", 11, 10.4 }, { "Armor", 1, -15.6 }, { "Armor", 15, -15.6 }, { "Shelf", -8, -16.6 }, { "Shelf", -2.4, -16.6 }, { "Dresser", 22.3, -2, -90 }, { "Trunk", 20, -15.4 }, { "Rug", 0, 4 }, { "Plant", 21.4, 15 }, { "Plant", -14, 15 }, { "Bed", 16, -12, 0, 1.15, 10.5 }, { "Wardrobe", 8, -16, 0, 1, 10.5 }, { "Trunk", 1, -15.6, 0, 1, 10.5 }, { "Shelf", -6, -16.6, 0, 1, 10.5 },
	} },
	Chapel = { Name = "Chapel", Width = 28, Depth = 40, Height = 22, Wall = rgb(190, 186, 178), Floor = rgb(132, 126, 120), Stone = true, Items = {
		{ "Table", 0, -14 }, { "Trunk", 10, -17 }, { "Shelf", -10, -18.6 }, { "Rug", 0, -6 }, { "LongTable", -8, 2, 0, 0.7 }, { "LongTable", 8, 2, 0, 0.7 }, { "LongTable", -8, 9, 0, 0.7 }, { "LongTable", 8, 9, 0, 0.7 }, { "Plant", 5, -15 }, { "Plant", -5, -15 },
	} },
	Herbalist = { Name = "Herbalist's house", Width = 30, Depth = 28, Height = 16, Wall = rgb(222, 234, 204), Floor = rgb(150, 112, 74), Items = {
		{ "Potions", -9, -13 }, { "Potions", 0, -13 }, { "Workbench", 9.4, -10.6 }, { "Plant", -13, 10.4, 20 }, { "Plant", 13, 11, 60 }, { "Plant", -13, 5, 80, 1.2 }, { "Bed", 11, -1.6 }, { "Table", -7, 2 }, { "Stool", -10.4, 2.6 }, { "Rug", 1, 2 }, { "Trunk", 12, 6.6, -90 }, { "Barrel", -13.4, -2 },
	} },
	PorciniHouse = { Name = "Mr. Porcini's house", Width = 32, Depth = 28, Height = 16, Wall = rgb(246, 232, 208), Floor = rgb(140, 92, 56), Items = {
		{ "Shelf", -9, -12.6 }, { "Shelf", -3.4, -12.6 }, { "Workbench", 6, -10.6 }, { "Barrel", 13.6, -11 }, { "Barrel", 14, -7.6 }, { "Bed", -12.4, -3 }, { "Rug", 0, 2 }, { "Table", 8, 3 }, { "Stool", 4.6, 3.6 }, { "Plant", 14, 11.4 }, { "Trunk", -13, 7, 90 },
	} },
	Tannery = { Name = "Nettie's workshop", Width = 32, Depth = 28, Height = 16, Wall = rgb(228, 200, 162), Floor = rgb(118, 78, 50), Items = {
		{ "Workbench", 0, -10.6 }, { "Hides", -9.6, -11.6 }, { "Hides", 9.6, -11.6 }, { "Barrel", 14, 1.6 }, { "Barrel", 13.4, 4.6, 0, 0.8 }, { "Shelf", -14.6, 0, 90 }, { "Rug", 0, 1 }, { "Stool", 0, -6 }, { "Wardrobe", 14, -5, -90 }, { "Trunk", -13, 8, 90 }, { "Plant", 13.6, 11.4 },
	} },
	Smithy = { Name = "Bram's house", Width = 34, Depth = 28, Height = 17, Wall = rgb(150, 142, 138), Floor = rgb(108, 102, 98), Stone = true, Items = {
		{ "Hearth", -9, -9.6 }, { "Anvil", -3, 1 }, { "Rack", 6, -13.4 }, { "Workbench", 12, -10.6 }, { "Barrel", -15, -2 }, { "Barrel", -15, 1.4 }, { "Bed", 13.4, 1 }, { "Rack", -16.4, 7, 90, 0.8 }, { "Trunk", 14, 9, -90 }, { "Armor", 1, -12 },
	} },
	Store = { Name = "Mabel's house", Width = 34, Depth = 28, Height = 16, Wall = rgb(226, 208, 240), Floor = rgb(130, 88, 70), Items = {
		{ "Potions", -9, -13 }, { "Potions", 0, -13 }, { "Potions", 9, -13 }, { "Table", 7, -3 }, { "Stool", 3.6, -2.4 }, { "Rug", 0, 3 }, { "Shelf", -15.6, 1, 90 }, { "Bed", -11, -5 }, { "Dresser", 15.3, 3, -90 }, { "Plant", 14.6, 11.4 }, { "Plant", -14.6, 11.4 },
	} },
	EnchanterHouse = { Name = "Velvet's tower", Round = 16, Width = 32, Depth = 32, Height = 17, Wall = rgb(206, 208, 236), Floor = rgb(96, 82, 116), Items = {
		{ "Potions", 0, -14 }, { "Table", 0, -3 }, { "Stool", -3.6, -2.4 }, { "Bed", 10, -5, -40 }, { "Shelf", -10.4, -8.4, 50 }, { "Trunk", -12.4, 1, 90 }, { "Wardrobe", 12.6, 4, -105, 0.9 }, { "Rug", 0, 3 }, { "Plant", -10, 8 },
	} },
	Fishery = { Name = "Finn's fishery", Width = 30, Depth = 26, Height = 15, Wall = rgb(207, 220, 214), Floor = rgb(140, 108, 78), Items = {
		{ "Counter", 0, -5 }, { "Barrel", -12.6, -10 }, { "Barrel", -9.8, -10.6, 0, 0.8 }, { "Barrel", 12.6, -10 }, { "Shelf", 6, -11.6 }, { "Fireplace", -13, 0, 90, 0.85 }, { "Rug", 0, 3 }, { "Table", 9, 3 }, { "Stool", 5.6, 3.6 }, { "Stool", 12.4, 2.4 }, { "Bed", -4, -8.4, 90, 0.8 },
	} },
	TreeHutA = { Name = "Treetop house", Width = 26, Depth = 24, Height = 15, Wall = rgb(178, 136, 94), Floor = rgb(126, 88, 56), Items = {
		{ "Bed", -9, -6.6 }, { "Shelf", 0, -10.6 }, { "Wardrobe", 8, -10 }, { "Table", 7, 2 }, { "Stool", 3.4, 2.6 }, { "Rug", -2, 2 }, { "Trunk", -11, 4, 90, 0.8 }, { "Plant", 10.6, 9 }, { "Dresser", 11.3, -4, -90, 0.9 },
	} },
	TreeHutB = { Name = "Bird watcher's hut", Width = 24, Depth = 22, Height = 15, Wall = rgb(164, 126, 88), Floor = rgb(118, 82, 54), Items = {
		{ "Bed", 8, -5.6 }, { "Shelf", -5, -9.6 }, { "Barrel", -10, -8.4, 0, 0.8 }, { "Table", -6, 2 }, { "Stool", -2.6, 2.6 }, { "Rug", 2, 3 }, { "Trunk", 1.6, -9, 0, 0.8 }, { "Plant", -9.6, 8 },
	} },
	-- Shelbyho domeček v lese. Odemyká ho Starý klíč, Loot = co se tam dá vzít: { věc, x, z }.
	Cottage = { Name = "A very small, very slow house", Key = "LostKey", Door = 6.7, Width = 28, Depth = 26, Height = 13, Wall = rgb(244, 226, 190), Floor = rgb(122, 84, 58), Items = {
		{ "Bed", 0, -8 }, { "Rug", 0, 0 }, { "Fireplace", -9, -3.4, 68, 0.8 }, { "Shelf", 8.6, -5.4, -56, 0.8 }, { "Table", -5.6, 4.4, 0, 0.8 }, { "Stool", -8.4, 5.4 }, { "Plant", 6.6, 8 }, { "Barrel", 9.8, 3.4, 0, 0.8 },
	}, Loot = { { "StolenTeapot", -5.6, 4.4 }, { "StolenPortrait", 5.2, -9 }, { "StolenVase", 8.4, 0.2 }, { "StolenSnail", 0, 3.2 }, { "StolenRecipe", -5.2, -8.6 } } },
}

-- Kde má dům dveře a kam patří tabulka s číslem, je dané jeho modelem (HouseData).
for id, room in pairs(Interiors.Rooms) do
	local data = HouseData[id]
	if data and data.Door then
		room.Door, room.DoorX = data.Door.Z, data.Door.X
		room.Plate = Vector3.new(-data.Wide / 2 - 2.1, 3.1, room.Round and id == "Watchtower" and -1.9 or -1)
	end
end

Interiors.Order = { "HomeCottage", "Townhouse", "Farmhouse", "Stonehouse", "Watchtower", "Tavern", "Bakery", "Manor", "Chapel", "Herbalist", "PorciniHouse", "Tannery", "Smithy", "Store", "EnchanterHouse", "Fishery", "Cottage", "TreeHutA", "TreeHutB" }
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
