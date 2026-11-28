--!strict

local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

export type SoundCategory =
	"Rifle"
	| "Burst"
	| "Shotgun"
	| "Sniper"
	| "Bow"
	| "Crossbow"
	| "RPG"
	| "Minigun"
	| "FlameStream"
	| "Airblast"
	| "Pistol"
	| "SMG"
	| "Revolver"
	| "Beam"
	| "MeleeSlash"
	| "MeleeDeflect"
	| "MeleeDash"
	| "Backstab"
	| "ShieldBlock"
	| "Chainsaw"
	| "MaulSlam"
	| "TrowelWall"
	| "Throw"
	| "Explosion"
	| "Smoke"
	| "SolarPool"
	| "Grapple"
	| "Flashbang"
	| "Freeze"
	| "WarHorn"
	| "Medkit"
	| "Tripmine"
	| "Warpstone"
	| "ChaosDice"
	| "Portal"
	| "TileBreak"
	| "Reload"
	| "Equip"
	| "Hit"
	| "Headshot"
	| "Elimination"
	| "Slide"
	| "JumpPad"
	| "UiClick"
	| "Purchase"
	| "RoundWin"
	| "MatchPoint"
	| "RankUp"
	| "Emote"
	| "BulletWhiz"
	| "LowAmmoClick"
	| "ShellBounce"
	| "KillClassicDing"
	| "KillCrystalChime"
	| "KillLaserSnap"
	| "KillBassThump"
	| "KillRetroCoin"

type SoundPreset = {
	id: string,
	volume: number,
	basePitch: number,
	minJitter: number,
	maxJitter: number,
	lifetimeSec: number,
}

local DEFAULT_MIN_JITTER = 0.93
local DEFAULT_MAX_JITTER = 1.08

