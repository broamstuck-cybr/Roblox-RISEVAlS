--!strict

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatMath = require(Shared:WaitForChild("CombatMath"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SkinsWrapsConfig = require(Shared:WaitForChild("SkinsWrapsConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local DataService = require(script.Parent.DataService)
local RollbackService = require(script.Parent.RollbackService)

export type PlayerCombatState = {
	equippedSlot: WeaponConfig.WeaponSlot,
	forcedWeaponId: string?,
	cooldownMultiplier: number,
	ammo: { [string]: { mag: number, reserve: number } },
	lastFireTime: number,
	burstRemaining: number,
	reloadingUntil: number,
	deflectUntil: number,
	shieldRaised: boolean,
	shieldHp: number,
	abilityReadyAt: { [string]: number },
	rateCount: number,
	rateWindowStart: number,
}

type SolarZoneRecord = {
	owner: Player,
	pos: Vector3,
	radius: number,
	expiresAt: number,
	part: BasePart,
	weapon: WeaponConfig.WeaponDef,
}

local CombatService = {}
local States: { [Player]: PlayerCombatState } = {}
local ActiveSolarZones: { SolarZoneRecord } = {}
local OnEliminationCallback: ((attacker: Player, victim: Player?, victimName: string, weaponId: string, isHeadshot: boolean) -> ())? = nil
local CanDamagePlayersCallback: ((attacker: Player, victim: Player) -> boolean)? = nil
local Started = false

local function isFiniteNumber(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v) < math.huge
end

local function isFiniteVector3(v: unknown): boolean
	if typeof(v) ~= "Vector3" then
		return false
	end
	return v.X == v.X
		and v.Y == v.Y
		and v.Z == v.Z
		and math.abs(v.X) < 1e6
		and math.abs(v.Y) < 1e6
		and math.abs(v.Z) < 1e6
end

local function toVec3(v: Vector3): CombatMath.Vec3Like
	return { X = v.X, Y = v.Y, Z = v.Z }
end

local function checkRateLimit(st: PlayerCombatState, now: number): boolean
	if now - st.rateWindowStart >= 1.0 then
		st.rateWindowStart = now
		st.rateCount = 1
		return true
	end
	st.rateCount += 1
	return st.rateCount <= GameConfig.remoteRateLimitPerSec
end

function CombatService.SetCallbacks(
	onElim: (attacker: Player, victim: Player?, victimName: string, weaponId: string, isHeadshot: boolean) -> (),
	canDamage: (attacker: Player, victim: Player) -> boolean
)
	OnEliminationCallback = onElim
	CanDamagePlayersCallback = canDamage
end

function CombatService.SetMatchModifiers(player: Player, forcedWeaponId: string?, cooldownMultiplier: number?)
	local st = States[player]
	if st == nil then
		return
	end
	st.forcedWeaponId = forcedWeaponId
	st.cooldownMultiplier = cooldownMultiplier or 1.0
	if forcedWeaponId ~= nil then
		local def = WeaponConfig.Get(forcedWeaponId)
		if def ~= nil then
			st.ammo[def.id] = { mag = def.magSize, reserve = def.reserveAmmo }
			st.equippedSlot = def.slot
			st.reloadingUntil = 0
		end
	end
end

function CombatService.ResetLoadoutAmmo(player: Player)
	local profile = DataService.Get(player)
	if profile == nil then
		return
	end
	local ammo: { [string]: { mag: number, reserve: number } } = {}
	for _, w in WeaponConfig.ListAll() do
		ammo[w.id] = { mag = w.magSize, reserve = w.reserveAmmo }
	end
	local shieldDef = WeaponConfig.Get("aegis_shield")
	local maxShield = if shieldDef ~= nil then shieldDef.shieldMaxHp else 500
	local existing = States[player]

	States[player] = {
		equippedSlot = "Primary",
		forcedWeaponId = if existing ~= nil then existing.forcedWeaponId else nil,
		cooldownMultiplier = if existing ~= nil then existing.cooldownMultiplier else 1.0,
		ammo = ammo,
		lastFireTime = 0,
		burstRemaining = 0,
		reloadingUntil = 0,
		deflectUntil = 0,
		shieldRaised = false,
		shieldHp = maxShield,
		abilityReadyAt = {},
		rateCount = 0,
		rateWindowStart = os.clock(),
	}
end

function CombatService.GetEquippedWeapon(player: Player): WeaponConfig.WeaponDef?
	local st = States[player]
	local profile = DataService.Get(player)
	if st == nil or profile == nil then
		return nil
	end
	if st.forcedWeaponId ~= nil then
		return WeaponConfig.Get(st.forcedWeaponId)
	end
	local wid = if st.equippedSlot == "Primary"
		then profile.loadout.Primary
		elseif st.equippedSlot == "Secondary" then profile.loadout.Secondary
		elseif st.equippedSlot == "Melee" then profile.loadout.Melee
		else profile.loadout.Utility
	return WeaponConfig.Get(wid)
end

local function spawnHoloFinisher(pos: Vector3, finisherId: string, fallbackAccent: Color3)
	-- Bloodless VNG-safe elimination VFX matching player's equipped Finisher
	local fin = SkinsWrapsConfig.GetFinisher(finisherId)
	local accent = if fin ~= nil
		then Color3.fromRGB(fin.accentRgb[1], fin.accentRgb[2], fin.accentRgb[3])
		else fallbackAccent

	if finisherId == "prism_ring" then
		local ring = Instance.new("Part")
		ring.Name = "HoloPrismRing"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.4, 8.5, 8.5)
		ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		ring.Color = accent
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.25
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.Parent = Workspace
		Debris:AddItem(ring, 0.55)
	elseif finisherId == "solar_nova" then
		local core = Instance.new("Part")
		core.Name = "HoloSolarNova"
		core.Shape = Enum.PartType.Ball
		core.Size = Vector3.new(5.5, 5.5, 5.5)
		core.CFrame = CFrame.new(pos)
		core.Color = accent
		core.Material = Enum.Material.Neon
		core.Transparency = 0.3
		core.Anchored = true
		core.CanCollide = false
		core.CanQuery = false
		core.Parent = Workspace
		Debris:AddItem(core, 0.45)
	end

	local count = if finisherId == "pixel_burst" then 14 else 10
	local pieceSize = if finisherId == "pixel_burst" then 0.38 else 0.55
	for _ = 1, count do
		local cube = Instance.new("Part")
		cube.Name = "HoloCube"
		cube.Size = Vector3.new(pieceSize, pieceSize, pieceSize)
		cube.CFrame = CFrame.new(
			pos + Vector3.new(math.random(-15, 15) * 0.1, math.random(-10, 20) * 0.1, math.random(-15, 15) * 0.1)
		)
		cube.Color = accent
		cube.Material = Enum.Material.Neon
		cube.CanCollide = false
		cube.CanQuery = false
		cube.Anchored = false
		cube.AssemblyLinearVelocity = Vector3.new(math.random(-24, 24), math.random(14, 32), math.random(-24, 24))
		cube.Parent = Workspace
		Debris:AddItem(cube, 0.65)
	end
end

local function applyDamageToModel(
	attacker: Player,
	targetModel: Model,
	damage: number,
	isHeadshot: boolean,
	isBackstab: boolean,
	weapon: WeaponConfig.WeaponDef,
	hitPos: Vector3,
	incomingDir: Vector3?
)
	local hum = targetModel:FindFirstChildOfClass("Humanoid")
	if hum == nil or hum.Health <= 0 then
		return
	end

	local finalDamage = damage
	local victimPlayer = Players:GetPlayerFromCharacter(targetModel)
	if victimPlayer ~= nil then
		if victimPlayer == attacker then
			return
		end
		if CanDamagePlayersCallback ~= nil and not CanDamagePlayersCallback(attacker, victimPlayer) then
			return
		end

		local vst = States[victimPlayer]
		local vProf = DataService.Get(victimPlayer)
		local vRoot = targetModel:FindFirstChild("HumanoidRootPart")

		-- 1. Check Aero-Katana Deflect (reflects ballistic bullets back at shooter!)
		if vst ~= nil and os.clock() < vst.deflectUntil and not weapon.bypassDeflect then
			Remotes.Get("HitFeedback"):FireClient(attacker, {
				deflected = true,
				damage = 0,
				headshot = false,
				pos = hitPos,
			})
			Remotes.Get("HitFeedback"):FireClient(victimPlayer, {
				deflected = true,
				damage = 0,
				headshot = false,
				pos = hitPos,
			})
			-- Reflect damage cleanly onto attacker if attacker is alive
			local aChar = attacker.Character
			local aHum = if aChar ~= nil then aChar:FindFirstChildOfClass("Humanoid") else nil
			if aHum ~= nil and aHum.Health > 0 then
				aHum:TakeDamage(math.min(finalDamage, 75))
			end
			return
		end

		-- 2. Check Aegis-Shield directional mitigation (front when held, passive rear when stowed)
		if vst ~= nil and vProf ~= nil and not weapon.bypassShield and vRoot ~= nil and vRoot:IsA("BasePart") and incomingDir ~= nil then
			local hasShieldInLoadout = vProf.loadout.Melee == "aegis_shield"
			local isHoldingShield = vst.equippedSlot == "Melee" and hasShieldInLoadout
			if isHoldingShield and vst.shieldHp > 0 then
				local mitigated, blocked = CombatMath.ComputeShieldMitigation(
					finalDamage,
					toVec3(incomingDir),
					toVec3(vRoot.CFrame.LookVector),
					true,
					GameConfig.shieldBlockReduction,
					GameConfig.shieldFrontDotThreshold
				)
				if blocked then
					local absorbed = finalDamage - mitigated
					vst.shieldHp = math.max(0, vst.shieldHp - absorbed)
					finalDamage = mitigated
					Remotes.Get("HitFeedback"):FireClient(attacker, {
						blocked = true,
						damage = finalDamage,
						headshot = false,
						pos = hitPos,
					})
					Remotes.Get("HitFeedback"):FireClient(victimPlayer, {
						blocked = true,
						damage = finalDamage,
						headshot = false,
						pos = hitPos,
					})
					if finalDamage <= 0 then
						return
					end
				end
			elseif hasShieldInLoadout and not isHoldingShield and vst.shieldHp > 0 then
				-- Passive rear coverage while stowed on back
				local mitigated, blocked = CombatMath.ComputeShieldMitigation(
					finalDamage,
					toVec3(incomingDir),
					toVec3(-vRoot.CFrame.LookVector),
					true,
					0.65,
					GameConfig.shieldFrontDotThreshold
				)
				if blocked then
					vst.shieldHp = math.max(0, vst.shieldHp - (finalDamage - mitigated))
					finalDamage = mitigated
				end
			end
		end
	elseif targetModel:GetAttribute("IsPracticeBot") ~= true then
		return
	end

	local prevHp = hum.Health
	hum:TakeDamage(finalDamage)
	local eliminated = prevHp > 0 and hum.Health <= 0

	Remotes.Get("HitFeedback"):FireClient(attacker, {
		damage = finalDamage,
		headshot = isHeadshot,
		backstab = isBackstab,
		eliminated = eliminated,
		pos = hitPos,
		weaponId = weapon.id,
	})

	if eliminated then
		local aProf = DataService.Get(attacker)
		local finisherId = if aProf ~= nil then aProf.equippedFinisher else "holo_shatter"
		local accent = Color3.fromRGB(weapon.accentColor[1], weapon.accentColor[2], weapon.accentColor[3])
		spawnHoloFinisher(hitPos, finisherId, accent)

		Remotes.Get("EliminationEffect"):FireAllClients({
			attacker = attacker.Name,
			victim = if victimPlayer ~= nil then victimPlayer.Name else targetModel.Name,
			weaponId = weapon.id,
			finisherId = finisherId,
			headshot = isHeadshot,
			backstab = isBackstab,
			pos = hitPos,
		})

		if targetModel:GetAttribute("IsPracticeBot") == true then
			if targetModel:GetAttribute("IsDuelBot") ~= true then
				DataService.AddTaskProgress(attacker, "RangeBots", 1)
				DataService.AddTaskProgress(attacker, "RangeVisit", 1)
				task.delay(2.0, function()
					if targetModel.Parent ~= nil and hum.Parent ~= nil then
						hum.Health = GameConfig.maxHp
					end
				end)
			end
		end

		DataService.AddTaskProgress(attacker, "Eliminations", 1)
		if isHeadshot then
			DataService.AddTaskProgress(attacker, "Headshots", 1)
		end
		DataService.RecordWeaponElim(attacker, weapon.id)

		if OnEliminationCallback ~= nil then
			OnEliminationCallback(
				attacker,
				victimPlayer,
				if victimPlayer ~= nil then victimPlayer.Name else targetModel.Name,
				weapon.id,
				isHeadshot
			)
		end
	end
end

local function triggerCanisterExplosion(attacker: Player, canisterModel: Model, weapon: WeaponConfig.WeaponDef)
	local primary = canisterModel.PrimaryPart or canisterModel:FindFirstChildWhichIsA("BasePart")
	if primary == nil then
		return
	end
	local pos = primary.Position
	local dmgAttr = canisterModel:GetAttribute("ExplosionDamage")
	local radAttr = canisterModel:GetAttribute("ExplosionRadius")
	local maxDmg = if typeof(dmgAttr) == "number" then dmgAttr else 75
	local radius = if typeof(radAttr) == "number" then radAttr else 16

	for _, desc in canisterModel:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Transparency = 1
			desc.CanCollide = false
			desc.CanQuery = false
		end
	end

	spawnHoloFinisher(pos, "solar_nova", Color3.fromRGB(255, 152, 32))
	Remotes.Get("CombatVfx"):FireAllClients({ kind = "Explosion", pos = pos, radius = radius, color = { 255, 152, 32 } })

	local fakeStats: CombatMath.CombatWeaponStats = {
		damage = maxDmg,
		minDamage = 15,
		headshotMultiplier = 1,
		fireInterval = 1,
		dropoffStart = 4,
		dropoffEnd = radius,
		pellets = 1,
		allowMobileAutoShoot = false,
	}

	for _, p in Players:GetPlayers() do
		local c = p.Character
		local hrp = if c ~= nil then c:FindFirstChild("HumanoidRootPart") else nil
		if c ~= nil and hrp ~= nil and hrp:IsA("BasePart") then
			local d = (hrp.Position - pos).Magnitude
			if d <= radius then
				local dmg = CombatMath.ComputeAoEDamage(fakeStats, d)
				if dmg > 0 then
					applyDamageToModel(attacker, c, dmg, false, false, weapon, hrp.Position, nil)
				end
			end
		end
	end
end

local function damageCanisterIfHit(attacker: Player, hitPart: BasePart, dmg: number, weapon: WeaponConfig.WeaponDef): boolean
	local model = hitPart:FindFirstAncestorOfClass("Model")
	if model == nil or not CollectionService:HasTag(model, "ExplosiveCanister") then
		return false
	end
	local hpVal = model:GetAttribute("Health")
	if typeof(hpVal) ~= "number" or hpVal <= 0 then
		return true
	end
	local nextHp = hpVal - dmg
	model:SetAttribute("Health", math.max(0, nextHp))
	if nextHp <= 0 then
		triggerCanisterExplosion(attacker, model, weapon)
	end
	return true
end

local function handleFire(player: Player, rawPayload: unknown)
	if typeof(rawPayload) ~= "table" then
		return
	end
	local payload = rawPayload :: { [string]: unknown }
	local st = States[player]
	local weapon = CombatService.GetEquippedWeapon(player)
	if st == nil or weapon == nil then
		return
	end
	local now = os.clock()
	if not checkRateLimit(st, now) then
		return
	end
	if
		weapon.fireMode ~= "Auto"
		and weapon.fireMode ~= "Burst"
		and weapon.fireMode ~= "Semi"
		and weapon.fireMode ~= "Shotgun"
		and weapon.fireMode ~= "Beam"
	then
		return
	end

	if now < st.reloadingUntil then
		return
	end

	local isFanShot = payload.fanShot == true and weapon.ability == "FanShot"
	local effectiveInterval = weapon.fireInterval
	if isFanShot then
		effectiveInterval = weapon.abilityCooldown
	elseif weapon.fireMode == "Burst" and st.burstRemaining > 0 then
		effectiveInterval = weapon.burstDelay
	end

	if not CombatMath.ValidateFireTiming(st.lastFireTime, now, effectiveInterval, GameConfig.fireRateToleranceSec) then
		return
	end

	local isInfinite = weapon.magSize <= 0
	local ammoBox = st.ammo[weapon.id]
	if not isInfinite and (ammoBox == nil or ammoBox.mag <= 0) then
		return
	end

	local originRaw = payload.origin
	local directionRaw = payload.direction
	local tsRaw = payload.timestamp
	local clientTime = if isFiniteNumber(tsRaw) then tsRaw :: number else Workspace:GetServerTimeNow()
	if not isFiniteVector3(originRaw) or not isFiniteVector3(directionRaw) then
		return
	end
	local origin = originRaw :: Vector3
	local direction = directionRaw :: Vector3
	local dirMag = direction.Magnitude
	if dirMag ~= dirMag or dirMag < 0.01 or dirMag >= 1e6 then
		return
	end

	local char = player.Character
	local head = if char ~= nil then char:FindFirstChild("Head") else nil
	if char == nil or head == nil or not head:IsA("BasePart") then
		return
	end

	if not CombatMath.ValidateOriginDistance((origin - head.Position).Magnitude, GameConfig.maxOriginOffsetStuds) then
		return
	end

	local unitDir = direction.Unit
	local lookDot = unitDir:Dot(head.CFrame.LookVector)
	if not CombatMath.ValidateLookAlignment(lookDot, GameConfig.maxLookAngleDot) then
		local horizHead = Vector3.new(head.CFrame.LookVector.X, 0, head.CFrame.LookVector.Z)
		local horizShot = Vector3.new(unitDir.X, 0, unitDir.Z)
		if horizHead.Magnitude > 0.01 and horizShot.Magnitude > 0.01 then
			if not CombatMath.ValidateLookAlignment(horizHead.Unit:Dot(horizShot.Unit), GameConfig.maxLookAngleDot) then
				return
			end
		end
	end

	st.lastFireTime = now
	if weapon.fireMode == "Burst" then
		if st.burstRemaining <= 0 then
			st.burstRemaining = math.max(0, weapon.burstCount - 1)
		else
			st.burstRemaining -= 1
		end
	else
		st.burstRemaining = 0
	end

	if not isInfinite and ammoBox ~= nil then
		ammoBox.mag -= 1
	end

	local pellets = math.max(1, weapon.pellets)
	local spreadRad = math.rad(if payload.isAds == true then weapon.adsSpreadDeg else weapon.spreadDeg)
	local exclude: { Instance } = { char }
	local lastEndPos = origin + unitDir * math.min(weapon.rangeStuds, 200)

	for _ = 1, pellets do
		local rayDir = unitDir
		if spreadRad > 0 then
			local rx = (math.random() - 0.5) * 2 * spreadRad
			local ry = (math.random() - 0.5) * 2 * spreadRad
			rayDir = (CFrame.lookAt(Vector3.zero, unitDir) * CFrame.Angles(rx, ry, 0)).LookVector
		end

		local res = RollbackService.RaycastRewound(player, origin, rayDir * weapon.rangeStuds, clientTime, exclude)
		if res ~= nil then
			lastEndPos = res.Position
			local hitPart = res.Instance
			local dist = (res.Position - origin).Magnitude
			if hitPart:IsA("BasePart") and damageCanisterIfHit(player, hitPart, weapon.damage, weapon) then
				continue
			end
			local targetModel = hitPart:FindFirstAncestorOfClass("Model")
			if targetModel ~= nil and targetModel:FindFirstChildOfClass("Humanoid") ~= nil then
				local isHead = hitPart.Name == "Head" or hitPart.Name == "Visor"
				local dmg = CombatMath.ComputeFalloffDamage(weapon, dist, isHead)
				applyDamageToModel(player, targetModel, dmg, isHead, false, weapon, res.Position, rayDir)
			end
		end
	end

	if weapon.fireMode == "Beam" then
		Remotes.Get("CombatVfx"):FireAllClients({
			kind = "Beam",
			startPos = origin,
			endPos = lastEndPos,
			color = weapon.accentColor,
		})
	end
end

local function handleReload(player: Player)
	local st = States[player]
	local weapon = CombatService.GetEquippedWeapon(player)
	if st == nil or weapon == nil or weapon.magSize <= 0 then
		return
	end
	local ammoBox = st.ammo[weapon.id]
	if ammoBox == nil or ammoBox.mag >= weapon.magSize or ammoBox.reserve <= 0 then
		return
	end
	local now = os.clock()
	if now < st.reloadingUntil then
		return
	end
	local dur = if ammoBox.mag == 0 then weapon.emptyReloadTime else weapon.reloadTime
	st.reloadingUntil = now + dur
	local wid = weapon.id
	local magSize = weapon.magSize
	task.delay(dur, function()
		local cur = States[player]
		if cur == nil then
			return
		end
		local box = cur.ammo[wid]
		if box == nil then
			return
		end
		local needed = magSize - box.mag
		local taken = math.min(needed, box.reserve)
		box.mag += taken
		box.reserve -= taken
	end)
end

local function handleMelee(player: Player, rawPayload: unknown)
	if typeof(rawPayload) ~= "table" then
		return
	end
	local payload = rawPayload :: { [string]: unknown }
	local st = States[player]
	local profile = DataService.Get(player)
	if st == nil or profile == nil then
		return
	end
	local now = os.clock()
	if not checkRateLimit(st, now) then
		return
	end

	local forcedDef = if st.forcedWeaponId ~= nil then WeaponConfig.Get(st.forcedWeaponId) else nil
	local meleeDef = if forcedDef ~= nil and forcedDef.slot == "Melee" then forcedDef else WeaponConfig.Get(profile.loadout.Melee)
	if meleeDef == nil then
		return
	end

	local mode = payload.mode
	if mode == "Ability" then
		local readyAt = st.abilityReadyAt[meleeDef.id] or 0
		if now < readyAt then
			return
		end
		local cd = meleeDef.abilityCooldown * st.cooldownMultiplier
		st.abilityReadyAt[meleeDef.id] = now + cd

		if meleeDef.ability == "Deflect" then
			st.deflectUntil = now + meleeDef.abilityDuration
			local c = player.Character
			local hrp = if c ~= nil then c:FindFirstChild("HumanoidRootPart") else nil
			if hrp ~= nil and hrp:IsA("BasePart") then
				Remotes.Get("CombatVfx"):FireAllClients({ kind = "Deflect", pos = hrp.Position, color = meleeDef.accentColor })
			end
			return
		elseif meleeDef.ability == "Dash" then
			DataService.AddTaskProgress(player, "Dashes", 1)
			return
		elseif meleeDef.ability == "FrontShield" then
			st.shieldRaised = true
			return
		elseif meleeDef.ability == "Backstab" then
			-- Heavy backstab lunge strike (150 damage on rear arc!)
			local char = player.Character
			local head = if char ~= nil then char:FindFirstChild("Head") else nil
			if char == nil or head == nil or not head:IsA("BasePart") then
				return
			end
			local dirRaw = payload.direction
			local dir = if isFiniteVector3(dirRaw) and (dirRaw :: Vector3).Magnitude >= 0.01
				then (dirRaw :: Vector3).Unit
				else head.CFrame.LookVector
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { char }
			local res = Workspace:Raycast(head.Position, dir * meleeDef.rangeStuds, params)
			if res ~= nil then
				local model = res.Instance:FindFirstAncestorOfClass("Model")
				local vRoot = if model ~= nil then model:FindFirstChild("HumanoidRootPart") else nil
				if model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil then
					local dmg = meleeDef.damage
					local isBackstab = false
					if vRoot ~= nil and vRoot:IsA("BasePart") then
						dmg, isBackstab = CombatMath.ComputeBackstabDamage(
							meleeDef,
							meleeDef.damage,
							toVec3(dir),
							toVec3(vRoot.CFrame.LookVector),
							GameConfig.backstabDotThreshold
						)
					end
					applyDamageToModel(player, model, dmg, false, isBackstab, meleeDef, res.Position, dir)
				end
			end
			return
		end
		return
	end

	-- Standard melee slash / shield bash
	if not CombatMath.ValidateFireTiming(st.lastFireTime, now, meleeDef, GameConfig.fireRateToleranceSec) then
		return
	end
	st.lastFireTime = now

	local char = player.Character
	local head = if char ~= nil then char:FindFirstChild("Head") else nil
	if char == nil or head == nil or not head:IsA("BasePart") then
		return
	end
	local dirRaw = payload.direction
	local dir = if isFiniteVector3(dirRaw) and (dirRaw :: Vector3).Magnitude >= 0.01
		then (dirRaw :: Vector3).Unit
		else head.CFrame.LookVector
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local res = Workspace:Raycast(head.Position, dir * meleeDef.rangeStuds, params)
	if res ~= nil then
		if res.Instance:IsA("BasePart") and damageCanisterIfHit(player, res.Instance, meleeDef.damage, meleeDef) then
			return
		end
		local model = res.Instance:FindFirstAncestorOfClass("Model")
		if model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil then
			local isHead = res.Instance.Name == "Head"
			local dmg = CombatMath.ComputeFalloffDamage(meleeDef, res.Distance, isHead)
			if meleeDef.knockback > 0 then
				local vRoot = model:FindFirstChild("HumanoidRootPart")
				if vRoot ~= nil and vRoot:IsA("BasePart") and not vRoot.Anchored then
					vRoot.AssemblyLinearVelocity = vRoot.AssemblyLinearVelocity + dir * meleeDef.knockback + Vector3.new(0, 18, 0)
				end
			end
			applyDamageToModel(player, model, dmg, isHead, false, meleeDef, res.Position, dir)
		end
	end
end

local function extinguishSolarZonesNear(pos: Vector3, radius: number)
	for i = #ActiveSolarZones, 1, -1 do
		local zone = ActiveSolarZones[i]
		if (zone.pos - pos).Magnitude <= (radius + zone.radius) then
			if zone.part.Parent ~= nil then
				zone.part:Destroy()
			end
			table.remove(ActiveSolarZones, i)
		end
	end
end

local function handleThrowUtility(player: Player, rawPayload: unknown)
	if typeof(rawPayload) ~= "table" then
		return
	end
	local payload = rawPayload :: { [string]: unknown }
	local st = States[player]
	local profile = DataService.Get(player)
	if st == nil or profile == nil then
		return
	end
	local now = os.clock()
	if not checkRateLimit(st, now) then
		return
	end

	local forcedDef = if st.forcedWeaponId ~= nil then WeaponConfig.Get(st.forcedWeaponId) else nil
	local utilDef = if forcedDef ~= nil and forcedDef.slot == "Utility" then forcedDef else WeaponConfig.Get(profile.loadout.Utility)
	if utilDef == nil then
		return
	end

	local char = player.Character
	local head = if char ~= nil then char:FindFirstChild("Head") else nil
	if char == nil or head == nil or not head:IsA("BasePart") then
		return
	end

	local dirRaw = payload.direction
	local dir = if isFiniteVector3(dirRaw) and (dirRaw :: Vector3).Magnitude >= 0.01
		then (dirRaw :: Vector3).Unit
		else head.CFrame.LookVector

	-- Grapple-Hook: cooldown-based tether (walls zip player; enemies pulled & micro-stunned)
	if utilDef.ability == "GrappleHook" then
		local readyAt = st.abilityReadyAt[utilDef.id] or 0
		if now < readyAt then
			return
		end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { char }
		local res = Workspace:Raycast(head.Position, dir * utilDef.rangeStuds, rp)
		if res == nil then
			st.abilityReadyAt[utilDef.id] = now + utilDef.missCooldown * st.cooldownMultiplier
			return
		end
		st.abilityReadyAt[utilDef.id] = now + utilDef.abilityCooldown * st.cooldownMultiplier
		Remotes.Get("CombatVfx"):FireAllClients({
			kind = "Grapple",
			startPos = head.Position,
			endPos = res.Position,
			color = utilDef.accentColor,
		})

		local targetModel = res.Instance:FindFirstAncestorOfClass("Model")
		local targetHum = if targetModel ~= nil then targetModel:FindFirstChildOfClass("Humanoid") else nil
		local targetRoot = if targetModel ~= nil then targetModel:FindFirstChild("HumanoidRootPart") else nil
		if targetModel ~= nil and targetHum ~= nil and targetRoot ~= nil and targetRoot:IsA("BasePart") then
			local victimPlayer = Players:GetPlayerFromCharacter(targetModel)
			if victimPlayer ~= nil and CanDamagePlayersCallback ~= nil and not CanDamagePlayersCallback(player, victimPlayer) then
				return
			end
			if not targetRoot.Anchored then
				local pullDir = (head.Position - targetRoot.Position)
				if pullDir.Magnitude > 0.1 then
					targetRoot.AssemblyLinearVelocity = pullDir.Unit * utilDef.enemyPullSpeed + Vector3.new(0, 14, 0)
				end
			end
			local prevSpeed = targetHum.WalkSpeed
			targetHum.WalkSpeed = 4
			task.delay(utilDef.abilityDuration, function()
				if targetHum.Parent ~= nil and targetHum.Health > 0 then
					targetHum.WalkSpeed = prevSpeed
				end
			end)
		else
			Remotes.Get("GrappleImpulse"):FireClient(player, res.Position, utilDef.pullSpeed)
		end
		return
	end

	local ammoBox = st.ammo[utilDef.id]
	if ammoBox == nil or ammoBox.mag <= 0 then
		return
	end
	ammoBox.mag -= 1

	if utilDef.id == "pulse_orb" then
		DataService.AddTaskProgress(player, "OrbThrows", 1)
	end

	local proj = Instance.new("Part")
	proj.Name = `RISEVALS_{utilDef.id}`
	proj.Shape = Enum.PartType.Ball
	proj.Size = Vector3.new(0.85, 0.85, 0.85)
	proj.Color = Color3.fromRGB(utilDef.accentColor[1], utilDef.accentColor[2], utilDef.accentColor[3])
	proj.Material = Enum.Material.Neon
	proj.CFrame = CFrame.new(head.Position + dir * 2.4)
	proj.CanCollide = true
	proj.AssemblyLinearVelocity = dir * 92 + Vector3.new(0, 18, 0)
	proj.Parent = Workspace
	if proj:CanSetNetworkOwnership() then
		proj:SetNetworkOwner(nil)
	end

	local cookRaw = payload.cookSec
	local cookSec = if isFiniteNumber(cookRaw) then math.clamp(cookRaw :: number, 0, 1.6) else 0
	local fuseTime = if utilDef.ability == "ImpulseFrag"
		then math.max(0.25, utilDef.abilityDuration - cookSec)
		elseif utilDef.ability == "SolarZone" then 0.9
		else 0.85

	task.delay(fuseTime, function()
		if proj.Parent == nil then
			return
		end
		local detPos = proj.Position
		proj:Destroy()

		if utilDef.ability == "SmokeScreen" then
			-- Extinguish any active Solar-Pool zones on contact (exact Wiki counter-play)
			extinguishSolarZonesNear(detPos, utilDef.dropoffEnd)
			local dome = Instance.new("Part")
			dome.Name = "PrismSmokeDome"
			dome.Shape = Enum.PartType.Ball
			dome.Size = Vector3.new(utilDef.dropoffEnd * 2, utilDef.dropoffEnd * 2, utilDef.dropoffEnd * 2)
			dome.CFrame = CFrame.new(detPos)
			dome.Anchored = true
			dome.CanCollide = false
			dome.CanQuery = true
			dome.Color = Color3.fromRGB(224, 232, 244)
			dome.Material = Enum.Material.SmoothPlastic
			dome.Transparency = 0.08
			dome.Parent = Workspace
			Debris:AddItem(dome, utilDef.abilityDuration)
			return
		end

		if utilDef.ability == "SolarZone" then
			-- Bloodless VNG-safe Holo-Thermal hazard emitter (10 splash + 25 DPS for 7s + afterburn)
			local disk = Instance.new("Part")
			disk.Name = "SolarPoolZone"
			disk.Shape = Enum.PartType.Cylinder
			disk.Size = Vector3.new(0.45, utilDef.dropoffEnd * 2, utilDef.dropoffEnd * 2)
			disk.CFrame = CFrame.new(detPos) * CFrame.Angles(0, 0, math.rad(90))
			disk.Anchored = true
			disk.CanCollide = false
			disk.CanQuery = false
			disk.Color = Color3.fromRGB(255, 152, 32)
			disk.Material = Enum.Material.Neon
			disk.Transparency = 0.35
			disk.Parent = Workspace

			local rec: SolarZoneRecord = {
				owner = player,
				pos = detPos,
				radius = utilDef.dropoffEnd,
				expiresAt = os.clock() + utilDef.abilityDuration,
				part = disk,
				weapon = utilDef,
			}
			table.insert(ActiveSolarZones, rec)

			-- Impact splash damage (10)
			for _, tp in Players:GetPlayers() do
				local tc = tp.Character
				local hrp = if tc ~= nil then tc:FindFirstChild("HumanoidRootPart") else nil
				if tc ~= nil and hrp ~= nil and hrp:IsA("BasePart") and (hrp.Position - detPos).Magnitude <= utilDef.dropoffEnd then
					applyDamageToModel(player, tc, utilDef.splashDamage, false, false, utilDef, hrp.Position, nil)
				end
			end
			return
		end

		-- Pulse-Orb kinetic impulse blast (75 AoE + Grenade Boost for self)
		spawnHoloFinisher(detPos, "holo_shatter", Color3.fromRGB(0, 229, 255))
		Remotes.Get("CombatVfx"):FireAllClients({ kind = "Explosion", pos = detPos, radius = utilDef.dropoffEnd, color = utilDef.accentColor })

		for _, targetPlayer in Players:GetPlayers() do
			local tc = targetPlayer.Character
			local hrp = if tc ~= nil then tc:FindFirstChild("HumanoidRootPart") else nil
			if tc ~= nil and hrp ~= nil and hrp:IsA("BasePart") then
				local d = (hrp.Position - detPos).Magnitude
				if d <= utilDef.dropoffEnd then
					if targetPlayer == player then
						local push = hrp.Position - detPos
						local pushDir = if push.Magnitude > 0.1 then push.Unit else Vector3.new(0, 1, 0)
						hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity + pushDir * GameConfig.pulseOrbSelfBoost + Vector3.new(0, 28, 0)
					else
						local dmg = CombatMath.ComputeAoEDamage(utilDef, d)
						if dmg > 0 then
							applyDamageToModel(player, tc, dmg, false, false, utilDef, hrp.Position, nil)
						end
					end
				end
			end
		end

		for _, bot in CollectionService:GetTagged("PracticeBot") do
			if bot:IsA("Model") and bot.PrimaryPart ~= nil then
				local d = (bot.PrimaryPart.Position - detPos).Magnitude
				if d <= utilDef.dropoffEnd then
					local dmg = CombatMath.ComputeAoEDamage(utilDef, d)
					if dmg > 0 then
						applyDamageToModel(player, bot, dmg, false, false, utilDef, bot.PrimaryPart.Position, nil)
					end
				end
			end
		end
	end)
end

function CombatService.Init()
	-- Lifecycle hook for Service Registry
end

function CombatService.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("EquipSlot").OnServerEvent:Connect(function(player: Player, slotName: unknown)
		local st = States[player]
		if st == nil or typeof(slotName) ~= "string" then
			return
		end
		if st.forcedWeaponId ~= nil then
			return
		end
		if slotName == "Primary" or slotName == "Secondary" or slotName == "Melee" or slotName == "Utility" then
			st.equippedSlot = slotName
			st.reloadingUntil = 0
			st.shieldRaised = false
		end
	end)

	Remotes.Get("FireWeapon").OnServerEvent:Connect(handleFire)
	Remotes.Get("ReloadWeapon").OnServerEvent:Connect(handleReload)
	Remotes.Get("MeleeAction").OnServerEvent:Connect(handleMelee)
	Remotes.Get("ThrowUtility").OnServerEvent:Connect(handleThrowUtility)

	-- Periodic Solar-Pool tick (0.4s -> 10 dmg per tick = 25 DPS) + HazardWater check
	task.spawn(function()
		while true do
			local now = os.clock()
			for i = #ActiveSolarZones, 1, -1 do
				local zone = ActiveSolarZones[i]
				if now >= zone.expiresAt or zone.part.Parent == nil then
					if zone.part.Parent ~= nil then
						zone.part:Destroy()
					end
					table.remove(ActiveSolarZones, i)
				else
					local tickDmg = math.floor(zone.weapon.dps * 0.4 + 0.5)
					for _, tp in Players:GetPlayers() do
						local tc = tp.Character
						local hrp = if tc ~= nil then tc:FindFirstChild("HumanoidRootPart") else nil
						if tc ~= nil and hrp ~= nil and hrp:IsA("BasePart") then
							local flatDist = Vector3.new(hrp.Position.X - zone.pos.X, 0, hrp.Position.Z - zone.pos.Z).Magnitude
							if flatDist <= zone.radius and math.abs(hrp.Position.Y - zone.pos.Y) <= 8 then
								applyDamageToModel(zone.owner, tc, tickDmg, false, false, zone.weapon, hrp.Position, nil)
							end
						end
					end
					for _, bot in CollectionService:GetTagged("PracticeBot") do
						if bot:IsA("Model") and bot.PrimaryPart ~= nil then
							local bp = bot.PrimaryPart.Position
							local flatDist = Vector3.new(bp.X - zone.pos.X, 0, bp.Z - zone.pos.Z).Magnitude
							if flatDist <= zone.radius and math.abs(bp.Y - zone.pos.Y) <= 8 then
								applyDamageToModel(zone.owner, bot, tickDmg, false, false, zone.weapon, bp, nil)
							end
						end
					end
				end
			end

			-- Harbor Docks HazardWater instant elimination check
			local hazards = CollectionService:GetTagged("HazardWater")
			if #hazards > 0 then
				for _, p in Players:GetPlayers() do
					local c = p.Character
					local hrp = if c ~= nil then c:FindFirstChild("HumanoidRootPart") else nil
					local hum = if c ~= nil then c:FindFirstChildOfClass("Humanoid") else nil
					if c ~= nil and hrp ~= nil and hrp:IsA("BasePart") and hum ~= nil and hum.Health > 0 then
						for _, hInst in hazards do
							if hInst:IsA("BasePart") then
								local localPos = hInst.CFrame:PointToObjectSpace(hrp.Position)
								local half = hInst.Size * 0.5
								if
									math.abs(localPos.X) <= half.X
									and math.abs(localPos.Z) <= half.Z
									and math.abs(localPos.Y) <= (half.Y + 2.5)
								then
									hum.Health = 0
									break
								end
							end
						end
					end
				end
			end

			task.wait(0.4)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		States[player] = nil
	end)
end

return CombatService
