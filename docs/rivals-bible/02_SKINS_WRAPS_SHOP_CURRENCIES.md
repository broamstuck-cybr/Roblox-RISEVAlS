# RISEVALS — Skins, Wraps, Finishers, Shop & Currencies Bible (100% Wiki-Verified)

> Extracted directly from:
> - `https://robloxrivals.fandom.com/wiki/Skins`
> - `https://robloxrivals.fandom.com/wiki/Wraps`
> - `https://robloxrivals.fandom.com/wiki/Shop`
> - `https://robloxrivals.fandom.com/wiki/Currencies`
> - `https://robloxrivals.fandom.com/wiki/Finishers` & `Keys`

---

## 1. Skins (`robloxrivals.fandom.com/wiki/Skins`)

### 1.1 Official Wiki Breakdown
- **Definition:** Cosmetics that remodel a specific weapon's 3D silhouette/design and often include custom firing/equip/inspect animations, custom SFX, muzzle trails, or explosion colors. **Zero stat advantages** (strictly cosmetic).
- **Total Count:** **447 Skins** in RIVALS across rarity tiers:
  - **Common:** 97 skins (Daily Shop: 299 Robux)
  - **Rare:** 123 skins (Daily Shop: 449 Robux)
  - **Legendary:** 140 skins (Daily Shop: 599 Robux)
  - **Mythical:** 31 skins (Currency Bundle exclusives like Key Skins: *AKEY-47*, *Keyper*, *Enerkey Rifle*, *Enerkey Pistols*, *Crystal Katana*, *Riptide Katana*, *Shadow Wildcat*)
  - **Glorious (Ranked):** 50 skins (1 per weapon; unlocked in Ranked Shop for 1,000 Glory each; seasonal earn cap 3,000 Glory)
  - **Exclusive / Special:** 6+ prestigious skins (*10B Visits* AR code, *Bug Net* bug bounty, *Trophy Knife* official tournaments, *Light Fifty* Prize Wheel, *Towerstone* solo tower escape, *Stealth Handgun* Head Honcho only)
- **Official Obtainment Methods (RIVALS):**
  1. **Skin Cases** (288 skins across 3 permanent cases: *Skin Case 1/2/3* at 249 R$ each or 724 R$ for 3; plus 3 seasonal cases: *Summer*, *Spooky*, *Festive*; or 10 Skin Tickets per case).
  2. **Daily Shop:** 5 specific weapon skins rotated daily at 00:00 GMT (299 / 449 / 599 R$ by rarity, or 10 Skin Tickets if not refreshed with Keys).
  3. **Bundles:** 45 bundle-exclusive skins (*Balloon*, *Nostalgia*, *Pixel*, *Prop*, *Pirate*, *Lovely*, *Lucky*, *Energy*, *Exogun*, *RPG*, *Medkit*, *Starter* bundles).
  4. **Season Pass & Ranked:** 12 Season Pass skins + 2 Ranked Season skins (200 wins + Archnemesis rank) + 50 Glorious skins.

