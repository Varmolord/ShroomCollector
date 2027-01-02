-- Duel u hráče: nabídky u ostatních hráčů, odpočet, zvýraznění obou soupeřů, kruh na zemi, zdraví nahoře a výsledek.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Duels = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Duels"))
local Ask = require(script.Parent:WaitForChild("Ask"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local DuelFx = {}

local New = Theme.New
local v, rgb = Vector3.new, Color3.fromRGB
local MINE, THEIRS = rgb(94, 200, 255), rgb(255, 106, 85)
DuelFx.Mine, DuelFx.Theirs = MINE, THEIRS

-- Co se ukáže uprostřed: číslo odpočtu, "Fight!", nebo nic. left = sekundy do začátku.
function DuelFx.Count(left)
	if left > 0 then
		return tostring(math.ceil(left))
	end
	return left > -0.9 and "Fight!" or ""
end

local function part(properties)
	properties.Material = properties.Material or Enum.Material.Neon
	properties.Anchored, properties.CanCollide, properties.CanTouch, properties.CanQuery, properties.CastShadow = true, false, false, false, false
	return New("Part", properties)
end

-- act = { Ask(userId), Invite(userId), Free() = může hráč někoho oslovit? }.
function DuelFx.Create(gui, act)
	local me = Players.LocalPlayer
	local self = {}
	local now = nil -- { Id, Other, Starts, Ends, Folder, Center }

	---------------------------------------------------------------- HUD
	local top = New("Frame", { Name = "Duel", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(700, 74), BackgroundTransparency = 1, Visible = false, ZIndex = 6, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	Theme.Heading({ Name = "Versus", Text = "VS", TextSize = 28, TextColor3 = Theme.Coin, Center = true, Position = UDim2.new(0.5, -35, 0, 14), Size = UDim2.fromOffset(70, 36), Parent = top })
	local clock = Theme.Label({ Name = "Clock", Text = "", TextSize = 16, Outline = 2, Center = true, Position = UDim2.new(0.5, -35, 0, 50), Size = UDim2.fromOffset(70, 20), Parent = top })
	local sides = {}
	for index, color in ipairs({ MINE, THEIRS }) do
		local mine = index == 1
		local name = Theme.Label({ Name = mine and "MyName" or "TheirName", Text = "", TextSize = 17, Outline = 2, TextXAlignment = mine and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right, Position = mine and UDim2.fromOffset(74, 8) or UDim2.new(1, -310, 0, 8), Size = UDim2.fromOffset(236, 24), Parent = top })
		local bar = Theme.Brassed({ Name = mine and "MyBar" or "TheirBar", Position = mine and UDim2.fromOffset(72, 34) or UDim2.new(1, -310, 0, 34), Size = UDim2.fromOffset(238, 22), Parent = top }, 7)
		local fill = New("Frame", { Name = "Fill", AnchorPoint = Vector2.new(mine and 0 or 1, 0), Position = UDim2.new(mine and 0 or 1, mine and 4 or -4, 0, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 2, Parent = bar }, { Theme.Corner(4) })
		sides[index] = { Name = name, Fill = fill, Color = color }
	end
	local big = Theme.Heading({ Name = "DuelCount", Text = "", TextSize = 120, TextColor3 = Theme.Coin, Outline = 5, Center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromOffset(700, 150), Visible = false, ZIndex = 7, Parent = gui })
	New("UIScale", { Name = "Scale", Parent = big })
	local card = Theme.Brassed({ Name = "DuelResult", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromOffset(360, 128), Visible = false, ZIndex = 8, Parent = gui }, 14)
	New("UIScale", { Name = "Scale", Parent = card })
	local cardTitle = Theme.Heading({ Name = "Title", Text = "", TextSize = 34, Center = true, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 44), Parent = card })
	local cardText = Theme.Text({ Name = "Text", Text = "", TextSize = 17, Center = true, Position = UDim2.fromOffset(16, 66), Size = UDim2.new(1, -32, 0, 46), Parent = card })

	---------------------------------------------------------------- zvýraznění
	local function mark(folder, character, color)
		if not character then
			return nil
		end
		New("Highlight", { Name = "Mark", Adornee = character, FillColor = color, FillTransparency = 0.82, OutlineColor = color, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.Occluded, Parent = folder })
		local disc = part({ Name = "Disc", Shape = Enum.PartType.Cylinder, Size = v(0.08, 6, 6), Color = color, Transparency = 0.55, Parent = folder })
		local glow = part({ Name = "Glow", Shape = Enum.PartType.Cylinder, Size = v(0.06, 8, 8), Color = color, Transparency = 0.84, Parent = folder })
		return { Character = character, Parts = { disc, glow } }
	end
	local function circle(folder, center)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { workspace.Terrain }
		for index = 1, 60 do
			local angle = index / 60 * math.pi * 2
			local spot = center + v(math.cos(angle), 0, math.sin(angle)) * Duels.Ring
			local hit = workspace:Raycast(spot + v(0, 40, 0), v(0, -120, 0), params)
			if hit then
				part({ Name = "Ring", Size = v(0.4, 0.3, 3), Color = Theme.Coin, Transparency = 0.25, CFrame = CFrame.new(hit.Position + v(0, 0.15, 0)) * CFrame.Angles(0, -angle, 0), Parent = folder })
			end
		end
	end

	local function clear()
		if now then
			now.Folder:Destroy()
			now = nil
		end
		top.Visible, big.Visible = false, false
	end

	function self.Begin(info)
		clear()
		card.Visible = false
		local other = Players:GetPlayerByUserId(info.UserId)
		local folder = New("Folder", { Name = "Duel", Parent = workspace })
		now = { Id = info.UserId, Other = other, Starts = info.Starts, Ends = info.Ends, Center = info.Center, Folder = folder, Marks = {} }
		for _, item in ipairs({ mark(folder, me.Character, MINE) or false, mark(folder, other and other.Character, THEIRS) or false }) do
			if item then
				table.insert(now.Marks, item)
			end
		end
		circle(folder, info.Center)
		for index, who in ipairs({ { me.UserId, me.DisplayName, info.Mine }, { info.UserId, info.Name, info.Level } }) do
			local side = sides[index]
			side.Name.Text = who[2] .. "  lvl " .. who[3]
			if side.Face then
				side.Face:Destroy()
			end
			side.Face = Ask.Avatar({ Name = "Face" .. index, Position = index == 1 and UDim2.fromOffset(4, 4) or UDim2.new(1, -62, 0, 4), Size = UDim2.fromOffset(58, 58), Parent = top }, who[1], side.Color, 3)
		end
		top.Visible, big.Visible = true, true
		Sounds.Play("BossRage")
	end

	function self.End(info)
		clear()
		cardTitle.Text = info.Draw and "Draw" or info.Won and "You won!" or "You lost"
		cardTitle.TextColor3 = info.Draw and Theme.White or info.Won and Theme.Coin or Theme.Bad
		cardText.Text = (info.How == "left" and (info.Won and info.Name .. " ran away." or not info.Draw and "You left the circle." or "") or info.Draw and "Neither of you gave up." or info.Won and "Good fight with " .. info.Name .. "." or info.Name .. " was stronger this time.") .. " Duels won: " .. info.Wins
		card.Visible = true
		Motion.PopIn(card)
		Sounds.Play(info.Won and "QuestDone" or "UiPopup")
		task.delay(4, function()
			card.Visible = false
		end)
	end
	function self.Busy()
		return now ~= nil
	end

	local function share(player)
		local humanoid = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		return humanoid and math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1) or 0
	end
	local said = ""
	local function tick()
		if not now then
			return
		end
		local time_ = workspace:GetServerTimeNow()
		local text = DuelFx.Count(now.Starts - time_)
		if text ~= said then
			said, big.Text, big.Visible = text, text, text ~= ""
			if text ~= "" then
				Motion.PopIn(big)
				Sounds.Play(text == "Fight!" and "BossThrow" or "UiClick", text == "Fight!" and 0.8 or 0.7)
			end
		end
		clock.Text = math.max(0, math.ceil(now.Ends - math.max(time_, now.Starts))) .. " s"
		sides[1].Fill.Size = UDim2.new(share(me), -8 * share(me), 1, -8)
		sides[2].Fill.Size = UDim2.new(share(now.Other), -8 * share(now.Other), 1, -8)
		for _, item in ipairs(now.Marks) do
			local root = item.Character:FindFirstChild("HumanoidRootPart")
			if root then
				for index, disc in ipairs(item.Parts) do
					disc.CFrame = CFrame.new(root.Position - v(0, 2.85 + index * 0.03, 0)) * CFrame.Angles(0, 0, math.pi / 2)
				end
			end
		end
	end

	---------------------------------------------------------------- nabídky u ostatních hráčů
	local offers = {} -- [hráč] = { Duel, Invite, Trade }
	local function offer(root, name, height, key, text, run)
		local spot = New("Attachment", { Name = name .. "Spot", Position = v(0, height, 0), Parent = root })
		local item = New("ProximityPrompt", { Name = name, ActionText = text, ObjectText = "", KeyboardKeyCode = key, GamepadKeyCode = key == Enum.KeyCode.F and Enum.KeyCode.ButtonX or Enum.KeyCode.ButtonY, HoldDuration = 0.25, MaxActivationDistance = 9, RequiresLineOfSight = false, Style = Enum.ProximityPromptStyle.Custom, Enabled = false })
		item:SetAttribute("Person", true) -- nabídka u hráče neblokuje sbírání ani rybaření
		item.Parent = spot
		item.Triggered:Connect(run)
		return item
	end
	local function look()
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player ~= me and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local old = offers[player]
			if old and old.Root ~= root then
				offers[player] = nil
				old = nil
			end
			if root and not old then
				old = { Root = root }
				old.Duel = offer(root, "DuelPrompt", 2.1, Enum.KeyCode.F, "Challenge to a duel", function()
					act.Ask(player.UserId)
				end)
				old.Invite = offer(root, "PartyPrompt", -0.2, Enum.KeyCode.G, "Invite to party", function()
					act.Invite(player.UserId)
				end)
				old.Trade = offer(root, "TradePrompt", -2.5, Enum.KeyCode.J, "Trade", function()
					act.Trade(player.UserId)
				end)
				offers[player] = old
			end
			if old then
				local free = not now and act.Free()
				old.Duel.Enabled = free and player:GetAttribute("Duel") == nil and player:GetAttribute("Sleeping") == nil
				old.Invite.Enabled = free and player:GetAttribute("Party") == nil
				old.Trade.Enabled = free and player:GetAttribute("Trading") == nil and player:GetAttribute("Duel") == nil
			end
		end
		for player in pairs(offers) do
			if not player.Parent then
				offers[player] = nil
			end
		end
	end

	-- Číslo poškození nad soupeřem.
	function self.Hit(info)
		local spot = part({ Name = "HitSpot", Size = v(0.2, 0.2, 0.2), Transparency = 1, Position = info.Position + v(math.random() * 2 - 1, 3, math.random() * 2 - 1), Parent = workspace })
		local board = New("BillboardGui", { Size = UDim2.fromOffset(120, 40), AlwaysOnTop = true, LightInfluence = 0, Parent = spot })
		Theme.Label({ Text = tostring(info.Damage), TextSize = info.Crit and 30 or 23, TextColor3 = info.Crit and Theme.Coin or Theme.White, Outline = 3, Center = true, Size = UDim2.fromScale(1, 1), Parent = board })
		TweenService:Create(spot, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = spot.Position + v(0, 2.6, 0) }):Play()
		task.delay(0.7, spot.Destroy, spot)
		Sounds.At("PorciniChop", info.Position, 1.4, 0.5)
	end

	-- Kde je soupeř, aby na něj mířily rány. Mimo duel nil.
	function self.Rival()
		local root = now and workspace:GetServerTimeNow() >= now.Starts and now.Other and now.Other.Character and now.Other.Character:FindFirstChild("HumanoidRootPart")
		return root and root.Position or nil
	end
	-- Stojí hráč u někoho, komu se právě nabízí pozvánka?
	function self.Near()
		local mine = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		for _, item in pairs(offers) do
			if mine and item.Invite.Enabled and item.Root.Parent and (item.Root.Position - mine.Position).Magnitude < 10 then
				return true
			end
		end
		return false
	end

	function self.Look()
		look()
	end
	function self.Start()
		RunService.RenderStepped:Connect(tick)
		task.spawn(function()
			while true do
				look()
				task.wait(0.3)
			end
		end)
	end
	return self
end

return DuelFx
