--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PartyMath = require(Shared:WaitForChild("PartyMath"))
local Remotes = require(Shared:WaitForChild("Remotes"))

export type PartyRecord = {
	id: string,
	leader: Player,
	members: { Player },
}

type PendingInvite = {
	partyId: string,
	fromPlayer: Player,
	expiresAt: number,
}

local PartyService = {}
local PartiesById: { [string]: PartyRecord } = {}
local PlayerParty: { [Player]: PartyRecord? } = {}
local PendingInvites: { [Player]: PendingInvite? } = {}
local LastActionAt: { [Player]: number } = {}
local PartyCounter = 0
local Started = false

local function isFiniteNumber(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v) < math.huge
end

local function syncPartyToPlayer(player: Player)
	local party = PlayerParty[player]
	local invite = PendingInvites[player]
	if invite ~= nil and (os.clock() > invite.expiresAt or PartiesById[invite.partyId] == nil or invite.fromPlayer.Parent == nil) then
		PendingInvites[player] = nil
		invite = nil
	end

	local memberRows: { { userId: number, name: string, isLeader: boolean } } = {}
	local leaderUserId = 0
	if party ~= nil then
		leaderUserId = party.leader.UserId
		for _, m in party.members do
			if m.Parent ~= nil then
				table.insert(memberRows, {
					userId = m.UserId,
					name = m.Name,
					isLeader = m == party.leader,
				})
			end
		end
	end

	Remotes.Get("PartyStateUpdate"):FireClient(player, {
		inParty = party ~= nil,
		leaderUserId = leaderUserId,
		members = memberRows,
		pendingInvite = if invite ~= nil
			then { fromUserId = invite.fromPlayer.UserId, fromName = invite.fromPlayer.Name }
			else nil,
	})
end

local function broadcastParty(party: PartyRecord)
	for _, m in party.members do
		if m.Parent ~= nil then
			syncPartyToPlayer(m)
		end
	end
end

local function removeFromParty(player: Player)
	local party = PlayerParty[player]
	if party == nil then
		return
	end
	PlayerParty[player] = nil
	for i = #party.members, 1, -1 do
		if party.members[i] == player then
			table.remove(party.members, i)
		end
	end

	if #party.members == 0 then
		PartiesById[party.id] = nil
	else
		if party.leader == player then
			party.leader = party.members[1]
		end
		broadcastParty(party)
	end
	if player.Parent ~= nil then
		syncPartyToPlayer(player)
	end
end

local function createPartyFor(leader: Player): PartyRecord
	local existing = PlayerParty[leader]
	if existing ~= nil then
		return existing
	end
	PartyCounter += 1
	local party: PartyRecord = {
		id = `P_{PartyCounter}`,
		leader = leader,
		members = { leader },
	}
	PartiesById[party.id] = party
	PlayerParty[leader] = party
	syncPartyToPlayer(leader)
	return party
end

function PartyService.GetPartyMembers(player: Player): { Player }
	local party = PlayerParty[player]
	if party == nil then
		return { player }
	end
	local list: { Player } = {}
	for _, m in party.members do
		if m.Parent ~= nil then
			table.insert(list, m)
		end
	end
	return list
end

function PartyService.GetPartyLeader(player: Player): Player?
	local party = PlayerParty[player]
	return if party ~= nil then party.leader else nil
end

function PartyService.AreSameParty(a: Player, b: Player): boolean
	local pA = PlayerParty[a]
	return pA ~= nil and pA == PlayerParty[b]
end

-- Pulls an anchor player's online party squad onto the same team up to teamSize
function PartyService.FormSquadFromPool(
	anchor: Player,
	teamSize: number,
	availablePool: { Player },
	isEligible: (p: Player) -> boolean
): { Player }
	local byId: { [number]: Player? } = {}
	local partyIds: { number } = {}
	for _, m in PartyService.GetPartyMembers(anchor) do
		if isEligible(m) then
			byId[m.UserId] = m
			table.insert(partyIds, m.UserId)
		end
	end
	local poolIds: { number } = {}
	for _, p in availablePool do
		if isEligible(p) then
			byId[p.UserId] = p
			table.insert(poolIds, p.UserId)
		end
	end

	local chosenIds = PartyMath.BuildSquadTeam(partyIds, poolIds, teamSize)
	local out: { Player } = {}
	for _, uid in chosenIds do
		local plr = byId[uid]
		if plr ~= nil then
			table.insert(out, plr)
		end
	end
	return out
end

function PartyService.SyncToPlayer(player: Player)
	syncPartyToPlayer(player)
end

function PartyService.Init()
	-- Lifecycle hook for Service Registry
end

function PartyService.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("PartyAction").OnServerEvent:Connect(function(player: Player, raw: unknown)
		local now = os.clock()
		if (now - (LastActionAt[player] or 0)) < 0.2 then
			return
		end
		LastActionAt[player] = now
		if typeof(raw) ~= "table" then
			return
		end
		local req = raw :: { [string]: unknown }
		local action = req.action
		if typeof(action) ~= "string" then
			return
		end

		if action == "Create" then
			createPartyFor(player)
		elseif action == "Leave" then
			removeFromParty(player)
		elseif action == "Invite" then
			if not isFiniteNumber(req.targetUserId) then
				return
			end
			local target = Players:GetPlayerByUserId(math.floor(req.targetUserId :: number))
			if target == nil or target == player then
				return
			end
			local party = PlayerParty[player]
			if party == nil then
				party = createPartyFor(player)
			end
			local pRec = party :: PartyRecord
			if pRec.leader ~= player or #pRec.members >= PartyMath.MAX_PARTY_SIZE then
				return
			end
			if PlayerParty[target] == pRec then
				return
			end
			PendingInvites[target] = {
				partyId = pRec.id,
				fromPlayer = player,
				expiresAt = now + 45,
			}
			syncPartyToPlayer(target)
		elseif action == "Accept" then
			local inv = PendingInvites[player]
			PendingInvites[player] = nil
			if inv == nil or now > inv.expiresAt then
				syncPartyToPlayer(player)
				return
			end
			local party = PartiesById[inv.partyId]
			if party == nil or #party.members >= PartyMath.MAX_PARTY_SIZE then
				syncPartyToPlayer(player)
				return
			end
			removeFromParty(player)
			table.insert(party.members, player)
			PlayerParty[player] = party
			broadcastParty(party)
		elseif action == "Decline" then
			PendingInvites[player] = nil
			syncPartyToPlayer(player)
		elseif action == "Kick" then
			if not isFiniteNumber(req.targetUserId) then
				return
			end
			local party = PlayerParty[player]
			if party == nil or party.leader ~= player then
				return
			end
			local target = Players:GetPlayerByUserId(math.floor(req.targetUserId :: number))
			if target ~= nil and target ~= player and PlayerParty[target] == party then
				removeFromParty(target)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		removeFromParty(player)
		PendingInvites[player] = nil
		LastActionAt[player] = nil
	end)
end

return PartyService
