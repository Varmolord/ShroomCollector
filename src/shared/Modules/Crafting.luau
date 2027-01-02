-- Ruční výroba krok za krokem: postup pro každý recept a pravidla jednotlivých úkonů.
-- Pravidla jsou čistá matematika, scénu a ovládání k nim přidává Ui/CraftScene, hlídá je CraftService.
local Cooking = require(script.Parent:WaitForChild("Cooking"))
local Items = require(script.Parent:WaitForChild("Items"))
local Recipes = require(script.Parent:WaitForChild("Recipes"))

local Crafting = {}

Crafting.Tiers = { "Rough", "Good", "Great", "Masterwork" }
local LIMITS = { 0.5, 0.76, 0.92 }

-- Weight = jak moc krok rozhoduje o výsledku, Least = kolik sekund nejméně trvá.
Crafting.Kinds = {
	Add = { Weight = 0.7 },
	Grind = { Weight = 0.4 },
	Heat = { Weight = 1.6 },
	Stir = { Weight = 1.6 },
	Strike = { Weight = 2.4 },
	Stitch = { Weight = 2.4 },
	Fill = { Weight = 1.2 },
	Fit = { Weight = 0.5 },
}

---------------------------------------------------------------- postupy
local WHAT = { Pot = "into the pot", Furnace = "into the furnace", Bench = "onto the bench" }

local function add(id, count, where)
	return { Kind = "Add", Item = id, Count = math.min(3, count), To = where, Text = "Put " .. count .. "x " .. Items.Get(id).Name .. " " .. WHAT[where], Tip = "Drag it with the mouse. Pick the right one!" }
end
local function grind(id)
	return { Kind = "Grind", Item = id, Count = 6, Text = "Grind the " .. Items.Get(id).Name:lower(), Tip = "Drag it into the mortar, then tap the pestle" }
end
local function heat(seconds, low, high, text, tip)
	return { Kind = "Heat", Seconds = seconds, Low = low, High = high, Text = text, Tip = tip }
end
local function fill(what, text, tip, speed)
	return { Kind = "Fill", What = what, Low = 0.66, High = 0.84, Speed = speed, Text = text, Tip = tip }
end

-- Kuchařka: kroky z Cooking přeložené na úkony.
-- camp = u ohniště: méně kroků a místo měchu se do ohně fouká.
local function cook(meal, camp)
	local counts, plan = {}, {}
	for _, need in ipairs(meal.Items) do
		counts[need[1]] = need[2]
	end
	for _, step in ipairs(camp and meal.Camp or meal.Steps) do
		if step[1] == "Add" then
			table.insert(plan, add(step[2], counts[step[2]], "Pot"))
		elseif step[1] == "Grind" then
			table.insert(plan, grind(step[2]))
		elseif step[1] == "Boil" then
			table.insert(plan, heat(step[2], 0.52, 0.76, "Boil it for " .. step[2] .. " seconds", camp and "Hold to blow on the fire. Keep the flame in the green" or "Hold to pump the bellows. Keep the flame in the green"))
		elseif step[1] == "Stir" then
			table.insert(plan, { Kind = "Stir", Rounds = math.abs(step[2]), Way = step[2] > 0 and 1 or -1, Text = "Stir " .. math.abs(step[2]) .. "x " .. (step[2] > 0 and "to the right" or "to the left"), Tip = "Hold and draw circles, not too fast" })
		else
			table.insert(plan, fill("Pour", meal.Glass and "Fill the bottle" or "Pour it into a bowl", "Hold to pour, let go in the green", 0.34))
		end
	end
	return plan
end

local METAL = { Sword = true, Daggers = true, Hammer = true, Spear = true, Shield = true, KnightGloves = true, StonePickaxe = true, StoneAxe = true, MoonPickaxe = true, MoonAxe = true, Stirrups = true, Horseshoes = true }

