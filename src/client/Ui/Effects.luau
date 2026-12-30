-- Hlášky na obrazovce, plovoucí čísla, otřes bosse a duhové klobouky.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Creatures = require(script.Parent:WaitForChild("Creatures"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Trees = require(script.Parent:WaitForChild("Trees"))

local Effects = {}

local MAX_POPUPS = 4
local POPUP_SECONDS = 3
local COLORS = { good = Theme.Green, warn = Theme.Red, info = Theme.Ink }

function Effects.CreatePopups(gui)
	local stack = Theme.New("Frame", {
		Name = "Popups",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.86),
		Size = UDim2.fromOffset(520, 200),
		BackgroundTransparency = 1,
		ZIndex = 20,
		Parent = gui,
	}, {
		Theme.New("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
		}),
		Theme.New("UIScale", { Name = "Scale" }),
	})
	local counter = 0
	local active = {}

	return function(text, kind)
		counter += 1
		local label = Theme.Label({
			LayoutOrder = counter,
			Text = text,
			Font = Theme.Title,
			TextSize = 20,
			TextColor3 = Theme.White,
			TextTruncate = Enum.TextTruncate.None,
			BackgroundTransparency = 0,
			BackgroundColor3 = COLORS[kind] or Theme.Ink,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 38),
			ZIndex = 20,
			Parent = stack,
		})
		Theme.Corner(12).Parent = label
		Theme.Padding(16, 0).Parent = label
		table.insert(active, label)
		if #active > MAX_POPUPS then
			table.remove(active, 1):Destroy()
		end
		task.delay(POPUP_SECONDS, function()
			local index = table.find(active, label)
			if index then
				table.remove(active, index)
				label:Destroy()
			end
		end)
	end
end

local function floatText(position, text, color, size)
	local anchor = Instance.new("Attachment")
	anchor.Parent = workspace.Terrain
	anchor.WorldPosition = position + Vector3.new(math.random() * 2 - 1, 2, math.random() * 2 - 1)
	local label = Theme.Label({
		Text = text,
		Font = Theme.Title,
		TextColor3 = color,
		TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
	})
	local stroke = Theme.Stroke(Theme.Ink, 2)
	stroke.Parent = label
	Theme.New("BillboardGui", {
		Size = UDim2.fromOffset(160, 50),
		AlwaysOnTop = true,
		MaxDistance = 120,
		Adornee = anchor,
		Parent = anchor,
	}, { label })

	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(anchor, info, { WorldPosition = anchor.WorldPosition + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, info, { Transparency = 1 }):Play()
	task.delay(1, function()
		anchor:Destroy()
	end)
end

-- Původní poloha dílů, aby se boss při rychlém klikání postupně neposouval.
local restCFrames = setmetatable({}, { __mode = "k" })

local function shake(model)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("MeshPart") then
			restCFrames[part] = restCFrames[part] or part.CFrame
			part.CFrame = restCFrames[part] * CFrame.new(math.random() * 0.6 - 0.3, 0, math.random() * 0.6 - 0.3)
			TweenService:Create(part, TweenInfo.new(0.12), { CFrame = restCFrames[part] }):Play()
		end
	end
end

function Effects.Play(kind, info)
	if kind == "Hit" then
		-- Se streamováním světa nemusí být vzdálený boss u hráče načtený.
		if not info.Model or not info.Model.PrimaryPart then
			return
		end
		shake(info.Model)
		local sparks = info.Model.PrimaryPart:FindFirstChild("Click")
		if sparks then
			sparks:Emit(math.min(info.Damage, 15))
		end
		if info.By == Players.LocalPlayer then
			floatText(
				info.Position,
				info.Crit and ("CRIT " .. info.Damage) or tostring(info.Damage),
				info.Crit and Theme.Gold or Theme.White,
				info.Crit and 34 or 26
			)
		end
	elseif kind == "EnemyHit" then
		if info.By == Players.LocalPlayer then
			floatText(
				info.Position,
				info.Crit and ("CRIT " .. info.Damage) or tostring(info.Damage),
				info.Crit and Theme.Gold or Theme.White,
				info.Crit and 34 or 26
			)
		end
	elseif kind == "Hurt" then
		floatText(info.Position, "-" .. info.Damage, Theme.Red, 28)
	elseif kind == "Throw" then
		Creatures.Throw(info)
	elseif kind == "FruitFall" then
		Trees.Fall(info)
	elseif kind == "Collect" then
		floatText(info.Position, "+1  (" .. info.Value .. " coins)", Theme.White, 24)
		local sound = ReplicatedStorage.Assets.Sounds:FindFirstChild("Collect")
		if sound then
			SoundService:PlayLocalSound(sound)
		end
	end
end

function Effects.StartRainbow()
	RunService.Heartbeat:Connect(function()
		local color = Color3.fromHSV(os.clock() * 0.25 % 1, 0.75, 1)
		for _, model in ipairs(CollectionService:GetTagged("RainbowMushroom")) do
			local cap = model:FindFirstChild("Cap", true)
			if cap then
				cap.Color = color
			end
		end
	end)
end

-- Obchodníci a zadavatel úkolů se jemně pohupují, aby nepůsobili jako sochy.
function Effects.StartNpcs()
	local rest = setmetatable({}, { __mode = "k" })
	RunService.Heartbeat:Connect(function()
		local camera = workspace.CurrentCamera.CFrame.Position
		for index, model in ipairs(CollectionService:GetTagged("Npc")) do
			if model.PrimaryPart then
				rest[model] = rest[model] or model:GetPivot()
				if (rest[model].Position - camera).Magnitude < 90 then
					local phase = os.clock() * 1.8 + index
					model:PivotTo(rest[model] * CFrame.new(0, math.sin(phase) * 0.06, 0) * CFrame.Angles(0, math.sin(phase * 0.4) * 0.05, math.sin(phase * 0.5) * 0.02))
				end
			end
		end
	end)
end

return Effects
