--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local VFXController = {}

local LocalPlayer = Players.LocalPlayer
local LowGfxEnabled = false
local SpeedLineIntensity = 0
local SpeedLineEndsAt = 0
local FlashAlpha = 0
local FlashFadeRate = 1.0
local FreezeEndsAt = 0
local ActiveMoodColor = Color3.fromRGB(0, 229, 255)
local ActiveMoodName = "None"
local MoodEmitterPart: BasePart? = nil
local MoodEmitter: ParticleEmitter? = nil
local Started = false

function VFXController.SetLowGfx(enabled: boolean)
	LowGfxEnabled = enabled
	if MoodEmitter ~= nil then
		MoodEmitter.Enabled = (not enabled) and (ActiveMoodName ~= "None")
	end
end

function VFXController.PulseSpeedLines(intensity: number, durationSec: number)
	SpeedLineIntensity = math.clamp(math.max(SpeedLineIntensity, intensity), 0, 1)
	SpeedLineEndsAt = math.max(SpeedLineEndsAt, os.clock() + math.clamp(durationSec, 0.15, 2.5))
end

local function ensureMoodEmitter()
	if MoodEmitterPart ~= nil and MoodEmitterPart.Parent ~= nil then
		return
	end
	local p = Instance.new("Part")
	p.Name = "RisevalsSeasonalMood"
	p.Size = Vector3.new(70, 1, 70)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Parent = Workspace

	local pe = Instance.new("ParticleEmitter")
	pe.Name = "SeasonalMoodParticles"
	pe.Rate = 18
	pe.Lifetime = NumberRange.new(3.0, 5.5)
	pe.Speed = NumberRange.new(2, 6)
	pe.Size = NumberSequence.new(0.28, 0.08)
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(0.3, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Color = ColorSequence.new(ActiveMoodColor)
	pe.Enabled = not LowGfxEnabled
	pe.Parent = p

	MoodEmitterPart = p
	MoodEmitter = pe
end

function VFXController.Init()
	-- Lifecycle hook for Controller Registry
end

function VFXController.Start()
	if Started then
		return
	end
	Started = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "RISEVALS_VFX"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

	-- 1. Smooth Holo-Dazzle Flashbang fade overlay
	local flashFrame = Instance.new("Frame")
	flashFrame.Name = "HoloFlashFade"
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = Color3.fromRGB(242, 249, 255)
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.Visible = false
	flashFrame.Parent = gui

	-- 2. Cryo Freeze Frost Border (4 perimeter cyan glass bars)
	local frostGroup = Instance.new("Frame")
	frostGroup.Name = "CryoFrostBorder"
	frostGroup.Size = UDim2.fromScale(1, 1)
	frostGroup.BackgroundTransparency = 1
	frostGroup.Visible = false
	frostGroup.Parent = gui
	local frostStroke = Instance.new("UIStroke")
	frostStroke.Color = Color3.fromRGB(125, 224, 255)
	frostStroke.Thickness = 14
	frostStroke.Transparency = 0.28
	frostStroke.Parent = frostGroup

	-- 3. Bloodless Low-HP Holo-Shield Warning Edge Vignette (4 thin edge bars)
	local lowHpGroup = Instance.new("Frame")
	lowHpGroup.Name = "LowHpShieldWarning"
	lowHpGroup.Size = UDim2.fromScale(1, 1)
	lowHpGroup.BackgroundTransparency = 1
	lowHpGroup.Visible = false
	lowHpGroup.Parent = gui
	local lowHpStroke = Instance.new("UIStroke")
	lowHpStroke.Color = Color3.fromRGB(255, 110, 64)
	lowHpStroke.Thickness = 10
	lowHpStroke.Transparency = 0.55
	lowHpStroke.Parent = lowHpGroup

	-- 4. Radial Speed Lines during Dash / Ramp-Slide / Grapple Zip
	local speedLines: { Frame } = {}
	local lineCount = 12
	for i = 1, lineCount do
		local angle = (i / lineCount) * math.pi * 2
		local cx = 0.5 + math.cos(angle) * 0.44
		local cy = 0.5 + math.sin(angle) * 0.44
		local streak = Instance.new("Frame")
		streak.AnchorPoint = Vector2.new(0.5, 0.5)
		streak.Size = UDim2.fromOffset(92, 3)
		streak.Position = UDim2.fromScale(cx, cy)
		streak.Rotation = math.deg(angle)
		streak.BackgroundColor3 = Color3.fromRGB(186, 242, 255)
		streak.BackgroundTransparency = 1
		streak.BorderSizePixel = 0
		streak.Visible = false
		streak.Parent = gui
		table.insert(speedLines, streak)
	end

	Remotes.Get("StatusEffect").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		local dur = if typeof(ev.duration) == "number" then math.clamp(ev.duration, 0.3, 6.0) else 1.5
		if ev.kind == "Flash" then
			local amt = if typeof(ev.amount) == "number" then math.clamp(ev.amount, 0.2, 1.0) else 0.9
			FlashAlpha = math.max(FlashAlpha, amt)
			FlashFadeRate = amt / math.max(0.4, dur)
			AudioFX.Play("Flashbang")
		elseif ev.kind == "Freeze" then
			FreezeEndsAt = math.max(FreezeEndsAt, os.clock() + dur)
		elseif ev.kind == "SpeedBuff" then
			VFXController.PulseSpeedLines(0.55, math.min(dur, 1.8))
		end
	end)

	Remotes.Get("SeasonalThemeUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		if typeof(ev.particleMood) == "string" then
			ActiveMoodName = ev.particleMood
		end
		if typeof(ev.particleColor) == "table" then
			local rgb = ev.particleColor :: { number }
			ActiveMoodColor = Color3.fromRGB(rgb[1] or 0, rgb[2] or 229, rgb[3] or 255)
		end
		ensureMoodEmitter()
		if MoodEmitter ~= nil then
			MoodEmitter.Color = ColorSequence.new(ActiveMoodColor)
			MoodEmitter.Enabled = (not LowGfxEnabled) and (ActiveMoodName ~= "None")
		end
	end)

	local pulseClock = 0
	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		pulseClock += dt

		-- Smooth Flashbang fade
		if FlashAlpha > 0.005 then
			FlashAlpha = math.max(0, FlashAlpha - FlashFadeRate * dt)
			flashFrame.Visible = true
			flashFrame.BackgroundTransparency = math.clamp(1 - FlashAlpha * 0.92, 0.08, 1)
		elseif flashFrame.Visible then
			flashFrame.Visible = false
		end

		-- Cryo Freeze frost border
		if now < FreezeEndsAt then
			frostGroup.Visible = true
			frostStroke.Transparency = 0.22 + math.sin(pulseClock * 8) * 0.1
		elseif frostGroup.Visible then
			frostGroup.Visible = false
		end

		-- Speed lines
		if now < SpeedLineEndsAt and SpeedLineIntensity > 0.02 then
			local rem = math.clamp((SpeedLineEndsAt - now) * 2.5, 0, 1)
			local alpha = SpeedLineIntensity * rem
			for i, streak in speedLines do
				streak.Visible = true
				streak.BackgroundTransparency = math.clamp(1 - alpha * (0.45 + 0.25 * math.sin(pulseClock * 20 + i)), 0.15, 1)
			end
		elseif speedLines[1].Visible then
			SpeedLineIntensity = 0
			for _, streak in speedLines do
				streak.Visible = false
			end
		end

		-- Bloodless Low-HP Holo-Shield edge warning (<35% HP)
		local char = LocalPlayer.Character
		local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
		if hum ~= nil and hum.Health > 0 and hum.MaxHealth > 0 then
			local ratio = hum.Health / hum.MaxHealth
			if ratio < 0.35 then
				lowHpGroup.Visible = true
				local pulse = 0.5 + 0.5 * math.sin(pulseClock * 7.5)
				lowHpStroke.Transparency = math.clamp(0.75 - (0.35 - ratio) * 1.1 - pulse * 0.2, 0.18, 0.85)
			elseif lowHpGroup.Visible then
				lowHpGroup.Visible = false
			end
		elseif lowHpGroup.Visible then
			lowHpGroup.Visible = false
		end

		-- Keep Seasonal Mood emitter gently above camera
		if MoodEmitterPart ~= nil and MoodEmitterPart.Parent ~= nil and not LowGfxEnabled then
			local cam = Workspace.CurrentCamera
			if cam ~= nil then
				MoodEmitterPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 22, 0))
			end
		end
	end)
end

return VFXController
