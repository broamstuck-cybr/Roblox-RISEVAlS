--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CompetitiveConfig = require(Shared:WaitForChild("CompetitiveConfig"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local BotAIService = require(script.Parent.BotAIService)
local ClanService = require(script.Parent.ClanService)
local CombatService = require(script.Parent.CombatService)
local DataService = require(script.Parent.DataService)
local MonetizationService = require(script.Parent.MonetizationService)
local PrivateServerService = require(script.Parent.PrivateServerService)
local TrainingService = require(script.Parent.TrainingService)
local WorldBuilder = require(script.Parent.WorldBuilder)

type ActiveTournament = {
	bracket: CompetitiveConfig.TournamentBracket,
	humans: { Player },
	eliminatedHumans: { [Player]: boolean },
	activeDuelA: Player?,
	activeDuelB: Player?,
	activeDuelBot: Model?,
	phase: string,
	aborted: boolean,
}

local TournamentService = {}

local WorldDataRef: WorldBuilder.WorldData? = nil
local IsInPvpMatchFn: ((player: Player) -> boolean)? = nil
local IsInTowerFn: ((player: Player) -> boolean)? = nil
local QueuePlayers: { Player } = {}
local QueueCountdownEndAt: number? = nil
local ForceStartRequested = false
local CurrentTournament: ActiveTournament? = nil
local PlayerInTournament: { [Player]: boolean } = {}
local LastActionAt: { [Player]: number } = {}
local Started = false

local BOT_NAMES = {
	"Nova",
	"Apex",
	"Vortex",
	"Cipher",
	"Kestrel",
	"Prism",
	"Vector",
	"Zenith",
}

local function isInQueue(player: Player): boolean
	for _, p in QueuePlayers do
		if p == player then
			return true
		end
	end
	return false
end

local function removeFromQueue(player: Player)
	for i = #QueuePlayers, 1, -1 do
		if QueuePlayers[i] == player then
			table.remove(QueuePlayers, i)
		end
	end
	if #QueuePlayers == 0 then
		QueueCountdownEndAt = nil
		ForceStartRequested = false
	end
end

local function serializeBracket(bracket: CompetitiveConfig.TournamentBracket): { [string]: unknown }
	local roundsOut: { { [string]: unknown } } = {}
	for rIdx, rList in bracket.rounds do
		local mOut: { [string]: unknown } = {}
		for mIdx, m in rList do
			mOut[tostring(mIdx)] = {
				roundIndex = m.roundIndex,
				matchIndex = m.matchIndex,
				nameA = if m.entrantA ~= nil then CompetitiveConfig.FormatTaggedName(m.entrantA.name, m.entrantA.clanTag) else "TBD",
				nameB = if m.entrantB ~= nil then CompetitiveConfig.FormatTaggedName(m.entrantB.name, m.entrantB.clanTag) else "TBD",
				idA = if m.entrantA ~= nil then m.entrantA.id else "",
				idB = if m.entrantB ~= nil then m.entrantB.id else "",
				winnerId = m.winnerId or "",
				status = m.status,
			}
		end
		roundsOut[rIdx] = mOut
	end
	return {
		currentRound = bracket.currentRound,
		roundLabelKey = CompetitiveConfig.GetRoundLabelKey(bracket.currentRound),
		championName = bracket.championName or "",
		rounds = roundsOut,
	}
end

local function buildUpdatePayload(player: Player): { [string]: unknown }
	local t = CurrentTournament
	local countdownLeft = if QueueCountdownEndAt ~= nil then math.max(0, math.ceil(QueueCountdownEndAt - os.clock())) else 0
	return {
		active = t ~= nil,
		inQueue = isInQueue(player),
		inTournament = PlayerInTournament[player] == true,
		queueCount = #QueuePlayers,
		maxSlots = CompetitiveConfig.TournamentSlots,
		countdownLeft = countdownLeft,
		phase = if t ~= nil then t.phase else "Lobby",
		bracket = if t ~= nil then serializeBracket(t.bracket) else nil,
	}
end

local function broadcastTournamentState()
	local re = Remotes.Get("TournamentUpdate")
	for _, p in Players:GetPlayers() do
		if p.Parent ~= nil then
			re:FireClient(p, buildUpdatePayload(p))
		end
	end
end

local function teleportPlayerAsync(player: Player, cf: CFrame, maxHp: number)
	player:SetAttribute("ActiveMatchMaxHp", maxHp)
	local char = player.Character
	local existingHum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	if char == nil or existingHum == nil or existingHum.Health <= 0 or existingHum:GetState() == Enum.HumanoidStateType.Dead then
		player:LoadCharacterAsync()
		char = player.Character
	end
	if char == nil then
		return
	end
	PrivateServerService.ApplyToCharacter(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum ~= nil then
		hum.UseJumpPower = true
		hum.MaxHealth = maxHp
		hum.Health = maxHp
		hum.WalkSpeed = GameConfig.baseWalkSpeed
		hum.JumpPower = GameConfig.jumpPower
	end
	char:PivotTo(cf)
	CombatService.ResetLoadoutAmmo(player)
end

local function sendEliminatedToSpectate(t: ActiveTournament, eliminated: Player, watchTarget: Player?)
	t.eliminatedHumans[eliminated] = true
	if eliminated.Parent == nil then
		return
	end
	local wd = WorldDataRef
	if wd ~= nil then
		teleportPlayerAsync(eliminated, wd.lobbySpawn, PrivateServerService.GetRules().maxHp)
	end
	if watchTarget ~= nil and watchTarget ~= eliminated and watchTarget.Parent ~= nil then
		Remotes.Get("SpectateUpdate"):FireClient(eliminated, {
			active = true,
			targetUserId = watchTarget.UserId,
			targetName = watchTarget.Name,
			index = 1,
			total = 1,
		})
	end
end

local function resolveEntrantPlayer(e: CompetitiveConfig.BracketEntrant): Player?
	if e.isBot or e.userId == nil then
		return nil
	end
	local p = Players:GetPlayerByUserId(e.userId)
	if p ~= nil and p.Parent ~= nil and PlayerInTournament[p] then
		return p
	end
	return nil
end

local function runTournamentMatch(
	t: ActiveTournament,
	arena: WorldBuilder.ArenaRef,
	mapDef: MapRegistry.MapDef,
	eA: CompetitiveConfig.BracketEntrant,
	eB: CompetitiveConfig.BracketEntrant
): string
	local pA: Player? = resolveEntrantPlayer(eA)
	local pB: Player? = resolveEntrantPlayer(eB)

	-- Bot vs Bot resolves cleanly & deterministically by difficulty weighting so humans never wait
	local hasHuman = (pA ~= nil) or (pB ~= nil)
	if not hasHuman then
		local rA = CompetitiveConfig.GetDifficulty(eA.difficulty).rankIndex + math.random() * 1.4
		local rB = CompetitiveConfig.GetDifficulty(eB.difficulty).rankIndex + math.random() * 1.4
		task.wait(0.8)
		return if rA >= rB then eA.id else eB.id
	end

	local arenaCenter = Vector3.new(mapDef.originOffset[1], mapDef.originOffset[2], mapDef.originOffset[3])
	local halfSpan = math.min(mapDef.sizeX, mapDef.sizeZ) * 0.5 - 12
	local spA = arena.teamASpawns[1] or CFrame.new(arenaCenter + Vector3.new(0, 5, 40))
	local spB = arena.teamBSpawns[1] or CFrame.new(arenaCenter + Vector3.new(0, 5, -40))

	local fightActive = true
	t.activeDuelA = pA
	t.activeDuelB = pB
	t.activeDuelBot = nil

	CombatService.ClearArenaHazards()
	if pA ~= nil then
		TrainingService.ForceExitTraining(pA)
		CombatService.ResetDamageLog(pA)
		CombatService.SetMatchModifiers(pA, nil, 1.0, nil, {}, 1.0)
		Remotes.Get("SpectateUpdate"):FireClient(pA, { active = false })
		teleportPlayerAsync(pA, spA, GameConfig.maxHp)
		MonetizationService.SyncVipAura(pA)
	end
	if pB ~= nil then
		TrainingService.ForceExitTraining(pB)
		CombatService.ResetDamageLog(pB)
		CombatService.SetMatchModifiers(pB, nil, 1.0, nil, {}, 1.0)
		Remotes.Get("SpectateUpdate"):FireClient(pB, { active = false })
		teleportPlayerAsync(pB, spB, GameConfig.maxHp)
		MonetizationService.SyncVipAura(pB)
	end

	-- Put eliminated tournament spectators onto active fighter POV
	local watchTarget: Player? = if pA ~= nil then pA else pB
	for elimP in t.eliminatedHumans do
		if elimP.Parent ~= nil and watchTarget ~= nil then
			Remotes.Get("SpectateUpdate"):FireClient(elimP, {
				active = true,
				targetUserId = watchTarget.UserId,
				targetName = watchTarget.Name,
				index = 1,
				total = 1,
			})
		end
	end

	-- Spawn Smart Bot opponent if one side is a bot
	local botSide: "A" | "B"? = nil
	if pA == nil then
		botSide = "A"
		local bot = BotAIService.SpawnDuelBot(arena.folder, spA, eA.difficulty, eA.archetype, eA.name)
		t.activeDuelBot = bot
		BotAIService.RunSmartBotAI(bot, eA.difficulty, eA.archetype, function(): { Player }
			return if pB ~= nil then { pB } else {}
		end, function(): boolean
			return fightActive and not t.aborted
		end, arenaCenter, halfSpan, arena.jumpPads)
	elseif pB == nil then
		botSide = "B"
		local bot = BotAIService.SpawnDuelBot(arena.folder, spB, eB.difficulty, eB.archetype, eB.name)
		t.activeDuelBot = bot
		local humanTarget = pA
		BotAIService.RunSmartBotAI(bot, eB.difficulty, eB.archetype, function(): { Player }
			return { humanTarget }
		end, function(): boolean
			return fightActive and not t.aborted
		end, arenaCenter, halfSpan, arena.jumpPads)
	end

	local deadline = os.clock() + 45
	local winnerId = eA.id
	while fightActive and not t.aborted and os.clock() < deadline do
		local aAlive = false
		if pA ~= nil and pA.Parent ~= nil and PlayerInTournament[pA] then
			local h = if pA.Character ~= nil then pA.Character:FindFirstChildOfClass("Humanoid") else nil
			aAlive = h ~= nil and h.Health > 0
		elseif botSide == "A" and t.activeDuelBot ~= nil and t.activeDuelBot.Parent ~= nil then
			local bh = t.activeDuelBot:FindFirstChildOfClass("Humanoid")
			aAlive = bh ~= nil and bh.Health > 0
		end

		local bAlive = false
		if pB ~= nil and pB.Parent ~= nil and PlayerInTournament[pB] then
			local h = if pB.Character ~= nil then pB.Character:FindFirstChildOfClass("Humanoid") else nil
			bAlive = h ~= nil and h.Health > 0
		elseif botSide == "B" and t.activeDuelBot ~= nil and t.activeDuelBot.Parent ~= nil then
			local bh = t.activeDuelBot:FindFirstChildOfClass("Humanoid")
			bAlive = bh ~= nil and bh.Health > 0
		end

		if not aAlive or not bAlive then
			winnerId = if aAlive then eA.id else eB.id
			break
		end
		task.wait(0.15)
	end

	fightActive = false
	if t.activeDuelBot ~= nil then
		t.activeDuelBot:Destroy()
		t.activeDuelBot = nil
	end
	t.activeDuelA = nil
	t.activeDuelB = nil

	if winnerId == eA.id and pB ~= nil then
		sendEliminatedToSpectate(t, pB, pA)
	elseif winnerId == eB.id and pA ~= nil then
		sendEliminatedToSpectate(t, pA, pB)
	end
	return winnerId
end

local function launchTournament(humans: { Player })
	local wd = WorldDataRef
	if wd == nil or CurrentTournament ~= nil or #humans == 0 then
		return
	end

	local mapDef = MapRegistry.Maps[1]
	local arena = wd.arenas[mapDef.id]
	if arena == nil then
		return
	end

	local eligibleHumans: { Player } = {}
	for _, p in humans do
		local busy = (IsInPvpMatchFn ~= nil and IsInPvpMatchFn(p))
			or (IsInTowerFn ~= nil and IsInTowerFn(p))
			or PlayerInTournament[p] == true
		if p.Parent ~= nil and not busy and #eligibleHumans < CompetitiveConfig.TournamentSlots then
			table.insert(eligibleHumans, p)
		end
	end
	if #eligibleHumans == 0 then
		table.clear(QueuePlayers)
		QueueCountdownEndAt = nil
		ForceStartRequested = false
		broadcastTournamentState()
		return
	end

	local entrants: { CompetitiveConfig.BracketEntrant } = {}
	for _, p in eligibleHumans do
		local tagAttr = p:GetAttribute("ClanTag")
		table.insert(entrants, {
			id = `P_{p.UserId}`,
			name = p.Name,
			isBot = false,
			userId = p.UserId,
			difficulty = BotAIService.GetPlayerDifficulty(p),
			archetype = "Rusher",
			clanTag = if typeof(tagAttr) == "string" then tagAttr else "",
		})
		PlayerInTournament[p] = true
		TrainingService.ForceExitTraining(p)
	end

	-- Automatic Smart-Bot backfill to complete full 8-entrant Single-Elimination Bracket!
	local botIdx = 0
	while #entrants < CompetitiveConfig.TournamentSlots do
		botIdx += 1
		local diffId = CompetitiveConfig.DifficultyOrder[((botIdx - 1) % #CompetitiveConfig.DifficultyOrder) + 1]
		local arch = CompetitiveConfig.PickArchetypeForDifficulty(diffId, botIdx)
		local bName = `[BOT] {BOT_NAMES[((botIdx - 1) % #BOT_NAMES) + 1]}`
		table.insert(entrants, {
			id = `B_{botIdx}`,
			name = bName,
			isBot = true,
			userId = nil,
			difficulty = diffId,
			archetype = arch,
			clanTag = "",
		})
	end

	local bracket = CompetitiveConfig.CreateBracket(entrants)
	local tourney: ActiveTournament = {
		bracket = bracket,
		humans = table.clone(eligibleHumans),
		eliminatedHumans = {},
		activeDuelA = nil,
		activeDuelB = nil,
		activeDuelBot = nil,
		phase = "Running",
		aborted = false,
	}
	CurrentTournament = tourney
	table.clear(QueuePlayers)
	QueueCountdownEndAt = nil
	ForceStartRequested = false
	broadcastTournamentState()

	task.spawn(function()
		for roundIdx = 1, 3 do
			if tourney.aborted then
				break
			end
			local roundMatches = bracket.rounds[roundIdx]
			for mIdx, m in roundMatches do
				if tourney.aborted then
					break
				end
				if m.entrantA ~= nil and m.entrantB ~= nil then
					m.status = "Active"
					broadcastTournamentState()
					local winnerId = runTournamentMatch(tourney, arena, mapDef, m.entrantA, m.entrantB)
					CompetitiveConfig.RecordBracketMatchWinner(bracket, roundIdx, mIdx, winnerId)
					broadcastTournamentState()

					-- Grant Semifinalist / Runner-Up rewards cleanly to eliminated humans
					local loser = if winnerId == m.entrantA.id then m.entrantB else m.entrantA
					local loserPl = resolveEntrantPlayer(loser)
					if loserPl ~= nil then
						if roundIdx == 2 then
							DataService.GrantRewards(
								loserPl,
								CompetitiveConfig.TournamentRewards.semiKeys,
								CompetitiveConfig.TournamentRewards.semiCoins,
								80,
								0,
								90
							)
							ClanService.AddPlayerClanXp(loserPl, CompetitiveConfig.TournamentRewards.semiClanXp)
						elseif roundIdx == 3 then
							DataService.GrantRewards(
								loserPl,
								CompetitiveConfig.TournamentRewards.runnerUpKeys,
								CompetitiveConfig.TournamentRewards.runnerUpCoins,
								120,
								0,
								140
							)
							ClanService.AddPlayerClanXp(loserPl, CompetitiveConfig.TournamentRewards.runnerUpClanXp)
						end
					end
					task.wait(1.2)
				end
			end
		end

		-- Award Champion Keys, Coins, Clan XP & persistent tournamentWins += 1!
		tourney.phase = "Complete"
		if bracket.championId ~= nil then
			local finalsMatch = bracket.rounds[3][1]
			local champEntrant = if finalsMatch.entrantA ~= nil and finalsMatch.entrantA.id == bracket.championId
				then finalsMatch.entrantA
				else finalsMatch.entrantB
			if champEntrant ~= nil then
				local champPl = resolveEntrantPlayer(champEntrant)
				if champPl ~= nil then
					DataService.RecordTournamentWin(champPl)
					DataService.GrantRewards(
						champPl,
						CompetitiveConfig.TournamentRewards.championKeys,
						CompetitiveConfig.TournamentRewards.championCoins,
						220,
						50,
						250
					)
					ClanService.AddPlayerClanXp(champPl, CompetitiveConfig.TournamentRewards.championClanXp)
				end
			end
		end
		broadcastTournamentState()
		task.wait(4.5)

		CombatService.ClearArenaHazards()
		for _, p in tourney.humans do
			PlayerInTournament[p] = nil
			CombatService.SetMatchModifiers(p, nil, 1.0, nil, {}, 1.0)
			if p.Parent ~= nil then
				Remotes.Get("SpectateUpdate"):FireClient(p, { active = false })
				teleportPlayerAsync(p, wd.lobbySpawn, PrivateServerService.GetRules().maxHp)
				p:SetAttribute("ActiveMatchMaxHp", nil)
				MonetizationService.SyncVipAura(p)
			end
		end
		if tourney.activeDuelBot ~= nil then
			tourney.activeDuelBot:Destroy()
		end
		CurrentTournament = nil
		broadcastTournamentState()
	end)
end

function TournamentService.IsPlayerInTournament(player: Player): boolean
	return PlayerInTournament[player] == true
end

function TournamentService.CanDamagePlayers(attacker: Player, victim: Player): boolean
	local t = CurrentTournament
	if t == nil or attacker == victim then
		return false
	end
	return (t.activeDuelA == attacker and t.activeDuelB == victim)
		or (t.activeDuelA == victim and t.activeDuelB == attacker)
end

function TournamentService.Init()
	-- Lifecycle hook for Service Registry
end

function TournamentService.Start(
	worldData: WorldBuilder.WorldData,
	isInPvpMatch: (player: Player) -> boolean,
	isInTower: (player: Player) -> boolean
)
	if Started then
		return
	end
	Started = true
	WorldDataRef = worldData
	IsInPvpMatchFn = isInPvpMatch
	IsInTowerFn = isInTower

	Remotes.Get("TournamentAction").OnServerEvent:Connect(function(player: Player, raw: unknown)
		local now = os.clock()
		if (now - (LastActionAt[player] or 0)) < 0.3 then
			return
		end
		LastActionAt[player] = now
		if typeof(raw) ~= "table" then
			return
		end
		local req = raw :: { [string]: unknown }
		local action = req.action
		if action == "Refresh" then
			Remotes.Get("TournamentUpdate"):FireClient(player, buildUpdatePayload(player))
			return
		elseif action == "Join" then
			local busy = (IsInPvpMatchFn ~= nil and IsInPvpMatchFn(player))
				or (IsInTowerFn ~= nil and IsInTowerFn(player))
				or PlayerInTournament[player] == true
			if busy or CurrentTournament ~= nil then
				return
			end
			if not isInQueue(player) and #QueuePlayers < CompetitiveConfig.TournamentSlots then
				table.insert(QueuePlayers, player)
				if QueueCountdownEndAt == nil then
					QueueCountdownEndAt = now + CompetitiveConfig.TournamentCountdownSec
				end
				broadcastTournamentState()
			end
		elseif action == "Leave" then
			removeFromQueue(player)
			if PlayerInTournament[player] then
				PlayerInTournament[player] = nil
				Remotes.Get("SpectateUpdate"):FireClient(player, { active = false })
				local wd = WorldDataRef
				if wd ~= nil and player.Parent ~= nil then
					teleportPlayerAsync(player, wd.lobbySpawn, PrivateServerService.GetRules().maxHp)
				end
			end
			broadcastTournamentState()
		elseif action == "StartNow" then
			if CurrentTournament == nil and isInQueue(player) then
				ForceStartRequested = true
			end
		end
	end)

	-- Poll optional Lobby TournamentPad & countdown queue every 0.4s
	task.spawn(function()
		while true do
			local wd = WorldDataRef
			if wd ~= nil and CurrentTournament == nil then
				local pad = wd.tournamentPad
				if pad ~= nil and pad.Parent ~= nil then
					local pPos = pad.Position
					for _, player in Players:GetPlayers() do
						local busy = (IsInPvpMatchFn ~= nil and IsInPvpMatchFn(player))
							or (IsInTowerFn ~= nil and IsInTowerFn(player))
							or PlayerInTournament[player] == true
						if not busy and not isInQueue(player) and #QueuePlayers < CompetitiveConfig.TournamentSlots then
							local char = player.Character
							local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
							if hrp ~= nil and hrp:IsA("BasePart") then
								if
									math.abs(hrp.Position.X - pPos.X) <= 8.5
									and math.abs(hrp.Position.Z - pPos.Z) <= 8.5
									and math.abs(hrp.Position.Y - pPos.Y) <= 8
								then
									table.insert(QueuePlayers, player)
									if QueueCountdownEndAt == nil then
										QueueCountdownEndAt = os.clock() + CompetitiveConfig.TournamentCountdownSec
									end
									broadcastTournamentState()
								end
							end
						end
					end
				end

				-- Prune disconnected or busy players (entered PvP Duel or Holo-Tower during countdown)
				local prunedAny = false
				for i = #QueuePlayers, 1, -1 do
					local qp = QueuePlayers[i]
					local qpBusy = (IsInPvpMatchFn ~= nil and IsInPvpMatchFn(qp))
						or (IsInTowerFn ~= nil and IsInTowerFn(qp))
					if qp.Parent == nil or qpBusy then
						table.remove(QueuePlayers, i)
						prunedAny = true
					end
				end
				if prunedAny then
					broadcastTournamentState()
				end

				if #QueuePlayers > 0 then
					local now = os.clock()
					if
						#QueuePlayers >= CompetitiveConfig.TournamentSlots
						or ForceStartRequested
						or (QueueCountdownEndAt ~= nil and now >= QueueCountdownEndAt)
					then
						launchTournament(QueuePlayers)
					end
				else
					QueueCountdownEndAt = nil
					ForceStartRequested = false
				end
			end
			task.wait(0.4)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		LastActionAt[player] = nil
		removeFromQueue(player)
		PlayerInTournament[player] = nil
	end)
end

return TournamentService
