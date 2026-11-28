--!strict

export type RecoilPattern = {
	pitchDeg: number,
	yawAmpDeg: number,
	firstShotMult: number,
	adsMult: number,
	recoveryRate: number,
	yawPattern: { number },
}

export type ProjectileVisualKind =
	"Arrow"
	| "Bolt"
	| "Rocket"
	| "PaintOrb"
	| "Ricochet"
	| "AccelOrb"
	| "BounceGrenade"
	| "Dart"
	| "CryoBolt"
	| "Spear"

export type ProjectileVisualSpec = {
	kind: ProjectileVisualKind,
	speed: number,
	accel: number,
	gravity: number,
	size: { number },
	bounces: number,
	lifeSec: number,
}

export type KillSoundDef = {
	id: string,
	nameKey: string,
	audioCategory: string?,
}

export type ColorblindPalette = {
	id: string,
	nameKey: string,
	allyRgb: { number },
	enemyRgb: { number },
	headshotRgb: { number },
	accentRgb: { number },
}

export type Vec3Like = {
	X: number,
	Y: number,
	Z: number,
}

local PATTERNS: { [string]: RecoilPattern } = {
	Auto = {
		pitchDeg = 0.85,
		yawAmpDeg = 0.34,
		firstShotMult = 0.35,
		adsMult = 0.72,
		recoveryRate = 12.5,
		yawPattern = { 0, 0.3, -0.45, 0.65, -0.75, 0.85, -0.6, 0.45, -0.35, 0.55 },
	},
	Burst = {
		pitchDeg = 0.95,
		yawAmpDeg = 0.18,
		firstShotMult = 0.4,
		adsMult = 0.68,
		recoveryRate = 14.0,
		yawPattern = { 0, 0.25, -0.25 },
	},
	SMG = {
		pitchDeg = 0.58,
		yawAmpDeg = 0.46,
		firstShotMult = 0.45,
		adsMult = 0.75,
		recoveryRate = 15.0,
		yawPattern = { 0, -0.4, 0.55, -0.65, 0.7, -0.5, 0.6, -0.45 },
	},
	Shotgun = {
		pitchDeg = 3.2,
		yawAmpDeg = 0.12,
		firstShotMult = 1.0,
		adsMult = 0.82,
		recoveryRate = 9.5,
		yawPattern = { 0, 0.1, -0.1 },
	},
	Sniper = {
		pitchDeg = 4.2,
		yawAmpDeg = 0.05,
		firstShotMult = 1.0,
		adsMult = 0.78,
		recoveryRate = 7.5,
		yawPattern = { 0 },
	},
	Semi = {
		pitchDeg = 1.35,
		yawAmpDeg = 0.2,
		firstShotMult = 0.55,
		adsMult = 0.74,
		recoveryRate = 13.0,
		yawPattern = { 0, 0.25, -0.25, 0.2 },
	},
	Revolver = {
		pitchDeg = 2.45,
		yawAmpDeg = 0.14,
		firstShotMult = 0.7,
		adsMult = 0.76,
		recoveryRate = 10.5,
		yawPattern = { 0, 0.15, -0.15 },
	},
	SpinupAuto = {
		pitchDeg = 0.48,
		yawAmpDeg = 0.42,
		firstShotMult = 0.6,
		adsMult = 0.8,
		recoveryRate = 14.0,
		yawPattern = { 0, 0.5, -0.5, 0.7, -0.7, 0.4, -0.4 },
	},
	Beam = {
		pitchDeg = 0.18,
		yawAmpDeg = 0.06,
		firstShotMult = 0.5,
		adsMult = 0.7,
		recoveryRate = 18.0,
		yawPattern = { 0, 0.1, -0.1 },
	},
	Stream = {
		pitchDeg = 0.22,
		yawAmpDeg = 0.12,
		firstShotMult = 0.6,
		adsMult = 0.85,
		recoveryRate = 16.0,
		yawPattern = { 0, 0.2, -0.2 },
	},
	Projectile = {
		pitchDeg = 1.8,
		yawAmpDeg = 0.12,
		firstShotMult = 0.8,
		adsMult = 0.78,
		recoveryRate = 11.0,
		yawPattern = { 0, 0.15, -0.15 },
	},
	ChargeBow = {
		pitchDeg = 1.25,
		yawAmpDeg = 0.05,
		firstShotMult = 0.8,
		adsMult = 0.7,
		recoveryRate = 12.0,
		yawPattern = { 0 },
	},
	Gunblade = {
		pitchDeg = 1.1,
		yawAmpDeg = 0.18,
		firstShotMult = 0.55,
		adsMult = 0.75,
		recoveryRate = 13.0,
		yawPattern = { 0, 0.2, -0.2 },
	},
}

