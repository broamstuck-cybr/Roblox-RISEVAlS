--!strict

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Spring = require(Shared:WaitForChild("Spring"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local WeaponModels = require(Shared:WaitForChild("WeaponModels"))

local ReplayController = require(script.Parent.ReplayController)
local SpectateController = require(script.Parent.SpectateController)
local VFXController = require(script.Parent.VFXController)
local ViewmodelAnimator = require(script.Parent.ViewmodelAnimator)

type StackedDmgRecord = {
	anchor: Part,
	label: TextLabel,
	accum: number,
	pos: Vector3,
	expiresAt: number,
	token: number,
}

local ViewmodelController = {}

local LocalPlayer = Players.LocalPlayer
local CurrentModel: Model? = nil
local CurrentSightAnchorOffset: Vector3? = nil
local CurrentWeaponId = "akv_pulse"
local CurrentSkinId = "default_sport"
local CurrentWrapId = "none"
local CurrentCharmId = "none"
local CamRecoilEnabled = true
-- Sub-stepped 3D Spring camera recoil (ZERO artificial 0.14 rad recoil ceiling!)
local CamRecoilSpring = Spring.new(4.2, 84, 6.2, 4.4)
local PrevCamRecoilPos = Vector3.zero
local CamRollCurrent = 0
local PendingCameraRollRad = 0
local HitStopUntil = 0
local IsAds = false
local IsSlidingNow = false
local IsCrouchingNow = false
local BowChargeRatio = 0
local IsSpinningUp = false
local ThirdPersonActive = false
local IsRankedMode = false
local InvertYEnabled = false
local DamageNumberStyle = "Pop"
local CurrentKillSound = "classic_ding"
local CurrentColorblindMode = "Default"
local StackRecord: StackedDmgRecord? = nil
local StackToken = 0
local Started = false

local function applyCameraPerspective()
	if ThirdPersonActive and BallisticsConfig.IsThirdPersonAllowed(IsRankedMode) then
		LocalPlayer.CameraMode = Enum.CameraMode.Classic
		LocalPlayer.CameraMinZoomDistance = 8.0
		LocalPlayer.CameraMaxZoomDistance = 10.0
		if CurrentModel ~= nil then
			CurrentModel.Parent = nil
		end
	else
		ThirdPersonActive = false
		LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
		LocalPlayer.CameraMinZoomDistance = 0.5
		LocalPlayer.CameraMaxZoomDistance = 0.5
		local cam = Workspace.CurrentCamera
		if CurrentModel ~= nil and cam ~= nil then
			CurrentModel.Parent = cam
		end
	end
end

function ViewmodelController.IsThirdPerson(): boolean
	return ThirdPersonActive and BallisticsConfig.IsThirdPersonAllowed(IsRankedMode)
end

function ViewmodelController.SetRankedMode(isRanked: boolean)
	IsRankedMode = isRanked
	if not BallisticsConfig.IsThirdPersonAllowed(isRanked) and ThirdPersonActive then
		ThirdPersonActive = false
		applyCameraPerspective()
	end
end

function ViewmodelController.ToggleThirdPerson(): (boolean, boolean)
	if not BallisticsConfig.IsThirdPersonAllowed(IsRankedMode) then
		ThirdPersonActive = false
		applyCameraPerspective()
		return false, true
	end
	ThirdPersonActive = not ThirdPersonActive
	applyCameraPerspective()
	AudioFX.Play("UiClick", nil, 0.65)
	return ThirdPersonActive, false
end

function ViewmodelController.SetInvertY(enabled: boolean)
	InvertYEnabled = enabled
end

function ViewmodelController.SetDamageNumberStyle(style: string)
	if style == "Stack" or style == "Pop" then
		DamageNumberStyle = style
	end
end

function ViewmodelController.SetKillSound(soundId: string)
	if BallisticsConfig.KillSoundById[soundId] ~= nil then
		CurrentKillSound = soundId
	end
end

function ViewmodelController.SetColorblindMode(mode: string)
	if BallisticsConfig.PaletteById[mode] ~= nil then
		CurrentColorblindMode = mode
	end
end

function ViewmodelController.Equip(weaponId: string, skinId: string?, wrapId: string?, charmId: string?)
	CurrentWeaponId = weaponId
	if skinId ~= nil then
		CurrentSkinId = skinId
	end
	if wrapId ~= nil then
		CurrentWrapId = wrapId
	end
	if charmId ~= nil then
		CurrentCharmId = charmId
	end
	if CurrentModel ~= nil then
		CurrentModel:Destroy()
		CurrentModel = nil
	end
	local cam = Workspace.CurrentCamera
	if cam == nil then
		return
	end
	local model = WeaponModels.Build(weaponId, CurrentSkinId, CurrentWrapId, CurrentCharmId)
	local def = WeaponConfig.Get(weaponId)
	local accent = if def ~= nil
		then Color3.fromRGB(def.accentColor[1], def.accentColor[2], def.accentColor[3])
		else Color3.fromRGB(0, 229, 255)
	WeaponModels.AttachFirstPersonArms(model, accent)
	CurrentSightAnchorOffset = WeaponModels.GetSightAnchorOffset(model).Position
	model.Parent = if ViewmodelController.IsThirdPerson() then nil else cam
	CurrentModel = model
	ViewmodelAnimator.TriggerEquip(weaponId)
	AudioFX.Play("Equip", nil, 0.75)
end

function ViewmodelController.ApplyCosmetics(skinId: string, wrapId: string, charmId: string?)
	CurrentSkinId = skinId
	CurrentWrapId = wrapId
	if charmId ~= nil then
		CurrentCharmId = charmId
	end
	if CurrentModel ~= nil then
		WeaponModels.ApplyCosmetics(CurrentModel, CurrentWeaponId, CurrentSkinId, CurrentWrapId, CurrentCharmId)
	end
end

function ViewmodelController.SetAds(active: boolean)
	IsAds = active
end

function ViewmodelController.SetSliding(sliding: boolean)
	IsSlidingNow = sliding
end

function ViewmodelController.SetCrouching(crouching: boolean)
	IsCrouchingNow = crouching
end

function ViewmodelController.SetShieldRaised(raised: boolean)
	ViewmodelAnimator.SetShieldRaised(raised)
end

function ViewmodelController.SetBladeMode(active: boolean)
	ViewmodelAnimator.SetBladeMode(active)
end

function ViewmodelController.CancelReload()
	ViewmodelAnimator.CancelReload()
end

function ViewmodelController.SetBowCharge(ratio: number)
	BowChargeRatio = math.clamp(ratio, 0, 1)
end

function ViewmodelController.SetSpinup(active: boolean)
	IsSpinningUp = active
end

function ViewmodelController.SetThrowWindup(alpha: number)
	ViewmodelAnimator.SetThrowWindup(alpha)
end

function ViewmodelController.TriggerInspect()
	ViewmodelAnimator.TriggerInspect()
	AudioFX.Play("Equip", nil, 0.55)
end

function ViewmodelController.NotifyJumpLand(impulse: number)
	ViewmodelAnimator.TriggerJumpLand(impulse)
end

function ViewmodelController.SetCameraRecoilEnabled(enabled: boolean)
	CamRecoilEnabled = enabled
end

function ViewmodelController.GetAdsAlpha(): number
	return ViewmodelAnimator.GetAdsAlpha()
end

function ViewmodelController.TriggerHitStop(durationSec: number, punchScale: number?)
	local dur = math.clamp(durationSec, 0.015, 0.08)
	HitStopUntil = math.max(HitStopUntil, os.clock() + dur)
	if CamRecoilEnabled then
		local punch = math.clamp(punchScale or 1.0, 0.4, 2.0)
		CamRecoilSpring:Shove(Vector3.new(math.rad(1.4 * punch) * 6.5, 0, 0))
	end
end

function ViewmodelController.KickRecoil(amount: number, pitchDeg: number?, yawDeg: number?, recoveryRate: number?)
	ViewmodelAnimator.TriggerFire(CurrentWeaponId, amount)
	if CamRecoilEnabled then
		local pRad = if pitchDeg ~= nil then math.rad(pitchDeg) else (amount * 0.0085)
		local yRad = if yawDeg ~= nil then math.rad(yawDeg) else 0
		local adsCameraMult = if IsAds then 0.55 else 1.0
		local crouchCameraMult = if IsCrouchingNow or IsSlidingNow then 0.65 else 1.0
		local mult = adsCameraMult * crouchCameraMult
		local recSpeed = math.clamp((recoveryRate or 12.0) / 3.0, 2.5, 6.0)
		CamRecoilSpring.Speed = recSpeed
		local impulse = Vector3.new(pRad * 7.2 * mult, yRad * 7.2 * mult, 0)
		CamRecoilSpring:Shove(impulse)
		-- Crisp counter-kick return spring pulse ~0.18s later for authentic RIVALS muzzle snap
		task.delay(0.18, function()
			CamRecoilSpring:Shove(-impulse * 0.35)
		end)
	end
end

function ViewmodelController.EjectShellCasing(accentRgb: { number })
	if CurrentModel == nil or ViewmodelController.IsThirdPerson() then
		return
	end
	local ejectCf = WeaponModels.GetEjectPortWorldCFrame(CurrentModel)
	if ejectCf ~= nil then
		VFXController.SpawnShellCasing(ejectCf, accentRgb)
	end
end

function ViewmodelController.GetMuzzleWorldPosition(): Vector3?
	if CurrentModel ~= nil and not ViewmodelController.IsThirdPerson() then
		local pos = WeaponModels.GetMuzzleWorldPosition(CurrentModel)
		if pos ~= nil then
			return pos
		end
	end
	local cam = Workspace.CurrentCamera
	if cam ~= nil then
		return cam.CFrame.Position + cam.CFrame.RightVector * 0.6 - cam.CFrame.UpVector * 0.4 + cam.CFrame.LookVector * 1.4
	end
	return nil
end

function ViewmodelController.PlayReloadAnim(duration: number)
	ViewmodelAnimator.TriggerReload(duration)
	AudioFX.Play("Reload")
end

function ViewmodelController.PlayMeleeSwing(variant: string?)
	ViewmodelAnimator.TriggerMelee(variant or "Slash")
end

function ViewmodelController.SpawnDamageNumber(
	worldPos: Vector3,
	damage: number,
	isHeadshot: boolean,
	isBackstab: boolean,
	isSpecial: boolean
)
	local rounded = math.floor(damage + 0.5)
	local pal = BallisticsConfig.GetPalette(CurrentColorblindMode)
	local hsCol = Color3.fromRGB(pal.headshotRgb[1], pal.headshotRgb[2], pal.headshotRgb[3])
	local enemyCol = Color3.fromRGB(pal.enemyRgb[1], pal.enemyRgb[2], pal.enemyRgb[3])
	local accentCol = Color3.fromRGB(pal.allyRgb[1], pal.allyRgb[2], pal.allyRgb[3])

	local textColor = if isBackstab
		then enemyCol
		elseif isHeadshot then hsCol
		elseif isSpecial then accentCol
		else Color3.fromRGB(244, 247, 252)

	-- Stack Mode: accumulate rapid consecutive damage into a single crisp rolling counter!
	if DamageNumberStyle == "Stack" and rounded > 0 and not isSpecial then
		local now = os.clock()
		local rec = StackRecord
		if rec ~= nil and rec.anchor.Parent ~= nil and now < rec.expiresAt and (rec.pos - worldPos).Magnitude <= 9.0 then
			rec.accum += rounded
			rec.pos = worldPos
			rec.expiresAt = now + 1.15
			StackToken += 1
			local myTok = StackToken
			rec.token = myTok
			rec.anchor.Position = worldPos + Vector3.new(0, 1.4, 0)
			rec.label.Text = if isHeadshot or isBackstab then `-{rec.accum}!` else `-{rec.accum}`
			rec.label.TextColor3 = textColor
			task.delay(1.18, function()
				local cur = StackRecord
				if cur ~= nil and cur.token == myTok then
					if cur.anchor.Parent ~= nil then
						cur.anchor:Destroy()
					end
					StackRecord = nil
				end
			end)
			return
		end
	end

	local anchor = Instance.new("Part")
	anchor.Name = "HoloDmgPop"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = worldPos + Vector3.new((math.random() - 0.5) * 0.9, 0.9, (math.random() - 0.5) * 0.9)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Parent = Workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(82, 32)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 240
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Text = if isSpecial and rounded <= 0
		then "BLK"
		elseif isHeadshot or isBackstab then `-{rounded}!`
		else `-{rounded}`
	lbl.TextColor3 = textColor
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(10, 14, 22)
	stroke.Thickness = 2
	stroke.Parent = lbl
	lbl.Parent = bb

	if DamageNumberStyle == "Stack" and rounded > 0 and not isSpecial then
		StackToken += 1
		local myTok = StackToken
		StackRecord = {
			anchor = anchor,
			label = lbl,
			accum = rounded,
			pos = worldPos,
			expiresAt = os.clock() + 1.15,
			token = myTok,
		}
		task.delay(1.18, function()
			local cur = StackRecord
			if cur ~= nil and cur.token == myTok then
				if cur.anchor.Parent ~= nil then
					cur.anchor:Destroy()
				end
				StackRecord = nil
			end
		end)
	else
		local rise = TweenService:Create(
			anchor,
			TweenInfo.new(0.58, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = anchor.Position + Vector3.new(0, 2.6, 0) }
		)
		rise:Play()
		Debris:AddItem(anchor, 0.62)
	end
end

function ViewmodelController.PulseMuzzleLight(accentRgb: { number })
	if CurrentModel == nil or ViewmodelController.IsThirdPerson() then
		return
	end
	local muzzle = CurrentModel:FindFirstChild("Muzzle")
	if muzzle == nil or not muzzle:IsA("BasePart") then
		return
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(accentRgb[1], accentRgb[2], accentRgb[3])
	light.Brightness = 3.2
	light.Range = 9
	light.Parent = muzzle
	Debris:AddItem(light, 0.06)
end

local function spawnBeamSegment(startPos: Vector3, endPos: Vector3, color: Color3, thickness: number, lifeSec: number)
	local diff = endPos - startPos
	local len = diff.Magnitude
	if len < 0.2 then
		return
	end
	local beam = Instance.new("Part")
	beam.Name = "HoloTracer"
	beam.Size = Vector3.new(thickness, thickness, len)
	beam.CFrame = CFrame.lookAt(startPos + diff * 0.5, endPos)
	beam.Color = color
	beam.Material = Enum.Material.Neon
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Transparency = 0.18
	beam.Parent = Workspace
	Debris:AddItem(beam, lifeSec)
end

function ViewmodelController.SpawnTracer(endPos: Vector3, accentRgb: { number }, thickness: number?)
	local startPos = ViewmodelController.GetMuzzleWorldPosition()
	if startPos == nil then
		return
	end
	local col = Color3.fromRGB(accentRgb[1], accentRgb[2], accentRgb[3])
	spawnBeamSegment(startPos, endPos, col, thickness or 0.08, 0.08)
	ViewmodelController.PulseMuzzleLight(accentRgb)
end

function ViewmodelController.PlayWeaponSound(soundCategory: string)
	AudioFX.Play(soundCategory :: AudioFX.SoundCategory)
end

function ViewmodelController.PlayHitFeedbackSound(isHeadshot: boolean, isBackstab: boolean, eliminated: boolean, deflected: boolean, blocked: boolean)
	if deflected then
		AudioFX.Play("MeleeDeflect")
	elseif blocked then
		AudioFX.Play("ShieldBlock")
	elseif isBackstab then
		AudioFX.Play("Backstab")
	elseif eliminated then
		AudioFX.PlayKillSound(CurrentKillSound)
	elseif isHeadshot then
		AudioFX.Play("Headshot")
	else
		AudioFX.Play("Hit")
	end
end

function ViewmodelController.Init()
	-- Lifecycle hook for Controller Registry
end

function ViewmodelController.Start()
	if Started then
		return
	end
	Started = true
	SpectateController.SetRestorePerspectiveCallback(applyCameraPerspective)

	Remotes.Get("CombatVfx").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		local kind = ev.kind
		local colArr = ev.color
		local col = if typeof(colArr) == "table"
			then Color3.fromRGB(
				(colArr :: { number })[1] or 0,
				(colArr :: { number })[2] or 229,
				(colArr :: { number })[3] or 255
			)
			else Color3.fromRGB(0, 229, 255)

		if (kind == "Beam" or kind == "Grapple") and typeof(ev.startPos) == "Vector3" and typeof(ev.endPos) == "Vector3" then
			local thick = if kind == "Grapple" then 0.14 else 0.11
			local life = if kind == "Grapple" then 0.35 else 0.09
			spawnBeamSegment(ev.startPos, ev.endPos, col, thick, life)
		elseif kind == "Deflect" and typeof(ev.pos) == "Vector3" then
			local shield = Instance.new("Part")
			shield.Name = "DeflectRing"
			shield.Shape = Enum.PartType.Ball
			shield.Size = Vector3.new(6.5, 6.5, 6.5)
			shield.CFrame = CFrame.new(ev.pos)
			shield.Color = col
			shield.Material = Enum.Material.ForceField
			shield.Transparency = 0.35
			shield.Anchored = true
			shield.CanCollide = false
			shield.CanQuery = false
			shield.Parent = Workspace
			Debris:AddItem(shield, 0.85)
		elseif kind == "Explosion" and typeof(ev.pos) == "Vector3" then
			local rad = if typeof(ev.radius) == "number" then ev.radius else 16
			local wave = Instance.new("Part")
			wave.Name = "HoloImpulseWave"
			wave.Shape = Enum.PartType.Ball
			wave.Size = Vector3.new(rad * 1.4, rad * 1.4, rad * 1.4)
			wave.CFrame = CFrame.new(ev.pos)
			wave.Color = col
			wave.Material = Enum.Material.ForceField
			wave.Transparency = 0.45
			wave.Anchored = true
			wave.CanCollide = false
			wave.CanQuery = false
			wave.Parent = Workspace
			Debris:AddItem(wave, 0.28)
			AudioFX.PlayAtPosition("Explosion", ev.pos)
		elseif kind == "TileBreak" and typeof(ev.pos) == "Vector3" then
			AudioFX.PlayAtPosition("TileBreak", ev.pos)
		end
	end)

	-- Strict BindToRenderStep Priority Pipeline (ZERO CameraModule recoil fight!):
	-- Camera.Value + 1: InvertY + 2-axis camera recoil pattern + recovery spring + slide roll
	-- Camera.Value + 2: Viewmodel animator, 2-bone elbow IK, AnimCharm pendulum sway & SetCFrame
	pcall(function()
		RunService:UnbindFromRenderStep("RisevalsCameraRecoil")
	end)
	pcall(function()
		RunService:UnbindFromRenderStep("RisevalsViewmodel")
	end)

	RunService:BindToRenderStep("RisevalsCameraRecoil", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local cam = Workspace.CurrentCamera
		if cam == nil then
			return
		end

		-- Yield cleanly when Killcam Replay or Spectate owns the camera!
		if ReplayController.IsReplaying() or SpectateController.IsSpectating() then
			PrevCamRecoilPos = CamRecoilSpring:Update(dt)
			CamRollCurrent = 0
			return
		end

		local delta = UserInputService:GetMouseDelta()
		-- WHY: Roblox BaseCamera applies -0.00672 rad/px on mouse Y; +2x cancels and genuinely inverts Y
		if InvertYEnabled and math.abs(delta.Y) > 0.01 then
			local invertRad = delta.Y * 0.01344 * UserInputService.MouseDeltaSensitivity
			cam.CFrame = cam.CFrame * CFrame.Angles(invertRad, 0, 0)
		end

		-- Sub-stepped 3D Spring Camera Recoil (unclamped snappy kick + smooth natural recovery)
		local curSpringPos = CamRecoilSpring:Update(dt)
		local deltaPitch = curSpringPos.X - PrevCamRecoilPos.X
		local deltaYaw = curSpringPos.Y - PrevCamRecoilPos.Y
		PrevCamRecoilPos = curSpringPos

		-- WHY: Roblox BaseCamera resets roll to 0 each frame; apply absolute CamRollCurrent instead of delta
		local targetRoll = if ViewmodelController.IsThirdPerson() then 0 else PendingCameraRollRad
		CamRollCurrent += (targetRoll - CamRollCurrent) * math.min(1, dt * 14)

		if math.abs(deltaPitch) > 1e-5 or math.abs(deltaYaw) > 1e-5 or math.abs(CamRollCurrent) > 1e-5 then
			cam.CFrame = cam.CFrame * CFrame.Angles(deltaPitch, deltaYaw, CamRollCurrent)
		end
	end)

	RunService:BindToRenderStep("RisevalsViewmodel", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
		local cam = Workspace.CurrentCamera
		if cam == nil or CurrentModel == nil then
			return
		end

		local hideViewmodel = ViewmodelController.IsThirdPerson()
			or ReplayController.IsReplaying()
			or SpectateController.IsSpectating()
		if hideViewmodel then
			if CurrentModel.Parent ~= nil then
				CurrentModel.Parent = nil
			end
			return
		elseif CurrentModel.Parent ~= cam then
			CurrentModel.Parent = cam
		end

		local char = LocalPlayer.Character
		local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
		local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
		local speed = if hrp ~= nil and hrp:IsA("BasePart")
			then Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude
			else 0
		local grounded = hum ~= nil and hum.FloorMaterial ~= Enum.Material.Air

		-- Micro Hit-Stop freeze scales viewmodel step briefly on heavy Sniper HS / Melee elim impacts
		local effDt = if os.clock() < HitStopUntil then (dt * 0.12) else dt
		local delta = UserInputService:GetMouseDelta()
		local anim = ViewmodelAnimator.Step({
			dt = effDt,
			moveSpeed = speed,
			isGrounded = grounded,
			isSliding = IsSlidingNow,
			isCrouching = IsCrouchingNow,
			isAds = IsAds,
			mouseDeltaX = delta.X,
			mouseDeltaY = delta.Y,
			bowCharge = BowChargeRatio,
			isSpinningUp = IsSpinningUp,
			weaponId = CurrentWeaponId,
			sightAnchorOffset = CurrentSightAnchorOffset,
		})
		PendingCameraRollRad = anim.cameraRollRad

		local targetCf = cam.CFrame * anim.rootOffset
		-- Set weapon CFrame FIRST so root.CFrame is current-frame, THEN solve 2-bone First-Person Arm IK!
		-- Exclude AnimBolt from support hand so rifle slide blowback never jerks the left hand backward.
		WeaponModels.SetCFrame(CurrentModel, targetCf, anim.subPartDeltas)
		local leftHandDelta: CFrame? = anim.subPartDeltas.AnimMag
			or anim.subPartDeltas.AnimPump
			or anim.subPartDeltas.AnimString
		local camPitchRad = math.asin(math.clamp(cam.CFrame.LookVector.Y, -1, 1))
		WeaponModels.UpdateFirstPersonArms(CurrentModel, leftHandDelta, nil, camPitchRad)
	end)
end

return ViewmodelController
