--!strict

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CompetitiveConfig = require(Shared:WaitForChild("CompetitiveConfig"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local TowerConfig = require(Shared:WaitForChild("TowerConfig"))

local ClanService = require(script.Parent.ClanService)
local CombatService = require(script.Parent.CombatService)
local DataService = require(script.Parent.DataService)
local PrivateServerService = require(script.Parent.PrivateServerService)
local TrainingService = require(script.Parent.TrainingService)
local WorldBuilder = require(script.Parent.WorldBuilder)

type DownedInfo = {
	downedAt: number,
	reviveSec: number,
	beacon: BasePart?,
	deadForWave: boolean,
}

type ActiveBot = {
	model: Model,
	def: TowerConfig.EnemyDef,
	alive: boolean,
	nextFireAt: number,
	nextSpecialAt: number,
	strafeDir: number,
	strafeSwitchAt: number,
	telegraphUntil: number,
	telegraphPart: BasePart?,
	sweepingUntil: number,
	nextSweepTickAt: number,
	sweepAngle: number,
}

type TowerRun = {
	players: { Player },
	wave: number,
	phase: string,
	bots: { ActiveBot },
	downed: { [Player]: DownedInfo },
	activeBoss: ActiveBot?,
	bossTelegraph: boolean,
	aborted: boolean,
	botFolder: Folder,
}

local TowerService = {}

local WorldDataRef: WorldBuilder.WorldData? = nil
local IsInPvpMatchFn: ((player: Player) -> boolean)? = nil
local ActiveRun: TowerRun? = nil
local PlayerInTower: { [Player]: boolean } = {}
local LastActionAt: { [Player]: number } = {}
local ForceStartRequested = false
local Started = false

local COL_SLATE = Color3.fromRGB(22, 27, 38)
local COL_SLATE_DARK = Color3.fromRGB(14, 18, 26)
local COL_CONCRETE = Color3.fromRGB(224, 232, 244)
local COL_TITANIUM = Color3.fromRGB(109, 120, 140)
local COL_WARNING = Color3.fromRGB(255, 64, 52)
local COL_REVIVE = Color3.fromRGB(255, 200, 32)

local function rgbFromList(arr: { number }): Color3
	return Color3.fromRGB(arr[1] or 0, arr[2] or 229, arr[3] or 255)
end

local function makeBotPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	col: Color3,
	mat: Enum.Material,
	transparency: number?,
	canQuery: boolean
): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = canQuery
	p.CanTouch = false
	p.Color = col
	p.Material = mat
	p.Transparency = transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function buildTowerBot(def: TowerConfig.EnemyDef, spawnCf: CFrame, parentFolder: Folder, serial: number): Model
	local s = if def.id == "boss_nexus_overlord"
		then 2.05
		elseif def.id == "mini_boss_warden" then 1.50
		elseif def.id == "holo_aegis" then 1.15
		elseif def.id == "holo_scout" then 0.92
		else 1.0
	local accent = rgbFromList(def.accentColor)

	local bot = Instance.new("Model")
	bot.Name = `TowerBot_{def.id}_{serial}`

	-- 4-Layer Bloodless Holo-Bot Chassis (HRP & Head queryable for crisp hitboxes & headshots)
	local hrp = makeBotPart(bot, "HumanoidRootPart", Vector3.new(2.2, 2.6, 1.3) * s, spawnCf, COL_SLATE, Enum.Material.SmoothPlastic, nil, true)
	makeBotPart(bot, "TorsoArmor", Vector3.new(2.45, 2.25, 1.45) * s, spawnCf * CFrame.new(0, 0.15 * s, 0), COL_CONCRETE, Enum.Material.SmoothPlastic, nil, false)
	makeBotPart(bot, "ChestPlate", Vector3.new(1.85, 1.35, 1.55) * s, spawnCf * CFrame.new(0, 0.35 * s, 0), COL_SLATE_DARK, Enum.Material.Metal, nil, false)
	makeBotPart(bot, "HoloCore", Vector3.new(0.85, 0.85, 1.62) * s, spawnCf * CFrame.new(0, 0.35 * s, 0), accent, Enum.Material.Neon, nil, false)
	makeBotPart(bot, "ShoulderL", Vector3.new(0.9, 0.9, 1.35) * s, spawnCf * CFrame.new(-1.55 * s, 0.85 * s, 0), COL_TITANIUM, Enum.Material.Metal, nil, false)
	makeBotPart(bot, "ShoulderR", Vector3.new(0.9, 0.9, 1.35) * s, spawnCf * CFrame.new(1.55 * s, 0.85 * s, 0), COL_TITANIUM, Enum.Material.Metal, nil, false)
	makeBotPart(bot, "LegL", Vector3.new(0.84, 2.1, 0.94) * s, spawnCf * CFrame.new(-0.56 * s, -2.25 * s, 0), COL_SLATE_DARK, Enum.Material.Metal, nil, false)
	makeBotPart(bot, "LegR", Vector3.new(0.84, 2.1, 0.94) * s, spawnCf * CFrame.new(0.56 * s, -2.25 * s, 0), COL_SLATE_DARK, Enum.Material.Metal, nil, false)
	makeBotPart(bot, "Head", Vector3.new(1.46, 1.46, 1.46) * s, spawnCf * CFrame.new(0, 2.20 * s, 0), COL_CONCRETE, Enum.Material.SmoothPlastic, nil, true)
	makeBotPart(bot, "HelmetCrown", Vector3.new(1.56, 0.44, 1.56) * s, spawnCf * CFrame.new(0, 2.76 * s, 0), COL_SLATE, Enum.Material.Metal, nil, false)
	makeBotPart(bot, "Visor", Vector3.new(1.30, 0.38, 0.18) * s, spawnCf * CFrame.new(0, 2.24 * s, -0.72 * s), accent, Enum.Material.Neon, nil, false)

	-- Archetype-distinct silhouettes (Aegis front holo-shield, Boss twin pylons & crown fin)
	if def.id == "holo_aegis" then
		makeBotPart(bot, "FrontHoloShield", Vector3.new(3.4, 4.4, 0.28) * s, spawnCf * CFrame.new(0, 0.25 * s, -1.65 * s), accent, Enum.Material.Neon, 0.42, false)
		makeBotPart(bot, "ShieldFrameTop", Vector3.new(3.6, 0.24, 0.36) * s, spawnCf * CFrame.new(0, 2.45 * s, -1.65 * s), COL_TITANIUM, Enum.Material.Metal, nil, false)
	elseif def.isBoss then
		makeBotPart(bot, "BossCrestL", Vector3.new(0.45, 2.2, 0.7) * s, spawnCf * CFrame.new(-1.8 * s, 2.1 * s, 0.25 * s), accent, Enum.Material.Neon, nil, false)
		makeBotPart(bot, "BossCrestR", Vector3.new(0.45, 2.2, 0.7) * s, spawnCf * CFrame.new(1.8 * s, 2.1 * s, 0.25 * s), accent, Enum.Material.Neon, nil, false)
		makeBotPart(bot, "BossHaloRing", Vector3.new(3.2, 0.26, 3.2) * s, spawnCf * CFrame.new(0, 3.45 * s, 0), accent, Enum.Material.Neon, 0.25, false)
	end

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = def.hp
	hum.Health = def.hp
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.Parent = bot

	bot.PrimaryPart = hrp
	bot:SetAttribute("IsTowerBot", true)
	bot:SetAttribute("TowerEnemyId", def.id)
	bot:SetAttribute("FrontMitigation", def.frontMitigation)
	bot:SetAttribute("IsBoss", def.isBoss)
	CollectionService:AddTag(bot, "TowerBot")
	bot.Parent = parentFolder
	return bot
end

local function spawnLaserVisual(fromPos: Vector3, toPos: Vector3, col: Color3, thickness: number, lifetime: number)
	local delta = toPos - fromPos
	local len = delta.Magnitude
	if len < 0.2 then
		return
	end
	local beam = Instance.new("Part")
	beam.Name = "TowerLaserBeam"
	beam.Size = Vector3.new(thickness, thickness, len)
	beam.CFrame = CFrame.lookAt(fromPos + delta * 0.5, toPos)
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Color = col
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.2
	beam.Parent = Workspace
	Debris:AddItem(beam, lifetime)
end

local function spawnTelegraphRing(pos: Vector3, radius: number, col: Color3, duration: number): BasePart
	local ring = Instance.new("Part")
	ring.Name = "TowerTelegraphRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.4, radius * 2, radius * 2)
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Color = col
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.42
	ring.Parent = Workspace
	Debris:AddItem(ring, duration)
	return ring
end

local function teleportPlayerAsync(player: Player, cf: CFrame, maxHp: number)
	player:SetAttribute("ActiveMatchMaxHp", maxHp)
	local char = player.Character
	local existingHum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	if char == nil or existingHum == nil or existingHum.Health <= 0 or existingHum:GetState() == Enum.HumanoidStateType.Dead then
		player:LoadCharacterAsync()
		char = player.Character
	end
	if char == nil then
		return
	end
	PrivateServerService.ApplyToCharacter(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum ~= nil then
		hum.UseJumpPower = true
		hum.MaxHealth = maxHp
		hum.Health = maxHp
		hum.WalkSpeed = GameConfig.baseWalkSpeed
		hum.JumpPower = GameConfig.jumpPower
	end
	char:PivotTo(cf)
	CombatService.ResetLoadoutAmmo(player)
end

local function clearDownedState(run: TowerRun, player: Player)
	local info = run.downed[player]
	if info ~= nil then
		if info.beacon ~= nil and info.beacon.Parent ~= nil then
			info.beacon:Destroy()
		end
		run.downed[player] = nil
	end
end

local function isPlayerStandingAlive(run: TowerRun, player: Player): boolean
	if player.Parent == nil or run.downed[player] ~= nil then
		return false
	end
	local char = player.Character
	local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	return hum ~= nil and hum.Health > 0
end

local function countAliveBots(run: TowerRun): number
	local n = 0
	for _, b in run.bots do
		if b.alive and b.model.Parent ~= nil then
			local hum = b.model:FindFirstChildOfClass("Humanoid")
			if hum ~= nil and hum.Health > 0 then
				n += 1
			else
				b.alive = false
			end
		end
	end
	return n
end

local function broadcastTowerState(run: TowerRun, intermissionLeft: number?)
	local bossHp = 0
	local bossMaxHp = 0
	local bossNameKey: string? = nil
	local boss = run.activeBoss
	if boss ~= nil and boss.alive and boss.model.Parent ~= nil then
		local bHum = boss.model:FindFirstChildOfClass("Humanoid")
		if bHum ~= nil and bHum.Health > 0 then
			bossHp = math.floor(bHum.Health + 0.5)
			bossMaxHp = math.floor(bHum.MaxHealth + 0.5)
			bossNameKey = boss.def.nameKey
		end
	end

	local downedName: string? = nil
	local reviveRatio = 0
	local downedLeftSec = 0
	local now = os.clock()
	for p, info in run.downed do
		if not info.deadForWave and p.Parent ~= nil then
			downedName = p.Name
			reviveRatio = math.clamp(info.reviveSec / TowerConfig.reviveDurationSec, 0, 1)
			downedLeftSec = math.max(0, math.ceil(TowerConfig.downedTimeoutSec - (now - info.downedAt)))
			break
		end
	end

	local payload: { [string]: unknown } = {
		active = true,
		phase = run.phase,
		wave = run.wave,
		maxWaves = #TowerConfig.Waves,
		enemiesLeft = countAliveBots(run),
		bossHp = bossHp,
		bossMaxHp = bossMaxHp,
		bossNameKey = bossNameKey,
		bossTelegraph = run.bossTelegraph,
		downedName = downedName,
		reviveRatio = reviveRatio,
		downedLeftSec = downedLeftSec,
	}
	if intermissionLeft ~= nil then
		payload.intermissionLeft = intermissionLeft
	end

	local re = Remotes.Get("TowerUpdate")
	for _, p in run.players do
		if p.Parent ~= nil then
			local perPlayer = table.clone(payload)
			perPlayer.isSelfDowned = run.downed[p] ~= nil
			re:FireClient(p, perPlayer)
		end
	end
end

local function applyBotDamageToPlayer(run: TowerRun, player: Player, dmg: number, attackerPos: Vector3?)
	if not isPlayerStandingAlive(run, player) or dmg <= 0 then
		return
	end
	local char = player.Character
	local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
	local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
	if char == nil or hum == nil or hrp == nil or not hrp:IsA("BasePart") then
		return
	end

	Remotes.Get("DamageTaken"):FireClient(player, {
		attackerPos = attackerPos or hrp.Position,
		damage = math.max(1, math.floor(dmg + 0.5)),
		weaponId = "ion_beam",
	})

	local remaining = hum.Health - dmg
	if remaining > 1 then
		hum.Health = remaining
		return
	end

	-- Enter Server-Authoritative Co-Op Downed State (2.5s revive within 8 studs -> 75 HP!)
	hum.Health = 1
	hum.WalkSpeed = 4
	hum.JumpPower = 0

	local beacon = Instance.new("Part")
	beacon.Name = `ReviveBeacon_{player.UserId}`
	beacon.Shape = Enum.PartType.Cylinder
	beacon.Size = Vector3.new(18, 2.6, 2.6)
	beacon.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(90))
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.CanQuery = false
	beacon.CanTouch = false
	beacon.Color = COL_REVIVE
	beacon.Material = Enum.Material.Neon
	beacon.Transparency = 0.55
	beacon.Parent = run.botFolder

	run.downed[player] = {
		downedAt = os.clock(),
		reviveSec = 0,
		beacon = beacon,
		deadForWave = false,
	}
end

local function updateDownedAndRevives(run: TowerRun, dt: number, perchCf: CFrame)
	local now = os.clock()
	for p, info in run.downed do
		if p.Parent == nil then
			clearDownedState(run, p)
			continue
		end
		if info.deadForWave then
			continue
		end
		local dChar = p.Character
		local dHrp = if dChar ~= nil then dChar:FindFirstChild("HumanoidRootPart") else nil
		local dHum = if dChar ~= nil then dChar:FindFirstChildOfClass("Humanoid") else nil
		if dChar == nil or dHrp == nil or not dHrp:IsA("BasePart") or dHum == nil then
			info.deadForWave = true
			continue
		end
		-- Keep downed player alive at 1 HP until revived or timeout expires
		if dHum.Health <= 0 then
			dHum.Health = 1
		end
		if info.beacon ~= nil and info.beacon.Parent ~= nil then
			info.beacon.CFrame = CFrame.new(dHrp.Position + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(90))
		end

		local hasRescuer = false
		for _, mate in run.players do
			if mate ~= p and isPlayerStandingAlive(run, mate) then
				local mChar = mate.Character
				local mHrp = if mChar ~= nil then mChar:FindFirstChild("HumanoidRootPart") else nil
				if mHrp ~= nil and mHrp:IsA("BasePart") then
					if (mHrp.Position - dHrp.Position).Magnitude <= TowerConfig.reviveRadiusStuds then
						hasRescuer = true
						break
					end
				end
			end
		end

		info.reviveSec = TowerConfig.ComputeReviveProgress(info.reviveSec, dt, hasRescuer)
		if info.reviveSec >= TowerConfig.reviveDurationSec then
			clearDownedState(run, p)
			dHum.Health = math.min(dHum.MaxHealth, TowerConfig.reviveRestoreHp)
			dHum.WalkSpeed = GameConfig.baseWalkSpeed
			dHum.JumpPower = GameConfig.jumpPower
			Remotes.Get("StatusEffect"):FireClient(p, { kind = "Healed", duration = 1.4, amount = TowerConfig.reviveRestoreHp })
		elseif (now - info.downedAt) >= TowerConfig.downedTimeoutSec then
			info.deadForWave = true
			if info.beacon ~= nil and info.beacon.Parent ~= nil then
				info.beacon:Destroy()
				info.beacon = nil
			end
			dChar:PivotTo(perchCf)
		end
	end
end

local function cleanupRun(run: TowerRun, returnToLobby: boolean)
	local wd = WorldDataRef
	for _, b in run.bots do
		if b.telegraphPart ~= nil and b.telegraphPart.Parent ~= nil then
			b.telegraphPart:Destroy()
			b.telegraphPart = nil
		end
		if b.model.Parent ~= nil then
			b.model:Destroy()
		end
	end
	table.clear(run.bots)
	for p in run.downed do
		clearDownedState(run, p)
	end
	if run.botFolder.Parent ~= nil then
		run.botFolder:Destroy()
	end
	CombatService.ClearArenaHazards()
	for _, p in run.players do
		PlayerInTower[p] = nil
		CombatService.SetMatchModifiers(p, nil, 1.0, nil, {}, 1.0)
		if p.Parent ~= nil then
			Remotes.Get("TowerUpdate"):FireClient(p, { active = false })
			if returnToLobby and wd ~= nil then
				teleportPlayerAsync(p, wd.lobbySpawn, PrivateServerService.GetRules().maxHp)
			end
			p:SetAttribute("ActiveMatchMaxHp", nil)
		end
	end
	if ActiveRun == run then
		ActiveRun = nil
	end
end

local function removePlayerFromRun(player: Player)
	local run = ActiveRun
	if run == nil or not PlayerInTower[player] then
		return
	end
	PlayerInTower[player] = nil
	clearDownedState(run, player)
	for i = #run.players, 1, -1 do
		if run.players[i] == player then
			table.remove(run.players, i)
		end
	end
	CombatService.SetMatchModifiers(player, nil, 1.0, nil, {}, 1.0)
	if player.Parent ~= nil then
		Remotes.Get("TowerUpdate"):FireClient(player, { active = false })
		local wd = WorldDataRef
		if wd ~= nil then
			teleportPlayerAsync(player, wd.lobbySpawn, PrivateServerService.GetRules().maxHp)
		end
		player:SetAttribute("ActiveMatchMaxHp", nil)
	end
	if #run.players == 0 then
		run.aborted = true
	end
end

local function collectBotSpawns(arena: WorldBuilder.ArenaRef): { CFrame }
	local out: { CFrame } = {}
	if arena.botSpawnPoints ~= nil then
		for _, part in arena.botSpawnPoints do
			local cfAttr = part:GetAttribute("SpawnCFrame")
			if typeof(cfAttr) == "CFrame" then
				table.insert(out, cfAttr)
			else
				table.insert(out, CFrame.new(part.Position + Vector3.new(0, 3.6, 0)))
			end
		end
	end
	if #out == 0 then
		for _, inst in CollectionService:GetTagged("BotSpawnPoint") do
			if inst:IsA("BasePart") and inst:IsDescendantOf(arena.folder) then
				local cfAttr = inst:GetAttribute("SpawnCFrame")
				if typeof(cfAttr) == "CFrame" then
					table.insert(out, cfAttr)
				else
					table.insert(out, CFrame.new(inst.Position + Vector3.new(0, 3.6, 0)))
				end
			end
		end
	end
	if #out == 0 then
		for _, cf in arena.teamBSpawns do
			table.insert(out, cf)
		end
	end
	if #out == 0 then
		local origin = MapRegistry.HoloTowerArena.originOffset
		local base = Vector3.new(origin[1], origin[2] + 4, origin[3])
		for idx = 1, 6 do
			local ang = (idx / 6) * math.pi * 2
			table.insert(out, CFrame.new(base + Vector3.new(math.cos(ang) * 76, 0, math.sin(ang) * 76)))
		end
	end
	return out
end

local function startTowerRun(participants: { Player })
	local wd = WorldDataRef
	if wd == nil or ActiveRun ~= nil or #participants == 0 then
		return
	end
	local arena = wd.arenas[TowerConfig.arenaId]
	if arena == nil then
		return
	end

	local botFolder = Instance.new("Folder")
	botFolder.Name = "HoloTowerActiveBots"
	botFolder.Parent = arena.folder

	local run: TowerRun = {
		players = table.clone(participants),
		wave = 0,
		phase = "Starting",
		bots = {},
		downed = {},
		activeBoss = nil,
		bossTelegraph = false,
		aborted = false,
		botFolder = botFolder,
	}
	ActiveRun = run

	for idx, p in run.players do
		PlayerInTower[p] = true
		TrainingService.ForceExitTraining(p)
		CombatService.ResetDamageLog(p)
		CombatService.SetMatchModifiers(p, nil, 1.0, nil, {}, 1.0)
		local sp = arena.teamASpawns[((idx - 1) % math.max(1, #arena.teamASpawns)) + 1]
			or CFrame.new(
				MapRegistry.HoloTowerArena.originOffset[1],
				MapRegistry.HoloTowerArena.originOffset[2] + 5,
				MapRegistry.HoloTowerArena.originOffset[3] + 50
			)
		teleportPlayerAsync(p, sp, GameConfig.maxHp)
	end

	local botSpawns = collectBotSpawns(arena)
	local origin = MapRegistry.HoloTowerArena.originOffset
	local arenaCenter = Vector3.new(origin[1], origin[2], origin[3])
	local halfBound = math.min(MapRegistry.HoloTowerArena.sizeX, MapRegistry.HoloTowerArena.sizeZ) * 0.5 - 14
	local bossAttr = if arena.bossPedestal ~= nil then arena.bossPedestal:GetAttribute("BossSpawnCFrame") else nil
	local bossSpawnCf = if typeof(bossAttr) == "CFrame"
		then bossAttr
		elseif arena.bossPedestal ~= nil then CFrame.new(arena.bossPedestal.Position + Vector3.new(0, 6.2, 0))
		else CFrame.new(arenaCenter + Vector3.new(0, 6.2, 0))
	local perchCf = CFrame.new(arenaCenter + Vector3.new(0, 34, 88))

	task.spawn(function()
		local serial = 0
		for waveIndex = 1, #TowerConfig.Waves do
			if run.aborted or #run.players == 0 then
				break
			end
			local waveDef = TowerConfig.Waves[waveIndex]
			run.wave = waveDef.wave
			run.phase = "Wave"
			run.activeBoss = nil
			run.bossTelegraph = false
			table.clear(run.bots)

			local spawnQueue: { string } = {}
			for _ = 1, waveDef.scouts do
				table.insert(spawnQueue, "holo_scout")
			end
			for _ = 1, waveDef.marksmen do
				table.insert(spawnQueue, "holo_marksman")
			end
			for _ = 1, waveDef.aegis do
				table.insert(spawnQueue, "holo_aegis")
			end
			if waveDef.boss ~= nil then
				table.insert(spawnQueue, waveDef.boss)
			end

			local nowInit = os.clock()
			for idx, enemyId in spawnQueue do
				local def = TowerConfig.GetEnemy(enemyId)
				if def ~= nil then
					serial += 1
					local spCf = if def.isBoss
						then bossSpawnCf
						else botSpawns[((idx - 1) % #botSpawns) + 1]
					local model = buildTowerBot(def, spCf, run.botFolder, serial)
					local rec: ActiveBot = {
						model = model,
						def = def,
						alive = true,
						nextFireAt = nowInit + 0.9 + math.random() * 0.6,
						nextSpecialAt = nowInit + 4.5,
						strafeDir = if idx % 2 == 0 then 1 else -1,
						strafeSwitchAt = nowInit + 1.8,
						telegraphUntil = 0,
						telegraphPart = nil,
						sweepingUntil = 0,
						nextSweepTickAt = 0,
						sweepAngle = 0,
					}
					table.insert(run.bots, rec)
					if def.isBoss then
						run.activeBoss = rec
					end
				end
			end

			broadcastTowerState(run)

			local dt = 0.12
			local lastBroadcast = 0
			local squadWiped = false
			while not run.aborted and #run.players > 0 do
				local now = os.clock()
				updateDownedAndRevives(run, dt, perchCf)

				local standingPlayers: { Player } = {}
				for _, p in run.players do
					if isPlayerStandingAlive(run, p) then
						table.insert(standingPlayers, p)
					end
				end
				if #standingPlayers == 0 then
					squadWiped = true
					break
				end

				local aliveBotCount = 0
				local anyTelegraph = false

				for _, b in run.bots do
					if not b.alive or b.model.Parent == nil then
						continue
					end
					local bHum = b.model:FindFirstChildOfClass("Humanoid")
					local bRoot = b.model.PrimaryPart
					if bHum == nil or bHum.Health <= 0 or bRoot == nil then
						b.alive = false
						if b.telegraphPart ~= nil and b.telegraphPart.Parent ~= nil then
							b.telegraphPart:Destroy()
							b.telegraphPart = nil
						end
						continue
					end
					aliveBotCount += 1

					-- Pick nearest standing player
					local nearest: Player? = nil
					local nearestPos = Vector3.zero
					local nearestDist = math.huge
					for _, tp in standingPlayers do
						local tc = tp.Character
						local tHrp = if tc ~= nil then tc:FindFirstChild("HumanoidRootPart") else nil
						if tHrp ~= nil and tHrp:IsA("BasePart") then
							local d = (tHrp.Position - bRoot.Position).Magnitude
							if d < nearestDist then
								nearestDist = d
								nearest = tp
								nearestPos = tHrp.Position
							end
						end
					end

					if nearest ~= nil then
						local curPos = bRoot.Position
						local lookTarget = Vector3.new(nearestPos.X, curPos.Y, nearestPos.Z)
						local lookCf = if (lookTarget - curPos).Magnitude > 0.25
							then CFrame.lookAt(curPos, lookTarget)
							else bRoot.CFrame

						if now >= b.strafeSwitchAt then
							b.strafeDir = -b.strafeDir
							b.strafeSwitchAt = now + 1.5 + math.random() * 1.1
						end

						-- Analytical movement (approach up to preferred range, then strafe cleanly within arena bounds)
						local desiredRange = b.def.attackRange * 0.7
						local stepVec = Vector3.zero
						if nearestDist > desiredRange then
							stepVec += lookCf.LookVector * (b.def.walkSpeed * dt)
						else
							stepVec += lookCf.RightVector * (b.strafeDir * b.def.walkSpeed * 0.62 * dt)
						end
						local nextPos = curPos + Vector3.new(stepVec.X, 0, stepVec.Z)
						local clampedX = math.clamp(nextPos.X, arenaCenter.X - halfBound, arenaCenter.X + halfBound)
						local clampedZ = math.clamp(nextPos.Z, arenaCenter.Z - halfBound, arenaCenter.Z + halfBound)
						local finalPos = Vector3.new(clampedX, curPos.Y, clampedZ)
						local flatLook = Vector3.new(nearestPos.X, finalPos.Y, nearestPos.Z)
						-- WHY: Guard CFrame.lookAt against zero-length vectors when player overlaps bot (prevents NaN deletion)
						if (flatLook - finalPos).Magnitude > 0.05 then
							b.model:PivotTo(CFrame.lookAt(finalPos, flatLook))
						else
							b.model:PivotTo(CFrame.new(finalPos) * bRoot.CFrame.Rotation)
						end

						-- Boss Telegraphed Special Attack (1.1s Nexus Laser Sweep + AoE Orbs / Warden Shockwave)
						if b.def.isBoss and b.def.telegraphSec > 0 then
							if b.telegraphUntil > 0 then
								anyTelegraph = true
								if now >= b.telegraphUntil then
									b.telegraphUntil = 0
									if b.telegraphPart ~= nil and b.telegraphPart.Parent ~= nil then
										b.telegraphPart:Destroy()
										b.telegraphPart = nil
									end
									if b.def.laserSweepDamage > 0 then
										-- Nexus Overlord: 1.8s sweeping laser + telegraphed 28-dmg AoE orbs
										b.sweepingUntil = now + 1.8
										b.nextSweepTickAt = now
										b.sweepAngle = -0.65
										for _, spPlayer in standingPlayers do
											local sc = spPlayer.Character
											local sHrp = if sc ~= nil then sc:FindFirstChild("HumanoidRootPart") else nil
											if sHrp ~= nil and sHrp:IsA("BasePart") then
												local orbPos = Vector3.new(sHrp.Position.X, arenaCenter.Y + 0.5, sHrp.Position.Z)
												spawnTelegraphRing(orbPos, 8.5, COL_WARNING, 0.85)
												task.delay(0.85, function()
													if run.aborted or ActiveRun ~= run then
														return
													end
													for _, pCheck in run.players do
														if isPlayerStandingAlive(run, pCheck) and pCheck.Character ~= nil then
															local cHrp = pCheck.Character:FindFirstChild("HumanoidRootPart")
															if cHrp ~= nil and cHrp:IsA("BasePart") then
																if (cHrp.Position - orbPos).Magnitude <= 8.5 then
																	applyBotDamageToPlayer(run, pCheck, b.def.damage, orbPos)
																end
															end
														end
													end
												end)
											end
										end
									else
										-- Mini-Boss Holo-Warden: 24-stud shockwave pulse
										spawnTelegraphRing(Vector3.new(finalPos.X, arenaCenter.Y + 0.5, finalPos.Z), 24, rgbFromList(b.def.accentColor), 0.35)
										for _, spPlayer in standingPlayers do
											local sc = spPlayer.Character
											local sHrp = if sc ~= nil then sc:FindFirstChild("HumanoidRootPart") else nil
											if sHrp ~= nil and sHrp:IsA("BasePart") and (sHrp.Position - finalPos).Magnitude <= 24 then
												applyBotDamageToPlayer(run, spPlayer, b.def.damage, finalPos)
											end
										end
									end
									b.nextSpecialAt = now + 6.0
								end
							elseif b.sweepingUntil > now then
								anyTelegraph = true
								b.sweepAngle += dt * 0.85
								local baseSweepCf = if (flatLook - finalPos).Magnitude > 0.05
									then CFrame.lookAt(finalPos, flatLook)
									else (CFrame.new(finalPos) * bRoot.CFrame.Rotation)
								local sweepDir = (baseSweepCf * CFrame.Angles(0, b.sweepAngle, 0)).LookVector
								local beamStart = finalPos + Vector3.new(0, 2.2, 0)
								local beamEnd = beamStart + sweepDir * 95
								spawnLaserVisual(beamStart, beamEnd, COL_WARNING, 0.75, 0.14)
								if now >= b.nextSweepTickAt then
									b.nextSweepTickAt = now + 0.32
									for _, spPlayer in standingPlayers do
										local sc = spPlayer.Character
										local sHrp = if sc ~= nil then sc:FindFirstChild("HumanoidRootPart") else nil
										if sHrp ~= nil and sHrp:IsA("BasePart") then
											local rel = sHrp.Position - beamStart
											local proj = rel:Dot(sweepDir)
											if proj > 0 and proj < 95 then
												local perp = (rel - sweepDir * proj).Magnitude
												if perp <= 4.5 then
													applyBotDamageToPlayer(run, spPlayer, b.def.laserSweepDamage, beamStart)
												end
											end
										end
									end
								end
							elseif now >= b.nextSpecialAt then
								b.telegraphUntil = now + b.def.telegraphSec
								anyTelegraph = true
								b.telegraphPart = spawnTelegraphRing(
									Vector3.new(finalPos.X, arenaCenter.Y + 0.6, finalPos.Z),
									if b.def.laserSweepDamage > 0 then 28 else 24,
									COL_WARNING,
									b.def.telegraphSec + 0.1
								)
							end
						end

						-- Standard Primary Bot Attack
						if b.telegraphUntil == 0 and b.sweepingUntil <= now and now >= b.nextFireAt and nearestDist <= b.def.attackRange then
							b.nextFireAt = now + b.def.fireInterval
							local muzzle = finalPos + Vector3.new(0, 1.5, 0)
							local aimDelta = nearestPos - muzzle
							if aimDelta.Magnitude > 0.05 then
								local rp = RaycastParams.new()
								rp.FilterType = Enum.RaycastFilterType.Exclude
								rp.FilterDescendantsInstances = { run.botFolder }
								local hit = Workspace:Raycast(muzzle, aimDelta.Unit * (b.def.attackRange + 4), rp)
								local tChar = nearest.Character
								spawnLaserVisual(muzzle, if hit ~= nil then hit.Position else nearestPos, rgbFromList(b.def.accentColor), 0.24, 0.12)
								if hit ~= nil and tChar ~= nil and hit.Instance:IsDescendantOf(tChar) then
									applyBotDamageToPlayer(run, nearest, b.def.damage, muzzle)
								end
							end
						end
					end
				end

				run.bossTelegraph = anyTelegraph
				if aliveBotCount == 0 then
					break
				end
				if (now - lastBroadcast) >= 0.25 then
					lastBroadcast = now
					broadcastTowerState(run)
				end
				task.wait(dt)
			end

			if run.aborted or #run.players == 0 then
				break
			end

			if squadWiped then
				run.phase = "Defeat"
				run.bossTelegraph = false
				broadcastTowerState(run)
				task.wait(4)
				break
			end

			-- Wave Cleared: Grant rewards, persist towerBestWave, Clan XP, revive squad & full recharge!
			for _, p in run.players do
				if p.Parent ~= nil then
					DataService.GrantRewards(p, waveDef.rewardKeys, waveDef.rewardCoins, 35, waveDef.rewardEventTokens, 40)
					DataService.RecordTowerBestWave(p, waveDef.wave)
					ClanService.AddPlayerClanXp(p, CompetitiveConfig.ClanXpRewards.towerWave)
					clearDownedState(run, p)
					local c = p.Character
					local h = if c ~= nil then c:FindFirstChildOfClass("Humanoid") else nil
					if c ~= nil and h ~= nil then
						h.MaxHealth = GameConfig.maxHp
						h.Health = GameConfig.maxHp
						h.WalkSpeed = GameConfig.baseWalkSpeed
						h.JumpPower = GameConfig.jumpPower
					elseif #arena.teamASpawns > 0 then
						local sp = arena.teamASpawns[math.random(1, #arena.teamASpawns)]
						teleportPlayerAsync(p, sp, GameConfig.maxHp)
					end
					CombatService.ResetLoadoutAmmo(p)
				end
			end

			if waveDef.wave >= #TowerConfig.Waves then
				for _, p in run.players do
					if p.Parent ~= nil then
						DataService.GrantRewards(p, TowerConfig.wave10ClearBonusKeys, 0, 120, 0, 120)
						ClanService.AddPlayerClanXp(p, CompetitiveConfig.ClanXpRewards.towerClear)
					end
				end
				run.phase = "Victory"
				run.bossTelegraph = false
				broadcastTowerState(run)
				task.wait(5)
				break
			else
				run.phase = "Intermission"
				run.bossTelegraph = false
				for sec = TowerConfig.intermissionSec, 1, -1 do
					if run.aborted or #run.players == 0 then
						break
					end
					broadcastTowerState(run, sec)
					task.wait(1)
				end
			end
		end

		cleanupRun(run, true)
	end)
end

function TowerService.IsPlayerInTower(player: Player): boolean
	return PlayerInTower[player] == true
end

function TowerService.Init()
	-- Lifecycle hook for Service Registry
end

function TowerService.Start(worldData: WorldBuilder.WorldData, isInPvpMatch: (player: Player) -> boolean)
	if Started then
		return
	end
	Started = true
	WorldDataRef = worldData
	IsInPvpMatchFn = isInPvpMatch

	CombatService.SetTowerBotElimCallback(function(attacker: Player, botModel: Model, isHeadshot: boolean)
		DataService.GrantRewards(attacker, 0, 5, if isHeadshot then 15 else 10, 0, 10)
		local run = ActiveRun
		if run == nil then
			return
		end
		for _, b in run.bots do
			if b.model == botModel then
				b.alive = false
				if b.telegraphPart ~= nil and b.telegraphPart.Parent ~= nil then
					b.telegraphPart:Destroy()
					b.telegraphPart = nil
				end
				break
			end
		end
		Debris:AddItem(botModel, 0.25)
	end)

	Remotes.Get("TowerAction").OnServerEvent:Connect(function(player: Player, raw: unknown)
		local now = os.clock()
		if (now - (LastActionAt[player] or 0)) < 0.25 then
			return
		end
		LastActionAt[player] = now
		if typeof(raw) ~= "table" then
			return
		end
		local req = raw :: { [string]: unknown }
		local action = req.action
		if action == "Leave" then
			removePlayerFromRun(player)
		elseif action == "StartNow" then
			if ActiveRun == nil and PlayerInTower[player] ~= true then
				ForceStartRequested = true
			end
		end
	end)

	-- Poll Lobby pve_tower Pad every 0.35s (1-4 Players Co-Op, 5s countdown or instant at 4 / StartNow)
	task.spawn(function()
		local countdownEndAt: number? = nil
		while true do
			local wd = WorldDataRef
			if wd ~= nil then
				local towerPad: WorldBuilder.PadRef? = nil
				for _, pad in wd.pads do
					if pad.mode == TowerConfig.lobbyPadMode or pad.isPveTower then
						towerPad = pad
						break
					end
				end

				if towerPad ~= nil then
					if ActiveRun ~= nil then
						countdownEndAt = nil
						ForceStartRequested = false
						towerPad.label.Text = `HOLO-TOWER CO-OP\nWave {ActiveRun.wave}/{#TowerConfig.Waves} Active`
					else
						local onPad: { Player } = {}
						local pPos = towerPad.part.Position
						for _, player in Players:GetPlayers() do
							local inPvp = IsInPvpMatchFn ~= nil and IsInPvpMatchFn(player)
							if not inPvp and PlayerInTower[player] ~= true then
								local char = player.Character
								local hrp = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
								if hrp ~= nil and hrp:IsA("BasePart") then
									if
										math.abs(hrp.Position.X - pPos.X) <= 8.5
										and math.abs(hrp.Position.Z - pPos.Z) <= 8.5
										and math.abs(hrp.Position.Y - pPos.Y) <= 8
									then
										table.insert(onPad, player)
										if #onPad >= TowerConfig.maxPlayers then
											break
										end
									end
								end
							end
						end

						if #onPad == 0 then
							countdownEndAt = nil
							ForceStartRequested = false
							towerPad.label.Text = `HOLO-TOWER CO-OP\n0 / {TowerConfig.maxPlayers} · 10 Waves + Boss`
						else
							local now = os.clock()
							if countdownEndAt == nil then
								countdownEndAt = now + TowerConfig.lobbyCountdownSec
							end
							local left = math.max(0, math.ceil((countdownEndAt :: number) - now))
							towerPad.label.Text = `HOLO-TOWER CO-OP\n{#onPad} / {TowerConfig.maxPlayers} · Starting in {left}s`
							if #onPad >= TowerConfig.maxPlayers or ForceStartRequested or now >= (countdownEndAt :: number) then
								countdownEndAt = nil
								ForceStartRequested = false
								startTowerRun(onPad)
							end
						end
					end
				end
			end
			task.wait(0.35)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		LastActionAt[player] = nil
		removePlayerFromRun(player)
	end)
end

return TowerService
