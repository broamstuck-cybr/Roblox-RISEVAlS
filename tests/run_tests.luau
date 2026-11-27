--!strict

local fs = require("@lune/fs")
local process = require("@lune/process")

local CombatMath = require("../src/shared/CombatMath")
local CrosshairCode = require("../src/shared/CrosshairCode")
local EventsTasksConfig = require("../src/shared/EventsTasksConfig")
local GameConfig = require("../src/shared/GameConfig")
local Localization = require("../src/shared/Localization")
local MapRegistry = require("../src/shared/MapRegistry")
local RankedConfig = require("../src/shared/RankedConfig")
local SkinsWrapsConfig = require("../src/shared/SkinsWrapsConfig")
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

-- 1. Verify ALL 52 Playable Weapons (16 Primary, 12 Secondary, 10 Melee, 14 Utility)
local allWeapons = WeaponConfig.ListAll()
assertEq(#allWeapons, 52, "Must define all 52 RISEVALS weapons")
assertEq(#WeaponConfig.ListBySlot("Primary"), 16, "16 Primary weapons")
assertEq(#WeaponConfig.ListBySlot("Secondary"), 12, "12 Secondary weapons")
assertEq(#WeaponConfig.ListBySlot("Melee"), 10, "10 Melee weapons")
assertEq(#WeaponConfig.ListBySlot("Utility"), 14, "14 Utility weapons")
assertEq(#WeaponConfig.GunGameOrder, 20, "Gun Game 20-weapon ladder")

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

-- 2. Verify Compliance & Schema v3
assertEq(GameConfig.schemaVersion, 3, "Profile schemaVersion must be 3")
assertEq(GameConfig.hasPaidRandomItems, false, "ZERO paid random boxes in GameConfig")
assertEq(SkinsWrapsConfig.hasPaidRandomItems, false, "ZERO paid random boxes in SkinsWrapsConfig")
assertEq(GameConfig.bloodlessHoloSport, true, "Bloodless Holo-Sport flag enabled")
assertEq(GameConfig.maxHp, 150, "Duel HP = 150")
assertEq(GameConfig.arcadeMaxHp, 100, "Arcade HP = 100")

-- 3. Verify ALL 18 Competitive Maps + Spleef LTM Arena (0 AABB Overlaps!)
assertEq(#MapRegistry.Maps, 18, "Must define all 18 competitive maps")
assertEq(#MapRegistry.AllArenas, 19, "Must define 18 competitive + 1 Spleef arena")
assertEq(MapRegistry.SpleefArena.id, "spleef_grid", "Spleef arena ID locked")
for i = 1, #MapRegistry.AllArenas do
	local a = MapRegistry.AllArenas[i]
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

-- 7. Verify Modes, Tasks, Mastery & Map Contracts
assertEq(#EventsTasksConfig.EventsAndModes, 9, "9 Modes & Events configured")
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

-- 10. Static Code Hygiene Scan across ALL src/**/*.luau files
local luauFiles: { string } = {}
collectLuauFiles("src", luauFiles)
assert(#luauFiles >= 24, `Expected >= 24 Luau source modules, got {#luauFiles}`)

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
	`RISEVALS Wave-2 Lune test suite OK: {#allWeapons} weapons, {#MapRegistry.Maps}+1 maps, {#SkinsWrapsConfig.Skins} skins, {#SkinsWrapsConfig.Wraps} wraps, {#SkinsWrapsConfig.Charms} charms, {#SkinsWrapsConfig.Finishers} finishers, {#SkinsWrapsConfig.Emotes} emotes, {#RankedConfig.Tiers} ranks, {#luauFiles} strict modules verified.`
)
process.exit(0)
