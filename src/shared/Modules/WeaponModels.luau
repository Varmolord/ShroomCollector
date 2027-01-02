-- Zbraně a štíty poskládané z obyčejných dílů, takže nejsou potřeba v balíčku modelů.
-- Rukojeť je v počátku, čepel míří na +Y. Luk střílí na -Z, štít má líc na -Z.
local WeaponModels = {}

local v, rgb = Vector3.new, Color3.fromRGB
local P, M = Enum.PartType, Enum.Material
local WOOD, DARK, BARK = rgb(150, 104, 66), rgb(98, 66, 44), rgb(122, 84, 54)
local STEEL, SHINE, GOLD = rgb(168, 182, 198), rgb(222, 232, 242), rgb(255, 196, 54)
local MOON, NIGHT, STAR = rgb(196, 214, 255), rgb(74, 70, 148), rgb(255, 236, 150)
local STONE, MOSS, LEATHER = rgb(126, 128, 136), rgb(104, 150, 70), rgb(120, 72, 46)

-- { tvar, velikost, střed, natočení ve stupních, barva, materiál }. Bez materiálu hladký plast.
local function box(size, at, turn, color, material)
	return { P.Block, size, at, turn or v(0, 0, 0), color, material }
end
local function rod(length, width, at, turn, color, material)
	-- Válec má osu X, tady se staví nastojato.
	return { P.Cylinder, v(length, width, width), at, (turn or v(0, 0, 0)) + v(0, 0, 90), color, material }
end
local function ball(size, at, color, material)
	return { P.Ball, v(size, size, size), at, v(0, 0, 0), color, material }
end
local function disc(depth, width, at, color, material)
	return { P.Cylinder, v(depth, width, width), at, v(0, 90, 0), color, material }
end

