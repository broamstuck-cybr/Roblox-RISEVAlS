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

export type EventModeDef = {
	id: string,
	nameKey: string,
	descKey: string,
	kind: "Standard" | "LTM" | "EventModifier",
	roundsToWin: number,
	hp: number,
	abilityCooldownMult: number,
	keysMultiplier: number,
	eventTokensMultiplier: number,
	rewardEventTokens: number,
	ladderLength: number,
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

local EventsAndModes: { EventModeDef } = {
	{
		id = "standard_duel",
		nameKey = "event_standard_duel",
		descKey = "event_standard_duel_desc",
		kind = "Standard",
		roundsToWin = 5,
		hp = 150,
		abilityCooldownMult = 1.0,
		keysMultiplier = 1.0,
		eventTokensMultiplier = 1.0,
		rewardEventTokens = 0,
		ladderLength = 0,
	},
	{
		id = "gun_game",
		nameKey = "event_gun_game",
		descKey = "event_gun_game_desc",
		kind = "LTM",
		roundsToWin = 1,
		hp = 150,
		abilityCooldownMult = 1.0,
		keysMultiplier = 1.0,
		eventTokensMultiplier = 1.0,
		rewardEventTokens = 35,
		ladderLength = 14,
	},
	{
		id = "shield_surge",
		nameKey = "event_shield_surge",
		descKey = "event_shield_surge_desc",
		kind = "LTM",
		roundsToWin = 5,
		hp = 150,
		abilityCooldownMult = 0.5,
		keysMultiplier = 1.0,
		eventTokensMultiplier = 1.0,
		rewardEventTokens = 35,
		ladderLength = 0,
	},
	{
		id = "double_keys",
		nameKey = "event_double_keys",
		descKey = "event_double_keys_desc",
		kind = "EventModifier",
		roundsToWin = 5,
		hp = 150,
		abilityCooldownMult = 1.0,
		keysMultiplier = 2.0,
		eventTokensMultiplier = 2.0,
		rewardEventTokens = 0,
		ladderLength = 0,
	},
}

local EventsById: { [string]: EventModeDef } = {}
for _, ev in EventsAndModes do
	EventsById[ev.id] = ev
end

local EventsTasksConfig = {
	BeginnerTasks = BeginnerTasks,
	DailyTasks = DailyTasks,
	WeeklyContracts = WeeklyContracts,
	AllTasks = AllTasks,
	TasksById = TasksById,
	MasteryMilestones = MasteryMilestones,
	EventsAndModes = EventsAndModes,
	EventsById = EventsById,
}

function EventsTasksConfig.GetTask(taskId: string): TaskDef?
	return TasksById[taskId]
end

function EventsTasksConfig.GetEvent(eventId: string): EventModeDef?
	return EventsById[eventId]
end

-- Rotates featured LTM cleanly every UTC day (`gun_game` <-> `shield_surge`)
function EventsTasksConfig.GetActiveLtm(unixTimeSec: number): EventModeDef
	local dayIndex = math.max(0, unixTimeSec) // 86400
	if dayIndex % 2 == 0 then
		return EventsById.gun_game
	end
	return EventsById.shield_surge
end

-- Checks if UTC weekend (Saturday/Sunday) activates Double Keys modifier
function EventsTasksConfig.IsDoubleKeysActive(unixTimeSec: number): boolean
	-- 1970-01-01 was Thursday (day 4); Saturday = 2 mod 7, Sunday = 3 mod 7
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
