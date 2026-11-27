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
	"MatchStateUpdate",
	"VoteMap",
	"SelectLoadout",
	"ShopAction",
	"SettingsUpdate",
	"ContractClaim",
	"ProfileSync",
	"DeviceReport",
	"GrappleImpulse",
}

local Remotes = {}
Remotes.EventNames = EVENT_NAMES

function Remotes.EnsureServer(): Folder
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	local folder: Folder
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end

	for _, name in ipairs(EVENT_NAMES) do
		if not folder:FindFirstChild(name) then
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
