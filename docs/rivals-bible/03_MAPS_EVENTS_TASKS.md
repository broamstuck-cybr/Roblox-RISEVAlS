# RISEVALS — Maps, Events, Gamemodes & Tasks Bible (100% Wiki-Verified)

> Extracted directly from:
> - `https://robloxrivals.fandom.com/wiki/Maps` (+ `Arena`, `Playground`, `Backrooms`, `Bridge`, `Docks`, `Crossroads`)
> - `https://robloxrivals.fandom.com/wiki/Events` (+ `Gamemodes`, `Ranked`, `Season Pass`)
> - `https://robloxrivals.fandom.com/wiki/Tasks` (+ `Contracts`, `Template:Map Contract`, `Template:PrimaryElimContract`)

---

## 1. Official RIVALS Map Catalog (All 43 Maps)

RIVALS hosts **43 maps** grouped by category and difficulty badge (**Easy = Green**, **Medium = Yellow**, **Hard = Red**, **Private Server = White**):

- **Regular Competitive Maps (17):**
  - *Easy (8):* **Arena**, **Backrooms**, **Battleground**, **Bridge**, **Chess**, **Sandbox**, **Studio**, **Village**
  - *Medium (7):* **Crossroads**, **Docks**, **Graveyard**, **Iceberg**, **Museum**, **Playground**, **Shooting Range**, **Splash**, **Station**, **Westown** *(note: Wiki lists Playground as Easy on its individual page / Medium on Maps index; Studio & Westown added in later updates)*
  - *Hard (3):* **Construction** (crane + falling gaps), **Dimension** (central up-portal + narrow platforms), **Onyx** (pillars over 10–70 dmg bouncing lava)
- **Big Maps (7, for 3v3–5v5 / FFA / TDM / Gun Game):** Big Arena, Big Backrooms, Big Crossroads, Big Graveyard, Big Onyx, Big Splash, Big Station
- **Experimental Maps (2):** Factory (spinning center machine + Arena-style ramps), Gate (giant center gate + multi-height ramps)
- **Legacy Maps (8, Private Server only):** Legacy Backrooms, Legacy Battleground, Legacy Crossroads, Legacy Docks, Legacy Onyx, Legacy Sandbox, Legacy Splash, Legacy Big Splash (+ Baseplate)
- **Special / Event Maps (3 + 1 Removed):** Boss Arena (*The Hunt*), Obby (*Hardcore Parkour*), Spleef (*3-layer disappearing shapes*), Zombie Tower *(Removed/Seasonal)*

---

## 2. Architectural Blueprints for the 5 Flagship RISEVALS Maps (`WorldBuilder.luau`)

> Built with **4-Layer Hierarchical Craft** (`PrimaryFrame -> StructuralSubAssemblies -> MechanicalJoinery -> SurfaceMicroDetails`), `Future` Lighting, `CollectionService` tags (`DuelPad`, `JumpPad`, `SlideRamp`, `PracticeBot`, `ArenaBarrier`, `ArenaLight`, `ExplosiveCanister`), and strict symmetry for fair competitive duels.

### Map 1: `sky_court` — **Sky Court** *(RIVALS: Arena)*
- **Role / Style:** `Balanced` | Difficulty: `Easy` | Offset: `{0, 120, 420}` | Size: **`140 × 180` studs**
- **Official Wiki DNA:** Clean grid-patterned mirrored court; opposing identical spawns directly facing each other; angled side ramps on both halves (iconic for *Ramp Super Jump* & *Arena Slide Jump*); zero gimmicky hazards so raw aim & slide-jump fundamentals decide every round.
- **4-Layer Architecture Spec:**
  1. **Deck & Grid:** Matte architectural off-white floor (`#E6ECF5`) with recessed carbon-slate (`#161B26`) 10-stud grid channels and electric cyan (`#00E5FF`) midfield centerline.
  2. **Twin Side Ramps (`SlideRamp` tag):** Smooth `22°` angled ramps along East (`+X`) and West (`-X`) flanks rising to `+14` studs elevated catwalks overlooking center; flush beveled side rails so players never snag while slide-jumping.
  3. **Central Pocket & Cover Blocks:** Symmetrical L-shaped low/mid cover monoliths (`height = 6–10` studs) with beveled neon trim caps and sightline gaps (supports head-glitch peeks & grenade-boost launches over mid!).
  4. **Perimeter Framing:** High translucent smoked-glass spectator walls with titanium structural trusses, plinths & capitals on corner pillars, and crisp overhead court floodlights (`ArenaLight`).

