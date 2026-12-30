-- Okno profesí: level, zkušenosti, co level dává a kde se profese dělá.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Professions = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Professions"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local JobPanel = {}

local New = Theme.New

function JobPanel.Create(gui, onToggle)
	local state = nil
	local window, body, side
	local function close()
		if Motion.IsOpen(window) then
			Motion.Close(window)
			onToggle(nil)
		end
	end
	window, body, side = Theme.Window(gui, { Name = "Jobs", Title = "Professions", Icon = "StonePickaxe", Set = Theme.Sets.Wood, Width = 980, Height = 520 }, close)

	local function refresh()
		if not state or not Motion.IsOpen(window) then
			return
		end
		for _, holder in ipairs({ body, side }) do
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
		local total = 0
		for index, job in ipairs(Professions.List) do
			local level, xp, need = Professions.Level(state, job.Id)
			total += level
			local card = New("Frame", { Name = job.Id, Position = UDim2.new((index - 1) % 2 * 0.5, (index - 1) % 2 * 7, 0, math.floor((index - 1) / 2) * 156), Size = UDim2.new(0.5, -7, 0, 146), BackgroundColor3 = Theme.PanelDark, BorderSizePixel = 0, Parent = body }, { Theme.Corner(24) })
			local picture = Theme.Block({ Name = "Picture", Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(104, 112), Parent = card }, Theme.Sets[job.Set], 20, 7)
			Icons.SpinOnHover(picture, Icons.Model(job.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromOffset(92, 92), Parent = picture }))
			Theme.Label({ Name = "Name", Text = job.Name, TextSize = 24, Outline = 2, Position = UDim2.fromOffset(132, 12), Size = UDim2.new(1, -230, 0, 28), Parent = card })
			Theme.Label({ Name = "Level", Text = "Level " .. level, TextSize = 21, TextColor3 = Theme.Gold, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 13), Size = UDim2.fromOffset(110, 26), Parent = card })
			local _, fill, text = Theme.Bar({ Position = UDim2.fromOffset(132, 44), Size = UDim2.new(1, -150, 0, 22), Parent = card }, Theme.Sets.Green.Main, Theme.Sets.Green.Light, 14)
			Theme.Fill(fill, level >= Professions.Max and 1 or xp / need)
			text.Text = level >= Professions.Max and "Max" or Theme.Number(xp) .. " / " .. Theme.Number(need)
			Theme.Text({ Name = "Text", Text = job.Text, TextSize = 15, TextColor3 = Theme.White, Position = UDim2.fromOffset(132, 70), Size = UDim2.new(1, -150, 0, 40), Parent = card })
			local bonus = Professions.Bonus(state, job.Id)
			local value = job.Id == "Smithing" and string.format("+%.1f ", bonus) or string.format("+%.0f%% ", bonus * 100)
			Theme.Label({ Name = "Perk", Text = value .. job.Perk, TextSize = 15, TextColor3 = Theme.Teal, Position = UDim2.fromOffset(132, 114), Size = UDim2.new(1, -150, 0, 20), Parent = card })
		end
		Theme.Pill({ Name = "Total", Parent = side }, { Text = "Total " .. total, TextSize = 22, Height = 46, Color = Theme.Gold })
	end

	return {
		Close = close,
		Toggle = function()
			if Motion.IsOpen(window) then
				close()
				return
			end
			Motion.Open(window)
			refresh()
			onToggle("Jobs")
		end,
		Update = function(newState)
			state = newState
			refresh()
		end,
	}
end

return JobPanel
