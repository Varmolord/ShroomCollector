-- Hlášky na obrazovce, plovoucí čísla, otřes bosse a duhové klobouky.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")

local MushroomData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MushroomData"))
local BossFx = require(script.Parent:WaitForChild("BossFx"))
local FishingFx = require(script.Parent:WaitForChild("FishingFx"))
local FishingGame = require(script.Parent:WaitForChild("FishingGame"))
local Payout = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Payout"))
local Chests = require(script.Parent:WaitForChild("Chests"))
local CampPanel = require(script.Parent:WaitForChild("CampPanel"))
local WonderFx = require(script.Parent:WaitForChild("WonderFx"))
local Birds = require(script.Parent:WaitForChild("Birds"))
local PetView = require(script.Parent:WaitForChild("PetView"))
local ClassFx = require(script.Parent:WaitForChild("ClassFx"))
local Danger = require(script.Parent:WaitForChild("Danger"))
local Fight = require(script.Parent:WaitForChild("Fight"))
local Gather = require(script.Parent:WaitForChild("Gather"))
local Guide = require(script.Parent:WaitForChild("Guide"))
local Creatures = require(script.Parent:WaitForChild("Creatures"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Npcs = require(script.Parent:WaitForChild("Npcs"))
local Shrooms = require(script.Parent:WaitForChild("Shrooms"))
local Smoke = require(script.Parent:WaitForChild("Smoke"))
local Challenges = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Challenges"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Voices = require(ReplicatedStorage.Modules:WaitForChild("MushroomVoices"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Trader = require(script.Parent:WaitForChild("Trader"))

local Effects = {}

Effects.Bosses = nil -- nastaví Main (Ui/BossBar)
Effects.Hud = nil -- nastaví Main, aby mince a houby mohly doletět na obrazovku

local MAX_POPUPS = 4
local POPUP_SECONDS = 3
local COLORS = { good = Theme.Sets.Green.Main, warn = Theme.Sets.Red.Main, info = Theme.Ink }

function Effects.CreatePopups(gui)
	local stack = Theme.New("Frame", {
		Name = "Popups",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -196),
		Size = UDim2.fromOffset(520, 200),
		BackgroundTransparency = 1,
		ZIndex = 20,
		Parent = gui,
	}, {
		Theme.New("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
		}),
		Theme.New("UIScale", { Name = "Scale" }),
	})
	local counter = 0
	local active = {}

	return function(text, kind)
		counter += 1
		Sounds.Play(kind == "warn" and "UiError" or "UiPopup")
		local label = Theme.Label({
			LayoutOrder = counter,
			Text = text,
			FontFace = Theme.Title,
			TextSize = 20,
			TextColor3 = Theme.White,
			Outline = 2,
			BackgroundTransparency = 0,
			BackgroundColor3 = COLORS[kind] or Theme.Ink,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 38),
			ZIndex = 20,
			Parent = stack,
		})
		Theme.Corner(19).Parent = label
		Theme.Stroke(Theme.Ink, 3, true).Parent = label
		Motion.PopIn(label)
		Theme.Padding(16, 0).Parent = label
		table.insert(active, label)
		if #active > MAX_POPUPS then
			table.remove(active, 1):Destroy()
		end
		task.delay(POPUP_SECONDS, function()
			local index = table.find(active, label)
			if index then
				table.remove(active, index)
				label:Destroy()
			end
		end)
	end
end

local ENEMY_CHIPS = { Squirrel = Color3.fromRGB(200, 101, 44), Boar = Color3.fromRGB(111, 74, 53), Wolf = Color3.fromRGB(170, 196, 214), Crab = Color3.fromRGB(226, 85, 60), Toad = Color3.fromRGB(106, 142, 70) }

