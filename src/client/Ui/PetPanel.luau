-- Okno petů: vejce s ukazatelem, kolik zbývá ujít, všichni vylíhnutí a podrobnosti o vybraném.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pets = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Pets"))
local GearView = require(script.Parent:WaitForChild("GearView"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local PetPanel = {}

local New = Theme.New

-- Peti seřazení: nejdřív ti venku, pak podle vzácnosti a levelu.
function PetPanel.Sorted(state)
	local list = {}
	for uid, pet in pairs(state.Pets or {}) do
		if Pets.Valid(pet) then
			table.insert(list, { Uid = uid, Pet = pet, Out = table.find(state.PetsOut or {}, uid) ~= nil })
		end
	end
	table.sort(list, function(a, b)
		local rankA, rankB = a.Pet.Rarity, b.Pet.Rarity
		if a.Out ~= b.Out then
			return a.Out
		elseif rankA ~= rankB then
			return rankA > rankB
		elseif a.Pet.Level ~= b.Pet.Level then
			return a.Pet.Level > b.Pet.Level
		end
		return a.Uid < b.Uid
	end)
	return list
end

function PetPanel.Create(gui, action, onToggle)
	local state, view = nil, {}
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "Pets", Title = "Pets", Icon = "IconPaw", Set = Theme.Sets.Green, Width = 1000, Height = 540 }, close)

	local refresh
	local function select(kind, id)
		view = { Kind = kind, Id = id }
		refresh()
	end

	local function detail()
		return New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 290, 1, 0), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24), Theme.List("Vertical", 8, "Center"), Theme.Padding(16, 16) })
	end

	local function drawEggs()
		local row = New("Frame", { Name = "Eggs", Size = UDim2.new(1, -306, 0, 104), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(20) })
		for index = 1, Pets.MaxEggs do
			local egg = state.Eggs[index]
			local place = { Name = "Egg" .. index, Position = UDim2.fromOffset(14 + (index - 1) * 104, 10), Size = UDim2.fromOffset(96, 84), Parent = row }
			if egg then
				local _, face = Theme.Tile(place, Theme.Sets.Gold, view.Kind == "Egg" and view.Id == index, function()
					select("Egg", index)
				end)
				Icons.Egg(egg.Kind, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(56, 56), Parent = face })
				local share = math.clamp(egg.Walked / Pets.Eggs[egg.Kind].Steps, 0, 1)
				local _, fill = Theme.Bar({ Name = "Walked", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -9), Size = UDim2.new(1, -14, 0, 13), Parent = face }, Theme.Sets.Green.Main, Theme.Sets.Green.Light, 1)
				Theme.Fill(fill, share)
			else
				New("Frame", { Name = place.Name, Position = place.Position, Size = place.Size, BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = row }, { Theme.Corner(18) })
			end
		end
		if #state.Eggs == 0 then
			Theme.Text({ Name = "NoEggs", Text = "No eggs yet. Look for them in chests, quests, elites and dungeon bosses. Eggs hatch while you walk.", TextSize = 17, Center = true, Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -60, 1, 0), ZIndex = 3, Parent = row })
		end
	end

	local function drawEgg(index)
		local egg = state.Eggs[index]
		local info = Pets.Eggs[egg.Kind]
		local frame = detail()
		Icons.SpinAlways(Icons.Egg(egg.Kind, { LayoutOrder = 1, Size = UDim2.fromOffset(#info.Odds > 5 and 62 or 104, #info.Odds > 5 and 62 or 104), Parent = frame }))
		Theme.Label({ LayoutOrder = 2, Text = info.Name, TextSize = 24, Center = true, Size = UDim2.new(1, 0, 0, 28), Parent = frame })
		Theme.Label({ LayoutOrder = 3, Name = "Left", Text = math.max(0, math.ceil((info.Steps - egg.Walked) / 10) * 10) .. " steps to go", TextSize = 16, TextColor3 = Theme.Gold, Center = true, Size = UDim2.new(1, 0, 0, 20), Parent = frame })
		for order, odds in ipairs(info.Odds) do
			local row = New("Frame", { Name = "Odds" .. odds[1], LayoutOrder = 3 + order, Size = UDim2.new(1, 0, 0, #info.Odds > 5 and 26 or 42), BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Parent = frame }, { Theme.Corner(12) })
			Icons.Pet(odds[1], { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(34, 34), Parent = row })
			Theme.Label({ Text = Pets.List[odds[1]].Name, TextSize = 15, Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -102, 1, 0), Parent = row })
			Theme.Label({ Text = odds[2] .. "%", TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 50, 1, 0), Parent = row })
		end
		if index > 1 then
			Theme.Button({ Name = "First", LayoutOrder = 20, Size = UDim2.new(1, 0, 0, 44), Parent = frame }, Theme.Sets.Green, { Text = "Hatch this one first", TextSize = 18, Radius = 16, Lip = 6 }, function()
				view.Id = 1
				action("petFirst", index)
			end)
		else
			Theme.Text({ LayoutOrder = 20, Text = "This egg is hatching. Keep walking!", TextSize = 16, Center = true, Size = UDim2.new(1, 0, 0, 42), Parent = frame })
		end
	end

	local function drawPet(uid)
		local pet = state.Pets[uid]
		local info = Pets.List[pet.Kind]
		local set, out = Theme.Rarity[Pets.RarityName(pet)], table.find(state.PetsOut, uid) ~= nil
		local frame = detail()
		local picture = Theme.Block({ LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 116), Parent = frame }, set, 18, 7)
		Icons.SpinAlways(Icons.Pet(pet.Kind, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(112, 112), Parent = picture }))
		Theme.Label({ Name = "PetName", LayoutOrder = 2, Text = Pets.Name(pet), TextSize = 23, Center = true, Size = UDim2.new(1, 0, 0, 26), Parent = frame })
		local most = pet.Level >= Pets.MaxLevel
		local _, fill, label = Theme.Bar({ LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 24), Parent = frame }, Theme.Gold, Theme.Sets.Gold.Light, 14)
		label.Text = most and "Level " .. pet.Level .. ", grown up" or "Level " .. pet.Level .. ", " .. math.floor(pet.XP) .. " / " .. Pets.Need(pet.Level)
		Theme.Fill(fill, most and 1 or pet.XP / Pets.Need(pet.Level))
		local mood = Pets.Moods[Pets.MoodIndex(pet)]
		Theme.Label({ Name = "Mood", LayoutOrder = 3, Text = Pets.RarityName(pet) .. ", " .. mood.Name:lower(), TextSize = 16, TextColor3 = set.Light, Center = true, Size = UDim2.new(1, 0, 0, 18), Parent = frame })
		Theme.Text({ Name = "About", LayoutOrder = 4, Text = info.Perk .. ".", TextSize = 15, TextColor3 = Theme.White, Center = true, Size = UDim2.new(1, 0, 0, 40), Parent = frame })
		for index, stat in ipairs(pet.Stats) do
			local row = New("Frame", { Name = stat[1], LayoutOrder = 4 + index, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Parent = frame })
			Theme.Label({ Text = Pets.Stats[stat[1]].Name, TextSize = 16, Size = UDim2.new(0.6, 0, 1, 0), Parent = row })
			Theme.Label({ Text = Pets.Format(pet, stat), TextSize = 17, TextColor3 = Theme.Teal, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.4, 0, 1, 0), Parent = row })
		end
		Theme.Button({ Name = "Call", LayoutOrder = 18, Size = UDim2.new(1, 0, 0, 44), Parent = frame }, out and Theme.Sets.Grey or Theme.Sets.Green, { Text = out and "Send home" or "Take with you", TextSize = 19, Radius = 16, Lip = 6 }, function()
			action("callPet", uid)
		end)
		if not out and not pet.Paid then
			-- Napoprvé se jen zeptá, vypuštění nejde vzít zpátky.
			Theme.Button({ Name = "Release", LayoutOrder = 19, Size = UDim2.new(1, 0, 0, 34), Parent = frame }, view.Sure and Theme.Sets.Red or Theme.Sets.Grey, { Text = view.Sure and "Really let it go?" or "Set it free", TextSize = 15, Radius = 12, Lip = 4 }, function()
				if view.Sure then
					view = {}
					action("releasePet", uid)
				else
					view.Sure = true
					refresh()
				end
			end)
		end
	end

	function refresh()
		if not state or not Motion.IsOpen(window) then
			return
		end
		for _, holder in ipairs({ body, side }) do
			Theme.Clear(holder)
		end
		local list = PetPanel.Sorted(state)
		Theme.Pill({ Name = "Count", Parent = side }, { Icon = "IconPaw", Text = #list .. " / " .. Pets.Max, TextSize = 21, Height = 46, Color = Theme.Gold })
		drawEggs()
		local grid = GearView.Grid(body, { Name = "List", Position = UDim2.fromOffset(0, 112), Size = UDim2.new(1, -306, 1, -112) }, 6, 98)
		if view.Kind == "Pet" and not state.Pets[view.Id] or view.Kind == "Egg" and not state.Eggs[view.Id] or not view.Kind then
			view = list[1] and { Kind = "Pet", Id = list[1].Uid } or state.Eggs[1] and { Kind = "Egg", Id = 1 } or {}
		end
		for index, info in ipairs(list) do
			local _, face = Theme.Tile({ Name = info.Uid, LayoutOrder = index, Parent = grid }, Theme.Rarity[Pets.RarityName(info.Pet)], view.Id == info.Uid, function()
				select("Pet", info.Uid)
			end)
			Icons.Pet(info.Pet.Kind, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -5), Size = UDim2.fromOffset(76, 76), Parent = face })
			Theme.Label({ Text = "Lv " .. info.Pet.Level, TextSize = 14, Outline = 2, Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(50, 16), ZIndex = 3, Parent = face })
			if info.Out then
				Theme.Label({ Name = "Out", Text = "with you", TextSize = 13, TextColor3 = Theme.Gold, Outline = 2, Center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -9), Size = UDim2.new(1, 0, 0, 16), ZIndex = 3, Parent = face })
			end
		end
		if view.Kind == "Pet" then
			drawPet(view.Id)
		elseif view.Kind == "Egg" then
			drawEgg(view.Id)
		else
			Theme.Text({ LayoutOrder = 1, Text = "Your pets will live here. Every pet helps you in its own way.", TextSize = 18, Center = true, Size = UDim2.new(1, 0, 0, 160), Parent = detail() })
		end
	end

	return {
		Close = close,
		Toggle = function()
			if Motion.IsOpen(window) then
				close()
				return
			end
			Motion.Open(window)
			onToggle("Pets")
			refresh()
		end,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return PetPanel
