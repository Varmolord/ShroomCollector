-- Co je zrovna na obrazovce. Při scénách (výroba, házení kamínku, zámek, kašna, žebříček) zmizí celé herní UI, zůstane jen to, co scéna potřebuje.
-- V hospodě je klid: zůstanou jen mince a lišta se ukáže, až když si hráč zmáčkne číslo slotu.
-- Při obyčejném hraní se spodní lišta řídí tím, co hráč dělá: při chůzi se schová, v boji, při zastavení nebo po použití se vrátí.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Tavern = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("Tavern"))

local Focus = {}

local FOE = 46 -- nepřítel takhle blízko lištu ukáže
local WALK, STAND = 1.1, 1.4 -- jak dlouho musí hráč jít, než lišta zmizí, a stát, než se vrátí
local KEYS = { One = true, Two = true, Three = true, Four = true, Five = true, Six = true, Seven = true, Eight = true, Nine = true, Q = true, E = true, R = true, G = true, DPadUp = true, DPadRight = true, ButtonR1 = true }
local DIGITS = { One = true, Two = true, Three = true, Four = true, Five = true, Six = true, Seven = true, Eight = true, Nine = true, DPadRight = true, DPadLeft = true }
local PICKED = 4 -- jak dlouho lišta v hospodě po zmáčknutí čísla zůstane

---------------------------------------------------------------- scény
local sources, count = {}, 0
local main, chat = nil, true

-- Scéna source začala (on) nebo skončila.
function Focus.Set(source, on)
	on = on and true or nil
	if sources[source] == on then
		return
	end
	sources[source] = on
	count += on and 1 or -1
	local clean = count > 0
	if main then
		main.Enabled = not clean
	end
	ProximityPromptService.Enabled = not clean
	if chat == clean then
		chat = not clean
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, chat)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, chat)
		end)
	end
end

-- Běží nějaká scéna? except = kromě téhle.
function Focus.Busy(except)
	return count - (except and sources[except] and 1 or 0) > 0
end

-- Je herní UI pryč kvůli hlavnímu menu (ne kvůli scéně)?
function Focus.Covered()
	return main ~= nil and not main.Enabled and count == 0
end

---------------------------------------------------------------- klid v hospodě
-- Co z HUDu se odloží stranou. Odložené části dál žijí (kód je normálně mění), jen leží ve vypnutém ScreenGui.
local PARKED = { "MiniMap", "Quest", "QuestTab", "Vitals" }
local shelf, parked = nil, {}
Focus.Calm = false

-- on = hráč je v hospodě. hide(on) schová kouzla.
function Focus.Quiet(gui, on, hide)
	if Focus.Calm == on then
		return
	end
	Focus.Calm = on
	hide(on)
	if not on then
		for item, home in pairs(parked) do
			item.Parent = home
		end
		parked = {}
		return
	end
	if not shelf then
		shelf = Instance.new("ScreenGui")
		shelf.Name, shelf.Enabled, shelf.ResetOnSpawn = "HudShelf", false, false
		shelf.Parent = gui.Parent
	end
	local function park(item)
		if item then
			parked[item] = item.Parent
			item.Parent = shelf
		end
	end
	for _, name in ipairs(PARKED) do
		park(gui:FindFirstChild(name))
	end
	-- Ze sloupce s tlačítky zůstane jen váček s mincemi. Zkratky fungují dál.
	-- Na dotyku klávesy nejsou, tam tlačítka zůstanou.
	local column = not UserInputService.TouchEnabled and gui:FindFirstChild("Hud")
	for _, item in ipairs(column and column:GetChildren() or {}) do
		if item:IsA("GuiObject") and item.Name ~= "Purse" then
			park(item)
		end
	end
end

---------------------------------------------------------------- lišta podle toho, co hráč dělá
-- Má být lišta vidět? see = { Smart, Foe = vzdálenost nepřítele, Moving = jak dlouho jde, Still = jak dlouho stojí, Awake = kolik sekund ještě drží probuzená, Hurt, Window, Pointer, Calm = je v hospodě, Picked = kolik sekund ještě platí zmáčknuté číslo }.
function Focus.Wants(see, shown)
	if see.Calm then
		return see.Window or see.Touch or see.Picked > 0
	elseif not see.Smart or see.Window or see.Hurt or see.Pointer or see.Awake > 0 or see.Foe < FOE then
		return true
	elseif see.Still >= STAND then
		return true
	elseif see.Moving >= WALK then
		return false
	end
	return shown
end

local awake, picked = 0, 0
-- Něco se stalo a hráč by měl lištu vidět (zásah, nový kus, level, použití slotu).
function Focus.Wake(seconds)
	awake = math.max(awake, os.clock() + (seconds or 4))
end

-- info = { Smart = je zapnuté v nastavení?, Window = otevřené okno nebo tutoriál?, Hud, Hide = schová kouzla, Moved(shown) = lišta vyjela nebo zajela }.
function Focus.Watch(gui, info)
	main = gui
	local still, moving, shown, nextFoe, foe = os.clock(), 0, true, 0, math.huge
	UserInputService.InputBegan:Connect(function(input)
		if KEYS[input.KeyCode.Name] then
			Focus.Wake(4)
		end
		if DIGITS[input.KeyCode.Name] then
			picked = os.clock() + PICKED
		end
	end)
	local function tick()
		local now = os.clock()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.MoveDirection.Magnitude > 0.1 then
			moving = moving > 0 and moving or now
			still = now
		else
			moving = 0
		end
		if now > nextFoe then
			nextFoe, foe = now + 0.3, math.huge
			for _, body in ipairs(root and CollectionService:GetTagged("Enemy") or {}) do
				local part = body:IsA("BasePart") and body or body:IsA("Model") and body.PrimaryPart
				if part and (body:GetAttribute("HP") or 1) > 0 then
					foe = math.min(foe, (part.Position - root.Position).Magnitude)
				end
			end
		end
		local calm = Focus.Calm
		if info.Hide then
			Focus.Quiet(gui, root ~= nil and Tavern.Within(root.Position) ~= nil, info.Hide)
		end
		local view = workspace.CurrentCamera.ViewportSize
		local pointer = UserInputService.MouseEnabled and UserInputService:GetMouseLocation() or nil
		local wanted = Focus.Wants({
			Smart = info.Smart(),
			Window = info.Window(),
			Hurt = info.Hud.Hurt ~= nil and now - info.Hud.Hurt < 8,
			Calm = Focus.Calm,
			Touch = UserInputService.TouchEnabled,
			Picked = picked - now,
			Awake = awake - now,
			Foe = foe,
			Moving = moving > 0 and now - moving or 0,
			Still = now - still,
			Pointer = pointer ~= nil and pointer.Y > view.Y * 0.86,
		}, shown)
		if wanted ~= shown or calm ~= Focus.Calm then
			shown = wanted
			info.Hud.Tuck(not shown, Focus.Calm)
			if info.Moved then
				info.Moved(shown)
			end
		end
	end
	Focus.Tick = tick
	task.spawn(function()
		while true do
			tick()
			task.wait(0.1)
		end
	end)
end

return Focus
