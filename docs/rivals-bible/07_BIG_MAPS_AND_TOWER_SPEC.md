# RISEVALS — Wave 5 Spec: 7 Big Maps, 2 Experimental Maps & Co-Op PvE Holo-Tower (29 Total Arenas)

> **Expansion Milestone:** Brings RISEVALS to **29 total playable arenas** (`18` Regular + `7` Big Maps + `2` Experimental + `1` Spleef LTM + `1` Co-Op PvE Holo-Tower) with mathematically verified **0 AABB overlaps** across all 29 arenas and the Central Lobby (`>= 100` stud edge-to-edge clearance).

> **VNG & Global Safety:** 100% bloodless Holo-Sport constructs (Holo-Monoliths replacing graveyard themes, Holo-Bots replacing zombies/gargoyles, `hasPaidRandomItems = false`).

---

## 1. Locked 10 New Arenas (Non-Overlapping Coordinates at `Z = 2000..2900`)

| # | Category | Builder Module | Locked ID | Name (EN / VI) | RIVALS Wiki | Diff | World Offset `(X, Y, Z)` | Size `(X×Z)` | Required Tags & Architectural Features |
| :-: | :--- | :--- | :--- | :--- | :--- | :-: | :--- | :-: | :--- |
| 20 | **Big** | `MapsBigAndExp` | `big_sky_court` | **Big Sky Court** / Đại Đấu Trường Mây | Big Arena | Easy | `{-920, 120, 2000}` | `240×280` | `SlideRamp`, `JumpPad`, `ArenaBarrier`, `ArenaLight` — expanded_mirrored_grid, 4_flank_slide_ramps, elevated_side_catwalks, dual_mid_cover_decks, 2_jump_pads |
| 21 | **Big** | `MapsBigAndExp` | `big_neon_blocks` | **Big Neon Blocks** / Đại Mê Cung Neon | Big Backrooms | Easy | `{-460, 120, 2000}` | `240×260` | `JumpPad`, `ArenaBarrier`, `ArenaLight` — 5_lane_mirrored_cqb_maze, 4_corner_ambush_rooms, 6_jump_pads, elevated_partition_walkways |
| 22 | **Big** | `MapsBigAndExp` | `big_cross_plaza` | **Big Cross Plaza** / Đại Giao Lộ Cổ Điển | Big Crossroads | Medium | `{0, 120, 2000}` | `280×280` | `JumpPad`, `SlideRamp`, `ArenaBarrier`, `ArenaLight` — 4_mega_quadrants, dual_sky_bridge_rings, central_2_tier_citadel, 8_jump_pads, 4_diagonal_slide_ramps |
| 23 | **Big** | `MapsBigAndExp` | `big_mono_spire` | **Big Mono Spire** / Đại Tháp Đơn Sắc | Big Graveyard (VNG-Safe Holo Monolith) | Medium | `{460, 120, 2000}` | `260×280` | `SlideRamp`, `ArenaBarrier`, `ArenaLight` — grand_2_story_holo_pavilion, underpass_transit_tunnel, twin_obelisk_courtyards, flank_slide_ramps |
| 24 | **Big** | `MapsBigAndExp` | `big_magma_onyx` | **Big Magma Onyx** / Đại Đấu Trường Hắc Diện | Big Onyx | Hard | `{920, 120, 2000}` | `260×280` | `BounceLava`, `JumpPad`, `ArenaBarrier`, `ArenaLight` — multi_pillar_obsidian_cluster, high_tension_steel_catwalks, 4_jump_pads, bouncing_holo_magma_10_70_dmg |
| 25 | **Big** | `MapsBigAndExp` | `big_aqua_splash` | **Big Aqua Splash** / Đại Công Viên Nước | Big Splash | Medium | `{-460, 120, 2450}` | `250×270` | `JumpPad`, `SlideRamp`, `ArenaBarrier`, `ArenaLight` — expanded_inflatable_deck, 3_trampoline_jump_pads, 6_flank_slide_ramps, outer_bounce_water_ring |
| 26 | **Big** | `MapsBigAndExp` | `big_rail_station` | **Big Rail Station** / Đại Nhà Ga Biên Giới | Big Station | Medium | `{0, 120, 2450}` | `260×280` | `SlideRamp`, `ExplosiveCanister`, `ArenaBarrier`, `ArenaLight` — triple_maglev_rail_lines, twin_2_story_terminal_concourses, sniper_windows, 4_explosive_canisters |
| 27 | **Experimental** | `MapsBigAndExp` | `spin_factory` | **Spin Factory** / Nhà Máy Tua-Bin | Factory (Experimental) | Easy | `{460, 120, 2450}` | `220×240` | `RotatingPart`, `SlideRamp`, `ArenaBarrier`, `ArenaLight` — central_rotating_holo_turbine, 4_sweeping_turbine_vanes, dual_flank_slide_ramps, industrial_catwalks |
| 28 | **Experimental** | `MapsBigAndExp` | `titan_gate` | **Titan Gate** / Cổng Khổng Lồ | Gate (Experimental) | Easy | `{920, 120, 2450}` | `220×240` | `SlideRamp`, `JumpPad`, `HazardWater`, `ArenaBarrier`, `ArenaLight` — 38_stud_armored_central_blast_gate, high_mid_low_flank_ramps, elevated_sniper_arches, lower_water_channel |
| 29 | **PvE** | `MapHoloTower` | `holo_tower` | **Holo-Tower** / Tháp Holo Co-Op | Zombie / Gargoyle Tower (VNG-Safe Bloodless PvE) | Special | `{0, 120, 2900}` | `220×220` | `BotSpawnPoint`, `JumpPad`, `ArenaBarrier`, `ArenaLight` — multi_tier_circular_tower_deck, 4_coop_player_spawns, 6_bot_portal_gates, 2_luminous_cover_rings, 4_flanking_jump_pads, raised_nexus_boss_pedestal |

