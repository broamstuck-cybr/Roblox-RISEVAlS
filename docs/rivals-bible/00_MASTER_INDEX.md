# RISEVALS — Official RIVALS Wiki, Video & Article Master Bible

> **Source of Truth for 3D Art & Environment, Gameplay Engineering, and QA & Verification**
> Project: **RISEVALS** (Holo-Sport Competitive Arena FPS for Roblox Global & Roblox VNG Vietnam)
> Extracted from: **All 9 Official Roblox RIVALS Wiki Pages** (+ 70 individual weapon, map, contract, gamemode, tech & finisher pages), **10 Verified YouTube Videos** (with real chapter markers & transcripts), and **5+ Verified Articles/Guides**.

---

## 1. Deliverables Index

| File | Scope | Primary Consumers |
| :--- | :--- | :--- |
| [00_MASTER_INDEX.md](./00_MASTER_INDEX.md) | Master spec, locked 16 Weapon IDs, locked 5 Map IDs, VNG & Global safety rules, source provenance | All contributors |
| [01_WEAPONS_100PCT.md](./01_WEAPONS_100PCT.md) | 100% catalog of all **55 official RIVALS weapons** (+1 test item) + full mechanical/stat blueprints for the **16 Locked Flagship RISEVALS Weapons** | Gameplay Engineering, 3D Art & Environment |
| [02_SKINS_WRAPS_SHOP_CURRENCIES.md](./02_SKINS_WRAPS_SHOP_CURRENCIES.md) | Official Skins (447), Wraps (372), Finishers, Shop (7 sections + Daily 00:00 GMT rotation), Currencies (Keys, Skin Tickets, Glory, Event) + RISEVALS **Zero-Lootbox Direct-Purchase Economy** | Gameplay Engineering, 3D Art & Environment |
| [03_MAPS_EVENTS_TASKS.md](./03_MAPS_EVENTS_TASKS.md) | All **43 RIVALS Maps**, **11 Seasonal Events**, **21 Gamemodes**, **Tasks & Contracts** + 4-Layer Architectural Blueprints for **5 Flagship Symmetrical Maps** & Lobby | 3D Art & Environment, Gameplay Engineering |
| [04_VIDEOS_10_AND_ARTICLES_5.md](./04_VIDEOS_10_AND_ARTICLES_5.md) | Deep synthesis of **10 real YouTube videos** (exact IDs, channels, views, chapters, transcripts) + **5 real guide articles** (canonical URLs) + Community Pain-Points & Pro Settings | Gameplay Engineering, 3D Art & Environment |
| [wiki_data.json](./wiki_data.json) | Wave-1 machine-readable schema (16 flagship weapons, 5 core maps, starter cosmetics/tasks) | Gameplay Engineering, 3D Art & Environment, QA & Verification |
| [05_FULL_EXPANSION_SPEC.md](./05_FULL_EXPANSION_SPEC.md) | **Wave-2 Full Official RIVALS Parity Spec:** 52 core expansion weapons, **18 symmetrical maps** (+ Spleef LTM arena), **Ranked ELO/Bans**, **24 Skins**, **30 Wraps**, **12 Charms**, **8 Finishers**, **8 Emotes**, **30-Tier Season Pass** | All contributors |
| [06_100_SOURCES_PARITY_BENCHMARK.md](./06_100_SOURCES_PARITY_BENCHMARK.md) | **Wave-4 100-Source Legal Benchmark & 20-Dimension Parity Spec:** **111 verified public legal sources**, final **3 Contraband/LTM weapons (55/55 total)**, **11 Seasonal Event lighting themes**, **10 Arcade/LTM modes**, and 20-dimension RIVALS parity scorecard | All contributors |
| [07_BIG_MAPS_AND_TOWER_SPEC.md](./07_BIG_MAPS_AND_TOWER_SPEC.md) | **Wave-5 Big Maps, Experimental Maps & Co-Op PvE Holo-Tower Spec:** **7 Big Maps** (`big_*`), **2 Experimental Maps** (`spin_factory`, `titan_gate`), **10-Wave Co-Op PvE `holo_tower`** (= **29 Total Playable Arenas**, verified 0 overlaps) | 3D Art & Environment, Gameplay Engineering, QA & Verification |
| [wiki_data_full.json](./wiki_data_full.json) | **Wave-5 Complete Machine-Readable Schema** (`schemaVersion = 5`: all **55/55 weapons**, **29 playable arenas**, **10-wave PvE Holo-Tower**, **11 seasonal themes**, **10 arcade modes**, Ranked, Cosmetics & Progression) | Gameplay Engineering, 3D Art & Environment, QA & Verification |

