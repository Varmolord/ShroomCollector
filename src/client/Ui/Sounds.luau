-- Zvuky hry. Všechny jsou v jednom souboru (assets/ShroomSounds.ogg) nahraném na Roblox, hra z něj pouští výřezy.
-- Číslo nahraného souboru se nastavuje v Command Baru: game.SoundService:SetAttribute("Pack", 1234567890)
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Bank = require(Modules:WaitForChild("SoundBank"))
local WorldMap = require(Modules:WaitForChild("WorldMap"))

local Sounds = {}

local MAX_VOICES = 28
local HEAR_DISTANCE = 75
local FADE = 1.2 -- jak rychle se prolíná prostředí mezi zónami
-- Co je slyšet v pozadí zón. Pitch mění výšku, aby se jeden zvuk hodil na víc míst.
local BACKGROUND = {
	Forest = { "AmbForest", 1 }, Wilds = { "AmbForest", 1 }, Frost = { "AmbWind", 1.12 }, Canyon = { "AmbWind", 0.82 }, Grove = { "AmbMagic", 1.12 },
	Kingdom = { "AmbForest", 1.08 },
	Beach = { "AmbWind", 0.72 }, -- vítr zní níž, jako příboj
	Swamp = { "AmbSwamp", 1 }, Blossom = { "AmbForest", 1.12 }, Volcano = { "AmbVolcano", 1 }, Starfall = { "AmbMagic", 0.84 },
}
Sounds.Background = BACKGROUND
Sounds.Modes = { "Sound on", "No music", "Sound off" }
Sounds.Mode = 1

local pack = nil
local voices = {}
local effects, music = nil, nil
local lastPlayed = {}

local function getPack()
	if pack == nil then
		local id = SoundService:GetAttribute("Pack")
		pack = id and "rbxassetid://" .. tostring(id):match("%d+") or false
	end
	return pack
end

local function create(name, parent, group)
	local info = Bank[name]
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = getPack()
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(info.Start, info.Stop)
	sound.Volume = info.Volume
	sound.SoundGroup = group
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 12
	sound.RollOffMaxDistance = HEAR_DISTANCE
	sound.Parent = parent
	return sound
end

-- Přehrávače se používají znovu, aby jich nevznikaly stovky.
local function getVoice(now)
	for _, voice in ipairs(voices) do
		if voice.Until < now then
			return voice
		end
	end
	if #voices >= MAX_VOICES then
		return nil
	end
	local anchor = Instance.new("Attachment")
	anchor.Name = "Voice"
	anchor.Parent = workspace.Terrain
	local voice = { Anchor = anchor, Until = 0, Sound = create("UiClick", anchor, effects) }
	table.insert(voices, voice)
	return voice
end

local function play(name, position, pitch, volume)
	local info = Bank[name]
	if not effects or not info or Sounds.Mode == 3 then
		return
	end
	local now = os.clock()
	-- Stejný zvuk dvakrát ve stejném okamžiku jen zbytečně řve.
	if now - (lastPlayed[name] or 0) < 0.03 then
		return
	end
	if position and (position - workspace.CurrentCamera.CFrame.Position).Magnitude > HEAR_DISTANCE then
		return
	end
	local voice = getVoice(now)
	if not voice then
		return
	end
	lastPlayed[name] = now
	pitch = pitch or 1
	voice.Until = now + (info.Stop - info.Start) / pitch + 0.1
	local sound = voice.Sound
	sound:Stop()
	sound.Name = name
	sound.PlaybackRegion = NumberRange.new(info.Start, info.Stop)
	sound.PlaybackSpeed = pitch
	sound.Volume = info.Volume * (volume or 1)
	-- Zvuky UI hrají bez polohy, přímo ze služby.
	sound.Parent = position and voice.Anchor or SoundService
	if position then
		voice.Anchor.WorldPosition = position
	end
	sound:Play()
end

function Sounds.Play(name, pitch, volume)
	play(name, nil, pitch, volume)
end

-- Zvuk na místě ve světě, s dálkou slábne.
function Sounds.At(name, position, pitch, volume)
	play(name, position, pitch, volume)
end

-- Pokaždé trochu jiná výška, aby se časté zvuky neomrzely.
function Sounds.Vary(amount)
	return 1 + (math.random() * 2 - 1) * (amount or 0.08)
end

function Sounds.NextMode()
	Sounds.Mode = Sounds.Mode % #Sounds.Modes + 1
	if effects then
		effects.Volume = Sounds.Mode == 3 and 0 or 1
		music.Volume = Sounds.Mode == 1 and 1 or 0
	end
	return Sounds.Modes[Sounds.Mode]
end

function Sounds.Start()
	if not getPack() then
		warn('[Sounds] No sound pack yet. Upload assets/ShroomSounds.ogg and run: game.SoundService:SetAttribute("Pack", <id>)')
		return
	end
	effects, music = Instance.new("SoundGroup"), Instance.new("SoundGroup")
	effects.Name, music.Name = "ShroomEffects", "ShroomMusic"
	effects.Volume, music.Volume = Sounds.Mode == 3 and 0 or 1, Sounds.Mode == 1 and 1 or 0
	effects.Parent, music.Parent = SoundService, SoundService

	local function loop(name, group)
		local sound = create(name, SoundService, group)
		sound.LoopRegion = NumberRange.new(Bank[name].Start, Bank[name].Stop)
		sound.Looped = true
		sound.Volume = 0
		return sound
	end
	local tune = loop("Music", music)
	local beds = {}
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync({ tune })
		end)
		tune:Play()
		tune.Volume = Bank.Music.Volume
	end)

	RunService.Heartbeat:Connect(function(dt)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local zone = WorldMap.ZoneAt(root.Position.X, root.Position.Z)
		local id = zone and zone.Id or "Wilds"
		if not beds[id] then
			beds[id] = loop(BACKGROUND[id][1], effects)
			beds[id].PlaybackSpeed = BACKGROUND[id][2]
		end
		for other, sound in pairs(beds) do
			local goal = other == id and Bank[BACKGROUND[other][1]].Volume or 0
			sound.Volume += math.clamp(goal - sound.Volume, -dt / FADE * 0.25, dt / FADE * 0.25)
			if sound.Volume > 0.001 and not sound.Playing then
				sound:Play()
			elseif sound.Volume <= 0.001 and sound.Playing and other ~= id then
				sound:Stop()
			end
		end
	end)
end

return Sounds
