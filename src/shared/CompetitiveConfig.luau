--!strict

export type BotDifficultyId = "Rookie" | "Contender" | "Onyx" | "Archnemesis"
export type BotArchetypeId = "Rusher" | "Marksman" | "Tank"
export type SeasonalPropGroup = "DefaultProps" | "WinterProps" | "SpookyProps" | "AnniversaryProps" | "SummerProps"

export type BotDifficultyDef = {
	id: string,
	rankIndex: number,
	nameKey: string,
	reactionDelaySec: number,
	accuracyConeDeg: number,
	burstCount: number,
	burstIntervalSec: number,
	slideJumpChance: number,
	jumpPadChance: number,
	damagePerHit: number,
	strafeSpeed: number,
}

export type BracketEntrant = {
	id: string,
	name: string,
	isBot: boolean,
	userId: number?,
	difficulty: string,
	archetype: string,
	clanTag: string,
}

export type BracketMatch = {
	roundIndex: number,
	matchIndex: number,
	entrantA: BracketEntrant?,
	entrantB: BracketEntrant?,
	winnerId: string?,
	status: "Pending" | "Active" | "Done",
}

export type TournamentBracket = {
	rounds: { { BracketMatch } },
	currentRound: number,
	championId: string?,
	championName: string?,
}

export type ReplayFrame = {
	t: number,
	px: number,
	py: number,
	pz: number,
	lx: number,
	ly: number,
	lz: number,
	health: number,
	shotFlash: boolean,
}

local DifficultyOrder: { string } = { "Rookie", "Contender", "Onyx", "Archnemesis" }

local Difficulties: { [string]: BotDifficultyDef } = {
	Rookie = {
		id = "Rookie",
		rankIndex = 1,
		nameKey = "bot_diff_rookie",
		reactionDelaySec = 0.55,
		accuracyConeDeg = 9.5,
		burstCount = 2,
		burstIntervalSec = 0.22,
		slideJumpChance = 0.08,
		jumpPadChance = 0.12,
		damagePerHit = 6,
		strafeSpeed = 14,
	},
	Contender = {
		id = "Contender",
		rankIndex = 2,
		nameKey = "bot_diff_contender",
		reactionDelaySec = 0.34,
		accuracyConeDeg = 6.0,
		burstCount = 3,
		burstIntervalSec = 0.16,
		slideJumpChance = 0.22,
		jumpPadChance = 0.30,
		damagePerHit = 8,
		strafeSpeed = 17,
	},
	Onyx = {
		id = "Onyx",
		rankIndex = 3,
		nameKey = "bot_diff_onyx",
		reactionDelaySec = 0.18,
		accuracyConeDeg = 3.2,
		burstCount = 4,
		burstIntervalSec = 0.12,
		slideJumpChance = 0.42,
		jumpPadChance = 0.55,
		damagePerHit = 10,
		strafeSpeed = 20,
	},
	Archnemesis = {
		id = "Archnemesis",
		rankIndex = 4,
		nameKey = "bot_diff_archnemesis",
		reactionDelaySec = 0.09,
		accuracyConeDeg = 1.4,
		burstCount = 5,
		burstIntervalSec = 0.09,
		slideJumpChance = 0.68,
		jumpPadChance = 0.80,
		damagePerHit = 12,
		strafeSpeed = 23,
	},
}

local ArchetypeOrder: { string } = { "Rusher", "Marksman", "Tank" }

local RESERVED_OR_BLOCKED_TAGS: { [string]: boolean } = {
	ADMIN = true,
	MOD = true,
	DEV = true,
	STAFF = true,
	GM = true,
	SYS = true,
	ROOT = true,
	FUCK = true,
	SHIT = true,
	CUNT = true,
	DICK = true,
	PORN = true,
	NAZI = true,
	SLUT = true,
	BITC = true,
	ASS = true,
	XXX = true,
	SEX = true,
	FAG = true,
	NIG = true,
}

local SeasonalPropGroups: { SeasonalPropGroup } = {
	"DefaultProps",
	"WinterProps",
	"SpookyProps",
	"AnniversaryProps",
	"SummerProps",
}

