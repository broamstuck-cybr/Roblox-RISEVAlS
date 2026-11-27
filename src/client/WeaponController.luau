--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatMath = require(Shared:WaitForChild("CombatMath"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local MovementController = require(script.Parent.MovementController)
local ViewmodelController = require(script.Parent.ViewmodelController)

export type ProfileLike = {
	loadout: WeaponConfig.Loadout,
	equippedSkin: string,
	equippedWrap: string,
	settings: GameConfig.PlayerSettings,
}

local WeaponController = {}

local LocalPlayer = Players.LocalPlayer
local Profile: ProfileLike? = nil
local ActiveSlot: WeaponConfig.WeaponSlot = "Primary"
local ForcedWeaponId: string? = nil
local CooldownMult = 1.0
local LocalAmmo: { [string]: { mag: number, reserve: number } } = {}
local FiringHeld = false
local IsAds = false
local LastFireAt = 0
local ReloadingUntil = 0
local BurstBusy = false
local CookStartedAt: number? = nil
local AbilityReadyAt: { [string]: number } = {}
local OnStateChanged: (() -> ())? = nil
local IsMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local Started = false

local function notifyChanged()
	if OnStateChanged ~= nil then
		OnStateChanged()
	end
end

function WeaponController.SetStateListener(fn: () -> ())
	OnStateChanged = fn
end

function WeaponController.GetActiveSlot(): WeaponConfig.WeaponSlot
	return ActiveSlot
end

function WeaponController.GetEquippedDef(): WeaponConfig.WeaponDef?
	if ForcedWeaponId ~= nil then
		return WeaponConfig.Get(ForcedWeaponId)
	end
	local loadout = if Profile ~= nil then Profile.loadout else WeaponConfig.DefaultLoadout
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

function WeaponController.IsScopedSniper(): boolean
	local def = WeaponController.GetEquippedDef()
	return IsAds and def ~= nil and def.adsFov <= 40
end

local function refreshEquippedVisuals()
	local def = WeaponController.GetEquippedDef()
	if def == nil then
		return
	end
	local skin = if Profile ~= nil then Profile.equippedSkin else "default_sport"
	local wrap = if Profile ~= nil then Profile.equippedWrap else "none"
	ViewmodelController.Equip(def.id, skin, wrap)
	MovementController.SetWeaponSpeedBonus(def.moveSpeedBonus)
	MovementController.SetDoubleJumps(def.doubleJumps)
end

function WeaponController.SetMatchOverride(forcedWeaponId: string?, cooldownMultiplier: number?)
	local changed = ForcedWeaponId ~= forcedWeaponId
	ForcedWeaponId = forcedWeaponId
	CooldownMult = cooldownMultiplier or 1.0
	if changed then
		IsAds = false
		ReloadingUntil = 0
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
	BurstBusy = false
	notifyChanged()
end

function WeaponController.SyncProfile(newProfile: ProfileLike)
	local prevSkin = if Profile ~= nil then Profile.equippedSkin else ""
	local prevWrap = if Profile ~= nil then Profile.equippedWrap else ""
	Profile = newProfile

	if next(LocalAmmo) == nil then
		WeaponController.ResetAmmo()
	end

	MovementController.SetBaseFov(newProfile.settings.fov)
	MovementController.ApplyLowGfx(newProfile.settings.lowGfx)
	MovementController.SetAutoSprint(newProfile.settings.autoSprint)
	MovementController.SetCameraShakeEnabled(newProfile.settings.cameraShake)

	if prevSkin ~= newProfile.equippedSkin or prevWrap ~= newProfile.equippedWrap then
		ViewmodelController.ApplyCosmetics(newProfile.equippedSkin, newProfile.equippedWrap)
	else
		refreshEquippedVisuals()
	end
	notifyChanged()
end

function WeaponController.EquipSlot(slot: WeaponConfig.WeaponSlot)
	if ForcedWeaponId ~= nil then
		return
	end
	ActiveSlot = slot
	IsAds = false
	ReloadingUntil = 0
	BurstBusy = false
	CookStartedAt = nil
	MovementController.SetAds(false)
	ViewmodelController.SetAds(false)
	Remotes.Get("EquipSlot"):FireServer(slot)
	refreshEquippedVisuals()
	notifyChanged()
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
	Remotes.Get("ReloadWeapon"):FireServer()
	ViewmodelController.PlayReloadAnim(dur)
	local wid = def.id
	local magSize = def.magSize
	task.delay(dur, function()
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

local function emitSingleShot(def: WeaponConfig.WeaponDef, isFanShot: boolean)
	local cam = Workspace.CurrentCamera
	if cam == nil then
		return
	end
	local isInfinite = def.magSize <= 0
	local box = LocalAmmo[def.id]
	if not isInfinite then
		if box == nil or box.mag <= 0 then
			WeaponController.Reload()
			return
		end
		box.mag -= 1
	end

	local origin = cam.CFrame.Position
	local dir = cam.CFrame.LookVector
	Remotes.Get("FireWeapon"):FireServer({
		origin = origin,
		direction = dir,
		isAds = IsAds,
		fanShot = isFanShot,
		timestamp = Workspace:GetServerTimeNow(),
	})

	ViewmodelController.KickRecoil(def.recoilKick)
	ViewmodelController.PlayWeaponSound(def.soundCategory)
	MovementController.AddCameraShake(math.min(0.55, def.recoilKick * 0.14))

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = if LocalPlayer.Character ~= nil then { LocalPlayer.Character } else {}
	local visualRays = if def.fireMode == "Shotgun" then 4 else 1
	local spreadRad = math.rad(if IsAds then def.adsSpreadDeg else def.spreadDeg)
	for i = 1, visualRays do
		local rayDir = dir
		if i > 1 and spreadRad > 0 then
			local rx = (math.random() - 0.5) * 1.4 * spreadRad
			local ry = (math.random() - 0.5) * 1.4 * spreadRad
			rayDir = (CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(rx, ry, 0)).LookVector
		end
		local hit = Workspace:Raycast(origin, rayDir * def.rangeStuds, rp)
		local endPos = if hit ~= nil then hit.Position else (origin + rayDir * math.min(def.rangeStuds, 220))
		local thick = if def.fireMode == "Beam" then 0.11 else 0.08
		ViewmodelController.SpawnTracer(endPos, def.accentColor, thick)
	end

	if not isInfinite and box ~= nil and box.mag == 0 then
		WeaponController.Reload()
	end
	notifyChanged()
end

function WeaponController.UseAbility()
	local def = WeaponController.GetEquippedDef()
	local cam = Workspace.CurrentCamera
	if def == nil or def.ability == "None" or cam == nil then
		return
	end
	local now = os.clock()
	if now < (AbilityReadyAt[def.id] or 0) then
		return
	end

	if def.ability == "FanShot" then
		-- Apex-6 Fan-the-Hammer rapid unload of remaining rounds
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
				emitSingleShot(def, true)
				task.wait(def.abilityCooldown)
			end
		end)
		notifyChanged()
		return
	end

	if def.slot == "Melee" then
		AbilityReadyAt[def.id] = now + def.abilityCooldown * CooldownMult
		Remotes.Get("MeleeAction"):FireServer({ mode = "Ability", direction = cam.CFrame.LookVector })
		if def.ability == "Dash" then
			MovementController.TriggerScytheDash()
		elseif def.ability == "Deflect" then
			ViewmodelController.PlayWeaponSound("MeleeDeflect")
		elseif def.ability == "Backstab" then
			ViewmodelController.PlayWeaponSound("MeleeSlash")
		elseif def.ability == "FrontShield" then
			ViewmodelController.PlayWeaponSound("ShieldBlock")
		end
		ViewmodelController.PlayMeleeSwing()
		notifyChanged()
		return
	end

	if def.ability == "GrappleHook" then
		AbilityReadyAt[def.id] = now + def.abilityCooldown * CooldownMult
		Remotes.Get("ThrowUtility"):FireServer({ direction = cam.CFrame.LookVector })
		ViewmodelController.PlayWeaponSound("Grapple")
		notifyChanged()
	end
end

function WeaponController.FireOnce(cookSec: number?)
	local def = WeaponController.GetEquippedDef()
	local cam = Workspace.CurrentCamera
	if def == nil or cam == nil then
		return
	end
	local now = os.clock()
	if now < ReloadingUntil or BurstBusy or (now - LastFireAt) < def.fireInterval then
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
		if def.ability == "GrappleHook" then
			WeaponController.UseAbility()
			return
		end
		local box = LocalAmmo[def.id]
		if box == nil or box.mag <= 0 then
			return
		end
		LastFireAt = now
		box.mag -= 1
		ViewmodelController.PlayMeleeSwing()
		ViewmodelController.PlayWeaponSound(def.soundCategory)
		Remotes.Get("ThrowUtility"):FireServer({
			direction = cam.CFrame.LookVector,
			cookSec = cookSec or 0,
		})
		notifyChanged()
		return
	end

	if def.fireMode == "Burst" then
		local box = LocalAmmo[def.id]
		if box == nil or box.mag <= 0 then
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
				if b == nil or b.mag <= 0 then
					break
				end
				emitSingleShot(def, false)
				if i < def.burstCount then
					task.wait(def.burstDelay)
				end
			end
			BurstBusy = false
		end)
		return
	end

	LastFireAt = now
	emitSingleShot(def, false)
end

function WeaponController.SetFireHeld(held: boolean)
	local def = WeaponController.GetEquippedDef()
	FiringHeld = held
	if def ~= nil and def.ability == "ImpulseFrag" then
		if held then
			CookStartedAt = os.clock()
		elseif CookStartedAt ~= nil then
			local cooked = math.clamp(os.clock() - CookStartedAt, 0, 1.6)
			CookStartedAt = nil
			WeaponController.FireOnce(cooked)
		end
		return
	end
	if held then
		WeaponController.FireOnce()
	end
end

function WeaponController.ToggleAds(state: boolean?)
	local def = WeaponController.GetEquippedDef()
	if def == nil then
		return
	end
	if def.slot == "Melee" or def.ability == "FanShot" then
		if state ~= false then
			WeaponController.UseAbility()
		end
		return
	end
	IsAds = if state ~= nil then state else not IsAds
	MovementController.SetAds(IsAds, def.adsFov)
	ViewmodelController.SetAds(IsAds)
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
	Remotes.Get("DeviceReport"):FireServer(if IsMobile then "Mobile" else "PC")

	UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
		if gp then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			WeaponController.SetFireHeld(true)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			WeaponController.ToggleAds(true)
		elseif input.KeyCode == Enum.KeyCode.One then
			WeaponController.EquipSlot("Primary")
		elseif input.KeyCode == Enum.KeyCode.Two then
			WeaponController.EquipSlot("Secondary")
		elseif input.KeyCode == Enum.KeyCode.Three then
			WeaponController.EquipSlot("Melee")
		elseif input.KeyCode == Enum.KeyCode.Four then
			WeaponController.EquipSlot("Utility")
		elseif input.KeyCode == Enum.KeyCode.R then
			WeaponController.Reload()
		elseif input.KeyCode == Enum.KeyCode.F then
			local cam = Workspace.CurrentCamera
			if cam ~= nil then
				Remotes.Get("MeleeAction"):FireServer({ mode = "Slash", direction = cam.CFrame.LookVector })
				ViewmodelController.PlayMeleeSwing()
				ViewmodelController.PlayWeaponSound("MeleeSlash")
			end
		elseif input.KeyCode == Enum.KeyCode.Q then
			WeaponController.UseAbility()
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			WeaponController.SetFireHeld(false)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			local def = WeaponController.GetEquippedDef()
			if def ~= nil and def.slot ~= "Melee" and def.ability ~= "FanShot" then
				WeaponController.ToggleAds(false)
			end
		end
	end)

	RunService.Heartbeat:Connect(function()
		local def = WeaponController.GetEquippedDef()
		if def == nil then
			return
		end
		if FiringHeld and (def.fireMode == "Auto" or def.fireMode == "Beam") then
			WeaponController.FireOnce()
		elseif IsMobile and CombatMath.IsMobileAutoShootAllowed(def) then
			-- Balanced Mobile Auto-Shoot: strictly blocked on Rail-X50 Sniper & all Melee/Utility
			local cam = Workspace.CurrentCamera
			if cam ~= nil then
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude
				rp.FilterDescendantsInstances = if LocalPlayer.Character ~= nil then { LocalPlayer.Character } else {}
				local res = Workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 140, rp)
				if res ~= nil and res.Instance ~= nil then
					local mdl = res.Instance:FindFirstAncestorOfClass("Model")
					if mdl ~= nil and mdl:FindFirstChildOfClass("Humanoid") ~= nil then
						WeaponController.FireOnce()
					end
				end
			end
		end
	end)
end

return WeaponController
