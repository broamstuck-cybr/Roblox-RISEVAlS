--!strict

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local ParabolaMath = require(Shared:WaitForChild("ParabolaMath"))
local Remotes = require(Shared:WaitForChild("Remotes"))

type ActiveProjectile = {
	part: Part,
	pos: Vector3,
	vel: Vector3,
	accel: number,
	gravity: number,
	bouncesLeft: number,
	kind: BallisticsConfig.ProjectileVisualKind,
	accent: Color3,
	expiresAt: number,
}

type ActiveShell = {
	part: Part,
	pos: Vector3,
	vel: Vector3,
	rotVel: Vector3,
	bounced: boolean,
	expiresAt: number,
}

local VFXController = {}

local MAX_LIVE_PROJECTILES = 36
local MAX_LIVE_SHELLS = 24

local LocalPlayer = Players.LocalPlayer
local LowGfxEnabled = false
local DarkFlashEnabled = false
local FlashFrameRef: Frame? = nil
local SpeedLineIntensity = 0
local SpeedLineEndsAt = 0
local FlashAlpha = 0
local FlashFadeRate = 1.0
local FreezeEndsAt = 0
local ActiveMoodColor = Color3.fromRGB(0, 229, 255)
local ActiveMoodName = "None"
local MoodEmitterPart: BasePart? = nil
local MoodEmitter: ParticleEmitter? = nil
local ActiveProjectiles: { ActiveProjectile } = {}
local ActiveShells: { ActiveShell } = {}
local ImpactDecalRing: { BasePart } = {}
local LastBulletWhizAt = 0
local ThrowArcPart0: Part? = nil
local ThrowArcPart1: Part? = nil
local ThrowArcBeam: Beam? = nil
local ThrowArcRing: Part? = nil
local SharedQueryParams = RaycastParams.new()
SharedQueryParams.FilterType = Enum.RaycastFilterType.Exclude
local Started = false

local PAINT_PALETTE = {
	Color3.fromRGB(0, 229, 255),
	Color3.fromRGB(54, 242, 154),
	Color3.fromRGB(255, 196, 36),
	Color3.fromRGB(255, 102, 178),
	Color3.fromRGB(167, 139, 250),
}

function VFXController.SetLowGfx(enabled: boolean)
	LowGfxEnabled = enabled
	if MoodEmitter ~= nil then
		MoodEmitter.Enabled = (not enabled) and (ActiveMoodName ~= "None")
	end
end

function VFXController.SetDarkFlash(enabled: boolean)
	DarkFlashEnabled = enabled
	if FlashFrameRef ~= nil then
		FlashFrameRef.BackgroundColor3 = if enabled then Color3.fromRGB(11, 15, 25) else Color3.fromRGB(242, 249, 255)
	end
end

local function ensureThrowArcVisuals()
	if ThrowArcBeam ~= nil and ThrowArcBeam.Parent ~= nil and ThrowArcPart0 ~= nil and ThrowArcPart1 ~= nil and ThrowArcRing ~= nil then
		return
	end
	local function makeAnchor(name: string): (Part, Attachment)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = Vector3.new(0.1, 0.1, 0.1)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Parent = Workspace
		local a = Instance.new("Attachment")
		a.Parent = p
		return p, a
	end
	local p0, a0 = makeAnchor("ThrowArcAnchor0")
	local p1, a1 = makeAnchor("ThrowArcAnchor1")

	local beam = Instance.new("Beam")
	beam.Name = "ThrowArcPreviewBeam"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Segments = 18
	beam.Width0 = 0.18
	beam.Width1 = 0.08
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.85, 0.15),
		NumberSequenceKeypoint.new(1, 0.55),
	})
	beam.Enabled = false
	beam.Parent = p0

	local ring = Instance.new("Part")
	ring.Name = "ThrowArcLandingRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.12, 3.2, 3.2)
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Transparency = 1
	ring.Parent = Workspace

	ThrowArcPart0 = p0
	ThrowArcPart1 = p1
	ThrowArcBeam = beam
	ThrowArcRing = ring
end

