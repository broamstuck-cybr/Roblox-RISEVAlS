# RISEVALS — Wave 2 Full Official RIVALS Parity Specification

> **100% Wiki-Verified Expansion Spec** — Upgrading RISEVALS from 16 weapons / 5 maps to **52 Playable Weapons**, **18 Symmetrical Competitive Maps** (+ dedicated **Spleef Grid** LTM arena), **Ranked ELO Ladder & Ban Phase**, **Full Arcade & LTM Suite**, **24 Skins**, **30 Universal Wraps**, **12 3D Charms**, **8 Bloodless Finishers**, **8 Victory Emotes**, and a **30-Tier Deterministic Season Pass**.
> **Compliance Invariants:** `hasPaidRandomItems = false` (100% VNG Vietnam & Global safe), `bloodlessHoloSport = true`, `zeroPayToWinWeapons = true` (all 52 weapons free via Keys), `allowMobileAutoShoot = false` on Snipers, Bows, Crossbows, Glass Cannon, and all Melee & Utility items.

---

## 1. Locked Full 52-Weapon Arsenal (16 Primary · 12 Secondary · 10 Melee · 14 Utility)

All **16 Wave-1 IDs** remain 100% unchanged; **36 new IDs** complete official RIVALS parity.

### Primary (16 Weapons)

| # | ID | Name (EN / VI) | RIVALS Wiki | Keys (Wiki/RS) | FireMode / Ability | Damage / HS | Fire CD | Ammo / Reload | Key Mechanic |
| :-: | :--- | :--- | :--- | :-: | :--- | :--- | :-: | :--- | :--- |
| 1 | `akv_pulse` | **AK-V Pulse** / AK-V Xung | Assault Rifle | 0 / **0** | `Auto` / `None` | 12→6 (1.25x) | 0.10s | 20/100 / 1.56s | Balanced full-auto flagship rifle (600 RPM). Zero ADS spread (`0.0°`), linear falloff 12->6 across 50->150 studs, 15->6 headshot. Starter primary (0 Keys). |
| 2 | `burst_vx` | **Burst-VX** / Liên Thanh VX | Burst Rifle | 25 / **25** | `Burst` / `None` | 20→10 (1.25x) | 0.60s | 12/60 / 1.60s | 3-round precision burst (`0.08s` between shots, `0.60s` cycle cooldown). Up to 60 body / 75 headshot per burst! 4 bursts per 12-round mag. Rewards hit-and-run peek shooting. |
| 3 | `breach_12` | **Breach-12** / Đột Kích 12 | Shotgun | 20 / **20** | `Shotgun` / `None` | 8.0×10 (1.50x) | 0.70s | 7/35 / 1.65s | 10 pellets per blast: 80 body / 120 headshot max within 10 studs, tapering to 45 body at 40+ studs. 7/35 shell pool with segmented shell-by-shell reload feel. Devastating on Neon Blocks & Bridge. |
| 4 | `rail_x50` | **Rail-X50** / Xạ Tiễn X50 | Sniper | 75 / **75** | `Semi` / `Scope` | 50 (3.00x) | 1.50s | 4/12 / 1.80s | High-skill rail sniper: 50 body / 150 headshot (3.0x = instant elimination on 150 HP!), zero damage dropoff, 0.0° scoped accuracy vs 15.0° hip spread, faster tactical reload (1.80s vs 2.13s empty). Mobile Auto-Shoot STRICTLY DISABLED. |
| 5 | `arc_bow` | **Arc-Bow** / Cung Quang Năng | Bow | 15 / **15** | `ChargeBow` / `DoubleJump` | 60→30 (2.00x) | 0.25s | 1/30 / 0.19s | Chargeable photonic arrow bow (30/37.5/45/60 body, 60/75/90/120 HS across 1.80s full charge). Fast 0.19s nock reload, +5% move speed, and passive +1 double jump while held. Mobile auto-shoot disabled. |
| 6 | `bolt_xbow` | **Bolt-XBow** / Nỏ Xung Lực | Crossbow | 35 / **35** | `Projectile` / `SpleefBreak` | 37.5 (2.00x) | 1.00s | 1/20 / 1.15s | Agile instant-release bolt launcher (37.5 body / 75 headshot — 2-tap headshot on 150 HP). +5% move speed, bypasses Katana Deflect, primary Spleef tile-breaker. Mobile auto-shoot disabled. |
| 7 | `hybrid_edge` | **Hybrid-Edge** / Súng Kiếm Hybrid | Gunblade | 45 / **45** | `Gunblade` / `BladeSwitch` | 45 (1.22x) | 0.75s | 12 / — | 12-round hybrid carbine (45 body / 55 HS, 0.75s CD) that shifts into Blade Mode once empty or on RMB/Q (35 slash / 50 crit, 0.50s CD, 8-stud reach, 1.50s lunge dash). Landing a slash restores ammo! |
| 8 | `nova_rpg` | **Nova-RPG** / Pháo Xung Nova | RPG | 25 / **25** | `Rocket` / `RocketJump` | 50→20 (2.00x) | 0.25s | 1/17 / 1.04s | Kinetic plasma launcher: 50 splash / 100 direct hit in 16-stud blast radius, 1/17 ammo, 1.04s reload. Pierces Shield/Deflect and enables full Rocket-Jumping self-impulse. |
| 9 | `lynx_smg` | **Lynx-SMG** / Tiểu Liên Lynx | Wildcat | 35 / **35** | `Auto` / `None` | 9→6 (1.33x) | 0.06s | 30/120 / 0.78s | Hyper-agile 1000-RPM CQB SMG (9->6 body, 12->6 HS, 40->80 dropoff). Ultra-fast 0.45s equip, +5% move speed, 30/120 mag, rapid 0.78s tactical reload (1.56s empty). |
| 10 | `prism_rifle` | **Prism-Rifle** / Súng Trường Lăng Kính | Energy Rifle | 425 / **90** | `Ricochet` / `BeamRicochet` | 20 (3.00x) | 0.30s | ∞ / — | Infinite-ammo photonic rail rifle firing energy beams that ricochet up to 2 times off arena surfaces (20 body / 60 headshot, 0.30s CD). Rewards map angle lineups. |
| 11 | `solar_stream` | **Solar-Stream** / Phun Quang Nhiệt | Flamethrower | 400 / **85** | `Stream` / `Airblast` | 8.5 (1.00x) | 0.10s | 100 / — | Bloodless Holo-Thermal plasma stream (85 DPS + 25 thermal decay within 26 studs, regenerating 100 fuel). Q/RMB Airblast (4.00s CD) reflects incoming projectiles and shoves enemies back; pierces Shield/Deflect. |
| 12 | `arc_launcher` | **Arc-Launcher** / Phóng Lựu Xung | Grenade Launcher | 425 / **95** | `BounceGrenade` / `None` | 45→18 (2.00x) | 0.60s | 6/24 / 2.50s | 6-drum kinetic orb launcher (45 splash / 90 direct crit, 14-stud blast, 0.60s CD, 2.50s reload). Bounces off walls to clear cover & counters Aegis-Shield. |
| 13 | `titan_gatling` | **Titan-Gatling** / Súng Xoay Titan | Minigun | 450 / **100** | `SpinupAuto` / `Spinup` | 8→5 (1.25x) | 0.05s | 300 / — | Rotary suppression cannon (300-round belt, 8->5 body / 10->5 HS, 0.05s fire rate = 160 DPS). Requires 0.80s barrel spin-up (-50% move speed while firing). |
| 14 | `chroma_marker` | **Chroma-Marker** / Súng Sơn Chroma | Paintball Gun | 475 / **105** | `Projectile` / `HoloSplatter` | 22 (1.25x) | 0.15s | 16/48 / 2.40s | Zero-spread rapid chroma-gel carbine (22 flat dmg, 0.15s CD, 16/48 ammo, 2.40s reload). Hits apply brief translucent neon holo-splatter smudges on enemy HUD. |
| 15 | `vortex_pulse` | **Vortex-Pulse** / Xung Hấp Dẫn | Distortion | 700 / **135** | `Shotgun` / `GravityVortex` | 7.0×5 (1.25x) | 0.40s | 45 / — | 5-bolt splash energy scattergun (7×5 per shot, 4-stud splash, 45 battery, 0.40s CD). Q/RMB deploys a 12-stud Gravitational Vortex (4.0s duration, 30s CD) pulling enemies inward; pierces Shield. |
| 16 | `cryo_carbine` | **Cryo-Carbine** / Súng Băng Cryo | Permafrost | 600 / **125** | `Burst` / `CryoSlow` | 14→7 (1.25x) | 0.15s | 24/72 / 1.90s | 2-round cryo burst carbine (14->7 body, 17.5->7 HS, 0.06s burst, 24/72 ammo, 1.90s reload). Each hit stacks -5% slow (up to -50% across 10 stacks), freezing fully chilled targets for 3.0s! |

