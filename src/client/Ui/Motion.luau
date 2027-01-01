-- Pohyb v UI: otevírání a zavírání oken, poskočení při kliknutí, postupné naskakování dlaždic a létající ikony.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Motion = {}

local OPEN = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local CLOSE = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local NOW = TweenInfo.new(0)
local FADE = TweenInfo.new(0.2)

local function tween(item, info, goal)
	TweenService:Create(item, info, goal):Play()
end

---------------------------------------------------------------- okna
-- Velikost UI podle displeje. Okna si ji pamatují, aby se k ní animace vracely.
function Motion.SetScale(item, scale)
	local ui = item:FindFirstChild("Scale")
	if ui then
		item:SetAttribute("BaseScale", scale)
		ui.Scale = scale
	end
end

function Motion.IsOpen(window)
	return window:GetAttribute("Open") == true
end

-- Okna otevřená a zavřená uvnitř run se jen vymění, bez animace. Záložky tak vypadají jako jedno okno.
local instant = false
function Motion.Swap(run)
	instant = true
	local ok, problem = pcall(run)
	instant = false
	if not ok then
		warn(problem)
	end
end

function Motion.Open(window)
	if Motion.IsOpen(window) then
		return
	end
	window:SetAttribute("Open", true)
	Sounds.Play(instant and "UiClick" or "UiOpen")
	window.Visible = true
	local rest = window:GetAttribute("RestPosition")
	if not rest then
		rest = window.Position
		window:SetAttribute("RestPosition", rest)
	end
	local base = window:GetAttribute("BaseScale") or 1
	if instant then
		-- Nulová animace zruší tu, která možná ještě běží.
		tween(window.Scale, NOW, { Scale = base })
		tween(window, NOW, { Position = rest })
		window.Scale.Scale, window.Position = base, rest
		return
	end
	window.Scale.Scale = base * 0.7
	window.Position = rest + UDim2.fromOffset(0, 60)
	tween(window.Scale, OPEN, { Scale = base })
	tween(window, OPEN, { Position = rest })
end

function Motion.Close(window)
	if not Motion.IsOpen(window) then
		return
	end
	window:SetAttribute("Open", false)
	if instant then
		window.Visible = false
		return
	end
	Sounds.Play("UiClose")
	local base = window:GetAttribute("BaseScale") or 1
	tween(window.Scale, CLOSE, { Scale = base * 0.75 })
	tween(window, CLOSE, { Position = window:GetAttribute("RestPosition") + UDim2.fromOffset(0, 40) })
	task.delay(CLOSE.Time, function()
		if not Motion.IsOpen(window) then
			window.Visible = false
			window.Scale.Scale = base
		end
	end)
end

-- Ztmavení hry pod otevřeným oknem.
function Motion.Dim(frame, on)
	if on then
		frame.Visible = true
	end
	frame:SetAttribute("On", on)
	tween(frame, FADE, { BackgroundTransparency = on and 0.5 or 1 })
	task.delay(FADE.Time, function()
		if not frame:GetAttribute("On") then
			frame.Visible = false
		end
	end)
end

---------------------------------------------------------------- drobné pohyby
local function scaleOf(item)
	local scale = item:FindFirstChild("Bump")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "Bump"
		scale.Parent = item
	end
	return scale
end

-- Poskočí a vrátí se. amount = o kolik se zvětší.
function Motion.Bump(item, amount)
	local scale = scaleOf(item)
	scale.Scale = 1 + (amount or 0.18)
	tween(scale, TweenInfo.new(0.4, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 })
end

-- Naskočí z ničeho, po případném čekání.
function Motion.PopIn(item, delay)
	local scale = scaleOf(item)
	scale.Scale = 0
	tween(scale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay or 0), { Scale = 1 })
end

-- Zavrtění do stran, když něco nejde.
function Motion.Shake(item)
	item.Rotation = 7
	tween(item, TweenInfo.new(0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 })
end

---------------------------------------------------------------- létající ikony
local flights = {}
local running = false

local function step()
	local now = os.clock()
	for index = #flights, 1, -1 do
		local flight = flights[index]
		local t = (now - flight.Start) / flight.Seconds
		if t >= 1 then
			flight.Item:Destroy()
			table.remove(flights, index)
			if flight.Done then
				flight.Done()
			end
		elseif t >= 0 then
			flight.Item.Visible = true
			-- Nejdřív se rozletí do strany, pak čím dál rychleji k cíli.
			local target = flight.Target.AbsolutePosition + flight.Target.AbsoluteSize / 2 - flight.Overlay.AbsolutePosition
			local eased = t * t
			local side = 4 * t * (1 - t)
			local place = flight.From:Lerp(target, eased) + flight.Curve * side
			flight.Item.Position = UDim2.fromOffset(place.X, place.Y)
			local size = flight.Size * (1 - 0.35 * eased)
			flight.Item.Size = UDim2.fromOffset(size, size)
			flight.Item.Rotation = flight.Turn * t
		end
	end
end

-- item letí z bodu na obrazovce do středu prvku target.
function Motion.Fly(overlay, item, from, target, seconds, delay, done)
	if not running then
		running = true
		RunService.RenderStepped:Connect(step)
	end
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Visible = false
	item.Position = UDim2.fromOffset(from.X, from.Y)
	item.Parent = overlay
	table.insert(flights, {
		Item = item,
		From = from,
		Target = target,
		Overlay = overlay,
		Size = item.Size.X.Offset,
		Seconds = seconds,
		Start = os.clock() + (delay or 0),
		Curve = Vector2.new(math.random(-90, 90), math.random(-120, 40)),
		Turn = math.random(-180, 180),
		Done = done,
	})
end

return Motion
