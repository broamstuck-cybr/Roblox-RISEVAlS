--!strict

export type PlayerSettings = {
	fov: number,
	sensitivity: number,
	scopedSensitivity: number,
	crosshairSize: number,
	crosshairGap: number,
	crosshairThickness: number,
	crosshairColor: string,
	crosshairStyle: string,
	deviceQueueMode: string,
	language: string,
	lowGfx: boolean,
	autoSprint: boolean,
	easySlide: boolean,
	cameraShake: boolean,
}

local GameConfig = {
	schemaVersion = 2,
	gameTitle = "RISEVALS",

	-- Compliance guarantees (VNG Vietnam + Roblox Global)
	vngVietnamSafe = true,
	globalRobloxSafe = true,
	hasPaidRandomItems = false,
	bloodlessHoloSport = true,
	zeroPayToWinWeapons = true,

	-- Exact RIVALS arena duel numbers
	maxHp = 150,
	roundsToWin = 5,
	roundTimeSec = 90,
	mapVoteSec = 10,
	loadoutPhaseSec = 10,
	roundCountdownSec = 3,
	roundEndBannerSec = 2.5,
	matchEndReturnSec = 4.0,

	-- Movement & momentum tuning
	baseWalkSpeed = 19,
	sprintBonusSpeed = 3.0,
	jumpPower = 52,
	slideBoostSpeed = 37,
	slideDurationSec = 0.58,
	slideCooldownSec = 0.75,
	slideJumpBoost = 1.24,
	rampSlideMultiplier = 1.38,
	scytheDashSpeed = 72,
	pulseOrbSelfBoost = 62,
	grapplePullSpeed = 100,
	grappleEnemyPullSpeed = 100,
	grappleStunSec = 0.80,
	doubleJumpPower = 54,

	-- Server-authoritative lag compensation & anti-cheat caps
	maxLagRewindSec = 0.25,
	historyWindowSec = 1.0,
	historySampleHz = 30,
	fireRateToleranceSec = 0.025,
	maxLookAngleDot = 0.65,
	maxOriginOffsetStuds = 14,
	remoteRateLimitPerSec = 28,
	backstabDotThreshold = 0.35,
	shieldFrontDotThreshold = -0.45,
	shieldRearDotThreshold = 0.45,
	shieldBlockReduction = 0.90,

	-- Session-locked persistence tuning
	autosaveIntervalSec = 60,
	staleLockTimeoutSec = 120,

	-- Free progression rewards (Zero Pay-to-Win)
	rewards = {
		roundWinCoins = 20,
		matchWinKeys = 5,
		matchWinCoins = 80,
		matchLossKeys = 2,
		matchLossCoins = 35,
		eliminationXp = 25,
		eliminationCoins = 10,
		headshotBonusXp = 15,
		matchWinXp = 120,
		matchLossXp = 40,
		xpPerLevel = 250,
		levelUpKeys = 3,
		dailyLoginKeys = 2,
		dailyLoginCoins = 100,
		ltmWinEventTokens = 35,
		ltmLossEventTokens = 15,
		dailyRushTokenCap = 100,
		dailyRushTokenMult = 2,
	},

	defaultSettings = {
		fov = 95,
		sensitivity = 0.5,
		scopedSensitivity = 0.85,
		crosshairSize = 8,
		crosshairGap = 5,
		crosshairThickness = 2,
		crosshairColor = "Cyan",
		crosshairStyle = "Hybrid",
		deviceQueueMode = "Crossplay",
		language = "vi",
		lowGfx = false,
		autoSprint = true,
		easySlide = true,
		cameraShake = true,
	} :: PlayerSettings,
}

return table.freeze(GameConfig)
