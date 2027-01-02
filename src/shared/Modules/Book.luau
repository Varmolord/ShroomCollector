-- Seznam všech itemů ve hře je v Catalog.json: { Id, Kind, Name, Text, Image, Price }. Jméno, popis, obrázek a cena se mění jen tam.
-- Ostatní moduly (Items, Supplies, Equipment...) k itemům přidávají jen to, co umí, a zbytek si berou odsud.
-- Popis je obecný: neříká, k čemu věc je, kde se dá sehnat ani kdo ji koupí. Na to má hráč přijít sám.
local Catalog = require(script.Parent:WaitForChild("Catalog"))

local Book = { List = Catalog }

local byId = {}
for _, item in ipairs(Catalog) do
	byId[item.Id] = item
end

function Book.Get(id)
	return byId[id]
end

-- Chybějící item je chyba v datech, ať se pozná hned při spuštění.
local function need(id)
	return byId[id] or error("Catalog.json has no item " .. tostring(id))
end

function Book.Name(id)
	return need(id).Name
end

function Book.Text(id)
	return need(id).Text
end

-- Jméno doprostřed věty, třeba "You need a glass jar".
function Book.Lower(id)
	local name = need(id).Name
	return name:sub(1, 1):lower() .. name:sub(2)
end

-- Doplní do záznamu jméno, popis a případně cenu do pole price.
function Book.Fill(entry, id, price)
	local item = need(id)
	entry.Name, entry.Text = item.Name, item.Text
	if price then
		entry[price] = item.Price
	end
	return entry
end

-- Věci, které se prodávají za náhodnou cenu: Price je ta nejnižší, rozpětí zůstane stejné.
function Book.Worth(entry, id)
	local item = Book.Fill(entry, id)
	local low = need(id).Price
	entry.MaxValue = entry.MinValue > 0 and math.floor(entry.MaxValue * low / entry.MinValue + 0.5) or low
	entry.MinValue = low
	return item
end

return Book