### Secondary (12 Weapons)

| # | ID | Name (EN / VI) | RIVALS Wiki | Keys (Wiki/RS) | FireMode / Ability | Damage / HS | Fire CD | Ammo / Reload | Key Mechanic |
| :-: | :--- | :--- | :--- | :-: | :--- | :--- | :-: | :--- | :--- |
| 1 | `volt_19` | **Volt-19** / Lục Volt-19 | Handgun | 0 / **0** | `Semi` / `None` | 12→6 (1.25x) | 0.13s | 13/91 / 1.06s | Ultra-fast 0.20s equip draw time! Crisp 0.5° semi-auto sidearm (12->6 body, 15->6 HS), 13/91 ammo, fast 1.06s reload. Starter secondary (0 Keys). |
| 2 | `uzi_flux` | **Uzi-Flux** / Tiểu Liên Flux | Uzi | 20 / **20** | `Auto` / `None` | 8→4 (1.25x) | 0.07s | 27/108 / 1.50s | High-RPM full-auto machine pistol (0.07s = ~857 RPM, 114 DPS close-range!). 27/108 ammo, 1.50s reload. Ideal close-range finisher paired with Rail-X50. |
| 3 | `apex_revolver` | **Apex-6** / Ổ Xoay Apex-6 | Revolver | 25 / **25** | `Semi` / `FanShot` | 30→15 (1.33x) | 0.40s | 6/36 / 1.80s | Heavy precision 6-shooter (30->15 body, 40->15 HS, 75->150 dropoff). RMB/Q triggers Fan-the-Hammer (rapid 0.15s fire interval unloading remaining chamber, cancelable by reload/swap). Empty speedloader reload (1.16s) beats partial reload (1.80s) per Wiki! |
| 4 | `ion_beam` | **Ion-Beam** / Tia Ion | Energy Pistols (+ Exogun plasma shield-pierce) | 400 / **95** | `Beam` / `PlasmaPierce` | 4.2 (1.25x) | 0.06s | ∞ / — | Infinite-ammo continuous laser-plasma sidearm! Exact Energy Pistols DPS (70.0 body DPS / 87.5 headshot DPS; Wiki 2.1/0.03s mapped to clean 4.2/0.06s tick for low-latency networking). Zero reload downtime + pierces Aegis-Shield & Katana Deflect (Exogun plasma counter-play trait). |
| 5 | `twin_darts` | **Twin-Darts** / Phi Tiêu Đôi | Daggers | 30 / **30** | `Burst` / `DoubleJump` | 20 (2.00x) | 0.60s | 2/60 / 0.15s | Paired thrown photonic darts (20 body / 40 HS × 2-dart burst, 0.10s gap, 0.15s reload). +10% move speed + passive +1 double jump while held. |
| 6 | `ember_flare` | **Ember-Flare** / Pháo Sáng Quang | Flare Gun | 10 / **10** | `SolarFlare` / `SolarZone` | 10 (1.50x) | 0.25s | 1/2 / 0.77s | Bloodless Holo-Thermal flare pistol (50 DPS in 8-stud solar beacon + 25 thermal decay, 1/2 ammo, 0.77s reload, +10% speed). Pierces Shield/Deflect; extinguished by Prism-Smoke. |
| 7 | `stub_12` | **Stub-12** / Súng Cụt 12 | Shorty | 20 / **20** | `Shotgun` / `None` | 7.5×10 (1.49x) | 0.12s | 2/18 / 1.70s | Pocket double-barrel scatter pistol (7.5×10 -> 4.5×10 across 10->20 studs; rapid 0.12s 2-shot burst = 150 close-range body dmg!). 2/18 ammo, 1.70s reload. |
| 8 | `vector_spray` | **Vector-5** / Lục Liên Thanh 5 | Spray | 5 / **5** | `Burst` / `ShieldPierce` | 8→4 (1.25x) | 0.50s | 30/90 / 1.30s | Ultra-cheap (5 Keys) 5-round burst sidearm (8->4 body / 10->4 HS, 0.04s burst, 30/90 ammo, 1.30s/1.50s reload). Wiki signature trait: bypasses BOTH Aegis-Shield and Aero-Katana Deflect! |
| 9 | `exo_blaster` | **Exo-Blaster** / Súng Plasma Exo | Exogun | 350 / **85** | `PlasmaSplash` / `PlasmaPierce` | 10→2 (2.00x) | 0.28s | 6/28 / 0.65s | Precision plasma splash pistol (10->2 body / 20->4 crit across 60->280 studs, 6.28-stud AoE blast, ultra-fast 0.65s reload). Bypasses Katana Deflect & Aegis-Shield! |
| 10 | `kinetic_sling` | **Kinetic-Sling** / Ná Xung Lực | Slingshot | 300 / **75** | `Ricochet` / `BounceShot` | 8 (1.50x) | 0.10s | 99 / — | Rapid-fire elastic energy sling (8 body / 12 HS, 0.10s CD, 99-pellet pool, +10% move speed). Projectiles bounce twice off walls to flush tight corners. |
| 11 | `phase_warper` | **Phase-Warper** / Cổng Không Gian | Warper | 650 / **130** | `PortalGun` / `WarpPortals` | 12→8 (1.25x) | 0.25s | 12/48 / 1.40s | Spatial portal sidearm: LMB fires phase pulse (12 dmg, 0.25s CD); Q/RMB anchors Portal A & Portal B (up to 160 studs apart, 18s duration) enabling instant cross-map warps. |
| 12 | `prism_cannon` | **Prism-Cannon** / Pháo Pha Lê | Glass Cannon | 0 / **140** | `Semi` / `OneShotBreak` | 150 (1.00x) | 2.00s | 1 / — | High-risk 1-shot crystal rail pistol (150 instant-KO damage, 1 single round per round/Gun-Game finale; shatters after firing!). Mobile auto-shoot disabled. |