### Map 2: `neon_blocks` — **Neon Blocks** *(RIVALS: Playground + Backrooms CQB)*
- **Role / Style:** `CQB` | Difficulty: `Medium` | Offset: `{340, 120, 420}` | Size: **`120 × 136` studs**
- **Official Wiki DNA:** Combines *Playground*'s mirrored partition maze, twin corner box rooms, and scattered **bouncy tire stacks** (for climbing onto partition walls to claim high ground) with *Backrooms*' tight ambush corridors.
- **4-Layer Architecture Spec:**
  1. **Floor & Maze Partitions:** Dark carbon-slate court floor with warm architectural concrete/matte partition walls (`height = 11` studs) forming 3 intersecting CQB lanes and 2 symmetrical corner box chambers (wide doorways + flanking cutouts).
  2. **Bouncy Jump-Pad Stacks (`JumpPad` tag):** 4 symmetrical luminous cyan/amber Holo-Bounce Pads tucked beside main partition walls (`bounceVelocity = 78` studs/s) letting players vault onto the `11`-stud-high partition tops for vertical ambush plays!
  3. **Crate Clusters & Cover:** Modular Holo-Sport supply crates with recessed metal corner brackets and glowing alignment strips for Shotgun (`breach_12`), Uzi (`uzi_flux`), and Shade-Blade (`shade_dagger`) close-quarters peeking.
  4. **Atmospheric Lighting:** Recessed overhead light-strips casting clean shadow contrast without hiding silhouettes.

### Map 3: `vista_bridge` — **Vista Bridge** *(RIVALS: Bridge — Seoul Hangang)*
- **Role / Style:** `LongRange` | Difficulty: `Easy` | Offset: `{-340, 120, 420}` | Size: **`110 × 240` studs**
- **Official Wiki DNA:** Narrow mirrored bridge inspired by Seoul's Hangang Bridge; spawns tucked behind roadside pillar & barrier; iconic **central yellow Transit Shuttle / Bus** (climbable with Scythe Dash / Grapple-Hook!); team-coded signage (Cyan vs Coral/Amber sides); strict side rails and out-of-bounds sky ceiling.
- **4-Layer Architecture Spec:**
  1. **Roadway Deck:** Long `240`-stud asphalt-slate deck with painted holo-lane markings, raised pedestrian sidewalks (`+1.5` studs) on East/West edges, and brushed titanium suspension cable pylons towering along both flanks.
  2. **Central Transit Shuttle (Centerpiece):** Sleek 4-layer Holo-Sport electric bus (`width = 14, length = 34, height = 12` studs) parked diagonally/centered in midfield with solar amber (`#FF9820`) bodywork, smoked windows, roof AC vents & climbable rooftop vantage (`Y + 12`).
  3. **Lane Cover & Barriers:** Symmetrical jersey barriers, concrete highway pillars at spawn exits, and angled flank kiosks creating crisp Sniper (`rail_x50`) & Burst-VX (`burst_vx`) sightlines with safe crossing pockets.
  4. **Gantry Arches:** Twin overhead steel highway gantries with glowing team banners (Cyan Team A vs Coral Team B) + subtle `ArenaBarrier` OOB containment.

### Map 4: `harbor_docks` — **Harbor Docks** *(RIVALS: Docks)*
- **Role / Style:** `Vertical` | Difficulty: `Medium` | Offset: `{0, 120, 760}` | Size: **`180 × 220` studs**
- **Official Wiki DNA:** Concrete maritime platform surrounded by lethal water hazard; **4 climbable 2-story buildings** (2 per team side) with accessible interiors, rooftop ladders/ramps, and open/breakable windows; central container/crate yard with **Explosive Barrels** (`50` HP -> `75` AoE damage!); long cross-map sniper sightlines + Docks super-jump vertical routes.
- **4-Layer Architecture Spec:**
  1. **Pier Deck & Hazard Water:** Weathered architectural concrete pier (`Y = 120`) bordered by safety hazard curbs above a deep glowing cyan-navy water plane (`Y = 104`, instant elimination zone on fall!).
  2. **4 Symmetrical Cargo Warehouses:** Positioned in the 4 quadrants (`28 × 32 × 22` studs each), featuring accessible ground-floor interiors, side exterior stair-ramps (`SlideRamp`) + climb bars to flat guarded rooftops (`Y + 22`), and framed upper-floor **sniper windows** (`Window Jump` / quickscope sightlines!).
  3. **Central Cargo Yard & Energy Canisters (`ExplosiveCanister` tag):** Stacked corrugated shipping containers with ribbed trims + 4 symmetrically placed bright Coral-Amber **Holo-Energy Canisters** (Wiki-accurate: `50` HP, detonates for `75` AoE damage in `16`-stud radius!).
  4. **Backdrop Harbor Framing:** Distant non-playable stylized port crane towers framing the horizon without obstructing gameplay readability.

