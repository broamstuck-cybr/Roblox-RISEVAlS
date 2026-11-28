--!strict

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local BallisticsConfig = require("../src/shared/BallisticsConfig")
local CombatMath = require("../src/shared/CombatMath")
local CompetitiveConfig = require("../src/shared/CompetitiveConfig")
local CrosshairCode = require("../src/shared/CrosshairCode")
local EventsTasksConfig = require("../src/shared/EventsTasksConfig")
local GameConfig = require("../src/shared/GameConfig")
local Localization = require("../src/shared/Localization")
local MapRegistry = require("../src/shared/MapRegistry")
local MonetizationConfig = require("../src/shared/MonetizationConfig")
local PartyMath = require("../src/shared/PartyMath")
local RankedConfig = require("../src/shared/RankedConfig")
local SeasonalThemesConfig = require("../src/shared/SeasonalThemesConfig")
local SkinsWrapsConfig = require("../src/shared/SkinsWrapsConfig")
local TowerConfig = require("../src/shared/TowerConfig")
local WeaponConfig = require("../src/shared/WeaponConfig")

local function assertEq(actual: unknown, expected: unknown, msg: string)
	if actual ~= expected then
		error(`FAIL [{msg}]: expected {tostring(expected)}, got {tostring(actual)}`)
	end
end

local function collectLuauFiles(dir: string, out: { string })
	for _, entry in fs.readDir(dir) do
		local full = `{dir}/{entry}`
		if fs.isDir(full) then
			collectLuauFiles(full, out)
		elseif string.sub(entry, -5) == ".luau" then
			table.insert(out, full)
		end
	end
end