local PRESETS: { [SoundCategory]: SoundPreset } = {
	Rifle = { id = "rbxassetid://9125402735", volume = 0.42, basePitch = 1.05, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.2 },
	Burst = { id = "rbxassetid://9125402735", volume = 0.38, basePitch = 1.22, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.0 },
	Shotgun = { id = "rbxassetid://9125402735", volume = 0.58, basePitch = 0.72, minJitter = 0.93, maxJitter = 1.06, lifetimeSec = 1.4 },
	Sniper = { id = "rbxassetid://9125402735", volume = 0.65, basePitch = 0.64, minJitter = 0.94, maxJitter = 1.05, lifetimeSec = 1.8 },
	Bow = { id = "rbxassetid://9114488653", volume = 0.48, basePitch = 0.88, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.1 },
	Crossbow = { id = "rbxassetid://9114488653", volume = 0.52, basePitch = 1.12, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.1 },
	RPG = { id = "rbxassetid://9125402735", volume = 0.68, basePitch = 0.54, minJitter = 0.93, maxJitter = 1.06, lifetimeSec = 1.8 },
	Minigun = { id = "rbxassetid://9125402735", volume = 0.34, basePitch = 1.32, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 0.8 },
	FlameStream = { id = "rbxassetid://9114127078", volume = 0.36, basePitch = 0.66, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 0.9 },
	Airblast = { id = "rbxassetid://9114488653", volume = 0.58, basePitch = 0.58, minJitter = 0.93, maxJitter = 1.06, lifetimeSec = 1.2 },
	Pistol = { id = "rbxassetid://9114488653", volume = 0.42, basePitch = 1.15, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.0 },
	SMG = { id = "rbxassetid://9114488653", volume = 0.35, basePitch = 1.38, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 0.9 },
	Revolver = { id = "rbxassetid://9125402735", volume = 0.56, basePitch = 0.85, minJitter = 0.93, maxJitter = 1.07, lifetimeSec = 1.4 },
	Beam = { id = "rbxassetid://9114127078", volume = 0.45, basePitch = 0.92, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.1 },
	MeleeSlash = { id = "rbxassetid://9114488653", volume = 0.48, basePitch = 0.82, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 0.9 },
	MeleeDeflect = { id = "rbxassetid://9114127078", volume = 0.62, basePitch = 1.42, minJitter = 0.95, maxJitter = 1.08, lifetimeSec = 1.1 },
	MeleeDash = { id = "rbxassetid://9114488653", volume = 0.50, basePitch = 0.76, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.0 },
	Backstab = { id = "rbxassetid://9119713951", volume = 0.68, basePitch = 1.18, minJitter = 0.95, maxJitter = 1.06, lifetimeSec = 1.3 },
	ShieldBlock = { id = "rbxassetid://9114127078", volume = 0.55, basePitch = 0.74, minJitter = 0.93, maxJitter = 1.07, lifetimeSec = 1.0 },
	Chainsaw = { id = "rbxassetid://9125402735", volume = 0.46, basePitch = 0.68, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.0 },
	MaulSlam = { id = "rbxassetid://9125402735", volume = 0.72, basePitch = 0.48, minJitter = 0.93, maxJitter = 1.05, lifetimeSec = 1.6 },
	TrowelWall = { id = "rbxassetid://9114127078", volume = 0.52, basePitch = 1.04, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.1 },
	Throw = { id = "rbxassetid://9114488653", volume = 0.40, basePitch = 0.90, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 0.9 },
	Explosion = { id = "rbxassetid://9125402735", volume = 0.70, basePitch = 0.55, minJitter = 0.93, maxJitter = 1.07, lifetimeSec = 1.8 },
	Smoke = { id = "rbxassetid://9114488653", volume = 0.42, basePitch = 0.62, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.4 },
	SolarPool = { id = "rbxassetid://9114127078", volume = 0.48, basePitch = 0.68, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.4 },
	Grapple = { id = "rbxassetid://9114127078", volume = 0.52, basePitch = 1.24, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.1 },
	Flashbang = { id = "rbxassetid://9114127078", volume = 0.60, basePitch = 1.55, minJitter = 0.94, maxJitter = 1.06, lifetimeSec = 1.4 },
	Freeze = { id = "rbxassetid://9114127078", volume = 0.56, basePitch = 1.32, minJitter = 0.93, maxJitter = 1.07, lifetimeSec = 1.2 },
	WarHorn = { id = "rbxassetid://9119713951", volume = 0.68, basePitch = 0.72, minJitter = 0.96, maxJitter = 1.04, lifetimeSec = 1.8 },
	Medkit = { id = "rbxassetid://9119713951", volume = 0.54, basePitch = 1.26, minJitter = 0.95, maxJitter = 1.06, lifetimeSec = 1.3 },
	Tripmine = { id = "rbxassetid://9114127078", volume = 0.50, basePitch = 1.16, minJitter = 0.94, maxJitter = 1.06, lifetimeSec = 1.1 },
	Warpstone = { id = "rbxassetid://9114127078", volume = 0.58, basePitch = 1.48, minJitter = 0.94, maxJitter = 1.08, lifetimeSec = 1.2 },
	ChaosDice = { id = "rbxassetid://9119713951", volume = 0.55, basePitch = 1.34, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.2 },
	Portal = { id = "rbxassetid://9114127078", volume = 0.52, basePitch = 1.38, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.1 },
	TileBreak = { id = "rbxassetid://9114488653", volume = 0.45, basePitch = 0.72, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 0.9 },
	Reload = { id = "rbxassetid://9114488653", volume = 0.34, basePitch = 0.95, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 1.0 },
	Equip = { id = "rbxassetid://9114488653", volume = 0.28, basePitch = 1.18, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 0.8 },
	Hit = { id = "rbxassetid://9114488653", volume = 0.52, basePitch = 1.05, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 0.9 },
	Headshot = { id = "rbxassetid://9114127078", volume = 0.62, basePitch = 1.35, minJitter = 0.94, maxJitter = 1.08, lifetimeSec = 1.1 },
	Elimination = { id = "rbxassetid://9119713951", volume = 0.72, basePitch = 1.02, minJitter = 0.95, maxJitter = 1.06, lifetimeSec = 1.5 },
	Slide = { id = "rbxassetid://9114488653", volume = 0.32, basePitch = 0.66, minJitter = 0.93, maxJitter = 1.08, lifetimeSec = 0.9 },
	JumpPad = { id = "rbxassetid://9114127078", volume = 0.56, basePitch = 1.28, minJitter = 0.94, maxJitter = 1.08, lifetimeSec = 1.2 },
	UiClick = { id = "rbxassetid://9114488653", volume = 0.28, basePitch = 1.45, minJitter = 0.95, maxJitter = 1.06, lifetimeSec = 0.6 },
	Purchase = { id = "rbxassetid://9119713951", volume = 0.56, basePitch = 1.14, minJitter = 0.96, maxJitter = 1.05, lifetimeSec = 1.3 },
	RoundWin = { id = "rbxassetid://9119713951", volume = 0.65, basePitch = 1.00, minJitter = 0.97, maxJitter = 1.04, lifetimeSec = 1.6 },
	MatchPoint = { id = "rbxassetid://9114127078", volume = 0.65, basePitch = 0.88, minJitter = 0.96, maxJitter = 1.04, lifetimeSec = 1.5 },
	RankUp = { id = "rbxassetid://9119713951", volume = 0.72, basePitch = 1.22, minJitter = 0.97, maxJitter = 1.03, lifetimeSec = 1.8 },
	Emote = { id = "rbxassetid://9119713951", volume = 0.52, basePitch = 1.10, minJitter = 0.95, maxJitter = 1.05, lifetimeSec = 1.4 },
	BulletWhiz = { id = "rbxassetid://9114488653", volume = 0.36, basePitch = 1.88, minJitter = 0.92, maxJitter = 1.12, lifetimeSec = 0.45 },
	LowAmmoClick = { id = "rbxassetid://9114488653", volume = 0.34, basePitch = 1.65, minJitter = 0.98, maxJitter = 1.02, lifetimeSec = 0.35 },
	ShellBounce = { id = "rbxassetid://9114488653", volume = 0.16, basePitch = 2.15, minJitter = 0.90, maxJitter = 1.14, lifetimeSec = 0.35 },
	KillClassicDing = { id = "rbxassetid://9119713951", volume = 0.72, basePitch = 1.04, minJitter = 0.97, maxJitter = 1.04, lifetimeSec = 1.4 },
	KillCrystalChime = { id = "rbxassetid://9114127078", volume = 0.68, basePitch = 1.62, minJitter = 0.96, maxJitter = 1.04, lifetimeSec = 1.2 },
	KillLaserSnap = { id = "rbxassetid://9114127078", volume = 0.64, basePitch = 1.28, minJitter = 0.95, maxJitter = 1.05, lifetimeSec = 1.0 },
	KillBassThump = { id = "rbxassetid://9125402735", volume = 0.74, basePitch = 0.52, minJitter = 0.95, maxJitter = 1.04, lifetimeSec = 1.3 },
	KillRetroCoin = { id = "rbxassetid://9119713951", volume = 0.70, basePitch = 1.44, minJitter = 0.98, maxJitter = 1.03, lifetimeSec = 1.2 },
}

