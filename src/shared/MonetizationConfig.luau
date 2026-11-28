--!strict

export type GamePassKey = "vip_pass" | "season_pass_premium"
export type DevProductKey =
	"gift_vip"
	| "gift_season_pass"
	| "party_boost_2x"
	| "streak_shield"
	| "starter_cosmetic_pack"

export type GamePassDef = {
	key: string,
	productId: number,
	robuxPrice: number,
	nameKey: string,
	descKey: string,
	coinMultiplier: number,
	xpMultiplier: number,
	extraPresetSlots: number,
	grantsPrivateServerPro: boolean,
}

export type DevProductDef = {
	key: string,
	productId: number,
	robuxPrice: number,
	nameKey: string,
	descKey: string,
	isGift: boolean,
	grantsPass: string?,
	durationSec: number,
	shieldCharges: number,
	bundleSkins: { string },
	bundleWraps: { string },
	bundleCharms: { string },
}

export type PrivateServerRules = {
	maxHp: number,
	gravity: number,
	speedMult: number,
	infiniteAmmo: boolean,
	instantCooldowns: boolean,
	bigHeadMode: boolean,
	forcedMapId: string?,
	forcedMode: string?,
	seasonalThemeId: string?,
}

export type AimDrillMode = "Gridshot" | "Tracking" | "Headshot"

-- Transparent, low-price Robux catalog (19-199 R$). ZERO paid random items / lootboxes!
-- After publishing to Roblox, replace productId = 0 with your real numeric GamePass/DevProduct IDs from create.roblox.com.
local GamePasses: { [string]: GamePassDef } = {
	vip_pass = {
		key = "vip_pass",
		productId = 0,
		robuxPrice = 149,
		nameKey = "rbx_vip_pass",
		descKey = "rbx_vip_pass_desc",
		coinMultiplier = 1.2,
		xpMultiplier = 1.2,
		extraPresetSlots = 2,
		grantsPrivateServerPro = true,
	},
	season_pass_premium = {
		key = "season_pass_premium",
		productId = 0,
		robuxPrice = 199,
		nameKey = "rbx_season_pass_premium",
		descKey = "rbx_season_pass_premium_desc",
		coinMultiplier = 1.0,
		xpMultiplier = 1.0,
		extraPresetSlots = 0,
		grantsPrivateServerPro = false,
	},
}

local DevProducts: { [string]: DevProductDef } = {
	gift_vip = {
		key = "gift_vip",
		productId = 0,
		robuxPrice = 149,
		nameKey = "rbx_gift_vip",
		descKey = "rbx_gift_vip_desc",
		isGift = true,
		grantsPass = "vip_pass",
		durationSec = 0,
		shieldCharges = 0,
		bundleSkins = {},
		bundleWraps = {},
		bundleCharms = {},
	},
	gift_season_pass = {
		key = "gift_season_pass",
		productId = 0,
		robuxPrice = 199,
		nameKey = "rbx_gift_season_pass",
		descKey = "rbx_gift_season_pass_desc",
		isGift = true,
		grantsPass = "season_pass_premium",
		durationSec = 0,
		shieldCharges = 0,
		bundleSkins = {},
		bundleWraps = {},
		bundleCharms = {},
	},
	party_boost_2x = {
		key = "party_boost_2x",
		productId = 0,
		robuxPrice = 29,
		nameKey = "rbx_party_boost_2x",
		descKey = "rbx_party_boost_2x_desc",
		isGift = false,
		grantsPass = nil,
		durationSec = 1800,
		shieldCharges = 0,
		bundleSkins = {},
		bundleWraps = {},
		bundleCharms = {},
	},
	streak_shield = {
		key = "streak_shield",
		productId = 0,
		robuxPrice = 19,
		nameKey = "rbx_streak_shield",
		descKey = "rbx_streak_shield_desc",
		isGift = false,
		grantsPass = nil,
		durationSec = 0,
		shieldCharges = 1,
		bundleSkins = {},
		bundleWraps = {},
		bundleCharms = {},
	},
	starter_cosmetic_pack = {
		key = "starter_cosmetic_pack",
		productId = 0,
		robuxPrice = 49,
		nameKey = "rbx_starter_cosmetic_pack",
		descKey = "rbx_starter_cosmetic_pack_desc",
		isGift = false,
		grantsPass = nil,
		durationSec = 0,
		shieldCharges = 0,
		bundleSkins = { "aegis_gold" },
		bundleWraps = { "cobalt_weave", "neon_circuit" },
		bundleCharms = { "crown_streak" },
	},
}

local GamePassOrder: { string } = { "vip_pass", "season_pass_premium" }
local DevProductOrder: { string } = {
	"streak_shield",
	"party_boost_2x",
	"starter_cosmetic_pack",
	"gift_vip",
	"gift_season_pass",
}

local DefaultPrivateServerRules: PrivateServerRules = {
	maxHp = 150,
	gravity = 196.2,
	speedMult = 1.0,
	infiniteAmmo = false,
	instantCooldowns = false,
	bigHeadMode = false,
	forcedMapId = nil,
	forcedMode = nil,
	seasonalThemeId = nil,
}

