-- Postaví celý svět v editoru. Nejdřív naimportuj assets/ShroomPack.glb (File > Import), potom do Command Baru:
-- require(game.ServerStorage.WorldBuilder:Clone()).Build()
-- Jde to pustit opakovaně. Přestaví se jen to, co se od minula změnilo: otisky terénu a lesa jsou v BuildStamp,
-- otisk postaveného světa zůstává v místě (ServerStorage/WorldStamp). Build(true) postaví všechno znovu.
-- Nový import je potřeba, jen když si o něj stavitel řekne.
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

-- Kopie celé složky, aby Studio nepoužilo starší verzi, kterou má v paměti.
local Modules = ReplicatedStorage.Modules:Clone()
local WorldMap = require(Modules.WorldMap)
local Farm = require(Modules.Farm)
local FruitModels = require(Modules.FruitModels)
local Items = require(Modules.Items)
local Traders = require(Modules.Traders)
local TraderRoute = require(Modules.TraderRoute)
local Canopy = require(Modules.Canopy)
local Places = require(Modules.Places)
local Caves = require(Modules.Caves)
local CraftProps = require(Modules.CraftProps)
local Materials = require(Modules.Materials)
local HouseData = require(Modules.HouseData)
local Interiors = require(Modules.Interiors)
local QuestGivers = require(Modules.QuestGivers)
local Spawning = require(Modules.Spawning)
local Manifest = require(ServerStorage.ModelManifest:Clone())
local Wonders = require(Modules.Wonders)
local Pets = require(Modules.Pets)
local Stamp = require(ServerStorage.BuildStamp:Clone())

local WorldBuilder = {}

local M = Enum.Material
local rgb = Color3.fromRGB

---------------------------------------------------------------- modely z importu
-- Kolize, které kopírují tvar: dá se vejít dovnitř nebo projít skrz.
local PRECISE = { GiantFrozen = true, GiantBaobab = true, GiantPrism = true, GiantMangrove = true, GiantWisteria = true, GiantPoplar = true, GiantCharred = true, GiantStar = true, IceArch = true, Hoodoo = true, SeaStack = true, Driftwood = true, CrystalArch = true, Geode = true, Bamboo = true, StoneLantern = true, BlossomGate = true, Windmill = true, Scarecrow = true, BanditTent = true, Basalt = true, FloatIsle = true, Meteor = true, Shipwreck = true, CastleKeep = true, CastleGate = true, CastleWall = true, CastleTowerA = true, CastleTowerB = true, CastleTilt = true, CastleKnight = true, GiantKapokA = true, GiantKapokB = true, GiantFigA = true, GiantFigB = true, GiantTwin = true, BrokenTreeA = true, BrokenTreeB = true, LogPile = true, RockArch = true, RockTower = true, BalancedRock = true, BoulderA = true, BoulderB = true, HollowLogA = true, HollowLogB = true, FallenGiant = true, RootArch = true, OldStump = true, GiantCherry = true, GiantPalmA = true, GiantPalmB = true, GiantCypress = true, GiantSpruceSnow = true, GiantAcacia = true, GiantSaguaro = true, GiantDead = true, BushGrapes = true, BeeHive = true, Tannery = true, Inn = true, Fountain = true, HouseA = true, HouseB = true, HouseC = true, HouseD = true, CapRed = true, CapGold = true, CapBlue = true, GiantOakA = true, GiantOakB = true, GiantOakHollow = true, GiantBeechA = true, GiantBeechB = true, GiantSpruceA = true, GiantSpruceB = true, GiantShroom = true, Arch = true, Cabin = true, Wagon = true, Ruin = true, Well = true, Roots = true, Uprooted = true, Fence = true, GiantOakCross = true, GiantOakStilt = true }

local function near(a, b)
	return math.abs(a - b) <= 0.02 * math.max(a, b)
end

-- V souboru jsou tři stejné krychle: počátek, 100 studů po ose X a 100 po ose Z.
-- Podle nich se pozná poloha, natočení i měřítko importu, takže na jeho nastavení nezáleží.
local function findFrame(parts)
	local cubes = {}
	for _, item in ipairs(parts) do
		if near(item.Size.X, item.Size.Y) and near(item.Size.Y, item.Size.Z) then
			table.insert(cubes, item)
		end
	end
	for _, origin in ipairs(cubes) do
		-- Zkoušejí se jen krychle stejné velikosti, malých krychliček je v balíčku spousta.
		local same = {}
		for _, item in ipairs(cubes) do
			if item ~= origin and near(item.Size.X, origin.Size.X) and near((item.CFrame.Position - origin.CFrame.Position).Magnitude, origin.Size.X * 50) then
				table.insert(same, item)
			end
		end
		for _, first in ipairs(same) do
			for _, second in ipairs(same) do
				if first ~= second then
					local x, z = first.CFrame.Position - origin.CFrame.Position, second.CFrame.Position - origin.CFrame.Position
					local size = origin.Size.X
					if
						near(first.Size.X, size)
						and near(second.Size.X, size)
						and near(x.Magnitude, size * 50)
						and near(z.Magnitude, size * 50)
						and math.abs(x.Unit:Dot(z.Unit)) < 0.02
						and z:Cross(x).Y > 0
					then
						local up = z:Cross(x).Unit
						return CFrame.fromMatrix(origin.CFrame.Position, x.Unit, up, z.Unit), x.Magnitude / 100
					end
				end
			end
		end
	end
	return nil
end

local function collectMeshes(container)
	local parts = {}
	for _, item in ipairs(container:GetDescendants()) do
		if item:IsA("MeshPart") then
			table.insert(parts, item)
		end
	end
	return parts
end

-- Díly z importu roztříděné do krychlí, aby se každý nemusel hledat mezi všemi.
local BUCKET, REACH = 4, 1.5
local function bucketKey(x, y, z)
	return x .. "," .. y .. "," .. z
end

-- Převede naimportovaný soubor na šablony. V souboru nemusí být všechny modely, neúplné se přeskočí.
-- Vrací složku a seznam přeskočených modelů, nebo nil a důvod.
function WorldBuilder.PrepareModels(source)
	local parts = collectMeshes(source)
	local frame, scale = findFrame(parts)
	if not frame then
		return nil, "the orientation cubes are missing"
	end
	local buckets = {}
	for _, item in ipairs(parts) do
		local offset = frame:ToObjectSpace(item.CFrame)
		local at = offset.Position / scale
		local key = bucketKey(math.floor(at.X / BUCKET), math.floor(at.Y / BUCKET), math.floor(at.Z / BUCKET))
		buckets[key] = buckets[key] or {}
		table.insert(buckets[key], { Part = item, Position = at, Rotation = offset.Rotation })
	end
	local function around(at)
		local result = {}
		for x = math.floor((at.X - REACH) / BUCKET), math.floor((at.X + REACH) / BUCKET) do
			for y = math.floor((at.Y - REACH) / BUCKET), math.floor((at.Y + REACH) / BUCKET) do
				for z = math.floor((at.Z - REACH) / BUCKET), math.floor((at.Z + REACH) / BUCKET) do
					for _, candidate in ipairs(buckets[bucketKey(x, y, z)] or {}) do
						table.insert(result, candidate)
					end
				end
			end
		end
		return result
	end

	local folder = Instance.new("Folder")
	folder.Name = "ShroomModels"
	local skipped = {}
	for name, asset in pairs(Manifest) do
		local group = Instance.new("Folder")
		group.Name = name
		group:SetAttribute("Hash", asset.Hash)
		for order, info in ipairs(asset.Parts) do
			local expected = asset.Origin + info.Center
			local best, bestError = nil, REACH
			for _, candidate in ipairs(around(expected)) do
				if candidate.Used then
					continue -- dva díly mohou mít stejné místo i velikost, každý se použije jen jednou
				end
				local distance = (candidate.Position - expected).Magnitude
				if distance < bestError then
					local size = candidate.Rotation:VectorToWorldSpace(candidate.Part.Size / scale)
					local difference = Vector3.new(math.abs(size.X), math.abs(size.Y), math.abs(size.Z)) - info.Size
					local total = distance + difference.Magnitude
					if total < bestError then
						best, bestError = candidate, total
					end
				end
			end
			if not best then
				group:Destroy()
				group = nil
				table.insert(skipped, name)
				break
			end
			best.Used = true
			local template = best.Part:Clone()
			template:ClearAllChildren()
			template.Name = "Part" .. order
			template.Anchored = true
			template.Size = best.Part.Size / scale
			template.Material = M.SmoothPlastic
			template.Color = Color3.fromHex(info.Color)
			template:SetAttribute("Hex", info.Color)
			template:SetAttribute("Leaf", info.Leaf)
			template:SetAttribute("Bark", info.Bark)
			template:SetAttribute("Joint", info.Joint)
			template:SetAttribute("Glow", info.Glow)
			template:SetAttribute("Skin", info.Skin)
			template:SetAttribute("Clear", info.Clear)
			template:SetAttribute("Offset", CFrame.new(best.Position - asset.Origin) * best.Rotation)
			if PRECISE[name] then
				-- Nastavit to jde jen v editoru; když to verze Studia odmítne, zůstane kolize z importu.
				pcall(function()
					template.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
				end)
			end
			template.Parent = group
		end
		if group then
			group.Parent = folder
		end
	end
	return folder, skipped
end

-- Je připravený model stejný jako ten v aktuálním balíčku?
local function isCurrent(name, group)
	local asset = Manifest[name]
	if not group or #group:GetChildren() ~= #asset.Parts then
		return false
	end
	if group:GetAttribute("Hash") then
		return group:GetAttribute("Hash") == asset.Hash
	end
	-- Modely připravené dřív otisk nemají, porovná se poloha a velikost dílů.
	for order, info in ipairs(asset.Parts) do
		local template = group:FindFirstChild("Part" .. order)
		local offset = template and template:GetAttribute("Offset")
		if not offset or template:GetAttribute("Hex") ~= info.Color or (offset.Position - info.Center).Magnitude > 0.1 then
			return false
		end
		local size = offset.Rotation:VectorToWorldSpace(template.Size)
		if (Vector3.new(math.abs(size.X), math.abs(size.Y), math.abs(size.Z)) - info.Size).Magnitude > 0.1 then
			return false
		end
	end
	group:SetAttribute("Hash", asset.Hash)
	return true
end

