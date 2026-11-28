--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local HUDController = require(script.HUDController)
local KeybindController = require(script.KeybindController)
local MovementController = require(script.MovementController)
local PartySpectateUI = require(script.UI.PartySpectateUI)
local ProSettingsUI = require(script.UI.ProSettingsUI)
local ReplayController = require(script.ReplayController)
local ReplicationController = require(script.ReplicationController)
local SpectateController = require(script.SpectateController)
local TournamentClanUI = require(script.UI.TournamentClanUI)
local TowerHUD = require(script.UI.TowerHUD)
local VFXController = require(script.VFXController)
local ViewmodelController = require(script.ViewmodelController)
local WeaponController = require(script.WeaponController)

-- WHY: Prevent default Roblox Backpack/Health HUD from colliding with custom RISEVALS hotbar & HP bar
task.spawn(function()
	for _ = 1, 5 do
		local ok1 = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		local ok2 = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end)
		if ok1 and ok2 then
			break
		end
		task.wait(0.25)
	end
end)

-- Phase 1: Init all 13 Client Controllers
KeybindController.Init()
MovementController.Init()
ViewmodelController.Init()
VFXController.Init()
ReplicationController.Init()
WeaponController.Init()
SpectateController.Init()
ReplayController.Init()
HUDController.Init()
PartySpectateUI.Init()
TowerHUD.Init()
ProSettingsUI.Init()
TournamentClanUI.Init()

-- Phase 2: Start all 13 Client Controllers
KeybindController.Start()
MovementController.Start()
ViewmodelController.Start()
VFXController.Start()
ReplicationController.Start()
WeaponController.Start()
SpectateController.Start()
ReplayController.Start()
HUDController.Start()
PartySpectateUI.Start()
TowerHUD.Start()
ProSettingsUI.Start()
TournamentClanUI.Start()

-- WHY: Signal server AFTER all 13 controllers subscribe to remotes so initial state syncs are never missed
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
Remotes.Get("DeviceReport"):FireServer(if isMobile then "Mobile" else "PC")
