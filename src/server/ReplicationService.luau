--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local DataService = require(script.Parent.DataService)

export type PlayerWeaponVisualState = {
	userId: number,
	weaponId: string,
	skinId: string,
	wrapId: string,
	charmId: string,
	hasStowedShield: boolean,
}

local ReplicationService = {}
local ActiveVisuals: { [Player]: PlayerWeaponVisualState } = {}
local LastClientRelayAt: { [Player]: number } = {}
local Started = false

local function isFiniteVector3(v: unknown): boolean
	if typeof(v) ~= "Vector3" then
		return false
	end
	return v.X == v.X
		and v.Y == v.Y
		and v.Z == v.Z
		and math.abs(v.X) < 1e6
		and math.abs(v.Y) < 1e6
		and math.abs(v.Z) < 1e6
end

function ReplicationService.SyncPlayerWeapon(
	player: Player,
	weaponId: string?,
	loadoutOverride: WeaponConfig.Loadout?
)
	local prof = DataService.Get(player)
	local loadout = loadoutOverride or (if prof ~= nil then prof.loadout else WeaponConfig.DefaultLoadout)
	local wid = weaponId or loadout.Primary
	local wdef = WeaponConfig.Get(wid)
	if wdef == nil then
		wid = WeaponConfig.DefaultLoadout.Primary
	end
	local hasStowedShield = loadout.Melee == "aegis_shield" and wid ~= "aegis_shield"
	local state: PlayerWeaponVisualState = {
		userId = player.UserId,
		weaponId = wid,
		skinId = if prof ~= nil then prof.equippedSkin else "default_sport",
		wrapId = if prof ~= nil then prof.equippedWrap else "none",
		charmId = if prof ~= nil then prof.equippedCharm else "none",
		hasStowedShield = hasStowedShield,
	}
	ActiveVisuals[player] = state
	Remotes.Get("WeaponStateSync"):FireAllClients({
		mode = "Single",
		state = state,
	})
end

function ReplicationService.SyncAllToPlayer(player: Player)
	local list: { PlayerWeaponVisualState } = {}
	for p, st in ActiveVisuals do
		if p.Parent ~= nil then
			table.insert(list, st)
		end
	end
	Remotes.Get("WeaponStateSync"):FireClient(player, {
		mode = "Snapshot",
		states = list,
	})
end

function ReplicationService.BroadcastAction(actor: Player, payload: { [string]: unknown })
	local out = table.clone(payload)
	out.actorUserId = actor.UserId
	out.actorName = actor.Name
	Remotes.Get("ReplicateAction"):FireAllClients(out)
end

function ReplicationService.Init()
	-- Lifecycle hook for Service Registry
end

function ReplicationService.Start()
	if Started then
		return
	end
	Started = true

	-- Rate-limited cosmetic client movement trail relay (strict allowlist: SlideTrail only)
	Remotes.Get("ReplicateAction").OnServerEvent:Connect(function(player: Player, raw: unknown)
		local now = os.clock()
		if (now - (LastClientRelayAt[player] or 0)) < 0.14 then
			return
		end
		LastClientRelayAt[player] = now
		if typeof(raw) ~= "table" then
			return
		end
		local req = raw :: { [string]: unknown }
		if req.kind == "SlideTrail" and isFiniteVector3(req.pos) then
			local char = player.Character
			local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
			if hrp == nil or not hrp:IsA("BasePart") then
				return
			end
			if ((req.pos :: Vector3) - hrp.Position).Magnitude > 18 then
				return
			end
			ReplicationService.BroadcastAction(player, {
				kind = "SlideTrail",
				pos = req.pos,
				color = { 0, 229, 255 },
			})
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		ActiveVisuals[player] = nil
		LastClientRelayAt[player] = nil
		Remotes.Get("WeaponStateSync"):FireAllClients({
			mode = "Remove",
			userId = player.UserId,
		})
	end)
end

return ReplicationService