local function floatText(position, text, color, size)
	local anchor = Instance.new("Attachment")
	anchor.Parent = workspace.Terrain
	anchor.WorldPosition = position + Vector3.new(math.random() * 2 - 1, 2, math.random() * 2 - 1)
	local label = Theme.Label({
		Text = text,
		FontFace = Theme.Title,
		TextColor3 = color,
		TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
	})
	local stroke = Theme.Stroke(Theme.Ink, 2)
	stroke.Parent = label
	Theme.New("BillboardGui", {
		Size = UDim2.fromOffset(160, 50),
		AlwaysOnTop = true,
		MaxDistance = 120,
		Adornee = anchor,
		Parent = anchor,
	}, { label })

	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(anchor, info, { WorldPosition = anchor.WorldPosition + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, info, { Transparency = 1 }):Play()
	task.delay(1, function()
		anchor:Destroy()
	end)
end

-- Zásah: pár barevných úlomků a rychlý kroužek na straně, kterou hráč vidí. Nic nesmí zakrýt cíl.
local CHIPS = 6
local function hitBurst(position, radius, color, crit)
	local camera = workspace.CurrentCamera.CFrame
	local toward = camera.Position - position
	if toward.Magnitude > 120 or toward.Magnitude < 1 then
		return position
	end
	local side = camera.RightVector * (math.random() - 0.5) * radius + camera.UpVector * (math.random() - 0.5) * radius * 0.8
	local point = position + toward.Unit * radius + side
	local function piece(size, tint, material)
		local item = Instance.new("Part")
		item.Size, item.Color, item.Material = size, tint, material
		item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch, item.CastShadow = true, false, false, false, false
		item.Parent = workspace.Terrain
		return item
	end
	local seconds = crit and 0.45 or 0.32
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for index = 1, crit and CHIPS + 4 or CHIPS do
		local size = 0.22 + math.random() * 0.24
		local chip = piece(Vector3.new(size, size, size), index % 3 == 0 and Color3.fromRGB(255, 244, 214) or color, Enum.Material.SmoothPlastic)
		local angle, reach = index * 2.4 + math.random(), (crit and 2.6 or 1.7) * (0.7 + math.random() * 0.5)
		chip.CFrame = CFrame.new(point) * CFrame.Angles(angle, angle, 0)
		TweenService:Create(chip, info, { CFrame = CFrame.new(point + (camera.RightVector * math.cos(angle) + camera.UpVector * math.sin(angle)) * reach) * CFrame.Angles(angle * 3, angle * 2, 1), Size = Vector3.new(0.04, 0.04, 0.04) }):Play()
		task.delay(seconds, function()
			chip:Destroy()
		end)
	end
	local ring = piece(Vector3.new(0.05, 0.5, 0.5), crit and Theme.Gold or Color3.fromRGB(255, 250, 236), Enum.Material.Neon)
	ring.Shape, ring.Transparency = Enum.PartType.Cylinder, 0.45
	ring.CFrame = CFrame.lookAt(point, camera.Position) * CFrame.Angles(0, math.pi / 2, 0)
	TweenService:Create(ring, info, { Size = Vector3.new(0.05, crit and 3 or 1.8, crit and 3 or 1.8), Transparency = 1 }):Play()
	task.delay(seconds, function()
		ring:Destroy()
	end)
	return point
end

-- Původní poloha dílů, aby se boss při rychlém klikání postupně neposouval.
local restCFrames = setmetatable({}, { __mode = "k" })

local function shake(model)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("MeshPart") then
			restCFrames[part] = restCFrames[part] or part.CFrame
			part.CFrame = restCFrames[part] * CFrame.new(math.random() * 0.6 - 0.3, 0, math.random() * 0.6 - 0.3)
			TweenService:Create(part, TweenInfo.new(0.12), { CFrame = restCFrames[part] }):Play()
		end
	end
end

function Effects.Play(kind, info)
	if kind == "Hit" then
		-- Se streamováním světa nemusí být vzdálený boss u hráče načtený.
		if not info.Model or not info.Model.PrimaryPart then
			return
		end
		if not Shrooms.Hit(info.Model) then
			shake(info.Model)
		end
		Sounds.At(info.Crit and "Crit" or "Hit", info.Model.PrimaryPart.Position, Sounds.Vary(0.12))
		local area = info.Model.PrimaryPart
		local data = MushroomData[info.Model:GetAttribute("MushroomId")]
		local pearl = (info.Position - area.Position).Magnitude > 1
		local point = hitBurst(info.Position, pearl and 1.4 or math.min(area.Size.X, area.Size.Y) * 0.45, pearl and Color3.fromRGB(255, 217, 238) or data and data.CapColor or Theme.Gold, info.Crit)
		if info.By == Players.LocalPlayer then
			floatText(
				point - Vector3.new(0, 1.5, 0),
				info.Crit and ("CRIT " .. info.Damage) or tostring(info.Damage),
				info.Crit and Theme.Gold or Theme.White,
				info.Crit and 34 or 26
			)
		end
	elseif kind == "EnemyHit" then
		Sounds.At(info.Crit and "Crit" or "Hit", info.Position, 1.25 * Sounds.Vary(0.1))
		Sounds.At("Squirrel", info.Position, Sounds.Vary(0.1))
		local point = hitBurst(info.Position, 1.6, ENEMY_CHIPS[info.Kind] or Color3.fromRGB(200, 170, 130), info.Crit)
		if info.By == Players.LocalPlayer then
			floatText(
				point - Vector3.new(0, 1.5, 0),
				info.Crit and ("CRIT " .. info.Damage) or tostring(info.Damage),
				info.Crit and Theme.Gold or Theme.White,
				info.Crit and 34 or 26
			)
		end
	elseif kind == "Hurt" then
		Sounds.Play("Hurt", Sounds.Vary(0.1))
		floatText(info.Position, "-" .. info.Damage, Theme.Red, 28)
	elseif kind == "Door" then
		Effects.Fade(info.Title)
	elseif kind == "Travel" then
		Effects.Leave(info.Title)
	elseif kind == "TravelOver" then
		Effects.Stay()
	elseif kind == "Failed" then
		Sounds.Play("UiError")
		local challenge = Challenges.List[info.Id]
		floatText(info.Position, challenge and challenge.Puff and "Pfffff!" or challenge and challenge.Gust and "Whoosh!" or "Missed!", Theme.Sets.Crimson.Light, 28)
		if challenge and challenge.Gust then
			Smoke.Gust(info.Position, challenge.Gust)
		end
	elseif kind == "SporePuff" then
		Smoke.Puff(info.Position, info.Color)
	elseif kind == "Shard" then
		Sounds.Play("Pick", info.Pitch)
		floatText(info.Position, "Got it", Theme.Gold, 24)
	elseif kind == "BossResult" then
		if Effects.Bosses then
			Effects.Bosses.Result(info)
		end
	elseif kind == "Throw" then
		Creatures.Throw(info)
		Sounds.At("BossThrow", info.From, 1.6, 0.5)
	elseif kind == "Sold" then
		if info.By == Players.LocalPlayer and Effects.Hud then
			Effects.Hud.StartSale(Payout.Plan(info.Coins), info.Coins)
		end
		if info.Trader then
			Trader.PayOut(info)
		else
			Npcs.PayOut(info)
		end
	elseif kind == "FruitFall" then
		Creatures.Throw(info)
	elseif kind == "BossAttack" then
		BossFx.Play(info)
		if Effects.Bosses then
			Effects.Bosses.Warn(info)
		end
	elseif kind == "Fishing" then
		FishingFx.Play(info)
		FishingGame.Play(info)
	elseif kind == "FishSold" then
		local plan = Payout.Plan(info.Coins)
		if info.By == Players.LocalPlayer and Effects.Hud then
			Effects.Hud.StartSale(plan, info.Coins)
		end
		FishingFx.PayOut(plan, info.By)
	elseif kind == "Enchanted" then
		Sounds.Play(info.By == Players.LocalPlayer and "GuideDone" or "Pick", 1.3)
	elseif kind == "Swing" then
		Fight.Swing(info)
	elseif kind == "Shot" then
		Fight.Shot(info)
	elseif kind == "Dodge" then
		Fight.Dodged(info)
	elseif kind == "Blocked" then
		Fight.Blocked(info)
	elseif kind == "Work" then
		Gather.Work(info)
	elseif kind == "TreeFall" then
		Birds.Startle(info.Base, 130)
		Gather.Fall(info)
	elseif kind == "HiveBreak" then
		Sounds.At("BossSlam", info.Position, 1.5, 0.7)
		Sounds.At("BossSplash", info.Position, 1.2)
		Chests.Burst(info.Position + Vector3.new(0, 2, 0), { Color3.fromRGB(224, 168, 62), Color3.fromRGB(255, 181, 46), Color3.fromRGB(106, 77, 58) }, 26, 14)
	elseif kind == "PetHelp" then
		PetView.Help(info)
	elseif kind == "Ability" then
		ClassFx.Show(info)
	elseif kind == "Minion" then
		ClassFx.Minion(info)
	elseif kind == "JobLevel" then
		Sounds.Play("LevelUp", 1.25)
	elseif kind == "Danger" then
		Danger.Show(info)
	elseif kind == "DangerRing" then
		Danger.Ring(info)
	elseif kind == "DangerHit" then
		Danger.Hit(info)
	elseif kind == "Built" or kind == "FireFed" or kind == "Robbed" then
		CampPanel.Play(kind, info)
	elseif kind == "Bell" or kind == "Dug" or kind == "WispEnd" or kind == "GasPuff" then
		WonderFx.Play(kind, info)
	elseif kind == "BossPhase" then
		Sounds.At("BossRage", info.Position)
		Fight.Boom(info.Position, 16, Theme.Sets.Purple.Light)
	elseif kind == "ChestOpen" then
		Chests.Opened(info)
	elseif kind == "CocoonOpen" then
		Sounds.At("PorciniPlop", info.Position)
		Chests.Burst(info.Position + Vector3.new(0, 2.5, 0), { Color3.fromRGB(233, 237, 242), Color3.fromRGB(207, 214, 223) }, 18, 9)
	elseif kind == "Mined" then
		Sounds.At("MagnusIdle", info.Position, 1.3)
		Chests.Burst(info.Position, { Color3.fromRGB(166, 132, 255), Color3.fromRGB(110, 106, 116) }, 14, 10)
	elseif kind == "TreasureMap" then
		Guide.Treasure(info)
	elseif kind == "LostPack" then
		Guide.Treasure(info, "LostPack")
	elseif kind == "NewPack" then
		Sounds.Play("PackNew")
	elseif kind == "BossDown" then
		Sounds.At("BossDown", info.Origin.Position)
		Shrooms.Down(info)
	elseif kind == "Bought" then
		Trader.Thank()
		if info.By == Players.LocalPlayer then
			Sounds.Play("UiBuy")
		end
	elseif kind == "Collect" then
		if info.Id and Effects.Hud then
			Effects.Hud.ItemCollected(info.Id, info.Position)
		end
		-- Cenu záměrně neukazujeme, hráč si nemá houby vybírat podle peněz.
		floatText(info.Position, "+1", Theme.White, 26)
		Sounds.Play("Pick", Sounds.Vary(0.1))
		if info.Id and Voices[info.Id] then
			Sounds.At(Voices[info.Id], info.Position, 1.1 * Sounds.Vary())
		end
	end
end

-- Ztmavení při průchodu dveřmi. Title = jméno místnosti, venku chybí.
function Effects.Fade(title)
	Sounds.Play("Travel", 1.2)
	local gui = Theme.New("ScreenGui", { Name = "DoorFade", IgnoreGuiInset = true, DisplayOrder = 50, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local black = Theme.New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 26, 24), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui })
	local label = Theme.Label({ Text = title or "", TextSize = 40, Outline = 3, Center = true, Size = UDim2.fromScale(1, 1), TextTransparency = 1, Parent = black })
	TweenService:Create(black, TweenInfo.new(0.3), { BackgroundTransparency = 0 }):Play()
	TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
	task.delay(1.1, function()
		TweenService:Create(black, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		task.delay(0.6, function()
			gui:Destroy()
		end)
	end)
end

-- Odchod do jiného place: tma s názvem kraje zůstane, dokud se hráč nepřenese, a Roblox ji ukáže i během přenosu.
local curtain = nil
function Effects.Stay()
	if curtain then
		curtain:Destroy()
		curtain = nil
	end
end

function Effects.Leave(title)
	Effects.Stay()
	Sounds.Play("Travel", 1.2)
	curtain = Theme.New("ScreenGui", { Name = "TravelFade", IgnoreGuiInset = true, DisplayOrder = 60, ResetOnSpawn = false })
	local black = Theme.New("Frame", { Name = "Black", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 26, 24), BorderSizePixel = 0, Parent = curtain })
	Theme.Label({ Name = "Title", Text = title or "", TextSize = 48, Outline = 3, Center = true, Size = UDim2.fromScale(1, 1), Parent = black })
	Theme.Text({ Name = "Hint", Text = "Walking through the tunnel...", TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 40), Size = UDim2.fromOffset(500, 28), Parent = black })
	pcall(function()
		TeleportService:SetTeleportGui(curtain:Clone())
	end)
	curtain.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	black.BackgroundTransparency = 1
	TweenService:Create(black, TweenInfo.new(0.35), { BackgroundTransparency = 0 }):Play()
end

function Effects.StartRainbow()
	RunService.Heartbeat:Connect(function()
		local color = Color3.fromHSV(os.clock() * 0.25 % 1, 0.75, 1)
		for _, model in ipairs(CollectionService:GetTagged("RainbowMushroom")) do
			local cap = model:FindFirstChild("Cap", true)
			if cap then
				cap.Color = color
			end
		end
	end)
end

return Effects
