-- Název zóny, který se ukáže při vstupu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WorldMap = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldMap"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local ZoneBanner = {}

local SHOW_SECONDS = 2.5
local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function ZoneBanner.Create(gui)
	local level = 1
	local current = nil
	local shown = 0

	local frame = Theme.New("Frame", {
		Name = "ZoneBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.24),
		Size = UDim2.fromOffset(520, 90),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { Theme.New("UIScale", { Name = "Scale" }) })

	local parts = {}
	local function line(size, y, height)
		local label = Theme.Label({
			FontFace = Theme.Title,
			TextSize = size,
			TextColor3 = Theme.White,
			TextTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, height),
			Parent = frame,
		})
		local stroke = Theme.Stroke(Theme.Ink, 3)
		stroke.Transparency = 1
		stroke.Parent = label
		table.insert(parts, { label, stroke })
		return label
	end
	local title = line(44, 0, 52)
	local subtitle = line(22, 52, 30)

	local function fade(transparency)
		for _, pair in ipairs(parts) do
			TweenService:Create(pair[1], FADE, { TextTransparency = transparency }):Play()
			TweenService:Create(pair[2], FADE, { Transparency = transparency }):Play()
		end
	end

	local function show(zone)
		title.Text = zone.Name
		if level < zone.Level then
			subtitle.Text = "Unlocks at level " .. zone.Level
		elseif zone.ValueMultiplier > 1 then
			subtitle.Text = "Mushrooms are worth " .. zone.ValueMultiplier .. "x more"
		else
			subtitle.Text = "Pick mushrooms and sell them at the stand"
		end
		shown += 1
		Sounds.Play("ZoneEnter")
		local id = shown
		fade(0)
		task.delay(SHOW_SECONDS, function()
			if shown == id then
				fade(1)
			end
		end)
	end

	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root then
				local zone = WorldMap.ZoneAt(root.Position.X, root.Position.Z)
				if zone ~= current then
					current = zone
					if zone then
						show(zone)
					end
				end
			end
		end
	end)

	return function(state)
		level = state.Level
	end
end

return ZoneBanner
