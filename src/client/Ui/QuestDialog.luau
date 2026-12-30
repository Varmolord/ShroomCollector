-- Rozhovor se zadavatelem úkolů: nabídka úkolu, průběh a vyzvednutí odměny.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local QuestGivers = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("QuestGivers"))
local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local QuestDialog = {}

local New = Theme.New
local CLOSE_DISTANCE = 45
local TEXTS = {
	claim = "You did it! I knew I could count on you. Here, you've earned this.",
	progress = "Not finished yet? No hurry. I'm not going anywhere.",
}
local BUTTONS = { offer = "Accept", claim = "Take reward", progress = "Okay", busy = "Keep it" }

function QuestDialog.Create(gui, action, onToggle)
	local mode, speech, talking = nil, 0, "Forest"

	local window = New("Frame", {
		Name = "QuestDialog",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(900, 276),
		BackgroundTransparency = 1,
		Visible = false,
		Active = true,
		ZIndex = 15,
		Parent = gui,
	}, { New("UIScale", { Name = "Scale" }) })
	local base = Theme.Block({ Name = "Base", Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 208), Parent = window }, Theme.Sets.Panel, 32, 8, 4)
	local tag = Theme.Block({ Name = "Tag", Position = UDim2.fromOffset(34, 0), Size = UDim2.fromOffset(156, 54), ZIndex = 3, Parent = window }, Theme.Sets.Teal, 20, 6, 4)
	local nameLabel = Theme.Label({ Name = "Speaker", Text = "Barkley", TextSize = 30, Outline = 3, Center = true, Size = UDim2.new(1, 0, 1, -6), Parent = tag })
	local text = Theme.Text({ Name = "Text", Text = "", TextSize = 20, TextColor3 = Theme.White, Position = UDim2.fromOffset(34, 38), Size = UDim2.new(1, -68, 0, 64), Parent = base })
	local slot = Theme.Block({ Name = "Target", Position = UDim2.fromOffset(32, 112), Size = UDim2.fromOffset(62, 62), Parent = base }, Theme.Sets.Blue, 18, 6)
	local task_ = Theme.Label({ Name = "Task", Text = "", TextSize = 21, TextWrapped = true, Position = UDim2.fromOffset(108, 110), Size = UDim2.fromOffset(230, 64), Parent = base })
	local rewards = New("Frame", { Name = "Rewards", BackgroundTransparency = 1, Position = UDim2.fromOffset(346, 118), Size = UDim2.fromOffset(500, 48), Parent = base }, { Theme.List("Horizontal", 10, "Left", "Center") })
	local buttons = New("Frame", { Name = "Buttons", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -26, 1, 0), Size = UDim2.fromOffset(460, 68), ZIndex = 3, Parent = window }, { Theme.List("Horizontal", 14, "Right", "Center") })

	local function close()
		if not Motion.IsOpen(window) then
			return
		end
		Motion.Close(window)
		mode = nil
		if onToggle then
			onToggle(nil)
		end
	end

	-- Když hráč odejde, rozhovor se zavře sám.
	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if window.Visible and root then
				local camp = WorldMap.Givers[talking]
				if Vector3.new(root.Position.X - camp.X, 0, root.Position.Z - camp.Z).Magnitude > CLOSE_DISTANCE then
					close()
				end
			end
		end
	end)

	local function clear(holder)
		for _, child in ipairs(holder:GetChildren()) do
			if child:IsA("GuiObject") and child.Name ~= "Light" and child.Name ~= "Main" then
				child:Destroy()
			end
		end
	end

	return function(info)
		mode = info.Mode
		talking = info.Talking or "Forest"
		local speaker, owner = QuestGivers.Get(talking), QuestGivers.Get(info.Giver or "Forest")
		nameLabel.Text = speaker.Name
		tag.Size = UDim2.fromOffset(math.max(156, #speaker.Name * 17 + 44), 54)
		Theme.Paint(tag, Theme.Sets[speaker.Set])
		-- Text se vypisuje postupně, jako když mluví.
		text.Text = mode == "busy" and ("You're still helping " .. owner.Name .. ". One thing at a time! Finish that first, or drop it and come talk to me.") or TEXTS[mode] or info.Text
		text.MaxVisibleGraphemes = 0
		speech += 1
		local id = speech
		task.spawn(function()
			for count = 1, #text.Text, 2 do
				if speech ~= id then
					return
				end
				text.MaxVisibleGraphemes = count
				if count % 6 == 1 then
					Sounds.Play("TalkBarkley", speaker.Pitch * Sounds.Vary(0.12))
				end
				task.wait(0.025)
			end
			text.MaxVisibleGraphemes = -1
		end)
		task_.Text = info.Task .. (mode == "offer" and "" or " (" .. Theme.Number(info.Progress) .. " / " .. Theme.Number(info.Goal) .. ")")
		clear(slot)
		clear(rewards)
		clear(buttons)
		Hud.QuestIcon(info, { Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(54, 54), Parent = slot })
		Theme.Label({ LayoutOrder = 1, Text = "Reward", TextSize = 18, TextColor3 = Theme.Muted, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = rewards })
		Theme.Pill({ LayoutOrder = 2, Parent = rewards }, { Icon = "Coin", Text = Theme.Number(info.Coins), TextSize = 22, Height = 46, Color = Theme.Coin })
		Theme.Pill({ LayoutOrder = 3, Parent = rewards }, { Icon = "IconStar", Text = Theme.Number(info.XP) .. " XP", TextSize = 22, Height = 46 })
		-- Rozpracovaný sběr jde odevzdávat po částech.
		local handing = mode == "progress" and (info.Ready or 0) > 0
		if handing then
			text.Text = "Oh, you have some with you! I can take those now, so your backpack gets lighter."
		end
		if mode == "busy" then
			Theme.Button({ Name = "Drop", LayoutOrder = 1, Size = UDim2.fromOffset(190, 66), Parent = buttons }, Theme.Sets.Crimson, { Text = "Drop quest", TextSize = 24, Radius = 20 }, function()
				action("dropQuest")
				close()
			end)
		elseif mode ~= "progress" or handing then
			Theme.Button({ Name = "Later", LayoutOrder = 1, Size = UDim2.fromOffset(150, 66), Parent = buttons }, Theme.Sets.Grey, { Text = "Later", TextSize = 26, Radius = 20 }, close)
		end
		Theme.Button({ Name = "Confirm", LayoutOrder = 2, Size = UDim2.fromOffset(220, 66), Parent = buttons }, Theme.Sets.Green, { Text = handing and ("Hand over " .. info.Ready) or BUTTONS[mode], TextSize = handing and 24 or 28, Radius = 20 }, function()
			if mode == "offer" or mode == "claim" or handing then
				Sounds.Play(mode == "claim" and "QuestDone" or "QuestAccept")
				action("quest", talking)
			end
			close()
		end)
		Motion.Open(window)
		if onToggle then
			onToggle("Quest")
		end
	end, close
end

return QuestDialog
