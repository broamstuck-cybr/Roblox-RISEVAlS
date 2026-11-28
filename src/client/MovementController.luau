--!strict

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local CombatMath = require(Shared:WaitForChild("CombatMath"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local KeybindController = require(script.Parent.KeybindController)
local VFXController = require(script.Parent.VFXController)
local ViewmodelController = require(script.Parent.ViewmodelController)

local MovementController = {}

local COYOTE_WINDOW_SEC = 0.12
local JUMP_BUFFER_SEC = 0.12
local AIR_STRAFE_ACCEL = 11.5

local LocalPlayer = Players.LocalPlayer
local BaseFov = GameConfig.defaultSettings.fov
local SpeedBonus = 0
local PrivateSpeedMult = 1.0
local AutoSprintEnabled = GameConfig.defaultSettings.autoSprint
local CameraShakeEnabled = GameConfig.defaultSettings.cameraShake
local ExtraJumpsAllowed = 0
local ExtraJumpsUsed = 0

local IsSliding = false
local CrouchHeld = false
local IsCrouching = false
local IsAirborne = false
local SlideEndsAt = 0
local SlideCooldownAt = 0
local SlideDir = Vector3.zero
local SlideOnRamp = false
local SlideRampNormal = Vector3.new(0, 1, 0)
local LastSlideTrailAt = 0
local IceVel = Vector3.zero
local CameraDipOffset = 0
local TargetFovOffset = 0
local CurrentFov = BaseFov
local IsAds = false
local IsScopedSniper = false
local AdsFov = 72
local TouchPadBoostCooldown = 0
local PortalBoostCooldown = 0

-- Exact RIVALS Coyote Time + Jump Buffer + Blast Momentum Preservation
local LastGroundedAt = 0
local JumpBufferedAt = -10
local BlastPreserveUntil = 0
local CurrentHorizSpeed = 0

-- Status effect timers
local FrozenUntil = 0
local SlowUntil = 0
local SlowPct = 0
local SpeedBuffUntil = 0
local SpeedBuffPct = 0

-- Damped spring camera shake state
local ShakeIntensity = 0
local ShakePhase = 0
local Started = false

local function spawnDoubleJumpAirRing(pos: Vector3)
	local ring = Instance.new("Part")
	ring.Name = "DoubleJumpAirRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.22, 5.8, 5.8)
	ring.CFrame = CFrame.new(pos - Vector3.new(0, 2.7, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = Color3.fromRGB(0, 229, 255)
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.25
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Parent = Workspace
	Debris:AddItem(ring, 0.32)
end

function MovementController.SetBaseFov(fov: number)
	BaseFov = math.clamp(fov, 75, 120)
end

function MovementController.SetWeaponSpeedBonus(bonus: number)
	SpeedBonus = bonus
end

function MovementController.SetDoubleJumps(count: number)
	ExtraJumpsAllowed = math.max(0, count)
end

function MovementController.SetAutoSprint(enabled: boolean)
	AutoSprintEnabled = enabled
end

function MovementController.SetCameraShakeEnabled(enabled: boolean)
	CameraShakeEnabled = enabled
end

function MovementController.AddCameraShake(amount: number)
	if not CameraShakeEnabled then
		return
	end
	ShakeIntensity = math.min(1.6, ShakeIntensity + amount)
end

function MovementController.SetAds(active: boolean, targetAdsFov: number?, isScopedSniper: boolean?)
	IsAds = active
	IsScopedSniper = active and (isScopedSniper == true)
	if targetAdsFov ~= nil then
		AdsFov = targetAdsFov
	end
end

function MovementController.IsCrouchingNow(): boolean
	return IsCrouching or IsSliding
end

function MovementController.IsAirborneNow(): boolean
	return IsAirborne
end

function MovementController.GetHorizontalSpeed(): number
	return CurrentHorizSpeed
end

function MovementController.ApplyLowGfx(enabled: boolean)
	VFXController.SetLowGfx(enabled)
	Lighting.GlobalShadows = not enabled
	for _, child in Lighting:GetChildren() do
		if child:IsA("BloomEffect") or child.Name == "RisevalsBloom" then
			(child :: BloomEffect).Enabled = not enabled
		elseif child:IsA("SunRaysEffect") or child.Name == "RisevalsSunRays" then
			(child :: SunRaysEffect).Enabled = not enabled
		elseif child:IsA("Atmosphere") or child.Name == "RisevalsAtmosphere" then
			(child :: Atmosphere).Density = if enabled then 0.08 else 0.24
		end
	end
end

function MovementController.TriggerScytheDash()
	local char = LocalPlayer.Character
	local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
	local cam = Workspace.CurrentCamera
	if hrp == nil or not hrp:IsA("BasePart") or cam == nil then
		return
	end
	local dashDir = cam.CFrame.LookVector
	hrp.AssemblyLinearVelocity = dashDir * GameConfig.scytheDashSpeed + Vector3.new(0, 14, 0)
	BlastPreserveUntil = os.clock() + 0.75
	TargetFovOffset = 14
	MovementController.AddCameraShake(0.45)
	VFXController.PulseSpeedLines(0.85, 0.45)
	AudioFX.Play("MeleeDash")
end

function MovementController.TriggerGrappleZip(targetPos: Vector3, pullSpeed: number)
	local char = LocalPlayer.Character
	local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
	if hrp == nil or not hrp:IsA("BasePart") then
		return
	end
	local diff = targetPos - hrp.Position
	if diff.Magnitude < 0.5 then
		return
	end
	hrp.AssemblyLinearVelocity = diff.Unit * pullSpeed + Vector3.new(0, 16, 0)
	BlastPreserveUntil = os.clock() + 0.9
	TargetFovOffset = 16
	MovementController.AddCameraShake(0.35)
	VFXController.PulseSpeedLines(0.80, 0.55)
	AudioFX.Play("Grapple")
end

function MovementController.TrySlide()
	local now = os.clock()
	if IsSliding or now < SlideCooldownAt or now < FrozenUntil then
		return
	end
	local char = LocalPlayer.Character
	local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
	if char == nil or hum == nil or hrp == nil or not hrp:IsA("BasePart") or hum.Health <= 0 then
		return
	end
	if hum.FloorMaterial == Enum.Material.Air and not CombatMath.CanCoyoteJump(now - LastGroundedAt, COYOTE_WINDOW_SEC) then
		return
	end

	local moveDir = hum.MoveDirection
	if moveDir.Magnitude < 0.1 then
		local cam = Workspace.CurrentCamera
		if cam ~= nil then
			local look = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			moveDir = if look.Magnitude > 0.01 then look.Unit else hrp.CFrame.LookVector
		else
			moveDir = hrp.CFrame.LookVector
		end
	else
		moveDir = moveDir.Unit
	end

	local mult = 1.0
	SlideOnRamp = false
	SlideRampNormal = Vector3.new(0, 1, 0)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { char }
	local floorHit = Workspace:Raycast(hrp.Position, Vector3.new(0, -6, 0), rp)
	if floorHit ~= nil then
		SlideRampNormal = floorHit.Normal
		if CollectionService:HasTag(floorHit.Instance, "SlideRamp") then
			local boostAttr = floorHit.Instance:GetAttribute("RampBoostMultiplier")
			mult = if typeof(boostAttr) == "number" then boostAttr else GameConfig.rampSlideMultiplier
			SlideOnRamp = true
		elseif CollectionService:HasTag(floorHit.Instance, "IceSurface") then
			mult = 1.25
		elseif floorHit.Normal.Y < 0.94 then
			mult = GameConfig.rampSlideMultiplier
			SlideOnRamp = true
		end
	end

	-- True ramp-slope projection along surface normal!
	local projected = CombatMath.ComputeRampSlideVector(
		{ X = moveDir.X, Y = 0, Z = moveDir.Z },
		{ X = SlideRampNormal.X, Y = SlideRampNormal.Y, Z = SlideRampNormal.Z }
	)
	local slopeDir = Vector3.new(projected.X, projected.Y, projected.Z)

	IsSliding = true
	SlideDir = moveDir
	SlideEndsAt = now + GameConfig.slideDurationSec
	SlideCooldownAt = now + GameConfig.slideDurationSec + GameConfig.slideCooldownSec
	TargetFovOffset = if mult > 1.0 then 14 else 10
	MovementController.AddCameraShake(0.22)
	VFXController.PulseSpeedLines(if SlideOnRamp then 0.85 else 0.45, GameConfig.slideDurationSec)
	ViewmodelController.SetSliding(true)
	AudioFX.Play("Slide")
	Remotes.Get("ShopAction"):FireServer("ReportSlide", "slide")

	local boost = GameConfig.slideBoostSpeed * mult * math.clamp(PrivateSpeedMult, 0.7, 1.6)
	hrp.AssemblyLinearVelocity = Vector3.new(
		slopeDir.X * boost,
		if SlideOnRamp then math.max(hrp.AssemblyLinearVelocity.Y, slopeDir.Y * boost) else hrp.AssemblyLinearVelocity.Y,
		slopeDir.Z * boost
	)
end

function MovementController.IsSlidingNow(): boolean
	return IsSliding
end

local function executeJump(hum: Humanoid, hrp: BasePart, now: number): boolean
	if now < FrozenUntil then
		return false
	end
	if IsSliding then
		IsSliding = false
		ViewmodelController.SetSliding(false)
		local rampMult = if SlideOnRamp then 1.18 else 1.0
		local projected = CombatMath.ComputeRampSlideVector(
			{ X = SlideDir.X, Y = 0, Z = SlideDir.Z },
			{ X = SlideRampNormal.X, Y = SlideRampNormal.Y, Z = SlideRampNormal.Z }
		)
		local horizBoost = GameConfig.slideBoostSpeed * GameConfig.slideJumpBoost * rampMult
		local vertBoost = GameConfig.jumpPower * (if SlideOnRamp then 1.24 else 1.08) + math.max(0, projected.Y * 24)
		hrp.AssemblyLinearVelocity = Vector3.new(
			SlideDir.X * horizBoost,
			vertBoost,
			SlideDir.Z * horizBoost
		)
		BlastPreserveUntil = now + 0.8
		TargetFovOffset = if SlideOnRamp then 16 else 12
		if SlideOnRamp then
			VFXController.PulseSpeedLines(0.85, 0.5)
		end
		ViewmodelController.NotifyJumpLand(0.75)
		return true
	end

	local canCoyote = hum.FloorMaterial ~= Enum.Material.Air
		or CombatMath.CanCoyoteJump(now - LastGroundedAt, COYOTE_WINDOW_SEC)
	if canCoyote then
		LastGroundedAt = -10
		hrp.AssemblyLinearVelocity = Vector3.new(
			hrp.AssemblyLinearVelocity.X,
			GameConfig.jumpPower,
			hrp.AssemblyLinearVelocity.Z
		)
		ViewmodelController.NotifyJumpLand(0.6)
		return true
	end

	if ExtraJumpsUsed < ExtraJumpsAllowed then
		ExtraJumpsUsed += 1
		hrp.AssemblyLinearVelocity = Vector3.new(
			hrp.AssemblyLinearVelocity.X,
			GameConfig.doubleJumpPower,
			hrp.AssemblyLinearVelocity.Z
		)
		spawnDoubleJumpAirRing(hrp.Position)
		TargetFovOffset = 9
		ViewmodelController.NotifyJumpLand(0.85)
		AudioFX.Play("JumpPad", nil, 0.55)
		return true
	end
	return false
end

function MovementController.Init()
	-- Lifecycle hook for Controller Registry
end

function MovementController.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("GrappleImpulse").OnClientEvent:Connect(function(targetPos: unknown, speed: unknown)
		if typeof(targetPos) == "Vector3" then
			local pullSpd = if typeof(speed) == "number" then speed else GameConfig.grapplePullSpeed
			MovementController.TriggerGrappleZip(targetPos, pullSpd)
		end
	end)

	-- Impulse-Preserving Blast Jumping (Nova-RPG, Pulse-Orb, Pulse-Satchel)
	Remotes.Get("BlastImpulse").OnClientEvent:Connect(function(impulseRaw: unknown)
		if typeof(impulseRaw) ~= "Vector3" then
			return
		end
		local char = LocalPlayer.Character
		local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
		if hrp == nil or not hrp:IsA("BasePart") then
			return
		end
		hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity + (impulseRaw :: Vector3) * 0.45
		BlastPreserveUntil = os.clock() + 1.15
		TargetFovOffset = 15
		MovementController.AddCameraShake(0.45)
		VFXController.PulseSpeedLines(0.80, 0.55)
	end)

	Remotes.Get("PrivateServerUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local payload = raw :: { [string]: unknown }
		local rules = payload.rules
		if typeof(rules) == "table" then
			local sm = (rules :: { [string]: unknown }).speedMult
			if typeof(sm) == "number" and sm == sm then
				PrivateSpeedMult = math.clamp(sm, 0.7, 2.0)
			end
		end
	end)

	Remotes.Get("StatusEffect").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		local dur = if typeof(ev.duration) == "number" then ev.duration else 1.5
		local amt = if typeof(ev.amount) == "number" then ev.amount else 0.25
		local now = os.clock()
		if ev.kind == "Freeze" then
			FrozenUntil = math.max(FrozenUntil, now + dur)
			AudioFX.Play("Freeze")
		elseif ev.kind == "Slow" then
			SlowUntil = math.max(SlowUntil, now + dur)
			SlowPct = math.clamp(if amt > 1 then amt / 100 else amt, 0.1, 0.55)
		elseif ev.kind == "SpeedBuff" then
			SpeedBuffUntil = math.max(SpeedBuffUntil, now + dur)
			SpeedBuffPct = math.clamp(if amt > 1 then amt / 100 else amt, 0.1, 0.5)
			TargetFovOffset = 10
			AudioFX.Play("WarHorn", nil, 0.7)
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
		if gp or KeybindController.IsCapturing() then
			return
		end
		if KeybindController.Matches("Slide", input.KeyCode) or input.KeyCode == Enum.KeyCode.LeftControl then
			CrouchHeld = true
			-- RIVALS Hold Crouch / Slide: moving >= 13 studs/s initiates Slide; stationary/slow enters Crouch; airborne triggers Fast Fall / Wall Skid!
			if not IsAirborne and CurrentHorizSpeed >= 13 then
				MovementController.TrySlide()
			end
		elseif input.KeyCode == Enum.KeyCode.Space then
			local now = os.clock()
			JumpBufferedAt = now
			local char = LocalPlayer.Character
			local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
			local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
			if hum ~= nil and hrp ~= nil and hrp:IsA("BasePart") then
				if executeJump(hum, hrp, now) then
					JumpBufferedAt = -10
				end
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if KeybindController.Matches("Slide", input.KeyCode) or input.KeyCode == Enum.KeyCode.LeftControl then
			CrouchHeld = false
			IsCrouching = false
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local char = LocalPlayer.Character
		local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
		local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
		local cam = Workspace.CurrentCamera
		if char == nil or hum == nil or hrp == nil or not hrp:IsA("BasePart") or cam == nil then
			return
		end

		local now = os.clock()
		local grounded = hum.FloorMaterial ~= Enum.Material.Air
		IsAirborne = not grounded
		if grounded then
			LastGroundedAt = now
			ExtraJumpsUsed = 0
			-- Consume buffered jump immediately on landing!
			if CombatMath.IsJumpBuffered(now - JumpBufferedAt, JUMP_BUFFER_SEC) then
				if executeJump(hum, hrp, now) then
					JumpBufferedAt = -10
				end
			end
		end

		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { char }
		local under = Workspace:Raycast(hrp.Position, Vector3.new(0, -4.8, 0), rp)
		local onIce = under ~= nil and CollectionService:HasTag(under.Instance, "IceSurface")

		if now < FrozenUntil then
			if IsSliding then
				IsSliding = false
				ViewmodelController.SetSliding(false)
			end
			IsCrouching = false
			hum.WalkSpeed = 0
			hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
		elseif IsSliding then
			IsCrouching = false
			if now >= SlideEndsAt or not grounded then
				IsSliding = false
				ViewmodelController.SetSliding(false)
				-- Keeping Crouch held after slide finishes smoothly holds Crouch!
				if CrouchHeld and grounded then
					IsCrouching = true
				end
			else
				local remaining = (SlideEndsAt - now) / GameConfig.slideDurationSec
				local spd = (GameConfig.baseWalkSpeed + (GameConfig.slideBoostSpeed - GameConfig.baseWalkSpeed) * remaining)
					* math.clamp(PrivateSpeedMult, 0.7, 1.6)
				hrp.AssemblyLinearVelocity = Vector3.new(SlideDir.X * spd, hrp.AssemblyLinearVelocity.Y, SlideDir.Z * spd)
				if (now - LastSlideTrailAt) >= 0.16 then
					LastSlideTrailAt = now
					Remotes.Get("ReplicateAction"):FireServer({ kind = "SlideTrail", pos = hrp.Position })
				end
			end
		else
			IsCrouching = CrouchHeld and grounded
			local isMoving = hum.MoveDirection.Magnitude > 0.1
			local sprintBonus = if AutoSprintEnabled and isMoving and not IsAds and not IsCrouching then GameConfig.sprintBonusSpeed else 0
			local buffMult = 1.0
			if now < SpeedBuffUntil then
				buffMult += SpeedBuffPct
			end
			if now < SlowUntil then
				buffMult -= SlowPct
			end
			-- ADS Speed Scale: 0.62x Sniper Scoped, 0.78x regular ADS; Hold Crouch = 11.5 WalkSpeed!
			local adsWalkMult = if IsScopedSniper then 0.62 elseif IsAds then 0.78 else 1.0
			local baseSpd = if IsCrouching then 11.5 else (GameConfig.baseWalkSpeed + SpeedBonus + sprintBonus)
			local targetSpd = math.max(6, baseSpd * buffMult * adsWalkMult * PrivateSpeedMult)
			hum.WalkSpeed = targetSpd

			if not grounded then
				-- Momentum-preserving Air-Strafe + Wall Skid / Mid-Air Fast Fall when holding Crouch!
				local curVel = hrp.AssemblyLinearVelocity
				local wish = hum.MoveDirection
				local wishCap = if now < BlastPreserveUntil then math.max(targetSpd, 48) else math.max(targetSpd, 30)
				local nx, nz = CombatMath.ComputeAirStrafeVelocity(
					curVel.X,
					curVel.Z,
					wish.X,
					wish.Z,
					wishCap,
					AIR_STRAFE_ACCEL,
					dt
				)
				local ny = curVel.Y

				if CrouchHeld then
					-- Check nearby lateral wall (<= 2.8 studs L/R/Fwd) for Wall Skid / Wall Slide!
					local wallHit: RaycastResult? = nil
					local probeDirs = { hrp.CFrame.RightVector, -hrp.CFrame.RightVector, hrp.CFrame.LookVector }
					for _, pDir in probeDirs do
						local wh = Workspace:Raycast(hrp.Position, pDir * 2.8, rp)
						if wh ~= nil and math.abs(wh.Normal.Y) < 0.35 then
							wallHit = wh
							break
						end
					end
					if wallHit ~= nil then
						local sk = CombatMath.ComputeWallSkidVelocity(
							{ X = nx, Y = ny, Z = nz },
							{ X = wallHit.Normal.X, Y = wallHit.Normal.Y, Z = wallHit.Normal.Z }
						)
						nx, ny, nz = sk.X, sk.Y, sk.Z
					else
						-- Open-air Crouch = RIVALS Fast Fall (-88 studs/s^2, capped -72 Y) to chain slide-jumps!
						ny = CombatMath.ComputeFastFallY(ny, dt)
					end
				end

				hrp.AssemblyLinearVelocity = Vector3.new(nx, ny, nz)
			elseif onIce then
				local desired = hum.MoveDirection * (targetSpd * 1.12)
				IceVel = IceVel:Lerp(desired, math.min(1, dt * 2.4))
				hrp.AssemblyLinearVelocity = Vector3.new(IceVel.X, hrp.AssemblyLinearVelocity.Y, IceVel.Z)
			else
				IceVel = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z)
			end
		end

		CurrentHorizSpeed = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude

		-- CollectionService JumpPad & UpPortal bounce detection
		if under ~= nil then
			if now > TouchPadBoostCooldown then
				local isTaggedPad = CollectionService:HasTag(under.Instance, "JumpPad")
				local boostAttr = under.Instance:GetAttribute("JumpBoost")
				if isTaggedPad or typeof(boostAttr) == "number" then
					local boost = if typeof(boostAttr) == "number" then boostAttr else 84
					TouchPadBoostCooldown = now + 0.5
					hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, boost, hrp.AssemblyLinearVelocity.Z)
					BlastPreserveUntil = now + 0.9
					TargetFovOffset = 12
					MovementController.AddCameraShake(0.30)
					VFXController.PulseSpeedLines(0.7, 0.45)
					AudioFX.Play("JumpPad")
				end
			end
			if now > PortalBoostCooldown and CollectionService:HasTag(under.Instance, "UpPortal") then
				PortalBoostCooldown = now + 0.65
				hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, GameConfig.upPortalVelocity, hrp.AssemblyLinearVelocity.Z)
				BlastPreserveUntil = now + 1.0
				TargetFovOffset = 16
				MovementController.AddCameraShake(0.35)
				VFXController.PulseSpeedLines(0.85, 0.55)
				AudioFX.Play("Portal")
			end
		end

		local desiredDip = if IsSliding then -1.75 elseif IsCrouching then -1.45 else 0
		CameraDipOffset += (desiredDip - CameraDipOffset) * math.min(1, dt * 14)

		local shakeX = 0
		local shakeY = 0
		if ShakeIntensity > 0.005 then
			ShakePhase += dt * 42
			shakeX = math.sin(ShakePhase * 1.3) * ShakeIntensity * 0.25
			shakeY = math.cos(ShakePhase * 1.7) * ShakeIntensity * 0.22
			ShakeIntensity = math.max(0, ShakeIntensity - dt * 4.5)
		else
			ShakeIntensity = 0
		end
		local tpOffsetX = if ViewmodelController.IsThirdPerson() then 2.15 else 0
		local tpOffsetY = if ViewmodelController.IsThirdPerson() then 0.72 else 0
		hum.CameraOffset = Vector3.new(shakeX + tpOffsetX, CameraDipOffset + shakeY + tpOffsetY, 0)

		TargetFovOffset += (0 - TargetFovOffset) * math.min(1, dt * 6)
		local goalFov = if IsAds then AdsFov else (BaseFov + TargetFovOffset)
		CurrentFov += (goalFov - CurrentFov) * math.min(1, dt * 16)
		cam.FieldOfView = CurrentFov
	end)
end

return MovementController
