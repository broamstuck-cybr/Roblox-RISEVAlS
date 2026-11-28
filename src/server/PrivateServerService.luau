--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SeasonalThemesConfig = require(Shared:WaitForChild("SeasonalThemesConfig"))

local DataService = require(script.Parent.DataService)
local EventDirectorService = require(script.Parent.EventDirectorService)

local PrivateServerService = {}
local ActiveRules: MonetizationConfig.PrivateServerRules = table.clone(MonetizationConfig.DefaultPrivateServerRules)
local LastUpdateAt: { [Player]: number } = {}
local Started = false

function PrivateServerService.IsAuthorizedHost(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if game.PrivateServerOwnerId ~= 0 and game.PrivateServerOwnerId == player.UserId then
		return true
	end
	if game.PrivateServerId ~= "" then
		local prof = DataService.Get(player)
		if prof ~= nil and prof.hasVip then
			return true
		end
	end
	return false
end

function PrivateServerService.GetRules(): MonetizationConfig.PrivateServerRules
	return ActiveRules
end

local function applyHeadScaleToCharacter(char: Model, bigHead: boolean)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum ~= nil then
		local scaleVal = hum:FindFirstChild("HeadScale")
		if scaleVal ~= nil and scaleVal:IsA("NumberValue") then
			scaleVal.Value = if bigHead then 2.1 else 1.0
		end
	end
	local head = char:FindFirstChild("Head")
	if head ~= nil and head:IsA("BasePart") then
		if head:GetAttribute("OrigSize") == nil then
			head:SetAttribute("OrigSize", head.Size)
		end
		local orig = head:GetAttribute("OrigSize")
		if typeof(orig) == "Vector3" then
			head.Size = if bigHead then (orig * 1.9) else orig
		end
	end
end

function PrivateServerService.ApplyHeadScale(char: Model, bigHead: boolean)
	applyHeadScaleToCharacter(char, bigHead)
end

function PrivateServerService.ApplyToCharacter(char: Model)
	applyHeadScaleToCharacter(char, ActiveRules.bigHeadMode)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum ~= nil then
		hum.MaxHealth = ActiveRules.maxHp
		hum.Health = math.min(hum.Health, ActiveRules.maxHp)
	end
end

local function broadcastRules()
	Workspace.Gravity = ActiveRules.gravity
	for _, p in Players:GetPlayers() do
		if p.Character ~= nil then
			applyHeadScaleToCharacter(p.Character, ActiveRules.bigHeadMode)
		end
	end
	Remotes.Get("PrivateServerUpdate"):FireAllClients({
		rules = ActiveRules,
	})
end

function PrivateServerService.SyncToPlayer(player: Player)
	Remotes.Get("PrivateServerUpdate"):FireClient(player, {
		rules = ActiveRules,
		isHost = PrivateServerService.IsAuthorizedHost(player),
	})
end

function PrivateServerService.Init()
	-- Lifecycle hook for Service Registry
end

function PrivateServerService.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("PrivateServerUpdate").OnServerEvent:Connect(function(player: Player, rawPayload: unknown)
		local now = os.clock()
		if (now - (LastUpdateAt[player] or 0)) < 0.2 then
			return
		end
		LastUpdateAt[player] = now

		if not PrivateServerService.IsAuthorizedHost(player) then
			Remotes.Get("MonetizationNotice"):FireClient(player, { code = "ps_unauthorized" })
			return
		end
		if typeof(rawPayload) ~= "table" then
			return
		end
		local payload = rawPayload :: { [string]: unknown }
		if payload.reset == true then
			ActiveRules = table.clone(MonetizationConfig.DefaultPrivateServerRules)
			EventDirectorService.SetTheme(nil)
			broadcastRules()
			return
		end

		local merged: { [string]: unknown } = {
			maxHp = if payload.maxHp ~= nil then payload.maxHp else ActiveRules.maxHp,
			gravity = if payload.gravity ~= nil then payload.gravity else ActiveRules.gravity,
			speedMult = if payload.speedMult ~= nil then payload.speedMult else ActiveRules.speedMult,
			infiniteAmmo = if payload.infiniteAmmo ~= nil then payload.infiniteAmmo else ActiveRules.infiniteAmmo,
			instantCooldowns = if payload.instantCooldowns ~= nil then payload.instantCooldowns else ActiveRules.instantCooldowns,
			bigHeadMode = if payload.bigHeadMode ~= nil then payload.bigHeadMode else ActiveRules.bigHeadMode,
			forcedMapId = if payload.forcedMapId ~= nil then payload.forcedMapId else ActiveRules.forcedMapId,
			forcedMode = if payload.forcedMode ~= nil then payload.forcedMode else ActiveRules.forcedMode,
			seasonalThemeId = if payload.seasonalThemeId ~= nil then payload.seasonalThemeId else ActiveRules.seasonalThemeId,
		}
		local clamped = MonetizationConfig.ClampPrivateServerRules(merged)
		if clamped.forcedMapId ~= nil and MapRegistry.ById[clamped.forcedMapId] == nil then
			clamped.forcedMapId = nil
		end
		if clamped.forcedMode ~= nil and EventsTasksConfig.GetEvent(clamped.forcedMode) == nil then
			clamped.forcedMode = nil
		end
		if clamped.seasonalThemeId ~= nil and SeasonalThemesConfig.ById[clamped.seasonalThemeId] == nil then
			clamped.seasonalThemeId = nil
		end
		local prevTheme = ActiveRules.seasonalThemeId
		ActiveRules = clamped
		if prevTheme ~= ActiveRules.seasonalThemeId then
			EventDirectorService.SetTheme(ActiveRules.seasonalThemeId)
		end
		broadcastRules()
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		LastUpdateAt[player] = nil
	end)
end

return PrivateServerService
