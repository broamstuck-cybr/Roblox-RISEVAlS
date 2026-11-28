--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local PartyMath = require(Shared:WaitForChild("PartyMath"))
local Spring = require(Shared:WaitForChild("Spring"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

export type AnimInputs = {
	dt: number,
	moveSpeed: number,
	isGrounded: boolean,
	isSliding: boolean,
	isCrouching: boolean?,
	isAds: boolean,
	mouseDeltaX: number,
	mouseDeltaY: number,
	bowCharge: number,
	isSpinningUp: boolean,
	weaponId: string,
	sightAnchorOffset: Vector3?,
}

export type AnimOutput = {
	rootOffset: CFrame,
	cameraRollRad: number,
	subPartDeltas: { [string]: CFrame },
	activeState: PartyMath.AnimationStateName,
}

type AnimatorState = {
	time: number,
	bobPhase: number,
	swayX: number,
	swayY: number,
	adsAlpha: number,
	slideAlpha: number,
	sprintAlpha: number,
	equipElapsed: number,
	equipDuration: number,
	recoilZ: number,
	recoilPitch: number,
	boltCycle: number,
	pumpCycle: number,
	cylinderAngle: number,
	barrelSpinAngle: number,
	reloadElapsed: number,
	reloadDuration: number,
	isReloading: boolean,
	meleeElapsed: number,
	meleeDuration: number,
	meleeVariant: string,
	meleeComboFlip: number,
	throwWindup: number,
	inspectElapsed: number,
	inspectDuration: number,
	isInspecting: boolean,
	landDip: number,
	landVel: number,
	wasGrounded: boolean,
	prevWeaponId: string,
	charmAngleX: number,
	charmAngleZ: number,
	charmVelX: number,
	charmVelZ: number,
	wasSliding: boolean,
	shieldRaised: boolean,
	bladeMode: boolean,
}

local ViewmodelAnimator = {}
ViewmodelAnimator.STATES = PartyMath.ANIMATION_STATES

-- Sub-stepped 3D Damped Springs (Spring.luau) for jitter-free viewmodel recoil, sway, bob, landing dip & slide shake
local RecoilSpring = Spring.new(4.0, 95, 6.4, 4.5)
local SwaySpring = Spring.new(4.2, 62, 5.8, 4.0)
local BobSpring = Spring.new(4.5, 58, 5.4, 4.0)
local LandSpring = Spring.new(3.6, 98, 5.6, 4.4)
local SlideShakeSpring = Spring.new(3.8, 76, 5.2, 4.2)

local State: AnimatorState = {
	time = 0,
	bobPhase = 0,
	swayX = 0,
	swayY = 0,
	adsAlpha = 0,
	slideAlpha = 0,
	sprintAlpha = 0,
	equipElapsed = 1,
	equipDuration = 0.35,
	recoilZ = 0,
	recoilPitch = 0,
	boltCycle = 0,
	pumpCycle = 0,
	cylinderAngle = 0,
	barrelSpinAngle = 0,
	reloadElapsed = 0,
	reloadDuration = 1.4,
	isReloading = false,
	meleeElapsed = 1,
	meleeDuration = 0.32,
	meleeVariant = "Slash",
	meleeComboFlip = 1,
	throwWindup = 0,
	inspectElapsed = 0,
	inspectDuration = 2.2,
	isInspecting = false,
	landDip = 0,
	landVel = 0,
	wasGrounded = true,
	prevWeaponId = "akv_pulse",
	charmAngleX = 0,
	charmAngleZ = 0,
	charmVelX = 0,
	charmVelZ = 0,
	wasSliding = false,
	shieldRaised = false,
	bladeMode = false,
}

function ViewmodelAnimator.SetShieldRaised(raised: boolean)
	State.shieldRaised = raised
end

function ViewmodelAnimator.SetBladeMode(active: boolean)
	State.bladeMode = active
end

function ViewmodelAnimator.TriggerEquip(weaponId: string)
	local def = WeaponConfig.Get(weaponId)
	local dur = if def ~= nil then math.clamp(def.equipCooldown * 0.55, 0.18, 0.55) else 0.32
	State.equipElapsed = 0
	State.equipDuration = dur
	State.isReloading = false
	State.isInspecting = false
	State.throwWindup = 0
	State.shieldRaised = false
	State.prevWeaponId = weaponId
	RecoilSpring:Reset()
end

function ViewmodelAnimator.TriggerFire(weaponId: string, recoilAmount: number)
	local adsDamp = if State.adsAlpha > 0.4 then 0.70 else 1.0
	local kickZ = math.min(0.65, recoilAmount * 0.22 * adsDamp)
	local kickPitch = math.min(18, recoilAmount * 3.1 * adsDamp)
	local kickYaw = (math.random() - 0.5) * recoilAmount * 0.9 * adsDamp
	RecoilSpring:Shove(Vector3.new(kickPitch * 0.95, kickYaw * 0.85, kickZ * 6.5))
	State.recoilZ = math.min(0.68, State.recoilZ + recoilAmount * 0.10 * adsDamp)
	State.recoilPitch = math.min(15, State.recoilPitch + recoilAmount * 1.4 * adsDamp)
	State.charmVelX = math.clamp(State.charmVelX - recoilAmount * 2.6, -12, 12)
	State.isInspecting = false
	local def = WeaponConfig.Get(weaponId)
	if def ~= nil then
		if def.fireMode == "Shotgun" then
			State.pumpCycle = 1.0
		elseif weaponId == "apex_revolver" then
			State.cylinderAngle += math.rad(60)
		else
			State.boltCycle = 1.0
		end
	end
end

function ViewmodelAnimator.TriggerReload(durationSec: number)
	State.isReloading = true
	State.reloadElapsed = 0
	State.reloadDuration = math.max(0.4, durationSec)
	State.isInspecting = false
end

function ViewmodelAnimator.CancelReload()
	State.isReloading = false
end

function ViewmodelAnimator.TriggerMelee(variant: string?)
	State.meleeVariant = variant or "Slash"
	State.meleeElapsed = 0
	State.meleeDuration = if State.meleeVariant == "Spin"
		then 0.48
		elseif State.meleeVariant == "Deflect" then 0.55
		elseif State.meleeVariant == "Backstab" then 0.34
		else 0.28
	State.meleeComboFlip = -State.meleeComboFlip
	State.isInspecting = false
end

function ViewmodelAnimator.SetThrowWindup(alpha: number)
	State.throwWindup = math.clamp(alpha, 0, 1)
	if alpha > 0.05 then
		State.isInspecting = false
	end
end

function ViewmodelAnimator.TriggerInspect()
	if State.isReloading then
		return
	end
	State.isInspecting = true
	State.inspectElapsed = 0
	State.inspectDuration = 2.2
end

function ViewmodelAnimator.TriggerJumpLand(impulse: number)
	State.landVel = math.clamp(State.landVel + impulse, -2.5, 2.5)
	LandSpring:Shove(Vector3.new(0, math.clamp(impulse, -2.5, 2.5) * 1.15, 0))
end

function ViewmodelAnimator.GetAdsAlpha(): number
	return State.adsAlpha
end

function ViewmodelAnimator.Step(inputs: AnimInputs): AnimOutput
	local dt = math.clamp(inputs.dt, 0.001, 0.1)
	State.time += dt

	local def = WeaponConfig.Get(inputs.weaponId)
	local slot = if def ~= nil then def.slot else "Primary"
	local fireMode = if def ~= nil then def.fireMode else "Auto"
	local subParts: { [string]: CFrame } = {}

	-- 1. Spring-driven Sway, ADS, Slide & Sprint blends
	local isCrouching = inputs.isCrouching == true or inputs.isSliding
	local targetAds = if inputs.isAds and not State.isReloading then 1 else 0
	State.adsAlpha += (targetAds - State.adsAlpha) * math.min(1, dt * 15)

	local targetSlide = if inputs.isSliding then 1 else 0
	State.slideAlpha += (targetSlide - State.slideAlpha) * math.min(1, dt * 14)
	if inputs.isSliding and not State.wasSliding then
		SlideShakeSpring:Shove(Vector3.new(0.42, -0.35, 0.25))
	end
	State.wasSliding = inputs.isSliding

	local stanceSwayMult = (if State.adsAlpha > 0.35 then 0.10 else 1.0) * (if isCrouching then 0.35 else 1.0)
	SwaySpring:Shove(Vector3.new(
		math.clamp(-inputs.mouseDeltaX / 420, -0.22, 0.22) * stanceSwayMult,
		math.clamp(inputs.mouseDeltaY / 260, -0.18, 0.18) * stanceSwayMult,
		0
	))
	local swayVec = SwaySpring:Update(dt)
	State.swayX = math.clamp(swayVec.X, -0.16, 0.16)
	State.swayY = math.clamp(swayVec.Y, -0.12, 0.12)

	local isRunning = inputs.isGrounded and inputs.moveSpeed > 12 and not inputs.isAds and not inputs.isSliding and not isCrouching
	local targetSprint = if isRunning then 1 else 0
	State.sprintAlpha += (targetSprint - State.sprintAlpha) * math.min(1, dt * 10)

	-- 2. Sub-stepped JumpLandImpact Spring
	if inputs.isGrounded and not State.wasGrounded then
		LandSpring:Shove(Vector3.new(0, -1.55, 0.18))
		State.landVel = -1.35
	elseif not inputs.isGrounded and State.wasGrounded then
		LandSpring:Shove(Vector3.new(0, 0.72, -0.08))
		State.landVel = 0.65
	else
		State.landVel *= math.max(0, 1 - dt * 8)
	end
	State.wasGrounded = inputs.isGrounded
	local landVec = LandSpring:Update(dt)
	State.landDip = math.clamp(landVec.Y, -0.24, 0.20)
	local slideShakeVec = SlideShakeSpring:Update(dt)

	-- 3. IdleBreath + Spring-driven RunBob (0.10x ADS / 0.20x Crouch-Slide damping!)
	local breathX = math.sin(State.time * 1.6) * 0.008 * (1 - State.adsAlpha * 0.85)
	local breathY = math.cos(State.time * 2.1) * 0.010 * (1 - State.adsAlpha * 0.85)
	if inputs.isGrounded and inputs.moveSpeed > 2 then
		State.bobPhase += dt * (7.5 + inputs.moveSpeed * 0.18)
	end
	local bobStance = (if State.adsAlpha > 0.35 then 0.10 else (1 - State.adsAlpha * 0.88))
		* (if isCrouching then 0.20 else 1.0)
	local moveFactor = math.clamp(inputs.moveSpeed / 20, 0, 1.2)
	BobSpring:Shove(Vector3.new(
		math.cos(State.bobPhase) * 0.055 * moveFactor * bobStance,
		math.abs(math.sin(State.bobPhase)) * -0.048 * moveFactor * bobStance,
		0
	))
	local bobVec = BobSpring:Update(dt)
	local bobX = math.clamp(bobVec.X, -0.07, 0.07)
	local bobY = math.clamp(-bobVec.Y, -0.06, 0.06)

	-- 4. Spring-driven FireKick + mechanical sub-parts (AnimBolt, AnimPump, AnimCylinder, AnimBarrelSpin)
	local recoilVec = RecoilSpring:Update(dt)
	State.recoilZ += (0 - State.recoilZ) * math.min(1, dt * 16)
	State.recoilPitch += (0 - State.recoilPitch) * math.min(1, dt * 14)
	local effRecoilZ = math.clamp(State.recoilZ + recoilVec.Z * 0.12, -0.08, 0.72)
	local effRecoilPitch = math.clamp(State.recoilPitch + recoilVec.X * 1.15, -4, 24)
	local effRecoilYaw = math.clamp(recoilVec.Y * 0.85, -8, 8)
	State.boltCycle = math.max(0, State.boltCycle - dt * 10)
	State.pumpCycle = math.max(0, State.pumpCycle - dt * 3.4)
	if inputs.isSpinningUp or (fireMode == "SpinupAuto" and State.recoilZ > 0.04) then
		State.barrelSpinAngle += dt * 22
	end

	if State.boltCycle > 0.01 then
		local boltPull = math.sin(State.boltCycle * math.pi) * 0.28
		subParts.AnimBolt = CFrame.new(0, 0, boltPull)
	end
	if State.pumpCycle > 0.01 then
		local pumpShift = math.sin(State.pumpCycle * math.pi) * 0.36
		subParts.AnimPump = CFrame.new(0, 0, pumpShift)
	end
	if math.abs(State.cylinderAngle) > 0.001 then
		subParts.AnimCylinder = CFrame.Angles(0, 0, State.cylinderAngle)
	end
	if math.abs(State.barrelSpinAngle) > 0.001 then
		subParts.AnimBarrelSpin = CFrame.Angles(0, 0, State.barrelSpinAngle)
	end

	-- 5. Weapon-class EquipDraw
	local equipPos = Vector3.zero
	local equipRot = CFrame.identity
	local activeState: PartyMath.AnimationStateName = "IdleBreath"
	if State.equipElapsed < State.equipDuration then
		State.equipElapsed = math.min(State.equipDuration, State.equipElapsed + dt)
		local p = PartyMath.EaseOutCubic(State.equipElapsed / State.equipDuration)
		local inv = 1 - p
		activeState = "EquipDraw"
		if slot == "Melee" then
			if inputs.weaponId == "vortex_scythe" then
				equipPos = Vector3.new(0, -0.45 * inv, 0.2 * inv)
				equipRot = CFrame.Angles(0, inv * math.rad(360), inv * math.rad(-25))
			else
				equipPos = Vector3.new(0.35 * inv, -0.55 * inv, 0)
				equipRot = CFrame.Angles(inv * math.rad(-42), inv * math.rad(35), inv * math.rad(28))
			end
		elseif slot == "Secondary" then
			equipPos = Vector3.new(0, -0.42 * inv, 0.12 * inv)
			equipRot = CFrame.Angles(inv * math.rad(-55), 0, inv * math.rad(-18))
		elseif slot == "Utility" then
			equipPos = Vector3.new(0, -0.50 * inv, -0.1 * inv)
			equipRot = CFrame.Angles(inv * math.rad(35), 0, 0)
		else
			equipPos = Vector3.new(0.18 * inv, -0.52 * inv, 0.25 * inv)
			equipRot = CFrame.Angles(inv * math.rad(-26), inv * math.rad(-18), inv * math.rad(16))
		end
	end

	-- 6. MultiStageReload (tilt -> AnimMag drop/insert -> AnimBolt rack; segmented shotgun shells!)
	local reloadPos = Vector3.zero
	local reloadRot = CFrame.identity
	if State.isReloading then
		State.reloadElapsed += dt
		local t = math.clamp(State.reloadElapsed / State.reloadDuration, 0, 1)
		activeState = "MultiStageReload"
		if fireMode == "Shotgun" then
			local shellPulse = math.abs(math.sin(t * math.pi * 4))
			reloadPos = Vector3.new(-0.08, -0.14 - shellPulse * 0.07, 0.08)
			reloadRot = CFrame.Angles(math.rad(18 + shellPulse * 8), math.rad(14), math.rad(-32))
			if t > 0.82 then
				local rack = math.sin(((t - 0.82) / 0.18) * math.pi)
				subParts.AnimPump = CFrame.new(0, 0, rack * 0.42)
			end
		elseif inputs.weaponId == "apex_revolver" then
			local swing = math.sin(t * math.pi)
			reloadPos = Vector3.new(-0.10 * swing, -0.16 * swing, 0.06 * swing)
			reloadRot = CFrame.Angles(math.rad(16 * swing), math.rad(12 * swing), math.rad(-44 * swing))
			subParts.AnimCylinder = CFrame.new(-0.14 * swing, -0.06 * swing, 0) * CFrame.Angles(0, 0, State.cylinderAngle + t * math.rad(360))
		else
			if t < 0.22 then
				local p = PartyMath.EaseInOutSine(t / 0.22)
				reloadPos = Vector3.new(-0.08 * p, -0.14 * p, 0.08 * p)
				reloadRot = CFrame.Angles(math.rad(12 * p), math.rad(16 * p), math.rad(-34 * p))
			elseif t < 0.74 then
				local mT = (t - 0.22) / 0.52
				local drop = math.sin(mT * math.pi)
				reloadPos = Vector3.new(-0.08, -0.14 - drop * 0.04, 0.08)
				reloadRot = CFrame.Angles(math.rad(12), math.rad(16), math.rad(-34))
				subParts.AnimMag = CFrame.new(0, -drop * 0.85, drop * 0.12) * CFrame.Angles(math.rad(drop * 18), 0, 0)
			else
				local bT = (t - 0.74) / 0.26
				local settle = 1 - PartyMath.EaseOutCubic(bT)
				local boltPull = math.sin(bT * math.pi) * 0.34
				reloadPos = Vector3.new(-0.08 * settle, -0.14 * settle, 0.08 * settle)
				reloadRot = CFrame.Angles(math.rad(12 * settle), math.rad(16 * settle), math.rad(-34 * settle))
				subParts.AnimBolt = CFrame.new(0, 0, boltPull)
			end
		end
		if t >= 1 then
			State.isReloading = false
		end
	end

	-- 7. MeleeCombo (Slash alternating / Backstab thrust / Deflect guard / Scythe 360 Spin)
	local meleePos = Vector3.zero
	local meleeRot = CFrame.identity
	if State.meleeElapsed < State.meleeDuration then
		State.meleeElapsed = math.min(State.meleeDuration, State.meleeElapsed + dt)
		local mt = State.meleeElapsed / State.meleeDuration
		local arc = math.sin(mt * math.pi)
		activeState = "MeleeCombo"
		if State.meleeVariant == "Backstab" then
			meleePos = Vector3.new(0, -0.06 * arc, -0.78 * arc)
			meleeRot = CFrame.Angles(math.rad(-14 * arc), 0, math.rad(18 * arc))
		elseif State.meleeVariant == "Deflect" then
			meleePos = Vector3.new(-0.32 * arc, 0.18 * arc, -0.25 * arc)
			meleeRot = CFrame.Angles(math.rad(22 * arc), math.rad(-42 * arc), math.rad(68 * arc))
		elseif State.meleeVariant == "Spin" then
			meleePos = Vector3.new(-0.18 * arc, -0.05 * arc, -0.35 * arc)
			meleeRot = CFrame.Angles(math.rad(-18 * arc), mt * math.rad(360), math.rad(-24 * arc))
		else
			local flip = State.meleeComboFlip
			meleePos = Vector3.new(-0.26 * flip * arc, -0.12 * arc, -0.45 * arc)
			meleeRot = CFrame.Angles(math.rad(-58 * arc), math.rad(38 * flip * arc), math.rad(-30 * flip * arc))
		end
	end

	-- 8. BowCharge (AnimString draw + slight cant)
	local bowPos = Vector3.zero
	local bowRot = CFrame.identity
	if inputs.bowCharge > 0.01 then
		activeState = "BowCharge"
		local bc = math.clamp(inputs.bowCharge, 0, 1)
		bowPos = Vector3.new(-0.10 * bc, 0.04 * bc, 0.22 * bc)
		bowRot = CFrame.Angles(0, 0, math.rad(-16 * bc))
		subParts.AnimString = CFrame.new(0, 0, bc * 0.65)
	end

	-- 9. ThrowWindup
	local throwPos = Vector3.zero
	local throwRot = CFrame.identity
	if State.throwWindup > 0.01 then
		activeState = "ThrowWindup"
		throwPos = Vector3.new(0.16 * State.throwWindup, 0.22 * State.throwWindup, 0.35 * State.throwWindup)
		throwRot = CFrame.Angles(math.rad(34 * State.throwWindup), math.rad(-15 * State.throwWindup), 0)
	end

	-- 10. InspectWeapon (G key showcase of Wraps & 3D Charms)
	local inspectPos = Vector3.zero
	local inspectRot = CFrame.identity
	if State.isInspecting then
		State.inspectElapsed += dt
		local it = math.clamp(State.inspectElapsed / State.inspectDuration, 0, 1)
		activeState = "InspectWeapon"
		local env = math.sin(it * math.pi)
		local yawWave = math.sin(it * math.pi * 2) * 38
		local rollWave = math.sin(it * math.pi * 2) * 24
		inspectPos = Vector3.new(-0.26 * env, 0.12 * env, -0.16 * env)
		inspectRot = CFrame.Angles(math.rad(14 * env), math.rad(yawWave), math.rad(rollWave))
		if it >= 1 then
			State.isInspecting = false
		end
	end

	-- Resolve priority activeState label for telemetry/tests
	if activeState == "IdleBreath" then
		if State.slideAlpha > 0.25 then
			activeState = "SlideCant"
		elseif State.adsAlpha > 0.25 then
			activeState = "AdsBlend"
		elseif State.recoilZ > 0.06 then
			activeState = "FireKick"
		elseif math.abs(State.landDip) > 0.025 then
			activeState = "JumpLandImpact"
		elseif State.sprintAlpha > 0.25 then
			activeState = "RunBob"
		end
	end

	-- 11. Damped 2-Axis 3D Charm Pendulum Sway Physics (AnimCharm around CharmPivot!)
	local moveDrive = math.sin(State.bobPhase) * math.clamp(inputs.moveSpeed / 20, 0, 1.4) * 14
	local driveX = math.clamp(inputs.mouseDeltaY * 0.45, -18, 18) + (if inputs.isSliding then -14 else 0) + State.landVel * 5.5
	local driveZ = math.clamp(-inputs.mouseDeltaX * 0.55, -22, 22) + moveDrive + (if inputs.isSliding then 16 else 0)
	local cAngX, cAngZ, cVelX, cVelZ = BallisticsConfig.StepCharmPendulum(
		State.charmAngleX,
		State.charmAngleZ,
		State.charmVelX,
		State.charmVelZ,
		driveX,
		driveZ,
		dt
	)
	State.charmAngleX = cAngX
	State.charmAngleZ = cAngZ
	State.charmVelX = cVelX
	State.charmVelZ = cVelZ
	subParts.AnimCharm = CFrame.Angles(cAngX, 0, cAngZ)

	-- True RIVALS Crosshair-Zoom ADS:
	-- Regular guns tuck cleanly inward/forward (0.42, -0.52, -1.28) leaving center crosshair 100% unobstructed;
	-- Snipers (adsFov <= 40) hide 1P model cleanly once adsAlpha >= 0.65 so the circular blacked-out scope renders cleanly!
	local isSniper = def ~= nil and def.adsFov <= 40
	local hideForScope = isSniper and inputs.isAds and State.adsAlpha >= 0.65
	local isShield = inputs.weaponId == "aegis_shield"
	local isBladeStance = inputs.weaponId == "hybrid_edge" and State.bladeMode
	local hipOffset = if isShield
		then (if State.shieldRaised then Vector3.new(0.06, -0.34, -1.08) else Vector3.new(0.28, -0.48, -1.28))
		elseif isBladeStance then Vector3.new(0.62, -0.56, -1.26)
		else Vector3.new(0.82, -0.64, -1.45)
	local adsOffset: Vector3
	if hideForScope then
		adsOffset = Vector3.new(0, -10, 0)
	elseif isShield then
		adsOffset = Vector3.new(0.06, -0.34, -1.08)
	else
		adsOffset = Vector3.new(0.42, -0.52, -1.28)
	end
	local basePos = if hideForScope then adsOffset else hipOffset:Lerp(adsOffset, State.adsAlpha)

	-- SlideCant (-26° tactical roll + subtle -5.5° camera roll!) + SprintTilt + BladeMode stance
	local slideRoll = math.rad(-26) * State.slideAlpha + slideShakeVec.X * 0.14
	local sprintYaw = math.rad(14) * State.sprintAlpha * (1 - State.adsAlpha)
	local sprintPitch = math.rad(-9) * State.sprintAlpha * (1 - State.adsAlpha)
	local bladeRot = if isBladeStance then CFrame.Angles(math.rad(12), math.rad(-24), math.rad(28)) else CFrame.identity
	local adsStability = 1 - State.adsAlpha * 0.88

	local totalPos = basePos
		+ Vector3.new(
			State.swayX * adsStability + bobX + breathX + slideShakeVec.X * 0.04,
			State.swayY * adsStability - bobY + breathY + State.landDip * adsStability + slideShakeVec.Y * 0.04,
			effRecoilZ + landVec.Z * 0.05
		)
		+ equipPos
		+ reloadPos
		+ meleePos
		+ bowPos
		+ throwPos
		+ inspectPos

	local totalRot = CFrame.Angles(
		math.rad(effRecoilPitch) + sprintPitch,
		math.rad(effRecoilYaw) + sprintYaw,
		slideRoll + State.swayX * 1.4 * adsStability
	)
		* bladeRot
		* equipRot
		* reloadRot
		* meleeRot
		* bowRot
		* throwRot
		* inspectRot

	return {
		rootOffset = CFrame.new(totalPos) * totalRot,
		cameraRollRad = math.rad(-5.5) * State.slideAlpha,
		subPartDeltas = subParts,
		activeState = activeState,
	}
end

return ViewmodelAnimator
