-- Nastavení, která si hráč mění v menu. Server hlídá, co se smí uložit, klient podle nich hru přizpůsobí.
local Settings = {}

Settings.Steps = 10 -- posuvníky mají 0 až 10 dílků

Settings.List = {
	{ Id = "Music", Name = "Music", Kind = "Slider", Default = 7, Icon = "IconBook" },
	{ Id = "Sounds", Name = "Sounds", Kind = "Slider", Default = 10, Icon = "Coin" },
	{ Id = "Smart", Name = "Smart interface", Kind = "Switch", Default = true, Text = "Hides the bottom bar while you walk, shows it when you fight" },
	{ Id = "Shake", Name = "Camera shake", Kind = "Switch", Default = true, Text = "The screen shakes when a boss slams the ground" },
	{ Id = "Sparkles", Name = "Mushroom effects", Kind = "Switch", Default = true, Text = "Turn off on slower phones and computers" },
	{ Id = "TapRun", Name = "Tap to run", Kind = "Switch", Default = false, Text = "Press run once instead of holding it" },
	{ Id = "Clock", Kind = "Switch", Default = false, Hidden = true }, -- zapnuté Shelbyho hodinky
}

local byId = {}
for _, info in ipairs(Settings.List) do
	byId[info.Id] = info
end

-- Vrátí hodnotu, která se smí uložit, nebo nil.
function Settings.Clean(id, value)
	local info = type(id) == "string" and byId[id]
	if not info then
		return nil
	elseif info.Kind == "Switch" then
		if type(value) == "boolean" then
			return value
		end
		return nil
	elseif type(value) ~= "number" or value ~= value then
		return nil
	end
	return math.clamp(math.floor(value + 0.5), 0, Settings.Steps)
end

function Settings.Get(saved, id)
	local value = saved and saved[id]
	if value == nil then
		return byId[id].Default
	end
	return value
end

return Settings