### 1.2 Notable Official RIVALS Skins for Our 16 Flagship Weapons
- **Assault Rifle (10):** *Phoenix Rifle* (Common), *AK-47* / *Boneclaw Rifle* / *Pearl Rifle* (Rare), *Augmented Rifle* / *Drum Gun* (Legendary), *AKEY-47* (Mythical)
- **Burst Rifle (9):** *Pine Burst* / *Spectral Burst* (Common), *Aqua Burst* (Rare), *Electro Rifle* / *Bullpup Burst* / *Pixel Burst* (Legendary)
- **Shotgun (8):** *Cactus Shotgun* / *Wrapped Shotgun* (Common), *Broomstick* (Rare), *Balloon Shotgun* / *Hyper Shotgun* (Legendary)
- **Sniper (10):** *Campfire Sniper* / *Eyething Sniper* (Common), *Gingerbread Sniper* (Rare), *Event Horizon* / *Hyper Sniper* / *Kraken Sniper* / *Light Fifty* (Legendary)
- **Handgun (11):** *Gumball* / *Towerstone* / *Warp Handgun* (Common), *Blaster* (Rare), *Pixel Handgun* (Legendary)
- **Uzi (8):** *Ducky* / *Pine Uzi* (Common), *Demon* / *Water Uzi* (Rare), *Electro Uzi* (Legendary)
- **Revolver (8):** *Boneclaw* / *Desert Eagle* (Rare), *Cruise* / *Peppergun* / *Peppermint Sheriff* (Legendary)
- **Energy Pistols (10) / Exogun (8):** *Apex Pistols* / *Hacker Pistols* / *Hydro Pistols* / *Sol Pistols* (Rare), *Enerkey Pistols* (Mythical) | *Wondergun* / *Ray Gun* (Rare)
- **Katana (14):** *Swordfish* (Common), *Lightning Bolt* / *Stellar Katana* (Rare), *Pixel Katana* / *Cutlass* (Legendary), *Crystal Katana* / *Riptide Katana* (Mythical)
- **Scythe (11):** *Plastic Flamingo* (Common), *Anchor* / *Cryo Scythe* / *Sakura Scythe* (Rare), *Palm Scythe* / *Crystal Scythe* (Mythical/Event)
- **Knife (12):** *Birthday Candle* / *Chancla* / *Shark Tooth* (Common), *Balisong* / *Candy Cane* (Legendary), *Trophy Knife* (Tournament)
- **Riot Shield (8):** *Arena Wall* / *Broken Surfboard* / *Door* / *Sled* / *Tombstone Shield* (Common)
- **Grenade (10):** *Dynamite* / *Frozen Grenade* (Common), *Jingle* / *Water Balloon* (Rare), *Cuddle Bomb* (Legendary)
- **Smoke Grenade (7):** *Balance* / *Beach Ball* (Common), *Hourglass* / *Snowglobe* (Rare), *Emoji Cloud* (Legendary)
- **Molotov (9):** *Campfire Stick* / *Coffee* / *Torch* (Common), *Lava Lamp* (Rare), *Hot Coals* (Legendary)
- **Grappler (6):** *Lifeguard Grappler* (Common), *Genie Lamp* / *Fishing Rod* / *Arcade Claw* / *Lasso* (Legendary)

### 1.3 RISEVALS VNG-Safe Skins System (`SkinsWrapsConfig.luau`)
In RISEVALS, Skins apply a cohesive custom **palette + material + luminous accent + optional custom SFX pitch / MeshPart swap** across weapon viewmodels & world models, purchasable **100% transparently with earned Coins** (zero paid random cases!).

| Skin ID | Display Name (EN / VI) | Tier | Price (Coins) | Palette (Primary / Secondary / Accent) | Visual Material Style |
| :--- | :--- | :--- | :-: | :--- | :--- |
| `default_sport` | **Holo Standard** / **Chuẩn Holo** | Common | `0` (Free) | `#161B26` / `#E6ECF5` / Weapon Accent | Matte Carbon Slate + Off-White + Neon Trim |
| `arctic_vector` | **Arctic Vector** / **Bắc Cực Vector** | Common | `250` | `#E8F0FA` / `#8EA2B8` / `#00E5FF` | Ceramic White + Brushed Steel + Ice Cyan |
| `carbon_stealth` | **Carbon Stealth** / **Các-Bon Tàng Hình** | Common | `300` | `#10141D` / `#283142` / `#36F29A` | Tactical Matte Carbon + Mint Pulse |
| `cyber_coral` | **Cyber Coral** / **San Hô Số** | Rare | `550` | `#1C2230` / `#D6DEEB` / `#FF5444` | Sport Composite + High-Vis Coral Red |
| `solar_forge` | **Solar Forge** / **Lò Quang Nhiệt** | Rare | `650` | `#231F20` / `#524B49` / `#FF9820` | Smoked Titanium + Solar Amber Glow |
| `hyper_prism` | **Hyper Prism** / **Siêu Lăng Kính** | Legendary | `1200` | `#1B2038` / `#F2F6FF` / `#38BDF8` | Chrome Glass + Dual-Tone Cyan/Gold Core |
| `aegis_gold` | **Apex Gold** / **Vàng Đỉnh Cao** | Legendary | `1500` | `#1A191E` / `#EAB308` / `#FEF08A` | Brushed Gold Titanium + Radiant Trim |
| `glorious_champion` | **Glorious Champion** / **Vinh Quang Quán Quân** | Mythical | `2500` | `#F8FAFC` / `#D4AF37` / `#00E5FF` | Championship Porcelain + Gold + Cyan Halo |

