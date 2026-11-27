--!strict

local fs = require("@lune/fs")
local process = require("@lune/process")

local CombatMath = require("../src/shared/CombatMath")
local EventsTasksConfig = require("../src/shared/EventsTasksConfig")
local GameConfig = require("../src/shared/GameConfig")
local Localization = require("../src/shared/Localization")
local MapRegistry = require("../src/shared/MapRegistry")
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

-- 1. Verify ALL 16 Flagship Weapons (4 Primary, 4 Secondary, 4 Melee, 4 Utility)
local allWeapons = WeaponConfig.ListAll()
assertEq(#allWeapons, 16, "Must define all 16 RISEVALS weapons")
assertEq(#WeaponConfig.ListBySlot("Primary"), 4, "4 Primary weapons")
assertEq(#WeaponConfig.ListBySlot("Secondary"), 4, "4 Secondary weapons")
assertEq(#WeaponConfig.ListBySlot("Melee"), 4, "4 Melee weapons")
assertEq(#WeaponConfig.ListBySlot("Utility"), 4, "4 Utility weapons")

local ak = WeaponConfig.Get("akv_pulse")
assert(ak ~= nil, "akv_pulse missing")
assertEq(ak.unlockCostKeys, 0, "AK-V Pulse free starter")
assertEq(ak.damage, 12, "AK-V Pulse base damage 12")
assertEq(ak.minDamage, 6, "AK-V Pulse min damage 6")
assertEq(ak.headshotMultiplier, 1.25, "AK-V Pulse 1.25x HS")
assertEq(ak.fireInterval, 0.10, "AK-V Pulse fireInterval 0.10")
assertEq(ak.magSize, 20, "AK-V Pulse mag 20")

local burst = WeaponConfig.Get("burst_vx")
assert(burst ~= nil, "burst_vx missing")
assertEq(burst.fireMode, "Burst", "Burst-VX fireMode")
assertEq(burst.burstCount, 3, "Burst-VX 3-round burst")
assertEq(burst.damage, 20, "Burst-VX 20 dmg")

local shotgun = WeaponConfig.Get("breach_12")
assert(shotgun ~= nil, "breach_12 missing")
assertEq(shotgun.pellets, 10, "Breach-12 fires 10 pellets")
assertEq(shotgun.damage * shotgun.pellets, 80, "Breach-12 point-blank max 80")

local sniper = WeaponConfig.Get("rail_x50")
assert(sniper ~= nil, "rail_x50 missing")
assertEq(sniper.damage, 50, "Rail-X50 body damage 50")
assertEq(sniper.damage * sniper.headshotMultiplier, 150, "Rail-X50 150 headshot KO")
assertEq(sniper.allowMobileAutoShoot, false, "Mobile Auto-Shoot disabled on Sniper")

local rev = WeaponConfig.Get("apex_revolver")
assert(rev ~= nil, "apex_revolver missing")
assertEq(rev.ability, "FanShot", "Apex-6 FanShot ability")
assert(rev.emptyReloadTime < rev.reloadTime, "Apex-6 speedloader empty reload beats partial")

local beam = WeaponConfig.Get("ion_beam")
assert(beam ~= nil, "ion_beam missing")
assertEq(beam.fireMode, "Beam", "Ion-Beam fireMode")
assertEq(beam.bypassShield, true, "Ion-Beam pierces Shield")
assertEq(beam.bypassDeflect, true, "Ion-Beam pierces Deflect")
assertEq(math.floor(beam.damage / beam.fireInterval + 0.5), 70, "Ion-Beam exact 70 DPS")

local dagger = WeaponConfig.Get("shade_dagger")
assert(dagger ~= nil, "shade_dagger missing")
assertEq(dagger.ability, "Backstab", "Shade-Blade Backstab")
assertEq(dagger.allowMobileAutoShoot, false, "Mobile Auto-Shoot disabled on Melee")

local shield = WeaponConfig.Get("aegis_shield")
assert(shield ~= nil, "aegis_shield missing")
assertEq(shield.ability, "FrontShield", "Aegis-Shield FrontShield")
assertEq(shield.shieldMaxHp, 500, "Aegis-Shield 500 HP")

local solar = WeaponConfig.Get("solar_pool")
assert(solar ~= nil, "solar_pool missing")
assertEq(solar.ability, "SolarZone", "Solar-Pool Holo-Hazard")
assertEq(solar.dps, 25, "Solar-Pool 25 DPS")
assertEq(solar.bypassShield, true, "Solar-Pool pierces Shield")

local grapple = WeaponConfig.Get("grapple_hook")
assert(grapple ~= nil, "grapple_hook missing")
assertEq(grapple.ability, "GrappleHook", "Grapple-Hook ability")
assertEq(grapple.doubleJumps, 1, "Grapple-Hook grants +1 double jump")

for _, w in allWeapons do
	assert(w.unlockCostKeys >= 0, `Negative unlockCostKeys on {w.id}`)
	if w.slot == "Melee" or w.slot == "Utility" then
		assertEq(w.allowMobileAutoShoot, false, `Mobile auto-shoot must be false on {w.id}`)
	end
	assert(fs.isFile(w.glbPath), `Missing Blender GLB file: {w.glbPath}`)
end

-- 2. Verify Compliance & Schema v2
assertEq(GameConfig.schemaVersion, 2, "Profile schemaVersion must be 2")
assertEq(GameConfig.hasPaidRandomItems, false, "ZERO paid random lootboxes in GameConfig")
assertEq(SkinsWrapsConfig.hasPaidRandomItems, false, "ZERO paid random lootboxes in SkinsWrapsConfig")
assertEq(GameConfig.bloodlessHoloSport, true, "Bloodless Holo-Sport flag enabled")
assertEq(GameConfig.maxHp, 150, "Baseline duel HP = 150")
assertEq(GameConfig.roundsToWin, 5, "First-to-5 rounds")

-- 3. Verify ALL 5 Symmetrical Maps
assertEq(#MapRegistry.Maps, 5, "Must define all 5 symmetrical arenas")
local docks = MapRegistry.Get("harbor_docks")
assertEq(docks.id, "harbor_docks", "Harbor Docks registered")
assertEq(docks.hazardFloor, true, "Harbor Docks hazard water enabled")
assertEq(docks.explosiveCanisters, 4, "Harbor Docks 4 explosive canisters")

-- 4. Verify Skins, Wraps, Finishers & Deterministic Daily Rotating Shop
assertEq(#SkinsWrapsConfig.Skins, 8, "8 Skins configured")
assertEq(#SkinsWrapsConfig.Wraps, 12, "12 Universal Wraps configured")
assertEq(#SkinsWrapsConfig.Finishers, 4, "4 Bloodless Finishers configured")
local dayOffersA = SkinsWrapsConfig.GetDailyShopOffers(1_700_000_000)
local dayOffersB = SkinsWrapsConfig.GetDailyShopOffers(1_700_000_000)
local nextDayOffers = SkinsWrapsConfig.GetDailyShopOffers(1_700_000_000 + 86400)
assertEq(#dayOffersA, 4, "Daily shop exposes 4 transparent direct offers")
assertEq(dayOffersA[1].offerId, dayOffersB[1].offerId, "Daily shop deterministic within same UTC day")
assert(dayOffersA[1].offerId ~= nextDayOffers[1].offerId, "Daily shop rotates across UTC days")
for _, off in dayOffersA do
	assert(off.saleCoins < off.baseCoins, "Daily shop applies real discount")
end

-- 5. Verify Events, LTMs, Tasks, Contracts & Mastery Milestones
assertEq(#EventsTasksConfig.EventsAndModes, 4, "4 Events & LTMs")
assertEq(#EventsTasksConfig.BeginnerTasks, 8, "8 Beginner Tasks")
assertEq(#EventsTasksConfig.DailyTasks, 3, "3 Daily Tasks")
assertEq(#EventsTasksConfig.WeeklyContracts, 3, "3 Weekly Contracts")
assertEq(#EventsTasksConfig.MasteryMilestones, 5, "5 Weapon Mastery tiers")
assertEq(EventsTasksConfig.GetKeysMultiplier(2 * 86400 + 100), 2.0, "Weekend activates Double Keys 2.0x")

-- 6. Verify REAL CombatMath production module
assertEq(CombatMath.ComputeFalloffDamage(ak, 30, false), 12, "AK close body = 12")
assertEq(CombatMath.ComputeFalloffDamage(ak, 30, true), 15, "AK close headshot = 15")
assertEq(CombatMath.ComputeFalloffDamage(ak, 200, false), 6, "AK long dropoff = 6")
assertEq(CombatMath.ComputeFalloffDamage(sniper, 500, true), 150, "Rail-X50 500-stud HS = 150")

local backDmg, isBack = CombatMath.ComputeBackstabDamage(
	dagger,
	dagger.damage,
	{ X = 0, Y = 0, Z = -1 },
	{ X = 0, Y = 0, Z = -1 },
	GameConfig.backstabDotThreshold
)
assertEq(isBack, true, "Shade-Blade rear strike triggers Backstab")
assertEq(backDmg, 150, "Shade-Blade Backstab deals 150 instant KO")

local frontDmg, isFrontBack = CombatMath.ComputeBackstabDamage(
	dagger,
	dagger.damage,
	{ X = 0, Y = 0, Z = -1 },
	{ X = 0, Y = 0, Z = 1 },
	GameConfig.backstabDotThreshold
)
assertEq(isFrontBack, false, "Shade-Blade frontal strike does not Backstab")
assertEq(frontDmg, 40, "Shade-Blade frontal slash deals 40")

local shieldRem, blocked = CombatMath.ComputeShieldMitigation(
	50,
	{ X = 0, Y = 0, Z = 1 },
	{ X = 0, Y = 0, Z = -1 },
	true,
	0.90,
	GameConfig.shieldFrontDotThreshold
)
assertEq(blocked, true, "Aegis-Shield blocks opposing front shot")
assertEq(shieldRem, 5, "Aegis-Shield mitigates 90% of frontal 50 dmg -> 5")

local rearRem, rearBlocked = CombatMath.ComputeShieldMitigation(
	50,
	{ X = 0, Y = 0, Z = -1 },
	{ X = 0, Y = 0, Z = -1 },
	true,
	0.90,
	GameConfig.shieldFrontDotThreshold
)
assertEq(rearBlocked, false, "Aegis-Shield does not block flanking rear shot")
assertEq(rearRem, 50, "Flanking shot deals full 50 damage")

local orb = WeaponConfig.Get("pulse_orb")
assert(orb ~= nil, "pulse_orb missing")
assertEq(CombatMath.ComputeAoEDamage(orb, 2), 75, "Pulse-Orb center blast = 75")
assertEq(CombatMath.ComputeAoEDamage(orb, 16), 15, "Pulse-Orb edge blast = 15")
assertEq(CombatMath.ComputeAoEDamage(orb, 20), 0, "Pulse-Orb outside radius = 0")

assertEq(CombatMath.ClampLagRewind(9.0, 10.0, 0.25), 0.25, "Lag rewind clamped <= 250ms")
assertEq(CombatMath.ClampLagRewind(10.5, 10.0, 0.25), 0, "Future client timestamp clamped to 0")
assertEq(CombatMath.ClampLagRewind(0 / 0, 10.0, 0.25), 0, "NaN timestamp clamped to 0")
assertEq(CombatMath.ClampLagRewind(-math.huge, 10.0, 0.25), 0, "-Inf timestamp clamped to 0")
assertEq(CombatMath.ValidateOriginDistance(0 / 0, 14), false, "NaN origin distance rejected")
assertEq(CombatMath.ValidateLookAlignment(0 / 0, 0.65), false, "NaN look alignment rejected")
assertEq(CombatMath.ValidateFireTiming(10.0, 10.02, ak, 0.025), false, "Anti-cheat blocks rapid-fire spoof")
assertEq(CombatMath.ValidateFireTiming(10.0, 10.10, ak, 0.025), true, "Valid AK fire interval accepted")
assertEq(CombatMath.ValidateOriginDistance(5, 14), true, "Origin near head valid")
assertEq(CombatMath.ValidateOriginDistance(30, 14), false, "Teleported shot origin rejected")
assertEq(CombatMath.ValidateLookAlignment(0.95, 0.65), true, "Aligned look valid")
assertEq(CombatMath.ValidateLookAlignment(-0.5, 0.65), false, "Backwards aimbot shot rejected")
assertEq(CombatMath.IsMobileAutoShootAllowed(sniper), false, "CombatMath blocks sniper mobile auto-shoot")

-- 7. Verify 100% VI/EN Localization Parity + Coverage of all content keys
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
for _, m in MapRegistry.Maps do
	assert(vi[m.nameKey] ~= nil and en[m.nameKey] ~= nil, `Missing localization for map {m.id}`)
end
for _, s in SkinsWrapsConfig.Skins do
	assert(vi[s.nameKey] ~= nil and en[s.nameKey] ~= nil, `Missing localization for skin {s.id}`)
end
for _, w in SkinsWrapsConfig.Wraps do
	assert(vi[w.nameKey] ~= nil and en[w.nameKey] ~= nil, `Missing localization for wrap {w.id}`)
end
for _, f in SkinsWrapsConfig.Finishers do
	assert(vi[f.nameKey] ~= nil and en[f.nameKey] ~= nil, `Missing localization for finisher {f.id}`)
end
for _, e in EventsTasksConfig.EventsAndModes do
	assert(vi[e.nameKey] ~= nil and en[e.nameKey] ~= nil, `Missing localization for event {e.id}`)
end
for _, t in EventsTasksConfig.AllTasks do
	assert(vi[t.nameKey] ~= nil and en[t.nameKey] ~= nil, `Missing localization for task {t.id}`)
end

-- 8. Static Code Hygiene Scan across ALL src/**/*.luau files
local luauFiles: { string } = {}
collectLuauFiles("src", luauFiles)
assert(#luauFiles >= 14, `Expected >= 14 Luau source modules, got {#luauFiles}`)

for _, path in luauFiles do
	local src = fs.readFile(path)
	local firstLine = string.match(src, "^([^\r\n]+)") or ""
	assertEq(firstLine, "--!strict", `Missing --!strict header in {path}`)

	-- Check forbidden legacy wait/spawn/delay (ignoring task.wait / task.spawn / task.delay and comments)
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

-- 9. Verify Future Lighting in default.project.json & 3D Asset Manifest
local projText = fs.readFile("default.project.json")
assert(string.find(projText, '"Technology"%s*:%s*"Future"') ~= nil, "default.project.json must set Lighting.Technology = Future")
assert(fs.isFile(".studio/ASSET_MANIFEST.json"), "Missing .studio/ASSET_MANIFEST.json")

print(
	`RISEVALS Lune test suite OK: {#allWeapons} weapons, {#MapRegistry.Maps} maps, {#SkinsWrapsConfig.Skins} skins, {#SkinsWrapsConfig.Wraps} wraps, {#SkinsWrapsConfig.Finishers} finishers, {#EventsTasksConfig.AllTasks} tasks, {#luauFiles} strict modules verified.`
)
process.exit(0)