-- Kovárna: kov se žhaví, kuje a kalí, měkké věci se drtí, sešívají a lepí.
local function forge(recipe)
	local base = Recipes.Info(recipe.Base)
	local first, second = recipe.Items[1], recipe.Items[2]
	local plan = {}
	if METAL[base.Type or recipe.Base] then
		plan = {
			add(first[1], first[2], "Furnace"),
			heat(5, 0.6, 0.8, "Heat it until it glows orange", "Hold to pump the bellows. Keep the heat in the green"),
			{ Kind = "Strike", Count = 7, Every = 0.95, Text = "Hammer it into shape", Tip = "Tap when the ring closes" },
			add(second[1], second[2], "Furnace"),
			heat(4, 0.64, 0.82, "Heat it once more", "Hold to pump the bellows. Keep the heat in the green"),
			{ Kind = "Strike", Count = 9, Every = 0.78, Text = "Finish the edge", Tip = "Faster now. Tap when the ring closes" },
			fill("Quench", "Quench it in water", "Hold to dip it, let go in the green", 0.4),
		}
	elseif recipe == Recipes.First or recipe.Tack then
		plan = {
			add(first[1], first[2], "Bench"),
			add(second[1], second[2], "Bench"),
			{ Kind = "Stitch", Count = recipe.Tack and 11 or 8, Every = recipe.Tack and 0.8 or 0.9, Text = "Sew it together", Tip = "Tap each stitch when the ring closes" },
		}
	else
		plan = {
			add(first[1], first[2], "Bench"),
			grind(second[1]),
			add(second[1], second[2], "Bench"),
			{ Kind = "Stitch", Count = 10, Every = 0.8, Text = "Sew it together", Tip = "Tap each stitch when the ring closes" },
			fill("Glue", "Glue it with snail slime", "Hold to pour, let go in the green", 0.38),
		}
	end
	table.insert(plan, { Kind = "Fit", Count = 3, Text = "Put the pieces together", Tip = "Drag every piece onto its shadow" })
	return plan
end

-- place = "Cook" (velký kotel ve vesnici), "Camp" (kotlík u ohniště) nebo "Forge". Vrací seznam kroků, nebo nil.
function Crafting.Plan(place, id)
	if place == "Cook" then
		local meal = Cooking.Get(id)
		return meal and id == meal.Id and cook(meal) or nil
	end
	if place == "Camp" then
		local meal = Cooking.Get(id)
		return meal and id == meal.Id and meal.Camp and cook(meal, true) or nil
	end
	local recipe = place == "Forge" and type(id) == "string" and Recipes.Get(id)
	return recipe and forge(recipe) or nil
end

-- Kolik sekund musí postup trvat i tomu nejrychlejšímu.
function Crafting.LeastSeconds(plan)
	local sum = 0
	for _, step in ipairs(plan) do
		sum += step.Kind == "Heat" and step.Seconds or step.Kind == "Stir" and step.Rounds * 0.7 or step.Every and step.Every * step.Count or 0.3
	end
	return sum * 0.9
end

---------------------------------------------------------------- známky
-- marks = známka 0 až 1 za každý krok.
function Crafting.Score(plan, marks)
	local sum, weight = 0, 0
	for index, step in ipairs(plan) do
		local value = Crafting.Kinds[step.Kind].Weight
		sum += math.clamp(marks[index] or 0, 0, 1) * value
		weight += value
	end
	return sum / weight
end

function Crafting.Tier(score)
	for index, limit in ipairs(LIMITS) do
		if score < limit then
			return index
		end
	end
	return #LIMITS + 1
end

---------------------------------------------------------------- úkony
-- Oheň: měch ho rozdmýchá, sám vychládá. Hotovo je, až se v zeleném udrží dost dlouho.
function Crafting.HeatStart()
	return { Heat = 0.15, Good = 0, Time = 0 }
end

function Crafting.HeatStep(state, step, dt, pumping)
	-- Rozdmýchaný oheň má setrvačnost, takže se musí přestat trochu dřív.
	state.Speed = (state.Speed or 0) + ((pumping and 0.5 or -0.24) - (state.Speed or 0)) * math.min(1, dt * 5)
	state.Heat = math.clamp(state.Heat + state.Speed * dt, 0, 1)
	local inside = state.Heat >= step.Low and state.Heat <= step.High
	state.Seen = state.Seen or inside
	if inside then
		state.Good += dt
	end
	if state.Seen then
		state.Time += dt
	end
	if state.Seen and not inside then
		local side = state.Heat > step.High and "Hot" or "Cold"
		state[side] = (state[side] or 0) + dt
	end
	state.Inside = inside
	if state.Good >= step.Seconds then
		-- Chvilka mimo se odpouští.
		return math.clamp(step.Seconds * 1.12 / state.Time, 0, 1)
	end
	return nil
end

-- Míchání: turn = o kolik radiánů se vařečka pohnula (kladně doprava).
Crafting.StirSpeed = { 2.6, 9.5 } -- radiánů za sekundu, rychleji už to šplouchá
function Crafting.StirStart()
	return { Turned = 0, Good = 0, Time = 0, Speed = 0 }
end