---

## 2. Core Game DNA (from Official `Roblox_Rivals_Wiki`)

- **Origin Reference:** *RIVALS* by Nosniy Games (released June 28, 2024; 10B+ visits). Core loop: fast-paced 1v1 to 5v5 competitive arena FPS, **First-to-5 rounds wins**, 150 HP standard duel health (100 HP in Arcade TDM/FFA), 4-slot loadout (**Primary / Secondary / Melee / Utility**), physical Lobby **Duel Zone** pads + **Shooting Range**, Map Voting, 10s Loadout Pick, Match Point tension, Win Streaks, Daily Tasks & Weapon/Map Contracts.
- **RISEVALS Identity (Original & IP-Safe):** Stylized **Holo-Sport Competitive Arena** aesthetic (Matte Carbon Slate `#161B26`, Architectural Off-White `#E6ECF5`, Brushed Titanium `#6D788C`, luminous Holo-Sport accents: Electric Cyan `#00E5FF`, Solar Amber `#FF9820`, Mint Pulse `#36F29A`, Coral Sport `#FF5444`). Original short weapon & map names and remodeled silhouettes so RISEVALS has zero copyright conflict.

---

## 3. VNG Vietnam & Global Policy Compliance (NON-NEGOTIABLE)

| Compliance Pillar | Official RIVALS Behavior | RISEVALS Mandatory Standard |
| :--- | :--- | :--- |
| **Paid Random Items / Lootboxes** | Uses Robux Skin Cases (249 R$), Wrap Boxes (5 Keys), Charm Capsules (3 Keys), Prize Wheels | **`hasPaidRandomItems = false` STRICTLY ENFORCED.** Zero paid crates, cases, capsules, or wheels. 100% transparent direct purchase in Shop & Daily Rotation with earned **Coins** and **Keys**. |
| **Pay-to-Win Fairness** | Prime/Contraband weapons cost 200–700 Keys or 124–1,899 R$ bundles | **100% Free-to-Earn Weapons.** All 16 weapons unlock exclusively via free **Keys** earned from Matches, Beginner Tasks, Daily Tasks, Bonus Tasks & Weapon Mastery (0 to 120 Keys max). |
| **Bloodless / Low-Violence Visuals** | Molotov fire, grenade explosions, weapon hits | **100% Bloodless Holo-Sport VFX.** Eliminations trigger clean holographic dissolves (`Holo-Shatter`, `Pixel Burst`, `Solar Nova`, `Prism Ring`). Molotov -> `Solar-Pool` holo-thermal grid; Grenade -> `Pulse-Orb` kinetic impulse sphere; Knife -> `Shade-Blade` photonic edge. |
| **Mobile Balance & Fair Queue** | #1 community complaint: Mobile Auto-Shoot + Aim Assist instant Sniper headshots in PC lobbies | **`allowMobileAutoShoot = false`** strictly on **Rail-X50 (Sniper)** and all **4 Melee** weapons, PLUS explicit **Device Queue Filter** (`PC` / `Mobile` / `Crossplay`) in Settings & Matchmaking! |
| **Bilingual Localization** | English-primary | **100% VI + EN dictionary parity** across all 16 weapons, 5 maps, skins, wraps, shop, events, tasks, and HUD settings. |

---

## 4. LOCKED 16 Flagship Weapons (`WeaponConfig.luau` + `assets/weapons/*.glb`)

> All 9 existing RISEVALS weapon IDs are preserved 100%; 7 new IDs are locked below for full 4×4 slot symmetry.

