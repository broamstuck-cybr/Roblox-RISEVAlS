# RISEVALS

Competitive first-person Holo-Sport arena duel game built for Roblox in pure `--!strict` Luau with Rojo, Lune headless tests, 52 custom multi-material 3D weapon models, Robux monetization, Private Server Pro controls, and an interactive Lobby Aim-Trainer.

![RISEVALS Arsenal Part 1 — 28 Primaries & Secondaries](assets/previews/weapons_lineup_part1.png)

![RISEVALS Arsenal Part 2 — 24 Melees & Utilities](assets/previews/weapons_lineup_part2.png)

![RISEVALS Flagship Detail Sheet](assets/previews/weapons_flagship_sheet.png)

## Table of Contents

- [Overview](#overview)
- [52-Weapon Arsenal](#52-weapon-arsenal)
- [18 Competitive Maps & Spleef LTM](#18-competitive-maps--spleef-ltm)
- [Ranked, Arcade & Limited-Time Modes](#ranked-arcade--limited-time-modes)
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

RISEVALS delivers a full competitive arena FPS loop across Standard Duels (1v1 Bot, 1v1 through 5v5, First-to-5 rounds, 150 HP), a 20-tier Ranked Competitive ladder with Map and Weapon Bans, Arcade modes (TDM & FFA at 100 HP), Limited-Time Modes (Gun Game, Mirror Matchup, Spleef, Shield Surge, Double Keys), a Lobby Aim-Trainer with free 52-weapon trial, Private Server Pro host controls, and transparent Robux monetization (VIP, Season Pass Premium, Social Gifting, and server boosts).

The codebase spans 36 `--!strict` Luau modules under `src/` with zero legacy `wait()`/`spawn()`/`delay()` calls, 52 procedural + Blender `.glb` weapons (`< 4,000` triangles each), 19 symmetrical 4-layer arenas (18 competitive maps + dedicated Spleef Grid), and a server-authoritative combat model with 250 ms clamped lag rewind.

## 52-Weapon Arsenal

All 52 playable weapons unlock exclusively with free Keys earned through gameplay, tasks, and contracts (4-slot loadout: 16 Primary, 12 Secondary, 10 Melee, 14 Utility), and every weapon can be tested for free inside the Lobby Shooting Range `TrainingZone`.

### Primary (16)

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

### Melee (10 — Mobile Auto-Shoot Disabled)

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

### Utility (14 — Mobile Auto-Shoot Disabled)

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

## 18 Competitive Maps & Spleef LTM

All 19 arenas sit on a verified non-overlapping workspace grid (`>= 340` stud center-to-center spacing, 0 AABB overlaps) alongside the upgraded Central Lobby (9 physical Duel Pads, Interactive Aim-Trainer Gallery, Private Server Pro Console, VIP Holo Archway, and 3 live Leaderboard Monoliths for Wins, Win Streak, and Ranked ELO).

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

## Ranked, Arcade & Limited-Time Modes

- **Standard Duels:** `1v1_bot`, `1v1`, `2v2`, `3v3`, `4v4`, `5v5` (First-to-5 rounds, 150 HP, dynamic 5-map vote from the 18-map pool, 10s Loadout Pick).
- **Ranked Competitive (`RankedService.luau`):** 20 rank tiers from **Bronze I** (`0 ELO`) through **Silver**, **Gold**, **Platinum**, **Diamond**, **Onyx**, **Nemesis** (`3,600+`), and **Archnemesis** (`4,000+` / Top 200). Includes 10 placement matches (capped at Diamond I), pre-match **1 Map Ban + 2 Weapon Bans per team**, 50% Aim Assist reduction, max 2 loadout swaps per duel, and a Daily ELO Shield below Platinum I (`1,800 ELO`).
- **Arcade Modes (`ArcadeService.luau`):** Team Deathmatch (100 HP, first to 25 points / 8 min) and Free For All (100 HP, first to 20 points / 8 min).
- **Limited-Time Modes & Events:** Gun Game (20-weapon progression ladder ending on `prism_cannon` -> `shade_dagger`), Mirror Matchup, Spleef (First-to-3 on `spleef_grid` with `bolt_xbow` + `pulse_orb`), Shield Surge (50% ability cooldowns), and Double Keys modifier.

## Aim-Trainer, Private Server Pro & Gunfeel

- **Interactive Lobby Aim-Trainer & Free 52-Weapon Trial (`TrainingService.luau`):** Step into the Shooting Range `TrainingZone` to equip and test all 52 weapons for free, or step onto the physical `Gridshot`, `Tracking`, or `Headshot` pads for 30-second drills tracking Score, Accuracy %, Avg Reaction ms, Combo Streak, live Lobby signboard readouts, and persistent Personal Bests (`aimTrainerPB`). Leaving `TrainingZone` or entering a match strictly restores the player's real unlocked loadout server-side.
- **Private Server Pro Host Console (`PrivateServerService.luau`, `P` key / Lobby Console):** Authorized for Private Server owners, Studio test hosts, or VIP hosts inside private servers. Live server-clamped rules include `maxHp` (`50-300`), `gravity` (`35-196.2`), `speedMult` (`0.7-2.0`), `infiniteAmmo`, `instantCooldowns`, `bigHeadMode`, allowlisted `forcedMapId`, and allowlisted `forcedMode`.
- **Gunfeel Polish, Damage Breakdown & 5 Loadout Presets:** Smooth differential camera recoil kick and spring recovery, directional `DamageTaken` indicator arc, 3D floating damage numbers (gold crit/headshot, cyan shield/deflect, white body), post-elimination `DamageBreakdown` card (attacker, weapon, body/head hits, total damage), and 5 Loadout Presets (3 Free + 2 VIP).

## Cosmetics, Season Pass & Robux Monetization

- **Cosmetics & Progression (`SkinsWrapsConfig.luau`, `EventsTasksConfig.luau`):** 24 Skins, 30 Universal Wraps, 12 physical 3D Weapon Charms on `CharmAnchor`, 8 Bloodless Holo-Sport Finishers, 8 Victory Emotes, 30-tier deterministic Season Pass, 7-Day Daily Login Bonus, 8 Beginner Tasks, 3 Daily Tasks, 3 Weekly Contracts, 5 Weapon Mastery milestones, and 6-tier Map Contracts.
- **Pro HUD & Settings (`HUDController.luau`, `CrosshairCode.luau`):** 9-tab Armory/Store/Pass/Career modal, Ranked Ban overlay, Aim-Trainer HUD bar, Private Server Pro modal, interactive Crosshair Editor with shareable `RV1-...` code import/export, live Low-GFX toggle, Dark-Flash toggle, and Device Queue filter.
- **Transparent Robux Catalog (`MonetizationConfig.luau`, `MonetizationService.luau`, `hasPaidRandomItems = false`):**
  - **2 GamePasses:** `vip_pass` (`VIP Holo Pass`, `149 R$` — Gold VIP tag, +20% Coins/XP, Gold Lobby Aura, +2 Loadout Presets, Private Server Pro) and `season_pass_premium` (`Season Pass Premium`, `199 R$` — unlocks all 30 deterministic Premium Season Pass cosmetic tiers).
  - **5 Developer Products:** `gift_vip` (`149 R$`), `gift_season_pass` (`199 R$`), `party_boost_2x` (`29 R$` — 30m 2x Coins/XP for entire server), `streak_shield` (`19 R$` — protects Lobby Win Streak once), and `starter_cosmetic_pack` (`49 R$` — fixed bundle: `aegis_gold` skin, `cobalt_weave` & `neon_circuit` wraps, `crown_streak` charm; 0 RNG).
  - **Payment Durability:** Atomic idempotent `MarketplaceService.ProcessReceipt` backed by `RISEVALS_RECEIPTS_V1` cross-server deduplication, durable `DataService.SaveAsync` verification before returning `PurchaseGranted`, safe disconnect gift credits (`pendingGiftCredits`), `PolicyService` join checks, and graceful `productId == 0` guards until real Creator Hub IDs are configured.

## Compliance & Fair Play

RISEVALS is engineered to pass both Roblox Global and Roblox VNG (Vietnam) policy reviews:

- **Zero Paid Random Items (`hasPaidRandomItems = false`):** No paid lootboxes, crates, capsules, or prize wheels. All shop items, bundles, and Season Pass tiers disclose exact deterministic contents before purchase.
- **Zero Pay-to-Win Weapons:** All 52 weapons unlock exclusively via earned Keys.
- **Bloodless Holo-Sport Visuals (`bloodlessHoloSport = true`):** Eliminations resolve into clean holographic particle dissolves with zero blood or gore.
- **PolicyService & Fair Input Controls:** `PolicyService:GetPolicyInfoForPlayerAsync` runs on player join, Mobile Auto-Shoot is strictly disabled on Snipers, Bows, Crossbows, Glass Cannon, and all Melee/Utility items, and PC / Mobile / Crossplay queues stay separated.
- **100% VI/EN Localization Parity:** Complete Vietnamese and English UI parity verified in automated Lune tests.

## Architecture

- **Pure `--!strict` Service/Controller Bootstrapper:** Single server entrypoint (`src/server/init.server.luau`) and client entrypoint (`src/client/init.client.luau`) statically `require` typed Service and Controller modules with deterministic two-phase `Init()` -> `Start()` lifecycles.
- **Server Authority & Security:** Every `RemoteEvent` handler types payloads as `unknown`, validates finite numbers/vectors (`NaN`/`Inf` guards), allowlists enum/ID strings, enforces per-player rate limits, and computes combat, Ranked ELO, economy, Private Server rules, and receipt grants server-side.
- **Data Persistence (`schemaVersion = 4`):** Session-locked DataStore (`src/server/DataService.luau`) with lock-conflict detection, stale-lock takeover, v1/v2/v3->v4 reconciliation, 60-second periodic autosaves, durable `SaveAsync`, and parallel `game:BindToClose` draining.

## Prerequisites

- [Rokit](https://github.com/rojo-rbx/rokit) `1.2.0+` (installs pinned CLI tools from `rokit.toml`):
  - `rojo` `7.7.1`
  - `lune` `0.11.1`
  - `luau-lsp` `1.70.1`
  - `wally` `0.3.2`
  - `selene` `0.32.0`
- [Roblox Studio](https://create.roblox.com/) with the Rojo `7.7.1` Studio plugin (or open `risevals.rbxlx` directly)
- Optional: Node.js / npm (convenience scripts in `package.json`)
- Optional: Blender `4.0+` / `5.x` (only required to regenerate `.glb` weapon meshes and Cycles preview sheets from `scripts/build_weapons_blender.py`)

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

Open `risevals.rbxlx` (`757 KB`) in Roblox Studio and press **Play** (or **Local Server** for multi-player duel, Ranked, gifting, and Private Server testing).

### Live Sync with Rojo

```bash
npm run serve
# or: PATH="$HOME/.rokit/bin:$PATH" rojo serve default.project.json
```

Connect the Rojo `7.7.1` Studio plugin to `localhost:34872`.

### Typecheck, Test & Build

```bash
# Run strict Luau type analysis across all 36 modules
npm run typecheck

# Run headless Lune test suite (52 weapons, 18+1 maps, monetization, Ranked, Aim-Trainer, VI/EN parity)
npm test

# Rebuild standalone risevals.rbxlx place file
npm run build
```

### Rebuild 3D Weapon Assets (Optional, Blender)

```bash
blender --background --python scripts/build_weapons_blender.py
```

Generates all 52 multi-material `.glb` models in `assets/weapons/` (`316-3,032` triangles each) and Cycles showcase sheets in `assets/previews/`. See [`assets/IMPORT_GUIDE.md`](assets/IMPORT_GUIDE.md) for Roblox Studio import steps.

## Publishing to Roblox

See [`docs/PUBLISH_AND_ROBUX_GUIDE.md`](docs/PUBLISH_AND_ROBUX_GUIDE.md) for the complete Vietnamese + English walkthrough covering initial Studio publishing, creating the 2 GamePasses & 5 Developer Products, pasting real IDs into `src/shared/MonetizationConfig.luau`, answering the Content Maturity & Compliance Questionnaire for Roblox Global + VNG Vietnam, and setting up automated updates via Roblox Open Cloud:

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
| `src/shared/GameConfig.luau` | `schemaVersion = 4`, duel rules, VNG compliance flags, pro defaults | Built-in |
| `src/shared/MonetizationConfig.luau` | Live GamePass & Developer Product numeric IDs (`productId`) and transparent prices | `0` (safe notice until configured) |
| `.env.example` (`ROBLOX_UNIVERSE_ID`, `ROBLOX_PLACE_ID`, `ROBLOX_API_KEY`) | Local gitignored Open Cloud credentials used by `scripts/publish_roblox.sh` | `0` / empty |
| `PATH` (`$HOME/.rokit/bin`) | Rokit bin directory for `rojo`, `lune`, `luau-lsp`, `wally`, `selene` | `$HOME/.rokit/bin` |
| `$HOME/.rokit/cache/globalTypes.d.luau` | Cached Roblox global types used by `npm run typecheck` | Local cache |

## Documentation

- [`docs/PUBLISH_AND_ROBUX_GUIDE.md`](docs/PUBLISH_AND_ROBUX_GUIDE.md) — Bilingual VI + EN guide for Roblox Studio publishing, Robux GamePass/DevProduct IDs, Global + VNG Compliance Questionnaire, safe Studio purchase tests, and Open Cloud automation.
- [`docs/rivals-bible/05_FULL_EXPANSION_SPEC.md`](docs/rivals-bible/05_FULL_EXPANSION_SPEC.md) — Complete specification covering all 52 weapons, 18 competitive maps + Spleef, Ranked ladder, Arcade/LTM modes, cosmetics, and 30-tier Season Pass.
- [`docs/rivals-bible/00_MASTER_INDEX.md`](docs/rivals-bible/00_MASTER_INDEX.md) — Master research index and links to `wiki_data_full.json`.
- [`docs/ROBLOX_TOOLING_AND_PLUGINS.md`](docs/ROBLOX_TOOLING_AND_PLUGINS.md) — Toolchain setup, strict Luau architecture, ProfileStore integration guide, and Roblox Studio plugin checklist.
- [`assets/IMPORT_GUIDE.md`](assets/IMPORT_GUIDE.md) — Triangle budgets, pivot orientation (`-Z` forward / `+Y` up), and Roblox Studio `.glb` import instructions.

## Project Structure

```text
.
├── assets/
│   ├── IMPORT_GUIDE.md
│   ├── previews/                # Cycles showcase renders (part1, part2, lineup, flagship)
│   └── weapons/                 # 52 multi-material .glb weapon models
├── docs/
│   ├── PUBLISH_AND_ROBUX_GUIDE.md
│   ├── ROBLOX_TOOLING_AND_PLUGINS.md
│   └── rivals-bible/            # Design specs, 05_FULL_EXPANSION_SPEC.md & wiki_data_full.json
├── scripts/
│   ├── build_weapons_blender.py # Parametric Blender 52-weapon & preview generator
│   └── publish_roblox.sh        # Roblox Open Cloud Places API publisher (--dry-run & live)
├── src/
│   ├── client/                  # Client bootstrapper & 4 Controllers (HUD, Movement, Viewmodel, Weapon)
│   ├── server/                  # Server bootstrapper & 11 Services (Arcade, Combat, Data, Match, Monetization, PrivateServer, Ranked, Rollback, Shop, Training, World)
│   │   └── Maps/                # Modular 4-layer map builders (ArchKit, MapsCore5, MapsEasy, MapsMedium, MapsHard)
│   └── shared/                  # Configs (Weapon, Map, Ranked, Monetization, SkinsWraps, EventsTasks, Game), CombatMath, CrosshairCode, WeaponModels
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
3. Run `npm run typecheck`, `npm test`, and `npm run build` before opening a pull request.

## License

This project is licensed under the [MIT License](LICENSE).
