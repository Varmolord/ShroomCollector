-- Záložka Crafting v okně batohu: vlevo seznam, vpravo přísady s počty "mám / potřebuju" a tlačítko.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local CampModels = require(Modules:WaitForChild("CampModels"))
local Crafts = require(Modules:WaitForChild("Crafts"))
local Camps = require(Modules:WaitForChild("Camps"))
local BagView = require(script.Parent:WaitForChild("BagView"))
local CampPanel = require(script.Parent:WaitForChild("CampPanel"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local CraftTab = {}

local New = Theme.New
local SHORT = Color3.fromRGB(255, 178, 92)

local function picture(info, properties)
	if Camps.Get(info.Id) then
		return Icons.Show(info.Id, CampModels.Create(info.Id), properties)
	elseif info.Group == "Bram" then
		return Icons.Gear(info.Id, properties)
	end
	return Icons.Item(info.Id, properties)
end

local function center(size, parent)
	return { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), Parent = parent }
end

-- Krátký stav do seznamu a jeho barva.
function CraftTab.Status(info, level)
	if info.Group == "Bought" then
		local have = info.Needs[1].Have
		return have > 0 and "You have " .. have or "You have none", have > 0
	elseif info.Level and level < info.Level then
		return "From level " .. info.Level, false
	elseif info.Make > 0 then
		return info.Make == 1 and "Ready to make" or "Ready, enough for " .. info.Make, true
	end
	local missing = Crafts.Missing(info)
	return missing ~= "" and missing or "Not enough coins", false
end

-- Co je potřeba, jeden čtvereček s počtem.
local function ingredient(parent, need, size, order)
	local enough = need.Have >= need.Need
	local color = enough and Theme.Good or SHORT
	local cell = New("Frame", { Name = need.Id, LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size + 86), Parent = parent })
	local box = New("Frame", { Name = "Box", Size = UDim2.fromOffset(size, size), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = cell }, { Theme.Corner(9), Theme.Stroke(color, 2, true) })
	if need.Supply then
		Icons.Supply(need.Id, center(size - 18, box))
	else
		Icons.SpinOnHover(box, Icons.Item(need.Id, center(size - 18, box)))
	end
	local badge = New("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 3, Parent = box }, { Theme.Corner(12, true) })
	if enough then
		BagView.Check(badge, 20, Theme.Ink)
	else
		New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(12, 3), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, ZIndex = 4, Parent = badge }, { Theme.Corner(2) })
	end
	Theme.Label({ Name = "Name", Text = need.Name, TextSize = 14, TextWrapped = true, Center = true, Position = UDim2.fromOffset(-8, size + 3), Size = UDim2.new(1, 16, 0, 32), Parent = cell })
	Theme.Label({ Name = "Count", Text = need.Have .. " / " .. need.Need, TextSize = 21, TextColor3 = color, Center = true, Position = UDim2.fromOffset(0, size + 34), Size = UDim2.new(1, 0, 0, 24), Parent = cell })
	local track = New("Frame", { Name = "Track", BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Position = UDim2.fromOffset(4, size + 61), Size = UDim2.new(1, -8, 0, 6), Parent = cell }, { Theme.Corner(3) })
	New("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(need.Have / need.Need, 0, 1), 1), Parent = track }, { Theme.Corner(3) })
	Theme.Label({ Name = "More", Text = enough and "Enough" or need.Need - need.Have .. " more", TextSize = 14, TextColor3 = color, Center = true, Position = UDim2.fromOffset(-8, size + 69), Size = UDim2.new(1, 16, 0, 18), Parent = cell })
end

-- act = { Build(id), Go(id), Redraw() }
function CraftTab.Draw(parent, state, view, act)
	local all = Crafts.All(state)
	local picked = nil
	for _, info in ipairs(all) do
		if info.Id == "Mat" then
			-- Rozložená rohožka se vrátí, až oheň dohoří.
			local need = info.Needs[1]
			need.Have = math.max(0, need.Have - (Players.LocalPlayer:GetAttribute("MatsUsed") or 0))
			info.Make = need.Have
		end
		if info.Id == view.Craft then
			picked = info
		end
	end
	picked = picked or all[1]

	---------------------------------------------------------------- seznam
	local list = New("ScrollingFrame", { Name = "List", Size = UDim2.new(0, 312, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Theme.Muted, Parent = parent }, {
		Theme.List("Vertical", 8, "Left", "Top"),
		New("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 3) }),
	})
	local order = 0
	for _, group in ipairs(Crafts.Groups) do
		order += 1
		Theme.Heading({ Name = "Group" .. group.Id, LayoutOrder = order, Text = group.Name, TextSize = 16, TextColor3 = Theme.Coin, Size = UDim2.new(1, 0, 0, 26), Parent = list })
		for _, info in ipairs(all) do
			if info.Group == group.Id then
				order += 1
				local on = info == picked
				local row, face = Theme.Button({ Name = info.Id, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 62), Parent = list }, on and Theme.Sets.Chosen or Theme.Sets.Panel, { Radius = 10, Lip = 0 }, function()
					view.Craft = info.Id
					act.Redraw()
				end)
				local slot = New("Frame", { Name = "Slot", Position = UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = face }, { Theme.Corner(8) })
				Icons.SpinOnHover(row, picture(info, center(44, slot)))
				local text, good = CraftTab.Status(info, state.Level)
				Theme.Label({ Name = "Title", Text = info.Name, TextSize = 17, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(65, 9), Size = UDim2.new(1, -72, 0, 22), Parent = face })
				Theme.Label({ Name = "Status", Text = text, TextSize = 14, TextColor3 = good and Theme.Good or SHORT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(65, 31), Size = UDim2.new(1, -72, 0, 20), Parent = face })
			end
		end
	end

	---------------------------------------------------------------- vybraná věc
	local group = nil
	for _, item in ipairs(Crafts.Groups) do
		group = item.Id == picked.Group and item or group
	end
	local panel = New("Frame", { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1, -326, 1, 0), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = parent }, { Theme.Corner(12, true), Theme.Stroke(Theme.Track, 2, true) })
	Theme.Heading({ Name = "Title", Text = picked.Name, TextSize = 29, Position = UDim2.fromOffset(26, 18), Size = UDim2.new(1, -240, 0, 38), Parent = panel })
	Theme.Text({ Name = "About", Text = picked.Text .. ".", TextSize = 17, Position = UDim2.fromOffset(26, 56), Size = UDim2.new(1, -52, 0, 26), Parent = panel })
	local status, good = CraftTab.Status(picked, state.Level)
	Theme.Label({ Name = "Make", Text = good and status or picked.Group == "Bought" and status or "You can make 0", TextSize = 16, TextColor3 = good and Theme.Good or SHORT, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -26, 0, 26), Size = UDim2.fromOffset(210, 24), Parent = panel })

	local result = 150
	local row = New("Frame", { Name = "Needs", BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 128), Size = UDim2.new(1, -40, 0, 190), Parent = panel }, { Theme.List("Horizontal", 10, "Center", "Center") })
	if picked.Group ~= "Bought" then
		local size = math.min(112, math.floor((680 - result - 80) / #picked.Needs) - 30)
		for index, need in ipairs(picked.Needs) do
			if index > 1 then
				Theme.Label({ Name = "Plus", LayoutOrder = index * 2 - 1, Text = "+", TextSize = 28, TextColor3 = Theme.Muted, Center = true, Size = UDim2.fromOffset(12, 110), Parent = row })
			end
			ingredient(row, need, size, index * 2)
		end
		-- Šipka k výsledku.
		local arrow = New("Frame", { Name = "Arrow", LayoutOrder = 50, BackgroundTransparency = 1, Size = UDim2.fromOffset(54, 40), Parent = row })
		for _, line in ipairs({ { 0.45, 0.5, 38, 0 }, { 0.72, 0.34, 18, 45 }, { 0.72, 0.66, 18, -45 } }) do
			New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(line[1], line[2]), Size = UDim2.fromOffset(line[3], 4), Rotation = line[4], BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Parent = arrow }, { Theme.Corner(2) })
		end
	end
	local out = New("Frame", { Name = "Result", LayoutOrder = 60, Size = UDim2.fromOffset(result, result), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = row }, { Theme.Corner(12, true), Theme.Stroke(Theme.Gold, 2.5, true) })
	Icons.SpinAlways(picture(picked, center(result - 16, out)))
	if picked.Coins then
		local enough = state.Coins >= picked.Coins
		Theme.Pill({ Name = "Coins", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 334), Parent = panel }, { Icon = "Coin", Text = Theme.Number(picked.Coins), TextSize = 19, Height = 36, Color = enough and Theme.Coin or Theme.Bad })
	end

	---------------------------------------------------------------- kde to sehnat a tlačítka
	New("Frame", { Name = "Line", BackgroundColor3 = Theme.Track, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 26, 1, -92), Size = UDim2.new(1, -52, 0, 2), Parent = panel })
	local hint = {}
	for _, need in ipairs(picked.Needs) do
		if need.Have < need.Need and #hint < 2 and picked.Group ~= "Bought" then
			table.insert(hint, Crafts.Where(need) .. ".")
		end
	end
	local fire = picked.Fire and CampPanel.Near() == nil
	local camp = Camps.Get(picked.Id) ~= nil
	local ready = camp and picked.Make > 0 and not fire
	if #hint == 0 then
		if camp and picked.Make > 0 then
			hint[1] = fire and "Build a campfire first and stand next to it." or "You choose the spot, then it is built."
		elseif picked.Group == "Bought" then
			hint[1] = "Shelby and Nettie sell it."
		else
			hint[1] = picked.Level and state.Level < picked.Level and "You need level " .. picked.Level .. "." or picked.Make > 0 and "You have everything. It is made " .. (group.Id == "Bram" and "at Bram's anvil." or "at a cooking pot.") or "Earn some coins first."
		end
	end
	Theme.Text({ Name = "Where", Text = table.concat(hint, "\n"), TextSize = 16, TextColor3 = Theme.White, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 26, 1, -18), Size = UDim2.new(1, -52 - (group.Go and 182 or 212), 0, 60), TextYAlignment = Enum.TextYAlignment.Center, Parent = panel })
	local wide = { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -26, 1, -22), Size = UDim2.fromOffset(190, 52), Parent = panel }
	if camp and (picked.Make > 0 or not group.Go) then
		wide.Name = "Build"
		Theme.Button(wide, ready and Theme.Sets.Gold or Theme.Sets.Grey, { Text = fire and picked.Make > 0 and "Needs a fire" or picked.Group == "Bought" and "Put it down" or "Craft", TextSize = 21, Radius = 12, Lip = 3 }, ready and function()
			act.Build(picked.Id)
		end or nil)
	elseif group.Go then
		wide.Name, wide.Size = "Show", UDim2.fromOffset(170, 52)
		Theme.Button(wide, picked.Make > 0 and Theme.Sets.Gold or Theme.Sets.Line, { Text = "Show me where", TextSize = 18, Radius = 12, Lip = 3 }, function()
			act.Go(group.Go)
		end)
	end
end

return CraftTab