-- Šablony modelů: co je nové v importu, přidá se k těm, které jsou připravené z minula.
function WorldBuilder.GetModels()
	local ready = ServerStorage:FindFirstChild("ShroomModels")
	for _, place in ipairs({ workspace, ServerStorage, ReplicatedStorage }) do
		for _, item in ipairs(place:GetChildren()) do
			-- Import se pozná podle tří orientačních krychlí, jméno může být jakékoli.
			local fresh = item:IsA("Model") and WorldBuilder.PrepareModels(item)
			if fresh then
				if not ready then
					ready = fresh
					ready.Parent = ServerStorage
				else
					for _, group in ipairs(fresh:GetChildren()) do
						local old = ready:FindFirstChild(group.Name)
						if not isCurrent(group.Name, old) then
							if old then
								old:Destroy()
							end
							group.Parent = ready
						end
					end
				end
				item.Parent = nil
			end
		end
	end
	local missing, small = {}, true
	for name, asset in pairs(Manifest) do
		if not ready or not isCurrent(name, ready:FindFirstChild(name)) then
			table.insert(missing, name)
			small = small and asset.New == true
		end
	end
	if #missing == 0 then
		return ready
	end
	table.sort(missing)
	local shown = table.concat(missing, ", ", 1, math.min(6, #missing)) .. (#missing > 6 and " and " .. #missing - 6 .. " more" or "")
	return nil, "New models are needed: " .. shown .. ". Use File > Import with assets/" .. (small and "ShroomUpdate.glb (the small file is enough)" or "ShroomPack.glb") .. ", wait until it shows up in Workspace and run this again."
end

---------------------------------------------------------------- umístění modelu
local MOSS, SNOW, STONE = "#6f8f3c", "#f2f8fc", "#8b8f92"
local WALK_THROUGH = { SnowBush = true, Agave = true, CoralA = true, CoralB = true, PalmLow = true, GasBulbs = true, Cattail = true, Azalea = true, Wheat = true, Sunflowers = true, EmberFern = true, FrostLily = true, DesertRose = true, Hibiscus = true, EmberLily = true, StarBloom = true, BounceBloom = true, Bromeliad = true, Croton = true, VineMound = true, ElephantEar = true, Heliconia = true, WildOrchid = true, TitanBloom = true, Pitcher = true, SmallStones = true, FernBig = true, FernSmall = true, BushRound = true, BushLow = true, BigLeaf = true, Web = true, CaveTorch = true, Stalactite = true, IceStalactite = true, BushStrawberry = true, ShellPile = true, GlowCaps = true, Daisies = true, Tulips = true, Bells = true, Broadleaf = true, Tuft = true, DryTuft = true, GlowBloom = true, DryBush = true, Tumbleweed = true, Skull = true, Twigs = true, Pebbles = true, Pinecones = true, BerryBush = true, Acorn = true, Squirrel = true, Fern = true, Bush = true, Reeds = true, Lily = true, Bridge = true, Fishery = true }
local NO_SHADOW = { Agave = true, Cattail = true, Wheat = true, EmberFern = true, FrostLily = true, DesertRose = true, Hibiscus = true, EmberLily = true, StarBloom = true, CoralA = true, CoralB = true, SnowBush = true, Bromeliad = true, Heliconia = true, WildOrchid = true, Pitcher = true, SmallStones = true, FernBig = true, FernSmall = true, BigLeaf = true, Web = true, Stalactite = true, IceStalactite = true, CaveTorch = true, BushStrawberry = true, ShellPile = true, GlowCaps = true, Daisies = true, Tulips = true, Bells = true, Broadleaf = true, Tuft = true, DryTuft = true, GlowBloom = true, Twigs = true, Pebbles = true, Pinecones = true, Fern = true, Bush = true, Reeds = true, Lily = true, RockB = true }
local GLOW = { ["#8ff0e0"] = 9, ["#ffd37a"] = 18, ["#ff9a3d"] = 22, ["#74e6ff"] = 13 }

-- Leaves = tři odstíny listí, Bark = kůra, ostatní klíče jsou konkrétní barvy modelu.
-- Zóny bez Leaves nechávají stromům jejich přirozené barvy.
local PALETTES = {
	Forest = {},
	Frost = { [MOSS] = rgb(240, 246, 250) },
	Canyon = { [STONE] = rgb(190, 108, 66) },
	Grove = {
		Leaves = { rgb(128, 92, 178), rgb(158, 108, 196), rgb(66, 138, 150) },
		Bark = rgb(84, 66, 92),
		[MOSS] = rgb(88, 168, 160),
	},
	Swamp = {},
	Beach = { [MOSS] = rgb(196, 190, 140), [STONE] = rgb(204, 190, 164) },
	Kingdom = { Leaves = { rgb(112, 172, 74), rgb(134, 190, 84), rgb(94, 154, 66) } },
	Blossom = { Leaves = { rgb(244, 160, 192), rgb(250, 190, 212), rgb(226, 128, 168) }, [MOSS] = rgb(236, 150, 184) },
	Volcano = { Bark = rgb(52, 46, 48), [MOSS] = rgb(88, 78, 76), [STONE] = rgb(66, 60, 64), ["#c99a66"] = rgb(104, 70, 56) },
	Starfall = {
		Leaves = { rgb(96, 88, 176), rgb(120, 110, 204), rgb(72, 70, 148) },
		Bark = rgb(64, 54, 84),
		[STONE] = rgb(112, 104, 158),
		["#46424c"] = rgb(84, 74, 132),
	},
}
local CAPS = { rgb(216, 88, 58), rgb(232, 137, 58), rgb(217, 79, 126), rgb(196, 62, 48), rgb(127, 91, 184) }
local BIG_CAPS = { rgb(201, 53, 43), rgb(201, 53, 43), rgb(217, 106, 44), rgb(184, 58, 90) }
local GLOWS = { rgb(95, 216, 255), rgb(116, 255, 208), rgb(197, 107, 255), rgb(255, 111, 208) }
local PETALS = { rgb(232, 90, 110), rgb(250, 246, 236), rgb(246, 196, 70), rgb(120, 110, 214), rgb(238, 140, 190), rgb(240, 128, 60) }
local CRYSTALS = { rgb(120, 214, 232), rgb(196, 120, 232), rgb(246, 134, 178) }

local bare = {} -- [šablona] = její kopie bez pracovních atributů
local function create(models, name, cframe, options)
	options = options or {}
	local scale = options.Scale or 1
	local colors = options.Colors or {}
	local model = Instance.new("Model")
	model.Name = name
	for _, template in ipairs(models:FindFirstChild(name):GetChildren()) do
		local hex = template:GetAttribute("Hex")
		local leaf = template:GetAttribute("Leaf")
		local bark = template:GetAttribute("Bark")
		if not (options.NoLeaves and leaf) then
			local offset = template:GetAttribute("Offset")
			-- Kopíruje se předloha, ze které už jsou pracovní atributy pryč.
			local clean = bare[template]
			if not clean then
				clean = template:Clone()
				for _, attribute in ipairs({ "Hex", "Leaf", "Bark", "Offset", "Glow" }) do
					clean:SetAttribute(attribute, nil)
				end
				bare[template] = clean
			end
			local item = clean:Clone()
			-- Oprava dílu bez nového importu: jiný kloub, nebo jiné místo.
			local refit = options.Refit and options.Refit[hex .. " " .. (template:GetAttribute("Joint") or "Body")]
			if refit then
				offset = CFrame.new(refit.Center or offset.Position + (refit.Shift or Vector3.zero)) * offset.Rotation
				item:SetAttribute("Joint", refit.Joint or template:GetAttribute("Joint"))
			end
			item.Size = template.Size * scale
			item.CFrame = cframe * CFrame.new(offset.Position * scale) * offset.Rotation
			item.CanCollide = not WALK_THROUGH[name] and not leaf and hex ~= SNOW
			item.CanTouch = false
			item.CastShadow = not NO_SHADOW[name]
			item.Color = colors[hex] or (leaf and colors.Leaves and colors.Leaves[leaf]) or (bark and colors.Bark) or item.Color
			if options.Shade and leaf then
				item.Color = item.Color:Lerp(options.Shade > 0 and Color3.new(1, 1, 0.8) or Color3.new(0, 0.1, 0.1), math.abs(options.Shade))
			end
			if GLOW[hex] then
				item.Material = M.Neon
				item.CastShadow = false
				local light = Instance.new("PointLight")
				light.Color = item.Color
				light.Range = GLOW[hex]
				light.Parent = item
			elseif template:GetAttribute("Glow") then
				item.Material = M.Neon
				item.CastShadow = false
			elseif name == "Crystal" or name == "IceSpikes" then
				item.Material = M.Glass
				item.Transparency = 0.1
			end
			if item:GetAttribute("Clear") then
				item.Transparency = item:GetAttribute("Clear")
				item.CastShadow = false
			end
			if Traders.IsLoose(item:GetAttribute("Joint")) or refit and refit.Loose then
				item.Transparency = 1 -- na místo ji dá až animace
			end
			item.Parent = model
			model.PrimaryPart = model.PrimaryPart or item
		end
	end
	model.Parent = options.Parent
	return model
end

---------------------------------------------------------------- terén
local RESOLUTION = 4
local BOTTOM = -48
local CHUNK = 64

local COLORS = {
	[M.Grass] = rgb(82, 134, 54),
	[M.LeafyGrass] = rgb(70, 128, 104),
	[M.Ground] = rgb(134, 100, 70),
	[M.Sand] = rgb(218, 184, 126),
	[M.Sandstone] = rgb(196, 112, 66),
	[M.Snow] = rgb(236, 243, 248),
	[M.Rock] = rgb(112, 114, 122),
	[M.Mud] = rgb(104, 104, 62),
	[M.Salt] = rgb(240, 184, 206),
	[M.Basalt] = rgb(66, 60, 64),
	[M.CrackedLava] = rgb(255, 104, 28),
	[M.Slate] = rgb(104, 94, 156),
	[M.Limestone] = rgb(142, 138, 122),
	[M.Glacier] = rgb(150, 178, 200),
	[M.Ice] = rgb(176, 224, 242),
	[M.Asphalt] = rgb(48, 43, 48),
}
local ZONE_GROUND = {
	Forest = M.Grass,
	Frost = M.Snow,
	Canyon = M.Sand,
	Grove = M.LeafyGrass,
	Swamp = M.Mud,
	Beach = M.Sand,
	Kingdom = M.Grass,
	Blossom = M.Salt,
	Volcano = M.Basalt,
	Starfall = M.Slate,
}
local ZONE_CLIFF = { Frost = M.Glacier, Beach = M.Sandstone, Canyon = M.Sandstone, Volcano = M.Basalt, Starfall = M.Slate }

local CRATER = 58
-- Čtyři proudy lávy stékají klikatě z kráteru.
local STREAMS = { 0.4, 1.9, 2.9, 4.6 }
local function isLava(x, z)
	local dx, dz = x - WorldMap.Crater.X, z - WorldMap.Crater.Z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance < CRATER then
		return true
	elseif distance > 330 then
		return false
	end
	local angle = math.atan2(dz, dx) + math.noise(distance / 50, 3.3) * 0.5
	for _, stream in ipairs(STREAMS) do
		local off = (angle - stream + math.pi) % (math.pi * 2) - math.pi
		if math.abs(off) * distance < 8 - distance / 70 then
			return true
		end
	end
	return false
end

function WorldBuilder.SurfaceMaterial(x, z, height, slope)
	local river = WorldMap.RiverInfluence(x, z)
	if river > 0.4 then
		return M.Limestone
	end
	-- Hranice krajin se roztřepí, aby na zemi nebyla vidět rovná čára.
	local zone = WorldMap.ZoneAt(x + math.noise(x / 24, z / 24, 2.5) * 34, z + math.noise(x / 24, z / 24, 9.5) * 34)
	if height < WorldMap.WaterLevel + 2.2 and river < 0.05 then
		return (zone.Id == "Swamp" and M.Mud) or (zone.Id == "Volcano" and M.Basalt) or M.Sand
	end
	local radius = math.sqrt(x * x + z * z)
	if WorldMap.Path(x, z) + math.noise(x / 7, z / 7, 4.5) * 3 < 5 then
		return radius < 34 and M.Cobblestone or M.Ground
	elseif radius < 33 + math.noise(x / 10, z / 10, 6.5) * 5 then
		return M.Cobblestone -- dlážděné náměstí
	elseif WorldMap.InTown(x, z, 20) and WorldMap.Street(x, z) + math.noise(x / 7, z / 7, 4.5) * 2 < 4 then
		return M.Ground
	end
	-- Ušlapaná hlína u Nettiina stolku, tráva by ho schovala.
	local shop = WorldMap.Nettie
	if (x - shop.X - 2) ^ 2 + (z - shop.Z) ^ 2 < 72 then
		return M.Ground
	end
	-- Zoraná pole, tráva by plodiny schovala.
	for _, field in ipairs(Farm.Fields) do
		if math.abs(x - field.X) < 16 and math.abs(z - field.Z) < 7 then
			return M.Ground
		end
	end
	if zone.Id == "Volcano" then
		if isLava(x, z) then
			return M.CrackedLava
		end
		return height > 150 and M.Asphalt or M.Basalt
	end
	if slope > 1.1 then
		return ZONE_CLIFF[zone.Id] or M.Rock
	end
	if zone.Id ~= "Forest" and zone.Id ~= "Kingdom" then
		return ZONE_GROUND[zone.Id]
	end
	-- Holá hlína mezi stromy, ať není celý les jednolitě zelený.
	return zone.Id == "Forest" and math.noise(x / 26, z / 26, 8.5) > 0.2 and M.Ground or M.Grass
end

-- Odkud se kraj dělí na kusy terénu.
local function corner(zone)
	return math.floor((zone.CX - zone.Half) / RESOLUTION) * RESOLUTION, math.floor((zone.CZ - zone.Half) / RESOLUTION) * RESOLUTION
end

-- Klíč kusu terénu, stejný je v otisku (BuildStamp.Terrain).
local function chunkKey(x, z)
	local size = CHUNK * RESOLUTION
	local zone = WorldMap.ZoneAt(x, z)
	local firstX, firstZ = corner(zone)
	return zone.Id .. math.floor((x - firstX) / size) .. "_" .. math.floor((z - firstZ) / size)
end

WorldBuilder.ChunkKey = chunkKey

-- wanted = které kusy se mají zapsat ([klíč] = true), nil = všechny.
local function fillZone(terrain, zone, wanted)
	local size = CHUNK * RESOLUTION
	local firstX, firstZ = corner(zone)
	for startX = firstX, zone.CX + zone.Half - 1, size do
		for startZ = firstZ, zone.CZ + zone.Half - 1, size do
			if wanted and not wanted[chunkKey(startX + 1, startZ + 1)] then
				continue
			end
			local heights, highest, lowest = {}, WorldMap.WaterLevel, math.huge
			for ix = 0, CHUNK + 1 do
				heights[ix] = {}
				for iz = 0, CHUNK + 1 do
					local height = WorldMap.Height(startX + (ix - 0.5) * RESOLUTION, startZ + (iz - 0.5) * RESOLUTION)
					heights[ix][iz] = height
					highest, lowest = math.max(highest, height), math.min(lowest, height)
				end
			end
			-- Nad nejvyšším kopcem v kusu už nic není, zapisuje se jen potřebná výška.
			local levels = math.ceil((highest - BOTTOM) / RESOLUTION) + 1

			-- Hluboko pod povrchem je všude skála, tam se jednotlivé sloupce počítat nemusí.
			local solid = math.max(0, math.floor((lowest - 16 - BOTTOM) / RESOLUTION))
			local materials, occupancy = {}, {}
			for ix = 1, CHUNK do
				materials[ix], occupancy[ix] = {}, {}
				for iy = 1, levels do
					materials[ix][iy], occupancy[ix][iy] = table.create(CHUNK, iy <= solid and M.Rock or M.Air), table.create(CHUNK, iy <= solid and 1 or 0)
				end
				for iz = 1, CHUNK do
					local x, z = startX + (ix - 0.5) * RESOLUTION, startZ + (iz - 0.5) * RESOLUTION
					local height = heights[ix][iz]
					local slope = math.max(
						math.abs(heights[ix + 1][iz] - heights[ix - 1][iz]),
						math.abs(heights[ix][iz + 1] - heights[ix][iz - 1])
					) / (2 * RESOLUTION)
					local surface = WorldBuilder.SurfaceMaterial(x, z, height, slope)
					-- Jezera a řeky v horách jsou zamrzlé a kloužou.
					local frozen = height < WorldMap.WaterLevel and WorldMap.IsFrozen(x, z)
					local top = math.min(levels, math.max(math.ceil((height - BOTTOM) / RESOLUTION), math.ceil((WorldMap.WaterLevel - BOTTOM) / RESOLUTION)))
					for iy = solid + 1, top do
						local bottom = BOTTOM + (iy - 1) * RESOLUTION
						local fill = math.clamp((height - bottom) / RESOLUTION, 0, 1)
						if fill > 0 then
							materials[ix][iy][iz] = height - bottom > 12 and M.Rock or surface
							occupancy[ix][iy][iz] = fill
						elseif bottom < WorldMap.WaterLevel then
							materials[ix][iy][iz] = frozen and bottom + RESOLUTION >= WorldMap.WaterLevel and M.Ice or M.Water
							occupancy[ix][iy][iz] = 1
						end
					end
				end
			end

			local region = Region3.new(Vector3.new(startX, BOTTOM, startZ), Vector3.new(startX + size, BOTTOM + levels * RESOLUTION, startZ + size))
			if wanted then
				-- Nad novým povrchem mohl zůstat kus starého kopce.
				local top = BOTTOM + levels * RESOLUTION
				terrain:FillBlock(CFrame.new(startX + size / 2, top + 250, startZ + size / 2), Vector3.new(size, 500, size), M.Air)
			end
			terrain:WriteVoxels(region, RESOLUTION, materials, occupancy)
			task.wait()
		end
	end
end

function WorldBuilder.FillTerrain(terrain, wanted, region)
	for index, zone in ipairs(WorldMap.Zones) do
		if region and zone.Id ~= region then
			continue
		end
		fillZone(terrain, zone, wanted)
		if not wanted then
			print(string.format("[WorldBuilder] Terrain %d %%, %s", index / #WorldMap.Zones * 100, zone.Name))
		end
	end
end

-- Jeskyně se vytesají do skalních bloků vysoko nad mapou (tvar chodeb popisuje modul Caves).
local CAVE_LOW, CAVE_HIGH = -16, 64
function WorldBuilder.FillCaves(terrain, wanted, region)
	for _, id in ipairs(Caves.Order) do
		if wanted and not wanted[id] or region and Caves.List[id].Zone ~= region then
			continue
		end
		local cave = Caves.List[id]
		local frost = cave.Zone == "Frost"
		local wall, floor = frost and M.Glacier or M.Rock, frost and M.Snow or M.Ground
		local startX, endX, startZ, endZ = math.huge, -math.huge, math.huge, -math.huge
		for _, hall in ipairs(cave.Halls) do
			startX, endX = math.min(startX, hall[1] - hall[3] - 14), math.max(endX, hall[1] + hall[3] + 14)
			startZ, endZ = math.min(startZ, hall[2] - hall[3] - 14), math.max(endZ, hall[2] + hall[3] + 14)
		end
		local function snap(value)
			return math.floor(value / RESOLUTION) * RESOLUTION
		end
		startX, endX, startZ, endZ = snap(startX), snap(endX) + RESOLUTION, snap(startZ), snap(endZ) + RESOLUTION
		local countX, countY, countZ = (endX - startX) / RESOLUTION, (CAVE_HIGH - CAVE_LOW) / RESOLUTION, (endZ - startZ) / RESOLUTION
		local materials, occupancy = {}, {}
		for ix = 1, countX do
			materials[ix], occupancy[ix] = {}, {}
			for iy = 1, countY do
				materials[ix][iy], occupancy[ix][iy] = table.create(countZ, wall), table.create(countZ, 1)
			end
			for iz = 1, countZ do
				local x = cave.Origin.X + startX + (ix - 0.5) * RESOLUTION
				local z = cave.Origin.Z + startZ + (iz - 0.5) * RESOLUTION
				local ceiling = Caves.Ceiling(id, x, z)
				for iy = 1, countY do
					local bottom = CAVE_LOW + (iy - 1) * RESOLUTION
					if bottom < 0 then
						if bottom >= -RESOLUTION * 2 and ceiling > 0 then
							materials[ix][iy][iz] = Caves.IsIce(id, x, z) and M.Ice or floor
						end
					else
						-- Kolik z krychle je ještě pod stropem, a je tedy vzduch.
						local free = math.clamp((ceiling - bottom) / RESOLUTION, 0, 1)
						occupancy[ix][iy][iz] = 1 - free
						if free >= 1 then
							materials[ix][iy][iz] = M.Air
						end
					end
				end
			end
		end
		if wanted then
			terrain:FillBlock(CFrame.new(cave.Origin), Vector3.new(700, 200, 1000), M.Air) -- stará podoba jeskyně
		end
		terrain:WriteVoxels(Region3.new(cave.Origin + Vector3.new(startX, CAVE_LOW, startZ), cave.Origin + Vector3.new(endX, CAVE_HIGH, endZ)), RESOLUTION, materials, occupancy)
		task.wait()
	end
end

---------------------------------------------------------------- plán lesa a dalších krajin
-- Radius = kolik místa kolem sebe potřebuje, Scale = rozsah velikostí.
-- Stromy jsou schválně vždy vyšší než nejvyšší houba, hlídá to i test.
WorldBuilder.Assets = {
	-- Obři z Mosswoodu. Radius je kmen s kořeny, koruny se nad hlavou můžou prolínat.
	GiantOakA = { Radius = 15, Scale = { 0.85, 1.15 }, Tree = true, Reach = 10 },
	GiantOakB = { Radius = 15, Scale = { 0.85, 1.15 }, Tree = true, Reach = 10 },
	GiantOakHollow = { Radius = 16, Scale = { 0.95, 1.15 }, Tree = true, Reach = 10 },
	GiantOakCross = { Radius = 18, Scale = { 0.95, 1.1 }, Tree = true, Reach = 10 }, -- čtyři vchody do jedné síně
	GiantOakStilt = { Radius = 17, Scale = { 0.95, 1.15 }, Tree = true, Reach = 10 }, -- stojí na kořenech, dá se pod ním projít
	GiantBeechA = { Radius = 12, Scale = { 0.85, 1.12 }, Tree = true, Reach = 8 },
	GiantBeechB = { Radius = 12, Scale = { 0.85, 1.12 }, Tree = true, Reach = 8 },
	GiantSpruceA = { Radius = 10, Scale = { 0.8, 1.15 }, Tree = true, Reach = 7 },
	GiantSpruceB = { Radius = 10, Scale = { 0.8, 1.15 }, Tree = true, Reach = 7 },
	GiantKapokA = { Radius = 15, Scale = { 0.85, 1.12 }, Tree = true, Reach = 9 },
	GiantKapokB = { Radius = 15, Scale = { 0.85, 1.12 }, Tree = true, Reach = 9 },
	GiantFigA = { Radius = 17, Scale = { 0.9, 1.2 }, Tree = true, Reach = 9 },
	GiantFigB = { Radius = 17, Scale = { 0.9, 1.2 }, Tree = true, Reach = 9 },
	GiantTwin = { Radius = 15, Scale = { 0.9, 1.15 }, Tree = true, Reach = 9 },
	GiantCherry = { Radius = 14, Scale = { 0.85, 1.15 }, Tree = true, Reach = 9 },
	GiantPalmA = { Radius = 7, Scale = { 0.75, 1.1 }, Tree = true, Reach = 5 },
	GiantPalmB = { Radius = 7, Scale = { 0.75, 1.05 }, Tree = true, Reach = 5 },
	GiantCypress = { Radius = 18, Scale = { 0.8, 1.1 }, Tree = true, Reach = 9 },
	GiantSpruceSnow = { Radius = 10, Scale = { 0.75, 1.1 }, Tree = true, Reach = 7 },
	GiantAcacia = { Radius = 11, Scale = { 0.85, 1.15 }, Tree = true, Reach = 7 },
	GiantSaguaro = { Radius = 8, Scale = { 0.7, 1.15 }, Tree = true, Reach = 5 },
	GiantDead = { Radius = 14, Scale = { 0.8, 1.1 }, Tree = true, Reach = 9 },
	GiantCrystal = { Radius = 7, Scale = { 4, 7 }, Model = "Crystal", Reach = 1 },
	-- Keře s plody. Co na nich roste, říká Spawning.Bushes.
	BushRaspberry = { Radius = 3.4, Scale = { 1, 1.35 } },
	BushBlackberry = { Radius = 3.4, Scale = { 1, 1.35 } },
	BushStrawberry = { Radius = 3, Scale = { 1, 1.3 } },
	BushElderberry = { Radius = 4, Scale = { 1, 1.4 } },
	BushFrostberry = { Radius = 3.4, Scale = { 1, 1.35 } },
	BushPricklyPear = { Radius = 3.4, Scale = { 1, 1.5 } },
	BushSeaGrape = { Radius = 3.6, Scale = { 1, 1.4 } },
	BushGlowberry = { Radius = 3.4, Scale = { 1, 1.4 } },
	BushCranberry = { Radius = 3.4, Scale = { 1.1, 1.5 } },
	BushRosehip = { Radius = 3.4, Scale = { 1, 1.4 } },
	BushGrapes = { Radius = 3.8, Scale = { 1.1, 1.35 } },
	BushEmberberry = { Radius = 3.4, Scale = { 1, 1.4 } },
	BushStarberry = { Radius = 3.4, Scale = { 1, 1.4 } },
	ShellPile = { Radius = 2, Scale = { 0.8, 1.6 } },
	HayBale = { Radius = 4, Scale = { 0.9, 1.2 } },
	-- Velké keře s ovocem. Fruit = co na nich roste, Leaf = vlastní barva listí.
	AppleBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Apple", Leaf = rgb(104, 168, 62) },
	PearBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Pear", Leaf = rgb(118, 160, 78) },
	PlumBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Plum", Leaf = rgb(136, 178, 104) },
	WalnutBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Walnut", Leaf = rgb(92, 146, 58) },
	ChestnutBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Chestnut", Leaf = rgb(122, 150, 60) },
	CherryBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Cherry", Leaf = rgb(74, 140, 64) },
	SnowPearBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "SnowPear", Leaf = rgb(196, 222, 232) },
	FigBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Fig", Leaf = rgb(112, 140, 76) },
	LemonBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Lemon", Leaf = rgb(116, 168, 70) },
	MangoBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Mango", Leaf = rgb(62, 132, 66) },
	OrangeBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Orange", Leaf = rgb(66, 150, 130) },
	PawpawBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Pawpaw", Leaf = rgb(120, 144, 72) },
	PeachBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Peach", Leaf = rgb(255, 196, 176) },
	PomegranateBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Pomegranate", Leaf = rgb(104, 156, 66) },
	DragonfruitBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Dragonfruit", Leaf = rgb(176, 70, 60) },
	StarfruitBush = { Radius = 4.4, Scale = { 1.25, 1.55 }, Model = "BushRound", Fruit = "Starfruit", Leaf = rgb(104, 96, 190) },
	-- Podrost pralesa. Lies = polovina délky kmene, podle které kopíruje sklon země.
	HollowLogA = { Radius = 20, Wide = 6, Scale = { 0.9, 1.15 }, Lies = 20 },
	HollowLogB = { Radius = 14, Wide = 5.4, Scale = { 0.9, 1.2 }, Lies = 13 },
	FallenGiant = { Radius = 27, Wide = 4.4, Scale = { 0.75, 1 }, Lies = 32 },
	RootArch = { Radius = 14, Scale = { 1.35, 1.35 } }, -- jen přes cestu (PathFeatures)
	MossLogA = { Radius = 8, Wide = 1.8, Scale = { 0.9, 1.5 }, Lies = 8 },
	MossLogB = { Radius = 5.5, Wide = 1.4, Scale = { 0.9, 1.5 }, Lies = 5 },
	OldStump = { Radius = 9, Scale = { 0.8, 1.3 } },
	BrokenTreeA = { Radius = 11, Scale = { 0.8, 1.2 }, Reach = 6 }, -- zlomený kmen, který pořád stojí
	BrokenTreeB = { Radius = 11, Scale = { 0.8, 1.2 }, Reach = 6 },
	SplitLog = { Radius = 12, Scale = { 0.9, 1.2 }, Lies = 11, Wide = 5 },
	LogPile = { Radius = 12, Scale = { 0.8, 1.1 }, Lies = 10, Wide = 5 },
	BoulderA = { Radius = 11, Scale = { 0.7, 1.5 }, Reach = 6 },
	BoulderB = { Radius = 11, Scale = { 0.6, 1.2 }, Reach = 6 },
	RockArch = { Radius = 27, Scale = { 0.95, 1.15 }, Reach = 18 }, -- skalní brána
	RockTower = { Radius = 19, Scale = { 0.8, 1.1 }, Reach = 10 }, -- skalní věže
	BalancedRock = { Radius = 12, Scale = { 0.9, 1.2 }, Reach = 6 }, -- viklan
	-- Obři a zvláštnosti ostatních krajů.
	GiantFrozen = { Radius = 13, Scale = { 0.75, 1.1 }, Tree = true, Reach = 8 },
	GiantBaobab = { Radius = 17, Scale = { 0.75, 1.05 }, Tree = true, Reach = 10 },
	GiantPrism = { Radius = 14, Scale = { 0.75, 1.05 }, Tree = true, Reach = 9 },
	GiantMangrove = { Radius = 20, Scale = { 0.8, 1.05 }, Tree = true, Reach = 14 },
	GiantWisteria = { Radius = 13, Scale = { 0.9, 1.2 }, Tree = true, Reach = 8 },
	GiantPoplar = { Radius = 11, Scale = { 0.7, 1 }, Tree = true, Reach = 6 },
	GiantCharred = { Radius = 14, Scale = { 0.8, 1.15 }, Tree = true, Reach = 9 },
	GiantStar = { Radius = 15, Scale = { 0.75, 1.1 }, Tree = true, Reach = 9 },
	IceArch = { Radius = 27, Scale = { 0.9, 1.3 }, Reach = 18 },
	SnowRock = { Radius = 6, Scale = { 0.6, 1.4 } },
	SnowBush = { Radius = 3.2, Scale = { 0.9, 1.7 } },
	Hoodoo = { Radius = 21, Scale = { 0.8, 1.25 }, Reach = 12 }, -- skalní sloupy s čepicí
	Agave = { Radius = 2.8, Scale = { 0.9, 1.6 } },
	SeaStack = { Radius = 20, Scale = { 0.7, 1.1 }, Reach = 10 },
	CoralA = { Radius = 3.6, Scale = { 0.8, 1.5 } },
	CoralB = { Radius = 3.6, Scale = { 0.8, 1.5 } },
	Driftwood = { Radius = 9, Wide = 1.8, Scale = { 0.8, 1.3 }, Lies = 8 },
	PalmLow = { Radius = 4, Scale = { 0.8, 1.6 } },
	CrystalArch = { Radius = 26, Scale = { 0.9, 1.3 }, Reach = 18 },
	Geode = { Radius = 8, Scale = { 0.7, 1.3 }, Reach = 5 },
	GasBulbs = { Radius = 4, Scale = { 0.8, 1.3 } },
	Cattail = { Radius = 2.2, Scale = { 0.9, 1.4 } },
	Bamboo = { Radius = 8, Scale = { 0.8, 1.3 }, Reach = 5 },
	Azalea = { Radius = 3.8, Scale = { 0.9, 1.7 } },
	StoneLantern = { Radius = 4, Scale = { 0.9, 1.1 } },
	Wheat = { Radius = 4.6, Scale = { 0.9, 1.1 } },
	Sunflowers = { Radius = 3, Scale = { 0.9, 1.3 } },
	Basalt = { Radius = 12, Scale = { 0.6, 1.4 }, Reach = 8 },
	Obsidian = { Radius = 6, Scale = { 0.7, 1.4 } },
	LavaVent = { Radius = 7, Scale = { 0.6, 1.1 }, Reach = 4 },
	EmberFern = { Radius = 2.8, Scale = { 0.9, 1.8 } },
	Meteor = { Radius = 10, Scale = { 0.5, 1.2 }, Reach = 6 },
	FrostLily = { Radius = 1.6, Scale = { 0.9, 1.4 } },
	DesertRose = { Radius = 1.6, Scale = { 0.9, 1.4 } },
	Hibiscus = { Radius = 1.8, Scale = { 0.9, 1.4 } },
	EmberLily = { Radius = 1.6, Scale = { 0.9, 1.4 } },
	StarBloom = { Radius = 1.6, Scale = { 0.9, 1.5 } },
	SmallStones = { Radius = 1.8, Scale = { 0.8, 1.8 } },
	Bromeliad = { Radius = 2.2, Scale = { 1.1, 2 } },
	Croton = { Radius = 2.8, Scale = { 1.2, 2.1 } },
	VineMound = { Radius = 4.4, Scale = { 0.9, 1.7 } },
	ElephantEar = { Radius = 3.4, Scale = { 1, 2 } },
	Heliconia = { Radius = 2.2, Scale = { 1.1, 1.8 } },
	WildOrchid = { Radius = 1.8, Scale = { 1, 1.5 } },
	TitanBloom = { Radius = 3.4, Scale = { 0.7, 1.1 } },
	Pitcher = { Radius = 1.8, Scale = { 0.9, 1.4 } },
	MossRockA = { Radius = 4.4, Scale = { 0.8, 1.5 } },
	MossRockB = { Radius = 7, Scale = { 0.7, 1.2 } },
	BushRound = { Radius = 3.6, Scale = { 1.1, 2.1 } },
	BushLow = { Radius = 3.4, Scale = { 1, 1.7 } },
	BigLeaf = { Radius = 2.4, Scale = { 1.3, 2.4 } },
	FernBig = { Radius = 2.6, Scale = { 1.2, 2.4 } },
	FernSmall = { Radius = 1.6, Scale = { 1.2, 2.2 } },
	Log = { Radius = 9, Wide = 1.7, Scale = { 0.8, 1.2 }, Lies = true },
	Uprooted = { Radius = 11, Wide = 2, Scale = { 0.85, 1.25 }, Lies = true },
	Stump = { Radius = 4.5, Scale = { 0.8, 1.3 } },
	Roots = { Radius = 7, Scale = { 0.8, 1.35 } },
	RockA = { Radius = 4, Scale = { 0.8, 2 } },
	RockB = { Radius = 2.6, Scale = { 0.7, 1.5 } },
	Bush = { Radius = 2.8, Scale = { 1.1, 1.8 } },
	BerryBush = { Radius = 3.2, Scale = { 0.9, 1.2 } },
	Daisies = { Radius = 1.6, Scale = { 1.5, 2.2 } },
	Tulips = { Radius = 1.6, Scale = { 1.4, 2 } },
	Bells = { Radius = 1.6, Scale = { 1.3, 1.9 } },
	Broadleaf = { Radius = 2.2, Scale = { 1.3, 2.1 } },
	Tuft = { Radius = 1.2, Scale = { 0.9, 1.6 } },
	DryTuft = { Radius = 1.2, Scale = { 0.9, 1.6 } },
	GlowBloom = { Radius = 1.6, Scale = { 1.2, 1.9 } },
	IceSpikes = { Radius = 2.2, Scale = { 0.7, 1.7 } },
	BarrelCactus = { Radius = 2.6, Scale = { 0.8, 1.6 } },
	PearCactus = { Radius = 2.4, Scale = { 0.8, 1.5 } },
	Saguaro = { Radius = 3.4, Scale = { 0.9, 1.5 } },
	DryBush = { Radius = 2.2, Scale = { 0.8, 1.6 } },
	Skull = { Radius = 3.5, Scale = { 0.8, 1.2 } },
	Fence = { Radius = 7, Scale = { 0.9, 1.1 }, Lies = true },
	Cabin = { Radius = 14, Scale = { 1, 1.1 } }, -- rozbitý srub
	Wagon = { Radius = 13, Scale = { 1, 1.1 } }, -- starý kočár
	Well = { Radius = 5, Scale = { 1, 1.1 } },
	Twigs = { Radius = 1.8, Scale = { 0.8, 1.6 } },
	Pinecones = { Radius = 1.4, Scale = { 0.8, 1.2 } },
	Reeds = { Radius = 1.8, Scale = { 0.8, 1.3 } },
	Lily = { Radius = 3, Scale = { 0.8, 1.4 } },
	Crystal = { Radius = 2.8, Scale = { 0.8, 1.9 } },
	Cactus = { Radius = 3, Scale = { 0.7, 1.3 } },
	Spire = { Radius = 5, Scale = { 0.7, 1.4 } },
}

local LAYERS = {
	{ Name = "Giant", Grid = 55, Jitter = 17 },
	{ Name = "Mid", Grid = 41, Jitter = 14 },
	{ Name = "Small", Grid = 38, Jitter = 14 },
	{ Name = "Detail", Grid = 31, Jitter = 13 },
	{ Name = "Thicket", Grid = 22, Jitter = 10, Tight = 0.6, Clump = 3, Grove = 0.2 }, -- houština mezi vším ostatním, jen v pralese a v bažině
}

-- Chance = jaká část míst v mřížce se osadí. Jména v seznamu se losují stejnou vahou.
-- Stromy jsou jen obří, pod nimi roste podrost. Kameny, květiny i kmeny jdou všechny zpracovat (Materials.Nature a Fallen).
-- Stromy, kterými se dá projít: jeden průchod, síň se čtyřmi vchody, nebo strom stojící na kořenech. Musí zůstat vzácné (Share = jaký díl obrů).
local WALK_IN = { Share = 0.055, "GiantOakHollow", "GiantOakCross", "GiantOakStilt" }
local BIOMES = {
	-- Prales: husté kapradí, mechové kameny a spadlé kmeny.
	Forest = {
		Giant = { Chance = 0.97, "GiantOakA", "GiantOakB", "GiantBeechA", "GiantBeechB", "GiantSpruceA", "GiantKapokA", "GiantKapokB", "GiantFigA", "GiantFigB", "GiantTwin", "GiantTwin", "GiantKapokA", Rare = WALK_IN },
		Mid = { Chance = 0.92, "BushRound", "BushRound", "BushLow", "VineMound", "VineMound", "ElephantEar", "ElephantEar", "MossLogA", "MossLogB", "MossRockB", "SplitLog", "LogPile", "BoulderB", "Uprooted", "BrokenTreeA" },
		Small = { Chance = 0.96, "FernBig", "FernBig", "FernBig", "BushRound", "BushLow", "Croton", "Croton", "ElephantEar", "BigLeaf", "VineMound", "MossRockA", "RockA", "RockB", "Log", "MossLogB", "Stump", "Roots", "TitanBloom" },
		Detail = { Chance = 0.97, "FernSmall", "FernSmall", "FernBig", "BigLeaf", "Broadleaf", "SmallStones", "SmallStones", "Twigs", "Tuft", "Daisies", "Tulips", "Bells", "Bromeliad", "Bromeliad", "Heliconia", "Heliconia", "WildOrchid", "Pitcher" },
		Thicket = { Chance = 0.9, "FernBig", "FernBig", "FernBig", "FernBig", "BushRound", "BushRound", "BushLow", "BushLow", "ElephantEar", "ElephantEar", "ElephantEar", "Croton", "Croton", "VineMound", "BigLeaf", "BigLeaf", "FernSmall", "Heliconia", "Bromeliad" },
	},
	-- Zasněžený les: smrky, omrzlí obři, závěje a rampouchy.
	Frost = {
		Giant = { Chance = 0.88, "GiantSpruceSnow", "GiantSpruceSnow", "GiantSpruceSnow", "GiantFrozen" },
		Mid = { Chance = 0.68, "SnowRock", "SnowRock", "SnowBush", "SnowBush", "IceSpikes", "BoulderB", "BrokenTreeA", "LogPile" },
		Small = { Chance = 0.7, "SnowBush", "SnowBush", "SnowRock", "IceSpikes", "RockA", "Log", "Stump" },
		Detail = { Chance = 0.7, "FrostLily", "FrostLily", "SnowBush", "IceSpikes", "Pinecones", "SmallStones" },
		Thicket = { Chance = 0.74, "SnowBush", "SnowBush", "SnowBush", "FrostLily", "IceSpikes" },
	},
	-- Poušť zůstává vzdušnější, mezi skalními sloupy je ale pořád na co koukat.
	Canyon = {
		Giant = { Chance = 0.56, "GiantSaguaro", "GiantAcacia", "GiantAcacia", "GiantBaobab", "GiantBaobab" },
		Mid = { Chance = 0.56, "Saguaro", "Saguaro", "Cactus", "PearCactus", "Agave", "RockA", "BoulderB" },
		Small = { Chance = 0.62, "BarrelCactus", "PearCactus", "Agave", "Agave", "DryBush", "DryBush", "RockA", "RockB", "Skull", "Fence" },
		Detail = { Chance = 0.6, "DryTuft", "DryTuft", "DryBush", "DesertRose", "DesertRose", "Twigs", "SmallStones" },
		Thicket = { Chance = 0.5, "DryTuft", "DryTuft", "DryBush", "Agave", "DesertRose", "BarrelCactus" },
	},
	Beach = {
		Giant = { Chance = 0.72, "GiantPalmA", "GiantPalmB" },
		Mid = { Chance = 0.58, "PalmLow", "PalmLow", "PalmLow", "Driftwood", "BoulderB", "BushRound", "ElephantEar" },
		Small = { Chance = 0.64, "PalmLow", "PalmLow", "CoralA", "CoralB", "RockA", "RockB", "BigLeaf", "Driftwood" },
		Detail = { Chance = 0.66, "ShellPile", "ShellPile", "Hibiscus", "Hibiscus", "DryTuft", "Tuft", "Broadleaf", "SmallStones" },
		Thicket = { Chance = 0.7, "PalmLow", "PalmLow", "BigLeaf", "Hibiscus", "ElephantEar", "Tuft" },
	},
	Grove = {
		Giant = { Chance = 0.88, "GiantPrism", "GiantPrism", "GiantPrism", "GiantOakA", "GiantBeechA", "GiantFigB", Rare = WALK_IN },
		Mid = { Chance = 0.76, "Crystal", "Crystal", "BushRound", "VineMound", "Geode", "MossRockB", "MossLogA", "ElephantEar" },
		Small = { Chance = 0.82, "Crystal", "FernBig", "FernBig", "BushLow", "BushRound", "ElephantEar", "Roots", "MossRockA" },
		Detail = { Chance = 0.86, "GlowBloom", "GlowBloom", "GlowBloom", "Broadleaf", "FernSmall", "BigLeaf", "SmallStones" },
		Thicket = { Chance = 0.86, "FernBig", "FernBig", "BushRound", "BushLow", "ElephantEar", "VineMound", "GlowBloom" },
	},
	-- Království: světlejší listnatý kraj, louky plné květin a obilí.
	Kingdom = {
		Giant = { Chance = 0.6, "GiantPoplar", "GiantPoplar", "GiantBeechA", "GiantBeechB", "GiantOakA" },
		Mid = { Chance = 0.52, "BushRound", "BushRound", "HayBale", "Sunflowers", "Wheat", "RockA" },
		Small = { Chance = 0.62, "Bush", "BushRound", "HayBale", "Wheat", "Wheat", "Sunflowers", "RockB", "Stump" },
		Detail = { Chance = 0.8, "Daisies", "Daisies", "Tulips", "Tulips", "Bells", "Tuft", "Sunflowers", "SmallStones" },
		Thicket = { Chance = 0.7, "Wheat", "Daisies", "Tulips", "Bells", "BushLow", "Tuft", "Broadleaf" },
	},
	Swamp = {
		Giant = { Chance = 0.92, "GiantCypress", "GiantCypress", "GiantMangrove", "GiantMangrove", "GiantFigA" },
		Mid = { Chance = 0.8, "BushLow", "VineMound", "VineMound", "MossLogA", "Uprooted", "OldStump", "Cattail", "BrokenTreeB" },
		Small = { Chance = 0.84, "Reeds", "Cattail", "Cattail", "Log", "Uprooted", "Roots", "Stump", "MossRockA", "FernBig", "FernBig", "ElephantEar" },
		Detail = { Chance = 0.86, "Twigs", "Broadleaf", "BigLeaf", "Tuft", "Cattail", "Bells", "Pitcher", "Pitcher", "Heliconia", "TitanBloom" },
		Thicket = { Chance = 0.9, "FernBig", "FernBig", "BigLeaf", "ElephantEar", "ElephantEar", "VineMound", "Broadleaf", "Cattail", "Cattail" },
	},
	Blossom = {
		Giant = { Chance = 0.86, "GiantCherry", "GiantCherry", "GiantWisteria" },
		Mid = { Chance = 0.7, "Azalea", "Azalea", "Bamboo", "Bamboo", "BushRound", "MossRockA", "Log" },
		Small = { Chance = 0.76, "Azalea", "Azalea", "BushRound", "Bush", "Bamboo", "RockB", "FernBig" },
		Detail = { Chance = 0.82, "Daisies", "Tulips", "Tulips", "Bells", "Azalea", "Tuft", "WildOrchid" },
		Thicket = { Chance = 0.8, "Azalea", "Azalea", "BushRound", "Bush", "Tulips", "Bells", "FernBig" },
	},
	Volcano = {
		Giant = { Chance = 0.7, "GiantDead", "GiantCharred", "GiantCharred" },
		Mid = { Chance = 0.62, "Spire", "Spire", "Basalt", "Obsidian", "Uprooted", "BoulderB" },
		Small = { Chance = 0.66, "RockA", "Obsidian", "EmberFern", "EmberFern", "RockB", "Stump", "Log" },
		Detail = { Chance = 0.66, "EmberFern", "EmberFern", "EmberLily", "EmberLily", "Twigs", "SmallStones" },
		Thicket = { Chance = 0.56, "EmberFern", "EmberFern", "EmberLily", "SmallStones" },
	},
	Starfall = {
		Giant = { Chance = 0.78, "GiantStar", "GiantStar", "GiantStar", "GiantSpruceB", "GiantCrystal" },
		Mid = { Chance = 0.62, "Crystal", "Crystal", "Meteor", "Spire", "BushRound", "RockA" },
		Small = { Chance = 0.7, "Crystal", "StarBloom", "FernBig", "BushLow", "RockA", "RockB" },
		Detail = { Chance = 0.72, "StarBloom", "StarBloom", "StarBloom", "FernSmall", "SmallStones" },
		Thicket = { Chance = 0.7, "StarBloom", "FernBig", "FernSmall", "BushRound", "BushLow" },
	},
}

-- Větší místa k objevování. Každá stavba patří jen do jedné zóny a stejné stavby stojí daleko od sebe.
local LANDMARKS = {
	{ Zone = "Canyon", Apart = 300, "Cabin", "Wagon", "Well", "Cabin", "Wagon", "Cabin" },
}

-- Počty níž a ve Spawning.Plants jsou na původní velikost kraje, dnešní kraje jsou asi třikrát větší.
local MORE = 2.2

-- Obří spadlé kmeny a pařezy: { druh, kolik }.
local OLD_WOOD = {
	Forest = { { "RockTower", 5 }, { "RockArch", 5 }, { "BalancedRock", 6 }, { "BoulderA", 14 }, { "BrokenTreeB", 12 }, { "FallenGiant", 9 }, { "HollowLogA", 9 }, { "HollowLogB", 12 }, { "OldStump", 16 } },
	Canyon = { { "Hoodoo", 12 }, { "RockTower", 5 }, { "RockArch", 5 }, { "BalancedRock", 6 }, { "BoulderA", 8 } },
	Frost = { { "IceArch", 7 }, { "BalancedRock", 3 }, { "BoulderA", 8 }, { "BrokenTreeB", 5 }, { "SnowRock", 14 } },
	Beach = { { "SeaStack", 8 }, { "Driftwood", 14 }, { "RockArch", 3 }, { "BoulderA", 5 } },
	Volcano = { { "Basalt", 12 }, { "LavaVent", 16 }, { "RockTower", 4 }, { "BoulderA", 6 }, { "RockArch", 3 } },
	Grove = { { "CrystalArch", 7 }, { "Geode", 10 }, { "HollowLogB", 5 }, { "OldStump", 7 } },
	Swamp = { { "GasBulbs", 22 }, { "HollowLogA", 6 }, { "HollowLogB", 7 }, { "FallenGiant", 6 }, { "OldStump", 9 }, { "BrokenTreeA", 7 } },
	Blossom = { { "StoneLantern", 14 }, { "HollowLogB", 5 }, { "BalancedRock", 4 }, { "RockArch", 3 } },
	Kingdom = { { "Sunflowers", 14 }, { "OldStump", 4 }, { "BoulderA", 4 } },
	Starfall = { { "Meteor", 12 }, { "RockArch", 4 }, { "BalancedRock", 5 }, { "RockTower", 4 } },
}

-- Co smí růst ve městě a na farmě.
local TOWN_PLANTS = { Daisies = true, Tulips = true, Bells = true, Tuft = true, SmallStones = true, Broadleaf = true }

-- Drobnosti, které by ve vysoké trávě nebyly vidět. Na trávě místo nich vyroste něco vyššího.
local TINY = { Twigs = true, Pinecones = true }
local TALL_FLOWERS = { "Daisies", "Tulips", "Bells", "Broadleaf", "FernSmall", "Bromeliad", "Heliconia" }

-- Nízké věci, které leží na povrchu a naklání se podle svahu.
local ON_SURFACE = {
	SnowBush = true, Agave = true, CoralA = true, CoralB = true, PalmLow = true, GasBulbs = true, Cattail = true, Azalea = true, Wheat = true, Sunflowers = true, EmberFern = true, FrostLily = true, DesertRose = true, Hibiscus = true, EmberLily = true, StarBloom = true, SnowRock = true,
	Daisies = true, Tulips = true, Bells = true, Broadleaf = true, Tuft = true, DryTuft = true, GlowBloom = true, ShellPile = true, Bush = true, BerryBush = true,
	SmallStones = true, Bromeliad = true, Croton = true, VineMound = true, ElephantEar = true, Heliconia = true, WildOrchid = true, TitanBloom = true, Pitcher = true,
	DryBush = true, Twigs = true, Pinecones = true, Skull = true, FernBig = true, FernSmall = true, BushRound = true, BushLow = true, BigLeaf = true, MossRockA = true, MossRockB = true,
}

-- O kolik se věc zvedne nad povrch (násobí se velikostí). Kameny mají velkou část modelu pod středem.
local LIFT = { SnowRock = -0.4, IceArch = -1, Hoodoo = -0.5, SeaStack = -0.5, CrystalArch = -1, Basalt = -0.4, Meteor = -1.2, Geode = -0.3, Driftwood = -0.1, BoulderA = -0.8, BoulderB = -0.8, RockArch = -1, RockTower = -1, BalancedRock = -0.6, BrokenTreeA = -0.6, BrokenTreeB = -0.6, SplitLog = -0.3, LogPile = -0.3, MossRockA = -0.2, MossRockB = -0.2, HollowLogA = -0.3, HollowLogB = -0.3, FallenGiant = -0.4, OldStump = -0.3, RockA = 0.7, RockB = 0.5, Pinecones = 0.15, Bush = 0.2, BerryBush = 0.2, Log = 0.2, Uprooted = 0.2, Stump = 0.1, Roots = 0.6 }

-- Stavby potřebují rovný plácek: velikost základny, která se pod nimi srovná.
local FOUNDATION = {
	Cabin = Vector3.new(24, 12, 20),
	Wagon = Vector3.new(26, 12, 14),
	Well = Vector3.new(10, 12, 10),
}

-- Usadí věc podle skutečného povrchu terénu. ground(x, z) vrací polohu a normálu, nebo nil.
function WorldBuilder.Settle(prop, ground)
	local at = prop.CFrame.Position
	if prop.Asset == "Lily" or prop.OnPath then
		return prop.CFrame -- plave na hladině
	end
	local hit, normal = ground(at.X, at.Z)
	if not hit then
		return prop.CFrame
	end
	if ON_SURFACE[prop.Asset] then
		-- Osa Y míří kolmo ze svahu, natočení kolem ní zůstává.
		local right = prop.CFrame.RightVector
		local back = right:Cross(normal).Unit
		local lifted = hit + normal * (LIFT[prop.Asset] or 0) * prop.Scale
		return CFrame.fromMatrix(lifted, normal:Cross(back).Unit, normal, back)
	end
	local height = hit.Y
	local info = WorldBuilder.Assets[prop.Asset]
	if info.Tree or info.Reach then
		local reach = (info.Reach or 2) * prop.Scale
		for _, offset in ipairs({ { reach, 0 }, { -reach, 0 }, { 0, reach }, { 0, -reach } }) do
			local side = ground(at.X + offset[1], at.Z + offset[2])
			if side then
				height = math.min(height, side.Y + 0.4)
			end
		end
	end
	local base = FOUNDATION[prop.Asset]
	if base then
		-- Podlaha přijde na úroveň nejvyššího místa pod stavbou.
		for _, corner in ipairs({ { 0.4, 0.4 }, { -0.4, 0.4 }, { 0.4, -0.4 }, { -0.4, -0.4 } }) do
			local point = prop.CFrame * Vector3.new(base.X * corner[1], 0, base.Z * corner[2])
			local side = ground(point.X, point.Z)
			if side then
				height = math.max(height, side.Y)
			end
		end
		return CFrame.new(at.X, height, at.Z) * prop.CFrame.Rotation, base * Vector3.new(prop.Scale, 1, prop.Scale)
	end
	local lift = LIFT[prop.Asset] or -0.25
	return CFrame.new(at.X, height + lift * prop.Scale, at.Z) * prop.CFrame.Rotation
end

-- Na kterých stromech může být úl a jak daleko od osy je tam kůra (ve výšce HIVE_HEIGHT).
local HIVE_TREES = { GiantOakA = 7.8, GiantOakB = 8.2, GiantBeechA = 5.2, GiantBeechB = 5.6, GiantCherry = 6.4, GiantKapokA = 4.8, GiantKapokB = 4.8 }
local HIVE_HEIGHT = 17

-- Kudy přes cestu v lese vede brána z kořenů a kde cesta prochází dutým kmenem. Obojí jen na rovném a rovinatém kusu.
local FEATURE_GAP, FEATURE_SPACE = 210, 46
function WorldBuilder.PathFeatures()
	local result = {}
	local busy = {}
	for _, list in ipairs({ WorldMap.Stands, WorldMap.Buildings }) do
		for _, spot in ipairs(list) do
			table.insert(busy, spot)
		end
	end
	for _, giver in pairs(WorldMap.Givers) do
		table.insert(busy, giver)
	end
	for _, bridge in ipairs(WorldMap.Bridges) do
		table.insert(busy, bridge.From)
		table.insert(busy, bridge.To)
	end
	table.insert(busy, WorldMap.Cottage)
	for _, spot in ipairs(Canopy.Lookouts) do
		table.insert(busy, spot)
	end
	local function isOpen(x, z)
		if x * x + z * z < 170 * 170 or WorldMap.ZoneAt(x, z).Id ~= "Forest" or WorldMap.RiverDistance(x, z) < 40 then
			return false
		end
		for _, spot in ipairs(busy) do
			if (spot.X - x) ^ 2 + (spot.Z - z) ^ 2 < FEATURE_SPACE ^ 2 then
				return false
			end
		end
		for _, portal in ipairs(WorldMap.Portals) do
			if (portal.X - x) ^ 2 + (portal.Z - z) ^ 2 < 80 ^ 2 then
				return false
			end
		end
		for _, other in ipairs(result) do
			if (other.X - x) ^ 2 + (other.Z - z) ^ 2 < FEATURE_GAP ^ 2 then
				return false
			end
		end
		return true
	end
	for _, points in ipairs(WorldMap.Roads) do
		for index = 1, #points - 1 do
			local a, b = points[index], points[index + 1]
			local size = math.sqrt((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2)
			for step = 0, math.floor(size / 12) do
				local t = size > 0 and step * 12 / size or 0
				local x, z = a.X + (b.X - a.X) * t, a.Z + (b.Z - a.Z) * t
				if size > 1 and isOpen(x, z) then
					local dx, dz = (b.X - a.X) / size, (b.Z - a.Z) / size
					-- Cesta musí být pod celým kmenem rovná a vodorovná, jinak by se do něj zakusovala.
					local fits, middle = true, WorldMap.Height(x, z)
					local first, last = WorldMap.Height(x - dx * 30, z - dz * 30), WorldMap.Height(x + dx * 30, z + dz * 30)
					for along = -30, 30, 6 do
						local px, pz = x + dx * along, z + dz * along
						local line = first + (last - first) * (along + 30) / 60
						fits = fits and WorldMap.Path(px, pz) < 2.2 and math.abs(WorldMap.Height(px, pz) - line) < 1.4
					end
					if fits and math.abs(last - first) < 14 then
						local hollow = #result % 2 == 1
						local way = CFrame.lookAt(Vector3.new(x, middle, z), Vector3.new(x + dx, middle, z + dz))
						local tilt = math.atan2(last - first, 60)
						local scale = hollow and 1.45 or 1.35
						-- Kmen leží podél cesty, brána stojí napříč.
						local cframe = hollow and way * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, tilt) * CFrame.new(0, -0.9, 0) or way * CFrame.new(0, -0.4, 0)
						table.insert(result, { Asset = hollow and "HollowLogA" or "RootArch", X = x, Z = z, CFrame = cframe, Scale = scale })
					end
				end
			end
		end
	end
	return result
end

-- Seznam všeho, co se má rozmístit. Cesty, vesnice, stánky, tábor i voda zůstávají volné.
local RIM = 150 -- tak široké jsou hory po obvodu kraje, rostou na nich jen stromy
-- region = osadí se jen jeden kraj, nil = celý svět.
function WorldBuilder.PlanProps(random, region)
	local props = {}
	local cells = {}
	local CELL = 40

	local tight = 1 -- jak moc se smí tlačit na sebe, podrost roste i těsně u kmenů
	local function isFree(x, z, radius)
		local cx, cz = math.floor(x / CELL), math.floor(z / CELL)
		for dx = -1, 1 do
			for dz = -1, 1 do
				for _, other in ipairs(cells[(cx + dx) * 10000 + cz + dz] or {}) do
					local ox, oz = other[1] - x, other[2] - z
					local needed = (other[3] + radius) * tight
					if ox * ox + oz * oz < needed * needed then
						return false
					end
				end
			end
		end
		return true
	end

	local function reserve(x, z, radius)
		local key = math.floor(x / CELL) * 10000 + math.floor(z / CELL)
		cells[key] = cells[key] or {}
		table.insert(cells[key], { x, z, radius })
	end

	local function place(asset, biome, x, y, z)
		local info = WorldBuilder.Assets[asset]
		local scale = random:NextNumber(info.Scale[1], info.Scale[2])
		local radius = info.Radius * scale
		if not isFree(x, z, radius) then
			return
		end
		local cframe = CFrame.new(x, y, z) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
		if info.Lies then
			-- Ležící kmen kopíruje sklon země.
			local half = (info.Lies == true and 10 or info.Lies) * scale
			local along = cframe.RightVector * half
			local a = WorldMap.Height(x - along.X, z - along.Z)
			local b = WorldMap.Height(x + along.X, z + along.Z)
			local steep = info.Lies == true and 1.2 or 0.35
			-- Dlouhý kmen nesmí přečuhovat přes hrbol ani viset nad dolíkem.
			if math.abs(b - a) > steep * half or math.min(a, b) < WorldMap.WaterLevel + 1 or info.Lies ~= true and math.abs((a + b) / 2 - y) > 2.2 then
				return
			end
			cframe = CFrame.new(x, info.Lies == true and (a + b) / 2 or math.min(y, (a + b) / 2), z) * cframe.Rotation * CFrame.Angles(0, 0, math.atan2(b - a, 2 * half))
		end
		reserve(x, z, radius)
		table.insert(props, { Asset = asset, Biome = biome, CFrame = cframe * CFrame.new(0, -0.3 * scale, 0), Scale = scale })
	end

	-- Brány z kořenů a duté kmeny, kterými vede cesta, si berou místo jako první.
	for _, feature in ipairs((not region or region == "Forest") and WorldBuilder.PathFeatures() or {}) do
		reserve(feature.X, feature.Z, 16)
		for _, side in ipairs({ -1, 1 }) do
			local along = feature.CFrame.RightVector * side * 16
			reserve(feature.X + along.X, feature.Z + along.Z, 9)
		end
		table.insert(props, { Asset = feature.Asset, Biome = "Forest", CFrame = feature.CFrame, Scale = feature.Scale, OnPath = true })
	end

	local houses = WorldBuilder.PlanHouses()
	local function isClear(x, z, space)
		if x * x + z * z < 200 * 200 then
			for _, house in ipairs(houses) do
				if (house.X - x) ^ 2 + (house.Z - z) ^ 2 < (house.Radius + space) ^ 2 then
					return false
				end
			end
		end
		return WorldMap.IsClear(x, z, space)
	end
	-- Pod vesničkou v korunách a vyhlídkami roste jen podrost, obři a skály by překáželi.
	-- Ve městě rostou jen květiny, tráva a tu a tam strom. Žádné keře, houby ani ovoce.
	local function isAllowed(info, x, z, asset)
		if WorldMap.InTown(x, z, 4) and not TOWN_PLANTS[asset] then
			if not info.Tree or not asset:find("^Giant") or math.noise(x / 9, z / 9, 21.5) < 0.1 or not WorldMap.IsClear(x, z, info.Radius * info.Scale[2] + 5) then
				return false
			end
		end
		if info.Tree then
			for _, spot in ipairs(Wonders.In(WorldMap.ZoneAt(x, z).Id)) do
				local space = spot.Radius + (Wonders.Kinds[spot.Kind].Clear or 0) + 8
				if (spot.X - x) ^ 2 + (spot.Z - z) ^ 2 < space * space then
					return false
				end
			end
		end
		return info.Radius < 9 or Canopy.IsFree(x, z, info.Tree and 12 or info.Radius)
	end
	for _, list in ipairs({ Canopy.Trees, Canopy.Lookouts }) do
		for _, tree in ipairs(list) do
			reserve(tree.X, tree.Z, 16)
			if tree.Vine then
				local x, z = Canopy.VineSpot(tree)
				reserve(x, z, 5)
			end
		end
	end

	local built = {}
	local function isFarFromSame(asset, x, z, apart)
		for _, other in ipairs(built) do
			if other.Asset == asset and (other.X - x) ^ 2 + (other.Z - z) ^ 2 < apart * apart then
				return false
			end
		end
		return true
	end

	for _, group in ipairs(LANDMARKS) do
		for _, zone in ipairs(WorldMap.Zones) do
			if zone.Id == group.Zone and (not region or region == zone.Id) then
				for _, asset in ipairs(group) do
					local space = WorldBuilder.Assets[asset].Radius
					local best, bestScore = nil, math.huge
					for _ = 1, 400 do
						local angle = random:NextNumber(0, math.pi * 2)
						local distance = math.sqrt(random:NextNumber()) * math.sqrt(zone.Area / math.pi)
						local x, z = zone.X + math.cos(angle) * distance, zone.Z + math.sin(angle) * distance
						local low, high = math.huge, -math.huge
						for _, offset in ipairs({ { 0, 0 }, { 8, 0 }, { -8, 0 }, { 0, 8 }, { 0, -8 } }) do
							local height = WorldMap.Height(x + offset[1], z + offset[2])
							low, high = math.min(low, height), math.max(high, height)
						end
						if low > WorldMap.WaterLevel + 2 and WorldMap.IsInside(x, z, zone, space) and high - low < bestScore and isClear(x, z, space) and isFree(x, z, space + 12) and isFarFromSame(asset, x, z, group.Apart) then
							best, bestScore = { x, (low + high) / 2, z }, high - low
						end
					end
					if best then
						place(asset, zone.Id, best[1], best[2], best[3])
						table.insert(built, { Asset = asset, X = best[1], Z = best[3] })
					end
				end
			end
		end
	end

	-- Obří kmeny, keře s plody: přesný počet na zónu, stejné druhy daleko od sebe.
	for _, zone in ipairs(WorldMap.Zones) do
		if region and zone.Id ~= region then
			continue
		end
		local wanted = table.clone(OLD_WOOD[zone.Id] or {})
		for _, plant in ipairs(Spawning.Zones[zone.Id].Plants) do
			table.insert(wanted, plant)
		end
		for _, plant in ipairs(wanted) do
			local asset, count = plant[1], math.ceil(plant[2] * MORE)
			local info = WorldBuilder.Assets[asset]
			local apart = math.sqrt(zone.Area / count) * 0.55
			local placed = 0
			for _ = 1, count * (info.Lies and 400 or 80) do
				if placed == count then
					break
				end
				local half = zone.Half - RIM
				local x, z = zone.CX + random:NextNumber(-half, half), zone.CZ + random:NextNumber(-half, half)
				local height = WorldMap.Height(x, z)
				local slope = math.max(math.abs(WorldMap.Height(x + 4, z) - height), math.abs(WorldMap.Height(x, z + 4) - height))
				if height > WorldMap.WaterLevel + 2.5 and slope < 1.8 and not isLava(x, z) and isAllowed(info, x, z, asset) and isClear(x, z, info.Radius * info.Scale[2]) and isFarFromSame(asset, x, z, apart) then
					local before = #props
					place(asset, zone.Id, x, height, z)
					if #props > before then
						table.insert(built, { Asset = asset, X = x, Z = z })
						placed += 1
					end
				end
			end
		end
	end

	-- Na svahu se strom usadí podle nejnižšího místa pod kmenem, aby nevisel ve vzduchu.
	local function lowestAround(x, z, height, reach)
		for _, offset in ipairs({ { reach, 0 }, { -reach, 0 }, { 0, reach }, { 0, -reach } }) do
			height = math.min(height, WorldMap.Height(x + offset[1], z + offset[2]) + 0.4)
		end
		return height
	end

	local function plant(asset, biome, x, z, pick)
		local info = WorldBuilder.Assets[asset]
		if not isClear(x, z, info.Radius * info.Scale[2]) or not isAllowed(info, x, z, asset) then
			return
		end
		local height = WorldMap.Height(x, z)
		local slope = math.max(math.abs(WorldMap.Height(x + 3, z) - height), math.abs(WorldMap.Height(x, z + 3) - height))
		if TINY[asset] and WorldBuilder.SurfaceMaterial(x, z, height, slope / 3) == M.Grass then
			asset = TALL_FLOWERS[math.floor(pick * 997) % #TALL_FLOWERS + 1]
		end
		if height > WorldMap.WaterLevel + 2 and slope < 2.6 then
			place(asset, biome, x, lowestAround(x, z, height, info.Reach or 2.5), z)
		end
	end

	for _, zone in ipairs(WorldMap.Zones) do
		if region and zone.Id ~= region then
			continue
		end
		local biome = zone.Id
		for _, layer in ipairs(LAYERS) do
			local options = BIOMES[biome][layer.Name]
			if not options then
				continue
			end
			tight = layer.Tight or 1
			local half = zone.Half - (layer.Name == "Giant" and 40 or RIM)
			for gridX = zone.CX - half, zone.CX + half, layer.Grid do
				for gridZ = zone.CZ - half, zone.CZ + half, layer.Grid do
					local x = gridX + random:NextNumber(-layer.Jitter, layer.Jitter)
					local z = gridZ + random:NextNumber(-layer.Jitter, layer.Jitter)
					local roll, pick = random:NextNumber(), random:NextNumber()
					local chance = options.Chance
					if layer.Grove and math.noise(x / 130, z / 130, 12.5) < -0.12 then
						chance *= layer.Grove -- světlinky mezi houštinami
					end
					local asset = options[math.min(#options, math.floor(pick * #options) + 1)]
					if options.Rare and pick < options.Rare.Share then
						asset = options.Rare[math.min(#options.Rare, math.floor(pick / options.Rare.Share * #options.Rare) + 1)]
					end
					if asset and roll < chance and WorldMap.Height(x, z) > WorldMap.WaterLevel + 2 and not isLava(x, z) then
						plant(asset, biome, x, z, pick)
						-- Houština roste v trsech: ke každé rostlině ještě pár stejných vedle.
						for _ = 2, random:NextInteger(1, layer.Clump or 1) do
							local angle = random:NextNumber(0, math.pi * 2)
							local reach = WorldBuilder.Assets[asset].Radius * random:NextNumber(1.6, 2.4)
							plant(asset, biome, x + math.cos(angle) * reach, z + math.sin(angle) * reach, pick)
						end
					end
				end
			end
		end
	end
	tight = 1

	-- Rákosí a kameny podél řek.
	local water = WorldMap.WaterLevel
	for _, line in ipairs(WorldMap.Rivers) do
		if region and WorldMap.ZoneAt(line[1].X, line[1].Z).Id ~= region then
			continue
		end
		for index = 1, #line - 1 do
			local a, b = line[index], line[index + 1]
			local dx, dz = b.X - a.X, b.Z - a.Z
			local size = math.max(0.1, math.sqrt(dx * dx + dz * dz))
			for _, side in ipairs({ -1, 1 }) do
				local away = (a.Width + random:NextNumber(-1, 5)) * side
				local x, z = a.X - dz / size * away, a.Z + dx / size * away
				local height = WorldMap.Height(x, z)
				if height > water - 3 and height < water + 7 and WorldMap.Path(x, z) > 9 and random:NextNumber() < 0.6 then
					local reeds = random:NextNumber() < 0.6 and not WorldMap.IsFrozen(x, z)
					place(reeds and "Reeds" or "RockB", WorldMap.ZoneAt(x, z).Id, x, height, z)
				end
			end
		end
	end
	-- Lekníny na jezerech a rákosí kolem nich.
	for _, lake in ipairs(WorldMap.Lakes) do
		if region and WorldMap.ZoneAt(lake.X, lake.Z).Id ~= region then
			continue
		end
		for _ = 1, 80 do
			local angle, distance = random:NextNumber(0, math.pi * 2), random:NextNumber(10, lake.Radius * 1.2)
			local x, z = lake.X + math.cos(angle) * distance, lake.Z + math.sin(angle) * distance
			local height, biome = WorldMap.Height(x, z), WorldMap.ZoneAt(x, z).Id
			if not WorldMap.IsFrozen(x, z) then
				if height < water - 4 and random:NextNumber() < 0.45 then
					place("Lily", biome, x, water + 0.4, z)
				elseif height > water - 3 and height < water + 3 then
					place("Reeds", biome, x, height, z)
				end
			end
		end
	end
	-- Úly visí na obřích stromech, rozložené po celé zóně.
	for zone, count in pairs(Spawning.Hives) do
		local trees = {}
		for _, prop in ipairs(props) do
			if prop.Biome == zone and HIVE_TREES[prop.Asset] then
				table.insert(trees, prop)
			end
		end
		for index = 1, math.min(count, #trees) do
			trees[math.floor((index - 0.5) * #trees / count) + 1].Hive = true
		end
	end
	return props
end

---------------------------------------------------------------- vesnice, stánky, tábor, mosty, cedule
-- Skutečná výška terénu. Vychází trochu jinak než výpočet, proto se stavby usazují podle ní. radius = velikost základny.
local groundAt = nil
local function surface(x, z, radius)
	local highest = nil
	for _, offset in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		local hit = groundAt and groundAt(x + offset[1] * (radius or 0), z + offset[2] * (radius or 0))
		if hit then
			highest = math.max(highest or -math.huge, hit.Y)
		end
	end
	return highest or WorldMap.Height(x, z)
end

local function part(parent, properties)
	local item = Instance.new("Part")
	item.Anchored = true
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Material = M.Wood
	for name, value in pairs(properties) do
		item[name] = value
	end
	item.Parent = parent
	return item
end

local function prompt(parent, cframe, size, tag, action, object)
	local anchor = part(parent, { Name = "Prompt", Size = size, CFrame = cframe, Transparency = 1, CanCollide = false, CanQuery = false })
	local item = Instance.new("ProximityPrompt")
	item.ActionText = action
	item.ObjectText = object
	item.HoldDuration = 0.2
	item.MaxActivationDistance = 14
	item.RequiresLineOfSight = false
	item.Parent = anchor
	CollectionService:AddTag(item, tag)
	return anchor
end

-- Keř, ze kterého si hráč natrhá plody (ForageService).
local function makeHarvestable(model, itemId)
	for _, item in ipairs(model:GetChildren()) do
		if item:IsA("BasePart") and item.Color:ToHex() == "3f56b0" then
			item.Name = "Berries"
		elseif item:GetAttribute("Joint") == "Berries" then
			item.Name = "Berries"
			item.CanCollide = false
		end
	end
	local anchor = model:FindFirstChild("Berries", true) or model.PrimaryPart
	local pick = Instance.new("ProximityPrompt")
	pick.Name = "Pick"
	pick.ActionText = "Pick"
	pick.ObjectText = Items.Get(itemId).Name
	pick.HoldDuration = 0.4
	pick.MaxActivationDistance = 9
	pick.RequiresLineOfSight = false
	pick.Parent = anchor
	model:SetAttribute("Item", itemId)
	CollectionService:AddTag(model, "BerryBush")
end

-- Veverka, žalud a kutálející se keř: předlohy, ze kterých si je hra za běhu kopíruje.
local function buildCreatures(models)
	local old = ReplicatedStorage:FindFirstChild("Creatures")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Creatures"
	for _, name in ipairs({ "Squirrel", "Acorn", "Tumbleweed", "Coin", "CoinPouch", "CoinSack", "Trader", "FoeBoar", "FoeWolf", "FoeScorpion", "FoeCrab", "FoeBeetle", "FoeToad", "FoeWasp", "FoeRat", "FoeLizard", "FoeMite", "CaveSpider", "CaveBat", "CaveBear", "IceTroll", "Cocoon", "IceCrystals", "Chest", "MiniBee", "FoeAnt" }) do
		local model = create(models, name, CFrame.new(), { Parent = folder })
		local base = part(model, { Name = "Base", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
		model.PrimaryPart = base
		for _, item in ipairs(model:GetChildren()) do
			item.CanQuery = false
			item.CanCollide = false
			item.CanTouch = false
		end
	end
	folder.Parent = ReplicatedStorage
end

-- Modely všech hub. Spawner je dává do světa, UI je používá jako ikony. Height a Width = velikost předlohy.
local function buildMushrooms(models)
	local old = ReplicatedStorage:FindFirstChild("Mushrooms")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Mushrooms"
	for name, asset in pairs(Manifest) do
		if name:sub(1, 4) == "Mush" then
			local model = create(models, name, CFrame.new(), { Parent = folder })
			model.Name = name:sub(5)
			local height, width = 0, 0
			for _, info in ipairs(asset.Parts) do
				-- Vznášející se jiskry se do výšky nepočítají.
				if not (info.Joint and info.Joint:find("Float")) then
					height = math.max(height, info.Center.Y + info.Size.Y / 2)
					width = math.max(width, math.abs(info.Center.X) + info.Size.X / 2, math.abs(info.Center.Z) + info.Size.Z / 2)
				end
			end
			model:SetAttribute("Height", height)
			model:SetAttribute("Width", width * 2)
			for _, item in ipairs(model:GetChildren()) do
				item.CanCollide, item.CanQuery, item.CanTouch = false, false, false
			end
		end
	end
	folder.Parent = ReplicatedStorage
end

-- Modely, které UI ukazuje jako 3D ikony (Ui/Icons).
local ICONS = { "ShroomA", "ShroomB", "Coin", "CoinPouch", "CoinSack", "Acorn", "Squirrel", "Merchant", "QuestMaster", "Trader", "Stall", "ArrowSign", "TraderFrost", "TraderCanyon", "TraderGrove", "TraderSwamp", "TraderBlossom", "TraderVolcano", "TraderStarfall", "TraderBeach", "TraderKingdom", "CaveSpider", "IceTroll", "MushCauldron", "Windmill", "BounceBloom", "FloatIsle", "CastleTowerA", "BlossomGate", "SnowBush", "PalmLow", "Chest", "LavaVent", "FernBig", "FlameTree", "BeerMug", "WineCup", "ServeTray", "WateringCan", "Hoe" }
local function buildIcons(models)
	local old = ReplicatedStorage:FindFirstChild("Icons")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Icons"
	local names = table.clone(ICONS)
	for name in pairs(Manifest) do
		if name:sub(1, 4) == "Icon" or name:sub(1, 4) == "Mini" or name:sub(1, 4) == "Pack" or name:sub(1, 4) == "Gear" or name:sub(1, 4) == "Folk" or name:sub(1, 4) == "Swim" or name:sub(1, 5) == "Craft" or name:sub(1, 4) == "Crop" or name:sub(1, 4) == "Look" or name:sub(1, 3) == "Pet" or name:sub(1, 4) == "Tack" or name:sub(1, 3) == "Rod" then
			table.insert(names, name)
		end
	end
	for _, name in ipairs(names) do
		for _, item in ipairs(create(models, name, CFrame.new(), { Parent = folder }):GetChildren()) do
			item.CanCollide, item.CanQuery, item.CanTouch = false, false, false
			if Traders.IsLoose(item:GetAttribute("Joint")) then
				item:Destroy()
			end
		end
	end
	folder.Parent = ReplicatedStorage
end

-- Batohy, které server připíná hráčům na záda.
local function buildBackpacks(models)
	local old = ReplicatedStorage:FindFirstChild("Backpacks")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Backpacks"
	for name in pairs(Manifest) do
		if name:sub(1, 4) == "Pack" then
			create(models, name, CFrame.new(), { Parent = folder })
		end
	end
	folder.Parent = ReplicatedStorage
end

-- Chomáče koruny (x, y, z, poloměr, zploštění), na jejichž povrchu visí ovoce.
-- Velký keř s ovocem: plody visí na povrchu všech chomáčů kolem dokola.
local LOBES = { { 0, 2, 0, 2.7 }, { 2.3, 1.4, 0.8, 1.9 }, { -2.1, 1.5, 0.7, 2 }, { 0.4, 1.3, -2, 1.8 }, { -0.8, 1.2, 2, 1.6 } }
local FRUIT_COUNT = 11
function WorldBuilder.FruitSpots(random)
	local spots = {}
	for try = 1, 300 do
		if #spots == FRUIT_COUNT then
			break
		end
		local lobe = LOBES[try % #LOBES + 1]
		local angle, up = random:NextNumber(0, math.pi * 2), random:NextNumber(0.05, 0.85)
		local out = math.sqrt(1 - up * up) * lobe[4]
		local spot = Vector3.new(lobe[1] + math.cos(angle) * out, lobe[2] + up * lobe[4] * 0.8, lobe[3] + math.sin(angle) * out)
		local hidden = false
		for _, other in ipairs(LOBES) do
			hidden = hidden or other ~= lobe and (spot - Vector3.new(other[1], other[2], other[3])).Magnitude < other[4]
		end
		for _, other in ipairs(spots) do
			hidden = hidden or (other - spot).Magnitude < 0.9
		end
		if not hidden then
			table.insert(spots, spot)
		end
	end
	return spots
end

local function createFruitBush(models, asset, cframe, options, random)
	local info = WorldBuilder.Assets[asset]
	local colors = table.clone(options.Colors or {})
	colors.Leaves = { info.Leaf, info.Leaf:Lerp(Color3.new(1, 1, 0.8), 0.14), info.Leaf:Lerp(Color3.new(0, 0.1, 0.1), 0.16) }
	options.Colors, options.NoLeaves = colors, false
	local model = create(models, info.Model, cframe, options)
	model.Name = asset
	for _, spot in ipairs(WorldBuilder.FruitSpots(random)) do
		local fruit = FruitModels.Create(info.Fruit, options.Scale * 0.62)
		fruit:PivotTo(CFrame.new(cframe * (spot * options.Scale)))
		for _, item in ipairs(fruit:GetDescendants()) do
			if item:IsA("BasePart") then
				item.Name, item.CanCollide, item.CanQuery = "Berries", false, false
			end
		end
		fruit.Parent = model
	end
	makeHarvestable(model, info.Fruit)
	return model
end

-- Postava, kterou u hráče rozhýbe Ui/Npcs. Kloub zůstává na dílech jako atribut.
local function createNpc(models, name, cframe, scale, parent)
	local model = create(models, name, cframe, { Parent = parent, Scale = scale })
	model:SetAttribute("Origin", cframe)
	model:SetAttribute("Scale", scale)
	CollectionService:AddTag(model, "Npc")
end

-- Stánek místního obchodníka zóny. Projít se jím nedá díky jednoduchým neviditelným kvádrům.
local function buildMarket(models, parent, stand, at)
	local info = Traders.List[stand.Zone]
	local model = Instance.new("Model")
	model.Name = "SellStand"
	model:SetAttribute("Zone", stand.Zone)
	local market = create(models, "Market" .. stand.Zone, at, { Parent = model })
	local who = create(models, "Trader" .. stand.Zone, at, { Parent = model })
	for _, item in ipairs(market:GetChildren()) do
		item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
	end
	for _, item in ipairs(who:GetChildren()) do
		item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = false, false, false, item.Transparency < 1
	end
	for _, solid in ipairs(info.Solid) do
		part(model, { Name = "Solid", Size = solid[1], CFrame = at * CFrame.new(solid[2]), Transparency = 1 })
	end
	who:SetAttribute("Zone", stand.Zone)
	who:SetAttribute("Origin", at)
	CollectionService:AddTag(who, "ZoneTrader")
	prompt(model, at * CFrame.new(0, 3.6, 5), Vector3.new(8, 2, 2), "SellPrompt", "Sell mushrooms", info.Name)
	model.Parent = parent
end

local function buildStand(models, parent, stand)
	local at = CFrame.new(stand.X, surface(stand.X, stand.Z, 5), stand.Z) * CFrame.Angles(0, math.rad(stand.Yaw) + math.pi, 0)
	if stand.Zone ~= Traders.Village then
		buildMarket(models, parent, stand, at)
		return
	end
	local model = Instance.new("Model")
	model.Name = "SellStand"
	model:SetAttribute("Zone", stand.Zone)
	for _, item in ipairs(create(models, "Bench", at, { Parent = model }):GetChildren()) do
		item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
	end
	for _, item in ipairs(create(models, "PorciniCounter", at, { Parent = model }):GetChildren()) do
		item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
	end
	part(model, { Name = "Solid", Size = Vector3.new(11.8, 5, 2.9), CFrame = at * CFrame.new(0, 0.3, 3.2), Transparency = 1 })
	part(model, { Name = "Step", Size = Vector3.new(11, 1.2, 4), CFrame = at * CFrame.new(0, 0.6, -0.4), Color = rgb(138, 95, 63) })
	createNpc(models, "Merchant", at * CFrame.new(0, 1.15, -0.2), 1, model)
	prompt(model, at * CFrame.new(0, 3.5, 4), Vector3.new(8, 2, 2), "SellPrompt", "Sell mushrooms", "Mr. Porcini")
	model.Parent = parent
end

local function buildCamp(models, parent)
	local camp = WorldMap.QuestCamp
	local position = Vector3.new(camp.X, surface(camp.X, camp.Z, 5), camp.Z)
	-- Barkley se dívá k vesnici, odkud hráč přichází.
	local at = CFrame.lookAt(position, position + Vector3.new(camp.X, 0, camp.Z))
	local model = Instance.new("Model")
	model.Name = "QuestCamp"
	create(models, "Camp", at, { Parent = model })
	createNpc(models, "QuestMaster", at, 1.15, model)
	create(models, "Lantern", at * CFrame.new(-13, 0, 4), { Parent = model })
	create(models, "Lantern", at * CFrame.new(12, 0, 0), { Parent = model })
	prompt(model, at * CFrame.new(0, 3.5, 3), Vector3.new(4, 4, 2), "QuestPrompt", "Talk", "Barkley")
	model.Parent = parent
end

local function buildBridge(models, parent, bridge)
	local from = Vector3.new(bridge.From.X, surface(bridge.From.X, bridge.From.Z) + 0.4, bridge.From.Z)
	local to = Vector3.new(bridge.To.X, surface(bridge.To.X, bridge.To.Z) + 0.4, bridge.To.Z)
	local at = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0)
	local model = create(models, "Bridge", at, { Parent = parent })
	-- Rovná neviditelná deska, aby se po mostě chodilo hladce.
	local floor = part(model, { Name = "Floor", Size = Vector3.new(WorldMap.BridgeLength + 1, 1, 7.6), CFrame = at * CFrame.new(0, -0.5, 0), Transparency = 1 })
	CollectionService:AddTag(floor, "BridgeFloor") -- po něm běží šipky cesty (Ui/Guide)
end

-- Text namalovaný na desce cedule, z obou stran.
local function paintText(parent, cframe, size, lines)
	local board = part(parent, { Name = "Text", Size = Vector3.new(size.X, size.Y, 0.1), CFrame = cframe, Transparency = 1, CanCollide = false, CanQuery = false })
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 50
		gui.LightInfluence = 1
		gui.ZOffset = 1
		for index, text in ipairs(lines) do
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Position = UDim2.fromScale(0, index == 1 and 0 or 0.62)
			label.Size = UDim2.fromScale(1, #lines == 1 and 1 or (index == 1 and 0.64 or 0.36))
			label.Font = Enum.Font.FredokaOne
			label.Text = text
			label.TextScaled = true
			label.TextColor3 = rgb(74, 48, 34)
			label.Parent = gui
		end
		gui.Parent = board
	end
end

-- Cedule jako stavebnice: pata, na ní za každý nápis jeden díl sloupu se šipkou a nahoře hlavice. Stejně se staví malá i velká.
-- at = zem pod sloupem, osa X je směr šipek. Nápis je na každé šipce z obou stran.
local SIGN_STEP, SIGN_LOW = 2.5, 1 -- výška jednoho dílu a kolik holých dílů je pod první šipkou
local function buildSign(models, parent, at, names)
	local model = Instance.new("Model")
	model.Name = "Signpost"
	create(models, "SignFoot", at, { Parent = model })
	for index = 1, SIGN_LOW + #names do
		create(models, "SignPost", at * CFrame.new(0, (index - 1) * SIGN_STEP, 0), { Parent = model })
	end
	create(models, "SignTop", at * CFrame.new(0, (SIGN_LOW + #names) * SIGN_STEP, 0), { Parent = model })
	for index, name in ipairs(names) do
		-- První místo v seznamu je nejblíž, proto patří dolů.
		local here = at * CFrame.new(0, (SIGN_LOW + index - 0.45) * SIGN_STEP, 0) * CFrame.Angles(0, math.rad(index % 2 == 0 and 4 or -4), 0)
		local arrow = create(models, "SignArrow", here, { Parent = model })
		for _, item in ipairs(arrow:GetChildren()) do
			item.CanCollide = false
		end
		-- Proužek v barvě kraje na konci za sloupem.
		for _, zone in ipairs(WorldMap.Zones) do
			if zone.Name == name then
				part(model, { Name = "Stripe", Size = Vector3.new(0.4, 1.5, 0.84), CFrame = here * CFrame.new(-1.15, 0, 0), Color = zone.Color, CanCollide = false, Material = M.SmoothPlastic })
			end
		end
		paintText(model, here * CFrame.new(4.3, 0, 0), Vector3.new(6.4, 1.3, 0), { name })
		model.Text.Size = Vector3.new(6.4, 1.3, 0.84)
		model.Text.Name = "Name" .. index
	end
	model.PrimaryPart = model:FindFirstChildWhichIsA("BasePart", true)
	model.Parent = parent
	return model
end

-- Kde kolem města stojí rozcestníky: { X, Z, Dir, Names }. Cesty, které vycházejí ze stejného místa, mají jeden společný.
-- Když je jmen moc, zbytek dostane druhý sloup na opačné straně cesty.
local SIGN_MOST = 4
function WorldBuilder.PlanSigns()
	local result = {}
	for _, exit in ipairs(TraderRoute.Exits()) do
		local along = WorldMap.HubRadius - 6
		local ax, az = WorldMap.PathPoint(exit.Path, along - 3)
		local bx, bz = WorldMap.PathPoint(exit.Path, along + 3)
		local ahead = Vector3.new(bx - ax, 0, bz - az).Unit
		local known = nil
		for _, other in ipairs(result) do
			if (other.Road.X - ax) ^ 2 + (other.Road.Z - az) ^ 2 < 26 ^ 2 then
				known = other
			end
		end
		if not known then
			known = { Road = Vector3.new(ax, 0, az), Dir = ahead, Names = {} }
			table.insert(result, known)
		end
		for _, name in ipairs(exit.Names) do
			if not table.find(known.Names, name) then
				table.insert(known.Names, name)
			end
		end
	end
	for index = 1, #result do
		local sign = result[index]
		if #sign.Names > SIGN_MOST then
			local half = math.ceil(#sign.Names / 2)
			table.insert(result, { Road = sign.Road, Dir = sign.Dir, Side = -1, Names = table.move(sign.Names, half + 1, #sign.Names, 1, {}) })
			sign.Names = table.move(sign.Names, 1, half, 1, {})
		end
	end
	for _, sign in ipairs(result) do
		local side = (sign.Side or 1) * 9.5
		sign.X, sign.Z = sign.Road.X - sign.Dir.Z * side, sign.Road.Z + sign.Dir.X * side
	end
	return result
end

local function buildSignpost(models, parent, sign)
	local position = Vector3.new(sign.X, surface(sign.X, sign.Z, 1.5) - 0.1, sign.Z)
	-- Šipky míří ven z města a trochu k cestě, aby šel nápis přečíst už při příchodu.
	local turn = math.rad(90 + (sign.Side == -1 and -28 or 28))
	buildSign(models, parent, CFrame.lookAt(position, position + sign.Dir) * CFrame.Angles(0, turn, 0), sign.Names)
end

-- Nástěnka se dvěma sloupky, nápis z obou stran. at = zem uprostřed.
local function buildBoard(models, parent, at, lines)
	local model = create(models, "SignBoard", at, { Parent = parent })
	paintText(model, at * CFrame.new(0, 5, 0), Vector3.new(7, 2.3, 0), lines)
	model.Text.Size = Vector3.new(7, 2.3, 0.66)
	return model
end

-- Tunel do sousedního kraje: otvor ve skále, před ním brána se jménem a levelem.
local function buildTunnel(models, parent, portal)
	local target = WorldMap.Zone(portal.To)
	local yaw = CFrame.Angles(0, math.rad(portal.Yaw), 0)
	local at = CFrame.new(portal.X, surface(portal.X, portal.Z, 8) - 0.6, portal.Z) * yaw * CFrame.new(0, 0, -5)
	local mouth = create(models, portal.From == "Frost" and "IceMouth" or "CaveMouth", at, { Parent = parent, Scale = 1.25, Colors = table.clone(PALETTES[portal.From] or PALETTES.Forest) })
	mouth.Name = "Tunnel" .. portal.Id
	-- Uvnitř svítí barva kraje, do kterého tunel vede.
	local glow = part(parent, { Name = "Glow", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = at * CFrame.new(0, 9, 1), Color = target.Color:Lerp(rgb(255, 255, 255), 0.35), Material = M.Neon, CanCollide = false, CanQuery = false, CastShadow = false })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = glow.Color, 34, 2.4, glow
	for _, side in ipairs({ -1, 1 }) do
		local spot = at * Vector3.new(side * 11, 0, 10)
		local torch = create(models, "CaveTorch", CFrame.new(spot.X, surface(spot.X, spot.Z), spot.Z), { Parent = parent })
		local flame = Instance.new("PointLight")
		flame.Color, flame.Range, flame.Brightness, flame.Parent = rgb(255, 160, 80), 22, 1.4, torch.PrimaryPart
	end
	local x, z = portal.X + portal.Nx * 27, portal.Z + portal.Nz * 27
	local position = Vector3.new(x, surface(x, z), z)
	local front = CFrame.lookAt(position, position - Vector3.new(portal.Nx, 0, portal.Nz))
	local gate = create(models, "ZoneGate", front, { Parent = parent, Colors = { ["#3fa0a0"] = target.Color } })
	paintText(gate, front * CFrame.new(0, 11.4, 0), Vector3.new(11.6, 2.8, 0), { target.Name, "Level " .. target.Level })
	gate.Text.Size = Vector3.new(11.6, 2.8, 0.88)
end

-- Zadavatel úkolů v biomu, s lucernou a nástěnkou.
local function buildGiver(models, parent, spot)
	local info = QuestGivers.Get(spot.Id)
	local at = CFrame.new(spot.X, surface(spot.X, spot.Z, 0.8), spot.Z) * CFrame.Angles(0, math.rad(spot.Yaw), 0)
	local model = create(models, info.Model, at, { Parent = parent })
	model:SetAttribute("Origin", at)
	model:SetAttribute("Giver", spot.Id)
	for _, item in ipairs(model:GetChildren()) do
		item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
	end
	CollectionService:AddTag(model, "Folk")
	part(model, { Name = "Solid", Size = Vector3.new(3.4, 6, 3), CFrame = at * CFrame.new(0, 3, 0), Transparency = 1 })
	local lampX = at * Vector3.new(-6, 0, -1.5)
	create(models, "Lantern", CFrame.new(lampX.X, surface(lampX.X, lampX.Z), lampX.Z) * at.Rotation, { Parent = parent })
	local anchor = prompt(model, at * CFrame.new(0, 3.5, 2.5), Vector3.new(4, 4, 2), "QuestPrompt", "Talk", info.Name)
	anchor:FindFirstChildOfClass("ProximityPrompt"):SetAttribute("Giver", spot.Id)
end

-- Domy vesničanů stojí tam, kde je má WorldMap.Houses.
function WorldBuilder.PlanHouses()
	return WorldMap.Houses
end

-- Dům z balíčku. Zastavují o něj jednoduché kvádry, ne jeho tvar, a pod ním je kamenný základ, aby na svahu nevisel.
local function buildHouse(models, parent, name, at, scale)
	scale = scale or 1
	local model = create(models, name, at, { Parent = parent, Scale = scale })
	for _, item in ipairs(model:GetChildren()) do
		item.CanCollide, item.CanQuery = false, false
	end
	local data = HouseData[name]
	for index, solid in ipairs(data.Solid) do
		part(model, { Name = "Solid", Size = solid[1] * scale, CFrame = at * CFrame.new(solid[2] * scale), Transparency = 1, CastShadow = false })
		if not name:find("^TreeHut") and solid[2].Y - solid[1].Y / 2 < 0.2 and solid[1].X > 9 and solid[1].Z > 9 then
			part(model, { Name = "Base", Size = Vector3.new(solid[1].X + 0.6, 7, solid[1].Z + 0.6), CFrame = at * CFrame.new(solid[2].X, -3.2, solid[2].Z), Color = rgb(112, 108, 102), Material = M.Cobblestone })
		end
	end
	return model
end

-- Dveře domu: E přenese hráče dovnitř. Outside = kam se vrátí.
-- reach = jak daleko přede dveřmi se hráč objeví, když vyjde (na plošině ve stromech jen kousek).
local function buildDoor(model, name, at, scale, reach)
	scale = scale or 1
	local room = Interiors.Rooms[name]
	if not room then
		return
	end
	local across, sill = (room.DoorX or 0) * scale, room.Door * scale
	local anchor = prompt(model, at * CFrame.new(across, 4, sill + 0.8), Vector3.new(3.4, 6, 1), "DoorPrompt", "Enter", room.Name)
	local item = anchor:FindFirstChildOfClass("ProximityPrompt")
	item.MaxActivationDistance = 9
	item:SetAttribute("Room", name)
	item:SetAttribute("Outside", at * CFrame.new(across, 3.5, sill + (reach or 5)) * CFrame.Angles(0, math.pi, 0))
end

-- Postava, u které se nakupuje.
-- Opravy postav z balíčku, které nepotřebují nový import. Klíč = barva dílu a jeho kloub.
local REFIT = {
	Nettie = {
		["#d9a441 Body"] = { Joint = "Head", Shift = Vector3.new(0, 0.06, 0.22) }, -- brýle patří na hlavu, ne do ní
		["#d8dde6 Item"] = { Center = Vector3.new(1.8, 3.2, 2.3) }, -- jehla míří z packy dolů
	},
	Bram = {
		["#d9a441 Body"] = { Joint = "Head" },
	},
	Finn = {
		["#ffffff Item"] = { Joint = "OldLine", Loose = true }, -- vlasec se kreslí pokaždé znovu
		["#e2574c Item"] = { Joint = "Bobber", Center = Vector3.zero, Loose = true },
		["#7fb4cc ForeL"] = { Joint = "Fish", Center = Vector3.new(0, 0.25, 0), Loose = true },
		["#5f98b4 ForeL"] = { Joint = "Fish", Center = Vector3.new(0, -0.95, 0), Loose = true },
	},
}

-- Drobnosti, které animace (Ui/Folk) rozmisťuje: { kloub, velikost, barva, neon, tvar }.
local LEATHER, THREAD = rgb(196, 134, 78), rgb(255, 214, 92)
local LOOSE = {
	Nettie = { { "Thread", Vector3.new(0.05, 0.05, 1), THREAD, true }, { "Leather", Vector3.new(2.7, 0.1, 1.15), LEATHER }, { "Leather", Vector3.new(2.3, 0.12, 0.8), rgb(214, 156, 98) } },
	Bram = { { "Tongs", Vector3.new(0.16, 0.16, 1), rgb(58, 60, 68) }, { "Grip", Vector3.new(0.3, 0.1, 1), rgb(58, 60, 68) } },
	Mabel = { { "Ladle", Vector3.new(0.14, 0.14, 1), rgb(138, 96, 62) }, { "Pour", Vector3.new(0.16, 0.16, 1), rgb(160, 236, 120), true } },
	Finn = { { "Line", Vector3.new(0.045, 0.045, 1), rgb(245, 250, 255) }, { "Ring", Vector3.new(0.06, 1, 1), rgb(222, 244, 255), false, Enum.PartType.Cylinder } },
}
for index = 1, 8 do
	table.insert(LOOSE.Nettie, { "Stitch" .. index, Vector3.new(0.16, 0.06, 0.07), THREAD, true })
end
for index = 1, 6 do
	table.insert(LOOSE.Bram, { "Spark" .. index, Vector3.new(0.13, 0.13, 0.13), rgb(255, 190, 80), true })
	table.insert(LOOSE.Finn, { "Drop" .. index, Vector3.new(0.16, 0.16, 0.16), rgb(200, 236, 255), false, Enum.PartType.Ball })
end
for index = 1, 3 do
	table.insert(LOOSE.Finn, { "Tail" .. index, Vector3.new(0.5, 0.72, 0.12), rgb(95, 152, 180) })
	table.insert(LOOSE.Finn, { "Tail" .. index, Vector3.new(0.3, 0.6, 0.3), rgb(127, 180, 204) })
end

-- Nettiin šicí stolek: deska, nohy, cívka a jehelníček. at = kde Nettie stojí.
local function buildSewingTable(parent, at)
	local model = Instance.new("Model")
	model.Name = "SewingTable"
	local function add(size, x, y, z, color, shape, neon)
		local flat = shape == Enum.PartType.Cylinder
		local item = part(model, { Name = "Piece", Size = flat and Vector3.new(size.Y, size.X, size.Z) or size, CFrame = at * CFrame.new(x, y, z) * (flat and CFrame.Angles(0, 0, math.pi / 2) or CFrame.new()), Color = color, CanCollide = false, Material = neon and M.Neon or M.SmoothPlastic })
		item.Shape = shape or Enum.PartType.Block
	end
	add(Vector3.new(4.4, 0.24, 1.7), 0.1, 2.24, 2.95, rgb(150, 106, 72))
	add(Vector3.new(4.1, 0.3, 1.4), 0.1, 2.0, 2.95, rgb(112, 76, 52))
	for _, x in ipairs({ -1.8, 2 }) do
		for _, z in ipairs({ 2.35, 3.55 }) do
			add(Vector3.new(0.28, 2.1, 0.28), x, 0.95, z, rgb(112, 76, 52))
		end
	end
	add(Vector3.new(0.42, 0.5, 0.42), -1.72, 2.6, 3.3, THREAD, Enum.PartType.Cylinder)
	add(Vector3.new(0.6, 0.08, 0.6), -1.72, 2.88, 3.3, rgb(112, 76, 52), Enum.PartType.Cylinder)
	add(Vector3.new(0.6, 0.6, 0.6), 1.95, 2.55, 3.35, rgb(226, 87, 76), Enum.PartType.Ball)
	part(model, { Name = "Solid", Size = Vector3.new(4.4, 2.4, 1.7), CFrame = at * CFrame.new(0.1, 1.2, 2.95), Transparency = 1 })
	model.Parent = parent
end

-- Finnův kyblík: stěny z latěk, voda a ucho.
local BUCKET = Vector3.new(-1.75, 0, 2.55)
local function buildBucket(parent, at)
	local model = Instance.new("Model")
	model.Name = "Bucket"
	local center = at * CFrame.new(BUCKET)
	local function ring(count, radius, size, y, color, tilt)
		for index = 1, count do
			local cframe = center * CFrame.Angles(0, index / count * math.pi * 2, 0) * CFrame.new(0, y, radius) * CFrame.Angles(tilt or 0, 0, 0)
			part(model, { Name = "Piece", Size = size, CFrame = cframe, Color = color, CanCollide = false, Material = M.SmoothPlastic })
		end
	end
	ring(10, 0.72, Vector3.new(0.5, 1.35, 0.12), 0.68, rgb(168, 122, 82), 0.12)
	ring(10, 0.72, Vector3.new(0.52, 0.14, 0.18), 0.34, rgb(75, 74, 82), 0.12)
	ring(10, 0.81, Vector3.new(0.56, 0.14, 0.18), 1.08, rgb(75, 74, 82), 0.12)
	for _, x in ipairs({ -0.84, 0.84 }) do
		part(model, { Name = "Piece", Size = Vector3.new(0.1, 0.62, 0.1), CFrame = center * CFrame.new(x * 0.93, 1.6, 0) * CFrame.Angles(0, 0, x * 0.35), Color = rgb(75, 74, 82), CanCollide = false })
	end
	part(model, { Name = "Piece", Size = Vector3.new(1.42, 0.1, 0.1), CFrame = center * CFrame.new(0, 1.9, 0), Color = rgb(112, 76, 52), CanCollide = false })
	local water = part(model, { Name = "Piece", Size = Vector3.new(0.1, 1.4, 1.4), CFrame = center * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(86, 170, 200), CanCollide = false, Material = M.SmoothPlastic })
	water.Shape = Enum.PartType.Cylinder
	model.Parent = parent
end

local function buildKeeper(models, parent, id, at, tag, action)
	local model = create(models, "Folk" .. id, at, { Parent = parent, Refit = REFIT[id] })
	model:SetAttribute("Origin", at)
	model:SetAttribute("Giver", id)
	model:SetAttribute("Water", WorldMap.WaterLevel - at.Position.Y) -- hladina pod Finnovým molem
	for _, info in ipairs(LOOSE[id] or {}) do
		local item = part(model, { Name = "Loose", Size = info[2], CFrame = at, Color = info[3], Transparency = 1, Material = info[4] and M.Neon or M.SmoothPlastic, CastShadow = false })
		item.Shape = info[5] or Enum.PartType.Block
		item:SetAttribute("Joint", info[1])
	end
	if id == "Nettie" then
		buildSewingTable(parent, at)
	elseif id == "Mabel" then
		create(models, "MushCauldron", at * CFrame.new(0.1, 0, 3.4), { Parent = parent, Scale = 0.8 })
	elseif id == "Finn" then
		buildBucket(parent, at)
	end
	for _, item in ipairs(model:GetChildren()) do
		item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
	end
	CollectionService:AddTag(model, "Folk")
	part(model, { Name = "Solid", Size = Vector3.new(4, 6, 4), CFrame = at * CFrame.new(0, 3, 0), Transparency = 1 })
	-- Nápověda je nízko, aby nezakrývala, co postava dělá.
	prompt(model, at * CFrame.new(0, 1.1, 4), Vector3.new(4, 2, 2), tag, action or "Shop", id)
end

-- Vnitřek domu: podlaha, stěny a strop z obyčejných dílů (aby se o ně zastavila kamera), nábytek z balíčku.
local function buildRoom(models, parent, id)
	local room = Interiors.Rooms[id]
	local center = CFrame.new(Interiors.Origin(id))
	local model = Instance.new("Model")
	model.Name = "Room" .. id
	local width, depth, height = room.Width, room.Depth, room.Height
	local floor, wood = room.Stone and M.Cobblestone or M.WoodPlanks, rgb(107, 74, 53)
	local reach = room.Round or depth / 2
	part(model, { Name = "Floor", Size = Vector3.new(width + 4, 2, depth + 4), CFrame = center * CFrame.new(0, -1, 0), Color = room.Floor, Material = floor })
	part(model, { Name = "Ceiling", Size = Vector3.new(width + 4, 2, depth + 4), CFrame = center * CFrame.new(0, height + 1, 0), Color = rgb(92, 64, 46), Material = M.WoodPlanks })
	local function wall(at, length)
		part(model, { Name = "Wall", Size = Vector3.new(length, height, 2), CFrame = at * CFrame.new(0, height / 2, -1), Color = room.Wall, Material = room.Stone and M.Cobblestone or M.SmoothPlastic })
		part(model, { Name = "Skirting", Size = Vector3.new(length, 1.6, 0.5), CFrame = at * CFrame.new(0, 0.8, 0.2), Color = wood })
		if not room.Round and not room.Stone then
			-- Hrázdění: sloupky a šikmé vzpěry v rozích, dole kamenný sokl.
			for _, x in ipairs({ -length / 2 + 0.5, -length / 6, 0, length / 6, length / 2 - 0.5 }) do
				part(model, { Name = "Stud", Size = Vector3.new(0.8, height, 0.4), CFrame = at * CFrame.new(x, height / 2, 0.1), Color = wood, CanCollide = false })
			end
			for _, side in ipairs({ -1, 1 }) do
				part(model, { Name = "Stud", Size = Vector3.new(0.55, 5, 0.34), CFrame = at * CFrame.new(side * (length / 2 - 2), height - 2.4, 0.1) * CFrame.Angles(0, 0, side * 0.72), Color = wood, CanCollide = false })
			end
			part(model, { Name = "Plinth", Size = Vector3.new(length, 2.6, 0.36), CFrame = at * CFrame.new(0, 1.3, 0.12), Color = rgb(132, 128, 120), Material = M.Cobblestone, CanCollide = false })
		end
		part(model, { Name = "Trim", Size = Vector3.new(length, 0.9, 0.6), CFrame = at * CFrame.new(0, height - 0.5, 0.2), Color = wood })
	end
	local windows = {}
	if room.Round then
		local sides = 12
		local length = 2 * reach * math.tan(math.pi / sides) + 0.5
		for index = 0, sides - 1 do
			local at = center * CFrame.Angles(0, index / sides * math.pi * 2, 0) * CFrame.new(0, 0, -reach)
			wall(at, length)
			if index == 2 or index == 4 or index == 8 or index == 10 then
				table.insert(windows, at)
			end
		end
	else
		wall(center * CFrame.new(0, 0, -depth / 2), width)
		wall(center * CFrame.new(0, 0, depth / 2) * CFrame.Angles(0, math.pi, 0), width)
		for _, side in ipairs({ 1, -1 }) do
			local at = center * CFrame.new(side * width / 2, 0, 0) * CFrame.Angles(0, -side * math.pi / 2, 0)
			wall(at, depth)
			table.insert(windows, at * CFrame.new(side * -depth * 0.28, 0, 0))
			table.insert(windows, center * CFrame.new(side * width * 0.3, 0, depth / 2) * CFrame.Angles(0, math.pi, 0))
		end
		-- Trámy pod stropem.
		for index = -1, 1 do
			part(model, { Name = "Beam", Size = Vector3.new(width, 1, 1), CFrame = center * CFrame.new(0, height - 0.6, index * depth * 0.3), Color = wood })
		end
	end
	if room.Loft then
		-- Patro nad zadní částí, zábradlí a schody podél levé zdi.
		local tall, edge = room.Loft.Y, room.Loft.Edge
		local deep = edge + depth / 2
		part(model, { Name = "Loft", Size = Vector3.new(width, 0.8, deep), CFrame = center * CFrame.new(0, tall - 0.4, edge - deep / 2), Color = room.Floor, Material = M.WoodPlanks })
		part(model, { Name = "Beam", Size = Vector3.new(width, 1.1, 1), CFrame = center * CFrame.new(0, tall - 1.2, edge - 0.5), Color = wood })
		for _, x in ipairs({ -width / 2 + 5.4, width / 2 - 1 }) do
			part(model, { Name = "Post", Size = Vector3.new(0.9, tall - 0.8, 0.9), CFrame = center * CFrame.new(x, (tall - 0.8) / 2, edge - 0.5), Color = wood })
		end
		local open = width - 5
		part(model, { Name = "Rail", Size = Vector3.new(open, 0.35, 0.35), CFrame = center * CFrame.new(2.5, tall + 2.9, edge - 0.3), Color = wood })
		for index = 0, math.floor(open / 2) do
			part(model, { Name = "Rail", Size = Vector3.new(0.25, 2.9, 0.25), CFrame = center * CFrame.new(5 - width / 2 + 0.2 + index * (open - 0.4) / math.floor(open / 2), tall + 1.45, edge - 0.3), Color = wood, CanCollide = false })
		end
		part(model, { Name = "Solid", Size = Vector3.new(open, 3.2, 0.4), CFrame = center * CFrame.new(2.5, tall + 1.6, edge - 0.3), Transparency = 1 })
		local count = math.ceil(tall / 0.9)
		local run = math.min(depth / 2 - edge - 1.2, tall * 1.25)
		for index = 1, count do
			local high = index * tall / count
			part(model, { Name = "Step", Size = Vector3.new(4.4, 0.4, run / count + 0.25), CFrame = center * CFrame.new(-width / 2 + 2.3, high - 0.2, edge + run - (index - 0.5) * run / count), Color = room.Floor:Lerp(wood, index % 2 * 0.35), Material = M.WoodPlanks, CanCollide = false })
		end
		-- Chodí se po neviditelné rampě, po schodech by se zakopávalo.
		local ramp = Instance.new("WedgePart")
		ramp.Name, ramp.Anchored, ramp.Transparency, ramp.CanTouch = "Ramp", true, 1, false
		ramp.Size, ramp.CFrame = Vector3.new(4.4, tall, run), center * CFrame.new(-width / 2 + 2.3, tall / 2, edge + run / 2) * CFrame.Angles(0, math.pi, 0)
		ramp.Parent = model
		part(model, { Name = "Rail", Size = Vector3.new(0.35, 0.35, math.sqrt(run * run + tall * tall)), CFrame = center * CFrame.new(-width / 2 + 4.6, tall / 2 + 2.9, edge + run / 2) * CFrame.Angles(math.atan2(tall, run), 0, 0), Color = wood })
	end
	local function furnish(name, at, scale)
		local item = create(models, "Furn" .. name, at, { Parent = model, Scale = scale })
		local low, high = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
		for _, piece in ipairs(item:GetChildren()) do
			piece.CanCollide, piece.CanTouch, piece.CanQuery = false, false, false
			local offset = at:PointToObjectSpace(piece.CFrame.Position)
			low, high = low:Min(offset - piece.Size / 2), high:Max(offset + piece.Size / 2)
		end
		if not Interiors.Flat[name] then
			part(model, { Name = "Solid", Size = high - low, CFrame = at * CFrame.new((low + high) / 2), Transparency = 1 })
		end
		return item
	end
	for _, info in ipairs(room.Items) do
		local at = center * CFrame.new(info[2], info[6] or 0, info[3]) * CFrame.Angles(0, math.rad(info[4] or 0), 0)
		local item = furnish(info[1], at, info[5])
		if info[1] == "Bed" or info[1] == "Fireplace" then
			local anchor = prompt(item, at * CFrame.new(0, 3, info[1] == "Bed" and 0 or 3), Vector3.new(3, 3, 3), "RestPrompt", "Rest", "")
			anchor:FindFirstChildOfClass("ProximityPrompt").MaxActivationDistance = 7
		end
		if info[1] == "Fireplace" or info[1] == "Hearth" then
			local glow = part(model, { Name = "Fire", Size = Vector3.new(1, 1, 1), CFrame = at * CFrame.new(0, 3, 3), Transparency = 1, CanCollide = false, CanQuery = false })
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Parent = rgb(255, 150, 70), 18, 1.3, glow
		end
	end
	for _, at in ipairs(windows) do
		furnish("Window", at * CFrame.new(0, room.Loft and 5.4 or height * 0.52, 0.4))
	end
	for _, side in ipairs(width > 36 and { -0.27, 0.27 } or { 0 }) do
		local lamp = furnish("Lamp", center * CFrame.new(side * width, height - 2.4, room.Loft and 4 or 0))
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = rgb(255, 214, 160), 42, 1.7, lamp.PrimaryPart
	end
	local out = center * CFrame.new(0, 0, reach - 0.2) * CFrame.Angles(0, math.pi, 0)
	furnish("Door", out)
	prompt(model, out * CFrame.new(0, 4, 1), Vector3.new(4, 6, 1), "DoorPrompt", "Leave", "").Name = "Exit"
	-- Věci k ukradení, každá na svém podstavci (čajník stojí rovnou na stole).
	for index, info in ipairs(room.Loot or {}) do
		local base = center * CFrame.new(info[2], 0, info[3])
		local tall = index == 1 and 2.55 or 2.4
		local stand = Instance.new("Model")
		stand.Name = "Loot" .. info[1]
		if index > 1 then
			for _, piece in ipairs({ { 0.4, 2.6, 0.2 }, { 1.7, 1.7, 1.2 }, { 0.4, 2.3, 2.2 } }) do
				local column = part(stand, { Name = "Stand", Size = Vector3.new(piece[1], piece[2], piece[2]), CFrame = base * CFrame.new(0, piece[3], 0) * CFrame.Angles(0, 0, math.pi / 2), Color = wood })
				column.Shape = Enum.PartType.Cylinder
			end
		end
		local loot = FruitModels.Create(info[1], 0.95)
		local low = math.huge
		for _, piece in ipairs(loot:GetChildren()) do
			low = math.min(low, piece.CFrame.Position.Y - piece.Size.Y / 2)
		end
		for _, piece in ipairs(loot:GetChildren()) do
			piece.CFrame = base * CFrame.new(0, tall - low, 0) * piece.CFrame
			piece.Name = "Loot"
			piece.Parent = stand
		end
		loot:Destroy()
		stand.Parent = model
		local anchor = prompt(stand, base * CFrame.new(0, tall + 1, 0), Vector3.new(2.4, 2.4, 2.4), "LootPrompt", "Steal", "")
		local item = anchor:FindFirstChildOfClass("ProximityPrompt")
		item.MaxActivationDistance, item.HoldDuration = 6, 1
		item:SetAttribute("Item", info[1])
	end
	model.Parent = parent
end

-- { velikost, střed, náklon }: domek, molo, plošina na konci a rampy z břehu.
local PIER = {
	{ Vector3.new(22, 0.4, 5.2), Vector3.new(0, 0.98, 9.2) },
	{ Vector3.new(5, 0.4, 21.6), Vector3.new(0, 0.98, 17.4) },
	{ Vector3.new(12, 0.4, 5), Vector3.new(0, 0.98, 26) },
	{ Vector3.new(6.4, 0.4, 3.4), Vector3.new(5.35, -0.08, 8.7), -20 },
	{ Vector3.new(6.4, 0.4, 3.4), Vector3.new(-5.35, -0.08, 8.7), 20 },
}

-- Tržnice: otevřená hala na kamenné podestě ve stylu okolních domů. Nápis je vpředu i vzadu, obchoduje se ze všech čtyř pultů.
local function buildMarket(models, parent, at)
	local model = create(models, "MarketHall", at, { Parent = parent })
	for _, item in ipairs(model:GetChildren()) do
		item.CanCollide, item.CanQuery = false, false
	end
	local v = Vector3.new
	local function solid(size, x, y, z)
		part(model, { Name = "Solid", Size = size, CFrame = at * CFrame.new(x, y, z), Transparency = 1, CastShadow = false })
	end
	part(model, { Name = "Base", Size = v(29, 7, 19), CFrame = at * CFrame.new(0, -2.65, 0), Color = rgb(112, 108, 102), Material = M.Cobblestone })
	for _, side in ipairs({ -1, 1 }) do
		solid(v(9, 0.5, 1.8), 0, 0.2, side * 10.4)
		solid(v(27, 9, 4.2), 0, 17.4, side * 5.2) -- střecha, ať přes ni kamera nevjede
		for _, x in ipairs({ -12, -4.2, 4.2, 12 }) do
			solid(v(1.5, 10, 1.5), x, 5.9, side * 7)
		end
		for _, x in ipairs({ -8.1, 8.1 }) do
			solid(v(7, 3.4, 3.2), x, 2.6, side * 5.6)
			local anchor = prompt(model, at * CFrame.new(x, 4, side * 7.6), v(5, 3, 2), "MarketPrompt", "Trade", "Market")
			anchor:FindFirstChildOfClass("ProximityPrompt").MaxActivationDistance = 11
		end
	end
	solid(v(2.6, 3, 7), 13, 2.4, 0)
	solid(v(2.6, 3, 8), -13, 2.4, 0)
	paintText(model, at * CFrame.new(0, 14, 0), v(7.7, 1.8, 0), { "Market" })
	model.Text.Size = v(7.7, 1.8, 18.24)
	return model
end

-- Farma za městem: pole, vozík se zeleninou, strašák a plot. Plodiny i farmáře kreslí klient (Ui/FarmFx).
local function buildFarm(models, parent)
	local folder = Instance.new("Folder")
	folder.Name = "Farm"
	local function ground(x, z)
		return CFrame.new(x, surface(x, z, 1), z)
	end
	for _, field in ipairs(Farm.Fields) do
		for row = 1, Farm.Rows do
			for _, side in ipairs({ -1, 1 }) do
				local spot = Farm.Row(field, row)
				local soil = create(models, "SoilRow", ground(spot.X + side * 6.75, spot.Z), { Parent = folder })
				for _, item in ipairs(soil:GetChildren()) do
					item.CanCollide = false
				end
			end
		end
	end
	create(models, "FarmScarecrow", ground(Farm.Scarecrow.X, Farm.Scarecrow.Z) * CFrame.Angles(0, math.rad(200), 0), { Parent = folder })
	for _, fence in ipairs(Farm.Fences) do
		create(models, "FarmFence", ground(fence[1], fence[2]) * CFrame.Angles(0, math.rad(fence[3]), 0), { Parent = folder })
	end
	local cart = ground(Farm.Cart.X, Farm.Cart.Z) * CFrame.Angles(0, math.rad(Farm.Cart.Yaw), 0)
	local model = create(models, "FarmCart", cart, { Parent = folder })
	for _, item in ipairs(model:GetChildren()) do
		item.CanCollide = false
	end
	part(model, { Name = "Solid", Size = Vector3.new(8.8, 3.6, 4.6), CFrame = cart * CFrame.new(0, 1.8, 0), Transparency = 1 })
	for index, id in ipairs(Farm.Goods) do
		local anchor = prompt(model, cart * CFrame.new((index - 2) * 2.8, 3.8, 1.8), Vector3.new(2, 1.6, 1.4), "FarmPrompt", "Buy " .. id:lower() .. " for", "")
		local item = anchor:FindFirstChildOfClass("ProximityPrompt")
		item:SetAttribute("Cost", Farm.Costs[id])
		item:SetAttribute("Good", id)
		item.MaxActivationDistance = 7
	end
	buildBoard(models, folder, ground(Farm.Sign.X, Farm.Sign.Z) * CFrame.Angles(0, math.rad(Farm.Sign.Yaw), 0), { "Digby's farm", "please do not step on the carrots" })
	folder.Parent = parent
end

-- Shelbyho domeček: hrázděná chaloupka s prohnutou šindelovou střechou, verandou a záhonkem salátu.
-- Celý je z obyčejných dílů, nový import modelů nepotřebuje.
local function buildCottage(parent)
	local spot = WorldMap.Cottage
	local at = CFrame.new(spot.X, surface(spot.X, spot.Z, 4) - 0.2, spot.Z) * CFrame.Angles(0, math.rad(spot.Yaw), 0)
	local model = Instance.new("Model")
	model.Name = "Cottage"
	local v, turn = Vector3.new, CFrame.Angles
	local smooth, neon, disc, ball = M.SmoothPlastic, M.Neon, Enum.PartType.Cylinder, Enum.PartType.Ball
	local side, upright = turn(0, math.pi / 2, 0), turn(0, 0, math.pi / 2) -- válec čelem dopředu a válec nastojato
	local plaster, beam, wood, stone = rgb(250, 238, 212), rgb(104, 68, 46), rgb(158, 104, 64), rgb(172, 166, 156)
	local roofs = { rgb(196, 84, 58), rgb(208, 98, 68), rgb(180, 72, 50) }
	local white = Color3.new(1, 1, 1)
	local function add(size, x, y, z, color, rotation, material, shape)
		local item = part(model, { Name = "Piece", Size = size, CFrame = at * CFrame.new(x, y, z) * (rotation or CFrame.new()), Color = color, Material = material or smooth, CanTouch = false })
		item.Shape = shape or Enum.PartType.Block
		return item
	end
	local function wedge(size, cframe, color)
		local item = Instance.new("WedgePart")
		item.Name, item.Size, item.CFrame, item.Color, item.Material, item.Anchored, item.CanTouch = "Wedge", size, at * cframe, color, smooth, true, false
		item.Parent = model
	end

	-- Dům: šířka X, hloubka Z, štít s dveřmi kouká dopředu.
	local W, D, H = 14, 13, 7.4 -- stěny
	local front, base, peak = D / 2, 1.2, 8.6 -- peak = výška štítu nad stěnou
	add(v(W + 1.6, base, D + 1.6), 0, base / 2, 0, stone)
	for index = 0, 9 do
		add(v(1.5, 0.9, 0.5), -7 + index * 1.55, 0.5, front + 0.75, stone:Lerp(index % 2 == 0 and white or beam, 0.12))
	end
	add(v(W, H, D), 0, base + H / 2, 0, plaster)
	for _, z in ipairs({ -1, 1 }) do
		for _, x in ipairs({ -1, 1 }) do
			wedge(v(0.6, peak, W / 2), CFrame.new(x * W / 4, base + H + peak / 2, z * (front - 0.3)) * turn(0, x * -math.pi / 2, 0), plaster)
		end
	end
	-- Trámy: rohy, vodorovné, šikmé vzpěry a kříž ve štítu.
	for _, x in ipairs({ -W / 2, W / 2 }) do
		for _, z in ipairs({ -front, front }) do
			add(v(0.9, H, 0.9), x, base + H / 2, z, beam)
		end
		add(v(0.5, H, 0.6), x, base + H / 2, 0, beam)
		add(v(0.4, 0.6, D), x, base + H * 0.5, 0, beam)
		add(v(0.4, 0.7, D + 0.6), x, base + H, 0, beam)
	end
	for _, z in ipairs({ -1, 1 }) do
		local face = z * (front + 0.08)
		add(v(W + 0.9, 0.8, 0.5), 0, base + H, face, beam)
		add(v(W, 0.55, 0.4), 0, base + 0.3, face, beam)
		add(v(0.55, peak - 1.6, 0.4), 0, base + H + peak / 2 - 0.9, face, beam)
		add(v(5.6, 0.5, 0.4), 0, base + H + 4.1, face, beam)
		for _, x in ipairs({ -1, 1 }) do
			add(v(0.5, 4.4, 0.4), x * 3.4, base + H + 1.9, face, beam, turn(0, 0, x * -0.72))
			if z == -1 then
				add(v(0.5, 6.6, 0.4), x * 3.4, base + H / 2, face, beam, turn(0, 0, x * 0.7))
			end
		end
	end
	-- Prohnutá střecha: řady šindelů, nahoře strmé a u okapu ploché.
	local rows = 9
	local x, y = 0.25, base + H + peak + 0.75
	for row = 1, rows do
		local slope = 1.02 - (row - 1) / (rows - 1) * 0.5 -- sklon v radiánech
		local length = 1.42
		local nx, ny = x + math.cos(slope) * length, y - math.sin(slope) * length
		for _, way in ipairs({ -1, 1 }) do
			local tilt = turn(0, 0, way * -slope)
			for column = 0, 7 do
				local shift = row % 2 * 0.5 - 0.25
				add(v(length + 0.45, 0.34, 2.02), way * (x + nx) / 2, (y + ny) / 2 + 0.1, -7.1 + column * 2.03 + shift, roofs[(row * 5 + column * 3 + (way > 0 and 1 or 0)) % 3 + 1], tilt * turn(0, 0, way * 0.07))
			end
			-- Podbití a lem na štítu.
			for _, z in ipairs({ -1, 1 }) do
				add(v(length + 0.3, 0.75, 0.4), way * (x + nx) / 2, (y + ny) / 2 - 0.35, z * 8.3, beam, tilt)
			end
		end
		x, y = nx, ny
	end
	for index = 0, 8 do
		add(v(2, 0.95, 0.95), 0, base + H + peak + 0.95 + math.sin(index / 8 * math.pi) * -0.35, -7.6 + index * 1.9, roofs[index % 3 + 1]:Lerp(beam, 0.12), side, smooth, disc)
	end
	for _, moss in ipairs({ { -4.6, 12.4, 3, 2.4 }, { 5.4, 11.3, -3.4, 3 }, { 3.2, 14.4, 5, 1.8 } }) do
		add(v(moss[4], 0.8, moss[4]), moss[1], moss[2], moss[3], rgb(112, 158, 72), turn(0, 0, moss[1] > 0 and -0.75 or 0.75), smooth, ball)
	end

	-- Dveře s kulatým vrškem v kamenném oblouku, klika a klíčová dírka se šnečkem.
	local gate = front + 0.35
	add(v(3.7, 4.4, 0.5), 0, base + 2.2, gate, wood)
	add(v(0.5, 3.7, 3.7), 0, base + 4.4, gate, wood, side, smooth, disc)
	for _, px in ipairs({ -1.2, 0, 1.2 }) do
		add(v(0.1, 5, 0.1), px, base + 3, gate + 0.27, beam)
	end
	for _, py in ipairs({ 1.1, 4.1 }) do
		add(v(3.5, 0.34, 0.14), 0, base + py, gate + 0.3, rgb(72, 66, 72))
	end
	add(v(0.16, 1, 1), 1.1, base + 2.6, gate + 0.32, rgb(255, 198, 46), side, smooth, disc)
	add(v(0.2, 0.34, 0.34), 1.1, base + 2.7, gate + 0.34, rgb(28, 33, 36), side, smooth, disc)
	add(v(0.17, 0.42, 0.2), 1.1, base + 2.44, gate + 0.34, rgb(28, 33, 36))
	for index = 0, 8 do
		local angle = math.rad(index * 22.5)
		add(v(0.95, 1.12, 0.9), math.cos(angle) * 2.35, base + 4.4 + math.sin(angle) * 2.35, gate, stone:Lerp(white, index % 2 * 0.2), turn(0, 0, angle + math.pi / 2))
	end
	for _, px in ipairs({ -2.35, 2.35 }) do
		for row = 0, 3 do
			add(v(1, 1.1, 0.9), px, base + 0.55 + row * 1.1, gate, stone:Lerp(white, row % 2 * 0.2))
		end
	end
	-- Veranda: prkna, sloupky a malá stříška.
	add(v(8.4, 0.5, 4.2), 0, 0.95, front + 2.8, wood)
	add(v(6, 0.5, 1.4), 0, 0.4, front + 5.4, wood:Lerp(white, 0.1))
	for _, px in ipairs({ -3.8, 3.8 }) do
		add(v(0.5, 7, 0.5), px, 4.6, front + 4.4, beam)
		add(v(0.4, 2.2, 0.4), px * 0.86, 7.1, front + 4.4, beam, turn(0, 0, px > 0 and -0.8 or 0.8))
		add(v(0.3, 0.3, 3.6), px, 3, front + 2.7, beam)
		for post = 0, 2 do
			add(v(0.24, 1.8, 0.24), px, 2.1, front + 1.5 + post * 1.1, wood)
		end
	end
	add(v(8.8, 0.5, 0.6), 0, 8.1, front + 4.4, beam)
	for _, way in ipairs({ -1, 1 }) do
		for row = 0, 3 do
			add(v(1.55, 0.3, 5), way * (0.65 + row * 1.2), 10.6 - row * 0.62, front + 2.9, roofs[(row + (way > 0 and 1 or 0)) % 3 + 1], turn(0, 0, way * -0.48))
		end
		wedge(v(0.3, 2.1, 4), CFrame.new(way * 2, 9.4, front + 4.5) * turn(0, way * -math.pi / 2, 0), plaster)
	end
	-- Šnečí spirála ve štítu verandy, ať je jasné, kdo tu bydlí.
	for index = 0, 15 do
		local angle, reach = index * 0.62, 0.12 + index * 0.047
		add(v(0.3, 0.24, 0.2), math.cos(angle) * reach, 9.35 + math.sin(angle) * reach, front + 4.74, rgb(255, 198, 46), turn(0, 0, angle + math.pi / 2))
	end

	-- Okna: kulaté ve štítu, dvě hranatá s okenicemi a truhlíky vpředu, po jednom na bocích.
	local glass = rgb(255, 224, 138)
	add(v(0.5, 2.9, 2.9), 0, base + H + 5.6, front + 0.1, beam, side, smooth, disc)
	add(v(0.6, 2.2, 2.2), 0, base + H + 5.6, front + 0.12, glass, side, neon, disc)
	add(v(0.22, 2.3, 0.66), 0, base + H + 5.6, front + 0.14, beam)
	add(v(2.3, 0.22, 0.66), 0, base + H + 5.6, front + 0.14, beam)
	local function window(frame, shutter)
		local function piece(size, px, py, pz, color, material, shape)
			local item = part(model, { Name = "Piece", Size = size, CFrame = at * frame * CFrame.new(px, py, pz), Color = color, Material = material or smooth, CanTouch = false })
			item.Shape = shape or Enum.PartType.Block
		end
		piece(v(2.5, 3, 0.3), 0, 0, 0, beam)
		piece(v(2, 2.5, 0.36), 0, 0, 0, glass, neon)
		piece(v(0.2, 2.6, 0.44), 0, 0, 0, beam)
		piece(v(2.1, 0.2, 0.44), 0, 0.2, 0, beam)
		for _, px in ipairs({ -1.85, 1.85 }) do
			piece(v(1.1, 3, 0.26), px, 0, 0.05, shutter)
			piece(v(0.76, 0.2, 0.32), px, 0.8, 0.06, shutter:Lerp(white, 0.35))
			piece(v(0.76, 0.2, 0.32), px, -0.8, 0.06, shutter:Lerp(white, 0.35))
		end
		piece(v(3.4, 0.8, 0.9), 0, -2, 0.5, wood)
		for flower = -2, 2 do
			piece(v(0.7, 0.7, 0.7), flower * 0.66, -1.5, 0.5, rgb(98, 160, 70), nil, ball)
			piece(v(0.44, 0.44, 0.44), flower * 0.66, -1.05, 0.62, flower % 2 == 0 and rgb(236, 92, 120) or rgb(255, 214, 90), nil, ball)
		end
	end
	local teal = rgb(47, 140, 132)
	window(CFrame.new(-4.8, base + 4.3, front + 0.12), teal)
	window(CFrame.new(4.8, base + 4.3, front + 0.12), teal)
	for _, way in ipairs({ -1, 1 }) do
		window(CFrame.new(way * (W / 2 + 0.12), base + 4.5, 3.2) * turn(0, way * math.pi / 2, 0), teal)
		window(CFrame.new(way * (W / 2 + 0.12), base + 4.5, -3.2) * turn(0, way * math.pi / 2, 0), teal)
	end

	-- Kamenný komín z boku, nahoře trochu křivý.
	for row = 0, 10 do
		local lean = math.max(0, row - 6) * 0.09
		add(v(3 - row * 0.09, 1.72, 3 - row * 0.09), -W / 2 - 1.1 + lean, 0.9 + row * 1.7, -0.2, stone:Lerp(row % 2 == 0 and white or beam, 0.1), turn(0, row % 2 * 0.06, -lean * 0.12))
	end
	add(v(3, 0.7, 3), -W / 2 - 0.7, 19.7, -0.2, stone:Lerp(beam, 0.25))
	add(v(1, 1.3, 1.3), -W / 2 - 0.7, 20.5, -0.2, rgb(190, 104, 74), upright, smooth, disc)
	-- Korouhvička se zlatým šnekem.
	add(v(0.2, 2.6, 0.2), 0, base + H + peak + 2.4, 5, rgb(72, 66, 72))
	local vane = FruitModels.Create("StolenSnail", 0.8)
	for index, piece in ipairs(vane:GetChildren()) do
		if index > 1 then -- bez podstavce
			piece.CFrame = at * CFrame.new(0, base + H + peak + 4.4, 5) * turn(0, 0.7, 0) * piece.CFrame
			piece.Name = "Piece"
			piece.Parent = model
		end
	end
	vane:Destroy()

	-- Zahrádka: salát, plůtek, schránka, šlapáky a cedulka.
	add(v(5.4, 0.5, 6.4), 11.4, 0.2, 2, rgb(110, 76, 52))
	for row = 0, 3 do
		for column = 0, 2 do
			local px, pz = 9.8 + column * 1.6, -0.2 + row * 1.5
			add(v(1.2, 0.8, 1.2), px, 0.75, pz, rgb(126, 190, 84), nil, smooth, ball)
			add(v(0.75, 0.8, 0.75), px, 0.95, pz, rgb(168, 220, 116), nil, smooth, ball)
		end
	end
	for index = 0, 11 do
		local px = index < 6 and -14.4 + index * 1.7 or 5.9 + (index - 6) * 1.7
		add(v(1.05, 2.5 + index % 2 * 0.3, 0.3), px, 1.2, front + 9, plaster:Lerp(wood, 0.12), turn(0, 0, (index % 3 - 1) * 0.04))
	end
	add(v(9.6, 0.36, 0.3), -10.2, 1.5, front + 8.8, wood)
	add(v(9.6, 0.36, 0.3), 10.2, 1.5, front + 8.8, wood)
	for index = 1, 5 do
		add(v(0.3, 2.5, 2.5), index % 2 == 0 and 0.6 or -0.5, 0.16, front + 4.6 + index * 2.9, stone, upright, M.Slate, disc)
	end
	add(v(0.4, 3, 0.4), 4.2, 1.4, front + 10.2, beam)
	add(v(2, 1.2, 1.2), 4.2, 3.2, front + 10.2, rgb(61, 130, 190), side, smooth, disc)
	add(v(0.12, 0.9, 0.3), 4.9, 3.9, front + 10.4, rgb(212, 58, 52))
	add(v(0.34, 3.4, 0.34), -4.4, 1.6, front + 10, beam)
	add(v(4.2, 1.9, 0.3), -4.4, 3.6, front + 10.1, rgb(201, 154, 102), turn(0, 0.15, 0.04))
	paintText(model, at * CFrame.new(-4.4, 3.6, front + 10.1) * turn(0, 0.15 + math.pi, 0.04), v(3.9, 1.6, 0), { "Go away", "please, slowly" })
	model.Text.Size = v(3.9, 1.6, 0.36)
	-- Lucerna na verandě.
	add(v(0.12, 0.7, 0.12), 2.7, 7.5, front + 4.4, rgb(72, 66, 72))
	local lamp = add(v(0.7, 0.9, 0.7), 2.7, 6.8, front + 4.4, glass, nil, neon)
	add(v(1, 0.2, 1), 2.7, 7.3, front + 4.4, rgb(72, 66, 72))
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = rgb(255, 206, 130), 28, 1.4, lamp

	model.PrimaryPart = model:FindFirstChildWhichIsA("BasePart")
	model.Parent = parent
	buildDoor(model, "Cottage", at)
end

-- Kde hráči začínají. Vlastní startovní místo ve Workspace má přednost.
-- Velvetin kruh: sedm runových kamenů, kamenná dlažba a svítící znaky.
local function buildShrine(models, parent, at)
	local model = Instance.new("Model")
	model.Name = "Shrine"
	local stone, dark, rune = rgb(134, 128, 148), rgb(104, 98, 120), rgb(214, 150, 255)
	local function disc(radius, height, y, color)
		local item = part(model, { Name = "Floor", Size = Vector3.new(height, radius * 2, radius * 2), CFrame = at * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Material = M.Slate })
		item.Shape = Enum.PartType.Cylinder
		return item
	end
	disc(8.4, 0.5, 0.1, dark)
	disc(7.2, 0.6, 0.14, stone)
	disc(3.4, 0.7, 0.16, dark)
	for index = 1, 7 do
		-- Vpředu zůstává mezera, kudy se vchází.
		local angle = math.rad(40 + (index - 1) * 280 / 6)
		local height = 5.4 + (index % 3) * 1.3
		local base = at * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, 8.4) * CFrame.Angles(math.rad(-4 + index % 2 * 7), math.rad(index % 3 * 8 - 8), math.rad(index % 2 * 8 - 4))
		part(model, { Name = "Stone", Size = Vector3.new(2.3, height, 1.3), CFrame = base * CFrame.new(0, height / 2 - 0.5, 0), Color = index % 2 == 0 and stone or dark, Material = M.Slate })
		part(model, { Name = "Cap", Size = Vector3.new(1.5, 0.8, 1), CFrame = base * CFrame.new(0.15, height - 0.3, 0), Color = rgb(112, 146, 84), Material = M.Grass })
		-- Znak ze tří čárek, u každého kamene jiný.
		for line = 1, 3 do
			local turn = math.rad(({ 0, 55, -55, 90, 35 })[(index * line + line) % 5 + 1])
			part(model, { Name = "Rune", Size = Vector3.new(0.16, 1.1, 0.1), CFrame = base * CFrame.new(0, height * 0.42 + line * 0.55, -0.68) * CFrame.Angles(0, 0, turn), Color = rune, Material = M.Neon, CastShadow = false, CanCollide = false })
			part(model, { Name = "Rune", Size = Vector3.new(0.16, 1.1, 0.1), CFrame = base * CFrame.new(0, height * 0.42 + line * 0.55, 0.68) * CFrame.Angles(0, 0, -turn), Color = rune, Material = M.Neon, CastShadow = false, CanCollide = false })
		end
	end
	for index = 1, 10 do
		local angle = index / 10 * math.pi * 2
		part(model, { Name = "Rune", Size = Vector3.new(0.2, 0.1, 1.3), CFrame = at * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.47, 5.3) * CFrame.Angles(0, index % 2 * 0.9, 0), Color = rune, Material = M.Neon, CastShadow = false, CanCollide = false })
	end
	local glow = part(model, { Name = "Glow", Size = Vector3.new(1, 1, 1), CFrame = at * CFrame.new(0, 5, 0), Transparency = 1, CanCollide = false, CanQuery = false })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = rune, 24, 1.1, glow
	model.Parent = parent
	buildKeeper(models, parent, "Velvet", at * CFrame.new(0, 0.5, -1), "EnchantPrompt", "Enchant")
end

-- Kotlík pod stříškou, kde se vaří jídla a lektvary. Celý je z obyčejných dílů.
local function buildKitchen(models, parent, at)
	local model = Instance.new("Model")
	model.Name = "Kitchen"
	local floor = part(model, { Name = "Floor", Size = Vector3.new(0.6, 17, 17), CFrame = at * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(150, 142, 134), Material = M.Cobblestone })
	floor.Shape = Enum.PartType.Cylinder
	local base = at * CFrame.new(0, 0.4, 0)
	for _, item in ipairs(create(models, "KitchenHut", at * CFrame.new(0, 0.2, 0), { Parent = model }):GetChildren()) do
		item.CanCollide, item.CanQuery = false, false
	end
	for _, x in ipairs({ -6, 6 }) do
		for _, z in ipairs({ -5, 5 }) do
			part(model, { Name = "Solid", Size = Vector3.new(1.2, 11, 1.2), CFrame = base * CFrame.new(x, 5.5, z), Transparency = 1 })
		end
	end
	CraftProps.Build("Hearth", base, model, 1.15)
	CraftProps.Build("Pot", base * CFrame.new(0, 0.2, 0), model, 1.15)
	CraftProps.Build("Ladle", base * CFrame.new(0.9, 3.2, 0.4) * CFrame.Angles(math.rad(10), 0, math.rad(-22)), model, 1.05)
	CraftProps.Build("Bellows", base * CFrame.new(4.4, 0, 2.6) * CFrame.Angles(0, math.rad(52), 0), model)
	-- Stolek s hmoždířem a mísou.
	local bench = base * CFrame.new(-4.7, 0, -1.4) * CFrame.Angles(0, math.rad(90), 0)
	CraftProps.Build("Bench", bench, model, 0.8)
	CraftProps.Build("Mortar", bench * CFrame.new(-1.6, 2.28, 0), model, 0.8)
	CraftProps.Build("Pestle", bench * CFrame.new(-1.5, 2.9, 0) * CFrame.Angles(0, 0, math.rad(24)), model, 0.7)
	CraftProps.Build("Bowl", bench * CFrame.new(1.1, 2.28, 0.2), model, 0.75)
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") and (item.Parent.Name == "Pot" or item.Parent.Name == "Bench" or item.Parent.Name == "Hearth") then
			item.CanCollide = item.Name ~= "Liquid"
		end
	end
	local fire = part(model, { Name = "Flame", Size = Vector3.new(3, 0.6, 3), CFrame = base * CFrame.new(0, 0.9, 0), Color = rgb(255, 130, 40), Material = M.Neon, CanCollide = false, CastShadow = false })
	local flame = Instance.new("Fire")
	flame.Size, flame.Heat, flame.Parent = 6, 8, fire
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = rgb(255, 160, 80), 22, 1.4, fire
	model.Parent = parent
	prompt(model, base * CFrame.new(0, 4.4, 3.2), Vector3.new(6, 2, 2), "CookPrompt", "Cook", "Cauldron")
end

---------------------------------------------------------------- jeskyně
local function buildCave(models, parent, id)
	local cave, spot = Caves.List[id], WorldMap.Caves[id]
	local frost = cave.Zone == "Frost"
	local random = Random.new(frost and 41 or 23)
	local model = Instance.new("Model")
	model.Name = id
	local function light(item, color, range, brightness)
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Range, lamp.Brightness, lamp.Parent = color, range, brightness, item
	end

	-- Vchod na mapě.
	local at = CFrame.new(spot.X, surface(spot.X, spot.Z, 8) - 0.6, spot.Z) * CFrame.Angles(0, math.rad(spot.Yaw), 0)
	local mouth = create(models, cave.Mouth, at, { Parent = model })
	local anchor = prompt(mouth, at * CFrame.new(0, 4.5, 2.4), Vector3.new(8, 8, 2), "CavePrompt", "Enter", cave.Name)
	local item = anchor:FindFirstChildOfClass("ProximityPrompt")
	item:SetAttribute("Cave", id)
	item:SetAttribute("Outside", at * CFrame.new(0, 4.4, 13) * CFrame.Angles(0, math.pi, 0))
	for _, side in ipairs({ -1, 1 }) do
		local x = at * Vector3.new(side * 9, 0, 8.5)
		local torch = create(models, "CaveTorch", CFrame.new(x.X, surface(x.X, x.Z), x.Z), { Parent = model })
		light(torch.PrimaryPart, rgb(255, 160, 80), 22, 1.4)
	end

	-- Východ: denní světlo na konci vstupní síně.
	local origin = CFrame.new(cave.Origin)
	local out = origin * CFrame.new(0, 0, cave.Halls[1][3] - 2.5)
	local glow = part(model, { Name = "Daylight", Size = Vector3.new(11, 12, 0.6), CFrame = out * CFrame.new(0, 6, 0), Color = rgb(255, 248, 224), Material = M.Neon, CastShadow = false })
	light(glow, rgb(255, 240, 206), 46, 1.6)
	for _, side in ipairs({ -1, 1 }) do
		create(models, frost and "IceStalagmite" or "Stalagmite", out * CFrame.new(side * 7.4, -0.4, -0.6), { Parent = model, Scale = 1.5 })
	end
	prompt(model, out * CFrame.new(0, 4, -2), Vector3.new(6, 6, 2), "DoorPrompt", "Leave", "").Name = "Exit"

	-- Místa, kde nesmí stát krápník.
	local busy = { { 0, cave.Halls[1][3] - 9, 9 }, { cave.Halls[5][1], cave.Halls[5][2] - 7, 7 } }
	for _, list in ipairs({ Caves.Webs[id] or {}, Caves.Cocoons[id] or {}, Caves.Veins[id] or {} }) do
		for _, place in ipairs(list) do
			table.insert(busy, { place[1], place[2], place[3] or 5 })
		end
	end
	local function isFree(x, z, space)
		for _, place in ipairs(busy) do
			if (place[1] - x) ^ 2 + (place[2] - z) ^ 2 < (place[3] + space) ^ 2 then
				return false
			end
		end
		return true
	end
	local function inside(low, high)
		-- Náhodné místo, které má ke stěně low až high studů.
		for _ = 1, 40 do
			local hall = cave.Halls[random:NextInteger(1, #cave.Halls)]
			local angle, distance = random:NextNumber() * math.pi * 2, hall[3] * math.sqrt(random:NextNumber())
			local x, z = hall[1] + math.cos(angle) * distance, hall[2] + math.sin(angle) * distance
			local room = Caves.Room(id, cave.Origin.X + x, cave.Origin.Z + z)
			if room >= low and room <= high then
				return x, z
			end
		end
		return nil
	end
	local function stand(name, x, z, y, scale, turn)
		return create(models, name, origin * CFrame.new(x, y, z) * CFrame.Angles(0, turn or random:NextNumber() * math.pi * 2, 0), { Parent = model, Scale = scale })
	end
	for _ = 1, 46 do
		local x, z = inside(1, 5.5)
		if x and isFree(x, z, 3) then
			stand(frost and "IceStalagmite" or "Stalagmite", x, z, -0.4, 0.45 + random:NextNumber() * 0.65)
			table.insert(busy, { x, z, 3 })
		end
	end
	for _ = 1, 60 do
		local x, z = inside(4, 60)
		if x then
			local scale = 0.6 + random:NextNumber() * 0.8
			local ceiling = Caves.Ceiling(id, cave.Origin.X + x, cave.Origin.Z + z)
			if ceiling > 13 then
				stand(frost and "IceStalactite" or "Stalactite", x, z, ceiling - 9 * scale + 1.6, scale)
			end
		end
	end
	-- Světlo dávají svítící houby, v zimní jeskyni ledové krystaly.
	local bright = frost and rgb(120, 214, 255) or rgb(120, 240, 208)
	for index = 1, 26 do
		local x, z = inside(2.5, 9)
		if x and isFree(x, z, 3) then
			table.insert(busy, { x, z, 3 })
			local plant = stand(frost and "IceCrystals" or "GlowCaps", x, z, -0.2, frost and 0.5 + random:NextNumber() * 0.6 or 1.6 + random:NextNumber() * 1.6)
			if index % 2 == 0 then
				light(plant.PrimaryPart, bright, 26, 1.5)
			end
		end
	end
	for _, tunnel in ipairs(cave.Tunnels) do
		local from, to = cave.Halls[tunnel[1]], cave.Halls[tunnel[2]]
		local length = math.sqrt((to[1] - from[1]) ^ 2 + (to[2] - from[2]) ^ 2)
		local wayX, wayZ = (to[1] - from[1]) / length, (to[2] - from[2]) / length
		for index, along in ipairs({ from[3] - 3, length - to[3] + 3 }) do
			local side = index == 1 and tunnel[3] - 2 or 2 - tunnel[3]
			local torch = stand("CaveTorch", from[1] + wayX * along - wayZ * side, from[2] + wayZ * along + wayX * side, -0.2, 1)
			light(torch.PrimaryPart, rgb(255, 160, 80), 30, 1.8)
		end
	end
	-- V největší síni visí nad strážcem slabé světlo, ať je na něj vidět.
	local lair = cave.Halls[cave.Guardian.Hall]
	local moon = part(model, { Name = "Moon", Size = Vector3.new(1, 1, 1), CFrame = origin * CFrame.new(lair[1], 20, lair[2]), Transparency = 1, CanCollide = false, CanQuery = false })
	light(moon, frost and rgb(176, 226, 255) or rgb(190, 236, 150), 60, 1.2)

	for _, web in ipairs(Caves.Webs[id] or {}) do
		create(models, "Web", origin * CFrame.new(web[1], 0.3, web[2]) * CFrame.Angles(-math.pi / 2, 0, random:NextNumber() * 3), { Parent = model, Scale = web[3] / 6 })
	end
	if id == "WebCave" then
		-- Velké sítě na stěnách síní.
		for _, info in ipairs({ { 2, 205 }, { 2, 150 }, { 3, 20 }, { 4, 25 }, { 4, 165 }, { 4, 210 }, { 1, 170 } }) do
			local hall, angle = cave.Halls[info[1]], math.rad(info[2])
			local reach = hall[3] - 5
			local center = Vector3.new(hall[1] + math.cos(angle) * reach, 9, hall[2] + math.sin(angle) * reach)
			create(models, "Web", origin * CFrame.lookAt(center, Vector3.new(hall[1], 7, hall[2])), { Parent = model, Scale = 1.7 })
		end
	end
	for index, place in ipairs(Caves.Cocoons[id] or {}) do
		local cocoon = stand("Cocoon", place[1], place[2], -0.2, 1.1)
		local hold = prompt(cocoon, origin * CFrame.new(place[1], 2.6, place[2]), Vector3.new(3, 3, 3), "CocoonPrompt", "Cut open", "Cocoon"):FindFirstChildOfClass("ProximityPrompt")
		hold.HoldDuration, hold.MaxActivationDistance = 1.5, 9
		hold:SetAttribute("Cave", id)
		hold:SetAttribute("Index", index)
	end
	for _, place in ipairs(Caves.Veins[id] or {}) do
		local vein = stand("GemVein", place[1], place[2], -0.2, 1.3)
		local hold = prompt(vein, origin * CFrame.new(place[1], 2.4, place[2]), Vector3.new(4, 3, 4), "VeinPrompt", "Mine", "Gem vein"):FindFirstChildOfClass("ProximityPrompt")
		hold.HoldDuration, hold.MaxActivationDistance = 2, 10
		light(vein.PrimaryPart, rgb(170, 130, 255), 16, 1.2)
	end
	-- Truhla. Model a otevírání kreslí klient (Ui/Chests).
	local chest = part(model, { Name = "Chest", Size = Vector3.new(4.6, 3.6, 3.2), CFrame = Caves.Chest(id) * CFrame.new(0, 1.7, 0), Transparency = 1 })
	CollectionService:AddTag(chest, "Chest")
	local hold = prompt(chest, chest.CFrame, Vector3.new(4, 3, 3), "CaveChestPrompt", "Open", "Guarded chest"):FindFirstChildOfClass("ProximityPrompt")
	hold.HoldDuration, hold.MaxActivationDistance = 1.2, 10
	hold:SetAttribute("Cave", id)
	model.Parent = parent
end

-- Rovná místa na cestách kraje, daleko od sebe i od staveb. Yaw = napříč cestou.
function WorldBuilder.RoadGates(id, count)
	local result, zone = {}, WorldMap.Zone(id)
	for _, points in ipairs(WorldMap.Roads) do
		for index = 2, #points - 1 do
			local a, b, c = points[index - 1], points[index], points[index + 1]
			if #result < count and WorldMap.ZoneAt(b.X, b.Z).Id == id and WorldMap.IsInside(b.X, b.Z, zone, 170) and WorldMap.RiverDistance(b.X, b.Z) > 40 then
				local turn = math.abs((math.atan2(b.X - a.X, b.Z - a.Z) - math.atan2(c.X - b.X, c.Z - b.Z) + math.pi) % (math.pi * 2) - math.pi)
				local free = turn < 0.2 and not Wonders.At(id, b.X, b.Z, 20)
				for _, list in ipairs({ result, WorldMap.Stands, WorldMap.Portals, { WorldMap.Givers[id] } }) do
					for _, other in ipairs(list) do
						free = free and (other.X - b.X) ^ 2 + (other.Z - b.Z) ^ 2 > (list == result and 260 or 60) ^ 2
					end
				end
				if free then
					table.insert(result, { X = b.X, Z = b.Z, Yaw = math.atan2(c.X - a.X, c.Z - a.Z) })
				end
			end
		end
	end
	return result
end

local function buildSpawn(parent, region)
	local old = workspace:FindFirstChild("SpawnLocation")
	if old and (not region or region == Places.Start) then
		return
	elseif old then
		old.Parent = ServerStorage:FindFirstChild("OldMap") or ServerStorage -- ležel ve vesnici, ta tu není
	end
	local x, z = WorldMap.Spawn.X, WorldMap.Spawn.Z
	if region and region ~= Places.Start then
		local out = Places.Entry(region).Out
		x, z = out.X, out.Z
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "VillageSpawn"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(x, surface(x, z) + 0.2, z)
	spawn.Transparency = 1
	spawn.Anchored, spawn.CanCollide, spawn.CanQuery = true, false, false
	spawn.Neutral, spawn.Duration = true, 5
	spawn.Parent = parent
end

-- Kašna: vodu a mince řeší Ui/FountainFx a FountainService, potřebují znát střed a měřítko.
local function buildFountain(models, parent, at, scale)
	local model = create(models, "Fountain", at, { Parent = parent, Scale = scale })
	model:SetAttribute("Origin", at)
	model:SetAttribute("Scale", scale)
	CollectionService:AddTag(model, "Fountain")
	for _, item in ipairs(model:GetChildren()) do
		if item:GetAttribute("Joint") then
			item.CanCollide, item.CastShadow = false, false
		end
	end
	local anchor = prompt(model, at * CFrame.new(0, 4.6 * scale, 0), Vector3.new(1, 1, 1), "FountainPrompt", "Toss a coin", "")
	anchor:FindFirstChildOfClass("ProximityPrompt").MaxActivationDistance = 16
	return model
end

-- Kde obchodník odkládá hotové věci. Nic se nestaví, WaresService používá to, co u domu už je.
local function markWares(parent, id, house, home)
	local model = Instance.new("Model")
	model.Name = "Wares"
	model:SetAttribute("Shop", id)
	model:SetAttribute("House", house)
	model:SetAttribute("Home", home)
	CollectionService:AddTag(model, "Wares")
	model.Parent = parent
end

-- Lampy: kolem náměstí a podél cest a uliček, vždycky na kraji a nikdy u zdi domu. Rameno míří nad cestu.
function WorldBuilder.PlanLamps()
	local result = {}
	local function add(x, z, turn)
		for _, list in ipairs({ WorldMap.Buildings, WorldMap.Houses }) do
			for _, house in ipairs(list) do
				if (house.X - x) ^ 2 + (house.Z - z) ^ 2 < (house.Radius - 1) ^ 2 then
					return
				end
			end
		end
		for _, other in ipairs(result) do
			if (other.X - x) ^ 2 + (other.Z - z) ^ 2 < 24 ^ 2 then
				return
			end
		end
		for _, spot in ipairs({ WorldMap.Stands[1], WorldMap.Nettie, WorldMap.Keepers.Bram, WorldMap.Keepers.Mabel, WorldMap.Spawn }) do
			if (spot.X - x) ^ 2 + (spot.Z - z) ^ 2 < 9 ^ 2 then
				return
			end
		end
		if math.min(WorldMap.Path(x, z), WorldMap.Street(x, z)) > 4.6 and WorldMap.Height(x, z) > WorldMap.WaterLevel + 2.5 then
			table.insert(result, { X = x, Z = z, Turn = turn })
		end
	end
	for index = 0, 5 do
		local angle = math.rad(index * 60 + 12)
		add(math.cos(angle) * 31, math.sin(angle) * 31, -angle + math.pi)
	end
	local function line(ax, az, bx, bz, side)
		local dx, dz = bx - ax, bz - az
		local size = math.max(1, math.sqrt(dx * dx + dz * dz))
		dx, dz = dx / size, dz / size
		for along = 10, size - 4, 34 do
			side = -side
			add(ax + dx * along - dz * side * 6.5, az + dz * along + dx * side * 6.5, math.atan2(dx * side, dz * side))
		end
		return side
	end
	local side = 1
	for _, street in ipairs(WorldMap.Streets) do
		for index = 1, #street - 1 do
			side = line(street[index][1], street[index][2], street[index + 1][1], street[index + 1][2], side)
		end
	end
	for _, path in ipairs(WorldMap.Paths) do
		for along = 40, 150, 10 do
			local ax, az = WorldMap.PathPoint(path, along)
			local bx, bz = WorldMap.PathPoint(path, along + 10)
			if WorldMap.InTown(bx, bz) then
				side = line(ax, az, bx, bz, side)
			end
		end
	end
	return result
end

local function buildVillage(models, parent, random)
	for _, spot in ipairs(WorldBuilder.PlanLamps()) do
		create(models, "VillageLamp", CFrame.new(spot.X, surface(spot.X, spot.Z), spot.Z) * CFrame.Angles(0, spot.Turn, 0), { Parent = parent })
	end
	for _, house in ipairs(WorldBuilder.PlanHouses()) do
		local at = CFrame.new(house.X, surface(house.X, house.Z, 5) - 0.3, house.Z) * CFrame.Angles(0, math.rad(house.Yaw), 0)
		local model = buildHouse(models, parent, house.Model, at)
		buildDoor(model, house.Model, at)
		if house.Model == "Tavern" then
			-- Tabulka na dveřích: která je právě vidět, řídí podle hodin Ui/TavernFx.
			local door = HouseData.Tavern.Door
			for name, text in pairs({ HoursOpen = "Open", HoursClosed = "Closed" }) do
				local sign = create(models, name, at * CFrame.new(door.X, 5.6, door.Z + 0.5), { Parent = model })
				paintText(sign, at * CFrame.new(door.X, 5.6, door.Z + 0.5), Vector3.new(2.2, 0.85, 0), { text })
				sign.Text.Size = Vector3.new(2.2, 0.85, 0.34)
				for _, item in ipairs(sign:GetChildren()) do
					item.CanCollide = false
				end
				CollectionService:AddTag(sign, "TavernHours")
			end
		end
	end
	local houses = {}
	for _, building in ipairs(WorldMap.Buildings) do
		local at = CFrame.new(building.X, surface(building.X, building.Z, 5) - 0.2, building.Z) * CFrame.Angles(0, math.rad(building.Yaw), 0)
		houses[building.Model] = at
		if building.Model == "Market" then
			buildMarket(models, parent, at)
			continue
		elseif building.Model == "Shrine" then
			buildShrine(models, parent, at)
			continue
		elseif building.Model == "Kitchen" then
			buildKitchen(models, parent, at)
			continue
		end
		if building.Model == "Fountain" then
			buildFountain(models, parent, at, 1)
			continue
		end
		local model = buildHouse(models, parent, building.Model, at)
		buildDoor(model, building.Model, at)
		if building.Model == "Fishery" then
			-- Po molu se chodí po neviditelných rovných dílech, ať na prknech nikdo nezakopne.
			for _, solid in ipairs(PIER) do
				part(model, { Name = "Solid", Size = solid[1], CFrame = at * CFrame.new(solid[2]) * CFrame.Angles(0, 0, math.rad(solid[3] or 0)), Transparency = 1 })
			end
			local home = at * CFrame.new(WorldMap.Finn.Local) * CFrame.Angles(0, math.rad(90), 0)
			buildKeeper(models, parent, "Finn", home, "FishPrompt")
			markWares(parent, "Finn", at, home)
		end
	end
	buildFarm(models, parent)
	-- Brašnářka Nettie před svou dílnou.
	local spot = WorldMap.Nettie
	local sewing = CFrame.new(spot.X, surface(spot.X, spot.Z, 0.8), spot.Z) * CFrame.Angles(0, math.rad(spot.Yaw), 0)
	buildKeeper(models, parent, "Nettie", sewing, "GearPrompt")
	markWares(parent, "Nettie", houses.Tannery, sewing)
	-- Kovář Bram u kovadliny pod přístřeškem a Mabel před svým krámkem.
	for id, place in pairs(WorldMap.Keepers) do
		local y = surface(place.X, place.Z, 0.8) + (id == "Bram" and 0.1 or 0)
		local home = CFrame.new(place.X, y, place.Z) * CFrame.Angles(0, math.rad(place.Yaw), 0)
		markWares(parent, id, houses[id == "Bram" and "Smithy" or "Store"], home)
		buildKeeper(models, parent, id, home, id == "Bram" and "ForgePrompt" or "ShopPrompt", id == "Bram" and "Craft" or nil)
	end
end

---------------------------------------------------------------- atmosféra
local function setMood()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.36
	atmosphere.Offset = 0.15
	atmosphere.Color = rgb(176, 216, 208)
	atmosphere.Decay = rgb(104, 156, 150)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1.7
	atmosphere.Parent = Lighting
	Lighting.Ambient = rgb(96, 112, 108)
	Lighting.OutdoorAmbient = rgb(122, 140, 134)
	Lighting.ClockTime = 14.2
end

-- Starou rovnou mapu nemažeme, jen ji uklidíme do ServerStorage.
local function archiveOldMap()
	local archive = ServerStorage:FindFirstChild("OldMap")
	if not archive then
		archive = Instance.new("Folder")
		archive.Name = "OldMap"
		archive.Parent = ServerStorage
	end
	for _, name in ipairs({ "Baseplate", "MushroomSpawns" }) do
		local item = workspace:FindFirstChild(name)
		if item then
			item.Parent = archive
		end
	end
end

---------------------------------------------------------------- vesnička v korunách
local PLANK, PLANK2, ROPE = rgb(150, 112, 76), rgb(132, 96, 64), rgb(206, 178, 128)
local ROOFS = { rgb(96, 138, 66), rgb(186, 142, 74), rgb(120, 156, 78), rgb(168, 118, 66), rgb(84, 126, 72), rgb(200, 158, 88) }

-- Provaz mezi dvěma body.
local function rope(parent, a, b, thick)
	local offset = b - a
	return part(parent, { Name = "Rope", Shape = Enum.PartType.Cylinder, Size = Vector3.new(offset.Magnitude + 0.1, thick or 0.28, thick or 0.28), CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), Color = ROPE, Material = M.Fabric, CanCollide = false, CanQuery = false, CastShadow = false })
end

-- Bod na okraji plošiny ve směru jiného stromu.
local function edgeOf(tree, angle, reach)
	return Vector3.new(tree.X + math.cos(angle) * reach, tree.Height, tree.Z + math.sin(angle) * reach)
end

local function buildDeck(parent, tree, open)
	local middle = CFrame.new(tree.X, tree.Height, tree.Z)
	local count = math.floor(tree.Deck * 1.3)
	local inner, outer = 3.6, tree.Deck
	for index = 1, count do
		-- Prkna se překrývají, každé druhé je o chlup níž, aby neblikala.
		part(parent, { Name = "Plank", Size = Vector3.new(outer - inner, 0.8, outer * 2 * math.pi / count + 0.5), CFrame = middle * CFrame.Angles(0, -index / count * math.pi * 2, 0) * CFrame.new((inner + outer) / 2, -0.4 - index % 2 * 0.06, 0), Color = index % 2 == 0 and PLANK or PLANK2, Material = M.WoodPlanks })
	end
	for index = 1, 6 do
		local angle = index / 6 * math.pi * 2
		local low, high = edgeOf(tree, angle, 4) - Vector3.new(0, outer * 0.75, 0), edgeOf(tree, angle, outer * 0.78) - Vector3.new(0, 0.9, 0)
		part(parent, { Name = "Strut", Size = Vector3.new(0.9, 0.9, (high - low).Magnitude), CFrame = CFrame.lookAt((low + high) / 2, high), Color = PLANK2 })
	end
	-- Zábradlí všude, kde nevede most, liána ani domek.
	local posts = math.floor(tree.Deck * 1.1)
	local last = nil
	for index = 0, posts do
		local angle = index / posts * math.pi * 2
		local free = true
		for _, gap in ipairs(open) do
			local turn = math.abs((angle - gap[1] + math.pi) % (math.pi * 2) - math.pi)
			free = free and turn * outer > gap[2]
		end
		local at = edgeOf(tree, angle, outer - 0.5)
		if free then
			if index < posts then
				part(parent, { Name = "Post", Size = Vector3.new(0.5, 3.6, 0.5), CFrame = CFrame.new(at + Vector3.new(0, 1.8, 0)) * CFrame.Angles(0, -angle, 0), Color = PLANK2 })
			end
			if last then
				rope(parent, last + Vector3.new(0, 3.2, 0), at + Vector3.new(0, 3.2, 0))
				rope(parent, last + Vector3.new(0, 1.8, 0), at + Vector3.new(0, 1.8, 0), 0.2)
			end
		end
		last = free and at or nil
	end
end

-- Lanový most prohnutý pod vlastní vahou.
local function buildRopeBridge(parent, from, to)
	local offset = to - from
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local length = flat.Magnitude
	local side = Vector3.new(-flat.Z, 0, flat.X).Unit * 2.4
	local function at(t)
		return from + offset * t - Vector3.new(0, 4 * t * (1 - t) * length * 0.055, 0)
	end
	local count = math.ceil(length / 1.5)
	for index = 0, count do
		local t = index / count
		local a, b = at(math.max(0, t - 0.01)), at(math.min(1, t + 0.01))
		part(parent, { Name = "Plank", Size = Vector3.new(5.2, 0.4, 1.35), CFrame = CFrame.lookAt(at(t) - Vector3.new(0, 0.2, 0), at(t) - Vector3.new(0, 0.2, 0) + (b - a)), Color = index % 3 == 0 and PLANK2 or PLANK, Material = M.WoodPlanks })
	end
	local steps = math.max(4, math.floor(length / 5))
	for _, way in ipairs({ -1, 1 }) do
		for index = 1, steps do
			local a, b = at((index - 1) / steps) + side * way, at(index / steps) + side * way
			rope(parent, a + Vector3.new(0, 3.1, 0), b + Vector3.new(0, 3.1, 0))
			rope(parent, b, b + Vector3.new(0, 3.1, 0), 0.18)
		end
	end
end

-- Liána, po které se leze: vidět je zelený provaz s listím, šplhá se po neviditelném žebříku uvnitř.
local function buildVine(parent, tree)
	local x, z, angle = Canopy.VineSpot(tree)
	local low = surface(x, z)
	local top = tree.Height + 3
	local tall = math.floor((top - low) / 2) * 2
	local truss = Instance.new("TrussPart")
	truss.Name, truss.Size, truss.Anchored, truss.Transparency = "Vine", Vector3.new(2, tall, 2), true, 1
	truss.CFrame = CFrame.new(x, top - tall / 2, z) * CFrame.Angles(0, -angle, 0)
	truss.Parent = parent
	local green, light = rgb(74, 124, 58), rgb(116, 176, 78)
	for strand = 1, 3 do
		local last = nil
		for step = 0, math.ceil(tall / 4) do
			local y = math.min(top + 1, low + step * 4)
			local turn = step * 0.9 + strand * 2.1
			local at = Vector3.new(x + math.cos(turn) * 0.7, y, z + math.sin(turn) * 0.7)
			if last then
				rope(parent, last, at, 0.5).Color = strand == 1 and light or green
				if (step + strand) % 2 == 0 then
					part(parent, { Name = "Leaf", Size = Vector3.new(1.5, 0.2, 0.9), CFrame = CFrame.new(at) * CFrame.Angles(0.4, turn, 0.5), Color = light, Material = M.SmoothPlastic, CanCollide = false, CanQuery = false, CastShadow = false })
				end
			end
			last = at
		end
	end
	-- Nahoře je liána přivázaná k trámu.
	local beam = edgeOf(tree, angle, tree.Deck - 1)
	part(parent, { Name = "Post", Size = Vector3.new(0.7, 7, 0.7), CFrame = CFrame.new(beam + Vector3.new(0, 3.5, 0) + Vector3.new(-math.sin(angle), 0, math.cos(angle)) * 2.6), Color = PLANK2 })
	return x, low, z, angle
end

-- Domek s doškovou střechou na nástavbě plošiny. Dveře míří ke kmeni.
local function buildTreeHut(models, parent, tree)
	local at = CFrame.new(tree.X, tree.Height, tree.Z) * CFrame.Angles(0, -tree.Yaw, 0) * CFrame.new(tree.Deck + 4.6, 0, 0)
	local function put(properties, x, y, z, turn)
		properties.CFrame = at * CFrame.new(x, y, z) * (turn or CFrame.new())
		return part(parent, properties)
	end
	for index = -3, 3 do
		put({ Name = "Floor", Size = Vector3.new(13, 0.8, 1.9), Color = index % 2 == 0 and PLANK or PLANK2, Material = M.WoodPlanks }, 0, -0.42, index * 1.9)
	end
	for _, side in ipairs({ -1, 1 }) do
		local low, high = (at * CFrame.new(-tree.Deck - 1, -16, side * 1.6)).Position, (at * CFrame.new(3, -0.9, side * 4.6)).Position
		part(parent, { Name = "Strut", Size = Vector3.new(1.1, 1.1, (high - low).Magnitude), CFrame = CFrame.lookAt((low + high) / 2, high), Color = PLANK2 })
		put({ Name = "Wall", Size = Vector3.new(10, 7, 0.6), Color = PLANK, Material = M.WoodPlanks }, 0.6, 3.5, side * 5.2)
		put({ Name = "Corner", Size = Vector3.new(0.9, 7.4, 0.9), Color = PLANK2 }, 5.6, 3.7, side * 5.2)
		put({ Name = "Corner", Size = Vector3.new(0.9, 7.4, 0.9), Color = PLANK2 }, -4.4, 3.7, side * 5.2)
		put({ Name = "Wall", Size = Vector3.new(0.6, 7, 3.2), Color = PLANK, Material = M.WoodPlanks }, -4.4, 3.5, side * 3.6)
		put({ Name = "Window", Size = Vector3.new(2.4, 2.2, 0.75), Color = rgb(255, 220, 140), Material = M.Neon, CastShadow = false }, 0.6, 4, side * 5.2)
	end
	put({ Name = "Wall", Size = Vector3.new(0.6, 7, 10.4), Color = PLANK, Material = M.WoodPlanks }, 5.6, 3.5, 0)
	put({ Name = "Wall", Size = Vector3.new(0.6, 1.2, 4.2), Color = PLANK2 }, -4.4, 6.5, 0)
	-- Došky ve čtyřech vrstvách, každá o kus menší.
	local roof = ROOFS[(tree.Hut - 1) % #ROOFS + 1]
	for layer = 0, 4 do
		local size = 15 - layer * 3
		put({ Name = "Roof", Size = Vector3.new(size, 1.5, size), Color = roof:Lerp(rgb(255, 244, 200), layer * 0.06), Material = M.Grass }, 0.6, 7.6 + layer * 1.25, 0, CFrame.Angles(0, layer % 2 * 0.09, 0))
	end
	-- Uvnitř postel, stolek a lampa.
	put({ Name = "Bed", Size = Vector3.new(6, 1.1, 3), Color = PLANK2 }, 1.8, 0.55, 3.2)
	put({ Name = "Blanket", Size = Vector3.new(4, 0.5, 3.1), Color = roof:Lerp(rgb(214, 74, 60), 0.6), Material = M.Fabric }, 0.9, 1.3, 3.2)
	put({ Name = "Pillow", Size = Vector3.new(1.4, 0.6, 2.4), Color = rgb(250, 244, 230), Material = M.Fabric }, 3.9, 1.35, 3.2)
	put({ Name = "Table", Size = Vector3.new(2.6, 0.4, 2.6), Color = PLANK }, 3.6, 2.2, -3.2)
	put({ Name = "Leg", Size = Vector3.new(0.6, 2, 0.6), Color = PLANK2 }, 3.6, 1, -3.2)
	local lamp = put({ Name = "Lamp", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Color = rgb(255, 206, 110), Material = M.Neon, CastShadow = false }, 3.6, 2.9, -3.2)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = lamp.Color, 18, 1.2, lamp
	return at
end

-- Lucerna pověšená na sloupku.
local function hangLantern(parent, position)
	part(parent, { Name = "Post", Size = Vector3.new(0.5, 6, 0.5), CFrame = CFrame.new(position + Vector3.new(0, 3, 0)), Color = PLANK2 })
	local glass = part(parent, { Name = "Lantern", Size = Vector3.new(0.9, 1.2, 0.9), CFrame = CFrame.new(position + Vector3.new(0, 6.4, 0)) * CFrame.Angles(0, 0.8, 0), Color = rgb(255, 200, 104), Material = M.Neon, CanCollide = false, CastShadow = false })
	part(parent, { Name = "Lid", Size = Vector3.new(1.3, 0.3, 1.3), CFrame = glass.CFrame * CFrame.new(0, 0.75, 0), Color = PLANK2, CanCollide = false })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = glass.Color, 26, 1.3, glass
end

-- Strom s plošinou a domky podle assets/source/treetop.js. gaps = { { úhel, půl šířky mezery v zábradlí } }.
local function buildNestTree(models, parent, tree, index, gaps)
	local foot = surface(tree.X, tree.Z, 5) - 1.6
	local function loose(model)
		for _, item in ipairs(model:GetChildren()) do
			if item:IsA("BasePart") then
				item.CanCollide, item.CanQuery = false, false
			end
		end
		return model
	end
	loose(create(models, "CanopyTree", CFrame.new(tree.X, foot, tree.Z) * CFrame.Angles(0, index * 1.7, 0), { Parent = parent, Scale = tree.Scale }))
	local trunk = Canopy.Trunk * tree.Scale
	local function disc(name, radius, low, high)
		return part(parent, { Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(high - low, radius * 2, radius * 2), CFrame = CFrame.new(tree.X, (low + high) / 2, tree.Z) * CFrame.Angles(0, 0, math.pi / 2), Transparency = 1, CastShadow = false })
	end
	disc("Trunk", trunk * 1.35, foot, foot + 9)
	disc("Trunk", trunk * 1.02, foot, foot + 58 * tree.Scale)
	loose(create(models, "CanopyDeck", CFrame.new(tree.X, tree.Height, tree.Z) * CFrame.Angles(0, index * 0.7, 0), { Parent = parent, Scale = tree.Scale }))
	disc("Floor", tree.Deck, tree.Height - 0.8, tree.Height)
	for _, hut in ipairs(tree.Huts) do
		local size = tree.Deck > 16 and 1 or 0.86
		local out = trunk - 0.2 + (hut[2] == "TreeHutA" and 4 or 3.5) * size
		local at = CFrame.new(tree.X + math.cos(hut[1]) * out, tree.Height - 0.05, tree.Z + math.sin(hut[1]) * out) * CFrame.Angles(0, math.pi / 2 - hut[1], 0)
		buildDoor(buildHouse(models, parent, hut[2], at, size), hut[2], at, size, 1.2)
	end
	-- Zábradlí: sloupky a dva provazy, mezery u mostů, schodů a lián.
	local posts = math.floor(tree.Deck * 1.6)
	local last = nil
	for step = 0, posts do
		local angle = step / posts * math.pi * 2
		local free = true
		for _, gap in ipairs(gaps) do
			free = free and math.abs((angle - gap[1] + math.pi) % (math.pi * 2) - math.pi) * tree.Deck > gap[2]
		end
		local at = edgeOf(tree, angle, tree.Deck - 0.4)
		if free then
			if step < posts then
				part(parent, { Name = "Post", Size = Vector3.new(0.34, 3.2, 0.34), CFrame = CFrame.new(at + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, -angle, 0), Color = PLANK2 })
			end
			if last then
				rope(parent, last + Vector3.new(0, 2.9, 0), at + Vector3.new(0, 2.9, 0), 0.22)
				rope(parent, last + Vector3.new(0, 1.5, 0), at + Vector3.new(0, 1.5, 0), 0.18)
				local middle = (last + at) / 2 + Vector3.new(0, 1.6, 0)
				part(parent, { Name = "Solid", Size = Vector3.new(0.3, 3.4, (at - last).Magnitude + 0.2), CFrame = CFrame.lookAt(middle, at + Vector3.new(0, 1.6, 0)), Transparency = 1, CastShadow = false })
			end
		end
		last = free and at or nil
	end
end

-- Provaz s lucernami mezi dvěma místy, uprostřed prověšený.
local function buildGarland(parent, a, b, count, sag)
	local function at(t)
		return a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * sag, 0)
	end
	for index = 1, 10 do
		rope(parent, at((index - 1) / 10), at(index / 10), 0.14)
	end
	for index = 1, count do
		local spot = at((index - 0.5) / count) - Vector3.new(0, 1, 0)
		local glass = part(parent, { Name = "Lantern", Size = Vector3.new(0.7, 1, 0.7), CFrame = CFrame.new(spot) * CFrame.Angles(0, index, 0), Color = rgb(255, 200, 104), Material = M.Neon, CanCollide = false, CanQuery = false, CastShadow = false })
		part(parent, { Name = "Lid", Size = Vector3.new(1, 0.24, 1), CFrame = glass.CFrame * CFrame.new(0, 0.6, 0), Color = PLANK2, CanCollide = false, CanQuery = false, CastShadow = false })
		if index % 2 == 1 then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Parent = glass.Color, 22, 1, glass
		end
	end
end

local function buildCanopy(models, parent)
	local folder = Instance.new("Folder")
	folder.Name = "Canopy"
	folder.Parent = parent
	local open = {}
	for index in ipairs(Canopy.Trees) do
		open[index] = {}
	end
	for _, pair in ipairs(Canopy.Bridges) do
		local from, to = Canopy.Trees[pair[1]], Canopy.Trees[pair[2]]
		local angle = math.atan2(to.Z - from.Z, to.X - from.X)
		table.insert(open[pair[1]], { angle, 3.2 })
		table.insert(open[pair[2]], { angle + math.pi, 3.2 })
		buildRopeBridge(folder, edgeOf(from, angle, from.Deck - 0.5), edgeOf(to, angle + math.pi, to.Deck - 0.5))
	end
	local function sign(x, y, z, angle, lines)
		buildBoard(models, folder, CFrame.new(x + math.cos(angle) * 6, y, z + math.sin(angle) * 6) * CFrame.Angles(0, -angle + math.pi / 2, 0), lines)
	end

	-- Schodiště kolem prostřední plošiny, zvenku, aby pod ním zbylo místo na hlavu.
	local stairs = Canopy.Stairs
	table.insert(open[stairs.Tree], { stairs.From + 0.1, 3.4 })
	local lastRail, index = nil, 0
	while index < 110 do
		local at, angle = Canopy.Step(index)
		local ground = surface(at.X, at.Z)
		if at.Y < ground + 0.3 then
			sign(at.X, ground, at.Z, angle + 0.25, { "Canopy village", "mind the last step" })
			break
		end
		local turn = CFrame.Angles(0, -angle, 0)
		part(folder, { Name = "Step", Size = Vector3.new(stairs.Wide, 0.4, 1.35), CFrame = CFrame.new(at - Vector3.new(0, 0.2, 0)) * turn, Color = index % 2 == 0 and PLANK or PLANK2, Material = M.WoodPlanks })
		local outer = at + turn * Vector3.new(stairs.Wide / 2 - 0.2, 0, 0)
		if index % 3 == 0 then
			part(folder, { Name = "Post", Size = Vector3.new(0.3, 3.2, 0.3), CFrame = CFrame.new(outer + Vector3.new(0, 1.5, 0)) * turn, Color = PLANK2 })
			if lastRail then
				rope(folder, lastRail + Vector3.new(0, 2.9, 0), outer + Vector3.new(0, 2.9, 0), 0.22)
			end
			lastRail = outer
		end
		if index % 9 == 4 then
			-- Kůly až na zem.
			for _, side in ipairs({ -1, 1 }) do
				local top = at + turn * Vector3.new(side * (stairs.Wide / 2 - 0.5), -0.4, 0)
				local low = surface(top.X, top.Z) - 2
				part(folder, { Name = "Pole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(top.Y - low, 0.8, 0.8), CFrame = CFrame.new(top.X, (top.Y + low) / 2, top.Z) * CFrame.Angles(0, 0, math.pi / 2), Color = PLANK2, Material = M.Wood })
			end
		end
		index += 1
	end

	-- Kladkový výtah: dole i nahoře se nastupuje přes nabídku.
	local lift = Canopy.Lift
	local tree = Canopy.Trees[lift.Tree]
	table.insert(open[lift.Tree], { lift.Angle, 2.6 })
	local beam, hang = edgeOf(tree, lift.Angle, tree.Deck - 1.6), edgeOf(tree, lift.Angle, tree.Deck + 3.2)
	local ground = surface(hang.X, hang.Z, 2)
	local side = Vector3.new(-math.sin(lift.Angle), 0, math.cos(lift.Angle)) * 2.9
	part(folder, { Name = "Post", Size = Vector3.new(0.8, 9, 0.8), CFrame = CFrame.new(beam + side + Vector3.new(0, 4.5, 0)), Color = PLANK2 })
	local arm = hang + side * 0.2 + Vector3.new(0, 8.6, 0)
	local joint = beam + side + Vector3.new(0, 8, 0)
	part(folder, { Name = "Strut", Size = Vector3.new(0.6, 0.6, (arm - joint).Magnitude), CFrame = CFrame.lookAt((arm + joint) / 2, arm), Color = PLANK2, CanCollide = false })
	local board = Vector3.new(hang.X, ground + 0.5, hang.Z)
	rope(folder, Vector3.new(hang.X, arm.Y, hang.Z), board + Vector3.new(0, 5, 0), 0.2)
	part(folder, { Name = "Lift", Size = Vector3.new(4.4, 0.4, 4.4), CFrame = CFrame.new(board) * CFrame.Angles(0, -lift.Angle, 0), Color = PLANK, Material = M.WoodPlanks })
	for _, x in ipairs({ -2, 2 }) do
		for _, z in ipairs({ -2, 2 }) do
			rope(folder, board + CFrame.Angles(0, -lift.Angle, 0) * Vector3.new(x, 0.1, z), board + Vector3.new(0, 5, 0), 0.14)
		end
	end
	create(models, "FurnBarrel", CFrame.new(board) * CFrame.Angles(0, -lift.Angle, 0) * CFrame.new(1.2, 0.2, 1.2), { Parent = folder, Scale = 0.6 })
	local upstairs = CFrame.lookAt(edgeOf(tree, lift.Angle, tree.Deck - 2.2) + Vector3.new(0, 3.2, 0), Vector3.new(tree.X, tree.Height + 3.2, tree.Z))
	for name, info in pairs({ Up = { CFrame.new(board + Vector3.new(0, 2.4, 0)), upstairs, "Ride up" }, Down = { CFrame.new(edgeOf(tree, lift.Angle, tree.Deck - 0.6) + Vector3.new(0, 2, 0)), CFrame.new(board + Vector3.new(math.cos(lift.Angle), 0, math.sin(lift.Angle)) * 3.6 + Vector3.new(0, 3.4, 0)), "Ride down" } }) do
		local item = prompt(folder, info[1], Vector3.new(2, 2, 2), "LiftPrompt", info[3], "Rope lift"):FindFirstChildOfClass("ProximityPrompt")
		item:SetAttribute("Target", info[2])
		item.Name = "Lift" .. name
		item.MaxActivationDistance = 8
	end

	for number, info in ipairs(Canopy.Trees) do
		buildNestTree(models, folder, info, number, open[number])
	end
	-- Světýlka mezi stromy a ohniště v kamenné míse uprostřed.
	local hub = Canopy.Trees[1]
	for number = 2, #Canopy.Trees do
		local other = Canopy.Trees[number]
		local angle = math.atan2(other.Z - hub.Z, other.X - hub.X)
		buildGarland(folder, edgeOf(hub, angle + 0.3, Canopy.Trunk * hub.Scale) + Vector3.new(0, 15, 0), edgeOf(other, angle + math.pi - 0.3, Canopy.Trunk * other.Scale) + Vector3.new(0, 12, 0), 6, 4)
	end
	for _, angle in ipairs({ -0.05, -2.65 + math.pi * 2 / 3 * 2.4 }) do
		local at = edgeOf(hub, angle, 11)
		part(folder, { Name = "Bowl", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 3.4, 3.4), CFrame = CFrame.new(at + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(116, 118, 122), Material = M.Slate })
		local flame = part(folder, { Name = "Flame", Shape = Enum.PartType.Ball, Size = Vector3.new(1.9, 1.9, 1.9), CFrame = CFrame.new(at + Vector3.new(0, 1.7, 0)), Color = rgb(255, 150, 54), Material = M.Neon, CanCollide = false, CastShadow = false })
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = flame.Color, 34, 1.7, flame
	end
	-- Osamělé vyhlídky s hnízdem. Nahoru vede liána.
	for number, spot in ipairs(Canopy.Lookouts) do
		local x, y, z, angle = buildVine(folder, spot)
		sign(x, y, z, angle, { "Lookout", "climb the vine" })
		buildNestTree(models, folder, spot, number, { { angle, 3 } })
		hangLantern(folder, edgeOf(spot, spot.Yaw - 0.95, spot.Deck - 1.4))
		local nest = edgeOf(spot, spot.Yaw + math.pi, spot.Deck - 3.4)
		for ring = 1, 12 do
			local turn = ring / 12 * math.pi * 2
			part(folder, { Name = "Nest", Size = Vector3.new(1.7, 1, 0.6), CFrame = CFrame.new(nest + Vector3.new(math.cos(turn) * 1.8, 0.5, math.sin(turn) * 1.8)) * CFrame.Angles(0.2, -turn + math.pi / 2, ring % 2 * 0.4 - 0.2), Color = ring % 2 == 0 and rgb(140, 104, 68) or rgb(112, 82, 54) })
		end
		part(folder, { Name = "Egg", Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), CFrame = CFrame.new(nest + Vector3.new(0, 1, 0)), Color = rgb(150, 200, 116), Material = M.SmoothPlastic, CanCollide = false })
		local anchor = prompt(folder, CFrame.new(nest + Vector3.new(0, 1.6, 0)), Vector3.new(2, 2, 2), "NestPrompt", "Look inside", "Bird nest")
		anchor:FindFirstChildOfClass("ProximityPrompt"):SetAttribute("Nest", spot.Id)
	end
end

-- Všechno, co se dá pokácet, vytěžit a utrhnout (GatherService). Girth = jak daleko od středu je kraj.
local function tagNature(model, asset, zone, cframe, scale)
	local info = WorldBuilder.Assets[asset]
	local wood, nature = Materials.Wood(asset, zone), Materials.Nature[asset]
	if not info or not (wood or nature) then
		return
	end
	model:SetAttribute("Item", wood or nature)
	model:SetAttribute("Base", cframe.Position)
	model:SetAttribute("Thick", scale)
	model:SetAttribute("Yaw", math.floor(math.atan2(-cframe.LookVector.X, -cframe.LookVector.Z) * 100 + 0.5) / 100)
	model:SetAttribute("Girth", math.floor((info.Wide or info.Radius * (info.Tree and 0.62 or 0.8)) * scale * 10 + 0.5) / 10)
	if info.Lies then
		model:SetAttribute("Along", cframe.RightVector * (info.Lies == true and 8 or info.Lies * 0.9) * scale)
	end
	model:SetAttribute("Zone", zone)
	model:SetAttribute("Endless", Materials.Endless[asset])
	model:SetAttribute("Kind", wood and (info.Tree and "Tree" or "Fallen") or Materials.List[nature].Rock and "Rock" or "Herb")
	model:SetAttribute("Fruit", Materials.TreeFruit[asset])
	CollectionService:AddTag(model, "Nature")
end

-- Zvláštní místa v krajích staví WonderBuilder, tady dostane nástroje.
local function buildWonders(models, parent, region)
	local folder = Instance.new("Folder")
	folder.Name = "Wonders"
	folder.Parent = parent
	require(ServerStorage.WonderBuilder:Clone())({
		models = models, Wonders = Wonders, create = create, part = part, surface = surface, prompt = prompt, rope = rope, paintText = paintText, board = buildBoard, door = buildDoor, house = buildHouse, fountain = buildFountain,
		nature = tagNature, edgeOf = edgeOf, deck = buildDeck, ropeBridge = buildRopeBridge, vine = buildVine, treeHut = buildTreeHut, lantern = hangLantern, RoadGates = WorldBuilder.RoadGates, PathDistance = WorldMap.Path,
		tag = function(item, name)
			CollectionService:AddTag(item, name)
		end,
		EggColor = function(kind)
			return Pets.Eggs[kind].Colors[1]
		end,
		-- Nejbližší bod cesty, k němu se stavby otáčejí čelem.
		Toward = function(spot)
			local best, bestDistance = spot, math.huge
			for _, points in ipairs(WorldMap.Roads) do
				for _, point in ipairs(points) do
					local distance = (point.X - spot.X) ^ 2 + (point.Z - spot.Z) ^ 2
					if distance < bestDistance then
						best, bestDistance = point, distance
					end
				end
			end
			return best
		end,
	}).Build(folder, region)
end

-- Neviditelné stěny kolem každého kraje, za kterými končí terén.
local function buildEdge(parent, region)
	for _, zone in ipairs(WorldMap.Zones) do
		if region and zone.Id ~= region then
			continue
		end
		local half = zone.Half - 24
		for _, side in ipairs({ { half, 0 }, { -half, 0 }, { 0, half }, { 0, -half } }) do
			local along = side[1] == 0
			part(parent, {
				Name = "Edge",
				Size = Vector3.new(along and half * 2 or 4, 1100, along and 4 or half * 2),
				CFrame = CFrame.new(zone.CX + side[1], 300, zone.CZ + side[2]),
				Transparency = 1,
				CanQuery = false,
				CastShadow = false,
			})
		end
	end
end

-- Skutečný povrch terénu pod daným místem.
local function terrainGround(terrain)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { terrain }
	params.IgnoreWater = true
	return function(x, z)
		local hit = workspace:Raycast(Vector3.new(x, 700, z), Vector3.new(0, -900, 0), params)
		if hit then
			return hit.Position, hit.Normal
		end
		return nil
	end
end

-- Stromy, kameny a rostliny. Vrací složku a kusy terénu, které se kvůli stavbám srovnaly.
function WorldBuilder.BuildScenery(models, terrain, ground, region)
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	local random = Random.new(7)
	local flattened = {}
	local pause = os.clock()
	for _, prop in ipairs(WorldBuilder.PlanProps(random, region)) do
		local cframe, foundation = WorldBuilder.Settle(prop, ground)
		if foundation then
			terrain:FillBlock(cframe * CFrame.new(0, -foundation.Y / 2, 0), foundation, M.Ground)
			for _, x in ipairs({ -30, 30 }) do
				for _, z in ipairs({ -30, 30 }) do
					flattened[chunkKey(cframe.X + x, cframe.Z + z)] = true
				end
			end
		end
		local colors = table.clone(PALETTES[prop.Biome] or PALETTES.Forest)
		colors["#d8583a"] = CAPS[random:NextInteger(1, #CAPS)]
		colors["#c9352b"] = BIG_CAPS[random:NextInteger(1, #BIG_CAPS)]
		colors["#74e6ff"] = GLOWS[random:NextInteger(1, #GLOWS)]
		colors["#e86a8a"] = PETALS[random:NextInteger(1, #PETALS)]
		colors["#78d6e8"] = CRYSTALS[random:NextInteger(1, #CRYSTALS)]
		local options = {
			Scale = prop.Scale,
			Colors = colors,
			Shade = random:NextNumber(-0.14, 0.12),
			NoLeaves = prop.Biome == "Volcano",
			Parent = scenery,
		}
		local model
		if WorldBuilder.Assets[prop.Asset].Fruit then
			model = createFruitBush(models, prop.Asset, cframe, options, random)
		else
			model = create(models, WorldBuilder.Assets[prop.Asset].Model or prop.Asset, cframe, options)
		end
		local info = WorldBuilder.Assets[prop.Asset]
		tagNature(model, prop.Asset, prop.Biome, cframe, prop.Scale)
		if prop.Asset == "GasBulbs" then
			CollectionService:AddTag(model, "GasBulbs")
		end
		if prop.Hive then
			local turn = CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
			local at = CFrame.new(cframe.Position) * turn * CFrame.new(HIVE_TREES[prop.Asset] * prop.Scale, HIVE_HEIGHT, 0)
			local hive = create(models, "BeeHive", at, { Parent = model, Scale = 1.15 })
			local spot = (at * CFrame.new(4.5, -3, 0)).Position
			hive:SetAttribute("Spot", spot)
			model:SetAttribute("Hive", spot)
			CollectionService:AddTag(hive, "BeeHive")
		end
		local harvest = not info.Fruit and Spawning.Bushes[prop.Asset]
		if harvest then
			makeHarvestable(model, harvest)
		end
		-- Studio se nechá nadechnout jen občas, každé čekání stojí čas.
		if os.clock() - pause > 0.25 then
			task.wait()
			pause = os.clock()
		end
	end
	return scenery, flattened
end

-- Vesnice, jeskyně, obchodníci a předlohy pro hru. Staví se pokaždé, je to rychlé a mění se to nejčastěji.
function WorldBuilder.BuildPlaces(models, region)
	local places = Instance.new("Folder")
	places.Name = "Places"
	local random = Random.new(11)
	buildCreatures(models)
	buildIcons(models)
	buildMushrooms(models)
	buildBackpacks(models)
	local function here(spot)
		return not region or WorldMap.ZoneAt(spot.X, spot.Z).Id == region
	end
	local home = not region or region == "Forest"
	if home then
		buildVillage(models, places, random)
	end
	local rooms = Instance.new("Folder")
	rooms.Name = "Interiors"
	rooms.Parent = places
	for _, id in ipairs((home or region == "Kingdom") and Interiors.Order or {}) do
		buildRoom(models, rooms, id)
	end
	for _, stand in ipairs(WorldMap.Stands) do
		if here(stand) then
			buildStand(models, places, stand)
		end
	end
	if home then
		buildCamp(models, places)
	end
	for id, spot in pairs(WorldMap.Givers) do
		if id ~= "Forest" and here(spot) then
			buildGiver(models, places, spot)
		end
	end
	for _, bridge in ipairs(WorldMap.Bridges) do
		if here(bridge.From) then
			buildBridge(models, places, bridge)
		end
	end
	for _, portal in ipairs(WorldMap.Portals) do
		if here(portal) then
			buildTunnel(models, places, portal)
		end
	end
	if home then
		buildCottage(places)
		buildCanopy(models, places)
	end
	for _, id in ipairs(Caves.Order) do
		if not region or Caves.List[id].Zone == region then
			buildCave(models, places, id)
		end
	end
	for _, sign in ipairs(home and WorldBuilder.PlanSigns() or {}) do
		buildSignpost(models, places, sign)
	end
	buildWonders(models, places, region)
	buildEdge(places, region)
	buildSpawn(places, region)
	return places
end

---------------------------------------------------------------- co se od minula změnilo
local function readStamp()
	local item = ServerStorage:FindFirstChild("WorldStamp")
	local ok, data = pcall(function()
		return HttpService:JSONDecode(item.Value)
	end)
	return ok and type(data) == "table" and data or nil
end

local function writeStamp(data)
	local item = ServerStorage:FindFirstChild("WorldStamp")
	if not item then
		item = Instance.new("StringValue")
		item.Name = "WorldStamp"
		item.Parent = ServerStorage
	end
	item.Value = data and HttpService:JSONEncode(data) or ""
end

local function countCells(terrain)
	local ok, count = pcall(function()
		return terrain:CountCells()
	end)
	return ok and count or 0
end

-- Porovná otisk postaveného světa s tím, jak má vypadat. now = { Cells, Props } spočítané ve světě.
-- Vrací { Terrain = "all" nebo { [klíč] = true }, Scenery = true, když se má les vysadit znovu }.
function WorldBuilder.Changes(old, stamp, now)
	if not old or type(old.Terrain) ~= "table" or old.Cells ~= now.Cells then
		return { Terrain = "all", Scenery = true } -- terén nikdo neotiskl, nebo do něj mezitím někdo sáhl
	end
	local wanted = {}
	for key, hash in pairs(stamp.Terrain) do
		if old.Terrain[key] ~= hash then
			wanted[key] = true
		end
	end
	for key in pairs(old.Terrain) do
		if stamp.Terrain[key] == nil then
			return { Terrain = "all", Scenery = true } -- mapa má jiný půdorys, starý terén by zůstal stát
		end
	end
	local flattened = old.Flattened or {}
	local scenery = old.Scenery ~= stamp.Scenery or old.Props ~= now.Props
	for _, key in ipairs(flattened) do
		scenery = scenery or wanted[key] == true -- pod stavbou se změnila země, musí se usadit znovu
	end
	-- Plácky pod starými stavbami se vrátí do původního stavu.
	for _, key in ipairs(scenery and flattened or {}) do
		wanted[key] = true
	end
	return { Terrain = wanted, Scenery = scenery, Flattened = flattened }
end

-- Otisk jen pro jeden kraj.
function WorldBuilder.StampFor(stamp, region)
	if not region then
		return stamp
	end
	local terrain = {}
	for key, hash in pairs(stamp.Terrain) do
		local cave = Caves.List[key]
		if cave and cave.Zone == region or key:match("^" .. region .. "%d") then
			terrain[key] = hash
		end
	end
	return { Terrain = terrain, Scenery = stamp.Scenery .. " " .. region }
end

-- which = kraj, který má v tomhle place stát ("Frost" i "Frost Ridge"), nebo "All" pro celý svět v jednom place.
-- Bez něj se staví to, co tu stálo naposledy. everything = true postaví znovu i to, co se nezměnilo.
function WorldBuilder.Build(which, everything)
	local started = os.clock()
	local region = Places.Here()
	if type(which) == "string" then
		region = nil
		for _, zone in ipairs(WorldMap.Zones) do
			if zone.Id == which or zone.Name == which then
				region = zone.Id
			end
		end
		if not region and which ~= "All" then
			local names = {}
			for _, zone in ipairs(WorldMap.Zones) do
				table.insert(names, zone.Id)
			end
			warn("[WorldBuilder] There is no region called " .. which .. ". Use one of: " .. table.concat(names, ", ") .. " or All.")
			return
		end
	else
		everything = everything or which == true
	end
	if not region then
		warn("[WorldBuilder] All ten regions together are too heavy for one place. Build one region per place, for example Build(\"Forest\").")
	end
	print("[WorldBuilder] Building " .. (region and WorldMap.Zone(region).Name or "all regions in one place") .. ".")
	local stamp = WorldBuilder.StampFor(Stamp, region)
	local models, problem = WorldBuilder.GetModels()
	if not models then
		warn("[WorldBuilder] " .. problem)
		return
	end
	local terrain = workspace.Terrain
	local world = workspace:FindFirstChild("World")
	local scenery = world and world:FindFirstChild("Scenery")
	local changes = WorldBuilder.Changes(not everything and readStamp() or nil, stamp, { Cells = countCells(terrain), Props = scenery and #scenery:GetChildren() or 0 })
	local recording = ChangeHistoryService:TryBeginRecording("BuildWorld", "Build world")
	workspace:SetAttribute("Region", region)
	writeStamp(nil) -- kdyby se stavba přerušila, příště se začne od začátku
	archiveOldMap()

	for material, color in pairs(COLORS) do
		terrain:SetMaterialColor(material, color)
	end
	terrain.WaterColor = rgb(70, 158, 176)
	terrain.WaterTransparency = 0.45
	terrain.WaterWaveSize = 0.1
	terrain.WaterWaveSpeed = 12
	setMood()
	if changes.Terrain == "all" then
		print("[WorldBuilder] Building the whole terrain, this takes a while...")
		terrain:Clear()
		WorldBuilder.FillTerrain(terrain, nil, region)
		WorldBuilder.FillCaves(terrain, nil, region)
	else
		local count = 0
		for _ in pairs(changes.Terrain) do
			count += 1
		end
		print(count == 0 and "[WorldBuilder] The terrain has not changed, keeping it." or "[WorldBuilder] Updating " .. count .. " pieces of terrain.")
		WorldBuilder.FillTerrain(terrain, changes.Terrain, region)
		WorldBuilder.FillCaves(terrain, changes.Terrain, region)
	end

	groundAt = terrainGround(terrain)
	local flattened = changes.Flattened or {}
	local new = nil
	if changes.Scenery then
		print("[WorldBuilder] Planting the forest...")
		new = Instance.new("Folder")
		new.Name = "World"
		local planted, places = WorldBuilder.BuildScenery(models, terrain, groundAt, region)
		planted.Parent = new
		scenery, flattened = planted, {}
		for key in pairs(places) do
			table.insert(flattened, key)
		end
	else
		print("[WorldBuilder] The forest has not changed, keeping it.")
	end
	print("[WorldBuilder] Building the village, caves and people...")
	local places = WorldBuilder.BuildPlaces(models, region)
	if new then
		if world then
			world:Destroy()
		end
		places.Parent = new
		new.Parent = workspace
	else
		-- Les se z místa vůbec nehne, vymění se jen to kolem něj.
		local old = world:FindFirstChild("Places")
		if old then
			old:Destroy()
		end
		places.Parent = world
	end
	writeStamp({ Terrain = stamp.Terrain, Scenery = stamp.Scenery, Props = #scenery:GetChildren(), Cells = countCells(terrain), Flattened = flattened })

	if recording then
		ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
	end
	print(string.format("[WorldBuilder] Done in %d s. Save the place now.", math.ceil(os.clock() - started)))
end

return WorldBuilder