### Melee (10 Weapons)

| # | ID | Name (EN / VI) | RIVALS Wiki | Keys (Wiki/RS) | FireMode / Ability | Damage / HS | Fire CD | Ammo / Reload | Key Mechanic |
| :-: | :--- | :--- | :--- | :-: | :--- | :--- | :-: | :--- | :--- |
| 1 | `aero_katana` | **Aero-Katana** / Kiếm Aero | Katana | 45 / **0** | `Melee` / `Deflect` | 45 (1.00x) | 0.70s | — / — | Starter Holo-Sport katana (0 Keys in RISEVALS; 45 Keys in Wiki). 45 slash damage (`0.70s` CD). Q/RMB activates Deflect (`1.00s` active window, `4.00s` CD) reflecting ballistic bullets back at shooter for full damage! Bypassed by Pulse-Orb AoE, Solar-Pool, Ion-Beam & melee. |
| 2 | `vortex_scythe` | **Vortex-Scythe** / Lưỡi Hái Xoáy | Scythe | 40 / **40** | `Melee` / `Dash` | 35 (1.00x) | 0.70s | — / — | S-Tier mobility melee (40 Keys). 35 slash damage (`0.70s` CD). Q/RMB performs Omni-Directional Dash (`4.00s` CD) along camera look vector—scaling Bridge bus, Docks roofs, and dodging sniper shots! |
| 3 | `shade_dagger` | **Shade-Blade** / Đoản Đao Ảnh | Knife | 20 / **20** | `Melee` / `Backstab` | 40 (1.00x) | 0.60s | — / — | Fastest draw (`0.45s`) & `+10%` sprint speed melee (20 Keys). Standard slash = 40 dmg (`0.60s`). Q/RMB Heavy Backstab (`1.25s` CD, reach `9.5` studs) deals **150 damage** (instant KO on 150 HP!) when striking target's rear arc (dot > 0.35), else 40 dmg. Synergizes with Grapple-Hook 'Fast Kill' tech. |
| 4 | `aegis_shield` | **Aegis-Shield** / Khiên Aegis | Riot Shield | 45 / **45** | `Melee` / `FrontShield` | 25 (1.00x) | 0.70s | — / — | Directional Holo-Barrier (`500` shield HP, `-10%` speed). Blocks standard ballistic shots from the front arc while held (and passively protects rear when stowed!). Bash deals `25` dmg + `64` knockback. Countered by Pulse-Orb, Solar-Pool, Ion-Beam, and flank Backstab. |
| 5 | `pulse_gauntlets` | **Pulse-Fists** / Găng Tay Xung | Fists | 0 / **0** | `Melee` / `DoubleJump` | 30 (1.00x) | 0.35s | — / — | Free starter mobility gauntlets (0 Keys). Fast 0.35s 30-dmg jabs, +5% move speed, and passive +1 mid-air Double Jump — the core of pro RIVALS Sniper/Fist rotations! |
| 6 | `cleave_axe` | **Cleave-Axe** / Rìu Xung Kích | Battle Axe | 50 / **50** | `Melee` / `SpinCleave` | 55 (1.00x) | 0.70s | — / — | Heavy Holo-Cleaver (55 chop damage, 0.70s CD). Q/RMB Spin Cleave sweeps all enemies within 10 studs for 30 AoE damage (4.00s CD). |
| 7 | `rev_saw` | **Rev-Saw** / Cưa Tốc Độ | Chainsaw | 15 / **15** | `Melee` / `RevRush` | 60 (1.00x) | 0.60s | 150 / — | Bloodless laser-edge kinetic saw (60 swing, 0.60s CD, 150 energy). Q/RMB Rev-Rush surges speed by +85% with high-speed contact damage & insane Ramp-Slide launches! |
| 8 | `holo_trowel` | **Holo-Trowel** / Bay Xây Tường | Trowel | 200 / **65** | `Melee` / `BuildWall` | 50 (1.00x) | 0.60s | — / — | Classic builder melee (+10% speed, 50 swing). Q/RMB deploys an instant Holo-Cover Wall (250 HP, up to 50-stud reach, 30s lifetime, 4.00s CD) for cover or stair-climbing. |
| 9 | `lance_spear` | **Lance-Spear** / Thương Xung Kích | Spear | 300 / **75** | `Melee` / `ThrowSpear` | 15 (2.00x) | 0.50s | 3 / — | Long-reach 18-stud photonic polearm performing a 3-thrust poke (15×3 = 45 dmg, 0.50s CD). Q/RMB hurls a javelin (3 ammo, 30 body / 60 HS, 80 knockback, 1.0s CD). |
| 10 | `quake_maul` | **Quake-Maul** / Búa Địa Chấn | Maul | 550 / **110** | `Melee` / `GroundSlam` | 75 (1.00x) | 1.00s | — / — | Massive kinetic warhammer (75 swing, 64 knockback, 1.00s CD, -20% speed). Airborne Q/RMB (>=8 studs high) triggers a 24-stud Ground Slam shockwave (50 AoE dmg, 6.00s CD). |

