--!strict

export type RarityTier = "Common" | "Rare" | "Legendary" | "Mythical"
export type CosmeticKind = "Skin" | "Wrap" | "Charm" | "Finisher" | "Emote"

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
	rankedUnlock: string?,
}

export type CharmDef = {
	id: string,
	nameKey: string,
	tier: RarityTier,
	costCoins: number,
	shape: string,
	colorRgb: { number },
}

export type FinisherDef = {
	id: string,
	nameKey: string,
	tier: RarityTier,
	costCoins: number,
	accentRgb: { number },
}

export type EmoteDef = {
	id: string,
	nameKey: string,
	tier: RarityTier,
	costCoins: number,
	style: string,
}

export type SeasonPassTierDef = {
	tier: number,
	xpRequired: number,
	rewardType: "coins" | "keys" | "skin" | "wrap" | "charm" | "finisher" | "emote",
	rewardAmount: number,
	rewardItemId: string?,
	label: string,
}

export type DailyLoginDayDef = {
	day: number,
	keys: number,
	coins: number,
	label: string,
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
	{ id = "default_sport", nameKey = "skin_default_sport", tier = "Common", costCoins = 0, primaryRgb = { 22, 27, 38 }, secondaryRgb = { 230, 236, 245 }, accentRgb = { 0, 229, 255 }, materialName = "SmoothPlastic" },
	{ id = "arctic_vector", nameKey = "skin_arctic_vector", tier = "Common", costCoins = 250, primaryRgb = { 232, 240, 250 }, secondaryRgb = { 142, 162, 184 }, accentRgb = { 0, 229, 255 }, materialName = "SmoothPlastic" },
	{ id = "carbon_stealth", nameKey = "skin_carbon_stealth", tier = "Common", costCoins = 300, primaryRgb = { 16, 20, 29 }, secondaryRgb = { 40, 49, 66 }, accentRgb = { 54, 242, 154 }, materialName = "SmoothPlastic" },
	{ id = "cyber_coral", nameKey = "skin_cyber_coral", tier = "Rare", costCoins = 550, primaryRgb = { 28, 34, 48 }, secondaryRgb = { 214, 222, 235 }, accentRgb = { 255, 84, 68 }, materialName = "SmoothPlastic" },
	{ id = "solar_forge", nameKey = "skin_solar_forge", tier = "Rare", costCoins = 650, primaryRgb = { 35, 31, 32 }, secondaryRgb = { 82, 75, 73 }, accentRgb = { 255, 152, 32 }, materialName = "SmoothPlastic" },
	{ id = "hyper_prism", nameKey = "skin_hyper_prism", tier = "Legendary", costCoins = 1200, primaryRgb = { 27, 32, 56 }, secondaryRgb = { 242, 246, 255 }, accentRgb = { 56, 189, 248 }, materialName = "Glass" },
	{ id = "aegis_gold", nameKey = "skin_aegis_gold", tier = "Legendary", costCoins = 1500, primaryRgb = { 26, 25, 30 }, secondaryRgb = { 234, 179, 8 }, accentRgb = { 254, 240, 138 }, materialName = "Metal" },
	{ id = "glorious_champion", nameKey = "skin_glorious_champion", tier = "Mythical", costCoins = 2500, primaryRgb = { 248, 250, 252 }, secondaryRgb = { 212, 175, 55 }, accentRgb = { 0, 229, 255 }, materialName = "Metal" },
	{ id = "cobalt_striker", nameKey = "skin_cobalt_striker", tier = "Common", costCoins = 250, primaryRgb = { 22, 32, 56 }, secondaryRgb = { 59, 130, 246 }, accentRgb = { 96, 165, 250 }, materialName = "SmoothPlastic" },
	{ id = "mint_velocity", nameKey = "skin_mint_velocity", tier = "Common", costCoins = 300, primaryRgb = { 20, 38, 35 }, secondaryRgb = { 209, 250, 229 }, accentRgb = { 54, 242, 154 }, materialName = "SmoothPlastic" },
	{ id = "slate_tactical", nameKey = "skin_slate_tactical", tier = "Common", costCoins = 320, primaryRgb = { 31, 41, 55 }, secondaryRgb = { 107, 114, 128 }, accentRgb = { 229, 231, 235 }, materialName = "SmoothPlastic" },
	{ id = "amber_circuit", nameKey = "skin_amber_circuit", tier = "Common", costCoins = 350, primaryRgb = { 36, 29, 21 }, secondaryRgb = { 217, 119, 6 }, accentRgb = { 251, 191, 36 }, materialName = "SmoothPlastic" },
	{ id = "glacier_edge", nameKey = "skin_glacier_edge", tier = "Rare", costCoins = 550, primaryRgb = { 224, 242, 254 }, secondaryRgb = { 2, 132, 199 }, accentRgb = { 56, 189, 248 }, materialName = "SmoothPlastic" },
	{ id = "crimson_vanguard", nameKey = "skin_crimson_vanguard", tier = "Rare", costCoins = 600, primaryRgb = { 36, 18, 23 }, secondaryRgb = { 220, 38, 38 }, accentRgb = { 255, 84, 68 }, materialName = "SmoothPlastic" },
	{ id = "emerald_pulse", nameKey = "skin_emerald_pulse", tier = "Rare", costCoins = 650, primaryRgb = { 11, 36, 30 }, secondaryRgb = { 16, 185, 129 }, accentRgb = { 110, 231, 183 }, materialName = "SmoothPlastic" },
	{ id = "titanium_aero", nameKey = "skin_titanium_aero", tier = "Rare", costCoins = 700, primaryRgb = { 71, 85, 105 }, secondaryRgb = { 226, 232, 240 }, accentRgb = { 0, 229, 255 }, materialName = "SmoothPlastic" },
	{ id = "pixel_arcade", nameKey = "skin_pixel_arcade", tier = "Rare", costCoins = 750, primaryRgb = { 30, 27, 75 }, secondaryRgb = { 56, 189, 248 }, accentRgb = { 250, 204, 21 }, materialName = "SmoothPlastic" },
	{ id = "corsair_steel", nameKey = "skin_corsair_steel", tier = "Rare", costCoins = 780, primaryRgb = { 39, 35, 32 }, secondaryRgb = { 180, 83, 9 }, accentRgb = { 45, 212, 191 }, materialName = "SmoothPlastic" },
	{ id = "obsidian_nova", nameKey = "skin_obsidian_nova", tier = "Legendary", costCoins = 1250, primaryRgb = { 9, 13, 22 }, secondaryRgb = { 51, 65, 85 }, accentRgb = { 249, 115, 22 }, materialName = "Metal" },
	{ id = "sakura_alloy", nameKey = "skin_sakura_alloy", tier = "Legendary", costCoins = 1350, primaryRgb = { 253, 242, 248 }, secondaryRgb = { 244, 114, 182 }, accentRgb = { 251, 113, 133 }, materialName = "Metal" },
	{ id = "event_horizon", nameKey = "skin_event_horizon", tier = "Legendary", costCoins = 1450, primaryRgb = { 15, 23, 42 }, secondaryRgb = { 79, 70, 229 }, accentRgb = { 56, 189, 248 }, materialName = "Metal" },
	{ id = "chrono_brass", nameKey = "skin_chrono_brass", tier = "Legendary", costCoins = 1550, primaryRgb = { 41, 32, 24 }, secondaryRgb = { 202, 138, 4 }, accentRgb = { 56, 189, 248 }, materialName = "Metal" },
	{ id = "arch_nemesis", nameKey = "skin_arch_nemesis", tier = "Mythical", costCoins = 2800, primaryRgb = { 17, 24, 39 }, secondaryRgb = { 245, 158, 11 }, accentRgb = { 255, 84, 68 }, materialName = "Metal" },
	{ id = "celestial_aether", nameKey = "skin_celestial_aether", tier = "Mythical", costCoins = 3000, primaryRgb = { 248, 250, 252 }, secondaryRgb = { 6, 182, 212 }, accentRgb = { 253, 224, 71 }, materialName = "Metal" },
}