-- 1. Verify ALL 55 Complete Official Wiki Weapons (17 Primary, 12 Secondary, 11 Melee, 15 Utility)
local allWeapons = WeaponConfig.ListAll()
assertEq(#allWeapons, 55, "Must define all 55 RISEVALS weapons")
assertEq(#WeaponConfig.ListBySlot("Primary"), 17, "17 Primary weapons")
assertEq(#WeaponConfig.ListBySlot("Secondary"), 12, "12 Secondary weapons")
assertEq(#WeaponConfig.ListBySlot("Melee"), 11, "11 Melee weapons")
assertEq(#WeaponConfig.ListBySlot("Utility"), 15, "15 Utility weapons")
assertEq(#WeaponConfig.GunGameOrder, 20, "Gun Game 20-weapon ladder")
assertEq(WeaponConfig.GunGameOrder[20], "shard_edge", "Gun Game finale #20 is shard_edge")

local scepter = WeaponConfig.Get("scepter_nova")
assert(scepter ~= nil, "scepter_nova missing")
assertEq(scepter.damage, 25, "scepter_nova base damage 25")
assertEq(scepter.magSize, 30, "scepter_nova magSize 30")
assertEq(scepter.ability, "AccelOrb", "scepter_nova AccelOrb ability")

local shard = WeaponConfig.Get("shard_edge")
assert(shard ~= nil, "shard_edge missing")
assertEq(shard.damage, 1, "shard_edge front damage 1")
assertEq(shard.damage * shard.backstabMultiplier, 150, "shard_edge 150 backstab KO")
assertEq(shard.doubleJumps, 1, "shard_edge passive double jump")

local elixir = WeaponConfig.Get("vital_elixir")
assert(elixir ~= nil, "vital_elixir missing")
assertEq(elixir.ability, "ElixirSurge", "vital_elixir ElixirSurge ability")
assertEq(elixir.quickHeal, 50, "vital_elixir instant +50 HP")
assertEq(elixir.abilityCooldown, 30, "vital_elixir 30s cooldown")

local ak = WeaponConfig.Get("akv_pulse")
assert(ak ~= nil, "akv_pulse missing")
assertEq(ak.unlockCostKeys, 0, "AK-V Pulse free starter")
assertEq(ak.damage, 12, "AK-V Pulse base damage 12")
assertEq(ak.minDamage, 6, "AK-V Pulse min damage 6")

local sniper = WeaponConfig.Get("rail_x50")
assert(sniper ~= nil, "rail_x50 missing")
assertEq(sniper.damage * sniper.headshotMultiplier, 150, "Rail-X50 150 headshot KO")
assertEq(sniper.allowMobileAutoShoot, false, "Mobile Auto-Shoot disabled on Sniper")

local bow = WeaponConfig.Get("arc_bow")
assert(bow ~= nil, "arc_bow missing")
assertEq(bow.fireMode, "ChargeBow", "Arc-Bow ChargeBow fireMode")
assertEq(bow.allowMobileAutoShoot, false, "Mobile Auto-Shoot disabled on Bow")

local xbow = WeaponConfig.Get("bolt_xbow")
assert(xbow ~= nil, "bolt_xbow missing")
assertEq(xbow.ability, "SpleefBreak", "Bolt-XBow SpleefBreak ability")
assertEq(xbow.allowMobileAutoShoot, false, "Mobile Auto-Shoot disabled on Crossbow")

local dagger = WeaponConfig.Get("shade_dagger")
assert(dagger ~= nil, "shade_dagger missing")
assertEq(dagger.ability, "Backstab", "Shade-Blade Backstab")

local glass = WeaponConfig.Get("prism_cannon")
assert(glass ~= nil, "prism_cannon missing")
assertEq(glass.allowMobileAutoShoot, false, "Mobile Auto-Shoot disabled on Prism-Cannon")

for _, w in allWeapons do
	assert(w.unlockCostKeys >= 0, `Negative unlockCostKeys on {w.id}`)
	if w.slot == "Melee" or w.slot == "Utility" then
		assertEq(w.allowMobileAutoShoot, false, `Mobile auto-shoot must be false on {w.id}`)
	end
	assert(fs.isFile(w.glbPath), `Missing Blender GLB file: {w.glbPath}`)
end

-- 2. Verify Compliance & Schema v6
assertEq(GameConfig.schemaVersion, 6, "Profile schemaVersion must be 6")
assertEq(GameConfig.defaultSettings.reducedMotion, false, "Default reducedMotion = false")
assertEq(GameConfig.defaultSettings.killcamEnabled, true, "Default killcamEnabled = true")
assertEq(GameConfig.hasPaidRandomItems, false, "ZERO paid random boxes in GameConfig")
assertEq(SkinsWrapsConfig.hasPaidRandomItems, false, "ZERO paid random boxes in SkinsWrapsConfig")
assertEq(MonetizationConfig.hasPaidRandomItems, false, "ZERO paid random boxes in MonetizationConfig")
assertEq(GameConfig.bloodlessHoloSport, true, "Bloodless Holo-Sport flag enabled")
assertEq(GameConfig.maxHp, 150, "Duel HP = 150")
assertEq(GameConfig.arcadeMaxHp, 100, "Arcade HP = 100")
assertEq(GameConfig.aimTrainerDurationSec, 30, "Aim-Trainer drill duration = 30s")
assertEq(GameConfig.freePresetSlots, 3, "Free Loadout Presets = 3")
assertEq(GameConfig.vipPresetSlots, 5, "VIP Loadout Presets = 5")

-- 3. Verify ALL 29 Playable Arenas (18 Regular + 7 Big + 2 Experimental + Spleef + PvE Holo-Tower, 0 Overlaps!)
assertEq(#MapRegistry.Maps, 18, "Must define all 18 Regular competitive maps")
assertEq(#MapRegistry.BigMaps, 7, "Must define all 7 Big maps")
assertEq(#MapRegistry.ExperimentalMaps, 2, "Must define both Experimental maps (spin_factory, titan_gate)")
assertEq(#MapRegistry.CompetitiveMaps, 27, "Must define 27 total competitive maps (18 Regular + 7 Big + 2 Experimental)")
assertEq(#MapRegistry.AllArenas, 29, "Must define all 29 playable arenas")
assertEq(MapRegistry.SpleefArena.id, "spleef_grid", "Spleef arena ID locked")
assertEq(MapRegistry.HoloTowerArena.id, "holo_tower", "PvE Holo-Tower arena ID locked")
assertEq(MapRegistry.ById.spin_factory.category, "Experimental", "spin_factory category = Experimental")
assertEq(MapRegistry.ById.big_cross_plaza.category, "Big", "big_cross_plaza category = Big")
assertEq(MapRegistry.ById.holo_tower.category, "PvE", "holo_tower category = PvE")
assertEq(#MapRegistry.GetVotePool(1, "standard_duel"), 18, "1v1 duel votes from 18 Regular maps")
assertEq(#MapRegistry.GetVotePool(2, "standard_duel"), 18, "2v2 duel votes from 18 Regular maps")
assertEq(#MapRegistry.GetVotePool(1, "ranked_duel"), 18, "Ranked votes strictly from 18 Regular maps")
assertEq(#MapRegistry.GetVotePool(3, "standard_duel"), 9, "3v3+ duel prioritizes 9 Big + Experimental maps")
assertEq(#MapRegistry.GetVotePool(5, "standard_duel"), 9, "5v5 duel prioritizes 9 Big + Experimental maps")
assertEq(#MapRegistry.GetVotePool(1, "arcade_tdm"), 9, "Arcade TDM prioritizes 9 Big + Experimental maps")
assertEq(#MapRegistry.GetVotePool(1, "arcade_ffa"), 9, "Arcade FFA prioritizes 9 Big + Experimental maps")
assertEq(#MapRegistry.GetVotePool(1, "gun_game"), 9, "Gun Game prioritizes 9 Big + Experimental maps")
for i = 1, #MapRegistry.AllArenas do
	local a = MapRegistry.AllArenas[i]
	assert(
		a.category == "Regular" or a.category == "Big" or a.category == "Experimental" or a.category == "LTM" or a.category == "PvE",
		`Invalid arena category on {a.id}: {tostring(a.category)}`
	)
	for j = i + 1, #MapRegistry.AllArenas do
		local b = MapRegistry.AllArenas[j]
		local dx = math.abs(a.originOffset[1] - b.originOffset[1])
		local dz = math.abs(a.originOffset[3] - b.originOffset[3])
		local minX = (a.sizeX + b.sizeX) * 0.5 + 20
		local minZ = (a.sizeZ + b.sizeZ) * 0.5 + 20
		assert(dx >= minX or dz >= minZ, `Map AABB overlap between {a.id} and {b.id}`)
	end
end

-- 4. Verify Full Cosmetics, Season Pass, 7-Day Login & Deterministic Daily Shop
assertEq(#SkinsWrapsConfig.Skins, 24, "24 Skins configured")
assertEq(#SkinsWrapsConfig.Wraps, 30, "30 Universal Wraps configured")
assertEq(#SkinsWrapsConfig.Charms, 12, "12 3D Charms configured")
assertEq(#SkinsWrapsConfig.Finishers, 8, "8 Bloodless Finishers configured")
assertEq(#SkinsWrapsConfig.Emotes, 8, "8 Victory Emotes configured")
assertEq(#SkinsWrapsConfig.SeasonPass, 30, "30-Tier deterministic Season Pass configured")
assertEq(#SkinsWrapsConfig.DailyLogin7, 7, "7-Day Daily Login Bonus configured")

local dayOffersA = SkinsWrapsConfig.GetDailyShopOffers(1_700_000_000)
local dayOffersB = SkinsWrapsConfig.GetDailyShopOffers(1_700_000_000)
local nextDayOffers = SkinsWrapsConfig.GetDailyShopOffers(1_700_000_000 + 86400)
assertEq(#dayOffersA, 4, "Daily shop exposes 4 transparent direct offers")
assertEq(dayOffersA[1].offerId, dayOffersB[1].offerId, "Daily shop deterministic within UTC day")
assert(dayOffersA[1].offerId ~= nextDayOffers[1].offerId, "Daily shop rotates across UTC days")

-- 5. Verify Ranked Competitive System (20 Tiers + ELO Math + Shield)
assertEq(#RankedConfig.Tiers, 20, "20 Ranked Tiers Bronze I -> Archnemesis")
assertEq(RankedConfig.GetTierForElo(0).id, "bronze_1", "0 ELO = Bronze I")
assertEq(RankedConfig.GetTierForElo(600).id, "silver_1", "600 ELO = Silver I")
assertEq(RankedConfig.GetTierForElo(4200).id, "archnemesis", "4200 ELO = Archnemesis")
local winDelta = RankedConfig.ComputeEloDelta(1200, 1200, true, false, false)
assert(winDelta >= 12, "Ranked win grants positive ELO")
local lossShield = RankedConfig.ComputeEloDelta(1200, 1200, false, false, true)
assertEq(lossShield, 0, "Daily ELO shield prevents loss below 1800 ELO")
local lossHigh = RankedConfig.ComputeEloDelta(2400, 2400, false, false, true)
assert(lossHigh <= -10, "No ELO shield above 1800 ELO")

-- 6. Verify Crosshair Pro Code Import/Export
local encoded = CrosshairCode.Encode({ style = "Hybrid", color = "Cyan", size = 10, gap = 4, thickness = 2, outline = true })
assertEq(encoded, "RV1-Hybrid-Cyan-10-4-2-1", "Crosshair code encodes cleanly")
local decoded = CrosshairCode.Decode(encoded)
assert(decoded ~= nil and decoded.size == 10 and decoded.outline == true, "Crosshair code decodes cleanly")
assertEq(CrosshairCode.Decode("INVALID-CODE"), nil, "Invalid crosshair code rejected")

-- 7. Verify 10 Arcade/LTM Modes, Tasks, Mastery & Map Contracts
assertEq(#EventsTasksConfig.EventsAndModes, 13, "13 total modes/events (Duel + Ranked + 10 Arcade/LTM + Modifier)")
local arcadeModes = {
	"arcade_tdm",
	"arcade_ffa",
	"gun_game",
	"mirror_matchup",
	"spleef",
	"shield_surge",
	"double_trouble",
	"big_head",
	"budget_duels",
	"rng_chaos",
}
for _, mid in arcadeModes do
	local ev = EventsTasksConfig.GetEvent(mid)
	assert(ev ~= nil, `Missing Arcade/LTM mode: {mid}`)
	assert(Localization.Dictionaries.vi[ev.nameKey] ~= nil and Localization.Dictionaries.en[ev.nameKey] ~= nil, `Missing VI/EN nameKey for mode {mid}`)
	assert(Localization.Dictionaries.vi[ev.descKey] ~= nil and Localization.Dictionaries.en[ev.descKey] ~= nil, `Missing VI/EN descKey for mode {mid}`)
end
assertEq(EventsTasksConfig.EventsById.double_trouble.damageMultiplier, 2.0, "Double Trouble = 2x damage")
assertEq(EventsTasksConfig.EventsById.big_head.forceBigHead, true, "Big Head forces bigHead")
assertEq(#EventsTasksConfig.BeginnerTasks, 8, "8 Beginner Tasks")
assertEq(#EventsTasksConfig.DailyTasks, 3, "3 Daily Tasks")
assertEq(#EventsTasksConfig.WeeklyContracts, 3, "3 Weekly Contracts")
assertEq(#EventsTasksConfig.MasteryMilestones, 5, "5 Weapon Mastery tiers")
assertEq(#EventsTasksConfig.MapContracts, 6, "6 Map Contract tiers")

-- 8. Verify CombatMath & NaN/Inf Security Guards
assertEq(CombatMath.ComputeFalloffDamage(ak, 30, true), 15, "AK close headshot = 15")
assertEq(CombatMath.ComputeChargeDamage(20, 60, 1.0, true, 1.5), 90, "Full charge bow HS = 90")
assertEq(CombatMath.ComputeRicochetDamage(40, 1, 0.85), 34, "Ricochet 1 bounce = 34")
assert(CombatMath.ComputeFlashIntensity(10, 36, 0.9) > 0.6, "Direct flash intensity high")
local backDmg, isBack = CombatMath.ComputeBackstabDamage(dagger, dagger.damage, { X = 0, Y = 0, Z = -1 }, { X = 0, Y = 0, Z = -1 }, GameConfig.backstabDotThreshold)
assertEq(isBack, true, "Shade-Blade rear strike triggers Backstab")
assertEq(backDmg, 150, "Shade-Blade Backstab deals 150 instant KO")
local shieldRem, blocked = CombatMath.ComputeShieldMitigation(50, { X = 0, Y = 0, Z = 1 }, { X = 0, Y = 0, Z = -1 }, true, 0.90, GameConfig.shieldFrontDotThreshold)
assertEq(blocked, true, "Aegis-Shield blocks opposing front shot")
assertEq(shieldRem, 5, "Aegis-Shield mitigates 90% of frontal 50 dmg -> 5")
assertEq(CombatMath.ClampLagRewind(9.0, 10.0, 0.25), 0.25, "Lag rewind clamped <= 250ms")
assertEq(CombatMath.ClampLagRewind(0 / 0, 10.0, 0.25), 0, "NaN timestamp clamped to 0")
assertEq(CombatMath.ClampLagRewind(-math.huge, 10.0, 0.25), 0, "-Inf timestamp clamped to 0")
assertEq(CombatMath.ValidateOriginDistance(0 / 0, 14), false, "NaN origin distance rejected")
assertEq(CombatMath.ValidateLookAlignment(0 / 0, 0.65), false, "NaN look alignment rejected")

-- 9. Verify 100% VI/EN Localization Parity + Full Content Coverage
local vi = Localization.Dictionaries.vi
local en = Localization.Dictionaries.en
for k in vi do
	assert(en[k] ~= nil and en[k] ~= "", `Missing EN key: {k}`)
end
for k in en do
	assert(vi[k] ~= nil and vi[k] ~= "", `Missing VI key: {k}`)
end
for _, w in allWeapons do
	assert(vi[w.nameKey] ~= nil and en[w.nameKey] ~= nil, `Missing localization for weapon {w.id}`)
end
for _, m in MapRegistry.AllArenas do
	assert(vi[m.nameKey] ~= nil and en[m.nameKey] ~= nil, `Missing localization for map {m.id}`)
end
for _, s in SkinsWrapsConfig.Skins do
	assert(vi[s.nameKey] ~= nil and en[s.nameKey] ~= nil, `Missing localization for skin {s.id}`)
end
for _, w in SkinsWrapsConfig.Wraps do
	assert(vi[w.nameKey] ~= nil and en[w.nameKey] ~= nil, `Missing localization for wrap {w.id}`)
end
for _, c in SkinsWrapsConfig.Charms do
	assert(vi[c.nameKey] ~= nil and en[c.nameKey] ~= nil, `Missing localization for charm {c.id}`)
end
for _, f in SkinsWrapsConfig.Finishers do
	assert(vi[f.nameKey] ~= nil and en[f.nameKey] ~= nil, `Missing localization for finisher {f.id}`)
end
for _, e in SkinsWrapsConfig.Emotes do
	assert(vi[e.nameKey] ~= nil and en[e.nameKey] ~= nil, `Missing localization for emote {e.id}`)
end
for _, r in RankedConfig.Tiers do
	assert(vi[r.nameKey] ~= nil and en[r.nameKey] ~= nil, `Missing localization for rank {r.id}`)
end

-- 9b. Verify Wave-3 Monetization, Receipt Idempotency, Private Server Bounds, Presets & Aim-Trainer Math
assertEq(#MonetizationConfig.GamePassOrder, 2, "2 transparent GamePasses configured")
assertEq(#MonetizationConfig.DevProductOrder, 5, "5 transparent Developer Products configured")
assertEq(MonetizationConfig.GetGamePassByProductId(0), nil, "ProductId 0 must never resolve a GamePass")
assertEq(MonetizationConfig.GetDevProductByProductId(0), nil, "ProductId 0 must never resolve a DevProduct")
assertEq(MonetizationConfig.GetGamePassByProductId(0 / 0), nil, "NaN ProductId rejected")
assertEq(MonetizationConfig.GetDevProductByProductId(-5), nil, "Negative ProductId rejected")

for _, gpKey in MonetizationConfig.GamePassOrder do
	local gp = MonetizationConfig.GamePasses[gpKey]
	assert(gp.robuxPrice >= 19 and gp.robuxPrice <= 199, `GamePass {gpKey} price out of 19-199 R$ range`)
	assert(vi[gp.nameKey] ~= nil and en[gp.nameKey] ~= nil, `Missing VI/EN nameKey for GamePass {gpKey}`)
	assert(vi[gp.descKey] ~= nil and en[gp.descKey] ~= nil, `Missing VI/EN descKey for GamePass {gpKey}`)
end
for _, dpKey in MonetizationConfig.DevProductOrder do
	local dp = MonetizationConfig.DevProducts[dpKey]
	assert(dp.robuxPrice >= 19 and dp.robuxPrice <= 199, `DevProduct {dpKey} price out of 19-199 R$ range`)
	assert(vi[dp.nameKey] ~= nil and en[dp.nameKey] ~= nil, `Missing VI/EN nameKey for DevProduct {dpKey}`)
	assert(vi[dp.descKey] ~= nil and en[dp.descKey] ~= nil, `Missing VI/EN descKey for DevProduct {dpKey}`)
	for _, sid in dp.bundleSkins do
		assert(SkinsWrapsConfig.SkinsById[sid] ~= nil, `Invalid starter bundle skin: {sid}`)
	end
	for _, wid in dp.bundleWraps do
		assert(SkinsWrapsConfig.WrapsById[wid] ~= nil, `Invalid starter bundle wrap: {wid}`)
	end
	for _, cid in dp.bundleCharms do
		assert(SkinsWrapsConfig.CharmsById[cid] ~= nil, `Invalid starter bundle charm: {cid}`)
	end
end

-- Receipt deduplication & bounded ring buffer
local hist: { string } = {}
assertEq(MonetizationConfig.IsReceiptAlreadyProcessed(hist, "tx_001"), false, "Fresh receipt not processed")
hist = MonetizationConfig.RecordReceiptId(hist, "tx_001", 3)
assertEq(MonetizationConfig.IsReceiptAlreadyProcessed(hist, "tx_001"), true, "Recorded receipt detected as processed")
hist = MonetizationConfig.RecordReceiptId(hist, "tx_001", 3)
assertEq(#hist, 1, "Duplicate receipt insert stays idempotent")
hist = MonetizationConfig.RecordReceiptId(hist, "tx_002", 3)
hist = MonetizationConfig.RecordReceiptId(hist, "tx_003", 3)
hist = MonetizationConfig.RecordReceiptId(hist, "tx_004", 3)
assertEq(#hist, 3, "Receipt history ring buffer enforces cap")
assertEq(MonetizationConfig.IsReceiptAlreadyProcessed(hist, "tx_001"), false, "Oldest receipt evicted when ring exceeds cap")
assertEq(MonetizationConfig.IsReceiptAlreadyProcessed(hist, "tx_004"), true, "Newest receipt retained")

-- Private Server Pro clamping & NaN/Inf sanitization
local clampedHi = MonetizationConfig.ClampPrivateServerRules({
	maxHp = 99999,
	gravity = 9999,
	speedMult = 50,
	infiniteAmmo = true,
	instantCooldowns = true,
	bigHeadMode = true,
	forcedMapId = "arena",
})
assertEq(clampedHi.maxHp, 300, "PrivateServer maxHp clamped <= 300")
assertEq(clampedHi.gravity, 196.2, "PrivateServer gravity clamped <= 196.2")
assertEq(clampedHi.speedMult, 2.0, "PrivateServer speedMult clamped <= 2.0")
assertEq(clampedHi.infiniteAmmo, true, "PrivateServer infiniteAmmo preserved")
assertEq(clampedHi.bigHeadMode, true, "PrivateServer bigHeadMode preserved")
assertEq(clampedHi.forcedMapId, "arena", "PrivateServer forcedMapId preserved")

local clampedBad = MonetizationConfig.ClampPrivateServerRules({
	maxHp = 0 / 0,
	gravity = -math.huge,
	speedMult = 0.01,
	forcedMapId = "",
})
assertEq(clampedBad.maxHp, 150, "PrivateServer NaN maxHp falls back to default 150")
assertEq(clampedBad.gravity, 196.2, "PrivateServer -Inf gravity falls back to default 196.2")
assertEq(clampedBad.speedMult, 0.7, "PrivateServer low speedMult clamped >= 0.7")
assertEq(clampedBad.forcedMapId, nil, "PrivateServer empty forcedMapId resets to nil")

-- 5 Loadout Presets (3 Free + 2 VIP)
assertEq(MonetizationConfig.MaxPresetSlots(false), 3, "Non-VIP gets 3 presets")
assertEq(MonetizationConfig.MaxPresetSlots(true), 5, "VIP gets 5 presets")
assertEq(MonetizationConfig.IsPresetSlotAllowed(3, false), true, "Slot 3 allowed for free")
assertEq(MonetizationConfig.IsPresetSlotAllowed(4, false), false, "Slot 4 locked for non-VIP")
assertEq(MonetizationConfig.IsPresetSlotAllowed(5, true), true, "Slot 5 allowed for VIP")
assertEq(MonetizationConfig.IsPresetSlotAllowed(0 / 0, true), false, "NaN slot rejected")

-- Aim-Trainer accuracy math
assertEq(MonetizationConfig.ComputeAimAccuracyPct(0, 0), 0, "0/0 aim accuracy = 0%")
assertEq(MonetizationConfig.ComputeAimAccuracyPct(18, 20), 90, "18/20 aim accuracy = 90%")
assertEq(MonetizationConfig.ComputeAimAccuracyPct(25, 20), 100, "Aim accuracy clamped <= 100%")
assertEq(MonetizationConfig.ComputeAimAccuracyPct(0 / 0, 10), 0, "NaN aim accuracy safely returns 0%")

-- 9c. Verify Wave-4 Physics (Coyote, Jump Buffer, Air-Strafe, Ramp Projection, Bloom, ADS Sens)
assertEq(CombatMath.CanCoyoteJump(0.08, 0.12), true, "Coyote jump allowed within 120ms")
assertEq(CombatMath.CanCoyoteJump(0.20, 0.12), false, "Coyote jump rejected after 120ms")
assertEq(CombatMath.CanCoyoteJump(0 / 0, 0.12), false, "NaN coyote time rejected")
assertEq(CombatMath.IsJumpBuffered(0.09, 0.12), true, "Jump buffer active within 120ms")
assertEq(CombatMath.IsJumpBuffered(0.18, 0.12), false, "Expired jump buffer rejected")

local asX, asZ = CombatMath.ComputeAirStrafeVelocity(45, 0, 1, 0, 30, 11.5, 0.016)
assert(asX >= 45 and math.abs(asZ) < 1e-4, "Air-strafe must preserve high horizontal momentum (no mid-air speed kill!)")
local steerX, steerZ = CombatMath.ComputeAirStrafeVelocity(30, 0, 0, 1, 30, 11.5, 0.05)
assert(steerX >= 30 and steerZ > 0, "Perpendicular air-strafe accelerates laterally while preserving forward speed")

local rampVec = CombatMath.ComputeRampSlideVector({ X = 0, Y = 0, Z = -1 }, { X = 0, Y = 0.866, Z = 0.5 })
assert(rampVec.Y > 0.3 and rampVec.Z < -0.5, "Ramp-slope projection launches cleanly along upward ramp normal")
assert(CombatMath.ComputeCrosshairBloom(5, 1.0, 4, false) > CombatMath.ComputeCrosshairBloom(5, 1.0, 4, true), "Crosshair tightens on ADS")
assert(CombatMath.ComputeAdsSensitivity(1.0, 0.5, true, true) < CombatMath.ComputeAdsSensitivity(1.0, 0.5, true, false), "Scoped sensitivity scales tighter than hip/ADS")

-- 9d. Verify Wave-4 12 Animation States, Online Party Squads, Rematch & 11 Seasonal Event Themes
assertEq(#PartyMath.ANIMATION_STATES, 12, "12 procedural first-person animation states defined")
assertEq(PartyMath.EaseOutCubic(0), 0, "EaseOutCubic(0) = 0")
assertEq(PartyMath.EaseOutCubic(1), 1, "EaseOutCubic(1) = 1")
assertEq(PartyMath.MAX_PARTY_SIZE, 5, "Online Party max size = 5")
assertEq(PartyMath.IsValidPartySize(5), true, "5-player party valid")
assertEq(PartyMath.IsValidPartySize(6), false, "6-player party rejected")

local squad = PartyMath.BuildSquadTeam({ 101, 102, 103 }, { 201, 102, 202 }, 4)
assertEq(#squad, 4, "Squad team filled to 4")
assertEq(squad[1], 101, "Party leader placed on Team A")
assertEq(squad[2], 102, "Party member 2 kept on same team")
assertEq(squad[3], 103, "Party member 3 kept on same team")
assertEq(squad[4], 201, "Remaining slot filled without duplicates")

assertEq(PartyMath.IsRematchAccepted({ 1 }, { 2 }, { [1] = true }, false), false, "PvP rematch requires both teams")
assertEq(PartyMath.IsRematchAccepted({ 1 }, { 2 }, { [1] = true, [2] = true }, false), true, "PvP rematch accepted when both teams vote")
assertEq(PartyMath.IsRematchAccepted({ 1 }, {}, { [1] = true }, true), true, "Bot duel rematch accepted on player vote")

assertEq(#SeasonalThemesConfig.Themes, 11, "All 11 Official RIVALS Seasonal Event Themes configured")
local lockedThemes = {
	"spooky_2024",
	"festive_2024",
	"april_fools",
	"birthday_1st",
	"spooky_2025",
	"festive_2025",
	"valentine_2026",
	"lucky_2026",
	"summer_2026",
	"birthday_2nd",
	"spooky_2026",
}
for _, tid in lockedThemes do
	local th = SeasonalThemesConfig.ById[tid]
	assert(th ~= nil, `Missing seasonal theme: {tid}`)
	assert(vi[th.nameKey] ~= nil and en[th.nameKey] ~= nil, `Missing VI/EN localization for theme {tid}`)
end
assert(SeasonalThemesConfig.GetActiveTheme(0).id ~= SeasonalThemesConfig.GetActiveTheme(86400 * 7).id, "Seasonal themes rotate deterministically")

-- 9e. Verify Wave-5 PvE Holo-Tower 10-Wave Co-Op Spec & Revive Math
assertEq(#TowerConfig.Waves, 10, "Holo-Tower defines all 10 escalating PvE waves")
assertEq(TowerConfig.arenaId, "holo_tower", "Holo-Tower arenaId locked")
assertEq(TowerConfig.lobbyPadMode, "pve_tower", "Holo-Tower lobby pad mode locked")
assertEq(TowerConfig.reviveDurationSec, 2.5, "Co-Op revive duration = 2.5s")
assertEq(TowerConfig.reviveRadiusStuds, 8.0, "Co-Op revive radius = 8.0 studs")
assertEq(TowerConfig.reviveRestoreHp, 75, "Co-Op revive restores 75 HP")
local scout = TowerConfig.GetEnemy("holo_scout")
local marksman = TowerConfig.GetEnemy("holo_marksman")
local aegis = TowerConfig.GetEnemy("holo_aegis")
local warden = TowerConfig.GetEnemy("mini_boss_warden")
local overlord = TowerConfig.GetEnemy("boss_nexus_overlord")
assert(scout ~= nil and scout.hp == 80, "holo_scout = 80 HP")
assert(marksman ~= nil and marksman.hp == 110, "holo_marksman = 110 HP")
assert(aegis ~= nil and aegis.hp == 240 and aegis.frontMitigation == 0.4, "holo_aegis = 240 HP / 40% front mitigation")
assert(warden ~= nil and warden.hp == 650 and warden.isBoss == true, "mini_boss_warden = 650 HP boss")
assert(overlord ~= nil and overlord.hp == 1500 and overlord.laserSweepDamage == 18 and overlord.damage == 28 and overlord.telegraphSec == 1.1, "boss_nexus_overlord = 1500 HP / 18 sweep / 28 orb / 1.1s telegraph")
assertEq(TowerConfig.Waves[5].boss, "mini_boss_warden", "Wave 5 spawns mini_boss_warden")
assertEq(TowerConfig.Waves[10].boss, "boss_nexus_overlord", "Wave 10 spawns boss_nexus_overlord")
local totalKeys, totalCoins, totalTokens = TowerConfig.ComputeTotalClearRewards()
assertEq(totalKeys, 31, "Full 10-wave clear rewards 31 total Keys (19 wave + 12 bonus)")
assertEq(totalCoins, 420, "Full 10-wave clear rewards 420 Coins")
assertEq(totalTokens, 520, "Full 10-wave clear rewards 520 EventTokens")
assertEq(TowerConfig.ComputeReviveProgress(0, 1.0, true), 1.0, "Revive progress advances within radius")
assertEq(TowerConfig.ComputeReviveProgress(2.0, 1.0, true), 2.5, "Revive progress clamps at 2.5s")
assertEq(TowerConfig.ComputeReviveProgress(1.0, 1.0, false), 0, "Revive progress decays outside radius")
assertEq(TowerConfig.ComputeReviveProgress(0 / 0, 0.5, true), 0, "NaN revive progress safely returns 0")
for enemyId, eDef in TowerConfig.Enemies do
	assert(vi[eDef.nameKey] ~= nil and en[eDef.nameKey] ~= nil, `Missing VI/EN localization for Tower enemy {enemyId}`)
end

-- 9f. Verify Wave-6 RIVALS Shooting & Aiming Parity, Recoil Patterns, Ranked 3P Lock, Keybinds & Pro Settings
local p1, y1, r1 = BallisticsConfig.SampleRecoilKick("akv_pulse", "Auto", 1, false)
local p4, y4, _ = BallisticsConfig.SampleRecoilKick("akv_pulse", "Auto", 4, false)
local pAds, _, _ = BallisticsConfig.SampleRecoilKick("akv_pulse", "Auto", 4, true)
assertEq(y1, 0, "First shot has zero horizontal yaw jitter (first-shot laser accuracy)")
assert(p1 > 0 and p4 > p1, "Sustained fire climbs steeper than first shot")
assert(math.abs(y4) > 0, "Sustained auto fire produces alternating horizontal recoil pattern")
assert(pAds < p4, "ADS reduces recoil kick compared to hipfire")
assert(r1 > 5, "Recoil pattern specifies smooth positive recovery rate")

local recP, recY = BallisticsConfig.StepRecoilRecovery(p4, y4, r1, 0.05)
assert(recP < p4 and math.abs(recY) < math.abs(y4), "Recoil recovery spring smoothly returns toward zero")
local nanP, nanY = BallisticsConfig.StepRecoilRecovery(0 / 0, 1, 10, 0.05)
assertEq(nanP, 0, "NaN recoil recovery pitch safely clamped to 0")
assertEq(nanY, 0, "NaN recoil recovery yaw safely clamped to 0")

for _, projId in { "arc_bow", "bolt_xbow", "nova_rpg", "chroma_marker", "prism_rifle", "kinetic_sling", "scepter_nova", "arc_launcher", "ember_flare", "exo_blaster" } do
	assert(BallisticsConfig.GetProjectileSpec(projId) ~= nil, `Missing client ballistic projectile spec for {projId}`)
end

assertEq(BallisticsConfig.IsThirdPersonAllowed(false), true, "Third-Person allowed in Lobby/Casual/Arcade")
assertEq(BallisticsConfig.IsThirdPersonAllowed(true), false, "Third-Person strictly locked OFF in Ranked matches")

assertEq(BallisticsConfig.ComputeEffectiveAimAssist(100, false), 1.0, "100% aim assist in Casual = 1.0")
assertEq(BallisticsConfig.ComputeEffectiveAimAssist(100, true), 0.5, "100% aim assist automatically halved to 0.5 in Ranked")
assertEq(BallisticsConfig.ComputeEffectiveAimAssist(0 / 0, false), 0, "NaN aim assist safely returns 0")
assertEq(BallisticsConfig.ShouldMobileAutoShoot(CombatMath.IsMobileAutoShootAllowed(ak), true, true), true, "Mobile Auto-Shoot allowed on Assault Rifle when enabled")
assertEq(BallisticsConfig.ShouldMobileAutoShoot(CombatMath.IsMobileAutoShootAllowed(ak), false, true), false, "Mobile Auto-Shoot respects player toggle OFF")
assertEq(BallisticsConfig.ShouldMobileAutoShoot(CombatMath.IsMobileAutoShootAllowed(sniper), true, true), false, "Mobile Auto-Shoot strictly OFF on Sniper")
assertEq(BallisticsConfig.ShouldMobileAutoShoot(CombatMath.IsMobileAutoShootAllowed(bow), true, true), false, "Mobile Auto-Shoot strictly OFF on Bow")
assertEq(BallisticsConfig.ShouldMobileAutoShoot(CombatMath.IsMobileAutoShootAllowed(xbow), true, true), false, "Mobile Auto-Shoot strictly OFF on Crossbow")

local isLow, urg = BallisticsConfig.IsLowAmmoShot(5, 30)
assertEq(isLow, true, "5/30 triggers Low-Ammo magazine click warning")
assert(urg > 0 and urg <= 1, "Low-Ammo urgency ratio in (0, 1]")
local notLow, _ = BallisticsConfig.IsLowAmmoShot(20, 30)
assertEq(notLow, false, "20/30 does not trigger Low-Ammo warning")

assertEq(
	BallisticsConfig.ShouldPlayBulletWhiz({ X = 0, Y = 5, Z = 0 }, { X = 0, Y = 5, Z = 40 }, { X = 3, Y = 5, Z = -40 }, 6.0),
	true,
	"Bullet Whiz fires when enemy shot passes within 6 studs of camera"
)
assertEq(
	BallisticsConfig.ShouldPlayBulletWhiz({ X = 0, Y = 5, Z = 0 }, { X = 25, Y = 5, Z = 40 }, { X = 25, Y = 5, Z = -40 }, 6.0),
	false,
	"Bullet Whiz stays silent for distant shots"
)

local cax, caz, _, _ = BallisticsConfig.StepCharmPendulum(0, 0, 0, 0, 15, -18, 0.03)
assert(cax > 0 and caz < 0, "Charm pendulum sways dynamically under drive impulse")

-- Keybind remapper & conflict swap across all 16 customizable actions (incl. QuickUtility = E, Emote = T)
assertEq(#BallisticsConfig.KeybindActions, 16, "16 customizable keybind actions defined")
assertEq(BallisticsConfig.DefaultKeybinds.QuickUtility, "E", "QuickUtility defaults to E")
assertEq(BallisticsConfig.DefaultKeybinds.Emote, "T", "Emote defaults to T")
assertEq(GameConfig.defaultSettings.keybinds.QuickUtility, "E", "DefaultSettings QuickUtility = E")
for _, act in BallisticsConfig.KeybindActions do
	assert(GameConfig.defaultSettings.keybinds[act] ~= nil, `Missing default keybind for {act}`)
	assert(vi[`key_{act}`] ~= nil and en[`key_{act}`] ~= nil, `Missing VI/EN key label for {act}`)
end
local remapped, okSwap = BallisticsConfig.ApplyKeybindRemap(BallisticsConfig.DefaultKeybinds, "Slide", "R")
assertEq(okSwap, true, "Valid keybind remap succeeds")
assertEq(remapped.Slide, "R", "Slide rebound to R")
assertEq(remapped.Reload, "C", "Conflicting Reload swapped cleanly to old Slide key C")
local _, okBad = BallisticsConfig.ApplyKeybindRemap(remapped, "InvalidAction", "X")
assertEq(okBad, false, "Invalid action keybind remap rejected")

-- 6 Kill Sounds & 4 Colorblind Palettes
assertEq(#BallisticsConfig.KillSounds, 6, "6 selectable Kill Sounds configured")
for _, ks in BallisticsConfig.KillSounds do
	assert(vi[ks.nameKey] ~= nil and en[ks.nameKey] ~= nil, `Missing VI/EN localization for kill sound {ks.id}`)
end
assertEq(#BallisticsConfig.ColorblindPalettes, 4, "4 Colorblind Team Palettes configured")
for _, pal in BallisticsConfig.ColorblindPalettes do
	assert(vi[pal.nameKey] ~= nil and en[pal.nameKey] ~= nil, `Missing VI/EN localization for palette {pal.id}`)
end

-- 9g. Verify Wave-7 Smart Bot AI, 8-Player Knockout Bracket, Clans, Killcam Buffer, Seasonal Props (11/11) & Schema v6
assertEq(#CompetitiveConfig.DifficultyOrder, 4, "4 Smart Bot AI difficulty tiers configured")
local dRookie = CompetitiveConfig.GetDifficulty("Rookie")
local dCont = CompetitiveConfig.GetDifficulty("Contender")
local dOnyx = CompetitiveConfig.GetDifficulty("Onyx")
local dArch = CompetitiveConfig.GetDifficulty("Archnemesis")
assert(dRookie.reactionDelaySec > dCont.reactionDelaySec and dCont.reactionDelaySec > dOnyx.reactionDelaySec and dOnyx.reactionDelaySec > dArch.reactionDelaySec, "Bot reaction delay tightens monotonically with difficulty")
assert(dRookie.accuracyConeDeg > dCont.accuracyConeDeg and dCont.accuracyConeDeg > dOnyx.accuracyConeDeg and dOnyx.accuracyConeDeg > dArch.accuracyConeDeg, "Bot accuracy cone tightens monotonically with difficulty")
assert(dRookie.slideJumpChance < dArch.slideJumpChance and dRookie.jumpPadChance < dArch.jumpPadChance, "Higher bot tiers slide-jump & use jump pads more aggressively")
assertEq(CompetitiveConfig.IsHigherDifficulty("Archnemesis", "Onyx"), true, "Archnemesis > Onyx")
assertEq(CompetitiveConfig.IsHigherDifficulty("Rookie", "Onyx"), false, "Rookie < Onyx")
assertEq(CompetitiveConfig.SelectBotWeaponSlot(5, 18, "Tank"), "Melee", "Bot switches to Melee at <= 7 studs")
assertEq(CompetitiveConfig.SelectBotWeaponSlot(16, 18, "Rusher"), "Secondary", "Bot switches to Secondary at close range")
assertEq(CompetitiveConfig.SelectBotWeaponSlot(45, 0, "Marksman"), "Secondary", "Bot switches to Secondary when primary mag is empty")
assertEq(CompetitiveConfig.SelectBotWeaponSlot(45, 12, "Marksman"), "Primary", "Bot uses Primary at mid/long range with ammo")
for _, diffId in CompetitiveConfig.DifficultyOrder do
	local dd = CompetitiveConfig.GetDifficulty(diffId)
	assert(vi[dd.nameKey] ~= nil and en[dd.nameKey] ~= nil, `Missing VI/EN localization for bot difficulty {diffId}`)
end

-- 8-Player Single-Elimination Knockout Bracket Progression (QF -> SF -> Finals)
local mockEntrants: { CompetitiveConfig.BracketEntrant } = {}
for i = 1, 8 do
	table.insert(mockEntrants, {
		id = `E_{i}`,
		name = `Fighter{i}`,
		isBot = i > 1,
		userId = if i == 1 then 1001 else nil,
		difficulty = "Contender",
		archetype = "Rusher",
		clanTag = if i == 1 then "PRO" else "",
	})
end
local bracket = CompetitiveConfig.CreateBracket(mockEntrants)
assertEq(#bracket.rounds[1], 4, "Bracket has 4 Quarterfinal matches")
assertEq(#bracket.rounds[2], 2, "Bracket has 2 Semifinal matches")
assertEq(#bracket.rounds[3], 1, "Bracket has 1 Finals match")
assertEq(CompetitiveConfig.RecordBracketMatchWinner(bracket, 1, 1, "E_1"), true, "QF1 winner recorded")
assertEq(CompetitiveConfig.RecordBracketMatchWinner(bracket, 1, 2, "E_3"), true, "QF2 winner recorded")
assertEq(CompetitiveConfig.RecordBracketMatchWinner(bracket, 1, 3, "E_5"), true, "QF3 winner recorded")
assertEq(CompetitiveConfig.RecordBracketMatchWinner(bracket, 1, 4, "E_7"), true, "QF4 winner recorded")
assertEq(bracket.currentRound, 2, "Bracket advances to Semifinals after 4 QF wins")
assertEq(CompetitiveConfig.RecordBracketMatchWinner(bracket, 2, 1, "E_1"), true, "SF1 winner recorded")
assertEq(CompetitiveConfig.RecordBracketMatchWinner(bracket, 2, 2, "E_7"), true, "SF2 winner recorded")
assertEq(bracket.currentRound, 3, "Bracket advances to Finals after 2 SF wins")
assertEq(CompetitiveConfig.RecordBracketMatchWinner(bracket, 3, 1, "BAD_ID"), false, "Invalid finalist rejected")
assertEq(CompetitiveConfig.RecordBracketMatchWinner(bracket, 3, 1, "E_1"), true, "Finals winner recorded")
assertEq(bracket.championId, "E_1", "Tournament Champion ID resolved cleanly")
assertEq(bracket.championName, "Fighter1", "Tournament Champion Name resolved cleanly")

-- Clans / Crews Tag Regex, Profanity/Reserved Block & XP Level
local validTag, tagErr = CompetitiveConfig.ValidateClanTag("  rv9 ")
assertEq(validTag, "RV9", "Valid 3-char clan tag uppercased & trimmed")
assertEq(tagErr, nil, "Valid clan tag returns nil error")
local badShort, _ = CompetitiveConfig.ValidateClanTag("A")
assertEq(badShort, nil, "1-char clan tag rejected")
local badLong, _ = CompetitiveConfig.ValidateClanTag("ABCDE")
assertEq(badLong, nil, "5-char clan tag rejected")
local badChars, _ = CompetitiveConfig.ValidateClanTag("R-V!")
assertEq(badChars, nil, "Non-alphanumeric clan tag rejected")
local badReserved, _ = CompetitiveConfig.ValidateClanTag("admin")
assertEq(badReserved, nil, "Reserved ADMIN clan tag rejected")
local badProfane, _ = CompetitiveConfig.ValidateClanTag("fuck")
assertEq(badProfane, nil, "Profane clan tag rejected")
assertEq(CompetitiveConfig.FormatTaggedName("Hero", "RV9"), "[RV9] Hero", "Clan tag formatted cleanly")
assertEq(CompetitiveConfig.FormatTaggedName("Hero", ""), "Hero", "Empty clan tag omits brackets")
assertEq(CompetitiveConfig.ComputeClanLevel(0), 1, "0 Clan XP = Lv.1")
assertEq(CompetitiveConfig.ComputeClanLevel(500), 3, "500 Clan XP = Lv.3")
assertEq(CompetitiveConfig.ComputeClanLevel(0 / 0), 1, "NaN Clan XP = Lv.1")

-- Killcam Replay Circular Buffer Cap & 2.5s Window Slice
local rFrames: { CompetitiveConfig.ReplayFrame } = {}
for i = 1, 85 do
	CompetitiveConfig.PushReplayFrame(rFrames, {
		t = i * 0.05,
		px = i,
		py = 5,
		pz = 0,
		lx = 0,
		ly = 0,
		lz = -1,
		health = 150,
		shotFlash = i % 10 == 0,
	}, CompetitiveConfig.ReplayMaxFrames)
end
assertEq(#rFrames, 60, "Replay buffer strictly capped at 60 frames (3.0s @ 20Hz)")
local sliced = CompetitiveConfig.SliceReplayFrames(rFrames, 85 * 0.05, CompetitiveConfig.ReplayDurationSec)
assert(#sliced >= 48 and #sliced <= 52, `Replay 2.5s slice expected ~50 frames, got {#sliced}`)

-- All 11/11 Seasonal Themes -> 5 LobbySeasonalProps Group Mapping
local expectedPropMap: { [string]: string } = {
	festive_2024 = "WinterProps",
	festive_2025 = "WinterProps",
	spooky_2024 = "SpookyProps",
	spooky_2025 = "SpookyProps",
	spooky_2026 = "SpookyProps",
	birthday_1st = "AnniversaryProps",
	birthday_2nd = "AnniversaryProps",
	valentine_2026 = "AnniversaryProps",
	april_fools = "AnniversaryProps",
	summer_2026 = "SummerProps",
	lucky_2026 = "SummerProps",
}
for _, th in SeasonalThemesConfig.Themes do
	assertEq(CompetitiveConfig.GetSeasonalPropGroup(th.id), expectedPropMap[th.id], `Theme {th.id} maps to exact LobbySeasonalProps folder`)
end
assertEq(CompetitiveConfig.GetSeasonalPropGroup("unknown_theme"), "DefaultProps", "Unknown theme falls back to DefaultProps")

-- DataService v6 migration fields & Replay skip static invariants
local dataServiceSrc = fs.readFile("src/server/DataService.luau")
for _, field in { "clanTag", "clanXpContributed", "tournamentWins", "botBestDifficulty" } do
	assert(string.find(dataServiceSrc, field, 1, true) ~= nil, `DataService v6 missing field: {field}`)
end
local replaySrc = fs.readFile("src/client/ReplayController.luau")
assert(string.find(replaySrc, "Enum.KeyCode.Space", 1, true) ~= nil, "ReplayController must support Space skip")
assert(string.find(replaySrc, "ReducedMotion", 1, true) ~= nil, "ReplayController must respect reducedMotion")

-- 9h-trackB. Verify Track-B RIVALS Core Parity (ComputeSpreadDeg, StepProjectilePhysics, FastFall, WallSkid, BindToRenderStep, Scope, X-Hitmarker, Enemy Highlight)
local sniperHip = CombatMath.ComputeSpreadDeg(sniper, false, false, false)
local sniperAds = CombatMath.ComputeSpreadDeg(sniper, true, false, false)
local akHip = CombatMath.ComputeSpreadDeg(ak, false, false, false)
local akCrouch = CombatMath.ComputeSpreadDeg(ak, false, true, false)
local akAir = CombatMath.ComputeSpreadDeg(ak, false, false, true)
assertEq(sniperHip, 15.0, "Unscoped Sniper retains heavy 15.0 deg hipfire spread")
assertEq(sniperAds, 0.0, "Scoped / 0-Frame Quickscope Sniper has 0.0 deg spread")
assert(akCrouch < akHip, "Crouching tightens weapon spread (0.55x)")
assert(akAir > akHip, "Airborne hipfire widens spread (1.65x)")

local pNext, vNext = CombatMath.StepProjectilePhysics({ X = 0, Y = 10, Z = 0 }, { X = 0, Y = 0, Z = -100 }, 20, 36, 0.1)
assert(pNext.Z < -10, "Stepped projectile advances forward with acceleration")
assert(vNext.Y < -3.5 and pNext.Y < 10, "Stepped projectile applies gravity drop cleanly")
local pZero, _ = CombatMath.StepProjectilePhysics({ X = 5, Y = 5, Z = 5 }, { X = 10, Y = 0, Z = 0 }, 0, 36, 0)
assertEq(pZero.X, 5, "Zero dt projectile step preserves position")

local ff1 = CombatMath.ComputeFastFallY(0, 0.25)
assertEq(ff1, -22, "Mid-Air Fast Fall applies -88 studs/s^2 acceleration")
local ffCap = CombatMath.ComputeFastFallY(-60, 1.0)
assertEq(ffCap, -72, "Mid-Air Fast Fall caps downward velocity at -72 studs/s")
assertEq(CombatMath.ComputeFastFallY(0 / 0, 0.1), 0, "NaN Fast Fall safely returns 0")

local skid = CombatMath.ComputeWallSkidVelocity({ X = -20, Y = -45, Z = -30 }, { X = 1, Y = 0, Z = 0 })
assertEq(skid.Y, -10, "Wall Skid clamps downward Y velocity to -10 studs/s")
assert(math.abs(skid.X) < 1e-4, "Wall Skid removes inward wall velocity")
assertEq(skid.Z, -30, "Wall Skid preserves lateral glide tangent along wall")

local vmCtrlSrc = fs.readFile("src/client/ViewmodelController.luau")
assert(string.find(vmCtrlSrc, "BindToRenderStep", 1, true) ~= nil, "ViewmodelController must use BindToRenderStep")
assert(string.find(vmCtrlSrc, "Enum.RenderPriority.Camera.Value + 1", 1, true) ~= nil, "Camera recoil priority must be Camera + 1")
assert(string.find(vmCtrlSrc, "Enum.RenderPriority.Camera.Value + 2", 1, true) ~= nil, "Viewmodel priority must be Camera + 2")

local hudSrc = fs.readFile("src/client/HUDController.luau")
assert(string.find(hudSrc, "SniperScopeOverlay", 1, true) ~= nil, "HUDController must render circular blacked-out SniperScopeOverlay")
assert(string.find(hudSrc, "XHitmarker", 1, true) ~= nil, "HUDController must render 4-Prong Animated XHitmarker")

local repSrc = fs.readFile("src/client/ReplicationController.luau")
assert(string.find(repSrc, "RisevalsEnemyHighlight", 1, true) ~= nil, "ReplicationController must apply Red Enemy Combat Highlight")
assert(string.find(repSrc, "IsDuelBot", 1, true) ~= nil and string.find(repSrc, "IsTowerBot", 1, true) ~= nil, "Enemy Highlight must extend to Duel & Tower bots")

-- 9h-step2. Verify Step-2 FPS Framework Blueprint + Deep-Investigator Parity Upgrades
-- A. Runtime Spring.luau test via @lune/luau + @lune/roblox
local springEnv: { [string]: unknown } = {
	Vector3 = roblox.Vector3,
	math = math,
	table = table,
}
local SpringMod = luau.load(fs.readFile("src/shared/Spring.luau"), {
	debugName = "Spring",
	environment = springEnv,
})()
local sp = SpringMod.new(5, 50, 4, 4)
sp:Shove(roblox.Vector3.new(2, 0, 0))
local pAfter1 = sp:Update(0.016)
assert(pAfter1.X > 0, "Spring shove must advance position cleanly")
sp:Shove(roblox.Vector3.new(0 / 0, math.huge, -math.huge))
local pAfterNan = sp:Update(10.0)
assert(pAfterNan.X == pAfterNan.X and pAfterNan.Y == pAfterNan.Y and pAfterNan.Z == pAfterNan.Z, "Spring guards NaN/Inf and clamps dt <= 0.05")
for _ = 1, 120 do
	sp:Update(0.03)
end
assert(sp.Position.Magnitude < 0.05, "Damped spring settles cleanly back to target")
sp:Reset()
assertEq(sp.Position.Magnitude, 0, "Spring Reset zeros position")

-- B. Runtime ParabolaMath.luau test via @lune/luau + @lune/roblox
local paraEnv: { [string]: unknown } = {
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	math = math,
	table = table,
}
local ParabolaMod = luau.load(fs.readFile("src/shared/ParabolaMath.luau"), {
	debugName = "ParabolaMath",
	environment = paraEnv,
})()
local para = ParabolaMod.FromLaunch(roblox.Vector3.new(0, 5, 0), roblox.Vector3.new(0, 30, -60), -196.2, 16)
assert(para.A < 0, "Parabola curvature A must be negative under downward gravity")
local pt0 = ParabolaMod.SamplePoint(para, 0)
local ptMid = ParabolaMod.SamplePoint(para, 0.5)
local v0 = ParabolaMod.SampleVelocity(para, 0)
local v1 = ParabolaMod.SampleVelocity(para, 1)
assert((pt0 - roblox.Vector3.new(0, 5, 0)).Magnitude < 1e-3, "Parabola SamplePoint(0) equals launch origin")
assert(ptMid.Y > 5.5 and ptMid.Z < -5, "Upward-launched parabola arcs upward and forward")
assert(ParabolaMod.SampleSlope(para, 0) > 0.4, "Parabola SampleSlope(0) reflects upward launch angle")
assert(v1.Y < v0.Y, "Parabola SampleVelocity Y decreases under gravity")

-- C. Continuous adsAlpha ComputeSpreadDeg + Deflect Cone Math + RPG Rocket Jump + Projectile Specs
local sniperMid = CombatMath.ComputeSpreadDeg(sniper, 0.36, false, false)
local sniperPeak = CombatMath.ComputeSpreadDeg(sniper, 0.72, false, false)
assert(sniperMid > 0 and sniperMid < 15.0, "Sniper mid-ADS adsAlpha smoothly tightens spread")
assertEq(sniperPeak, 0.0, "Sniper reaches exact 0.0 deg spread at adsAlpha >= 0.72")
assertEq(
	CombatMath.IsProjectileInDeflectCone({ X = 0, Y = 0, Z = -6 }, { X = 0, Y = 0, Z = 0 }, { X = 0, Y = 0, Z = -1 }, 12, 0.25),
	true,
	"Projectile inside frontal deflect cone is intercepted"
)
assertEq(
	CombatMath.IsProjectileInDeflectCone({ X = 0, Y = 0, Z = 6 }, { X = 0, Y = 0, Z = 0 }, { X = 0, Y = 0, Z = -1 }, 12, 0.25),
	false,
	"Projectile behind defender is NOT deflected"
)
assertEq(
	CombatMath.IsProjectileInDeflectCone({ X = 0, Y = 0, Z = -25 }, { X = 0, Y = 0, Z = 0 }, { X = 0, Y = 0, Z = -1 }, 12, 0.25),
	false,
	"Projectile outside deflect range is NOT deflected"
)

local rpgDef = WeaponConfig.Get("nova_rpg")
assert(rpgDef ~= nil and rpgDef.selfLaunchVelocity >= 88, "nova_rpg must have selfLaunchVelocity >= 88 for Rocket Jump")
for _, projWid in { "twin_darts", "kinetic_sling", "cryo_ray", "lance_spear" } do
	assert(BallisticsConfig.GetProjectileSpec(projWid) ~= nil, `Missing stepped projectile spec for {projWid}`)
end
assertEq(GameConfig.defaultSettings.darkFlash, false, "Default darkFlash setting = false")

-- D. FirstPersonArms exclusion from OFFSET_CACHE + IK ordering + ActiveProjectiles / Shield / Vignette / VIP Aura invariants
local wmSrc = fs.readFile("src/shared/WeaponModels.luau")
assert(string.find(wmSrc, 'FindFirstAncestor("FirstPersonArms") == nil', 1, true) ~= nil, "WeaponModels must exclude FirstPersonArms from OFFSET_CACHE")
local setCfPos = string.find(vmCtrlSrc, "WeaponModels.SetCFrame(CurrentModel", 1, true)
local ikPos = string.find(vmCtrlSrc, "WeaponModels.UpdateFirstPersonArms(CurrentModel", 1, true)
assert(setCfPos ~= nil and ikPos ~= nil and setCfPos < ikPos, "ViewmodelController must call SetCFrame BEFORE UpdateFirstPersonArms")
assert(string.find(vmCtrlSrc, "subPartDeltas.AnimBolt", 1, true) == nil, "ViewmodelController must NOT feed AnimBolt into support hand IK")

local combatSrc = fs.readFile("src/server/CombatService.luau")
assert(string.find(combatSrc, "ActiveProjectiles", 1, true) ~= nil, "CombatService must maintain ActiveProjectiles registry")
assert(string.find(combatSrc, "reflectProjectilesInCone", 1, true) ~= nil, "CombatService must support Katana Deflect & Airblast projectile reflection")
assert(string.find(combatSrc, "vst.shieldRaised == true", 1, true) ~= nil, "Aegis-Shield front block must enforce vst.shieldRaised")
assert(string.find(combatSrc, "st.lastMeleeTime", 1, true) ~= nil, "CombatService must separate lastMeleeTime from lastFireTime")
assert(string.find(combatSrc, "st.equipReadyAt", 1, true) ~= nil, "CombatService must enforce equipReadyAt")
assert(string.find(combatSrc, "ClearArenaHazards", 1, true) ~= nil, "CombatService must expose ClearArenaHazards")
assert(string.find(fs.readFile("src/server/MatchService.luau"), "ClearArenaHazards", 1, true) ~= nil, "MatchService must call ClearArenaHazards on round reset")
assert(string.find(hudSrc, "DamageVignette", 1, true) ~= nil, "HUDController must render procedural Red DamageVignette")
assert(string.find(hudSrc, "FlashOverlay", 1, true) == nil, "HUDController must NOT duplicate FlashOverlay (owned by VFXController)")
assert(string.find(fs.readFile("src/server/MonetizationService.luau"), "IsInMatchCallback", 1, true) ~= nil, "MonetizationService must suppress VipGoldAura during PvP matches")

-- 9i. Static Parity Checks: 55/55 WeaponModels + WeaponModelSpecs, Wave-6 Anchors & Zero Dead Remotes
local modelBuildersSrc = fs.readFile("src/shared/WeaponModels.luau") .. "\n" .. fs.readFile("src/shared/WeaponModelSpecs.luau")
assert(string.find(modelBuildersSrc, "SightAnchor", 1, true) ~= nil, "WeaponModels must expose SightAnchor")
assert(string.find(modelBuildersSrc, "EjectPort", 1, true) ~= nil, "WeaponModels must expose EjectPort")
assert(string.find(modelBuildersSrc, "AnimCharm", 1, true) ~= nil, "WeaponModels must expose AnimCharm pendulum group")
for _, w in allWeapons do
	assert(string.find(modelBuildersSrc, w.id, 1, true) ~= nil, `Weapon ID {w.id} missing from WeaponModels/WeaponModelSpecs`)
end

local serverFiles: { string } = {}
local clientFiles: { string } = {}
collectLuauFiles("src/server", serverFiles)
collectLuauFiles("src/client", clientFiles)
local serverBlob = ""
for _, p in serverFiles do
	serverBlob ..= "\n" .. fs.readFile(p)
end
local clientBlob = ""
for _, p in clientFiles do
	clientBlob ..= "\n" .. fs.readFile(p)
end
local remotesSrc = fs.readFile("src/shared/Remotes.luau")
local definedRemotes: { [string]: boolean } = {}
for remoteName in string.gmatch(remotesSrc, '\t"([A-Za-z0-9_]+)",') do
	definedRemotes[remoteName] = true
	assert(string.find(serverBlob, `"{remoteName}"`, 1, true) ~= nil, `Dead remote on server: {remoteName}`)
	assert(string.find(clientBlob, `"{remoteName}"`, 1, true) ~= nil, `Dead remote on client: {remoteName}`)
end

-- 9j. Studio F5 Boot, RIVALS Shooting Parity & Runtime Hardening Regression Invariants
local allSrcFiles: { string } = {}
collectLuauFiles("src", allSrcFiles)
for _, path in allSrcFiles do
	local src = fs.readFile(path)
	for usedRemote in string.gmatch(src, 'Remotes%.Get%(%s*"([A-Za-z0-9_]+)"%s*%)') do
		assert(definedRemotes[usedRemote] == true, `Undefined remote "{usedRemote}" referenced in {path}`)
	end
end

local clientBootSrc = fs.readFile("src/client/init.client.luau")
assert(string.find(clientBootSrc, "Enum.CoreGuiType.Backpack", 1, true) ~= nil, "init.client must disable CoreGui Backpack")
local lastStartPos = string.find(clientBootSrc, "TournamentClanUI.Start()", 1, true)
local readySyncPos = string.find(clientBootSrc, 'Remotes.Get("DeviceReport")', 1, true)
assert(lastStartPos ~= nil and readySyncPos ~= nil and readySyncPos > lastStartPos, "DeviceReport ready handshake must fire after all 13 controllers start")

local weaponCtrlSrc = fs.readFile("src/client/WeaponController.luau")
assert(string.find(weaponCtrlSrc, "WeaponController.SetModalActive", 1, true) ~= nil, "WeaponController must expose SetModalActive")
assert(string.find(weaponCtrlSrc, "WeaponController.QuickSwap", 1, true) ~= nil, "WeaponController must support RIVALS Q QuickSwap")
assert(string.find(weaponCtrlSrc, "if not hadProfile or curWid ~= LastEquippedVisualId", 1, true) ~= nil, "SyncProfile must equip viewmodel on first boot")
assert(string.find(weaponCtrlSrc, 'def.fireMode == "Burst"', 1, true) ~= nil, "WeaponController hold-fire must support Burst weapons")

for _, uiPath in {
	"src/client/HUDController.luau",
	"src/client/UI/ProSettingsUI.luau",
	"src/client/UI/PartySpectateUI.luau",
	"src/client/UI/TournamentClanUI.luau",
} do
	local uiSrc = fs.readFile(uiPath)
	assert(string.find(uiSrc, ".Modal = true", 1, true) ~= nil, `{uiPath} must unlock First-Person mouse with Modal = true`)
	assert(string.find(uiSrc, "SetModalActive(", 1, true) ~= nil, `{uiPath} must sync WeaponController.SetModalActive`)
end

local specSrc = fs.readFile("src/client/SpectateController.luau")
assert(string.find(specSrc, "Enum.CameraMode.Classic", 1, true) ~= nil, "SpectateController must unlock Classic camera while spectating")
assert(string.find(vmCtrlSrc, "CFrame.Angles(deltaPitch, deltaYaw, CamRollCurrent)", 1, true) ~= nil, "ViewmodelController must apply absolute CamRollCurrent")
assert(string.find(vmCtrlSrc, "0.01344", 1, true) ~= nil, "ViewmodelController InvertY must compensate 2x BaseCamera Y sensitivity")

local moveSrc = fs.readFile("src/client/MovementController.luau")
assert(string.find(moveSrc, "Enum.HumanoidRigType.R15", 1, true) ~= nil, "MovementController must guard HipHeight crouch for R15 only")

assert(string.find(dataServiceSrc, "RunService:IsStudio()", 1, true) ~= nil, "DataService must fast-fallback in Studio when API Services are off")
assert(string.find(fs.readFile("src/server/WorldBuilder.luau"), 'CollectionService:AddTag(bot, "PracticeBot")', 1, true) ~= nil, "WorldBuilder bots must be tagged PracticeBot")
assert(string.find(combatSrc, "ResetMagazinesKeepSlot", 1, true) ~= nil, "CombatService must expose ResetMagazinesKeepSlot")
assert(string.find(combatSrc, "ValidateLookAlignment", 1, true) == nil, "CombatService must use anti-wall-clip clamp instead of fragile head-look rejection")
assert(string.find(combatSrc, "freshHum.BreakJointsOnDeath = false", 1, true) ~= nil, "CombatService must respawn PracticeBot with fresh Humanoid")
assert(string.find(fs.readFile("src/server/BotAIService.luau"), 'Remotes.Get("DamageTaken")', 1, true) ~= nil, "BotAIService must fire DamageTaken feedback")
assert(string.find(fs.readFile("src/server/RollbackService.luau"), "char:PivotTo(", 1, true) ~= nil, "RollbackService must rewind rigidly via PivotTo")

for _, svcPath in {
	"src/server/MatchService.luau",
	"src/server/TournamentService.luau",
	"src/server/TowerService.luau",
} do
	local svcSrc = fs.readFile(svcPath)
	assert(string.find(svcSrc, "Enum.HumanoidStateType.Dead", 1, true) ~= nil, `{svcPath} teleportPlayerAsync must reload dead Humanoids`)
	assert(string.find(svcSrc, "hum.UseJumpPower = true", 1, true) ~= nil, `{svcPath} teleportPlayerAsync must enforce UseJumpPower = true`)
end

-- 10. Static Code Hygiene Scan across ALL src/**/*.luau files
local luauFiles: { string } = {}
collectLuauFiles("src", luauFiles)
assert(#luauFiles >= 63, `Expected >= 63 Luau source modules, got {#luauFiles}`)

for _, path in luauFiles do
	local src = fs.readFile(path)
	local firstLine = string.match(src, "^([^\r\n]+)") or ""
	assertEq(firstLine, "--!strict", `Missing --!strict header in {path}`)

	local lineNo = 0
	for line in string.gmatch(src .. "\n", "(.-)\n") do
		lineNo += 1
		local codeOnly = string.gsub(line, "%-%-.*$", "")
		local sanitized = string.gsub(codeOnly, "task%.wait%s*%(", "TASK_WAIT(")
		sanitized = string.gsub(sanitized, "task%.spawn%s*%(", "TASK_SPAWN(")
		sanitized = string.gsub(sanitized, "task%.delay%s*%(", "TASK_DELAY(")
		assert(string.find(sanitized, "%f[%w_]wait%s*%(") == nil, `Forbidden legacy wait() at {path}:{lineNo}`)
		assert(string.find(sanitized, "%f[%w_]spawn%s*%(") == nil, `Forbidden legacy spawn() at {path}:{lineNo}`)
		assert(string.find(sanitized, "%f[%w_]delay%s*%(") == nil, `Forbidden legacy delay() at {path}:{lineNo}`)
		assert(string.find(codeOnly, ":LoadCharacter%s*%(") == nil, `Deprecated LoadCharacter() at {path}:{lineNo}`)
		assert(string.find(line, "TODO") == nil and string.find(line, "FIXME") == nil, `Forbidden TODO/FIXME at {path}:{lineNo}`)
	end
end

-- 11. Verify Future Lighting & 3D Asset Manifest
local projText = fs.readFile("default.project.json")
assert(string.find(projText, '"Technology"%s*:%s*"Future"') ~= nil, "default.project.json must set Lighting.Technology = Future")
assert(fs.isFile(".studio/ASSET_MANIFEST.json"), "Missing .studio/ASSET_MANIFEST.json")

print(
	`RISEVALS Step-2 Parity Lune test suite OK: {#allWeapons} weapons, {#MapRegistry.AllArenas} playable arenas, {#TowerConfig.Waves} PvE Tower waves, {#CompetitiveConfig.DifficultyOrder} Smart Bot tiers, 8P Tournament bracket, Clans, Killcam replay, Spring+ParabolaMath, {#SeasonalThemesConfig.Themes}/11 seasonal prop mappings, {#BallisticsConfig.KeybindActions} keybinds, {#luauFiles} strict modules verified.`
)
process.exit(0)