### Utility (14 Weapons)

| # | ID | Name (EN / VI) | RIVALS Wiki | Keys (Wiki/RS) | FireMode / Ability | Damage / HS | Fire CD | Ammo / Reload | Key Mechanic |
| :-: | :--- | :--- | :--- | :-: | :--- | :--- | :-: | :--- | :--- |
| 1 | `pulse_orb` | **Pulse-Orb** / Cầu Xung Kích | Grenade | 0 / **0** | `Throwable` / `ImpulseFrag` | 75→15 (1.00x) | 0.80s | 2/2 / — | Starter kinetic impulse sphere (0 Keys). 75 max blast damage (`16` stud radius), `2.00s` cookable fuse (Wiki exact!). Enables signature **Grenade Boosting** (high impulse knockback to launch user across Arena/Docks) and counters Aegis-Shield & Katana Deflect! |
| 2 | `prism_smoke` | **Prism-Smoke** / Khói Lăng Kính | Smoke Grenade | 10 / **10** | `Throwable` / `SmokeScreen` | 1→0 (2.00x) | 0.50s | 3/3 / — | Tactical holographic prism fog (`10 Keys`, `3` charges, `24` stud radius, `15.00s` duration). Breaks sniper sightlines, conceals revives/rotations, and **instantly extinguishes active Solar-Pool zones** on contact (Wiki exact counter-play!). |
| 3 | `solar_pool` | **Solar-Pool** / Vùng Quang Nhiệt | Molotov | 25 / **25** | `Throwable` / `SolarZone` | 25→10 (1.00x) | 0.80s | 1/1 / — | Bloodless VNG-safe Holo-Thermal emitter (25 Keys; Wiki Molotov equivalent). Shatters into a `16`-stud solar-amber energy grid lasting `7.00s`: `10` impact splash + `25 DPS` inside zone + `25` afterburn. Pierces Aegis-Shield & Katana Deflect; extinguished by Prism-Smoke! |
| 4 | `grapple_hook` | **Grapple-Hook** / Móc Kéo Xung | Grappler | 575 / **120** | `Throwable` / `GrappleHook` | 0 (1.00x) | 0.50s | — / — | S-Tier kinetic tether launcher (575 Keys in Wiki -> fair 120 Keys in RISEVALS!). `100`-stud range, `128` hook speed, `100` pull speed, `8.00s` CD (`1.00s` miss CD!). Latches walls to zip onto high ground OR hooks enemies toward you with a `0.80s` micro-stun. Grants `+1` passive double jump while held! |
| 5 | `prism_flash` | **Prism-Flash** / Cầu Chói Lăng Kính | Flashbang | 15 / **15** | `Throwable` / `DazzleFlash` | 1→0 (2.00x) | 0.50s | 2/2 / — | Optical stun orb (2 ammo, 1.50s fuse, 3.00s blind for enemies facing detonation). Supports Dark-Flash eye-comfort setting! |
| 6 | `cryo_ray` | **Cryo-Ray** / Tia Đóng Băng | Freeze Ray | 45 / **45** | `Throwable` / `HoloFreeze` | 0 (1.00x) | 1.00s | 1/1 / — | Cryogenic splash projector (1 ammo, 16-stud blast, encases hit targets in translucent Holo-Ice for 3.00s!). Breaks instantly on heavy damage. |
| 7 | `holo_dome` | **Holo-Dome** / Vòm Năng Lượng | Holodome | 40 / **40** | `Throwable` / `DeployDome` | 0 (1.00x) | 0.50s | 1/1 / — | Deployable spherical Holo-Barrier (1 ammo, 18-stud radius, 15.00s lifetime). Blocks gunfire from BOTH outside and inside — creates instant close-range bubble duels. |
| 8 | `bounce_pad` | **Bounce-Pad** / Bệ Nhảy Xung | Jump Pad | 30 / **30** | `Throwable` / `DeployJumpPad` | 0 (1.00x) | 0.50s | 3/3 / — | Portable kinetic launch pad (3 charges, 90s lifetime, 82 studs/s launch velocity). Chain into Arena/Cross Plaza SlideRamps for signature Jump-Pad Super Launches! |
| 9 | `pulse_satchel` | **Pulse-Satchel** / Khối Nổ Từ Xa | Satchel | 35 / **35** | `Throwable` / `RemoteSatchel` | 50→25 (1.00x) | 0.50s | 3/3 / — | Zero-draw-delay (0.00s!) remote kinetic charges (3 ammo, 25 air / 50 attached crit in 12-stud radius). Q/RMB detonates remotely for traps, shield-busting & Triple Satchel Air-Strafing! |
| 10 | `pulse_horn` | **Pulse-Horn** / Tù Và Tăng Tốc | War Horn | 30 / **30** | `Throwable` / `SpeedHorn` | 0 (1.00x) | 0.50s | 1/1 / — | S-Tier team/solo overdrive beacon (0.40s quick blow, 45.0s CD). Grants +25% movement speed to you and all teammates for 6.00s — supercharges slide-jumping & flanks! |
| 11 | `nano_medkit` | **Nano-Kit** / Hộp Hồi Phục Nano | Medkit | 300 / **75** | `Throwable` / `NanoHeal` | 0 (1.00x) | 1.00s | 1/1 / — | Nano-repair module (90.0s CD): LMB full channel restores +70 HP over 6.00s; Q/RMB Quick-Heal instantly bursts +25 HP in 0.45s mid-duel! |
| 12 | `phase_mine` | **Phase-Mine** / Mìn Hư Không | Subspace Tripmine | 250 / **70** | `Throwable` / `SubspaceMine` | 150→75 (1.00x) | 0.50s | 2/2 / — | Cloaked proximity holo-mine (2 ammo, 60s lifetime, 150 trigger blast in 12-stud radius). Stepping on your OWN mine deals 0 self-damage and launches you skyward (Subspace Jump)! |
| 13 | `recall_stone` | **Recall-Orb** / Ngọc Dịch Chuyển | Warpstone | 400 / **90** | `Throwable` / `WarpRecall` | 1→0 (2.00x) | 0.50s | 1/1 / — | Spatial blink orb (30.0s CD): throw up to 160 studs to instantaneously teleport to its landing point or trigger mid-air recall to dodge lethal pushes! |
| 14 | `chaos_dice` | **Chaos-Dice** / Xúc Xắc Biến Ảo | RNG Dice | 0 / **115** | `Throwable` / `ChaosBuff` | 0 (1.00x) | 4.00s | 1/1 / — | 100% Free in-match Holo-Dice (4s roll / 12s CD; zero paid monetization!). Rolls 1 of 4 temporary 8s tactical combat surges: +20% Speed, +25 Over-Shield, +15% Fire Rate, or Low-Gravity Jump. |