local Wraps: { WrapDef } = {
	{ id = "none", nameKey = "wrap_none", tier = "Common", costCoins = 0, materialName = "SmoothPlastic", baseRgb = { 22, 27, 38 }, accentRgb = { 0, 229, 255 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "cobalt_weave", nameKey = "wrap_cobalt_weave", tier = "Common", costCoins = 150, materialName = "Fabric", baseRgb = { 29, 78, 216 }, accentRgb = { 56, 189, 248 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "gunmetal_brushed", nameKey = "wrap_gunmetal_brushed", tier = "Common", costCoins = 200, materialName = "Metal", baseRgb = { 100, 116, 139 }, accentRgb = { 203, 213, 225 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "arctic_hex", nameKey = "wrap_arctic_hex", tier = "Rare", costCoins = 350, materialName = "Concrete", baseRgb = { 220, 230, 242 }, accentRgb = { 148, 163, 184 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "obsidian_granite", nameKey = "wrap_obsidian_granite", tier = "Rare", costCoins = 400, materialName = "Granite", baseRgb = { 30, 36, 48 }, accentRgb = { 71, 85, 105 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "crimson_carbon", nameKey = "wrap_crimson_carbon", tier = "Rare", costCoins = 450, materialName = "DiamondPlate", baseRgb = { 153, 27, 27 }, accentRgb = { 248, 113, 113 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "neon_circuit", nameKey = "wrap_neon_circuit", tier = "Legendary", costCoins = 800, materialName = "Metal", baseRgb = { 15, 23, 42 }, accentRgb = { 0, 229, 255 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "solar_flare", nameKey = "wrap_solar_flare", tier = "Legendary", costCoins = 900, materialName = "Foil", baseRgb = { 234, 88, 12 }, accentRgb = { 250, 204, 21 }, universal = true, streakUnlock = 10, masteryElims = 0, rankedUnlock = nil },
	{ id = "aurora_prism", nameKey = "wrap_aurora_prism", tier = "Legendary", costCoins = 950, materialName = "Glass", baseRgb = { 6, 182, 212 }, accentRgb = { 52, 211, 153 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "gold_mastery", nameKey = "wrap_gold_mastery", tier = "Legendary", costCoins = 0, materialName = "Metal", baseRgb = { 217, 119, 6 }, accentRgb = { 253, 224, 71 }, universal = true, streakUnlock = 0, masteryElims = 50, rankedUnlock = nil },
	{ id = "diamond_facet", nameKey = "wrap_diamond_facet", tier = "Mythical", costCoins = 0, materialName = "Glass", baseRgb = { 56, 189, 248 }, accentRgb = { 224, 242, 254 }, universal = true, streakUnlock = 0, masteryElims = 150, rankedUnlock = nil },
	{ id = "void_matter", nameKey = "wrap_void_matter", tier = "Mythical", costCoins = 0, materialName = "ForceField", baseRgb = { 30, 27, 75 }, accentRgb = { 34, 211, 238 }, universal = true, streakUnlock = 0, masteryElims = 300, rankedUnlock = nil },
	{ id = "matte_sand", nameKey = "wrap_matte_sand", tier = "Common", costCoins = 150, materialName = "Sand", baseRgb = { 214, 197, 161 }, accentRgb = { 168, 144, 96 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "slate_concrete", nameKey = "wrap_slate_concrete", tier = "Common", costCoins = 180, materialName = "Concrete", baseRgb = { 148, 163, 184 }, accentRgb = { 226, 232, 240 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "copper_wire", nameKey = "wrap_copper_wire", tier = "Common", costCoins = 200, materialName = "Metal", baseRgb = { 180, 83, 9 }, accentRgb = { 245, 158, 11 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "blush_matte", nameKey = "wrap_blush_matte", tier = "Common", costCoins = 220, materialName = "SmoothPlastic", baseRgb = { 244, 114, 182 }, accentRgb = { 251, 207, 232 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "pine_wood", nameKey = "wrap_pine_wood", tier = "Common", costCoins = 220, materialName = "Wood", baseRgb = { 120, 53, 15 }, accentRgb = { 217, 119, 6 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "highlighter_lime", nameKey = "wrap_highlighter_lime", tier = "Common", costCoins = 250, materialName = "SmoothPlastic", baseRgb = { 132, 204, 22 }, accentRgb = { 217, 249, 157 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "bluesteel_mesh", nameKey = "wrap_bluesteel_mesh", tier = "Rare", costCoins = 350, materialName = "DiamondPlate", baseRgb = { 30, 58, 138 }, accentRgb = { 96, 165, 250 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "forest_camo", nameKey = "wrap_forest_camo", tier = "Rare", costCoins = 380, materialName = "Fabric", baseRgb = { 22, 101, 52 }, accentRgb = { 74, 222, 128 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "desert_camo", nameKey = "wrap_desert_camo", tier = "Rare", costCoins = 380, materialName = "Fabric", baseRgb = { 146, 64, 14 }, accentRgb = { 252, 211, 77 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "marble_classic", nameKey = "wrap_marble_classic", tier = "Rare", costCoins = 420, materialName = "Marble", baseRgb = { 241, 245, 249 }, accentRgb = { 148, 163, 184 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "coral_foil", nameKey = "wrap_coral_foil", tier = "Rare", costCoins = 450, materialName = "Foil", baseRgb = { 225, 29, 72 }, accentRgb = { 253, 164, 175 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "ice_crystal", nameKey = "wrap_ice_crystal", tier = "Rare", costCoins = 480, materialName = "Ice", baseRgb = { 186, 230, 253 }, accentRgb = { 14, 165, 233 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "pixel_grid", nameKey = "wrap_pixel_grid", tier = "Legendary", costCoins = 750, materialName = "Metal", baseRgb = { 15, 23, 42 }, accentRgb = { 56, 189, 248 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "aurum_plate", nameKey = "wrap_aurum_plate", tier = "Legendary", costCoins = 850, materialName = "Metal", baseRgb = { 202, 138, 4 }, accentRgb = { 254, 240, 138 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "magma_crust", nameKey = "wrap_magma_crust", tier = "Legendary", costCoins = 900, materialName = "CrackedLava", baseRgb = { 154, 52, 18 }, accentRgb = { 251, 146, 60 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "nebula_glass", nameKey = "wrap_nebula_glass", tier = "Legendary", costCoins = 980, materialName = "Glass", baseRgb = { 49, 46, 129 }, accentRgb = { 56, 189, 248 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
	{ id = "glorious_ranked", nameKey = "wrap_glorious_ranked", tier = "Mythical", costCoins = 0, materialName = "Foil", baseRgb = { 245, 158, 11 }, accentRgb = { 0, 229, 255 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = "Gold I" },
	{ id = "celestial_flux", nameKey = "wrap_celestial_flux", tier = "Mythical", costCoins = 1800, materialName = "ForceField", baseRgb = { 2, 132, 199 }, accentRgb = { 253, 224, 71 }, universal = true, streakUnlock = 0, masteryElims = 0, rankedUnlock = nil },
}

local Charms: { CharmDef } = {
	{ id = "none", nameKey = "charm_none", tier = "Common", costCoins = 0, shape = "None", colorRgb = { 100, 116, 139 } },
	{ id = "holo_key", nameKey = "charm_holo_key", tier = "Common", costCoins = 150, shape = "Key", colorRgb = { 250, 204, 21 } },
	{ id = "star_badge", nameKey = "charm_star_badge", tier = "Common", costCoins = 180, shape = "Star", colorRgb = { 56, 189, 248 } },
	{ id = "energy_cell", nameKey = "charm_energy_cell", tier = "Common", costCoins = 220, shape = "Cylinder", colorRgb = { 0, 229, 255 } },
	{ id = "cog_wheel", nameKey = "charm_cog_wheel", tier = "Rare", costCoins = 320, shape = "Gear", colorRgb = { 148, 163, 184 } },
	{ id = "arena_diorama", nameKey = "charm_arena_diorama", tier = "Rare", costCoins = 400, shape = "Cube", colorRgb = { 230, 236, 245 } },
	{ id = "pixel_coin", nameKey = "charm_pixel_coin", tier = "Rare", costCoins = 420, shape = "Disc", colorRgb = { 245, 158, 11 } },
	{ id = "glory_medallion", nameKey = "charm_glory_medallion", tier = "Rare", costCoins = 480, shape = "Shield", colorRgb = { 54, 242, 154 } },
	{ id = "prism_crystal", nameKey = "charm_prism_crystal", tier = "Legendary", costCoins = 750, shape = "Diamond", colorRgb = { 56, 189, 248 } },
	{ id = "chibi_pulse", nameKey = "charm_chibi_pulse", tier = "Legendary", costCoins = 850, shape = "MiniRifle", colorRgb = { 0, 229, 255 } },
	{ id = "crown_streak", nameKey = "charm_crown_streak", tier = "Mythical", costCoins = 1400, shape = "Crown", colorRgb = { 250, 204, 21 } },
	{ id = "arch_emblem", nameKey = "charm_arch_emblem", tier = "Mythical", costCoins = 1800, shape = "Crest", colorRgb = { 255, 84, 68 } },
}

local Finishers: { FinisherDef } = {
	{ id = "holo_shatter", nameKey = "finisher_holo_shatter", tier = "Common", costCoins = 0, accentRgb = { 0, 229, 255 } },
	{ id = "pixel_burst", nameKey = "finisher_pixel_burst", tier = "Rare", costCoins = 450, accentRgb = { 54, 242, 154 } },
	{ id = "solar_nova", nameKey = "finisher_solar_nova", tier = "Legendary", costCoins = 900, accentRgb = { 255, 152, 32 } },
	{ id = "prism_ring", nameKey = "finisher_prism_ring", tier = "Mythical", costCoins = 1600, accentRgb = { 56, 189, 248 } },
	{ id = "cryo_freeze", nameKey = "finisher_cryo_freeze", tier = "Rare", costCoins = 500, accentRgb = { 0, 229, 255 } },
	{ id = "neon_beacon", nameKey = "finisher_neon_beacon", tier = "Rare", costCoins = 600, accentRgb = { 0, 229, 255 } },
	{ id = "midas_gold", nameKey = "finisher_midas_gold", tier = "Legendary", costCoins = 1100, accentRgb = { 0, 229, 255 } },
	{ id = "void_warp", nameKey = "finisher_void_warp", tier = "Mythical", costCoins = 1900, accentRgb = { 34, 211, 238 } },
}

local Emotes: { EmoteDef } = {
	{ id = "shoulder_brush", nameKey = "emote_shoulder_brush", tier = "Common", costCoins = 0, style = "Brush" },
	{ id = "holo_salute", nameKey = "emote_holo_salute", tier = "Common", costCoins = 200, style = "Salute" },
	{ id = "pulse_wave", nameKey = "emote_pulse_wave", tier = "Common", costCoins = 250, style = "Wave" },
	{ id = "victory_spin", nameKey = "emote_victory_spin", tier = "Rare", costCoins = 450, style = "Spin" },
	{ id = "coin_flip", nameKey = "emote_coin_flip", tier = "Rare", costCoins = 550, style = "Flip" },
	{ id = "blade_flourish", nameKey = "emote_blade_flourish", tier = "Legendary", costCoins = 900, style = "Flourish" },
	{ id = "levitate_zen", nameKey = "emote_levitate_zen", tier = "Legendary", costCoins = 1100, style = "Levitate" },
	{ id = "champion_throne", nameKey = "emote_champion_throne", tier = "Mythical", costCoins = 1800, style = "Pedestal" },
}

local SeasonPass: { SeasonPassTierDef } = {
	{ tier = 1, xpRequired = 250, rewardType = "coins", rewardAmount = 150, rewardItemId = nil, label = "150 Coins" },
	{ tier = 2, xpRequired = 500, rewardType = "keys", rewardAmount = 3, rewardItemId = nil, label = "3 Keys" },
	{ tier = 3, xpRequired = 750, rewardType = "wrap", rewardAmount = 0, rewardItemId = "matte_sand", label = "Desert Sand Wrap" },
	{ tier = 4, xpRequired = 1000, rewardType = "coins", rewardAmount = 200, rewardItemId = nil, label = "200 Coins" },
	{ tier = 5, xpRequired = 1250, rewardType = "charm", rewardAmount = 0, rewardItemId = "holo_key", label = "Mini Key Charm" },
	{ tier = 6, xpRequired = 1500, rewardType = "keys", rewardAmount = 5, rewardItemId = nil, label = "5 Keys" },
	{ tier = 7, xpRequired = 1750, rewardType = "emote", rewardAmount = 0, rewardItemId = "holo_salute", label = "Holo Salute Emote" },
	{ tier = 8, xpRequired = 2000, rewardType = "coins", rewardAmount = 250, rewardItemId = nil, label = "250 Coins" },
	{ tier = 9, xpRequired = 2250, rewardType = "wrap", rewardAmount = 0, rewardItemId = "copper_wire", label = "Burnished Copper Wrap" },
	{ tier = 10, xpRequired = 2500, rewardType = "skin", rewardAmount = 0, rewardItemId = "cobalt_striker", label = "Cobalt Striker Skin" },
	{ tier = 11, xpRequired = 2750, rewardType = "keys", rewardAmount = 5, rewardItemId = nil, label = "5 Keys" },
	{ tier = 12, xpRequired = 3000, rewardType = "coins", rewardAmount = 300, rewardItemId = nil, label = "300 Coins" },
	{ tier = 13, xpRequired = 3250, rewardType = "charm", rewardAmount = 0, rewardItemId = "energy_cell", label = "Energy Cell Charm" },
	{ tier = 14, xpRequired = 3500, rewardType = "wrap", rewardAmount = 0, rewardItemId = "bluesteel_mesh", label = "Bluesteel Mesh Wrap" },
	{ tier = 15, xpRequired = 3750, rewardType = "finisher", rewardAmount = 0, rewardItemId = "cryo_freeze", label = "Cryo Crystalize Finisher" },
	{ tier = 16, xpRequired = 4000, rewardType = "keys", rewardAmount = 8, rewardItemId = nil, label = "8 Keys" },
	{ tier = 17, xpRequired = 4250, rewardType = "coins", rewardAmount = 350, rewardItemId = nil, label = "350 Coins" },
	{ tier = 18, xpRequired = 4500, rewardType = "emote", rewardAmount = 0, rewardItemId = "victory_spin", label = "Victory Spin Emote" },
	{ tier = 19, xpRequired = 4750, rewardType = "wrap", rewardAmount = 0, rewardItemId = "ice_crystal", label = "Glacier Crystal Wrap" },
	{ tier = 20, xpRequired = 5000, rewardType = "skin", rewardAmount = 0, rewardItemId = "glacier_edge", label = "Glacier Edge Skin" },
	{ tier = 21, xpRequired = 5250, rewardType = "keys", rewardAmount = 10, rewardItemId = nil, label = "10 Keys" },
	{ tier = 22, xpRequired = 5500, rewardType = "coins", rewardAmount = 400, rewardItemId = nil, label = "400 Coins" },
	{ tier = 23, xpRequired = 5750, rewardType = "charm", rewardAmount = 0, rewardItemId = "prism_crystal", label = "Prism Crystal Charm" },
	{ tier = 24, xpRequired = 6000, rewardType = "wrap", rewardAmount = 0, rewardItemId = "pixel_grid", label = "Geometric Grid Wrap" },
	{ tier = 25, xpRequired = 6250, rewardType = "finisher", rewardAmount = 0, rewardItemId = "neon_beacon", label = "Sky Beacon Finisher" },
	{ tier = 26, xpRequired = 6500, rewardType = "keys", rewardAmount = 12, rewardItemId = nil, label = "12 Keys" },
	{ tier = 27, xpRequired = 6750, rewardType = "emote", rewardAmount = 0, rewardItemId = "blade_flourish", label = "Aero Flourish Emote" },
	{ tier = 28, xpRequired = 7000, rewardType = "wrap", rewardAmount = 0, rewardItemId = "nebula_glass", label = "Nebula Glass Wrap" },
	{ tier = 29, xpRequired = 7250, rewardType = "keys", rewardAmount = 15, rewardItemId = nil, label = "15 Keys" },
	{ tier = 30, xpRequired = 7500, rewardType = "skin", rewardAmount = 0, rewardItemId = "celestial_aether", label = "Celestial Aether Mythical Skin" },
}

local DailyLogin7: { DailyLoginDayDef } = {
	{ day = 1, keys = 2, coins = 100, label = "2 Keys + 100 Coins" },
	{ day = 2, keys = 3, coins = 150, label = "3 Keys + 150 Coins" },
	{ day = 3, keys = 4, coins = 200, label = "4 Keys + 200 Coins" },
	{ day = 4, keys = 5, coins = 250, label = "5 Keys + 250 Coins" },
	{ day = 5, keys = 6, coins = 300, label = "6 Keys + 300 Coins" },
	{ day = 6, keys = 8, coins = 400, label = "8 Keys + 400 Coins" },
	{ day = 7, keys = 15, coins = 600, label = "Grand Bonus: 15 Keys + 600 Coins" },
}

local SkinsById: { [string]: SkinDef } = {}
for _, s in Skins do
	SkinsById[s.id] = s
end
local WrapsById: { [string]: WrapDef } = {}
for _, w in Wraps do
	WrapsById[w.id] = w
end
local CharmsById: { [string]: CharmDef } = {}
for _, c in Charms do
	CharmsById[c.id] = c
end
local FinishersById: { [string]: FinisherDef } = {}
for _, f in Finishers do
	FinishersById[f.id] = f
end
local EmotesById: { [string]: EmoteDef } = {}
for _, e in Emotes do
	EmotesById[e.id] = e
end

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
		table.insert(ShopPool, { kind = "Skin", itemId = s.id, nameKey = s.nameKey, tier = s.tier, baseCoins = s.costCoins })
	end
end
for _, w in Wraps do
	if w.costCoins > 0 and w.masteryElims == 0 then
		table.insert(ShopPool, { kind = "Wrap", itemId = w.id, nameKey = w.nameKey, tier = w.tier, baseCoins = w.costCoins })
	end
end
for _, c in Charms do
	if c.costCoins > 0 then
		table.insert(ShopPool, { kind = "Charm", itemId = c.id, nameKey = c.nameKey, tier = c.tier, baseCoins = c.costCoins })
	end
end
for _, f in Finishers do
	if f.costCoins > 0 then
		table.insert(ShopPool, { kind = "Finisher", itemId = f.id, nameKey = f.nameKey, tier = f.tier, baseCoins = f.costCoins })
	end
end
for _, e in Emotes do
	if e.costCoins > 0 then
		table.insert(ShopPool, { kind = "Emote", itemId = e.id, nameKey = e.nameKey, tier = e.tier, baseCoins = e.costCoins })
	end
end

local DISCOUNT_LADDER = { 15, 20, 25, 20 }

local SkinsWrapsConfig = {
	hasPaidRandomItems = false,
	dailyFeaturedCount = 4,
	dailyResetUtcHour = 0,
	Skins = Skins,
	Wraps = Wraps,
	Charms = Charms,
	Finishers = Finishers,
	Emotes = Emotes,
	SeasonPass = SeasonPass,
	DailyLogin7 = DailyLogin7,
	SkinsById = SkinsById,
	WrapsById = WrapsById,
	CharmsById = CharmsById,
	FinishersById = FinishersById,
	EmotesById = EmotesById,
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

function SkinsWrapsConfig.GetCharm(charmId: string?): CharmDef
	if charmId ~= nil and CharmsById[charmId] ~= nil then
		return CharmsById[charmId]
	end
	return Charms[1]
end

function SkinsWrapsConfig.GetFinisher(finisherId: string?): FinisherDef
	if finisherId ~= nil and FinishersById[finisherId] ~= nil then
		return FinishersById[finisherId]
	end
	return Finishers[1]
end

function SkinsWrapsConfig.GetEmote(emoteId: string?): EmoteDef
	if emoteId ~= nil and EmotesById[emoteId] ~= nil then
		return EmotesById[emoteId]
	end
	return Emotes[1]
end

-- Deterministic UTC-day direct-purchase Daily Shop (transparent prices, zero random boxes)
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