local WEAPON_PATTERN_OVERRIDES: { [string]: string } = {
	lynx_smg = "SMG",
	uzi_flux = "SMG",
	vector_spray = "SMG",
	apex_revolver = "Revolver",
	rail_x50 = "Sniper",
	prism_cannon = "Sniper",
}

local PROJECTILE_SPECS: { [string]: ProjectileVisualSpec } = {
	arc_bow = { kind = "Arrow", speed = 215, accel = 0, gravity = 36, size = { 0.12, 0.12, 2.2 }, bounces = 0, lifeSec = 1.8 },
	bolt_xbow = { kind = "Bolt", speed = 265, accel = 0, gravity = 16, size = { 0.14, 0.14, 1.8 }, bounces = 0, lifeSec = 1.5 },
	nova_rpg = { kind = "Rocket", speed = 138, accel = 24, gravity = 0, size = { 0.42, 0.42, 2.1 }, bounces = 0, lifeSec = 2.4 },
	chroma_marker = { kind = "PaintOrb", speed = 195, accel = 0, gravity = 24, size = { 0.48, 0.48, 0.48 }, bounces = 0, lifeSec = 1.4 },
	prism_rifle = { kind = "Ricochet", speed = 340, accel = 0, gravity = 0, size = { 0.16, 0.16, 2.8 }, bounces = 2, lifeSec = 1.1 },
	kinetic_sling = { kind = "Ricochet", speed = 240, accel = 0, gravity = 18, size = { 0.34, 0.34, 0.34 }, bounces = 2, lifeSec = 1.5 },
	scepter_nova = { kind = "AccelOrb", speed = 78, accel = 260, gravity = 0, size = { 0.62, 0.62, 0.62 }, bounces = 0, lifeSec = 1.9 },
	arc_launcher = { kind = "BounceGrenade", speed = 128, accel = 0, gravity = 64, size = { 0.52, 0.52, 0.52 }, bounces = 2, lifeSec = 1.8 },
	ember_flare = { kind = "PaintOrb", speed = 175, accel = 0, gravity = 28, size = { 0.38, 0.38, 0.9 }, bounces = 0, lifeSec = 1.6 },
	exo_blaster = { kind = "PaintOrb", speed = 205, accel = 0, gravity = 8, size = { 0.42, 0.42, 0.42 }, bounces = 0, lifeSec = 1.5 },
	twin_darts = { kind = "Dart", speed = 250, accel = 0, gravity = 14, size = { 0.10, 0.10, 1.35 }, bounces = 0, lifeSec = 1.4 },
	cryo_ray = { kind = "CryoBolt", speed = 285, accel = 0, gravity = 4, size = { 0.24, 0.24, 2.2 }, bounces = 0, lifeSec = 1.2 },
	lance_spear = { kind = "Spear", speed = 230, accel = 0, gravity = 28, size = { 0.16, 0.16, 3.6 }, bounces = 0, lifeSec = 1.6 },
}

local KillSounds: { KillSoundDef } = {
	{ id = "classic_ding", nameKey = "killsound_classic_ding", audioCategory = "KillClassicDing" },
	{ id = "crystal_chime", nameKey = "killsound_crystal_chime", audioCategory = "KillCrystalChime" },
	{ id = "laser_snap", nameKey = "killsound_laser_snap", audioCategory = "KillLaserSnap" },
	{ id = "bass_thump", nameKey = "killsound_bass_thump", audioCategory = "KillBassThump" },
	{ id = "retro_coin", nameKey = "killsound_retro_coin", audioCategory = "KillRetroCoin" },
	{ id = "mute", nameKey = "killsound_mute", audioCategory = nil },
}

