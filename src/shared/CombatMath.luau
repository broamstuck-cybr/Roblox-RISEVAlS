--!strict

export type CombatWeaponStats = {
	damage: number,
	minDamage: number,
	headshotMultiplier: number,
	fireInterval: number,
	dropoffStart: number,
	dropoffEnd: number,
	pellets: number,
	allowMobileAutoShoot: boolean,
	backstabMultiplier: number?,
	spreadDeg: number?,
	adsSpreadDeg: number?,
}

export type Vec3Like = {
	X: number,
	Y: number,
	Z: number,
}

local DEFAULT_MAX_LAG_REWIND_SEC = 0.25
local DEFAULT_FIRE_RATE_TOLERANCE_SEC = 0.025
local DEFAULT_MAX_ORIGIN_OFFSET_STUDS = 14
local DEFAULT_MAX_LOOK_ANGLE_DOT = 0.65
local DEFAULT_BACKSTAB_DOT_THRESHOLD = 0.55
local DEFAULT_SHIELD_FRONT_DOT_THRESHOLD = -0.45

local CombatMath = {
	DEFAULT_MAX_LAG_REWIND_SEC = DEFAULT_MAX_LAG_REWIND_SEC,
	DEFAULT_FIRE_RATE_TOLERANCE_SEC = DEFAULT_FIRE_RATE_TOLERANCE_SEC,
	DEFAULT_MAX_ORIGIN_OFFSET_STUDS = DEFAULT_MAX_ORIGIN_OFFSET_STUDS,
	DEFAULT_MAX_LOOK_ANGLE_DOT = DEFAULT_MAX_LOOK_ANGLE_DOT,
	DEFAULT_BACKSTAB_DOT_THRESHOLD = DEFAULT_BACKSTAB_DOT_THRESHOLD,
	DEFAULT_SHIELD_FRONT_DOT_THRESHOLD = DEFAULT_SHIELD_FRONT_DOT_THRESHOLD,
}

local function isFinite(n: number): boolean
	return n == n and math.abs(n) < math.huge
end

local function horizontalDot(a: Vec3Like, b: Vec3Like): number
	local magA = math.sqrt(a.X * a.X + a.Z * a.Z)
	local magB = math.sqrt(b.X * b.X + b.Z * b.Z)
	if magA < 0.001 or magB < 0.001 then
		return 0
	end
	return (a.X * b.X + a.Z * b.Z) / (magA * magB)
end

function CombatMath.ComputeFalloffDamage(weapon: CombatWeaponStats, distanceStuds: number, isHeadshot: boolean): number
	if not isFinite(distanceStuds) or distanceStuds < 0 then
		return 0
	end
	local base = weapon.damage
	if weapon.dropoffEnd > weapon.dropoffStart and distanceStuds > weapon.dropoffStart then
		local t = math.clamp(
			(distanceStuds - weapon.dropoffStart) / (weapon.dropoffEnd - weapon.dropoffStart),
			0,
			1
		)
		base = weapon.damage + (weapon.minDamage - weapon.damage) * t
	end

	if isHeadshot then
		base *= weapon.headshotMultiplier
	end
	return math.max(0, math.floor(base + 0.5))
end

function CombatMath.ComputeChargeDamage(minDmg: number, maxDmg: number, chargeRatio: number, isHeadshot: boolean, hsMult: number): number
	if not isFinite(chargeRatio) then
		return math.max(0, math.floor(minDmg + 0.5))
	end
	local t = math.clamp(chargeRatio, 0, 1)
	local raw = minDmg + (maxDmg - minDmg) * t
	if isHeadshot then
		raw *= hsMult
	end
	return math.max(0, math.floor(raw + 0.5))
end

function CombatMath.ComputeRicochetDamage(baseDamage: number, bounceCount: number, decayPerBounce: number?): number
	local bounces = math.clamp(math.floor(bounceCount), 0, 4)
	local decay = math.clamp(decayPerBounce or 0.85, 0.25, 1.0)
	local scaled = baseDamage * (decay ^ bounces)
	return math.max(1, math.floor(scaled + 0.5))
end

