--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CompetitiveConfig = require(Shared:WaitForChild("CompetitiveConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent.DataService)

type ClanRecord = {
	tag: string,
	ownerUserId: number,
	members: { [number]: string },
	weeklyXp: number,
}

export type ClanLeaderboardRow = {
	tag: string,
	weeklyXp: number,
	level: number,
	memberCount: number,
}

local ClanService = {}

local Clans: { [string]: ClanRecord } = {}
local LastActionAt: { [Player]: number } = {}
local Started = false

local function countMembers(rec: ClanRecord): number
	local n = 0
	for _ in rec.members do
		n += 1
	end
	return n
end

local function buildLeaderboard(limit: number): { ClanLeaderboardRow }
	local rows: { ClanLeaderboardRow } = {}
	for _, rec in Clans do
		table.insert(rows, {
			tag = rec.tag,
			weeklyXp = rec.weeklyXp,
			level = CompetitiveConfig.ComputeClanLevel(rec.weeklyXp),
			memberCount = countMembers(rec),
		})
	end
	table.sort(rows, function(a: ClanLeaderboardRow, b: ClanLeaderboardRow): boolean
		if a.weeklyXp ~= b.weeklyXp then
			return a.weeklyXp > b.weeklyXp
		end
		return a.tag < b.tag
	end)
	local out: { ClanLeaderboardRow } = {}
	for i = 1, math.min(limit, #rows) do
		table.insert(out, rows[i])
	end
	return out
end

local function updateLobbyClanBanners(rows: { ClanLeaderboardRow })
	local world = Workspace:FindFirstChild("RisevalsWorld")
	if world == nil then
		return
	end
	local lines: { string } = {}
	for i = 1, math.min(6, #rows) do
		local r = rows[i]
		table.insert(lines, `{i}. [{r.tag}] Lv.{r.level} · {r.weeklyXp} XP`)
	end
	local text = if #lines > 0 then table.concat(lines, "\n") else "Create a [TAG] Clan!\nEarn XP from Wins"
	for _, desc in world:GetDescendants() do
		if desc:IsA("SurfaceGui") and string.find(desc.Name, "ClanBanner", 1, true) ~= nil then
			local sub = desc:FindFirstChild("Subtext", true)
			if sub ~= nil and sub:IsA("TextLabel") then
				sub.Text = text
			end
		elseif desc:IsA("TextLabel") and (desc.Name == "ClanLeaderboardText" or desc.Name == "TopClansList") then
			desc.Text = text
		end
	end
end

local function pushUpdateTo(player: Player, notice: string?)
	local prof = DataService.Get(player)
	local myTag = if prof ~= nil then prof.clanTag else ""
	local myRec = if myTag ~= "" then Clans[myTag] else nil
	local board = buildLeaderboard(10)
	Remotes.Get("ClanUpdate"):FireClient(player, {
		myTag = myTag,
		myWeeklyXp = if myRec ~= nil then myRec.weeklyXp else 0,
		myLevel = if myRec ~= nil then CompetitiveConfig.ComputeClanLevel(myRec.weeklyXp) else 1,
		myMembers = if myRec ~= nil then countMembers(myRec) else 0,
		xpContributed = if prof ~= nil then prof.clanXpContributed else 0,
		leaderboard = board,
		notice = notice,
	})
end

local function broadcastBoard()
	local board = buildLeaderboard(10)
	updateLobbyClanBanners(board)
	for _, p in Players:GetPlayers() do
		pushUpdateTo(p, nil)
	end
end

local function detachMemberFromCurrentClan(player: Player)
	local prof = DataService.Get(player)
	local curTag = if prof ~= nil then prof.clanTag else ""
	if curTag == "" then
		return
	end
	local rec = Clans[curTag]
	if rec ~= nil then
		rec.members[player.UserId] = nil
		if countMembers(rec) == 0 and rec.weeklyXp == 0 then
			Clans[curTag] = nil
		end
	end
end

function ClanService.OnPlayerJoined(player: Player)
	local prof = DataService.Get(player)
	if prof == nil then
		return
	end
	if prof.clanTag ~= "" then
		local rec = Clans[prof.clanTag]
		if rec == nil then
			rec = {
				tag = prof.clanTag,
				ownerUserId = player.UserId,
				members = {},
				weeklyXp = prof.clanXpContributed,
			}
			Clans[prof.clanTag] = rec
		end
		rec.members[player.UserId] = player.Name
		player:SetAttribute("ClanTag", prof.clanTag)
		updateLobbyClanBanners(buildLeaderboard(10))
	else
		player:SetAttribute("ClanTag", "")
	end
	pushUpdateTo(player, nil)
end

function ClanService.AddPlayerClanXp(player: Player, amount: number)
	if amount <= 0 or amount ~= amount then
		return
	end
	local prof = DataService.Get(player)
	if prof == nil or prof.clanTag == "" then
		return
	end
	local delta = math.floor(amount)
	local rec = Clans[prof.clanTag]
	if rec == nil then
		rec = {
			tag = prof.clanTag,
			ownerUserId = player.UserId,
			members = { [player.UserId] = player.Name },
			weeklyXp = 0,
		}
		Clans[prof.clanTag] = rec
	end
	rec.weeklyXp += delta
	DataService.AddClanXpContributed(player, delta)
	broadcastBoard()
end

function ClanService.SyncToPlayer(player: Player)
	pushUpdateTo(player, nil)
end

function ClanService.Init()
	-- Lifecycle hook for Service Registry
end

function ClanService.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("ClanAction").OnServerEvent:Connect(function(player: Player, raw: unknown)
		local now = os.clock()
		if (now - (LastActionAt[player] or 0)) < 0.4 then
			return
		end
		LastActionAt[player] = now
		if typeof(raw) ~= "table" then
			return
		end
		local req = raw :: { [string]: unknown }
		local action = req.action
		if action == "Refresh" then
			pushUpdateTo(player, nil)
			return
		elseif action == "Leave" then
			detachMemberFromCurrentClan(player)
			DataService.SetClanTag(player, "")
			player:SetAttribute("ClanTag", "")
			broadcastBoard()
			return
		elseif action == "Create" or action == "Join" then
			local cleanTag, err = CompetitiveConfig.ValidateClanTag(req.tag)
			if cleanTag == nil then
				pushUpdateTo(player, err or "invalid_format")
				return
			end
			detachMemberFromCurrentClan(player)
			local rec = Clans[cleanTag]
			if rec == nil then
				rec = {
					tag = cleanTag,
					ownerUserId = player.UserId,
					members = {},
					weeklyXp = 0,
				}
				Clans[cleanTag] = rec
			end
			rec.members[player.UserId] = player.Name
			DataService.SetClanTag(player, cleanTag)
			player:SetAttribute("ClanTag", cleanTag)
			broadcastBoard()
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		LastActionAt[player] = nil
	end)
end

return ClanService
