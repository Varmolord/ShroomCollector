-- Vygenerováno skriptem assets/source/build.mjs z town.js, neupravovat ručně.
-- Solid = kvádry kolizí { velikost, střed }, Door = střed prahu dveří, Wide = šířka dveří. Dům je čelem k +Z.
return {
	HomeCottage = {
		Door = Vector3.new(0, 1.1, 8.92),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(3, 24.2, 3.4), Vector3.new(-12.3, 12.1, 0) },
			{ Vector3.new(23, 11.2, 18), Vector3.new(0, 5.6, 0) },
			{ Vector3.new(22, 4.95, 12.75), Vector3.new(0, 13.62, 0) },
			{ Vector3.new(22, 4.95, 5.78), Vector3.new(0, 18.57, 0) },
		},
	},
	Townhouse = {
		Door = Vector3.new(-3.5, 1.1, 9.05),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(19, 20.7, 18), Vector3.new(0, 10.35, 0) },
			{ Vector3.new(20.4, 5.4, 14.55), Vector3.new(0, 23.34, 0) },
			{ Vector3.new(20.4, 5.4, 6.596), Vector3.new(0, 28.74, 0) },
		},
	},
	Farmhouse = {
		Door = Vector3.new(-3, 1.1, 8.92),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(27, 11.2, 18), Vector3.new(0, 5.6, 0) },
			{ Vector3.new(26, 4.95, 12.75), Vector3.new(0, 13.62, 0) },
			{ Vector3.new(26, 4.95, 5.78), Vector3.new(0, 18.57, 0) },
			{ Vector3.new(0.8, 8, 0.8), Vector3.new(-6.3, 4, 12.52) },
			{ Vector3.new(0.8, 8, 0.8), Vector3.new(0.3, 4, 12.52) },
			{ Vector3.new(15, 10, 15), Vector3.new(20, 5, 1) },
			{ Vector3.new(14, 5, 7), Vector3.new(20, 12, 1) },
		},
	},
	Stonehouse = {
		Door = Vector3.new(0, 1.1, 9.55),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(21, 20.2, 19), Vector3.new(0, 10.1, 0) },
			{ Vector3.new(20, 5.85, 13.5), Vector3.new(0, 23.06, 0) },
			{ Vector3.new(20, 5.85, 6.12), Vector3.new(0, 28.91, 0) },
			{ Vector3.new(3.6, 11, 13), Vector3.new(12.2, 5.5, 1) },
		},
	},
	Watchtower = {
		Door = Vector3.new(0, 0.6, 8.9),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(17, 31, 17), Vector3.new(0, 15.5, 0) },
		},
	},
	Tavern = {
		Door = Vector3.new(-3.6, 1.1, 10.55),
		Wide = 4.4,
		Solid = {
			{ Vector3.new(31, 21.2, 21), Vector3.new(0, 10.6, 0) },
			{ Vector3.new(32.6, 5.85, 16.95), Vector3.new(0, 24.06, 0) },
			{ Vector3.new(32.6, 5.85, 7.684), Vector3.new(0, 29.91, 0) },
		},
	},
	Bakery = {
		Door = Vector3.new(-3.5, 1.1, 8.92),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(3, 30.8, 3.4), Vector3.new(-12.2, 15.4, 1) },
			{ Vector3.new(22, 18.8, 18), Vector3.new(0, 9.4, 0) },
			{ Vector3.new(23, 5.4, 14.25), Vector3.new(0, 21.44, 0) },
			{ Vector3.new(23, 5.4, 6.46), Vector3.new(0, 26.84, 0) },
			{ Vector3.new(7.4, 3, 2.6), Vector3.new(6, 1.5, 11.3) },
		},
	},
	Manor = {
		Door = Vector3.new(0, 1.1, 10.55),
		Wide = 5,
		Solid = {
			{ Vector3.new(33, 21.7, 21), Vector3.new(0, 10.85, 0) },
			{ Vector3.new(33.6, 6.3, 16.2), Vector3.new(0, 24.78, 0) },
			{ Vector3.new(33.6, 6.3, 7.344), Vector3.new(0, 31.08, 0) },
			{ Vector3.new(11.4, 0.8, 5.6), Vector3.new(0, 10.5, 12) },
			{ Vector3.new(1.6, 10, 1.6), Vector3.new(-4.4, 5, 13.4) },
			{ Vector3.new(1.6, 10, 1.6), Vector3.new(4.4, 5, 13.4) },
		},
	},
	Chapel = {
		Door = Vector3.new(-19.4, 0.6, 9),
		Wide = 4.4,
		Solid = {
			{ Vector3.new(27, 12.2, 16), Vector3.new(0, 6.1, 0) },
			{ Vector3.new(26, 5.85, 11.25), Vector3.new(0, 15.06, 0) },
			{ Vector3.new(26, 5.85, 5.1), Vector3.new(0, 20.91, 0) },
			{ Vector3.new(11, 27, 11), Vector3.new(-19.4, 13.5, 3.4) },
		},
	},
	Stable = {
		Solid = {
			{ Vector3.new(31, 13.8, 17), Vector3.new(0, 6.9, 0) },
			{ Vector3.new(30, 4.95, 12), Vector3.new(0, 16.22, 0) },
			{ Vector3.new(30, 4.95, 5.44), Vector3.new(0, 21.17, 0) },
		},
	},
	Herbalist = {
		Door = Vector3.new(-2.6, 1.1, 8.05),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(17, 17.2, 16), Vector3.new(0, 8.6, 0) },
			{ Vector3.new(18.2, 6.75, 12.9), Vector3.new(0, 20.5, 0) },
			{ Vector3.new(18.2, 6.75, 5.848), Vector3.new(0, 27.25, 0) },
			{ Vector3.new(7.6, 7, 11), Vector3.new(13.8, 3.5, 1) },
		},
	},
	PorciniHouse = {
		Door = Vector3.new(-8.4, 1.1, 9.05),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(26, 11.8, 18), Vector3.new(0, 5.9, 0) },
			{ Vector3.new(25, 5.85, 12.75), Vector3.new(0, 14.66, 0) },
			{ Vector3.new(25, 5.85, 5.78), Vector3.new(0, 20.51, 0) },
			{ Vector3.new(11, 3.6, 3.4), Vector3.new(4.6, 1.8, 14.2) },
			{ Vector3.new(0.8, 9, 0.8), Vector3.new(-2.2, 4.5, 15.3) },
			{ Vector3.new(0.8, 9, 0.8), Vector3.new(11.4, 4.5, 15.3) },
		},
	},
	Tannery = {
		Door = Vector3.new(-3.6, 1.1, 8.55),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(22, 19.4, 17), Vector3.new(0, 9.7, 0) },
			{ Vector3.new(21.4, 5.175, 12.3), Vector3.new(0, 21.93, 0) },
			{ Vector3.new(21.4, 5.175, 5.576), Vector3.new(0, 27.105, 0) },
			{ Vector3.new(6, 3.2, 2.6), Vector3.new(5.4, 1.6, 14) },
			{ Vector3.new(21.4, 0.5, 4.6), Vector3.new(0, 11.1, 10.5) },
			{ Vector3.new(0.8, 11, 0.8), Vector3.new(-10.4, 5.5, 12.5) },
			{ Vector3.new(0.8, 11, 0.8), Vector3.new(-3.5, 5.5, 12.5) },
			{ Vector3.new(0.8, 11, 0.8), Vector3.new(3.5, 5.5, 12.5) },
			{ Vector3.new(0.8, 11, 0.8), Vector3.new(10.4, 5.5, 12.5) },
			{ Vector3.new(6, 7, 1), Vector3.new(14.6, 3.5, 9.6) },
		},
	},
	Store = {
		Door = Vector3.new(-4, 1.1, 8.55),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(18, 20.2, 17), Vector3.new(0, 10.1, 0) },
			{ Vector3.new(19, 6.3, 13.5), Vector3.new(0, 23.28, 0) },
			{ Vector3.new(19, 6.3, 6.12), Vector3.new(0, 29.58, 0) },
			{ Vector3.new(8, 20, 8), Vector3.new(5.6, 10, 8.6) },
		},
	},
	EnchanterHouse = {
		Door = Vector3.new(-5, 1.1, 9.05),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(20, 12.2, 18), Vector3.new(0, 6.1, 0) },
			{ Vector3.new(19, 5.4, 12.75), Vector3.new(0, 14.84, 0) },
			{ Vector3.new(19, 5.4, 5.78), Vector3.new(0, 20.24, 0) },
			{ Vector3.new(12.6, 21, 12.6), Vector3.new(8.6, 10.5, 3.4) },
		},
	},
	Smithy = {
		Door = Vector3.new(1, 1.1, 9.55),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(21, 11.7, 19), Vector3.new(0, 5.85, 0) },
			{ Vector3.new(20, 5.4, 13.5), Vector3.new(0, 14.34, 0) },
			{ Vector3.new(20, 5.4, 6.12), Vector3.new(0, 19.74, 0) },
			{ Vector3.new(6.4, 8, 5), Vector3.new(15.6, 4, -2.2) },
			{ Vector3.new(1, 9, 1), Vector3.new(11.2, 4.5, 7.2) },
			{ Vector3.new(1, 9, 1), Vector3.new(24, 4.5, 7.2) },
			{ Vector3.new(1, 9, 1), Vector3.new(11.2, 4.5, -4.8) },
			{ Vector3.new(1, 9, 1), Vector3.new(24, 4.5, -4.8) },
			{ Vector3.new(2.4, 3.4, 3), Vector3.new(19.2, 1.7, 5.6) },
			{ Vector3.new(13, 0.6, 13), Vector3.new(17.6, 9.6, 1.2) },
		},
	},
	Fishery = {
		Door = Vector3.new(0, 1.1, 6.92),
		Wide = 3.6,
		Solid = {
			{ Vector3.new(19, 10.2, 14), Vector3.new(0, 5.1, 0) },
			{ Vector3.new(18, 4.5, 9.75), Vector3.new(0, 12.4, 0) },
			{ Vector3.new(18, 4.5, 4.42), Vector3.new(0, 16.9, 0) },
			{ Vector3.new(6.6, 3, 0.5), Vector3.new(-7.2, 2.6, 11.2) },
			{ Vector3.new(6.6, 3, 0.5), Vector3.new(7.2, 2.6, 11.2) },
		},
	},
	TreeHutA = {
		Door = Vector3.new(-1.76, 0.1, 4.25),
		Wide = 2.8,
		Solid = {
			{ Vector3.new(11.5, 8, 8.5), Vector3.new(0, 4, 0) },
			{ Vector3.new(11, 2.4, 5.6), Vector3.new(0, 9.2, 0) },
		},
	},
	TreeHutB = {
		Door = Vector3.new(-1.504, 0.1, 3.75),
		Wide = 2.8,
		Solid = {
			{ Vector3.new(9.9, 7.6, 7.5), Vector3.new(0, 3.8, 0) },
			{ Vector3.new(9.4, 2.1, 4.9), Vector3.new(0, 8.65, 0) },
		},
	},
}