---

## 2. Locked 18 Symmetrical Competitive Maps + Dedicated Spleef LTM Arena

All **5 Core Map IDs & Offsets** remain unchanged. Every map sits on a clean non-overlapping coordinate grid (minimum center-to-center spacing `>= 340` studs, verified zero AABB collisions including the Central Lobby at `{0, 0, 0}`).

| # | Builder Module | Locked ID | Name (EN / VI) | RIVALS Wiki | Style | Diff | World Offset `(X, Y, Z)` | Size `(X×Z)` | Signature Tags & Features |
| :-: | :--- | :--- | :--- | :--- | :--- | :-: | :--- | :-: | :--- |
| 1 | `MapsCore5` | `sky_court` | **Sky Court** / Đấu Trường Mây | Arena | Balanced | Easy | `{0, 120, 420}` | `140×180` | mirrored_grid, twin_slide_ramps, mid_cover_monoliths — mirrored_grid, twin_slide_ramps, mid_cover_monoliths, spectator_glass_perimeter |
| 2 | `MapsCore5` | `neon_blocks` | **Neon Blocks** / Mê Cung Neon | Playground + Backrooms | CQB | Medium | `{340, 120, 420}` | `120×136` | mirrored_cqb_maze, corner_box_rooms, 4_jump_pads — mirrored_cqb_maze, corner_box_rooms, 4_jump_pads, modular_crate_clusters |
| 3 | `MapsCore5` | `vista_bridge` | **Vista Bridge** / Cầu Tầm Nhìn | Bridge (Seoul) | LongRange | Easy | `{-340, 120, 420}` | `110×240` | central_climbable_bus, roadside_barriers, suspension_pylons — central_climbable_bus, roadside_barriers, suspension_pylons, team_gantries |
| 4 | `MapsCore5` | `harbor_docks` | **Harbor Docks** / Bến Cảng Đêm | Docks | Vertical | Medium | `{0, 120, 760}` | `180×220` | 4_two_story_warehouses, sniper_windows, center_shipping_containers — 4_two_story_warehouses, sniper_windows, center_shipping_containers, 4_explosive_canisters, hazard_water_border |
| 5 | `MapsCore5` | `cross_plaza` | **Cross Plaza** / Giao Lộ Cổ Điển | Crossroads | Mobility | Medium | `{340, 120, 760}` | `200×200` | 4_elevated_quadrants, central_sky_bridges, overlook_tower — 4_elevated_quadrants, central_sky_bridges, overlook_tower, 4_corner_jump_pads, 4_diagonal_slide_ramps |
| 6 | `MapsEasy` | `grand_chess` | **Grand Chess** / Bàn Cờ Khổng Lồ | Chess | Balanced | Easy | `{720, 120, 420}` | `180×180` | ArenaBarrier, ArenaLight — checkerboard_grid, giant_holo_chess_pieces, open_sniper_diagonals, piece_cover_pockets |
| 7 | `MapsEasy` | `clash_ground` | **Clash Ground** / Chiến Địa Cầu Đôi | Battleground | Balanced | Easy | `{-720, 120, 420}` | `160×200` | SlideRamp, ArenaBarrier, ArenaLight — central_bridge_span, twin_rectangular_spawn_shields, side_slide_ramps, flank_underpass |
| 8 | `MapsEasy` | `dune_box` | **Dune Box** / Đấu Trường Cát | Sandbox | CQB | Easy | `{-340, 120, 760}` | `150×160` | SlideRamp, ArenaBarrier, ArenaLight — central_holo_sandcastle, bucket_cylinders, angled_dune_ramps, high_visibility_rim |
| 9 | `MapsEasy` | `holo_studio` | **Holo Studio** / Phim Trường Holo | Studio | Balanced | Easy | `{720, 120, 760}` | `150×180` | SlideRamp, ArenaBarrier, ArenaLight — emerald_chroma_wall, symmetrical_set_balconies, stair_flanks, studio_prop_cover |
| 10 | `MapsEasy` | `frost_village` | **Frost Village** / Làng Băng Giá | Village | Balanced | Easy | `{-720, 120, 760}` | `160×180` | IceSurface, ArenaBarrier, ArenaLight — twin_mirrored_cabins, glacier_ice_patches, central_hearth_ring, pine_cover_clusters |
| 11 | `MapsMedium` | `mono_spire` | **Mono Spire** / Tháp Đá Đơn Sắc | Graveyard (VNG-Safe Holo Monolith) | Vertical | Medium | `{-720, 120, 1140}` | `180×200` | SlideRamp, ArenaBarrier, ArenaLight — two_story_holo_pavilion, central_beacon_spire, obelisk_parkour_lanes, clean_monolith_cover |
| 12 | `MapsMedium` | `glacier_berg` | **Glacier Berg** / Tảng Băng Trôi | Iceberg | LongRange | Medium | `{-340, 120, 1140}` | `180×200` | IceSurface, HazardWater, ExplosiveCanister, ArenaBarrier, ArenaLight — low_friction_ice_deck, twin_metal_comms_towers, 2_explosive_canisters, hazard_arctic_water |
| 13 | `MapsMedium` | `apex_museum` | **Apex Museum** / Bảo Tàng Tinh Anh | Museum | CQB | Medium | `{0, 120, 1140}` | `170×190` | SlideRamp, ArenaBarrier, ArenaLight — two_floor_marble_galleries, central_atrium_stairwells, display_plinth_cover, upper_mezzanine_balconies |
| 14 | `MapsMedium` | `aqua_splash` | **Aqua Splash** / Công Viên Nước | Splash | Mobility | Medium | `{340, 120, 1140}` | `160×180` | JumpPad, SlideRamp, ArenaBarrier, ArenaLight — floating_inflatable_deck, central_trampoline_jumppad, 4_flank_slide_ramps, bouncy_water_ring |
| 15 | `MapsMedium` | `rail_station` | **Rail Station** / Nhà Ga Biên Giới | Station + Westown | Vertical | Medium | `{720, 120, 1140}` | `180×210` | SlideRamp, ArenaBarrier, ArenaLight — twin_maglev_trains, two_story_frontier_depot_buildings, sniper_windows, climbable_train_roofs |
| 16 | `MapsHard` | `sky_crane` | **Sky Crane** / Công Trường Trên Mây | Construction | Vertical | Hard | `{-340, 120, 1520}` | `160×190` | HazardWater, SlideRamp, JumpPad, ArenaBarrier, ArenaLight — central_tower_crane, suspended_cargo_crate, mirrored_L_scaffolding, open_fall_gaps |
| 17 | `MapsHard` | `rift_prism` | **Rift Prism** / Không Gian Lăng Kính | Dimension | Mobility | Hard | `{0, 120, 1520}` | `160×180` | UpPortal, HazardWater, ArenaBarrier, ArenaLight — central_up_portal, floating_smoked_glass_platforms, multi_tier_stairways, void_drop_hazard |
| 18 | `MapsHard` | `magma_onyx` | **Magma Onyx** / Đấu Trường Hắc Diện | Onyx | Hardcore | Hard | `{340, 120, 1520}` | `170×190` | BounceLava, JumpPad, ArenaBarrier, ArenaLight — twin_spawn_obsidian_pillars, narrow_steel_catwalks, bouncing_holo_magma_floor_10_70_dmg |
| LTM | `MapsHard` | `spleef_grid` | **Spleef Grid** / Sàn Gạch Spleef | Spleef (Special LTM) | LTM | Special | `{720, 120, 1520}` | `130×130` | `BreakableTile`, `HazardWater` — 3-story breakable holo-tiles over water |

