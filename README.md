# RISEVALS

Competitive first-person Holo-Sport arena duel game built for Roblox in pure `--!strict` Luau with Rojo, Lune headless tests, and custom multi-material 3D weapon assets.

![RISEVALS 16-Weapon Lineup](assets/previews/weapons_lineup.png)

![RISEVALS Flagship Detail Sheet](assets/previews/weapons_flagship_sheet.png)

## Table of Contents

- [Overview](#overview)
- [Weapons & Maps](#weapons--maps)
- [Compliance & Fair Play](#compliance--fair-play)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Usage](#usage)
- [Configuration](#configuration)
- [Documentation](#documentation)
- [Project Structure](#project-structure)
- [Contributing](#contributing)
- [License](#license)

## Overview

RISEVALS implements a First-to-5 competitive arena loop (1v1, 2v2, 3v3, Practice Bot Duel, and Limited-Time Modes) with 150 HP duel rules, a 4-slot weapon loadout (Primary, Secondary, Melee, Utility), movement tech (slide, slide-jump, ramp boost, jump pads, dash, grapple, grenade boost), and server-authoritative hit validation with 250 ms clamped lag rewind.

All 22 Luau source modules under `src/` use `--!strict` mode with zero legacy `wait()`/`spawn()`/`delay()` calls and pass static type analysis via `luau-lsp` plus automated tests via `lune`.

## Weapons & Maps

### 16 Flagship Weapons (4x4 Loadout Symmetry)

| Slot | ID | Name (EN / VI) | Mode / Ability | Keys |
| :--- | :--- | :--- | :--- | :---: |
| Primary | `akv_pulse` | AK-V Pulse / AK-V Xung | Auto Rifle | 0 |
| Primary | `burst_vx` | Burst-VX / Liên Thanh VX | 3-Round Burst | 25 |
| Primary | `breach_12` | Breach-12 / Đột Kích 12 | 10-Pellet Shotgun | 20 |
| Primary | `rail_x50` | Rail-X50 / Xạ Tiễn X50 | Scoped Sniper (3.0x HS, no Mobile Auto-Shoot) | 75 |
| Secondary | `volt_19` | Volt-19 / Lục Volt-19 | Semi Sidearm (fast draw) | 0 |
| Secondary | `uzi_flux` | Uzi-Flux / Tiểu Liên Flux | Auto SMG | 20 |
| Secondary | `apex_revolver` | Apex-6 / Ổ Xoay Apex-6 | Semi + FanShot | 25 |
| Secondary | `ion_beam` | Ion-Beam / Tia Ion | Continuous Beam (pierces Shield/Deflect) | 95 |
| Melee | `aero_katana` | Aero-Katana / Kiếm Aero | Slash + Deflect (1.0s reflect) | 0 |
| Melee | `vortex_scythe` | Vortex-Scythe / Lưỡi Hái Xoáy | Slash + Omni-Directional Dash | 40 |
| Melee | `shade_dagger` | Shade-Blade / Đoản Đao Ảnh | Slash + 150 Rear Backstab (+10% speed) | 20 |
| Melee | `aegis_shield` | Aegis-Shield / Khiên Aegis | Bash + 500 HP Front Shield (passive rear) | 45 |
| Utility | `pulse_orb` | Pulse-Orb / Cầu Xung Kích | Cookable Impulse Frag + Grenade Boost | 0 |
| Utility | `prism_smoke` | Prism-Smoke / Khói Lăng Kính | 3x Smoke Screen (extinguishes Solar-Pool) | 10 |
| Utility | `solar_pool` | Solar-Pool / Vùng Quang Nhiệt | Area Denial Thermal Grid (pierces Shield) | 25 |
| Utility | `grapple_hook` | Grapple-Hook / Móc Kéo Xung | Wall Zip / Enemy Pull + 0.8s Stun + Double-Jump | 120 |

### 5 Symmetrical Arena Maps + Lobby

| ID | Name (EN / VI) | Style | Size (X x Z studs) | Signature Mechanics |
| :--- | :--- | :--- | :---: | :--- |
| `sky_court` | Sky Court / Đấu Trường Mây | Balanced | 140 x 180 | Mirrored court, twin side Slide Ramps, sunken center cover |
| `neon_blocks` | Neon Blocks / Mê Cung Neon | CQB | 120 x 136 | Partition maze, corner box rooms, 4 Jump Pads |
| `vista_bridge` | Vista Bridge / Cầu Tầm Nhìn | LongRange | 110 x 240 | Narrow overpass, central climbable transit shuttle, jersey barriers |
| `harbor_docks` | Harbor Docks / Bến Cảng Đêm | Vertical | 180 x 220 | 4 two-story warehouses, 4 Explosive Canisters, hazard water floor |
| `cross_plaza` | Cross Plaza / Giao Lộ Cổ Điển | Mobility | 200 x 200 | 4 elevated quadrants, central sky-bridges & tower, Jump Pads & Slide Ramps |

### Cosmetics, Modes & Progression

- **Cosmetics:** 8 Skins, 12 Universal Wraps (Coins, Win Streak, and Mastery unlocks), 4 Bloodless Finishers (`holo_shatter`, `pixel_burst`, `solar_nova`, `prism_ring`), and a deterministic UTC daily rotating direct-purchase shop.
- **Events & LTMs:** Standard Duel, Gun Game (14-tier weapon ladder), Shield Surge, and Double Keys.
- **Tasks & Mastery:** 8 Beginner Tasks, 3 Daily Tasks, 3 Weekly Contracts, and 5 Weapon Mastery milestones.

## Compliance & Fair Play

RISEVALS is designed to meet both Roblox Global and Roblox VNG (Vietnam) policy requirements:

- **Zero Paid Random Items (`hasPaidRandomItems = false`):** No paid lootboxes, crates, capsules, or prize wheels. All shop cosmetics are transparent direct purchases using earned Coins or Keys.
- **Zero Pay-to-Win:** All 16 weapons unlock exclusively via Keys earned through gameplay and tasks.
- **Bloodless Holo-Sport Visuals (`bloodlessHoloSport = true`):** Eliminations resolve into clean holographic particle dissolves without blood or gore.
- **Balanced Input & Queue Separation:** Mobile Auto-Shoot is strictly disabled on `rail_x50` (Sniper) and all Melee/Utility weapons, alongside explicit PC / Mobile / Crossplay queue filtering.
- **Full Localization Parity:** Complete Vietnamese (`vi`) and English (`en`) UI string coverage verified in automated tests.

## Architecture

- **Pure `--!strict` Service/Controller Bootstrapper:** Single server entrypoint (`src/server/init.server.luau`) and single client entrypoint (`src/client/init.client.luau`) statically `require` typed Service and Controller modules with two-phase `Init()` -> `Start()` initialization.
- **Server Authority & Security:** Every `RemoteEvent` handler validates `unknown` inputs, guards against `NaN`/`Inf` numbers and vectors, enforces per-player rate limits, and computes hit/damage outcomes server-side.
- **Data Persistence:** Hardened session-locked DataStore v2 (`src/server/DataService.luau`) with lock-conflict detection, stale-lock recovery, 60-second periodic autosaves, and parallel `game:BindToClose` shutdown draining.

## Prerequisites

- [Rokit](https://github.com/rojo-rbx/rokit) `1.2.0+` (manages pinned versions in `rokit.toml`):
  - `rojo` `7.7.1`
  - `lune` `0.11.1`
  - `luau-lsp` `1.70.1`
  - `wally` `0.3.2`
  - `selene` `0.32.0`
- [Roblox Studio](https://create.roblox.com/) with the Rojo `7.7.1` Studio plugin (or open `risevals.rbxlx` directly)
- Optional: Node.js / npm (convenience wrappers in `package.json`)
- Optional: Blender `4.0+` / `5.x` (only needed to regenerate `.glb` weapon meshes and studio preview renders from `scripts/build_weapons_blender.py`)

## Installation

```bash
git clone https://github.com/broamstuck-cybr/Roblox-RISEVAlS.git
cd Roblox-RISEVAlS

# Install pinned Roblox CLI tools from rokit.toml
export PATH="$HOME/.rokit/bin:$PATH"
rokit install
```

To enable offline strict type checking with `luau-lsp`, download the Roblox global type definitions once into your Rokit cache:

```bash
mkdir -p "$HOME/.rokit/cache"
curl -fsSL https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau \
  -o "$HOME/.rokit/cache/globalTypes.d.luau"
```

## Usage

### Open Directly in Roblox Studio

Open `risevals.rbxlx` in Roblox Studio and press **Play** (or **Local Server** for 2-player duel testing).

### Live Sync with Rojo

```bash
# Terminal: start live Rojo sync server
npm run serve
# or: PATH="$HOME/.rokit/bin:$PATH" rojo serve default.project.json
```

Connect the Rojo plugin in Roblox Studio to `localhost:34872`.

### Build, Typecheck & Run Tests

```bash
# Run headless Lune test suite (16 weapons, 5 maps, cosmetics, math, VI/EN parity, static strict checks)
npm test

# Generate Rojo sourcemap and run strict Luau type analysis
npm run typecheck

# Rebuild risevals.rbxlx place file
npm run build
```

### Rebuild 3D Weapon Assets (Optional, Blender)

```bash
blender --background --python scripts/build_weapons_blender.py
```

This regenerates all 16 multi-material `.glb` files in `assets/weapons/` (each under 4,000 triangles) and Cycles preview renders in `assets/previews/`. See [`assets/IMPORT_GUIDE.md`](assets/IMPORT_GUIDE.md) for Roblox Studio mesh import steps.

## Configuration

| File / Variable | Description | Default |
| :--- | :--- | :--- |
| `rokit.toml` | Pinned versions of `rojo`, `lune`, `luau-lsp`, `wally`, `selene` | Managed by Rokit |
| `default.project.json` | Rojo DataModel mount (`Shared`, `Server`, `Client`) and `Future` lighting properties | `RISEVALS` |
| `src/shared/GameConfig.luau` | Schema version (`2`), match rules, compliance flags (`hasPaidRandomItems = false`), default settings | Built-in |
| `PATH` (`$HOME/.rokit/bin`) | Required on `PATH` for `rojo`, `lune`, `luau-lsp`, `wally`, and `selene` | `$HOME/.rokit/bin` |
| `$HOME/.rokit/cache/globalTypes.d.luau` | Cached Roblox API definitions used by `npm run typecheck` | Local cache |

## Documentation

- [`docs/ROBLOX_TOOLING_AND_PLUGINS.md`](docs/ROBLOX_TOOLING_AND_PLUGINS.md) — Toolchain setup, strict Luau architecture, ProfileStore integration guide, and Roblox Studio plugin checklist.
- [`docs/rivals-bible/00_MASTER_INDEX.md`](docs/rivals-bible/00_MASTER_INDEX.md) — Complete game specification covering weapons, skins/wraps/shop, maps/events/tasks, and machine-readable `wiki_data.json`.
- [`assets/IMPORT_GUIDE.md`](assets/IMPORT_GUIDE.md) — Triangle budgets, pivot orientation (`-Z` forward / `+Y` up), and Roblox Studio `.glb` import instructions.

## Project Structure

```text
.
├── assets/
│   ├── IMPORT_GUIDE.md
│   ├── previews/                # Cycles render previews (lineup & flagship sheets)
│   └── weapons/                 # 16 multi-material .glb weapon models
├── docs/
│   ├── ROBLOX_TOOLING_AND_PLUGINS.md
│   └── rivals-bible/            # Design specs and wiki_data.json
├── scripts/
│   └── build_weapons_blender.py # Parametric Blender weapon & preview generator
├── src/
│   ├── client/                  # Client bootstrapper & 4 Controllers (HUD, Movement, Viewmodel, Weapon)
│   ├── server/                  # Server bootstrapper & 6 Services (Combat, Data, Match, Rollback, Shop, World)
│   └── shared/                  # Configs, CombatMath, Localization, Remotes, AudioFX, WeaponModels
├── tests/
│   └── run_tests.luau           # Headless Lune verification suite
├── default.project.json
├── package.json
├── risevals.rbxlx               # Pre-built Roblox Studio XML place file
├── rokit.toml
├── .gitignore
├── LICENSE
└── README.md
```

## Contributing

1. Fork the repository and create a feature branch from `main`.
2. Follow `--!strict` Luau typing, `task.*` scheduling, and server-authoritative RemoteEvent validation rules documented in [`docs/ROBLOX_TOOLING_AND_PLUGINS.md`](docs/ROBLOX_TOOLING_AND_PLUGINS.md).
3. Run `npm run typecheck`, `npm test`, and `npm run build` before opening a pull request.

## License

This project is licensed under the [MIT License](LICENSE).
