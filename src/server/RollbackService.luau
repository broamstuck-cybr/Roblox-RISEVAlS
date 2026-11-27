--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local CombatMath = require(Shared:WaitForChild("CombatMath"))

type Snapshot = {
	time: number,
	parts: { [BasePart]: CFrame },
}

local RollbackService = {}
local History: { [Player]: { Snapshot } } = {}
local SampleAccum = 0
local Started = false

local TRACKED_PART_NAMES: { string } = {
	"Head",
	"Torso",
	"UpperTorso",
	"LowerTorso",
	"HumanoidRootPart",
	"Left Arm",
	"Right Arm",
	"LeftUpperArm",
	"RightUpperArm",
	"Left Leg",
	"Right Leg",
	"LeftUpperLeg",
	"RightUpperLeg",
}

local function sampleAll(now: number)
	local cutoff = now - GameConfig.historyWindowSec
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		if char then
			local parts: { [BasePart]: CFrame } = {}
			for _, partName in ipairs(TRACKED_PART_NAMES) do
				local p = char:FindFirstChild(partName)
				if p and p:IsA("BasePart") then
					parts[p] = p.CFrame
				end
			end
			local list = History[player]
			if not list then
				list = {}
				History[player] = list
			end
			table.insert(list, { time = now, parts = parts })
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

local function computeInterpolatedCFrames(player: Player, targetTime: number): { [BasePart]: CFrame }?
	local list = History[player]
	if not list or #list == 0 then
		return nil
	end
	if #list == 1 or targetTime <= list[1].time then
		return list[1].parts
	end
	if targetTime >= list[#list].time then
		return list[#list].parts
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
	local blended: { [BasePart]: CFrame } = {}
	for bp, prevCf in pairs(prevSnap.parts) do
		local nextCf = nextSnap.parts[bp]
		if nextCf then
			blended[bp] = prevCf:Lerp(nextCf, alpha)
		else
			blended[bp] = prevCf
		end
	end
	return blended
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

	local saved: { [BasePart]: CFrame } = {}
	if rewindSec > 0.012 then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= shooter then
				local hist = computeInterpolatedCFrames(p, targetTime)
				if hist then
					for bp, cf in pairs(hist) do
						if bp.Parent then
							saved[bp] = bp.CFrame
							bp.CFrame = cf
						end
					end
				end
			end
		end
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excludeInstances
	params.IgnoreWater = true

	local result = Workspace:Raycast(origin, direction, params)

	-- Restore live positions synchronously in the same frame so physics never diverges
	for bp, liveCf in pairs(saved) do
		if bp.Parent then
			bp.CFrame = liveCf
		end
	end

	return result
end

return RollbackService
