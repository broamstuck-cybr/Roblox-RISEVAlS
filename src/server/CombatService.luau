--!strict

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local CombatMath = require(Shared:WaitForChild("CombatMath"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SkinsWrapsConfig = require(Shared:WaitForChild("SkinsWrapsConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local DataService = require(script.Parent.DataService)
local PrivateServerService = require(script.Parent.PrivateServerService)
local ReplicationService = require(script.Parent.ReplicationService)
local RollbackService = require(script.Parent.RollbackService)
local TrainingService = require(script.Parent.TrainingService)

export type PlayerCombatState = {
	equippedSlot: WeaponConfig.WeaponSlot,
	forcedWeaponId: string?,
	overrideLoadout: WeaponConfig.Loadout?,
	trialLoadout: WeaponConfig.Loadout?,
	bannedWeapons: { [string]: boolean },
	cooldownMultiplier: number,
	damageMultiplier: number,
	ammo: { [string]: { mag: number, reserve: number } },
	lastFireTime: number,
	lastMeleeTime: number,
	lastSlotSwitchAt: number,
	equipReadyAt: number,
	burstRemaining: number,
	reloadingUntil: number,
	reloadToken: number,
	energyHeat: number,
	energyHeatUpdatedAt: number,
	overheatedUntil: number,
	deflectUntil: number,
	shieldRaised: boolean,
	shieldHp: number,
	abilityReadyAt: { [string]: number },
	warpAnchor: Vector3?,
	portalEntry: Vector3?,
	satchelPos: Vector3?,
	satchelPart: BasePart?,
	lavaBounceCount: number,
	lastLavaBounceAt: number,
	rateCount: number,
	rateWindowStart: number,
}

type ActiveProjectileRecord = {
	owner: Player,
	pos: Vector3,
	vel: Vector3,
	weapon: WeaponConfig.WeaponDef,
	bypassDeflect: boolean,
	redirected: boolean,
	alive: boolean,
	exclude: { Instance },
	bouncesUsed: number,
}

type SolarZoneRecord = {
	owner: Player,
	pos: Vector3,
	radius: number,
	expiresAt: number,
	part: BasePart,
	weapon: WeaponConfig.WeaponDef,
}

type TripmineRecord = {
	owner: Player,
	pos: Vector3,
	part: BasePart,
	weapon: WeaponConfig.WeaponDef,
	expiresAt: number,
}

type IncomingDamageEntry = {
	attackerName: string,
	weaponId: string,
	bodyHits: number,
	headHits: number,
	totalDamage: number,
}

local CombatService = {}
local States: { [Player]: PlayerCombatState } = {}
local IncomingDamageLog: { [Player]: { [string]: IncomingDamageEntry } } = {}
local ActiveProjectiles: { ActiveProjectileRecord } = {}
local ActiveSolarZones: { SolarZoneRecord } = {}
local ActiveTripmines: { TripmineRecord } = {}
local ActiveHoloConstructs: { BasePart } = {}

local function trackHoloConstruct(part: BasePart)
	table.insert(ActiveHoloConstructs, part)
end

function CombatService.GetActiveProjectilesCount(): number
	return #ActiveProjectiles
end

function CombatService.ClearArenaHazards()
	for i = #ActiveProjectiles, 1, -1 do
		ActiveProjectiles[i].alive = false
		table.remove(ActiveProjectiles, i)
	end
	for i = #ActiveSolarZones, 1, -1 do
		local z = ActiveSolarZones[i]
		if z.part.Parent ~= nil then
			z.part:Destroy()
		end
		table.remove(ActiveSolarZones, i)
	end
	for i = #ActiveTripmines, 1, -1 do
		local m = ActiveTripmines[i]
		if m.part.Parent ~= nil then
			m.part:Destroy()
		end
		table.remove(ActiveTripmines, i)
	end
	for i = #ActiveHoloConstructs, 1, -1 do
		local p = ActiveHoloConstructs[i]
		if p.Parent ~= nil then
			p:Destroy()
		end
		table.remove(ActiveHoloConstructs, i)
	end
	for _, st in States do
		if st.satchelPart ~= nil and st.satchelPart.Parent ~= nil then
			st.satchelPart:Destroy()
		end
		st.satchelPart = nil
		st.satchelPos = nil
		st.warpAnchor = nil
		st.portalEntry = nil
		st.shieldRaised = false
		st.deflectUntil = 0
	end
end
local OnEliminationCallback: ((attacker: Player, victim: Player?, victimName: string, weaponId: string, isHeadshot: boolean) -> ())? = nil
local CanDamagePlayersCallback: ((attacker: Player, victim: Player) -> boolean)? = nil
local OnTowerBotElimCallback: ((attacker: Player, botModel: Model, isHeadshot: boolean) -> ())? = nil
local Started = false

local function getEffectiveCooldownMult(st: PlayerCombatState): number
	if PrivateServerService.GetRules().instantCooldowns then
		return 0.05
	end
	return st.cooldownMultiplier
end

local function hasInfiniteAmmo(weapon: WeaponConfig.WeaponDef): boolean
	return weapon.magSize <= 0 or PrivateServerService.GetRules().infiniteAmmo
end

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

function CombatService.SetTowerBotElimCallback(
	onTowerElim: (attacker: Player, botModel: Model, isHeadshot: boolean) -> ()
)
	OnTowerBotElimCallback = onTowerElim
end

function CombatService.SetMatchModifiers(
	player: Player,
	forcedWeaponId: string?,
	cooldownMultiplier: number?,
	overrideLoadout: WeaponConfig.Loadout?,
	bannedWeapons: { [string]: boolean }?,
	damageMultiplier: number?
)
	local st = States[player]
	if st == nil then
		return
	end
	st.forcedWeaponId = forcedWeaponId
	st.overrideLoadout = overrideLoadout
	st.bannedWeapons = bannedWeapons or {}
	st.cooldownMultiplier = cooldownMultiplier or 1.0
	st.damageMultiplier = damageMultiplier or 1.0
	st.energyHeat = 0
	st.energyHeatUpdatedAt = os.clock()
	st.overheatedUntil = 0
	if forcedWeaponId ~= nil then
		local def = WeaponConfig.Get(forcedWeaponId)
		if def ~= nil then
			st.ammo[def.id] = { mag = def.magSize, reserve = def.reserveAmmo }
			st.equippedSlot = def.slot
			st.reloadingUntil = 0
			st.reloadToken += 1
		end
	end
	local eq = CombatService.GetEquippedWeapon(player)
	ReplicationService.SyncPlayerWeapon(player, if eq ~= nil then eq.id else nil, overrideLoadout)
end

function CombatService.SetTrainingTrialLoadout(player: Player, trialLoadout: WeaponConfig.Loadout?)
	local st = States[player]
	if st == nil then
		return
	end
	st.trialLoadout = trialLoadout
	st.reloadingUntil = 0
	st.reloadToken += 1
	if trialLoadout ~= nil then
		local ids = { trialLoadout.Primary, trialLoadout.Secondary, trialLoadout.Melee, trialLoadout.Utility }
		for _, wid in ids do
			local def = WeaponConfig.Get(wid)
			if def ~= nil then
				st.ammo[def.id] = { mag = def.magSize, reserve = def.reserveAmmo }
			end
		end
	end
	local eq = CombatService.GetEquippedWeapon(player)
	ReplicationService.SyncPlayerWeapon(player, if eq ~= nil then eq.id else nil, trialLoadout)
end

function CombatService.ResetDamageLog(player: Player)
	IncomingDamageLog[player] = {}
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
	if existing ~= nil and existing.satchelPart ~= nil and existing.satchelPart.Parent ~= nil then
		existing.satchelPart:Destroy()
	end

	States[player] = {
		-- WHY: Preserve active slot across respawns/round resets so client ActiveSlot never desyncs from server
		equippedSlot = if existing ~= nil then existing.equippedSlot else "Primary",
		forcedWeaponId = if existing ~= nil then existing.forcedWeaponId else nil,
		overrideLoadout = if existing ~= nil then existing.overrideLoadout else nil,
		trialLoadout = if existing ~= nil then existing.trialLoadout else nil,
		bannedWeapons = if existing ~= nil then existing.bannedWeapons else {},
		cooldownMultiplier = if existing ~= nil then existing.cooldownMultiplier else 1.0,
		damageMultiplier = if existing ~= nil then existing.damageMultiplier else 1.0,
		ammo = ammo,
		lastFireTime = 0,
		lastMeleeTime = 0,
		lastSlotSwitchAt = os.clock(),
		equipReadyAt = 0,
		burstRemaining = 0,
		reloadingUntil = 0,
		reloadToken = if existing ~= nil then (existing.reloadToken + 1) else 1,
		energyHeat = 0,
		energyHeatUpdatedAt = os.clock(),
		overheatedUntil = 0,
		deflectUntil = 0,
		shieldRaised = false,
		shieldHp = maxShield,
		abilityReadyAt = {},
		warpAnchor = nil,
		portalEntry = nil,
		satchelPos = nil,
		satchelPart = nil,
		lavaBounceCount = 0,
		lastLavaBounceAt = 0,
		rateCount = 0,
		rateWindowStart = os.clock(),
	}
	local eq = CombatService.GetEquippedWeapon(player)
	ReplicationService.SyncPlayerWeapon(player, if eq ~= nil then eq.id else nil, if existing ~= nil then (existing.overrideLoadout or existing.trialLoadout) else nil)
end

function CombatService.ResetMagazinesKeepSlot(player: Player)
	local st = States[player]
	if st == nil then
		CombatService.ResetLoadoutAmmo(player)
		return
	end
	for _, w in WeaponConfig.ListAll() do
		st.ammo[w.id] = { mag = w.magSize, reserve = w.reserveAmmo }
	end
	st.reloadingUntil = 0
	st.reloadToken += 1
	st.burstRemaining = 0
	st.energyHeat = 0
	st.energyHeatUpdatedAt = os.clock()
	st.overheatedUntil = 0
	st.shieldRaised = false
end

local function getActiveLoadout(player: Player, st: PlayerCombatState): WeaponConfig.Loadout
	if st.overrideLoadout ~= nil then
		return st.overrideLoadout
	end
	if st.trialLoadout ~= nil then
		return st.trialLoadout
	end
	local profile = DataService.Get(player)
	if profile ~= nil then
		return profile.loadout
	end
	return WeaponConfig.DefaultLoadout
end

function CombatService.GetEquippedWeapon(player: Player): WeaponConfig.WeaponDef?
	local st = States[player]
	if st == nil then
		return nil
	end
	if st.forcedWeaponId ~= nil then
		return WeaponConfig.Get(st.forcedWeaponId)
	end
	local loadout = getActiveLoadout(player, st)
	local wid = if st.equippedSlot == "Primary"
		then loadout.Primary
		elseif st.equippedSlot == "Secondary" then loadout.Secondary
		elseif st.equippedSlot == "Melee" then loadout.Melee
		else loadout.Utility
	if st.bannedWeapons[wid] then
		wid = if st.equippedSlot == "Primary"
			then "akv_pulse"
			elseif st.equippedSlot == "Secondary" then "volt_19"
			elseif st.equippedSlot == "Melee" then "aero_katana"
			else "pulse_orb"
	end
	return WeaponConfig.Get(wid)
end

local function spawnHoloFinisher(pos: Vector3, finisherId: string, fallbackAccent: Color3)
	-- Bloodless VNG-safe elimination VFX matching all 8 Holo-Sport Finishers
	local fin = SkinsWrapsConfig.GetFinisher(finisherId)
	local accent = if fin ~= nil
		then Color3.fromRGB(fin.accentRgb[1], fin.accentRgb[2], fin.accentRgb[3])
		else fallbackAccent

	if finisherId == "prism_ring" or finisherId == "void_warp" then
		local ring = Instance.new("Part")
		ring.Name = "HoloRingFinisher"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.45, 9.0, 9.0)
		ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		ring.Color = accent
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.25
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.Parent = Workspace
		Debris:AddItem(ring, 0.55)
	elseif finisherId == "solar_nova" or finisherId == "cryo_crystal" then
		local core = Instance.new("Part")
		core.Name = "HoloCoreFinisher"
		core.Shape = if finisherId == "cryo_crystal" then Enum.PartType.Block else Enum.PartType.Ball
		core.Size = Vector3.new(5.5, 5.5, 5.5)
		core.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(45), math.rad(45), 0)
		core.Color = accent
		core.Material = if finisherId == "cryo_crystal" then Enum.Material.Glass else Enum.Material.Neon
		core.Transparency = 0.28
		core.Anchored = true
		core.CanCollide = false
		core.CanQuery = false
		core.Parent = Workspace
		Debris:AddItem(core, 0.55)
	elseif finisherId == "thunder_arc" or finisherId == "digital_ascent" then
		local pillar = Instance.new("Part")
		pillar.Name = "HoloPillarFinisher"
		pillar.Size = Vector3.new(1.4, 24, 1.4)
		pillar.CFrame = CFrame.new(pos + Vector3.new(0, 12, 0))
		pillar.Color = accent
		pillar.Material = Enum.Material.Neon
		pillar.Transparency = 0.22
		pillar.Anchored = true
		pillar.CanCollide = false
		pillar.CanQuery = false
		pillar.Parent = Workspace
		Debris:AddItem(pillar, 0.45)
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

local function breakTileIfTagged(hitPart: BasePart): boolean
	if not CollectionService:HasTag(hitPart, "BreakableTile") then
		return false
	end
	if hitPart:GetAttribute("TileBroken") == true then
		return true
	end
	hitPart:SetAttribute("TileBroken", true)
	hitPart.Transparency = 1
	hitPart.CanCollide = false
	hitPart.CanQuery = false
	Remotes.Get("CombatVfx"):FireAllClients({
		kind = "TileBreak",
		pos = hitPart.Position,
		color = { 56, 189, 248 },
	})
	return true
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

	local attackerState = States[attacker]
	local dmgMult = if attackerState ~= nil then attackerState.damageMultiplier else 1.0
	local finalDamage = math.max(1, math.floor(damage * dmgMult + 0.5))
	local victimPlayer = Players:GetPlayerFromCharacter(targetModel)
	if victimPlayer ~= nil then
		if victimPlayer == attacker then
			return
		end
		if CanDamagePlayersCallback ~= nil and not CanDamagePlayersCallback(attacker, victimPlayer) then
			return
		end

		local vst = States[victimPlayer]
		local vRoot = targetModel:FindFirstChild("HumanoidRootPart")

		-- 1. Aero-Katana Deflect
		if vst ~= nil and os.clock() < vst.deflectUntil and not weapon.bypassDeflect then
			Remotes.Get("HitFeedback"):FireClient(attacker, { deflected = true, damage = 0, headshot = false, pos = hitPos })
			Remotes.Get("HitFeedback"):FireClient(victimPlayer, { deflected = true, damage = 0, headshot = false, pos = hitPos })
			local aChar = attacker.Character
			local aHum = if aChar ~= nil then aChar:FindFirstChildOfClass("Humanoid") else nil
			if aHum ~= nil and aHum.Health > 0 then
				aHum:TakeDamage(math.min(finalDamage, 75))
			end
			return
		end

		-- 2. Aegis-Shield directional front (requires active shieldRaised!) & passive rear protection when stowed
		if vst ~= nil and not weapon.bypassShield and vRoot ~= nil and vRoot:IsA("BasePart") and incomingDir ~= nil then
			local vLoadout = getActiveLoadout(victimPlayer, vst)
			local hasShield = vLoadout.Melee == "aegis_shield"
			local holdingShield = vst.equippedSlot == "Melee" and hasShield and vst.shieldRaised == true
			if holdingShield and vst.shieldHp > 0 then
				local mitigated, blocked = CombatMath.ComputeShieldMitigation(
					finalDamage,
					toVec3(incomingDir),
					toVec3(vRoot.CFrame.LookVector),
					true,
					GameConfig.shieldBlockReduction,
					GameConfig.shieldFrontDotThreshold
				)
				if blocked then
					vst.shieldHp = math.max(0, vst.shieldHp - (finalDamage - mitigated))
					finalDamage = mitigated
					Remotes.Get("HitFeedback"):FireClient(attacker, { blocked = true, damage = finalDamage, headshot = false, pos = hitPos })
					Remotes.Get("HitFeedback"):FireClient(victimPlayer, { blocked = true, damage = finalDamage, headshot = false, pos = hitPos })
					if finalDamage <= 0 then
						return
					end
				end
			elseif hasShield and not holdingShield and vst.shieldHp > 0 then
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

		-- CryoSlow status application (cryo_carbine)
		if weapon.ability == "CryoSlow" and weapon.slowDuration > 0 then
			Remotes.Get("StatusEffect"):FireClient(victimPlayer, {
				kind = "Slow",
				duration = weapon.slowDuration,
				amount = weapon.maxSlowPct,
			})
		end
	elseif targetModel:GetAttribute("IsTowerBot") == true then
		-- Holo-Aegis / Boss frontal mitigation (flanking or shield-piercing weapons bypass!)
		local mitAttr = targetModel:GetAttribute("FrontMitigation")
		if typeof(mitAttr) == "number" and mitAttr > 0 and not weapon.bypassShield and incomingDir ~= nil and targetModel.PrimaryPart ~= nil then
			local mitigated, blocked = CombatMath.ComputeShieldMitigation(
				finalDamage,
				toVec3(incomingDir),
				toVec3(targetModel.PrimaryPart.CFrame.LookVector),
				true,
				math.clamp(mitAttr, 0, 0.8),
				GameConfig.shieldFrontDotThreshold
			)
			if blocked then
				finalDamage = math.max(1, mitigated)
				Remotes.Get("HitFeedback"):FireClient(attacker, { blocked = true, damage = finalDamage, headshot = false, pos = hitPos })
			end
		end
	elseif targetModel:GetAttribute("IsPracticeBot") ~= true then
		return
	end

	local prevHp = hum.Health
	hum:TakeDamage(finalDamage)
	local eliminated = prevHp > 0 and hum.Health <= 0

	if victimPlayer ~= nil then
		local roundedDmg = math.max(1, math.floor(finalDamage + 0.5))
		local aChar = attacker.Character
		local aHead = if aChar ~= nil then aChar:FindFirstChild("Head") else nil
		local attackerPos = if aHead ~= nil and aHead:IsA("BasePart") then aHead.Position else hitPos
		Remotes.Get("DamageTaken"):FireClient(victimPlayer, {
			attackerPos = attackerPos,
			damage = roundedDmg,
			weaponId = weapon.id,
		})

		local log = IncomingDamageLog[victimPlayer]
		if log == nil then
			log = {}
			IncomingDamageLog[victimPlayer] = log
		end
		local entryKey = `{attacker.UserId}_{weapon.id}`
		local entry = log[entryKey]
		if entry == nil then
			entry = {
				attackerName = attacker.Name,
				weaponId = weapon.id,
				bodyHits = 0,
				headHits = 0,
				totalDamage = 0,
			}
			log[entryKey] = entry
		end
		if isHeadshot then
			entry.headHits += 1
		else
			entry.bodyHits += 1
		end
		entry.totalDamage += roundedDmg

		if eliminated then
			local rows: { IncomingDamageEntry } = {}
			for _, rec in log do
				table.insert(rows, rec)
			end
			table.sort(rows, function(a, b)
				return a.totalDamage > b.totalDamage
			end)
			Remotes.Get("DamageBreakdown"):FireClient(victimPlayer, {
				killer = attacker.Name,
				weaponId = weapon.id,
				entries = rows,
			})
			IncomingDamageLog[victimPlayer] = {}
		end
	end

	Remotes.Get("HitFeedback"):FireClient(attacker, {
		damage = finalDamage,
		headshot = isHeadshot,
		backstab = isBackstab,
		eliminated = eliminated,
		pos = hitPos,
		weaponId = weapon.id,
	})

	if eliminated then
		if victimPlayer ~= nil then
			DataService.RecordDeath(victimPlayer)
		end
		local aProf = DataService.Get(attacker)
		local finisherId = if aProf ~= nil then aProf.equippedFinisher else "holo_shatter"
		local accent = Color3.fromRGB(weapon.accentColor[1], weapon.accentColor[2], weapon.accentColor[3])
		spawnHoloFinisher(hitPos, finisherId, accent)
		ReplicationService.BroadcastAction(attacker, {
			kind = "Finisher3D",
			pos = hitPos,
			finisherId = finisherId,
			color = weapon.accentColor,
		})

		Remotes.Get("EliminationEffect"):FireAllClients({
			attacker = attacker.Name,
			victim = if victimPlayer ~= nil then victimPlayer.Name else targetModel.Name,
			weaponId = weapon.id,
			finisherId = finisherId,
			headshot = isHeadshot,
			backstab = isBackstab,
			pos = hitPos,
		})

		if targetModel:GetAttribute("IsTowerBot") == true then
			if OnTowerBotElimCallback ~= nil then
				OnTowerBotElimCallback(attacker, targetModel, isHeadshot)
			end
		elseif targetModel:GetAttribute("IsPracticeBot") == true and targetModel:GetAttribute("IsDuelBot") ~= true then
			DataService.AddTaskProgress(attacker, "RangeBots", 1)
			DataService.AddTaskProgress(attacker, "RangeVisit", 1)
			-- WHY: Dead Roblox Humanoids ignore Health assignment; replace Humanoid cleanly after 2s fade
			local savedPartState: { { part: BasePart, trans: number, query: boolean } } = {}
			for _, desc in targetModel:GetDescendants() do
				if desc:IsA("BasePart") then
					table.insert(savedPartState, { part = desc, trans = desc.Transparency, query = desc.CanQuery })
					desc.Transparency = math.min(1, desc.Transparency + 0.78)
					desc.CanQuery = false
				end
			end
			task.delay(2.0, function()
				if targetModel.Parent == nil then
					return
				end
				if hum.Parent ~= nil then
					hum:Destroy()
				end
				local freshHum = Instance.new("Humanoid")
				freshHum.MaxHealth = GameConfig.maxHp
				freshHum.Health = GameConfig.maxHp
				freshHum.BreakJointsOnDeath = false
				freshHum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
				freshHum.Parent = targetModel
				for _, rec in savedPartState do
					if rec.part.Parent ~= nil then
						rec.part.Transparency = rec.trans
						rec.part.CanQuery = rec.query
					end
				end
			end)
		end

		DataService.AddTaskProgress(attacker, "Eliminations", 1)
		if isHeadshot then
			DataService.AddTaskProgress(attacker, "Headshots", 1)
		end
		DataService.RecordWeaponElim(attacker, weapon.id, isHeadshot)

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

local function applyAoEExplosion(
	attacker: Player,
	detPos: Vector3,
	maxDmg: number,
	minDmg: number,
	radius: number,
	selfBoost: number,
	weapon: WeaponConfig.WeaponDef,
	breakTiles: boolean
)
	spawnHoloFinisher(detPos, "holo_shatter", Color3.fromRGB(weapon.accentColor[1], weapon.accentColor[2], weapon.accentColor[3]))
	Remotes.Get("CombatVfx"):FireAllClients({ kind = "Explosion", pos = detPos, radius = radius, color = weapon.accentColor })

	local stats: CombatMath.CombatWeaponStats = {
		damage = maxDmg,
		minDamage = minDmg,
		headshotMultiplier = 1,
		fireInterval = 1,
		dropoffStart = math.min(4, radius * 0.25),
		dropoffEnd = radius,
		pellets = 1,
		allowMobileAutoShoot = false,
	}

	if breakTiles then
		for _, inst in CollectionService:GetTagged("BreakableTile") do
			if inst:IsA("BasePart") and (inst.Position - detPos).Magnitude <= radius then
				breakTileIfTagged(inst)
			end
		end
	end

	for _, targetPlayer in Players:GetPlayers() do
		local tc = targetPlayer.Character
		local hrp = if tc ~= nil then tc:FindFirstChild("HumanoidRootPart") else nil
		if tc ~= nil and hrp ~= nil and hrp:IsA("BasePart") then
			local d = (hrp.Position - detPos).Magnitude
			if d <= radius then
				if targetPlayer == attacker and selfBoost > 0 then
					local push = hrp.Position - detPos
					local pushDir = if push.Magnitude > 0.1 then push.Unit else Vector3.new(0, 1, 0)
					local impulse = pushDir * selfBoost + Vector3.new(0, 26, 0)
					hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity + impulse
					Remotes.Get("BlastImpulse"):FireClient(attacker, impulse)
				elseif targetPlayer ~= attacker then
					local dmg = CombatMath.ComputeAoEDamage(stats, d)
					if dmg > 0 then
						applyDamageToModel(attacker, tc, dmg, false, false, weapon, hrp.Position, nil)
					end
				end
			end
		end
	end

	for _, bot in CollectionService:GetTagged("PracticeBot") do
		if bot:IsA("Model") and bot.PrimaryPart ~= nil then
			local d = (bot.PrimaryPart.Position - detPos).Magnitude
			if d <= radius then
				local dmg = CombatMath.ComputeAoEDamage(stats, d)
				if dmg > 0 then
					applyDamageToModel(attacker, bot, dmg, false, false, weapon, bot.PrimaryPart.Position, nil)
				end
			end
		end
	end

	for _, tBot in CollectionService:GetTagged("TowerBot") do
		if tBot:IsA("Model") and tBot.PrimaryPart ~= nil then
			local d = (tBot.PrimaryPart.Position - detPos).Magnitude
			if d <= radius then
				local dmg = CombatMath.ComputeAoEDamage(stats, d)
				if dmg > 0 then
					applyDamageToModel(attacker, tBot, dmg, false, false, weapon, tBot.PrimaryPart.Position, nil)
				end
			end
		end
	end
end

local function damageCanisterOrConstruct(attacker: Player, hitPart: BasePart, dmg: number, weapon: WeaponConfig.WeaponDef): boolean
	if hitPart:GetAttribute("HoloConstructHp") ~= nil then
		local cur = hitPart:GetAttribute("HoloConstructHp")
		if typeof(cur) == "number" then
			local nxt = cur - dmg
			if nxt <= 0 then
				hitPart:Destroy()
			else
				hitPart:SetAttribute("HoloConstructHp", nxt)
			end
		end
		return true
	end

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
		local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
		for _, desc in model:GetDescendants() do
			if desc:IsA("BasePart") then
				desc.Transparency = 1
				desc.CanCollide = false
				desc.CanQuery = false
			end
		end
		if primary ~= nil then
			local dmgAttr = model:GetAttribute("ExplosionDamage")
			local radAttr = model:GetAttribute("ExplosionRadius")
			applyAoEExplosion(
				attacker,
				primary.Position,
				if typeof(dmgAttr) == "number" then dmgAttr else 75,
				15,
				if typeof(radAttr) == "number" then radAttr else 16,
				0,
				weapon,
				false
			)
		end
	end
	return true
end

local function spawnSolarZoneAt(owner: Player, detPos: Vector3, weapon: WeaponConfig.WeaponDef, radius: number, dur: number)
	local disk = Instance.new("Part")
	disk.Name = "SolarPoolZone"
	disk.Shape = Enum.PartType.Cylinder
	disk.Size = Vector3.new(0.45, radius * 2, radius * 2)
	disk.CFrame = CFrame.new(detPos) * CFrame.Angles(0, 0, math.rad(90))
	disk.Anchored = true
	disk.CanCollide = false
	disk.CanQuery = false
	disk.Color = Color3.fromRGB(255, 152, 32)
	disk.Material = Enum.Material.Neon
	disk.Transparency = 0.35
	disk.Parent = Workspace

	table.insert(ActiveSolarZones, {
		owner = owner,
		pos = detPos,
		radius = radius,
		expiresAt = os.clock() + dur,
		part = disk :: BasePart,
		weapon = weapon,
	})

	if weapon.splashDamage > 0 then
		for _, tp in Players:GetPlayers() do
			local tc = tp.Character
			local hrp = if tc ~= nil then tc:FindFirstChild("HumanoidRootPart") else nil
			if tc ~= nil and hrp ~= nil and hrp:IsA("BasePart") and (hrp.Position - detPos).Magnitude <= radius then
				applyDamageToModel(owner, tc, weapon.splashDamage, false, false, weapon, hrp.Position, nil)
			end
		end
		for _, tagName in { "TowerBot", "PracticeBot" } do
			for _, botInst in CollectionService:GetTagged(tagName) do
				if botInst:IsA("Model") then
					local bRoot = botInst.PrimaryPart or botInst:FindFirstChild("HumanoidRootPart")
					if bRoot ~= nil and bRoot:IsA("BasePart") and (bRoot.Position - detPos).Magnitude <= radius then
						applyDamageToModel(owner, botInst, weapon.splashDamage, false, false, weapon, bRoot.Position, nil)
					end
				end
			end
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

local function removeActiveProjectile(rec: ActiveProjectileRecord)
	rec.alive = false
	for i = #ActiveProjectiles, 1, -1 do
		if ActiveProjectiles[i] == rec then
			table.remove(ActiveProjectiles, i)
			break
		end
	end
end

-- Genuine Katana Deflect & Flamethrower Airblast interception on live ActiveProjectiles
local function reflectProjectilesInCone(
	defender: Player,
	origin: Vector3,
	lookDir: Vector3,
	maxRange: number,
	minDot: number,
	ignoreBypassDeflect: boolean,
	aimBackAtOwner: boolean
): number
	local reflectedCount = 0
	local dChar = defender.Character
	for _, proj in ActiveProjectiles do
		if not proj.alive or proj.owner == defender then
			continue
		end
		if not ignoreBypassDeflect and proj.bypassDeflect then
			continue
		end
		if CanDamagePlayersCallback ~= nil and not CanDamagePlayersCallback(proj.owner, defender) then
			continue
		end
		if CombatMath.IsProjectileInDeflectCone(toVec3(proj.pos), toVec3(origin), toVec3(lookDir), maxRange, minDot) then
			local prevOwner = proj.owner
			local speed = math.max(125, proj.vel.Magnitude)
			local newDir = lookDir
			if aimBackAtOwner and prevOwner.Character ~= nil then
				local pRoot = prevOwner.Character:FindFirstChild("HumanoidRootPart")
				if pRoot ~= nil and pRoot:IsA("BasePart") then
					local toPrev = pRoot.Position - proj.pos
					if toPrev.Magnitude > 0.2 then
						newDir = toPrev.Unit
					end
				end
			end
			proj.owner = defender
			proj.vel = newDir * speed
			proj.redirected = true
			proj.exclude = if dChar ~= nil then { dChar } else {}
			reflectedCount += 1

			Remotes.Get("HitFeedback"):FireClient(prevOwner, { deflected = true, damage = 0, headshot = false, pos = proj.pos })
			Remotes.Get("HitFeedback"):FireClient(defender, { deflected = true, damage = 0, headshot = false, pos = proj.pos })
			Remotes.Get("CombatVfx"):FireAllClients({ kind = "Deflect", pos = proj.pos, color = proj.weapon.accentColor })
			ReplicationService.BroadcastAction(defender, {
				kind = "FireTracer",
				weaponId = proj.weapon.id,
				chargeRatio = 1.0,
				startPos = proj.pos,
				endPos = proj.pos + newDir * math.min(proj.weapon.rangeStuds, 180),
				color = proj.weapon.accentColor,
			})
		end
	end
	return reflectedCount
end

local function applyFreezePrisonToTarget(attacker: Player, targetModel: Model, utilDef: WeaponConfig.WeaponDef)
	local vp = Players:GetPlayerFromCharacter(targetModel)
	local vRoot = targetModel:FindFirstChild("HumanoidRootPart")
	if vRoot == nil or not vRoot:IsA("BasePart") then
		return
	end
	if vp ~= nil and vp ~= attacker and CanDamagePlayersCallback ~= nil and not CanDamagePlayersCallback(attacker, vp) then
		return
	end
	local dur = math.max(1.5, utilDef.freezeDuration)
	local ice = Instance.new("Part")
	ice.Name = "HoloIcePrison"
	ice.Size = Vector3.new(4.2, 6.2, 4.2)
	ice.CFrame = vRoot.CFrame
	ice.Anchored = true
	ice.CanCollide = false
	ice.CanQuery = false
	ice.Color = Color3.fromRGB(125, 211, 252)
	ice.Material = Enum.Material.Glass
	ice.Transparency = 0.42
	ice.Parent = Workspace
	trackHoloConstruct(ice)
	Debris:AddItem(ice, dur)
	if vp ~= nil then
		Remotes.Get("StatusEffect"):FireClient(vp, { kind = "Freeze", duration = dur, amount = 1 })
	end
	ReplicationService.BroadcastAction(attacker, { kind = "FreezeIce", pos = vRoot.Position, duration = dur, color = utilDef.accentColor })
end

-- Unified Server-Authoritative Stepped Ballistic Projectile Engine (0.025s step, ActiveProjectiles registry!)
-- Covers Rocket, BounceGrenade, ChargeBow, Bolt/Crossbow, PaintOrb, AccelOrb, SolarFlare, PlasmaSplash,
-- twin_darts, kinetic_sling, cryo_ray, and lance_spear (ThrowSpear)!
local function launchSteppedProjectile(
	initialOwner: Player,
	weapon: WeaponConfig.WeaponDef,
	origin: Vector3,
	unitDir: Vector3,
	chargeRatio: number,
	customDamage: number?
)
	local spec = BallisticsConfig.GetProjectileSpec(weapon.id)
	local baseSpeed = if spec ~= nil then spec.speed else math.max(90, weapon.projectileSpeed)
	local speedMult = if weapon.fireMode == "ChargeBow" then (0.55 + 0.45 * chargeRatio) else 1.0
	local accel = if spec ~= nil then spec.accel else 0
	local gravity = if spec ~= nil then spec.gravity else 18
	local maxBounces = if spec ~= nil then spec.bounces else weapon.bounces
	local lifeSec = if spec ~= nil then spec.lifeSec else 2.2
	local initChar = initialOwner.Character

	ReplicationService.BroadcastAction(initialOwner, {
		kind = "FireTracer",
		weaponId = weapon.id,
		chargeRatio = chargeRatio,
		startPos = origin,
		endPos = origin + unitDir * math.min(math.max(95, weapon.rangeStuds), 180),
		color = weapon.accentColor,
	})

	local projRec: ActiveProjectileRecord = {
		owner = initialOwner,
		pos = origin,
		vel = unitDir * (baseSpeed * speedMult),
		weapon = weapon,
		bypassDeflect = weapon.bypassDeflect,
		redirected = false,
		alive = true,
		exclude = if initChar ~= nil then { initChar } else {},
		bouncesUsed = 0,
	}
	table.insert(ActiveProjectiles, projRec)

	task.spawn(function()
		local stepDt = 0.025
		local bouncesLeft = maxBounces
		local elapsed = 0
		local traveled = 0
		local maxRange = math.max(95, weapon.rangeStuds)
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude

		local function detonateAt(impactPos: Vector3, hitPart: BasePart?, hitNormal: Vector3, impactDir: Vector3)
			local curOwner = projRec.owner
			if hitPart ~= nil and TrainingService.OnTargetHit(curOwner, hitPart) then
				Remotes.Get("HitFeedback"):FireClient(curOwner, {
					damage = customDamage or weapon.damage,
					headshot = true,
					backstab = false,
					eliminated = true,
					pos = impactPos,
					weaponId = weapon.id,
				})
				return
			end
			if weapon.ability == "SpleefBreak" and hitPart ~= nil and breakTileIfTagged(hitPart) then
				return
			end
			if hitPart ~= nil and damageCanisterOrConstruct(curOwner, hitPart, customDamage or weapon.damage, weapon) then
				return
			end

			if weapon.ability == "HoloFreeze" then
				local targetModel = if hitPart ~= nil then hitPart:FindFirstAncestorOfClass("Model") else nil
				if targetModel ~= nil and targetModel:FindFirstChildOfClass("Humanoid") ~= nil then
					applyFreezePrisonToTarget(curOwner, targetModel, weapon)
				end
				return
			end

			if weapon.fireMode == "SolarFlare" then
				spawnSolarZoneAt(curOwner, impactPos, weapon, math.max(12, weapon.dropoffEnd), math.max(5, weapon.abilityDuration))
				return
			end

			local isExplosive = weapon.fireMode == "Rocket"
				or weapon.fireMode == "BounceGrenade"
				or weapon.fireMode == "PlasmaSplash"
				or weapon.ability == "AccelOrb"
			if isExplosive then
				local rad = if weapon.splashRadius > 0 then weapon.splashRadius else 14
				local selfLaunch = if weapon.ability == "RocketJump"
					then math.max(88, weapon.selfLaunchVelocity)
					elseif weapon.fireMode == "BounceGrenade" then math.max(48, weapon.selfLaunchVelocity)
					else 0
				applyAoEExplosion(curOwner, impactPos, weapon.damage, weapon.minDamage, rad, selfLaunch, weapon, true)
				return
			end

			local targetModel = if hitPart ~= nil then hitPart:FindFirstAncestorOfClass("Model") else nil
			if targetModel ~= nil and targetModel:FindFirstChildOfClass("Humanoid") ~= nil then
				local isHead = hitPart ~= nil and (hitPart.Name == "Head" or hitPart.Name == "Visor")
				local dmg: number
				if customDamage ~= nil then
					dmg = math.floor(customDamage * (if isHead then 1.5 else 1.0))
				elseif weapon.fireMode == "ChargeBow" then
					dmg = CombatMath.ComputeChargeDamage(weapon.minDamage, weapon.damage, chargeRatio, isHead, weapon.headshotMultiplier)
				else
					dmg = CombatMath.ComputeFalloffDamage(weapon, traveled, isHead)
					if projRec.bouncesUsed > 0 then
						dmg = CombatMath.ComputeRicochetDamage(dmg, projRec.bouncesUsed, 0.85)
					end
				end
				applyDamageToModel(curOwner, targetModel, dmg, isHead, false, weapon, impactPos, impactDir)
			elseif weapon.ability == "HoloSplatter" then
				ReplicationService.BroadcastAction(curOwner, {
					kind = "PaintSplatter",
					pos = impactPos,
					normal = hitNormal,
					color = weapon.accentColor,
				})
			elseif hitPart ~= nil then
				ReplicationService.BroadcastAction(curOwner, {
					kind = "SurfaceImpact",
					pos = impactPos,
					normal = hitNormal,
					materialName = hitPart.Material.Name,
					color = weapon.accentColor,
				})
			end
		end

		while projRec.alive and elapsed < lifeSec and traveled < maxRange do
			-- Check live Katana Deflect interception against opposing players with active deflect window
			if not projRec.bypassDeflect then
				local nowTick = os.clock()
				for defender, vst in States do
					if defender ~= projRec.owner and nowTick < vst.deflectUntil and defender.Character ~= nil then
						if CanDamagePlayersCallback == nil or CanDamagePlayersCallback(projRec.owner, defender) then
							local dHead = defender.Character:FindFirstChild("Head")
							local dRoot = defender.Character:FindFirstChild("HumanoidRootPart")
							if dHead ~= nil and dHead:IsA("BasePart") and dRoot ~= nil and dRoot:IsA("BasePart") then
								if CombatMath.IsProjectileInDeflectCone(toVec3(projRec.pos), toVec3(dRoot.Position), toVec3(dHead.CFrame.LookVector), 12.0, 0.25) then
									local prevOwner = projRec.owner
									local speed = math.max(125, projRec.vel.Magnitude)
									local newDir = dHead.CFrame.LookVector
									if prevOwner.Character ~= nil then
										local pRoot = prevOwner.Character:FindFirstChild("HumanoidRootPart")
										if pRoot ~= nil and pRoot:IsA("BasePart") then
											local toPrev = pRoot.Position - projRec.pos
											if toPrev.Magnitude > 0.2 then
												newDir = toPrev.Unit
											end
										end
									end
									projRec.owner = defender
									projRec.vel = newDir * speed
									projRec.redirected = true
									projRec.exclude = { defender.Character }
									Remotes.Get("HitFeedback"):FireClient(prevOwner, { deflected = true, damage = 0, headshot = false, pos = projRec.pos })
									Remotes.Get("HitFeedback"):FireClient(defender, { deflected = true, damage = 0, headshot = false, pos = projRec.pos })
									Remotes.Get("CombatVfx"):FireAllClients({ kind = "Deflect", pos = projRec.pos, color = weapon.accentColor })
									ReplicationService.BroadcastAction(defender, {
										kind = "FireTracer",
										weaponId = weapon.id,
										chargeRatio = chargeRatio,
										startPos = projRec.pos,
										endPos = projRec.pos + newDir * math.min(maxRange, 180),
										color = weapon.accentColor,
									})
									break
								end
							end
						end
					end
				end
			end

			local nextPosLike, nextVelLike = CombatMath.StepProjectilePhysics(
				{ X = projRec.pos.X, Y = projRec.pos.Y, Z = projRec.pos.Z },
				{ X = projRec.vel.X, Y = projRec.vel.Y, Z = projRec.vel.Z },
				accel,
				gravity,
				stepDt
			)
			local nextPos = Vector3.new(nextPosLike.X, nextPosLike.Y, nextPosLike.Z)
			local nextVel = Vector3.new(nextVelLike.X, nextVelLike.Y, nextVelLike.Z)
			local delta = nextPos - projRec.pos
			local stepLen = delta.Magnitude
			rp.FilterDescendantsInstances = projRec.exclude
			local hit = if stepLen > 1e-4 then Workspace:Raycast(projRec.pos, delta, rp) else nil
			if hit ~= nil then
				traveled += (hit.Position - projRec.pos).Magnitude
				local hitPart = if hit.Instance:IsA("BasePart") then hit.Instance else nil
				local hitModel = hit.Instance:FindFirstAncestorOfClass("Model")
				local isLivingTarget = hitModel ~= nil and hitModel:FindFirstChildOfClass("Humanoid") ~= nil
				if bouncesLeft > 0 and not isLivingTarget then
					bouncesLeft -= 1
					projRec.bouncesUsed += 1
					local n = hit.Normal
					local restitution = if weapon.fireMode == "BounceGrenade" then 0.65 else 0.90
					projRec.vel = (nextVel - 2 * nextVel:Dot(n) * n) * restitution
					projRec.pos = hit.Position + n * 0.25
				else
					local impDir = if stepLen > 1e-4 then delta / stepLen else unitDir
					detonateAt(hit.Position, hitPart, hit.Normal, impDir)
					removeActiveProjectile(projRec)
					return
				end
			else
				projRec.pos = nextPos
				projRec.vel = nextVel
				traveled += stepLen
			end
			elapsed += stepDt
			task.wait(stepDt)
		end

		if projRec.alive and weapon.fireMode == "BounceGrenade" then
			detonateAt(projRec.pos, nil, Vector3.yAxis, unitDir)
		end
		removeActiveProjectile(projRec)
	end)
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
	if weapon.fireMode == "Melee" or weapon.fireMode == "Throwable" then
		return
	end
	if now < st.reloadingUntil or now < st.equipReadyAt then
		return
	end

	local isAltAction = payload.altAction == true
	local isFanShot = payload.fanShot == true and weapon.ability == "FanShot"

	-- Special RMB Airblast on Solar-Stream (flamethrower): reflects ActiveProjectiles + extinguishes ActiveSolarZones + knockback!
	if isAltAction and weapon.ability == "Airblast" then
		local readyAt = st.abilityReadyAt[weapon.id] or 0
		if now < readyAt then
			return
		end
		st.abilityReadyAt[weapon.id] = now + weapon.abilityCooldown * getEffectiveCooldownMult(st)
		local char = player.Character
		local head = if char ~= nil then char:FindFirstChild("Head") else nil
		if char ~= nil and head ~= nil and head:IsA("BasePart") then
			local dirRaw = payload.direction
			local look = if isFiniteVector3(dirRaw) and (dirRaw :: Vector3).Magnitude >= 0.01
				then (dirRaw :: Vector3).Unit
				else head.CFrame.LookVector
			Remotes.Get("CombatVfx"):FireAllClients({ kind = "Deflect", pos = head.Position + look * 4, color = weapon.accentColor })
			reflectProjectilesInCone(player, head.Position, look, 24.0, 0.35, true, false)
			extinguishSolarZonesNear(head.Position + look * 12, 18.0)
			for _, tp in Players:GetPlayers() do
				if tp ~= player and tp.Character ~= nil then
					if CanDamagePlayersCallback ~= nil and not CanDamagePlayersCallback(player, tp) then
						continue
					end
					local hrp = tp.Character:FindFirstChild("HumanoidRootPart")
					if hrp ~= nil and hrp:IsA("BasePart") then
						local delta = hrp.Position - head.Position
						if delta.Magnitude <= 22 and delta.Magnitude > 0.1 and delta.Unit:Dot(look) >= 0.4 then
							hrp.AssemblyLinearVelocity = look * weapon.knockback + Vector3.new(0, 22, 0)
						end
					end
				end
			end
		end
		return
	end

	local effectiveInterval = weapon.fireInterval
	if isFanShot then
		effectiveInterval = weapon.abilityCooldown
	elseif weapon.fireMode == "Burst" and st.burstRemaining > 0 then
		effectiveInterval = weapon.burstDelay
	end
	if not CombatMath.ValidateFireTiming(st.lastFireTime, now, effectiveInterval, GameConfig.fireRateToleranceSec) then
		return
	end

	local isInfinite = hasInfiniteAmmo(weapon)
	local ammoBox = st.ammo[weapon.id]
	-- Gunblade (hybrid_edge): BladeSwitch toggle OR empty-mag blade slash (recharges +2 rounds, honors vertical pitch!)
	if weapon.fireMode == "Gunblade" and (payload.bladeSlash == true or (ammoBox ~= nil and ammoBox.mag <= 0)) then
		st.lastFireTime = now
		if ammoBox ~= nil then
			ammoBox.mag = math.min(weapon.magSize, ammoBox.mag + 2)
		end
		local char = player.Character
		local head = if char ~= nil then char:FindFirstChild("Head") else nil
		if char ~= nil and head ~= nil and head:IsA("BasePart") then
			local dirRaw = payload.direction
			local slashDir = if isFiniteVector3(dirRaw) and (dirRaw :: Vector3).Magnitude >= 0.01
				then (dirRaw :: Vector3).Unit
				else head.CFrame.LookVector
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { char }
			local res = Workspace:Raycast(head.Position, slashDir * 10, rp)
			if res ~= nil then
				local mdl = res.Instance:FindFirstAncestorOfClass("Model")
				if mdl ~= nil and mdl:FindFirstChildOfClass("Humanoid") ~= nil then
					applyDamageToModel(player, mdl, math.max(35, weapon.bladeDamage), false, false, weapon, res.Position, slashDir)
				end
			end
		end
		return
	end

	-- Server-Authoritative Energy Heat & Overheat Enforcement on ion_beam / prism_rifle (blocks bypass exploits!)
	local isHeatWeapon = weapon.id == "ion_beam" or weapon.id == "prism_rifle"
	if isHeatWeapon then
		local dtHeat = math.max(0, now - st.energyHeatUpdatedAt)
		local fastDt = math.max(0, math.min(now, st.overheatedUntil) - st.energyHeatUpdatedAt)
		local slowDt = math.max(0, dtHeat - fastDt)
		st.energyHeat = math.max(0, st.energyHeat - fastDt * 72 - slowDt * 36)
		st.energyHeatUpdatedAt = now
		if now < (st.overheatedUntil - 0.05) then
			return
		end
		local heatStep = if weapon.id == "ion_beam" then 5.5 else 18.0
		st.energyHeat = math.min(100, st.energyHeat + heatStep)
		if st.energyHeat >= 100 then
			st.overheatedUntil = now + 1.35
		end
	end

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
	-- WHY: Clamp origin against solid walls from head->origin instead of head-look dot check (fixes 3P strafe & 1P flick false drops)
	local headToOrigin = origin - head.Position
	if headToOrigin.Magnitude > 0.35 then
		local clipParams = RaycastParams.new()
		clipParams.FilterType = Enum.RaycastFilterType.Exclude
		clipParams.FilterDescendantsInstances = { char }
		clipParams.IgnoreWater = true
		local wallHit = Workspace:Raycast(head.Position, headToOrigin, clipParams)
		if wallHit ~= nil then
			origin = head.Position + headToOrigin.Unit * math.max(0.05, wallHit.Distance - 0.15)
		end
	end

	st.lastFireTime = now
	TrainingService.OnShotFired(player)
	if weapon.fireMode == "Burst" then
		st.burstRemaining = if st.burstRemaining <= 0 then math.max(0, weapon.burstCount - 1) else (st.burstRemaining - 1)
	else
		st.burstRemaining = 0
	end
	if not isInfinite and ammoBox ~= nil then
		ammoBox.mag -= 1
	end

	local exclude: { Instance } = { char }

	-- Phase Warper Portal Gun: place entry -> exit warp portal pair
	if weapon.fireMode == "PortalGun" then
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = exclude
		local res = Workspace:Raycast(origin, unitDir * weapon.rangeStuds, rp)
		if res ~= nil then
			local targetPos = res.Position + res.Normal * 3.5
			if st.portalEntry == nil then
				st.portalEntry = targetPos
				Remotes.Get("CombatVfx"):FireAllClients({ kind = "Deflect", pos = targetPos, color = weapon.accentColor })
			else
				local dest = targetPos
				st.portalEntry = nil
				char:PivotTo(CFrame.new(dest))
				Remotes.Get("CombatVfx"):FireAllClients({ kind = "Beam", startPos = origin, endPos = dest, color = weapon.accentColor })
			end
		end
		return
	end

	-- Ricochet laser beam (prism_rifle): instant reflected raycast segments (kinetic_sling uses stepped projectile!)
	local isKineticSling = weapon.id == "kinetic_sling"
	if weapon.fireMode == "Ricochet" and not isKineticSling then
		local curOrigin = origin
		local curDir = unitDir
		local maxBounces = math.max(1, weapon.bounces)
		for bounce = 0, maxBounces do
			local res = RollbackService.RaycastRewound(player, curOrigin, curDir * weapon.rangeStuds, clientTime, exclude)
			if res == nil then
				Remotes.Get("CombatVfx"):FireAllClients({ kind = "Beam", startPos = curOrigin, endPos = curOrigin + curDir * 120, color = weapon.accentColor })
				break
			end
			Remotes.Get("CombatVfx"):FireAllClients({ kind = "Beam", startPos = curOrigin, endPos = res.Position, color = weapon.accentColor })
			local hitPart = res.Instance
			if hitPart:IsA("BasePart") and TrainingService.OnTargetHit(player, hitPart) then
				Remotes.Get("HitFeedback"):FireClient(player, {
					damage = weapon.damage,
					headshot = true,
					backstab = false,
					eliminated = true,
					pos = res.Position,
					weaponId = weapon.id,
				})
				break
			end
			if hitPart:IsA("BasePart") and (breakTileIfTagged(hitPart) or damageCanisterOrConstruct(player, hitPart, weapon.damage, weapon)) then
				break
			end
			local mdl = hitPart:FindFirstAncestorOfClass("Model")
			if mdl ~= nil and mdl:FindFirstChildOfClass("Humanoid") ~= nil then
				local isHead = hitPart.Name == "Head" or hitPart.Name == "Visor"
				local rawDmg = CombatMath.ComputeFalloffDamage(weapon, (res.Position - curOrigin).Magnitude, isHead)
				local dmg = CombatMath.ComputeRicochetDamage(rawDmg, bounce, 0.85)
				applyDamageToModel(player, mdl, dmg, isHead, false, weapon, res.Position, curDir)
				break
			end
			-- Reflect ray off wall normal
			curDir = (curDir - 2 * curDir:Dot(res.Normal) * res.Normal).Unit
			curOrigin = res.Position + res.Normal * 0.25
		end
		return
	end

	-- Unified Server-Authoritative Stepped Ballistic Projectile Engine (0.025s step, ActiveProjectiles registry!)
	local isSteppedProjectile = weapon.fireMode == "Rocket"
		or weapon.fireMode == "BounceGrenade"
		or weapon.fireMode == "ChargeBow"
		or weapon.fireMode == "Projectile"
		or weapon.fireMode == "SolarFlare"
		or weapon.fireMode == "PlasmaSplash"
		or isKineticSling
		or weapon.id == "twin_darts"

	if isSteppedProjectile then
		local chargeRaw = payload.chargeRatio
		local chargeRatio = if isFiniteNumber(chargeRaw) then math.clamp(chargeRaw :: number, 0, 1) else 1.0
		launchSteppedProjectile(player, weapon, origin, unitDir, chargeRatio, nil)
		return
	end

	-- Standard Hitscan / Shotgun / Burst / Semi / Sniper / Beam / Stream / VortexPulse
	-- Server-side sanity validation on crouch/air/adsAlpha spread modifiers!
	local pellets = math.max(1, weapon.pellets)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local shooterHrp = char:FindFirstChild("HumanoidRootPart")
	local serverAirborne = hum ~= nil and hum.FloorMaterial == Enum.Material.Air
	local horizSpeed = if shooterHrp ~= nil and shooterHrp:IsA("BasePart")
		then Vector3.new(shooterHrp.AssemblyLinearVelocity.X, 0, shooterHrp.AssemblyLinearVelocity.Z).Magnitude
		else 0
	local isAirborne = (payload.isAirborne == true) or serverAirborne
	local isCrouching = (payload.isCrouching == true)
		and (not serverAirborne)
		and (horizSpeed <= GameConfig.slideBoostSpeed * 1.65)
	local adsAlphaRaw = payload.adsAlpha
	local adsAlpha = if isFiniteNumber(adsAlphaRaw)
		then math.clamp(adsAlphaRaw :: number, 0, 1)
		elseif payload.isAds == true then 1.0
		else 0.0
	local spreadDeg = CombatMath.ComputeSpreadDeg(weapon, adsAlpha, isCrouching, isAirborne)
	local spreadRad = math.rad(spreadDeg)
	local chargeRaw = payload.chargeRatio
	local chargeRatio = if isFiniteNumber(chargeRaw) then math.clamp(chargeRaw :: number, 0, 1) else 1.0
	local lastEndPos = origin + unitDir * math.min(weapon.rangeStuds, 200)

	for _ = 1, pellets do
		local rayDir = unitDir
		if spreadRad > 0 then
			local rx = (math.random() - 0.5) * 2 * spreadRad
			local ry = (math.random() - 0.5) * 2 * spreadRad
			local upAxis = if math.abs(unitDir.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
			rayDir = (CFrame.lookAt(Vector3.zero, unitDir, upAxis) * CFrame.Angles(rx, ry, 0)).LookVector
		end

		local res = RollbackService.RaycastRewound(player, origin, rayDir * weapon.rangeStuds, clientTime, exclude)
		if res ~= nil then
			lastEndPos = res.Position
			local hitPart = res.Instance
			local dist = (res.Position - origin).Magnitude

			if hitPart:IsA("BasePart") and TrainingService.OnTargetHit(player, hitPart) then
				Remotes.Get("HitFeedback"):FireClient(player, {
					damage = weapon.damage,
					headshot = true,
					backstab = false,
					eliminated = true,
					pos = res.Position,
					weaponId = weapon.id,
				})
				continue
			end
			if weapon.ability == "SpleefBreak" and hitPart:IsA("BasePart") and breakTileIfTagged(hitPart) then
				continue
			end
			if hitPart:IsA("BasePart") and damageCanisterOrConstruct(player, hitPart, weapon.damage, weapon) then
				continue
			end

			-- Gravity Vortex pull on vortex_pulse
			if weapon.ability == "GravityVortex" and weapon.vortexRadius > 0 then
				for _, tp in Players:GetPlayers() do
					if tp ~= player and tp.Character ~= nil then
						local hrp = tp.Character:FindFirstChild("HumanoidRootPart")
						if hrp ~= nil and hrp:IsA("BasePart") then
							local pull = res.Position - hrp.Position
							if pull.Magnitude > 1 and pull.Magnitude <= weapon.vortexRadius then
								hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity + pull.Unit * weapon.vortexPullForce
							end
						end
					end
				end
			end

			local targetModel = hitPart:FindFirstAncestorOfClass("Model")
			if targetModel ~= nil and targetModel:FindFirstChildOfClass("Humanoid") ~= nil then
				local isHead = hitPart.Name == "Head" or hitPart.Name == "Visor"
				local dmg = if weapon.fireMode == "ChargeBow"
					then CombatMath.ComputeChargeDamage(weapon.minDamage, weapon.damage, chargeRatio, isHead, weapon.headshotMultiplier)
					else CombatMath.ComputeFalloffDamage(weapon, dist, isHead)
				applyDamageToModel(player, targetModel, dmg, isHead, false, weapon, res.Position, rayDir)
			elseif weapon.ability == "HoloSplatter" then
				ReplicationService.BroadcastAction(player, {
					kind = "PaintSplatter",
					pos = res.Position,
					normal = res.Normal,
					color = weapon.accentColor,
				})
			else
				ReplicationService.BroadcastAction(player, {
					kind = "SurfaceImpact",
					pos = res.Position,
					normal = res.Normal,
					materialName = hitPart.Material.Name,
					color = weapon.accentColor,
				})
			end
		end
	end

	ReplicationService.BroadcastAction(player, {
		kind = "FireTracer",
		weaponId = weapon.id,
		chargeRatio = chargeRatio,
		startPos = origin,
		endPos = lastEndPos,
		color = weapon.accentColor,
	})

	if weapon.fireMode == "Beam" or weapon.fireMode == "Stream" or weapon.ability == "OneShotBreak" then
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
	-- WHY: 80ms server latency grace ensures the first shot right after client reload never drops
	local serverDur = math.max(0.05, dur - 0.08)
	st.reloadingUntil = now + serverDur
	st.reloadToken += 1
	local myToken = st.reloadToken
	local wid = weapon.id
	local magSize = weapon.magSize
	task.delay(serverDur, function()
		local cur = States[player]
		if cur == nil or cur.reloadToken ~= myToken then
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
	if st == nil then
		return
	end
	local now = os.clock()
	if not checkRateLimit(st, now) then
		return
	end

	local forcedDef = if st.forcedWeaponId ~= nil then WeaponConfig.Get(st.forcedWeaponId) else nil
	local loadout = getActiveLoadout(player, st)
	local meleeDef = if forcedDef ~= nil and forcedDef.slot == "Melee" then forcedDef else WeaponConfig.Get(loadout.Melee)
	if meleeDef == nil then
		return
	end

	local char = player.Character
	local head = if char ~= nil then char:FindFirstChild("Head") else nil
	local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
	if char == nil or head == nil or not head:IsA("BasePart") or root == nil or not root:IsA("BasePart") then
		return
	end

	local dirRaw = payload.direction
	local dir = if isFiniteVector3(dirRaw) and (dirRaw :: Vector3).Magnitude >= 0.01
		then (dirRaw :: Vector3).Unit
		else head.CFrame.LookVector

	if payload.mode == "ShieldLower" then
		st.shieldRaised = false
		return
	end

	if payload.mode == "Ability" then
		if meleeDef.ability == "FrontShield" then
			st.shieldRaised = true
			return
		end
		local readyAt = st.abilityReadyAt[meleeDef.id] or 0
		if now < readyAt then
			return
		end

		if meleeDef.ability == "ThrowSpear" then
			-- Lance-Spear ThrowSpear uses its 3-charge mag + launches stepped ballistic spear projectile!
			local spearBox = st.ammo[meleeDef.id]
			if not hasInfiniteAmmo(meleeDef) then
				if spearBox == nil or spearBox.mag <= 0 then
					return
				end
				spearBox.mag -= 1
			end
			st.abilityReadyAt[meleeDef.id] = now + meleeDef.abilityCooldown * getEffectiveCooldownMult(st)
			launchSteppedProjectile(player, meleeDef, head.Position, dir, 1.0, math.max(55, meleeDef.throwDamage))
			return
		end

		st.abilityReadyAt[meleeDef.id] = now + meleeDef.abilityCooldown * getEffectiveCooldownMult(st)

		if meleeDef.ability == "Deflect" then
			st.deflectUntil = now + meleeDef.abilityDuration
			Remotes.Get("CombatVfx"):FireAllClients({ kind = "Deflect", pos = root.Position, color = meleeDef.accentColor })
			ReplicationService.BroadcastAction(player, { kind = "DeflectArc", pos = root.Position, dir = dir, color = meleeDef.accentColor })
			-- Frame-0 sweep intercepts & reflects any non-bypassing enemy projectiles already within frontal cone!
			reflectProjectilesInCone(player, root.Position, dir, 12.0, 0.25, false, true)
		elseif meleeDef.ability == "Dash" then
			DataService.AddTaskProgress(player, "Dashes", 1)
			ReplicationService.BroadcastAction(player, { kind = "ScytheDash", pos = root.Position, dir = dir, color = meleeDef.accentColor })
		elseif meleeDef.ability == "Backstab" then
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { char }
			local res = Workspace:Raycast(head.Position, dir * meleeDef.rangeStuds, rp)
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
		elseif meleeDef.ability == "SpinCleave" then
			applyAoEExplosion(player, root.Position, math.max(60, meleeDef.spinDamage), 35, math.max(12, meleeDef.spinRadius), 0, meleeDef, false)
		elseif meleeDef.ability == "GroundSlam" then
			applyAoEExplosion(player, root.Position, math.max(75, meleeDef.slamDamage), 25, math.max(14, meleeDef.slamRadius), 0, meleeDef, true)
		elseif meleeDef.ability == "BuildWall" then
			-- Holo-Trowel deployable cover wall
			local wall = Instance.new("Part")
			wall.Name = "HoloTrowelWall"
			wall.Size = Vector3.new(10, 8, 1.4)
			local flatLook = Vector3.new(dir.X, 0, dir.Z)
			local wallDir = if flatLook.Magnitude > 0.01 then flatLook.Unit else root.CFrame.LookVector
			wall.CFrame = CFrame.lookAt(root.Position + wallDir * 7 + Vector3.new(0, 2, 0), root.Position + wallDir * 14 + Vector3.new(0, 2, 0))
			wall.Anchored = true
			wall.CanCollide = true
			wall.Color = Color3.fromRGB(meleeDef.accentColor[1], meleeDef.accentColor[2], meleeDef.accentColor[3])
			wall.Material = Enum.Material.ForceField
			wall.Transparency = 0.25
			wall:SetAttribute("HoloConstructHp", math.max(150, meleeDef.wallHp))
			wall.Parent = Workspace
			trackHoloConstruct(wall)
			Debris:AddItem(wall, 12.0)
		elseif meleeDef.ability == "RevRush" then
			Remotes.Get("StatusEffect"):FireClient(player, { kind = "SpeedBuff", duration = 2.5, amount = 0.28 })
		end
		return
	end

	-- Standard melee slash / bash (separate st.lastMeleeTime from st.lastFireTime so QuickMelee F never collides with firearms!)
	if not CombatMath.ValidateFireTiming(st.lastMeleeTime, now, meleeDef, GameConfig.fireRateToleranceSec) then
		return
	end
	st.lastMeleeTime = now

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local res = Workspace:Raycast(head.Position, dir * meleeDef.rangeStuds, params)
	if res ~= nil then
		if res.Instance:IsA("BasePart") then
			if TrainingService.OnTargetHit(player, res.Instance) then
				Remotes.Get("HitFeedback"):FireClient(player, {
					damage = meleeDef.damage,
					headshot = true,
					backstab = false,
					eliminated = true,
					pos = res.Position,
					weaponId = meleeDef.id,
				})
				return
			end
			if breakTileIfTagged(res.Instance) or damageCanisterOrConstruct(player, res.Instance, meleeDef.damage, meleeDef) then
				return
			end
		end
		local model = res.Instance:FindFirstAncestorOfClass("Model")
		if model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil then
			local isHead = res.Instance.Name == "Head"
			local dmg = CombatMath.ComputeFalloffDamage(meleeDef, res.Distance, isHead)
			local isBackstab = false
			if meleeDef.backstabMultiplier > 1.0 then
				local vRoot = model:FindFirstChild("HumanoidRootPart")
				if vRoot ~= nil and vRoot:IsA("BasePart") then
					dmg, isBackstab = CombatMath.ComputeBackstabDamage(
						meleeDef,
						dmg,
						toVec3(dir),
						toVec3(vRoot.CFrame.LookVector),
						GameConfig.backstabDotThreshold
					)
				end
			end
			if meleeDef.knockback > 0 then
				local vRoot = model:FindFirstChild("HumanoidRootPart")
				if vRoot ~= nil and vRoot:IsA("BasePart") and not vRoot.Anchored then
					vRoot.AssemblyLinearVelocity = vRoot.AssemblyLinearVelocity + dir * meleeDef.knockback + Vector3.new(0, 18, 0)
				end
			end
			applyDamageToModel(player, model, dmg, isHead, isBackstab, meleeDef, res.Position, dir)
		end
	end
end

local function handleThrowUtility(player: Player, rawPayload: unknown)
	if typeof(rawPayload) ~= "table" then
		return
	end
	local payload = rawPayload :: { [string]: unknown }
	local st = States[player]
	if st == nil then
		return
	end
	local now = os.clock()
	if not checkRateLimit(st, now) then
		return
	end

	local forcedDef = if st.forcedWeaponId ~= nil then WeaponConfig.Get(st.forcedWeaponId) else nil
	local loadout = getActiveLoadout(player, st)
	local utilDef = if forcedDef ~= nil and forcedDef.slot == "Utility" then forcedDef else WeaponConfig.Get(loadout.Utility)
	if utilDef == nil then
		return
	end

	local char = player.Character
	local head = if char ~= nil then char:FindFirstChild("Head") else nil
	local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
	local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	if char == nil or head == nil or not head:IsA("BasePart") or root == nil or not root:IsA("BasePart") or hum == nil then
		return
	end

	local dirRaw = payload.direction
	local dir = if isFiniteVector3(dirRaw) and (dirRaw :: Vector3).Magnitude >= 0.01
		then (dirRaw :: Vector3).Unit
		else head.CFrame.LookVector

	-- 1. Remote Satchel detonate (strictly return if detonate=true when satchelPos == nil so no charge is wasted!)
	if utilDef.ability == "RemoteSatchel" and payload.detonate == true then
		if st.satchelPos == nil then
			return
		end
		local pos = st.satchelPos
		st.satchelPos = nil
		if st.satchelPart ~= nil and st.satchelPart.Parent ~= nil then
			st.satchelPart:Destroy()
		end
		st.satchelPart = nil
		applyAoEExplosion(player, pos, math.max(70, utilDef.damage), 20, math.max(16, utilDef.dropoffEnd), 68, utilDef, true)
		return
	end

	-- 2. Warpstone Recall (1st cast sets anchor, 2nd cast teleports back!)
	if utilDef.ability == "WarpRecall" then
		if st.warpAnchor == nil then
			st.warpAnchor = root.Position
			Remotes.Get("CombatVfx"):FireAllClients({ kind = "Deflect", pos = root.Position, color = utilDef.accentColor })
			Remotes.Get("StatusEffect"):FireClient(player, { kind = "WarpAnchor", duration = 12, amount = 1 })
		else
			local dest = st.warpAnchor
			st.warpAnchor = nil
			char:PivotTo(CFrame.new(dest))
			Remotes.Get("CombatVfx"):FireAllClients({ kind = "Beam", startPos = root.Position, endPos = dest, color = utilDef.accentColor })
		end
		return
	end

	-- 3. Grapple-Hook tether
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
			st.abilityReadyAt[utilDef.id] = now + utilDef.missCooldown * getEffectiveCooldownMult(st)
			return
		end
		st.abilityReadyAt[utilDef.id] = now + utilDef.abilityCooldown * getEffectiveCooldownMult(st)
		Remotes.Get("CombatVfx"):FireAllClients({ kind = "Grapple", startPos = head.Position, endPos = res.Position, color = utilDef.accentColor })
		ReplicationService.BroadcastAction(player, { kind = "GrappleBeam", startPos = head.Position, endPos = res.Position, color = utilDef.accentColor })

		local targetModel = res.Instance:FindFirstAncestorOfClass("Model")
		local targetHum = if targetModel ~= nil then targetModel:FindFirstChildOfClass("Humanoid") else nil
		local targetRoot = if targetModel ~= nil then targetModel:FindFirstChild("HumanoidRootPart") else nil
		if targetModel ~= nil and targetHum ~= nil and targetRoot ~= nil and targetRoot:IsA("BasePart") then
			local victimPlayer = Players:GetPlayerFromCharacter(targetModel)
			if victimPlayer ~= nil and CanDamagePlayersCallback ~= nil and not CanDamagePlayersCallback(player, victimPlayer) then
				return
			end
			if not targetRoot.Anchored then
				local pullDir = head.Position - targetRoot.Position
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

	-- 4. Freeze Ray stepped Holo-Ice ballistic bolt (reflectable by Katana Deflect & Flamethrower Airblast!)
	if utilDef.ability == "HoloFreeze" then
		local readyAt = st.abilityReadyAt[utilDef.id] or 0
		if now < readyAt then
			return
		end
		st.abilityReadyAt[utilDef.id] = now + utilDef.abilityCooldown * getEffectiveCooldownMult(st)
		launchSteppedProjectile(player, utilDef, head.Position, dir, 1.0, nil)
		return
	end

	-- 5. Charge-based Utilities (Medkit, War Horn, HoloDome, BouncePad, ChaosDice, Tripmine, Flashbang, Smoke, Solar, PulseOrb)
	local ammoBox = st.ammo[utilDef.id]
	local psRules = PrivateServerService.GetRules()
	if utilDef.magSize > 0 then
		if not psRules.infiniteAmmo then
			if ammoBox == nil or ammoBox.mag <= 0 then
				return
			end
			ammoBox.mag -= 1
		end
	else
		local readyAt = st.abilityReadyAt[utilDef.id] or 0
		if now < readyAt then
			return
		end
		st.abilityReadyAt[utilDef.id] = now + math.max(1.5, utilDef.abilityCooldown) * getEffectiveCooldownMult(st)
	end

	if utilDef.ability == "NanoHeal" then
		-- Hold-70HP long heal requires holding Utility slot uninterrupted for >= 1.25s; otherwise falls back to Tap-25HP quick heal!
		local lastActionAt = math.max(st.lastFireTime, st.lastMeleeTime, st.lastSlotSwitchAt)
		local validLongHeal = payload.holdHeal == true
			and st.equippedSlot == "Utility"
			and (now - lastActionAt) >= 1.25
		local healAmt = if validLongHeal then math.max(70, utilDef.longHeal) else math.max(25, utilDef.quickHeal)
		hum.Health = math.min(hum.MaxHealth, hum.Health + healAmt)
		Remotes.Get("StatusEffect"):FireClient(player, { kind = "Healed", duration = 1.2, amount = healAmt })
		return
	elseif utilDef.ability == "ElixirSurge" then
		-- Vital-Elixir: Q/RMB self-use = +50 HP + 3.5s +15% Speed Surge (+25 HP ally splash); LMB throw = 50 drain dmg splash
		local splashRad = math.max(10, utilDef.splashRadius)
		if payload.selfUse == true then
			local healSelf = math.max(50, utilDef.quickHeal)
			hum.Health = math.min(hum.MaxHealth, hum.Health + healSelf)
			Remotes.Get("StatusEffect"):FireClient(player, { kind = "Healed", duration = 1.4, amount = healSelf })
			Remotes.Get("StatusEffect"):FireClient(player, {
				kind = "SpeedBuff",
				duration = math.max(3.5, utilDef.abilityDuration),
				amount = if utilDef.speedBoostPct > 0 then utilDef.speedBoostPct / 100 else 0.15,
			})
			ReplicationService.BroadcastAction(player, { kind = "ElixirSurge", pos = root.Position, color = utilDef.accentColor })
			for _, tp in Players:GetPlayers() do
				if tp ~= player and tp.Character ~= nil and (CanDamagePlayersCallback == nil or not CanDamagePlayersCallback(player, tp)) then
					local tHrp = tp.Character:FindFirstChild("HumanoidRootPart")
					local tHum = tp.Character:FindFirstChildOfClass("Humanoid")
					if tHrp ~= nil and tHrp:IsA("BasePart") and tHum ~= nil and tHum.Health > 0 and (tHrp.Position - root.Position).Magnitude <= splashRad then
						tHum.Health = math.min(tHum.MaxHealth, tHum.Health + math.max(25, utilDef.longHeal))
						Remotes.Get("StatusEffect"):FireClient(tp, { kind = "Healed", duration = 1.2, amount = 25 })
					end
				end
			end
			return
		end
	elseif utilDef.ability == "SpeedHorn" then
		local boost = if utilDef.speedBoostPct > 0 then utilDef.speedBoostPct / 100 else 0.25
		Remotes.Get("StatusEffect"):FireClient(player, { kind = "SpeedBuff", duration = math.max(6, utilDef.abilityDuration), amount = boost })
		Remotes.Get("CombatVfx"):FireAllClients({ kind = "Deflect", pos = root.Position, color = utilDef.accentColor })
		ReplicationService.BroadcastAction(player, { kind = "WarHorn", pos = root.Position, color = { 255, 196, 36 } })
		return
	elseif utilDef.ability == "ChaosBuff" then
		-- Deterministic fair cycling sport buff (Speed / Heal / Cooldown)
		local roll = (math.floor(now * 10) % 3) + 1
		if roll == 1 then
			Remotes.Get("StatusEffect"):FireClient(player, { kind = "SpeedBuff", duration = 6, amount = 0.30 })
		elseif roll == 2 then
			hum.Health = math.min(hum.MaxHealth, hum.Health + 35)
			Remotes.Get("StatusEffect"):FireClient(player, { kind = "Healed", duration = 1.2, amount = 35 })
		else
			st.abilityReadyAt = {}
			Remotes.Get("CombatVfx"):FireAllClients({ kind = "Deflect", pos = root.Position, color = utilDef.accentColor })
		end
		return
	elseif utilDef.ability == "DeployDome" then
		local rad = math.max(14, utilDef.domeRadius)
		local dome = Instance.new("Part")
		dome.Name = "HoloShieldDome"
		dome.Shape = Enum.PartType.Ball
		dome.Size = Vector3.new(rad * 2, rad * 2, rad * 2)
		dome.CFrame = CFrame.new(root.Position)
		dome.Anchored = true
		dome.CanCollide = false
		dome.CanQuery = false
		dome.Color = Color3.fromRGB(0, 229, 255)
		dome.Material = Enum.Material.ForceField
		dome.Transparency = 0.55
		dome:SetAttribute("HoloConstructHp", math.max(400, utilDef.domeHp))
		dome.Parent = Workspace
		trackHoloConstruct(dome)
		Debris:AddItem(dome, math.max(8, utilDef.abilityDuration))
		return
	elseif utilDef.ability == "DeployJumpPad" then
		local flatDir = Vector3.new(dir.X, 0, dir.Z)
		local padFwd = if flatDir.Magnitude > 0.01 then flatDir.Unit else root.CFrame.LookVector
		local pad = Instance.new("Part")
		pad.Name = "DeployedBouncePad"
		pad.Size = Vector3.new(7, 0.8, 7)
		pad.CFrame = CFrame.new(root.Position + padFwd * 6 - Vector3.new(0, 2.2, 0))
		pad.Anchored = true
		pad.CanCollide = true
		pad.Color = Color3.fromRGB(54, 242, 154)
		pad.Material = Enum.Material.Neon
		pad:SetAttribute("JumpBoost", math.max(88, utilDef.selfLaunchVelocity))
		CollectionService:AddTag(pad, "JumpPad")
		pad.Parent = Workspace
		trackHoloConstruct(pad)
		Debris:AddItem(pad, 25.0)
		return
	elseif utilDef.ability == "SubspaceMine" then
		local flatDir = Vector3.new(dir.X, 0, dir.Z)
		local mineFwd = if flatDir.Magnitude > 0.01 then flatDir.Unit else root.CFrame.LookVector
		local minePos = root.Position + mineFwd * 6 - Vector3.new(0, 2.0, 0)
		local mine = Instance.new("Part")
		mine.Name = "HoloSubspaceMine"
		mine.Size = Vector3.new(2.2, 0.6, 2.2)
		mine.CFrame = CFrame.new(minePos)
		mine.Anchored = true
		mine.CanCollide = false
		mine.Color = Color3.fromRGB(168, 85, 247)
		mine.Material = Enum.Material.Neon
		mine.Transparency = 0.65
		mine.Parent = Workspace
		table.insert(ActiveTripmines, {
			owner = player,
			pos = minePos,
			part = mine :: BasePart,
			weapon = utilDef,
			expiresAt = now + 35.0,
		})
		return
	elseif utilDef.ability == "RemoteSatchel" then
		-- Destroy any previous satchel cleanly so no part leaks when re-throwing!
		if st.satchelPart ~= nil and st.satchelPart.Parent ~= nil then
			st.satchelPart:Destroy()
		end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { char }
		local res = Workspace:Raycast(head.Position, dir * 55, rp)
		local stickPos = if res ~= nil then res.Position else (head.Position + dir * 24)
		local sat = Instance.new("Part")
		sat.Name = "HoloSatchel"
		sat.Size = Vector3.new(1.2, 0.5, 1.2)
		sat.CFrame = CFrame.new(stickPos)
		sat.Anchored = true
		sat.CanCollide = false
		sat.Color = Color3.fromRGB(255, 152, 32)
		sat.Material = Enum.Material.Neon
		sat.Parent = Workspace
		trackHoloConstruct(sat)
		st.satchelPos = stickPos
		st.satchelPart = sat
		return
	end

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
		elseif utilDef.ability == "DazzleFlash" then 1.0
		else 0.85

	task.delay(fuseTime, function()
		if proj.Parent == nil then
			return
		end
		local detPos = proj.Position
		proj:Destroy()

		if utilDef.ability == "SmokeScreen" then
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
			trackHoloConstruct(dome)
			Debris:AddItem(dome, utilDef.abilityDuration)
			return
		end

		if utilDef.ability == "SolarZone" then
			spawnSolarZoneAt(player, detPos, utilDef, utilDef.dropoffEnd, utilDef.abilityDuration)
			return
		end

		if utilDef.ability == "DazzleFlash" then
			Remotes.Get("CombatVfx"):FireAllClients({ kind = "Explosion", pos = detPos, radius = 14, color = { 255, 255, 255 } })
			local flashRp = RaycastParams.new()
			flashRp.FilterType = Enum.RaycastFilterType.Exclude
			for _, tp in Players:GetPlayers() do
				-- Team check: never blind teammates (owner can still self-flash if looking directly at own orb!)
				if tp ~= player and CanDamagePlayersCallback ~= nil and not CanDamagePlayersCallback(player, tp) then
					continue
				end
				local tc = tp.Character
				local tHead = if tc ~= nil then tc:FindFirstChild("Head") else nil
				if tc ~= nil and tHead ~= nil and tHead:IsA("BasePart") then
					local toFlash = detPos - tHead.Position
					local dist = toFlash.Magnitude
					local maxDist = math.max(36, utilDef.dropoffEnd)
					if dist <= maxDist then
						-- Strict Wall LoS occlusion check: solid cover blocks Flashbang blind!
						flashRp.FilterDescendantsInstances = { tc }
						local los = if dist > 0.25 then Workspace:Raycast(detPos, tHead.Position - detPos, flashRp) else nil
						if los == nil then
							local facingDot = if dist > 0.1 then tHead.CFrame.LookVector:Dot(toFlash.Unit) else 1
							local intensity = CombatMath.ComputeFlashIntensity(dist, maxDist, facingDot)
							if intensity > 0.1 then
								Remotes.Get("StatusEffect"):FireClient(tp, {
									kind = "Flash",
									duration = math.max(1.2, utilDef.blindDuration * intensity),
									amount = intensity,
								})
							end
						end
					end
				end
			end
			return
		end

		if utilDef.ability == "ElixirSurge" then
			local rad = math.max(10, utilDef.splashRadius)
			ReplicationService.BroadcastAction(player, { kind = "ElixirSurge", pos = detPos, color = utilDef.accentColor })
			for _, tp in Players:GetPlayers() do
				local tc = tp.Character
				local tHrp = if tc ~= nil then tc:FindFirstChild("HumanoidRootPart") else nil
				local tHum = if tc ~= nil then tc:FindFirstChildOfClass("Humanoid") else nil
				if tc ~= nil and tHrp ~= nil and tHrp:IsA("BasePart") and tHum ~= nil and tHum.Health > 0 and (tHrp.Position - detPos).Magnitude <= rad then
					if tp == player then
						tHum.Health = math.min(tHum.MaxHealth, tHum.Health + math.max(50, utilDef.quickHeal))
						Remotes.Get("StatusEffect"):FireClient(player, { kind = "Healed", duration = 1.4, amount = 50 })
						Remotes.Get("StatusEffect"):FireClient(player, { kind = "SpeedBuff", duration = 3.5, amount = 0.15 })
					elseif CanDamagePlayersCallback ~= nil and CanDamagePlayersCallback(player, tp) then
						applyDamageToModel(player, tc, math.max(50, utilDef.damage), false, false, utilDef, tHrp.Position, nil)
					else
						tHum.Health = math.min(tHum.MaxHealth, tHum.Health + math.max(25, utilDef.longHeal))
						Remotes.Get("StatusEffect"):FireClient(tp, { kind = "Healed", duration = 1.2, amount = 25 })
					end
				end
			end
			for _, tagName in { "TowerBot", "PracticeBot" } do
				for _, botInst in CollectionService:GetTagged(tagName) do
					if botInst:IsA("Model") then
						local bRoot = botInst.PrimaryPart or botInst:FindFirstChild("HumanoidRootPart")
						if bRoot ~= nil and bRoot:IsA("BasePart") and (bRoot.Position - detPos).Magnitude <= rad then
							applyDamageToModel(player, botInst, math.max(50, utilDef.damage), false, false, utilDef, bRoot.Position, nil)
						end
					end
				end
			end
			return
		end

		applyAoEExplosion(player, detPos, utilDef.damage, utilDef.minDamage, utilDef.dropoffEnd, GameConfig.pulseOrbSelfBoost, utilDef, true)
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
		if st == nil or typeof(slotName) ~= "string" or st.forcedWeaponId ~= nil then
			return
		end
		if slotName == "Primary" or slotName == "Secondary" or slotName == "Melee" or slotName == "Utility" then
			if st.equippedSlot == slotName then
				return
			end
			st.equippedSlot = slotName
			st.lastSlotSwitchAt = os.clock()
			st.reloadingUntil = 0
			st.reloadToken += 1
			st.shieldRaised = false
			local eq = CombatService.GetEquippedWeapon(player)
			local swapDelay = if eq ~= nil
				then (if eq.id == "volt_19" or eq.ability == "Backstab" then 0.18 else math.min(0.42, eq.equipCooldown * 0.42))
				else 0.18
			st.equipReadyAt = st.lastSlotSwitchAt + math.max(0, swapDelay - 0.08)
			ReplicationService.SyncPlayerWeapon(player, if eq ~= nil then eq.id else nil, getActiveLoadout(player, st))
		end
	end)

	Remotes.Get("FireWeapon").OnServerEvent:Connect(handleFire)
	Remotes.Get("ReloadWeapon").OnServerEvent:Connect(handleReload)
	Remotes.Get("MeleeAction").OnServerEvent:Connect(handleMelee)
	Remotes.Get("ThrowUtility").OnServerEvent:Connect(handleThrowUtility)

	-- Dedicated 20Hz (0.05s) Anti-Tunneling Subspace Tripmine Proximity Loop (with team check + selfLaunchVelocity!)
	task.spawn(function()
		while true do
			if #ActiveTripmines > 0 then
				local now = os.clock()
				for i = #ActiveTripmines, 1, -1 do
					local m = ActiveTripmines[i]
					if now >= m.expiresAt or m.part.Parent == nil then
						if m.part.Parent ~= nil then
							m.part:Destroy()
						end
						table.remove(ActiveTripmines, i)
					else
						local detonated = false
						local launchVel = math.max(58, m.weapon.selfLaunchVelocity)
						for _, tp in Players:GetPlayers() do
							if tp ~= m.owner and tp.Character ~= nil then
								if CanDamagePlayersCallback ~= nil and not CanDamagePlayersCallback(m.owner, tp) then
									continue
								end
								local hrp = tp.Character:FindFirstChild("HumanoidRootPart")
								if hrp ~= nil and hrp:IsA("BasePart") and (hrp.Position - m.pos).Magnitude <= 9.2 then
									m.part:Destroy()
									table.remove(ActiveTripmines, i)
									applyAoEExplosion(m.owner, m.pos, math.max(70, m.weapon.damage), 25, 16, launchVel, m.weapon, true)
									detonated = true
									break
								end
							end
						end
						if not detonated then
							for _, tagName in { "TowerBot", "PracticeBot" } do
								for _, botInst in CollectionService:GetTagged(tagName) do
									if botInst:IsA("Model") then
										local bRoot = botInst.PrimaryPart or botInst:FindFirstChild("HumanoidRootPart")
										if bRoot ~= nil and bRoot:IsA("BasePart") and (bRoot.Position - m.pos).Magnitude <= 9.2 then
											m.part:Destroy()
											table.remove(ActiveTripmines, i)
											applyAoEExplosion(m.owner, m.pos, math.max(70, m.weapon.damage), 25, 16, launchVel, m.weapon, true)
											detonated = true
											break
										end
									end
								end
								if detonated then
									break
								end
							end
						end
					end
				end
			end
			task.wait(0.05)
		end
	end)

	-- Periodic Solar-Pool tick, Hybrid-Edge rechargeable reserve, HazardWater & BounceLava checks
	task.spawn(function()
		local hybridRechargeClock = 0
		while true do
			local now = os.clock()
			hybridRechargeClock += 0.35
			if hybridRechargeClock >= 1.1 then
				hybridRechargeClock = 0
				local hybridDef = WeaponConfig.Get("hybrid_edge")
				if hybridDef ~= nil then
					for _, st in States do
						local hBox = st.ammo["hybrid_edge"]
						if hBox ~= nil and hBox.mag < hybridDef.magSize then
							hBox.mag = math.min(hybridDef.magSize, hBox.mag + 1)
						end
					end
				end
			end
			-- 1. Active Solar-Pool zones
			for i = #ActiveSolarZones, 1, -1 do
				local zone = ActiveSolarZones[i]
				if now >= zone.expiresAt or zone.part.Parent == nil then
					if zone.part.Parent ~= nil then
						zone.part:Destroy()
					end
					table.remove(ActiveSolarZones, i)
				else
					local tickDmg = math.floor(math.max(20, zone.weapon.dps) * 0.4 + 0.5)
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
					for _, tagName in { "TowerBot", "PracticeBot" } do
						for _, botInst in CollectionService:GetTagged(tagName) do
							if botInst:IsA("Model") then
								local bRoot = botInst.PrimaryPart or botInst:FindFirstChild("HumanoidRootPart")
								if bRoot ~= nil and bRoot:IsA("BasePart") then
									local flatDist = Vector3.new(bRoot.Position.X - zone.pos.X, 0, bRoot.Position.Z - zone.pos.Z).Magnitude
									if flatDist <= zone.radius and math.abs(bRoot.Position.Y - zone.pos.Y) <= 8 then
										applyDamageToModel(zone.owner, botInst, tickDmg, false, false, zone.weapon, bRoot.Position, nil)
									end
								end
							end
						end
					end
				end
			end

			-- 2. Environmental Map Hazards: HazardWater & BounceLava
			local hazards = CollectionService:GetTagged("HazardWater")
			local lavas = CollectionService:GetTagged("BounceLava")
			if #hazards > 0 or #lavas > 0 then
				for _, p in Players:GetPlayers() do
					local c = p.Character
					local hrp = if c ~= nil then c:FindFirstChild("HumanoidRootPart") else nil
					local hum = if c ~= nil then c:FindFirstChildOfClass("Humanoid") else nil
					if c ~= nil and hrp ~= nil and hrp:IsA("BasePart") and hum ~= nil and hum.Health > 0 then
						for _, hInst in hazards do
							if hInst:IsA("BasePart") then
								local lp = hInst.CFrame:PointToObjectSpace(hrp.Position)
								local half = hInst.Size * 0.5
								if math.abs(lp.X) <= half.X and math.abs(lp.Z) <= half.Z and math.abs(lp.Y) <= (half.Y + 2.5) then
									hum.Health = 0
									break
								end
							end
						end
						local st = States[p]
						if hum.Health > 0 and st ~= nil and (now - st.lastLavaBounceAt) >= 0.45 then
							for _, lInst in lavas do
								if lInst:IsA("BasePart") then
									local lp = lInst.CFrame:PointToObjectSpace(hrp.Position)
									local half = lInst.Size * 0.5
									if math.abs(lp.X) <= half.X and math.abs(lp.Z) <= half.Z and math.abs(lp.Y) <= (half.Y + 2.6) then
										st.lastLavaBounceAt = now
										st.lavaBounceCount = math.min(6, st.lavaBounceCount + 1)
										local lavaDmg = math.min(
											GameConfig.bounceLavaMaxDmg,
											GameConfig.bounceLavaMinDmg + (st.lavaBounceCount - 1) * 12
										)
										hum:TakeDamage(lavaDmg)
										hrp.AssemblyLinearVelocity = Vector3.new(
											hrp.AssemblyLinearVelocity.X,
											GameConfig.bounceLavaVelocity,
											hrp.AssemblyLinearVelocity.Z
										)
										break
									end
								end
							end
						end
					end
				end
			end

			task.wait(0.35)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		local st = States[player]
		if st ~= nil and st.satchelPart ~= nil and st.satchelPart.Parent ~= nil then
			st.satchelPart:Destroy()
		end
		States[player] = nil
		IncomingDamageLog[player] = nil
	end)
end

return CombatService