function Crafting.StirStep(state, step, dt, turn)
	turn *= step.Way
	state.Speed += (turn / dt - state.Speed) * math.min(1, dt * 7)
	if math.abs(state.Speed) < 0.4 then
		return nil -- nemíchá, nic se neděje
	end
	state.Time += dt
	state.Turned = math.max(0, state.Turned + turn)
	state.Fast, state.Slow = state.Speed > Crafting.StirSpeed[2], state.Speed < Crafting.StirSpeed[1]
	if not state.Fast and not state.Slow then
		state.Good += dt
	else
		local side = state.Fast and "TooFast" or "TooSlow"
		state[side] = (state[side] or 0) + dt
	end
	if state.Turned >= step.Rounds * math.pi * 2 then
		return math.clamp(state.Good / state.Time * 1.15, 0, 1)
	end
	return nil
end

-- Rány do rytmu: každý kroužek se zavře ve svůj čas. Vrací známku jedné rány podle toho, o kolik sekund hráč minul.
Crafting.RingSeconds = 0.85 -- jak dlouho se kroužek zavírá
function Crafting.HitMark(offset)
	offset = math.abs(offset)
	return offset < 0.075 and 1 or offset < 0.14 and 0.75 or offset < 0.22 and 0.4 or 0
end

function Crafting.HitTime(step, index)
	return 1.1 + (index - 1) * step.Every
end

-- Lití, kalení a lepení: drží se, dokud hladina nedojde do zeleného.
function Crafting.FillStart()
	return { Level = 0 }
end

function Crafting.FillStep(state, step, dt, holding)
	if holding then
		state.Held = true
		state.Level = math.min(1, state.Level + step.Speed * dt * (0.55 + state.Level * 0.9)) -- čím dál rychleji
	end
	if state.Level >= 1 then
		return 0.15 -- přeteklo
	elseif state.Held and not holding and state.Level >= step.Low * 0.6 then
		return Crafting.FillMark(step, state.Level)
	end
	return nil
end

function Crafting.FillMark(step, level)
	local miss = level < step.Low and step.Low - level or level > step.High and level - step.High or 0
	return math.clamp(1 - miss * 4, 0.15, 1)
end

-- Vhazování: každý omyl stojí třetinu.
function Crafting.AddMark(mistakes)
	return math.max(0, 1 - mistakes / 3)
end

---------------------------------------------------------------- hodnocení
Crafting.Flawless = 0.92 -- od téhle známky není co zlepšovat
function Crafting.Word(mark)
	return mark >= Crafting.Flawless and "Perfect" or mark >= 0.7 and "Good" or mark >= 0.4 and "Fair" or "Poor"
end

-- Proč krok nevyšel (poznámka od scény) a co s tím příště.
local ADVICE = {
	Wrong = "Read the name in the task first. One wrong piece slipped in.",
	Hot = "The fire got too hot. Let go of the bellows a little before the green ends.",
	Cold = "The fire went too cold. Pump in short bursts to stay in the green.",
	TooFast = "You stirred too fast. Make bigger, slower circles.",
	TooSlow = "You stirred too slowly. Keep the spoon moving all the time.",
	Early = "You tapped too early. Wait until the ring touches the circle.",
	Late = "You tapped too late. Press just before the ring closes.",
	Missed = "You missed some rings. Keep your eyes on the circle, not on the hammer.",
	Under = "You let go too soon. Hold until the level reaches the green.",
	Over = "You held it a bit too long. It rises faster near the top.",
	Spill = "It ran over. Let go as soon as the level enters the green.",
}
Crafting.Notes = ADVICE
local PLAIN = { Add = "Wrong", Grind = "Wrong", Heat = "Cold", Stir = "TooSlow", Strike = "Late", Stitch = "Late", Fill = "Under", Fit = "Wrong" }

-- Nejvýš count rad, začíná se tím, co pokazilo výsledek nejvíc. Každá rada je tam jen jednou.
function Crafting.Advice(plan, marks, notes, count)
	local list, used, out = {}, {}, {}
	for index, step in ipairs(plan) do
		local mark = math.clamp(marks[index] or 0, 0, 1)
		if mark < Crafting.Flawless then
			table.insert(list, { Index = index, Loss = (1 - mark) * Crafting.Kinds[step.Kind].Weight, Note = ADVICE[notes[index]] and notes[index] or PLAIN[step.Kind] })
		end
	end
	table.sort(list, function(a, b)
		return a.Loss > b.Loss or a.Loss == b.Loss and a.Index < b.Index
	end)
	for _, item in ipairs(list) do
		if not used[item.Note] and #out < (count or 2) then
			used[item.Note] = true
			table.insert(out, { Index = item.Index, Text = ADVICE[item.Note] })
		end
	end
	return out
end

-- Kolik procent je potřeba na další stupeň, nebo nil.
function Crafting.NextTier(tier)
	return LIMITS[tier] and math.floor(LIMITS[tier] * 100 + 0.5) or nil
end

return Crafting
