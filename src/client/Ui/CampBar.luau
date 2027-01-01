-- Lišta u ohně: dokud hráč stojí v klidném okruhu, jsou místo kouzel věci, které se u ohně dají použít.
-- Spacák, hvězdný prášek a dřevo jsou vidět vždycky, ostatní jen když je hráč má.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Camps = require(Modules:WaitForChild("Camps"))
local CampPanel = require(script.Parent:WaitForChild("CampPanel"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local CampBar = {}

local New = Theme.New
local KEYS = { "Q", "E", "R", "Z", "X", "V" } -- C drží blok a F je na všechno kolem
local PAD = { "ButtonR1", "DPadRight", "DPadUp" }
local SIZE = 54
CampBar.Always = { "Mat", "FireStar", "FireFuel" }
CampBar.Owned = { "Pot", "FireHerbs", "FireResin", "FireCoal", "FireGlow", "Bench" }

-- Co v liště je: { { Id, Ready } }.
function CampBar.List(state)
	local list = {}
	for _, id in ipairs(CampBar.Always) do
		table.insert(list, { Id = id, Ready = Camps.Has(Camps.Piece(id), state, CampPanel.IsHerb) })
	end
	for _, id in ipairs(CampBar.Owned) do
		if Camps.Has(Camps.Piece(id), state, CampPanel.IsHerb) then
			table.insert(list, { Id = id, Ready = true })
		end
	end
	return list
end

-- Kdy přísada u ohně dohoří, nebo nil. text = atribut Boosts ("FireStar,500;FireCoal,800").
function CampBar.Ends(text, id)
	local ends = text and (";" .. text):match(";" .. id .. ",(%d+)")
	return ends and tonumber(ends) or nil
end

-- act = { Build(id), Buy(), Say(text) }. hide(ano/ne) schová kouzla.
function CampBar.Create(gui, isBusy, hide, act)
	local touch = UserInputService.TouchEnabled
	local row = New("Frame", { Name = "CampBar", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = gui.Status }, {})
	row.Size, row.Position = gui.Status.Spells.Size, gui.Status.Spells.Position
	Theme.List("Horizontal", 7, "Center", "Bottom").Parent = row
	local about = Theme.Pill({ Name = "CampAbout", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -224), Visible = false, ZIndex = 6, Parent = gui }, { Text = "", TextSize = 16, Height = 34, Border = true })
	New("UIScale", { Name = "Scale", Parent = about })

	-- Kolik času u ohně ještě chybí, než začnou bonusy působit.
	local warm = Theme.Pill({ Name = "CampWarm", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -264), Visible = false, ZIndex = 6, Parent = gui }, { Text = "", TextSize = 16, Height = 34, Border = true, Color = Theme.Coin })
	New("UIScale", { Name = "Scale", Parent = warm })

	local self = {}
	local state, core, slots, signature = nil, nil, {}, nil
	local greeted = nil -- u kterého ohně už se hláška ukázala

	function self.Use(index)
		local slot = slots[index]
		if not slot or not core or isBusy() then
			return
		elseif not slot.Ready then
			Motion.Shake(slot.Button)
			if slot.Id == "FireStar" then
				act.Buy()
			end
			return
		elseif CampBar.Ends(core:GetAttribute("Boosts"), slot.Id) then
			Motion.Shake(slot.Button) -- už hoří
			return
		end
		about.Visible = false
		act.Build(slot.Id)
	end

	local function draw()
		local list = state and CampBar.List(state) or {}
		local parts = {}
		for _, info in ipairs(list) do
			table.insert(parts, info.Id .. tostring(info.Ready))
		end
		local now = table.concat(parts, ",")
		if now == signature then
			return
		end
		signature, slots, about.Visible = now, {}, false
		for _, child in ipairs(row:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for index, info in ipairs(list) do
			local item = Camps.Piece(info.Id)
			local set = { Main = Theme.Sets.Slot.Main, Dark = Theme.Sets.Slot.Dark, Light = Theme.Sets.Slot.Light, Edge = info.Ready and Theme.Brass or Theme.Edge }
			local button, face = Theme.Button({ Name = info.Id, LayoutOrder = index, Size = UDim2.fromOffset(SIZE, SIZE), Parent = row }, set, { Radius = 14, Lip = 0 }, function()
				self.Use(index)
			end)
			local icon = Icons.Camp(info.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 2, 0.5, 2), Size = UDim2.fromOffset(SIZE - 12, SIZE - 12), ZIndex = 2, Parent = face })
			icon.ImageTransparency = info.Ready and 0 or 0.65
			if not touch and KEYS[index] then
				Theme.Label({ Name = "Key", Text = KEYS[index], TextSize = 15, Outline = 2, Position = UDim2.fromOffset(6, 1), Size = UDim2.fromOffset(20, 19), ZIndex = 5, Parent = face })
			end
			local left = Theme.Label({ Name = "Left", Text = "", TextSize = 14, Outline = 2, TextColor3 = Theme.Good, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 16), ZIndex = 5, Parent = face })
			button.MouseEnter:Connect(function()
				if not touch then
					about.Caption.Text = item.Name .. ": " .. item.Text:sub(1, 1):lower() .. item.Text:sub(2) .. (info.Ready and "" or info.Id == "FireStar" and ". Click to buy it" or ". You don't have it")
					about.Visible = true
				end
			end)
			button.MouseLeave:Connect(function()
				about.Visible = false
			end)
			slots[index] = { Id = info.Id, Ready = info.Ready, Button = button, Left = left }
		end
	end

	function self.Update(newState)
		state = newState
		if core then
			draw()
		end
	end

	-- Kde hráč stojí a jak dlouho ještě přísady hoří.
	function self.Check()
		local wait = (Players.LocalPlayer:GetAttribute("WarmAt") or 0) - workspace:GetServerTimeNow()
		warm.Visible = wait > 0
		if wait > 0 then
			warm.Caption.Text = string.format("Stay by the fire for its effects: %d:%02d", math.ceil(wait) // 60, math.ceil(wait) % 60)
		end
		local now = CampPanel.Peaceful()
		if (now ~= nil) ~= (core ~= nil) then
			core = now
			hide(now ~= nil)
			row.Visible, about.Visible = now ~= nil, false
			if now then
				draw()
				if greeted ~= now then
					greeted = now
					act.Say("Peace zone. Nobody can fight by a campfire")
				end
			end
		end
		core = now
		for _, slot in pairs(core and slots or {}) do
			-- U dřeva je vidět, jak dlouho bude hořet celý oheň.
			local ends = slot.Id == "FireFuel" and core:GetAttribute("Ends") or CampBar.Ends(core:GetAttribute("Boosts"), slot.Id)
			local seconds = ends and ends - workspace:GetServerTimeNow() or 0
			slot.Left.Text = seconds > 0 and math.ceil(seconds / 60) .. " min" or ""
		end
	end
	function self.Peace()
		return core ~= nil
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not core then
			return
		end
		for index in pairs(slots) do
			if KEYS[index] and input.KeyCode == Enum.KeyCode[KEYS[index]] or PAD[index] and input.KeyCode == Enum.KeyCode[PAD[index]] then
				self.Use(index)
				return
			end
		end
	end)
	function self.Start()
		task.spawn(function()
			while true do
				self.Check()
				task.wait(0.2)
			end
		end)
	end
	return self
end

return CampBar
