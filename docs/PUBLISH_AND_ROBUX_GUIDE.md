# RISEVALS — Roblox Publish, Robux Monetization & VNG/Global Compliance Guide

Hướng dẫn từng bước để đưa RISEVALS lên Roblox Studio, gắn GamePass / Developer Product Robux an toàn, điền bảng phân loại nội dung chuẩn Roblox Global & Roblox VNG (Việt Nam), và tự động xuất bản bản cập nhật qua Roblox Open Cloud.

Step-by-step reference for publishing RISEVALS in Roblox Studio, configuring live GamePasses and Developer Products, completing the Content Maturity & Compliance Questionnaire for Roblox Global and Roblox VNG (Vietnam), testing purchases safely, and automating future updates via Roblox Open Cloud.

---

## Step 1 / Bước 1: Open & Publish in Roblox Studio (Mở và Đăng bản đầu tiên)

1. **Build the latest place file (tạo file `.rbxlx` mới nhất):**
   ```bash
   npm run typecheck && npm test && npm run build
   ```
2. **Open Roblox Studio (mở Roblox Studio):**
   - Run `npm run studio` (Linux via Vinegar Flatpak) or launch Roblox Studio directly on Windows/macOS.
   - Open `risevals.rbxlx` from the repository root (`File -> Open from File...`).
   - Optional live development sync: run `npm run serve` and connect the **Rojo 7.7.1** Studio plugin to `localhost:34872`.
3. **Publish the Experience (đăng game lên Roblox):**
   - Sign in to your Roblox Creator account.
   - Select **File -> Publish to Roblox...** -> click **Create new game**.
   - Set Name: `RISEVALS`, Genre: `Shooter` / `Action`, Devices: `Computer`, `Phone`, `Tablet` (and `Console` if desired), then click **Create**.
4. **Enable Required Security & API Settings (bật quyền API DataStore):**
   - In Roblox Studio, open **Home -> Game Settings -> Security**.
   - Enable **Allow Studio Access to API Services** (bắt buộc để `DataService`, bảng dedupe hóa đơn `RISEVALS_RECEIPTS_V1`, và `MarketplaceService.ProcessReceipt` hoạt động khi test trong Studio).
   - Click **Save**.
