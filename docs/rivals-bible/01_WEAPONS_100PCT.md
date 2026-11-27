# RISEVALS — 100% Official RIVALS Weapons Catalog & 16 Flagship Specs

> Extracted directly from `https://robloxrivals.fandom.com/wiki/Weapons` and all **56 individual official weapon pages** via Fandom MediaWiki API.

> **Standard Player Health:** `150 HP` in all Competitive Duels (1v1–5v5, Ranked); `100 HP` in Arcade TDM/FFA.

## 1. Locked 16 Flagship RISEVALS Weapons (Exact Wiki Stats -> Luau Config)

All **9 existing RISEVALS IDs** are preserved; **7 new IDs** complete full 4×4 slot balance (**4 Primary, 4 Secondary, 4 Melee, 4 Utility**). Zero Pay-to-Win: every weapon unlocks via free **Keys**.

| ID | Slot | Name (EN) | RIVALS Wiki | Keys (Wiki/RS) | Dmg (Body/Min) | HS Mult | Fire CD | Mag/Res | Reload (Tac/Emp) | Dropoff | Ability / Special |
| :--- | :--- | :--- | :--- | :-: | :--- | :-: | :-: | :-: | :-: | :-: | :--- |
| `akv_pulse` | Primary | **AK-V Pulse** | Assault Rifle | 0 / **0** | 12→6 | 1.25x | 0.10s | 20/100 | 1.56s | 50→150 | `None` |
| `burst_vx` | Primary | **Burst-VX** | Burst Rifle | 25 / **25** | 20→10 | 1.25x | 0.60s | 12/60 | 1.60s | 60→200 | `None` |
| `breach_12` | Primary | **Breach-12** | Shotgun | 20 / **20** | 8.0×10→4.5×10 | 1.50x | 0.70s | 7/35 | 1.65s / 1.85s | 10→40 | `None` |
| `rail_x50` | Primary | **Rail-X50** | Sniper | 75 / **75** | 50 | 3.00x | 1.50s | 4/12 | 1.80s / 2.13s | None | `Scope` |
| `volt_19` | Secondary | **Volt-19** | Handgun | 0 / **0** | 12→6 | 1.25x | 0.13s | 13/91 | 1.06s | 50→100 | `None` |
| `uzi_flux` | Secondary | **Uzi-Flux** | Uzi | 20 / **20** | 8→4 | 1.25x | 0.07s | 27/108 | 1.50s | 50→100 | `None` |
| `apex_revolver` | Secondary | **Apex-6** | Revolver | 25 / **25** | 30→15 | 1.33x | 0.40s | 6/36 | 1.80s / 1.16s | 75→150 | `FanShot` |
| `ion_beam` | Secondary | **Ion-Beam** | Energy Pistols (+ Exogun plasma shield-pierce) | 400 / **95** | 4.2 | 1.25x | 0.06s | ∞ | — | None | `PlasmaPierce` |
| `aero_katana` | Melee | **Aero-Katana** | Katana | 45 / **0** | 45 | 1.00x | 0.70s | — | — | None | `Deflect` |
| `vortex_scythe` | Melee | **Vortex-Scythe** | Scythe | 40 / **40** | 35 | 1.00x | 0.70s | — | — | None | `Dash` |
| `shade_dagger` | Melee | **Shade-Blade** | Knife | 20 / **20** | 40 | 1.00x | 0.60s | — | — | None | `Backstab` |
| `aegis_shield` | Melee | **Aegis-Shield** | Riot Shield | 45 / **45** | 25 | 1.00x | 0.70s | — | — | None | `FrontShield` |
| `pulse_orb` | Utility | **Pulse-Orb** | Grenade | 0 / **0** | 75→15 | 1.00x | 0.80s | 2/2 | — | 4→16 | `ImpulseFrag` |
| `prism_smoke` | Utility | **Prism-Smoke** | Smoke Grenade | 10 / **10** | 1→0 | 2.00x | 0.50s | 3/3 | — | 0→24 | `SmokeScreen` |
| `solar_pool` | Utility | **Solar-Pool** | Molotov | 25 / **25** | 25→10 | 1.00x | 0.80s | 1/1 | — | 0→16 | `SolarZone` |
| `grapple_hook` | Utility | **Grapple-Hook** | Grappler | 575 / **120** | 0 | 1.00x | 0.50s | — | — | None | `GrappleHook` |

### Detailed Mechanical Notes for Each Locked Weapon

