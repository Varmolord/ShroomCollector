-- Nastavení hráče na klientovi: drží hodnoty, dá vědět ostatním a po chvíli je pošle serveru k uložení.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Settings"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Options = {}

local SAVE_DELAY = 0.8 -- při posouvání hlasitosti se neposílá každý dílek zvlášť
local RETRIES = 4
local values = {}
local pending = {}
local loaded = false
local listeners = {}

function Options.Get(id)
	return Settings.Get(values, id)
end

local function apply()
	Sounds.SetVolume(Options.Get("Sounds") / Settings.Steps, Options.Get("Music") / Settings.Steps)
	Players.LocalPlayer:SetAttribute("TapRun", Options.Get("TapRun")) -- čte ho ShiftSprint
	for _, listener in ipairs(listeners) do
		listener()
	end
end

function Options.Changed(listener)
	table.insert(listeners, listener)
end

function Options.Set(id, value)
	value = Settings.Clean(id, value)
	if value == nil or value == Options.Get(id) then
		return
	end
	values[id] = value
	apply()
	local mark = {}
	pending[id] = mark
	task.delay(SAVE_DELAY, function()
		-- Server bere jen jednu zprávu za chvilku, odmítnutá se pošle znovu.
		for _ = 1, RETRIES do
			if pending[id] ~= mark or ReplicatedStorage.Remotes.Action:InvokeServer("setting", { Id = id, Value = value }) then
				return
			end
			task.wait(0.25)
		end
	end)
end

-- Uložené hodnoty přijdou se stavem hráče. Platí jen první, dál už rozhoduje menu.
function Options.Load(saved)
	if loaded then
		return
	end
	loaded = true
	for id, value in pairs(saved or {}) do
		if not pending[id] then
			values[id] = Settings.Clean(id, value)
		end
	end
	apply()
end

return Options