### Map 5: `cross_plaza` — **Cross Plaza** *(RIVALS: Crossroads)*
- **Role / Style:** `Mobility` | Difficulty: `Medium` | Offset: `{340, 120, 760}` | Size: **`200 × 200` studs**
- **Official Wiki DNA:** Iconic homage to 2006 Roblox *Classic: Crossroads* rebuilt for fast-paced duels; four elevated architectural quadrants linked by a central crossroads hub, high battlements/castle turret, trampolines/jump pads, and deep flanking slopes favored by Grapple-Hook & Scythe players.
- **4-Layer Architecture Spec:**
  1. **4-Quadrant Plaza Grid:** Symmetrical elevated terrace quadrants separated by recessed cross-avenues (`-6` studs lower mid-crossroads) bridged by 4 sleek sky-walkways (`width = 16` studs) with glowing safety rails.
  2. **Central Overlook Tower:** Open-framed 2-tier Holo-Sport citadel monument (`height = 24` studs) in center-flank offering dominant high-ground sightlines across all 4 quadrants.
  3. **Mobility Infrastructure (`JumpPad` + `SlideRamp`):** 4 corner directional Jump Pads launching players directly onto upper battlements, plus 4 sweeping diagonal slide-ramps connecting the sunken crossroads back to upper terraces — tailor-made for **Grapple-Hook (`grapple_hook`)**, **Vortex-Scythe (`vortex_scythe`)**, and **Pulse-Orb Boosting**.
  4. **Architectural Detailing:** Stepped concrete stone battlements, corner beacon spires with `ArenaLight`, and high-contrast trim borders so moving opponents pop cleanly against every backdrop.

### Central Holo-Sport Lobby (`WorldBuilder.luau`)
Modeled directly on RIVALS Hub (`Duel Zone` + `Shooting Range`):
- **Physical Duel Pads (`DuelPad` tag):** `1v1 Bot` (instant solo warm-up vs AI bot!), `1v1`, `2v2`, `3v3`, and `LTM Event` (rotates Gun Game / Shield Surge / Double Keys) with holographic floating labels and live queue counters.
- **Multi-Tier Shooting Range:** Accessible straight from Lobby (completes Beginner Tasks!) with **150 HP static & strafing `PracticeBot` dummies** at 25 / 60 / 120 studs, a dedicated **Slide-Jump training ramp** (`SlideRamp`), and a **Leaderboard Monolith** displaying top Win Streaks & Wins.

---

## 3. Official RIVALS Events & Gamemodes (`Events` + `Gamemodes` Wiki)

### 3.1 All 11 Official RIVALS Seasonal Events
1. **2024 Spooky Event** (Oct 22 – Nov 27, 2024): *Graveyard* maps, *Double Trouble* LTM, *Candy* currency + *Candy Rush* (daily x2 boost up to 100 Candy).
2. **2024 Festive Event** (Dec 16, 2024 – Feb 27, 2025): *Mirror Matchup* LTM, *Advent Calendar* (daily rewards via Daily Tasks), *Crystals* + *Crystal Rush* (x2 boost), lobby snowball arena.
3. **April Fools Event — 00bandoboy Takeover** (Mar 31 – Apr 2, 2025): *Easy Exploits* 3v3 joke mode, flipped Arena, protected Win Streaks.
4. **RIVALS 1st Birthday** (May 30, 2025): Hub birthday party + 2 birthday wraps.
5. **2025 Spooky Event** (Oct 24 – Dec 12, 2025): *Zombie Tower* PvE + direct Candy cosmetics (Charm 1,000 / Wrap 2,000 / Finisher 3,000 / Emote 5,000 Candy).
6. **2025 Festive Event** (Dec 12, 2025 – Feb 14, 2026): *Maul* & *Permafrost* weapons + direct Crystal cosmetics (1,000–5,000 Crystals).
7. **2026 Labor of Love (Valentine)** (Feb 14 – Mar 13, 2026): *Lovely Bundle* cosmetics.
8. **2026 St. Patrick's Event** (Mar 13 – Apr 24, 2026): *Spleef* LTM (Crossbow + Grenade breaking tiles, First-to-3) + UGC rewards.
9. **2026 Summer Event** (Jun 26 – Sep 4, 2026): *Pearls* + *Pearls Rush* (daily x5 boost up to 250 Pearls), summer lobby, *Pirate Bundle*.
10. **RIVALS 2nd Birthday** (Jun 28 – Jul 12, 2026): Birthday quests, *Birthday Candle* Knife skin, *Birthday Wrapping* wrap (10 Keys).
11. **2026 Spooky Event** (Oct 16 – Nov 6, 2026): *Zombie Tower* + *Gargoyle Tower*, *Candy Rush* (x5 up to 200 Candies).

