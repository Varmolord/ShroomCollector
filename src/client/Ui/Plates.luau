-- Jmenovky ve světě: houby, bossové, postavy. Kreslí je klient jen pro to, co je opravdu blízko.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MushroomData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MushroomData"))
local Challenges = require(ReplicatedStorage.Modules:WaitForChild("Challenges"))
local Variants = require(ReplicatedStorage.Modules:WaitForChild("Variants"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Traders = require(ReplicatedStorage.Modules:WaitForChild("Traders"))
local QuestGivers = require(ReplicatedStorage.Modules:WaitForChild("QuestGivers"))

local Plates = {}

local New = Theme.New
local MUSHROOM_DISTANCE = 40
local BOSS_DISTANCE = 75
local PERSON_DISTANCE = 24 -- tak daleko od postavy musí hráč být, aby viděl její jméno
local PEOPLE = {
	Merchant = { Name = "Mr. Porcini", Height = 13.4 },
	FolkNettie = { Name = "Nettie", Height = 8.4 },
	FolkBram = { Name = "Bram", Height = 8.6 },
	FolkMabel = { Name = "Mabel", Height = 8 },
	FolkFinn = { Name = "Finn", Height = 9 },
	FolkVelvet = { Name = "Velvet", Height = 9.6 },
	QuestMaster = { Name = "Barkley", Height = 8.8 },
}

-- Jmenovka nad připínáčkem. Výška v pixelech se nemění se vzdáleností, proto je dosah krátký.
function Plates.Create(adornee, width, height, distance)
	local gui = New("BillboardGui", {
		Name = "Plate",
		Size = UDim2.fromOffset(width, height),
		SizeOffset = Vector2.new(0, 0.5), -- spodní hrana sedí na připínáčku
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = distance,
		Adornee = adornee,
	})
	local column = New("Frame", { Name = "Column", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui }, { Theme.List("Vertical", 4, "Center", "Bottom") })
	return gui, column
end

function Plates.Title(column, text, size)
	return Theme.Label({ Name = "Title", LayoutOrder = 1, Text = text, TextSize = size, Outline = 2.5, Center = true, Size = UDim2.new(1, 0, 0, size + 6), Parent = column })
end

-- Jmenovka postavy: jen jméno, a jen když hráč stojí u ní. Kamera je dál než hráč, proto se měří od postavy hráče.
local persons = {} -- [gui] = místo, ke kterému patří
function Plates.Person(adornee, info)
	local gui, column = Plates.Create(adornee, 360, 40, 150)
	Plates.Title(column, info.Name, 27)
	gui.Enabled = false
	gui.Parent = adornee
	persons[gui] = adornee
	return gui
end

-- Ukáže jména lidí kolem hráče. position = kde hráč stojí, nebo nil.
function Plates.Near(position)
	for gui, place in pairs(persons) do
		if not place.Parent then
			persons[gui] = nil
		else
			gui.Enabled = position ~= nil and (place.WorldPosition - position).Magnitude < PERSON_DISTANCE
		end
	end
end

local function pin(position)
	local attachment = New("Attachment", { Name = "PlatePin", Parent = workspace.Terrain })
	attachment.WorldPosition = position
	return attachment
end

---------------------------------------------------------------- houby
local function createMushroom(model, area)
	local id = model:GetAttribute("MushroomId")
	local data = MushroomData[id]
	local variant = model:GetAttribute("Variant") or 1
	local tier, name = Variants.Get(id, variant)
	local boss, gather = model:GetAttribute("MaxHP") ~= nil, model:GetAttribute("GatherSeconds") ~= nil
	local anchor = pin(area.Position + Vector3.new(0, area.Size.Y / 2 + 0.8, 0))
	local gui, column = Plates.Create(anchor, 260, 120, (boss or gather) and BOSS_DISTANCE or MUSHROOM_DISTANCE)
	local title = Plates.Title(column, name, boss and 28 or 20)

	local refresh = function() end
	if boss then
		local _, fill, label = Theme.Bar({ LayoutOrder = 2, Size = UDim2.fromOffset(210, 30), Parent = column }, Theme.Sets.Crimson.Main, Theme.Sets.Crimson.Light, 19)
		refresh = function()
			local hp, most = model:GetAttribute("HP") or 0, model:GetAttribute("MaxHP")
			label.Text = Theme.Number(hp) .. " / " .. Theme.Number(most)
			Theme.Fill(fill, hp / most)
		end
		model:GetAttributeChangedSignal("HP"):Connect(refresh)
		local function rage()
			if model:GetAttribute("Rage") then
				title.Text, title.TextColor3 = name .. " is furious!", Theme.Sets.Crimson.Light
				Sounds.At("BossRage", area.Position)
			end
		end
		model:GetAttributeChangedSignal("Rage"):Connect(rage)
		-- Vysunuté perle uhne jmenovka nahoru, aby na ni bylo vidět.
		model:GetAttributeChangedSignal("Pearl"):Connect(function()
			gui.StudsOffsetWorldSpace = Vector3.new(0, (model:GetAttribute("Pearl") or 0) > 0 and 6 or 0, 0)
		end)
		rage()
	elseif gather then
		local bar, fill, label = Theme.Bar({ LayoutOrder = 2, Size = UDim2.fromOffset(170, 26), Parent = column }, Theme.Purple, Theme.Sets.Purple.Light, 17)
		local crowd = Theme.Pill({ LayoutOrder = 3, Parent = column }, { Text = Challenges.List[id].Hint, TextSize = 16, Height = 28 })
		refresh = function()
			local count, left = model:GetAttribute("Pickers") or 0, model:GetAttribute("SecondsLeft") or 0
			bar.Visible = (model:GetAttribute("Progress") or 0) > 0
			Theme.Fill(fill, model:GetAttribute("Progress") or 0)
			label.Text = left .. " s"
			crowd.Caption.Text = count == 0 and Challenges.List[id].Hint or (count == 1 and "1 player picking" or count .. " players picking")
		end
		for _, name in ipairs({ "Pickers", "SecondsLeft", "Progress" }) do
			model:GetAttributeChangedSignal(name):Connect(refresh)
		end
	end

	local tags = New("Frame", { Name = "Tags", LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = column }, { Theme.List("Horizontal", 5, "Center", "Center") })
	if data.Rarity == "Epic" or data.Rarity == "Legendary" then
		Theme.Pill({ LayoutOrder = 1, Parent = tags }, { Text = data.Rarity, TextSize = 15, Height = 26, Back = Theme.Rarity[data.Rarity].Main, Outline = 2, Border = true })
	end
	-- Vzácnější varianta hned napoví, že se vyplatí: jakou má šanci na lepší raritu.
	if variant > 1 then
		local set = variant == 3 and Theme.Sets.Gold or Theme.Sets.Blue
		title.TextColor3 = set.Light
		Theme.Pill({ LayoutOrder = 2, Parent = tags }, { Text = math.floor(tier.Luck * 100 + 0.5) .. "% " .. Variants.Better(id), TextSize = 15, Height = 26, Back = set.Main, Outline = 2, Border = true })
	end
	refresh()
	gui.Parent = anchor
	return anchor
end

function Plates.Start()
	local people, shown = {}, {}

	local function addPerson(model)
		local zone = model:GetAttribute("Zone")
		local trader = zone and Traders.List[zone]
		local info, origin = PEOPLE[model.Name], model:GetAttribute("Origin")
		if trader then
			info = { Name = trader.Name, Height = trader.Height }
		end
		local giver = model:GetAttribute("Giver")
		if giver and not info then
			local who = QuestGivers.Get(giver)
			info = { Name = who.Name, Height = who.Height }
		end
		if not info or not origin or people[model] then
			return
		end
		people[model] = pin(origin * Vector3.new(0, info.Height * (model:GetAttribute("Scale") or 1), 0))
		Plates.Person(people[model], info)
	end
	for _, tag in ipairs({ "Npc", "ZoneTrader", "Folk" }) do
		CollectionService:GetInstanceAddedSignal(tag):Connect(addPerson)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)
			if people[model] then
				people[model]:Destroy()
				people[model] = nil
			end
		end)
		for _, model in ipairs(CollectionService:GetTagged(tag)) do
			addPerson(model)
		end
	end

	-- Svět postavený starší verzí má u stánků ještě původní velké nápisy.
	for _, tag in ipairs({ "SellPrompt", "QuestPrompt" }) do
		local function clean(prompt)
			for _, item in ipairs(prompt.Parent and prompt.Parent:GetChildren() or {}) do
				if item:IsA("BillboardGui") then
					item:Destroy()
				end
			end
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(clean)
		for _, prompt in ipairs(CollectionService:GetTagged(tag)) do
			clean(prompt)
		end
	end

	task.spawn(function()
		while true do
			local camera = workspace.CurrentCamera.CFrame.Position
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			Plates.Near(root and root.Position)
			local near = {}
			for _, model in ipairs(CollectionService:GetTagged("Mushroom")) do
				local area = model:FindFirstChild("Area")
				local big = model:GetAttribute("MaxHP") or model:GetAttribute("GatherSeconds")
				if area and not model:GetAttribute("Gone") and (area.Position - camera).Magnitude < (big and BOSS_DISTANCE or MUSHROOM_DISTANCE) + 12 then
					near[model] = true
					shown[model] = shown[model] or createMushroom(model, area)
				end
			end
			for model, anchor in pairs(shown) do
				local area = near[model] and model:FindFirstChild("Area")
				if area and model:GetAttribute("Challenge") == "Hop" then
					anchor.WorldPosition = area.Position + Vector3.new(0, area.Size.Y / 2 + 0.8, 0)
				end
				if not near[model] then
					anchor:Destroy()
					shown[model] = nil
				end
			end
			task.wait(0.25)
		end
	end)
end

return Plates
