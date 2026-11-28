--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local CombatMath = require(Shared:WaitForChild("CombatMath"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local KeybindController = require(script.Parent.KeybindController)
local MovementController = require(script.Parent.MovementController)
local ReplayController = require(script.Parent.ReplayController)
local ReplicationController = require(script.Parent.ReplicationController)
local SpectateController = require(script.Parent.SpectateController)
local VFXController = require(script.Parent.VFXController)
local ViewmodelController = require(script.Parent.ViewmodelController)

export type ProfileLike = {
	loadout: WeaponConfig.Loadout,
	equippedSkin: string,
	equippedWrap: string,
	equippedCharm: string,
	settings: GameConfig.PlayerSettings,
}

local WeaponController = {}

local LocalPlayer = Players.LocalPlayer
local Profile: ProfileLike? = nil
local ActiveSlot: WeaponConfig.WeaponSlot = "Primary"
local PreviousSlot: WeaponConfig.WeaponSlot = "Secondary"
local LastEquippedVisualId = ""
local ForcedWeaponId: string? = nil
local OverrideLoadout: WeaponConfig.Loadout? = nil
local TrialLoadout: WeaponConfig.Loadout? = nil
local IsRankedMatch = false
local CooldownMult = 1.0
local PrivateInfiniteAmmo = false
local PrivateInstantCooldowns = false
local LocalAmmo: { [string]: { mag: number, reserve: number } } = {}
local FiringHeld = false
local IsAds = false
local LastFireAt = 0
local LastQuickMeleeAt = 0
local EquipReadyAt = 0
local ReloadingUntil = 0
local ReloadToken = 0
local ShotBloom = 0
local ConsecutiveShots = 0
local LastShotRecoilAt = 0
local BurstBusy = false
local CookStartedAt: number? = nil
local BowChargeStart: number? = nil
local SpinupStart: number? = nil
local RmbSpinupHeld = false
local ShieldRaised = false
local HybridBladeMode = false
local HybridRechargeAccum = 0
local MedkitHoldStart: number? = nil
local SatchelActive = false
local EnergyHeat = 0
local OverheatedUntil = 0
local CurrentMatchPhase = "Lobby"
local InTrainingZone = false
local InTowerRun = false
local InTournament = false
local OpenModals: { [string]: boolean } = {}
local AbilityReadyAt: { [string]: number } = {}
local AimQueryParams = RaycastParams.new()
AimQueryParams.FilterType = Enum.RaycastFilterType.Exclude
local OnStateChanged: (() -> ())? = nil
local OnRankedLockNotice: (() -> ())? = nil
local IsMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local Started = false

local THROW_ARC_WEAPONS: { [string]: boolean } = {
	pulse_orb = true,
	solar_pool = true,
	prism_flash = true,
	prism_smoke = true,
	pulse_satchel = true,
}

local function isLocalAlive(): boolean
	if ReplayController.IsReplaying() or SpectateController.IsSpectating() then
		return false
	end
	local char = LocalPlayer.Character
	local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	return hum ~= nil and hum.Health > 0
end

local function isCombatContextAllowed(): boolean
	return CurrentMatchPhase == "Combat"
		or CurrentMatchPhase == "Countdown"
		or InTrainingZone
		or InTowerRun
		or InTournament
end

local function hasActiveAbility(def: WeaponConfig.WeaponDef): boolean
	if def.ability == "None" or def.ability == "Scope" then
		return false
	end
	if
		def.ability == "BladeSwitch"
		or def.ability == "FrontShield"
		or def.ability == "Airblast"
		or def.ability == "FanShot"
		or def.ability == "RemoteSatchel"
	then
		return true
	end
	return def.slot == "Melee" or def.slot == "Utility"
end

function WeaponController.IsModalOpen(): boolean
	return next(OpenModals) ~= nil
end

function WeaponController.SetModalActive(modalId: string, active: boolean)
	if active then
		OpenModals[modalId] = true
		FiringHeld = false
		CookStartedAt = nil
		BowChargeStart = nil
		SpinupStart = nil
		RmbSpinupHeld = false
		MedkitHoldStart = nil
		if IsAds then
			IsAds = false
			MovementController.SetAds(false)
			ViewmodelController.SetAds(false)
			local baseSens = if Profile ~= nil then Profile.settings.sensitivity else GameConfig.defaultSettings.sensitivity
			UserInputService.MouseDeltaSensitivity = baseSens
		end
		VFXController.UpdateThrowArc(false)
		MovementController.SetActionSpeedScale(1.0)
	else
		OpenModals[modalId] = nil
	end
end

local function lowerAegisShield()
	if not ShieldRaised then
		return
	end
	ShieldRaised = false
	ViewmodelController.SetShieldRaised(false)
	MovementController.SetActionSpeedScale(1.0)
	local cam = Workspace.CurrentCamera
	Remotes.Get("MeleeAction"):FireServer({
		mode = "ShieldLower",
		direction = if cam ~= nil then cam.CFrame.LookVector else Vector3.new(0, 0, -1),
	})
end

local function notifyChanged()
	if OnStateChanged ~= nil then
		OnStateChanged()
	end
end

function WeaponController.SetStateListener(fn: () -> ())
	OnStateChanged = fn
end

function WeaponController.SetRankedLockNoticeListener(fn: () -> ())
	OnRankedLockNotice = fn
end

function WeaponController.GetActiveSlot(): WeaponConfig.WeaponSlot
	return ActiveSlot
end

function WeaponController.IsInfiniteAmmoMode(): boolean
	return PrivateInfiniteAmmo
end

local function getEffectiveCooldownMult(): number
	if PrivateInstantCooldowns then
		return 0.05
	end
	return CooldownMult
end

function WeaponController.GetEffectiveLoadout(): WeaponConfig.Loadout
	if OverrideLoadout ~= nil then
		return OverrideLoadout
	end
	if TrialLoadout ~= nil then
		return TrialLoadout
	end
	if Profile ~= nil then
		return Profile.loadout
	end
	return WeaponConfig.DefaultLoadout
end

function WeaponController.GetEquippedDef(): WeaponConfig.WeaponDef?
	if ForcedWeaponId ~= nil then
		return WeaponConfig.Get(ForcedWeaponId)
	end
	local loadout = WeaponController.GetEffectiveLoadout()
	local wid = if ActiveSlot == "Primary"
		then loadout.Primary
		elseif ActiveSlot == "Secondary" then loadout.Secondary
		elseif ActiveSlot == "Melee" then loadout.Melee
		else loadout.Utility
	return WeaponConfig.Get(wid)
end

function WeaponController.GetAmmoInfo(): (number, number, boolean)
	local def = WeaponController.GetEquippedDef()
	if def == nil then
		return 0, 0, false
	end
	local box = LocalAmmo[def.id]
	local mag = if box ~= nil then box.mag else def.magSize
	local res = if box ~= nil then box.reserve else def.reserveAmmo
	return mag, res, os.clock() < ReloadingUntil
end

function WeaponController.GetAbilityCooldownLeft(): number
	local def = WeaponController.GetEquippedDef()
	if def == nil or def.ability == "None" then
		return 0
	end
	return math.max(0, (AbilityReadyAt[def.id] or 0) - os.clock())
end

function WeaponController.GetEnergyHeat(): (number, boolean)
	return EnergyHeat, os.clock() < OverheatedUntil
end

function WeaponController.IsHybridBladeMode(): boolean
	return HybridBladeMode
end

function WeaponController.GetQuickCooldowns(): (number, number)
	local now = os.clock()
	local loadout = WeaponController.GetEffectiveLoadout()
	local meleeCd = math.max(0, (AbilityReadyAt[loadout.Melee] or 0) - now)
	local utilCd = math.max(0, (AbilityReadyAt[loadout.Utility] or 0) - now)
	return meleeCd, utilCd
end

function WeaponController.IsScopedSniper(): boolean
	local def = WeaponController.GetEquippedDef()
	return IsAds and def ~= nil and def.adsFov <= 40 and ViewmodelController.GetAdsAlpha() >= 0.65
end

function WeaponController.GetAdsProgress(): number
	return ViewmodelController.GetAdsAlpha()
end

function WeaponController.GetCrosshairBloom(baseGap: number): number
	local moveRatio = MovementController.GetHorizontalSpeed() / math.max(1, GameConfig.baseWalkSpeed)
	return CombatMath.ComputeCrosshairBloom(baseGap, moveRatio, ShotBloom, IsAds)
end

local function applyAimSensitivity()
	local baseSens = if Profile ~= nil then Profile.settings.sensitivity else GameConfig.defaultSettings.sensitivity
	local scopedSens = if Profile ~= nil then Profile.settings.scopedSensitivity else GameConfig.defaultSettings.scopedSensitivity
	local def = WeaponController.GetEquippedDef()
	local isSniperAds = IsAds and def ~= nil and def.adsFov <= 40
	UserInputService.MouseDeltaSensitivity = CombatMath.ComputeAdsSensitivity(
		baseSens,
		scopedSens,
		IsAds,
		isSniperAds
	)
end

local function refreshEquippedVisuals()
	local def = WeaponController.GetEquippedDef()
	if def == nil then
		return
	end
	LastEquippedVisualId = def.id
	local skin = if Profile ~= nil then Profile.equippedSkin else "default_sport"
	local wrap = if Profile ~= nil then Profile.equippedWrap else "none"
	local charm = if Profile ~= nil then Profile.equippedCharm else "none"
	ViewmodelController.Equip(def.id, skin, wrap, charm)
	MovementController.SetWeaponSpeedBonus(def.moveSpeedBonus)
	MovementController.SetDoubleJumps(def.doubleJumps)
end

function WeaponController.SetMatchOverride(
	forcedWeaponId: string?,
	cooldownMultiplier: number?,
	overrideLoadout: WeaponConfig.Loadout?,
	isRanked: boolean?
)
	local changed = (ForcedWeaponId ~= forcedWeaponId) or (OverrideLoadout ~= overrideLoadout)
	ForcedWeaponId = forcedWeaponId
	OverrideLoadout = overrideLoadout
	IsRankedMatch = isRanked == true
	ViewmodelController.SetRankedMode(IsRankedMatch)
	CooldownMult = cooldownMultiplier or 1.0
	if changed then
		lowerAegisShield()
		IsAds = false
		ReloadingUntil = 0
		ReloadToken += 1
		BurstBusy = false
		BowChargeStart = nil
		CookStartedAt = nil
		SpinupStart = nil
		RmbSpinupHeld = false
		MedkitHoldStart = nil
		HybridBladeMode = false
		SatchelActive = false
		EnergyHeat = 0
		OverheatedUntil = 0
		ViewmodelController.CancelReload()
		ViewmodelController.SetBladeMode(false)
		ViewmodelController.SetBowCharge(0)
		ViewmodelController.SetSpinup(false)
		ViewmodelController.SetThrowWindup(0)
		VFXController.UpdateThrowArc(false)
		MovementController.SetActionSpeedScale(1.0)
		MovementController.SetAds(false)
		ViewmodelController.SetAds(false)
		if forcedWeaponId ~= nil then
			local def = WeaponConfig.Get(forcedWeaponId)
			if def ~= nil then
				ActiveSlot = def.slot
				LocalAmmo[def.id] = { mag = def.magSize, reserve = def.reserveAmmo }
			end
		end
		refreshEquippedVisuals()
		notifyChanged()
	end
end

function WeaponController.ResetAmmo()
	LocalAmmo = {}
	for _, w in WeaponConfig.ListAll() do
		LocalAmmo[w.id] = { mag = w.magSize, reserve = w.reserveAmmo }
	end
	ReloadingUntil = 0
	ReloadToken += 1
	BurstBusy = false
	BowChargeStart = nil
	CookStartedAt = nil
	SpinupStart = nil
	RmbSpinupHeld = false
	MedkitHoldStart = nil
	SatchelActive = false
	EnergyHeat = 0
	OverheatedUntil = 0
	lowerAegisShield()
	ViewmodelController.CancelReload()
	VFXController.UpdateThrowArc(false)
	MovementController.SetActionSpeedScale(1.0)
	notifyChanged()
end

function WeaponController.SyncProfile(newProfile: ProfileLike)
	local hadProfile = Profile ~= nil
	local prevSkin = if Profile ~= nil then Profile.equippedSkin else ""
	local prevWrap = if Profile ~= nil then Profile.equippedWrap else ""
	local prevCharm = if Profile ~= nil then Profile.equippedCharm else ""
	Profile = newProfile

	if next(LocalAmmo) == nil then
		WeaponController.ResetAmmo()
	end

	MovementController.SetBaseFov(newProfile.settings.fov)
	MovementController.ApplyLowGfx(newProfile.settings.lowGfx)
	MovementController.SetAutoSprint(newProfile.settings.autoSprint)
	MovementController.SetEasySlide(newProfile.settings.easySlide ~= false)
	MovementController.SetCameraShakeEnabled(newProfile.settings.cameraShake)
	VFXController.SetDarkFlash(newProfile.settings.darkFlash == true)
	ReplicationController.SetColorblindMode(newProfile.settings.colorblindMode or "Default")
	ViewmodelController.SetCameraRecoilEnabled(newProfile.settings.cameraShake)
	ViewmodelController.SetInvertY(newProfile.settings.invertY == true)
	ViewmodelController.SetDamageNumberStyle(newProfile.settings.damageNumberStyle or "Pop")
	ViewmodelController.SetKillSound(newProfile.settings.killSound or "classic_ding")
	ViewmodelController.SetColorblindMode(newProfile.settings.colorblindMode or "Default")
	KeybindController.SyncFromSettings(newProfile.settings.keybinds)
	applyAimSensitivity()

	local curDef = WeaponController.GetEquippedDef()
	local curWid = if curDef ~= nil then curDef.id else ""
	-- WHY: First boot or weapon swap must call Equip via refreshEquippedVisuals; ApplyCosmetics alone skips when CurrentModel is nil
	if not hadProfile or curWid ~= LastEquippedVisualId then
		refreshEquippedVisuals()
	elseif
		prevSkin ~= newProfile.equippedSkin
		or prevWrap ~= newProfile.equippedWrap
		or prevCharm ~= newProfile.equippedCharm
	then
		ViewmodelController.ApplyCosmetics(newProfile.equippedSkin, newProfile.equippedWrap, newProfile.equippedCharm)
	end
	notifyChanged()
end

function WeaponController.EquipSlot(slot: WeaponConfig.WeaponSlot)
	if ForcedWeaponId ~= nil or slot == ActiveSlot then
		return
	end
	lowerAegisShield()
	PreviousSlot = ActiveSlot
	ActiveSlot = slot
	IsAds = false
	ReloadingUntil = 0
	ReloadToken += 1
	BurstBusy = false
	CookStartedAt = nil
	BowChargeStart = nil
	SpinupStart = nil
	RmbSpinupHeld = false
	MedkitHoldStart = nil
	HybridBladeMode = false
	ViewmodelController.CancelReload()
	ViewmodelController.SetBladeMode(false)
	ViewmodelController.SetBowCharge(0)
	ViewmodelController.SetSpinup(false)
	ViewmodelController.SetThrowWindup(0)
	VFXController.UpdateThrowArc(false)
	MovementController.SetActionSpeedScale(1.0)
	MovementController.SetAds(false)
	ViewmodelController.SetAds(false)
	applyAimSensitivity()
	-- Quick-Swap Cancel: fast 0.20s Volt-19 draw & instant Grapple -> Backstab combo readiness!
	local nextDef = WeaponController.GetEquippedDef()
	local swapDelay = if nextDef ~= nil
		then (if nextDef.id == "volt_19" or nextDef.ability == "Backstab" then 0.20 else math.min(0.45, nextDef.equipCooldown * 0.45))
		else 0.20
	EquipReadyAt = os.clock() + swapDelay
	Remotes.Get("EquipSlot"):FireServer(slot)
	refreshEquippedVisuals()
	notifyChanged()
end

function WeaponController.QuickSwap()
	if ForcedWeaponId ~= nil or not isLocalAlive() then
		return
	end
	local target: WeaponConfig.WeaponSlot = if PreviousSlot ~= ActiveSlot
		then PreviousSlot
		elseif ActiveSlot == "Primary" then "Secondary"
		else "Primary"
	WeaponController.EquipSlot(target)
end

function WeaponController.Reload()
	local def = WeaponController.GetEquippedDef()
	if def == nil or def.magSize <= 0 then
		return
	end
	local box = LocalAmmo[def.id]
	if box == nil or box.mag >= def.magSize or box.reserve <= 0 then
		return
	end
	local now = os.clock()
	if now < ReloadingUntil then
		return
	end
	local dur = if box.mag == 0 then def.emptyReloadTime else def.reloadTime
	ReloadingUntil = now + dur
	ReloadToken += 1
	local myToken = ReloadToken
	Remotes.Get("ReloadWeapon"):FireServer()
	ViewmodelController.PlayReloadAnim(dur)
	local wid = def.id
	local magSize = def.magSize
	task.delay(dur, function()
		if ReloadToken ~= myToken then
			return
		end
		local b = LocalAmmo[wid]
		if b ~= nil then
			local need = magSize - b.mag
			local take = math.min(need, b.reserve)
			b.mag += take
			b.reserve -= take
		end
		notifyChanged()
	end)
	notifyChanged()
end

local function emitSingleShot(def: WeaponConfig.WeaponDef, isFanShot: boolean, chargeRatio: number?)
	local cam = Workspace.CurrentCamera
	if cam == nil or not isLocalAlive() then
		return
	end
	local nowShot = os.clock()

	-- Energy Heat Overheat Gate on ion_beam / prism_rifle (0-100%, 1.4s overheat lockout)
	local isHeatWeapon = def.id == "ion_beam" or def.id == "prism_rifle"
	if isHeatWeapon then
		if nowShot < OverheatedUntil then
			return
		end
		local heatStep = if def.id == "ion_beam" then 5.5 else 18.0
		EnergyHeat = math.min(100, EnergyHeat + heatStep)
		if EnergyHeat >= 100 then
			OverheatedUntil = nowShot + 1.4
			AudioFX.PlayWithPitch("LowAmmoClick", 0.72, nil, 0.9)
		end
	end

	-- Hybrid-Edge Blade Mode (RMB/Q toggle) or empty-mag blade slash (recharges +2 rounds per slash!)
	local box = LocalAmmo[def.id]
	if def.fireMode == "Gunblade" and (HybridBladeMode or (not PrivateInfiniteAmmo and (box == nil or box.mag <= 0))) then
		ViewmodelController.PlayMeleeSwing()
		ViewmodelController.PlayWeaponSound("MeleeSlash")
		if box ~= nil then
			box.mag = math.min(def.magSize, box.mag + 2)
		end
		Remotes.Get("FireWeapon"):FireServer({
			origin = cam.CFrame.Position,
			direction = cam.CFrame.LookVector,
			isAds = false,
			adsAlpha = 0,
			bladeSlash = true,
			timestamp = Workspace:GetServerTimeNow(),
		})
		notifyChanged()
		return
	end

	local isInfinite = def.magSize <= 0 or PrivateInfiniteAmmo
	if not isInfinite then
		if box == nil or box.mag <= 0 then
			WeaponController.Reload()
			return
		end
		box.mag -= 1
	end

	local origin = cam.CFrame.Position
	local dir = cam.CFrame.LookVector
	-- Smooth continuous quickscope tightening driven by live ViewmodelController.GetAdsAlpha()
	local adsAlpha = if IsAds then math.clamp(ViewmodelController.GetAdsAlpha(), 0, 1) else 0
	local isCrouching = MovementController.IsCrouchingNow()
	local isAirborne = MovementController.IsAirborneNow()
	Remotes.Get("FireWeapon"):FireServer({
		origin = origin,
		direction = dir,
		isAds = IsAds,
		adsAlpha = adsAlpha,
		isCrouching = isCrouching,
		isAirborne = isAirborne,
		fanShot = isFanShot,
		chargeRatio = chargeRatio or 1.0,
		timestamp = Workspace:GetServerTimeNow(),
	})

	if (nowShot - LastShotRecoilAt) > 0.38 then
		ConsecutiveShots = 0
	end
	ConsecutiveShots += 1
	LastShotRecoilAt = nowShot

	local pitchDeg, yawDeg, recRate = BallisticsConfig.SampleRecoilKick(def.id, def.fireMode, ConsecutiveShots, IsAds)
	ViewmodelController.KickRecoil(def.recoilKick, pitchDeg, yawDeg, recRate)
	ShotBloom = math.min(14, ShotBloom + def.recoilKick * 2.2)
	ViewmodelController.PlayWeaponSound(def.soundCategory)
	MovementController.AddCameraShake(math.min(0.55, def.recoilKick * 0.14))

	-- Low-Ammo Magazine Click Warning (<= 25% mag remaining)
	if not isInfinite and box ~= nil then
		local isLow, urgency = BallisticsConfig.IsLowAmmoShot(box.mag, def.magSize)
		if isLow then
			AudioFX.PlayWithPitch("LowAmmoClick", 1.35 + urgency * 0.55, nil, 0.8)
		end
	end

	-- 3D Energy Shell Casing Ejection on cartridge/energy firearms
	local ejectsShell = def.fireMode == "Auto"
		or def.fireMode == "Burst"
		or def.fireMode == "Semi"
		or def.fireMode == "Shotgun"
		or def.fireMode == "SpinupAuto"
		or def.fireMode == "Gunblade"
	if ejectsShell then
		ViewmodelController.EjectShellCasing(def.accentColor)
	end

	-- Visible Synchronized Client Ballistic Projectiles OR Hitscan Tracer + Impact Decals
	local muzzlePos = ViewmodelController.GetMuzzleWorldPosition() or origin
	local spawnedProj = VFXController.SpawnBallisticProjectile(def.id, muzzlePos, dir, def.accentColor, chargeRatio)
	if spawnedProj then
		ViewmodelController.PulseMuzzleLight(def.accentColor)
	else
		AimQueryParams.FilterDescendantsInstances = if LocalPlayer.Character ~= nil then { LocalPlayer.Character } else {}
		local visualRays = if def.fireMode == "Shotgun" then 4 else 1
		local spreadRad = math.rad(CombatMath.ComputeSpreadDeg(def, adsAlpha, isCrouching, isAirborne))
		for i = 1, visualRays do
			local rayDir = dir
			if i > 1 and spreadRad > 0 then
				local rx = (math.random() - 0.5) * 1.4 * spreadRad
				local ry = (math.random() - 0.5) * 1.4 * spreadRad
				local upAxis = if math.abs(dir.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
				rayDir = (CFrame.lookAt(Vector3.zero, dir, upAxis) * CFrame.Angles(rx, ry, 0)).LookVector
			end
			local hit = Workspace:Raycast(origin, rayDir * def.rangeStuds, AimQueryParams)
			local endPos = if hit ~= nil then hit.Position else (origin + rayDir * math.min(def.rangeStuds, 220))
			local thick = if def.fireMode == "Beam" or def.fireMode == "Stream" then 0.12 else 0.08
			ViewmodelController.SpawnTracer(endPos, def.accentColor, thick)
			if hit ~= nil then
				local hitModel = hit.Instance:FindFirstAncestorOfClass("Model")
				if hitModel == nil or hitModel:FindFirstChildOfClass("Humanoid") == nil then
					VFXController.SpawnImpactDecal(hit.Position, hit.Normal, def.id == "chroma_marker", def.accentColor)
				end
			end
		end
	end

	local autoReloadEnabled = if Profile ~= nil then (Profile.settings.autoReload ~= false) else true
	if autoReloadEnabled and not isInfinite and box ~= nil and box.mag == 0 and def.fireMode ~= "Gunblade" then
		WeaponController.Reload()
	end
	notifyChanged()
end

function WeaponController.UseAbility()
	local def = WeaponController.GetEquippedDef()
	local cam = Workspace.CurrentCamera
	if def == nil or def.ability == "None" or cam == nil or not isLocalAlive() then
		return
	end
	local now = os.clock()

	-- Hybrid-Edge BladeSwitch toggle (Gun <-> Blade stance)
	if def.ability == "BladeSwitch" then
		HybridBladeMode = not HybridBladeMode
		ViewmodelController.SetBladeMode(HybridBladeMode)
		AudioFX.Play("Equip", nil, 0.8)
		notifyChanged()
		return
	end

	-- Aegis-Shield hold-to-raise (release calls lowerAegisShield)
	if def.ability == "FrontShield" then
		if not ShieldRaised then
			ShieldRaised = true
			ViewmodelController.SetShieldRaised(true)
			MovementController.SetActionSpeedScale(0.78)
			Remotes.Get("MeleeAction"):FireServer({ mode = "Ability", direction = cam.CFrame.LookVector })
			AudioFX.Play("Equip", nil, 0.7)
		end
		notifyChanged()
		return
	end

	if now < (AbilityReadyAt[def.id] or 0) then
		return
	end

	if def.ability == "Airblast" then
		AbilityReadyAt[def.id] = now + def.abilityCooldown * getEffectiveCooldownMult()
		Remotes.Get("FireWeapon"):FireServer({
			origin = cam.CFrame.Position,
			direction = cam.CFrame.LookVector,
			altAction = true,
			timestamp = Workspace:GetServerTimeNow(),
		})
		ViewmodelController.PlayWeaponSound("Airblast")
		notifyChanged()
		return
	end

	if def.ability == "FanShot" then
		local box = LocalAmmo[def.id]
		if box == nil or box.mag <= 0 then
			WeaponController.Reload()
			return
		end
		AbilityReadyAt[def.id] = now + def.abilityDuration
		task.spawn(function()
			local shots = box.mag
			for _ = 1, shots do
				if WeaponController.GetEquippedDef() ~= def or os.clock() < ReloadingUntil then
					break
				end
				emitSingleShot(def, true, 1.0)
				task.wait(def.abilityCooldown)
			end
		end)
		notifyChanged()
		return
	end

	if def.ability == "RemoteSatchel" then
		if not SatchelActive then
			return
		end
		SatchelActive = false
		Remotes.Get("ThrowUtility"):FireServer({ direction = cam.CFrame.LookVector, detonate = true })
		ViewmodelController.PlayWeaponSound("Explosion")
		notifyChanged()
		return
	end

	if def.slot == "Melee" then
		-- Lance-Spear ThrowSpear consumes 1 of its 3 spear charges!
		if def.ability == "ThrowSpear" and def.magSize > 0 and not PrivateInfiniteAmmo then
			local box = LocalAmmo[def.id]
			if box == nil or box.mag <= 0 then
				return
			end
			box.mag -= 1
		end
		AbilityReadyAt[def.id] = now + math.max(0.5, def.abilityCooldown) * getEffectiveCooldownMult()
		Remotes.Get("MeleeAction"):FireServer({ mode = "Ability", direction = cam.CFrame.LookVector })
		if def.ability == "Dash" then
			MovementController.TriggerScytheDash()
			ViewmodelController.PlayMeleeSwing("Spin")
		elseif def.ability == "Deflect" then
			ViewmodelController.PlayWeaponSound("MeleeDeflect")
			ViewmodelController.PlayMeleeSwing("Deflect")
		elseif def.ability == "Backstab" then
			ViewmodelController.PlayWeaponSound(def.soundCategory)
			ViewmodelController.PlayMeleeSwing("Backstab")
		elseif def.ability == "GroundSlam" then
			ViewmodelController.PlayWeaponSound("MaulSlam")
			ViewmodelController.PlayMeleeSwing("Slash")
		elseif def.ability == "BuildWall" then
			ViewmodelController.PlayWeaponSound("TrowelWall")
			ViewmodelController.PlayMeleeSwing("Slash")
		elseif def.ability == "ThrowSpear" then
			local muzzlePos = ViewmodelController.GetMuzzleWorldPosition() or cam.CFrame.Position
			VFXController.SpawnBallisticProjectile(def.id, muzzlePos, cam.CFrame.LookVector, def.accentColor, 1.0)
			ViewmodelController.PlayWeaponSound(def.soundCategory)
			ViewmodelController.PlayMeleeSwing("Backstab")
		else
			ViewmodelController.PlayWeaponSound(def.soundCategory)
			ViewmodelController.PlayMeleeSwing("Slash")
		end
		notifyChanged()
		return
	end

	if def.slot == "Utility" then
		local usesCooldownOnly = def.ability == "WarpRecall"
			or def.ability == "HoloFreeze"
			or def.ability == "GrappleHook"
		if not usesCooldownOnly and def.magSize > 0 and not PrivateInfiniteAmmo then
			local box = LocalAmmo[def.id]
			if box == nil or box.mag <= 0 then
				return
			end
			box.mag -= 1
		end
		AbilityReadyAt[def.id] = now + math.max(0.5, def.abilityCooldown) * getEffectiveCooldownMult()
		if def.ability == "HoloFreeze" then
			local muzzlePos = ViewmodelController.GetMuzzleWorldPosition() or cam.CFrame.Position
			VFXController.SpawnBallisticProjectile(def.id, muzzlePos, cam.CFrame.LookVector, def.accentColor, 1.0)
		end
		Remotes.Get("ThrowUtility"):FireServer({
			direction = cam.CFrame.LookVector,
			selfUse = def.ability == "ElixirSurge",
		})
		ViewmodelController.PlayWeaponSound(def.soundCategory)
		notifyChanged()
	end
end

function WeaponController.FireOnce(cookSec: number?, chargeRatio: number?, holdHeal: boolean?)
	local def = WeaponController.GetEquippedDef()
	local cam = Workspace.CurrentCamera
	if def == nil or cam == nil or not isLocalAlive() then
		return
	end
	local now = os.clock()
	if now < ReloadingUntil or now < EquipReadyAt or BurstBusy or (now - LastFireAt) < def.fireInterval then
		return
	end

	if def.fireMode == "Melee" then
		LastFireAt = now
		ViewmodelController.PlayMeleeSwing()
		ViewmodelController.PlayWeaponSound(def.soundCategory)
		Remotes.Get("MeleeAction"):FireServer({ mode = "Slash", direction = cam.CFrame.LookVector })
		return
	end

	if def.fireMode == "Throwable" then
		if def.ability == "GrappleHook" or def.ability == "HoloFreeze" or def.ability == "WarpRecall" then
			WeaponController.UseAbility()
			return
		end
		local box = LocalAmmo[def.id]
		if def.magSize > 0 and not PrivateInfiniteAmmo then
			if box == nil or box.mag <= 0 then
				return
			end
			box.mag -= 1
		end
		LastFireAt = now
		if def.ability == "RemoteSatchel" then
			SatchelActive = true
		end
		ViewmodelController.PlayMeleeSwing()
		ViewmodelController.PlayWeaponSound(def.soundCategory)
		Remotes.Get("ThrowUtility"):FireServer({
			direction = cam.CFrame.LookVector,
			cookSec = cookSec or 0,
			holdHeal = holdHeal == true,
		})
		notifyChanged()
		return
	end

	if def.fireMode == "Burst" then
		local box = LocalAmmo[def.id]
		if not PrivateInfiniteAmmo and (box == nil or box.mag <= 0) then
			WeaponController.Reload()
			return
		end
		LastFireAt = now
		BurstBusy = true
		task.spawn(function()
			for i = 1, def.burstCount do
				if WeaponController.GetEquippedDef() ~= def then
					break
				end
				local b = LocalAmmo[def.id]
				if not PrivateInfiniteAmmo and (b == nil or b.mag <= 0) then
					break
				end
				emitSingleShot(def, false, 1.0)
				if i < def.burstCount then
					task.wait(def.burstDelay)
				end
			end
			BurstBusy = false
		end)
		return
	end

	LastFireAt = now
	emitSingleShot(def, false, chargeRatio)
end

function WeaponController.SetFireHeld(held: boolean)
	local def = WeaponController.GetEquippedDef()
	FiringHeld = held
	if def ~= nil and def.ability == "NanoHeal" then
		if held then
			MedkitHoldStart = os.clock()
		elseif MedkitHoldStart ~= nil then
			local heldSec = os.clock() - MedkitHoldStart
			MedkitHoldStart = nil
			-- Nano-Medkit: hold >= 1.6s grants +70 HP long heal; tap grants instant +25 HP quick heal!
			WeaponController.FireOnce(0, 1.0, heldSec >= 1.6)
		end
		return
	end
	if def ~= nil and (def.ability == "ImpulseFrag" or THROW_ARC_WEAPONS[def.id]) then
		if held then
			CookStartedAt = os.clock()
		elseif CookStartedAt ~= nil then
			local cooked = math.clamp(os.clock() - CookStartedAt, 0, 1.6)
			CookStartedAt = nil
			VFXController.UpdateThrowArc(false)
			WeaponController.FireOnce(cooked, 1.0)
		end
		return
	end
	if def ~= nil and def.fireMode == "ChargeBow" then
		if held then
			BowChargeStart = os.clock()
		elseif BowChargeStart ~= nil then
			local fullTime = math.max(0.25, def.fullChargeTime)
			local ratio = math.clamp((os.clock() - BowChargeStart) / fullTime, 0, 1)
			BowChargeStart = nil
			WeaponController.FireOnce(0, ratio)
		end
		return
	end
	if def ~= nil and def.fireMode == "SpinupAuto" then
		if held then
			if SpinupStart == nil then
				SpinupStart = os.clock()
			end
		elseif not RmbSpinupHeld then
			SpinupStart = nil
			MovementController.SetActionSpeedScale(1.0)
		end
		return
	end
	if held then
		WeaponController.FireOnce(0, 1.0)
	end
end

function WeaponController.QuickUseUtility()
	if ForcedWeaponId ~= nil or not isLocalAlive() or os.clock() < ReloadingUntil or not isCombatContextAllowed() then
		return
	end
	local cam = Workspace.CurrentCamera
	if cam == nil then
		return
	end
	local loadout = WeaponController.GetEffectiveLoadout()
	local utilDef = WeaponConfig.Get(loadout.Utility)
	if utilDef == nil then
		return
	end
	local now = os.clock()

	-- Pulse-Satchel active: E detonates planted satchel immediately without spending a new charge!
	if utilDef.ability == "RemoteSatchel" and SatchelActive then
		SatchelActive = false
		ViewmodelController.PlayWeaponSound("Explosion")
		Remotes.Get("ThrowUtility"):FireServer({
			direction = cam.CFrame.LookVector,
			detonate = true,
		})
		notifyChanged()
		return
	end

	if now < (AbilityReadyAt[utilDef.id] or 0) then
		return
	end
	local usesCooldownOnly = utilDef.ability == "WarpRecall"
		or utilDef.ability == "HoloFreeze"
		or utilDef.ability == "GrappleHook"
	if not usesCooldownOnly and utilDef.magSize > 0 and not PrivateInfiniteAmmo then
		local box = LocalAmmo[utilDef.id]
		if box == nil or box.mag <= 0 then
			return
		end
		box.mag -= 1
	end
	if utilDef.abilityCooldown > 0 then
		AbilityReadyAt[utilDef.id] = now + math.max(0.45, utilDef.abilityCooldown) * getEffectiveCooldownMult()
	else
		AbilityReadyAt[utilDef.id] = now + 0.55
	end
	if utilDef.ability == "RemoteSatchel" then
		SatchelActive = true
	elseif utilDef.ability == "HoloFreeze" then
		local muzzlePos = ViewmodelController.GetMuzzleWorldPosition() or cam.CFrame.Position
		VFXController.SpawnBallisticProjectile(utilDef.id, muzzlePos, cam.CFrame.LookVector, utilDef.accentColor, 1.0)
	end
	ViewmodelController.PlayMeleeSwing()
	ViewmodelController.PlayWeaponSound(utilDef.soundCategory)
	Remotes.Get("ThrowUtility"):FireServer({
		direction = cam.CFrame.LookVector,
		selfUse = utilDef.ability == "ElixirSurge",
		holdHeal = false,
		cookSec = 0,
	})
	notifyChanged()
end

function WeaponController.ToggleAds(state: boolean?)
	local def = WeaponController.GetEquippedDef()
	if def == nil then
		return
	end
	-- Titan-Gatling RMB pre-spinup (holds spinup without firing + -35% speed cap!)
	if def.fireMode == "SpinupAuto" then
		local wantSpin = if state ~= nil then state else not RmbSpinupHeld
		RmbSpinupHeld = wantSpin
		if wantSpin then
			if SpinupStart == nil then
				SpinupStart = os.clock()
			end
			MovementController.SetActionSpeedScale(0.65)
		elseif not FiringHeld then
			SpinupStart = nil
			MovementController.SetActionSpeedScale(1.0)
		end
		notifyChanged()
		return
	end
	if def.ability == "FrontShield" then
		if state == false then
			lowerAegisShield()
		else
			WeaponController.UseAbility()
		end
		return
	end
	if
		def.slot == "Melee"
		or def.ability == "FanShot"
		or def.ability == "Airblast"
		or def.ability == "RemoteSatchel"
		or def.ability == "ElixirSurge"
		or def.ability == "BladeSwitch"
	then
		if state ~= false then
			WeaponController.UseAbility()
		end
		return
	end
	local nextAds = if state ~= nil then state else not IsAds
	IsAds = nextAds
	MovementController.SetAds(IsAds, def.adsFov, def.adsFov <= 40)
	ViewmodelController.SetAds(IsAds)
	applyAimSensitivity()
	notifyChanged()
end

function WeaponController.Init()
	-- Lifecycle hook for Controller Registry
end

function WeaponController.Start()
	if Started then
		return
	end
	Started = true

	WeaponController.ResetAmmo()
	refreshEquippedVisuals()

	LocalPlayer.CharacterAdded:Connect(function()
		ReloadToken += 1
		ReloadingUntil = 0
		FiringHeld = false
		IsAds = false
		BurstBusy = false
		CookStartedAt = nil
		BowChargeStart = nil
		SpinupStart = nil
		RmbSpinupHeld = false
		SatchelActive = false
		MedkitHoldStart = nil
		EnergyHeat = 0
		OverheatedUntil = 0
		lowerAegisShield()
		ViewmodelController.CancelReload()
		ViewmodelController.SetBowCharge(0)
		ViewmodelController.SetSpinup(false)
		ViewmodelController.SetThrowWindup(0)
		ViewmodelController.SetAds(false)
		MovementController.SetAds(false)
		MovementController.SetActionSpeedScale(1.0)
		VFXController.UpdateThrowArc(false)
		applyAimSensitivity()
		notifyChanged()
	end)

	Remotes.Get("MatchStateUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local st = raw :: { [string]: unknown }
		if typeof(st.phase) == "string" then
			CurrentMatchPhase = st.phase
		end
	end)

	Remotes.Get("TowerUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local st = raw :: { [string]: unknown }
		InTowerRun = st.active == true
	end)

	Remotes.Get("TournamentUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local st = raw :: { [string]: unknown }
		InTournament = st.inTournament == true and st.phase == "Running"
	end)

	Remotes.Get("TrainingUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local payload = raw :: { [string]: unknown }
		InTrainingZone = payload.inZone == true
		local tl = payload.trialLoadout
		local nextTrial: WeaponConfig.Loadout? = nil
		if typeof(tl) == "table" then
			local t = tl :: { [string]: unknown }
			if
				typeof(t.Primary) == "string"
				and typeof(t.Secondary) == "string"
				and typeof(t.Melee) == "string"
				and typeof(t.Utility) == "string"
			then
				nextTrial = {
					Primary = t.Primary,
					Secondary = t.Secondary,
					Melee = t.Melee,
					Utility = t.Utility,
				}
			end
		end

		local changed = (TrialLoadout == nil) ~= (nextTrial == nil)
		if not changed and TrialLoadout ~= nil and nextTrial ~= nil then
			changed = TrialLoadout.Primary ~= nextTrial.Primary
				or TrialLoadout.Secondary ~= nextTrial.Secondary
				or TrialLoadout.Melee ~= nextTrial.Melee
				or TrialLoadout.Utility ~= nextTrial.Utility
		end
		if changed then
			TrialLoadout = nextTrial
			if nextTrial ~= nil then
				local ids = { nextTrial.Primary, nextTrial.Secondary, nextTrial.Melee, nextTrial.Utility }
				for _, wid in ids do
					local d = WeaponConfig.Get(wid)
					if d ~= nil then
						LocalAmmo[d.id] = { mag = d.magSize, reserve = d.reserveAmmo }
					end
				end
			end
			refreshEquippedVisuals()
			notifyChanged()
		end
	end)

	Remotes.Get("PrivateServerUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local payload = raw :: { [string]: unknown }
		local rules = payload.rules
		if typeof(rules) == "table" then
			local r = rules :: { [string]: unknown }
			PrivateInfiniteAmmo = r.infiniteAmmo == true
			PrivateInstantCooldowns = r.instantCooldowns == true
			notifyChanged()
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
		if gp or KeybindController.IsCapturing() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if WeaponController.IsModalOpen() then
				return
			end
			WeaponController.SetFireHeld(true)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			if WeaponController.IsModalOpen() then
				return
			end
			local def = WeaponController.GetEquippedDef()
			if def ~= nil and (def.fireMode == "SpinupAuto" or def.ability == "FrontShield") then
				WeaponController.ToggleAds(true)
			else
				local adsMode = if Profile ~= nil then Profile.settings.adsMode else "Hold"
				if adsMode == "Toggle" then
					WeaponController.ToggleAds(nil)
				else
					WeaponController.ToggleAds(true)
				end
			end
		elseif KeybindController.Matches("Slot1", input.KeyCode) then
			WeaponController.EquipSlot("Primary")
		elseif KeybindController.Matches("Slot2", input.KeyCode) then
			WeaponController.EquipSlot("Secondary")
		elseif KeybindController.Matches("Slot3", input.KeyCode) then
			WeaponController.EquipSlot("Melee")
		elseif KeybindController.Matches("Slot4", input.KeyCode) then
			WeaponController.EquipSlot("Utility")
		elseif KeybindController.Matches("Reload", input.KeyCode) then
			WeaponController.Reload()
		elseif KeybindController.Matches("QuickMelee", input.KeyCode) then
			local nowMelee = os.clock()
			if ForcedWeaponId ~= nil or not isLocalAlive() or nowMelee < ReloadingUntil or not isCombatContextAllowed() then
				return
			end
			local loadout = WeaponController.GetEffectiveLoadout()
			local meleeDef = WeaponConfig.Get(loadout.Melee)
			local meleeInterval = if meleeDef ~= nil and meleeDef.fireInterval > 0 then meleeDef.fireInterval else 0.55
			if (nowMelee - LastQuickMeleeAt) < meleeInterval then
				return
			end
			LastQuickMeleeAt = nowMelee
			local cam = Workspace.CurrentCamera
			if cam ~= nil then
				Remotes.Get("MeleeAction"):FireServer({ mode = "Slash", direction = cam.CFrame.LookVector })
				ViewmodelController.PlayMeleeSwing()
				ViewmodelController.PlayWeaponSound("MeleeSlash")
			end
		elseif KeybindController.Matches("QuickUtility", input.KeyCode) then
			WeaponController.QuickUseUtility()
		elseif KeybindController.Matches("Ability", input.KeyCode) then
			local def = WeaponController.GetEquippedDef()
			if def ~= nil and hasActiveAbility(def) then
				WeaponController.UseAbility()
			else
				WeaponController.QuickSwap()
			end
		elseif KeybindController.Matches("Inspect", input.KeyCode) then
			ViewmodelController.TriggerInspect()
		elseif KeybindController.Matches("Emote", input.KeyCode) then
			Remotes.Get("TriggerEmote"):FireServer()
		elseif KeybindController.Matches("ToggleThirdPerson", input.KeyCode) then
			local _, blocked = ViewmodelController.ToggleThirdPerson()
			if blocked and OnRankedLockNotice ~= nil then
				OnRankedLockNotice()
			end
		end
	end)

	-- Mouse Wheel Weapon Switching (cycles 1 -> 2 -> 3 -> 4 cleanly, guarded on alive/forced/modal)
	local wheelSlots: { WeaponConfig.WeaponSlot } = { "Primary", "Secondary", "Melee", "Utility" }
	UserInputService.InputChanged:Connect(function(input: InputObject, gp: boolean)
		if gp or KeybindController.IsCapturing() or WeaponController.IsModalOpen() or input.UserInputType ~= Enum.UserInputType.MouseWheel then
			return
		end
		if ForcedWeaponId ~= nil or not isLocalAlive() then
			return
		end
		local dirStep = if input.Position.Z > 0 then -1 else 1
		local curIdx = 1
		for i, sl in wheelSlots do
			if sl == ActiveSlot then
				curIdx = i
				break
			end
		end
		local nextIdx = ((curIdx - 1 + dirStep) % #wheelSlots) + 1
		WeaponController.EquipSlot(wheelSlots[nextIdx])
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			WeaponController.SetFireHeld(false)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			local def = WeaponController.GetEquippedDef()
			if def ~= nil and def.ability == "FrontShield" then
				lowerAegisShield()
				return
			end
			if def ~= nil and def.fireMode == "SpinupAuto" then
				WeaponController.ToggleAds(false)
				return
			end
			local adsMode = if Profile ~= nil then Profile.settings.adsMode else "Hold"
			if adsMode == "Hold" then
				if
					def ~= nil
					and def.slot ~= "Melee"
					and def.ability ~= "FanShot"
					and def.ability ~= "Airblast"
					and def.ability ~= "RemoteSatchel"
					and def.ability ~= "ElixirSurge"
					and def.ability ~= "BladeSwitch"
				then
					WeaponController.ToggleAds(false)
				end
			end
		elseif KeybindController.Matches("Ability", input.KeyCode) then
			if ShieldRaised then
				lowerAegisShield()
			end
		end
	end)

	RunService.Heartbeat:Connect(function(dt: number)
		ShotBloom = math.max(0, ShotBloom - dt * 18)
		local now = os.clock()

		-- Passive Energy Heat cooling for ion_beam / prism_rifle
		if EnergyHeat > 0 then
			local coolRate = if now < OverheatedUntil then 72 else 36
			EnergyHeat = math.max(0, EnergyHeat - coolRate * dt)
		end

		local def = WeaponController.GetEquippedDef()
		if def == nil then
			return
		end

		-- Hybrid-Edge rechargeable reserve (+1 round every 1.1s while below magSize)
		if def.fireMode == "Gunblade" then
			local hBox = LocalAmmo[def.id]
			if hBox ~= nil and hBox.mag < def.magSize then
				HybridRechargeAccum += dt
				if HybridRechargeAccum >= 1.1 then
					HybridRechargeAccum = 0
					hBox.mag = math.min(def.magSize, hBox.mag + 1)
					notifyChanged()
				end
			else
				HybridRechargeAccum = 0
			end
		end

		-- Nano-Medkit automatic completion if held full 1.6s!
		if MedkitHoldStart ~= nil and def.ability == "NanoHeal" then
			if (now - MedkitHoldStart) >= 1.6 then
				MedkitHoldStart = nil
				WeaponController.FireOnce(0, 1.0, true)
			end
		end

		if BowChargeStart ~= nil and def.fireMode == "ChargeBow" then
			local fullTime = math.max(0.25, def.fullChargeTime)
			ViewmodelController.SetBowCharge((now - BowChargeStart) / fullTime)
		else
			ViewmodelController.SetBowCharge(0)
		end
		if CookStartedAt ~= nil and (def.ability == "ImpulseFrag" or THROW_ARC_WEAPONS[def.id]) then
			ViewmodelController.SetThrowWindup(math.clamp((now - CookStartedAt) / 1.2, 0, 1))
		else
			ViewmodelController.SetThrowWindup(0)
		end

		-- Live ParabolaMath Throw-Arc Preview Beam when cooking/aiming Throwables!
		local showThrowArc = isLocalAlive()
			and THROW_ARC_WEAPONS[def.id] == true
			and (CookStartedAt ~= nil or IsAds)
		if showThrowArc then
			local cam = Workspace.CurrentCamera
			if cam ~= nil then
				local launchOrigin = cam.CFrame.Position + cam.CFrame.LookVector * 1.6 - cam.CFrame.UpVector * 0.25
				local launchVel = cam.CFrame.LookVector * 92 + Vector3.new(0, 18, 0)
				VFXController.UpdateThrowArc(true, launchOrigin, launchVel, -Workspace.Gravity, def.accentColor)
			else
				VFXController.UpdateThrowArc(false)
			end
		else
			VFXController.UpdateThrowArc(false)
		end

		-- Titan-Gatling spinup & -35% movement speed cap
		local spinningNow = (SpinupStart ~= nil or RmbSpinupHeld) and def.fireMode == "SpinupAuto"
		ViewmodelController.SetSpinup(spinningNow)
		if def.fireMode == "SpinupAuto" then
			MovementController.SetActionSpeedScale(if spinningNow then 0.65 else 1.0)
		end

		-- Mobile / Controller Aim Assist (0-100%, halved in Ranked, strict Wall LoS Occlusion + Enemy Team Check!)
		local assistPct = if Profile ~= nil then (Profile.settings.aimAssistStrength or 50) else 50
		local effAssist = BallisticsConfig.ComputeEffectiveAimAssist(assistPct, IsRankedMatch)
		if (IsMobile or UserInputService.GamepadEnabled) and effAssist > 0.01 and isLocalAlive() then
			local cam = Workspace.CurrentCamera
			if cam ~= nil then
				local camPos = cam.CFrame.Position
				local camLook = cam.CFrame.LookVector
				local minDot = math.cos(math.rad(8.5))
				local bestDir: Vector3? = nil
				local bestDot = minDot
				AimQueryParams.FilterDescendantsInstances = if LocalPlayer.Character ~= nil then { LocalPlayer.Character } else {}

				local function considerTargetModel(mdl: Model)
					if not ReplicationController.IsEnemyModel(mdl) then
						return
					end
					local tHum = mdl:FindFirstChildOfClass("Humanoid")
					local tHrp = mdl:FindFirstChild("HumanoidRootPart")
					if tHum == nil or tHum.Health <= 0 or tHrp == nil or not tHrp:IsA("BasePart") then
						return
					end
					local toTarget = tHrp.Position - camPos
					local dist = toTarget.Magnitude
					if dist <= 2 or dist > 115 then
						return
					end
					local u = toTarget / dist
					local d = camLook:Dot(u)
					if d <= bestDot then
						return
					end
					-- Strict Wall LoS occlusion check: never pull aim through solid cover!
					local los = Workspace:Raycast(camPos, toTarget, AimQueryParams)
					if los ~= nil and not los.Instance:IsDescendantOf(mdl) then
						return
					end
					bestDot = d
					bestDir = u
				end

				for _, pl in Players:GetPlayers() do
					if pl ~= LocalPlayer and pl.Character ~= nil then
						considerTargetModel(pl.Character)
					end
				end
				for _, bInst in CollectionService:GetTagged("PracticeBot") do
					if bInst:IsA("Model") then
						considerTargetModel(bInst)
					end
				end
				for _, tInst in CollectionService:GetTagged("TowerBot") do
					if tInst:IsA("Model") then
						considerTargetModel(tInst)
					end
				end

				if bestDir ~= nil then
					local pullAlpha = math.clamp(effAssist * dt * 6.5, 0, 0.25)
					local upAxis = if math.abs(bestDir.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
					local targetCf = CFrame.lookAt(camPos, camPos + bestDir, upAxis)
					cam.CFrame = cam.CFrame:Lerp(targetCf, pullAlpha)
				end
			end
		end

		local autoShootToggle = if Profile ~= nil then (Profile.settings.mobileAutoShoot ~= false) else true
		if FiringHeld and not WeaponController.IsModalOpen() then
			if
				def.fireMode == "Auto"
				or def.fireMode == "Burst"
				or def.fireMode == "Beam"
				or def.fireMode == "Stream"
				or def.fireMode == "Projectile"
				or def.fireMode == "PlasmaSplash"
			then
				WeaponController.FireOnce(0, 1.0)
			elseif def.fireMode == "SpinupAuto" and SpinupStart ~= nil then
				if (now - SpinupStart) >= def.windupTime then
					WeaponController.FireOnce(0, 1.0)
				end
			end
		elseif isLocalAlive() and BallisticsConfig.ShouldMobileAutoShoot(CombatMath.IsMobileAutoShootAllowed(def), autoShootToggle, IsMobile) then
			-- Strict Ranked ruleset uses tighter auto-shoot range + enemy team check; Sniper/Bow/Crossbow/Melee/Utility strictly OFF!
			local cam = Workspace.CurrentCamera
			if cam ~= nil then
				AimQueryParams.FilterDescendantsInstances = if LocalPlayer.Character ~= nil then { LocalPlayer.Character } else {}
				local rangeCap = if IsRankedMatch then 95 else 140
				local res = Workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * rangeCap, AimQueryParams)
				if res ~= nil then
					local mdl = res.Instance:FindFirstAncestorOfClass("Model")
					if mdl ~= nil and mdl:FindFirstChildOfClass("Humanoid") ~= nil and ReplicationController.IsEnemyModel(mdl) then
						WeaponController.FireOnce(0, 1.0)
					end
				end
			end
		end
	end)
end

return WeaponController
