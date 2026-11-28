#!/usr/bin/env python3
"""
Standalone Blender 5.3 + Pillow visual showcase renderer for RISEVALS.

Renders 4 high-craft 1600x900 showcase PNGs into assets/previews/:
  1. showcase_skins_wraps.png  (6 Skins & Wraps on akv_pulse & aero_katana)
  2. showcase_maps.png         (2x2 architectural showcase: Sky Court, Vista Bridge, Harbor Docks, Holo-Tower)
  3. showcase_aim_fpv.png      (1st-person ADS POV on Sky Court + authentic HUD + Rail-X50 Scope inset)
  4. showcase_characters.png   (5-character studio lineup: Cyan Striker, Coral VIP, Scout, Aegis Bruiser, Boss)

Run:
  blender --background --python scripts/render_visual_showcase.py
"""

from __future__ import annotations

import math
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
WEAPONS_DIR = ROOT_DIR / "assets" / "weapons"
OUT_PREVIEWS = ROOT_DIR / "assets" / "previews"


# ============================================================================
# PIL COMPOSITING & TYPOGRAPHY PASS (executed via system python3 or direct PIL)
# ============================================================================

def _find_font(bold: bool = True) -> str | None:
    candidates = (
        [
            "/usr/share/fonts/noto/NotoSans-Bold.ttf",
            "/usr/share/fonts/liberation/LiberationSans-Bold.ttf",
            "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        ]
        if bold
        else [
            "/usr/share/fonts/noto/NotoSans-Regular.ttf",
            "/usr/share/fonts/liberation/LiberationSans-Regular.ttf",
            "/usr/share/fonts/TTF/DejaVuSans.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        ]
    )
    for path in candidates:
        if os.path.isfile(path):
            return path
    return None


def run_pil_composite(tmp_dir: Path, out_dir: Path) -> None:
    from PIL import Image, ImageDraw, ImageFont

    font_bold_path = _find_font(bold=True)
    font_reg_path = _find_font(bold=False)

    def load_font(size: int, bold: bool = True):
        fpath = font_bold_path if bold else font_reg_path
        if fpath:
            return ImageFont.truetype(fpath, size)
        return ImageFont.load_default()

    f_title = load_font(26, True)
    f_sub = load_font(15, False)
    f_card = load_font(20, True)
    f_tag = load_font(13, True)
    f_hud_lg = load_font(28, True)
    f_hud_md = load_font(18, True)
    f_hud_sm = load_font(14, True)
    f_hud_xs = load_font(12, True)

    def draw_pill(
        draw: ImageDraw.ImageDraw,
        box: tuple[int, int, int, int],
        fill: tuple[int, int, int, int],
        outline: tuple[int, int, int, int] | None = None,
        radius: int = 10,
        width: int = 2,
    ) -> None:
        draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)

    def draw_header(img: Image.Image, title: str, subtitle: str) -> None:
        overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(overlay)
        d.rectangle((0, 0, img.width, 64), fill=(11, 16, 26, 215))
        d.line((0, 64, img.width, 64), fill=(0, 229, 255, 190), width=2)
        d.text((28, 12), title, font=f_title, fill=(240, 246, 255, 255))
        d.text((28, 42), subtitle, font=f_sub, fill=(148, 163, 184, 255))
        badge_box = (img.width - 210, 16, img.width - 26, 48)
        draw_pill(d, badge_box, (18, 28, 44, 230), (0, 229, 255, 200), radius=8, width=1)
        d.text((img.width - 194, 24), "RISEVALS · HOLO-SPORT", font=f_tag, fill=(0, 229, 255, 255))
        img.alpha_composite(overlay)

    # ------------------------------------------------------------------
    # 1. SKINS & WRAPS SHOWCASE (2x3)
    # ------------------------------------------------------------------
    if (tmp_dir / "skins_raw.png").exists():
        skins_raw = Image.open(tmp_dir / "skins_raw.png").convert("RGBA")
        overlay = Image.new("RGBA", skins_raw.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(overlay)
        # Subtle 2x3 divider lines below header
        top_y = 66
        mid_y = top_y + (skins_raw.height - top_y) // 2
        col_w = skins_raw.width // 3
        d.line((0, mid_y, skins_raw.width, mid_y), fill=(56, 74, 102, 130), width=2)
        d.line((col_w, top_y, col_w, skins_raw.height), fill=(56, 74, 102, 130), width=2)
        d.line((col_w * 2, top_y, col_w * 2, skins_raw.height), fill=(56, 74, 102, 130), width=2)

        skin_cards = [
            (0, 0, "HOLO CYAN", "AK-V Pulse · Starter", "COMMON", (0, 229, 255, 255)),
            (1, 0, "AEGIS GOLD", "AK-V Pulse · Metal", "LEGENDARY", (255, 196, 36, 255)),
            (2, 0, "EMERALD PULSE", "AK-V Pulse · Neon Trim", "RARE", (54, 242, 154, 255)),
            (0, 1, "CRIMSON SPORT", "AK-V Pulse · Pro Wrap", "RARE", (255, 84, 68, 255)),
            (1, 1, "OBSIDIAN ICE", "Aero-Katana · Glass Coat", "LEGENDARY", (56, 189, 248, 255)),
            (2, 1, "VOID MATTER", "Aero-Katana · Mastery", "MYTHICAL", (232, 121, 249, 255)),
        ]
        for col, row, name, sub, tier, accent in skin_cards:
            x0 = col * col_w + 18
            y0 = (mid_y if row == 0 else skins_raw.height) - 72
            draw_pill(d, (x0, y0, x0 + col_w - 36, y0 + 56), (12, 18, 30, 215), (accent[0], accent[1], accent[2], 185), radius=10, width=2)
            d.rectangle((x0 + 10, y0 + 11, x0 + 15, y0 + 45), fill=accent)
            d.text((x0 + 26, y0 + 8), name, font=f_card, fill=(244, 248, 255, 255))
            d.text((x0 + 26, y0 + 33), sub, font=f_hud_xs, fill=(160, 178, 204, 255))
            tw = int(d.textlength(tier, font=f_tag)) + 20
            tx1 = x0 + col_w - 48
            draw_pill(d, (tx1 - tw, y0 + 15, tx1, y0 + 41), (accent[0], accent[1], accent[2], 42), accent, radius=6, width=1)
            d.text((tx1 - tw + 10, y0 + 20), tier, font=f_tag, fill=accent)

        skins_raw.alpha_composite(overlay)
        draw_header(
            skins_raw,
            "SKINS & UNIVERSAL WRAPS GALLERY",
            "6 authentic RISEVALS finishes rendered on AK-V Pulse & Aero-Katana · Direct Unlock / Zero Lootboxes",
        )
        skins_raw.convert("RGB").save(out_dir / "showcase_skins_wraps.png", optimize=True)

    # ------------------------------------------------------------------
    # 2. 4-MAP ARCHITECTURAL SHOWCASE (2x2)
    # ------------------------------------------------------------------
    if (tmp_dir / "map_sky_court.png").exists():
        canvas = Image.new("RGBA", (1600, 900), (11, 16, 26, 255))
        map_panels = [
            ("map_sky_court.png", 0, 64, "SKY COURT (ARENA)", "Balanced 1v1-5v5 · Twin Slide Ramps · Smoked Glass Court", (0, 229, 255, 255)),
            ("map_vista_bridge.png", 800, 64, "VISTA BRIDGE", "Long-Range Overpass · Climbable Transit Shuttle · Suspension Pylons", (255, 180, 48, 255)),
            ("map_harbor_docks.png", 0, 482, "HARBOR DOCKS", "Vertical Maritime Pier · 4 Sniper Warehouses · Explosive Canisters", (255, 96, 82, 255)),
            ("map_holo_tower.png", 800, 482, "HOLO-TOWER (PvE CO-OP)", "10-Wave Co-Op Arena · 6 Bot Portals · Central Nexus Overlord Pedestal", (192, 132, 252, 255)),
        ]
        d_map = ImageDraw.Draw(canvas)
        for fname, px, py, title, desc, accent in map_panels:
            panel = Image.open(tmp_dir / fname).convert("RGBA").resize((796, 414), Image.Resampling.LANCZOS)
            canvas.alpha_composite(panel, (px + 2, py + 2))
            ov = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
            dm = ImageDraw.Draw(ov)
            bx0, by0, bx1, by1 = px + 14, py + 344, px + 784, py + 404
            draw_pill(dm, (bx0, by0, bx1, by1), (10, 16, 27, 218), (accent[0], accent[1], accent[2], 185), radius=10, width=2)
            dm.rectangle((bx0 + 10, by0 + 12, bx0 + 15, by1 - 12), fill=accent)
            dm.text((bx0 + 26, by0 + 9), title, font=f_card, fill=(244, 248, 255, 255))
            dm.text((bx0 + 26, by0 + 35), desc, font=f_hud_xs, fill=(180, 196, 220, 255))
            canvas.alpha_composite(ov)
        d_map.line((800, 64, 800, 900), fill=(0, 229, 255, 170), width=3)
        d_map.line((0, 482, 1600, 482), fill=(0, 229, 255, 170), width=3)
        draw_header(
            canvas,
            "COMPETITIVE ARENAS & PvE HOLO-TOWER SHOWCASE",
            "4 of 29 symmetrical non-overlapping 4-layer Holo-Sport arenas (18 Regular · 7 Big · 2 Experimental · Spleef · PvE)",
        )
        canvas.convert("RGB").save(out_dir / "showcase_maps.png", optimize=True)

    # ------------------------------------------------------------------
    # 3. FIRST-PERSON CROSSHAIR-ZOOM ADS + 4-PRONG X-HITMARKER + REAL SNIPER SCOPE INSET
    # ------------------------------------------------------------------
    if (tmp_dir / "aim_fpv_raw.png").exists() and (tmp_dir / "aim_scope_raw.png").exists():
        fpv = Image.open(tmp_dir / "aim_fpv_raw.png").convert("RGBA")
        scope_raw = Image.open(tmp_dir / "aim_scope_raw.png").convert("RGBA")
        ov = Image.new("RGBA", fpv.size, (0, 0, 0, 0))
        dh = ImageDraw.Draw(ov)

        dh.rectangle((0, 0, 1600, 4), fill=(0, 229, 255, 90))

        # Top-Center Scoreboard: 3 - 2 · ROUND 6 · FIRST TO 5
        draw_pill(dh, (550, 18, 1050, 82), (12, 18, 30, 220), (0, 229, 255, 180), radius=14, width=2)
        draw_pill(dh, (568, 28, 636, 72), (0, 180, 220, 55), (0, 229, 255, 230), radius=10, width=2)
        dh.text((594, 34), "3", font=f_hud_lg, fill=(0, 229, 255, 255))
        draw_pill(dh, (964, 28, 1032, 72), (255, 84, 68, 55), (255, 84, 68, 230), radius=10, width=2)
        dh.text((990, 34), "2", font=f_hud_lg, fill=(255, 84, 68, 255))
        dh.text((692, 26), "ROUND 6  ·  FIRST TO 5", font=f_hud_md, fill=(242, 247, 255, 255))
        dh.text((735, 52), "SKY COURT  ·  01:42", font=f_hud_sm, fill=(148, 163, 184, 255))

        # Top-Left Killfeed & Crosshair-Zoom ADS Mode Pill
        draw_pill(dh, (24, 22, 360, 58), (12, 18, 30, 208), (56, 74, 102, 180), radius=8, width=1)
        dh.text((38, 31), "You", font=f_hud_sm, fill=(0, 229, 255, 255))
        dh.text((74, 31), "[AK-V Pulse HS]", font=f_hud_sm, fill=(255, 196, 36, 255))
        dh.text((206, 31), ">>  Rival_02", font=f_hud_sm, fill=(255, 84, 68, 255))

        draw_pill(dh, (24, 68, 360, 98), (12, 18, 30, 192), (0, 229, 255, 155), radius=8, width=1)
        dh.text((38, 76), "CROSSHAIR-ZOOM ADS · ENEMY HIGHLIGHT", font=f_hud_xs, fill=(0, 229, 255, 255))

        # Unobstructed Center Dynamic Cyan Crosshair + Crisp 4-Prong Animated X-Hitmarker
        cx, cy = 800, 450
        gap, arm = 9, 13
        for x0, y0, x1, y1 in [
            (cx - gap - arm, cy, cx - gap, cy),
            (cx + gap, cy, cx + gap + arm, cy),
            (cx, cy - gap - arm, cx, cy - gap),
            (cx, cy + gap, cx, cy + gap + arm),
        ]:
            dh.line((x0, y0, x1, y1), fill=(6, 10, 18, 230), width=5)
            dh.line((x0, y0, x1, y1), fill=(0, 238, 255, 255), width=2)
        dh.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=(255, 255, 255, 255))
        # Crisp 4-Prong Diagonal X-Hitmarker (+-45 deg, dark halo + radiant Gold headshot pulse)
        for dx, dy in [(-1, -1), (1, -1), (-1, 1), (1, 1)]:
            dh.line((cx + dx * 8, cy + dy * 8, cx + dx * 21, cy + dy * 21), fill=(16, 12, 6, 235), width=6)
            dh.line((cx + dx * 8, cy + dy * 8, cx + dx * 21, cy + dy * 21), fill=(255, 208, 42, 255), width=3)
        # Floating golden headshot damage popup
        draw_pill(dh, (cx + 30, cy - 54, cx + 214, cy - 22), (20, 16, 8, 222), (255, 204, 36, 235), radius=8, width=2)
        dh.text((cx + 42, cy - 47), "-15 HEADSHOT!", font=f_hud_sm, fill=(255, 216, 62, 255))

        # Right Inset Mini-Panel: Real Blacked-Out Circular Rail-X50 Sniper Scope ADS View
        ix0, iy0, iw, ih = 1132, 112, 440, 276
        draw_pill(dh, (ix0 - 8, iy0 - 34, ix0 + iw + 8, iy0 + ih + 34), (6, 8, 14, 245), (0, 229, 255, 215), radius=14, width=2)
        dh.text((ix0 + 4, iy0 - 25), "RAIL-X50 · 3.0x BLACKOUT SNIPER SCOPE", font=f_tag, fill=(0, 229, 255, 255))
        dh.text((ix0 + 4, iy0 + ih + 9), "50 Body / 150 HS · 0-Frame Quickscope · Auto-Shoot OFF", font=f_hud_xs, fill=(176, 194, 220, 255))
        fpv.alpha_composite(ov)

        scope_resized = scope_raw.resize((iw, ih), Image.Resampling.LANCZOS)
        # True 100% OPAQUE BLACK scope surround mask (real circular sniper scope blackout)
        scope_ov = Image.new("RGBA", (iw, ih), (0, 0, 0, 0))
        ds = ImageDraw.Draw(scope_ov)
        scx, scy = iw // 2, ih // 2
        rad = min(iw, ih) // 2 - 10
        mask_ring = Image.new("RGBA", (iw, ih), (0, 0, 0, 255))
        dm_r = ImageDraw.Draw(mask_ring)
        dm_r.ellipse((scx - rad, scy - rad, scx + rad, scy + rad), fill=(0, 0, 0, 0))
        scope_resized.alpha_composite(mask_ring)
        # Heavy metallic scope lens rim + subtle inner glass sheen ring
        ds.ellipse((scx - rad - 3, scy - rad - 3, scx + rad + 3, scy + rad + 3), outline=(28, 36, 48, 255), width=6)
        ds.ellipse((scx - rad + 2, scy - rad + 2, scx + rad - 2, scy + rad - 2), outline=(0, 229, 255, 165), width=1)
        # Full-diameter thin sniper stadia crosshair lines + fine mil-dot ticks
        ds.line((scx - rad, scy, scx + rad, scy), fill=(12, 16, 22, 235), width=2)
        ds.line((scx, scy - rad, scx, scy + rad), fill=(12, 16, 22, 235), width=2)
        ds.line((scx - rad, scy, scx - 8, scy), fill=(0, 229, 255, 190), width=1)
        ds.line((scx + 8, scy, scx + rad, scy), fill=(0, 229, 255, 190), width=1)
        ds.line((scx, scy - rad, scx, scy - 8), fill=(0, 229, 255, 190), width=1)
        ds.line((scx, scy + 8, scx, scy + rad), fill=(0, 229, 255, 190), width=1)
        for step in (-84, -63, -42, -21, 21, 42, 63, 84):
            tick = 6 if abs(step) == 42 else 4
            ds.line((scx + step, scy - tick, scx + step, scy + tick), fill=(14, 18, 24, 240), width=2)
            ds.line((scx - tick, scy + step, scx + tick, scy + step), fill=(14, 18, 24, 240), width=2)
            ds.line((scx + step, scy - tick + 1, scx + step, scy + tick - 1), fill=(0, 229, 255, 220), width=1)
            ds.line((scx - tick + 1, scy + step, scx + tick - 1, scy + step), fill=(0, 229, 255, 220), width=1)
        # Sharp crimson center aiming dot
        ds.ellipse((scx - 3, scy - 3, scx + 3, scy + 3), fill=(255, 72, 64, 255))
        scope_resized.alpha_composite(scope_ov)
        fpv.alpha_composite(scope_resized, (ix0, iy0))

        # Bottom-Center HUD: 150/150 HP Bar + 18/100 Ammo + 4-Slot Hotbar + [F] Melee & [E] Utility Quick Pills
        ov2 = Image.new("RGBA", fpv.size, (0, 0, 0, 0))
        db = ImageDraw.Draw(ov2)
        draw_pill(db, (450, 728, 868, 780), (12, 18, 30, 224), (54, 242, 154, 185), radius=12, width=2)
        db.text((468, 742), "HP", font=f_hud_md, fill=(54, 242, 154, 255))
        draw_pill(db, (506, 742, 744, 766), (24, 34, 52, 230), None, radius=6)
        draw_pill(db, (506, 742, 744, 766), (34, 212, 134, 255), None, radius=6)
        db.text((758, 741), "150 / 150", font=f_hud_md, fill=(242, 248, 255, 255))

        draw_pill(db, (884, 728, 1150, 780), (12, 18, 30, 224), (0, 229, 255, 185), radius=12, width=2)
        db.text((906, 738), "18", font=f_hud_lg, fill=(245, 250, 255, 255))
        db.text((954, 744), "/ 100", font=f_hud_md, fill=(148, 163, 184, 255))
        db.text((1034, 745), "AUTO", font=f_tag, fill=(0, 229, 255, 255))

        # Flanking Quick-Action Pills: [F] Melee (left) and [E] Utility (right)
        draw_pill(db, (306, 792, 438, 860), (12, 18, 30, 222), (54, 242, 154, 200), radius=10, width=2)
        draw_pill(db, (318, 804, 344, 830), (54, 242, 154, 235), None, radius=6)
        db.text((326, 809), "F", font=f_hud_sm, fill=(10, 16, 26, 255))
        db.text((352, 806), "MELEE", font=f_hud_sm, fill=(244, 248, 255, 255))
        db.text((352, 832), "QUICK SLASH", font=f_hud_xs, fill=(54, 242, 154, 230))

        draw_pill(db, (1162, 792, 1298, 860), (12, 18, 30, 222), (255, 180, 48, 200), radius=10, width=2)
        draw_pill(db, (1174, 804, 1200, 830), (255, 180, 48, 235), None, radius=6)
        db.text((1182, 809), "E", font=f_hud_sm, fill=(10, 16, 26, 255))
        db.text((1208, 806), "UTILITY", font=f_hud_sm, fill=(244, 248, 255, 255))
        db.text((1208, 832), "QUICK CAST", font=f_hud_xs, fill=(255, 196, 62, 230))

        # 4-Slot Hotbar
        slots = [
            ("1", "AK-V Pulse", "PRIMARY", True),
            ("2", "Volt-19", "SECONDARY", False),
            ("3", "Aero-Katana", "MELEE", False),
            ("4", "Pulse-Orb", "UTILITY", False),
        ]
        sx = 450
        sw = 168
        for idx, (num, wname, wrole, active) in enumerate(slots):
            x0 = sx + idx * (sw + 9)
            y0 = 792
            bg = (16, 38, 54, 232) if active else (12, 18, 30, 205)
            border = (0, 229, 255, 255) if active else (62, 78, 104, 175)
            draw_pill(db, (x0, y0, x0 + sw, y0 + 68), bg, border, radius=10, width=2 if active else 1)
            draw_pill(db, (x0 + 10, y0 + 10, x0 + 34, y0 + 34), (0, 229, 255, 235) if active else (36, 48, 68, 220), None, radius=6)
            db.text((x0 + 18, y0 + 14), num, font=f_hud_sm, fill=(10, 16, 26, 255) if active else (210, 224, 240, 255))
            db.text((x0 + 44, y0 + 12), wname, font=f_hud_sm, fill=(245, 250, 255, 255))
            db.text((x0 + 44, y0 + 38), wrole, font=f_hud_xs, fill=(0, 229, 255, 230) if active else (130, 148, 175, 255))

        fpv.alpha_composite(ov2)
        fpv.convert("RGB").save(out_dir / "showcase_aim_fpv.png", optimize=True)

    # ------------------------------------------------------------------
    # 4. CHARACTERS & PvE BOTS LINEUP
    # ------------------------------------------------------------------
    if (tmp_dir / "characters_raw.png").exists():
        chars = Image.open(tmp_dir / "characters_raw.png").convert("RGBA")
        ovc = Image.new("RGBA", chars.size, (0, 0, 0, 0))
        dc = ImageDraw.Draw(ovc)
        char_cards = [
            (22, "TEAM CYAN STRIKER", "AK-V Pulse + Stowed Aegis", "PLAYABLE R15", (0, 229, 255, 255)),
            (338, "TEAM CORAL VIP", "Rail-X50 · Solar Gold Aura", "VIP 149 R$", (255, 196, 36, 255)),
            (654, "PvE HOLO-SCOUT", "80 HP · Vortex-Scythe", "WAVE 1-10 BOT", (54, 242, 154, 255)),
            (970, "PvE HOLO-AEGIS", "240 HP · 40% Front Shield", "BRUISER BOT", (255, 152, 32, 255)),
            (1286, "NEXUS OVERLORD", "1,500 HP · Laser & Orbs", "WAVE-10 BOSS", (192, 132, 252, 255)),
        ]
        cw = 294
        for x0, cname, csub, ctag, accent in char_cards:
            y0 = 788
            draw_pill(dc, (x0, y0, x0 + cw, y0 + 92), (11, 17, 29, 228), (accent[0], accent[1], accent[2], 200), radius=11, width=2)
            dc.rectangle((x0 + 10, y0 + 12, x0 + 15, y0 + 80), fill=accent)
            dc.text((x0 + 25, y0 + 10), cname, font=f_hud_md, fill=(244, 248, 255, 255))
            dc.text((x0 + 25, y0 + 38), csub, font=f_hud_xs, fill=(176, 194, 220, 255))
            draw_pill(dc, (x0 + 25, y0 + 60, x0 + 165, y0 + 82), (18, 26, 42, 240), accent, radius=5, width=1)
            dc.text((x0 + 34, y0 + 64), ctag, font=f_hud_xs, fill=accent)

        chars.alpha_composite(ovc)
        draw_header(
            chars,
            "CHARACTERS & PvE HOLO-TOWER BOTS LINEUP",
            "Stylized Roblox R15 Holo-Sport Duelists, VIP Gold Aura, and Bloodless PvE Holo-Tower Enemies (Wave 1-10 Boss)",
        )
        chars.convert("RGB").save(out_dir / "showcase_characters.png", optimize=True)


# ============================================================================
# BLENDER 5.3 CYCLES 3D RENDERERS
# ============================================================================

def run_blender_renders() -> None:
    import bmesh
    import bpy
    from mathutils import Euler, Matrix, Vector

    def srgb_to_linear(c: float) -> float:
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    def rgb(r: int, g: int, b: int) -> tuple[float, float, float, float]:
        return (srgb_to_linear(r / 255.0), srgb_to_linear(g / 255.0), srgb_to_linear(b / 255.0), 1.0)

    def make_mat(
        name: str,
        color: tuple[int, int, int],
        metallic: float = 0.1,
        roughness: float = 0.42,
        emission: tuple[int, int, int] | None = None,
        emission_strength: float = 0.0,
        alpha: float = 1.0,
        coat: float = 0.0,
    ) -> bpy.types.Material:
        mat = bpy.data.materials.new(name=name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf is not None:
            bsdf.inputs["Base Color"].default_value = rgb(*color)
            bsdf.inputs["Metallic"].default_value = metallic
            bsdf.inputs["Roughness"].default_value = roughness
            if "Coat Weight" in bsdf.inputs:
                bsdf.inputs["Coat Weight"].default_value = coat
            if emission is not None and emission_strength > 0.0:
                bsdf.inputs["Emission Color"].default_value = rgb(*emission)
                bsdf.inputs["Emission Strength"].default_value = emission_strength
            if alpha < 1.0 and "Alpha" in bsdf.inputs:
                bsdf.inputs["Alpha"].default_value = alpha
        return mat

    def reset_scene(res_x: int = 1600, res_y: int = 900, samples: int = 24, bg_rgb: tuple[int, int, int] = (14, 20, 32), bg_strength: float = 0.85, exposure: float = 0.25) -> bpy.types.Scene:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = samples
        scene.cycles.use_denoising = True
        scene.cycles.max_bounces = 4
        scene.cycles.diffuse_bounces = 2
        scene.cycles.glossy_bounces = 2
        scene.render.resolution_x = res_x
        scene.render.resolution_y = res_y
        scene.render.film_transparent = False
        vt_items = [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items]
        scene.view_settings.view_transform = "AgX" if "AgX" in vt_items else "Filmic"
        scene.view_settings.exposure = exposure
        world = bpy.data.worlds.new("ShowcaseWorld")
        world.use_nodes = True
        bg = world.node_tree.nodes.get("Background")
        if bg is not None:
            bg.inputs["Color"].default_value = rgb(*bg_rgb)
            bg.inputs["Strength"].default_value = bg_strength
        scene.world = world
        return scene

    def add_area_light(name: str, loc: tuple[float, float, float], target: tuple[float, float, float], energy: float, size: float, color: tuple[float, float, float]) -> None:
        ldata = bpy.data.lights.new(name=name, type="AREA")
        ldata.energy = energy
        ldata.size = size
        ldata.color = color
        lobj = bpy.data.objects.new(name, ldata)
        bpy.context.collection.objects.link(lobj)
        lobj.location = Vector(loc)
        lobj.rotation_euler = (Vector(target) - lobj.location).to_track_quat("-Z", "Y").to_euler()

    def add_sun(name: str, rot_deg: tuple[float, float, float], energy: float, color: tuple[float, float, float]) -> None:
        ldata = bpy.data.lights.new(name=name, type="SUN")
        ldata.energy = energy
        ldata.color = color
        ldata.angle = math.radians(1.5)
        lobj = bpy.data.objects.new(name, ldata)
        bpy.context.collection.objects.link(lobj)
        lobj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")

    def add_box(
        name: str,
        size: tuple[float, float, float],
        loc: tuple[float, float, float],
        mat: bpy.types.Material,
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        bevel: float = 0.0,
        parent: bpy.types.Object | None = None,
    ) -> bpy.types.Object:
        mesh = bpy.data.meshes.new(name)
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
        if bevel > 0.0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(mat)
        obj.location = Vector(loc)
        obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        if parent is not None:
            obj.parent = parent
        return obj

    def add_cyl(
        name: str,
        radius: float,
        depth: float,
        loc: tuple[float, float, float],
        mat: bpy.types.Material,
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        segs: int = 24,
        parent: bpy.types.Object | None = None,
    ) -> bpy.types.Object:
        mesh = bpy.data.meshes.new(name)
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=radius, radius2=radius, depth=depth)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(mat)
        obj.location = Vector(loc)
        obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        if parent is not None:
            obj.parent = parent
        return obj

    def add_ring(
        name: str,
        major_r: float,
        minor_r: float,
        loc: tuple[float, float, float],
        mat: bpy.types.Material,
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        segs: int = 40,
        parent: bpy.types.Object | None = None,
    ) -> bpy.types.Object:
        mesh = bpy.data.meshes.new(name)
        bm = bmesh.new()
        minor_segs = 12
        rings = []
        for i in range(segs):
            theta = (2.0 * math.pi * i) / segs
            ct, st = math.cos(theta), math.sin(theta)
            ring = []
            for j in range(minor_segs):
                phi = (2.0 * math.pi * j) / minor_segs
                r = major_r + minor_r * math.cos(phi)
                v = bm.verts.new((r * ct, r * st, minor_r * math.sin(phi)))
                ring.append(v)
            rings.append(ring)
        for i in range(segs):
            r0 = rings[i]
            r1 = rings[(i + 1) % segs]
            for j in range(minor_segs):
                jn = (j + 1) % minor_segs
                bm.faces.new((r0[j], r1[j], r1[jn], r0[jn]))
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(mat)
        obj.location = Vector(loc)
        obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        if parent is not None:
            obj.parent = parent
        return obj

    def render_cam(
        scene: bpy.types.Scene,
        out_path: Path,
        loc: tuple[float, float, float],
        target: tuple[float, float, float],
        lens: float = 42.0,
        ortho_scale: float | None = None,
    ) -> None:
        cdata = bpy.data.cameras.new("Cam")
        if ortho_scale is not None:
            cdata.type = "ORTHO"
            cdata.ortho_scale = ortho_scale
        else:
            cdata.type = "PERSP"
            cdata.lens = lens
        cdata.clip_start = 0.05
        cdata.clip_end = 1000.0
        cam = bpy.data.objects.new("Cam", cdata)
        bpy.context.collection.objects.link(cam)
        cam.location = Vector(loc)
        cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.camera = cam
        scene.render.filepath = str(out_path)
        bpy.ops.render.render(write_still=True)
        bpy.data.objects.remove(cam, do_unlink=True)

    def import_weapon(
        glb_name: str,
        target_span: float,
        center: tuple[float, float, float],
        rot_deg: tuple[float, float, float],
        skin_override: dict[str, tuple[tuple[int, int, int], float, float, float, float]] | None = None,
    ) -> tuple[bpy.types.Object, list[bpy.types.Object]]:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(WEAPONS_DIR / f"{glb_name}.glb"))
        added = [o for o in bpy.data.objects if o not in before]
        roots = [o for o in added if o.parent is None]
        holder = bpy.data.objects.new(f"Wep_{glb_name}", None)
        bpy.context.collection.objects.link(holder)
        holder.rotation_mode = "XYZ"
        for r in roots:
            r.parent = holder
        holder.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        bpy.context.view_layer.update()
        meshes = [o for o in added if o.type == "MESH"]
        pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
        mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        span = max((mx - mn).x, (mx - mn).y, (mx - mn).z, 1e-4)
        s = target_span / span
        holder.scale = Vector((s, s, s))
        bpy.context.view_layer.update()
        pts2 = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
        mn2 = Vector((min(p.x for p in pts2), min(p.y for p in pts2), min(p.z for p in pts2)))
        mx2 = Vector((max(p.x for p in pts2), max(p.y for p in pts2), max(p.z for p in pts2)))
        mid = (mn2 + mx2) * 0.5
        holder.location += Vector(center) - mid
        bpy.context.view_layer.update()

        if skin_override is not None:
            for obj in meshes:
                for slot_idx, mat in enumerate(obj.data.materials):
                    if mat is None:
                        continue
                    base_name = mat.name.split(".")[0]
                    # Clone material per weapon copy so skins stay isolated
                    mcopy = mat.copy()
                    obj.data.materials[slot_idx] = mcopy
                    bsdf = mcopy.node_tree.nodes.get("Principled BSDF") if mcopy.use_nodes else None
                    if bsdf is None:
                        continue
                    for key, (col, met, rough, emit_s, coat_w) in skin_override.items():
                        if key in base_name:
                            bsdf.inputs["Base Color"].default_value = rgb(*col)
                            bsdf.inputs["Metallic"].default_value = met
                            bsdf.inputs["Roughness"].default_value = rough
                            if "Coat Weight" in bsdf.inputs:
                                bsdf.inputs["Coat Weight"].default_value = coat_w
                            if emit_s > 0.0:
                                bsdf.inputs["Emission Color"].default_value = rgb(*col)
                                bsdf.inputs["Emission Strength"].default_value = emit_s
                            break
        return holder, meshes

    # ------------------------------------------------------------------
    # BUILD STYLIZED ROBLOX R15 HOLO-SPORT CHARACTER / BOT
    # ------------------------------------------------------------------
    def build_r15_character(
        name: str,
        base_loc: tuple[float, float, float],
        scale: float,
        suit_rgb: tuple[int, int, int],
        armor_rgb: tuple[int, int, int],
        accent_rgb: tuple[int, int, int],
        facing_deg: float = 0.0,
        is_bot: bool = False,
        is_heavy: bool = False,
        is_boss: bool = False,
        vip_gold_aura: bool = False,
    ) -> bpy.types.Object:
        root = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(root)
        root.location = Vector(base_loc)
        root.rotation_euler = Euler((0.0, 0.0, math.radians(facing_deg)), "XYZ")

        m_suit = make_mat(f"{name}_Suit", suit_rgb, metallic=0.18, roughness=0.45)
        m_armor = make_mat(f"{name}_Armor", armor_rgb, metallic=0.45 if not is_boss else 0.72, roughness=0.28, coat=0.25)
        m_dark = make_mat(f"{name}_Dark", (14, 18, 28), metallic=0.35, roughness=0.4)
        m_accent = make_mat(f"{name}_Accent", accent_rgb, metallic=0.1, roughness=0.2, emission=accent_rgb, emission_strength=6.5)
        m_gold = make_mat(f"{name}_Gold", (245, 190, 42), metallic=0.88, roughness=0.2, emission=(255, 200, 60), emission_strength=4.5)

        w_mult = 1.24 if is_heavy else (1.16 if is_boss else 1.0)
        s = scale

        # Legs (Upper + Lower + Boots)
        for side in (-1, 1):
            lx = side * 0.21 * w_mult * s
            add_box(f"{name}_Boot_{side}", (0.31 * w_mult * s, 0.36 * s, 0.22 * s), (lx, -0.02 * s, 0.11 * s), m_dark, bevel=0.02 * s, parent=root)
            add_box(f"{name}_Shin_{side}", (0.28 * w_mult * s, 0.29 * s, 0.44 * s), (lx, 0.0, 0.44 * s), m_suit, bevel=0.02 * s, parent=root)
            add_box(f"{name}_Knee_{side}", (0.26 * w_mult * s, 0.10 * s, 0.13 * s), (lx, -0.14 * s, 0.65 * s), m_armor, bevel=0.015 * s, parent=root)
            add_box(f"{name}_Thigh_{side}", (0.30 * w_mult * s, 0.31 * s, 0.44 * s), (lx, 0.0, 0.87 * s), m_suit, bevel=0.02 * s, parent=root)
            add_box(f"{name}_LegTrim_{side}", (0.04 * s, 0.22 * s, 0.32 * s), (lx + side * 0.14 * w_mult * s, 0.0, 0.48 * s), m_accent, parent=root)

        # Pelvis / Belt
        add_box(f"{name}_Pelvis", (0.76 * w_mult * s, 0.36 * s, 0.22 * s), (0.0, 0.0, 1.15 * s), m_dark, bevel=0.025 * s, parent=root)
        add_box(f"{name}_BeltGlow", (0.22 * s, 0.06 * s, 0.09 * s), (0.0, -0.18 * s, 1.15 * s), m_accent, parent=root)

        # Torso + Chest Armor Plate + Glowing Core
        add_box(f"{name}_Torso", (0.82 * w_mult * s, 0.40 * s, 0.72 * s), (0.0, 0.0, 1.60 * s), m_suit, bevel=0.03 * s, parent=root)
        add_box(f"{name}_ChestPlate", (0.76 * w_mult * s, 0.46 * s, 0.46 * s), (0.0, -0.02 * s, 1.69 * s), m_armor, bevel=0.035 * s, parent=root)
        core_sz = (0.24 * s, 0.06 * s, 0.24 * s) if is_boss else (0.18 * s, 0.05 * s, 0.12 * s)
        add_box(f"{name}_Core", core_sz, (0.0, -0.24 * s, 1.72 * s), m_accent, bevel=0.01 * s, parent=root)

        # Arms + Pauldrons + Wrist Cuffs
        for side in (-1, 1):
            ax = side * (0.58 * w_mult) * s
            add_box(f"{name}_Pauldron_{side}", (0.34 * w_mult * s, 0.42 * s, 0.26 * s), (ax, 0.0, 1.88 * s), m_armor, rot_deg=(0.0, side * -12.0, 0.0), bevel=0.03 * s, parent=root)
            add_box(f"{name}_UpArm_{side}", (0.26 * w_mult * s, 0.28 * s, 0.42 * s), (ax, -0.04 * s, 1.60 * s), m_suit, rot_deg=(12.0, 0.0, 0.0), bevel=0.02 * s, parent=root)
            add_box(f"{name}_ForeArm_{side}", (0.24 * w_mult * s, 0.26 * s, 0.40 * s), (ax - side * 0.06 * s, -0.20 * s, 1.32 * s), m_armor, rot_deg=(48.0, 0.0, side * -10.0), bevel=0.02 * s, parent=root)
            add_box(f"{name}_Cuff_{side}", (0.26 * w_mult * s, 0.28 * s, 0.06 * s), (ax - side * 0.08 * s, -0.32 * s, 1.24 * s), m_accent, rot_deg=(48.0, 0.0, 0.0), parent=root)
            if is_boss:
                add_box(f"{name}_Spire_{side}", (0.14 * s, 0.22 * s, 0.56 * s), (ax + side * 0.14 * s, 0.06 * s, 2.22 * s), m_armor, rot_deg=(-10.0, side * -20.0, 0.0), bevel=0.02 * s, parent=root)
                add_box(f"{name}_SpireGlow_{side}", (0.05 * s, 0.10 * s, 0.44 * s), (ax + side * 0.14 * s, -0.04 * s, 2.24 * s), m_accent, rot_deg=(-10.0, side * -20.0, 0.0), parent=root)

        # Head + Helmet + Glowing Holo Visor
        head_z = 2.22 * s
        add_box(f"{name}_Head", (0.50 * s, 0.50 * s, 0.50 * s), (0.0, 0.0, head_z), m_armor if is_bot else m_suit, bevel=0.06 * s, parent=root)
        add_box(f"{name}_Visor", (0.44 * s, 0.12 * s, 0.15 * s), (0.0, -0.23 * s, head_z + 0.02 * s), m_accent, bevel=0.02 * s, parent=root)
        add_box(f"{name}_Crest", (0.12 * s, 0.44 * s, 0.10 * s), (0.0, 0.02 * s, head_z + 0.27 * s), m_accent if (is_bot or is_boss) else m_armor, bevel=0.015 * s, parent=root)

        if vip_gold_aura:
            add_ring(f"{name}_VipRing1", 0.72 * s, 0.03 * s, (0.0, 0.0, 0.05 * s), m_gold, parent=root)
            add_ring(f"{name}_VipRing2", 0.88 * s, 0.018 * s, (0.0, 0.0, 0.14 * s), m_gold, parent=root)
        if is_boss:
            m_cyan = make_mat(f"{name}_BossCyan", (0, 229, 255), emission=(0, 229, 255), emission_strength=6.5)
            add_ring(f"{name}_HaloOuter", 1.05 * s, 0.032 * s, (0.0, 0.18 * s, 2.25 * s), m_accent, rot_deg=(72.0, 12.0, 0.0), parent=root)
            add_ring(f"{name}_HaloInner", 0.74 * s, 0.024 * s, (0.0, 0.22 * s, 2.25 * s), m_cyan, rot_deg=(72.0, -16.0, 0.0), parent=root)
            add_ring(f"{name}_BaseRing", 1.12 * s, 0.035 * s, (0.0, 0.0, 0.05 * s), m_accent, parent=root)

        return root

    # ==================================================================
    # SCENE 1: SKINS & WRAPS (2x3 grid of 6 weapons)
    # ==================================================================
    def render_skins_wraps(tmp_dir: Path) -> None:
        scene = reset_scene(1600, 900, samples=24, bg_rgb=(13, 19, 31), bg_strength=0.95, exposure=0.28)
        add_area_light("Key", (4.0, -6.5, 5.2), (0.0, 0.0, 0.0), energy=1400.0, size=5.0, color=(1.0, 0.97, 0.94))
        add_area_light("Fill", (-5.0, -5.0, 2.5), (0.0, 0.0, 0.0), energy=550.0, size=5.5, color=(0.76, 0.88, 1.0))
        add_area_light("Rim", (0.0, 5.0, 4.5), (0.0, 0.0, 0.0), energy=950.0, size=6.0, color=(0.68, 0.92, 1.0))

        m_backdrop = make_mat("StudioWall", (16, 23, 36), metallic=0.1, roughness=0.72)
        add_box("BackPlane", (16.0, 0.2, 10.0), (0.0, 1.6, 0.0), m_backdrop)

        # 6 authentic Skins/Wraps mapped to material name prefixes
        skins = [
            ("akv_pulse", (-2.65, 0.0, 0.95), {
                "Mat_ArchWhite": ((230, 236, 245), 0.08, 0.30, 0.0, 0.25),
                "Mat_CarbonSlate": ((22, 27, 38), 0.15, 0.45, 0.0, 0.1),
                "Mat_DeepCarbon": ((15, 20, 30), 0.20, 0.45, 0.0, 0.1),
                "Mat_HoloAccent": ((0, 229, 255), 0.05, 0.15, 7.5, 0.0),
                "Mat_OpticLens": ((0, 229, 255), 0.05, 0.10, 5.0, 0.0),
            }),
            ("akv_pulse", (0.0, 0.0, 0.95), {
                "Mat_ArchWhite": ((234, 179, 8), 0.92, 0.22, 0.0, 0.4),
                "Mat_BrushedTitanium": ((212, 165, 36), 0.90, 0.26, 0.0, 0.3),
                "Mat_CarbonSlate": ((18, 18, 22), 0.35, 0.38, 0.0, 0.2),
                "Mat_DeepCarbon": ((12, 12, 16), 0.35, 0.40, 0.0, 0.2),
                "Mat_HoloAccent": ((254, 240, 138), 0.10, 0.15, 7.0, 0.0),
                "Mat_OpticLens": ((255, 210, 60), 0.05, 0.10, 5.0, 0.0),
            }),
            ("akv_pulse", (2.65, 0.0, 0.95), {
                "Mat_ArchWhite": ((16, 185, 129), 0.45, 0.28, 0.0, 0.35),
                "Mat_CarbonSlate": ((11, 36, 30), 0.25, 0.40, 0.0, 0.15),
                "Mat_DeepCarbon": ((8, 24, 20), 0.25, 0.42, 0.0, 0.15),
                "Mat_BrushedTitanium": ((42, 110, 92), 0.72, 0.30, 0.0, 0.2),
                "Mat_HoloAccent": ((54, 242, 154), 0.05, 0.15, 7.5, 0.0),
                "Mat_OpticLens": ((54, 242, 154), 0.05, 0.10, 5.0, 0.0),
            }),
            ("akv_pulse", (-2.65, 0.0, -1.18), {
                "Mat_ArchWhite": ((245, 248, 252), 0.10, 0.24, 0.0, 0.35),
                "Mat_CarbonSlate": ((168, 24, 34), 0.35, 0.32, 0.0, 0.3),
                "Mat_DeepCarbon": ((32, 14, 18), 0.25, 0.40, 0.0, 0.2),
                "Mat_BrushedTitanium": ((200, 208, 220), 0.78, 0.26, 0.0, 0.2),
                "Mat_HoloAccent": ((255, 84, 68), 0.05, 0.15, 8.0, 0.0),
                "Mat_OpticLens": ((255, 84, 68), 0.05, 0.10, 5.0, 0.0),
            }),
            ("aero_katana", (0.0, 0.0, -1.18), {
                "Mat_ArchWhite": ((12, 18, 32), 0.55, 0.10, 0.0, 0.90),
                "Mat_BrushedTitanium": ((14, 116, 186), 0.88, 0.18, 0.0, 0.55),
                "Mat_CarbonSlate": ((8, 12, 22), 0.40, 0.14, 0.0, 0.85),
                "Mat_AnodizedMetal": ((30, 74, 122), 0.85, 0.22, 0.0, 0.5),
                "Mat_HoloAccent": ((56, 189, 248), 0.05, 0.12, 8.5, 0.0),
            }),
            ("aero_katana", (2.65, 0.0, -1.18), {
                "Mat_ArchWhite": ((26, 14, 52), 0.75, 0.20, 0.0, 0.65),
                "Mat_BrushedTitanium": ((109, 40, 217), 0.90, 0.18, 0.0, 0.55),
                "Mat_CarbonSlate": ((15, 10, 30), 0.55, 0.25, 0.0, 0.5),
                "Mat_AnodizedMetal": ((76, 29, 149), 0.85, 0.22, 0.0, 0.5),
                "Mat_HoloAccent": ((232, 121, 249), 0.05, 0.12, 9.0, 0.0),
            }),
        ]

        for wep_name, pos, ov in skins:
            rot = (10.0, 4.0, -76.0) if wep_name == "akv_pulse" else (14.0, 10.0, -78.0)
            span = 2.05 if wep_name == "akv_pulse" else 2.20
            import_weapon(wep_name, span, pos, rot, skin_override=ov)

        render_cam(scene, tmp_dir / "skins_raw.png", (0.0, -8.5, 0.15), (0.0, 0.0, 0.02), ortho_scale=8.1)

    # ==================================================================
    # SCENE 2: 4-MAP ARCHITECTURAL SHOWCASE (4 individual Cycles plates)
    # ==================================================================
    def build_sky_court_geo() -> None:
        m_court = make_mat("CourtWhite", (226, 234, 244), metallic=0.05, roughness=0.38)
        m_grid = make_mat("CourtGrid", (184, 198, 216), metallic=0.1, roughness=0.5)
        m_slate = make_mat("DarkSlate", (24, 31, 46), metallic=0.2, roughness=0.42)
        m_tit = make_mat("Titanium", (96, 110, 130), metallic=0.72, roughness=0.30)
        m_cyan = make_mat("NeonCyan", (0, 229, 255), emission=(0, 229, 255), emission_strength=6.0)
        m_coral = make_mat("NeonCoral", (255, 84, 68), emission=(255, 84, 68), emission_strength=6.0)
        m_glass = make_mat("SmokedGlass", (30, 46, 68), metallic=0.1, roughness=0.08, alpha=0.45, coat=0.6)
        m_lamp = make_mat("LampWhite", (240, 248, 255), emission=(240, 248, 255), emission_strength=8.0)

        # Court base + subtle outer apron
        add_box("OuterBase", (46.0, 58.0, 1.0), (0.0, 0.0, -0.6), m_slate)
        add_box("CourtFloor", (38.0, 50.0, 0.4), (0.0, 0.0, -0.2), m_court)
        # Inlaid grid lines + cyan center line
        for gx in range(-15, 16, 5):
            add_box(f"GridX_{gx}", (0.14, 49.0, 0.04), (float(gx), 0.0, 0.01), m_grid)
        for gy in range(-20, 21, 5):
            add_box(f"GridY_{gy}", (37.0, 0.14, 0.04), (0.0, float(gy), 0.01), m_grid)
        add_box("CenterLine", (37.6, 0.42, 0.06), (0.0, 0.0, 0.02), m_cyan)

        # Central cover monoliths (stepped 4-layer)
        for sx in (-5.5, 5.5):
            for sy in (-4.2, 4.2):
                add_box(f"Monolith_{sx}_{sy}", (4.2, 2.0, 3.0), (sx, sy, 1.5), m_slate, bevel=0.12)
                add_box(f"MonoCap_{sx}_{sy}", (4.35, 2.15, 0.28), (sx, sy, 3.05), m_court, bevel=0.05)
                add_box(f"MonoTrim_{sx}_{sy}", (4.25, 2.08, 0.14), (sx, sy, 2.2), m_cyan if sy < 0 else m_coral)
        # Center sunken feature box
        add_box("MidHub", (4.0, 4.0, 1.3), (0.0, 0.0, 0.65), m_slate, bevel=0.1)
        add_box("MidHubGlow", (4.1, 4.1, 0.14), (0.0, 0.0, 1.32), m_cyan)

        # Twin angled side Slide Ramps (left & right flanks)
        for sx in (-13.5, 13.5):
            add_box(f"RampDeck_{sx}", (5.0, 10.0, 3.2), (sx, 0.0, 1.6), m_slate, bevel=0.1)
            add_box(f"RampTop_{sx}", (5.1, 10.1, 0.16), (sx, 0.0, 3.22), m_tit)
            for sy in (-1, 1):
                add_box(f"RampSlope_{sx}_{sy}", (4.8, 7.6, 0.45), (sx, sy * 8.2, 1.6), m_slate, rot_deg=(sy * 23.0, 0.0, 0.0), bevel=0.06)
                add_box(f"RampNeon_{sx}_{sy}", (0.28, 7.4, 0.12), (sx - (1.8 if sx > 0 else -1.8), sy * 8.2, 1.85), m_cyan, rot_deg=(sy * 23.0, 0.0, 0.0))

        # Team spawn arches (Cyan -Y, Coral +Y)
        for sy, mat_team in ((-20.5, m_cyan), (20.5, m_coral)):
            add_box(f"ArchL_{sy}", (1.4, 1.6, 6.0), (-6.5, sy, 3.0), m_slate, bevel=0.08)
            add_box(f"ArchR_{sy}", (1.4, 1.6, 6.0), (6.5, sy, 3.0), m_slate, bevel=0.08)
            add_box(f"ArchTop_{sy}", (14.6, 1.8, 1.1), (0.0, sy, 6.2), m_slate, bevel=0.08)
            add_box(f"ArchGlow_{sy}", (13.6, 1.9, 0.24), (0.0, sy, 5.6), mat_team)

        # Smoked glass perimeter + titanium columns + 4 floodlight towers
        add_box("WallL", (0.35, 50.0, 5.2), (-19.0, 0.0, 2.6), m_glass)
        add_box("WallR", (0.35, 50.0, 5.2), (19.0, 0.0, 2.6), m_glass)
        add_box("WallN", (38.0, 0.35, 5.2), (0.0, 25.0, 2.6), m_glass)
        add_box("WallS", (38.0, 0.35, 5.2), (0.0, -25.0, 2.6), m_glass)
        for sx in (-19.2, 19.2):
            for sy in (-24.8, 24.8):
                add_box(f"Tower_{sx}_{sy}", (1.1, 1.1, 13.5), (sx, sy, 6.75), m_tit, bevel=0.06)
                arm_x = sx * 0.96
                arm_y = sy * 0.97
                add_box(f"LampHead_{sx}_{sy}", (2.4, 1.2, 0.7), (arm_x, arm_y, 13.6), m_slate, rot_deg=(0.0, 20.0 if sx < 0 else -20.0, 0.0))
                add_box(f"LampGlow_{sx}_{sy}", (2.1, 0.9, 0.2), (arm_x, arm_y, 13.25), m_lamp, rot_deg=(0.0, 20.0 if sx < 0 else -20.0, 0.0))

    def render_maps_showcase(tmp_dir: Path) -> None:
        # 1. Sky Court
        scene = reset_scene(800, 450, samples=22, bg_rgb=(26, 42, 68), bg_strength=1.25, exposure=0.2)
        add_sun("Sun", (48.0, 16.0, 38.0), energy=3.8, color=(1.0, 0.97, 0.92))
        add_area_light("SkyFill", (0.0, 0.0, 32.0), (0.0, 0.0, 0.0), energy=1200.0, size=24.0, color=(0.75, 0.90, 1.0))
        build_sky_court_geo()
        render_cam(scene, tmp_dir / "map_sky_court.png", (32.0, -37.0, 29.0), (0.0, 0.0, 2.0), lens=36.0)

        # 2. Vista Bridge
        scene = reset_scene(800, 450, samples=22, bg_rgb=(18, 26, 44), bg_strength=1.1, exposure=0.22)
        add_sun("Sun", (35.0, -24.0, 52.0), energy=3.6, color=(1.0, 0.90, 0.78))
        add_area_light("Fill", (-18.0, -14.0, 20.0), (0.0, 0.0, 2.0), energy=900.0, size=18.0, color=(0.70, 0.85, 1.0))
        m_asph = make_mat("Asphalt", (26, 32, 44), metallic=0.1, roughness=0.62)
        m_lane = make_mat("LaneWhite", (215, 226, 240), roughness=0.45)
        m_tit = make_mat("BridgeTit", (112, 126, 146), metallic=0.78, roughness=0.28)
        m_bus = make_mat("ShuttleAmber", (245, 166, 26), metallic=0.25, roughness=0.28, coat=0.4)
        m_glass = make_mat("BusGlass", (20, 36, 56), metallic=0.1, roughness=0.06, coat=0.8)
        m_cyan = make_mat("BridgeCyan", (0, 229, 255), emission=(0, 229, 255), emission_strength=6.5)
        m_coral = make_mat("BridgeCoral", (255, 84, 68), emission=(255, 84, 68), emission_strength=6.5)
        m_amber = make_mat("BusGlow", (255, 210, 75), emission=(255, 210, 75), emission_strength=6.5)

        add_box("BridgeDeck", (20.0, 62.0, 1.4), (0.0, 0.0, -0.7), m_asph, bevel=0.1)
        for ly in range(-26, 27, 6):
            add_box(f"Dash_{ly}", (0.35, 2.8, 0.05), (0.0, float(ly), 0.02), m_lane)
        for sx in (-9.6, 9.6):
            add_box(f"EdgeBeam_{sx}", (0.9, 62.0, 1.8), (sx, 0.0, 0.7), m_tit, bevel=0.08)
            add_box(f"EdgeGlow_{sx}", (0.18, 61.0, 0.16), (sx * 0.94, 0.0, 1.55), m_cyan)
        # Central climbable Transit Shuttle
        add_box("ShuttleBody", (4.4, 13.5, 4.0), (0.0, 0.0, 2.3), m_bus, rot_deg=(0.0, 0.0, 14.0), bevel=0.25)
        add_box("ShuttleGlass", (4.5, 11.4, 1.4), (0.0, 0.0, 3.0), m_glass, rot_deg=(0.0, 0.0, 14.0))
        add_box("ShuttleRoof", (3.6, 11.8, 0.35), (0.0, 0.0, 4.42), m_tit, rot_deg=(0.0, 0.0, 14.0), bevel=0.06)
        add_box("ShuttleBand", (4.55, 13.6, 0.20), (0.0, 0.0, 1.6), m_amber, rot_deg=(0.0, 0.0, 14.0))
        # Roadside Jersey barriers
        for sx, sy in ((-5.5, -13.0), (5.5, -10.5), (-5.5, 10.5), (5.5, 13.0)):
            add_box(f"Jersey_{sx}_{sy}", (3.4, 1.2, 1.6), (sx, sy, 0.8), m_tit, bevel=0.08)
        # Suspension Cable Pylons & cables
        for py in (-14.0, 14.0):
            for sx in (-10.0, 10.0):
                add_box(f"Pylon_{sx}_{py}", (1.5, 1.5, 22.0), (sx, py, 9.5), m_tit, bevel=0.1)
            add_box(f"PylonCross_{py}", (21.5, 1.4, 1.4), (0.0, py, 18.5), m_tit, bevel=0.08)
            for k in range(1, 5):
                for sx in (-9.6, 9.6):
                    for ddir in (-1, 1):
                        anchor_y = py + ddir * k * 4.2
                        top_pt = Vector((sx, py, 18.5 - k * 1.4))
                        bot_pt = Vector((sx, anchor_y, 1.2))
                        mid = (top_pt + bot_pt) * 0.5
                        vec = top_pt - bot_pt
                        c = add_cyl(f"Cable_{sx}_{py}_{k}_{ddir}", 0.09, vec.length, tuple(mid), m_tit, segs=8)
                        c.rotation_euler = vec.to_track_quat("Z", "Y").to_euler()
        # Team Gantry Arches
        for gy, mat_t in ((-24.5, m_cyan), (24.5, m_coral)):
            add_box(f"Gantry_{gy}", (19.6, 1.2, 1.0), (0.0, gy, 7.6), m_asph, bevel=0.06)
            add_box(f"GantryGlow_{gy}", (18.6, 1.3, 0.26), (0.0, gy, 7.1), mat_t)
        render_cam(scene, tmp_dir / "map_vista_bridge.png", (20.0, -34.0, 16.5), (0.0, 2.0, 4.0), lens=34.0)

        # 3. Harbor Docks
        scene = reset_scene(800, 450, samples=22, bg_rgb=(13, 24, 42), bg_strength=1.05, exposure=0.25)
        add_sun("Sun", (44.0, -18.0, 40.0), energy=3.4, color=(0.95, 0.96, 1.0))
        add_area_light("HarborGlow", (0.0, 0.0, 26.0), (0.0, 0.0, 0.0), energy=1000.0, size=24.0, color=(0.65, 0.92, 1.0))
        m_water = make_mat("WaterCyan", (8, 52, 82), metallic=0.15, roughness=0.08, emission=(0, 72, 108), emission_strength=0.6, coat=0.8)
        m_pier = make_mat("ConcretePier", (120, 132, 148), metallic=0.05, roughness=0.65)
        m_wh = make_mat("Warehouse", (36, 45, 62), metallic=0.25, roughness=0.45)
        m_roof = make_mat("WhRoof", (72, 84, 102), metallic=0.55, roughness=0.38)
        m_win = make_mat("SniperWin", (255, 194, 68), emission=(255, 194, 68), emission_strength=5.0)
        m_cont_b = make_mat("ContBlue", (32, 86, 168), metallic=0.35, roughness=0.4)
        m_cont_a = make_mat("ContAmber", (214, 130, 28), metallic=0.35, roughness=0.4)
        m_can = make_mat("EnergyCan", (255, 76, 62), metallic=0.3, roughness=0.25, emission=(255, 76, 62), emission_strength=6.5)
        m_cyan = make_mat("DockCyan", (0, 229, 255), emission=(0, 229, 255), emission_strength=5.5)

        add_box("Water", (130.0, 130.0, 0.5), (0.0, 0.0, -1.8), m_water)
        add_box("PierDeck", (42.0, 50.0, 1.6), (0.0, 0.0, -0.8), m_pier, bevel=0.12)
        add_box("PierTrimN", (42.2, 0.4, 0.25), (0.0, 25.0, 0.05), m_cyan)
        add_box("PierTrimS", (42.2, 0.4, 0.25), (0.0, -25.0, 0.05), m_cyan)
        # 4 Symmetrical 2-story Cargo Warehouses with illuminated sniper windows
        for sx in (-13.5, 13.5):
            for sy in (-14.5, 14.5):
                add_box(f"WH_{sx}_{sy}", (10.5, 12.0, 8.2), (sx, sy, 4.1), m_wh, bevel=0.12)
                add_box(f"WHRoof_{sx}_{sy}", (11.1, 12.6, 0.6), (sx, sy, 8.4), m_roof, bevel=0.06)
                # Sniper windows facing center lane
                wx = sx - 5.25 if sx > 0 else sx + 5.25
                add_box(f"Win_{sx}_{sy}", (0.25, 6.2, 1.8), (wx, sy, 5.9), m_win)
                add_box(f"Trim_{sx}_{sy}", (10.7, 12.2, 0.18), (sx, sy, 4.2), m_cyan)
        # Center shipping containers
        add_box("Cont1", (4.0, 9.0, 3.2), (-3.2, 1.5, 1.6), m_cont_b, rot_deg=(0.0, 0.0, 8.0), bevel=0.08)
        add_box("Cont2", (4.0, 9.0, 3.2), (3.4, -1.8, 1.6), m_cont_a, rot_deg=(0.0, 0.0, -8.0), bevel=0.08)
        add_box("Cont3", (3.8, 7.6, 2.8), (0.2, 0.0, 4.5), m_wh, rot_deg=(0.0, 0.0, 90.0), bevel=0.08)
        # 4 Glowing Coral Energy Canisters
        for cx, cy in ((-5.5, -9.5), (5.5, -9.5), (-5.5, 9.5), (5.5, 9.5)):
            add_cyl(f"Can_{cx}_{cy}", 0.72, 2.2, (cx, cy, 1.1), m_can, segs=16)
            add_cyl(f"CanCap_{cx}_{cy}", 0.78, 0.25, (cx, cy, 2.15), m_wh, segs=16)
        render_cam(scene, tmp_dir / "map_harbor_docks.png", (30.0, -35.0, 26.0), (0.0, 0.0, 2.5), lens=34.0)

        # 4. Holo-Tower (PvE Co-Op)
        scene = reset_scene(800, 450, samples=22, bg_rgb=(12, 14, 30), bg_strength=1.05, exposure=0.25)
        add_sun("Sun", (42.0, 20.0, 35.0), energy=2.8, color=(0.88, 0.85, 1.0))
        add_area_light("TopGlow", (0.0, 0.0, 26.0), (0.0, 0.0, 0.0), energy=1200.0, size=20.0, color=(0.72, 0.56, 1.0))
        m_deck = make_mat("TowerDeck", (24, 28, 44), metallic=0.35, roughness=0.36)
        m_rib = make_mat("TowerRib", (82, 96, 122), metallic=0.75, roughness=0.28)
        m_violet = make_mat("TowerViolet", (168, 85, 247), emission=(168, 85, 247), emission_strength=7.5)
        m_cyan = make_mat("TowerCyan", (0, 229, 255), emission=(0, 229, 255), emission_strength=7.0)
        m_mint = make_mat("TowerMint", (54, 242, 154), emission=(54, 242, 154), emission_strength=6.5)

        add_cyl("MainDeck", 22.0, 1.4, (0.0, 0.0, -0.7), m_deck, segs=48)
        add_ring("OuterRimGlow", 22.1, 0.24, (0.0, 0.0, 0.05), m_violet, segs=64)
        add_ring("MidRingGlow", 13.5, 0.16, (0.0, 0.0, 0.04), m_cyan, segs=48)
        # 12 radial structural ribs
        for i in range(12):
            ang = i * 30.0
            rad_a = math.radians(ang)
            add_box(f"Rib_{i}", (0.45, 21.5, 0.14), (math.cos(rad_a) * 11.0, math.sin(rad_a) * 11.0, 0.02), m_rib, rot_deg=(0.0, 0.0, ang + 90.0))
        # Central raised Boss Pedestal + floating Nexus rings
        add_cyl("BossBase1", 5.8, 1.2, (0.0, 0.0, 0.6), m_deck, segs=24)
        add_cyl("BossBase2", 4.2, 1.0, (0.0, 0.0, 1.7), m_rib, segs=24)
        add_ring("BossRing1", 4.4, 0.18, (0.0, 0.0, 2.25), m_violet, segs=36)
        add_ring("BossRing2", 3.6, 0.16, (0.0, 0.0, 7.2), m_cyan, rot_deg=(24.0, 15.0, 0.0), segs=36)
        add_cyl("BossCoreBeam", 0.55, 8.0, (0.0, 0.0, 6.0), m_violet, segs=16)
        # 6 Perimeter Bot Portal Arches
        for i in range(6):
            ang = i * 60.0 + 30.0
            rad_a = math.radians(ang)
            px, py = math.cos(rad_a) * 19.6, math.sin(rad_a) * 19.6
            add_box(f"PortalPillarL_{i}", (1.1, 1.2, 6.4), (px - math.sin(rad_a) * 2.2, py + math.cos(rad_a) * 2.2, 3.2), m_deck, rot_deg=(0.0, 0.0, ang), bevel=0.08)
            add_box(f"PortalPillarR_{i}", (1.1, 1.2, 6.4), (px + math.sin(rad_a) * 2.2, py - math.cos(rad_a) * 2.2, 3.2), m_deck, rot_deg=(0.0, 0.0, ang), bevel=0.08)
            add_box(f"PortalTop_{i}", (1.4, 5.6, 1.0), (px, py, 6.6), m_deck, rot_deg=(0.0, 0.0, ang), bevel=0.08)
            add_box(f"PortalCore_{i}", (0.3, 4.0, 5.6), (px, py, 3.0), m_violet, rot_deg=(0.0, 0.0, ang))
        # Concentric cover barriers + 4 flanking Jump Pads
        for i in range(4):
            ang = i * 90.0 + 45.0
            rad_a = math.radians(ang)
            add_box(f"CoverIn_{i}", (0.9, 5.2, 2.4), (math.cos(rad_a) * 10.0, math.sin(rad_a) * 10.0, 1.2), m_deck, rot_deg=(0.0, 0.0, ang), bevel=0.08)
            add_box(f"CoverTrim_{i}", (0.95, 5.3, 0.16), (math.cos(rad_a) * 10.0, math.sin(rad_a) * 10.0, 2.35), m_cyan, rot_deg=(0.0, 0.0, ang))
            jp_ang = math.radians(i * 90.0)
            add_cyl(f"JumpPad_{i}", 1.8, 0.35, (math.cos(jp_ang) * 15.2, math.sin(jp_ang) * 15.2, 0.2), m_mint, segs=20)
        render_cam(scene, tmp_dir / "map_holo_tower.png", (28.0, -32.0, 24.5), (0.0, 0.0, 2.8), lens=34.0)

    # ==================================================================
    # SCENE 3: FIRST-PERSON AIM / ADS POV ON SKY COURT + SNIPER SCOPE INSET
    # ==================================================================
    def render_aim_fpv(tmp_dir: Path) -> None:
        scene = reset_scene(1600, 900, samples=26, bg_rgb=(26, 44, 72), bg_strength=1.25, exposure=0.25)
        add_sun("Sun", (46.0, 18.0, 42.0), energy=3.8, color=(1.0, 0.97, 0.92))
        add_area_light("FpvKey", (1.2, -16.0, 5.2), (0.0, -13.0, 3.2), energy=260.0, size=2.2, color=(0.88, 0.96, 1.0))
        add_area_light("MuzzleLight", (0.0, -11.4, 3.28), (0.0, -5.0, 3.0), energy=140.0, size=0.6, color=(0.0, 0.92, 1.0))

        build_sky_court_geo()

        # Enemy Team Coral Duelist standing downrange at (0.0, 7.5, 0.0)
        enemy = build_r15_character(
            "EnemyCoral",
            base_loc=(0.0, 7.5, 0.0),
            scale=1.55,
            suit_rgb=(32, 36, 48),
            armor_rgb=(232, 238, 246),
            accent_rgb=(255, 84, 68),
            facing_deg=0.0,
        )
        # True 3D Roblox-style Red Enemy Combat Highlight Outline (#FF4840):
        # Single-wall inverted hull pushed +0.038m along vertex normals + reversed faces:
        # Front faces are Backfacing (100% Transparent -> full enemy armor visible!),
        # Far silhouette faces are Frontfacing (Coral-Red Emission -> razor-crisp red outline rim!).
        m_outline = bpy.data.materials.new(name="EnemyHighlightOutline")
        m_outline.use_nodes = True
        nt = m_outline.node_tree
        nt.nodes.clear()
        out_n = nt.nodes.new("ShaderNodeOutputMaterial")
        mix_n = nt.nodes.new("ShaderNodeMixShader")
        trans_n = nt.nodes.new("ShaderNodeBsdfTransparent")
        emit_n = nt.nodes.new("ShaderNodeEmission")
        emit_n.inputs["Color"].default_value = rgb(255, 72, 64)
        emit_n.inputs["Strength"].default_value = 5.5
        geom_n = nt.nodes.new("ShaderNodeNewGeometry")
        nt.links.new(geom_n.outputs["Backfacing"], mix_n.inputs["Fac"])
        nt.links.new(emit_n.outputs["Emission"], mix_n.inputs[1])
        nt.links.new(trans_n.outputs["BSDF"], mix_n.inputs[2])
        nt.links.new(mix_n.outputs["Shader"], out_n.inputs["Surface"])
        for child in list(enemy.children):
            if child.type == "MESH":
                bm_h = bmesh.new()
                bm_h.from_mesh(child.data)
                bm_h.normal_update()
                for v in bm_h.verts:
                    v.co += v.normal * 0.044
                bmesh.ops.reverse_faces(bm_h, faces=bm_h.faces)
                hull_mesh = bpy.data.meshes.new(f"{child.name}_RedOutlineMesh")
                bm_h.to_mesh(hull_mesh)
                bm_h.free()
                shell = bpy.data.objects.new(f"{child.name}_RedOutline", hull_mesh)
                shell.matrix_local = child.matrix_local.copy()
                shell.parent = enemy
                shell.visible_shadow = False
                shell.data.materials.append(m_outline)
                bpy.context.collection.objects.link(shell)
        # Tone down foreground mid-hub neon slightly in FPV so lower center frame stays crisp
        mid_glow = bpy.data.objects.get("MidHubGlow")
        if mid_glow is not None and mid_glow.data.materials:
            mg_mat = mid_glow.data.materials[0].copy()
            bsdf_mg = mg_mat.node_tree.nodes.get("Principled BSDF")
            if bsdf_mg is not None and "Emission Strength" in bsdf_mg.inputs:
                bsdf_mg.inputs["Emission Strength"].default_value = 1.8
            mid_glow.data.materials[0] = mg_mat

        # Place enemy weapon held forward
        import_weapon("burst_vx", 1.75, (0.42, 6.75, 2.25), (0.0, 0.0, 175.0))
        # Subtle glowing Coral Holo-Outline ring around enemy for competitive readability
        m_enemy_halo = make_mat("EnemyHoloRing", (255, 72, 64), emission=(255, 72, 64), emission_strength=6.5)
        add_ring("EnemyFloorRing", 1.15, 0.04, (0.0, 7.5, 0.08), m_enemy_halo)
        # Headshot golden spark burst near enemy visor
        m_spark = make_mat("HeadshotSpark", (255, 210, 48), emission=(255, 210, 48), emission_strength=12.0)
        add_cyl("SparkCore", 0.14, 0.14, (0.0, 7.1, 3.45), m_spark, segs=12)

        # First-Person Camera at (0.0, -14.0, 3.45) looking straight at Enemy Head (0.0, 7.5, 3.45)
        cam_loc = (0.0, -14.0, 3.45)
        look_target = (0.0, 7.5, 3.45)

        # True RIVALS Crosshair-Zoom ADS pose: akv_pulse tucked cleanly right/down so center crosshair is 100% unobstructed!
        import_weapon("akv_pulse", 1.58, (0.24, -12.74, 3.06), (0.6, 0.0, 4.0))

        # Articulated Holo-Sport First-Person Arms & Hands gripping tucked akv_pulse cleanly
        m_sleeve = make_mat("FpSleeve", (22, 28, 42), metallic=0.22, roughness=0.42)
        m_guard = make_mat("FpGuard", (105, 118, 138), metallic=0.72, roughness=0.28)
        m_glove = make_mat("FpGlove", (16, 20, 29), metallic=0.1, roughness=0.55)
        m_cuff = make_mat("FpCuff", (0, 229, 255), emission=(0, 229, 255), emission_strength=8.0)

        # Right forearm + wrist cuff + gloved hand on pistol grip
        add_box("FP_RightArm", (0.18, 0.72, 0.17), (0.57, -13.18, 2.82), m_sleeve, rot_deg=(18.0, -10.0, 30.0), bevel=0.025)
        add_box("FP_RightGuard", (0.19, 0.34, 0.09), (0.51, -13.10, 2.93), m_guard, rot_deg=(18.0, -10.0, 30.0), bevel=0.015)
        add_box("FP_RightCuff", (0.19, 0.06, 0.18), (0.40, -12.92, 2.94), m_cuff, rot_deg=(18.0, -10.0, 30.0))
        add_box("FP_RightHand", (0.15, 0.20, 0.16), (0.30, -12.84, 2.94), m_glove, rot_deg=(10.0, 0.0, 14.0), bevel=0.025)

        # Left forearm + wrist cuff + gloved support hand cradling handguard
        add_box("FP_LeftArm", (0.17, 0.90, 0.16), (-0.23, -12.82, 2.80), m_sleeve, rot_deg=(16.0, 14.0, -34.0), bevel=0.025)
        add_box("FP_LeftGuard", (0.18, 0.38, 0.08), (-0.16, -12.73, 2.90), m_guard, rot_deg=(16.0, 14.0, -34.0), bevel=0.015)
        add_box("FP_LeftCuff", (0.18, 0.06, 0.17), (0.03, -12.46, 2.94), m_cuff, rot_deg=(16.0, 14.0, -34.0))
        add_box("FP_LeftHand", (0.15, 0.22, 0.14), (0.16, -12.32, 2.94), m_glove, rot_deg=(6.0, 0.0, -18.0), bevel=0.025)

        # Crisp subtle cyan muzzle flash + slender energy tracer bolt streaking downrange
        m_tracer = make_mat("CyanTracer", (0, 238, 255), emission=(0, 238, 255), emission_strength=10.5, alpha=0.85)
        ms1 = add_cyl("MuzzleStar1", 0.020, 0.15, (0.17, -11.88, 3.12), m_tracer, rot_deg=(0.0, 90.0, 0.0), segs=10)
        ms2 = add_cyl("MuzzleStar2", 0.018, 0.13, (0.17, -11.88, 3.12), m_tracer, rot_deg=(0.0, 0.0, 0.0), segs=10)
        t_start = Vector((0.16, -11.76, 3.13))
        t_end = Vector((0.0, 6.8, 3.44))
        t_mid = (t_start + t_end) * 0.5
        t_vec = t_end - t_start
        tr = add_cyl("TracerBeam", 0.014, t_vec.length, tuple(t_mid), m_tracer, segs=8)
        tr.rotation_euler = t_vec.to_track_quat("Z", "Y").to_euler()

        # Render Main 1600x900 FPV Shot (Crosshair-Zoom ADS lens=35mm)
        render_cam(scene, tmp_dir / "aim_fpv_raw.png", cam_loc, look_target, lens=35.0)

        # Hide close muzzle/tracer for crisp unobstructed Rail-X50 Sniper Scope inset
        ms1.hide_render = True
        ms2.hide_render = True
        tr.hide_render = True
        scene.render.resolution_x = 440
        scene.render.resolution_y = 276
        scene.cycles.samples = 18
        render_cam(scene, tmp_dir / "aim_scope_raw.png", (-0.8, -10.5, 3.55), (0.0, 7.5, 3.35), lens=115.0)

    # ==================================================================
    # SCENE 4: 5 CHARACTERS & PvE HOLO-TOWER BOTS STUDIO LINEUP
    # ==================================================================
    def render_characters_lineup(tmp_dir: Path) -> None:
        scene = reset_scene(1600, 900, samples=26, bg_rgb=(11, 16, 28), bg_strength=0.9, exposure=0.26)
        add_area_light("Key", (4.5, -9.5, 7.5), (0.0, 0.0, 1.8), energy=2600.0, size=6.5, color=(1.0, 0.97, 0.94))
        add_area_light("Fill", (-6.5, -7.0, 4.0), (0.0, 0.0, 1.6), energy=950.0, size=6.5, color=(0.72, 0.88, 1.0))
        add_area_light("RimBack", (0.0, 7.5, 6.2), (0.0, 0.0, 2.2), energy=1900.0, size=9.0, color=(0.68, 0.86, 1.0))

        # Studio stage floor with subtle reflective slate + glowing stage line
        m_floor = make_mat("StageFloor", (16, 22, 34), metallic=0.25, roughness=0.26, coat=0.35)
        m_wall = make_mat("StageWall", (12, 18, 30), metallic=0.1, roughness=0.75)
        m_line = make_mat("StageCyan", (0, 229, 255), emission=(0, 229, 255), emission_strength=5.0)
        add_box("StageFloor", (24.0, 14.0, 0.4), (0.0, 0.0, -0.2), m_floor)
        add_box("StageBack", (24.0, 0.3, 12.0), (0.0, 4.2, 5.5), m_wall)
        add_box("StageGlowLine", (16.0, 0.08, 0.03), (0.0, -1.65, 0.01), m_line)

        # 1. Team Cyan Striker (holding akv_pulse + aegis_shield on back)
        build_r15_character(
            "CyanStriker",
            base_loc=(-4.25, 0.0, 0.0),
            scale=1.0,
            suit_rgb=(24, 32, 46),
            armor_rgb=(220, 230, 244),
            accent_rgb=(0, 229, 255),
            facing_deg=-12.0,
        )
        import_weapon("akv_pulse", 1.18, (-3.92, -0.45, 1.38), (6.0, 0.0, -72.0))
        import_weapon("aegis_shield", 0.96, (-4.32, 0.32, 1.62), (0.0, 0.0, -12.0))

        # 2. Team Coral VIP Duelist (off-white + solar gold VIP aura + rail_x50)
        build_r15_character(
            "CoralVIP",
            base_loc=(-2.15, 0.0, 0.0),
            scale=1.0,
            suit_rgb=(232, 238, 248),
            armor_rgb=(218, 172, 36),
            accent_rgb=(255, 84, 68),
            facing_deg=-6.0,
            vip_gold_aura=True,
        )
        import_weapon("rail_x50", 1.48, (-1.82, -0.46, 1.42), (8.0, 0.0, -76.0))

        # 3. PvE Holo-Scout Bot (agile dark slate + cyan core + vortex_scythe)
        build_r15_character(
            "HoloScout",
            base_loc=(-0.05, 0.0, 0.0),
            scale=0.96,
            suit_rgb=(18, 24, 36),
            armor_rgb=(46, 58, 78),
            accent_rgb=(54, 242, 154),
            facing_deg=4.0,
            is_bot=True,
        )
        import_weapon("vortex_scythe", 1.55, (0.42, -0.40, 1.52), (55.0, 12.0, -45.0))

        # 4. PvE Holo-Aegis Bruiser (broad heavy shoulders + amber-gold front shield barrier)
        build_r15_character(
            "HoloAegis",
            base_loc=(2.05, 0.0, 0.0),
            scale=1.18,
            suit_rgb=(28, 30, 40),
            armor_rgb=(88, 96, 112),
            accent_rgb=(255, 152, 32),
            facing_deg=12.0,
            is_bot=True,
            is_heavy=True,
        )
        m_shield_frame = make_mat("AegisFrame", (30, 36, 48), metallic=0.75, roughness=0.28)
        m_shield_holo = make_mat("AegisHolo", (255, 156, 36), metallic=0.1, roughness=0.08, emission=(255, 156, 36), emission_strength=4.5, alpha=0.55)
        add_box("BruiserShieldFrame", (1.28, 0.14, 1.72), (1.42, -0.68, 1.42), m_shield_frame, rot_deg=(0.0, 0.0, 18.0), bevel=0.04)
        add_box("BruiserShieldCore", (1.06, 0.06, 1.48), (1.40, -0.73, 1.42), m_shield_holo, rot_deg=(0.0, 0.0, 18.0))

        # 5. Wave-10 Nexus Overlord Boss (towering 1.92x scale dark titanium + violet-cyan core + halo rings)
        build_r15_character(
            "NexusBoss",
            base_loc=(4.55, 0.25, 0.0),
            scale=1.92,
            suit_rgb=(16, 18, 30),
            armor_rgb=(54, 62, 84),
            accent_rgb=(186, 104, 255),
            facing_deg=18.0,
            is_bot=True,
            is_boss=True,
        )

        render_cam(scene, tmp_dir / "characters_raw.png", (0.25, -16.2, 2.85), (0.25, 0.0, 2.35), lens=40.0)

    OUT_PREVIEWS.mkdir(parents=True, exist_ok=True)
    render_only_dir: Path | None = None
    only_aim = False
    only_weapons_aim = False
    if "--" in sys.argv:
        extra = sys.argv[sys.argv.index("--") + 1 :]
        if len(extra) >= 2 and extra[0] == "--render-only":
            render_only_dir = Path(extra[1])
        if "--only-aim" in extra:
            only_aim = True
        if "--only-weapons-aim" in extra:
            only_weapons_aim = True

    if render_only_dir is not None:
        render_only_dir.mkdir(parents=True, exist_ok=True)
        if only_aim:
            print("[1/1] Rendering First-Person Crosshair-Zoom ADS + Blackout Scope showcase...")
            render_aim_fpv(render_only_dir)
        elif only_weapons_aim:
            print("[1/2] Rendering Skins & Wraps showcase...")
            render_skins_wraps(render_only_dir)
            print("[2/2] Rendering First-Person Crosshair-Zoom ADS + Blackout Scope showcase...")
            render_aim_fpv(render_only_dir)
        else:
            print("[1/4] Rendering Skins & Wraps showcase...")
            render_skins_wraps(render_only_dir)
            print("[2/4] Rendering 4-Map architectural showcase...")
            render_maps_showcase(render_only_dir)
            print("[3/4] Rendering First-Person Aim/ADS + Scope showcase...")
            render_aim_fpv(render_only_dir)
            print("[4/4] Rendering 5-Character & PvE Bots lineup...")
            render_characters_lineup(render_only_dir)
        print("Raw Cycles plates ready in:", render_only_dir)
        return

    with tempfile.TemporaryDirectory(prefix="risevals_showcase_") as tmp_str:
        tmp_dir = Path(tmp_str)
        if only_aim:
            print("[1/2] Rendering First-Person Crosshair-Zoom ADS + Blackout Scope showcase...")
            render_aim_fpv(tmp_dir)
            print("[2/2] Compositing crisp PIL HUD & typography overlays...")
        elif only_weapons_aim:
            print("[1/3] Rendering Skins & Wraps showcase...")
            render_skins_wraps(tmp_dir)
            print("[2/3] Rendering First-Person Crosshair-Zoom ADS + Blackout Scope showcase...")
            render_aim_fpv(tmp_dir)
            print("[3/3] Compositing crisp PIL HUD & typography overlays...")
        else:
            print("[1/5] Rendering Skins & Wraps showcase...")
            render_skins_wraps(tmp_dir)
            print("[2/5] Rendering 4-Map architectural showcase...")
            render_maps_showcase(tmp_dir)
            print("[3/5] Rendering First-Person Aim/ADS + Scope showcase...")
            render_aim_fpv(tmp_dir)
            print("[4/5] Rendering 5-Character & PvE Bots lineup...")
            render_characters_lineup(tmp_dir)
            print("[5/5] Compositing crisp PIL HUD & typography overlays...")
        try:
            run_pil_composite(tmp_dir, OUT_PREVIEWS)
        except ImportError:
            subprocess.run(
                ["python3", str(Path(__file__).resolve()), "--composite", str(tmp_dir), str(OUT_PREVIEWS)],
                check=True,
            )
    print("Showcase render complete:", OUT_PREVIEWS)


if __name__ == "__main__":
    if len(sys.argv) >= 4 and sys.argv[1] == "--composite":
        run_pil_composite(Path(sys.argv[2]), Path(sys.argv[3]))
    else:
        run_blender_renders()