5. **Note your Universe ID and Place ID (ghi lại ID):**
   - Open [Roblox Creator Hub](https://create.roblox.com/dashboard/creations), click **RISEVALS**, and copy:
     - **Universe ID** (Experience ID)
     - **Start Place ID**

---

## Step 2 / Bước 2: Create 2 GamePasses & 5 Developer Products (Tạo vật phẩm Robux)

RISEVALS uses a transparent, low-price, zero-lootbox Robux catalog (`hasPaidRandomItems = false`). All 52 gameplay weapons remain 100% free to earn via Keys.

Open [create.roblox.com](https://create.roblox.com/dashboard/creations) -> select **RISEVALS** -> **Monetization**:

### A. GamePasses (`Monetization -> Passes -> Create a Pass`)

| Config Key (`MonetizationConfig.GamePasses`) | Display Name | Price (Robux) | Benefits / Quyền lợi |
| :--- | :--- | :---: | :--- |
| `vip_pass` | `VIP Holo Pass` | `149 R$` | Gold VIP Tag, +20% Coins & XP, Gold Lobby Aura, +2 Loadout Preset slots (5 total), Private Server Pro host access |
| `season_pass_premium` | `Season Pass Premium` | `199 R$` | Unlocks all 30 deterministic Premium cosmetic tiers in the Season Pass (0 RNG) |

### B. Developer Products (`Monetization -> Developer Products -> Create a Developer Product`)

| Config Key (`MonetizationConfig.DevProducts`) | Display Name | Price (Robux) | Effect / Công dụng |
| :--- | :--- | :---: | :--- |
| `gift_vip` | `Gift VIP Pass` | `149 R$` | Gifts VIP Holo Pass to a chosen player in the same server (grants safe claimable credit if recipient disconnects mid-checkout) |
| `gift_season_pass` | `Gift Season Pass` | `199 R$` | Gifts Season Pass Premium to a chosen player in the same server (with safe disconnect credit fallback) |
| `party_boost_2x` | `Server 2x Boost 30m` | `29 R$` | Activates 30-minute 2x Coins & XP boost for every player currently in the server |
| `streak_shield` | `Win Streak Shield` | `19 R$` | Protects the buyer's Lobby Win Streak once on their next duel loss |
| `starter_cosmetic_pack` | `Starter Cosmetic Bundle` | `49 R$` | Transparent direct cosmetic bundle: `aegis_gold` skin, `cobalt_weave` & `neon_circuit` wraps, and `crown_streak` charm (0 RNG) |

### C. Paste Real Numeric IDs into `src/shared/MonetizationConfig.luau`

After creating all 7 items on `create.roblox.com`, copy each item's numeric ID and replace `productId = 0` inside [`src/shared/MonetizationConfig.luau`](../src/shared/MonetizationConfig.luau):

```luau
-- Example inside src/shared/MonetizationConfig.luau
GamePasses = {
    vip_pass = { ..., robuxPrice = 149, productId = 123456789 },
    season_pass_premium = { ..., robuxPrice = 199, productId = 123456790 },
},
DevProducts = {
    gift_vip = { ..., robuxPrice = 149, productId = 234567891 },
    gift_season_pass = { ..., robuxPrice = 199, productId = 234567892 },
    party_boost_2x = { ..., robuxPrice = 29, productId = 234567893 },
    streak_shield = { ..., robuxPrice = 19, productId = 234567894 },
    starter_cosmetic_pack = { ..., robuxPrice = 49, productId = 234567895 },
},
```

Safety note (Lưu ý an toàn):
- While any entry still has `productId = 0`, `MonetizationService` safely returns a localized notice instead of calling `PromptProductPurchase(player, 0)` or `PromptGamePassPurchase(player, 0)`.
- After pasting the real numeric IDs, run `npm run typecheck && npm test && npm run build` and re-publish.

---

## Step 3 / Bước 3: Content Maturity & Compliance Questionnaire (Chuẩn Roblox Global & Roblox VNG Việt Nam)

Open **Creator Hub -> RISEVALS -> Audience -> Questionnaire** (Content Maturity & Compliance) and answer accurately to match RISEVALS's bloodless Holo-Sport design:

| Questionnaire Section | Recommended Answer (RISEVALS Verified) | Why / Lý do |
| :--- | :--- | :--- |
| **Violence / Bạo lực** | Mild / Minimal Fantasy or Sci-Fi Action (non-realistic) | Stylized holographic sport duels; players dissolve into geometric light particles (`bloodlessHoloSport = true`). |
| **Blood & Gore / Máu me** | **None (Không có)** | Zero blood, zero gore, zero realistic wounds across all 52 weapons and 8 finishers. |
| **Fear / Horror** | **None (Không có)** | Bright futuristic Holo-Sport arenas (`mono_spire` uses clean stone/holo monoliths, zero horror assets). |
| **Paid Random Items (Lootboxes / Gacha)** | **No (Không)** | Strictly enforced by `hasPaidRandomItems = false`. Every shop item, bundle, and Season Pass tier shows exact fixed contents before purchase. |
| **Simulated Gambling / Cá cược** | **No (Không)** | No betting, wagering, or paid RNG wheels (`chaos_dice` is a 100% free in-match tactical ability, never sold for Robux). |
| **Trading of Paid Virtual Items** | **No (Không)** | No player-to-player paid item trading; gifting only delivers direct passes via Roblox `MarketplaceService`. |
| **Social / PolicyService Compliance** | Enabled in code (`PolicyService:GetPolicyInfoForPlayerAsync`) | `MonetizationService` queries `PolicyService` on player join to honor regional restrictions automatically on both Global and Roblox VNG (Vietnam). |
| **Crude Humor / Alcohol / Drugs / Romance** | **None (Không có)** | Clean competitive e-sports theme suitable for broad audiences. |

Double-check (Kiểm tra thêm cho Roblox VNG):
- Do NOT add external social links (Discord/YouTube) inside in-game GUIs unless gated behind `PolicyService.AllowedExternalLinkReferences`.
- Keep all Store descriptions transparent in both Vietnamese and English (`src/shared/Localization.luau`).

---

## Step 4 / Bước 4: Safe Robux Purchase Testing & 3D `.glb` Import (Test mua hàng & Nạp 52 mẫu súng 3D)

### A. Testing Purchases Safely in Roblox Studio (Không tốn Robux thật)

1. Make sure **Allow Studio Access to API Services** is enabled (Step 1.4) and real numeric IDs are entered in `src/shared/MonetizationConfig.luau` (Step 2.C).
2. Press **Play** (or **Test -> Local Server -> 2 Players** to test gifting `gift_vip` / `gift_season_pass` between two accounts).
3. Open the **Robux Store** tab in the HUD and click any GamePass or Developer Product.
4. Roblox Studio shows a **Test Purchase** confirmation prompt stating *"Your account will not be charged."*
5. Confirm the prompt and verify in the Output window:
   - `ProcessReceipt` records the receipt ID in `RISEVALS_RECEIPTS_V1` (idempotent deduplication).
   - VIP tag, Gold Lobby Aura, +20% Coins/XP, 5 Loadout Presets, or 30-minute Server Boost activates immediately.
   - Re-testing gifting with a simulated recipient disconnect stores a claimable gift credit rather than dropping the purchase.

### B. Importing the 52 `.glb` Weapon Meshes into Roblox Studio

All 52 multi-material weapon meshes (`316–3,032` triangles each) are pre-built in `assets/weapons/*.glb`.

1. Follow [`assets/IMPORT_GUIDE.md`](../assets/IMPORT_GUIDE.md) for orientation (`-Z` forward, `+Y` up), scale, and collision fidelity (`Box` / `CanCollide = false` on viewmodels).
2. In Roblox Studio, open **Home -> Import 3D** (or **Asset Manager -> Bulk Import**) and import the `.glb` files from `assets/weapons/`.
3. Copy each uploaded MeshPart `rbxassetid://...` into the corresponding entry in `src/shared/WeaponConfig.luau` (`meshAssetId`) so `WeaponModels.luau` swaps the procedural 4-layer model with the uploaded Blender mesh automatically.

---

## Step 5 / Bước 5: Automated Future Updates via Roblox Open Cloud (`scripts/publish_roblox.sh`)

Once the first version is published from Roblox Studio, you can push future builds from the terminal with [`scripts/publish_roblox.sh`](../scripts/publish_roblox.sh).

### 1. Create a Least-Privilege Open Cloud API Key

1. Open [create.roblox.com/dashboard/credentials](https://create.roblox.com/dashboard/credentials) -> **Create API Key**.
2. Name it `risevals-ci-publish`.
3. Under **Access Permissions**, add **Experience** -> select **RISEVALS** -> enable ONLY **`universe-places:write`**.
4. Set a reasonable **Expiration** (e.g., 90 days) and optional IP restriction, then copy the generated key once.

### 2. Configure Local `.env` (Never Commit)

```bash
cp .env.example .env
```

Edit `.env` locally (already blocked from git by `.gitignore`):

```dotenv
ROBLOX_UNIVERSE_ID=1234567890
ROBLOX_PLACE_ID=9876543210
ROBLOX_API_KEY=<paste-your-open-cloud-key-here>
ROBLOX_VERSION_TYPE=Published
RISEVALS_PLACE_FILE=risevals.rbxlx
```

### 3. Dry-Run and Live Publish

```bash
# Dry-run: runs typecheck, Lune tests, Rojo build, validates .gitignore & endpoint without uploading
./scripts/publish_roblox.sh --dry-run

# Live publish to Roblox Open Cloud Places API
./scripts/publish_roblox.sh

# Optional: upload as a Saved draft version instead of Published live version
./scripts/publish_roblox.sh --version-type Saved
```

Security guarantees of `scripts/publish_roblox.sh`:
- Refuses to run if `.env` is not ignored by `.gitignore`.
- Parses only allowlisted config keys from `.env` without arbitrary shell sourcing.
- Passes `x-api-key` through `curl --config -` stdin so the API key never appears in command-line logs or process lists (`ps`).
- Runs `npm run typecheck`, `npm test`, and `npm run build` automatically before uploading.