local MonetizationConfig = {
	hasPaidRandomItems = false,
	freePresetSlots = 3,
	vipPresetSlots = 5,
	maxReceiptHistory = 64,
	GamePasses = GamePasses,
	DevProducts = DevProducts,
	GamePassOrder = GamePassOrder,
	DevProductOrder = DevProductOrder,
	DefaultPrivateServerRules = DefaultPrivateServerRules,
}

local function isFinite(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v) < math.huge
end

function MonetizationConfig.GetGamePass(key: string): GamePassDef?
	if key == "vip_pass" then
		return GamePasses.vip_pass
	elseif key == "season_pass_premium" then
		return GamePasses.season_pass_premium
	end
	return nil
end

function MonetizationConfig.GetDevProduct(key: string): DevProductDef?
	if key == "gift_vip" then
		return DevProducts.gift_vip
	elseif key == "gift_season_pass" then
		return DevProducts.gift_season_pass
	elseif key == "party_boost_2x" then
		return DevProducts.party_boost_2x
	elseif key == "streak_shield" then
		return DevProducts.streak_shield
	elseif key == "starter_cosmetic_pack" then
		return DevProducts.starter_cosmetic_pack
	end
	return nil
end

function MonetizationConfig.GetGamePassByProductId(productId: number): GamePassDef?
	if not isFinite(productId) or productId <= 0 then
		return nil
	end
	for _, key in GamePassOrder do
		local def = GamePasses[key]
		if def.productId == productId then
			return def
		end
	end
	return nil
end

function MonetizationConfig.GetDevProductByProductId(productId: number): DevProductDef?
	if not isFinite(productId) or productId <= 0 then
		return nil
	end
	for _, key in DevProductOrder do
		local def = DevProducts[key]
		if def.productId == productId then
			return def
		end
	end
	return nil
end

function MonetizationConfig.IsReceiptAlreadyProcessed(history: { string }, receiptId: string): boolean
	for _, id in history do
		if id == receiptId then
			return true
		end
	end
	return false
end

function MonetizationConfig.RecordReceiptId(history: { string }, receiptId: string, maxKeep: number?): { string }
	local out = table.clone(history)
	if MonetizationConfig.IsReceiptAlreadyProcessed(out, receiptId) then
		return out
	end
	table.insert(out, receiptId)
	local cap = maxKeep or MonetizationConfig.maxReceiptHistory
	while #out > cap do
		table.remove(out, 1)
	end
	return out
end

function MonetizationConfig.ClampPrivateServerRules(raw: { [string]: unknown }): PrivateServerRules
	local base = table.clone(DefaultPrivateServerRules)
	if isFinite(raw.maxHp) then
		base.maxHp = math.clamp(math.floor(raw.maxHp :: number), 50, 300)
	end
	if isFinite(raw.gravity) then
		base.gravity = math.clamp(raw.gravity :: number, 35, 196.2)
	end
	if isFinite(raw.speedMult) then
		base.speedMult = math.clamp(raw.speedMult :: number, 0.7, 2.0)
	end
	if typeof(raw.infiniteAmmo) == "boolean" then
		base.infiniteAmmo = raw.infiniteAmmo
	end
	if typeof(raw.instantCooldowns) == "boolean" then
		base.instantCooldowns = raw.instantCooldowns
	end
	if typeof(raw.bigHeadMode) == "boolean" then
		base.bigHeadMode = raw.bigHeadMode
	end
	if typeof(raw.forcedMapId) == "string" and #raw.forcedMapId > 0 then
		base.forcedMapId = raw.forcedMapId
	else
		base.forcedMapId = nil
	end
	if typeof(raw.forcedMode) == "string" and #raw.forcedMode > 0 then
		base.forcedMode = raw.forcedMode
	else
		base.forcedMode = nil
	end
	if typeof(raw.seasonalThemeId) == "string" and #raw.seasonalThemeId > 0 then
		base.seasonalThemeId = raw.seasonalThemeId
	else
		base.seasonalThemeId = nil
	end
	return base
end

function MonetizationConfig.MaxPresetSlots(hasVip: boolean): number
	return if hasVip then MonetizationConfig.vipPresetSlots else MonetizationConfig.freePresetSlots
end

function MonetizationConfig.IsPresetSlotAllowed(slotIndex: number, hasVip: boolean): boolean
	if not isFinite(slotIndex) then
		return false
	end
	local idx = math.floor(slotIndex)
	return idx >= 1 and idx <= MonetizationConfig.MaxPresetSlots(hasVip)
end

function MonetizationConfig.ComputeAimAccuracyPct(hits: number, shots: number): number
	if not isFinite(hits) or not isFinite(shots) or shots <= 0 or hits <= 0 then
		return 0
	end
	return math.clamp(math.floor((hits / shots) * 100 + 0.5), 0, 100)
end

return table.freeze(MonetizationConfig)