- **`akv_pulse` (AK-V Pulse / AK-V Xung — *Assault Rifle*):** Balanced full-auto flagship rifle (600 RPM). Zero ADS spread (`0.0°`), linear falloff 12->6 across 50->150 studs, 15->6 headshot. Starter primary (0 Keys). (`allowMobileAutoShoot=true`)
- **`burst_vx` (Burst-VX / Liên Thanh VX — *Burst Rifle*):** 3-round precision burst (`0.08s` between shots, `0.60s` cycle cooldown). Up to 60 body / 75 headshot per burst! 4 bursts per 12-round mag. Rewards hit-and-run peek shooting. (`allowMobileAutoShoot=true`)
- **`breach_12` (Breach-12 / Đột Kích 12 — *Shotgun*):** 10 pellets per blast: 80 body / 120 headshot max within 10 studs, tapering to 45 body at 40+ studs. 7/35 shell pool with segmented shell-by-shell reload feel. Devastating on Neon Blocks & Bridge. (`allowMobileAutoShoot=true`)
- **`rail_x50` (Rail-X50 / Xạ Tiễn X50 — *Sniper*):** High-skill rail sniper: 50 body / 150 headshot (3.0x = instant elimination on 150 HP!), zero damage dropoff, 0.0° scoped accuracy vs 15.0° hip spread, faster tactical reload (1.80s vs 2.13s empty). Mobile Auto-Shoot STRICTLY DISABLED. (`allowMobileAutoShoot=false`)
- **`volt_19` (Volt-19 / Lục Volt-19 — *Handgun*):** Ultra-fast 0.20s equip draw time! Crisp 0.5° semi-auto sidearm (12->6 body, 15->6 HS), 13/91 ammo, fast 1.06s reload. Starter secondary (0 Keys). (`allowMobileAutoShoot=true`)
- **`uzi_flux` (Uzi-Flux / Tiểu Liên Flux — *Uzi*):** High-RPM full-auto machine pistol (0.07s = ~857 RPM, 114 DPS close-range!). 27/108 ammo, 1.50s reload. Ideal close-range finisher paired with Rail-X50. (`allowMobileAutoShoot=true`)
- **`apex_revolver` (Apex-6 / Ổ Xoay Apex-6 — *Revolver*):** Heavy precision 6-shooter (30->15 body, 40->15 HS, 75->150 dropoff). RMB/Q triggers Fan-the-Hammer (rapid 0.15s fire interval unloading remaining chamber, cancelable by reload/swap). Empty speedloader reload (1.16s) beats partial reload (1.80s) per Wiki! (`allowMobileAutoShoot=true`)
- **`ion_beam` (Ion-Beam / Tia Ion — *Energy Pistols (+ Exogun plasma shield-pierce)*):** Infinite-ammo continuous laser-plasma sidearm! Exact Energy Pistols DPS (70.0 body DPS / 87.5 headshot DPS; Wiki 2.1/0.03s mapped to clean 4.2/0.06s tick for low-latency networking). Zero reload downtime + pierces Aegis-Shield & Katana Deflect (Exogun plasma counter-play trait). (`allowMobileAutoShoot=true`)
- **`aero_katana` (Aero-Katana / Kiếm Aero — *Katana*):** Starter Holo-Sport katana (0 Keys in RISEVALS; 45 Keys in Wiki). 45 slash damage (`0.70s` CD). Q/RMB activates Deflect (`1.00s` active window, `4.00s` CD) reflecting ballistic bullets back at shooter for full damage! Bypassed by Pulse-Orb AoE, Solar-Pool, Ion-Beam & melee. (`allowMobileAutoShoot=false`)
- **`vortex_scythe` (Vortex-Scythe / Lưỡi Hái Xoáy — *Scythe*):** S-Tier mobility melee (40 Keys). 35 slash damage (`0.70s` CD). Q/RMB performs Omni-Directional Dash (`4.00s` CD) along camera look vector—scaling Bridge bus, Docks roofs, and dodging sniper shots! (`allowMobileAutoShoot=false`)
- **`shade_dagger` (Shade-Blade / Đoản Đao Ảnh — *Knife*):** Fastest draw (`0.45s`) & `+10%` sprint speed melee (20 Keys). Standard slash = 40 dmg (`0.60s`). Q/RMB Heavy Backstab (`1.25s` CD, reach `9.5` studs) deals **150 damage** (instant KO on 150 HP!) when striking target's rear arc (dot > 0.35), else 40 dmg. Synergizes with Grapple-Hook 'Fast Kill' tech. (`allowMobileAutoShoot=false`)
- **`aegis_shield` (Aegis-Shield / Khiên Aegis — *Riot Shield*):** Directional Holo-Barrier (`500` shield HP, `-10%` speed). Blocks standard ballistic shots from the front arc while held (and passively protects rear when stowed!). Bash deals `25` dmg + `64` knockback. Countered by Pulse-Orb, Solar-Pool, Ion-Beam, and flank Backstab. (`allowMobileAutoShoot=false`)
- **`pulse_orb` (Pulse-Orb / Cầu Xung Kích — *Grenade*):** Starter kinetic impulse sphere (0 Keys). 75 max blast damage (`16` stud radius), `2.00s` cookable fuse (Wiki exact!). Enables signature **Grenade Boosting** (high impulse knockback to launch user across Arena/Docks) and counters Aegis-Shield & Katana Deflect! (`allowMobileAutoShoot=false`)
- **`prism_smoke` (Prism-Smoke / Khói Lăng Kính — *Smoke Grenade*):** Tactical holographic prism fog (`10 Keys`, `3` charges, `24` stud radius, `15.00s` duration). Breaks sniper sightlines, conceals revives/rotations, and **instantly extinguishes active Solar-Pool zones** on contact (Wiki exact counter-play!). (`allowMobileAutoShoot=false`)
- **`solar_pool` (Solar-Pool / Vùng Quang Nhiệt — *Molotov*):** Bloodless VNG-safe Holo-Thermal emitter (25 Keys; Wiki Molotov equivalent). Shatters into a `16`-stud solar-amber energy grid lasting `7.00s`: `10` impact splash + `25 DPS` inside zone + `25` afterburn. Pierces Aegis-Shield & Katana Deflect; extinguished by Prism-Smoke! (`allowMobileAutoShoot=false`)
- **`grapple_hook` (Grapple-Hook / Móc Kéo Xung — *Grappler*):** S-Tier kinetic tether launcher (575 Keys in Wiki -> fair 120 Keys in RISEVALS!). `100`-stud range, `128` hook speed, `100` pull speed, `8.00s` CD (`1.00s` miss CD!). Latches walls to zip onto high ground OR hooks enemies toward you with a `0.80s` micro-stun. Grants `+1` passive double jump while held! (`allowMobileAutoShoot=false`)