| # | Slot | Locked ID | RISEVALS Name (EN / VI) | RIVALS Wiki Equivalent | FireMode / Ability | Wiki Keys -> RISEVALS Keys | Core Wiki Stats (Exact) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | Primary | `akv_pulse` | **AK-V Pulse** / **AK-V Xung** | Assault Rifle (Std) | `Auto` / `None` | `0` -> **`0`** (Starter) | `12→6` dmg (`15→6` HS), `0.10s` CD, `20/100`, `1.56s` reload, `50→150` dropoff |
| 2 | Primary | `burst_vx` | **Burst-VX** / **Liên Thanh VX** | Burst Rifle (Std) | `Burst` (3-rd) / `None` | `25` -> **`25`** | `20→10` ×3 (`25→10` HS), `0.08s` burst / `0.60s` CD, `12/60`, `1.60s` reload, `60→200` dropoff |
| 3 | Primary | `breach_12` | **Breach-12** / **Đột Kích 12** | Shotgun (Std) | `Shotgun` (10 pellets) / `None` | `20` -> **`20`** | `8×10→4.5×10` (`12×10` HS), `0.70s` CD, `7/35`, segmented reload, `10→40` dropoff |
| 4 | Primary | `rail_x50` | **Rail-X50** / **Xạ Tiễn X50** | Sniper (Std) | `Semi` (Scoped, **No Mobile AutoShoot**) | `75` -> **`75`** | `50` body / `150` HS (`3.0x`), `1.50s` CD, `4/12`, `1.80s` / `2.13s` empty reload |
| 5 | Secondary | `volt_19` | **Volt-19** / **Lục Volt-19** | Handgun (Std) | `Semi` / `None` | `0` -> **`0`** (Starter) | `12→6` dmg (`15→6` HS), `0.13s` CD, `13/91`, `1.06s` reload, `0.20s` equip, `50→100` dropoff |
| 6 | Secondary | `uzi_flux` | **Uzi-Flux** / **Tiểu Liên Flux** | Uzi (Std) | `Auto` / `None` | `20` -> **`20`** | `8→4` dmg (`10→4` HS), `0.07s` CD, `27/108`, `1.50s` reload, `50→100` dropoff |
| 7 | Secondary | `apex_revolver` | **Apex-6** / **Ổ Xoay Apex-6** | Revolver (Std) | `Semi` / `FanShot` (`0.15s`) | `25` -> **`25`** | `30→15` dmg (`40→15` HS), `0.40s` CD, `6/36`, `1.80s` / `1.16s` empty reload, `75→150` dropoff |
| 8 | Secondary | `ion_beam` | **Ion-Beam** / **Tia Ion** | Energy Pistols (Prime) + Exogun shield-pierce | `Beam` (`∞` ammo) / `PlasmaPierce` | `400` -> **`95`** | Exact `70 DPS` / `87.5 HS DPS` (`2.1/0.03s` Wiki -> `4.2/0.06s` net-clean tick), `∞` ammo, pierces Shield |
| 9 | Melee | `aero_katana` | **Aero-Katana** / **Kiếm Aero** | Katana (Std) | `Melee` / `Deflect` (`1.0s` / `4.0s` CD) | `45` -> **`0`** (Starter) | `45` dmg, `0.70s` CD, reflects ballistics (`1.00s` window, `4.00s` CD), bypassed by AoE/Solar/Plasma |
| 10 | Melee | `vortex_scythe` | **Vortex-Scythe** / **Lưỡi Hái Xoáy** | Scythe (Std) | `Melee` / `Dash` (`4.0s` CD) | `40` -> **`40`** | `35` dmg, `0.70s` CD, omni-directional air/ground dash (`4.00s` CD) |
| 11 | Melee | `shade_dagger` | **Shade-Blade** / **Đoản Đao Ảnh** | Knife (Std) | `Melee` / `Backstab` (`150` rear!) | `20` -> **`20`** | `40` slash (`0.60s`), `150` heavy backstab (`1.25s` CD, instant KO on 150 HP), `+10%` move speed |
| 12 | Melee | `aegis_shield` | **Aegis-Shield** / **Khiên Aegis** | Riot Shield (Std) | `Melee` / `FrontShield` (`500` HP) | `45` -> **`45`** | `25` bash (`0.70s`), `64` knockback, `500` shield HP, front block (passive rear when stowed), `-10%` speed |
| 13 | Utility | `pulse_orb` | **Pulse-Orb** / **Cầu Xung Kích** | Grenade (Std) | `Throwable` / `ImpulseFrag` | `0` -> **`0`** (Starter) | `75` blast dmg (`16` stud radius), `2.00s` cookable fuse, `30s` CD (or 2/round), enables Grenade Boost |
| 14 | Utility | `prism_smoke` | **Prism-Smoke** / **Khói Lăng Kính** | Smoke Grenade (Std) | `Throwable` / `SmokeScreen` | `10` -> **`10`** | `3` charges, `24` stud radius, `15.00s` duration, blocks sight & **extinguishes Solar-Pool** |
| 15 | Utility | `solar_pool` | **Solar-Pool** / **Vùng Quang Nhiệt** | Molotov (Std) | `Throwable` / `SolarZone` | `25` -> **`25`** | `10` splash + `25 DPS` + `25` afterburn, `16` stud radius, `7.00s` lifetime, pierces Shield/Deflect |
| 16 | Utility | `grapple_hook` | **Grapple-Hook** / **Móc Kéo Xung** | Grappler (Contraband) | `Throwable` / `GrappleHook` | `575` -> **`120`** | `100` stud range, `128` hook speed, `100` pull speed, `8.0s` CD (`1.0s` miss), `0.8s` enemy stun, `+1` double-jump |