### Lobby Upgrade Spec (9 Physical Duel Pads + 3 Leaderboard Monoliths)
- **Physical `DuelPad` Nodes:** `1v1_bot`, `1v1`, `2v2`, `3v3`, `4v4`, `5v5`, `ranked_1v1`, `arcade_tdm` (TDM/FFA), `ltm_event` (rotates Gun Game / Mirror Matchup / Spleef / Shield Surge).
- **3 Leaderboard Monoliths:** Top Career Wins, Top Best Win Streak, Top Ranked ELO.
- **Required `CollectionService` Environmental Tags:** `DuelPad`, `JumpPad`, `SlideRamp`, `IceSurface` (low friction 0.08), `UpPortal` (vertical teleport/launch to upper deck), `BounceLava` (bouncing 10–70 holo-magma damage), `BreakableTile` (destroys on Crossbow/Pulse-Orb hit in Spleef), `ExplosiveCanister` (`MaxHealth=50`, `ExplosionDamage=75`, `ExplosionRadius=16`), `HazardWater` (instant elimination), `PracticeBot`, `ArenaBarrier`, `ArenaLight`.

---

## 3. Official Ranked Competitive System (`RankedService.luau`)

Extracted directly from `https://robloxrivals.fandom.com/wiki/Ranked`:

