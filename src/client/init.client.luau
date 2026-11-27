--!strict

local HUDController = require(script.HUDController)
local MovementController = require(script.MovementController)
local ViewmodelController = require(script.ViewmodelController)
local WeaponController = require(script.WeaponController)

-- Phase 1: Init all Client Controllers
MovementController.Init()
ViewmodelController.Init()
WeaponController.Init()
HUDController.Init()

-- Phase 2: Start all Client Controllers
MovementController.Start()
ViewmodelController.Start()
WeaponController.Start()
HUDController.Start()
