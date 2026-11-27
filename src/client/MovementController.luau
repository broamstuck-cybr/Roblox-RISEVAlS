--!strict

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local MovementController = {}

local LocalPlayer = Players.LocalPlayer
local BaseFov = GameConfig.defaultSettings.fov
local SpeedBonus = 0
local PrivateSpeedMult = 1.0
local AutoSprintEnabled = GameConfig.defaultSettings.autoSprint
local CameraShakeEnabled = GameConfig.defaultSettings.cameraShake
local ExtraJumpsAllowed = 0
local ExtraJumpsUsed = 0

local IsSliding = false
local SlideEndsAt = 0
local SlideCooldownAt = 0
local SlideDir = Vector3.zero
local IceVel = Vector3.zero
local CameraDipOffset = 0
local TargetFovOffset = 0
local CurrentFov = BaseFov
local IsAds = false
local AdsFov = 72
local TouchPadBoostCooldown = 0
local PortalBoostCooldown = 0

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

function MovementController.SetAds(active: boolean, targetAdsFov: number?)
	IsAds = active
	if targetAdsFov ~= nil then
		AdsFov = targetAdsFov
	end
end

function MovementController.ApplyLowGfx(enabled: boolean)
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
	TargetFovOffset = 14
	MovementController.AddCameraShake(0.45)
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
	TargetFovOffset = 16
	MovementController.AddCameraShake(0.35)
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
	if hum.FloorMaterial == Enum.Material.Air then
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
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { char }
	local floorHit = Workspace:Raycast(hrp.Position, Vector3.new(0, -6, 0), rp)
	if floorHit ~= nil then
		if CollectionService:HasTag(floorHit.Instance, "SlideRamp") then
			local boostAttr = floorHit.Instance:GetAttribute("RampBoostMultiplier")
			mult = if typeof(boostAttr) == "number" then boostAttr else GameConfig.rampSlideMultiplier
		elseif CollectionService:HasTag(floorHit.Instance, "IceSurface") then
			mult = 1.25
		elseif floorHit.Normal.Y < 0.94 then
			mult = GameConfig.rampSlideMultiplier
		end
	end

	IsSliding = true
	SlideDir = moveDir
	SlideEndsAt = now + GameConfig.slideDurationSec
	SlideCooldownAt = now + GameConfig.slideDurationSec + GameConfig.slideCooldownSec
	TargetFovOffset = if mult > 1.0 then 14 else 10
	MovementController.AddCameraShake(0.22)
	AudioFX.Play("Slide")
	Remotes.Get("ShopAction"):FireServer("ReportSlide", "slide")

	hrp.AssemblyLinearVelocity = Vector3.new(
		moveDir.X * GameConfig.slideBoostSpeed * mult,
		hrp.AssemblyLinearVelocity.Y,
		moveDir.Z * GameConfig.slideBoostSpeed * mult
	)
end

