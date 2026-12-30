-- Vlastní vzhled nápověd "stiskni E". Funguje i pro dotyk a ovladač.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Items = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("Items"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Prompts = {}

local New = Theme.New
local GAMEPAD = { ButtonX = "X", ButtonY = "Y", ButtonA = "A", ButtonB = "B" }

local state = nil

function Prompts.Update(newState)
	state = newState
end

local function sellValue()
	local value = 0
	for id, entry in pairs(state and state.Inventory or {}) do
		if Items.IsMushroom(id) then
			value += entry.Value
		end
	end
	return math.floor(value * (state and state.SellMultiplier or 1) + 0.5)
end

function Prompts.Draw(prompt, inputType)
	local gui = New("BillboardGui", { Name = "Prompt", Size = UDim2.fromOffset(420, 62), AlwaysOnTop = true, LightInfluence = 0, Active = true, ResetOnSpawn = false, Adornee = prompt.Parent })
	local holder = New("Frame", { Name = "Holder", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui }, { Theme.List("Horizontal", 0, "Center", "Center") })
	local pill = New("TextButton", { Name = "Pill", Text = "", AutoButtonColor = false, BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 58), Parent = holder }, {
		Theme.Corner(29),
		Theme.List("Horizontal", 11, "Left", "Center"),
		New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 20) }),
	})
	-- Klávesa: při držení se zespodu plní zelenou.
	local key = New("Frame", { Name = "Key", LayoutOrder = 1, Size = UDim2.fromOffset(42, 42), BackgroundColor3 = Color3.fromRGB(185, 203, 196), BorderSizePixel = 0, Parent = pill }, {
		Theme.Corner(12),
		New("Frame", { Name = "Top", Size = UDim2.new(1, 0, 1, -5), BackgroundColor3 = Theme.White, BorderSizePixel = 0 }, { Theme.Corner(12) }),
	})
	local fill = New("Frame", { Name = "Hold", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -5), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Theme.Sets.Green.Light, BorderSizePixel = 0, ZIndex = 2, Parent = key }, { Theme.Corner(12) })
	local caption = prompt.KeyboardKeyCode.Name
	if inputType == Enum.ProximityPromptInputType.Touch then
		caption = "Tap"
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		caption = GAMEPAD[prompt.GamepadKeyCode.Name] or "X"
	end
	Theme.Label({ Text = caption, TextColor3 = Theme.Ink, TextSize = #caption > 1 and 17 or 25, Center = true, Size = UDim2.new(1, 0, 1, -5), ZIndex = 3, Parent = key })
	Theme.Label({ Name = "Action", LayoutOrder = 2, Text = prompt.ActionText, TextSize = 21, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = pill })
	if CollectionService:HasTag(prompt, "SellPrompt") and sellValue() > 0 then
		Theme.Pill({ LayoutOrder = 3, Parent = pill }, { Icon = "Coin", Text = Theme.Number(sellValue()), TextSize = 21, Height = 40, Color = Theme.Coin })
	end
	return gui, pill, fill
end

function Prompts.Start()
	-- Všechny nápovědy ve hře se přepnou na vlastní vzhled, i ty, které se teprve objeví.
	local function restyle(item)
		if item:IsA("ProximityPrompt") then
			item.Style = Enum.ProximityPromptStyle.Custom
		end
	end
	workspace.DescendantAdded:Connect(restyle)
	for _, item in ipairs(workspace:GetDescendants()) do
		restyle(item)
	end

	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
			return
		end
		local gui, pill, fill = Prompts.Draw(prompt, inputType)
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

		pill.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				prompt:InputHoldBegin()
				local ended
				ended = UserInputService.InputEnded:Connect(function(other)
					if other == input then
						ended:Disconnect()
						prompt:InputHoldEnd()
					end
				end)
			end
		end)
		local connections = {
			prompt.PromptButtonHoldBegan:Connect(function()
				TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.new(1, 0, 1, -5) }):Play()
			end),
			prompt.PromptButtonHoldEnded:Connect(function()
				TweenService:Create(fill, TweenInfo.new(0.12), { Size = UDim2.new(1, 0, 0, 0) }):Play()
			end),
		}
		prompt.PromptHidden:Wait()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		gui:Destroy()
	end)
end

return Prompts
