-- Seznam hráčů. Ten od Robloxu by ležel na minimapě, proto je schovaný a tenhle se ukáže, dokud hráč drží Tab.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))

local PlayerList = {}

local New = Theme.New
local ROW, WIDTH = 36, 430

-- Na dotyku žádný Tab není, tam zůstává seznam od Robloxu.
function PlayerList.Own()
	return not UserInputService.TouchEnabled
end

local function stat(player, name)
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild(name)
	return value and Theme.Number(value.Value) or "-"
end

function PlayerList.Create(gui)
	local root = Theme.Brassed({ Name = "Players", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 90), Size = UDim2.fromOffset(WIDTH, 100), Visible = false, ZIndex = 8, Parent = gui }, 12)
	New("UIScale", { Name = "Scale", Parent = root })
	Theme.Heading({ Name = "Title", Text = "Players", TextSize = 20, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(18, 10), Size = UDim2.fromOffset(160, 28), Parent = root })
	for index, name in ipairs({ "Level", "Coins" }) do
		Theme.Label({ Text = name, TextSize = 15, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, index == 1 and -210 or -128, 0, 12), Size = UDim2.fromOffset(index == 1 and 60 or 110, 24), Parent = root })
	end
	local rows = New("Frame", { Name = "Rows", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 44), Size = UDim2.new(1, -20, 1, -54), Parent = root }, { Theme.List("Vertical", 4, "Center", "Top") })

	local self = { Root = root }
	function self.Refresh()
		for _, row in ipairs(rows:GetChildren()) do
			if row:IsA("Frame") then
				row:Destroy()
			end
		end
		local list = Players:GetPlayers()
		for index, player in ipairs(list) do
			local mine = player == Players.LocalPlayer
			local row = New("Frame", { Name = "Row", LayoutOrder = index, Size = UDim2.new(1, 0, 0, ROW), BackgroundColor3 = mine and Theme.Card or Theme.Panel, BorderSizePixel = 0, Parent = rows }, { Theme.Corner(8) })
			Theme.Label({ Text = player.DisplayName, TextSize = 17, TextColor3 = mine and Theme.Coin or Theme.White, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -220, 1, 0), Parent = row })
			for column, name in ipairs({ "Level", "Coins" }) do
				Theme.Label({ Text = stat(player, name), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, column == 1 and -200 or -118, 0, 0), Size = UDim2.fromOffset(column == 1 and 60 or 110, ROW), Parent = row })
			end
		end
		root.Size = UDim2.fromOffset(WIDTH, 54 + #list * (ROW + 4))
	end

	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Tab and gui.Enabled and PlayerList.Own() and UserInputService:GetFocusedTextBox() == nil then
			self.Refresh()
			root.Visible = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Tab then
			root.Visible = false
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		root.Visible = false
	end)
	return self
end

return PlayerList
