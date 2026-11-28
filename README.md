# RISEVALS

Competitive first-person Holo-Sport arena duel and co-op PvE game built for Roblox in pure `--!strict` Luau with Rojo, Lune headless tests, 55 beveled/WeightedNormal `.glb` weapon models plus 12 Roblox Studio-ready hierarchical `.fbx` flagship bundles, 29 playable arenas (18 competitive + 7 Big Maps + 2 Experimental + Spleef + 10-Wave Co-Op PvE Holo-Tower), 4-tier Smart Bot AI, 8-Player Knockout Tournaments, Clans with `[TAG]` leaderboards, post-round Killcam replays, dynamic 3D Seasonal Lobby Props, `BindToRenderStep` (`Camera+1`/`Camera+2`) damped `Spring` recoil and sway, `ParabolaMath` stepped ballistics with live Cubic-Bézier Throw-Arc preview and mid-flight Katana Deflect / Flamethrower Airblast reflection, Crosshair-Zoom ADS, dead-center Blackout Circular Sniper Scope with 0-Frame Quickscope, Hold Crouch (`HipHeight`) / Fast-Fall-to-Slide / Wall Skid movement, Dark Flashbang toggle and 4-edge Damage Vignette, 4-Prong X-Hitmarker, colorblind-aware 3D Enemy Combat Highlights (Players + Bots), hardened 2-bone first-person arm IK and 12-state procedural animation, full online 3rd-person replication, 16 custom keybinds (including Quick Utility `E` and Mouse Wheel switching) and pro settings, Party/Rematch/Spectate social systems, cross-server Global Leaderboards, 11 Seasonal Event themes, 10 Arcade/LTM modes, Robux monetization, Private Server Pro controls, and an interactive Lobby Aim-Trainer.

![RISEVALS Crosshair-Zoom ADS, X-Hitmarker, Red Enemy Highlight & Blackout Sniper Scope](assets/previews/showcase_aim_fpv.png)

![RISEVALS Competitive Arenas & PvE Holo-Tower Showcase](assets/previews/showcase_maps.png)

![RISEVALS Skins & Universal Wraps Showcase](assets/previews/showcase_skins_wraps.png)

![RISEVALS Characters & PvE Holo-Tower Bots Lineup](assets/previews/showcase_characters.png)

![RISEVALS Arsenal Part 1 — 29 Primaries & Secondaries](assets/previews/weapons_lineup_part1.png)

![RISEVALS Arsenal Part 2 — 26 Melees & Utilities](assets/previews/weapons_lineup_part2.png)

![RISEVALS Flagship Hero Sheet — Titan-Gatling, Hybrid-Edge, Cryo-Carbine & Quake-Maul](assets/previews/weapons_flagship_sheet.png)

## Table of Contents