local CompetitiveConfig = {
	DifficultyOrder = DifficultyOrder,
	Difficulties = Difficulties,
	ArchetypeOrder = ArchetypeOrder,
	SeasonalPropGroups = SeasonalPropGroups,

	TournamentSlots = 8,
	TournamentCountdownSec = 10,
	TournamentRewards = {
		championKeys = 15,
		championCoins = 250,
		championClanXp = 150,
		runnerUpKeys = 6,
		runnerUpCoins = 100,
		runnerUpClanXp = 60,
		semiKeys = 3,
		semiCoins = 50,
		semiClanXp = 30,
	},

	ClanXpRewards = {
		duelWin = 40,
		towerWave = 25,
		towerClear = 150,
		tournamentWin = 150,
	},
	ClanXpPerLevel = 250,

	ReplayWindowSec = 3.0,
	ReplayDurationSec = 2.5,
	ReplaySampleHz = 20,
	ReplayMaxFrames = 60,
}

function CompetitiveConfig.GetDifficulty(diffId: string?): BotDifficultyDef
	if diffId ~= nil and Difficulties[diffId] ~= nil then
		return Difficulties[diffId]
	end
	return Difficulties.Contender
end

function CompetitiveConfig.IsValidDifficulty(diffId: unknown): boolean
	return typeof(diffId) == "string" and Difficulties[diffId] ~= nil
end

function CompetitiveConfig.IsHigherDifficulty(candidate: string, currentBest: string?): boolean
	local cand = Difficulties[candidate]
	if cand == nil then
		return false
	end
	if currentBest == nil or currentBest == "" or Difficulties[currentBest] == nil then
		return true
	end
	return cand.rankIndex > Difficulties[currentBest].rankIndex
end