### Counter-Play Matrix (Wiki-Verified Rock-Paper-Scissors)
| Defensive Tool | Blocked Attacks | Hard Counters (Bypass!) |
| :--- | :--- | :--- |
| **`aero_katana` (Deflect, 1.0s)** | `akv_pulse`, `burst_vx`, `breach_12`, `rail_x50`, `volt_19`, `uzi_flux`, `apex_revolver` (reflected at 100% damage!) | `pulse_orb` (AoE), `solar_pool` (Thermal), `ion_beam` (Plasma), all Melee swings |
| **`aegis_shield` (500 HP Front/Back)** | All standard ballistic guns from protected arc | `pulse_orb` (AoE), `solar_pool` (Thermal), `ion_beam` (Plasma), `shade_dagger` (rear/angle Backstab) |
| **`solar_pool` (7.0s Hazard Zone)** | Area denial against campers & Aegis-Shield users | `prism_smoke` (instantly extinguishes hazard!), `vortex_scythe` Dash / `grapple_hook` escape |

---

## 2. Complete Official RIVALS Wiki Weapons Catalog (All 55 Weapons + 1 Test Item)

> Directly parsed from all 56 individual weapon pages on `robloxrivals.fandom.com`.

### Primary Weapons (18)

| Weapon | Tier | Wiki Cost | Damage / Effect | Crit / HS | Cooldown | Ammo | Reload | Speed | Dropoff / Range |
| :--- | :--- | :--- | :--- | :--- | :-: | :-: | :-: | :-: | :--- |
| **Distortion** | Contraband | 700 Keys | 7.0x5 | — | 0.40s | 45 | — | Normal | — |
| **Permafrost** | Contraband | 600 Keys ; Prime Bundle (Retired); Contraband Bundle (Retired) | 14 → 7 | 17.5 → 7 | 0.15s | 24/72 | 1.90s | Normal | 40 studs → 80 studs |
| **Energy Rifle** | Prime | 425 Keys; Energy Bundle | 20 | 60 | 0.30s | ∞ (Infinite) | — | Normal | — |
| **Flamethrower** | Prime | 400 Keys; Heavy Duty Bundle | 85 DPS | — | 4.00s | 100/∞ | — | -5% | 26 studs |
| **Grenade Launcher** | Prime | 425 Keys; Heavy Duty Bundle | 45 | 90 | 0.60s | 6/24 | 2.5s | -10% | 14studs |
| **Minigun** | Prime | 450 Keys; Heavy Duty Bundle | 8 → 5 | 10 → 5 | 0.05s | 300 | — | -25% | 50 studs → 150 studs |
| **Paintball Gun** | Prime | 475 Keys; Classic Bundle | 22 | — | 0.15s | 16/48 | 2.40s | -10% | — |
| **Assault Rifle** | Standard | Free (0 Keys) | 12 → 6 | 15 → 6 | 0.10s | 20/100 | 1.56s | -10% | 50 studs → 150 studs |
| **Bow** | Standard | 15 Keys | 30/37.5/45/60 | 60/75/90/120 | 0.25s | 1/30 | 0.19s | +5% | — |
| **Burst Rifle** | Standard | 25 Keys | 20 → 10 | 25 → 10 | 0.60s | 12/60 | 1.60s | -10% | 60 studs → 200 studs |
| **Crossbow** | Standard | 35 Keys | 37.5 | 75 | 1.00s | 1/20 | 1.15s | +5% | — |
| **Gunblade** | Standard | 45Keys | 45 | 55 | 0.75s | 12 | — | Normal | — |
| **RPG** | Standard | 25 Keys; 124 Robux (RPG Bundle) | 50 | 100 | 0.25s | 1/17 | 1.04s | -15% | — |
| **Shotgun** | Standard | 20 Keys | 8x10 → 4.5x10 | 12x10 → 4.5x10 | 0.70s | 7/35 | Segmented | Normal | 10 studs → 40 studs |
| **Wildcat** | Standard | 35 Keys Super Starter Bundle (67R) (retired) | 9 → 6 | 12 → 6 | 0.06s | 30/120 | 0.78 second | +5% | 40 studs → 80 studs |
| **Sniper** | Standard | 75 Keys | 50 | 150 | 1.50s | 4/12 | 1.80s | -20% | — |
| **Scepter** | Contraband | Gamemode Exclusive (RIVALS RNG) | 25 | — | ??? | 30 | — | Normal | — |
| **MISSING WEAPON** | MISSING_COSMETIC | N/A | Utility | — | N/A | — | — | N/A | — |

