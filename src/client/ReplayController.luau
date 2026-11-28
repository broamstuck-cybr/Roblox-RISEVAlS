--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CompetitiveConfig = require(Shared:WaitForChild("CompetitiveConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local SpectateController = require(script.Parent.SpectateController)

export type KillcamBannerState = {
	active: boolean,
	killerDisplay: string,
	weaponId: string,
	headshot: boolean,
	remainingSec: number,
}

local ReplayController = {}

local LocalPlayer = Players.LocalPlayer
local FighterBuffers: { [number]: { CompetitiveConfig.ReplayFrame } } = {}
local RecentShotFlash: { [number]: number } = {}
local ReducedMotion = false
local KillcamEnabled = true
local IsReplaying = false
local ReplayFrames: { CompetitiveConfig.ReplayFrame } = {}
local ReplayStartAt = 0
local ReplayDuration = CompetitiveConfig.ReplayDurationSec
local ReplayKillerUserId = 0
local ReplayBanner: KillcamBannerState = {
	active = false,
	killerDisplay = "",
	weaponId = "",
	headshot = false,
	remainingSec = 0,
}
local BannerListener: ((state: KillcamBannerState) -> ())? = nil
local Started = false

local function notifyBanner()
	if BannerListener ~= nil then
		BannerListener(ReplayBanner)
	end
end

local function restoreCamera()
	local cam = Workspace.CurrentCamera
	if cam == nil then
		return
	end
	cam.CameraType = Enum.CameraType.Custom
	-- Preserve active Spectate POV if player is currently spectating a teammate/finalist!
	local spec = SpectateController.GetState()
	if spec.active and spec.targetUserId > 0 then
		local tp = Players:GetPlayerByUserId(spec.targetUserId)
		local tChar = if tp ~= nil then tp.Character else nil
		local tHum = if tChar ~= nil then tChar:FindFirstChildOfClass("Humanoid") else nil
		if tHum ~= nil then
			cam.CameraSubject = tHum
			return
		end
	end
	local char = LocalPlayer.Character
	local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	if hum ~= nil then
		cam.CameraSubject = hum
	end
end

function ReplayController.StopKillcam()
	if not IsReplaying then
		return
	end
	IsReplaying = false
	table.clear(ReplayFrames)
	ReplayBanner = {
		active = false,
		killerDisplay = "",
		weaponId = "",
		headshot = false,
		remainingSec = 0,
	}
	restoreCamera()
	notifyBanner()
end

function ReplayController.IsReplaying(): boolean
	return IsReplaying
end

function ReplayController.SetBannerListener(fn: (state: KillcamBannerState) -> ())
	BannerListener = fn
	fn(ReplayBanner)
end

function ReplayController.Init()
	-- Lifecycle hook for Controller Registry
end

function ReplayController.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("ProfileSync").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local prof = raw :: { [string]: unknown }
		local s = prof.settings
		if typeof(s) == "table" then
			local st = s :: { [string]: unknown }
			if typeof(st.reducedMotion) == "boolean" then
				ReducedMotion = st.reducedMotion
			end
			if typeof(st.killcamEnabled) == "boolean" then
				KillcamEnabled = st.killcamEnabled
			end
		end
	end)

	-- Track fighter shot flashes for Killcam snapshot enrichment
	Remotes.Get("ReplicateAction").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		if ev.kind == "FireTracer" and typeof(ev.actorUserId) == "number" then
			RecentShotFlash[math.floor(ev.actorUserId)] = os.clock()
		end
	end)

	-- Trigger smooth 2.5s Killer POV Killcam on elimination (skippable anytime via Space / Click)
	Remotes.Get("KillcamTrigger").OnClientEvent:Connect(function(raw: unknown)
		if ReducedMotion or not KillcamEnabled or typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		local killerId = if typeof(ev.killerUserId) == "number" then math.floor(ev.killerUserId) else 0
		if killerId <= 0 or killerId == LocalPlayer.UserId then
			return
		end
		local kName = if typeof(ev.killerName) == "string" then ev.killerName else "Opponent"
		local kTag = if typeof(ev.killerClanTag) == "string" then ev.killerClanTag else ""
		local wid = if typeof(ev.weaponId) == "string" then ev.weaponId else ""
		local hs = ev.headshot == true
		local dur = if typeof(ev.durationSec) == "number"
			then math.clamp(ev.durationSec, 1.0, CompetitiveConfig.ReplayWindowSec)
			else CompetitiveConfig.ReplayDurationSec

		local now = os.clock()
		local buf = FighterBuffers[killerId]
		ReplayFrames = if buf ~= nil then CompetitiveConfig.SliceReplayFrames(buf, now, dur) else {}
		ReplayKillerUserId = killerId
		ReplayStartAt = now
		ReplayDuration = dur
		IsReplaying = true
		ReplayBanner = {
			active = true,
			killerDisplay = CompetitiveConfig.FormatTaggedName(kName, kTag),
			weaponId = wid,
			headshot = hs,
			remainingSec = dur,
		}
		notifyBanner()
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
		if not IsReplaying then
			return
		end
		if input.KeyCode == Enum.KeyCode.Space or (not gp and input.UserInputType == Enum.UserInputType.MouseButton1) then
			ReplayController.StopKillcam()
		end
	end)

	LocalPlayer.CharacterAdded:Connect(function()
		if IsReplaying then
			ReplayController.StopKillcam()
		end
	end)

	Players.PlayerRemoving:Connect(function(pl: Player)
		FighterBuffers[pl.UserId] = nil
		RecentShotFlash[pl.UserId] = nil
	end)

	local sampleAccum = 0
	local sampleInterval = 1 / CompetitiveConfig.ReplaySampleHz

	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		sampleAccum += dt

		-- 20Hz rolling 3.0s circular snapshot capture of nearby fighters
		if sampleAccum >= sampleInterval then
			sampleAccum = 0
			local localCam = Workspace.CurrentCamera
			local refPos = if localCam ~= nil then localCam.CFrame.Position else Vector3.zero
			for _, pl in Players:GetPlayers() do
				if pl ~= LocalPlayer and pl.Character ~= nil then
					local head = pl.Character:FindFirstChild("Head")
					local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
					local hum = pl.Character:FindFirstChildOfClass("Humanoid")
					local anchor = if head ~= nil and head:IsA("BasePart")
						then head
						elseif hrp ~= nil and hrp:IsA("BasePart") then hrp
						else nil
					if anchor ~= nil and hum ~= nil then
						if (anchor.Position - refPos).Magnitude <= 260 then
							local uid = pl.UserId
							local buf = FighterBuffers[uid]
							if buf == nil then
								buf = {}
								FighterBuffers[uid] = buf
							end
							local look = anchor.CFrame.LookVector
							local flashed = (now - (RecentShotFlash[uid] or -10)) <= 0.12
							CompetitiveConfig.PushReplayFrame(buf, {
								t = now,
								px = anchor.Position.X,
								py = anchor.Position.Y + 0.35,
								pz = anchor.Position.Z,
								lx = look.X,
								ly = look.Y,
								lz = look.Z,
								health = hum.Health,
								shotFlash = flashed,
							}, CompetitiveConfig.ReplayMaxFrames)
						end
					end
				end
			end
		end

		-- Active Killcam POV playback
		if IsReplaying then
			local elapsed = now - ReplayStartAt
			if elapsed >= ReplayDuration then
				ReplayController.StopKillcam()
				return
			end

			local cam = Workspace.CurrentCamera
			if cam ~= nil then
				cam.CameraType = Enum.CameraType.Scriptable
				local nFrames = #ReplayFrames
				if nFrames >= 2 then
					local progress = math.clamp(elapsed / ReplayDuration, 0, 1)
					local fPos = 1 + progress * (nFrames - 1)
					local idxA = math.floor(fPos)
					local idxB = math.min(nFrames, idxA + 1)
					local alpha = fPos - idxA
					local fA = ReplayFrames[idxA]
					local fB = ReplayFrames[idxB]
					local pA = Vector3.new(fA.px, fA.py, fA.pz)
					local pB = Vector3.new(fB.px, fB.py, fB.pz)
					local lA = Vector3.new(fA.lx, fA.ly, fA.lz)
					local lB = Vector3.new(fB.lx, fB.ly, fB.lz)
					local eye = pA:Lerp(pB, alpha)
					local dir = lA:Lerp(lB, alpha)
					if dir.Magnitude < 0.01 then
						dir = Vector3.new(0, 0, -1)
					end
					cam.CFrame = CFrame.lookAt(eye, eye + dir.Unit * 10)
				elseif nFrames == 1 then
					local f0 = ReplayFrames[1]
					local eye = Vector3.new(f0.px, f0.py, f0.pz)
					local dir = Vector3.new(f0.lx, f0.ly, f0.lz)
					cam.CFrame = CFrame.lookAt(eye, eye + (if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, -1)) * 10)
				else
					-- Fallback live killer head track if killed immediately on spawn
					local kp = Players:GetPlayerByUserId(ReplayKillerUserId)
					local kChar = if kp ~= nil then kp.Character else nil
					local kHead = if kChar ~= nil then kChar:FindFirstChild("Head") else nil
					if kHead ~= nil and kHead:IsA("BasePart") then
						cam.CFrame = CFrame.lookAt(kHead.Position + Vector3.new(0, 0.4, 0), kHead.Position + kHead.CFrame.LookVector * 12)
					end
				end
			end
		end
	end)
end

return ReplayController