local MODELS = {
	WoodSword = { rod(0.9, 0.24, v(0, 0, 0), nil, LEATHER), box(v(1.1, 0.24, 0.34), v(0, 0.55, 0), nil, DARK), box(v(0.46, 2.6, 0.16), v(0, 1.95, 0), nil, WOOD), box(v(0.33, 0.33, 0.15), v(0, 3.25, 0), v(0, 0, 45), WOOD), box(v(0.1, 2.3, 0.19), v(0, 1.85, 0), nil, rgb(178, 130, 86)) },
	ThornSword = { rod(0.95, 0.25, v(0, 0, 0), nil, rgb(74, 98, 56)), box(v(0.7, 0.26, 0.36), v(0.3, 0.6, 0), v(0, 0, 18), MOSS), box(v(0.7, 0.26, 0.36), v(-0.3, 0.6, 0), v(0, 0, -18), MOSS), box(v(0.5, 2.9, 0.16), v(0, 2.15, 0), nil, STEEL), box(v(0.36, 0.36, 0.15), v(0, 3.6, 0), v(0, 0, 45), STEEL), box(v(0.12, 2.6, 0.2), v(0, 2.05, 0), nil, SHINE), box(v(0.3, 0.3, 0.13), v(0.28, 1.6, 0), v(0, 0, 45), STEEL), box(v(0.3, 0.3, 0.13), v(-0.28, 2.3, 0), v(0, 0, 45), STEEL), box(v(0.3, 0.3, 0.13), v(0.28, 2.9, 0), v(0, 0, 45), STEEL), ball(0.36, v(0, -0.55, 0), MOSS) },
	MoonSword = { rod(1, 0.26, v(0, 0, 0), nil, NIGHT), box(v(1.5, 0.22, 0.36), v(0, 0.62, 0), nil, GOLD), ball(0.44, v(0, 0.64, -0.16), MOON, M.Neon), box(v(0.58, 3.2, 0.17), v(0, 2.35, 0), nil, MOON), box(v(0.41, 0.41, 0.16), v(0, 3.95, 0), v(0, 0, 45), MOON), box(v(0.16, 2.9, 0.21), v(0, 2.25, 0), nil, rgb(236, 244, 255), M.Neon), ball(0.4, v(0, -0.6, 0), GOLD), box(v(0.5, 0.2, 0.3), v(0.82, 0.78, 0), v(0, 0, 50), GOLD), box(v(0.5, 0.2, 0.3), v(-0.82, 0.78, 0), v(0, 0, -50), GOLD) },
	-- Dýka se dává do obou rukou (CombatService.Dress).
	RustyDaggers = { rod(0.8, 0.22, v(0, 0, 0), nil, LEATHER), box(v(0.7, 0.18, 0.3), v(0, 0.48, 0), nil, DARK), box(v(0.34, 1.3, 0.13), v(0, 1.2, 0), nil, rgb(168, 138, 116)), box(v(0.24, 0.24, 0.12), v(0, 1.85, 0), v(0, 0, 45), rgb(168, 138, 116)), box(v(0.1, 1, 0.15), v(0.06, 1.1, 0), nil, rgb(176, 104, 66)), ball(0.28, v(0, -0.48, 0), DARK) },
	FangDaggers = { rod(0.8, 0.23, v(0, 0, 0), nil, rgb(92, 44, 54)), box(v(0.44, 0.2, 0.32), v(0.2, 0.5, 0), v(0, 0, 24), STEEL), box(v(0.44, 0.2, 0.32), v(-0.2, 0.5, 0), v(0, 0, -24), STEEL), box(v(0.36, 0.9, 0.15), v(0.02, 1.05, 0), v(0, 0, -5), rgb(244, 232, 206)), box(v(0.27, 0.8, 0.13), v(0.14, 1.7, 0), v(0, 0, -16), rgb(244, 232, 206)), ball(0.3, v(0, -0.5, 0), STEEL) },
	MoonDaggers = { rod(0.85, 0.24, v(0, 0, 0), nil, NIGHT), box(v(0.95, 0.18, 0.32), v(0, 0.52, 0), nil, GOLD), ball(0.34, v(0, 0.54, -0.12), MOON, M.Neon), box(v(0.4, 1.3, 0.14), v(0, 1.3, 0), nil, MOON), box(v(0.3, 0.7, 0.13), v(0.1, 2.05, 0), v(0, 0, -14), SHINE), box(v(0.1, 1.5, 0.17), v(-0.05, 1.35, 0), nil, SHINE, M.Neon), ball(0.3, v(0, -0.52, 0), GOLD) },
	WoodHammer = { rod(3.2, 0.26, v(0, 0.9, 0), nil, BARK), { P.Cylinder, v(1.9, 1.15, 1.15), v(0, 2.6, 0), v(0, 0, 0), WOOD }, { P.Cylinder, v(0.2, 1.25, 1.25), v(0.72, 2.6, 0), v(0, 0, 0), DARK }, { P.Cylinder, v(0.2, 1.25, 1.25), v(-0.72, 2.6, 0), v(0, 0, 0), DARK } },
	StoneHammer = { rod(3.6, 0.28, v(0, 1, 0), nil, DARK), box(v(2.3, 1.3, 1.3), v(0, 2.95, 0), nil, STONE, M.Slate), box(v(0.6, 1.45, 1.45), v(0, 2.95, 0), nil, LEATHER), box(v(1, 0.3, 1.1), v(0.7, 3.68, 0), nil, MOSS, M.Grass), box(v(0.5, 0.5, 0.5), v(0, 3.75, 0), v(0, 45, 0), STONE, M.Slate) },
	StarHammer = { rod(3.9, 0.28, v(0, 1.1, 0), nil, NIGHT), box(v(2.5, 1.4, 1.4), v(0, 3.2, 0), nil, rgb(92, 88, 172)), box(v(0.3, 1.55, 1.55), v(1.05, 3.2, 0), nil, GOLD), box(v(0.3, 1.55, 1.55), v(-1.05, 3.2, 0), nil, GOLD), ball(0.9, v(0, 3.2, -0.55), STAR, M.Neon), ball(0.9, v(0, 3.2, 0.55), STAR, M.Neon), ball(0.45, v(0, 4.15, 0), STAR, M.Neon), ball(0.4, v(0, -0.95, 0), GOLD) },
	WoodSpear = { rod(5.4, 0.22, v(0, 1.1, 0), nil, BARK), box(v(0.3, 0.8, 0.3), v(0, 3.9, 0), nil, rgb(206, 168, 118)), box(v(0.21, 0.21, 0.28), v(0, 4.32, 0), v(0, 0, 45), rgb(206, 168, 118)), rod(0.3, 0.32, v(0, 3.4, 0), nil, LEATHER) },
	FangSpear = { rod(5.8, 0.23, v(0, 1.2, 0), nil, DARK), box(v(0.42, 1.1, 0.18), v(0, 4.4, 0), nil, rgb(244, 232, 206)), box(v(0.3, 0.3, 0.17), v(0, 4.98, 0), v(0, 0, 45), rgb(244, 232, 206)), rod(0.45, 0.36, v(0, 3.75, 0), nil, rgb(196, 62, 48)), box(v(0.12, 0.8, 0.12), v(0.24, 3.4, 0), v(0, 0, 14), rgb(196, 62, 48)), box(v(0.12, 0.6, 0.12), v(-0.22, 3.45, 0), v(0, 0, -16), rgb(196, 62, 48)) },
	RoyalSpear = { rod(6.2, 0.24, v(0, 1.3, 0), nil, rgb(110, 60, 150)), box(v(0.55, 1.4, 0.18), v(0, 4.95, 0), nil, SHINE), box(v(0.39, 0.39, 0.17), v(0, 5.68, 0), v(0, 0, 45), SHINE), box(v(1.3, 0.2, 0.26), v(0, 4.2, 0), nil, GOLD), box(v(0.2, 0.6, 0.24), v(0.62, 4.45, 0), nil, GOLD), box(v(0.2, 0.6, 0.24), v(-0.62, 4.45, 0), nil, GOLD), ball(0.42, v(0, 4.2, 0), rgb(255, 90, 130), M.Neon), ball(0.36, v(0, -1.85, 0), GOLD) },
	CometStaff = {}, SporeStaff = {}, CrystalStaff = {}, TwigBow = {}, HunterBow = {}, MoonBow = {},
	LidShield = { disc(0.3, 3, v(0, 0, 0), WOOD), disc(0.36, 3.2, v(0, 0, 0.04), DARK), box(v(0.12, 2.8, 0.1), v(-0.7, 0, -0.16), nil, DARK), box(v(0.12, 2.9, 0.1), v(0.05, 0, -0.16), nil, DARK), box(v(0.12, 2.7, 0.1), v(0.8, 0, -0.16), nil, DARK), ball(0.7, v(0, 0, -0.18), STEEL) },
	OakShield = { box(v(2.6, 2.6, 0.32), v(0, 0.35, 0), nil, WOOD), box(v(1.84, 1.84, 0.31), v(0, -0.95, 0), v(0, 0, 45), WOOD), box(v(2.8, 0.3, 0.42), v(0, 1.62, 0), nil, STEEL), box(v(0.35, 3.4, 0.4), v(0, -0.2, 0), nil, STEEL), box(v(2.5, 0.35, 0.4), v(0, 0.3, 0), nil, STEEL), ball(0.8, v(0, 0.3, -0.15), GOLD) },
	KnightShield = { box(v(2.8, 2.8, 0.34), v(0, 0.4, 0), nil, rgb(63, 111, 216)), box(v(1.98, 1.98, 0.33), v(0, -1, 0), v(0, 0, 45), rgb(63, 111, 216)), box(v(3.05, 0.3, 0.46), v(0, 1.78, 0), nil, GOLD), box(v(0.28, 2.9, 0.46), v(1.42, 0.4, 0), nil, GOLD), box(v(0.28, 2.9, 0.46), v(-1.42, 0.4, 0), nil, GOLD), box(v(1.1, 0.7, 0.2), v(0, 0.6, -0.2), nil, rgb(216, 58, 48)), box(v(0.42, 0.8, 0.18), v(0, 0, -0.2), nil, rgb(250, 240, 220)), ball(0.26, v(0.25, 0.72, -0.28), rgb(255, 246, 226)), ball(0.2, v(-0.28, 0.55, -0.28), rgb(255, 246, 226)) },
}
-- Krumpáče a sekery.
local function tool(name, wood, metal, light, trim, glow)
	local shine = glow and M.Neon or nil
	MODELS[name .. "Pickaxe"] = {
		rod(3.4, 0.27, v(0, 0.9, 0), nil, wood), box(v(0.5, 0.6, 0.5), v(0, 2.55, 0), nil, trim), box(v(1.3, 0.42, 0.36), v(0.8, 2.52, 0), v(0, 0, -14), metal), box(v(1.3, 0.42, 0.36), v(-0.8, 2.52, 0), v(0, 0, 14), metal),
		box(v(0.7, 0.26, 0.28), v(1.6, 2.24, 0), v(0, 0, -32), light, shine), box(v(0.7, 0.26, 0.28), v(-1.6, 2.24, 0), v(0, 0, 32), light, shine),
	}
	MODELS[name .. "Axe"] = {
		rod(3.4, 0.27, v(0, 0.9, 0), nil, wood), box(v(0.44, 0.9, 0.44), v(0, 2.2, 0), nil, trim), box(v(0.9, 0.9, 0.24), v(0.6, 2.2, 0), nil, metal), box(v(0.42, 1.5, 0.2), v(1.15, 2.2, 0), nil, metal), box(v(0.16, 1.6, 0.16), v(1.4, 2.2, 0), nil, light, shine),
	}
