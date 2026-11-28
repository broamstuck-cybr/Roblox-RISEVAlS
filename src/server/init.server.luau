--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local ArcadeService = require(script.ArcadeService)
local BotAIService = require(script.BotAIService)
local ClanService = require(script.ClanService)
local CombatService = require(script.CombatService)
local DataService = require(script.DataService)
local EventDirectorService = require(script.EventDirectorService)
local GlobalLeaderboardService = require(script.GlobalLeaderboardService)
local MatchService = require(script.MatchService)
local MonetizationService = require(script.MonetizationService)
local PartyService = require(script.PartyService)
local PrivateServerService = require(script.PrivateServerService)
local RankedService = require(script.RankedService)
local ReplicationService = require(script.ReplicationService)
local RollbackService = require(script.RollbackService)
local ShopService = require(script.ShopService)
local TournamentService = require(script.TournamentService)
local TowerService = require(script.TowerService)
local TrainingService = require(script.TrainingService)
local WorldBuilder = require(script.WorldBuilder)

-- Phase 1: Remote creation & Service Init (18 modular Services)
Remotes.EnsureServer()
DataService.Init()
MonetizationService.Init()
EventDirectorService.Init()
PrivateServerService.Init()
GlobalLeaderboardService.Init()
ClanService.Init()
PartyService.Init()
ReplicationService.Init()
RollbackService.Init()
RankedService.Init()
ArcadeService.Init()
BotAIService.Init()
CombatService.Init()
TrainingService.Init()
TowerService.Init()
TournamentService.Init()
MatchService.Init()
ShopService.Init()

-- Phase 2: Build 29 Playable Arenas + Esports Stage + Seasonal Props & Start all 18 Services
local worldData = WorldBuilder.BuildAll()
EventDirectorService.BindSeasonalProps(worldData.seasonalPropsFolder)
DataService.Start()
MonetizationService.Start()
EventDirectorService.Start()
PrivateServerService.Start()
GlobalLeaderboardService.Start()
ClanService.Start()
PartyService.Start()
ReplicationService.Start()
RollbackService.Start()
RankedService.Start()
ArcadeService.Start()
BotAIService.Start()
CombatService.Start()
MatchService.Start(worldData)
MonetizationService.SetMatchCheckCallback(function(player: Player): boolean
	return MatchService.IsPlayerInMatch(player) or TournamentService.IsPlayerInTournament(player)
end)
TowerService.Start(worldData, function(player: Player): boolean
	return MatchService.IsPlayerInMatch(player) or TournamentService.IsPlayerInTournament(player)
end)
TournamentService.Start(worldData, MatchService.IsPlayerInMatch, TowerService.IsPlayerInTower)
TrainingService.SetCallbacks(function(player: Player): boolean
	return MatchService.IsPlayerInMatch(player)
		or TowerService.IsPlayerInTower(player)
		or TournamentService.IsPlayerInTournament(player)
end, CombatService.SetTrainingTrialLoadout)
TrainingService.Start(worldData.trainingZone, worldData.aimTrainerBounds, worldData.aimTrainerScoreLabel)
ShopService.Start()

local CharacterConns: { [Player]: RBXScriptConnection? } = {}
local ClientReadySynced: { [Player]: boolean } = {}

local function setupCharacter(player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum ~= nil and hum:IsA("Humanoid") then
		local matchHpAttr = player:GetAttribute("ActiveMatchMaxHp")
		local targetHp = if typeof(matchHpAttr) == "number" and matchHpAttr > 0 then matchHpAttr else GameConfig.maxHp
		hum.UseJumpPower = true
		hum.MaxHealth = targetHp
		hum.Health = targetHp
		hum.WalkSpeed = GameConfig.baseWalkSpeed
		hum.JumpPower = GameConfig.jumpPower
	end
	PrivateServerService.ApplyToCharacter(char)
	CombatService.ResetLoadoutAmmo(player)
end

local function syncInitialStateToClient(player: Player)
	if DataService.Get(player) == nil then
		return
	end
	DataService.Sync(player)
	EventDirectorService.SyncToPlayer(player)
	PrivateServerService.SyncToPlayer(player)
	ClanService.SyncToPlayer(player)
	PartyService.SyncToPlayer(player)
	ReplicationService.SyncAllToPlayer(player)
end

-- WHY: Client fires DeviceReport after all 13 controllers connect remotes; re-sync prevents fast-boot missed packets
Remotes.Get("DeviceReport").OnServerEvent:Connect(function(player: Player)
	if ClientReadySynced[player] then
		return
	end
	ClientReadySynced[player] = true
	syncInitialStateToClient(player)
end)

local function onPlayerAdded(player: Player)
	DataService.LoadAsync(player)
	MonetizationService.OnPlayerJoinedAsync(player)
	EventDirectorService.SyncToPlayer(player)
	PrivateServerService.SyncToPlayer(player)
	ClanService.OnPlayerJoined(player)
	PartyService.SyncToPlayer(player)
	ReplicationService.SyncAllToPlayer(player)
	local existingConn = CharacterConns[player]
	if existingConn ~= nil then
		existingConn:Disconnect()
	end
	CharacterConns[player] = player.CharacterAdded:Connect(function(char: Model)
		setupCharacter(player, char)
	end)
	if player.Character ~= nil then
		setupCharacter(player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player: Player)
	local existingConn = CharacterConns[player]
	if existingConn ~= nil then
		existingConn:Disconnect()
		CharacterConns[player] = nil
	end
	ClientReadySynced[player] = nil
	DataService.ReleaseAsync(player)
end)

for _, existing in Players:GetPlayers() do
	task.spawn(onPlayerAdded, existing)
end
