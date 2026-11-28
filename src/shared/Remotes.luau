--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FOLDER_NAME = "RisevalsRemotes"

local EVENT_NAMES: { string } = {
	"FireWeapon",
	"ReloadWeapon",
	"EquipSlot",
	"MeleeAction",
	"ThrowUtility",
	"HitFeedback",
	"EliminationEffect",
	"CombatVfx",
	"StatusEffect",
	"MatchStateUpdate",
	"VoteMap",
	"RankedBan",
	"ShopAction",
	"SettingsUpdate",
	"CrosshairImport",
	"ContractClaim",
	"PassClaim",
	"LoginClaim",
	"TriggerEmote",
	"ProfileSync",
	"DeviceReport",
	"GrappleImpulse",
	"RequestPurchase",
	"MonetizationNotice",
	"PrivateServerUpdate",
	"TrainingUpdate",
	"TrainingAction",
	"DamageBreakdown",
	"DamageTaken",
	"PresetAction",
	"WeaponStateSync",
	"ReplicateAction",
	"PartyAction",
	"PartyStateUpdate",
	"RematchVote",
	"SpectateAction",
	"SpectateUpdate",
	"SeasonalThemeUpdate",
	"GlobalStreakBanner",
	"BlastImpulse",
	"TowerUpdate",
	"TowerAction",
	"BotDifficultySet",
	"TournamentAction",
	"TournamentUpdate",
	"ClanAction",
	"ClanUpdate",
	"KillcamTrigger",
}

local Remotes = {}
Remotes.EventNames = EVENT_NAMES

function Remotes.EnsureServer(): Folder
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	local folder: Folder
	if existing ~= nil and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end

	for _, name in EVENT_NAMES do
		if folder:FindFirstChild(name) == nil then
			local re = Instance.new("RemoteEvent")
			re.Name = name
			re.Parent = folder
		end
	end
	return folder
end

function Remotes.Get(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, 15)
	assert(folder ~= nil, "RisevalsRemotes folder missing")
	local remote = folder:WaitForChild(name, 15)
	assert(remote ~= nil and remote:IsA("RemoteEvent"), "Remote missing: " .. name)
	return remote :: RemoteEvent
end

return table.freeze(Remotes)