- **Rank Ladder (20 Tiers):** Unranked (10 Placements, capped at Diamond I `2,500 ELO`) -> **Bronze I/II/III** (`0 / 200 / 400`) -> **Silver I/II/III** (`600 / 800 / 1000`) -> **Gold I/II/III** (`1200 / 1400 / 1600`) -> **Platinum I/II/III** (`1800 / 2000 / 2200`) -> **Diamond I/II/III** (`2400 / 2600 / 2800`) -> **Onyx I/II/III** (`3000 / 3200 / 3400`) -> **Nemesis** (`3600+`) -> **Archnemesis** (`4000+` / Top 200).
- **Pre-Match Ban Phase:** 3 maps proposed; each team bans **1 Map** (remaining map plays) and **2 Weapons** (4 weapons banned total; default starter loadout protected if player owns <=4 items in slot).
- **Strict Competitive Ruleset:** First-person only, Aim Assist reduced by **50%**, Mobile Auto-Shoot locked to slow dynamic timing (still disabled on Sniper/Bow/Crossbow/Glass Cannon/Melee/Utility), max **2 loadout swaps per duel**, Daily ELO Shield below Platinum I (`1,800 ELO`), Win Streaks protected during Ranked matches.

---

## 4. Full Arcade & Limited-Time Modes (`ArcadeService.luau` + `MatchService.luau`)

