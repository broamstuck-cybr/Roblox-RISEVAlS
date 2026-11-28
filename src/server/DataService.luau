--!strict

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local CompetitiveConfig = require(Shared:WaitForChild("CompetitiveConfig"))
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local RankedConfig = require(Shared:WaitForChild("RankedConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SkinsWrapsConfig = require(Shared:WaitForChild("SkinsWrapsConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

export type TaskProgressState = {
	progress: number,
	claimed: boolean,
}

export type WeaponMasteryState = {
	elims: number,
	claimedTiers: { [string]: boolean },
}

export type MapContractState = {
	roundsWon: number,
	claimedTiers: { [string]: boolean },
}

export type CareerStats = {
	kills: number,
	deaths: number,
	headshots: number,
	matchesPlayed: number,
	matchesWon: number,
}

export type AimTrainerPB = {
	Gridshot: number,
	Tracking: number,
	Headshot: number,
}

export type PendingGiftCredits = {
	vip_pass: number,
	season_pass_premium: number,
}

export type SessionLockInfo = {
	sessionId: string,
	acquiredAt: number,
	heartbeatAt: number,
}

export type PlayerProfile = {
	schemaVersion: number,
	keys: number,
	coins: number,
	eventTokens: number,
	xp: number,
	level: number,
	seasonXp: number,
	seasonTier: number,
	claimedPassTiers: { [string]: boolean },
	claimedPremiumPassTiers: { [string]: boolean },
	loginStreak: number,
	claimedLoginDays: { [string]: boolean },
	wins: number,
	losses: number,
	winStreak: number,
	bestStreak: number,
	rankedElo: number,
	rankedPeakElo: number,
	rankedWins: number,
	rankedLosses: number,
	rankedPlacements: number,
	rankedShieldDay: number,
	hasVip: boolean,
	hasSeasonPassPremium: boolean,
	streakShields: number,
	pendingGiftCredits: PendingGiftCredits,
	processedReceipts: { string },
	presets: { WeaponConfig.Loadout },
	aimTrainerPB: AimTrainerPB,
	towerBestWave: number,
	clanTag: string,
	clanXpContributed: number,
	tournamentWins: number,
	botBestDifficulty: string,
	careerStats: CareerStats,
	unlockedWeapons: { [string]: boolean },
	unlockedSkins: { [string]: boolean },
	unlockedWraps: { [string]: boolean },
	unlockedCharms: { [string]: boolean },
	unlockedFinishers: { [string]: boolean },
	unlockedEmotes: { [string]: boolean },
	loadout: WeaponConfig.Loadout,
	equippedSkin: string,
	equippedWrap: string,
	equippedCharm: string,
	equippedFinisher: string,
	equippedEmote: string,
	tasks: { [string]: TaskProgressState },
	weaponMastery: { [string]: WeaponMasteryState },
	mapContracts: { [string]: MapContractState },
	dailyDayIndex: number,
	weeklyIndex: number,
	lastLoginDay: number,
	dailyRushTokensEarned: number,
	settings: GameConfig.PlayerSettings,
	_sessionLock: SessionLockInfo?,
}

local STORE_NAME = "RISEVALS_PROFILE_V4"
local SESSION_ID = if game.JobId ~= "" then game.JobId else `Studio_{os.time()}_{math.random(1000, 9999)}`

local LEGACY_SKIN_MAP: { [string]: string } = {
	holo_cyan = "default_sport",
	solar_gold = "aegis_gold",
	emerald_pulse = "carbon_stealth",
	crimson_sport = "cyber_coral",
	obsidian_ice = "hyper_prism",
}

local DataService = {}
local Profiles: { [Player]: PlayerProfile } = {}
local ActiveLocks: { [Player]: boolean } = {}
local Store: DataStore? = nil
local ServerBoostMultiplier = 1.0
local Started = false

pcall(function()
	Store = DataStoreService:GetDataStore(STORE_NAME)
end)

local function getUtcDay(nowUnix: number): number
	return math.max(0, nowUnix) // 86400
end

local function getUtcWeek(nowUnix: number): number
	return math.max(0, nowUnix) // (86400 * 7)
end

local function isFiniteNumber(val: unknown): boolean
	return typeof(val) == "number" and val == val and math.abs(val) < math.huge
end

local function readNonNegInt(val: unknown, fallback: number, minVal: number): number
	if isFiniteNumber(val) then
		return math.max(minVal, math.floor(val :: number))
	end
	return fallback
end

local function computeSeasonTier(seasonXp: number): number
	local best = 0
	for _, tierDef in SkinsWrapsConfig.SeasonPass do
		if seasonXp >= tierDef.xpRequired then
			best = tierDef.tier
		end
	end
	return best
end

local function cloneDefaultLoadout(): WeaponConfig.Loadout
	return {
		Primary = WeaponConfig.DefaultLoadout.Primary,
		Secondary = WeaponConfig.DefaultLoadout.Secondary,
		Melee = WeaponConfig.DefaultLoadout.Melee,
		Utility = WeaponConfig.DefaultLoadout.Utility,
	}
end

local function sanitizeLoadout(raw: unknown, unlocked: { [string]: boolean }): WeaponConfig.Loadout
	local out = cloneDefaultLoadout()
	if typeof(raw) ~= "table" then
		return out
	end
	local sl = raw :: { [string]: unknown }
	if typeof(sl.Primary) == "string" then
		local w = WeaponConfig.Get(sl.Primary)
		if w ~= nil and w.slot == "Primary" and unlocked[sl.Primary] then
			out.Primary = sl.Primary
		end
	end
	if typeof(sl.Secondary) == "string" then
		local w = WeaponConfig.Get(sl.Secondary)
		if w ~= nil and w.slot == "Secondary" and unlocked[sl.Secondary] then
			out.Secondary = sl.Secondary
		end
	end
	if typeof(sl.Melee) == "string" then
		local w = WeaponConfig.Get(sl.Melee)
		if w ~= nil and w.slot == "Melee" and unlocked[sl.Melee] then
			out.Melee = sl.Melee
		end
	end
	if typeof(sl.Utility) == "string" then
		local w = WeaponConfig.Get(sl.Utility)
		if w ~= nil and w.slot == "Utility" and unlocked[sl.Utility] then
			out.Utility = sl.Utility
		end
	end
	return out
end

local function makeDefaultProfile(nowUnix: number): PlayerProfile
	local tasks: { [string]: TaskProgressState } = {}
	for _, t in EventsTasksConfig.AllTasks do
		tasks[t.id] = { progress = 0, claimed = false }
	end

	local mastery: { [string]: WeaponMasteryState } = {}
	for _, w in WeaponConfig.ListAll() do
		mastery[w.id] = { elims = 0, claimedTiers = {} }
	end

	local mapContracts: { [string]: MapContractState } = {}
	for _, m in MapRegistry.Maps do
		mapContracts[m.id] = { roundsWon = 0, claimedTiers = {} }
	end

	local presets: { WeaponConfig.Loadout } = {}
	for _ = 1, GameConfig.vipPresetSlots do
		table.insert(presets, cloneDefaultLoadout())
	end

	local dayIdx = getUtcDay(nowUnix)
	local weekIdx = getUtcWeek(nowUnix)

	return {
		schemaVersion = GameConfig.schemaVersion,
		keys = 20,
		coins = 200,
		eventTokens = 0,
		xp = 0,
		level = 1,
		seasonXp = 0,
		seasonTier = 0,
		claimedPassTiers = {},
		claimedPremiumPassTiers = {},
		loginStreak = 1,
		claimedLoginDays = {},
		wins = 0,
		losses = 0,
		winStreak = 0,
		bestStreak = 0,
		rankedElo = RankedConfig.startingElo,
		rankedPeakElo = RankedConfig.startingElo,
		rankedWins = 0,
		rankedLosses = 0,
		rankedPlacements = 0,
		rankedShieldDay = 0,
		hasVip = false,
		hasSeasonPassPremium = false,
		streakShields = 0,
		pendingGiftCredits = {
			vip_pass = 0,
			season_pass_premium = 0,
		},
		processedReceipts = {},
		presets = presets,
		aimTrainerPB = {
			Gridshot = 0,
			Tracking = 0,
			Headshot = 0,
		},
		towerBestWave = 0,
		clanTag = "",
		clanXpContributed = 0,
		tournamentWins = 0,
		botBestDifficulty = "",
		careerStats = {
			kills = 0,
			deaths = 0,
			headshots = 0,
			matchesPlayed = 0,
			matchesWon = 0,
		},
		unlockedWeapons = {
			akv_pulse = true,
			volt_19 = true,
			aero_katana = true,
			pulse_orb = true,
		},
		unlockedSkins = { default_sport = true },
		unlockedWraps = { none = true },
		unlockedCharms = { none = true },
		unlockedFinishers = { holo_shatter = true },
		unlockedEmotes = { shoulder_brush = true },
		loadout = cloneDefaultLoadout(),
		equippedSkin = "default_sport",
		equippedWrap = "none",
		equippedCharm = "none",
		equippedFinisher = "holo_shatter",
		equippedEmote = "shoulder_brush",
		tasks = tasks,
		weaponMastery = mastery,
		mapContracts = mapContracts,
		dailyDayIndex = dayIdx,
		weeklyIndex = weekIdx,
		lastLoginDay = 0,
		dailyRushTokensEarned = 0,
		settings = (function(): GameConfig.PlayerSettings
			local s = table.clone(GameConfig.defaultSettings)
			s.keybinds = BallisticsConfig.CloneDefaultKeybinds()
			return s
		end)(),
		_sessionLock = {
			sessionId = SESSION_ID,
			acquiredAt = nowUnix,
			heartbeatAt = nowUnix,
		},
	}
end

function DataService.SetServerBoostMultiplier(mult: number)
	if isFiniteNumber(mult) then
		ServerBoostMultiplier = math.clamp(mult, 1.0, 2.0)
	end
end

function DataService.GetServerBoostMultiplier(): number
	return ServerBoostMultiplier
end

function DataService.ReconcileRaw(raw: unknown, nowUnix: number?): PlayerProfile
	local now = nowUnix or os.time()
	local def = makeDefaultProfile(now)
	if typeof(raw) ~= "table" then
		return def
	end
	local src = raw :: { [string]: unknown }

	def.keys = readNonNegInt(src.keys, def.keys, 0)
	def.coins = readNonNegInt(src.coins, def.coins, 0)
	def.eventTokens = readNonNegInt(src.eventTokens, def.eventTokens, 0)
	def.xp = readNonNegInt(src.xp, def.xp, 0)
	def.level = readNonNegInt(src.level, def.level, 1)
	def.seasonXp = readNonNegInt(src.seasonXp, 0, 0)
	def.seasonTier = computeSeasonTier(def.seasonXp)
	def.loginStreak = math.clamp(readNonNegInt(src.loginStreak, 1, 1), 1, 7)
	def.wins = readNonNegInt(src.wins, 0, 0)
	def.losses = readNonNegInt(src.losses, 0, 0)
	def.winStreak = readNonNegInt(src.winStreak, 0, 0)
	def.bestStreak = readNonNegInt(src.bestStreak, 0, 0)
	def.rankedElo = readNonNegInt(src.rankedElo, RankedConfig.startingElo, 0)
	def.rankedPeakElo = math.max(def.rankedElo, readNonNegInt(src.rankedPeakElo, def.rankedElo, 0))
	def.rankedWins = readNonNegInt(src.rankedWins, 0, 0)
	def.rankedLosses = readNonNegInt(src.rankedLosses, 0, 0)
	def.rankedPlacements = readNonNegInt(src.rankedPlacements, 0, 0)
	def.rankedShieldDay = readNonNegInt(src.rankedShieldDay, 0, 0)
	def.hasVip = src.hasVip == true
	def.hasSeasonPassPremium = src.hasSeasonPassPremium == true
	def.streakShields = readNonNegInt(src.streakShields, 0, 0)
	def.towerBestWave = math.clamp(readNonNegInt(src.towerBestWave, 0, 0), 0, 10)
	if typeof(src.clanTag) == "string" and src.clanTag ~= "" then
		local cleanTag = CompetitiveConfig.ValidateClanTag(src.clanTag)
		if cleanTag ~= nil then
			def.clanTag = cleanTag
		end
	end
	def.clanXpContributed = readNonNegInt(src.clanXpContributed, 0, 0)
	def.tournamentWins = readNonNegInt(src.tournamentWins, 0, 0)
	if typeof(src.botBestDifficulty) == "string" and CompetitiveConfig.IsValidDifficulty(src.botBestDifficulty) then
		def.botBestDifficulty = src.botBestDifficulty
	end
	def.dailyDayIndex = readNonNegInt(src.dailyDayIndex, def.dailyDayIndex, 0)
	def.weeklyIndex = readNonNegInt(src.weeklyIndex, def.weeklyIndex, 0)
	def.lastLoginDay = readNonNegInt(src.lastLoginDay, 0, 0)
	def.dailyRushTokensEarned = readNonNegInt(src.dailyRushTokensEarned, 0, 0)

	if typeof(src.pendingGiftCredits) == "table" then
		local pg = src.pendingGiftCredits :: { [string]: unknown }
		def.pendingGiftCredits.vip_pass = readNonNegInt(pg.vip_pass, 0, 0)
		def.pendingGiftCredits.season_pass_premium = readNonNegInt(pg.season_pass_premium, 0, 0)
	end

	if typeof(src.processedReceipts) == "table" then
		for _, rid in src.processedReceipts :: { unknown } do
			if typeof(rid) == "string" and #rid > 0 then
				def.processedReceipts = MonetizationConfig.RecordReceiptId(def.processedReceipts, rid)
			end
		end
	end

	if typeof(src.aimTrainerPB) == "table" then
		local pb = src.aimTrainerPB :: { [string]: unknown }
		def.aimTrainerPB.Gridshot = readNonNegInt(pb.Gridshot, 0, 0)
		def.aimTrainerPB.Tracking = readNonNegInt(pb.Tracking, 0, 0)
		def.aimTrainerPB.Headshot = readNonNegInt(pb.Headshot, 0, 0)
	end

	if typeof(src.careerStats) == "table" then
		local cs = src.careerStats :: { [string]: unknown }
		def.careerStats.kills = readNonNegInt(cs.kills, 0, 0)
		def.careerStats.deaths = readNonNegInt(cs.deaths, 0, 0)
		def.careerStats.headshots = readNonNegInt(cs.headshots, 0, 0)
		def.careerStats.matchesPlayed = readNonNegInt(cs.matchesPlayed, 0, 0)
		def.careerStats.matchesWon = readNonNegInt(cs.matchesWon, def.wins, 0)
	end

	if typeof(src.claimedPassTiers) == "table" then
		for k, v in src.claimedPassTiers :: { [string]: unknown } do
			if typeof(k) == "string" and v == true then
				def.claimedPassTiers[k] = true
			end
		end
	end
	if typeof(src.claimedPremiumPassTiers) == "table" then
		for k, v in src.claimedPremiumPassTiers :: { [string]: unknown } do
			if typeof(k) == "string" and v == true then
				def.claimedPremiumPassTiers[k] = true
			end
		end
	end
	if typeof(src.claimedLoginDays) == "table" then
		for k, v in src.claimedLoginDays :: { [string]: unknown } do
			if typeof(k) == "string" and v == true then
				def.claimedLoginDays[k] = true
			end
		end
	end

	if typeof(src.unlockedWeapons) == "table" then
		for wid, ok in src.unlockedWeapons :: { [string]: unknown } do
			if ok == true and typeof(wid) == "string" and WeaponConfig.Get(wid) ~= nil then
				def.unlockedWeapons[wid] = true
			end
		end
	end
	if typeof(src.unlockedSkins) == "table" then
		for sid, ok in src.unlockedSkins :: { [string]: unknown } do
			if ok == true and typeof(sid) == "string" then
				local mapped = LEGACY_SKIN_MAP[sid] or sid
				if SkinsWrapsConfig.SkinsById[mapped] ~= nil then
					def.unlockedSkins[mapped] = true
				end
			end
		end
	end
	if typeof(src.unlockedWraps) == "table" then
		for wid, ok in src.unlockedWraps :: { [string]: unknown } do
			if ok == true and typeof(wid) == "string" and SkinsWrapsConfig.WrapsById[wid] ~= nil then
				def.unlockedWraps[wid] = true
			end
		end
	end
	if typeof(src.unlockedCharms) == "table" then
		for cid, ok in src.unlockedCharms :: { [string]: unknown } do
			if ok == true and typeof(cid) == "string" and SkinsWrapsConfig.CharmsById[cid] ~= nil then
				def.unlockedCharms[cid] = true
			end
		end
	end
	if typeof(src.unlockedFinishers) == "table" then
		for fid, ok in src.unlockedFinishers :: { [string]: unknown } do
			if ok == true and typeof(fid) == "string" and SkinsWrapsConfig.FinishersById[fid] ~= nil then
				def.unlockedFinishers[fid] = true
			end
		end
	end
	if typeof(src.unlockedEmotes) == "table" then
		for eid, ok in src.unlockedEmotes :: { [string]: unknown } do
			if ok == true and typeof(eid) == "string" and SkinsWrapsConfig.EmotesById[eid] ~= nil then
				def.unlockedEmotes[eid] = true
			end
		end
	end

	def.loadout = sanitizeLoadout(src.loadout, def.unlockedWeapons)
	if typeof(src.presets) == "table" then
		local srcPresets = src.presets :: { unknown }
		for i = 1, GameConfig.vipPresetSlots do
			if srcPresets[i] ~= nil then
				def.presets[i] = sanitizeLoadout(srcPresets[i], def.unlockedWeapons)
			end
		end
	end

	if typeof(src.equippedSkin) == "string" then
		local mapped = LEGACY_SKIN_MAP[src.equippedSkin] or src.equippedSkin
		if def.unlockedSkins[mapped] then
			def.equippedSkin = mapped
		end
	end
	if typeof(src.equippedWrap) == "string" and def.unlockedWraps[src.equippedWrap] then
		def.equippedWrap = src.equippedWrap
	end
	if typeof(src.equippedCharm) == "string" and def.unlockedCharms[src.equippedCharm] then
		def.equippedCharm = src.equippedCharm
	end
	if typeof(src.equippedFinisher) == "string" and def.unlockedFinishers[src.equippedFinisher] then
		def.equippedFinisher = src.equippedFinisher
	end
	if typeof(src.equippedEmote) == "string" and def.unlockedEmotes[src.equippedEmote] then
		def.equippedEmote = src.equippedEmote
	end

	local curDay = getUtcDay(now)
	local curWeek = getUtcWeek(now)
	local resetDaily = def.dailyDayIndex ~= curDay
	local resetWeekly = def.weeklyIndex ~= curWeek

	if typeof(src.tasks) == "table" then
		local srcTasks = src.tasks :: { [string]: unknown }
		for _, taskDef in EventsTasksConfig.AllTasks do
			local saved = srcTasks[taskDef.id]
			local shouldReset = (taskDef.scope == "Daily" and resetDaily) or (taskDef.scope == "Weekly" and resetWeekly)
			if not shouldReset and typeof(saved) == "table" then
				local st = saved :: { [string]: unknown }
				def.tasks[taskDef.id] = {
					progress = math.min(taskDef.goal, readNonNegInt(st.progress, 0, 0)),
					claimed = st.claimed == true,
				}
			end
		end
	end

	if resetDaily then
		def.dailyDayIndex = curDay
		def.dailyRushTokensEarned = 0
	end
	if resetWeekly then
		def.weeklyIndex = curWeek
	end

	if typeof(src.weaponMastery) == "table" then
		local srcMastery = src.weaponMastery :: { [string]: unknown }
		for wid, state in def.weaponMastery do
			local saved = srcMastery[wid]
			if typeof(saved) == "table" then
				local sm = saved :: { [string]: unknown }
				state.elims = readNonNegInt(sm.elims, 0, 0)
				if typeof(sm.claimedTiers) == "table" then
					for tierKey, claimed in sm.claimedTiers :: { [string]: unknown } do
						if typeof(tierKey) == "string" and claimed == true then
							state.claimedTiers[tierKey] = true
						end
					end
				end
			end
		end
	end

	if typeof(src.mapContracts) == "table" then
		local srcMc = src.mapContracts :: { [string]: unknown }
		for mid, state in def.mapContracts do
			local saved = srcMc[mid]
			if typeof(saved) == "table" then
				local sm = saved :: { [string]: unknown }
				state.roundsWon = readNonNegInt(sm.roundsWon, 0, 0)
				if typeof(sm.claimedTiers) == "table" then
					for tk, cl in sm.claimedTiers :: { [string]: unknown } do
						if typeof(tk) == "string" and cl == true then
							state.claimedTiers[tk] = true
						end
					end
				end
			end
		end
	end

	if typeof(src.settings) == "table" then
		local ss = src.settings :: { [string]: unknown }
		if isFiniteNumber(ss.fov) then
			def.settings.fov = math.clamp(math.floor(ss.fov :: number), 75, 120)
		end
		if isFiniteNumber(ss.sensitivity) then
			def.settings.sensitivity = math.clamp(ss.sensitivity :: number, 0.1, 2.0)
		end
		if isFiniteNumber(ss.scopedSensitivity) then
			def.settings.scopedSensitivity = math.clamp(ss.scopedSensitivity :: number, 0.2, 2.0)
		end
		if isFiniteNumber(ss.crosshairSize) then
			def.settings.crosshairSize = math.clamp(math.floor(ss.crosshairSize :: number), 4, 20)
		end
		if isFiniteNumber(ss.crosshairGap) then
			def.settings.crosshairGap = math.clamp(math.floor(ss.crosshairGap :: number), 1, 16)
		end
		if isFiniteNumber(ss.crosshairThickness) then
			def.settings.crosshairThickness = math.clamp(math.floor(ss.crosshairThickness :: number), 1, 6)
		end
		if
			ss.crosshairColor == "Cyan"
			or ss.crosshairColor == "Green"
			or ss.crosshairColor == "Gold"
			or ss.crosshairColor == "White"
			or ss.crosshairColor == "Coral"
		then
			def.settings.crosshairColor = ss.crosshairColor
		end
		if ss.crosshairStyle == "Hybrid" or ss.crosshairStyle == "Cross" or ss.crosshairStyle == "Dot" then
			def.settings.crosshairStyle = ss.crosshairStyle
		end
		if typeof(ss.crosshairOutline) == "boolean" then
			def.settings.crosshairOutline = ss.crosshairOutline
		end
		if ss.deviceQueueMode == "Crossplay" or ss.deviceQueueMode == "PC" or ss.deviceQueueMode == "Mobile" then
			def.settings.deviceQueueMode = ss.deviceQueueMode
		end
		if ss.language == "vi" or ss.language == "en" then
			def.settings.language = ss.language
		end
		if typeof(ss.lowGfx) == "boolean" then
			def.settings.lowGfx = ss.lowGfx
		end
		if typeof(ss.autoSprint) == "boolean" then
			def.settings.autoSprint = ss.autoSprint
		end
		if typeof(ss.easySlide) == "boolean" then
			def.settings.easySlide = ss.easySlide
		end
		if typeof(ss.cameraShake) == "boolean" then
			def.settings.cameraShake = ss.cameraShake
		end
		if isFiniteNumber(ss.aimAssistStrength) then
			def.settings.aimAssistStrength = math.clamp(math.floor(ss.aimAssistStrength :: number), 0, 100)
		end
		if typeof(ss.mobileAutoShoot) == "boolean" then
			def.settings.mobileAutoShoot = ss.mobileAutoShoot
		end
		if ss.adsMode == "Hold" or ss.adsMode == "Toggle" then
			def.settings.adsMode = ss.adsMode
		end
		if typeof(ss.invertY) == "boolean" then
			def.settings.invertY = ss.invertY
		end
		if typeof(ss.autoReload) == "boolean" then
			def.settings.autoReload = ss.autoReload
		end
		if ss.damageNumberStyle == "Pop" or ss.damageNumberStyle == "Stack" then
			def.settings.damageNumberStyle = ss.damageNumberStyle
		end
		if typeof(ss.killSound) == "string" and BallisticsConfig.KillSoundById[ss.killSound] ~= nil then
			def.settings.killSound = ss.killSound
		end
		if typeof(ss.colorblindMode) == "string" and BallisticsConfig.PaletteById[ss.colorblindMode] ~= nil then
			def.settings.colorblindMode = ss.colorblindMode
		end
		if typeof(ss.reducedMotion) == "boolean" then
			def.settings.reducedMotion = ss.reducedMotion
		end
		if typeof(ss.killcamEnabled) == "boolean" then
			def.settings.killcamEnabled = ss.killcamEnabled
		end
		if typeof(ss.darkFlash) == "boolean" then
			def.settings.darkFlash = ss.darkFlash
		end
		if typeof(ss.keybinds) == "table" then
			def.settings.keybinds = BallisticsConfig.SanitizeKeybinds(ss.keybinds)
		end
	end

	if def.lastLoginDay ~= curDay then
		if def.lastLoginDay == curDay - 1 then
			def.loginStreak = (def.loginStreak % 7) + 1
			if def.loginStreak == 1 then
				def.claimedLoginDays = {}
			end
		elseif def.lastLoginDay ~= 0 then
			def.loginStreak = 1
			def.claimedLoginDays = {}
		end
		def.lastLoginDay = curDay
	end

	def.schemaVersion = GameConfig.schemaVersion
	def._sessionLock = {
		sessionId = SESSION_ID,
		acquiredAt = now,
		heartbeatAt = now,
	}
	return def
end

local function updateLeaderstats(player: Player, profile: PlayerProfile)
	local ls = player:FindFirstChild("leaderstats")
	local folder: Folder
	if ls ~= nil and ls:IsA("Folder") then
		folder = ls
	else
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"

		local streakVal = Instance.new("IntValue")
		streakVal.Name = "Streak"
		streakVal.Parent = folder

		local winsVal = Instance.new("IntValue")
		winsVal.Name = "Wins"
		winsVal.Parent = folder

		local eloVal = Instance.new("IntValue")
		eloVal.Name = "ELO"
		eloVal.Parent = folder

		folder.Parent = player
	end

	local s = folder:FindFirstChild("Streak")
	if s ~= nil and s:IsA("IntValue") then
		s.Value = profile.winStreak
	end
	local w = folder:FindFirstChild("Wins")
	if w ~= nil and w:IsA("IntValue") then
		w.Value = profile.wins
	end
	local e = folder:FindFirstChild("ELO")
	if e ~= nil and e:IsA("IntValue") then
		e.Value = profile.rankedElo
	end
end

function DataService.Sync(player: Player)
	local profile = Profiles[player]
	if profile == nil then
		return
	end
	player:SetAttribute("HasVIP", profile.hasVip)
	player:SetAttribute("HasSeasonPassPremium", profile.hasSeasonPassPremium)
	player:SetAttribute("ClanTag", profile.clanTag)
	updateLeaderstats(player, profile)
	Remotes.Get("ProfileSync"):FireClient(player, profile)
end

local function isLockHeldByAnotherServer(raw: unknown, nowUnix: number): boolean
	if typeof(raw) ~= "table" then
		return false
	end
	local lock = (raw :: { [string]: unknown })._sessionLock
	if typeof(lock) ~= "table" then
		return false
	end
	local lockTbl = lock :: { [string]: unknown }
	local holder = lockTbl.sessionId
	local hb = lockTbl.heartbeatAt
	if typeof(holder) ~= "string" or holder == "" or holder == SESSION_ID then
		return false
	end
	if typeof(hb) == "number" and (nowUnix - hb) < GameConfig.staleLockTimeoutSec then
		return true
	end
	return false
end

function DataService.LoadAsync(player: Player): PlayerProfile
	local key = `u_{player.UserId}`
	local loaded: unknown = nil
	local acquired = false

	if Store ~= nil then
		local store = Store
		for attempt = 1, 4 do
			local nowUnix = os.time()
			local blocked = false
			local ok, result = pcall(function()
				return store:UpdateAsync(key, function(old: unknown): unknown
					if attempt < 4 and isLockHeldByAnotherServer(old, nowUnix) then
						blocked = true
						return nil
					end
					return DataService.ReconcileRaw(old, nowUnix)
				end)
			end)
			if ok and not blocked and result ~= nil then
				loaded = result
				acquired = true
				break
			end
			-- WHY: Avoid 6s Studio boot hang when "Enable Studio Access to API Services" is disabled
			if not ok and RunService:IsStudio() then
				Store = nil
				break
			end
			task.wait(0.6 * attempt)
		end
	end

	local profile = DataService.ReconcileRaw(loaded, os.time())
	Profiles[player] = profile
	ActiveLocks[player] = acquired or (Store == nil)
	DataService.Sync(player)
	return profile
end

function DataService.SaveAsync(player: Player, releaseLock: boolean?): boolean
	local profile = Profiles[player]
	if profile == nil then
		return false
	end
	if Store == nil then
		return true
	end
	if not ActiveLocks[player] then
		return false
	end
	local store = Store
	local key = `u_{player.UserId}`
	local nowUnix = os.time()
	local snapshot = table.clone(profile)
	if releaseLock == true then
		snapshot._sessionLock = nil
	else
		snapshot._sessionLock = {
			sessionId = SESSION_ID,
			acquiredAt = if profile._sessionLock ~= nil then profile._sessionLock.acquiredAt else nowUnix,
			heartbeatAt = nowUnix,
		}
	end

	for attempt = 1, 3 do
		local aborted = false
		local ok = pcall(function()
			store:UpdateAsync(key, function(old: unknown): unknown
				if isLockHeldByAnotherServer(old, nowUnix) then
					aborted = true
					return nil
				end
				return snapshot
			end)
		end)
		if aborted then
			return false
		end
		if ok then
			return true
		end
		if RunService:IsStudio() then
			Store = nil
			return true
		end
		task.wait(0.4 * attempt)
	end
	return false
end

function DataService.Get(player: Player): PlayerProfile?
	return Profiles[player]
end

function DataService.AddTaskProgress(player: Player, statType: EventsTasksConfig.StatKind, amount: number)
	local profile = Profiles[player]
	if profile == nil or amount <= 0 then
		return
	end
	local changed = false
	for _, taskDef in EventsTasksConfig.AllTasks do
		if taskDef.statType == statType then
			local st = profile.tasks[taskDef.id]
			if st ~= nil and not st.claimed and st.progress < taskDef.goal then
				st.progress = math.min(taskDef.goal, st.progress + amount)
				changed = true
			end
		end
	end
	if changed then
		DataService.Sync(player)
	end
end

function DataService.RecordWeaponElim(player: Player, weaponId: string, isHeadshot: boolean?)
	local profile = Profiles[player]
	if profile == nil then
		return
	end
	profile.careerStats.kills += 1
	if isHeadshot == true then
		profile.careerStats.headshots += 1
	end
	local m = profile.weaponMastery[weaponId]
	if m == nil then
		m = { elims = 0, claimedTiers = {} }
		profile.weaponMastery[weaponId] = m
	end
	m.elims += 1
	for _, ms in EventsTasksConfig.MasteryMilestones do
		if m.elims >= ms.elims and ms.rewardWrap ~= nil then
			profile.unlockedWraps[ms.rewardWrap] = true
		end
	end
end

function DataService.RecordDeath(player: Player)
	local profile = Profiles[player]
	if profile ~= nil then
		profile.careerStats.deaths += 1
	end
end

function DataService.RecordMapRoundWin(player: Player, mapId: string)
	local profile = Profiles[player]
	if profile == nil then
		return
	end
	local mc = profile.mapContracts[mapId]
	if mc == nil then
		mc = { roundsWon = 0, claimedTiers = {} }
		profile.mapContracts[mapId] = mc
	end
	mc.roundsWon += 1
end

function DataService.CheckStreakAndRankUnlocks(player: Player)
	local profile = Profiles[player]
	if profile == nil then
		return
	end
	local tier = RankedConfig.GetTierForElo(profile.rankedPeakElo)
	for _, wrap in SkinsWrapsConfig.Wraps do
		if wrap.streakUnlock > 0 and profile.bestStreak >= wrap.streakUnlock then
			profile.unlockedWraps[wrap.id] = true
		end
		if wrap.rankedUnlock ~= nil and string.sub(tier.id, 1, #wrap.rankedUnlock) == wrap.rankedUnlock then
			profile.unlockedWraps[wrap.id] = true
		end
	end
end

function DataService.GrantRewards(
	player: Player,
	keysDelta: number,
	coinsDelta: number,
	xpDelta: number,
	eventTokensDelta: number?,
	seasonXpDelta: number?
)
	local profile = Profiles[player]
	if profile == nil then
		return
	end

	local nowUnix = os.time()
	local keyMult = EventsTasksConfig.GetKeysMultiplier(nowUnix)
	local vipCoinMult = if profile.hasVip then MonetizationConfig.GamePasses.vip_pass.coinMultiplier else 1.0
	local vipXpMult = if profile.hasVip then MonetizationConfig.GamePasses.vip_pass.xpMultiplier else 1.0
	local totalCoinMult = vipCoinMult * ServerBoostMultiplier
	local totalXpMult = vipXpMult * ServerBoostMultiplier

	local finalKeys = if keysDelta > 0 then math.floor(keysDelta * keyMult + 0.5) else keysDelta
	local finalCoins = if coinsDelta > 0 then math.floor(coinsDelta * totalCoinMult + 0.5) else coinsDelta
	local finalXp = if xpDelta > 0 then math.floor(xpDelta * totalXpMult + 0.5) else xpDelta

	local rawTokens = eventTokensDelta or 0
	local finalTokens = rawTokens
	if rawTokens > 0 then
		local rushRemaining = math.max(0, GameConfig.rewards.dailyRushTokenCap - profile.dailyRushTokensEarned)
		local boosted = math.min(rawTokens, rushRemaining)
		local normal = rawTokens - boosted
		finalTokens = boosted * GameConfig.rewards.dailyRushTokenMult + normal
		if EventsTasksConfig.IsDoubleKeysActive(nowUnix) then
			finalTokens *= 2
		end
		profile.dailyRushTokensEarned += boosted
	end

	profile.keys = math.max(0, profile.keys + finalKeys)
	profile.coins = math.max(0, profile.coins + finalCoins)
	profile.eventTokens = math.max(0, profile.eventTokens + finalTokens)
	profile.xp = math.max(0, profile.xp + finalXp)

	local sXp = seasonXpDelta or math.floor(finalXp * 0.8)
	if sXp > 0 then
		profile.seasonXp += sXp
		profile.seasonTier = computeSeasonTier(profile.seasonXp)
	end

	while profile.xp >= GameConfig.rewards.xpPerLevel do
		profile.xp -= GameConfig.rewards.xpPerLevel
		profile.level += 1
		profile.keys += GameConfig.rewards.levelUpKeys
	end

	DataService.Sync(player)
end

function DataService.RecordTowerBestWave(player: Player, waveNum: number)
	local profile = Profiles[player]
	if profile == nil or not isFiniteNumber(waveNum) then
		return
	end
	local w = math.clamp(math.floor(waveNum), 0, 10)
	if w > profile.towerBestWave then
		profile.towerBestWave = w
		DataService.Sync(player)
	end
end

function DataService.SetClanTag(player: Player, tag: string)
	local profile = Profiles[player]
	if profile == nil then
		return
	end
	local nextTag = ""
	if tag ~= "" then
		local clean = CompetitiveConfig.ValidateClanTag(tag)
		if clean == nil then
			return
		end
		nextTag = clean
	end
	if nextTag ~= profile.clanTag then
		profile.clanXpContributed = 0
		profile.clanTag = nextTag
	end
	DataService.Sync(player)
end

function DataService.AddClanXpContributed(player: Player, amount: number)
	local profile = Profiles[player]
	if profile == nil or not isFiniteNumber(amount) or amount <= 0 then
		return
	end
	profile.clanXpContributed += math.floor(amount)
	DataService.Sync(player)
end

function DataService.RecordTournamentWin(player: Player)
	local profile = Profiles[player]
	if profile == nil then
		return
	end
	profile.tournamentWins += 1
	DataService.Sync(player)
end

function DataService.RecordBotDifficultyVictory(player: Player, difficulty: string)
	local profile = Profiles[player]
	if profile == nil or not CompetitiveConfig.IsValidDifficulty(difficulty) then
		return
	end
	if CompetitiveConfig.IsHigherDifficulty(difficulty, profile.botBestDifficulty) then
		profile.botBestDifficulty = difficulty
		DataService.Sync(player)
	end
end

function DataService.ReleaseAsync(player: Player)
	DataService.SaveAsync(player, true)
	Profiles[player] = nil
	ActiveLocks[player] = nil
end

function DataService.Init()
	-- Lifecycle hook for Service Registry
end

function DataService.Start()
	if Started then
		return
	end
	Started = true

	task.spawn(function()
		while true do
			task.wait(GameConfig.autosaveIntervalSec)
			for _, player in Players:GetPlayers() do
				if Profiles[player] ~= nil then
					task.spawn(function()
						DataService.SaveAsync(player, false)
					end)
				end
			end
		end
	end)

	game:BindToClose(function()
		local active = Players:GetPlayers()
		local remaining = #active
		if remaining == 0 then
			return
		end
		for _, p in active do
			task.spawn(function()
				DataService.SaveAsync(p, true)
				remaining -= 1
			end)
		end
		local deadline = os.clock() + 25
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
