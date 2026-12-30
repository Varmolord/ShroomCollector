-- Shelbyho věci v rukou hráče: hodinky na obrazovce ukazují skutečný čas, kompas hledá neznámá místa,
-- dalekohled přiblíží, píšťalka přivolá odpověď od Shelbyho a lucerny svítí všem hráčům.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Hotbar = require(Modules:WaitForChild("Hotbar"))
local Landmarks = require(Modules:WaitForChild("Landmarks"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))
local Guide = require(script.Parent:WaitForChild("Guide"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Options = require(script.Parent:WaitForChild("Options"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Tools = {}

local New = Theme.New
local SPY_VIEW = 18
local DAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
local WINDS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }
local LETTERS = {
	"Dear Shelby, the soup is ready. It was ready in March. Love, Mum",
	"Dear Shelby, please stop leaving slime on my roof. Your neighbour, Bram",
	"Dear Mr. Shelby, your order of one (1) left shoe has shipped",
	"Shelby, whatever you do, never lose the key to your house. Yours, Shelby",
	"Dear Shelby, you won the snail race! The others are still running",
}

-- Světová strana ve světě hry: sever je na mapě nahoře (záporné Z).
function Tools.Wind(dx, dz)
	return WINDS[math.floor(math.deg(math.atan2(dx, -dz)) / 45 + 0.5) % 8 + 1]
end

-- Nejbližší místo, které hráč ještě nemá na mapě a smí k němu.
function Tools.Unknown(seen, level, x, z)
	local best, bestDistance = nil, math.huge
	for _, info in ipairs(Landmarks.Order) do
		local open = true
		for _, zone in ipairs(WorldMap.Zones) do
			if zone.Id == info.Zone and level < zone.Level then
				open = false
			end
		end
		if open and not info.Moving and not seen[info.Id] then
			local distance = math.sqrt((info.X - x) ^ 2 + (info.Z - z) ^ 2)
			if distance < bestDistance then
				best, bestDistance = info, distance
			end
		end
	end
	return best, bestDistance
end

-- popup(text, druh) ukáže hlášku, action(jméno, věc) pošle serveru.
function Tools.Create(gui, popup, action)
	local self = {}
	local state = nil
	local touch = UserInputService.TouchEnabled

	---------------------------------------------------------------- hodinky
	local clock = New("Frame", { Name = "Clock", Position = touch and UDim2.fromOffset(16, 124) or UDim2.fromOffset(18, 6), Size = UDim2.fromOffset(212, 72), BackgroundTransparency = 1, Visible = false, Parent = gui }, { New("UIScale", { Name = "Scale" }) })
	local plate = New("Frame", { Name = "Plate", Position = UDim2.fromOffset(34, 10), Size = UDim2.new(1, -34, 1, -16), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = clock }, { Theme.Corner(20) })
	local digits = Theme.Label({ Name = "Digits", Text = "", TextSize = 27, TextColor3 = Theme.Coin, Position = UDim2.fromOffset(46, 4), Size = UDim2.new(1, -54, 0, 30), Parent = plate })
	local date = Theme.Label({ Name = "Date", Text = "", TextSize = 14, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(46, 32), Size = UDim2.new(1, -52, 0, 18), Parent = plate })
	New("Frame", { Name = "Crown", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(37, -4), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Theme.Sets.Gold.Dark, BorderSizePixel = 0, Parent = clock }, { Theme.Corner(5) })
	local face = New("Frame", { Name = "Face", Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = Color3.fromRGB(255, 246, 226), BorderSizePixel = 0, Parent = clock }, { Theme.Corner(31), Theme.Stroke(Theme.Sets.Gold.Main, 5, true) })
	for hour = 0, 11 do
		local angle = hour / 12 * math.pi * 2
		New("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.sin(angle) * 25, 0.5, -math.cos(angle) * 25), Size = UDim2.fromOffset(hour % 3 == 0 and 4 or 2, hour % 3 == 0 and 6 or 4), Rotation = hour * 30, BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = face })
	end
	-- Rámeček se otáčí kolem středu, ručička je jen v jeho horní půlce.
	local function hand(name, length, width, color, layer)
		return New("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = layer, Parent = face }, {
			New("Frame", { Name = "Hand", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.5, 3), Size = UDim2.fromOffset(width, length), BackgroundColor3 = color, BorderSizePixel = 0 }, { Theme.Corner(2) }),
		})
	end
	local hourHand, minuteHand, secondHand = hand("Hour", 17, 5, Theme.Ink, 2), hand("Minute", 25, 4, Theme.Ink, 3), hand("Second", 26, 2, Theme.Sets.Crimson.Main, 4)

	function self.Tick()
		local on = state ~= nil and state.Inventory.LostWatch ~= nil and Options.Get("Clock")
		clock.Visible = on
		if on then
			local now = os.date("*t")
			hourHand.Rotation = (now.hour % 12 + now.min / 60) * 30
			minuteHand.Rotation = (now.min + now.sec / 60) * 6
			secondHand.Rotation = now.sec * 6
			digits.Text = string.format("%02d:%02d", now.hour, now.min)
			date.Text = DAYS[now.wday]:sub(1, 3) .. " " .. now.day .. " " .. MONTHS[now.month]
		end
	end

	---------------------------------------------------------------- použití
	local waits = {} -- [věc] = kdy půjde znovu použít (jen ty, které řeší klient)
	local spying, plainView = false, nil
	local function spy(on)
		local camera = workspace.CurrentCamera
		if on and not plainView then
			plainView = camera.FieldOfView
		end
		spying = on
		TweenService:Create(camera, TweenInfo.new(0.35), { FieldOfView = on and SPY_VIEW or plainView or 70 }):Play()
	end

	local uses = {
		LostWatch = function()
			Options.Set("Clock", not Options.Get("Clock"))
			self.Tick()
			if clock.Visible then
				Motion.PopIn(clock.Plate)
			end
		end,
		LostKey = function()
			local place = state.Seen and state.Seen.Cottage
			popup(place and "The snail on the key matches the one on the cottage roof" or "There is a tiny snail carved into it. Somewhere in Mosswood there must be a tiny door", "info")
		end,
		LostCompass = function()
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root then
				return
			end
			if root.Position.Y > 900 then
				popup("The needle just spins. Try it outside", "warn")
				return
			end
			local place, distance = Tools.Unknown(state.Seen or {}, state.Level, root.Position.X, root.Position.Z)
			if place then
				popup("Something unknown lies " .. math.max(10, math.floor(distance / 10 + 0.5) * 10) .. " m to the " .. Tools.Wind(place.X - root.Position.X, place.Z - root.Position.Z), "good")
			else
				popup("The needle rests. You know every place you can reach", "good")
			end
		end,
		LostSpyglass = function()
			spy(not spying)
			if spying then
				popup("Use the spyglass again to put it away", "info")
			end
		end,
		LostWhistle = function()
			Sounds.Play("ShelbyHello", 1.3)
			if CollectionService:GetTagged("Trader")[1] and Guide.Go("Shelby") then
				popup("Shelby heard you! Follow the arrows", "good")
			else
				popup("Nobody whistles back", "info")
			end
		end,
		LostLetter = function()
			popup(LETTERS[math.random(#LETTERS)], "info")
		end,
	}

	function self.Use(id)
		local tool = Hotbar.Tools[id]
		if not state or not tool or not state.Inventory[id] then
			return
		end
		if tool.Server then
			action("tool", id)
			return
		end
		local now = os.clock()
		if now >= (waits[id] or 0) then
			waits[id] = now + (tool.Wait or 0.3)
			uses[id]()
		end
	end

	function self.Update(newState)
		state = newState
		if spying and not state.Inventory.LostSpyglass then
			spy(false)
		end
		self.Tick()
	end

	---------------------------------------------------------------- lucerny a věci v domečku
	function self.Start()
		task.spawn(function()
			while true do
				self.Tick()
				for _, player in ipairs(Players:GetPlayers()) do
					local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					local light = root and root:FindFirstChild("LanternLight")
					if root and player:GetAttribute("Lantern") and not light then
						light = Instance.new("PointLight")
						light.Name, light.Color, light.Range, light.Brightness = "LanternLight", Color3.fromRGB(255, 206, 130), 34, 1.9
						light.Parent = root
					elseif light and not player:GetAttribute("Lantern") then
						light:Destroy()
					end
				end
				-- Co už hráč Shelbymu vzal, to na podstavci nevidí.
				for _, prompt in ipairs(CollectionService:GetTagged("LootPrompt")) do
					local taken = state and state.Loot and os.time() - (state.Loot[prompt:GetAttribute("Item")] or 0) < 4 * 3600
					if prompt.Enabled == (taken == true) then
						prompt.Enabled = not taken
						for _, item in ipairs(prompt.Parent.Parent:GetChildren()) do
							if item.Name == "Loot" then
								item.Transparency = taken and 1 or 0
							end
						end
					end
				end
				task.wait(0.5)
			end
		end)
	end

	return self
end

return Tools
