--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local ArcadeService = require(script.Parent.ArcadeService)
local CombatService = require(script.Parent.CombatService)
local DataService = require(script.Parent.DataService)
local MonetizationService = require(script.Parent.MonetizationService)
local PrivateServerService = require(script.Parent.PrivateServerService)
local RankedService = require(script.Parent.RankedService)
local TrainingService = require(script.Parent.TrainingService)
local WorldBuilder = require(script.Parent.WorldBuilder)

export type WorldData = {
	lobbySpawn: CFrame,
	pads: { WorldBuilder.PadRef },
	arenas: { [string]: WorldBuilder.ArenaRef },
	rangeBots: { Model },
	leaderboardGui: SurfaceGui?,
	leaderboardGuis: { wins: SurfaceGui?, streak: SurfaceGui?, ranked: SurfaceGui? }?,
	lightingEffects: { atmosphere: string, colorCorrection: string, bloom: string, sunRays: string }?,
	trainingZone: BasePart?,
	aimTrainerBounds: BasePart?,
	aimTrainerScoreLabel: TextLabel?,
}

type MatchStatsRow = {
	name: string,
	team: string,
	kills: number,
	deaths: number,
	assists: number,
	streak: number,
	pingMs: number,
}

type ActiveMatch = {
	id: string,
	mode: string,
	eventId: string,
	isBotDuel: boolean,
	isRanked: boolean,
	isArcade: boolean,
	isGunGame: boolean,
	isMirror: boolean,
	isSpleef: boolean,
	isFfa: boolean,
	teamA: { Player },
	teamB: { Player },
	duelBot: Model?,
	scoreA: number,
	scoreB: number,
	round: number,
	phase: string,
	mapId: string,
	votes: { [Player]: string },
	bannedWeapons: { [string]: boolean },
	aliveA: number,
	aliveB: number,
	roundActive: boolean,
	stats: { [Player]: { kills: number, deaths: number, assists: number } },
	gunGameTier: { [Player]: number },
}

local MatchService = {}
local WorldDataRef: WorldData? = nil
local PlayerMatch: { [Player]: ActiveMatch } = {}
local PlayerDevice: { [Player]: string } = {}
local MatchCounter = 0
local Started = false

local function allParticipants(match: ActiveMatch): { Player }
	local list: { Player } = {}
	for _, p in match.teamA do
		table.insert(list, p)
	end
	for _, p in match.teamB do
		table.insert(list, p)
	end
	return list
end

local function isInTeam(list: { Player }, player: Player): boolean
	for _, p in list do
		if p == player then
			return true
		end
	end
	return false
end

local function buildScoreboardRows(match: ActiveMatch): { MatchStatsRow }
	local rows: { MatchStatsRow } = {}
	for _, p in allParticipants(match) do
		local st = match.stats[p] or { kills = 0, deaths = 0, assists = 0 }
		local prof = DataService.Get(p)
		local pingMs = math.floor(p:GetNetworkPing() * 1000 + 0.5)
		table.insert(rows, {
			name = p.Name,
			team = if match.isFfa then "FFA" elseif isInTeam(match.teamA, p) then "A" else "B",
			kills = st.kills,
			deaths = st.deaths,
			assists = st.assists,
			streak = if prof ~= nil then prof.winStreak else 0,
			pingMs = pingMs,
		})
	end
	return rows
end

local function broadcastToMatch(match: ActiveMatch, payload: { [string]: unknown })
	payload.eventId = match.eventId
	payload.mode = match.mode
	payload.isRanked = match.isRanked
	payload.scoreboard = buildScoreboardRows(match)
	local re = Remotes.Get("MatchStateUpdate")
	for _, p in allParticipants(match) do
		if p.Parent ~= nil then
			local perPlayer = table.clone(payload)
			if match.isGunGame then
				local tier = match.gunGameTier[p] or 1
				perPlayer.gunGameTier = tier
				perPlayer.gunGameMax = #WeaponConfig.GunGameOrder
				perPlayer.gunGameWeaponId = WeaponConfig.GunGameOrder[tier]
			end
			re:FireClient(p, perPlayer)
		end
	end
end

local function setBarriers(arena: WorldBuilder.ArenaRef, active: boolean)
	for _, bar in arena.barriers do
		bar.CanCollide = active
		bar.Transparency = if active then 0.42 else 1
	end
end