### 3.2 Core & Rotating Gamemodes (21 Modes in RIVALS -> RISEVALS LTM Rotation)
- **Standard Competitive Duels:** `1v1 Bot`, `1v1`, `2v2`, `3v3` (First-to-5 rounds, 150 HP, Map Vote, 10s Loadout Pick, Match Point alert, Win Streak tracker).
- **Gun Game (LTM):** *"Race to the final weapon to win!"* Every elimination/assist advances your weapon along a fixed deterministic weapon ladder across all 16 RISEVALS weapons (ending on precision **Rail-X50** -> **Shade-Blade**!).
- **Shield Surge / Aegis Clash (RISEVALS Featured LTM):** Every player gets enhanced energy regeneration / boosted Aegis-Shield & fast ability cooldowns (`0.5x` CD on Dash, Deflect, Grapple-Hook, Pulse-Orb!) for hyper-kinetic Holo-Sport highlights.
- **Mirror Matchup (LTM):** All players receive the exact same randomized 4-slot loadout each round (including locked weapons so new players can test every gun free!).
- **Double Keys Weekend (Live Event Modifier):** `2x` Keys & `2x` Event Tokens earned on every duel & task completion, plus daily **Rush Boost** (`x2` up to 100 Event Tokens/day).

---

## 4. Tasks, Streaks & Mastery Contracts (`Tasks` + `Contracts` Wiki)

### 4.1 Beginner Tasks (One-Time Onboarding — 18 Free Keys Total!)
Exact RIVALS onboarding flow adapted 1:1 to RISEVALS:
1. Enter the Shooting Range (`+1 Key`)
2. Break 5 Targets / Dummies in Shooting Range (`+1 Key`)
3. Perform 3 Slides (Sprint + Crouch `C`) (`+1 Key`)
4. Equip **Vortex-Scythe** in Shooting Range (`+2 Keys`)
5. Dash 3 times with Scythe (`M2` / `Q`) (`+2 Keys`)
6. Throw a **Pulse-Orb** (`M1` / `M2`) (`+2 Keys`)
7. Play 1 Duel (`+3 Keys`)
8. Eliminate 5 Opponents / Practice Bots (`+3 Keys`)
9. Win 1 Duel (First to 5 rounds) (`+3 Keys`)

### 4.2 Daily Tasks (Resets Daily — Streak System, Zero Paid Reroll Gate)
1. **Play 5 Duels** -> `+1 Key` & `+100 Coins`
2. **Eliminate 15 Opponents** -> `+2 Keys` & `+150 Coins`
3. **Win 2 Duels** -> `+3 Keys` & `+200 Coins`
- **7-Day Task Streak (VNG-Safe Deterministic Rewards — Replaces Random Prize Wheels!):**
  - Day 2: `+5 Keys` | Day 4: `+300 Coins` | Day 6: `+8 Keys` | Day 7: **`+15 Keys` + `+500 Coins` + Exclusive Streak Banner**!

### 4.3 Bonus / Weekly Contracts (Never Reset Mid-Progress!)
- **Bonus Play:** Play 12 Duels -> `+2 Keys` & `+250 Coins`
- **Bonus Eliminations:** Eliminate 40 Opponents -> `+3 Keys` & `+350 Coins`
- **Bonus Victories:** Win 12 Duels -> `+5 Keys` & `+500 Coins`

### 4.4 Weapon Mastery & Map Contracts
- **Official RIVALS Elimination / Action Milestones:** `5 -> 20 -> 100 -> 250/500 -> 2,000 (Gold Wrap) -> 10,000 (Diamond Wrap) -> 20,000 (Midas Touch Finisher) -> 30,000 (Diamond Hands Finisher) -> 40,000 (Dark Matter Wrap)` (Melee halves requirements; Utility tracks Damage Dealt / Shield Absorbed / Enemies Hooked / Enemies Smoked).
- **Official RIVALS Map Contract Milestones:** `10 -> 40 -> 100 -> 300 -> 600 -> 1,000` Rounds Won per map (awards Keys + Map Diorama badge).
- **RISEVALS Tuned Mastery Ladder (Rewarding in Realistic Play Sessions):**
  - Tier 1 (`5` Elims / Actions): `+2 Keys`
  - Tier 2 (`20` Elims / Actions): `+5 Keys` + `+200 Coins`
  - Tier 3 (`50` Elims / Actions): **Championship Gold Wrap** (`gold_mastery`) + `+10 Keys`
  - Tier 4 (`150` Elims / Actions): **Diamond Facet Wrap** (`diamond_facet`) + `+15 Keys`
  - Tier 5 (`300` Elims / Actions): **Void Matter Wrap** (`void_matter`) + **Prism Ring Finisher**
