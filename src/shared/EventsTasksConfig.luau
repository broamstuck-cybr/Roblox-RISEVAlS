--!strict

export type TaskScope = "Beginner" | "Daily" | "Weekly"
export type StatKind =
	"RangeVisit"
	| "RangeBots"
	| "Slides"
	| "Dashes"
	| "OrbThrows"
	| "MatchesPlayed"
	| "Eliminations"
	| "MatchesWon"
	| "Headshots"
	| "RoundsWon"

export type TaskDef = {
	id: string,
	nameKey: string,
	scope: TaskScope,
	statType: StatKind,
	goal: number,
	rewardKeys: number,
	rewardCoins: number,
	rewardEventTokens: number,
}

export type MasteryMilestoneDef = {
	tier: number,
	elims: number,
	rewardKeys: number,
	rewardCoins: number,
	rewardWrap: string?,
}

export type MapContractDef = {
	tier: number,
	roundsWon: number,
	rewardKeys: number,
	rewardCoins: number,
	rewardCharm: string?,
}

export type EventModeDef = {
	id: string,
	nameKey: string,
	descKey: string,
	kind: "Duel" | "Ranked" | "Arcade" | "LTM" | "EventModifier",
	roundsToWin: number,
	scoreLimit: number,
	timeLimitSec: number,
	hp: number,
	abilityCooldownMult: number,
	keysMultiplier: number,
	eventTokensMultiplier: number,
	rewardEventTokens: number,
	ladderLength: number,
	forcedMap: string?,
	bannedWeapons: { string },
	damageMultiplier: number?,
	forceBigHead: boolean?,
}

local BeginnerTasks: { TaskDef } = {
	{ id = "beg_range", nameKey = "task_beg_range", scope = "Beginner", statType = "RangeVisit", goal = 1, rewardKeys = 1, rewardCoins = 25, rewardEventTokens = 0 },
	{ id = "beg_targets", nameKey = "task_beg_targets", scope = "Beginner", statType = "RangeBots", goal = 5, rewardKeys = 1, rewardCoins = 40, rewardEventTokens = 0 },
	{ id = "beg_slide", nameKey = "task_beg_slide", scope = "Beginner", statType = "Slides", goal = 3, rewardKeys = 1, rewardCoins = 40, rewardEventTokens = 0 },
	{ id = "beg_scythe_dash", nameKey = "task_beg_scythe_dash", scope = "Beginner", statType = "Dashes", goal = 3, rewardKeys = 2, rewardCoins = 50, rewardEventTokens = 0 },
	{ id = "beg_orb", nameKey = "task_beg_orb", scope = "Beginner", statType = "OrbThrows", goal = 1, rewardKeys = 2, rewardCoins = 50, rewardEventTokens = 0 },
	{ id = "beg_play", nameKey = "task_beg_play", scope = "Beginner", statType = "MatchesPlayed", goal = 1, rewardKeys = 3, rewardCoins = 75, rewardEventTokens = 0 },
	{ id = "beg_elims", nameKey = "task_beg_elims", scope = "Beginner", statType = "Eliminations", goal = 5, rewardKeys = 3, rewardCoins = 75, rewardEventTokens = 0 },
	{ id = "beg_win", nameKey = "task_beg_win", scope = "Beginner", statType = "MatchesWon", goal = 1, rewardKeys = 5, rewardCoins = 120, rewardEventTokens = 0 },
}

local DailyTasks: { TaskDef } = {
	{ id = "daily_play_5", nameKey = "task_daily_play_5", scope = "Daily", statType = "MatchesPlayed", goal = 5, rewardKeys = 1, rewardCoins = 100, rewardEventTokens = 10 },
	{ id = "daily_elim_15", nameKey = "task_daily_elim_15", scope = "Daily", statType = "Eliminations", goal = 15, rewardKeys = 2, rewardCoins = 150, rewardEventTokens = 15 },
	{ id = "daily_win_2", nameKey = "task_daily_win_2", scope = "Daily", statType = "MatchesWon", goal = 2, rewardKeys = 3, rewardCoins = 200, rewardEventTokens = 20 },
}

