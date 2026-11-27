--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))
local RankedConfig = require(Shared:WaitForChild("RankedConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local DataService = require(script.Parent.DataService)

export type RankedBanState = {
	teamA: { Player },
	teamB: { Player },
	bannedMaps: { [string]: boolean },
	bannedWeapons: { [string]: boolean },
	teamAMapBans: number,
	teamBMapBans: number,
	teamAWeaponBans: number,
	teamBWeaponBans: number,
	active: boolean,
}

local RankedService = {}
local ActiveBanSessions: { [Player]: RankedBanState } = {}
local Started = false

local function isInList(list: { Player }, target: Player): boolean
	for _, p in list do
		if p == target then
			return true
		end
	end
	return false
end

function RankedService.CreateBanSession(teamA: { Player }, teamB: { Player }): RankedBanState
	local state: RankedBanState = {
		teamA = teamA,
		teamB = teamB,
		bannedMaps = {},
		bannedWeapons = {},
		teamAMapBans = 0,
		teamBMapBans = 0,
		teamAWeaponBans = 0,
		teamBWeaponBans = 0,
		active = true,
	}
	for _, p in teamA do
		ActiveBanSessions[p] = state
	end
	for _, p in teamB do
		ActiveBanSessions[p] = state
	end
	return state
end

function RankedService.CloseBanSession(state: RankedBanState)
	state.active = false
	for _, p in state.teamA do
		if ActiveBanSessions[p] == state then
			ActiveBanSessions[p] = nil
		end
	end
	for _, p in state.teamB do
		if ActiveBanSessions[p] == state then
			ActiveBanSessions[p] = nil
		end
	end
end

function RankedService.GetAllowedMaps(state: RankedBanState): { MapRegistry.MapDef }
	local allowed: { MapRegistry.MapDef } = {}
	for _, m in MapRegistry.Maps do
		if not state.bannedMaps[m.id] then
			table.insert(allowed, m)
		end
	end
	if #allowed == 0 then
		table.insert(allowed, MapRegistry.Maps[1])
	end
	return allowed
end

function RankedService.ApplyMatchOutcome(winners: { Player }, losers: { Player })
	local sumW = 0
	local countW = 0
	for _, p in winners do
		local prof = DataService.Get(p)
		if prof ~= nil then
			sumW += prof.rankedElo
			countW += 1
		end
	end
	local sumL = 0
	local countL = 0
	for _, p in losers do
		local prof = DataService.Get(p)
		if prof ~= nil then
			sumL += prof.rankedElo
			countL += 1
		end
	end
	local avgW = if countW > 0 then sumW / countW else RankedConfig.startingElo
	local avgL = if countL > 0 then sumL / countL else RankedConfig.startingElo
	local today = os.time() // 86400

	for _, p in winners do
		local prof = DataService.Get(p)
		if prof ~= nil then
			local isPlacement = prof.rankedPlacements < RankedConfig.placementMatches
			local delta = RankedConfig.ComputeEloDelta(prof.rankedElo, avgL, true, isPlacement, false)
			prof.rankedElo = math.max(0, prof.rankedElo + delta)
			if isPlacement then
				prof.rankedPlacements += 1
				prof.rankedElo = math.min(prof.rankedElo, RankedConfig.maxPlacementElo)
			end
			if prof.rankedElo > prof.rankedPeakElo then
				prof.rankedPeakElo = prof.rankedElo
			end
			prof.rankedWins += 1
			DataService.CheckStreakAndRankUnlocks(p)
			DataService.GrantRewards(
				p,
				GameConfig.rewards.matchWinKeys + 3,
				GameConfig.rewards.matchWinCoins + 60,
				GameConfig.rewards.matchWinXp + 60,
				20,
				GameConfig.rewards.seasonXpWin + 80
			)
		end
	end

	for _, p in losers do
		local prof = DataService.Get(p)
		if prof ~= nil then
			local isPlacement = prof.rankedPlacements < RankedConfig.placementMatches
			local shieldAvailable = prof.rankedShieldDay ~= today and prof.rankedElo < RankedConfig.eloShieldDailyBelowElo
			local delta = RankedConfig.ComputeEloDelta(prof.rankedElo, avgW, false, isPlacement, shieldAvailable)
			if shieldAvailable and delta == 0 then
				prof.rankedShieldDay = today
			end
			prof.rankedElo = math.max(0, prof.rankedElo + delta)
			if isPlacement then
				prof.rankedPlacements += 1
			end
			prof.rankedLosses += 1
			DataService.GrantRewards(
				p,
				GameConfig.rewards.matchLossKeys + 1,
				GameConfig.rewards.matchLossCoins + 25,
				GameConfig.rewards.matchLossXp,
				10,
				GameConfig.rewards.seasonXpLoss + 25
			)
		end
	end
end

function RankedService.GetTopRankedLines(maxLines: number): string
	local entries: { { name: string, elo: number, tierId: string } } = {}
	for _, p in Players:GetPlayers() do
		local prof = DataService.Get(p)
		if prof ~= nil then
			local tier = RankedConfig.GetTierForElo(prof.rankedElo)
			table.insert(entries, { name = p.Name, elo = prof.rankedElo, tierId = tier.id })
		end
	end
	table.sort(entries, function(a, b)
		return a.elo > b.elo
	end)
	local lines: { string } = {}
	for i = 1, math.min(maxLines, #entries) do
		local e = entries[i]
		table.insert(lines, `#{i} {e.name} · {e.elo} ELO`)
	end
	return if #lines > 0 then table.concat(lines, "\n") else "Step onto Ranked 1v1 to earn ELO!"
end

function RankedService.Init()
	-- Lifecycle hook for Service Registry
end

function RankedService.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("RankedBan").OnServerEvent:Connect(function(player: Player, kind: unknown, targetId: unknown)
		local session = ActiveBanSessions[player]
		if session == nil or not session.active or typeof(kind) ~= "string" or typeof(targetId) ~= "string" then
			return
		end
		local isA = isInList(session.teamA, player)
		local isB = isInList(session.teamB, player)
		if not isA and not isB then
			return
		end

		if kind == "Map" then
			if MapRegistry.ById[targetId] == nil or session.bannedMaps[targetId] then
				return
			end
			if isA and session.teamAMapBans < RankedConfig.mapBanPerTeam then
				session.teamAMapBans += 1
				session.bannedMaps[targetId] = true
			elseif isB and session.teamBMapBans < RankedConfig.mapBanPerTeam then
				session.teamBMapBans += 1
				session.bannedMaps[targetId] = true
			end
		elseif kind == "Weapon" then
			if WeaponConfig.Get(targetId) == nil or session.bannedWeapons[targetId] then
				return
			end
			-- Protect starter Primary/Secondary so players always have valid fallback weapons
			if targetId == "akv_pulse" or targetId == "volt_19" then
				return
			end
			if isA and session.teamAWeaponBans < RankedConfig.weaponBanPerTeam then
				session.teamAWeaponBans += 1
				session.bannedWeapons[targetId] = true
			elseif isB and session.teamBWeaponBans < RankedConfig.weaponBanPerTeam then
				session.teamBWeaponBans += 1
				session.bannedWeapons[targetId] = true
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		ActiveBanSessions[player] = nil
	end)
end

return RankedService
