--!strict

export type EnemyDef = {
	id: string,
	nameKey: string,
	hp: number,
	walkSpeed: number,
	damage: number,
	attackRange: number,
	fireInterval: number,
	frontMitigation: number,
	isBoss: boolean,
	laserSweepDamage: number,
	telegraphSec: number,
	accentColor: { number },
}

export type WaveDef = {
	wave: number,
	scouts: number,
	marksmen: number,
	aegis: number,
	boss: string?,
	rewardKeys: number,
	rewardCoins: number,
	rewardEventTokens: number,
}

local Enemies: { [string]: EnemyDef } = {
	holo_scout = {
		id = "holo_scout",
		nameKey = "tower_enemy_holo_scout",
		hp = 80,
		walkSpeed = 20,
		damage = 8,
		attackRange = 16,
		fireInterval = 0.45,
		frontMitigation = 0,
		isBoss = false,
		laserSweepDamage = 0,
		telegraphSec = 0,
		accentColor = { 255, 84, 68 },
	},
	holo_marksman = {
		id = "holo_marksman",
		nameKey = "tower_enemy_holo_marksman",
		hp = 110,
		walkSpeed = 15,
		damage = 10,
		attackRange = 75,
		fireInterval = 0.9,
		frontMitigation = 0,
		isBoss = false,
		laserSweepDamage = 0,
		telegraphSec = 0,
		accentColor = { 255, 152, 32 },
	},
	holo_aegis = {
		id = "holo_aegis",
		nameKey = "tower_enemy_holo_aegis",
		hp = 240,
		walkSpeed = 12,
		damage = 14,
		attackRange = 22,
		fireInterval = 0.85,
		frontMitigation = 0.4,
		isBoss = false,
		laserSweepDamage = 0,
		telegraphSec = 0,
		accentColor = { 56, 189, 248 },
	},
	mini_boss_warden = {
		id = "mini_boss_warden",
		nameKey = "tower_enemy_mini_boss_warden",
		hp = 650,
		walkSpeed = 15,
		damage = 22,
		attackRange = 65,
		fireInterval = 1.1,
		frontMitigation = 0.15,
		isBoss = true,
		laserSweepDamage = 0,
		telegraphSec = 0.9,
		accentColor = { 167, 139, 250 },
	},
	boss_nexus_overlord = {
		id = "boss_nexus_overlord",
		nameKey = "tower_enemy_boss_nexus_overlord",
		hp = 1500,
		walkSpeed = 14,
		damage = 28,
		attackRange = 90,
		fireInterval = 1.35,
		frontMitigation = 0.15,
		isBoss = true,
		laserSweepDamage = 18,
		telegraphSec = 1.1,
		accentColor = { 0, 229, 255 },
	},
}

-- 10 Escalating Co-Op PvE Holo-Tower Waves (100% synced with wiki_data_full.json)
local Waves: { WaveDef } = {
	{ wave = 1, scouts = 4, marksmen = 0, aegis = 0, boss = nil, rewardKeys = 1, rewardCoins = 25, rewardEventTokens = 30 },
	{ wave = 2, scouts = 4, marksmen = 2, aegis = 0, boss = nil, rewardKeys = 1, rewardCoins = 30, rewardEventTokens = 35 },
	{ wave = 3, scouts = 4, marksmen = 3, aegis = 1, boss = nil, rewardKeys = 2, rewardCoins = 35, rewardEventTokens = 40 },
	{ wave = 4, scouts = 5, marksmen = 4, aegis = 2, boss = nil, rewardKeys = 2, rewardCoins = 40, rewardEventTokens = 45 },
	{ wave = 5, scouts = 3, marksmen = 2, aegis = 0, boss = "mini_boss_warden", rewardKeys = 3, rewardCoins = 50, rewardEventTokens = 60 },
	{ wave = 6, scouts = 6, marksmen = 4, aegis = 3, boss = nil, rewardKeys = 2, rewardCoins = 40, rewardEventTokens = 50 },
	{ wave = 7, scouts = 6, marksmen = 5, aegis = 3, boss = nil, rewardKeys = 2, rewardCoins = 45, rewardEventTokens = 55 },
	{ wave = 8, scouts = 7, marksmen = 5, aegis = 4, boss = nil, rewardKeys = 2, rewardCoins = 45, rewardEventTokens = 60 },
	{ wave = 9, scouts = 8, marksmen = 6, aegis = 4, boss = nil, rewardKeys = 2, rewardCoins = 50, rewardEventTokens = 65 },
	{ wave = 10, scouts = 4, marksmen = 0, aegis = 2, boss = "boss_nexus_overlord", rewardKeys = 2, rewardCoins = 60, rewardEventTokens = 80 },
}

local TowerConfig = {
	arenaId = "holo_tower",
	lobbyPadMode = "pve_tower",
	minPlayers = 1,
	maxPlayers = 4,
	lobbyCountdownSec = 5,
	intermissionSec = 4,
	reviveDurationSec = 2.5,
	reviveRadiusStuds = 8.0,
	reviveRestoreHp = 75,
	downedTimeoutSec = 25.0,
	wave10ClearBonusKeys = 12,
	Enemies = Enemies,
	Waves = Waves,
}

function TowerConfig.GetWave(waveNum: number): WaveDef?
	if waveNum ~= waveNum then
		return nil
	end
	local idx = math.floor(waveNum)
	if idx < 1 or idx > #Waves then
		return nil
	end
	return Waves[idx]
end

function TowerConfig.GetEnemy(enemyId: string): EnemyDef?
	return Enemies[enemyId]
end

function TowerConfig.ComputeWaveTotalEnemies(waveDef: WaveDef): number
	return waveDef.scouts + waveDef.marksmen + waveDef.aegis + (if waveDef.boss ~= nil then 1 else 0)
end

function TowerConfig.ComputeTotalClearRewards(): (number, number, number)
	local keys = TowerConfig.wave10ClearBonusKeys
	local coins = 0
	local tokens = 0
	for _, w in Waves do
		keys += w.rewardKeys
		coins += w.rewardCoins
		tokens += w.rewardEventTokens
	end
	return keys, coins, tokens
end

function TowerConfig.ComputeReviveProgress(curSec: number, dt: number, withinRadius: boolean): number
	if curSec ~= curSec or dt ~= dt or dt < 0 then
		return 0
	end
	if not withinRadius then
		return math.max(0, curSec - dt * 1.5)
	end
	return math.min(TowerConfig.reviveDurationSec, curSec + dt)
end

return table.freeze(TowerConfig)
