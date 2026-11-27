--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local ArcadeService = require(script.ArcadeService)
local CombatService = require(script.CombatService)
local DataService = require(script.DataService)
local MatchService = require(script.MatchService)
local RankedService = require(script.RankedService)
local RollbackService = require(script.RollbackService)
local ShopService = require(script.ShopService)
local WorldBuilder = require(script.WorldBuilder)

-- Phase 1: Remote creation & Service Init
Remotes.EnsureServer()
DataService.Init()
RollbackService.Init()
RankedService.Init()
ArcadeService.Init()
CombatService.Init()
MatchService.Init()
ShopService.Init()

-- Phase 2: Build 18+1 Symmetrical Worlds & Start all 7 Services
local worldData = WorldBuilder.BuildAll()
DataService.Start()
RollbackService.Start()
RankedService.Start()
ArcadeService.Start()
CombatService.Start()
MatchService.Start(worldData)
ShopService.Start()

local CharacterConns: { [Player]: RBXScriptConnection? } = {}

local function setupCharacter(player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum ~= nil and hum:IsA("Humanoid") then
		hum.MaxHealth = GameConfig.maxHp
		hum.Health = GameConfig.maxHp
		hum.WalkSpeed = GameConfig.baseWalkSpeed
		hum.JumpPower = GameConfig.jumpPower
	end
	CombatService.ResetLoadoutAmmo(player)
end

local function onPlayerAdded(player: Player)
	DataService.LoadAsync(player)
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
	DataService.ReleaseAsync(player)
end)

for _, existing in Players:GetPlayers() do
	task.spawn(onPlayerAdded, existing)
end