function CombatMath.ComputeFlashIntensity(distanceStuds: number, maxRadius: number, facingDot: number): number
	if not isFinite(distanceStuds) or not isFinite(facingDot) or distanceStuds > maxRadius then
		return 0
	end
	local distFactor = math.clamp(1 - (distanceStuds / math.max(1, maxRadius)), 0.15, 1)
	local lookFactor = if facingDot > 0.2 then 1.0 else 0.35
	return math.clamp(distFactor * lookFactor, 0, 1)
end

function CombatMath.ComputeAoEDamage(weapon: CombatWeaponStats, distanceStuds: number): number
	if not isFinite(distanceStuds) or distanceStuds < 0 or distanceStuds > weapon.dropoffEnd then
		return 0
	end
	if distanceStuds <= weapon.dropoffStart then
		return math.max(0, math.floor(weapon.damage + 0.5))
	end
	local span = math.max(weapon.dropoffEnd - weapon.dropoffStart, 0.01)
	local t = math.clamp((distanceStuds - weapon.dropoffStart) / span, 0, 1)
	local raw = weapon.damage + (weapon.minDamage - weapon.damage) * t
	return math.max(0, math.floor(raw + 0.5))
end

function CombatMath.ComputeBackstabDamage(
	weapon: CombatWeaponStats,
	baseDamage: number,
	attackerStrikeDir: Vec3Like,
	victimLookDir: Vec3Like,
	dotThreshold: number?
): (number, boolean)
	local mult = weapon.backstabMultiplier or 1.0
	if mult <= 1.0 then
		return baseDamage, false
	end
	local threshold = dotThreshold or DEFAULT_BACKSTAB_DOT_THRESHOLD
	local dot = horizontalDot(attackerStrikeDir, victimLookDir)
	if dot >= threshold then
		return math.floor(baseDamage * mult + 0.5), true
	end
	return baseDamage, false
end

function CombatMath.ComputeShieldMitigation(
	incomingDamage: number,
	incomingShotDir: Vec3Like,
	victimLookDir: Vec3Like,
	shieldActive: boolean,
	damageReduction: number?,
	frontDotThreshold: number?
): (number, boolean)
	if not shieldActive or incomingDamage <= 0 then
		return incomingDamage, false
	end
	local threshold = frontDotThreshold or DEFAULT_SHIELD_FRONT_DOT_THRESHOLD
	local dot = horizontalDot(incomingShotDir, victimLookDir)
	if dot <= threshold then
		local reduction = math.clamp(damageReduction or 0.85, 0, 1)
		local remaining = math.max(0, math.floor(incomingDamage * (1 - reduction) + 0.5))
		return remaining, true
	end
	return incomingDamage, false
end

function CombatMath.ValidateFireTiming(
	lastFireTime: number,
	nowTime: number,
	weaponOrInterval: CombatWeaponStats | number,
	toleranceSec: number?
): boolean
	if lastFireTime <= 0 then
		return true
	end
	local fireInterval = if type(weaponOrInterval) == "number" then weaponOrInterval else weaponOrInterval.fireInterval
	local tol = toleranceSec or DEFAULT_FIRE_RATE_TOLERANCE_SEC
	local minElapsed = math.max(0.02, fireInterval - tol)
	return (nowTime - lastFireTime) >= minElapsed
end

function CombatMath.ClampLagRewind(clientTimestamp: number, serverNow: number, maxRewindSec: number?): number
	if not isFinite(clientTimestamp) then
		return 0
	end
	local rawDelay = serverNow - clientTimestamp
	if rawDelay < 0 or rawDelay ~= rawDelay then
		return 0
	end
	return math.min(rawDelay, maxRewindSec or DEFAULT_MAX_LAG_REWIND_SEC)
end

function CombatMath.ValidateOriginDistance(originDistFromHead: number, maxOffsetStuds: number?): boolean
	if not isFinite(originDistFromHead) or originDistFromHead < 0 then
		return false
	end
	return originDistFromHead <= (maxOffsetStuds or DEFAULT_MAX_ORIGIN_OFFSET_STUDS)
end

function CombatMath.ValidateLookAlignment(dotProduct: number, minDot: number?): boolean
	if not isFinite(dotProduct) then
		return false
	end
	return dotProduct >= (minDot or DEFAULT_MAX_LOOK_ANGLE_DOT)
end

function CombatMath.IsMobileAutoShootAllowed(weapon: CombatWeaponStats): boolean
	return weapon.allowMobileAutoShoot