function CompetitiveConfig.PickArchetypeForDifficulty(diffId: string, seedIndex: number): string
	local idx = ((math.max(1, math.floor(seedIndex)) - 1) % #ArchetypeOrder) + 1
	if diffId == "Archnemesis" and seedIndex % 3 == 0 then
		return "Marksman"
	end
	return ArchetypeOrder[idx]
end

-- Distance-based Smart Bot Weapon Switching:
-- Melee <= 7 studs, Secondary close/low ammo, Primary mid/long (modulated by archetype!)
function CompetitiveConfig.SelectBotWeaponSlot(
	distanceStuds: number,
	primaryMagRemaining: number,
	archetype: string
): "Primary" | "Secondary" | "Melee"
	if distanceStuds ~= distanceStuds then
		return "Primary"
	end
	local meleeRange = if archetype == "Rusher" then 9.0 else 7.0
	if distanceStuds <= meleeRange then
		return "Melee"
	end
	local closeThreshold = if archetype == "Marksman"
		then 14.0
		elseif archetype == "Rusher" then 26.0
		else 20.0
	if primaryMagRemaining <= 0 or distanceStuds <= closeThreshold then
		return "Secondary"
	end
	return "Primary"
end

-- 8-Player Single-Elimination Knockout Bracket (Quarterfinals -> Semifinals -> Finals)
function CompetitiveConfig.CreateBracket(entrants: { BracketEntrant }): TournamentBracket
	local qf: { BracketMatch } = {}
	for i = 1, 4 do
		table.insert(qf, {
			roundIndex = 1,
			matchIndex = i,
			entrantA = entrants[(i - 1) * 2 + 1],
			entrantB = entrants[(i - 1) * 2 + 2],
			winnerId = nil,
			status = "Pending",
		})
	end
	local sf: { BracketMatch } = {}
	for i = 1, 2 do
		table.insert(sf, {
			roundIndex = 2,
			matchIndex = i,
			entrantA = nil,
			entrantB = nil,
			winnerId = nil,
			status = "Pending",
		})
	end
	local finals: { BracketMatch } = {
		{
			roundIndex = 3,
			matchIndex = 1,
			entrantA = nil,
			entrantB = nil,
			winnerId = nil,
			status = "Pending",
		},
	}
	return {
		rounds = { qf, sf, finals },
		currentRound = 1,
		championId = nil,
		championName = nil,
	}
end

function CompetitiveConfig.RecordBracketMatchWinner(
	bracket: TournamentBracket,
	roundIndex: number,
	matchIndex: number,
	winnerId: string
): boolean
	local roundList = bracket.rounds[roundIndex]
	if roundList == nil then
		return false
	end
	local m = roundList[matchIndex]
	if m == nil then
		return false
	end
	local winnerEntrant: BracketEntrant? = nil
	if m.entrantA ~= nil and m.entrantA.id == winnerId then
		winnerEntrant = m.entrantA
	elseif m.entrantB ~= nil and m.entrantB.id == winnerId then
		winnerEntrant = m.entrantB
	else
		return false
	end

	m.winnerId = winnerId
	m.status = "Done"

	if roundIndex < 3 then
		local nextRound = bracket.rounds[roundIndex + 1]
		local nextMatchIdx = math.ceil(matchIndex / 2)
		local target = nextRound[nextMatchIdx]
		if target ~= nil then
			if matchIndex % 2 == 1 then
				target.entrantA = winnerEntrant
			else
				target.entrantB = winnerEntrant
			end
		end
		local allDone = true
		for _, rm in roundList do
			if rm.status ~= "Done" then
				allDone = false
				break
			end
		end
		if allDone then
			bracket.currentRound = roundIndex + 1
		end
	else
		bracket.championId = winnerId
		bracket.championName = if winnerEntrant ~= nil then winnerEntrant.name else winnerId
	end
	return true
end

function CompetitiveConfig.GetRoundLabelKey(roundIndex: number): string
	if roundIndex == 1 then
		return "tourney_round_qf"
	elseif roundIndex == 2 then
		return "tourney_round_sf"
	end
	return "tourney_round_finals"
end

-- Server-Validated Clan Tag (2-4 uppercase alphanumeric, profanity/reserved blocked)
function CompetitiveConfig.ValidateClanTag(raw: unknown): (string?, string?)
	if typeof(raw) ~= "string" then
		return nil, "invalid_format"
	end
	local trimmed = string.upper(string.match(raw, "^%s*(.-)%s*$") or "")
	if #trimmed < 2 or #trimmed > 4 then
		return nil, "invalid_length"
	end
	if string.match(trimmed, "^[A-Z0-9]+$") == nil then
		return nil, "invalid_chars"
	end
	if RESERVED_OR_BLOCKED_TAGS[trimmed] then
		return nil, "reserved_tag"
	end
	return trimmed, nil
end

function CompetitiveConfig.FormatTaggedName(playerName: string, clanTag: string?): string
	if clanTag ~= nil and clanTag ~= "" then
		return `[{clanTag}] {playerName}`
	end
	return playerName
end

function CompetitiveConfig.ComputeClanLevel(totalXp: number): number
	if totalXp ~= totalXp or totalXp < 0 then
		return 1
	end
	return 1 + math.floor(totalXp / CompetitiveConfig.ClanXpPerLevel)
end

-- Circular Killcam Replay Frame Buffer Helpers (3.0s @ 20Hz = 60 frame cap)
function CompetitiveConfig.PushReplayFrame(frames: { ReplayFrame }, frame: ReplayFrame, maxFrames: number?): ()
	local cap = math.max(1, maxFrames or CompetitiveConfig.ReplayMaxFrames)
	table.insert(frames, frame)
	while #frames > cap do
		table.remove(frames, 1)
	end
end

function CompetitiveConfig.SliceReplayFrames(
	frames: { ReplayFrame },
	nowSec: number,
	durationSec: number?
): { ReplayFrame }
	local dur = durationSec or CompetitiveConfig.ReplayDurationSec
	local minTime = nowSec - dur
	local out: { ReplayFrame } = {}
	for _, f in frames do
		if f.t >= minTime then
			table.insert(out, f)
		end
	end
	return out
end

-- Exact 11/11 Seasonal Theme -> 5 LobbySeasonalProps Folder Mapping
function CompetitiveConfig.GetSeasonalPropGroup(themeId: string?): SeasonalPropGroup
	if themeId == nil or themeId == "" then
		return "DefaultProps"
	end
	if string.sub(themeId, 1, 8) == "festive_" then
		return "WinterProps"
	elseif string.sub(themeId, 1, 7) == "spooky_" then
		return "SpookyProps"
	elseif
		string.sub(themeId, 1, 9) == "birthday_"
		or string.sub(themeId, 1, 10) == "valentine_"
		or themeId == "april_fools"
	then
		return "AnniversaryProps"
	elseif string.sub(themeId, 1, 7) == "summer_" or string.sub(themeId, 1, 6) == "lucky_" then
		return "SummerProps"
	end
	return "DefaultProps"
end

return table.freeze(CompetitiveConfig)
