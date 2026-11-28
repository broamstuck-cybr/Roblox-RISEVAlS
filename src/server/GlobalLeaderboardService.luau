--!strict

local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PartyMath = require(Shared:WaitForChild("PartyMath"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent.DataService)

export type BoardKind = "wins" | "streak" | "ranked"

export type LeaderboardRow = {
	userId: number,
	name: string,
	value: number,
}

local STORE_NAMES: { [string]: string } = {
	wins = "RISEVALS_GLB_WINS_V1",
	streak = "RISEVALS_GLB_STREAK_V1",
	ranked = "RISEVALS_GLB_ELO_V1",
}
local STREAK_TOPIC = "RISEVALS_STREAK_25"

local GlobalLeaderboardService = {}
local Stores: { [string]: OrderedDataStore? } = {}
local CachedBoards: { [string]: { LeaderboardRow } } = {
	wins = {},
	streak = {},
	ranked = {},
}
local NameCache: { [number]: string } = {}
local Started = false

for kind, name in STORE_NAMES do
	pcall(function()
		Stores[kind] = DataStoreService:GetOrderedDataStore(name)
	end)
end

local function resolveUserName(userId: number): string
	local cached = NameCache[userId]
	if cached ~= nil then
		return cached
	end
	local online = Players:GetPlayerByUserId(userId)
	if online ~= nil then
		NameCache[userId] = online.Name
		return online.Name
	end
	local ok, fetched = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and typeof(fetched) == "string" and #fetched > 0 then
		NameCache[userId] = fetched
		return fetched
	end
	return `Player_{userId}`
end

local function refreshBoardAsync(kind: BoardKind)
	local store = Stores[kind]
	if store == nil then
		return
	end
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, 50)
	end)
	if not ok then
		if RunService:IsStudio() then
			Stores[kind] = nil
		end
		return
	end
	local curOk, entries = pcall(function()
		return pages:GetCurrentPage()
	end)
	if not curOk or typeof(entries) ~= "table" then
		return
	end
	local rows: { LeaderboardRow } = {}
	for _, entry in entries :: { { key: string, value: number } } do
		local uid = tonumber(entry.key)
		if uid ~= nil and typeof(entry.value) == "number" then
			table.insert(rows, {
				userId = uid,
				name = resolveUserName(uid),
				value = math.floor(entry.value),
			})
		end
	end
	CachedBoards[kind] = rows
end

function GlobalLeaderboardService.RecordPlayerStatsAsync(player: Player, wins: number, bestStreak: number, rankedElo: number)
	NameCache[player.UserId] = player.Name
	local key = tostring(player.UserId)
	local updates: { { kind: BoardKind, val: number } } = {
		{ kind = "wins", val = math.max(0, math.floor(wins)) },
		{ kind = "streak", val = math.max(0, math.floor(bestStreak)) },
		{ kind = "ranked", val = math.max(0, math.floor(rankedElo)) },
	}
	task.spawn(function()
		for _, item in updates do
			local st = Stores[item.kind]
			if st ~= nil and item.val > 0 then
				pcall(function()
					st:SetAsync(key, item.val)
				end)
			end
		end
	end)
end

function GlobalLeaderboardService.AnnounceHighStreak(playerName: string, streak: number)
	if streak < PartyMath.GLOBAL_STREAK_ANNOUNCE_THRESHOLD then
		return
	end
	local payload = {
		playerName = playerName,
		streak = math.floor(streak),
		sentAt = os.time(),
	}
	-- Local server immediate display + cross-server MessagingService broadcast
	Remotes.Get("GlobalStreakBanner"):FireAllClients(payload)
	task.spawn(function()
		pcall(function()
			MessagingService:PublishAsync(STREAK_TOPIC, payload)
		end)
	end)
end

-- Merges cross-server Top 50 with live in-server players (graceful Studio/offline fallback!)
function GlobalLeaderboardService.GetFormattedTopLines(kind: BoardKind, maxLines: number): string
	local mergedById: { [number]: LeaderboardRow } = {}
	local cachedRows: { LeaderboardRow } = CachedBoards[kind] or {}
	for _, row in cachedRows do
		mergedById[row.userId] = { userId = row.userId, name = row.name, value = row.value }
	end
	for _, p in Players:GetPlayers() do
		local prof = DataService.Get(p)
		if prof ~= nil then
			local val = if kind == "wins"
				then prof.wins
				elseif kind == "streak" then math.max(prof.winStreak, prof.bestStreak)
				else prof.rankedElo
			local existing = mergedById[p.UserId]
			if existing == nil or val > existing.value then
				mergedById[p.UserId] = { userId = p.UserId, name = p.Name, value = val }
			end
		end
	end

	local list: { LeaderboardRow } = {}
	for _, row in mergedById do
		table.insert(list, row)
	end
	table.sort(list, function(a, b)
		if a.value ~= b.value then
			return a.value > b.value
		end
		return a.name < b.name
	end)

	local suffix = if kind == "wins" then "Wins" elseif kind == "streak" then "Streak" else "ELO"
	local lines: { string } = {}
	local cap = math.max(1, math.min(50, maxLines))
	for i = 1, math.min(cap, #list) do
		local r = list[i]
		table.insert(lines, `#{i} {r.name} · {r.value} {suffix}`)
	end
	if #lines == 0 then
		return if kind == "ranked" then "Step onto Ranked 1v1 to claim Global #1!" else "Play matches to climb Global Top 50!"
	end
	return table.concat(lines, "\n")
end

function GlobalLeaderboardService.Init()
	-- Lifecycle hook for Service Registry
end

function GlobalLeaderboardService.Start()
	if Started then
		return
	end
	Started = true

	-- Subscribe to cross-server 25+ Win Streak milestones (graceful Studio fallback)
	task.spawn(function()
		pcall(function()
			MessagingService:SubscribeAsync(STREAK_TOPIC, function(message: { Data: unknown })
				if typeof(message.Data) == "table" then
					local d = message.Data :: { [string]: unknown }
					if typeof(d.playerName) == "string" and typeof(d.streak) == "number" then
						Remotes.Get("GlobalStreakBanner"):FireAllClients({
							playerName = d.playerName,
							streak = math.floor(d.streak),
						})
					end
				end
			end)
		end)
	end)

	-- Periodic cross-server Top 50 refresh loop (every 90s)
	task.spawn(function()
		while true do
			refreshBoardAsync("wins")
			refreshBoardAsync("streak")
			refreshBoardAsync("ranked")
			task.wait(90)
		end
	end)
end

return GlobalLeaderboardService
