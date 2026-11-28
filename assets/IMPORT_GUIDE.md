# Hướng dẫn nhập 55 mô hình vũ khí 3D Blender vào Roblox Studio (RISEVALS)

Game **RISEVALS** đã tích hợp sẵn toàn bộ **55 vũ khí 4 lớp chi tiết + tay cầm góc nhìn thứ nhất (`AttachFirstPersonArms`) + bộ phận cơ khí chuyển động (`AnimMag`, `AnimBolt`, `AnimPump`, `AnimCylinder`, `AnimBarrelSpin`, `AnimString`) + mô hình góc nhìn thứ 3 (`BuildWorldModel`) + 12 phụ kiện 3D (Charms) + 24 Skin + 30 Wrap** ngay trong `src/shared/WeaponModels.luau` và `src/shared/WeaponModelSpecs.luau` để chạy ngay khi mở `risevals.rbxlx`. Khi muốn nâng cấp lên lưới 3D `.glb` nguyên bản dựng từ **Blender 5.3** (`scripts/build_weapons_blender.py`):

1. Mở `risevals.rbxlx` trong **Roblox Studio**.
2. Chọn tab **Home → Import 3D** và nhập toàn bộ **55 file `.glb`** trong thư mục `assets/weapons/`:
   - **Primary (17):** `akv_pulse.glb`, `burst_vx.glb`, `breach_12.glb`, `rail_x50.glb`, `arc_bow.glb`, `bolt_xbow.glb`, `hybrid_edge.glb`, `nova_rpg.glb`, `lynx_smg.glb`, `prism_rifle.glb`, `solar_stream.glb`, `arc_launcher.glb`, `titan_gatling.glb`, `chroma_marker.glb`, `vortex_pulse.glb`, `cryo_carbine.glb`, `scepter_nova.glb`
   - **Secondary (12):** `volt_19.glb`, `uzi_flux.glb`, `apex_revolver.glb`, `ion_beam.glb`, `twin_darts.glb`, `ember_flare.glb`, `stub_12.glb`, `vector_spray.glb`, `exo_blaster.glb`, `kinetic_sling.glb`, `phase_warper.glb`, `prism_cannon.glb`
   - **Melee (11):** `aero_katana.glb`, `vortex_scythe.glb`, `shade_dagger.glb`, `aegis_shield.glb`, `pulse_gauntlets.glb`, `cleave_axe.glb`, `rev_saw.glb`, `holo_trowel.glb`, `lance_spear.glb`, `quake_maul.glb`, `shard_edge.glb`
   - **Utility (15):** `pulse_orb.glb`, `prism_smoke.glb`, `solar_pool.glb`, `grapple_hook.glb`, `prism_flash.glb`, `cryo_ray.glb`, `holo_dome.glb`, `bounce_pad.glb`, `pulse_satchel.glb`, `pulse_horn.glb`, `nano_medkit.glb`, `phase_mine.glb`, `recall_stone.glb`, `chaos_dice.glb`, `vital_elixir.glb`
3. Giữ nguyên **Scale Unit = Meters** (`1 stud = 0.28 m`; tất cả 55 file `.glb` đã áp `Bevel` + `WeightedNormal`, `scale = 1`, tam giác hóa + mở UV, hướng mũi vũ khí `-Z` tiến / `+Y` lên theo chuẩn Roblox, mỗi món đều `<= 3.950` tam giác).
4. **12 gói `.fbx` phân tầng sẵn cho Roblox Studio (`assets/weapons_fbx/`):**
   - Bao gồm 12 vũ khí chủ lực: `akv_pulse.fbx`, `rail_x50.fbx`, `breach_12.fbx`, `volt_19.fbx`, `aero_katana.fbx`, `vortex_scythe.fbx`, `nova_rpg.fbx`, `titan_gatling.fbx`, `hybrid_edge.fbx`, `cryo_carbine.fbx`, `quake_maul.fbx`, `arc_bow.fbx`.
   - Mỗi file giữ nguyên cây đối tượng phân tầng dưới `<wid>_Root` (`Chassis`, `MovingParts`, `Joinery_Bolts_Rivets`, `SurfaceGreebles`, `EmissionAccents`) cùng 4 điểm gắn rig (`MuzzlePoint`, `GripAttachment`, `VFX_Emitter`, `HitboxBounds`) để biên tập hoặc gắn animation trực tiếp trong Studio.
5. Sao chép `MeshId` (`rbxassetid://...`) sau khi tải lên và dán vào trường `meshAssetId` tương ứng trong `src/shared/WeaponConfig.luau`. `WeaponModels.Build()` và `WeaponModels.BuildWorldModel()` sẽ tự động chuyển sang `MeshPart` mà vẫn giữ nguyên **Skin + Wrap + 3D Charm + First-Person Arms + MuzzleAttachment**.
6. Xem trước bộ ảnh Cycles chất lượng cao tại `assets/previews/`:
   - `akv_pulse_34.png`, `akv_pulse_side.png` (AK-V Pulse đã áp `Bevel` + `WeightedNormal`)
   - `weapons_flagship_sheet.png` (4 vũ khí chủ lực góc 3/4: `titan_gatling`, `hybrid_edge`, `cryo_carbine`, `quake_maul`)
   - `weapons_lineup_part1.png` (29 vũ khí Primary + Secondary), `weapons_lineup_part2.png` (26 vũ khí Melee + Utility), `weapons_lineup.png` (16 vũ khí cốt lõi)
   - `showcase_aim_fpv.png` (Crosshair-Zoom ADS + 4-Prong X-Hitmarker + Red Enemy Highlight + Blackout Rail-X50 Sniper Scope), `showcase_skins_wraps.png`, `showcase_maps.png`, `showcase_characters.png`