- [Overview](#overview)
- [55-Weapon Arsenal](#55-weapon-arsenal)
- [29 Playable Arenas & Co-Op PvE Holo-Tower](#29-playable-arenas--co-op-pve-holo-tower)
- [Shooting Ballistics, ADS, Keybinds & Pro Settings](#shooting-ballistics-ads-keybinds--pro-settings)
- [First-Person Animation, 3rd-Person Replication & Physics](#first-person-animation-3rd-person-replication--physics)
- [Ranked, Party, Global Leaderboards, 11 Event Themes & 10 Arcade Modes](#ranked-party-global-leaderboards-11-event-themes--10-arcade-modes)
- [Aim-Trainer, Private Server Pro & Gunfeel](#aim-trainer-private-server-pro--gunfeel)
- [Cosmetics, Season Pass & Robux Monetization](#cosmetics-season-pass--robux-monetization)
- [Compliance & Fair Play](#compliance--fair-play)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Usage](#usage)
- [Publishing to Roblox](#publishing-to-roblox)
- [Configuration](#configuration)
- [Documentation](#documentation)
- [Project Structure](#project-structure)
- [Contributing](#contributing)
- [License](#license)

## Overview

RISEVALS implements a complete competitive arena FPS and co-op PvE experience across Standard Duels (1v1 Bot with 4-tier Smart Bot AI, 1v1 through 5v5, First-to-5 rounds, 150 HP), a 20-tier Ranked Competitive ladder with Map and Weapon Bans, 8-Player Knockout Tournaments with a Lobby Esports Broadcast Stage, Clans/Crews (`[TAG]`) with Weekly Clan Leaderboards, Post-Round Killcam Replays, 10 Arcade & Limited-Time Modes (TDM, FFA, Gun Game, Mirror Matchup, Spleef, Shield Surge, Double Trouble, Big Head Arena, Budget Duels, RNG Chaos), a 10-Wave Co-Op PvE Holo-Tower boss mode (1-4 players), 11 dynamic Seasonal Event lighting themes with 3D Lobby Seasonal Props, 5-player Online Parties with Instant Rematch and anti-ghosting Spectate, cross-server Top 50 Global Leaderboards, a Lobby Aim-Trainer with free 55-weapon trial, Private Server Pro host controls, and transparent Robux monetization.

The codebase spans 63 `--!strict` Luau modules (`41,306` total lines including tests and Blender/publish scripts) with zero `luau-lsp` errors, zero `selene` warnings, zero legacy `wait()`/`spawn()`/`delay()` calls, 55 beveled and `WeightedNormal`-shaded Blender `.glb` weapons (`1,008-3,804` triangles each, all `<= 3,950` tris, `6.9 MB`) plus 12 Studio-ready hierarchical `.fbx` flagship bundles (`assets/weapons_fbx/`, `4.3 MB`), 29 non-overlapping symmetrical 4-layer arenas, `508/508` VI/EN localization parity, and a server-authoritative combat model with `Spring` + `ParabolaMath` ballistics, live projectile deflection, and 250 ms clamped lag rewind.

## 55-Weapon Arsenal

All 55 playable weapons unlock exclusively with free Keys earned through gameplay, tasks, PvE Tower clears, and contracts (4-slot loadout: 17 Primary, 12 Secondary, 11 Melee, 15 Utility), and every weapon can be tested for free inside the Lobby Shooting Range `TrainingZone`. All 55 Blender `.glb` assets (`assets/weapons/`) share uniform 4-layer hero-detail hard-surface construction with angle-based `Bevel`, `WeightedNormal (keep_sharp=True)`, and unwrapped UVs (`-Z` forward, `+Y` up). Twelve flagship weapons (`akv_pulse`, `rail_x50`, `breach_12`, `volt_19`, `aero_katana`, `vortex_scythe`, `nova_rpg`, `titan_gatling`, `hybrid_edge`, `cryo_carbine`, `quake_maul`, `arc_bow`) are also exported as non-joined hierarchical `.fbx` bundles in `assets/weapons_fbx/` with `<wid>_Root`, 5 semantic sub-Empties (`Chassis`, `MovingParts`, `Joinery_Bolts_Rivets`, `SurfaceGreebles`, `EmissionAccents`), and 4 Roblox rig attachments (`MuzzlePoint`, `GripAttachment`, `VFX_Emitter`, `HitboxBounds`).

### Primary (17)

| ID | Name (EN / VI) | Mode / Ability | Keys |
| :--- | :--- | :--- | :---: |
| `akv_pulse` | AK-V Pulse / AK-V Xung | Auto Rifle (600 RPM, zero ADS spread) | 0 |
| `burst_vx` | Burst-VX / Liên Thanh VX | 3-Round Precision Burst | 25 |
| `breach_12` | Breach-12 / Đột Kích 12 | 10-Pellet Shotgun | 20 |
| `rail_x50` | Rail-X50 / Xạ Tiễn X50 | Scoped Sniper (3.0x HS, no Mobile Auto-Shoot) | 75 |
| `arc_bow` | Arc-Bow / Cung Quang Năng | Chargeable Photonic Bow (+1 Double Jump, no Auto-Shoot) | 15 |
| `bolt_xbow` | Bolt-XBow / Nỏ Xung Lực | Projectile Crossbow (Spleef tile breaker, no Auto-Shoot) | 35 |
| `hybrid_edge` | Hybrid-Edge / Súng Kiếm Hybrid | Gunblade (ranged + blade lunge that restores ammo) | 45 |
| `nova_rpg` | Nova-RPG / Pháo Xung Nova | Kinetic Rocket Launcher + Rocket-Jump | 25 |
| `lynx_smg` | Lynx-SMG / Tiểu Liên Lynx | 1000-RPM CQB SMG (+5% move speed, rapid reload) | 35 |
| `prism_rifle` | Prism-Rifle / Súng Trường Lăng Kính | Infinite-Ammo Ricochet Beam Rifle (2 bounces) | 90 |
| `solar_stream` | Solar-Stream / Phun Quang Nhiệt | Holo-Thermal Stream + Airblast projectile reflect | 85 |
| `arc_launcher` | Arc-Launcher / Phóng Lựu Xung | 6-Drum Bouncing Kinetic Orb Launcher | 95 |
| `titan_gatling` | Titan-Gatling / Súng Xoay Titan | 300-Round Spin-Up Rotary Suppression Cannon | 100 |
| `chroma_marker` | Chroma-Marker / Súng Sơn Chroma | Zero-Spread Chroma-Gel Carbine (HUD splatter) | 105 |
| `vortex_pulse` | Vortex-Pulse / Xung Hấp Dẫn | 5-Bolt Scattergun + Deployable Gravity Vortex | 135 |
| `cryo_carbine` | Cryo-Carbine / Súng Băng Cryo | 2-Round Cryo Burst (stacking slow -> 3.0s Holo-Freeze) | 125 |
| `scepter_nova` | Nova-Scepter / Trượng Nova | Accelerating Energy Bolts (25 dmg, 30 mag, pierces Shield/Deflect) | 145 |

### Secondary (12)

| ID | Name (EN / VI) | Mode / Ability | Keys |
| :--- | :--- | :--- | :---: |
| `volt_19` | Volt-19 / Lục Volt-19 | Semi Sidearm (0.20s fast draw) | 0 |
| `uzi_flux` | Uzi-Flux / Tiểu Liên Flux | High-RPM Full-Auto Machine Pistol | 20 |
| `apex_revolver` | Apex-6 / Ổ Xoay Apex-6 | Heavy 6-Shooter + Fan-the-Hammer | 25 |
| `ion_beam` | Ion-Beam / Tia Ion | Infinite-Ammo Beam (pierces Shield/Deflect) | 95 |
| `twin_darts` | Twin-Darts / Phi Tiêu Đôi | 2-Dart Thrown Burst (+10% speed, +1 Double Jump) | 30 |
| `ember_flare` | Ember-Flare / Pháo Sáng Quang | Holo-Thermal Flare Zone (pierces Shield) | 10 |
| `stub_12` | Stub-12 / Súng Cụt 12 | Double-Barrel Pocket Scattergun | 20 |
| `vector_spray` | Vector-5 / Lục Liên Thanh 5 | 5-Round Burst Sidearm (bypasses Shield & Deflect) | 5 |
| `exo_blaster` | Exo-Blaster / Súng Plasma Exo | Plasma Splash Pistol (pierces Shield/Deflect) | 85 |
| `kinetic_sling` | Kinetic-Sling / Ná Xung Lực | Rapid Elastic Ricochet Sling (+10% speed) | 75 |
| `phase_warper` | Phase-Warper / Cổng Không Gian | Pulse Sidearm + Linked Portal A/B Teleport | 130 |
| `prism_cannon` | Prism-Cannon / Pháo Pha Lê | 150-Dmg One-Shot Crystal Pistol (no Auto-Shoot) | 140 |

### Melee (11 — Mobile Auto-Shoot Disabled)

| ID | Name (EN / VI) | Mode / Ability | Keys |
| :--- | :--- | :--- | :---: |
| `aero_katana` | Aero-Katana / Kiếm Aero | Slash + 1.0s Ballistic Deflect | 0 |
| `vortex_scythe` | Vortex-Scythe / Lưỡi Hái Xoáy | Slash + Omni-Directional Dash | 40 |
| `shade_dagger` | Shade-Blade / Đoản Đao Ảnh | Fast Slash + 150 Rear Backstab (+10% speed) | 20 |
| `aegis_shield` | Aegis-Shield / Khiên Aegis | Bash + 500 HP Front Shield (passive rear when stowed) | 45 |
| `pulse_gauntlets` | Pulse-Fists / Găng Tay Xung | Rapid Jabs + Passive +1 Mid-Air Double Jump | 0 |
| `cleave_axe` | Cleave-Axe / Rìu Xung Kích | Heavy Chop + 360-Degree Spin Cleave AoE | 50 |
| `rev_saw` | Rev-Saw / Cưa Tốc Độ | Laser-Edge Saw + Rev-Rush (+85% speed surge) | 15 |
| `holo_trowel` | Holo-Trowel / Bay Xây Tường | Melee + Deployable 250 HP Holo-Cover Wall | 65 |
| `lance_spear` | Lance-Spear / Thương Xung Kích | 18-Stud 3-Thrust Poke + Throwable Javelin | 75 |
| `quake_maul` | Quake-Maul / Búa Địa Chấn | Heavy Hammer + Airborne 24-Stud Ground Slam | 110 |
| `shard_edge` | Shard-Edge / Mảnh Pha Lê | 1 Front / 150 Rear Backstab KO (+10% speed, +1 Double Jump, Gun Game finale) | 145 |

### Utility (15 — Mobile Auto-Shoot Disabled)

| ID | Name (EN / VI) | Mode / Ability | Keys |
| :--- | :--- | :--- | :---: |
| `pulse_orb` | Pulse-Orb / Cầu Xung Kích | Cookable Impulse Frag + Grenade Boost | 0 |
| `prism_smoke` | Prism-Smoke / Khói Lăng Kính | 3x Smoke Screen (extinguishes Solar-Pool & Flare) | 10 |
| `solar_pool` | Solar-Pool / Vùng Quang Nhiệt | Area-Denial Thermal Grid (pierces Shield/Deflect) | 25 |
| `grapple_hook` | Grapple-Hook / Móc Kéo Xung | Wall Zip / Enemy Pull + 0.8s Stun + Double Jump | 120 |
| `prism_flash` | Prism-Flash / Cầu Chói Lăng Kính | 2x Optical Dazzle Orb (supports Dark-Flash setting) | 15 |
| `cryo_ray` | Cryo-Ray / Tia Đóng Băng | Splash Holo-Ice Projector (3.0s freeze) | 45 |
| `holo_dome` | Holo-Dome / Vòm Năng Lượng | Deployable 18-Stud Spherical Holo-Barrier (15s) | 40 |
| `bounce_pad` | Bounce-Pad / Bệ Nhảy Xung | 3x Portable Kinetic Jump Pads (82 studs/s launch) | 30 |
| `pulse_satchel` | Pulse-Satchel / Khối Nổ Từ Xa | 3x Remote-Detonated Charges (traps & air-strafing) | 35 |
| `pulse_horn` | Pulse-Horn / Tù Và Tăng Tốc | Team/Solo Overdrive (+25% move speed for 6.0s) | 30 |
| `nano_medkit` | Nano-Kit / Hộp Hồi Phục Nano | Full Channel (+70 HP) or Quick-Heal (+25 HP burst) | 75 |
| `phase_mine` | Phase-Mine / Mìn Hư Không | 2x Cloaked Proximity Mines (150 dmg / self-jump) | 70 |
| `recall_stone` | Recall-Orb / Ngọc Dịch Chuyển | Spatial Blink & Mid-Air Recall Teleport | 90 |
| `chaos_dice` | Chaos-Dice / Xúc Xắc Biến Ảo | Free In-Match Roll for 1 of 4 Temporary 8s Buffs | 115 |
| `vital_elixir` | Vital-Elixir / Tinh Chất Sinh Lực | Instant +50 HP + 3.5s Speed Surge (or 50 AoE photonic throw, 30s CD) | 145 |

## 29 Playable Arenas & Co-Op PvE Holo-Tower

All **29 arenas** (18 Regular + 7 Big Maps + 2 Experimental + Spleef LTM + PvE Holo-Tower) sit on a verified non-overlapping workspace grid (`0` AABB collisions, minimum edge clearance `140.0` studs) alongside the Central Lobby (10 physical Duel/Mode Pads including `pve_tower`, Interactive Aim-Trainer Gallery, Private Server Pro Console, VIP Holo Archway, and 3 live cross-server Leaderboard Monoliths). Smart map voting (`MapRegistry.GetVotePool`) routes 1v1-2v2 and Ranked matches to the 18 Regular Maps while routing 3v3-5v5 Duels, TDM, FFA, and Gun Game to the 7 Big Maps and 2 Experimental Maps.

### 18 Regular Competitive Maps + Spleef LTM

| Pool | ID | Name (EN / VI) | Style | Size (X x Z) | Interactive Features |
| :--- | :--- | :--- | :--- | :---: | :--- |
| Core | `sky_court` | Sky Court / Đấu Trường Mây | Balanced | 140 x 180 | Twin Slide Ramps, mirrored mid monoliths |
| Core | `neon_blocks` | Neon Blocks / Mê Cung Neon | CQB | 120 x 136 | Partition maze, corner boxes, 4 Jump Pads |
| Core | `vista_bridge` | Vista Bridge / Cầu Tầm Nhìn | LongRange | 110 x 240 | Climbable central transit shuttle, bridge barriers |
| Core | `harbor_docks` | Harbor Docks / Bến Cảng Đêm | Vertical | 180 x 220 | 4 warehouses, 4 Explosive Canisters, Hazard Water |
| Core | `cross_plaza` | Cross Plaza / Giao Lộ Cổ Điển | Mobility | 200 x 200 | 4 elevated quadrants, central tower, Jump Pads & Slide Ramps |
| Easy | `grand_chess` | Grand Chess / Bàn Cờ Khổng Lồ | Balanced | 180 x 180 | Giant holo chess cover pieces, open diagonals |
| Easy | `clash_ground` | Clash Ground / Chiến Địa Cầu Đôi | Balanced | 160 x 200 | Central bridge span, spawn shields, side Slide Ramps |
| Easy | `dune_box` | Dune Box / Đấu Trường Cát | CQB | 150 x 160 | Central holo sandcastle, angled dune Slide Ramps |
| Easy | `holo_studio` | Holo Studio / Phim Trường Holo | Balanced | 150 x 180 | Chroma studio wall, symmetrical balconies & props |
| Easy | `frost_village` | Frost Village / Làng Băng Giá | Balanced | 160 x 180 | Mirrored cabins, low-friction `IceSurface` patches |
| Medium | `mono_spire` | Mono Spire / Tháp Đá Đơn Sắc | Vertical | 180 x 200 | VNG-safe holo monolith pavilions & obelisk lanes |
| Medium | `glacier_berg` | Glacier Berg / Tảng Băng Trôi | LongRange | 180 x 200 | `IceSurface`, comms towers, 2 Canisters, Hazard Water |
| Medium | `apex_museum` | Apex Museum / Bảo Tàng Tinh Anh | CQB | 170 x 190 | Two-floor marble galleries, central atrium stairs |
| Medium | `aqua_splash` | Aqua Splash / Công Viên Nước | Mobility | 160 x 180 | Central trampoline `JumpPad`, 4 flank Slide Ramps |
| Medium | `rail_station` | Rail Station / Nhà Ga Biên Giới | Vertical | 180 x 210 | Twin maglev trains, two-story frontier depots |
| Hard | `sky_crane` | Sky Crane / Công Trường Trên Mây | Vertical | 160 x 190 | Tower crane, suspended crate, scaffolding, Hazard Water |
| Hard | `rift_prism` | Rift Prism / Không Gian Lăng Kính | Mobility | 160 x 180 | Central `UpPortal`, floating smoked-glass decks |
| Hard | `magma_onyx` | Magma Onyx / Đấu Trường Hắc Diện | Hardcore | 170 x 190 | Obsidian pillars, catwalks, `BounceLava` (10-70 dmg) |
| LTM | `spleef_grid` | Spleef Grid / Sàn Gạch Spleef | LTM | 130 x 130 | 3-story `BreakableTile` grid over `HazardWater` |

### 7 Big Maps, 2 Experimental Maps & PvE Holo-Tower

| Category | ID | Name (EN / VI) | Style | Size (X x Z) | Interactive Features |
| :--- | :--- | :--- | :--- | :---: | :--- |
| Big | `big_sky_court` | Big Sky Court / Đại Đấu Trường Mây | Balanced | 240 x 280 | Expanded 5v5/TDM court, Slide Ramps & Jump Pads |
| Big | `big_neon_blocks` | Big Neon Blocks / Đại Mê Cung Neon | CQB | 240 x 260 | Large multi-lane neon maze, 6 Jump Pads |
| Big | `big_cross_plaza` | Big Cross Plaza / Đại Giao Lộ Cổ Điển | Mobility | 280 x 280 | Expanded 4-quadrant plaza, 8 Jump Pads & 4 Slide Ramps |
| Big | `big_mono_spire` | Big Mono Spire / Đại Tháp Đơn Sắc | Vertical | 260 x 280 | VNG-safe monolith sanctuary + central underpass, 4 Slide Ramps |
| Big | `big_magma_onyx` | Big Magma Onyx / Đại Đấu Trường Hắc Diện | Hardcore | 260 x 280 | Wide obsidian bridges over `BounceLava`, 4 Jump Pads |
| Big | `big_aqua_splash` | Big Aqua Splash / Đại Công Viên Nước | Mobility | 250 x 270 | Mega inflatable water deck, 3 Jump Pads & 6 Slide Ramps |
| Big | `big_rail_station` | Big Rail Station / Đại Nhà Ga Biên Giới | Vertical | 260 x 280 | Triple Maglev concourses, 4 Explosive Canisters & Slide Ramps |
| Experimental | `spin_factory` | Spin Factory / Nhà Máy Tua-Bin | Experimental | 220 x 240 | 4 sweeping analytical `RotatingPart` turbine vanes (`0.65 rad/s`) + Slide Ramps |
| Experimental | `titan_gate` | Titan Gate / Cổng Khổng Lồ | Experimental | 220 x 240 | 38-stud central armored blast gate, upper sniper bridge, lower `HazardWater` |
| PvE Co-Op | `holo_tower` | Holo-Tower / Tháp Holo Co-Op | PvE | 220 x 220 | Circular 12-rib deck, 4 co-op spawns, 6 `BotSpawnPoint` gates, `BossPedestal`, 4 Jump Pads |

### 10-Wave Co-Op PvE Holo-Tower (`TowerService.luau`, `TowerConfig.luau`, `src/client/UI/TowerHUD.luau`)

- **Queue & Co-Op Flow:** Step onto the 10th Lobby pad (`pve_tower`, 1-4 players, 5s countdown or instant solo start). Strictly exits Shooting Range Free-Trial before entering so trial weapons never leak into PvE.
- **10 Escalating Waves & 5 Bloodless Holo-Bot Archetypes:** `holo_scout` (80 HP), `holo_marksman` (110 HP), `holo_aegis` (240 HP, 40% front shield mitigation), Wave-5 Mini-Boss `mini_boss_warden` (650 HP), and Wave-10 **Nexus Overlord Boss** (`1,500 HP`, telegraphed sweeping laser + AoE energy orbs + dedicated Boss Health Bar).
- **Co-Op Revive & Rewards:** Standing within `8` studs of a downed teammate's Holo-Beacon for `2.5s` revives them at `75 HP`. Full 10-wave clear awards `31 Keys` (incl. `+12` Wave-10 bonus), `420 Coins`, `520 Event Tokens`, and persists `towerBestWave` in `DataService`.

## Shooting Ballistics, ADS, Keybinds & Pro Settings

- **`BindToRenderStep` Priority Camera, `Spring` Physics & Viewmodel Pipeline (`Spring.luau`, `ViewmodelController.luau`, `MovementController.luau`, `HUDController.luau`):** Strict two-stage render priority layering (`Enum.RenderPriority.Camera.Value + 1` for 8-iteration sub-stepped 3D damped `Spring` recoil/punch, crouch dip, and slide roll; `Camera.Value + 2` for viewmodel, arm IK, scope, and vignette sync) eliminates Roblox `CameraModule` recoil fighting and yields cleanly during Killcam Replay and Spectate.
- **Crosshair-Zoom ADS, Blackout Sniper Scope & 0-Frame Quickscope (`WeaponController.luau`, `HUDController.luau`, `ViewmodelController.luau`):** Non-sniper ADS uses unobstructed Crosshair-Zoom FOV tightening synced with continuous `adsAlpha` spread scaling (`CombatMath.ComputeSpreadDeg`); scoped rifles (`rail_x50`) render a dead-center `(0.5, 0.5)` 100% opaque Blackout Circular Sniper Scope with metallic rim and mil-dot stadia crosshairs plus a 0-Frame Quickscope accuracy window when snapping RMB to LMB. Press `V` (remappable) to toggle smooth over-the-shoulder Third-Person Camera in Lobby/Casual/Arcade — strictly locked OFF during Ranked matches (`BallisticsConfig.IsThirdPersonAllowed`).
- **Server-Stepped `ParabolaMath` Projectiles, Live Deflect/Airblast & Throw-Arc Preview (`ParabolaMath.luau`, `CombatService.luau`, `BallisticsConfig.luau`, `VFXController.luau`):** Authoritative server stepped projectiles (`ActiveProjectiles` registry across rockets, bows, crossbows, darts, slingshot pellets, cryo rays, javelin spears, orbs, flares, and launchers) enable genuine mid-flight **Katana Deflect** and 3D-pitched **Flamethrower Airblast** projectile reflection plus `ActiveSolarZones` fire extinguishing. Cooking or aiming throwables (`pulse_orb`, `solar_pool`, `prism_flash`, `prism_smoke`, `pulse_satchel`) projects a live Cubic-Bézier `ThrowArcPreviewBeam` and landing ring.
- **Server-Authoritative Weapon Mechanics (`CombatService.luau`, `WeaponController.luau`):** Server-enforced piecewise-cooled `EnergyHeat` overheat (`ion_beam` / `prism_rifle`), `NanoHeal` hold-70HP duration/slot validation vs. quick-25HP burst, `titan_gatling` RMB spin-up with `-35%` movement speed cap, `aegis_shield` hold-to-raise / release-to-lower, 3D-pitched `hybrid_edge` `BladeSlash` + `BladeSwitch` reserve recovery, server-validated spread modifiers, `0.05s` anti-tunneling Proximity Mines, `holo_dome` `CanQuery = false` projectile pass-through, and Wall LoS + team checks on Aim Assist, Mobile Auto-Shoot, and `DazzleFlash`.
- **4-Prong Animated X-Hitmarker, Damage Vignette, Dark Flashbang & Colorblind Enemy Highlights (`HUDController.luau`, `VFXController.luau`, `ReplicationController.luau`):** Center-crosshair `XHitmarker` pulses with distinct color/scale feedback for hits, crits, kills, and blocks; 4-edge Red `DamageVignette` reacts to damage and low HP (`< 45`); `VFXController` owns Flashbang overlays with persistent **Dark Flashbang** (`#0B0F19`) toggle; `RisevalsEnemyHighlight` outlines opposing Players, Duel Bots, and Tower Bots using the active colorblind palette (`BallisticsConfig.GetPalette`) while `MonetizationService` suppresses `VipGoldAura` during active matches and tournaments.
- **Tactile Shooting Audio & VFX (`VFXController.luau`, `AudioFX.luau`, `ViewmodelAnimator.luau`):** 3D Energy Shell Casings eject from `EjectPort` with spin and bounce (auto-disabled in Low GFX), ring-buffered persistent Bullet Impact Scorch/Paint Decals (max `40`, 8s auto-fade), Bullet Whiz near-miss audio (`<= 6` studs), ascending metallic Low-Ammo warning clicks (`<= 25%` mag), and damped 2-axis 3D Charm Pendulum Sway (`AnimCharm` around `CharmPivot`).
- **16 Custom Keybinds, Mouse Wheel Switching & Pro Settings (`KeybindController.luau`, `WeaponController.luau`, `src/client/UI/ProSettingsUI.luau`, `schemaVersion = 6`):** Full conflict-swapping keybind remapper with "Reset Defaults" across 16 actions (`Slide`, `Reload`, `QuickMelee` `F`, `QuickUtility` `E`, `Ability`, `Inspect`, `Emote`, `ToggleThirdPerson`, `Scoreboard`, `Shop`, `Settings`, `PrivateHost`, `Slot1..Slot4`) plus Mouse Wheel weapon slot cycling, persistent **Aim Assist Strength (`0-100%`, halved in Ranked)**, **Mobile Auto-Shoot Toggle** (Sniper/Bow/Crossbow/Melee/Utility strictly OFF), **ADS Hold/Toggle**, **Dark Flashbang**, **Easy Slide**, **Invert Y-Axis**, **Auto-Reload**, **Pop vs. Stack Damage Numbers**, **6 Kill Sounds** (`Classic Ding`, `Crystal Chime`, `Laser Snap`, `Bass Thump`, `Retro Coin`, `Mute`), and **4 Colorblind Team Palettes** (`Default`, `Deuteranopia`, `Protanopia`, `Tritanopia`).

## First-Person Animation, 3rd-Person Replication & Physics

- **Hardened 2-Bone First-Person Arm IK & 12-State Animator (`WeaponModels.luau`, `WeaponModelSpecs.luau`, `ViewmodelAnimator.luau`):** Analytical 2-bone elbow IK Holo-Sport arms (`FirstPersonArms` excluded from `OFFSET_CACHE` and solved post-`SetCFrame` with minimum reach clamp, downward elbow pole roll, singularity-safe `lookAt`, and camera-pitch shoulder pullback) anchored to `LeftGrip`/`RightGrip` with canonical animatable sub-parts (`AnimMag`, `AnimBolt`, `AnimPump`, `AnimCylinder`, `AnimBarrelSpin`, `AnimString`, `AnimCharm`). Drives smooth procedural states across `IdleBreath`, `RunBob`/`SprintTilt`, `SlideCant` (`-26°` roll), weapon-class `EquipDraw`, `FireKick` + moving bolt/pump/cylinder/barrels, multi-stage `Reload`, `AdsBlend`, `MeleeCombo`, `BowCharge`, `ThrowWindup`, `InspectWeapon` (`G` key), and `JumpLandImpact`.
- **Full Online 3rd-Person Replication & VFX (`ReplicationService.luau`, `ReplicationController.luau`, `VFXController.luau`):** Online players render every peer's live equipped 3D weapon + Skin + Wrap + Charm via `WeaponModels.BuildWorldModel` (plus stowed `aegis_shield` on torso back), colorblind-aware `RisevalsEnemyHighlight` combat outlines on opposing players and bots, synced enemy bullet tracers/projectiles/muzzle flashes, impact sparks/decals, Slide neon floor trails, Scythe Dash ribbons, Katana Deflect arcs, Grapple-Hook tether beams, Freeze Ray holo-ice, War Horn aura, all 8 bloodless 3D Finishers, all 8 procedural Victory Emotes, and client screen effects.
- **Competitive Movement & Aim Physics (`MovementController.luau`, `WeaponController.luau`, `CombatMath.luau`):** Hold Crouch with smooth `Humanoid.HipHeight` lowering and restore, airborne **Fast Fall** (`ComputeFastFallY`) chaining directly into **Slide** on landing (`easySlide` supported), **Wall Skid** slide deflection (`ComputeWallSkidVelocity`), `0.12s` Coyote Time, `0.12s` Jump Input Buffering, momentum-preserving Air-Strafe, true Ramp-Slope Projection Super-Jump, impulse-preserving Blast Jumping (`nova_rpg` `selfLaunchVelocity = 88`, Pulse-Orb, Pulse-Satchel, Phase-Mine), passive Double-Jump on mobility weapons (`pulse_gauntlets`, `grapple_hook`, `arc_bow`, `twin_darts`, `shard_edge`), ADS/Scope sensitivity scaling, dynamic crosshair bloom, and quick-swap cancel timing.

## Ranked, Party, Global Leaderboards, 11 Event Themes & 10 Arcade Modes

- **Standard & Ranked Duels (`MatchService.luau`, `RankedService.luau`, `BotAIService.luau`):** `1v1_bot` (4 selectable Smart Bot difficulty tiers `Rookie`, `Contender`, `Onyx`, `Archnemesis` across 3 4-layer Bot Archetypes `Rusher`, `Marksman`, `Tank`, locked per match against mid-match spoofing) through `5v5` First-to-5 duels (150 HP, smart Regular/Big map vote, 10s Loadout Pick), plus 20-tier Ranked Competitive (`Bronze I` `0 ELO` through `Archnemesis` `4,000+` / Top 200) with 1 Map Ban + 2 Weapon Bans per team, 50% Aim Assist reduction, Third-Person strictly disabled, max 2 loadout swaps, and Daily ELO Shield below Platinum I.
- **8-Player Knockout Tournaments & Lobby Esports Stage (`TournamentService.luau`, `src/client/UI/TournamentClanUI.luau`):** Single-elimination 8-slot bracket (`Quarterfinals` -> `Semifinals` -> `Finals`) joined via the Lobby `TournamentPad` on the 4-layer Holo-Esports Broadcast Stage (3-step Championship Podium + Trophy Display Case) or `J` Hub, with automatic Smart-Bot backfill, live bracket updates, eliminated player spectate integration, and Champion Keys/Coins/`tournamentWins` rewards.
- **Clans / Crews (`ClanService.luau`):** Server-validated 2-4 character uppercase alphanumeric `[TAG]` (`^[A-Z0-9]{2,4}$`) surfaced across killfeeds and scoreboards, shared Clan XP accumulated from Duel/Tower/Tournament wins (reset safely on clan switch), and live Weekly Clan Leaderboards rendered on the Lobby Clan Banner Showcase Pillars and `J` Hub.
- **Post-Round Killcam Replay (`ReplayController.luau`):** Rolling 3.0s @ 20Hz circular snapshot buffer replaying the final 2.5s from the killer's POV on round elimination (skippable via `Space`/Click, respects `reducedMotion`/`killcamEnabled`, and preserves active Spectate POV when exiting).
- **Online Party, Instant Rematch & Live Spectate (`PartyService.luau`, `SpectateController.luau`, `src/client/UI/PartySpectateUI.luau`):** Invite/manage up to 5-player squads that queue together onto the same team, one-click Instant Rematch Vote after duels, and anti-ghosting teammate-only Spectate during active rounds plus Lobby Arena Spectate.
- **Cross-Server Global Leaderboards (`GlobalLeaderboardService.luau`):** Live Global Top 50 Wins, Win Streaks, and Ranked ELO via `OrderedDataStore` + `MessagingService` (with graceful offline Studio fallback) rendered onto the 3 Lobby Monoliths, plus server-wide alerts on 25+ Win Streaks.
- **11 Seasonal Event Themes & Dynamic 3D Lobby Props (`EventDirectorService.luau`, `SeasonalThemesConfig.luau`, `WorldBuilder.luau`):** Live `Lighting`, `Atmosphere`, `ColorCorrection`, `Bloom`, ambient mood palettes, AND physical 3D `LobbySeasonalProps` switching (`DefaultProps`, `WinterProps`, `SpookyProps`, `AnniversaryProps`, `SummerProps`) mapped across all 11 seasonal events (`spooky_2024` through `spooky_2026`).
- **10 Arcade & LTM Modes (`ArcadeService.luau`):** `TDM` (100 HP / 25 pts), `FFA` (100 HP / 20 pts), `Gun Game` (20-weapon ladder ending `prism_cannon` -> `shard_edge`), `Mirror Matchup`, `Spleef` (`spleef_grid`), `Shield Surge` (0.5x ability CD), `Double Trouble` (2.0x damage), `Big Head Arena` (2.2x head scale), `Budget Duels` (`<= 25K` weapons), and `RNG Chaos` (draws from all 55 weapons).

## Aim-Trainer, Private Server Pro & Gunfeel

- **Interactive Lobby Aim-Trainer & Free 55-Weapon Trial (`TrainingService.luau`):** Step into the Shooting Range `TrainingZone` to equip and test all 55 weapons for free, or run 30-second `Gridshot`, `Tracking`, or `Headshot` drills tracking Score, Accuracy %, Avg Reaction ms, Combo Streak, live Lobby signboard readouts, and persistent Personal Bests (`aimTrainerPB`). Leaving `TrainingZone` or entering a match/PvE Tower strictly restores the player's real unlocked loadout server-side.
- **Private Server Pro Host Console (`PrivateServerService.luau`, `P` key / Lobby Console):** Authorized for Private Server owners, Studio test hosts, or VIP hosts inside private servers. Live server-clamped rules include `maxHp` (`50-300`), `gravity` (`35-196.2`), `speedMult` (`0.7-2.0`), `infiniteAmmo`, `instantCooldowns`, `bigHeadMode`, allowlisted `forcedMapId`, allowlisted `forcedMode`, and seasonal theme selection.
- **Gunfeel Polish, Damage Breakdown & 5 Loadout Presets:** Differential 2-axis camera recoil kick and spring recovery, directional `DamageTaken` indicator arc, 3D floating damage numbers (`Pop` or `Stack`), post-elimination `DamageBreakdown` card, and 5 Loadout Presets (3 Free + 2 VIP).

## Cosmetics, Season Pass & Robux Monetization

- **Cosmetics & Progression (`SkinsWrapsConfig.luau`, `EventsTasksConfig.luau`):** 24 Skins, 30 Universal Wraps, 12 physical 3D Weapon Charms with pendulum physics on `CharmAnchor`, 8 Bloodless Holo-Sport Finishers, 8 Victory Emotes, 30-tier deterministic Season Pass, 7-Day Daily Login Bonus, 8 Beginner Tasks, 3 Daily Tasks, 3 Weekly Contracts, 5 Weapon Mastery milestones, and 6-tier Map Contracts.
- **Pro HUD & Settings (`HUDController.luau`, `CrosshairCode.luau`, `PartySpectateUI.luau`, `TowerHUD.luau`, `ProSettingsUI.luau`):** 9-tab Armory/Store/Pass/Career modal, Ranked Ban overlay, Party/Rematch/Spectate panel, PvE Holo-Tower Boss & Revive HUD, Pro Settings & Keybind Remapper modal, Aim-Trainer HUD bar, Private Server Pro modal, interactive Crosshair Editor with shareable `RV1-...` code import/export, live Low-GFX toggle, Dark-Flash toggle, and Device Queue filter.
- **Transparent Robux Catalog (`MonetizationConfig.luau`, `MonetizationService.luau`, `hasPaidRandomItems = false`):**
  - **2 GamePasses:** `vip_pass` (`VIP Holo Pass`, `149 R$`) and `season_pass_premium` (`Season Pass Premium`, `199 R$`).
  - **5 Developer Products:** `gift_vip` (`149 R$`), `gift_season_pass` (`199 R$`), `party_boost_2x` (`29 R$`, 30m 2x Coins/XP server-wide), `streak_shield` (`19 R$`), and `starter_cosmetic_pack` (`49 R$` — fixed bundle: `aegis_gold`, `cobalt_weave`, `neon_circuit`, `crown_streak`; 0 RNG).
  - **Payment Durability:** Atomic idempotent `MarketplaceService.ProcessReceipt` backed by `RISEVALS_RECEIPTS_V1` deduplication, durable `DataService.SaveAsync` verification before `PurchaseGranted`, safe disconnect gift credits (`pendingGiftCredits`), `PolicyService` join checks, and graceful `productId == 0` guards.

## Compliance & Fair Play

RISEVALS is engineered to pass both Roblox Global and Roblox VNG (Vietnam) policy reviews:

- **Zero Paid Random Items (`hasPaidRandomItems = false`):** No paid lootboxes, crates, capsules, or prize wheels. Every shop item, bundle, and Season Pass tier discloses fixed deterministic contents before purchase.
- **Zero Pay-to-Win Weapons:** All 55 weapons unlock exclusively via earned Keys.
- **Bloodless Holo-Sport Visuals (`bloodlessHoloSport = true`):** Eliminations (PvP & PvE) resolve into clean holographic particle dissolves with zero blood or gore.
- **PolicyService & Fair Input Controls:** `PolicyService:GetPolicyInfoForPlayerAsync` runs on join, Mobile Auto-Shoot is strictly disabled on Snipers, Bows, Crossbows, Glass Cannon, and all Melee/Utility items, Aim Assist is halved in Ranked, and PC / Mobile / Crossplay queues remain separated.
- **100% VI/EN Localization Parity:** Complete Vietnamese and English dictionary parity verified in automated Lune tests.

## Architecture

- **Pure `--!strict` Service/Controller Bootstrapper:** Single server entrypoint (`src/server/init.server.luau`) and client entrypoint (`src/client/init.client.luau`) statically `require` typed Service and Controller modules with two-phase `Init()` -> `Start()` lifecycles.
- **Server Authority & Security:** Every `RemoteEvent` handler types payloads as `unknown`, validates finite numbers/vectors (`NaN`/`Inf` guards), allowlists enum/ID strings, enforces per-player rate limits, and computes combat, Ranked ELO, 8-player Tournament brackets, Clans, PvE Tower waves/revives, economy, Private Server rules, and receipt grants server-side (`48/48` active remotes, `0` orphaned handlers).
- **Data Persistence (`schemaVersion = 6`):** Session-locked DataStore (`src/server/DataService.luau`) with lock-conflict detection, stale-lock takeover, persistent `towerBestWave`, `clanTag`, `clanXpContributed`, `tournamentWins`, `botBestDifficulty`, custom 16-action keybinds (including `QuickUtility` `E`) and pro settings (`reducedMotion`, `killcamEnabled`), seamless v1-v5->v6 reconciliation, 60-second periodic autosaves, durable `SaveAsync`, and parallel `game:BindToClose` draining.

## Prerequisites

- [Rokit](https://github.com/rojo-rbx/rokit) `1.2.0+` (installs pinned CLI tools from `rokit.toml`):
  - `rojo` `7.7.1`
  - `lune` `0.11.1`
  - `luau-lsp` `1.70.1`
  - `wally` `0.3.2`
  - `selene` `0.32.0`
- [Roblox Studio](https://create.roblox.com/) with the Rojo `7.7.1` Studio plugin (or open `risevals.rbxlx` directly)
- Optional: Node.js / npm (convenience scripts in `package.json`)
- Optional: Blender `4.0+` / `5.x` + Python Pillow (only required to regenerate `.glb` weapon meshes from `scripts/build_weapons_blender.py` or visual showcase renders from `scripts/render_visual_showcase.py`)

## Installation

```bash
git clone https://github.com/broamstuck-cybr/Roblox-RISEVAlS.git
cd Roblox-RISEVAlS

# Install pinned Roblox CLI tools from rokit.toml
export PATH="$HOME/.rokit/bin:$PATH"
rokit install
```

Download the Roblox API type definitions once into your Rokit cache for offline strict type checking:

```bash
mkdir -p "$HOME/.rokit/cache"
curl -fsSL https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau \
  -o "$HOME/.rokit/cache/globalTypes.d.luau"
```

## Usage

### Open Directly in Roblox Studio

Open `risevals.rbxlx` (`1.3 MB`) in Roblox Studio and press **Play** (or **Local Server** for multi-player duel, 8-Player Tournament, Co-Op PvE Tower, Party, Spectate, Ranked, gifting, and Private Server testing).

### Live Sync with Rojo

```bash
npm run serve
# or: PATH="$HOME/.rokit/bin:$PATH" rojo serve default.project.json
```

Connect the Rojo `7.7.1` Studio plugin to `localhost:34872`.

### Typecheck, Lint, Test & Build

```bash
# Run strict Luau type analysis across all 63 modules
npm run typecheck

# Run headless Lune test suite (55 weapons, 29 arenas, 10 PvE Tower waves, 4 Bot AI tiers, 8P Tournament, Clans, Killcam, Spring+ParabolaMath, 16 keybinds)
npm test

# Rebuild standalone risevals.rbxlx place file
npm run build

# Optional: run Selene Roblox linter (0 errors / 0 warnings)
PATH="$HOME/.rokit/bin:$PATH" selene --config <(printf 'std = "roblox"\n') src/
```

### Rebuild 3D Weapon Assets & Visual Showcase (Optional, Blender)

```bash
# Rebuild all 55 beveled/WeightedNormal .glb weapon meshes, 12 hierarchical .fbx flagship bundles, and lineup sheets
blender --background --python "$PWD/scripts/build_weapons_blender.py"

# Re-render the 4 visual showcase sheets (Skins/Wraps, 4 Maps, Crosshair-Zoom ADS + Blackout Scope HUD, Characters/Bots)
blender --background --python "$PWD/scripts/render_visual_showcase.py"
```

Generates all 55 multi-material `.glb` models in `assets/weapons/` (`1,008-3,804` triangles each, `6.9 MB`), 12 non-joined Roblox Studio-ready hierarchical `.fbx` bundles in `assets/weapons_fbx/` (`4.3 MB`), and Cycles showcase sheets in `assets/previews/`. See [`assets/IMPORT_GUIDE.md`](assets/IMPORT_GUIDE.md) for Roblox Studio import steps.

## Publishing to Roblox

See [`docs/PUBLISH_AND_ROBUX_GUIDE.md`](docs/PUBLISH_AND_ROBUX_GUIDE.md) for the complete Vietnamese + English walkthrough covering initial Studio publishing, creating the 2 GamePasses & 5 Developer Products, pasting real IDs into `src/shared/MonetizationConfig.luau`, answering the Content Maturity & Compliance Questionnaire for Roblox Global + VNG Vietnam, and automating updates via Roblox Open Cloud:

```bash
cp .env.example .env
# Fill ROBLOX_UNIVERSE_ID, ROBLOX_PLACE_ID, and ROBLOX_API_KEY locally in .env (gitignored)

# Validate checks, .gitignore guard, place file, and Open Cloud endpoint without uploading
./scripts/publish_roblox.sh --dry-run

# Run checks, rebuild risevals.rbxlx, and publish live to Roblox Open Cloud
./scripts/publish_roblox.sh
```

## Configuration

| File / Variable | Description | Default |
| :--- | :--- | :--- |
| `rokit.toml` | Pinned versions of `rojo`, `lune`, `luau-lsp`, `wally`, `selene` | Managed by Rokit |
| `default.project.json` | Rojo DataModel mount (`Shared`, `Server`, `Client`) and `Future` lighting settings | `RISEVALS` |
| `src/shared/GameConfig.luau` | `schemaVersion = 6`, duel rules, VNG compliance flags, pro settings, Killcam & keybind defaults | Built-in |
| `src/shared/MonetizationConfig.luau` | Live GamePass & Developer Product numeric IDs (`productId`) and transparent prices | `0` (safe notice until configured) |
| `.env.example` (`ROBLOX_UNIVERSE_ID`, `ROBLOX_PLACE_ID`, `ROBLOX_API_KEY`) | Local gitignored Open Cloud credentials used by `scripts/publish_roblox.sh` | `0` / empty |
| `PATH` (`$HOME/.rokit/bin`) | Rokit bin directory for `rojo`, `lune`, `luau-lsp`, `wally`, `selene` | `$HOME/.rokit/bin` |
| `$HOME/.rokit/cache/globalTypes.d.luau` | Cached Roblox global types used by `npm run typecheck` | Local cache |

## Documentation

- [`docs/rivals-bible/07_BIG_MAPS_AND_TOWER_SPEC.md`](docs/rivals-bible/07_BIG_MAPS_AND_TOWER_SPEC.md) — 29-arena coordinate layout (7 Big Maps, Spin Factory, Titan Gate, PvE Holo-Tower) and 10-wave Co-Op PvE balance spec.
- [`docs/rivals-bible/06_100_SOURCES_PARITY_BENCHMARK.md`](docs/rivals-bible/06_100_SOURCES_PARITY_BENCHMARK.md) — 111-source public legal knowledge index and 20-dimension mechanical parity benchmark.
- [`docs/LOOP_ENGINEERING_AUDIT.md`](docs/LOOP_ENGINEERING_AUDIT.md) — Loop Engineering static analysis, security, modularity, and quality audit (`99/100`).
- [`docs/PUBLISH_AND_ROBUX_GUIDE.md`](docs/PUBLISH_AND_ROBUX_GUIDE.md) — Bilingual VI + EN guide for Roblox Studio publishing, Robux IDs, Global + VNG Compliance Questionnaire, safe Studio purchase tests, and Open Cloud automation.
- [`docs/rivals-bible/05_FULL_EXPANSION_SPEC.md`](docs/rivals-bible/05_FULL_EXPANSION_SPEC.md) — Complete specification covering weapons, competitive maps, Ranked ladder, Arcade/LTM modes, cosmetics, and 30-tier Season Pass.
- [`docs/rivals-bible/00_MASTER_INDEX.md`](docs/rivals-bible/00_MASTER_INDEX.md) — Master research index and links to `wiki_data_full.json`.
- [`docs/ROBLOX_TOOLING_AND_PLUGINS.md`](docs/ROBLOX_TOOLING_AND_PLUGINS.md) — Toolchain setup, strict Luau architecture, ProfileStore integration guide, and Roblox Studio plugin checklist.
- [`assets/IMPORT_GUIDE.md`](assets/IMPORT_GUIDE.md) — Triangle budgets, pivot orientation (`-Z` forward / `+Y` up), and Roblox Studio `.glb` + hierarchical `.fbx` import instructions for all 55 weapons.

## Project Structure

```text
.
├── assets/
│   ├── IMPORT_GUIDE.md
│   ├── previews/                # Cycles showcase renders (aim_fpv, maps, skins_wraps, characters, lineups, flagship)
│   ├── weapons/                 # 55 beveled/WeightedNormal multi-material .glb weapon models (6.9 MB)
│   └── weapons_fbx/             # 12 Studio-ready hierarchical .fbx flagship bundles with rig attachments (4.3 MB)
├── docs/
│   ├── LOOP_ENGINEERING_AUDIT.md
│   ├── PUBLISH_AND_ROBUX_GUIDE.md
│   ├── ROBLOX_TOOLING_AND_PLUGINS.md
│   └── rivals-bible/            # Design specs, 07_BIG_MAPS_AND_TOWER_SPEC.md, 111-source benchmark & wiki_data_full.json
├── scripts/
│   ├── build_weapons_blender.py # Parametric Blender 55-weapon .glb + 12 hierarchical .fbx & lineup generator
│   ├── render_visual_showcase.py# Blender 5.3 + Pillow visual showcase renderer (Skins, Maps, FPV+HUD, Characters)
│   └── publish_roblox.sh        # Roblox Open Cloud Places API publisher (--dry-run & live)
├── src/
│   ├── client/                  # Bootstrapper, Controllers (HUD, Keybind, Movement, Replay, Replication, Spectate, VFX, Viewmodel, ViewmodelAnimator, Weapon)
│   │   └── UI/                  # Modular UI panels (PartySpectateUI, ProSettingsUI, TournamentClanUI, TowerHUD)
│   ├── server/                  # Bootstrapper & 19 Services (Arcade, BotAI, Clan, Combat, Data, EventDirector, GlobalLeaderboard, Match, Monetization, Party, PrivateServer, Ranked, Replication, Rollback, Shop, Tournament, Tower, Training, World)
│   │   └── Maps/                # Modular 4-layer map builders (ArchKit, MapsCore5, MapsEasy, MapsMedium, MapsHard, MapsBigAndExp, MapHoloTower)
│   └── shared/                  # Configs (Ballistics, Competitive, Weapon, Map, Ranked, Monetization, SeasonalThemes, SkinsWraps, EventsTasks, Tower, Game), Spring, ParabolaMath, CombatMath, CrosshairCode, PartyMath, WeaponModels/Specs
├── tests/
│   └── run_tests.luau           # Headless Lune verification suite
├── default.project.json
├── package.json
├── risevals.rbxlx               # Pre-built Roblox Studio XML place file
├── rokit.toml
├── .env.example
├── .gitignore
├── LICENSE
└── README.md
```

## Contributing

1. Fork the repository and create a feature branch from `main`.
2. Follow `--!strict` Luau typing, `task.*` scheduling, and server-authoritative `RemoteEvent` validation rules in [`docs/ROBLOX_TOOLING_AND_PLUGINS.md`](docs/ROBLOX_TOOLING_AND_PLUGINS.md).
3. Run `npm run typecheck`, `npm test`, `npm run build`, and `selene` before opening a pull request.

## License

This project is licensed under the [MIT License](LICENSE).