---

## 5. LOCKED 5 Flagship Symmetrical Maps (`MapRegistry.luau` + `WorldBuilder.luau`)

> All 3 existing RISEVALS map IDs are preserved 100%; 2 iconic maps (`harbor_docks`, `cross_plaza`) complete the flagship 5-map competitive pool.

| # | Locked ID | RISEVALS Name (EN / VI) | RIVALS Wiki Equivalent | Style | Difficulty | Dimensions (X × Z studs) | World Offset | Signature Features |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `sky_court` | **Sky Court** / **Đấu Trường Mây** | **Arena** | `Balanced` | Easy | `140 × 180` | `{0, 120, 420}` | Clean mirrored grid court, twin side slide-ramps (Ramp Super Jump), sunken center cover blocks |
| 2 | `neon_blocks` | **Neon Blocks** / **Mê Cung Neon** | **Playground** + **Backrooms** | `CQB` | Medium | `120 × 136` | `{340, 120, 420}` | Mirrored CQB partition maze, 2 corner box rooms, scattered bouncy **JumpPad** tire-stacks to climb walls |
| 3 | `vista_bridge` | **Vista Bridge** / **Cầu Tầm Nhìn** | **Bridge** (Seoul) | `LongRange` | Easy | `110 × 240` | `{-340, 120, 420}` | Narrow mirrored overpass, central climbable **Transit Shuttle**, roadside pillars/jersey barriers, OOB ceiling |
| 4 | `harbor_docks` | **Harbor Docks** / **Bến Cảng Đêm** | **Docks** | `Vertical` | Medium | `180 × 220` | `{0, 120, 760}` | Maritime platform over hazard water, **4 climbable 2-story buildings** with window sightlines, center crates & **Energy Canisters** (50 HP -> 75 AoE) |
| 5 | `cross_plaza` | **Cross Plaza** / **Giao Lộ Cổ Điển** | **Crossroads** | `Mobility` | Medium | `200 × 200` | `{340, 120, 760}` | Classic 4-quadrant vertical arena, central sky-bridges & tower overlook, corner **JumpPads**, slide-ramp flanks |

---

## 6. Official Source Provenance (All 9 Required Wiki Pages Verified)

1. `https://robloxrivals.fandom.com/wiki/Roblox_Rivals_Wiki` (verified via Fandom MediaWiki API)
2. `https://robloxrivals.fandom.com/wiki/Weapons` (+ all 56 individual weapon pages verified)
3. `https://robloxrivals.fandom.com/wiki/Skins` (447 skins across 5+ tiers verified)
4. `https://robloxrivals.fandom.com/wiki/Wraps` (372 wraps across 6 tiers verified)
5. `https://robloxrivals.fandom.com/wiki/Shop` (all 7 sections, Daily 00:00 GMT rotation, bundles, Daily Login Bonus verified)
6. `https://robloxrivals.fandom.com/wiki/Currencies` (Keys, Skin Tickets, Glory, Candy, Crystals, Pearls, retired Unlock Token verified)
7. `https://robloxrivals.fandom.com/wiki/Maps` (+ Arena, Playground, Backrooms, Bridge, Docks, Crossroads pages verified)
8. `https://robloxrivals.fandom.com/wiki/Events` (all 11 seasonal events + 21 Gamemodes verified)
9. `https://robloxrivals.fandom.com/wiki/Tasks` (+ Contracts & Map Contracts verified)