---

## 2. Wraps (`robloxrivals.fandom.com/wiki/Wraps`)

### 2.1 Official Wiki Breakdown
- **Definition:** Surface materials, textures, or decals applied onto a weapon (or over a skin!). Wraps come in **Per-Weapon** (applied to 1 weapon) or **Universal** (applied to all owned & future weapons).
- **Total Count:** **372 Wraps** in RIVALS across 6 tiers:
  - **Common (66):** Mostly earned from Standard Weapon Contracts at **1 Hour playtime** (e.g., *Blue* = AR, *Orange* = Burst, *Purple* = Shotgun, *Blush* = Sniper, *Crimson* = Katana, *Highlighter* = Knife, *Bluesteel* = Riot Shield, *Lemon* = Uzi, *Beige* = Grenade, *Brown* = Smoke Grenade, *Glorious* = Ranked Shop, *Copper*, *Jean*, *Gunmetal*).
  - **Rare (136):** Standard Weapon Contracts at **24 Hours playtime** or Prime 1-hour contracts (e.g., *Desert Camo*, *Arctic Camo*, *Black Granite*, *Antimatter*, *Bunsen*, *Ancient*).
  - **Legendary (125):** Prime 24-hour / Contraband 1-hour contracts, Bundles, or Mastery (*Gold Wrap* at 2,000 elims / 1,000 melee, *Diamond Wrap* at 10,000 elims / 5,000 melee, *.dll*, *.exe*, *Aurora*, *Aurum*, *Arena*, *Amber*, *Classic*, *Disco*, *Magma*, *Nebula*).
  - **Mythical (24):** Pinnacle mastery & elite rewards (*Dark Matter* at 40,000 elims / 20,000 melee, *Aegis*, *Borealis*, *Celestial*, *Dutchman*, *Festive Lights*, *Blizzard*).
  - **Unique (16):** Milestone & promo wraps (*1B Visits*, *Community*, *Cream* friend invite, *Brimstone*, *Glamour*, *Glacier*, *Danger*).
  - **Unobtainable (5):** Dev/legacy wraps (*Egg Fried Rice*, *Net*, *Only Six*, *Rivalry*, *Scribble*).
- **Win Streak Wraps:** Official Wiki notes **Fire Wrap** (10-win streak) and **Blaze Wrap** (100-win streak) as iconic status wraps!

### 2.2 RISEVALS Universal Wraps Catalog (12 Distinct Material + Pattern Wraps)
Every Wrap in RISEVALS is **Universal** (applies cleanly to any of the 16 weapons in `WeaponModels.Build(weaponId, skinId, wrapId)` by overriding surface `Material`, tint `Color3`, and metallic/emissive sheen!).