local KILL_SOUND_MAP: { [string]: SoundCategory } = {
	classic_ding = "KillClassicDing",
	crystal_chime = "KillCrystalChime",
	laser_snap = "KillLaserSnap",
	bass_thump = "KillBassThump",
	retro_coin = "KillRetroCoin",
}

local Rng = Random.new()
local AudioFX = {}

function AudioFX.ComputeJitteredSpeed(basePitch: number, minJitter: number?, maxJitter: number?): number
	local lo = minJitter or DEFAULT_MIN_JITTER
	local hi = maxJitter or DEFAULT_MAX_JITTER
	return basePitch * Rng:NextNumber(lo, hi)
end

function AudioFX.Play(category: SoundCategory, parent: Instance?, volumeScale: number?): Sound?
	local preset = PRESETS[category]
	if preset == nil then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = `SFX_{category}`
	sound.SoundId = preset.id
	sound.Volume = preset.volume * (volumeScale or 1.0)
	sound.PlaybackSpeed = AudioFX.ComputeJitteredSpeed(preset.basePitch, preset.minJitter, preset.maxJitter)
	sound.RollOffMaxDistance = 120
	sound.RollOffMinDistance = 10
	sound.Parent = parent or SoundService
	sound:Play()
	Debris:AddItem(sound, preset.lifetimeSec)
	return sound
end

function AudioFX.PlayWithPitch(category: SoundCategory, pitch: number, parent: Instance?, volumeScale: number?): Sound?
	local preset = PRESETS[category]
	if preset == nil then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = `SFX_{category}`
	sound.SoundId = preset.id
	sound.Volume = preset.volume * (volumeScale or 1.0)
	sound.PlaybackSpeed = math.clamp(pitch, 0.35, 3.0)
	sound.RollOffMaxDistance = 120
	sound.RollOffMinDistance = 10
	sound.Parent = parent or SoundService
	sound:Play()
	Debris:AddItem(sound, preset.lifetimeSec)
	return sound
end

function AudioFX.PlayKillSound(killSoundId: string?, volumeScale: number?): Sound?
	if killSoundId == "mute" then
		return nil
	end
	local cat: SoundCategory = if killSoundId ~= nil and KILL_SOUND_MAP[killSoundId] ~= nil
		then KILL_SOUND_MAP[killSoundId]
		else "KillClassicDing"
	return AudioFX.Play(cat, nil, volumeScale)
end

function AudioFX.PlayAtPosition(category: SoundCategory, worldPos: Vector3, volumeScale: number?)
	local preset = PRESETS[category]
	if preset == nil then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = `SFXAnchor_{category}`
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new(worldPos)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Parent = Workspace

	AudioFX.Play(category, anchor, volumeScale)
	Debris:AddItem(anchor, preset.lifetimeSec + 0.1)
end

return table.freeze(AudioFX)
