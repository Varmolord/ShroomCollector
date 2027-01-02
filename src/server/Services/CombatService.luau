-- Souboj: hráč útočí zbraní směrem, kam míří. Server hlídá rychlost útoků, energii, dosah i to, co hráč dostane zpátky.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Auras = require(Modules:WaitForChild("Auras"))
local Camps = require(Modules:WaitForChild("Camps"))
local Classes = require(Modules:WaitForChild("Classes"))
local Equipment = require(Modules:WaitForChild("Equipment"))
local Pets = require(Modules:WaitForChild("Pets"))
local Progression = require(Modules:WaitForChild("Progression"))
local WeaponModels = require(Modules:WaitForChild("WeaponModels"))
local Stamina = require(Modules:WaitForChild("Stamina"))
local Materials = require(Modules:WaitForChild("Materials"))
local Stones = require(Modules:WaitForChild("Stones"))
local Tavern = require(Modules:WaitForChild("Tavern"))
local FruitModels = require(Modules:WaitForChild("FruitModels"))
local Hotbar = require(Modules:WaitForChild("Hotbar"))
local Tosses = require(Modules:WaitForChild("Tosses"))
local Weapons = require(Modules:WaitForChild("Weapons"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Economy = require(script.Parent:WaitForChild("Economy"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local CombatService = {}

local EARLY = 0.85 -- o kolik dřív smí přijít další útok, vyrovná to výkyvy sítě
local COMBO_SECONDS = 1.6 -- po jaké pauze začíná série ran znovu

local targets = {} -- [cíl] = true. Cíl = { Body, Radius, Level, Hit = function(player, damage, crit, info), Only = jediný hráč, který ho smí trefit (duel) }
local fighters = setmetatable({}, { __mode = "k" })

local function stateOf(player)
	local state = fighters[player]
	if not state then
		state = { Energy = Weapons.Energy.Most, At = 0, NextAttack = 0, NextDodge = 0, Step = 0, Last = 0, Fights = setmetatable({}, { __mode = "k" }) }
		fighters[player] = state
	end
	return state
end

-- Přihlásí něco, co se dá zbraní trefit. Vrací funkci, která to zase odhlásí.
function CombatService.Add(target)
	targets[target] = true
	return function()
		targets[target] = nil
	end
end

---------------------------------------------------------------- energie
function CombatService.EnergyOf(player)
	local state, data, now = stateOf(player), PlayerData.Get(player), os.clock()
	local most = Progression.MaxEnergy(data)
	local boost = Auras.Active(player)
	state.Energy = Stamina.After(state.Energy, most, now - state.At, boost, state.Running, state.Idle)
	state.At = now
	return state.Energy, most
end

-- Klient si doplňování i ubývání dopočítává sám (Stamina.Now), stačí mu poslat stav po každé změně.
local function tell(player, energy, most)
	stateOf(player).Energy = energy
	player:SetAttribute("Energy", energy)
	player:SetAttribute("EnergyMost", most)
	player:SetAttribute("EnergyAt", workspace:GetServerTimeNow())
end

-- Doplní část energie (odpočinek u ohně), efekty na energii ji zrychlí.
function CombatService.Refresh(player, share)
	local energy, most = CombatService.EnergyOf(player)
	if energy < most then
		local boost = Auras.Active(player)
		tell(player, math.min(most, energy + most * share * (boost and boost.Energy or 1)), most)
	end
end

function CombatService.Spend(player, amount)
	local energy, most = CombatService.EnergyOf(player)
	if energy < amount then
		return false
	end
	tell(player, energy - amount, most)
	return true
end

-- Mana na hole a jejich kouzla.
function CombatService.ManaOf(player)
	local state, now = stateOf(player), os.clock()
	local most = Progression.MaxMana(PlayerData.Get(player))
	state.Mana = Stamina.ManaAfter(state.Mana or most, most, now - (state.ManaAt or now), Auras.Active(player))
	state.ManaAt = now
	return state.Mana, most
end
function CombatService.Drain(player, amount)
	local mana, most = CombatService.ManaOf(player)
	if mana < amount then
		return false
	end
	stateOf(player).Mana = mana - amount
	player:SetAttribute("Mana", mana - amount)
	player:SetAttribute("ManaMost", most)
	player:SetAttribute("ManaAt", workspace:GetServerTimeNow())
	return true
end
-- Kouzlo zaplatí tím, čím hráč bojuje: s holí manou, jinak energií.
function CombatService.Pay(player, amount)
	if Equipment.Fighting(PlayerData.Get(player)) == "Staff" then
		return CombatService.Drain(player, amount)
	end
	return CombatService.Spend(player, amount)
end

-- Práce a máchání zbraní. Komu energie došla, ten může dál, ale vrátí se jen poloviční síla.
function CombatService.Tire(player, amount)
	local energy, most = CombatService.EnergyOf(player)
	tell(player, math.max(0, energy - amount), most)
	if energy >= amount then
		return 1
	end
	local state, now = stateOf(player), os.clock()
	if now > (state.Exhausted or 0) then
		state.Exhausted = now + 45
		Economy.Popup(player, "You are exhausted and only half as strong. Rest by a campfire or in a sleeping bag", "warn")
	end
	return Stamina.Weak
end

---------------------------------------------------------------- útok
local function bodyOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root, humanoid, character
	end
	return nil
end

-- Kolik která rána udělá. Vrací poškození a jestli byla kritická.
function CombatService.Damage(data, kind, factor, level, random)
	local damage = Progression.Damage(data.Level, data) * kind.Power * factor * Weapons.Gap(data.Level, level or data.Level)
	local crit = (random or math.random)() < Progression.Crit(data)
	return math.max(1, math.floor(damage * (crit and Weapons.CritMultiplier or 1) + 0.5)), crit
end

-- Zuřivost Beastfrienda zesílí rány na pár sekund.
local function rage(player)
	return (player:GetAttribute("RageUntil") or 0) > workspace:GetServerTimeNow() and player:GetAttribute("RagePower") or 1
end

-- Stojí hráč v klidném okruhu kolem ohně nebo v hospodě? Ohniště sem dává CampService.
CombatService.Fires = {}
function CombatService.Peaceful(player)
	local root = bodyOf(player)
	return root ~= nil and (Tavern.Within(root.Position) ~= nil or player:GetAttribute("Duel") == nil and Camps.Peaceful(CombatService.Fires, root.Position))
end

local function strike(player, target, kind, factor, direction)
	local data = PlayerData.Get(player)
	if not data or not targets[target] or target.Only and target.Only ~= player or CombatService.Peaceful(player) then
		return
	end
	if not kind.Pet then
		stateOf(player).Fights[target] = os.clock()
	end
	local boost = Auras.Active(player)
	local damage, crit = CombatService.Damage(data, kind, factor * (boost and boost.Power or 1) * rage(player), target.Level)
	local dealt = target.Hit(player, damage, crit, { Push = kind.Push, Direction = direction })
	local _, humanoid = bodyOf(player)
	local leech = Equipment.Stat(data, "Leech")
	if dealt and dealt > 0 and leech > 0 and humanoid then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + dealt * leech)
	end
end

-- Smí hráč na tenhle cíl útočit? Soupeř v duelu je cíl jen pro toho druhého.
local function mayHit(target, player)
	return target.Only == nil or target.Only == player
end

-- Cíle v dosahu sečné nebo bodné zbraně od nejbližšího. player = kdo útočí.
function CombatService.Near(kind, from, direction, list, player)
	local found = {}
	for target in pairs(list or targets) do
		local position = target.Body.Position
		if mayHit(target, player) and Weapons.Reaches(kind, from, direction, position, target.Radius) then
			table.insert(found, { Target = target, Distance = (position - from).Magnitude - target.Radius })
		end
	end
	table.sort(found, function(a, b)
		return a.Distance < b.Distance
	end)
	local result = {}
	for index = 1, math.min(kind.Targets, #found) do
		result[index] = found[index].Target
	end
	return result
end

-- První cíl v dráze střely a jak je daleko.
function CombatService.First(from, direction, range, list, player)
	local best, bestDistance = nil, range
	for target in pairs(list or targets) do
		local distance = mayHit(target, player) and Weapons.Along(from, direction, target.Body.Position, target.Radius + 0.6, range)
		if distance and distance < bestDistance then
			best, bestDistance = target, distance
		end
	end
	return best, bestDistance
end

local function wallAhead(from, direction, range, character)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored = { character }
	for _, name in ipairs({ "Enemies", "Mushrooms" }) do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(ignored, folder)
		end
	end
	params.FilterDescendantsInstances = ignored
	params.IgnoreWater = true
	local hit = workspace:Raycast(from, direction * range, params)
	return hit and hit.Distance or range
end

-- drawn = jak moc byl luk natažený (0 až 1), podle toho šíp doletí.
local function shoot(player, kind, factor, from, direction, character, drawn)
	drawn = drawn or 1
	local most = Weapons.Reach(kind, drawn)
	local speed = kind.Near and kind.Speed * (0.45 + 0.55 * drawn) or kind.Speed
	local range = wallAhead(from, direction, most, character)
	local target, distance = CombatService.First(from, direction, range, nil, player)
	local spot = from + direction * distance
	-- Šíp, který nic netrefil a došla mu síla, spadne na zem.
	local fall = kind.Near and not target and range >= most and workspace:Raycast(spot, Vector3.new(0, -14, 0)) or nil
	Remotes.Effect:FireAllClients("Shot", { By = player, Kind = kind.Blast and "Staff" or "Bow", From = from, To = fall and fall.Position or spot, Drop = fall ~= nil or nil, Speed = speed, Power = factor, Hit = target ~= nil })
	task.delay(distance / speed, function()
		if not kind.Blast then
			if target then
				strike(player, target, kind, factor, direction)
			end
			return
		end
		-- Výbuch zasáhne všechno kolem místa dopadu.
		local count = 0
		for other in pairs(table.clone(targets)) do
			local offset = other.Body.Position - spot
			if count < kind.Targets and mayHit(other, player) and offset.Magnitude - other.Radius <= kind.Blast then
				count += 1
				strike(player, other, kind, factor, offset.Magnitude > 0.5 and offset.Unit or direction)
			end
		end
	end)
end

local function isDirection(value)
	return typeof(value) == "Vector3" and value.X == value.X and value.Y == value.Y and value.Z == value.Z and value.Magnitude > 0.5 and value.Magnitude < 2
end

-- Hráč začal natahovat luk.
function CombatService.Draw(player)
	stateOf(player).DrawnAt = os.clock()
end

function CombatService.Attack(player, direction)
	local data = PlayerData.Get(player)
	local root, _, character = bodyOf(player)
	if not data or not root or not isDirection(direction) or player:GetAttribute("Bubble") or player:GetAttribute("Blocking") or CombatService.Peaceful(player) then
		return false
	end
	local name, item = Equipment.Fighting(data)
	local kind, state, now = Weapons.Kinds[name], stateOf(player), os.clock()
	if now < state.NextAttack then
		return false
	end
	if kind.Mana and not CombatService.Drain(player, kind.Mana) then
		return false
	end
	local every = kind.Every / (1 + Equipment.Stat(data, "Haste"))
	local quick = 1 + Equipment.Stat(data, "Haste")
	local pulled = state.DrawnAt and now - state.DrawnAt or 0
	local drawn = kind.Charge and math.clamp(pulled * quick / kind.Charge, 0, 1) or nil
	local ready = Weapons.Ready(kind, (now - state.Last) * quick / EARLY)
	local factor = Weapons.Draw(kind, pulled * quick) * Weapons.Force(kind, ready)
	state.DrawnAt = nil
	factor *= kind.Tire and CombatService.Tire(player, Weapons.Tire(kind, drawn or ready)) or 1
	state.NextAttack = now + every * EARLY
	-- Do série se počítají jen plné rány.
	if ready > 0.85 then
		state.Step = now - state.Last < COMBO_SECONDS + math.max(every, kind.Ready or 0) and state.Step % #kind.Steps + 1 or 1
	else
		state.Step = 1
	end
	state.Last = now
	direction = direction.Unit
	Remotes.Effect:FireAllClients("Swing", { By = player, Kind = name, Step = state.Step, Seconds = Weapons.Swing(kind, every, ready), Force = ready, Base = item and item.Base })
	local step = kind.Steps[state.Step]
	task.delay(kind.Windup, function()
		local place, _, body = bodyOf(player)
		if not place or body ~= character then
			return
		end
		if kind.Speed then
			shoot(player, kind, factor * step, place.Position + Vector3.new(0, 1.2, 0) + direction * 1.5, direction, character, drawn)
			return
		end
		for index, target in ipairs(CombatService.Near(kind, place.Position, direction, nil, player)) do
			if index > 1 and ready < 0.85 then
				break -- slabý sek trefí jen toho nejbližšího
			end
			strike(player, target, kind, factor * step, direction)
			if kind.Stun then
				CombatService.Affect(target, "Stun", kind.Stun)
			end
		end
	end)
	return true
end

---------------------------------------------------------------- pro schopnosti class a pety
CombatService.IsDirection = isDirection

-- Všechno v okruhu kolem místa.
function CombatService.Around(position, radius, player)
	local found = {}
	for target in pairs(targets) do
		if mayHit(target, player) and (target.Body.Position - position).Magnitude - target.Radius <= radius then
			table.insert(found, target)
		end
	end
	return found
end

-- Všechno v pruhu před hráčem. direction je vodorovný.
function CombatService.Lane(from, direction, range, width, player)
	local found = {}
	for target in pairs(targets) do
		local offset = target.Body.Position - from
		local along = offset.X * direction.X + offset.Z * direction.Z
		local side = math.abs(offset.X * direction.Z - offset.Z * direction.X)
		if mayHit(target, player) and along > -target.Radius and along < range + target.Radius and side < width + target.Radius and math.abs(offset.Y) < 10 + target.Radius then
			table.insert(found, target)
		end
	end
	return found
end

-- Rána schopností. info = { Push, Direction nebo From }.
function CombatService.Strike(player, target, power, info)
	local away = info.From and Vector3.new(target.Body.Position.X - info.From.X, 0, target.Body.Position.Z - info.From.Z)
	local direction = info.Direction or away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, 1)
	strike(player, target, { Power = power, Push = info.Push, Pet = info.Pet }, 1, direction)
end

-- Bojuje hráč s tímhle cílem? Buď do něj nedávno bouchl, nebo dostal ránu a cíl je blízko. Podle toho pomáhají peti.
function CombatService.IsFighting(player, target)
	local root = bodyOf(player)
	if not root then
		return false
	end
	return os.clock() - (stateOf(player).Fights[target] or -math.huge) < 8 or CombatService.InFight(player, 4) and (target.Body.Position - root.Position).Magnitude < 18
end

-- Omráčí nebo zpomalí. Elity a strážci v jeskyních jsou na to moc velcí.
function CombatService.Affect(target, effect, seconds)
	if target.Affect then
		target.Affect(effect, seconds)
	end
end

-- Vystřelí jednu střelu zbraní daného druhu, i když ji hráč nedrží.
function CombatService.Fire(player, name, factor, direction)
	local root, _, character = bodyOf(player)
	if root then
		shoot(player, Weapons.Kinds[name], factor / Weapons.Kinds[name].Power, root.Position + Vector3.new(0, 1.2, 0) + direction * 1.5, direction, character)
	end
end

-- Na chvíli hráče nic nezasáhne.
function CombatService.Shelter(player, seconds)
	local state = stateOf(player)
	state.SafeUntil = math.max(state.SafeUntil or 0, os.clock() + seconds)
end

---------------------------------------------------------------- obrana
-- Hráč začal nebo přestal sprintovat. Dokud běží, energie ubývá místo toho, aby se vracela.
function CombatService.Run(player, wanted)
	local on = wanted == true and bodyOf(player) ~= nil
	local state = stateOf(player)
	if (state.Running == true) ~= on then
		local energy, most = CombatService.EnergyOf(player)
		state.Running = on
		player:SetAttribute("Running", on or nil)
		tell(player, energy, most)
	end
	return on
end

-- Skok stojí trochu energie, i když jí zbývá míň.
function CombatService.Jump(player)
	local state, now = stateOf(player), os.clock()
	if now < (state.NextJump or 0) or not bodyOf(player) then
		return false
	end
	state.NextJump = now + 0.3
	local energy, most = CombatService.EnergyOf(player)
	tell(player, math.max(0, energy - Stamina.Jump), most)
	return true
end

-- Kdo stojí a nic nedělá, tomu se velmi pomalu vrací zdraví i energie. Volá se každých seconds sekund.
local TIRED = 150 -- jak často se hráči připomene, že u ohně to jde mnohem rychleji
function CombatService.Breathe(player, seconds)
	local root, humanoid = bodyOf(player)
	local state, now = stateOf(player), os.clock()
	local energy, most = CombatService.EnergyOf(player)
	local busy = not root or humanoid.MoveDirection.Magnitude > 0.05 or state.Running or energy < (state.Breath or 0) - 0.5 or now - state.Last < Stamina.Calm or CombatService.InFight(player, Stamina.Calm)
	state.Breath = energy
	if busy then
		state.StillFrom = nil
	else
		state.StillFrom = state.StillFrom or now
	end
	local idle = state.StillFrom ~= nil and now - state.StillFrom >= Stamina.Idle.After
	if idle ~= (state.Idle == true) then
		state.Idle = idle
		player:SetAttribute("Idle", idle or nil)
		tell(player, energy, most)
	end
	if not idle then
		return false
	end
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * Stamina.Idle.Health * seconds)
	local weak = humanoid.Health < humanoid.MaxHealth * 0.6 or energy < most * 0.4
	if weak and not CombatService.Peaceful(player) and not player:GetAttribute("Sleeping") and now > (state.Remind or 0) then
		state.Remind = now + TIRED
		Economy.Popup(player, "You barely recover just standing here. Rest by a campfire or in a sleeping bag, it's much faster", "info")
	end
	return true
end

function CombatService.Dodge(player)
	local state, now = stateOf(player), os.clock()
	if not bodyOf(player) or now < state.NextDodge or player:GetAttribute("Bubble") or not CombatService.Spend(player, Weapons.Energy.Dodge) then
		return false
	end
	state.NextDodge = now + Weapons.Dodge.Every * EARLY
	state.SafeUntil = now + Weapons.Dodge.Safe
	Remotes.Effect:FireAllClients("Dodge", { By = player })
	return true
end

function CombatService.Block(player, wanted)
	local data = PlayerData.Get(player)
	local _, _, shield = Equipment.Fighting(data)
	local on = wanted == true and shield ~= nil and bodyOf(player) ~= nil
	if (player:GetAttribute("Blocking") == true) ~= on then
		player:SetAttribute("Blocking", on or nil)
	end
	return on
end

-- Zraní hráče. Úskok ránu úplně mine, štít ji ztlumí. Vrací skutečné poškození.
-- duel = rána od soupeře v duelu. Ta nezabije, a nikdo jiný hráči během duelu neublíží.
function CombatService.Hurt(player, humanoid, damage, duel)
	local data, state, now = PlayerData.Get(player), stateOf(player), os.clock()
	if not data or not duel and player:GetAttribute("Duel") ~= nil or now < (state.SafeUntil or 0) or CombatService.Peaceful(player) then
		return 0
	end
	if player:GetAttribute("Blocking") then
		if CombatService.Spend(player, Weapons.Block.Energy) then
			damage *= 1 - math.min(Weapons.Block.Most, Weapons.Block.Base + Equipment.Stat(data, "Block"))
			Remotes.Effect:FireAllClients("Blocked", { By = player })
		else
			CombatService.Block(player, false) -- na další ránu už nezbyly síly
		end
	end
	local boost = Auras.Active(player)
	local wall = (player:GetAttribute("WallUntil") or 0) > workspace:GetServerTimeNow() and player:GetAttribute("WallShare") or 0
	damage = math.max(1, math.floor(damage * (1 - (boost and boost.Guard or 0)) * (1 - Classes.Bonus(data, "Guard")) * (1 - math.min(0.3, Pets.Stat(data, "Guard"))) * (1 - wall) + 0.5))
	state.HurtAt = now
	if duel then
		damage = math.min(damage, math.max(0, humanoid.Health - 1))
	end
	humanoid:TakeDamage(damage) -- respektuje ochranu po oživení
	return damage
end

-- Dostal hráč v posledních vteřinách ránu, nebo sám útočil?
function CombatService.InFight(player, seconds)
	local state, now = stateOf(player), os.clock()
	return now - (state.HurtAt or -math.huge) < seconds
end

---------------------------------------------------------------- zbraň v ruce
-- Jak se zbraň drží: ruka, natočení ve stupních a posun v dlani.
local GRIPS = {
	Sword = { "Right", -62, 0 }, Daggers = { "Right", -66, 0 }, Hammer = { "Right", -58, 0 }, Spear = { "Right", -72, 0 }, Staff = { "Right", -14, 0 }, Bow = { "Left", -90, 0 }, Offhand = { "Left", -66, 0 },
}

local function attach(character, model, part, offset)
	for _, item in ipairs(model:GetChildren()) do
		if item:IsA("BasePart") then
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1, weld.C0 = part, item, offset * item.CFrame
			weld.Parent = item
			item.Anchored, item.Massless = false, true
		end
	end
	model.PrimaryPart = nil
	model.Parent = character
end

local function limb(character, side, modern, old)
	return character:FindFirstChild(side .. modern) or character:FindFirstChild(side .. " " .. old)
end

function CombatService.Dress(player)
	local data, character = PlayerData.Get(player), player.Character
	if not data or not character or not character.Parent or not character:FindFirstChild("HumanoidRootPart") then
		return
	end
	-- Kamínek v ruce vidí i ostatní.
	local stone, held = character:FindFirstChild("ShroomStone") or character:FindFirstChild("ShroomToss"), (Stones.Kinds[data.Hand] or Tosses.Kinds[data.Hand]) and Hotbar.Count(data, data.Hand) > 0 and data.Hand or nil
	if (stone and stone:GetAttribute("Look")) ~= held then
		if stone then
			stone:Destroy()
		end
		local hand = held and limb(character, "Right", "Hand", "Arm")
		if hand then
			local toss = Tosses.Kinds[held]
			local model = toss and FruitModels.Create(held == "Slime" and "RawSlime" or "AcornShot", 0.8) or Instance.new("Model")
			model.Name = toss and "ShroomToss" or "ShroomStone"
			model:SetAttribute("Look", held)
			if not toss then
				Materials.Pebble(held).Parent = model
			end
			attach(character, model, hand, CFrame.new(0, hand.Name:find("Arm") and -1 or -0.2, -0.25))
		end
	end
	local name, item, shield = Equipment.Fighting(data)
	for _, info in ipairs({ { "ShroomWeapon", item, name }, { "ShroomShield", shield, "Shield" }, { "ShroomOffhand", name == "Daggers" and item or nil, "Offhand" } }) do
		local model, wanted = character:FindFirstChild(info[1]), info[2] and info[2].Base .. info[2].Rarity
		if (model and model:GetAttribute("Look")) ~= wanted then
			if model then
				model:Destroy()
			end
			local grip = GRIPS[info[3]]
			local hand = grip and limb(character, grip[1], "Hand", "Arm") or info[3] == "Shield" and limb(character, "Left", "LowerArm", "Arm")
			if info[2] and hand then
				model = WeaponModels.Build(info[2].Base)
				model.Name = info[1]
				model:SetAttribute("Look", wanted)
				model:SetAttribute("Base", info[2].Base)
				model:SetAttribute("Kind", info[3])
				model:SetAttribute("Rarity", info[2].Rarity)
				if grip then
					local low = hand.Name:find("Arm") and -0.95 or -0.15
					local offset = CFrame.new(0, low, 0) * CFrame.Angles(math.rad(grip[2]), 0, 0)
					-- Stopa za čepelí (zapíná ji Ui/Fight).
					local tip = WeaponModels.Tip(info[2].Base)
					for place, height in pairs({ TrailTop = tip, TrailLow = tip * 0.35 }) do
						local old = hand:FindFirstChild(place)
						if old then
							old:Destroy()
						end
						local point = Instance.new("Attachment")
						point.Name, point.CFrame, point.Parent = place, offset * CFrame.new(0, height, 0), hand
					end
					attach(character, model, hand, offset)
				else
					attach(character, model, hand, CFrame.Angles(0, math.rad(90), 0) * CFrame.new(0, -0.1, -0.75))
				end
			end
		end
	end
end

function CombatService.Start()
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in ipairs(Players:GetPlayers()) do
				if PlayerData.Get(player) then
					CombatService.Breathe(player, 0.5)
				end
			end
		end
	end)
	Economy.OnFlush(CombatService.Dress)
	local function follow(player)
		player.CharacterAppearanceLoaded:Connect(function()
			player:SetAttribute("Blocking", nil)
			task.wait(0.2)
			CombatService.Dress(player)
			Economy.MarkDirty(player) -- i prut a ostatní, co sledují stav
		end)
	end
	Players.PlayerAdded:Connect(follow)
	for _, player in ipairs(Players:GetPlayers()) do
		follow(player)
	end
	-- Souboj má vlastní zprávu, aby ho nebrzdila pauza mezi ostatními akcemi.
	Remotes.Fight.OnServerEvent:Connect(function(player, what, value)
		if what == "Attack" then
			CombatService.Attack(player, value)
		elseif what == "Draw" then
			CombatService.Draw(player)
		elseif what == "Dodge" then
			CombatService.Dodge(player)
		elseif what == "Block" then
			CombatService.Block(player, value)
		elseif what == "Run" then
			CombatService.Run(player, value)
		elseif what == "Jump" then
			CombatService.Jump(player)
		end
	end)
end

return CombatService