| # | Wrap ID | Display Name (EN / VI) | Tier | Unlock Source / Price | Roblox `Enum.Material` | Base Color | Accent Sheen |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `none` | **Factory Matte** / **Mặc Định** | Common | Free (`0`) | `SmoothPlastic` | Skin Default | Skin Default |
| 2 | `cobalt_weave` | **Cobalt Weave** / **Sợi Cô-Ban** | Common | `150 Coins` (or AR Mastery) | `Fabric` | `#1D4ED8` | `#38BDF8` |
| 3 | `gunmetal_brushed` | **Brushed Titanium** / **Titan Phay Xước** | Common | `200 Coins` | `Metal` | `#64748B` | `#CBD5E1` |
| 4 | `arctic_hex` | **Arctic Camo** / **Ngụy Trang Tuyết** | Rare | `350 Coins` (or Burst Mastery) | `Concrete` | `#DCE6F2` | `#94A3B8` |
| 5 | `obsidian_granite` | **Black Granite** / **Đá Hoa Cương Đen** | Rare | `400 Coins` | `Granite` | `#1E2430` | `#475569` |
| 6 | `crimson_carbon` | **Crimson Carbon** / **Các-Bon Đỏ Thẫm** | Rare | `450 Coins` (or Katana Mastery) | `DiamondPlate` | `#991B1B` | `#F87171` |
| 7 | `neon_circuit` | **Circuit .DLL** / **Mạch Số .DLL** | Legendary | `800 Coins` | `Neon` (trim) + `Metal` | `#0F172A` | `#00E5FF` |
| 8 | `solar_flare` | **Solar Streak** / **Vệt Quang Nhiệt** | Legendary | `10 Win Streak` (or `900 Coins`) | `Foil` | `#EA580C` | `#FACC15` |
| 9 | `aurora_prism` | **Aurora Prism** / **Cực Quang Lăng Kính** | Legendary | `950 Coins` | `Glass` | `#06B6D4` | `#34D399` |
| 10 | `gold_mastery` | **Championship Gold** / **Vàng Tinh Anh** | Legendary | Mastery Milestone (`50 Elims`) | `Metal` | `#D97706` | `#FDE047` |
| 11 | `diamond_facet` | **Diamond Facet** / **Kim Cương Giác** | Mythical | Mastery Milestone (`150 Elims`) | `Glass` | `#38BDF8` | `#E0F2FE` |
| 12 | `void_matter` | **Void Matter** / **Vật Chất Hư Không** | Mythical | Mastery Milestone (`300 Elims`) | `ForceField` | `#1E1B4B` | `#22D3EE` |

---

## 3. Bloodless Holo-Sport Finishers (`robloxrivals.fandom.com/wiki/Finishers`)

In RIVALS, Finishers play a stylized elimination VFX (28+ Common, Rare, Legendary, Mythical — e.g., *Confetti*, *Delete*, *Dematerialize*, *Pixel Coins*, *Beacon*, *Midas Touch*, *Diamond Hands*). RISEVALS implements **4 signature bloodless Holo-Sport Finishers**:

| Finisher ID | Display Name (EN / VI) | Tier | Price (Coins) | Bloodless VFX Spec |
| :--- | :--- | :--- | :-: | :--- |
| `holo_shatter` | **Holo-Shatter** / **Tan Biến Holo** | Common | `0` (Default) | Target dissolves into 16 cyan geometric hologram shards floating upward |
| `pixel_burst` | **Pixel Burst** / **Nổ Điểm Ảnh** | Rare | `450` | Crisp 8-bit glowing voxel cubes scatter outward with arcade chime |
| `solar_nova` | **Solar Nova** / **Siêu Tân Tinh** | Legendary | `900` | Expanding golden-amber ring shockwave + rising starlight sparks |
| `prism_ring` | **Prism Ring** / **Vòng Lăng Kính** | Mythical | `1600` | Triple concentric cyan/mint/gold energy rings collapse & beam skyward |

---

## 4. Shop Structure (`robloxrivals.fandom.com/wiki/Shop`)

### 4.1 Official RIVALS Shop (7 Sections)
1. **Home:** Featured bundles, Skin Cases (249 R$), Wrap Boxes (5 Keys), Limited Shop Wraps (25 Keys random / 250 Keys universal), Charm Capsule (3 Keys), Finisher Pack (10 Keys).
2. **Bundles (Robux):** *Starter* (49 R$), *RPG* (124 R$), *Medkit* (249 R$), *Exogun* (649 R$), *Standard Weapon Bundle* (999 R$ — refunds already-owned Standard weapons in Keys!), *Classic* (1,149 R$), *Energy* (1,299 R$), *Heavy Duty* (1,899 R$).
3. **Skin Bundles (Robux):** *Pixel* (649 R$), *Balloon* (799 R$), *Pirate* (799 R$), *Prop* (824 R$), *Nostalgia* (1,299 R$).
4. **Daily Shop (Resets 00:00 GMT):** Unique per player — 5 Skins, 5 Emotes (1 free starter *Shoulder Brush*), 14 Finishers, 14 Wraps, 14 Charms, with **1 free daily item**. Manual refresh starts at `3 Keys` and doubles (`3 -> 6 -> 12 -> 24 Keys` max).
5. **Keys (Currency Bundles):** 10 Keys (49 R$), 40 Keys (199 R$), 90 Keys (449 R$), 450 Keys (2,199 R$), 1,100 Keys (4,999 R$).
6. **Codes:** Social/community promo codes granting free Keys and Community Wraps.
7. **Weapons Menu / Ranked Shop / Daily Login Bonus:** Owned weapons show Level, Contracts, Cosmetics, Playtime; Daily Login Bonus awards Goodie Bags & Keys with a 7-day Grand Prize.

