# Hướng dẫn nhập 52 mô hình vũ khí 3D Blender vào Roblox Studio (RISEVALS)

Game **RISEVALS** đã tích hợp sẵn toàn bộ **52 vũ khí 4 lớp chi tiết + 12 phụ kiện 3D (Charms) + 24 Skin + 30 Wrap** ngay trong `src/shared/WeaponModels.luau` và `src/shared/WeaponModelSpecs.luau` để chạy ngay khi mở `risevals.rbxlx`. Khi muốn nâng cấp lên lưới 3D `.glb` nguyên bản dựng từ **Blender 5.3** (`scripts/build_weapons_blender.py`):

1. Mở `risevals.rbxlx` trong **Roblox Studio**.
2. Chọn tab **Home → Import 3D** và nhập toàn bộ **52 file `.glb`** trong thư mục `assets/weapons/`:
   - **Primary (16):** `akv_pulse.glb`, `burst_vx.glb`, `breach_12.glb`, `rail_x50.glb`, `arc_bow.glb`, `bolt_xbow.glb`, `hybrid_edge.glb`, `nova_rpg.glb`, `lynx_smg.glb`, `prism_rifle.glb`, `solar_stream.glb`, `arc_launcher.glb`, `titan_gatling.glb`, `chroma_marker.glb`, `vortex_pulse.glb`, `cryo_carbine.glb`
   - **Secondary (12):** `volt_19.glb`, `uzi_flux.glb`, `apex_revolver.glb`, `ion_beam.glb`, `twin_darts.glb`, `ember_flare.glb`, `stub_12.glb`, `vector_spray.glb`, `exo_blaster.glb`, `kinetic_sling.glb`, `phase_warper.glb`, `prism_cannon.glb`
   - **Melee (10):** `aero_katana.glb`, `vortex_scythe.glb`, `shade_dagger.glb`, `aegis_shield.glb`, `pulse_gauntlets.glb`, `cleave_axe.glb`, `rev_saw.glb`, `holo_trowel.glb`, `lance_spear.glb`, `quake_maul.glb`
   - **Utility (14):** `pulse_orb.glb`, `prism_smoke.glb`, `solar_pool.glb`, `grapple_hook.glb`, `prism_flash.glb`, `cryo_ray.glb`, `holo_dome.glb`, `bounce_pad.glb`, `pulse_satchel.glb`, `pulse_horn.glb`, `nano_medkit.glb`, `phase_mine.glb`, `recall_stone.glb`, `chaos_dice.glb`
3. Giữ nguyên **Scale Unit = Meters** (tất cả 52 file đã áp biến đổi `scale = 1`, tam giác hóa + mở UV, hướng mũi vũ khí `-Z` tiến / `+Y` lên theo chuẩn Roblox, mỗi món đều dưới `4.000` tam giác).
4. Sao chép `MeshId` (`rbxassetid://...`) sau khi tải lên và dán vào trường `meshAssetId` tương ứng trong `src/shared/WeaponConfig.luau`. `WeaponModels.Build()` sẽ tự động chuyển sang `MeshPart` và vẫn giữ nguyên **Skin + Wrap + 3D Charm + MuzzleAttachment**.
5. Xem trước bộ ảnh Cycles chất lượng cao tại `assets/previews/`:
   - `weapons_lineup_part1.png` (28 vũ khí Primary + Secondary)
   - `weapons_lineup_part2.png` (24 vũ khí Melee + Utility)
   - `weapons_lineup.png` (16 vũ khí chủ lực)
   - `weapons_flagship_sheet.png`, `akv_pulse_34.png`, `akv_pulse_side.png`
