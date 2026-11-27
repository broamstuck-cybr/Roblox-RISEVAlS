# Hướng dẫn nhập 16 mô hình vũ khí 3D Blender vào Roblox Studio (RISEVALS)

Game **RISEVALS** đã tích hợp sẵn toàn bộ **16 vũ khí 4 lớp chi tiết** trong `src/shared/WeaponModels.luau` để chạy ngay khi mở `risevals.rbxlx`. Khi muốn thay bằng lưới 3D `.glb` nguyên bản dựng từ **Blender 5.3** (`scripts/build_weapons_blender.py`):

1. Mở `risevals.rbxlx` trong **Roblox Studio**.
2. Chọn tab **Home → Import 3D** và nhập cả **16 file `.glb`** trong thư mục `assets/weapons/`:
   - **Primary (4):**
     - `akv_pulse.glb` — **AK-V Pulse** (Súng trường xung tự động)
     - `burst_vx.glb` — **Burst-VX** (Súng trường bullpup 3 viên)
     - `breach_12.glb` — **Breach-12** (Súng săn chiến thuật nạp đạn ống)
     - `rail_x50.glb` — **Rail-X50** (Súng bắn tỉa điện từ 2 thanh dẫn)
   - **Secondary (4):**
     - `volt_19.glb` — **Volt-19** (Súng lục chiến thuật)
     - `uzi_flux.glb` — **Uzi-Flux** (Tiểu liên tốc độ bắn cao)
     - `apex_revolver.glb` — **Apex-6** (Súng ổ xoay 6 viên bắn nhanh)
     - `ion_beam.glb` — **Ion-Beam** (Súng tia năng lượng vô hạn đạn)
   - **Melee (4):**
     - `aero_katana.glb` — **Aero-Katana** (Kiếm năng lượng phản đạn)
     - `vortex_scythe.glb` — **Vortex-Scythe** (Lưỡi hái năng lượng lướt đa hướng)
     - `shade_dagger.glb` — **Shade-Blade** (Đoản đao tốc độ cao đánh sau lưng)
     - `aegis_shield.glb` — **Aegis-Shield** (Khiên Holo chắn đạn phía trước)
   - **Utility (4):**
     - `pulse_orb.glb` — **Pulse-Orb** (Cầu xung lực bật nhảy & sát thương diện rộng)
     - `prism_smoke.glb` — **Prism-Smoke** (Ống khói lăng kính che tầm nhìn & dập nhiệt)
     - `solar_pool.glb` — **Solar-Pool** (Đèn quang nhiệt tạo vùng năng lượng VNG-safe)
     - `grapple_hook.glb` — **Grapple-Hook** (Súng móc kéo động lực 3 chấu)
3. Giữ nguyên **Scale Unit = Meters** (tất cả 16 file đã áp biến đổi `scale = 1`, tam giác hóa + mở UV, hướng mũi vũ khí `-Z` tiến / `+Y` lên theo chuẩn Roblox, mỗi món dưới `4.000` tam giác).
4. Sao chép `MeshId` (`rbxassetid://...`) của từng món sau khi tải lên và dán vào trường `meshAssetId` tương ứng trong `src/shared/WeaponConfig.luau`. `WeaponModels.Build()` sẽ tự động chuyển sang `MeshPart` và vẫn giữ nguyên hỗ trợ **Skin + Wrap + MuzzleAttachment**.
5. Xem trước ảnh sản phẩm tại `assets/previews/weapons_lineup.png`, `assets/previews/akv_pulse_34.png`, `assets/previews/akv_pulse_side.png`, và `assets/previews/weapons_flagship_sheet.png`.