### 4.2 RISEVALS Direct-Purchase Shop Spec (`hasPaidRandomItems = false`)
- **Strict Enforcement Flag:** `ShopConfig.hasPaidRandomItems = false` (verified by unit tests!).
- **Tabs in RISEVALS Multi-Tab Modal:** `Weapons` (Keys-only unlock) | `Skins` (Direct Coins) | `Wraps` (Direct Coins / Mastery) | `Shop` (Daily 24h UTC deterministic rotation of 4 featured Skins/Wraps/Finishers at **15%–25% discount** + **1 Daily Free Login Bonus** of `+2 Keys` & `+100 Coins`!) | `Events & Tasks`.
- **Zero Mystery Boxes / Zero Paid Gacha:** Players ALWAYS see the exact Skin, Wrap, or Finisher name, preview color, and exact Coins/Keys cost before clicking Purchase.

---

## 5. Currencies (`robloxrivals.fandom.com/wiki/Currencies`)

### 5.1 Official RIVALS Currencies
| Currency | Type | Earned From | Spent On |
| :--- | :--- | :--- | :--- |
| **Keys** | Main (Permanent) | Tasks, Contracts, Codes, Daily Login, Key Bundles | Unlocking Weapons, Shop cosmetics, Daily Shop refresh, Win Streak recovery |
| **Skin Tickets** | Shop (Permanent) | Season Pass, Daily Login, Prize Wheels | 10 Tickets = 1 Skin Case or 1 Daily Shop Skin |
| **Glory** | Ranked (Seasonal, cap 3,000/season) | Ranked season payouts & Ranked contracts | Ranked Shop (Glory Charm 100, Glory Wrap, Finisher, Glorious Skin 1,000) |
| **Candy / Crystals / Pearls** | Event-Limited (Spooky / Festive / Summer) | Event Tasks + daily x2/x5 Rush boost | Limited-time Event Shop cosmetics |
| *(Removed)* **Unlock Token** | Legacy (Replaced in Update 8) | Release reward | Instant free unlock of any Standard weapon |

### 5.2 RISEVALS Clean 3-Currency Economy
| Currency | Key in `DataService` | How Players Earn (100% F2P) | What It Unlocks |
| :--- | :--- | :--- | :--- |
| **Keys** | `keys` | Match completion (`+1`), Match win (`+2`), Beginner Tasks (`+18` total), Daily Tasks (`+6/day`), Bonus Tasks, Mastery milestones, Daily Login (`+2`) | **All 16 Weapons** (`0` to `120` Keys; total cost for all 12 locked weapons = `490` Keys — achievable cleanly through gameplay!) |
| **Coins** | `coins` | Match completion (`+40`), Match win (`+80`), Eliminations (`+15`), Daily Tasks (`+150`), Weekly Contracts (`+400`) | **All Skins, Wraps & Finishers** via transparent direct purchase & discounted Daily Shop! |
| **Event Tokens** | `eventTokens` | Active LTM matches (`+25/match`, `+50/win`) + Event Tasks (with daily **x2 Rush** up to 100 tokens, modeled directly after RIVALS Candy/Crystal/Pearl Rush!) | Limited-time Event Skins, Wraps & Finishers directly in the Event Shop |
