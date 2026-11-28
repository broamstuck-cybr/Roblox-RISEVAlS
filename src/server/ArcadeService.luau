--!strict

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local ArcadeService = {}

local BUDGET_MAX_KEYS = 25

function ArcadeService.GetModeSpec(modeId: string): EventsTasksConfig.EventModeDef
	return EventsTasksConfig.GetEvent(modeId) or EventsTasksConfig.EventsById.standard_duel
end

function ArcadeService.IsArcadeRespawnMode(modeId: string): boolean
	return modeId == "arcade_tdm" or modeId == "arcade_ffa" or modeId == "gun_game"
end

function ArcadeService.IsSpleefMode(modeId: string): boolean
	return modeId == "spleef"
end

function ArcadeService.IsMirrorMode(modeId: string): boolean
	return modeId == "mirror_matchup"
end

function ArcadeService.IsDoubleTroubleMode(modeId: string): boolean
	return modeId == "double_trouble"
end

function ArcadeService.IsBigHeadMode(modeId: string): boolean
	return modeId == "big_head"
end

function ArcadeService.IsBudgetMode(modeId: string): boolean
	return modeId == "budget_duels"
end

function ArcadeService.IsRngChaosMode(modeId: string): boolean
	return modeId == "rng_chaos"
end

function ArcadeService.GetDamageMultiplier(modeId: string): number
	local spec = ArcadeService.GetModeSpec(modeId)
	return spec.damageMultiplier or 1.0
end

function ArcadeService.PickMirrorLoadout(roundNum: number): WeaponConfig.Loadout
	local presets = WeaponConfig.MirrorPresets
	local idx = ((math.max(1, roundNum) - 1) % #presets) + 1
	return presets[idx]
end

-- RNG Chaos draws from ALL 55 weapons (including scepter_nova, shard_edge, vital_elixir, prism_cannon, chaos_dice)
function ArcadeService.PickRngChaosLoadout(): WeaponConfig.Loadout
	local primaries = WeaponConfig.ListBySlot("Primary")
	local secondaries = WeaponConfig.ListBySlot("Secondary")
	local melees = WeaponConfig.ListBySlot("Melee")
	local utilities = WeaponConfig.ListBySlot("Utility")
	return {
		Primary = primaries[math.random(1, #primaries)].id,
		Secondary = secondaries[math.random(1, #secondaries)].id,
		Melee = melees[math.random(1, #melees)].id,
		Utility = utilities[math.random(1, #utilities)].id,
	}
end

function ArcadeService.GetBudgetLoadout(source: WeaponConfig.Loadout): WeaponConfig.Loadout
	local function pickBudget(wid: string, fallback: string): string
		local def = WeaponConfig.Get(wid)
		if def ~= nil and def.unlockCostKeys <= BUDGET_MAX_KEYS then
			return wid
		end
		return fallback
	end
	return {
		Primary = pickBudget(source.Primary, WeaponConfig.DefaultLoadout.Primary),
		Secondary = pickBudget(source.Secondary, WeaponConfig.DefaultLoadout.Secondary),
		Melee = pickBudget(source.Melee, WeaponConfig.DefaultLoadout.Melee),
		Utility = pickBudget(source.Utility, WeaponConfig.DefaultLoadout.Utility),
	}
end

function ArcadeService.GetSpleefLoadout(): WeaponConfig.Loadout
	return {
		Primary = "bolt_xbow",
		Secondary = "volt_19",
		Melee = "aero_katana",
		Utility = "pulse_orb",
	}
end

function ArcadeService.BuildBannedWeaponSet(modeId: string): { [string]: boolean }
	local set: { [string]: boolean } = {}
	local spec = ArcadeService.GetModeSpec(modeId)
	for _, wid in spec.bannedWeapons do
		set[wid] = true
	end
	if modeId == "budget_duels" then
		for _, w in WeaponConfig.ListAll() do
			if w.unlockCostKeys > BUDGET_MAX_KEYS then
				set[w.id] = true
			end
		end
	end
	return set
end

function ArcadeService.ResetBreakableTiles(arenaFolder: Folder)
	for _, desc in arenaFolder:GetDescendants() do
		if desc:IsA("BasePart") and CollectionService:HasTag(desc, "BreakableTile") then
			desc.Transparency = 0
			desc.CanCollide = true
			desc.CanQuery = true
			desc:SetAttribute("TileBroken", false)
		end
	end
end

function ArcadeService.Init()
	-- Lifecycle hook for Service Registry
end

function ArcadeService.Start()
	-- Lifecycle hook for Service Registry
end

return ArcadeService
