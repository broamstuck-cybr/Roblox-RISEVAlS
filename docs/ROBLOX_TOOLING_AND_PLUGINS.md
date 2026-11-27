# RISEVALS Roblox Tooling, AI Skills, Architecture & Studio Plugins

Standardized local toolchain, AI skill pack, pure Luau architecture conventions, and Roblox Studio plugin setup for RISEVALS.

---

## 1. Installed Roblox AI Skills

Four MIT-licensed skills from [`afrxo/roblox-agent-skills`](https://github.com/afrxo/roblox-agent-skills) are audited and installed in the user's global agent skills directory (`$SKILLS_DIR`, e.g., `$XDG_CONFIG_HOME/skills` or equivalent agent config root) for automatic skill discovery:

| Skill | Relative Path (`$SKILLS_DIR/`) | Scope & Key References |
| :--- | :--- | :--- |
| `luau-expert` | `luau-expert/SKILL.md` | `--!strict` Luau type system, string union enums + `exhaustiveMatch`, `unknown` narrowing at trust boundaries, `table.freeze` modules, modern idioms, anti-patterns. |
| `roblox-dev` | `roblox-dev/SKILL.md` | Server-authoritative runtime rules, `GetService`, `RemoteEvent`/`RemoteFunction` hardening, `task.*` library, character lifecycle, DataStore session locking + `BindToClose`, `QueryDescendants`, `buffer`, Parallel Luau, performance. |
| `roblox-toolchain` | `roblox-toolchain/SKILL.md` | Rojo `default.project.json` format & sync mapping, Rokit pinning, Wally/Pesde manifests, `luau-lsp` sourcemap + CLI analyze setup, CI templates. |
| `roblox-ui` | `roblox-ui/SKILL.md` | Roblox `GuiObject` primitives (`UDim2`, `AnchorPoint`, `UIListLayout`, `UIGridLayout`, `UIAspectRatioConstraint`), responsive UI design guidelines, Fusion 0.3 reference. |

Each installed skill is self-contained with its `references/` (including `references/integration-policy.md`), `examples/`, and `LICENSE`, and passes YAML frontmatter validation (`name` and `description`).

---

## 2. CLI Toolchain (`rokit.toml`)

All Roblox CLI binaries are pinned in [`rokit.toml`](../rokit.toml) and managed by **Rokit** (`$HOME/.rokit/bin`):

| Tool | Pinned Spec (`rokit.toml`) | Installed Version | Purpose |
| :--- | :--- | :--- | :--- |
| `rokit` | Global toolchain manager | `1.2.0` | Reproducible per-project CLI installation |
| `rojo` | `rojo-rbx/rojo@7.7.1` | `7.7.1` | Filesystem-to-Studio sync (`serve`), place build (`build`), `sourcemap` |
| `lune` | `lune-org/lune@0.11.1` | `0.11.1` | Headless Luau runtime for automated test suites |
| `luau-lsp` | `JohnnyMorganz/luau-lsp@1.70.1` | `1.70.1` | Strict static type checking and editor LSP |
| `wally` | `UpliftGames/wally@0.3.2` | `0.3.2` | Optional Roblox Luau package manager |
| `selene` | `Kampfkarren/selene@0.32.0` | `0.32.0` | Static Luau linter (`selene src/`) |

### Essential Commands

Add Rokit to `PATH` (or prefix commands with `PATH="$HOME/.rokit/bin:$PATH"`):

```bash
# Install pinned tools from rokit.toml
rokit install

# Live sync filesystem with Roblox Studio
rojo serve default.project.json

# Build standalone Roblox Studio place file
rojo build default.project.json -o risevals.rbxlx

# Run headless Lune test suite
lune run tests/run_tests.luau

# Generate sourcemap (gitignored) and run strict Luau type analysis
mkdir -p "$HOME/.rokit/cache"
curl -fsSL https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau \
  -o "$HOME/.rokit/cache/globalTypes.d.luau"
rojo sourcemap default.project.json --output sourcemap.json
luau-lsp analyze \
  --platform roblox \
  --definitions="$HOME/.rokit/cache/globalTypes.d.luau" \
  --sourcemap=sourcemap.json \
  src/
```

Notes:
- `sourcemap.json` and `globalTypes.d.luau` are excluded in `.gitignore` to keep the repository clean.
- `risevals.rbxlx` is kept tracked for one-click opening in Roblox Studio (XML place file; if it grows beyond ~5 MB, move builds to GitHub Releases).

---

## 3. Architecture & Luau Engineering Standards

### 3.1 Pure `--!strict` Service / Controller Architecture (Why Not Knit or Flamework)

- **No Knit:** [`Sleitnick/Knit`](https://github.com/Sleitnick/Knit) was officially archived in July 2024 because dynamic string-keyed lookups (`Knit.GetService("Name")`) break `--!strict` Luau type checking and autocomplete.
- **No Flamework:** Flamework targets `roblox-ts` (TypeScript), whereas RISEVALS is pure `--!strict` Luau + Rojo.
- **Adopted Pattern (Single-Script Typed Bootstrapper):**
  - **Server (`src/server/`):** Single entry script `init.server.luau` statically `require`s typed Service modules (`DataService`, `MatchService`, `CombatService`, `RollbackService`, `ShopService`, `WorldBuilder`) with deterministic `Init()` then `Start()` phases.
  - **Client (`src/client/`):** Single entry script `init.client.luau` statically `require`s typed Controller modules (`MovementController`, `WeaponController`, `ViewmodelController`, `HUDController`) with explicit `Init()` then `Start()` phases.
  - **Shared (`src/shared/`):** Pure configuration, deterministic math (`CombatMath`), localization, weapon/map registries, and typed `Remotes` registry. Never store server secrets or trust client-computed outcomes in `ReplicatedStorage`.

### 3.2 Data Persistence & Session Locking (`ProfileStore`)

- **Official Source:** [`MadStudioRoblox/ProfileStore`](https://github.com/MadStudioRoblox/ProfileStore)
  - License: `Apache-2.0`
  - Version: `1.0.3` (Wally: `lm-loleris/profilestore@1.0.3`)
  - Single-file source: `https://raw.githubusercontent.com/MadStudioRoblox/ProfileStore/main/ProfileStore.luau` (~64.6 KB)
- **Integration Guidance for RISEVALS:**
  - **Recommended:** Vendor `ProfileStore.luau` (preserving its Apache-2.0 license header) under `src/server/Vendor/ProfileStore.luau` (exclude `src/server/Vendor/**` from strict `luau-lsp` lint errors since upstream `ProfileStore.luau` is untyped) and wrap it inside a `--!strict` `DataService.luau`:
    - Call `ProfileStore.New("RISEVALS_PROFILE_V1", PROFILE_TEMPLATE)` on startup (falling back to `.Mock` in offline Studio sessions if needed).
    - On `PlayerAdded`, call `Store:StartSessionAsync("u_" .. player.UserId, { Cancel = function() return player.Parent ~= Players end })`, followed by `profile:AddUserId(player.UserId)` (GDPR compliance), `profile:Reconcile()`, and `profile.OnSessionEnd:Connect(...)` to kick the player cleanly if another server takes ownership.
    - On `PlayerRemoving`, call `profile:EndSession()`. `ProfileStore` automatically handles periodic autosaves and `game:BindToClose` shutdown draining.
  - **If using a custom session-locked `DataService` without vendoring:** Ensure `UpdateAsync` validates existing `_sessionId` + lock timestamp staleness before claiming, runs a periodic `task.spawn`/`task.wait` autosave loop, rejects saves if lock ownership was lost, and drains saves in parallel via `task.spawn` inside `game:BindToClose` (within Roblox's ~30s shutdown budget).
  - Keep pure schema defaults and data migration/reconciliation functions decoupled so headless Lune tests can verify profile invariants without live Roblox `DataStoreService`.

### 3.3 Mandatory Code & Security Rules

1. **Strict Typing:** Begin every first-party module with `--!strict`. Prefer `unknown` + runtime narrowing over `any` at all untrusted boundaries.
2. **Modern `task` Library Only:** Legacy `wait()`, `spawn()`, and `delay()` are banned across `src/`. Always use `task.wait()`, `task.spawn()`, `task.defer()`, `task.delay()`, and `task.cancel()`.
3. **Server Authority:** The client only sends input intent and renders responsive local feedback. The server validates weapon ownership, cooldown/fire rate, ammo, range/LOS, lag-rewind timestamp clamping, damage, currency grants, shop purchases, and loadout switches.
4. **Remote Boundary Validation:** Type every `OnServerEvent` argument as `unknown`, verify `typeof(...)`, finite numbers (`x == x` and `math.abs(x) < math.huge`), enum allowlists, and per-player rate limits before mutating state.
5. **Service & Instance Hygiene:** Fetch Roblox services with `game:GetService("...")` in an alphabetical top block. On the client, pass explicit timeouts to `:WaitForChild(name, 10)`. Clean up connections, threads, and temporary instances via `:Destroy()`.
6. **Compliance (Global + VNG-Safe):** Zero paid random lootboxes/gacha (`hasPaidRandomItems = false`), bloodless holo-sport elimination visuals, and 100% VI/EN localization parity.

---

## 4. Must-Have Roblox Studio Plugins Setup Checklist

Install these verified Roblox Studio plugins before editing maps, viewmodels, animations, or UI inside Studio:

| Plugin | Primary Use in RISEVALS | Setup / Usage Notes |
| :--- | :--- | :--- |
| **Rojo (v7.7.1 Studio Plugin)** | Live two-way script & tree sync with `rojo serve` | Version-match to `rojo` in `rokit.toml`; connect on `localhost:34872`. |
| **Building Tools by F3X** | Fast arena blockout, symmetrical cover placement, multi-axis move/scale/rotate/clone | Lock move grid to `0.5` or `1` stud and rotation to `15°` for clean symmetrical duel lanes. |
| **GapFill & Extrude + ResizeAlign** | Closing geometry seams, mitering angled ramps/walls, aligning structural trim | Use Stravant's GapFill + ResizeAlign on architectural cover edges to eliminate z-fighting and pixel gaps. |
| **Tag Editor (CollectionService)** | Visual tag management for map anchors, spawn pads, jump pads, cover zones | Keep tags consistent with code constants; query via `CollectionService:GetTagged(...)` or `Workspace:QueryDescendants(".TagName")`. |
| **Moon Animator 2 / RigEdit Lite** | Rigging viewmodel weapon joints (`Motor6D`) and authoring equip/reload/inspect/melee animations | Use **RigEdit Lite** to bind weapon slides/magazines/blades to the root handle cleanly; animate with **Moon Animator 2** (or Roblox built-in Animation Editor). |
| **AutoScale Lite** | Responsive HUD conversion (`Offset` -> `Scale` + `UIAspectRatioConstraint`) | Run on every `ScreenGui` container and verify in Studio Device Emulator (`390x844` phone, `1024x768` tablet, `1920x1080` desktop). |
| **Mesh Optimization Tools** | Inspecting imported `.glb` weapon meshes, triangle budgets, collision fidelity, and LODs | Keep weapon `.glb` meshes under `4,000` tris (`<= 2,500` target), set `CollisionFidelity = Box` (or `CanCollide = false` on viewmodels), and verify `DoubleSided` is off unless required. |

### Pre-Playtest Studio Checklist

- [ ] **Rojo sync connected:** Run `rojo serve` and connect the Rojo plugin, or open `risevals.rbxlx` directly.
- [ ] **Lighting & Atmosphere:** Confirm `Lighting.Technology = Future` (or `ShadowMap` fallback for low-GFX toggle), `Atmosphere`, `ColorCorrectionEffect`, and `BloomEffect` are active.
- [ ] **DataStore Studio Access:** Enable *Allow Studio Access to API Services* in Game Settings when testing live DataStore saves (otherwise `DataService` / `ProfileStore.Mock` runs safely in memory).
- [ ] **3D Mesh Import:** Import weapon `.glb` assets from `assets/weapons/` via Studio Asset Manager following `assets/IMPORT_GUIDE.md`; verify horizontal orientation and zero floating parts.
- [ ] **Multi-Device HUD Check:** Test Studio Emulator across Phone (touch controls + auto-shoot rules), Tablet, and PC (16:9 and ultrawide) with both VI and EN language toggles.
