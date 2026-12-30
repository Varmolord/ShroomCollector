-- Vygenerováno skriptem assets/source/build.mjs, neupravovat ručně.
-- Pro každý model: díly s barvou, středem a velikostí. Origin je poloha modelu v ShroomPack.glb.
-- Leaf = odstín listí (1 až 3), Bark = kůra; obojí se v zónách přebarvuje. Joint = pohyblivá část, Glow = svítí.
return {
	Oak = {
		Origin = Vector3.new(0, 0, 180),
		Parts = {
			{ Color = "#6b4c39", Center = Vector3.new(0.776, 19.891, -0.003), Size = Vector3.new(23.725, 44.183, 21.273), Bark = true },
			{ Color = "#4d8f3f", Center = Vector3.new(4.055, 34.21, 5.754), Size = Vector3.new(31.278, 23.398, 24.201), Leaf = 1 },
			{ Color = "#5fa348", Center = Vector3.new(-3.634, 36.696, -0.351), Size = Vector3.new(29.582, 24.554, 32.054), Leaf = 2 },
			{ Color = "#3d7a3c", Center = Vector3.new(7.394, 35.694, -6.449), Size = Vector3.new(21.162, 16.597, 22.9), Leaf = 3 },
			{ Color = "#b9793f", Center = Vector3.new(0.212, 28.498, 0.402), Size = Vector3.new(17.076, 6.748, 22.465) },
		},
	},
	Beech = {
		Origin = Vector3.new(70, 0, 180),
		Parts = {
			{ Color = "#8d8a83", Center = Vector3.new(-0.211, 24.204, -0.434), Size = Vector3.new(17.718, 52.598, 18.68), Bark = true },
			{ Color = "#6da544", Center = Vector3.new(3.313, 38.167, 6.071), Size = Vector3.new(24.718, 27.325, 23.208), Leaf = 1 },
			{ Color = "#7fb552", Center = Vector3.new(-4.393, 45.267, 0.251), Size = Vector3.new(23.39, 33.78, 23.845), Leaf = 2 },
			{ Color = "#578f3e", Center = Vector3.new(2.882, 43.523, -3.002), Size = Vector3.new(19.415, 27.692, 29.178), Leaf = 3 },
		},
	},
	Sequoia = {
		Origin = Vector3.new(140, 0, 180),
		Parts = {
			{ Color = "#93492f", Center = Vector3.new(0.31, 42.975, -0.101), Size = Vector3.new(20.441, 90.514, 19.68), Bark = true },
			{ Color = "#3c7f55", Center = Vector3.new(1.138, 65.944, -1.113), Size = Vector3.new(25.913, 53.844, 23.692), Leaf = 1 },
			{ Color = "#2f6c49", Center = Vector3.new(-0.086, 65.173, 0.618), Size = Vector3.new(20.96, 46.779, 19.897), Leaf = 2 },
		},
	},
	Linden = {
		Origin = Vector3.new(210, 0, 180),
		Parts = {
			{ Color = "#75594a", Center = Vector3.new(0.014, 5.251, 0.103), Size = Vector3.new(3.826, 13.637, 3.71), Bark = true },
			{ Color = "#8dbb4a", Center = Vector3.new(0.134, 15.288, 0.53), Size = Vector3.new(11.591, 16.002, 11.411), Leaf = 1 },
			{ Color = "#a0c95a", Center = Vector3.new(-0.002, 14.636, -0.897), Size = Vector3.new(15.53, 13.913, 13.056), Leaf = 2 },
		},
	},
	Walnut = {
		Origin = Vector3.new(280, 0, 180),
		Parts = {
			{ Color = "#7d6a5a", Center = Vector3.new(0.491, 6.804, 0.049), Size = Vector3.new(10.36, 16.698, 10.811), Bark = true },
			{ Color = "#5d9a4a", Center = Vector3.new(0.617, 14.029, -0.866), Size = Vector3.new(18.26, 7.1, 16.119), Leaf = 1 },
			{ Color = "#6fac55", Center = Vector3.new(-1.349, 17.451, 1.165), Size = Vector3.new(14.025, 9.401, 16.356), Leaf = 2 },
			{ Color = "#9ab84e", Center = Vector3.new(0.191, 12.603, 0.017), Size = Vector3.new(13.495, 2.709, 13.683) },
		},
	},
	BirchA = {
		Origin = Vector3.new(350, 0, 180),
		Parts = {
			{ Color = "#ece8dd", Center = Vector3.new(1.356, 10.921, -0.249), Size = Vector3.new(4.651, 24.996, 3.272), Bark = true },
			{ Color = "#3a3634", Center = Vector3.new(0.87, 9.553, 0.007), Size = Vector3.new(2.543, 17.751, 1.796) },
			{ Color = "#a4c75a", Center = Vector3.new(1.245, 17.192, -0.081), Size = Vector3.new(9.67, 11.256, 8.393), Leaf = 1 },
			{ Color = "#b8d56c", Center = Vector3.new(1.76, 23.476, 0.16), Size = Vector3.new(4.714, 4.9, 4.63), Leaf = 2 },
		},
	},
	BirchB = {
		Origin = Vector3.new(0, 0, 250),
		Parts = {
			{ Color = "#ece8dd", Center = Vector3.new(-0.652, 10.937, -0.252), Size = Vector3.new(4.653, 24.977, 3.287), Bark = true },
			{ Color = "#3a3634", Center = Vector3.new(-0.455, 9.55, 0.006), Size = Vector3.new(2.382, 17.755, 1.795) },
			{ Color = "#a4c75a", Center = Vector3.new(-0.526, 17.37, -0.28), Size = Vector3.new(10.301, 11.484, 8.175), Leaf = 1 },
			{ Color = "#b8d56c", Center = Vector3.new(-0.161, 23.244, 0.01), Size = Vector3.new(5.007, 4.966, 5.056), Leaf = 2 },
		},
	},
	Spruce = {
		Origin = Vector3.new(70, 0, 250),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(-0.015, 9.346, 0.032), Size = Vector3.new(2.249, 21.752, 2.527), Bark = true },
			{ Color = "#2f7d5c", Center = Vector3.new(-0.049, 17.11, 0.023), Size = Vector3.new(13.139, 27.633, 13.112), Leaf = 1 },
			{ Color = "#37906a", Center = Vector3.new(-0.034, 17.111, 0.023), Size = Vector3.new(11.178, 20.428, 11.143), Leaf = 2 },
		},
	},
	SpruceSnow = {
		Origin = Vector3.new(140, 0, 250),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(-0.015, 9.346, 0.032), Size = Vector3.new(2.249, 21.752, 2.527), Bark = true },
			{ Color = "#2f7d5c", Center = Vector3.new(-0.049, 17.124, 0.023), Size = Vector3.new(13.139, 27.661, 13.112), Leaf = 1 },
			{ Color = "#f2f8fc", Center = Vector3.new(-0.005, 18.395, 0.002), Size = Vector3.new(9.458, 26.588, 9.614) },
			{ Color = "#37906a", Center = Vector3.new(0.023, 17.104, -0.004), Size = Vector3.new(11.158, 20.452, 11.291), Leaf = 2 },
		},
	},
	Fir = {
		Origin = Vector3.new(210, 0, 250),
		Parts = {
			{ Color = "#5f5049", Center = Vector3.new(-0.015, 12.057, 0.032), Size = Vector3.new(2.249, 27.175, 2.527), Bark = true },
			{ Color = "#2c6b66", Center = Vector3.new(-0.01, 18.559, 0.035), Size = Vector3.new(10.212, 30.469, 10.134), Leaf = 1 },
			{ Color = "#357b74", Center = Vector3.new(-0.001, 21.791, 0.049), Size = Vector3.new(9.019, 30.541, 8.953), Leaf = 2 },
		},
	},
	FirSnow = {
		Origin = Vector3.new(280, 0, 250),
		Parts = {
			{ Color = "#5f5049", Center = Vector3.new(-0.015, 12.057, 0.032), Size = Vector3.new(2.249, 27.175, 2.527), Bark = true },
			{ Color = "#2c6b66", Center = Vector3.new(-0.01, 18.553, 0.035), Size = Vector3.new(10.212, 30.457, 10.134), Leaf = 1 },
			{ Color = "#f2f8fc", Center = Vector3.new(-0.022, 21.162, 0.002), Size = Vector3.new(7.413, 32.77, 7.333) },
			{ Color = "#357b74", Center = Vector3.new(0.033, 21.76, -0.031), Size = Vector3.new(9.071, 30.423, 9.044), Leaf = 2 },
		},
	},
	Pine = {
		Origin = Vector3.new(350, 0, 250),
		Parts = {
			{ Color = "#7a5140", Center = Vector3.new(0.226, 7.231, 0.001), Size = Vector3.new(2.693, 17.664, 2.316), Bark = true },
			{ Color = "#b0693f", Center = Vector3.new(0.183, 24.036, -0.093), Size = Vector3.new(9.817, 16.79, 6.847), Bark = true },
			{ Color = "#3f7a50", Center = Vector3.new(3.844, 24.758, -1.085), Size = Vector3.new(9.58, 9.205, 12.352), Leaf = 1 },
			{ Color = "#4c8a5a", Center = Vector3.new(-2.226, 28.692, 0.743), Size = Vector3.new(12.604, 12.704, 11.263), Leaf = 2 },
		},
	},
	PineSnow = {
		Origin = Vector3.new(0, 0, 320),
		Parts = {
			{ Color = "#7a5140", Center = Vector3.new(0.226, 7.231, 0.001), Size = Vector3.new(2.693, 17.664, 2.316), Bark = true },
			{ Color = "#b0693f", Center = Vector3.new(0.187, 24.038, -0.094), Size = Vector3.new(9.808, 16.795, 6.874), Bark = true },
			{ Color = "#3f7a50", Center = Vector3.new(3.93, 24.733, -0.894), Size = Vector3.new(9.408, 9.156, 11.97), Leaf = 1 },
			{ Color = "#f2f8fc", Center = Vector3.new(0.153, 28.433, -0.279), Size = Vector3.new(15.488, 13.061, 11.797) },
			{ Color = "#4c8a5a", Center = Vector3.new(-1.912, 28.623, 0.899), Size = Vector3.new(12.61, 12.261, 11.113), Leaf = 2 },
		},
	},
	Larch = {
		Origin = Vector3.new(70, 0, 320),
		Parts = {
			{ Color = "#77543f", Center = Vector3.new(0.044, 10.471, -0.048), Size = Vector3.new(2.288, 23.995, 2.615), Bark = true },
			{ Color = "#c9a13b", Center = Vector3.new(-0.053, 16.063, 0.005), Size = Vector3.new(9.328, 25.458, 9.381), Leaf = 1 },
			{ Color = "#d8b44e", Center = Vector3.new(0.018, 19.563, 0.006), Size = Vector3.new(8.112, 25.456, 8.168), Leaf = 2 },
		},
	},
	Acacia = {
		Origin = Vector3.new(140, 0, 320),
		Parts = {
			{ Color = "#7c5b41", Center = Vector3.new(0.686, 8.541, -0.267), Size = Vector3.new(11.884, 20.246, 9.411), Bark = true },
			{ Color = "#a0aa52", Center = Vector3.new(3.772, 17.209, 2.41), Size = Vector3.new(14.786, 6.523, 12.136), Leaf = 1 },
			{ Color = "#8e9a45", Center = Vector3.new(-1.98, 17.533, -3.094), Size = Vector3.new(15.264, 3.609, 12.093), Leaf = 2 },
		},
	},
	Willow = {
		Origin = Vector3.new(210, 0, 320),
		Parts = {
			{ Color = "#6a5a48", Center = Vector3.new(0.008, 5.705, 0.103), Size = Vector3.new(7.6, 14.686, 7.951), Bark = true },
			{ Color = "#7f9a48", Center = Vector3.new(0.488, 12.071, 0.011), Size = Vector3.new(13.156, 17.523, 12.76), Leaf = 1 },
			{ Color = "#8fac55", Center = Vector3.new(-0.258, 10.726, -0.041), Size = Vector3.new(15.487, 14.747, 15.629), Leaf = 2 },
		},
	},
	Cypress = {
		Origin = Vector3.new(280, 0, 320),
		Parts = {
			{ Color = "#77655a", Center = Vector3.new(-0.787, 19.636, -0.082), Size = Vector3.new(17.825, 43.873, 19.513), Bark = true },
			{ Color = "#5f7f45", Center = Vector3.new(0.316, 35.005, -2.147), Size = Vector3.new(23.4, 16.719, 22.357), Leaf = 1 },
			{ Color = "#6f8f50", Center = Vector3.new(-1.33, 37.166, 0.69), Size = Vector3.new(23.491, 16.465, 20.217), Leaf = 2 },
		},
	},
	Cherry = {
		Origin = Vector3.new(350, 0, 320),
		Parts = {
			{ Color = "#6b4a48", Center = Vector3.new(0.12, 8.195, 0.034), Size = Vector3.new(11.737, 20.03, 10.349), Bark = true },
			{ Color = "#e280a8", Center = Vector3.new(2.996, 13.772, -0.051), Size = Vector3.new(14.58, 7.656, 18.467), Leaf = 1 },
			{ Color = "#fabed4", Center = Vector3.new(-1.926, 16.449, -0.203), Size = Vector3.new(15.491, 11.874, 11.67), Leaf = 2 },
		},
	},
	DeadTree = {
		Origin = Vector3.new(0, 0, 390),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(1.806, 10.218, -0.168), Size = Vector3.new(12.142, 23.654, 12.119), Bark = true },
		},
	},
	ShroomA = {
		Origin = Vector3.new(70, 0, 390),
		Parts = {
			{ Color = "#efe3cb", Center = Vector3.new(0.17, 2.282, 0.06), Size = Vector3.new(2.179, 6.055, 1.885) },
			{ Color = "#d8583a", Center = Vector3.new(0.667, 5.852, 0.023), Size = Vector3.new(6.463, 2.812, 6.86) },
			{ Color = "#fff4e0", Center = Vector3.new(0.949, 6.881, 0.122), Size = Vector3.new(4.075, 1.213, 4.288) },
		},
	},
	ShroomB = {
		Origin = Vector3.new(140, 0, 390),
		Parts = {
			{ Color = "#efe3cb", Center = Vector3.new(-0.014, 2.296, 0.042), Size = Vector3.new(1.88, 5.997, 1.873) },
			{ Color = "#d8583a", Center = Vector3.new(-0.387, 5.627, 0.013), Size = Vector3.new(6.267, 2.104, 6.728) },
			{ Color = "#fff4e0", Center = Vector3.new(-0.258, 6.418, 0.111), Size = Vector3.new(4.061, 0.882, 4.233) },
		},
	},
	ShroomCluster = {
		Origin = Vector3.new(210, 0, 390),
		Parts = {
			{ Color = "#efe3cb", Center = Vector3.new(0.061, 1.194, -0.163), Size = Vector3.new(3.901, 3.104, 3.314) },
			{ Color = "#d8583a", Center = Vector3.new(0.241, 2.367, -0.135), Size = Vector3.new(5.309, 2.765, 4.493) },
			{ Color = "#fff4e0", Center = Vector3.new(0.187, 2.648, -0.152), Size = Vector3.new(4.746, 2.506, 3.933) },
		},
	},
	Log = {
		Origin = Vector3.new(280, 0, 390),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(-0.053, 3.945, -0.736), Size = Vector3.new(26.193, 8.388, 6.795), Bark = true },
			{ Color = "#c99a66", Center = Vector3.new(0, 2.107, 0.062), Size = Vector3.new(26.382, 4.177, 4.159) },
			{ Color = "#6f8f3c", Center = Vector3.new(-0.294, 4.151, -0.344), Size = Vector3.new(21.294, 1.996, 4.338) },
			{ Color = "#e8893a", Center = Vector3.new(0.511, 2.926, 2.191), Size = Vector3.new(7.222, 1.331, 2.189) },
		},
	},
	Uprooted = {
		Origin = Vector3.new(350, 0, 390),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(1.407, 3.512, 0.414), Size = Vector3.new(29.114, 15.248, 15.6), Bark = true },
			{ Color = "#c99a66", Center = Vector3.new(-12.996, 2.09, 0.013), Size = Vector3.new(0.37, 3.455, 3.411) },
			{ Color = "#6f8f3c", Center = Vector3.new(0.028, 4.145, -0.17), Size = Vector3.new(20.927, 1.758, 4.165) },
			{ Color = "#e8893a", Center = Vector3.new(0.503, 2.929, 2.201), Size = Vector3.new(7.218, 1.36, 2.22) },
			{ Color = "#5a4031", Center = Vector3.new(13.017, 2.634, 0.062), Size = Vector3.new(3.314, 7.298, 6.799) },
		},
	},
	Stump = {
		Origin = Vector3.new(0, 0, 460),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(0.086, 1.289, -0.084), Size = Vector3.new(10.107, 4.821, 9.871), Bark = true },
			{ Color = "#c99a66", Center = Vector3.new(-0.007, 3.649, 0.069), Size = Vector3.new(4.03, 0.359, 4.08) },
			{ Color = "#6f8f3c", Center = Vector3.new(1.355, 3.593, 1.096), Size = Vector3.new(3.071, 1.147, 3.206) },
		},
	},
	Roots = {
		Origin = Vector3.new(70, 0, 460),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(0.049, 2.295, -0.517), Size = Vector3.new(17.717, 7.584, 13.964), Bark = true },
			{ Color = "#6f8f3c", Center = Vector3.new(0.201, 6.131, -0.035), Size = Vector3.new(4.298, 1.43, 2.164) },
		},
	},
	Bridge = {
		Origin = Vector3.new(140, 0, 460),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(-0.022, -1.742, -0.094), Size = Vector3.new(46.193, 3.198, 7.614), Bark = true },
			{ Color = "#9a6c48", Center = Vector3.new(-0.025, -0.198, 0.154), Size = Vector3.new(43.7, 0.472, 8.777) },
			{ Color = "#8a5f3f", Center = Vector3.new(0.001, 1.35, 0.1), Size = Vector3.new(40.583, 3.799, 9.023) },
			{ Color = "#c99a66", Center = Vector3.new(-0.009, 2.898, 0.011), Size = Vector3.new(40.065, 0.373, 8.163) },
		},
	},
	RockA = {
		Origin = Vector3.new(210, 0, 460),
		Parts = {
			{ Color = "#8b8f92", Center = Vector3.new(0.85, 0.697, 0.25), Size = Vector3.new(6.7, 3.596, 5.049) },
		},
	},
	RockB = {
		Origin = Vector3.new(280, 0, 460),
		Parts = {
			{ Color = "#8b8f92", Center = Vector3.new(-0.499, 0.522, -0.179), Size = Vector3.new(4.8, 2.508, 4.021) },
		},
	},
	Fern = {
		Origin = Vector3.new(350, 0, 460),
		Parts = {
			{ Color = "#4f9a48", Center = Vector3.new(0.045, 0.903, 0.057), Size = Vector3.new(5.325, 1.967, 5.321), Leaf = 1 },
		},
	},
	Bush = {
		Origin = Vector3.new(0, 0, 530),
		Parts = {
			{ Color = "#4fa35a", Center = Vector3.new(0, 1.199, 0.055), Size = Vector3.new(3.569, 2.941, 3.888), Leaf = 1 },
			{ Color = "#6fb04a", Center = Vector3.new(0.172, 0.965, 0.623), Size = Vector3.new(5.532, 2.228, 3.157), Leaf = 2 },
		},
	},
	Reeds = {
		Origin = Vector3.new(70, 0, 530),
		Parts = {
			{ Color = "#6f9a45", Center = Vector3.new(0.151, 2.187, 0.402), Size = Vector3.new(3.336, 6.4, 1.782) },
			{ Color = "#7a4a33", Center = Vector3.new(0.174, 4.379, 0.11), Size = Vector3.new(3.6, 3.012, 0.792) },
		},
	},
	Lily = {
		Origin = Vector3.new(140, 0, 530),
		Parts = {
			{ Color = "#4f9a48", Center = Vector3.new(1.061, 0.1, 1.093), Size = Vector3.new(6.295, 0.218, 5.619), Leaf = 1 },
			{ Color = "#f6bcd2", Center = Vector3.new(0.414, 0.476, 0.219), Size = Vector3.new(1.767, 0.828, 1.663) },
		},
	},
	Crystal = {
		Origin = Vector3.new(210, 0, 530),
		Parts = {
			{ Color = "#78d6e8", Center = Vector3.new(0.148, 3.689, -0.301), Size = Vector3.new(6.595, 9.676, 3.467) },
		},
	},
	Cactus = {
		Origin = Vector3.new(280, 0, 530),
		Parts = {
			{ Color = "#568c54", Center = Vector3.new(0.027, 4.944, -0.027), Size = Vector3.new(6.607, 11.997, 2.53) },
			{ Color = "#f29ac0", Center = Vector3.new(1.27, 9.942, -0.002), Size = Vector3.new(3.248, 3.366, 0.984) },
		},
	},
	Spire = {
		Origin = Vector3.new(350, 0, 530),
		Parts = {
			{ Color = "#46424c", Center = Vector3.new(0.259, 5.999, -0.581), Size = Vector3.new(9.335, 15.157, 7.994) },
		},
	},
	Ruin = {
		Origin = Vector3.new(0, 0, 600),
		Parts = {
			{ Color = "#9a9c94", Center = Vector3.new(-0.006, 6.969, -3.458), Size = Vector3.new(16.104, 15.087, 18.63) },
			{ Color = "#7f827b", Center = Vector3.new(0.014, -0.038, -5.507), Size = Vector3.new(12.129, 0.54, 12.114) },
			{ Color = "#6f8f3c", Center = Vector3.new(0.16, 8.433, -5.032), Size = Vector3.new(14.864, 13.929, 15.208) },
		},
	},
	Lantern = {
		Origin = Vector3.new(70, 0, 600),
		Parts = {
			{ Color = "#8a5f3f", Center = Vector3.new(0.79, 3.205, -0.005), Size = Vector3.new(2.278, 8.472, 0.685) },
			{ Color = "#3b3230", Center = Vector3.new(1.7, 6.013, 0), Size = Vector3.new(1.04, 1.375, 1.2) },
			{ Color = "#ffd37a", Center = Vector3.new(1.7, 5.9, 0), Size = Vector3.new(0.728, 0.85, 0.84) },
		},
	},
	Camp = {
		Origin = Vector3.new(140, 0, 600),
		Parts = {
			{ Color = "#8a5f3f", Center = Vector3.new(-6.998, 3.503, -1.543), Size = Vector3.new(6.749, 9.071, 1.79) },
			{ Color = "#c99a66", Center = Vector3.new(0.618, 4.456, 3.297), Size = Vector3.new(21.856, 5.754, 10.914) },
			{ Color = "#6e4c3b", Center = Vector3.new(0.449, 4.097, 3.138), Size = Vector3.new(22.698, 8.411, 11.764), Bark = true },
			{ Color = "#f1e3c6", Center = Vector3.new(-6.888, 4.92, -1.117), Size = Vector3.new(5.097, 3.712, 0.9) },
			{ Color = "#c8442f", Center = Vector3.new(-6.8, 5.375, -0.982), Size = Vector3.new(3.822, 2.472, 0.798) },
			{ Color = "#8b8f92", Center = Vector3.new(6.02, 0.199, 4.962), Size = Vector3.new(5.336, 1.535, 5.451) },
			{ Color = "#ff9a3d", Center = Vector3.new(5.97, 2.194, 5.026), Size = Vector3.new(1.502, 2.962, 1.685) },
		},
	},
	Daisies = {
		Origin = Vector3.new(210, 0, 600),
		Parts = {
			{ Color = "#4f9a48", Center = Vector3.new(-0.104, 0.744, 0.01), Size = Vector3.new(3.165, 1.888, 2.274), Leaf = 1 },
			{ Color = "#e86a8a", Center = Vector3.new(-0.109, 1.462, -0.023), Size = Vector3.new(3.854, 1.046, 3.108) },
			{ Color = "#f4c542", Center = Vector3.new(-0.098, 1.515, -0.004), Size = Vector3.new(3.057, 0.855, 2.344) },
		},
	},
	Tulips = {
		Origin = Vector3.new(280, 0, 600),
		Parts = {
			{ Color = "#4f9a48", Center = Vector3.new(-0.005, 0.886, -0.067), Size = Vector3.new(3.08, 2.172, 2.178), Leaf = 1 },
			{ Color = "#e86a8a", Center = Vector3.new(-0.029, 2.11, -0.139), Size = Vector3.new(3.413, 1.376, 2.539) },
		},
	},
	Bells = {
		Origin = Vector3.new(350, 0, 600),
		Parts = {
			{ Color = "#4f9a48", Center = Vector3.new(-0.572, 1.414, 0.188), Size = Vector3.new(2.117, 3.246, 2.468), Leaf = 1 },
			{ Color = "#e86a8a", Center = Vector3.new(-0.469, 2.078, 0.406), Size = Vector3.new(2.897, 2.364, 2.763) },
		},
	},
	Broadleaf = {
		Origin = Vector3.new(0, 0, 670),
		Parts = {
			{ Color = "#4f9a48", Center = Vector3.new(0.094, 1.038, -0.076), Size = Vector3.new(5.035, 2.307, 6.676), Leaf = 1 },
		},
	},
	Tuft = {
		Origin = Vector3.new(70, 0, 670),
		Parts = {
			{ Color = "#6fb04a", Center = Vector3.new(-0.293, 1.014, 0.011), Size = Vector3.new(2.394, 2.544, 2.724), Leaf = 1 },
		},
	},
	DryTuft = {
		Origin = Vector3.new(140, 0, 670),
		Parts = {
			{ Color = "#b39a63", Center = Vector3.new(-0.124, 1.068, 0.172), Size = Vector3.new(2.869, 2.625, 2.208) },
		},
	},
	GlowBloom = {
		Origin = Vector3.new(210, 0, 670),
		Parts = {
			{ Color = "#4f9a48", Center = Vector3.new(-0.398, 1.226, -0.822), Size = Vector3.new(2.606, 2.952, 2.05), Leaf = 1 },
			{ Color = "#8ff0e0", Center = Vector3.new(-0.609, 2.648, -0.55), Size = Vector3.new(3.607, 1.915, 2.191) },
		},
	},
	IceSpikes = {
		Origin = Vector3.new(280, 0, 670),
		Parts = {
			{ Color = "#bfe6f4", Center = Vector3.new(0.083, 2.221, -0.131), Size = Vector3.new(4.495, 6.334, 3.08) },
		},
	},
	BarrelCactus = {
		Origin = Vector3.new(350, 0, 670),
		Parts = {
			{ Color = "#5f9152", Center = Vector3.new(0.389, 1, 0.37), Size = Vector3.new(5.254, 3.2, 3.56) },
			{ Color = "#e86a8a", Center = Vector3.new(0.451, 2.056, 0.665), Size = Vector3.new(4.238, 1.928, 2.03) },
		},
	},
	PearCactus = {
		Origin = Vector3.new(0, 0, 740),
		Parts = {
			{ Color = "#6f9f5a", Center = Vector3.new(-0.009, 2.461, 0.744), Size = Vector3.new(5.125, 5.595, 2.468) },
			{ Color = "#e86a8a", Center = Vector3.new(-0.02, 5.122, 0.042), Size = Vector3.new(4.785, 0.767, 0.924) },
		},
	},
	Saguaro = {
		Origin = Vector3.new(70, 0, 740),
		Parts = {
			{ Color = "#4c8250", Center = Vector3.new(0.551, 7.468, -0.194), Size = Vector3.new(5.671, 16.994, 5.331) },
		},
	},
	DryTree = {
		Origin = Vector3.new(140, 0, 740),
		Parts = {
			{ Color = "#a08a6c", Center = Vector3.new(0.447, 9.133, -0.276), Size = Vector3.new(10.271, 21.772, 9.084) },
		},
	},
	DryBush = {
		Origin = Vector3.new(210, 0, 740),
		Parts = {
			{ Color = "#b39a63", Center = Vector3.new(0.046, 1.138, -0.079), Size = Vector3.new(4.148, 2.862, 3.926) },
		},
	},
	Tumbleweed = {
		Origin = Vector3.new(280, 0, 740),
		Parts = {
			{ Color = "#b39a63", Center = Vector3.new(0.045, -0.004, -0.028), Size = Vector3.new(3.001, 3.343, 2.855) },
		},
	},
	Skull = {
		Origin = Vector3.new(350, 0, 740),
		Parts = {
			{ Color = "#ece2cc", Center = Vector3.new(1.429, 0.827, 0.378), Size = Vector3.new(7.357, 2.227, 3.012) },
			{ Color = "#3a3230", Center = Vector3.new(0, 0.72, 0.62), Size = Vector3.new(1.18, 0.34, 0.34) },
		},
	},
	Cabin = {
		Origin = Vector3.new(0, 0, 810),
		Parts = {
			{ Color = "#75654f", Center = Vector3.new(-0.005, 6.811, -0.046), Size = Vector3.new(19.033, 13.919, 15.863) },
			{ Color = "#5e4e3f", Center = Vector3.new(-0.068, 5.474, 0.003), Size = Vector3.new(19.138, 11.065, 14.983) },
			{ Color = "#8b7a66", Center = Vector3.new(-0.003, 7.143, -0.037), Size = Vector3.new(18.582, 13.382, 15.948) },
			{ Color = "#6b5846", Center = Vector3.new(-1.12, 1.538, 6.988), Size = Vector3.new(12.584, 2.355, 13.855) },
		},
	},
	Wagon = {
		Origin = Vector3.new(70, 0, 810),
		Parts = {
			{ Color = "#75654f", Center = Vector3.new(-2.098, 2.929, 0.099), Size = Vector3.new(17.484, 6.044, 6.565) },
			{ Color = "#8b7a66", Center = Vector3.new(1.853, 2.754, 2.409), Size = Vector3.new(25.413, 6.379, 12.238) },
			{ Color = "#5e4e3f", Center = Vector3.new(0.954, 4.695, 2.439), Size = Vector3.new(15.669, 10.429, 12.679) },
			{ Color = "#e6d9bd", Center = Vector3.new(-1.071, 7.273, 0.252), Size = Vector3.new(9.379, 5.44, 6.558) },
		},
	},
	Fence = {
		Origin = Vector3.new(140, 0, 810),
		Parts = {
			{ Color = "#75654f", Center = Vector3.new(0.193, 1.341, 0.001), Size = Vector3.new(13.243, 4.608, 0.694) },
			{ Color = "#8b7a66", Center = Vector3.new(0.077, 1.494, 0.413), Size = Vector3.new(12.845, 2.983, 0.463) },
		},
	},
	Well = {
		Origin = Vector3.new(210, 0, 810),
		Parts = {
			{ Color = "#9a9c94", Center = Vector3.new(0.006, 1.32, -0.03), Size = Vector3.new(6.443, 2.97, 6.453) },
			{ Color = "#75654f", Center = Vector3.new(0.011, 3.996, -0.001), Size = Vector3.new(6.134, 8.078, 0.558) },
			{ Color = "#8b7a66", Center = Vector3.new(-0.001, 5.957, -0.006), Size = Vector3.new(7.101, 6.345, 5.41) },
			{ Color = "#cbb68a", Center = Vector3.new(0.4, 4.85, 0), Size = Vector3.new(0.1, 2.5, 0.1) },
		},
	},
	Trader = {
		Origin = Vector3.new(280, 0, 810),
		Parts = {
			{ Color = "#c39c68", Center = Vector3.new(-0.031, 0.424, -0.278), Size = Vector3.new(3.153, 1, 7.946) },
			{ Color = "#d9b98a", Center = Vector3.new(-0.008, 0.85, 0.007), Size = Vector3.new(2.365, 1.536, 6.354) },
			{ Color = "#c39c68", Center = Vector3.new(-0.87, 5.6, 4.08), Size = Vector3.new(1.214, 1.214, 1.214), Joint = "LidL" },
			{ Color = "#c39c68", Center = Vector3.new(0.87, 5.6, 4.08), Size = Vector3.new(1.214, 1.214, 1.214), Joint = "LidR" },
			{ Color = "#d9b98a", Center = Vector3.new(-0.005, 2.935, 3.084), Size = Vector3.new(2.279, 4.951, 3.429), Joint = "Head" },
			{ Color = "#c98f63", Center = Vector3.new(-0.007, 3.35, 4.772), Size = Vector3.new(0.598, 0.58, 0.58), Joint = "Head" },
			{ Color = "#7a4a2c", Center = Vector3.new(0, 3.103, 4.68), Size = Vector3.new(1.813, 0.428, 0.4), Joint = "Head" },
			{ Color = "#e79a7a", Center = Vector3.new(0.005, 3.25, 4.355), Size = Vector3.new(2.071, 0.448, 0.441), Joint = "Head" },
			{ Color = "#fbf4e2", Center = Vector3.new(0, 5.6, 4), Size = Vector3.new(2.642, 0.902, 0.902), Joint = "Head" },
			{ Color = "#2b2020", Center = Vector3.new(0, 5.6, 4.4), Size = Vector3.new(2.16, 0.46, 0.46), Joint = "Head" },
			{ Color = "#eccb74", Center = Vector3.new(-0.017, 4.696, 3.485), Size = Vector3.new(2.471, 1.046, 2.418), Joint = "Head" },
			{ Color = "#c8442f", Center = Vector3.new(-0.007, 4.618, 3.444), Size = Vector3.new(1.405, 0.385, 1.397), Joint = "Head" },
			{ Color = "#cf5a32", Center = Vector3.new(-0.003, 3.489, -0.851), Size = Vector3.new(4.015, 5.481, 5.499), Joint = "Shell" },
			{ Color = "#9c3d22", Center = Vector3.new(0.003, 3.5, -0.987), Size = Vector3.new(4.882, 5.897, 6.114), Joint = "Shell" },
			{ Color = "#f3dfb2", Center = Vector3.new(0, 4.23, -0.562), Size = Vector3.new(4.704, 6.357, 6.645), Joint = "Shell" },
			{ Color = "#e67845", Center = Vector3.new(0, 4.31, -1.504), Size = Vector3.new(5.022, 4.28, 5.507), Joint = "Shell" },
			{ Color = "#ffc62e", Center = Vector3.new(0, 3.113, -4.06), Size = Vector3.new(2.02, 1.325, 0.84), Joint = "Shell" },
			{ Color = "#d0302c", Center = Vector3.new(-1.754, 2.608, 0.448), Size = Vector3.new(1.401, 0.821, 1.305), Joint = "Shell" },
			{ Color = "#3f54bd", Center = Vector3.new(1.846, 2.611, 0.448), Size = Vector3.new(1.099, 0.725, 1.202), Joint = "Shell" },
			{ Color = "#4c62d0", Center = Vector3.new(1.655, 2.498, 0.448), Size = Vector3.new(1.099, 0.505, 1.189), Joint = "Shell" },
			{ Color = "#2f9c8f", Center = Vector3.new(-0.003, 6.792, -1.01), Size = Vector3.new(3.728, 1.129, 1.169), Joint = "Shell" },
			{ Color = "#fbefd6", Center = Vector3.new(0, 6.8, -0.989), Size = Vector3.new(3.84, 0.71, 0.698), Joint = "Shell" },
			{ Color = "#5f4230", Center = Vector3.new(1.599, 6.046, -2.693), Size = Vector3.new(0.907, 0.824, 0.721), Joint = "Shell" },
			{ Color = "#ffd27a", Center = Vector3.new(1.994, 5.752, -3.001), Size = Vector3.new(0.525, 0.683, 0.536), Joint = "Shell" },
			{ Color = "#4b4446", Center = Vector3.new(2, 6.2, -3), Size = Vector3.new(0.728, 0.25, 0.84), Joint = "Shell" },
			{ Color = "#f6ead2", Center = Vector3.new(-1.178, 6.292, 0.059), Size = Vector3.new(0.523, 0.971, 0.361), Joint = "Shell" },
			{ Color = "#e0452f", Center = Vector3.new(-1.309, 6.834, 0.034), Size = Vector3.new(1.159, 0.661, 1.217), Joint = "Shell" },
			{ Color = "#fff4e0", Center = Vector3.new(-1.462, 7.047, 0.052), Size = Vector3.new(0.58, 0.298, 0.75), Joint = "Shell" },
		},
	},
	Coin = {
		Origin = Vector3.new(350, 0, 810),
		Parts = {
			{ Color = "#d9860a", Center = Vector3.new(0, 0, 0), Size = Vector3.new(1.95, 2, 0.42) },
			{ Color = "#ffbf1f", Center = Vector3.new(0, 0, 0), Size = Vector3.new(1.56, 1.6, 0.36) },
			{ Color = "#ffe67a", Center = Vector3.new(0, 0.025, 0), Size = Vector3.new(1.042, 0.991, 0.5) },
		},
	},
	CoinPouch = {
		Origin = Vector3.new(0, 0, 880),
		Parts = {
			{ Color = "#a5622f", Center = Vector3.new(0, 0.818, 0.036), Size = Vector3.new(2.264, 1.66, 2.261) },
			{ Color = "#7c4522", Center = Vector3.new(0.023, 1.857, 0.006), Size = Vector3.new(1.46, 0.624, 1.422) },
			{ Color = "#f1dcae", Center = Vector3.new(0.059, 1.363, 0.237), Size = Vector3.new(1.095, 0.705, 1.499) },
			{ Color = "#d9860a", Center = Vector3.new(0, 0.72, 1.119), Size = Vector3.new(0.858, 0.889, 0.239) },
			{ Color = "#ffbf1f", Center = Vector3.new(0, 0.72, 1.12), Size = Vector3.new(0.686, 0.716, 0.228) },
			{ Color = "#ffe67a", Center = Vector3.new(0, 0.731, 1.119), Size = Vector3.new(0.458, 0.456, 0.262) },
		},
	},
	CoinSack = {
		Origin = Vector3.new(70, 0, 880),
		Parts = {
			{ Color = "#dcb27a", Center = Vector3.new(0.005, 1.201, -0.01), Size = Vector3.new(3.157, 2.436, 3.281) },
			{ Color = "#b98a52", Center = Vector3.new(0.007, 2.495, -0.024), Size = Vector3.new(2.536, 0.506, 2.659) },
			{ Color = "#ffbf1f", Center = Vector3.new(0.077, 2.692, 0.033), Size = Vector3.new(2.178, 1.44, 2.083) },
			{ Color = "#f1dcae", Center = Vector3.new(0, 2.28, 0), Size = Vector3.new(2.36, 0.19, 2.244) },
			{ Color = "#d9860a", Center = Vector3.new(0.137, 2.977, 0.209), Size = Vector3.new(2.062, 1.02, 1.829) },
			{ Color = "#ffe67a", Center = Vector3.new(0.144, 2.939, 0.153), Size = Vector3.new(1.679, 0.749, 1.615) },
			{ Color = "#c8442f", Center = Vector3.new(0, 1.154, 1.597), Size = Vector3.new(1.426, 1.365, 0.268) },
		},
	},
	ArrowSign = {
		Origin = Vector3.new(140, 0, 880),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(-0.041, 2.957, 0.005), Size = Vector3.new(0.891, 9.004, 0.962), Bark = true },
			{ Color = "#8a5f3f", Center = Vector3.new(-0.005, 7.723, -0.009), Size = Vector3.new(1.319, 0.92, 1.521) },
			{ Color = "#c99a66", Center = Vector3.new(0.9, 6.1, 0), Size = Vector3.new(6.8, 1.7, 1.1) },
			{ Color = "#4b4446", Center = Vector3.new(-2.1, 6.1, 0), Size = Vector3.new(0.238, 1.438, 1.338) },
			{ Color = "#6f8f3c", Center = Vector3.new(-1.668, 6.992, 0.004), Size = Vector3.new(2.09, 0.482, 1.046) },
			{ Color = "#8b8f92", Center = Vector3.new(0.067, 0.053, -0.08), Size = Vector3.new(2.657, 0.735, 2.468) },
			{ Color = "#efe3cb", Center = Vector3.new(-0.901, 0.502, -0.602), Size = Vector3.new(0.386, 1.297, 0.395) },
			{ Color = "#d8583a", Center = Vector3.new(-0.888, 1.281, -0.605), Size = Vector3.new(1.433, 0.604, 1.454) },
			{ Color = "#fff4e0", Center = Vector3.new(-0.836, 1.516, -0.576), Size = Vector3.new(0.905, 0.262, 0.93) },
		},
	},
	ZoneGate = {
		Origin = Vector3.new(210, 0, 880),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(-0.018, 6.28, 0.03), Size = Vector3.new(24.125, 16.801, 1.968), Bark = true },
			{ Color = "#8b8f92", Center = Vector3.new(0.111, 0.305, -0.2), Size = Vector3.new(24.063, 1.724, 4.164) },
			{ Color = "#3fa0a0", Center = Vector3.new(0, 11.3, 0), Size = Vector3.new(18, 4.6, 1.82) },
			{ Color = "#cbb68a", Center = Vector3.new(0, 13.2, 0.009), Size = Vector3.new(9.372, 1, 0.163) },
			{ Color = "#c99a66", Center = Vector3.new(0.002, 11.416, 0.011), Size = Vector3.new(12.713, 3.386, 0.503) },
			{ Color = "#8a5f3f", Center = Vector3.new(-0.011, 11.42, -0.007), Size = Vector3.new(13.067, 3.737, 0.832) },
			{ Color = "#6f8f3c", Center = Vector3.new(1.331, 14.614, 0.058), Size = Vector3.new(18.645, 1.661, 2.76) },
		},
	},
	Twigs = {
		Origin = Vector3.new(280, 0, 880),
		Parts = {
			{ Color = "#6e4c3b", Center = Vector3.new(-0.847, 0.193, -0.128), Size = Vector3.new(4.494, 0.484, 5.454), Bark = true },
		},
	},
	Pebbles = {
		Origin = Vector3.new(350, 0, 880),
		Parts = {
			{ Color = "#8b8f92", Center = Vector3.new(0.765, 0.209, -0.236), Size = Vector3.new(2.92, 0.886, 4.403) },
		},
	},
	Pinecones = {
		Origin = Vector3.new(0, 0, 950),
		Parts = {
			{ Color = "#936344", Center = Vector3.new(0.307, 0.476, 0.04), Size = Vector3.new(3.553, 1.299, 3.602) },
			{ Color = "#7a5238", Center = Vector3.new(0.308, 0.553, 0.125), Size = Vector3.new(3.651, 1.542, 3.526) },
		},
	},
	BerryBush = {
		Origin = Vector3.new(70, 0, 950),
		Parts = {
			{ Color = "#3d7a4a", Center = Vector3.new(0.172, 1.346, -0.444), Size = Vector3.new(6.368, 3.469, 5.529) },
			{ Color = "#3f56b0", Center = Vector3.new(0.024, 1.996, -0.462), Size = Vector3.new(6.255, 2.309, 5.503) },
		},
	},
	Acorn = {
		Origin = Vector3.new(140, 0, 950),
		Parts = {
			{ Color = "#b9793f", Center = Vector3.new(0.011, 0.484, 0.012), Size = Vector3.new(0.909, 1.155, 0.921) },
			{ Color = "#6b4a30", Center = Vector3.new(-0.018, 1.348, 0.019), Size = Vector3.new(1.123, 0.845, 1.091) },
		},
	},
	Squirrel = {
		Origin = Vector3.new(210, 0, 950),
		Parts = {
			{ Color = "#c4622d", Center = Vector3.new(0.002, 1.89, 0.089), Size = Vector3.new(2.493, 3.424, 2.671) },
			{ Color = "#f3dfc0", Center = Vector3.new(0.022, 2.806, -0.278), Size = Vector3.new(1.272, 4.426, 3.918) },
			{ Color = "#2b2020", Center = Vector3.new(0, 2.921, 1.429), Size = Vector3.new(1.26, 0.538, 0.758) },
			{ Color = "#fffaf0", Center = Vector3.new(0, 2.28, 1.45), Size = Vector3.new(0.3, 0.3, 0.1) },
			{ Color = "#a84c22", Center = Vector3.new(0.008, 2.407, -1.046), Size = Vector3.new(2.148, 4.882, 5.317) },
		},
	},
	Stall = {
		Origin = Vector3.new(280, 0, 950),
		Parts = {
			{ Color = "#5f4230", Center = Vector3.new(-0.006, 6.234, 1.11), Size = Vector3.new(11.496, 12.912, 7.026) },
			{ Color = "#c99a66", Center = Vector3.new(1.74, 1.662, 3.442), Size = Vector3.new(14.76, 3.235, 5.152) },
			{ Color = "#a9784a", Center = Vector3.new(-0.001, 1.242, 3.221), Size = Vector3.new(11.305, 1.203, 1.186) },
			{ Color = "#9a6c48", Center = Vector3.new(0.001, 7.494, 2.894), Size = Vector3.new(11.685, 10.083, 3.857) },
			{ Color = "#8a5f3f", Center = Vector3.new(0.124, 5.402, 1.793), Size = Vector3.new(17.822, 10.844, 8.293) },
			{ Color = "#3f7d55", Center = Vector3.new(0.008, 9.744, 1.128), Size = Vector3.new(13.083, 2.326, 6.973) },
			{ Color = "#f1e3c6", Center = Vector3.new(0.093, 6.891, 1.136), Size = Vector3.new(16.295, 10.272, 6.957) },
			{ Color = "#ffc94a", Center = Vector3.new(-1.976, 5.839, 4.219), Size = Vector3.new(8.032, 12.796, 5.912) },
			{ Color = "#c8442f", Center = Vector3.new(1.783, 7.715, 2.573), Size = Vector3.new(14.326, 9.586, 3.693) },
			{ Color = "#fff4e0", Center = Vector3.new(-0.055, 7.934, 2.638), Size = Vector3.new(17.349, 9.248, 3.136) },
			{ Color = "#3b3230", Center = Vector3.new(0, 7.312, 4), Size = Vector3.new(9.952, 2.264, 1.1) },
			{ Color = "#ffd37a", Center = Vector3.new(0, 6.68, 4), Size = Vector3.new(9.692, 0.75, 0.8), Glow = true },
			{ Color = "#c49a6c", Center = Vector3.new(1.98, 3.531, 3.161), Size = Vector3.new(13.249, 1.571, 2.47) },
			{ Color = "#5cc4e0", Center = Vector3.new(4.242, 4.064, 3.407), Size = Vector3.new(2.476, 0.472, 1.784) },
			{ Color = "#ffc428", Center = Vector3.new(4.474, 4.036, 3.476), Size = Vector3.new(1.867, 0.574, 1.648) },
			{ Color = "#f29ac0", Center = Vector3.new(3.558, 4.071, 3.726), Size = Vector3.new(1.068, 0.482, 1.061) },
			{ Color = "#7a2ca0", Center = Vector3.new(6.914, 3.215, 1.922), Size = Vector3.new(1.619, 0.88, 1.733) },
			{ Color = "#e8893a", Center = Vector3.new(-0.609, 4.068, 3.187), Size = Vector3.new(16.953, 2.304, 2.833) },
			{ Color = "#4b4446", Center = Vector3.new(-7.461, 1.15, 3.2), Size = Vector3.new(2.522, 1.4, 2.561) },
			{ Color = "#b99566", Center = Vector3.new(-5.893, 0.941, 5.629), Size = Vector3.new(2.245, 1.977, 2.023) },
		},
	},
	Merchant = {
		Origin = Vector3.new(350, 0, 950),
		Parts = {
			{ Color = "#ecdcbc", Center = Vector3.new(0.016, 2.499, -0.01), Size = Vector3.new(3.991, 5.123, 3.946) },
			{ Color = "#7a4a33", Center = Vector3.new(-0.01, 1.849, 1.507), Size = Vector3.new(3.443, 2.734, 1.193) },
			{ Color = "#5e3726", Center = Vector3.new(0.004, 1.744, 2.023), Size = Vector3.new(1.141, 0.715, 0.299) },
			{ Color = "#93532c", Center = Vector3.new(0.016, 5.921, -0.451), Size = Vector3.new(6.741, 3.595, 6.532), Joint = "Hat" },
			{ Color = "#dcb765", Center = Vector3.new(-0.03, 4.909, -0.308), Size = Vector3.new(6.142, 1.396, 6.016), Joint = "Hat" },
			{ Color = "#6f8f3c", Center = Vector3.new(-1.011, 7.343, -0.349), Size = Vector3.new(2.563, 1.147, 2.786), Joint = "Hat" },
			{ Color = "#86a548", Center = Vector3.new(-1.814, 7.167, 0.415), Size = Vector3.new(1.242, 0.811, 1.266), Joint = "Hat" },
			{ Color = "#f6ead2", Center = Vector3.new(-0.725, 8.107, -0.293), Size = Vector3.new(0.995, 0.983, 0.735), Joint = "Hat" },
			{ Color = "#e8893a", Center = Vector3.new(-0.812, 8.606, -0.438), Size = Vector3.new(1.745, 0.735, 1.394), Joint = "Hat" },
			{ Color = "#2b2020", Center = Vector3.new(0, 4, 1.34), Size = Vector3.new(1.38, 0.34, 0.34), Joint = "Eyes" },
			{ Color = "#d9a441", Center = Vector3.new(0.014, 3.95, 1.514), Size = Vector3.new(1.932, 0.906, 0.142) },
			{ Color = "#f4efe2", Center = Vector3.new(0, 3.278, 1.531), Size = Vector3.new(2.882, 2.896, 1.058) },
			{ Color = "#dcb99a", Center = Vector3.new(0.029, 3.525, 1.63), Size = Vector3.new(0.71, 0.729, 0.767) },
			{ Color = "#e6dfcc", Center = Vector3.new(0, 2.687, 1.412), Size = Vector3.new(1.485, 1.256, 0.647) },
			{ Color = "#e3d1ad", Center = Vector3.new(2.012, 2.888, 0.87), Size = Vector3.new(1.717, 1.07, 1.765), Joint = "ArmR" },
			{ Color = "#e3d1ad", Center = Vector3.new(2.661, 3.341, 1.9), Size = Vector3.new(0.663, 1.668, 1.392), Joint = "ForeR" },
			{ Color = "#ecdcbc", Center = Vector3.new(2.755, 4.2, 2.39), Size = Vector3.new(0.974, 0.993, 0.911), Joint = "ForeR" },
			{ Color = "#ffc94a", Center = Vector3.new(2.8, 4.95, 2.45), Size = Vector3.new(0.961, 1.006, 0.425), Joint = "Item" },
			{ Color = "#e3d1ad", Center = Vector3.new(-2.009, 2.771, 0.743), Size = Vector3.new(1.64, 1.25, 1.608), Joint = "ArmL" },
			{ Color = "#e3d1ad", Center = Vector3.new(-2.535, 2.718, 1.813), Size = Vector3.new(0.834, 1.122, 1.555), Joint = "ForeL" },
			{ Color = "#ecdcbc", Center = Vector3.new(-2.468, 2.943, 2.545), Size = Vector3.new(0.964, 0.986, 0.981), Joint = "ForeL" },
		},
	},
	QuestMaster = {
		Origin = Vector3.new(0, 0, 1020),
		Parts = {
			{ Color = "#7d5a43", Center = Vector3.new(0.014, 2.703, 0.068), Size = Vector3.new(4.871, 5.539, 5.069) },
			{ Color = "#d9b27c", Center = Vector3.new(-0.002, 5.401, 0.021), Size = Vector3.new(3.941, 0.289, 3.849) },
			{ Color = "#a87b4c", Center = Vector3.new(0.029, 5.52, 0), Size = Vector3.new(2.841, 0.087, 2.87) },
			{ Color = "#6a4a37", Center = Vector3.new(-0.007, 2.228, -0.018), Size = Vector3.new(6.164, 4.786, 6.229) },
			{ Color = "#6a4a37", Center = Vector3.new(0.436, 5.896, 0.027), Size = Vector3.new(0.506, 1.115, 0.345), Joint = "Hat" },
			{ Color = "#94bd52", Center = Vector3.new(1.023, 6.444, 0.239), Size = Vector3.new(0.986, 0.628, 1.019), Joint = "Hat" },
			{ Color = "#7fae45", Center = Vector3.new(0.449, 6.789, 0.097), Size = Vector3.new(1.518, 0.945, 1.016), Joint = "Hat" },
			{ Color = "#e8893a", Center = Vector3.new(-0.035, 4.343, 0.926), Size = Vector3.new(4.969, 1.395, 2.117) },
			{ Color = "#fbf4e2", Center = Vector3.new(0, 3.95, 1.42), Size = Vector3.new(2.38, 0.94, 0.94), Joint = "Eyes" },
			{ Color = "#2f2622", Center = Vector3.new(0, 3.88, 1.86), Size = Vector3.new(1.725, 0.4, 0.4), Joint = "Eyes" },
			{ Color = "#cddfb8", Center = Vector3.new(0, 3.125, 1.85), Size = Vector3.new(3.173, 0.593, 0.68) },
			{ Color = "#b9cfa2", Center = Vector3.new(0, 2.879, 1.82), Size = Vector3.new(2.272, 1.062, 0.68) },
			{ Color = "#a9c190", Center = Vector3.new(0, 2.609, 1.79), Size = Vector3.new(1.299, 1.109, 0.68) },
			{ Color = "#2f8f8b", Center = Vector3.new(-0.007, 2.22, 0.027), Size = Vector3.new(4.277, 0.819, 4.164) },
			{ Color = "#27797a", Center = Vector3.new(1.122, 1.326, 1.939), Size = Vector3.new(0.98, 1.788, 0.451) },
			{ Color = "#6a4a37", Center = Vector3.new(2.255, 2.853, 0.838), Size = Vector3.new(1.712, 1.053, 1.385), Joint = "ArmR" },
			{ Color = "#6a4a37", Center = Vector3.new(2.931, 3.304, 1.717), Size = Vector3.new(0.53, 1.817, 1.349), Joint = "ForeR" },
			{ Color = "#7d5a43", Center = Vector3.new(2.913, 4.228, 2.261), Size = Vector3.new(0.808, 0.834, 0.855), Joint = "ForeR" },
			{ Color = "#f1e3c6", Center = Vector3.new(2.947, 4.757, 2.349), Size = Vector3.new(1.813, 0.947, 0.623), Joint = "Item" },
			{ Color = "#c8442f", Center = Vector3.new(2.95, 4.75, 2.35), Size = Vector3.new(0.442, 0.729, 0.68), Joint = "Item" },
			{ Color = "#6a4a37", Center = Vector3.new(-2.172, 2.722, 0.781), Size = Vector3.new(1.665, 1.198, 1.391), Joint = "ArmL" },
			{ Color = "#6a4a37", Center = Vector3.new(-2.71, 2.67, 1.836), Size = Vector3.new(0.773, 1.066, 1.516), Joint = "ForeL" },
			{ Color = "#7d5a43", Center = Vector3.new(-2.563, 2.921, 2.608), Size = Vector3.new(0.883, 0.872, 0.887), Joint = "ForeL" },
		},
	},
	IconStar = {
		Origin = Vector3.new(70, 0, 1020),
		Parts = {
			{ Color = "#ffd23b", Center = Vector3.new(0, 0.179, 0), Size = Vector3.new(3.556, 3.382, 1) },
		},
	},
	IconPack = {
		Origin = Vector3.new(140, 0, 1020),
		Parts = {
			{ Color = "#c8502e", Center = Vector3.new(0, 0, 0), Size = Vector3.new(3.64, 3.94, 1.7) },
			{ Color = "#e0683c", Center = Vector3.new(0, 1.15, 0.05), Size = Vector3.new(3.74, 2.14, 2) },
			{ Color = "#a83f24", Center = Vector3.new(0, -0.5, 0.45), Size = Vector3.new(4.7, 2.6, 1.9) },
			{ Color = "#f0c36a", Center = Vector3.new(0, 0.35, 1.15), Size = Vector3.new(0.628, 1.228, 0.3) },
			{ Color = "#6b3a28", Center = Vector3.new(0, 2.1, -0.1), Size = Vector3.new(1.26, 0.51, 0.4) },
			{ Color = "#7fbf4a", Center = Vector3.new(0.9, 1.9, 0.5), Size = Vector3.new(1.17, 0.45, 0.9) },
		},
	},
	IconBook = {
		Origin = Vector3.new(210, 0, 1020),
		Parts = {
			{ Color = "#2b79c4", Center = Vector3.new(0, 0, 0), Size = Vector3.new(3.26, 4.06, 1.45) },
			{ Color = "#fff3d8", Center = Vector3.new(0.12, 0, 0.25), Size = Vector3.new(2.864, 3.664, 1.3) },
			{ Color = "#1f5d9c", Center = Vector3.new(-1.5, 0, 0), Size = Vector3.new(0.56, 4.06, 1.4) },
			{ Color = "#e8483a", Center = Vector3.new(0.15, 0.45, 0.75), Size = Vector3.new(2, 1.24, 0.5) },
			{ Color = "#ffffff", Center = Vector3.new(0.166, 0.559, 1), Size = Vector3.new(1.073, 0.423, 0.102) },
		},
	},
	IconGlove = {
		Origin = Vector3.new(280, 0, 1020),
		Parts = {
			{ Color = "#e0453a", Center = Vector3.new(0, 0.4, 0), Size = Vector3.new(3.36, 3.2, 2.88) },
			{ Color = "#c93327", Center = Vector3.new(-1.35, 0.1, 0.55), Size = Vector3.new(1.2, 1.725, 1.2) },
			{ Color = "#fff3d8", Center = Vector3.new(0, -1.6, 0), Size = Vector3.new(2.5, 1.35, 1.7) },
			{ Color = "#ffc62e", Center = Vector3.new(0, -1.15, 0), Size = Vector3.new(2.36, 0.46, 1.8) },
		},
	},
	IconBoot = {
		Origin = Vector3.new(350, 0, 1020),
		Parts = {
			{ Color = "#a5673a", Center = Vector3.new(-0.6, 0.8, 0), Size = Vector3.new(1.9, 2.9, 1.4) },
			{ Color = "#b97745", Center = Vector3.new(0.2, -0.6, 0), Size = Vector3.new(3.66, 1.76, 1.5) },
			{ Color = "#4c3226", Center = Vector3.new(0.2, -1.3, 0), Size = Vector3.new(3.492, 0.592, 1.6) },
			{ Color = "#fff3d8", Center = Vector3.new(-0.6, 2, 0), Size = Vector3.new(2.07, 0.92, 1.65) },
			{ Color = "#ffe08a", Center = Vector3.new(-1.796, 0.618, 0.7), Size = Vector3.new(1.507, 1.539, 0.2) },
		},
	},
	IconClover = {
		Origin = Vector3.new(0, 0, 1090),
		Parts = {
			{ Color = "#5cbf46", Center = Vector3.new(0, 0.5, 0), Size = Vector3.new(3.639, 3.639, 0.624) },
			{ Color = "#4dab3a", Center = Vector3.new(0, 0.5, 0), Size = Vector3.new(3.639, 3.639, 0.624) },
			{ Color = "#3c8a30", Center = Vector3.new(0.35, -1.4, -0.1), Size = Vector3.new(0.859, 2.085, 0.3) },
		},
	},
	IconTag = {
		Origin = Vector3.new(70, 0, 1090),
		Parts = {
			{ Color = "#d9860a", Center = Vector3.new(0, 0, 0), Size = Vector3.new(3, 3, 0.42) },
			{ Color = "#ffbf1f", Center = Vector3.new(0, 0, 0), Size = Vector3.new(2.4, 2.4, 0.5) },
			{ Color = "#fff3d8", Center = Vector3.new(0, 0, 0.3), Size = Vector3.new(1.596, 1.596, 0.4) },
		},
	},
	IconLock = {
		Origin = Vector3.new(140, 0, 1090),
		Parts = {
			{ Color = "#b9c3c6", Center = Vector3.new(0, 1.25, 0), Size = Vector3.new(2.2, 1.1, 0.433) },
			{ Color = "#ffc62e", Center = Vector3.new(0, -0.5, 0), Size = Vector3.new(3, 2.5, 1.1) },
			{ Color = "#5a3a10", Center = Vector3.new(0, -0.577, 0.55), Size = Vector3.new(0.624, 1.094, 0.3) },
		},
	},
	IconBerries = {
		Origin = Vector3.new(210, 0, 1090),
		Parts = {
			{ Color = "#4c62d0", Center = Vector3.new(-0.8, -0.4, 0.2), Size = Vector3.new(2, 2, 2) },
			{ Color = "#3f54bd", Center = Vector3.new(0.9, -0.5, 0), Size = Vector3.new(2, 2, 2) },
			{ Color = "#5a72e0", Center = Vector3.new(0.1, 0.7, 0.5), Size = Vector3.new(2, 2, 2) },
			{ Color = "#4fa04a", Center = Vector3.new(-0.6, 1.6, 0), Size = Vector3.new(2.4, 0.4, 1.12) },
			{ Color = "#62b85a", Center = Vector3.new(0.9, 1.5, -0.2), Size = Vector3.new(1.82, 0.35, 0.84) },
		},
	},
	IconSlime = {
		Origin = Vector3.new(280, 0, 1090),
		Parts = {
			{ Color = "#bfe9dc", Center = Vector3.new(0, -0.3, 0), Size = Vector3.new(2.568, 2.1, 2.7) },
			{ Color = "#7ed957", Center = Vector3.new(0.489, -0.162, 0.27), Size = Vector3.new(3.222, 2.855, 2.46) },
			{ Color = "#8a5f3f", Center = Vector3.new(0, 0.95, 0), Size = Vector3.new(2.092, 0.3, 2.2) },
			{ Color = "#a9784a", Center = Vector3.new(0, 1.15, 0), Size = Vector3.new(2.378, 0.25, 2.5) },
			{ Color = "#b6f58f", Center = Vector3.new(-0.115, -0.385, 1.064), Size = Vector3.new(1.61, 1.21, 0.364) },
		},
	},
	IconRod = {
		Origin = Vector3.new(350, 0, 1090),
		Parts = {
			{ Color = "#6b4a30", Center = Vector3.new(-1.617, -1.566, 0), Size = Vector3.new(1.115, 1.18, 0.54) },
			{ Color = "#b98a52", Center = Vector3.new(-0.361, -0.11, 0), Size = Vector3.new(2.101, 2.373, 0.34) },
			{ Color = "#d9b27c", Center = Vector3.new(1.144, 1.443, 0), Size = Vector3.new(1.209, 1.033, 0.22) },
			{ Color = "#c8442f", Center = Vector3.new(-0.965, -0.824, 0), Size = Vector3.new(0.477, 0.472, 0.48) },
			{ Color = "#4b5a5e", Center = Vector3.new(-0.75, -1.1, 0.2), Size = Vector3.new(0.819, 0.84, 0.35) },
			{ Color = "#ffc62e", Center = Vector3.new(-0.75, -1.1, 0.2), Size = Vector3.new(0.39, 0.4, 0.5) },
			{ Color = "#ffffff", Center = Vector3.new(1.75, 0.15, 0), Size = Vector3.new(0.68, 3.501, 0.68) },
			{ Color = "#e23b3b", Center = Vector3.new(1.75, -0.6, 0), Size = Vector3.new(0.72, 0.72, 0.72) },
			{ Color = "#8fa0a5", Center = Vector3.new(1.603, -1.67, 0), Size = Vector3.new(0.349, 0.248, 0.14) },
		},
	},
	IconBigPack = {
		Origin = Vector3.new(0, 0, 1160),
		Parts = {
			{ Color = "#3b8f86", Center = Vector3.new(0, 0, 0), Size = Vector3.new(3.92, 4.22, 1.9) },
			{ Color = "#4fb3a5", Center = Vector3.new(0, 1.25, 0.05), Size = Vector3.new(4.02, 2.22, 2.2) },
			{ Color = "#2a6d67", Center = Vector3.new(0, -0.5, 0.5), Size = Vector3.new(5.08, 2.78, 2.1) },
			{ Color = "#ffc62e", Center = Vector3.new(0, 0.4, 1.25), Size = Vector3.new(0.628, 1.228, 0.3) },
			{ Color = "#e8893a", Center = Vector3.new(0, 2.35, 0), Size = Vector3.new(3.5, 1.046, 1.1) },
			{ Color = "#f3dfb2", Center = Vector3.new(0, 2.35, 0), Size = Vector3.new(2.05, 1.141, 1.2) },
		},
	},
	MushButton = {
		Origin = Vector3.new(70, 0, 1160),
		Parts = {
			{ Color = "#f5ebd6", Center = Vector3.new(0.476, 0.647, 0.104), Size = Vector3.new(2.532, 1.485, 1.697) },
			{ Color = "#e6d3b1", Center = Vector3.new(0.003, 0.983, 0.026), Size = Vector3.new(1.863, 0.34, 1.855) },
			{ Color = "#d8b283", Center = Vector3.new(0.013, 1.832, 0.035), Size = Vector3.new(2.786, 1.278, 2.673) },
			{ Color = "#a67c56", Center = Vector3.new(0, 1.2, 0.025), Size = Vector3.new(2.486, 0.16, 2.46) },
			{ Color = "#e2c096", Center = Vector3.new(1.448, 0.799, 0.533), Size = Vector3.new(1.276, 0.762, 1.181) },
		},
	},
	MushRed = {
		Origin = Vector3.new(140, 0, 1160),
		Parts = {
			{ Color = "#fbf4e8", Center = Vector3.new(0, 1.204, 0.012), Size = Vector3.new(1.357, 2.472, 1.386) },
			{ Color = "#fff8ea", Center = Vector3.new(-0.002, 1.73, 0.021), Size = Vector3.new(1.531, 0.347, 1.432) },
			{ Color = "#e0342c", Center = Vector3.new(-0.005, 2.859, -0.006), Size = Vector3.new(3.344, 1.281, 3.363) },
			{ Color = "#f7e6c8", Center = Vector3.new(-0.002, 2.332, 0.032), Size = Vector3.new(3.124, 0.284, 3.098) },
			{ Color = "#fff4e0", Center = Vector3.new(-0.234, 3.103, -0.092), Size = Vector3.new(2.616, 0.923, 3.044) },
		},
	},
	MushMoss = {
		Origin = Vector3.new(210, 0, 1160),
		Parts = {
			{ Color = "#cdbf96", Center = Vector3.new(0.654, 0.837, 0.225), Size = Vector3.new(2.921, 1.789, 2.027) },
			{ Color = "#5c7a34", Center = Vector3.new(0.389, 1.474, 0.034), Size = Vector3.new(4.742, 1.463, 4.017) },
			{ Color = "#6f9e3c", Center = Vector3.new(0.889, 1.819, 0.186), Size = Vector3.new(3.478, 1.79, 2.353) },
			{ Color = "#86b54a", Center = Vector3.new(0.56, 1.642, 0.189), Size = Vector3.new(4.244, 1.609, 3.303) },
			{ Color = "#5fa04a", Center = Vector3.new(-0.5, 2.743, 0.077), Size = Vector3.new(1.317, 1.014, 0.306) },
		},
	},
	MushIced = {
		Origin = Vector3.new(280, 0, 1160),
		Parts = {
			{ Color = "#cfeef6", Center = Vector3.new(0.019, 1.106, 0.029), Size = Vector3.new(1.277, 2.266, 1.275) },
			{ Color = "#2aa6ee", Center = Vector3.new(-0.008, 2.694, 0.002), Size = Vector3.new(3.249, 1.019, 3.065) },
			{ Color = "#bfe9f7", Center = Vector3.new(0, 2.21, 0.045), Size = Vector3.new(2.93, 0.16, 2.886) },
			{ Color = "#d9f5ff", Center = Vector3.new(0, 1.85, -0.016), Size = Vector3.new(3.223, 0.9, 3.208) },
			{ Color = "#e6faff", Center = Vector3.new(0.006, 3.5, 0.245), Size = Vector3.new(1.511, 1.7, 1.01) },
		},
	},
	MushSnowcap = {
		Origin = Vector3.new(350, 0, 1160),
		Parts = {
			{ Color = "#96bedc", Center = Vector3.new(-0.003, 0.942, 0.006), Size = Vector3.new(1.161, 1.953, 1.156) },
			{ Color = "#7fa9cc", Center = Vector3.new(-0.015, 2.885, 0.018), Size = Vector3.new(3.189, 2.422, 3.309) },
			{ Color = "#f7fcff", Center = Vector3.new(0.051, 1.997, -0.005), Size = Vector3.new(2.828, 4.561, 2.559) },
			{ Color = "#ffffff", Center = Vector3.new(0.166, 4.151, -0.019), Size = Vector3.new(0.893, 0.61, 0.95) },
		},
	},
	MushClick = {
		Origin = Vector3.new(0, 0, 1230),
		Parts = {
			{ Color = "#efe6cf", Center = Vector3.new(-0.018, 1.204, -0.01), Size = Vector3.new(4.066, 2.507, 2.956) },
			{ Color = "#2fa84a", Center = Vector3.new(-0.017, 2.947, 0.043), Size = Vector3.new(4.498, 1.706, 4.523) },
			{ Color = "#cfe3a0", Center = Vector3.new(0, 2.293, -0.002), Size = Vector3.new(4.184, 0.326, 4.176) },
			{ Color = "#d8f0b8", Center = Vector3.new(0.027, 3.509, -0.086), Size = Vector3.new(2.697, 0.759, 2.75) },
			{ Color = "#fff8ea", Center = Vector3.new(0, 1.55, 1.12), Size = Vector3.new(1.506, 0.733, 0.4) },
			{ Color = "#2b2020", Center = Vector3.new(0, 1.228, 1.32), Size = Vector3.new(1.1, 0.924, 0.34) },
			{ Color = "#1f7a34", Center = Vector3.new(-0.004, 1.965, 1.218), Size = Vector3.new(1.532, 0.393, 0.209) },
			{ Color = "#e2d6b8", Center = Vector3.new(0.01, 0.201, 0.945), Size = Vector3.new(2.519, 0.803, 1.367) },
		},
	},
	MushSun = {
		Origin = Vector3.new(70, 0, 1230),
		Parts = {
			{ Color = "#9ccf5a", Center = Vector3.new(-0.013, 1.249, 0.021), Size = Vector3.new(0.982, 2.55, 1.029) },
			{ Color = "#7dbb45", Center = Vector3.new(0.704, 1.001, -0.005), Size = Vector3.new(1.329, 0.727, 0.586) },
			{ Color = "#ffd21f", Center = Vector3.new(0, 2.811, 0.014), Size = Vector3.new(4.143, 2.35, 3.286) },
			{ Color = "#ffb51f", Center = Vector3.new(0, 2.689, 0.186), Size = Vector3.new(4.143, 2.35, 3.286) },
			{ Color = "#ff9d2e", Center = Vector3.new(0, 2.791, 0.129), Size = Vector3.new(2.242, 1.663, 2.104) },
			{ Color = "#ffe27a", Center = Vector3.new(0.009, 2.941, 0.265), Size = Vector3.new(1.986, 1.324, 1.691) },
		},
	},
	MushRainbow = {
		Origin = Vector3.new(140, 0, 1230),
		Parts = {
			{ Color = "#fff4e4", Center = Vector3.new(0.009, 2.026, 0), Size = Vector3.new(1.232, 4.131, 1.305) },
			{ Color = "#a758e0", Center = Vector3.new(0, 1.574, 0.002), Size = Vector3.new(3.471, 0.53, 3.491) },
			{ Color = "#3d95dc", Center = Vector3.new(-0.004, 1.9, 0.01), Size = Vector3.new(3.017, 0.537, 3.036) },
			{ Color = "#35c2b0", Center = Vector3.new(-0.001, 2.232, 0.008), Size = Vector3.new(2.611, 0.533, 2.559) },
			{ Color = "#5fc24a", Center = Vector3.new(0, 2.559, -0.005), Size = Vector3.new(2.105, 0.536, 2.101) },
			{ Color = "#ffd21f", Center = Vector3.new(0.003, 2.889, -0.013), Size = Vector3.new(1.682, 0.536, 1.656) },
			{ Color = "#ff8a2e", Center = Vector3.new(-0.007, 3.222, -0.01), Size = Vector3.new(1.194, 0.528, 1.201) },
			{ Color = "#ee4256", Center = Vector3.new(-0.006, 3.55, 0), Size = Vector3.new(0.737, 0.54, 0.715) },
			{ Color = "#ffffff", Center = Vector3.new(-0.002, 0.296, 0.292), Size = Vector3.new(4.109, 0.85, 1.011) },
		},
	},
	MushGolden = {
		Origin = Vector3.new(210, 0, 1230),
		Parts = {
			{ Color = "#ffc428", Center = Vector3.new(-0.008, 1.578, -0.039), Size = Vector3.new(3.634, 3.354, 3.415) },
			{ Color = "#e39a14", Center = Vector3.new(0.03, 2.03, 0), Size = Vector3.new(3.057, 1.716, 3.087) },
			{ Color = "#ffd75e", Center = Vector3.new(-0.001, 3.162, 0.051), Size = Vector3.new(4.163, 0.526, 4.088) },
			{ Color = "#fff3b8", Center = Vector3.new(-0.025, 3.095, 0.375), Size = Vector3.new(4.137, 2.13, 0.437), Joint = "Float1", Glow = true },
			{ Color = "#fff3b8", Center = Vector3.new(0.211, 3.025, 0.4), Size = Vector3.new(3.843, 2.55, 0.22), Joint = "Float2", Glow = true },
			{ Color = "#fff3b8", Center = Vector3.new(0.3, 4.35, 0.2), Size = Vector3.new(0.33, 0.6, 0.33), Joint = "Float3", Glow = true },
		},
	},
	MushCactus = {
		Origin = Vector3.new(280, 0, 1230),
		Parts = {
			{ Color = "#5f9c52", Center = Vector3.new(0.104, 1.05, 0), Size = Vector3.new(3.111, 2.532, 1.741) },
			{ Color = "#fff3cf", Center = Vector3.new(0, 1.757, 0.039), Size = Vector3.new(1.812, 2.971, 1.975) },
			{ Color = "#e8628c", Center = Vector3.new(0, 2.838, 0.059), Size = Vector3.new(2.834, 0.924, 2.854) },
			{ Color = "#ffc4d6", Center = Vector3.new(0, 2.41, 0.027), Size = Vector3.new(2.67, 0.16, 2.643) },
			{ Color = "#ffd21f", Center = Vector3.new(0.001, 3.42, 0.001), Size = Vector3.new(1.09, 0.263, 0.979) },
			{ Color = "#ff8a2e", Center = Vector3.new(0, 3.48, 0), Size = Vector3.new(0.36, 0.36, 0.36) },
		},
	},
	MushCrystal = {
		Origin = Vector3.new(350, 0, 1230),
		Parts = {
			{ Color = "#c6ecf4", Center = Vector3.new(0, 1, 0.053), Size = Vector3.new(1.046, 2, 0.995) },
			{ Color = "#78d6e8", Center = Vector3.new(0.045, 3, -0.011), Size = Vector3.new(3.398, 2.7, 2.022) },
			{ Color = "#a8ecf6", Center = Vector3.new(-0.151, 1.406, 0.217), Size = Vector3.new(3.423, 3.526, 1.826) },
			{ Color = "#5bbcdc", Center = Vector3.new(-0.195, 2.45, 0.127), Size = Vector3.new(1.462, 0.85, 3.166) },
			{ Color = "#c9a8f0", Center = Vector3.new(-0.257, 2.6, -0.148), Size = Vector3.new(1.588, 1.116, 3.548) },
		},
	},
	MushBog = {
		Origin = Vector3.new(0, 0, 1300),
		Parts = {
			{ Color = "#969668", Center = Vector3.new(0.088, 1.082, 0.048), Size = Vector3.new(1.129, 2.64, 1.061) },
			{ Color = "#625430", Center = Vector3.new(0.08, 2.456, -0.019), Size = Vector3.new(3.03, 2.446, 3.108) },
			{ Color = "#8c9a4a", Center = Vector3.new(-0.118, 3.04, -0.029), Size = Vector3.new(1.812, 0.689, 2.05) },
			{ Color = "#7d8a3c", Center = Vector3.new(0.157, 1.212, 0), Size = Vector3.new(3.174, 1.291, 3.235) },
			{ Color = "#5c6b3a", Center = Vector3.new(-0.008, 0.025, 0.058), Size = Vector3.new(3.625, 0.208, 3.501) },
			{ Color = "#8fa352", Center = Vector3.new(0.08, 0.14, 0.92), Size = Vector3.new(2.56, 0.52, 0.96) },
		},
	},
	MushToxic = {
		Origin = Vector3.new(70, 0, 1300),
		Parts = {
			{ Color = "#5c4878", Center = Vector3.new(-0.039, 0.993, 0.047), Size = Vector3.new(1.309, 2.055, 1.294) },
			{ Color = "#7d63a0", Center = Vector3.new(0.023, 1.48, 0.01), Size = Vector3.new(1.47, 0.346, 1.439) },
			{ Color = "#6d4f96", Center = Vector3.new(0.005, 2.779, -0.06), Size = Vector3.new(3.321, 2.334, 3.513) },
			{ Color = "#aaf028", Center = Vector3.new(0.03, 1.865, -0.058), Size = Vector3.new(2.86, 3.529, 2.881), Glow = true },
			{ Color = "#aaf028", Center = Vector3.new(-0.005, 0.928, 0), Size = Vector3.new(3.431, 2.016, 3.475) },
		},
	},
	MushKing = {
		Origin = Vector3.new(140, 0, 1300),
		Parts = {
			{ Color = "#ecd6a0", Center = Vector3.new(-0.022, 1.301, -0.009), Size = Vector3.new(2.765, 2.685, 2.851) },
			{ Color = "#c8283c", Center = Vector3.new(0.026, 1.097, -0.354), Size = Vector3.new(4.15, 2.29, 3.438) },
			{ Color = "#fff8ea", Center = Vector3.new(0, 1.167, 0.078), Size = Vector3.new(2.82, 2.216, 2.906) },
			{ Color = "#7a2ca0", Center = Vector3.new(-0.015, 3.174, -0.006), Size = Vector3.new(4.327, 1.37, 4.523) },
			{ Color = "#d9b6ec", Center = Vector3.new(0, 2.5, 0), Size = Vector3.new(4.092, 0.16, 4.092) },
			{ Color = "#ffc62e", Center = Vector3.new(-0.028, 3.482, 0.062), Size = Vector3.new(3.121, 0.521, 3.437) },
			{ Color = "#ffc62e", Center = Vector3.new(0, 4.425, 0), Size = Vector3.new(2.069, 1.25, 2.067), Joint = "Crown" },
			{ Color = "#e23b4e", Center = Vector3.new(0, 5.1, 0), Size = Vector3.new(1.828, 0.32, 1.826), Joint = "Crown" },
			{ Color = "#2b2020", Center = Vector3.new(0, 1.473, 1.23), Size = Vector3.new(0.99, 0.306, 0.306) },
			{ Color = "#7a5a2e", Center = Vector3.new(0, 1.874, 1.14), Size = Vector3.new(1.395, 0.343, 0.199) },
		},
	},
	MushBlossom = {
		Origin = Vector3.new(210, 0, 1300),
		Parts = {
			{ Color = "#ffeef2", Center = Vector3.new(-0.023, 1.158, -0.023), Size = Vector3.new(1.065, 2.345, 1.081) },
			{ Color = "#8fce72", Center = Vector3.new(-0.593, 0.896, 0.1), Size = Vector3.new(1.096, 0.6, 0.593) },
			{ Color = "#f58fb4", Center = Vector3.new(-0.009, 2.322, -0.014), Size = Vector3.new(3.753, 1.171, 3.679) },
			{ Color = "#ffc6da", Center = Vector3.new(-0.003, 2.92, 0.201), Size = Vector3.new(2.42, 1.051, 2.299) },
			{ Color = "#ffd75e", Center = Vector3.new(-0.002, 2.927, 0.164), Size = Vector3.new(0.808, 0.516, 0.787) },
			{ Color = "#fff3cf", Center = Vector3.new(0, 3.205, 0.285), Size = Vector3.new(1.005, 0.704, 0.987) },
			{ Color = "#ff9d2e", Center = Vector3.new(0, 3.438, 0.298), Size = Vector3.new(1.13, 0.442, 1.112) },
			{ Color = "#ffb3cc", Center = Vector3.new(0.042, 0.892, 0.506), Size = Vector3.new(3.641, 2.05, 0.837) },
		},
	},
	MushAsh = {
		Origin = Vector3.new(280, 0, 1300),
		Parts = {
			{ Color = "#8c878c", Center = Vector3.new(0, 1.024, 0.031), Size = Vector3.new(1.325, 2.219, 1.412) },
			{ Color = "#45434a", Center = Vector3.new(0.007, 1.54, 0.026), Size = Vector3.new(3.384, 3.334, 3.336) },
			{ Color = "#ff7a2e", Center = Vector3.new(-0.006, 2.426, -0.002), Size = Vector3.new(2.639, 0.971, 2.597), Glow = true },
			{ Color = "#38363c", Center = Vector3.new(0.036, 2.762, 0.023), Size = Vector3.new(2.982, 0.643, 2.595) },
			{ Color = "#5a575e", Center = Vector3.new(-0.029, 2.74, 0.242), Size = Vector3.new(2.583, 0.627, 2.246) },
			{ Color = "#ff8a3d", Center = Vector3.new(-0.183, 3.667, 0.333), Size = Vector3.new(1.788, 0.288, 0.288), Joint = "Float3", Glow = true },
			{ Color = "#ff8a3d", Center = Vector3.new(-0.4, 4.2, 0), Size = Vector3.new(0.17, 0.17, 0.17), Joint = "Float1", Glow = true },
			{ Color = "#ff8a3d", Center = Vector3.new(1, 4.4, 0.1), Size = Vector3.new(0.136, 0.136, 0.136), Joint = "Float2", Glow = true },
			{ Color = "#6b666c", Center = Vector3.new(0.06, 0.041, 0.059), Size = Vector3.new(2.988, 0.251, 2.98) },
		},
	},
	MushLava = {
		Origin = Vector3.new(350, 0, 1300),
		Parts = {
			{ Color = "#3a2e30", Center = Vector3.new(0.038, 0.845, 0.011), Size = Vector3.new(1.931, 1.817, 1.819) },
			{ Color = "#ff6a18", Center = Vector3.new(-0.124, 1.915, 0.017), Size = Vector3.new(3.37, 3.449, 3.306), Glow = true },
			{ Color = "#4a3a3c", Center = Vector3.new(-0.007, 2.502, -0.013), Size = Vector3.new(3.707, 2.28, 3.546) },
			{ Color = "#ffb52e", Center = Vector3.new(0, 3.35, 0.019), Size = Vector3.new(1.222, 0.3, 1.203), Glow = true },
			{ Color = "#ff8a2e", Center = Vector3.new(-0.128, 2.003, 0.02), Size = Vector3.new(3.561, 0.706, 3.489) },
			{ Color = "#ffb52e", Center = Vector3.new(0.507, 4.1, 0.052), Size = Vector3.new(0.961, 0.373, 0.47), Joint = "Float1", Glow = true },
			{ Color = "#ffb52e", Center = Vector3.new(-0.402, 4.503, 0.1), Size = Vector3.new(0.254, 0.245, 0.247), Joint = "Float2", Glow = true },
			{ Color = "#ffb52e", Center = Vector3.new(0.553, 4.6, 0.003), Size = Vector3.new(0.213, 0.211, 0.2), Joint = "Float3", Glow = true },
		},
	},
	MushVoid = {
		Origin = Vector3.new(0, 0, 1370),
		Parts = {
			{ Color = "#6d55a6", Center = Vector3.new(0.007, 0.759, 0.018), Size = Vector3.new(1.214, 1.555, 1.225) },
			{ Color = "#b69cff", Center = Vector3.new(-0.026, 2.597, 0.066), Size = Vector3.new(1.22, 2.134, 1.176), Glow = true },
			{ Color = "#2c1c4e", Center = Vector3.new(-0.001, 3.12, 0.045), Size = Vector3.new(3.691, 1.676, 3.708) },
			{ Color = "#b69cff", Center = Vector3.new(0, 2.9, 0), Size = Vector3.new(4.089, 1.818, 3.978), Joint = "Spin", Glow = true },
			{ Color = "#4a3480", Center = Vector3.new(0.149, 2.891, 0.043), Size = Vector3.new(3.896, 1.379, 3.328), Joint = "Spin" },
		},
	},
	MushStar = {
		Origin = Vector3.new(70, 0, 1370),
		Parts = {
			{ Color = "#f0f0ff", Center = Vector3.new(0.006, 1.16, -0.014), Size = Vector3.new(1.185, 2.339, 1.218) },
			{ Color = "#c9d2ff", Center = Vector3.new(0.009, 1.63, 0.02), Size = Vector3.new(1.331, 0.355, 1.359) },
			{ Color = "#8d9fff", Center = Vector3.new(0, 2.839, -0.178), Size = Vector3.new(4.032, 2.376, 3.605) },
			{ Color = "#fff2ae", Center = Vector3.new(0, 3.218, 0.138), Size = Vector3.new(2.32, 1.42, 2.08), Glow = true },
			{ Color = "#fff2ae", Center = Vector3.new(0.217, 2.709, 0.294), Size = Vector3.new(4.131, 3.28, 1.018), Joint = "Float2", Glow = true },
			{ Color = "#fff2ae", Center = Vector3.new(-0.153, 2.471, 0.35), Size = Vector3.new(4.11, 3.041, 0.712), Joint = "Float3", Glow = true },
			{ Color = "#fff2ae", Center = Vector3.new(0.367, 4.502, 0.004), Size = Vector3.new(0.67, 0.703, 0.405), Joint = "Float1", Glow = true },
		},
	},
	MushHoney = {
		Origin = Vector3.new(140, 0, 1370),
		Parts = {
			{ Color = "#7d5a43", Center = Vector3.new(0.021, 0.451, 0.008), Size = Vector3.new(2.636, 1.051, 2.611) },
			{ Color = "#d9b27c", Center = Vector3.new(0.002, 0.947, -0.005), Size = Vector3.new(1.936, 0.107, 2.055) },
			{ Color = "#b98a52", Center = Vector3.new(-0.001, 0.976, 0.02), Size = Vector3.new(1.111, 0.123, 1.085) },
			{ Color = "#f3dfb2", Center = Vector3.new(0.039, 1.624, 0.022), Size = Vector3.new(2.246, 1.61, 1.911) },
			{ Color = "#e8a53a", Center = Vector3.new(0.016, 1.65, 0.018), Size = Vector3.new(3.187, 2.783, 2.566) },
			{ Color = "#ffd27a", Center = Vector3.new(0.02, 2.525, 0.008), Size = Vector3.new(2.503, 1.385, 1.771) },
		},
	},
	MushMorel = {
		Origin = Vector3.new(210, 0, 1370),
		Parts = {
			{ Color = "#f0e0bd", Center = Vector3.new(0.011, 0.754, -0.005), Size = Vector3.new(1.488, 1.562, 1.447) },
			{ Color = "#6e4a2c", Center = Vector3.new(0.017, 2.481, -0.008), Size = Vector3.new(1.976, 2.517, 1.985) },
			{ Color = "#b98452", Center = Vector3.new(0, 2.432, 0), Size = Vector3.new(2.238, 2.309, 2.238) },
		},
	},
	MushIgloo = {
		Origin = Vector3.new(280, 0, 1370),
		Parts = {
			{ Color = "#d6e8f2", Center = Vector3.new(0.002, 0.549, 0.029), Size = Vector3.new(1.544, 1.162, 1.621) },
			{ Color = "#a8cbe4", Center = Vector3.new(0, 1.1, 0), Size = Vector3.new(3.704, 0.28, 3.8) },
			{ Color = "#d3e7f5", Center = Vector3.new(-0.006, 1.912, 0.061), Size = Vector3.new(3.835, 2, 3.918) },
			{ Color = "#eef7fd", Center = Vector3.new(-0.048, 2.067, -0.036), Size = Vector3.new(3.685, 1.684, 3.792) },
			{ Color = "#bcd9ec", Center = Vector3.new(-0.003, 1.83, -0.005), Size = Vector3.new(2.852, 1.417, 2.843) },
			{ Color = "#2f4a63", Center = Vector3.new(0, 1.538, 1.57), Size = Vector3.new(0.828, 0.815, 0.94) },
		},
	},
	MushFrostbell = {
		Origin = Vector3.new(350, 0, 1370),
		Parts = {
			{ Color = "#7fb4d6", Center = Vector3.new(0.121, 1.725, -0.009), Size = Vector3.new(1.805, 3.58, 0.607) },
			{ Color = "#5aa9e6", Center = Vector3.new(1.156, 2.554, 0.032), Size = Vector3.new(2.242, 1.63, 2.284) },
			{ Color = "#e6faff", Center = Vector3.new(0.116, 2.274, 0.066), Size = Vector3.new(2.082, 1.666, 0.212) },
			{ Color = "#e6faff", Center = Vector3.new(0.154, 1.613, 0.03), Size = Vector3.new(2.384, 0.972, 0.46), Glow = true },
			{ Color = "#8cc8f0", Center = Vector3.new(-0.916, 1.728, 0.18), Size = Vector3.new(1.248, 0.953, 1.225) },
			{ Color = "#bfe6f7", Center = Vector3.new(0.012, 0.502, 0.1), Size = Vector3.new(1.969, 1.116, 0.169) },
		},
	},
	MushDune = {
		Origin = Vector3.new(0, 0, 1440),
		Parts = {
			{ Color = "#e8cf9a", Center = Vector3.new(-0.004, 0.804, 0.012), Size = Vector3.new(1.468, 1.668, 1.45) },
			{ Color = "#d9a45a", Center = Vector3.new(0.238, 2.264, 0.07), Size = Vector3.new(3.816, 1.778, 3.706) },
			{ Color = "#edc888", Center = Vector3.new(0.042, 1.104, 0.131), Size = Vector3.new(3.236, 2.321, 3.294) },
			{ Color = "#c98744", Center = Vector3.new(-0.118, 2.282, 0.147), Size = Vector3.new(2.434, 0.574, 2.464) },
			{ Color = "#f2d79f", Center = Vector3.new(-0.156, 2.553, -0.051), Size = Vector3.new(1.683, 0.56, 1.712) },
		},
	},
	MushFossil = {
		Origin = Vector3.new(70, 0, 1440),
		Parts = {
			{ Color = "#cbb894", Center = Vector3.new(-0.042, 0.849, -0.01), Size = Vector3.new(1.484, 1.818, 1.373) },
			{ Color = "#a87b4c", Center = Vector3.new(0.182, 2.888, -0.028), Size = Vector3.new(3.011, 2.622, 1.031) },
			{ Color = "#c49a6c", Center = Vector3.new(0.145, 2.919, -0.054), Size = Vector3.new(2.951, 2.618, 0.993) },
			{ Color = "#f1e6cc", Center = Vector3.new(-0.01, 0.14, 0.611), Size = Vector3.new(2.33, 0.3, 1.118) },
		},
	},
	MushCandy = {
		Origin = Vector3.new(140, 0, 1440),
		Parts = {
			{ Color = "#ffffff", Center = Vector3.new(0, 1.2, 0), Size = Vector3.new(0.4, 2.4, 0.4) },
			{ Color = "#ff5a8a", Center = Vector3.new(0, 1.25, 0), Size = Vector3.new(0.466, 2.3, 0.43) },
			{ Color = "#ff6fa8", Center = Vector3.new(0.004, 2.719, 0.008), Size = Vector3.new(3.289, 1.525, 3.258) },
			{ Color = "#fff6fb", Center = Vector3.new(0.004, 2.719, 0.008), Size = Vector3.new(2.849, 1.525, 2.843) },
			{ Color = "#7ad0ff", Center = Vector3.new(0.004, 1.722, 0.008), Size = Vector3.new(3.289, 3.52, 3.258) },
			{ Color = "#ffd21f", Center = Vector3.new(-0.359, 1.927, 0.362), Size = Vector3.new(1.557, 3.942, 0.955) },
			{ Color = "#9be07a", Center = Vector3.new(0.2, 0.197, 1.05), Size = Vector3.new(0.488, 0.478, 0.476) },
		},
	},
	MushLantern = {
		Origin = Vector3.new(210, 0, 1440),
		Parts = {
			{ Color = "#6a4a8a", Center = Vector3.new(0.02, 1.199, 0.016), Size = Vector3.new(1.012, 2.455, 1.009) },
			{ Color = "#5a3a78", Center = Vector3.new(0, 3.025, 0.016), Size = Vector3.new(1.084, 1.95, 1.067) },
			{ Color = "#ffb84d", Center = Vector3.new(-0.006, 3.024, -0.001), Size = Vector3.new(2.382, 1.669, 2.496), Glow = true },
			{ Color = "#8a4fb8", Center = Vector3.new(0, 3.025, 0), Size = Vector3.new(2.518, 1.726, 2.643) },
			{ Color = "#a758e0", Center = Vector3.new(0.002, 4.252, -0.009), Size = Vector3.new(2.581, 0.603, 2.662) },
			{ Color = "#ffe27a", Center = Vector3.new(1.7, 3.4, 0.3), Size = Vector3.new(0.22, 0.22, 0.22), Joint = "Float1", Glow = true },
			{ Color = "#ffe27a", Center = Vector3.new(-1.6, 2.7, 0.4), Size = Vector3.new(0.22, 0.22, 0.22), Joint = "Float2", Glow = true },
			{ Color = "#ffe27a", Center = Vector3.new(-1.3, 4.3, 0), Size = Vector3.new(0.22, 0.22, 0.22), Joint = "Float3", Glow = true },
		},
	},
	MushEyeball = {
		Origin = Vector3.new(280, 0, 1440),
		Parts = {
			{ Color = "#6f8a4a", Center = Vector3.new(0.004, 0.844, 0.15), Size = Vector3.new(2.504, 1.747, 1.611) },
			{ Color = "#fff4e6", Center = Vector3.new(0, 2.307, 0.103), Size = Vector3.new(2.257, 2.257, 2.258), Joint = "Eye1" },
			{ Color = "#e0452f", Center = Vector3.new(0, 2.3, 1.066), Size = Vector3.new(1.238, 1.238, 0.433), Joint = "Eye1" },
			{ Color = "#1c1c22", Center = Vector3.new(0, 2.3, 1.25), Size = Vector3.new(0.379, 0.828, 0.207), Joint = "Eye1" },
			{ Color = "#8fae52", Center = Vector3.new(-0.002, 2.967, -0.055), Size = Vector3.new(2.831, 1.493, 2.713), Joint = "Eye1" },
			{ Color = "#fff4e6", Center = Vector3.new(1.35, 1.699, 0.197), Size = Vector3.new(0.985, 0.981, 0.982), Joint = "Eye2" },
			{ Color = "#ffb52e", Center = Vector3.new(1.35, 1.7, 0.62), Size = Vector3.new(0.538, 0.538, 0.188), Joint = "Eye2" },
			{ Color = "#1c1c22", Center = Vector3.new(1.35, 1.7, 0.7), Size = Vector3.new(0.165, 0.36, 0.09), Joint = "Eye2" },
			{ Color = "#8fae52", Center = Vector3.new(1.359, 2.005, 0.126), Size = Vector3.new(1.229, 0.653, 1.175), Joint = "Eye2" },
			{ Color = "#fff4e6", Center = Vector3.new(-1.304, 1.996, 0.2), Size = Vector3.new(1.08, 1.081, 1.088), Joint = "Eye3" },
			{ Color = "#3d95dc", Center = Vector3.new(-1.3, 2, 0.662), Size = Vector3.new(0.592, 0.592, 0.207), Joint = "Eye3" },
			{ Color = "#1c1c22", Center = Vector3.new(-1.3, 2, 0.75), Size = Vector3.new(0.182, 0.396, 0.099), Joint = "Eye3" },
			{ Color = "#8fae52", Center = Vector3.new(-1.301, 2.334, 0.121), Size = Vector3.new(1.359, 0.719, 1.291), Joint = "Eye3" },
			{ Color = "#fff4e6", Center = Vector3.new(0.801, 0.948, 0.899), Size = Vector3.new(0.628, 0.626, 0.63), Joint = "Eye4" },
			{ Color = "#a758e0", Center = Vector3.new(0.8, 0.95, 1.169), Size = Vector3.new(0.344, 0.344, 0.12), Joint = "Eye4" },
			{ Color = "#1c1c22", Center = Vector3.new(0.8, 0.95, 1.22), Size = Vector3.new(0.106, 0.23, 0.058), Joint = "Eye4" },
			{ Color = "#8fae52", Center = Vector3.new(0.795, 1.144, 0.848), Size = Vector3.new(0.785, 0.418, 0.753), Joint = "Eye4" },
		},
	},
	MushJelly = {
		Origin = Vector3.new(350, 0, 1440),
		Parts = {
			{ Color = "#6fd6c0", Center = Vector3.new(0.005, 3.292, 0.026), Size = Vector3.new(3.481, 1.424, 3.481) },
			{ Color = "#e8fff4", Center = Vector3.new(0.002, 3.055, 0.005), Size = Vector3.new(1.539, 1.06, 1.482) },
			{ Color = "#c8fff0", Center = Vector3.new(-0.021, 3.628, -0.019), Size = Vector3.new(2.207, 0.399, 2.555) },
			{ Color = "#3fa894", Center = Vector3.new(0, 1.49, -0.011), Size = Vector3.new(3.702, 2.835, 3.699) },
			{ Color = "#ff9ac0", Center = Vector3.new(0.121, 1.363, 0.002), Size = Vector3.new(1.311, 2.549, 1.303) },
		},
	},
	MushHeart = {
		Origin = Vector3.new(0, 0, 1510),
		Parts = {
			{ Color = "#fff0f4", Center = Vector3.new(0.032, 0.944, -0.005), Size = Vector3.new(1.137, 1.962, 1.208) },
			{ Color = "#ee4a78", Center = Vector3.new(0, 3.083, 0.003), Size = Vector3.new(3.968, 3.548, 1.591) },
			{ Color = "#ffc6da", Center = Vector3.new(-1.059, 3.664, 0.681), Size = Vector3.new(0.898, 0.947, 0.18) },
			{ Color = "#ff86aa", Center = Vector3.new(1.95, 4.19, 0.2), Size = Vector3.new(0.741, 0.638, 0.16), Joint = "Float1" },
			{ Color = "#ff86aa", Center = Vector3.new(-2, 4.492, 0.1), Size = Vector3.new(0.593, 0.51, 0.128), Joint = "Float2" },
			{ Color = "#ff86aa", Center = Vector3.new(1.6, 1.593, 0.5), Size = Vector3.new(0.556, 0.479, 0.12), Joint = "Float3" },
		},
	},
	MushButterfly = {
		Origin = Vector3.new(70, 0, 1510),
		Parts = {
			{ Color = "#fbe9f3", Center = Vector3.new(-0.014, 1.051, 0.007), Size = Vector3.new(1.068, 2.16, 1.042) },
			{ Color = "#5a3f7a", Center = Vector3.new(0.229, 2.254, 0.494), Size = Vector3.new(1.257, 0.936, 2.818) },
			{ Color = "#ff9ad0", Center = Vector3.new(-0.948, 2.722, -0.174), Size = Vector3.new(2.074, 1.142, 1.383), Joint = "WingL" },
			{ Color = "#ffd75e", Center = Vector3.new(-1.031, 2.769, -0.192), Size = Vector3.new(1.307, 0.821, 0.829), Joint = "WingL" },
			{ Color = "#a884f0", Center = Vector3.new(-0.517, 2.411, 0.751), Size = Vector3.new(1.163, 0.649, 1.627), Joint = "WingL" },
			{ Color = "#fff6fb", Center = Vector3.new(-0.612, 2.46, 0.952), Size = Vector3.new(0.379, 0.336, 0.392), Joint = "WingL" },
			{ Color = "#ffd75e", Center = Vector3.new(0.401, 2.632, 1.811), Size = Vector3.new(1.046, 0.248, 0.382) },
			{ Color = "#ff9ad0", Center = Vector3.new(0.745, 2.98, -0.574), Size = Vector3.new(1.646, 1.636, 1.454), Joint = "WingR" },
			{ Color = "#ffd75e", Center = Vector3.new(0.754, 3.046, -0.62), Size = Vector3.new(1.027, 1.112, 0.923), Joint = "WingR" },
			{ Color = "#a884f0", Center = Vector3.new(0.718, 2.411, 0.492), Size = Vector3.new(1.611, 0.869, 1.147), Joint = "WingR" },
			{ Color = "#fff6fb", Center = Vector3.new(1.004, 2.473, 0.518), Size = Vector3.new(0.379, 0.349, 0.365), Joint = "WingR" },
		},
	},
	MushObsidian = {
		Origin = Vector3.new(140, 0, 1510),
		Parts = {
			{ Color = "#3a3446", Center = Vector3.new(-0.041, 0.909, 0.078), Size = Vector3.new(1.346, 1.894, 1.363) },
			{ Color = "#262230", Center = Vector3.new(0.162, 2.9, 0.083), Size = Vector3.new(4.315, 3.09, 3.924) },
			{ Color = "#4a4068", Center = Vector3.new(-0.141, 2.686, -0.403), Size = Vector3.new(3.357, 1.839, 2.928) },
			{ Color = "#ff6a18", Center = Vector3.new(0.029, 0.2, 0.725), Size = Vector3.new(1.967, 1.051, 0.71), Glow = true },
		},
	},
	MushPhoenix = {
		Origin = Vector3.new(210, 0, 1510),
		Parts = {
			{ Color = "#ffd9a0", Center = Vector3.new(-0.003, 0.95, 0.002), Size = Vector3.new(1.336, 1.96, 1.415) },
			{ Color = "#e8321e", Center = Vector3.new(0.011, 2.223, 0.062), Size = Vector3.new(4.746, 0.972, 4.695) },
			{ Color = "#ff7a1e", Center = Vector3.new(0.013, 2.628, -0.062), Size = Vector3.new(2.959, 1.375, 2.911), Glow = true },
			{ Color = "#ffc62e", Center = Vector3.new(0.017, 2.985, 0.036), Size = Vector3.new(1.285, 1.664, 1.278), Glow = true },
			{ Color = "#ff7a1e", Center = Vector3.new(0.006, 2.147, -0.006), Size = Vector3.new(1.005, 0.969, 0.997) },
			{ Color = "#ffd75e", Center = Vector3.new(1.3, 3.9, 0.2), Size = Vector3.new(0.182, 0.364, 0.182), Joint = "Float1", Glow = true },
			{ Color = "#ffd75e", Center = Vector3.new(-1.2, 4.2, 0), Size = Vector3.new(0.14, 0.28, 0.14), Joint = "Float2", Glow = true },
			{ Color = "#ffd75e", Center = Vector3.new(0.4, 4.5, 0.1), Size = Vector3.new(0.168, 0.336, 0.168), Joint = "Float3", Glow = true },
		},
	},
	MushMoon = {
		Origin = Vector3.new(280, 0, 1510),
		Parts = {
			{ Color = "#c9c2ec", Center = Vector3.new(-0.007, 0.949, -0.023), Size = Vector3.new(1.139, 1.977, 1.144) },
			{ Color = "#ffe9a8", Center = Vector3.new(-0.117, 3.347, 0), Size = Vector3.new(2.949, 3.512, 1.145) },
			{ Color = "#e8c97a", Center = Vector3.new(-0.57, 3.206, 0.001), Size = Vector3.new(1.194, 2.559, 0.95) },
			{ Color = "#fff6c8", Center = Vector3.new(0.95, 3.656, 0), Size = Vector3.new(1.122, 1.067, 0.38), Glow = true },
			{ Color = "#fff6c8", Center = Vector3.new(0.95, 4.25, 0), Size = Vector3.new(0.04, 0.6, 0.04) },
			{ Color = "#fff6c8", Center = Vector3.new(1.8, 2.631, 0.2), Size = Vector3.new(0.627, 0.596, 0.33), Joint = "Float1", Glow = true },
			{ Color = "#fff6c8", Center = Vector3.new(-1.9, 2.33, 0.2), Size = Vector3.new(0.589, 0.56, 0.33), Joint = "Float2", Glow = true },
			{ Color = "#fff6c8", Center = Vector3.new(1.7, 4.729, 0.2), Size = Vector3.new(0.57, 0.542, 0.33), Joint = "Float3", Glow = true },
		},
	},
	MushPlanet = {
		Origin = Vector3.new(350, 0, 1510),
		Parts = {
			{ Color = "#8a7fd0", Center = Vector3.new(-0.024, 0.899, 0.02), Size = Vector3.new(1.291, 1.84, 1.249) },
			{ Color = "#e88a5a", Center = Vector3.new(0.012, 2.954, -0.002), Size = Vector3.new(2.678, 2.695, 2.671) },
			{ Color = "#ffc48a", Center = Vector3.new(0.001, 2.956, -0.003), Size = Vector3.new(2.74, 2.402, 2.694) },
			{ Color = "#c8603c", Center = Vector3.new(0, 2.95, 0), Size = Vector3.new(2.602, 1.477, 2.689) },
			{ Color = "#f0d9ff", Center = Vector3.new(0, 2.95, 0), Size = Vector3.new(4.387, 2.221, 4.508) },
			{ Color = "#a884f0", Center = Vector3.new(0, 2.95, 0), Size = Vector3.new(5.037, 2.544, 5.177) },
			{ Color = "#d8dcf0", Center = Vector3.new(1.899, 4.298, 0.197), Size = Vector3.new(0.547, 0.519, 0.516), Joint = "Spin" },
			{ Color = "#8fd0e8", Center = Vector3.new(-2.005, 1.901, 0.302), Size = Vector3.new(0.335, 0.345, 0.342), Joint = "Spin" },
		},
	},
	MushYeti = {
		Origin = Vector3.new(0, 0, 1580),
		Parts = {
			{ Color = "#f4f9fc", Center = Vector3.new(-0.029, 1.3, 0.005), Size = Vector3.new(3.627, 2.764, 3.191) },
			{ Color = "#d3e3ee", Center = Vector3.new(0.039, 1.182, -0.049), Size = Vector3.new(4.784, 2.162, 3.102) },
			{ Color = "#7fb8e0", Center = Vector3.new(-0.013, 1.393, 0.735), Size = Vector3.new(5.11, 2.285, 1.308) },
			{ Color = "#fff8ea", Center = Vector3.new(0, 2, 1.32), Size = Vector3.new(1.28, 0.623, 0.34) },
			{ Color = "#2b2020", Center = Vector3.new(0, 1.974, 1.49), Size = Vector3.new(0.936, 0.29, 0.29) },
			{ Color = "#35597a", Center = Vector3.new(-0.006, 2.359, 1.405), Size = Vector3.new(1.314, 0.337, 0.187) },
			{ Color = "#2b3f52", Center = Vector3.new(0, 1.42, 1.4), Size = Vector3.new(0.7, 0.2, 0.14) },
			{ Color = "#ffffff", Center = Vector3.new(0.013, 2.585, 0.187), Size = Vector3.new(2.451, 2.53, 2.806) },
			{ Color = "#8d7a68", Center = Vector3.new(0, 3.986, 0.202), Size = Vector3.new(3.847, 1.55, 0.514) },
			{ Color = "#4f9ad6", Center = Vector3.new(0.046, 3.132, -0.021), Size = Vector3.new(3.841, 1.221, 3.818) },
			{ Color = "#bfe0f4", Center = Vector3.new(0, 2.56, 0.037), Size = Vector3.new(3.59, 0.16, 3.554) },
		},
	},
	MushWitch = {
		Origin = Vector3.new(70, 0, 1580),
		Parts = {
			{ Color = "#9ab86a", Center = Vector3.new(-0.016, 1.194, 0.006), Size = Vector3.new(2.729, 2.508, 2.733) },
			{ Color = "#fff8ea", Center = Vector3.new(0, 1.6, 1), Size = Vector3.new(1.356, 0.66, 0.36) },
			{ Color = "#5a1f7a", Center = Vector3.new(0, 1.573, 1.18), Size = Vector3.new(0.99, 0.306, 0.306) },
			{ Color = "#3f5a24", Center = Vector3.new(-0.002, 1.979, 1.091), Size = Vector3.new(1.397, 0.35, 0.194) },
			{ Color = "#86a558", Center = Vector3.new(0, 1.365, 1.415), Size = Vector3.new(0.416, 0.51, 0.978) },
			{ Color = "#5f7a3a", Center = Vector3.new(0.16, 1.3, 1.65), Size = Vector3.new(0.2, 0.2, 0.2) },
			{ Color = "#2b2020", Center = Vector3.new(0.05, 0.8, 1.28), Size = Vector3.new(0.707, 0.183, 0.12) },
			{ Color = "#3d2a5c", Center = Vector3.new(-0.016, 3.456, -0.01), Size = Vector3.new(4.787, 2.909, 4.793), Joint = "Crown" },
			{ Color = "#4a3470", Center = Vector3.new(0.253, 3.932, -0.12), Size = Vector3.new(1.452, 1.437, 1.441), Joint = "Crown" },
			{ Color = "#8fd12e", Center = Vector3.new(0.026, 2.643, -0.008), Size = Vector3.new(2.552, 0.653, 2.547), Joint = "Crown" },
			{ Color = "#ffc62e", Center = Vector3.new(0.042, 2.788, 1.187), Size = Vector3.new(0.538, 0.552, 0.213), Joint = "Crown" },
			{ Color = "#aaf028", Center = Vector3.new(-0.224, 2.526, -0.031), Size = Vector3.new(3.294, 0.677, 3.482), Joint = "Crown" },
			{ Color = "#2f3338", Center = Vector3.new(1.736, 0.427, 0.861), Size = Vector3.new(1.221, 0.882, 1.205) },
			{ Color = "#aaf028", Center = Vector3.new(1.75, 0.76, 0.863), Size = Vector3.new(0.886, 0.1, 0.873), Glow = true },
			{ Color = "#aaf028", Center = Vector3.new(1.6, 1.25, 0.85), Size = Vector3.new(0.28, 0.28, 0.28), Joint = "Float1", Glow = true },
			{ Color = "#aaf028", Center = Vector3.new(1.95, 1.55, 0.85), Size = Vector3.new(0.2, 0.2, 0.2), Joint = "Float2", Glow = true },
			{ Color = "#aaf028", Center = Vector3.new(1.75, 1.85, 0.85), Size = Vector3.new(0.16, 0.16, 0.16), Joint = "Float3", Glow = true },
		},
	},
	MiniHeart = {
		Origin = Vector3.new(140, 0, 1580),
		Parts = {
			{ Color = "#ff5f8f", Center = Vector3.new(0, -0.019, 0), Size = Vector3.new(1.322, 1.167, 0.32) },
		},
	},
	MiniStar = {
		Origin = Vector3.new(210, 0, 1580),
		Parts = {
			{ Color = "#ffe27a", Center = Vector3.new(0, 0.069, 0), Size = Vector3.new(1.369, 1.302, 0.4), Glow = true },
		},
	},
	MiniFlake = {
		Origin = Vector3.new(280, 0, 1580),
		Parts = {
			{ Color = "#eaf8ff", Center = Vector3.new(0, 0, 0), Size = Vector3.new(0.916, 1, 0.08) },
			{ Color = "#bfe9f7", Center = Vector3.new(0, 0, 0), Size = Vector3.new(0.967, 1.16, 0.24) },
		},
	},
	MiniBee = {
		Origin = Vector3.new(350, 0, 1580),
		Parts = {
			{ Color = "#ffc62e", Center = Vector3.new(0.002, -0.002, -0.001), Size = Vector3.new(0.64, 0.576, 0.859) },
			{ Color = "#2b2020", Center = Vector3.new(0, -0.009, 0.196), Size = Vector3.new(0.59, 0.582, 0.891) },
			{ Color = "#eaf8ff", Center = Vector3.new(0.301, 0.28, 0), Size = Vector3.new(0.64, 0.198, 0.338), Joint = "WingR" },
			{ Color = "#eaf8ff", Center = Vector3.new(-0.301, 0.28, -0.001), Size = Vector3.new(0.644, 0.199, 0.336), Joint = "WingL" },
		},
	},
	MiniPetal = {
		Origin = Vector3.new(0, 0, 1650),
		Parts = {
			{ Color = "#ffb3cc", Center = Vector3.new(-0.002, 0, 0.003), Size = Vector3.new(0.698, 0.121, 1.011) },
		},
	},
	MiniLeaf = {
		Origin = Vector3.new(70, 0, 1650),
		Parts = {
			{ Color = "#86b54a", Center = Vector3.new(0.001, 0, 0.001), Size = Vector3.new(0.448, 0.1, 0.985) },
		},
	},
	MiniButterfly = {
		Origin = Vector3.new(140, 0, 1650),
		Parts = {
			{ Color = "#5a3f7a", Center = Vector3.new(0, -0.008, 0), Size = Vector3.new(0.152, 0.145, 0.7) },
			{ Color = "#ff9ad0", Center = Vector3.new(0.362, 0.03, 0.156), Size = Vector3.new(0.711, 0.058, 0.574), Joint = "WingR" },
			{ Color = "#a884f0", Center = Vector3.new(0.277, 0.03, -0.237), Size = Vector3.new(0.543, 0.043, 0.433), Joint = "WingR" },
			{ Color = "#ff9ad0", Center = Vector3.new(-0.364, 0.03, 0.156), Size = Vector3.new(0.722, 0.058, 0.574), Joint = "WingL" },
			{ Color = "#a884f0", Center = Vector3.new(-0.279, 0.03, -0.237), Size = Vector3.new(0.536, 0.044, 0.431), Joint = "WingL" },
		},
	},
}