### Secondary Weapons (12)

| Weapon | Tier | Wiki Cost | Damage / Effect | Crit / HS | Cooldown | Ammo | Reload | Speed | Dropoff / Range |
| :--- | :--- | :--- | :--- | :--- | :-: | :-: | :-: | :-: | :--- |
| **Warper** | Contraband | 650 Keys; Season 1 Bundle (Retired) | Utility | — | 0.25s | — | — | Normal | — |
| **Energy Pistols** | Prime | 400 Keys; Energy Bundle | 2.1 | 2.625 | 0.03s | ∞ (Infinite) | — | Normal | — |
| **Exogun** | Prime | 350 Keys; Exogun Bundle | 10 → 2 | 20 → 4 | 0.28s | 6/28 | 0.65s | Normal | 60 studs → 280 studs |
| **Slingshot** | Prime | 300 Keys; Classic Bundle | 8 | 12 | 0.10s | 99 | — | +10% | — |
| **Daggers** | Standard | 30 Keys | 20 | 40 | 0.60s | 2/60 | 0.15s | +10% | — |
| **Flare Gun** | Standard | 10 Keys | 50 DPS | — | 0.25s | 1/2 | 0.77s | +10% | — |
| **Handgun** | Standard | Free (0 Keys) | 12 → 6 | 15 → 6 | 0.13s | 13/91 | 1.06s | Normal | 50 studs → 100 studs |
| **Revolver** | Standard | 25 Keys | 30 → 15 | 40 → 15 | 0.40s | 6/36 | 1.80s | -5% | 75 studs → 150 studs |
| **Shorty** | Standard | 20 Keys; Starter Bundle | 7.5x10 → 4.5x10 | 11.2x10 → 4.5x10 | 0.12s | 2/18 | 1.70s | Normal | 10 studs → 20 studs |
| **Spray** | Standard | 5 Keys | 8 → 4 | 10 → 4 | 0.50s | 30/90 | 1.30s | +5% | 50 studs → 100 studs |
| **Uzi** | Standard | 20 Keys | 8 → 4 | 10 → 4 | 0.07s | 27/108 | 1.50s | Normal | 50 studs → 100 studs |
| **Glass Cannon** | Contraband | Gamemode Exclusive (RIVALS RNG/Gun Game) | 150 | — | — | 1 | — | Normal | — |