-- Live ParabolaMath Cubic-Bezier Throw-Arc Preview Beam for cooking/aiming throwables
function VFXController.UpdateThrowArc(
	active: boolean,
	origin: Vector3?,
	velocity: Vector3?,
	gravity: number?,
	accentRgb: { number }?
)
	if not active or origin == nil or velocity == nil then
		if ThrowArcBeam ~= nil then
			ThrowArcBeam.Enabled = false
		end
		if ThrowArcRing ~= nil then
			ThrowArcRing.Transparency = 1
		end
		return
	end
	ensureThrowArcVisuals()
	local beam = ThrowArcBeam
	local ring = ThrowArcRing
	if beam == nil or ring == nil then
		return
	end

	local g = gravity or -Workspace.Gravity
	local parabola = ParabolaMath.FromLaunch(origin, velocity, g, 18)
	local exclude: { Instance } = {}
	if LocalPlayer.Character ~= nil then
		table.insert(exclude, LocalPlayer.Character)
	end
	if ThrowArcPart0 ~= nil then
		table.insert(exclude, ThrowArcPart0)
	end
	if ThrowArcPart1 ~= nil then
		table.insert(exclude, ThrowArcPart1)
	end
	table.insert(exclude, ring)
	SharedQueryParams.FilterDescendantsInstances = exclude

	local hit, frac = ParabolaMath.RaycastDomain(parabola, 0, 120, SharedQueryParams)
	if hit ~= nil then
		parabola.X1 = parabola.X0 + (parabola.X1 - parabola.X0) * math.max(0.02, frac)
	end

	local col = if accentRgb ~= nil
		then Color3.fromRGB(accentRgb[1] or 0, accentRgb[2] or 229, accentRgb[3] or 255)
		else Color3.fromRGB(0, 229, 255)
	beam.Color = ColorSequence.new(col)
	ParabolaMath.RenderToBeam(parabola, beam)
	beam.Enabled = true

	local endPos = if hit ~= nil then hit.Position else ParabolaMath.SamplePoint(parabola, 1)
	ring.Color = col
	ring.CFrame = CFrame.new(endPos + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Transparency = 0.35
end

function VFXController.PulseSpeedLines(intensity: number, durationSec: number)
	SpeedLineIntensity = math.clamp(math.max(SpeedLineIntensity, intensity), 0, 1)
	SpeedLineEndsAt = math.max(SpeedLineEndsAt, os.clock() + math.clamp(durationSec, 0.15, 2.5))
end

-- Persistent Bullet Impact Scorch / Paintball Decals (ring-buffered max 40, auto-fade after 8s!)
function VFXController.SpawnImpactDecal(pos: Vector3, normal: Vector3, isPaint: boolean, accentRgb: { number }?)
	if LowGfxEnabled and not isPaint then
		return
	end
	if #ImpactDecalRing >= BallisticsConfig.MaxImpactDecals then
		local oldest = table.remove(ImpactDecalRing, 1)
		if oldest ~= nil and oldest.Parent ~= nil then
			oldest:Destroy()
		end
	end

	local decal = Instance.new("Part")
	decal.Name = if isPaint then "ChromaPaintDecal" else "BulletScorchDecal"
	decal.Shape = Enum.PartType.Cylinder
	local diam = if isPaint then math.random(18, 32) * 0.1 else math.random(5, 9) * 0.1
	decal.Size = Vector3.new(0.06, diam, diam)
	local safeNormal = if normal.Magnitude > 0.01 then normal.Unit else Vector3.yAxis
	decal.CFrame = CFrame.lookAt(pos + safeNormal * 0.04, pos + safeNormal * 2) * CFrame.Angles(0, math.rad(90), 0)
	decal.Anchored = true
	decal.CanCollide = false
	decal.CanQuery = false
	decal.CanTouch = false
	decal.CastShadow = false
	if isPaint then
		local baseCol = if accentRgb ~= nil
			then Color3.fromRGB(accentRgb[1] or 0, accentRgb[2] or 229, accentRgb[3] or 255)
			else PAINT_PALETTE[math.random(1, #PAINT_PALETTE)]
		decal.Color = if math.random() < 0.7 then PAINT_PALETTE[math.random(1, #PAINT_PALETTE)] else baseCol
		decal.Material = Enum.Material.Neon
		decal.Transparency = 0.16
	else
		decal.Color = Color3.fromRGB(16, 20, 28)
		decal.Material = Enum.Material.SmoothPlastic
		decal.Transparency = 0.22
	end
	decal.Parent = Workspace
	table.insert(ImpactDecalRing, decal)

	local life = BallisticsConfig.ImpactDecalLifetimeSec
	task.delay(life - 1.4, function()
		if decal.Parent ~= nil then
			TweenService:Create(decal, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Transparency = 1,
			}):Play()
		end
	end)
	Debris:AddItem(decal, life)
end

-- Visible Client Ballistic Projectiles (Arrow, Bolt, Rocket, PaintOrb, Ricochet, AccelOrb, BounceGrenade)
function VFXController.SpawnBallisticProjectile(
	weaponId: string,
	startPos: Vector3,
	aimDir: Vector3,
	accentRgb: { number },
	chargeRatio: number?
): boolean
	local spec = BallisticsConfig.GetProjectileSpec(weaponId)
	if spec == nil then
		return false
	end
	if #ActiveProjectiles >= MAX_LIVE_PROJECTILES then
		local old = table.remove(ActiveProjectiles, 1)
		if old ~= nil and old.part.Parent ~= nil then
			old.part:Destroy()
		end
	end

	local dir = if aimDir.Magnitude > 0.01 then aimDir.Unit else Vector3.new(0, 0, -1)
	local speedMult = if weaponId == "arc_bow" and chargeRatio ~= nil then (0.55 + 0.45 * math.clamp(chargeRatio, 0, 1)) else 1.0
	local col = Color3.fromRGB(accentRgb[1] or 0, accentRgb[2] or 229, accentRgb[3] or 255)

	local part = Instance.new("Part")
	part.Name = `BallisticProj_{spec.kind}`
	if spec.kind == "PaintOrb" or spec.kind == "AccelOrb" or spec.kind == "BounceGrenade" then
		part.Shape = Enum.PartType.Ball
	end
	part.Size = Vector3.new(spec.size[1] or 0.3, spec.size[2] or 0.3, spec.size[3] or 1.2)
	part.CFrame = CFrame.lookAt(startPos, startPos + dir * 10)
	part.Color = if spec.kind == "PaintOrb" then PAINT_PALETTE[math.random(1, #PAINT_PALETTE)] else col
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = Workspace

	-- Crisp glowing trail on rockets, arrows, ricochets & accelerating orbs
	if not LowGfxEnabled then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, part.Size.Y * 0.4, 0)
		a0.Parent = part
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -part.Size.Y * 0.4, 0)
		a1.Parent = part
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = if spec.kind == "Rocket" then 0.28 elseif spec.kind == "AccelOrb" then 0.24 else 0.14
		trail.Color = ColorSequence.new(part.Color)
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.LightEmission = 1
		trail.Parent = part
	end

	table.insert(ActiveProjectiles, {
		part = part,
		pos = startPos,
		vel = dir * (spec.speed * speedMult),
		accel = spec.accel,
		gravity = spec.gravity,
		bouncesLeft = spec.bounces,
		kind = spec.kind,
		accent = col,
		expiresAt = os.clock() + spec.lifeSec,
	})
	return true
end

-- 3D Energy Shell Casings ejecting from EjectPort (auto-disabled in Low GFX!)
function VFXController.SpawnShellCasing(ejectCf: CFrame, accentRgb: { number })
	if LowGfxEnabled then
		return
	end
	if #ActiveShells >= MAX_LIVE_SHELLS then
		local old = table.remove(ActiveShells, 1)
		if old ~= nil and old.part.Parent ~= nil then
			old.part:Destroy()
		end
	end

	local shell = Instance.new("Part")
	shell.Name = "EnergyShellCasing"
	shell.Shape = Enum.PartType.Cylinder
	shell.Size = Vector3.new(0.24, 0.08, 0.08)
	shell.CFrame = ejectCf
	shell.Color = Color3.fromRGB(accentRgb[1] or 255, accentRgb[2] or 200, accentRgb[3] or 64):Lerp(Color3.fromRGB(240, 198, 92), 0.55)
	shell.Material = Enum.Material.Neon
	shell.Anchored = true
	shell.CanCollide = false
	shell.CanQuery = false
	shell.CanTouch = false
	shell.CastShadow = false
	shell.Parent = Workspace

	local ejectVel = ejectCf.RightVector * (7.5 + math.random() * 3.5)
		+ ejectCf.UpVector * (4.5 + math.random() * 2.5)
		- ejectCf.LookVector * (1.8 + math.random() * 1.4)

	table.insert(ActiveShells, {
		part = shell,
		pos = ejectCf.Position,
		vel = ejectVel,
		rotVel = Vector3.new(math.random(-18, 18), math.random(-22, 22), math.random(-18, 18)),
		bounced = false,
		expiresAt = os.clock() + 1.25,
	})
end

-- Bullet Whiz Near-Miss Audio when enemy shots zip within 6 studs of local camera!
function VFXController.CheckBulletWhiz(shotStart: Vector3, shotEnd: Vector3)
	local cam = Workspace.CurrentCamera
	if cam == nil then
		return
	end
	local now = os.clock()
	if (now - LastBulletWhizAt) < 0.09 then
		return
	end
	local camPos = cam.CFrame.Position
	local hit = BallisticsConfig.ShouldPlayBulletWhiz(
		{ X = camPos.X, Y = camPos.Y, Z = camPos.Z },
		{ X = shotStart.X, Y = shotStart.Y, Z = shotStart.Z },
		{ X = shotEnd.X, Y = shotEnd.Y, Z = shotEnd.Z },
		BallisticsConfig.BulletWhizThresholdStuds
	)
	if hit then
		LastBulletWhizAt = now
		AudioFX.Play("BulletWhiz", nil, 0.72)
	end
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

	-- 1. Smooth Holo-Dazzle Flashbang fade overlay (supports Dark Flashbang accessibility toggle!)
	local flashFrame = Instance.new("Frame")
	flashFrame.Name = "HoloFlashFade"
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = if DarkFlashEnabled then Color3.fromRGB(11, 15, 25) else Color3.fromRGB(242, 249, 255)
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.Visible = false
	flashFrame.Parent = gui
	FlashFrameRef = flashFrame

	-- 2. Cryo Freeze Frost Border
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

	-- 3. Bloodless Low-HP Holo-Shield Warning Edge Vignette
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
		local safeDt = math.min(dt, 0.05)

		-- Step visible client ballistic projectiles (reusing SharedQueryParams + unified 0.90 bounce restitution!)
		if #ActiveProjectiles > 0 then
			SharedQueryParams.FilterDescendantsInstances = if LocalPlayer.Character ~= nil then { LocalPlayer.Character } else {}
			for i = #ActiveProjectiles, 1, -1 do
				local proj = ActiveProjectiles[i]
				if now >= proj.expiresAt or proj.part.Parent == nil then
					if proj.part.Parent ~= nil then
						proj.part:Destroy()
					end
					table.remove(ActiveProjectiles, i)
					continue
				end
				if proj.accel > 0 and proj.vel.Magnitude > 0.1 then
					proj.vel = proj.vel + proj.vel.Unit * (proj.accel * safeDt)
				end
				if proj.gravity > 0 then
					proj.vel = proj.vel - Vector3.new(0, proj.gravity * safeDt, 0)
				end
				local step = proj.vel * safeDt
				local hit = Workspace:Raycast(proj.pos, step, SharedQueryParams)
				if hit ~= nil then
					if proj.bouncesLeft > 0 then
						proj.bouncesLeft -= 1
						local n = hit.Normal
						proj.vel = (proj.vel - 2 * proj.vel:Dot(n) * n) * (if proj.kind == "BounceGrenade" then 0.65 else 0.90)
						proj.pos = hit.Position + n * 0.22
					else
						VFXController.SpawnImpactDecal(hit.Position, hit.Normal, proj.kind == "PaintOrb", nil)
						proj.part:Destroy()
						table.remove(ActiveProjectiles, i)
						continue
					end
				else
					proj.pos = proj.pos + step
				end
				if proj.vel.Magnitude > 0.2 then
					local u = proj.vel.Unit
					local upAxis = if math.abs(u.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
					proj.part.CFrame = CFrame.lookAt(proj.pos, proj.pos + proj.vel, upAxis)
				end
			end
		end

		-- Step 3D Energy Shell Casings (physics arc + single floor bounce)
		if #ActiveShells > 0 then
			SharedQueryParams.FilterDescendantsInstances = if LocalPlayer.Character ~= nil then { LocalPlayer.Character } else {}
			for i = #ActiveShells, 1, -1 do
				local sh = ActiveShells[i]
				if now >= sh.expiresAt or sh.part.Parent == nil then
					if sh.part.Parent ~= nil then
						sh.part:Destroy()
					end
					table.remove(ActiveShells, i)
					continue
				end
				sh.vel = sh.vel - Vector3.new(0, 42 * safeDt, 0)
				local step = sh.vel * safeDt
				local hit = Workspace:Raycast(sh.pos, step, SharedQueryParams)
				if hit ~= nil then
					local n = hit.Normal
					sh.pos = hit.Position + n * 0.08
					sh.vel = (sh.vel - 2 * sh.vel:Dot(n) * n) * 0.42
					sh.rotVel = sh.rotVel * 0.5
					if not sh.bounced then
						sh.bounced = true
						AudioFX.PlayAtPosition("ShellBounce", sh.pos, 0.55)
					end
				else
					sh.pos = sh.pos + step
				end
				local rotStep = CFrame.Angles(sh.rotVel.X * safeDt, sh.rotVel.Y * safeDt, sh.rotVel.Z * safeDt)
				sh.part.CFrame = CFrame.new(sh.pos) * sh.part.CFrame.Rotation * rotStep
			end
		end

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