local KillSoundById: { [string]: KillSoundDef } = {}
for _, ks in KillSounds do
	KillSoundById[ks.id] = ks
end

local ColorblindPalettes: { ColorblindPalette } = {
	{
		id = "Default",
		nameKey = "cb_default",
		allyRgb = { 0, 229, 255 },
		enemyRgb = { 255, 84, 68 },
		headshotRgb = { 255, 196, 36 },
		accentRgb = { 54, 242, 154 },
	},
	{
		id = "Deuteranopia",
		nameKey = "cb_deuteranopia",
		allyRgb = { 56, 189, 248 },
		enemyRgb = { 245, 158, 11 },
		headshotRgb = { 248, 250, 252 },
		accentRgb = { 96, 165, 250 },
	},
	{
		id = "Protanopia",
		nameKey = "cb_protanopia",
		allyRgb = { 14, 165, 233 },
		enemyRgb = { 250, 204, 21 },
		headshotRgb = { 232, 121, 249 },
		accentRgb = { 56, 189, 248 },
	},
	{
		id = "Tritanopia",
		nameKey = "cb_tritanopia",
		allyRgb = { 20, 184, 166 },
		enemyRgb = { 244, 63, 94 },
		headshotRgb = { 253, 224, 71 },
		accentRgb = { 45, 212, 191 },
	},
}

local PaletteById: { [string]: ColorblindPalette } = {}
for _, pal in ColorblindPalettes do
	PaletteById[pal.id] = pal
end

local KeybindActions: { string } = {
	"Slide",
	"Reload",
	"QuickMelee",
	"QuickUtility",
	"Ability",
	"Inspect",
	"Emote",
	"ToggleThirdPerson",
	"Scoreboard",
	"Shop",
	"Settings",
	"PrivateHost",
	"Slot1",
	"Slot2",
	"Slot3",
	"Slot4",
}

local DefaultKeybinds: { [string]: string } = {
	Slide = "C",
	Reload = "R",
	QuickMelee = "F",
	QuickUtility = "E",
	Ability = "Q",
	Inspect = "G",
	Emote = "T",
	ToggleThirdPerson = "V",
	Scoreboard = "Tab",
	Shop = "B",
	Settings = "M",
	PrivateHost = "P",
	Slot1 = "One",
	Slot2 = "Two",
	Slot3 = "Three",
	Slot4 = "Four",
}

local AllowedKeyNames: { [string]: boolean } = {
	A = true,
	B = true,
	C = true,
	D = true,
	E = true,
	F = true,
	G = true,
	H = true,
	I = true,
	J = true,
	K = true,
	L = true,
	M = true,
	N = true,
	O = true,
	P = true,
	Q = true,
	R = true,
	S = true,
	T = true,
	U = true,
	V = true,
	W = true,
	X = true,
	Y = true,
	Z = true,
	One = true,
	Two = true,
	Three = true,
	Four = true,
	Five = true,
	Six = true,
	Seven = true,
	Eight = true,
	Nine = true,
	Zero = true,
	Tab = true,
	LeftShift = true,
	LeftControl = true,
	LeftAlt = true,
	Space = true,
	Backquote = true,
}

local BallisticsConfig = {
	KillSounds = KillSounds,
	KillSoundById = KillSoundById,
	ColorblindPalettes = ColorblindPalettes,
	PaletteById = PaletteById,
	KeybindActions = KeybindActions,
	DefaultKeybinds = DefaultKeybinds,
	AllowedKeyNames = AllowedKeyNames,
	BulletWhizThresholdStuds = 6.0,
	MaxImpactDecals = 40,
	ImpactDecalLifetimeSec = 8.0,
	LowAmmoThresholdRatio = 0.25,
}

local function isFinite(n: number): boolean
	return n == n and math.abs(n) < math.huge
end

function BallisticsConfig.GetRecoilPattern(weaponId: string, fireMode: string): RecoilPattern
	local overrideKey = WEAPON_PATTERN_OVERRIDES[weaponId]
	if overrideKey ~= nil and PATTERNS[overrideKey] ~= nil then
		return PATTERNS[overrideKey]
	end
	return PATTERNS[fireMode] or PATTERNS.Auto
