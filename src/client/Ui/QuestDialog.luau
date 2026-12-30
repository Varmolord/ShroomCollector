-- Rozhovor s Barkleym: nabídka úkolu, průběh a vyzvednutí odměny.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local QuestDialog = {}

local CLOSE_DISTANCE = 45
local TEXTS = {
	claim = "You did it! I knew I could count on you. Here, you've earned this.",
	progress = "Not finished yet? No hurry. I'm not going anywhere.",
}
local BUTTONS = { offer = "Accept", claim = "Take reward", progress = "Okay" }

function QuestDialog.Create(gui, action)
	local mode = nil

	local window = Theme.New("Frame", {
		Name = "QuestDialog",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(600, 216),
		BackgroundColor3 = Theme.Cream,
		Visible = false,
		Active = true,
		ZIndex = 15,
		Parent = gui,
	}, {
		Theme.Corner(18),
		Theme.Stroke(Theme.Ink, 3, true),
		Theme.Padding(20, 16),
		Theme.New("UIScale", { Name = "Scale" }),
	})
	Theme.Label({ Text = "Barkley", Font = Theme.Title, TextSize = 26, Size = UDim2.new(1, 0, 0, 30), Parent = window })
	local text = Theme.Label({
		TextSize = 17,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(1, 0, 0, 62),
		Parent = window,
	})
	local task_ = Theme.Label({
		Font = Theme.Title,
		TextSize = 20,
		Position = UDim2.fromOffset(0, 102),
		Size = UDim2.new(1, 0, 0, 26),
		Parent = window,
	})
	local reward = Theme.Label({
		TextSize = 16,
		TextColor3 = Theme.InkSoft,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, -300, 0, 46),
		Parent = window,
	})
	local confirm = Theme.Button({
		Text = "Accept",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(150, 46),
		Parent = window,
	}, Theme.Green)
	local later = Theme.Button({
		Text = "Later",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -162, 1, 0),
		Size = UDim2.fromOffset(110, 46),
		Parent = window,
	}, Theme.InkSoft)

	local function close()
		window.Visible = false
		mode = nil
	end

	confirm.Activated:Connect(function()
		if mode == "offer" or mode == "claim" then
			action("quest")
		end
		close()
	end)
	later.Activated:Connect(close)

	-- Když hráč odejde, rozhovor se zavře sám.
	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if window.Visible and root then
				local camp = WorldMap.QuestCamp
				if Vector3.new(root.Position.X - camp.X, 0, root.Position.Z - camp.Z).Magnitude > CLOSE_DISTANCE then
					close()
				end
			end
		end
	end)

	return function(info)
		mode = info.Mode
		text.Text = TEXTS[mode] or info.Text
		task_.Text = info.Task .. (mode == "offer" and "" or "  (" .. Theme.Number(info.Progress) .. " / " .. Theme.Number(info.Goal) .. ")")
		reward.Text = "Reward: " .. Theme.Number(info.Coins) .. " coins, " .. Theme.Number(info.XP) .. " XP"
		confirm.Text = BUTTONS[mode]
		later.Visible = mode ~= "progress"
		window.Visible = true
	end
end

return QuestDialog