| Mode ID | Name (EN / VI) | Category | Win Condition | Max HP | Special Rules |
| :--- | :--- | :--- | :--- | :-: | :--- |
| `standard_duel` | **Standard Duel** / Đấu Tay Đôi | Duel | First to 5 rounds | 150 | queues=['1v1_bot', '1v1', '2v2', '3v3', '4v4', '5v5'] |
| `ranked_duel` | **Ranked Competitive** / Đấu Xếp Hạng | Ranked | First to 5 rounds | 150 | queues=['ranked_1v1', 'ranked_2v2', 'ranked_3v3'], hasBanPhase=True |
| `arcade_tdm` | **Team Deathmatch** / Đấu Đội TDM | Arcade | First to 25 pts / 8m | 100 | bannedWeapons=['pulse_horn', 'aegis_shield', 'prism_smoke', 'prism_flash'] |
| `arcade_ffa` | **Free For All** / Hỗn Chiến FFA | Arcade | First to 20 pts / 8m | 100 | bannedWeapons=['pulse_horn', 'aegis_shield', 'prism_smoke', 'prism_flash'] |
| `gun_game` | **Gun Game** / Đua Vũ Khí | LTM | 20-weapon ladder | 150 | rewardEventTokens=35, finaleWeapon=prism_cannon |
| `mirror_matchup` | **Mirror Matchup** / Đấu Gương Vũ Khí | LTM | First to 5 rounds | 150 | allowsLockedWeapons=True, rewardEventTokens=35 |
| `spleef` | **Spleef** / Sàn Rơi Spleef | LTM | First to 3 rounds | 150 | forcedMap=spleef_grid, forcedLoadout=['bolt_xbow', 'pulse_orb'], rewardEventTokens=40 |
| `shield_surge` | **Shield Surge** / Xung Nhịp Khiên | LTM | First to 5 rounds | 150 | abilityCooldownMult=0.5, rewardEventTokens=35 |
| `double_keys` | **Double Keys Weekend** / Cuối Tuần X2 Chìa Khóa | EventModifier | Live 2x Modifier | — | keysMultiplier=2.0, eventTokensMultiplier=2.0 |

---

## 5. Full Cosmetics, 3D Charms, Emotes & 30-Tier Season Pass (`schemaVersion = 3`)

- **24 Skins** (8 Wave-1 + 16 new across Common / Rare / Legendary / Mythical — 100% direct Coins or Season Pass unlock).
- **30 Universal Wraps** (12 Wave-1 + 18 new including `gold_mastery`, `diamond_facet`, `void_matter`, `solar_flare` streak wrap, and `glorious_ranked` Gold I+ wrap).
- **12 3D Weapon Charms** (`none`, `holo_key`, `star_badge`, `energy_cell`, `cog_wheel`, `arena_diorama`, `pixel_coin`, `glory_medallion`, `prism_crystal`, `chibi_pulse`, `crown_streak`, `arch_emblem` — mounted physically onto `CharmAnchor` on weapon models!).
- **8 Bloodless Holo-Sport Finishers:** `holo_shatter`, `pixel_burst`, `solar_nova`, `prism_ring`, `cryo_freeze`, `neon_beacon`, `midas_gold`, `void_warp`.
- **8 Victory Emotes:** `shoulder_brush` (free starter!), `holo_salute`, `pulse_wave`, `victory_spin`, `coin_flip`, `blade_flourish`, `levitate_zen`, `champion_throne`.
- **30-Tier Deterministic Season Pass:** `tier * 250 XP` per tier (earned via matches, rounds won & tasks), alternating exact deterministic Keys, Coins, Wraps, Charms, Emotes, Finishers & Skins up to Tier 30 **Celestial Aether** Mythical Skin (`hasPaidRandomItems = false`!).
- **7-Day Daily Login Bonus:** Day 1 (`2K + 100C`) -> Day 7 Grand Bonus (`15K + 600C`).
- **Map Contracts:** `10 / 40 / 100 / 300 / 600 / 1,000` rounds won per map awarding Keys, Coins & `arena_diorama` Charm.

*Complete machine-readable tables for all 52 weapons, 18 maps + Spleef, Ranked tiers, 24 skins, 30 wraps, 12 charms, 8 finishers, 8 emotes, and 30 Season Pass tiers live in [`wiki_data_full.json`](./wiki_data_full.json).*