--!strict

local HUDController = require(script.HUDController)
local MovementController = require(script.MovementController)
local PartySpectateUI = require(script.UI.PartySpectateUI)
local ReplicationController = require(script.ReplicationController)
local SpectateController = require(script.SpectateController)
local TowerHUD = require(script.UI.TowerHUD)
local VFXController = require(script.VFXController)
local ViewmodelController = require(script.ViewmodelController)
local WeaponController = require(script.WeaponController)

-- Phase 1: Init all 9 Client Controllers
MovementController.Init()
ViewmodelController.Init()
VFXController.Init()
ReplicationController.Init()
WeaponController.Init()
SpectateController.Init()
HUDController.Init()
PartySpectateUI.Init()
TowerHUD.Init()

-- Phase 2: Start all 9 Client Controllers
MovementController.Start()
ViewmodelController.Start()
VFXController.Start()
ReplicationController.Start()
WeaponController.Start()
SpectateController.Start()
HUDController.Start()
PartySpectateUI.Start()
TowerHUD.Start()
