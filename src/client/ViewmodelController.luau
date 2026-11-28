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
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local WeaponModels = require(Shared:WaitForChild("WeaponModels"))

local ViewmodelAnimator = require(script.Parent.ViewmodelAnimator)

local ViewmodelController = {}

local LocalPlayer = Players.LocalPlayer
local CurrentModel: Model? = nil
local CurrentWeaponId = "akv_pulse"
local CurrentSkinId = "default_sport"
local CurrentWrapId = "none"
local CurrentCharmId = "none"
local CamRecoilEnabled = true
local CamRecoilTarget = 0
local CamRecoilCurrent = 0
local CamRollCurrent = 0
local IsAds = false
local IsSlidingNow = false
local BowChargeRatio = 0
local IsSpinningUp = false
local Started = false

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
	model.Parent = cam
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

function ViewmodelController.KickRecoil(amount: number)
	ViewmodelAnimator.TriggerFire(CurrentWeaponId, amount)
	if CamRecoilEnabled then
		CamRecoilTarget = math.min(0.06, CamRecoilTarget + amount * 0.0085)
	end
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
	bb.Size = UDim2.fromOffset(78, 30)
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
	lbl.TextColor3 = if isBackstab
		then Color3.fromRGB(255, 84, 68)
		elseif isHeadshot then Color3.fromRGB(255, 196, 36)
		elseif isSpecial then Color3.fromRGB(0, 229, 255)
		else Color3.fromRGB(244, 247, 252)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(10, 14, 22)
	stroke.Thickness = 2
	stroke.Parent = lbl
	lbl.Parent = bb

	local rise = TweenService:Create(
		anchor,
		TweenInfo.new(0.58, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = anchor.Position + Vector3.new(0, 2.6, 0) }
	)
	rise:Play()
	Debris:AddItem(anchor, 0.62)
end

function ViewmodelController.PulseMuzzleLight(accentRgb: { number })
	if CurrentModel == nil then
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
	local cam = Workspace.CurrentCamera
	if cam == nil then
		return
	end
	local startPos = cam.CFrame.Position
		+ cam.CFrame.RightVector * 0.65
		- cam.CFrame.UpVector * 0.45
		+ cam.CFrame.LookVector * 1.4
	if CurrentModel ~= nil then
		local mPos = WeaponModels.GetMuzzleWorldPosition(CurrentModel)
		if mPos ~= nil then
			startPos = mPos
		end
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
		AudioFX.Play("Elimination")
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

	RunService.RenderStepped:Connect(function(dt: number)
		local cam = Workspace.CurrentCamera
		if cam == nil or CurrentModel == nil then
			return
		end

		local char = LocalPlayer.Character
		local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
		local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
		local speed = if hrp ~= nil and hrp:IsA("BasePart")
			then Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude
			else 0
		local grounded = hum ~= nil and hum.FloorMaterial ~= Enum.Material.Air

		local delta = UserInputService:GetMouseDelta()
		local anim = ViewmodelAnimator.Step({
			dt = dt,
			moveSpeed = speed,
			isGrounded = grounded,
			isSliding = IsSlidingNow,
			isAds = IsAds,
			mouseDeltaX = delta.X,
			mouseDeltaY = delta.Y,
			bowCharge = BowChargeRatio,
			isSpinningUp = IsSpinningUp,
			weaponId = CurrentWeaponId,
		})

		-- Smooth differential camera recoil kick + subtle tactical slide roll
		local prevCamPitch = CamRecoilCurrent
		CamRecoilTarget += (0 - CamRecoilTarget) * math.min(1, dt * 11)
		CamRecoilCurrent += (CamRecoilTarget - CamRecoilCurrent) * math.min(1, dt * 24)
		local deltaPitch = CamRecoilCurrent - prevCamPitch

		local prevRoll = CamRollCurrent
		CamRollCurrent += (anim.cameraRollRad - CamRollCurrent) * math.min(1, dt * 14)
		local deltaRoll = CamRollCurrent - prevRoll

		if math.abs(deltaPitch) > 1e-5 or math.abs(deltaRoll) > 1e-5 then
			cam.CFrame = cam.CFrame * CFrame.Angles(deltaPitch, 0, deltaRoll)
		end

		local targetCf = cam.CFrame * anim.rootOffset
		-- Analytical 2-bone elbow IK follows moving AnimMag / AnimPump / AnimString / AnimBolt!
		local leftHandDelta: CFrame? = anim.subPartDeltas.AnimMag
			or anim.subPartDeltas.AnimPump
			or anim.subPartDeltas.AnimString
			or anim.subPartDeltas.AnimBolt
		WeaponModels.UpdateFirstPersonArms(CurrentModel, leftHandDelta, nil)
		WeaponModels.SetCFrame(CurrentModel, targetCf, anim.subPartDeltas)
	end)
end

return ViewmodelController