end

function CombatMath.CanCoyoteJump(timeSinceGroundedSec: number, coyoteWindowSec: number?): boolean
	if not isFinite(timeSinceGroundedSec) or timeSinceGroundedSec < 0 then
		return false
	end
	return timeSinceGroundedSec <= (coyoteWindowSec or 0.12)
end

function CombatMath.IsJumpBuffered(timeSincePressedSec: number, bufferWindowSec: number?): boolean
	if not isFinite(timeSincePressedSec) or timeSincePressedSec < 0 then
		return false
	end
	return timeSincePressedSec <= (bufferWindowSec or 0.12)
end

-- Source/RIVALS momentum-preserving air-strafe (never kills existing air speed!)
function CombatMath.ComputeAirStrafeVelocity(
	curX: number,
	curZ: number,
	wishX: number,
	wishZ: number,
	maxAirWishSpeed: number,
	airAccel: number,
	dt: number
): (number, number)
	if
		not isFinite(curX)
		or not isFinite(curZ)
		or not isFinite(wishX)
		or not isFinite(wishZ)
		or not isFinite(dt)
		or dt <= 0
	then
		return curX, curZ
	end
	local wishMag = math.sqrt(wishX * wishX + wishZ * wishZ)
	if wishMag < 0.001 then
		return curX, curZ
	end
	local wx = wishX / wishMag
	local wz = wishZ / wishMag
	local currentProj = curX * wx + curZ * wz
	local addSpeed = maxAirWishSpeed - currentProj
	if addSpeed <= 0 then
		return curX, curZ
	end
	local accelSpeed = math.min(addSpeed, airAccel * maxAirWishSpeed * dt)
	return curX + wx * accelSpeed, curZ + wz * accelSpeed
end

-- True slope-projected slide/super-jump direction along ramp surface normal
function CombatMath.ComputeRampSlideVector(moveDir: Vec3Like, floorNormal: Vec3Like): Vec3Like
	local nx, ny, nz = floorNormal.X, floorNormal.Y, floorNormal.Z
	local nMag = math.sqrt(nx * nx + ny * ny + nz * nz)
	if nMag < 0.001 then
		return moveDir
	end
	nx /= nMag
	ny /= nMag
	nz /= nMag

	local dot = moveDir.X * nx + moveDir.Y * ny + moveDir.Z * nz
	local px = moveDir.X - dot * nx
	local py = moveDir.Y - dot * ny
	local pz = moveDir.Z - dot * nz
	local pMag = math.sqrt(px * px + py * py + pz * pz)
	if pMag < 0.001 then
		return moveDir
	end
	return { X = px / pMag, Y = py / pMag, Z = pz / pMag }
end

function CombatMath.ComputeCrosshairBloom(
	baseGap: number,
	moveSpeedRatio: number,
	shotBloom: number,
	isAds: boolean
): number
	local safeBase = if isFinite(baseGap) then math.clamp(baseGap, 1, 20) else 5
	local safeMove = if isFinite(moveSpeedRatio) then math.clamp(moveSpeedRatio, 0, 1.5) else 0
	local safeShot = if isFinite(shotBloom) then math.clamp(shotBloom, 0, 16) else 0
	if isAds then
		return math.max(1, math.floor(safeBase * 0.45 + safeShot * 0.35 + 0.5))
	end
	return math.clamp(math.floor(safeBase + safeMove * 6.0 + safeShot + 0.5), 1, 28)
end

function CombatMath.ComputeAdsSensitivity(
	baseSens: number,
	scopedSens: number,
	isAds: boolean,
	isScoped: boolean
): number
	local safeBase = if isFinite(baseSens) then math.clamp(baseSens, 0.1, 2.0) else 0.65
	local safeScoped = if isFinite(scopedSens) then math.clamp(scopedSens, 0.2, 2.0) else 0.5
	if isScoped then
		return math.clamp(safeBase * safeScoped * 0.65, 0.05, 2.0)
	elseif isAds then
		return math.clamp(safeBase * safeScoped, 0.08, 2.0)
	end
	return safeBase
end

