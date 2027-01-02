-- Péče o vlastního peta: hráč k němu přijde a stiskne X. Uvidí náladu, čím pomáhá, pohladí ho, nakrmí a pošle domů. Koni tu nasadí výstroj a nasedne.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Items = require(Modules:WaitForChild("Items"))
local Pets = require(Modules:WaitForChild("Pets"))
local Supplies = require(Modules:WaitForChild("Supplies"))
local Tack = require(Modules:WaitForChild("Tack"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local PetView = require(script.Parent:WaitForChild("PetView"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local PetMenu = {}

local New = Theme.New
local CLOSE_DISTANCE = 26

-- Co z batohu by pet snědl: nejdřív oblíbené, pak podle jména. Zamčené věci se nenabízejí.
function PetMenu.Food(state, kind)
	local list = {}
	for id, entry in pairs(state.Inventory or {}) do
		local taste = entry.Count > 0 and not (state.Keep and state.Keep[id]) and Pets.Taste(kind, id) or 0
		if taste > 0 then
			table.insert(list, { Id = id, Count = entry.Count, Taste = taste })
		end
	end
	table.sort(list, function(a, b)
		if a.Taste ~= b.Taste then
			return a.Taste > b.Taste
		end
		return Items.Get(a.Id).Name < Items.Get(b.Id).Name
	end)
	return list
end

-- "corn, earthworm and wheat"
function PetMenu.Loves(kind)
	local names = {}
	for _, id in ipairs(Pets.List[kind].Loves) do
		table.insert(names, Items.Get(id).Name:lower())
	end
	local last = table.remove(names)
	return #names > 0 and table.concat(names, ", ") .. " and " .. last or last
end

function PetMenu.Create(gui, action, onToggle)
	local state, uid = nil, nil
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "PetMenu", Title = "Your pet", Icon = "IconPaw", Set = Theme.Sets.Green, Width = 860, Height = 500 }, close)

	local function bar(parent, name, top, share, set)
		Theme.Label({ Name = name .. "Label", Text = name, TextSize = 17, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(0, top), Size = UDim2.fromOffset(90, 24), Parent = parent })
		local _, fill, label = Theme.Bar({ Name = name, Position = UDim2.fromOffset(92, top), Size = UDim2.new(1, -92, 0, 24), Parent = parent }, set.Main, set.Light, 14)
		label.Text = math.floor(share * 100 + 0.5) .. "%"
		Theme.Fill(fill, share)
	end

	local function refresh()
		local pet = state and uid and state.Pets and state.Pets[uid]
		if not Motion.IsOpen(window) then
			return
		elseif not Pets.Valid(pet) or not table.find(state.PetsOut or {}, uid) then
			close()
			return
		end
		for _, holder in ipairs({ body, side }) do
			Theme.Clear(holder)
		end
		local info, rarity = Pets.List[pet.Kind], Pets.RarityName(pet)
		local mood = Pets.Moods[Pets.MoodIndex(pet)]

		-- Vlevo zvíře samo.
		local left = New("Frame", { Name = "Left", Size = UDim2.new(0, 280, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24) })
		local picture = Theme.Block({ Name = "Picture", Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 0, 196), Parent = left }, Theme.Rarity[rarity], 18, 6)
		Icons.SpinAlways(Icons.Pet(pet.Kind, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(188, 188), Parent = picture }))
		Theme.Label({ Name = "PetName", Text = Pets.Name(pet), TextSize = 25, Center = true, Position = UDim2.fromOffset(8, 218), Size = UDim2.new(1, -16, 0, 30), Parent = left })
		Theme.Label({ Name = "Rarity", Text = rarity .. ", level " .. pet.Level, TextSize = 17, TextColor3 = Theme.Rarity[rarity].Light, Center = true, Position = UDim2.fromOffset(8, 246), Size = UDim2.new(1, -16, 0, 22), Parent = left })
		Theme.Text({ Name = "Perk", Text = info.Perk .. ".", TextSize = 15, TextColor3 = Theme.White, Center = true, Position = UDim2.fromOffset(16, 270), Size = UDim2.new(1, -32, 0, 44), Parent = left })
		for index, stat in ipairs(pet.Stats) do
			Theme.Label({ Name = stat[1], Text = Pets.Stats[stat[1]].Name, TextSize = 15, Position = UDim2.fromOffset(20, 314 + (index - 1) * 18), Size = UDim2.fromOffset(120, 18), Parent = left })
			Theme.Label({ Text = Pets.Format(pet, stat), TextSize = 15, TextColor3 = Theme.Teal, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 314 + (index - 1) * 18), Size = UDim2.fromOffset(100, 18), Parent = left })
		end

		-- Vpravo nálada, jídlo a tlačítka.
		local right = New("Frame", { Name = "Right", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1, -298, 1, 0), BackgroundTransparency = 1, Parent = body })
		local care = New("Frame", { Name = "Care", Size = UDim2.new(1, 0, 0, 128), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = right }, { Theme.Corner(24), Theme.Padding(18, 12) })
		Theme.Label({ Name = "Mood", Text = mood.Name, TextSize = 24, TextColor3 = mood.Color, Size = UDim2.new(0.5, 0, 0, 30), Parent = care })
		local factor = math.floor((Pets.MoodFactor(pet) - 1) * 100 + 0.5)
		Theme.Label({ Name = "Factor", Text = (factor >= 0 and "+" or "") .. factor .. "% strength", TextSize = 17, TextColor3 = factor >= 0 and Theme.Sets.Green.Light or Theme.Sets.Red.Light, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, 0, 0, 30), Parent = care })
		bar(care, "Food", 40, pet.Food or 0.7, Theme.Sets.Gold)
		bar(care, "Love", 74, pet.Love or 0.7, Theme.Sets.Red)

		-- Kůň: pět míst na výstroj. Kliknutím se kus z batohu nasadí, nebo sundá.
		local lower = 0
		if info.Mount then
			lower = 106
			local gear = New("Frame", { Name = "Tack", Position = UDim2.fromOffset(0, 138), Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = right }, { Theme.Corner(24) })
			for index, id in ipairs(Tack.Order) do
				local on, have = Tack.Has(pet, id), Supplies.Count(state, id)
				local tile, face = Theme.Tile({ Name = id, Position = UDim2.new((index - 1) / #Tack.Order, 8, 0, 8), Size = UDim2.new(1 / #Tack.Order, -16, 0, 80), Parent = gear }, on and Theme.Sets.Green or Theme.Sets.Card, false, (on or have > 0) and function()
					action("petTack", { Uid = uid, Id = id })
				end or nil)
				local icon = Icons.Model(Tack.List[id].Icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(44, 44), ImageTransparency = (on or have > 0) and 0 or 0.65, Parent = face })
				Icons.SpinOnHover(tile, icon)
				Theme.Label({ Name = "Part", Text = id, TextSize = 13, Center = true, Position = UDim2.new(0, 0, 0, 43), Size = UDim2.new(1, 0, 0, 15), ZIndex = 3, Parent = face })
				Theme.Label({ Name = "State", Text = on and "On" or have > 0 and "Put on" or "Missing", TextSize = 12, TextColor3 = on and Theme.White or have > 0 and Theme.Coin or Theme.Muted, Center = true, Position = UDim2.new(0, 0, 0, 57), Size = UDim2.new(1, 0, 0, 14), ZIndex = 3, Parent = face })
			end
		end
		local table_ = New("Frame", { Name = "Table", Position = UDim2.fromOffset(0, 138 + lower), Size = UDim2.new(1, 0, 1, -204 - lower), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = right }, { Theme.Corner(24) })
		Theme.Label({ Name = "Loves", Text = "Loves " .. PetMenu.Loves(pet.Kind), TextSize = 16, TextColor3 = Theme.Muted, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -36, 0, 24), Parent = table_ })
		local food = PetMenu.Food(state, pet.Kind)
		if #food == 0 then
			Theme.Text({ Name = "Empty", Text = "There is nothing in your bag it would eat.", TextSize = 18, Center = true, Position = UDim2.fromOffset(30, 32), Size = UDim2.new(1, -60, 1, -40), Parent = table_ })
		else
			local grid = GearView.Grid(table_, { Name = "Food", Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -16, 1, -42) }, 6, 78, 8)
			for index, entry in ipairs(food) do
				local tile, face = Theme.Tile({ Name = entry.Id, LayoutOrder = index, Parent = grid }, entry.Taste == 2 and Theme.Sets.Gold or Theme.Sets.Card, false, function()
					action("petFeed", { Uid = uid, Item = entry.Id })
				end)
				Icons.SpinOnHover(tile, Icons.Item(entry.Id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(54, 54), Parent = face }))
				Theme.Label({ Name = "Count", Text = "x" .. entry.Count, TextSize = 14, Outline = 2, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -9), Size = UDim2.fromOffset(50, 16), ZIndex = 3, Parent = face })
			end
		end

		if info.Mount then
			local can, steer = Tack.CanSit(pet), Tack.CanSteer(pet)
			Theme.Button({ Name = "Ride", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0.4, -8, 0, 54), Parent = right }, can and Theme.Sets.Gold or Theme.Sets.Grey, { Text = not can and "Needs a saddle" or steer and "Ride" or "Sit on it", TextSize = can and 22 or 17, Radius = 18, Lip = 6 }, can and function()
				action("petRide", uid)
				close()
			end or nil)
		end
		Theme.Button({ Name = "Pet", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(info.Mount and 0.4 or 0, 1), Size = UDim2.new(info.Mount and 0.3 or 0.6, -8, 0, 54), Parent = right }, Theme.Sets.Green, { Text = "Pet it", TextSize = 22, Radius = 18, Lip = 6 }, function()
			action("petPat", { Uid = uid })
			close() -- ať je radost vidět
		end)
		Theme.Button({ Name = "Home", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(info.Mount and 0.3 or 0.4, 0, 0, 54), Parent = right }, Theme.Sets.Grey, { Text = "Send home", TextSize = 19, Radius = 18, Lip = 6 }, function()
			action("callPet", uid)
			close()
		end)
	end

	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = window.Visible and Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local place = root and uid and PetView.Where(uid)
			if place and (place - root.Position).Magnitude > CLOSE_DISTANCE then
				close()
			end
		end
	end)

	return {
		Close = close,
		Open = function(id)
			uid = id
			Motion.Open(window)
			onToggle("PetMenu")
			refresh()
		end,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return PetMenu
