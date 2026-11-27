--!strict

export type RarityTier = "Common" | "Rare" | "Legendary" | "Mythical"
export type CosmeticKind = "Skin" | "Wrap" | "Finisher"

export type SkinDef = {
	id: string,
	nameKey: string,
	tier: RarityTier,
	costCoins: number,
	primaryRgb: { number },
	secondaryRgb: { number },
	accentRgb: { number },
	materialName: string,
}

export type WrapDef = {
	id: string,
	nameKey: string,
	tier: RarityTier,
	costCoins: number,
	materialName: string,
	baseRgb: { number },
	accentRgb: { number },
	universal: boolean,
	streakUnlock: number,
	masteryElims: number,
}

export type FinisherDef = {
	id: string,
	nameKey: string,
	tier: RarityTier,
	costCoins: number,
	accentRgb: { number },
}

export type DailyOffer = {
	offerId: string,
	kind: CosmeticKind,
	itemId: string,
	nameKey: string,
	tier: RarityTier,
	baseCoins: number,
	saleCoins: number,
	discountPct: number,
}

local TIER_COLORS: { [RarityTier]: { number } } = {
	Common = { 148, 163, 184 },
	Rare = { 56, 189, 248 },
	Legendary = { 255, 196, 36 },
	Mythical = { 54, 242, 154 },
}

local Skins: { SkinDef } = {
	{
		id = "default_sport",
		nameKey = "skin_default_sport",
		tier = "Common",
		costCoins = 0,
		primaryRgb = { 22, 27, 38 },
		secondaryRgb = { 230, 236, 245 },
		accentRgb = { 0, 229, 255 },
		materialName = "SmoothPlastic",
	},
	{
		id = "arctic_vector",
		nameKey = "skin_arctic_vector",
		tier = "Common",
		costCoins = 250,
		primaryRgb = { 232, 240, 250 },
		secondaryRgb = { 142, 162, 184 },
		accentRgb = { 0, 229, 255 },
		materialName = "SmoothPlastic",
	},
	{
		id = "carbon_stealth",
		nameKey = "skin_carbon_stealth",
		tier = "Common",
		costCoins = 300,
		primaryRgb = { 16, 20, 29 },
		secondaryRgb = { 40, 49, 66 },
		accentRgb = { 54, 242, 154 },
		materialName = "Metal",
	},
	{
		id = "cyber_coral",
		nameKey = "skin_cyber_coral",
		tier = "Rare",
		costCoins = 550,
		primaryRgb = { 28, 34, 48 },
		secondaryRgb = { 214, 222, 235 },
		accentRgb = { 255, 84, 68 },
		materialName = "SmoothPlastic",
	},
	{
		id = "solar_forge",
		nameKey = "skin_solar_forge",
		tier = "Rare",
		costCoins = 650,
		primaryRgb = { 35, 31, 32 },
		secondaryRgb = { 82, 75, 73 },
		accentRgb = { 255, 152, 32 },
		materialName = "Metal",
	},
	{
		id = "hyper_prism",
		nameKey = "skin_hyper_prism",
		tier = "Legendary",
		costCoins = 1200,
		primaryRgb = { 27, 32, 56 },
		secondaryRgb = { 242, 246, 255 },
		accentRgb = { 56, 189, 248 },
		materialName = "Glass",
	},
	{
		id = "aegis_gold",
		nameKey = "skin_aegis_gold",
		tier = "Legendary",
		costCoins = 1500,
		primaryRgb = { 26, 25, 30 },
		secondaryRgb = { 234, 179, 8 },
		accentRgb = { 254, 240, 138 },
		materialName = "Metal",
	},
	{
		id = "glorious_champion",
		nameKey = "skin_glorious_champion",
		tier = "Mythical",
		costCoins = 2500,
		primaryRgb = { 248, 250, 252 },
		secondaryRgb = { 212, 175, 55 },
		accentRgb = { 0, 229, 255 },
		materialName = "Metal",
	},
}