function MovementController.IsSlidingNow(): boolean
	return IsSliding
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
		if gp then
			return
		end
		if input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.LeftControl then
			MovementController.TrySlide()
		elseif input.KeyCode == Enum.KeyCode.Space then
			if os.clock() < FrozenUntil then
				return
			end
			local char = LocalPlayer.Character
			local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
			local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
			if hum == nil or hrp == nil or not hrp:IsA("BasePart") then
				return
			end
			if IsSliding then
				IsSliding = false
				hrp.AssemblyLinearVelocity = Vector3.new(
					SlideDir.X * GameConfig.slideBoostSpeed * GameConfig.slideJumpBoost,
					GameConfig.jumpPower * 1.08,
					SlideDir.Z * GameConfig.slideBoostSpeed * GameConfig.slideJumpBoost
				)
				TargetFovOffset = 12
			elseif hum.FloorMaterial == Enum.Material.Air and ExtraJumpsUsed < ExtraJumpsAllowed then
				ExtraJumpsUsed += 1
				hrp.AssemblyLinearVelocity = Vector3.new(
					hrp.AssemblyLinearVelocity.X,
					GameConfig.doubleJumpPower,
					hrp.AssemblyLinearVelocity.Z
				)
				TargetFovOffset = 8
				AudioFX.Play("JumpPad", nil, 0.55)
			end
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

		if hum.FloorMaterial ~= Enum.Material.Air then
			ExtraJumpsUsed = 0
		end

		local now = os.clock()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { char }
		local under = Workspace:Raycast(hrp.Position, Vector3.new(0, -4.8, 0), rp)
		local onIce = under ~= nil and CollectionService:HasTag(under.Instance, "IceSurface")

		if now < FrozenUntil then
			IsSliding = false
			hum.WalkSpeed = 0
			hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
		elseif IsSliding then
			if now >= SlideEndsAt or hum.FloorMaterial == Enum.Material.Air then
				IsSliding = false
			else
				local remaining = (SlideEndsAt - now) / GameConfig.slideDurationSec
				local spd = GameConfig.baseWalkSpeed
					+ (GameConfig.slideBoostSpeed - GameConfig.baseWalkSpeed) * remaining
				hrp.AssemblyLinearVelocity = Vector3.new(SlideDir.X * spd, hrp.AssemblyLinearVelocity.Y, SlideDir.Z * spd)
			end
		else
			local isMoving = hum.MoveDirection.Magnitude > 0.1
			local sprintBonus = if AutoSprintEnabled and isMoving and not IsAds then GameConfig.sprintBonusSpeed else 0
			local buffMult = 1.0
			if now < SpeedBuffUntil then
				buffMult += SpeedBuffPct
			end
			if now < SlowUntil then
				buffMult -= SlowPct
			end
			local targetSpd = math.max(6, (GameConfig.baseWalkSpeed + SpeedBonus + sprintBonus) * buffMult * PrivateSpeedMult)
			hum.WalkSpeed = targetSpd

			if onIce then
				local desired = hum.MoveDirection * (targetSpd * 1.12)
				IceVel = IceVel:Lerp(desired, math.min(1, dt * 2.4))
				hrp.AssemblyLinearVelocity = Vector3.new(IceVel.X, hrp.AssemblyLinearVelocity.Y, IceVel.Z)
			else
				IceVel = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z)
			end
		end

		-- CollectionService JumpPad & UpPortal bounce detection
		if under ~= nil then
			if now > TouchPadBoostCooldown then
				local isTaggedPad = CollectionService:HasTag(under.Instance, "JumpPad")
				local boostAttr = under.Instance:GetAttribute("JumpBoost")
				if isTaggedPad or typeof(boostAttr) == "number" then
					local boost = if typeof(boostAttr) == "number" then boostAttr else 84
					TouchPadBoostCooldown = now + 0.5
					hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, boost, hrp.AssemblyLinearVelocity.Z)
					TargetFovOffset = 12
					MovementController.AddCameraShake(0.30)
					AudioFX.Play("JumpPad")
				end
			end
			if now > PortalBoostCooldown and CollectionService:HasTag(under.Instance, "UpPortal") then
				PortalBoostCooldown = now + 0.65
				hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, GameConfig.upPortalVelocity, hrp.AssemblyLinearVelocity.Z)
				TargetFovOffset = 16
				MovementController.AddCameraShake(0.35)
				AudioFX.Play("Portal")
			end
		end

		local desiredDip = if IsSliding then -1.75 else 0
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
		hum.CameraOffset = Vector3.new(shakeX, CameraDipOffset + shakeY, 0)

		TargetFovOffset += (0 - TargetFovOffset) * math.min(1, dt * 6)
		local goalFov = if IsAds then AdsFov else (BaseFov + TargetFovOffset)
		CurrentFov += (goalFov - CurrentFov) * math.min(1, dt * 16)
		cam.FieldOfView = CurrentFov
	end)
end

return MovementController
