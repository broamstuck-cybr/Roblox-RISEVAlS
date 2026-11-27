--!strict

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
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
	wins: number,
	winStreak: number,
	bestStreak: number,
	unlockedWeapons: { [string]: boolean },
	unlockedSkins: { [string]: boolean },
	unlockedWraps: { [string]: boolean },
	unlockedFinishers: { [string]: boolean },
	loadout: { Primary: string, Secondary: string, Melee: string, Utility: string },
	equippedSkin: string,
	equippedWrap: string,
	equippedFinisher: string,
	tasks: { [string]: TaskProgressState },
	weaponMastery: { [string]: WeaponMasteryState },
	dailyDayIndex: number,
	weeklyIndex: number,
	lastLoginDay: number,
	dailyRushTokensEarned: number,
	settings: GameConfig.PlayerSettings,
	_sessionLock: SessionLockInfo?,
}

local STORE_NAME = "RISEVALS_PROFILE_V2"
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

local function makeDefaultProfile(nowUnix: number): PlayerProfile
	local tasks: { [string]: TaskProgressState } = {}
	for _, t in EventsTasksConfig.AllTasks do
		tasks[t.id] = { progress = 0, claimed = false }
	end

	local mastery: { [string]: WeaponMasteryState } = {}
	for _, w in WeaponConfig.ListAll() do
		mastery[w.id] = { elims = 0, claimedTiers = {} }
	end

	local dayIdx = getUtcDay(nowUnix)
	local weekIdx = getUtcWeek(nowUnix)

	return {
		schemaVersion = GameConfig.schemaVersion,
		keys = 15,
		coins = 150,
		eventTokens = 0,
		xp = 0,
		level = 1,
		wins = 0,
		winStreak = 0,
		bestStreak = 0,
		unlockedWeapons = {
			akv_pulse = true,
			volt_19 = true,
			aero_katana = true,
			pulse_orb = true,
		},
		unlockedSkins = {
			default_sport = true,
		},
		unlockedWraps = {
			none = true,
		},
		unlockedFinishers = {
			holo_shatter = true,
		},
		loadout = {
			Primary = WeaponConfig.DefaultLoadout.Primary,
			Secondary = WeaponConfig.DefaultLoadout.Secondary,
			Melee = WeaponConfig.DefaultLoadout.Melee,
			Utility = WeaponConfig.DefaultLoadout.Utility,
		},
		equippedSkin = "default_sport",
		equippedWrap = "none",
		equippedFinisher = "holo_shatter",
		tasks = tasks,
		weaponMastery = mastery,
		dailyDayIndex = dayIdx,
		weeklyIndex = weekIdx,
		lastLoginDay = 0,
		dailyRushTokensEarned = 0,
		settings = table.clone(GameConfig.defaultSettings),
		_sessionLock = {
			sessionId = SESSION_ID,
			acquiredAt = nowUnix,
			heartbeatAt = nowUnix,
		},
	}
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
	def.wins = readNonNegInt(src.wins, def.wins, 0)
	def.winStreak = readNonNegInt(src.winStreak, def.winStreak, 0)
	def.bestStreak = readNonNegInt(src.bestStreak, def.bestStreak, 0)
	def.dailyDayIndex = readNonNegInt(src.dailyDayIndex, def.dailyDayIndex, 0)
	def.weeklyIndex = readNonNegInt(src.weeklyIndex, def.weeklyIndex, 0)
	def.lastLoginDay = readNonNegInt(src.lastLoginDay, 0, 0)
	def.dailyRushTokensEarned = readNonNegInt(src.dailyRushTokensEarned, 0, 0)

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

	if typeof(src.unlockedFinishers) == "table" then
		for fid, ok in src.unlockedFinishers :: { [string]: unknown } do
			if ok == true and typeof(fid) == "string" and SkinsWrapsConfig.FinishersById[fid] ~= nil then
				def.unlockedFinishers[fid] = true
			end
		end
	end

	if typeof(src.loadout) == "table" then
		local srcLoadout = src.loadout :: { [string]: unknown }
		local p = srcLoadout.Primary
		if typeof(p) == "string" then
			local w = WeaponConfig.Get(p)
			if w ~= nil and w.slot == "Primary" and def.unlockedWeapons[p] then
				def.loadout.Primary = p
			end
		end
		local s = srcLoadout.Secondary
		if typeof(s) == "string" then
			local w = WeaponConfig.Get(s)
			if w ~= nil and w.slot == "Secondary" and def.unlockedWeapons[s] then
				def.loadout.Secondary = s
			end
		end
		local m = srcLoadout.Melee
		if typeof(m) == "string" then
			local w = WeaponConfig.Get(m)
			if w ~= nil and w.slot == "Melee" and def.unlockedWeapons[m] then
				def.loadout.Melee = m
			end
		end
		local u = srcLoadout.Utility
		if typeof(u) == "string" then
			local w = WeaponConfig.Get(u)
			if w ~= nil and w.slot == "Utility" and def.unlockedWeapons[u] then
				def.loadout.Utility = u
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
	if typeof(src.equippedFinisher) == "string" and def.unlockedFinishers[src.equippedFinisher] then
		def.equippedFinisher = src.equippedFinisher
	end

	-- Reconcile tasks (and rotate Daily / Weekly on UTC calendar rollover)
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
		if ss.crosshairColor == "Cyan" or ss.crosshairColor == "Green" or ss.crosshairColor == "Gold" or ss.crosshairColor == "White" then
			def.settings.crosshairColor = ss.crosshairColor
		end
		if ss.crosshairStyle == "Hybrid" or ss.crosshairStyle == "Cross" or ss.crosshairStyle == "Dot" then
			def.settings.crosshairStyle = ss.crosshairStyle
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
	end

	-- Daily login reward (once per UTC day)
	if def.lastLoginDay ~= curDay then
		def.lastLoginDay = curDay
		def.keys += GameConfig.rewards.dailyLoginKeys
		def.coins += GameConfig.rewards.dailyLoginCoins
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

		local lvlVal = Instance.new("IntValue")
		lvlVal.Name = "Level"
		lvlVal.Parent = folder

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
	local l = folder:FindFirstChild("Level")
	if l ~= nil and l:IsA("IntValue") then
		l.Value = profile.level
	end