local Wraps: { WrapDef } = {
	{
		id = "none",
		nameKey = "wrap_none",
		tier = "Common",
		costCoins = 0,
		materialName = "SmoothPlastic",
		baseRgb = { 22, 27, 38 },
		accentRgb = { 0, 229, 255 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 0,
	},
	{
		id = "cobalt_weave",
		nameKey = "wrap_cobalt_weave",
		tier = "Common",
		costCoins = 150,
		materialName = "Fabric",
		baseRgb = { 29, 78, 216 },
		accentRgb = { 56, 189, 248 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 0,
	},
	{
		id = "gunmetal_brushed",
		nameKey = "wrap_gunmetal_brushed",
		tier = "Common",
		costCoins = 200,
		materialName = "Metal",
		baseRgb = { 100, 116, 139 },
		accentRgb = { 203, 213, 225 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 0,
	},
	{
		id = "arctic_hex",
		nameKey = "wrap_arctic_hex",
		tier = "Rare",
		costCoins = 350,
		materialName = "Concrete",
		baseRgb = { 220, 230, 242 },
		accentRgb = { 148, 163, 184 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 0,
	},
	{
		id = "obsidian_granite",
		nameKey = "wrap_obsidian_granite",
		tier = "Rare",
		costCoins = 400,
		materialName = "Granite",
		baseRgb = { 30, 36, 48 },
		accentRgb = { 71, 85, 105 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 0,
	},
	{
		id = "crimson_carbon",
		nameKey = "wrap_crimson_carbon",
		tier = "Rare",
		costCoins = 450,
		materialName = "DiamondPlate",
		baseRgb = { 153, 27, 27 },
		accentRgb = { 248, 113, 113 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 0,
	},
	{
		id = "neon_circuit",
		nameKey = "wrap_neon_circuit",
		tier = "Legendary",
		costCoins = 800,
		materialName = "Metal",
		baseRgb = { 15, 23, 42 },
		accentRgb = { 0, 229, 255 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 0,
	},
	{
		id = "solar_flare",
		nameKey = "wrap_solar_flare",
		tier = "Legendary",
		costCoins = 900,
		materialName = "Foil",
		baseRgb = { 234, 88, 12 },
		accentRgb = { 250, 204, 21 },
		universal = true,
		streakUnlock = 10,
		masteryElims = 0,
	},
	{
		id = "aurora_prism",
		nameKey = "wrap_aurora_prism",
		tier = "Legendary",
		costCoins = 950,
		materialName = "Glass",
		baseRgb = { 6, 182, 212 },
		accentRgb = { 52, 211, 153 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 0,
	},
	{
		id = "gold_mastery",
		nameKey = "wrap_gold_mastery",
		tier = "Legendary",
		costCoins = 0,
		materialName = "Metal",
		baseRgb = { 217, 119, 6 },
		accentRgb = { 253, 224, 71 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 50,
	},
	{
		id = "diamond_facet",
		nameKey = "wrap_diamond_facet",
		tier = "Mythical",
		costCoins = 0,
		materialName = "Glass",
		baseRgb = { 56, 189, 248 },
		accentRgb = { 224, 242, 254 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 150,
	},
	{
		id = "void_matter",
		nameKey = "wrap_void_matter",
		tier = "Mythical",
		costCoins = 0,
		materialName = "ForceField",
		baseRgb = { 30, 27, 75 },
		accentRgb = { 34, 211, 238 },
		universal = true,
		streakUnlock = 0,
		masteryElims = 300,
	},
}

-- Bloodless VNG-safe elimination finishers
local Finishers: { FinisherDef } = {
	{
		id = "holo_shatter",
		nameKey = "finisher_holo_shatter",
		tier = "Common",
		costCoins = 0,
		accentRgb = { 0, 229, 255 },
	},
	{
		id = "pixel_burst",
		nameKey = "finisher_pixel_burst",
		tier = "Rare",
		costCoins = 450,
		accentRgb = { 54, 242, 154 },
	},
	{
		id = "solar_nova",
		nameKey = "finisher_solar_nova",
		tier = "Legendary",
		costCoins = 900,
		accentRgb = { 255, 152, 32 },
	},
	{
		id = "prism_ring",
		nameKey = "finisher_prism_ring",
		tier = "Mythical",
		costCoins = 1600,
		accentRgb = { 56, 189, 248 },
	},
}

local SkinsById: { [string]: SkinDef } = {}
for _, s in Skins do
	SkinsById[s.id] = s
end

local WrapsById: { [string]: WrapDef } = {}
for _, w in Wraps do
	WrapsById[w.id] = w
end

local FinishersById: { [string]: FinisherDef } = {}
for _, f in Finishers do
	FinishersById[f.id] = f
end

-- Build deterministic direct-purchase shop pool (excludes free/mastery-only items)
type ShopCandidate = {
	kind: CosmeticKind,
	itemId: string,
	nameKey: string,
	tier: RarityTier,
	baseCoins: number,
}

local ShopPool: { ShopCandidate } = {}
for _, s in Skins do
	if s.costCoins > 0 then
		table.insert(ShopPool, {
			kind = "Skin",
			itemId = s.id,
			nameKey = s.nameKey,
			tier = s.tier,
			baseCoins = s.costCoins,
		})
	end
end
for _, w in Wraps do
	if w.costCoins > 0 then
		table.insert(ShopPool, {
			kind = "Wrap",
			itemId = w.id,
			nameKey = w.nameKey,
			tier = w.tier,
			baseCoins = w.costCoins,
		})
	end
end
for _, f in Finishers do
	if f.costCoins > 0 then
		table.insert(ShopPool, {
			kind = "Finisher",
			itemId = f.id,
			nameKey = f.nameKey,
			tier = f.tier,
			baseCoins = f.costCoins,
		})
	end
end

local DISCOUNT_LADDER = { 15, 20, 25, 20 }

local SkinsWrapsConfig = {
	hasPaidRandomItems = false,
	dailyFeaturedCount = 4,
	dailyResetUtcHour = 0,
	Skins = Skins,
	Wraps = Wraps,
	Finishers = Finishers,
	SkinsById = SkinsById,
	WrapsById = WrapsById,
	FinishersById = FinishersById,
	TierColors = TIER_COLORS,
}

function SkinsWrapsConfig.GetSkin(skinId: string?): SkinDef
	if skinId ~= nil and SkinsById[skinId] ~= nil then
		return SkinsById[skinId]
	end
	return Skins[1]
end

function SkinsWrapsConfig.GetWrap(wrapId: string?): WrapDef
	if wrapId ~= nil and WrapsById[wrapId] ~= nil then
		return WrapsById[wrapId]
	end
	return Wraps[1]
end

function SkinsWrapsConfig.GetFinisher(finisherId: string?): FinisherDef
	if finisherId ~= nil and FinishersById[finisherId] ~= nil then
		return FinishersById[finisherId]
	end
	return Finishers[1]
end

-- Deterministic UTC-day direct-purchase Daily Shop (transparent price, ZERO lootboxes)
function SkinsWrapsConfig.GetDailyShopOffers(unixTimeSec: number): { DailyOffer }
	local dayIndex = math.max(0, unixTimeSec) // 86400
	local count = math.min(SkinsWrapsConfig.dailyFeaturedCount, #ShopPool)
	local offers: { DailyOffer } = {}
	local used: { [number]: boolean } = {}
	local poolLen = #ShopPool

	for slotIdx = 1, count do
		local rawIdx = ((dayIndex * 7 + slotIdx * 5) % poolLen) + 1
		while used[rawIdx] do
			rawIdx = (rawIdx % poolLen) + 1
		end
		used[rawIdx] = true

		local item = ShopPool[rawIdx]
		local discPct = DISCOUNT_LADDER[((dayIndex + slotIdx) % #DISCOUNT_LADDER) + 1]
		local saleCoins = math.max(50, math.floor(item.baseCoins * (100 - discPct) / 100 + 0.5))
		table.insert(offers, {
			offerId = `day_{dayIndex}_{item.kind}_{item.itemId}`,
			kind = item.kind,
			itemId = item.itemId,
			nameKey = item.nameKey,
			tier = item.tier,
			baseCoins = item.baseCoins,
			saleCoins = saleCoins,
			discountPct = discPct,
		})
	end

	return offers
end

return table.freeze(SkinsWrapsConfig)