local function resetArenaProps(arena: WorldBuilder.ArenaRef)
	for _, desc in arena.folder:GetDescendants() do
		if desc:IsA("Model") and CollectionService:HasTag(desc, "ExplosiveCanister") then
			local maxHp = desc:GetAttribute("MaxHealth")
			desc:SetAttribute("Health", if typeof(maxHp) == "number" then maxHp else 50)
			for _, part in desc:GetDescendants() do
				if part:IsA("BasePart") then
					part.Transparency = 0
					part.CanCollide = true
					part.CanQuery = true
				end
			end
		end
	end
	ArcadeService.ResetBreakableTiles(arena.folder)
end

local function teleportPlayerAsync(player: Player, cf: CFrame, maxHp: number)
	local char = player.Character
	if char == nil then
		player:LoadCharacterAsync()
		char = player.Character
	end
	if char == nil then
		return
	end
	PrivateServerService.ApplyToCharacter(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum ~= nil then
		hum.MaxHealth = maxHp
		hum.Health = maxHp
		hum.WalkSpeed = GameConfig.baseWalkSpeed
	end
	char:PivotTo(cf)
	CombatService.ResetLoadoutAmmo(player)
end

local function runDuelBotAI(match: ActiveMatch, bot: Model)
	task.spawn(function()
		local dir = 1
		local elapsed = 0
		while match.roundActive and bot.Parent ~= nil do
			local hum = bot:FindFirstChildOfClass("Humanoid")
			local root = bot.PrimaryPart
			if hum == nil or hum.Health <= 0 or root == nil then
				break
			end
			elapsed += 0.1
			if elapsed >= 1.6 then
				elapsed = 0
				dir = -dir
			end
			local target: Player? = match.teamA[1]
			local tChar = if target ~= nil then target.Character else nil
			local tRoot = if tChar ~= nil then tChar:FindFirstChild("HumanoidRootPart") else nil
			if tChar ~= nil and tRoot ~= nil and tRoot:IsA("BasePart") then
				local look = CFrame.lookAt(root.Position, Vector3.new(tRoot.Position.X, root.Position.Y, tRoot.Position.Z))
				local strafePos = root.Position + look.RightVector * (dir * 1.45)
				local delta = Vector3.new(strafePos.X - root.Position.X, 0, strafePos.Z - root.Position.Z)
				for _, p in bot:GetChildren() do
					if p:IsA("BasePart") then
						p.CFrame = p.CFrame + delta
					end
				end
				if math.random() < 0.12 then
					local tHum = tChar:FindFirstChildOfClass("Humanoid")
					if tHum ~= nil and tHum.Health > 0 then
						local rp = RaycastParams.new()
						rp.FilterType = Enum.RaycastFilterType.Exclude
						rp.FilterDescendantsInstances = { bot }
						local hit = Workspace:Raycast(
							root.Position + Vector3.new(0, 1.5, 0),
							(tRoot.Position - root.Position).Unit * 160,
							rp
						)
						if hit ~= nil and hit.Instance:IsDescendantOf(tChar) then
							tHum:TakeDamage(8)
						end
					end
				end
			end
			task.wait(0.1)
		end
	end)
end

local function writeMonolith(gui: SurfaceGui?, text: string)
	if gui == nil then
		return
	end
	local body = gui:FindFirstChild("Entries", true) or gui:FindFirstChild("LeaderboardList", true)
	if body ~= nil and body:IsA("TextLabel") then
		body.Text = text
	end
end

local function updateLobbyLeaderboards()
	local wd = WorldDataRef
	if wd == nil then
		return
	end
	local entries: { { name: string, wins: number, streak: number } } = {}
	for _, p in Players:GetPlayers() do
		local prof = DataService.Get(p)
		if prof ~= nil then
			table.insert(entries, { name = p.Name, wins = prof.wins, streak = prof.winStreak })
		end
	end

	-- Top Streaks
	table.sort(entries, function(a, b)
		if a.streak ~= b.streak then
			return a.streak > b.streak
		end
		return a.wins > b.wins
	end)
	local streakLines: { string } = {}
	for i = 1, math.min(5, #entries) do
		local e = entries[i]
		table.insert(streakLines, `#{i} {e.name} · Streak:{e.streak} · W:{e.wins}`)
	end
	local streakTxt = if #streakLines > 0 then table.concat(streakLines, "\n") else "Step onto a Duel Pad to claim #1!"
	writeMonolith(wd.leaderboardGui, streakTxt)

	if wd.leaderboardGuis ~= nil then
		writeMonolith(wd.leaderboardGuis.streak, streakTxt)

		-- Top Wins
		table.sort(entries, function(a, b)
			return a.wins > b.wins
		end)
		local winLines: { string } = {}
		for i = 1, math.min(5, #entries) do
			local e = entries[i]
			table.insert(winLines, `#{i} {e.name} · {e.wins} Wins`)
		end
		writeMonolith(wd.leaderboardGuis.wins, if #winLines > 0 then table.concat(winLines, "\n") else "Win duels to climb Top Wins!")

		-- Top Ranked ELO
		writeMonolith(wd.leaderboardGuis.ranked, RankedService.GetTopRankedLines(5))
	end
end

local function pickVoteCandidates(pool: { MapRegistry.MapDef }, count: number): { MapRegistry.MapDef }
	local copy = table.clone(pool)
	local chosen: { MapRegistry.MapDef } = {}
	for _ = 1, math.min(count, #copy) do
		local idx = math.random(1, #copy)
		table.insert(chosen, copy[idx])
		table.remove(copy, idx)
	end
	return chosen
end

local function startMatch(mode: string, eventId: string, teamA: { Player }, teamB: { Player }, isBotDuel: boolean)
	local wd = WorldDataRef
	if wd == nil then
		return
	end
	local evDef = ArcadeService.GetModeSpec(eventId)
	local isRanked = eventId == "ranked_duel"
	local isGunGame = eventId == "gun_game"
	local isMirror = ArcadeService.IsMirrorMode(eventId)
	local isSpleef = ArcadeService.IsSpleefMode(eventId)
	local isArcade = evDef.kind == "Arcade"
	local isFfa = eventId == "arcade_ffa"

	MatchCounter += 1
	local stats: { [Player]: { kills: number, deaths: number, assists: number } } = {}
	local ggTiers: { [Player]: number } = {}
	for _, p in teamA do
		stats[p] = { kills = 0, deaths = 0, assists = 0 }
		ggTiers[p] = 1
	end
	for _, p in teamB do
		stats[p] = { kills = 0, deaths = 0, assists = 0 }
		ggTiers[p] = 1
	end

	local match: ActiveMatch = {
		id = `M_{MatchCounter}`,
		mode = mode,
		eventId = eventId,
		isBotDuel = isBotDuel,
		isRanked = isRanked,
		isArcade = isArcade,
		isGunGame = isGunGame,
		isMirror = isMirror,
		isSpleef = isSpleef,
		isFfa = isFfa,
		teamA = teamA,
		teamB = teamB,
		duelBot = nil,
		scoreA = 0,
		scoreB = 0,
		round = 0,
		phase = "MapVote",
		mapId = MapRegistry.Maps[1].id,
		votes = {},
		bannedWeapons = ArcadeService.BuildBannedWeaponSet(eventId),
		aliveA = #teamA,
		aliveB = if isBotDuel then 1 else #teamB,
		roundActive = false,
		stats = stats,
		gunGameTier = ggTiers,
	}

	for _, p in allParticipants(match) do
		PlayerMatch[p] = match
		TrainingService.ForceExitTraining(p)
		CombatService.ResetDamageLog(p)
	end

	task.spawn(function()
		local psRules = PrivateServerService.GetRules()
		local mapPool = MapRegistry.Maps

		-- Phase 0 (Ranked Only): Map Ban (1/team) + Weapon Ban (2/team)
		if isRanked then
			match.phase = "RankedBan"
			local banSession = RankedService.CreateBanSession(teamA, teamB)
			local banDur = if isBotDuel then 6 else GameConfig.rankedBanSec
			broadcastToMatch(match, {
				phase = "RankedBan",
				timeLeft = banDur,
				maps = pickVoteCandidates(MapRegistry.Maps, 6),
				scoreA = 0,
				scoreB = 0,
			})
			task.wait(banDur)
			RankedService.CloseBanSession(banSession)
			mapPool = RankedService.GetAllowedMaps(banSession)
			match.bannedWeapons = banSession.bannedWeapons
		end

		-- Phase 1: Map Voting (or forced spleef_grid / Private Server forcedMapId)
		local bestMap = MapRegistry.Maps[1].id
		if isSpleef then
			bestMap = MapRegistry.SpleefArena.id
		elseif not isRanked and psRules.forcedMapId ~= nil and MapRegistry.ById[psRules.forcedMapId] ~= nil then
			bestMap = psRules.forcedMapId
		else
			local candidates = pickVoteCandidates(mapPool, 5)
			local voteDur = if isBotDuel then 4 else GameConfig.mapVoteSec
			match.phase = "MapVote"
			broadcastToMatch(match, {
				phase = "MapVote",
				timeLeft = voteDur,
				maps = candidates,
				scoreA = 0,
				scoreB = 0,
			})
			task.wait(voteDur)

			local counts: { [string]: number } = {}
			for _, mid in match.votes do
				counts[mid] = (counts[mid] or 0) + 1
			end
			bestMap = candidates[1].id
			local bestCount = -1
			for _, m in candidates do
				local c = counts[m.id] or 0
				if c > bestCount then
					bestCount = c
					bestMap = m.id
				end
			end
		end
		match.mapId = bestMap
		local arena = wd.arenas[bestMap] or wd.arenas[MapRegistry.Maps[1].id]

		-- Phase 2: Loadout Selection (skipped for Gun Game, Mirror, Spleef)
		if not isGunGame and not isMirror and not isSpleef then
			match.phase = "Loadout"
			local loadDur = if isBotDuel then 5 else GameConfig.loadoutPhaseSec
			broadcastToMatch(match, {
				phase = "Loadout",
				timeLeft = loadDur,
				mapId = bestMap,
				scoreA = match.scoreA,
				scoreB = match.scoreB,
			})
			task.wait(loadDur)
		end

		local isRespawnMode = ArcadeService.IsArcadeRespawnMode(eventId)
		local targetScore = if isArcade
			then evDef.scoreLimit
			elseif isGunGame then 1
			else evDef.roundsToWin
		local matchHp = if not isRanked and psRules.maxHp ~= GameConfig.maxHp then psRules.maxHp else evDef.hp

		-- Phase 3: Match Loop
		while match.scoreA < targetScore and match.scoreB < targetScore do
			local anyHuman = false
			for _, p in allParticipants(match) do
				if p.Parent ~= nil then
					anyHuman = true
					break
				end
			end
			if not anyHuman then
				break
			end

			match.round += 1
			match.aliveA = #match.teamA
			match.aliveB = if isBotDuel then 1 else #match.teamB
			setBarriers(arena, true)
			resetArenaProps(arena)

			local roundOverride: WeaponConfig.Loadout? = if isSpleef
				then ArcadeService.GetSpleefLoadout()
				elseif isMirror then ArcadeService.PickMirrorLoadout(match.round)
				else nil

			for idx, p in match.teamA do
				if p.Parent ~= nil then
					local spawns = if isFfa and #arena.ffaSpawns > 0 then arena.ffaSpawns else arena.teamASpawns
					local sp = spawns[((idx - 1) % #spawns) + 1]
					CombatService.ResetDamageLog(p)
					teleportPlayerAsync(p, sp, matchHp)
					local forced = if isGunGame then WeaponConfig.GunGameOrder[match.gunGameTier[p] or 1] else nil
					CombatService.SetMatchModifiers(p, forced, evDef.abilityCooldownMult, roundOverride, match.bannedWeapons)
				end
			end
			for idx, p in match.teamB do
				if p.Parent ~= nil then
					local spawns = if isFfa and #arena.ffaSpawns > 0 then arena.ffaSpawns else arena.teamBSpawns
					local sp = spawns[((idx + #match.teamA - 1) % #spawns) + 1]
					CombatService.ResetDamageLog(p)
					teleportPlayerAsync(p, sp, matchHp)
					local forced = if isGunGame then WeaponConfig.GunGameOrder[match.gunGameTier[p] or 1] else nil
					CombatService.SetMatchModifiers(p, forced, evDef.abilityCooldownMult, roundOverride, match.bannedWeapons)
				end
			end

			if match.duelBot ~= nil then
				match.duelBot:Destroy()
				match.duelBot = nil
			end
			if isBotDuel then
				local bot = WorldBuilder.BuildPracticeBot(arena.folder, arena.teamBSpawns[1], "RISEVALS_DuelBot")
				bot:SetAttribute("IsDuelBot", true)
				local bHum = bot:FindFirstChildOfClass("Humanoid")
				if bHum ~= nil then
					bHum.MaxHealth = matchHp
					bHum.Health = matchHp
				end
				match.duelBot = bot
			end

			match.phase = "Countdown"
			local isMatchPoint = (not isRespawnMode)
				and (match.scoreA == (targetScore - 1) or match.scoreB == (targetScore - 1))
			broadcastToMatch(match, {
				phase = "Countdown",
				round = match.round,
				timeLeft = GameConfig.roundCountdownSec,
				scoreA = match.scoreA,
				scoreB = match.scoreB,
				mapId = bestMap,
				matchPoint = isMatchPoint,
				overrideLoadout = roundOverride,
			})
			task.wait(GameConfig.roundCountdownSec)

			setBarriers(arena, false)
			match.phase = "Combat"
			match.roundActive = true
			if match.duelBot ~= nil then
				runDuelBotAI(match, match.duelBot)
			end

			local roundDur = if isRespawnMode then math.max(180, evDef.timeLimitSec) else GameConfig.roundTimeSec
			local roundEndAt = os.clock() + roundDur
			broadcastToMatch(match, {
				phase = "Combat",
				round = match.round,
				timeLeft = roundDur,
				scoreA = match.scoreA,
				scoreB = match.scoreB,
				mapId = bestMap,
				matchPoint = isMatchPoint,
				overrideLoadout = roundOverride,
			})

			while match.roundActive and os.clock() < roundEndAt do
				if isRespawnMode then
					if isBotDuel and match.duelBot ~= nil then
						local bh = match.duelBot:FindFirstChildOfClass("Humanoid")
						if bh ~= nil and bh.Health <= 0 then
							match.duelBot:Destroy()
							local sp = arena.teamBSpawns[math.random(1, #arena.teamBSpawns)]
							local nextBot = WorldBuilder.BuildPracticeBot(arena.folder, sp, "RISEVALS_DuelBot")
							nextBot:SetAttribute("IsDuelBot", true)
							local nHum = nextBot:FindFirstChildOfClass("Humanoid")
							if nHum ~= nil then
								nHum.MaxHealth = matchHp
								nHum.Health = matchHp
							end
							match.duelBot = nextBot
							runDuelBotAI(match, nextBot)
						end
					end
					for _, p in allParticipants(match) do
						local c = p.Character
						local h = if c ~= nil then c:FindFirstChildOfClass("Humanoid") else nil
						if p.Parent ~= nil and (c == nil or h == nil or h.Health <= 0) then
							local spawns = if isFfa and #arena.ffaSpawns > 0
								then arena.ffaSpawns
								elseif isInTeam(match.teamA, p) then arena.teamASpawns
								else arena.teamBSpawns
							teleportPlayerAsync(p, spawns[math.random(1, #spawns)], matchHp)
							local forced = if isGunGame then WeaponConfig.GunGameOrder[match.gunGameTier[p] or 1] else nil
							CombatService.SetMatchModifiers(p, forced, evDef.abilityCooldownMult, roundOverride, match.bannedWeapons)
						end
					end
					if match.scoreA >= targetScore or match.scoreB >= targetScore then
						match.roundActive = false
						break
					end
				else
					local aLive = 0
					for _, p in match.teamA do
						local h = if p.Character ~= nil then p.Character:FindFirstChildOfClass("Humanoid") else nil
						if h ~= nil and h.Health > 0 then
							aLive += 1
						end
					end
					local bLive = 0
					if isBotDuel then
						local bh = if match.duelBot ~= nil then match.duelBot:FindFirstChildOfClass("Humanoid") else nil
						if bh ~= nil and bh.Health > 0 then
							bLive = 1
						end
					else
						for _, p in match.teamB do
							local h = if p.Character ~= nil then p.Character:FindFirstChildOfClass("Humanoid") else nil
							if h ~= nil and h.Health > 0 then
								bLive += 1
							end
						end
					end
					match.aliveA = aLive
					match.aliveB = bLive
					if aLive == 0 or bLive == 0 then
						match.roundActive = false
						break
					end
				end
				task.wait(0.15)
			end
			match.roundActive = false

			if isRespawnMode then
				break
			end

			local winner = if match.aliveA >= match.aliveB then "A" else "B"
			if winner == "A" then
				match.scoreA += 1
				for _, p in match.teamA do
					DataService.AddTaskProgress(p, "RoundsWon", 1)
					DataService.RecordMapRoundWin(p, bestMap)
					DataService.GrantRewards(p, 0, GameConfig.rewards.roundWinCoins, 20, 0, 25)
				end
			else
				match.scoreB += 1
				for _, p in match.teamB do
					DataService.AddTaskProgress(p, "RoundsWon", 1)
					DataService.RecordMapRoundWin(p, bestMap)
					DataService.GrantRewards(p, 0, GameConfig.rewards.roundWinCoins, 20, 0, 25)
				end
			end

			match.phase = "RoundEnd"
			broadcastToMatch(match, {
				phase = "RoundEnd",
				winnerTeam = winner,
				scoreA = match.scoreA,
				scoreB = match.scoreB,
				timeLeft = GameConfig.roundEndBannerSec,
			})
			task.wait(GameConfig.roundEndBannerSec)
		end

		if match.duelBot ~= nil then
			match.duelBot:Destroy()
			match.duelBot = nil
		end

		local matchWinner = if match.scoreA >= match.scoreB then "A" else "B"
		local winTeam = if matchWinner == "A" then match.teamA else match.teamB
		local loseTeam = if matchWinner == "A" then match.teamB else match.teamA

		if isRanked then
			RankedService.ApplyMatchOutcome(winTeam, loseTeam)
		else
			local isLtm = evDef.kind == "LTM"
			for _, p in allParticipants(match) do
				local profile = DataService.Get(p)
				if profile ~= nil then
					local won = isInTeam(winTeam, p)
					profile.careerStats.matchesPlayed += 1
					DataService.AddTaskProgress(p, "MatchesPlayed", 1)
					if won then
						profile.wins += 1
						profile.careerStats.matchesWon += 1
						profile.winStreak += 1
						if profile.winStreak > profile.bestStreak then
							profile.bestStreak = profile.winStreak
						end
						DataService.CheckStreakAndRankUnlocks(p)
						DataService.AddTaskProgress(p, "MatchesWon", 1)
						DataService.GrantRewards(
							p,
							GameConfig.rewards.matchWinKeys,
							GameConfig.rewards.matchWinCoins,
							GameConfig.rewards.matchWinXp,
							if isLtm then GameConfig.rewards.ltmWinEventTokens else 0,
							GameConfig.rewards.seasonXpWin
						)
					else
						profile.losses += 1
						if profile.winStreak > 0 and MonetizationService.TryConsumeStreakShield(p) then
							Remotes.Get("MonetizationNotice"):FireClient(p, {
								code = "streak_shield_used",
								streak = profile.winStreak,
							})
						else
							profile.winStreak = 0
						end
						DataService.GrantRewards(
							p,
							GameConfig.rewards.matchLossKeys,
							GameConfig.rewards.matchLossCoins,
							GameConfig.rewards.matchLossXp,
							if isLtm then GameConfig.rewards.ltmLossEventTokens else 0,
							GameConfig.rewards.seasonXpLoss
						)
					end
				end
			end
		end

		updateLobbyLeaderboards()
		match.phase = "MatchEnd"
		broadcastToMatch(match, {
			phase = "MatchEnd",
			winnerTeam = matchWinner,
			scoreA = match.scoreA,
			scoreB = match.scoreB,
			timeLeft = GameConfig.matchEndReturnSec,
		})
		task.wait(GameConfig.matchEndReturnSec)

		for _, p in allParticipants(match) do
			PlayerMatch[p] = nil
			CombatService.SetMatchModifiers(p, nil, 1.0, nil, {})
			CombatService.ResetDamageLog(p)
			if p.Parent ~= nil then
				teleportPlayerAsync(p, wd.lobbySpawn, PrivateServerService.GetRules().maxHp)
				Remotes.Get("MatchStateUpdate"):FireClient(p, {
					phase = "Lobby",
					scoreA = 0,
					scoreB = 0,
					eventId = EventsTasksConfig.GetActiveLtm(os.time()).id,
				})
			end
		end
	end)
end

local function isCompatibleQueue(p1: Player, p2: Player): boolean
	local prof1 = DataService.Get(p1)
	local prof2 = DataService.Get(p2)
	local m1: string = if prof1 ~= nil then prof1.settings.deviceQueueMode else "Crossplay"
	local m2: string = if prof2 ~= nil then prof2.settings.deviceQueueMode else "Crossplay"
	local d1: string = PlayerDevice[p1] or "PC"
	local d2: string = PlayerDevice[p2] or "PC"
	if m1 == "PC" then
		if d2 ~= "PC" then
			return false
		end
	elseif m1 == "Mobile" then
		if d2 ~= "Mobile" then
			return false
		end
	end
	if m2 == "PC" then
		if d1 ~= "PC" then
			return false
		end
	elseif m2 == "Mobile" then
		if d1 ~= "Mobile" then
			return false
		end
	end
	return true
end

function MatchService.IsPlayerInMatch(player: Player): boolean
	return PlayerMatch[player] ~= nil
end

function MatchService.Init()
	-- Lifecycle hook for Service Registry
end

function MatchService.Start(worldData: WorldData)
	if Started then
		return
	end
	Started = true
	WorldDataRef = worldData

	CombatService.SetCallbacks(
		function(attacker: Player, victim: Player?, _victimName: string, _weaponId: string, isHeadshot: boolean)
			local xp = GameConfig.rewards.eliminationXp
				+ (if isHeadshot then GameConfig.rewards.headshotBonusXp else 0)
			DataService.GrantRewards(attacker, 0, GameConfig.rewards.eliminationCoins, xp, 0, GameConfig.rewards.seasonXpElim)

			local m = PlayerMatch[attacker]
			if m == nil then
				return
			end
			local aStat = m.stats[attacker]
			if aStat ~= nil then
				aStat.kills += 1
			end
			if victim ~= nil then
				local vStat = m.stats[victim]
				if vStat ~= nil then
					vStat.deaths += 1
				end
			end

			-- Arcade TDM/FFA scoring
			if m.isArcade and m.roundActive then
				if isInTeam(m.teamA, attacker) then
					m.scoreA += 1
				else
					m.scoreB += 1
				end
				broadcastToMatch(m, {
					phase = "Combat",
					round = m.round,
					scoreA = m.scoreA,
					scoreB = m.scoreB,
					mapId = m.mapId,
				})
			elseif m.isGunGame and m.roundActive then
				local curTier = m.gunGameTier[attacker] or 1
				local nextTier = curTier + 1
				if nextTier > #WeaponConfig.GunGameOrder then
					if isInTeam(m.teamA, attacker) then
						m.scoreA = 1
					else
						m.scoreB = 1
					end
					m.roundActive = false
				else
					m.gunGameTier[attacker] = nextTier
					local nextWid = WeaponConfig.GunGameOrder[nextTier]
					CombatService.SetMatchModifiers(attacker, nextWid, 1.0, nil, {})
					broadcastToMatch(m, {
						phase = "Combat",
						round = m.round,
						scoreA = m.scoreA,
						scoreB = m.scoreB,
						mapId = m.mapId,
					})
				end
			end
		end,
		function(attacker: Player, victim: Player): boolean
			local mA = PlayerMatch[attacker]
			local mB = PlayerMatch[victim]
			if mA == nil or mA ~= mB or mA.phase ~= "Combat" then
				return false
			end
			if mA.isFfa then
				return attacker ~= victim
			end
			if isInTeam(mA.teamA, attacker) and isInTeam(mA.teamA, victim) then
				return false
			end
			if isInTeam(mA.teamB, attacker) and isInTeam(mA.teamB, victim) then
				return false
			end
			return true
		end
	)

	Remotes.Get("VoteMap").OnServerEvent:Connect(function(player: Player, mapId: unknown)
		local m = PlayerMatch[player]
		if m ~= nil and m.phase == "MapVote" and typeof(mapId) == "string" and MapRegistry.ById[mapId] ~= nil then
			m.votes[player] = mapId
		end
	end)

	Remotes.Get("SelectLoadout").OnServerEvent:Connect(function(player: Player, slotName: unknown, weaponId: unknown)
		local profile = DataService.Get(player)
		if profile == nil or typeof(slotName) ~= "string" or typeof(weaponId) ~= "string" then
			return
		end
		local def = WeaponConfig.Get(weaponId)
		if def == nil or def.slot ~= slotName or not profile.unlockedWeapons[weaponId] then
			return
		end
		if slotName == "Primary" then
			profile.loadout.Primary = weaponId
		elseif slotName == "Secondary" then
			profile.loadout.Secondary = weaponId
		elseif slotName == "Melee" then
			profile.loadout.Melee = weaponId
		elseif slotName == "Utility" then
			profile.loadout.Utility = weaponId
		end
		CombatService.ResetLoadoutAmmo(player)
		DataService.Sync(player)
	end)

	Remotes.Get("DeviceReport").OnServerEvent:Connect(function(player: Player, deviceType: unknown)
		if deviceType == "Mobile" or deviceType == "PC" or deviceType == "Gamepad" then
			PlayerDevice[player] = deviceType
		end
	end)

	-- Patrolling shooting-range practice bots
	task.spawn(function()
		local t = 0
		while true do
			t += 0.05
			for _, bot in worldData.rangeBots do
				local home = bot:GetAttribute("HomeCFrame")
				local patrolRange = bot:GetAttribute("PatrolRange")
				local patrolSpeed = bot:GetAttribute("PatrolSpeed")
				if bot.Parent ~= nil and typeof(home) == "CFrame" and typeof(patrolRange) == "number" and patrolRange > 0 then
					local spd = if typeof(patrolSpeed) == "number" then patrolSpeed else 1.5
					local offsetX = math.sin(t * spd) * patrolRange
					local root = bot.PrimaryPart
					if root ~= nil then
						local desired = home * CFrame.new(offsetX, 0, 0)
						local delta = desired.Position - root.Position
						for _, ch in bot:GetChildren() do
							if ch:IsA("BasePart") then
								ch.CFrame = ch.CFrame + delta
							end
						end
					end
				end
			end
			task.wait(0.05)
		end
	end)

	-- Poll all 9 physical Lobby Duel Pads every 0.35s
	task.spawn(function()
		while true do
			local nowUnix = os.time()
			local activeLtm = EventsTasksConfig.GetActiveLtm(nowUnix)
			local activeArcade = EventsTasksConfig.GetActiveArcade(nowUnix)

			for _, pad in worldData.pads do
				local onPad: { Player } = {}
				local pPos = pad.part.Position
				for _, player in Players:GetPlayers() do
					if PlayerMatch[player] == nil then
						local char = player.Character
						local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
						if hrp ~= nil and hrp:IsA("BasePart") then
							if
								math.abs(hrp.Position.X - pPos.X) <= 8.5
								and math.abs(hrp.Position.Z - pPos.Z) <= 8.5
								and math.abs(hrp.Position.Y - pPos.Y) <= 8
							then
								table.insert(onPad, player)
							end
						end
					end
				end

				local needed = if pad.isBotDuel then 1 else pad.teamSize * 2
				local isRankedPad = pad.mode == "ranked_1v1"
				local isArcadePad = pad.mode == "arcade_tdm" or pad.mode == "arcade_ffa"

				if isRankedPad then
					pad.label.Text = `RANKED 1v1\n{#onPad} / 2 (or Bot)`
				elseif isArcadePad then
					local aName = if activeArcade.id == "arcade_tdm" then "ARCADE TDM" else "ARCADE FFA"
					pad.label.Text = `{aName}\n{#onPad} / 2+`
				elseif pad.isLtm then
					pad.label.Text = `LTM: {string.upper(activeLtm.id)}\n{#onPad} / 1 (Bot) or 2`
				elseif pad.isBotDuel then
					pad.label.Text = `1v1 BOT PRACTICE\n{if #onPad >= 1 then "Starting..." else "Step to Start"}`
				else
					pad.label.Text = `{string.upper(pad.mode)} DUEL\n{#onPad} / {needed}`
				end

				if isRankedPad and #onPad >= 2 then
					startMatch("ranked_1v1", "ranked_duel", { onPad[1] }, { onPad[2] }, false)
				elseif isRankedPad and #onPad == 1 then
					startMatch("ranked_1v1", "ranked_duel", { onPad[1] }, {}, true)
				elseif isArcadePad and #onPad >= 2 then
					local half = #onPad // 2
					local tA: { Player } = {}
					local tB: { Player } = {}
					for i = 1, #onPad do
						if i <= half then
							table.insert(tA, onPad[i])
						else
							table.insert(tB, onPad[i])
						end
					end
					startMatch(pad.mode, activeArcade.id, tA, tB, false)
				elseif isArcadePad and #onPad == 1 then
					startMatch(pad.mode, activeArcade.id, { onPad[1] }, {}, true)
				elseif pad.isLtm and #onPad >= 2 then
					startMatch("ltm_event", activeLtm.id, { onPad[1] }, { onPad[2] }, false)
				elseif pad.isLtm and #onPad == 1 then
					startMatch("ltm_event", activeLtm.id, { onPad[1] }, {}, true)
				elseif pad.isBotDuel and #onPad >= 1 then
					startMatch(pad.mode, "standard_duel", { onPad[1] }, {}, true)
				elseif not pad.isBotDuel and #onPad >= needed then
					local anchor = onPad[1]
					local filtered: { Player } = { anchor }
					for i = 2, #onPad do
						if isCompatibleQueue(anchor, onPad[i]) then
							table.insert(filtered, onPad[i])
						end
						if #filtered >= needed then
							break
						end
					end
					if #filtered >= needed then
						local tA: { Player } = {}
						local tB: { Player } = {}
						for i = 1, pad.teamSize do
							table.insert(tA, filtered[i])
							table.insert(tB, filtered[i + pad.teamSize])
						end
						startMatch(pad.mode, "standard_duel", tA, tB, false)
					end
				end
			end
			task.wait(0.35)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		PlayerMatch[player] = nil
		PlayerDevice[player] = nil
	end)
end

return MatchService