local WeeklyContracts: { TaskDef } = {
	{ id = "weekly_play_12", nameKey = "task_weekly_play_12", scope = "Weekly", statType = "MatchesPlayed", goal = 12, rewardKeys = 2, rewardCoins = 250, rewardEventTokens = 25 },
	{ id = "weekly_elim_40", nameKey = "task_weekly_elim_40", scope = "Weekly", statType = "Eliminations", goal = 40, rewardKeys = 3, rewardCoins = 350, rewardEventTokens = 35 },
	{ id = "weekly_win_12", nameKey = "task_weekly_win_12", scope = "Weekly", statType = "MatchesWon", goal = 12, rewardKeys = 5, rewardCoins = 500, rewardEventTokens = 50 },
}

local AllTasks: { TaskDef } = {}
local TasksById: { [string]: TaskDef } = {}
local function registerGroup(list: { TaskDef })
	for _, t in list do
		table.insert(AllTasks, t)
		TasksById[t.id] = t
	end
end
registerGroup(BeginnerTasks)
registerGroup(DailyTasks)
registerGroup(WeeklyContracts)

local MasteryMilestones: { MasteryMilestoneDef } = {
	{ tier = 1, elims = 5, rewardKeys = 2, rewardCoins = 50, rewardWrap = nil },
	{ tier = 2, elims = 20, rewardKeys = 5, rewardCoins = 200, rewardWrap = nil },
	{ tier = 3, elims = 50, rewardKeys = 10, rewardCoins = 0, rewardWrap = "gold_mastery" },
	{ tier = 4, elims = 150, rewardKeys = 15, rewardCoins = 0, rewardWrap = "diamond_facet" },
	{ tier = 5, elims = 300, rewardKeys = 25, rewardCoins = 0, rewardWrap = "void_matter" },
}

local MapContracts: { MapContractDef } = {
	{ tier = 1, roundsWon = 10, rewardKeys = 2, rewardCoins = 100, rewardCharm = nil },
	{ tier = 2, roundsWon = 40, rewardKeys = 4, rewardCoins = 250, rewardCharm = nil },
	{ tier = 3, roundsWon = 100, rewardKeys = 8, rewardCoins = 500, rewardCharm = nil },
	{ tier = 4, roundsWon = 300, rewardKeys = 15, rewardCoins = 1000, rewardCharm = nil },
	{ tier = 5, roundsWon = 600, rewardKeys = 25, rewardCoins = 1500, rewardCharm = nil },
	{ tier = 6, roundsWon = 1000, rewardKeys = 40, rewardCoins = 0, rewardCharm = "arena_diorama" },
}

