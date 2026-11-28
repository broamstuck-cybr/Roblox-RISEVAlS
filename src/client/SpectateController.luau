--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

export type SpectateState = {
	active: boolean,
	targetUserId: number,
	targetName: string,
	index: number,
	total: number,
}

local SpectateController = {}

local LocalPlayer = Players.LocalPlayer
local CurrentState: SpectateState = {
	active = false,
	targetUserId = 0,
	targetName = "",
	index = 0,
	total = 0,
}
local Listener: ((state: SpectateState) -> ())? = nil
local RestorePerspectiveCb: (() -> ())? = nil
local Started = false

local function notify()
	if Listener ~= nil then
		Listener(CurrentState)
	end
end

function SpectateController.SetRestorePerspectiveCallback(fn: () -> ())
	RestorePerspectiveCb = fn
end

local function restoreLocalCamera()
	local cam = Workspace.CurrentCamera
	local char = LocalPlayer.Character
	local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	if cam ~= nil and hum ~= nil then
		cam.CameraSubject = hum
	end
	if RestorePerspectiveCb ~= nil then
		RestorePerspectiveCb()
	else
		LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
		LocalPlayer.CameraMinZoomDistance = 0.5
		LocalPlayer.CameraMaxZoomDistance = 0.5
	end
end

local function applySpectateCamera(targetUserId: number)
	local cam = Workspace.CurrentCamera
	if cam == nil then
		return
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	local char = if target ~= nil then target.Character else nil
	local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	if hum ~= nil then
		-- WHY: Unlock Classic orbit camera so spectate does not clip inside target head or trap cursor
		LocalPlayer.CameraMode = Enum.CameraMode.Classic
		LocalPlayer.CameraMinZoomDistance = 6.0
		LocalPlayer.CameraMaxZoomDistance = 12.0
		cam.CameraSubject = hum
	else
		restoreLocalCamera()
	end
end

function SpectateController.SetListener(fn: (state: SpectateState) -> ())
	Listener = fn
	fn(CurrentState)
end

function SpectateController.GetState(): SpectateState
	return CurrentState
end

function SpectateController.IsSpectating(): boolean
	return CurrentState.active
end

function SpectateController.RequestStart()
	Remotes.Get("SpectateAction"):FireServer({ action = "Start" })
end

function SpectateController.RequestNext()
	Remotes.Get("SpectateAction"):FireServer({ action = "Next" })
end

function SpectateController.RequestPrev()
	Remotes.Get("SpectateAction"):FireServer({ action = "Prev" })
end

function SpectateController.RequestStop()
	Remotes.Get("SpectateAction"):FireServer({ action = "Stop" })
	CurrentState.active = false
	restoreLocalCamera()
	notify()
end

function SpectateController.Init()
	-- Lifecycle hook for Controller Registry
end

function SpectateController.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("SpectateUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		if ev.active == true and typeof(ev.targetUserId) == "number" then
			CurrentState = {
				active = true,
				targetUserId = math.floor(ev.targetUserId),
				targetName = if typeof(ev.targetName) == "string" then ev.targetName else "Player",
				index = if typeof(ev.index) == "number" then ev.index else 1,
				total = if typeof(ev.total) == "number" then ev.total else 1,
			}
			applySpectateCamera(CurrentState.targetUserId)
		else
			CurrentState = {
				active = false,
				targetUserId = 0,
				targetName = "",
				index = 0,
				total = 0,
			}
			restoreLocalCamera()
		end
		notify()
	end)

	LocalPlayer.CharacterAdded:Connect(function()
		if CurrentState.active then
			CurrentState.active = false
			notify()
		end
		task.defer(restoreLocalCamera)
	end)
end

return SpectateController
