--!strict

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local ArcadeService = {}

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

function ArcadeService.PickMirrorLoadout(roundNum: number): WeaponConfig.Loadout
	local presets = WeaponConfig.MirrorPresets
	local idx = ((math.max(1, roundNum) - 1) % #presets) + 1
	return presets[idx]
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