end
tool("Wood", BARK, STONE, rgb(168, 170, 178), LEATHER)
tool("Stone", DARK, rgb(206, 116, 66), rgb(244, 170, 116), LEATHER)
tool("Moon", NIGHT, MOON, rgb(236, 244, 255), GOLD, true)

-- Hole: dřík s ozdobou nahoře.
local function staff(id, wood, height, top)
	local parts = { rod(height, 0.24, v(0, height / 2 - 1.7, 0), nil, wood) }
	for _, info in ipairs(top(height - 1.7)) do
		table.insert(parts, info)
	end
	MODELS[id] = parts
end
staff("SporeStaff", BARK, 4.6, function(y)
	return { rod(0.5, 0.34, v(0, y + 0.1, 0), nil, rgb(240, 226, 202)), { P.Ball, v(1.5, 0.85, 1.5), v(0, y + 0.55, 0), v(0, 0, 0), rgb(216, 72, 58) }, ball(0.3, v(0.4, y + 0.8, -0.35), rgb(255, 244, 224)), ball(0.26, v(-0.45, y + 0.78, -0.2), rgb(255, 244, 224)), ball(0.28, v(0.05, y + 0.85, 0.45), rgb(255, 244, 224)), ball(0.34, v(0, y + 1.35, 0), rgb(150, 240, 130), M.Neon) }
end)
staff("CrystalStaff", rgb(108, 90, 120), 5, function(y)
	return { box(v(0.7, 1.3, 0.7), v(0, y + 0.7, 0), v(0, 45, 0), rgb(120, 214, 232), M.Neon), box(v(0.35, 0.8, 0.35), v(0.5, y + 0.35, 0), v(0, 20, -28), rgb(170, 236, 246)), box(v(0.35, 0.8, 0.35), v(-0.5, y + 0.35, 0), v(0, 20, 28), rgb(170, 236, 246)), rod(0.3, 0.42, v(0, y - 0.1, 0), nil, GOLD) }
end)
staff("CometStaff", NIGHT, 5.3, function(y)
	local parts = { ball(1.1, v(0, y + 0.85, 0), STAR, M.Neon), rod(0.35, 0.46, v(0, y - 0.05, 0), nil, GOLD) }
	for index = 1, 5 do
		local angle = math.rad(index * 60 + 90) -- kruh kolem hvězdy, nahoře otevřený
		table.insert(parts, box(v(0.24, 0.85, 0.24), v(math.cos(angle) * 0.95, y + 0.85 + math.sin(angle) * 0.95, 0), v(0, 0, index * 60 + 90), GOLD))
	end
	table.insert(parts, ball(0.3, v(0.75, y + 1.75, 0), rgb(255, 130, 200), M.Neon))
	table.insert(parts, ball(0.24, v(-0.8, y + 1.65, 0), rgb(130, 200, 255), M.Neon))
	return parts
end)
-- Luky: oblouk z pěti kousků a tětiva vzadu (kreslí se natažená podle animace).
local function bow(id, color, trim, reach, glow)
	local parts = { rod(0.9, 0.3, v(0, 0, 0), nil, trim) }
	for _, side in ipairs({ 1, -1 }) do
		table.insert(parts, box(v(0.24, reach * 0.5, 0.3), v(0, side * reach * 0.38, 0.12), v(side * 14, 0, 0), color))
		table.insert(parts, box(v(0.2, reach * 0.42, 0.26), v(0, side * reach * 0.78, 0.5), v(side * 38, 0, 0), color))
		table.insert(parts, ball(0.3, v(0, side * reach * 0.95, 0.76), trim, glow and M.Neon or nil))
	end
	table.insert(parts, rod(reach * 1.9, 0.05, v(0, 0, 0.76), nil, rgb(240, 238, 226)))
	MODELS[id] = parts
end
bow("TwigBow", BARK, LEATHER, 1.9)
bow("HunterBow", rgb(110, 134, 72), GOLD, 2.2)
bow("MoonBow", MOON, STAR, 2.45, true)

function WeaponModels.Has(id)
	return MODELS[id] ~= nil
end

-- Kam až zbraň sahá (kvůli stopě za čepelí).
function WeaponModels.Tip(id)
	local top = 0
	for _, info in ipairs(MODELS[id]) do
		top = math.max(top, info[3].Y + math.max(info[2].X, info[2].Y) / 2)
	end
	return top
end

function WeaponModels.Build(id)
	local model = Instance.new("Model")
	model.Name = id
	for _, info in ipairs(MODELS[id]) do
		local part = Instance.new("Part")
		part.Shape, part.Size, part.Color, part.Material = info[1], info[2], info[5], info[6] or M.SmoothPlastic
		part.CFrame = CFrame.new(info[3]) * CFrame.Angles(math.rad(info[4].X), math.rad(info[4].Y), math.rad(info[4].Z))
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		part.Parent = model
	end
	return model
end

return WeaponModels
