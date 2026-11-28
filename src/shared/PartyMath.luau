--!strict

export type AnimationStateName =
	"IdleBreath"
	| "RunBob"
	| "SlideCant"
	| "EquipDraw"
	| "FireKick"
	| "MultiStageReload"
	| "AdsBlend"
	| "MeleeCombo"
	| "BowCharge"
	| "ThrowWindup"
	| "InspectWeapon"
	| "JumpLandImpact"

local ANIMATION_STATES: { string } = {
	"IdleBreath",
	"RunBob",
	"SlideCant",
	"EquipDraw",
	"FireKick",
	"MultiStageReload",
	"AdsBlend",
	"MeleeCombo",
	"BowCharge",
	"ThrowWindup",
	"InspectWeapon",
	"JumpLandImpact",
}

local PartyMath = {
	MAX_PARTY_SIZE = 5,
	REMATCH_WINDOW_SEC = 6,
	GLOBAL_STREAK_ANNOUNCE_THRESHOLD = 25,
	ANIMATION_STATES = ANIMATION_STATES,
}

function PartyMath.IsValidPartySize(count: number): boolean
	return count == count and count >= 1 and count <= PartyMath.MAX_PARTY_SIZE
end

-- Selects squad members onto the same team up to teamSize, filling remaining slots from pool
function PartyMath.BuildSquadTeam(partyIds: { number }, poolIds: { number }, teamSize: number): { number }
	local out: { number } = {}
	local seen: { [number]: boolean } = {}
	local cap = math.max(1, math.floor(teamSize))

	for _, uid in partyIds do
		if #out >= cap then
			break
		end
		if not seen[uid] then
			seen[uid] = true
			table.insert(out, uid)
		end
	end
	for _, uid in poolIds do
		if #out >= cap then
			break
		end
		if not seen[uid] then
			seen[uid] = true
			table.insert(out, uid)
		end
	end
	return out
end

function PartyMath.IsRematchAccepted(
	teamAIds: { number },
	teamBIds: { number },
	votes: { [number]: boolean },
	isBotDuel: boolean
): boolean
	local aYes = false
	for _, uid in teamAIds do
		if votes[uid] == true then
			aYes = true
			break
		end
	end
	if not aYes then
		return false
	end
	if isBotDuel or #teamBIds == 0 then
		return true
	end
	for _, uid in teamBIds do
		if votes[uid] == true then
			return true
		end
	end
	return false
end

-- Cubic ease-out curve for crisp procedural first-person weapon animations
function PartyMath.EaseOutCubic(t: number): number
	if t ~= t then
		return 0
	end
	local c = math.clamp(t, 0, 1)
	local inv = 1 - c
	return 1 - inv * inv * inv
end

function PartyMath.EaseInOutSine(t: number): number
	if t ~= t then
		return 0
	end
	local c = math.clamp(t, 0, 1)
	return 0.5 * (1 - math.cos(math.pi * c))
end

return table.freeze(PartyMath)