local EventsAndModes: { EventModeDef } = {
	{ id = "standard_duel", nameKey = "event_standard_duel", descKey = "event_standard_duel_desc", kind = "Duel", roundsToWin = 5, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 1.0, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 0, ladderLength = 0, forcedMap = nil, bannedWeapons = {  } },
	{ id = "ranked_duel", nameKey = "event_ranked_duel", descKey = "event_ranked_duel_desc", kind = "Ranked", roundsToWin = 5, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 1.0, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 0, ladderLength = 0, forcedMap = nil, bannedWeapons = {  } },
	{ id = "arcade_tdm", nameKey = "event_arcade_tdm", descKey = "event_arcade_tdm_desc", kind = "Arcade", roundsToWin = 5, scoreLimit = 25, timeLimitSec = 480, hp = 100, abilityCooldownMult = 1.0, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 0, ladderLength = 0, forcedMap = nil, bannedWeapons = { "pulse_horn", "aegis_shield", "prism_smoke", "prism_flash" } },
	{ id = "arcade_ffa", nameKey = "event_arcade_ffa", descKey = "event_arcade_ffa_desc", kind = "Arcade", roundsToWin = 5, scoreLimit = 20, timeLimitSec = 480, hp = 100, abilityCooldownMult = 1.0, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 0, ladderLength = 0, forcedMap = nil, bannedWeapons = { "pulse_horn", "aegis_shield", "prism_smoke", "prism_flash" } },
	{ id = "gun_game", nameKey = "event_gun_game", descKey = "event_gun_game_desc", kind = "LTM", roundsToWin = 5, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 1.0, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 35, ladderLength = 20, forcedMap = nil, bannedWeapons = {  } },
	{ id = "mirror_matchup", nameKey = "event_mirror_matchup", descKey = "event_mirror_matchup_desc", kind = "LTM", roundsToWin = 5, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 1.0, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 35, ladderLength = 0, forcedMap = nil, bannedWeapons = {  } },
	{ id = "spleef", nameKey = "event_spleef", descKey = "event_spleef_desc", kind = "LTM", roundsToWin = 3, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 1.0, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 40, ladderLength = 0, forcedMap = "spleef_grid", bannedWeapons = {  } },
	{ id = "shield_surge", nameKey = "event_shield_surge", descKey = "event_shield_surge_desc", kind = "LTM", roundsToWin = 5, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 0.5, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 35, ladderLength = 0, forcedMap = nil, bannedWeapons = {  } },
	{ id = "double_trouble", nameKey = "event_double_trouble", descKey = "event_double_trouble_desc", kind = "LTM", roundsToWin = 5, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 1.0, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 40, ladderLength = 0, forcedMap = nil, bannedWeapons = {  }, damageMultiplier = 2.0 },
	{ id = "big_head", nameKey = "event_big_head", descKey = "event_big_head_desc", kind = "LTM", roundsToWin = 5, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 1.0, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 40, ladderLength = 0, forcedMap = nil, bannedWeapons = {  }, forceBigHead = true },
	{ id = "budget_duels", nameKey = "event_budget_duels", descKey = "event_budget_duels_desc", kind = "LTM", roundsToWin = 5, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 1.0, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 35, ladderLength = 0, forcedMap = nil, bannedWeapons = {  } },
	{ id = "rng_chaos", nameKey = "event_rng_chaos", descKey = "event_rng_chaos_desc", kind = "LTM", roundsToWin = 5, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 0.8, keysMultiplier = 1.0, eventTokensMultiplier = 1.0, rewardEventTokens = 45, ladderLength = 0, forcedMap = nil, bannedWeapons = {  } },
	{ id = "double_keys", nameKey = "event_double_keys", descKey = "event_double_keys_desc", kind = "EventModifier", roundsToWin = 5, scoreLimit = 0, timeLimitSec = 90, hp = 150, abilityCooldownMult = 1.0, keysMultiplier = 2.0, eventTokensMultiplier = 2.0, rewardEventTokens = 0, ladderLength = 0, forcedMap = nil, bannedWeapons = {  } },
}

local EventsById: { [string]: EventModeDef } = {}
for _, ev in EventsAndModes do
	EventsById[ev.id] = ev
end

local LTM_ROTATION: { string } = {
	"gun_game",
	"mirror_matchup",
	"spleef",
	"shield_surge",
	"double_trouble",
	"big_head",
	"budget_duels",
	"rng_chaos",
}

local EventsTasksConfig = {
	BeginnerTasks = BeginnerTasks,
	DailyTasks = DailyTasks,
	WeeklyContracts = WeeklyContracts,
	AllTasks = AllTasks,
	TasksById = TasksById,
	MasteryMilestones = MasteryMilestones,
	MapContracts = MapContracts,
	EventsAndModes = EventsAndModes,
	EventsById = EventsById,
}

function EventsTasksConfig.GetTask(taskId: string): TaskDef?
	return TasksById[taskId]
end

function EventsTasksConfig.GetEvent(eventId: string): EventModeDef?
	return EventsById[eventId]
end

function EventsTasksConfig.GetActiveLtm(unixTimeSec: number): EventModeDef
	local dayIndex = math.max(0, unixTimeSec) // 86400
	local id = LTM_ROTATION[(dayIndex % #LTM_ROTATION) + 1]
	return EventsById[id] or EventsById.gun_game
end

function EventsTasksConfig.GetActiveArcade(unixTimeSec: number): EventModeDef
	local hourIndex = math.max(0, unixTimeSec) // 3600
	return if (hourIndex % 2 == 0) then EventsById.arcade_tdm else EventsById.arcade_ffa
end

function EventsTasksConfig.IsDoubleKeysActive(unixTimeSec: number): boolean
	local dayIndex = math.max(0, unixTimeSec) // 86400
	local dow = dayIndex % 7
	return dow == 2 or dow == 3
end

function EventsTasksConfig.GetKeysMultiplier(unixTimeSec: number): number
	if EventsTasksConfig.IsDoubleKeysActive(unixTimeSec) then
		return EventsById.double_keys.keysMultiplier
	end
	return 1.0
end

return table.freeze(EventsTasksConfig)