### Complete 29-Arena Coordinate & Overlap Proof
- **Total Arenas Verified:** `18` Regular (`Z = 420..1520`) + `1` LTM Spleef (`(720, 120, 1520)`) + `7` Big Maps (`Z = 2000..2450`) + `2` Experimental (`Z = 2450`) + `1` Co-Op PvE Holo-Tower (`(0, 120, 2900)`) + Central Lobby (`(0, 0, 0)`, `260×260`).
- **Minimum Edge-to-Edge Clearance:** **`140.0` studs** (strictly `0` overlaps across all 435 arena pairs!).
- **Big-Map Matchmaking Pool Rule:** `1v1`–`2v2` & `1v1 Bot` vote from **Regular Maps** (`18`); `3v3`–`5v5`, `TDM`, `FFA`, and `Gun Game` prioritize **Big Maps (`7`) + Experimental Maps (`2`)** (with large Regular Maps as overflow); `Spleef` forces `spleef_grid`; `PvE Holo-Tower` forces `holo_tower`.

### Special Arena Mechanical Specs
- **`spin_factory` (`RotatingPart` Tag):** Central Holo-Turbine assembly parts tagged `RotatingPart` carry attributes `PivotCFrame` (`CFrame`) and `AngularSpeed` (`0.65` rad/s). Server/client smoothly rotates turbine vanes around `PivotCFrame` on `Heartbeat` with zero physics jitter; 4-layer dual flank ramps give high-ground counter-angles.
- **`titan_gate`:** Towering `38`-stud central armored blast-gate frame splitting mid-field into high/mid/low flanking ramps, upper sniper arches, and a recessed `HazardWater` floor channel.
- **`holo_tower` + 10th Lobby Pad (`pve_tower`):** Multi-tier circular Holo-Tower arena (`220×220`) with `4` co-op player spawns, `6` enemy portal gates tagged `BotSpawnPoint`, `2` concentric luminous cover rings, `4` flanking `JumpPad`s, and a raised central Nexus Overlord Boss pedestal. Launched from Lobby's 10th physical `DuelPad`: `pve_tower` (`1–4` Players, 5s countdown or instant solo start!).

---

## 2. 10-Wave Co-Op PvE Holo-Tower Balance & Boss Spec (`TowerService.luau` + `TowerHUD.luau`)

### Enemy Archetypes (100% Bloodless Holo-Bots)
| Enemy ID | Name (EN / VI) | Max HP | WalkSpeed | Damage | Range | Special Behavior |
| :--- | :--- | :-: | :-: | :-: | :-: | :--- |
| `holo_scout` | **Holo-Scout** / Trinh Sát Holo | `80` | `20` | `8` | `16` | Fast strafing close-range rusher |
| `holo_marksman` | **Holo-Marksman** / Xạ Thủ Holo | `110` | `15` | `10` | `75` | Ranged 3-round burst |
| `holo_aegis` | **Holo-Aegis** / Vệ Binh Aegis | `240` | `12` | `14` | `22` | Front Shield 40% damage mitigation |
| `mini_boss_warden` | **Holo-Warden** / Thủ Vệ Tháp | `650` | `15` | `22` | `65` | Mini-Boss: Dual burst + Shockwave ring |
| `boss_nexus_overlord` | **Nexus Overlord** / Chúa Tể Nexus | `1500` | `14` | `28` | `90` | Boss: Sweeping Laser (18/tick) + Tri-Nova Orbs (28 AoE), 1.1s telegraph |

### 10-Wave Escalation & Rewards Table
| Wave | Scouts | Marksmen | Aegis | Boss | Keys | Coins | Event Tokens |
| :-: | :-: | :-: | :-: | :--- | :-: | :-: | :-: |
| **Wave 1** | 4 | 0 | 0 | — | +1 | +25 | +30 |
| **Wave 2** | 4 | 2 | 0 | — | +1 | +30 | +35 |
| **Wave 3** | 4 | 3 | 1 | — | +2 | +35 | +40 |
| **Wave 4** | 5 | 4 | 2 | — | +2 | +40 | +45 |
| **Wave 5** | 3 | 2 | 0 | **`mini_boss_warden`** | +3 | +50 | +60 |
| **Wave 6** | 6 | 4 | 3 | — | +2 | +40 | +50 |
| **Wave 7** | 6 | 5 | 3 | — | +2 | +45 | +55 |
| **Wave 8** | 7 | 5 | 4 | — | +2 | +45 | +60 |
| **Wave 9** | 8 | 6 | 4 | — | +2 | +50 | +65 |
| **Wave 10** | 4 | 0 | 2 | **`boss_nexus_overlord`** | +2 (+12 Clear) | +60 | +80 |

- **Full 10-Wave Clear Total:** **`+31 Keys`** (incl. `+12` Clear Bonus), **`+420 Coins`**, **`+520 Event Tokens`** + persistent `towerBestWave` stored in `DataService`!
- **Co-Op Downed & Revive Rules:** Downed players project a glowing Holo-Beacon (`25s` timer in multi-player; instant fail if all players are downed). Standing within `8.0` studs for `2.5s` revives the teammate at `75 HP` (strict server distance & duration check). Between waves (`4.0s` intermission), all living players recharge to `150 HP` + full ammo.
- **All 55 Weapons Compatible:** `CombatService` routes hitscan/projectile/melee/AoE damage cleanly onto Tower Bots & Boss with headshots, floating 3D damage numbers, and bloodless Finishers!

