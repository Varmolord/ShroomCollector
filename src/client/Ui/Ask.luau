-- Výzva od jiného hráče: duel, pozvánka do party nebo cesta za vůdcem. Ukazuje se vždycky jen jedna, další počká.
local UserInputService = game:GetService("UserInputService")

local Motion = require(script.Parent:WaitForChild("Motion"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Ask = {}

local New = Theme.New

-- Kulatý obrázek hráče s rámečkem.
function Ask.Avatar(properties, userId, edge, thickness)
	properties.BackgroundColor3, properties.BorderSizePixel = Theme.Card, 0
	local frame = New("Frame", properties, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Theme.Stroke(edge or Theme.Brass, thickness or 2, true) })
	New("ImageLabel", { Name = "Face", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = properties.ZIndex, Image = "rbxthumb://type=AvatarHeadShot&id=" .. userId .. "&w=150&h=150", Parent = frame }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	return frame
end

-- answer(kind, ano/ne) pošle odpověď.
function Ask.Create(gui, answer)
	local touch = UserInputService.TouchEnabled
	local root = Theme.Brassed({ Name = "Ask", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92), Size = UDim2.fromOffset(440, 152), Visible = false, ZIndex = 12, Parent = gui }, 12)
	New("UIScale", { Name = "Scale", Parent = root })
	local title = Theme.Heading({ Name = "Title", Text = "", TextSize = 19, TextColor3 = Theme.Coin, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(84, 14), Size = UDim2.new(1, -98, 0, 28), Parent = root })
	local text = Theme.Label({ Name = "Text", Text = "", TextSize = 15, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(84, 42), Size = UDim2.new(1, -98, 0, 22), Parent = root })
	local track = New("Frame", { Name = "Track", BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -10), Size = UDim2.new(1, -32, 0, 5), Parent = root }, { Theme.Corner(3) })
	local fill = New("Frame", { Name = "Fill", BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = track }, { Theme.Corner(3) })

	local self = { Root = root }
	local queue, now, face = {}, nil, nil
	local function nextOne()
		now = table.remove(queue, 1)
		root.Visible = now ~= nil
		if face then
			face:Destroy()
			face = nil
		end
		if now then
			title.Text, text.Text = now.Title, now.Text
			face = Ask.Avatar({ Name = "Avatar", Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(52, 52), Parent = root }, now.UserId)
			Motion.PopIn(root)
			Sounds.Play("UiPopup")
		end
	end
	function self.Reply(yes)
		if now then
			local kind = now.Kind
			nextOne()
			answer(kind, yes)
		end
	end
	for index, info in ipairs({ { "Yes", "Accept", "Y", Theme.Sets.Green, true }, { "No", "Decline", "N", Theme.Sets.Line, false } }) do
		Theme.Button({ Name = info[1], Position = UDim2.new(0.5, index == 1 and -204 or 6, 0, 78), Size = UDim2.fromOffset(198, 44), Parent = root }, info[4], { Text = touch and info[2] or info[2] .. "  [" .. info[3] .. "]", TextSize = 18, Radius = 12, Lip = 0 }, function()
			self.Reply(info[5])
		end)
	end

	-- info = { Kind, UserId, Title, Text, Seconds }.
	function self.Show(info)
		info.Until = os.clock() + info.Seconds
		-- Stejný druh výzvy se nahradí novějším.
		for index = #queue, 1, -1 do
			if queue[index].Kind == info.Kind then
				table.remove(queue, index)
			end
		end
		table.insert(queue, info)
		if not now or now.Kind == info.Kind then
			nextOne()
		end
	end
	function self.Busy()
		return now ~= nil
	end
	function self.Tick()
		if now then
			local left = now.Until - os.clock()
			fill.Size = UDim2.fromScale(math.clamp(left / now.Seconds, 0, 1), 1)
			if left <= 0 then
				nextOne()
			end
		end
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if now and not processed and (input.KeyCode == Enum.KeyCode.Y or input.KeyCode == Enum.KeyCode.N) then
			self.Reply(input.KeyCode == Enum.KeyCode.Y)
		end
	end)
	return self
end

return Ask
