--!strict

export type RankTierDef = {
	id: string,
	nameKey: string,
	minElo: number,
	colorRgb: { number },
	topN: number,
}

local Tiers: { RankTierDef } = {
	{ id = "bronze_1", nameKey = "rank_bronze_1", minElo = 0, colorRgb = { 180, 83, 9 }, topN = 0 },
	{ id = "bronze_2", nameKey = "rank_bronze_2", minElo = 200, colorRgb = { 180, 83, 9 }, topN = 0 },
	{ id = "bronze_3", nameKey = "rank_bronze_3", minElo = 400, colorRgb = { 217, 119, 6 }, topN = 0 },
	{ id = "silver_1", nameKey = "rank_silver_1", minElo = 600, colorRgb = { 148, 163, 184 }, topN = 0 },
	{ id = "silver_2", nameKey = "rank_silver_2", minElo = 800, colorRgb = { 203, 213, 225 }, topN = 0 },
	{ id = "silver_3", nameKey = "rank_silver_3", minElo = 1000, colorRgb = { 226, 232, 240 }, topN = 0 },
	{ id = "gold_1", nameKey = "rank_gold_1", minElo = 1200, colorRgb = { 234, 179, 8 }, topN = 0 },
	{ id = "gold_2", nameKey = "rank_gold_2", minElo = 1400, colorRgb = { 250, 204, 21 }, topN = 0 },
	{ id = "gold_3", nameKey = "rank_gold_3", minElo = 1600, colorRgb = { 253, 224, 71 }, topN = 0 },
	{ id = "platinum_1", nameKey = "rank_platinum_1", minElo = 1800, colorRgb = { 6, 182, 212 }, topN = 0 }, -- gitleaks:allow
	{ id = "platinum_2", nameKey = "rank_platinum_2", minElo = 2000, colorRgb = { 34, 211, 238 }, topN = 0 }, -- gitleaks:allow
	{ id = "platinum_3", nameKey = "rank_platinum_3", minElo = 2200, colorRgb = { 103, 232, 249 }, topN = 0 }, -- gitleaks:allow
	{ id = "diamond_1", nameKey = "rank_diamond_1", minElo = 2400, colorRgb = { 59, 130, 246 }, topN = 0 },
	{ id = "diamond_2", nameKey = "rank_diamond_2", minElo = 2600, colorRgb = { 96, 165, 250 }, topN = 0 },
	{ id = "diamond_3", nameKey = "rank_diamond_3", minElo = 2800, colorRgb = { 147, 197, 253 }, topN = 0 },
	{ id = "onyx_1", nameKey = "rank_onyx_1", minElo = 3000, colorRgb = { 99, 102, 241 }, topN = 0 },
	{ id = "onyx_2", nameKey = "rank_onyx_2", minElo = 3200, colorRgb = { 129, 140, 248 }, topN = 0 },
	{ id = "onyx_3", nameKey = "rank_onyx_3", minElo = 3400, colorRgb = { 165, 180, 252 }, topN = 0 },
	{ id = "nemesis", nameKey = "rank_nemesis", minElo = 3600, colorRgb = { 249, 115, 22 }, topN = 0 },
	{ id = "archnemesis", nameKey = "rank_archnemesis", minElo = 4000, colorRgb = { 255, 84, 68 }, topN = 200 },
}

local RankedConfig = {
	startingElo = 600,
	placementMatches = 10,
	maxPlacementElo = 2500,
	eloShieldDailyBelowElo = 1800,
	kFactorBase = 32,
	partyMaxEloGap = 400,
	mapBanPerTeam = 1,
	weaponBanPerTeam = 2,
	maxLoadoutSwapsPerDuel = 2,
	aimAssistMultiplier = 0.5,
	thirdPersonDisabled = true,
	winStreakProtected = true,
	abandonPenaltySeconds = 900,
	Tiers = Tiers,
}

function RankedConfig.GetTierForElo(elo: number): RankTierDef
	local best = Tiers[1]
	for _, tier in Tiers do
		if elo >= tier.minElo then
			best = tier
		end
	end
	return best
end

function RankedConfig.ComputeEloDelta(playerElo: number, opponentElo: number, won: boolean, isPlacement: boolean, shieldActive: boolean): number
	local expected = 1 / (1 + 10 ^ ((opponentElo - playerElo) / 400))
	local k = if isPlacement then RankedConfig.kFactorBase * 2 else RankedConfig.kFactorBase
	local score = if won then 1 else 0
	local delta = math.floor(k * (score - expected) + 0.5)
	if won then
		delta = math.max(12, delta)
	else
		if shieldActive and playerElo < RankedConfig.eloShieldDailyBelowElo then
			return 0
		end
		delta = math.min(-10, delta)
	end
	return delta
end

return table.freeze(RankedConfig)
