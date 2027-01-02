-- Odpočet na tlačítkách vyprodaného zboží. Když doběhne, obchod se překreslí.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stock = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Stock"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Restock = {}

function Restock.Create(refresh)
	local waiting = {}
	local self = {}

	function self.Text(back)
		return "Back in " .. Stock.Clock(back - os.time())
	end

	-- Počet kusů v rohu obrázku.
	function self.Count(slot, left)
		if left > 0 then
			Theme.Pill({ Name = "Stock", Position = UDim2.fromOffset(6, 6), ZIndex = 3, Parent = slot }, { Text = left .. " left", TextSize = 12, Height = 20 })
		end
	end

	function self.Watch(button, back)
		table.insert(waiting, { Button = button, Back = back })
	end

	function self.Clear()
		table.clear(waiting)
	end

	function self.Tick()
		for _, entry in ipairs(waiting) do
			if os.time() >= entry.Back then
				refresh()
				return
			end
			local caption = entry.Button:FindFirstChild("Caption", true)
			if caption then
				caption.Text = self.Text(entry.Back)
			end
		end
	end

	return self
end

return Restock