end

function BallisticsConfig.SampleRecoilKick(
	weaponId: string,
	fireMode: string,
	shotIndex: number,
	isAds: boolean
): (number, number, number)
	local pat = BallisticsConfig.GetRecoilPattern(weaponId, fireMode)
	local idx = if isFinite(shotIndex) then math.max(1, math.floor(shotIndex)) else 1
	local adsScale = if isAds then pat.adsMult else 1.0
	local firstScale = if idx == 1 then pat.firstShotMult else 1.0
	local climbMult = if idx == 1 then firstScale else math.min(1.45, 0.85 + (idx - 1) * 0.08)

	local pitchDeg = pat.pitchDeg * climbMult * adsScale
	local yawCoeff = if idx == 1
		then 0
		else pat.yawPattern[((idx - 1) % #pat.yawPattern) + 1]
	local yawDeg = pat.yawAmpDeg * yawCoeff * adsScale
	return pitchDeg, yawDeg, pat.recoveryRate
end

function BallisticsConfig.StepRecoilRecovery(
	curPitch: number,
	curYaw: number,
	recoveryRate: number,
	dt: number
): (number, number)
	if not isFinite(curPitch) or not isFinite(curYaw) or not isFinite(recoveryRate) or not isFinite(dt) or dt <= 0 then
		return 0, 0
	end
	local alpha = math.min(1, math.max(0.5, recoveryRate) * dt)
	local nextPitch = curPitch + (0 - curPitch) * alpha
	local nextYaw = curYaw + (0 - curYaw) * alpha
	if math.abs(nextPitch) < 1e-4 then
		nextPitch = 0
	end
	if math.abs(nextYaw) < 1e-4 then
		nextYaw = 0
	end
	return nextPitch, nextYaw
end

function BallisticsConfig.GetProjectileSpec(weaponId: string): ProjectileVisualSpec?
	return PROJECTILE_SPECS[weaponId]
end

function BallisticsConfig.IsThirdPersonAllowed(isRankedMatch: boolean): boolean
	return not isRankedMatch
end

function BallisticsConfig.ComputeEffectiveAimAssist(strengthPct: number, isRankedMatch: boolean): number
	if not isFinite(strengthPct) then
		return 0
	end
	local clamped = math.clamp(strengthPct, 0, 100) / 100
	if isRankedMatch then
		return clamped * 0.5
	end
	return clamped
end

function BallisticsConfig.ShouldMobileAutoShoot(
	allowWeaponAutoShoot: boolean,
	autoShootToggle: boolean,
	isMobile: boolean
): boolean
	return isMobile and autoShootToggle and allowWeaponAutoShoot
end

function BallisticsConfig.IsLowAmmoShot(magRemaining: number, magSize: number): (boolean, number)
	if not isFinite(magRemaining) or not isFinite(magSize) or magSize < 4 or magRemaining <= 0 then
		return false, 0
	end
	local cutoff = math.max(1, math.floor(magSize * BallisticsConfig.LowAmmoThresholdRatio))
	if magRemaining > cutoff then
		return false, 0
	end
	local urgency = math.clamp(1 - ((magRemaining - 1) / math.max(1, cutoff)), 0, 1)
	return true, urgency
end

function BallisticsConfig.ComputePointToSegmentDistance(point: Vec3Like, segA: Vec3Like, segB: Vec3Like): number
	local abX = segB.X - segA.X
	local abY = segB.Y - segA.Y
	local abZ = segB.Z - segA.Z
	local lenSq = abX * abX + abY * abY + abZ * abZ
	if lenSq < 1e-6 or not isFinite(lenSq) then
		local dx = point.X - segA.X
		local dy = point.Y - segA.Y
		local dz = point.Z - segA.Z
		return math.sqrt(dx * dx + dy * dy + dz * dz)
	end
	local apX = point.X - segA.X
	local apY = point.Y - segA.Y
	local apZ = point.Z - segA.Z
	local t = math.clamp((apX * abX + apY * abY + apZ * abZ) / lenSq, 0, 1)
	local cX = segA.X + abX * t
	local cY = segA.Y + abY * t
	local cZ = segA.Z + abZ * t
	local dX = point.X - cX
	local dY = point.Y - cY
	local dZ = point.Z - cZ
	return math.sqrt(dX * dX + dY * dY + dZ * dZ)
end

function BallisticsConfig.ShouldPlayBulletWhiz(
	camPos: Vec3Like,
	shotStart: Vec3Like,
	shotEnd: Vec3Like,
	thresholdStuds: number?
): boolean
	local thresh = thresholdStuds or BallisticsConfig.BulletWhizThresholdStuds
	local distFromMuzzle = BallisticsConfig.ComputePointToSegmentDistance(camPos, shotStart, shotStart)
	if distFromMuzzle < 4.5 then
		return false
	end
	local closest = BallisticsConfig.ComputePointToSegmentDistance(camPos, shotStart, shotEnd)
	return closest <= thresh and closest >= 0.4
end

function BallisticsConfig.StepCharmPendulum(
	angleX: number,
	angleZ: number,
	velX: number,
	velZ: number,
	driveX: number,
	driveZ: number,
	dt: number
): (number, number, number, number)
	if not isFinite(dt) or dt <= 0 then
		return 0, 0, 0, 0
	end
	local step = math.clamp(dt, 0.001, 0.05)
	local stiffness = 78.0
	local damping = 6.8
	local maxRad = math.rad(32)

	local ax = -stiffness * angleX - damping * velX + driveX
	local az = -stiffness * angleZ - damping * velZ + driveZ
	local nextVelX = math.clamp(velX + ax * step, -14, 14)
	local nextVelZ = math.clamp(velZ + az * step, -14, 14)
	local nextAngX = math.clamp(angleX + nextVelX * step, -maxRad, maxRad)
	local nextAngZ = math.clamp(angleZ + nextVelZ * step, -maxRad, maxRad)
	return nextAngX, nextAngZ, nextVelX, nextVelZ
end

function BallisticsConfig.GetPalette(paletteId: string?): ColorblindPalette
	if paletteId ~= nil and PaletteById[paletteId] ~= nil then
		return PaletteById[paletteId]
	end
	return ColorblindPalettes[1]
end

function BallisticsConfig.GetKillSound(killSoundId: string?): KillSoundDef
	if killSoundId ~= nil and KillSoundById[killSoundId] ~= nil then
		return KillSoundById[killSoundId]
	end
	return KillSounds[1]
end

function BallisticsConfig.CloneDefaultKeybinds(): { [string]: string }
	return table.clone(DefaultKeybinds)
end

function BallisticsConfig.IsValidAction(action: string): boolean
	return DefaultKeybinds[action] ~= nil
end

function BallisticsConfig.IsValidKeyName(keyName: string): boolean
	return AllowedKeyNames[keyName] == true
end

function BallisticsConfig.SanitizeKeybinds(raw: unknown): { [string]: string }
	local out = table.clone(DefaultKeybinds)
	if typeof(raw) ~= "table" then
		return out
	end
	local used: { [string]: string } = {}
	for act, keyName in out do
		used[keyName] = act
	end
	local src = raw :: { [string]: unknown }
	for _, action in KeybindActions do
		local cand = src[action]
		if typeof(cand) == "string" and AllowedKeyNames[cand] then
			local prevKey = out[action]
			local owner = used[cand]
			if owner ~= nil and owner ~= action then
				out[owner] = prevKey
				used[prevKey] = owner
			else
				used[prevKey] = nil
			end
			out[action] = cand
			used[cand] = action
		end
	end
	return out
end

function BallisticsConfig.ApplyKeybindRemap(
	currentMap: { [string]: string },
	action: string,
	newKeyName: string
): ({ [string]: string }, boolean)
	local out = BallisticsConfig.SanitizeKeybinds(currentMap)
	if not BallisticsConfig.IsValidAction(action) or not BallisticsConfig.IsValidKeyName(newKeyName) then
		return out, false
	end
	local prevKey = out[action]
	if prevKey == newKeyName then
		return out, true
	end
	for otherAct, otherKey in out do
		if otherAct ~= action and otherKey == newKeyName then
			out[otherAct] = prevKey
			break
		end
	end
	out[action] = newKeyName
	return out, true
end

return table.freeze(BallisticsConfig)