### Melee Weapons (11)

| Weapon | Tier | Wiki Cost | Damage / Effect | Crit / HS | Cooldown | Ammo | Reload | Speed | Dropoff / Range |
| :--- | :--- | :--- | :--- | :--- | :-: | :-: | :-: | :-: | :--- |
| **Maul** | Prime | 550 Keys; Season Pass (Retired) | 75 | — | 1.00s | — | — | -20% | 6 studs |
| **Spear** | Prime | 300 Keys ; Free (Season 3) (Retired) | 15 | — | 0.50s | 3 | — | Normal | 18 studs |
| **Trowel** | Prime | 200 Keys; Classic Bundle | 50 | — | 0.60s | — | — | +10% | 6 studs |
| **Battle Axe** | Standard | 50 Keys | 55 | — | 0.70s | — | — | -10% | 6 studs |
| **Chainsaw** | Standard | 15 Keys | 60 | — | 0.60s | 150/∞ | — | -10% | 6 studs |
| **Fists** | Standard | Free (0 Keys) | 30 | — | 0.35s | — | — | +5% | 6 studs |
| **Katana** | Standard | 45 Keys | 45 | — | 0.70s | — | — | Normal | 6 studs |
| **Knife** | Standard | 20 Keys | 40 | 150 | 0.60s | — | — | +10% | 6 studs |
| **Riot Shield** | Standard | 45 Keys | 25 | — | 0.70s | — | — | -10% | 6 studs |
| **Scythe** | Standard | 40 Keys | 35 | — | 0.70s | — | — | Normal | 6 studs |
| **Glast Shard** | Contraband | Gamemode Exclusive (RIVALS RNG/Gun Game) | 1 | 150 | 0.60s | — | — | +10% | — |

### Utility Weapons (15)

| Weapon | Tier | Wiki Cost | Damage / Effect | Crit / HS | Cooldown | Ammo | Reload | Speed | Dropoff / Range |
| :--- | :--- | :--- | :--- | :--- | :-: | :-: | :-: | :-: | :--- |
| **Grappler** | Contraband | 575Keys; Prime Bundle (Season 3) (retired) ; Contraband Bundle (Season 3) (retired) | Utility | — | 8.00s | — | — | -10% | 100 studs |
| **Medkit** | Prime | 300 Keys; Medkit Bundle | Heal 70/25 | — | 90.00s | — | — | -10% | — |
| **Subspace Tripmine** | Prime | 250 Keys; Classic Bundle | 150 AoE | — | 0.50s | 2 | — | Normal | 12 studs |
| **Warpstone** | Prime | 400 Keys | 1 | 2 | 30.00s | — | — | Normal | — |
| **Flashbang** | Standard | 15 Keys | 1 | 2 | 0.50s | 2 | — | Normal | — |
| **Freeze Ray** | Standard | 45 Keys | 0 | — | — | 1 | — | Normal | — |
| **Grenade** | Standard | Free (0 Keys) | 1 | 2 | 30.00s | — | — | Normal | 16 studs |
| **Holodome** | Standard | 40 Keys or Standard Weapon Bundle | Utility | — | 0.50s | 1 | — | Normal | — |
| **Jump Pad** | Standard | 9 {{Jump_Shards/Jump_Shard}} | Utility | — | 0.50s | 3 | — | Normal | — |
| **Molotov** | Standard | 25 Keys | 1 | 2 | 30.00s | — | — | Normal | 16 studs |
| **Satchel** | Standard | 35 Keys | 25 AoE | 50 | 0.50s | 3 | — | Normal | 12 studs |
| **Smoke Grenade** | Standard | 10 Keys | 1 | 2 | 0.50s | 3 | — | Normal | 24 studs |
| **War Horn** | Standard | 30 Keys | Speed +25% | — | 45.00s | — | — | Normal | — |
| **Elixir** | Contraband | Gamemode Exclusive (RIVALS RNG) | 50 | — | 30.00s | — | — | Normal | — |
| **RNG Dice** | Contraband | Gamemode Exclusive (RIVALS RNG) | Utility | — | 4.00s | — | — | Normal | — |