end

function DataService.Sync(player: Player)
	local profile = Profiles[player]
	if profile == nil then
		return
	end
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
			task.wait(0.6 * attempt)
		end
	end

	local profile = DataService.ReconcileRaw(loaded, os.time())
	Profiles[player] = profile
	ActiveLocks[player] = acquired or (Store == nil)
	DataService.Sync(player)
	return profile
end

function DataService.SaveAsync(player: Player, releaseLock: boolean?)
	local profile = Profiles[player]
	if profile == nil or Store == nil or not ActiveLocks[player] then
		return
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
		local ok = pcall(function()
			store:UpdateAsync(key, function(old: unknown): unknown
				if isLockHeldByAnotherServer(old, nowUnix) then
					return nil
				end
				return snapshot
			end)
		end)
		if ok then
			break
		end
		task.wait(0.4 * attempt)
	end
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

function DataService.RecordWeaponElim(player: Player, weaponId: string)
	local profile = Profiles[player]
	if profile == nil then
		return
	end
	local m = profile.weaponMastery[weaponId]
	if m == nil then
		m = { elims = 0, claimedTiers = {} }
		profile.weaponMastery[weaponId] = m
	end
	m.elims += 1

	-- Automatically unlock Mastery Wraps once elim milestone is achieved
	for _, ms in EventsTasksConfig.MasteryMilestones do
		if m.elims >= ms.elims and ms.rewardWrap ~= nil then
			profile.unlockedWraps[ms.rewardWrap] = true
		end
	end
end

function DataService.CheckStreakUnlocks(player: Player)
	local profile = Profiles[player]
	if profile == nil then
		return
	end
	for _, wrap in SkinsWrapsConfig.Wraps do
		if wrap.streakUnlock > 0 and profile.bestStreak >= wrap.streakUnlock then
			profile.unlockedWraps[wrap.id] = true
		end
	end
end

function DataService.GrantRewards(
	player: Player,
	keysDelta: number,
	coinsDelta: number,
	xpDelta: number,
	eventTokensDelta: number?
)
	local profile = Profiles[player]
	if profile == nil then
		return
	end

	local nowUnix = os.time()
	local keyMult = EventsTasksConfig.GetKeysMultiplier(nowUnix)
	local finalKeys = if keysDelta > 0 then math.floor(keysDelta * keyMult + 0.5) else keysDelta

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
	profile.coins = math.max(0, profile.coins + coinsDelta)
	profile.eventTokens = math.max(0, profile.eventTokens + finalTokens)
	profile.xp = math.max(0, profile.xp + xpDelta)

	while profile.xp >= GameConfig.rewards.xpPerLevel do
		profile.xp -= GameConfig.rewards.xpPerLevel
		profile.level += 1
		profile.keys += GameConfig.rewards.levelUpKeys
	end

	DataService.Sync(player)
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

	-- Periodic background autosave + session lock heartbeat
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

	-- Parallel BindToClose within Roblox's 30s shutdown window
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
