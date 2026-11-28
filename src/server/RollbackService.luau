--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatMath = require(Shared:WaitForChild("CombatMath"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))

type Snapshot = {
	time: number,
	hrpCf: CFrame,
}

local RollbackService = {}
local History: { [Player]: { Snapshot } } = {}
local RewindRayParams = RaycastParams.new()
RewindRayParams.FilterType = Enum.RaycastFilterType.Exclude
RewindRayParams.IgnoreWater = true
local SampleAccum = 0
local Started = false

local function sampleAll(now: number)
	local cutoff = now - GameConfig.historyWindowSec
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
		if char ~= nil and hrp ~= nil and hrp:IsA("BasePart") then
			local list = History[player]
			if list == nil then
				list = {}
				History[player] = list
			end
			table.insert(list, { time = now, hrpCf = hrp.CFrame })
			while #list > 2 and list[1].time < cutoff do
				table.remove(list, 1)
			end
		end
	end
end

function RollbackService.Init()
	-- Lifecycle hook for Service Registry
end

function RollbackService.Start()
	if Started then
		return
	end
	Started = true

	local interval = 1 / GameConfig.historySampleHz
	RunService.Heartbeat:Connect(function(dt: number)
		SampleAccum += dt
		if SampleAccum >= interval then
			SampleAccum = 0
			sampleAll(Workspace:GetServerTimeNow())
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		History[player] = nil
	end)
end

local function computeInterpolatedRootCFrame(player: Player, targetTime: number): CFrame?
	local list = History[player]
	if list == nil or #list == 0 then
		return nil
	end
	if #list == 1 or targetTime <= list[1].time then
		return list[1].hrpCf
	end
	if targetTime >= list[#list].time then
		return list[#list].hrpCf
	end

	local prevSnap = list[1]
	local nextSnap = list[#list]
	for i = #list - 1, 1, -1 do
		if list[i].time <= targetTime then
			prevSnap = list[i]
			nextSnap = list[i + 1]
			break
		end
	end

	local span = math.max(0.0001, nextSnap.time - prevSnap.time)
	local alpha = math.clamp((targetTime - prevSnap.time) / span, 0, 1)
	return prevSnap.hrpCf:Lerp(nextSnap.hrpCf, alpha)
end

-- Server-authoritative raycast against lag-compensated interpolated hitboxes (strictly clamped <= 250ms)
function RollbackService.RaycastRewound(
	shooter: Player,
	origin: Vector3,
	direction: Vector3,
	clientTimestamp: number,
	excludeInstances: { Instance }
): RaycastResult?
	local now = Workspace:GetServerTimeNow()
	local rewindSec = CombatMath.ClampLagRewind(clientTimestamp, now, GameConfig.maxLagRewindSec)
	local targetTime = now - rewindSec

	-- WHY: Pivot whole character model rigidly via HRP delta so Motor6D limbs stay aligned with zero physics jitter
	local saved: { { char: Model, pivot: CFrame } } = {}
	if rewindSec > 0.012 then
		for _, p in Players:GetPlayers() do
			if p ~= shooter then
				local char = p.Character
				local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
				if char ~= nil and hrp ~= nil and hrp:IsA("BasePart") then
					local histCf = computeInterpolatedRootCFrame(p, targetTime)
					if histCf ~= nil then
						local livePivot = char:GetPivot()
						local delta = histCf * hrp.CFrame:Inverse()
						table.insert(saved, { char = char, pivot = livePivot })
						char:PivotTo(delta * livePivot)
					end
				end
			end
		end
	end

	RewindRayParams.FilterDescendantsInstances = excludeInstances
	local result = Workspace:Raycast(origin, direction, RewindRayParams)

	for _, rec in saved do
		if rec.char.Parent ~= nil then
			rec.char:PivotTo(rec.pivot)
		end
	end

	return result
end

return RollbackService