function CombatMath.ComputeSpreadDeg(
	weapon: { spreadDeg: number, adsSpreadDeg: number },
	adsAlpha: number | boolean,
	isCrouching: boolean,
	isAirborne: boolean
): number
	local alpha = if type(adsAlpha) == "boolean"
		then (if adsAlpha then 1 else 0)
		elseif isFinite(adsAlpha) then math.clamp(adsAlpha, 0, 1)
		else 0
	-- Smooth continuous quickscope tightening: hip spread at alpha=0, reaches exact adsSpreadDeg by alpha>=0.72
	local effectiveAds = math.clamp(alpha / 0.72, 0, 1)
	local hip = if isFinite(weapon.spreadDeg) and weapon.spreadDeg >= 0 then weapon.spreadDeg else 0
	local ads = if isFinite(weapon.adsSpreadDeg) and weapon.adsSpreadDeg >= 0 then weapon.adsSpreadDeg else 0
	local base = hip + (ads - hip) * effectiveAds
	if isCrouching then
		base *= 0.55
	end
	if isAirborne then
		base *= (1 + 0.65 * (1 - effectiveAds))
	end
	return math.max(0, base)
end

function CombatMath.IsProjectileInDeflectCone(
	projPos: Vec3Like,
	defenderPos: Vec3Like,
	defenderLook: Vec3Like,
	maxRange: number,
	minDot: number
): boolean
	if not isFinite(maxRange) or maxRange <= 0 or not isFinite(minDot) then
		return false
	end
	local dx = projPos.X - defenderPos.X
	local dy = projPos.Y - defenderPos.Y
	local dz = projPos.Z - defenderPos.Z
	local distSq = dx * dx + dy * dy + dz * dz
	if distSq > maxRange * maxRange then
		return false
	end
	local dist = math.sqrt(distSq)
	if dist < 1e-3 then
		return true
	end
	local lMag = math.sqrt(defenderLook.X * defenderLook.X + defenderLook.Y * defenderLook.Y + defenderLook.Z * defenderLook.Z)
	if lMag < 1e-4 then
		return false
	end
	local dot = (dx * defenderLook.X + dy * defenderLook.Y + dz * defenderLook.Z) / (dist * lMag)
	return dot >= minDot
end

function CombatMath.StepProjectilePhysics(
	pos: Vec3Like,
	vel: Vec3Like,
	accel: number,
	gravity: number,
	dt: number
): (Vec3Like, Vec3Like)
	if not isFinite(dt) or dt <= 0 then
		return pos, vel
	end
	local vx, vy, vz = vel.X, vel.Y, vel.Z
	if isFinite(accel) and accel ~= 0 then
		local spd = math.sqrt(vx * vx + vy * vy + vz * vz)
		if spd > 1e-4 then
			local inv = accel * dt / spd
			vx += vx * inv
			vy += vy * inv
			vz += vz * inv
		end
	end
	if isFinite(gravity) and gravity ~= 0 then
		vy -= gravity * dt
	end
	local nextPos: Vec3Like = {
		X = pos.X + vx * dt,
		Y = pos.Y + vy * dt,
		Z = pos.Z + vz * dt,
	}
	local nextVel: Vec3Like = { X = vx, Y = vy, Z = vz }
	return nextPos, nextVel
end

function CombatMath.ComputeFastFallY(currentVelY: number, dt: number): number
	if not isFinite(currentVelY) or not isFinite(dt) or dt <= 0 then
		return if isFinite(currentVelY) then currentVelY else 0
	end
	return math.max(-72, currentVelY - 88 * dt)
end

function CombatMath.ComputeWallSkidVelocity(curVel: Vec3Like, wallNormal: Vec3Like): Vec3Like
	local nx, nz = wallNormal.X, wallNormal.Z
	local nMag = math.sqrt(nx * nx + nz * nz)
	local vx, vz = curVel.X, curVel.Z
	if nMag > 1e-4 then
		nx /= nMag
		nz /= nMag
		local inward = vx * nx + vz * nz
		if inward < 0 then
			vx -= inward * nx
			vz -= inward * nz
		end
	end
	local clampedY = if isFinite(curVel.Y) then math.max(-10, curVel.Y) else -10
	return { X = vx, Y = clampedY, Z = vz }
end

function CombatMath.GetUtcDayIndex(unixTimeSec: number): number
	return math.max(0, unixTimeSec) // 86400
end

return table.freeze(CombatMath)
