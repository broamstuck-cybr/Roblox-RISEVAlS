"""Build all 16 original AAA 4-layer Holo-Sport 3D weapon models for RISEVALS in Blender 5.3.

4-Layer Hard-Surface Decomposition per weapon:
  1. PrimaryFrame            (receivers, chassis, shafts, main bodies)
  2. StructuralSubAssemblies (barrels, handguards, stocks, magazines, optics, blades, claws)
  3. MechanicalJoinery       (Picatinny rails, barrel clamps, trigger guards, collars, mounts, brackets)
  4. SurfaceMicroDetails     (cooling vents, serrations, bolts, pins, sight posts, luminous trims)

Outputs:
  - assets/weapons/<weapon_id>.glb (16 glTF 2.0 files: Y-up, -Z forward in Roblox, scale=1,
    triangulated, UV-unwrapped, < 4,000 tris each)
  - assets/previews/akv_pulse_side.png, akv_pulse_34.png, weapons_lineup.png (4x4 grid),
    weapons_flagship_sheet.png (2x2 hero close-up)
  - .studio/ASSET_MANIFEST.json (schemaVersion 2 manifest)
"""

from __future__ import annotations

import json
import math
import os
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

PROJECT_ROOT = Path(os.environ.get("RISEVALS_PROJECT_ROOT", Path(__file__).resolve().parent.parent))
OUT_WEAPONS = PROJECT_ROOT / "assets" / "weapons"
OUT_PREVIEWS = PROJECT_ROOT / "assets" / "previews"
OUT_MANIFEST = PROJECT_ROOT / ".studio" / "ASSET_MANIFEST.json"

OUT_WEAPONS.mkdir(parents=True, exist_ok=True)
OUT_PREVIEWS.mkdir(parents=True, exist_ok=True)
OUT_MANIFEST.parent.mkdir(parents=True, exist_ok=True)


def srgb_to_linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(rgb255: tuple[int, int, int]) -> tuple[float, float, float, float]:
    return (
        srgb_to_linear(rgb255[0] / 255.0),
        srgb_to_linear(rgb255[1] / 255.0),
        srgb_to_linear(rgb255[2] / 255.0),
        1.0,
    )


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(
    name: str,
    rgba: tuple[float, float, float, float],
    metallic: float = 0.2,
    roughness: float = 0.42,
    emission_rgba: tuple[float, float, float, float] | None = None,
    emission_strength: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.diffuse_color = rgba
    mat.metallic = metallic
    mat.roughness = roughness
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if emission_rgba is not None and emission_strength > 0.0:
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = emission_rgba
                bsdf.inputs["Emission Strength"].default_value = emission_strength
            elif "Emission" in bsdf.inputs:
                bsdf.inputs["Emission"].default_value = emission_rgba
    return mat


def create_palette(accent_rgb255: tuple[int, int, int]) -> dict[str, bpy.types.Material]:
    accent = hex_rgba(accent_rgb255)
    return {
        "slate": make_material("Mat_CarbonSlate", hex_rgba((24, 30, 42)), metallic=0.30, roughness=0.40),
        "slate_dark": make_material("Mat_DeepCarbon", hex_rgba((13, 17, 25)), metallic=0.22, roughness=0.52),
        "ivory": make_material("Mat_ArchWhite", hex_rgba((230, 236, 245)), metallic=0.08, roughness=0.28),
        "ivory_mid": make_material("Mat_CeramicSilver", hex_rgba((186, 196, 212)), metallic=0.18, roughness=0.34),
        "titanium": make_material("Mat_BrushedTitanium", hex_rgba((116, 128, 148)), metallic=0.86, roughness=0.24),
        "gunmetal": make_material("Mat_AnodizedMetal", hex_rgba((62, 70, 86)), metallic=0.78, roughness=0.32),
        "grip": make_material("Mat_RubberGrip", hex_rgba((16, 19, 25)), metallic=0.04, roughness=0.82),
        "amber_metal": make_material("Mat_AmberBrass", hex_rgba((232, 168, 56)), metallic=0.88, roughness=0.26),
        "glass": make_material(
            "Mat_SmokedGlass",
            hex_rgba((20, 38, 56)),
            metallic=0.15,
            roughness=0.06,
            emission_rgba=hex_rgba((18, 92, 130)),
            emission_strength=0.45,
        ),
        "optic": make_material(
            "Mat_OpticLens",
            hex_rgba((16, 52, 74)),
            metallic=0.12,
            roughness=0.04,
            emission_rgba=accent,
            emission_strength=1.1,
        ),
        "accent": make_material(
            "Mat_HoloAccent",
            accent,
            metallic=0.08,
            roughness=0.16,
            emission_rgba=accent,
            emission_strength=3.4,
        ),
    }


def _baked_matrix(loc: tuple[float, float, float], rot: tuple[float, float, float]) -> Matrix:
    rot_m = Euler(tuple(math.radians(a) for a in rot), "XYZ").to_matrix().to_4x4()
    return Matrix.Translation(Vector(loc)) @ rot_m


def _finish_bmesh_obj(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material | None) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(f"{name}_mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def add_box(
    name: str,
    size: tuple[float, float, float],
    loc: tuple[float, float, float],
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    mat: bpy.types.Material | None = None,
    bevel: float = 0.004,
) -> bpy.types.Object:
    """Create a chamfered hard-surface box with transform baked directly into vertices."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bevel > 0.0:
        safe_bevel = min(bevel, min(size) * 0.28)
        bmesh.ops.bevel(
            bm,
            geom=list(bm.edges),
            offset=safe_bevel,
            segments=1,
            affect="EDGES",
            clamp_overlap=True,
        )
    bmesh.ops.transform(bm, matrix=_baked_matrix(loc, rot), verts=bm.verts)
    return _finish_bmesh_obj(name, bm, mat)


def add_tapered_box(
    name: str,
    size_bot: tuple[float, float],
    size_top: tuple[float, float],
    height: float,
    loc: tuple[float, float, float],
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    mat: bpy.types.Material | None = None,
    bevel: float = 0.003,
) -> bpy.types.Object:
    """Create a sculpted trapezoidal/chamfered prism along local Z, baked into world space."""
    bm = bmesh.new()
    bx, by = size_bot[0] * 0.5, size_bot[1] * 0.5
    tx, ty = size_top[0] * 0.5, size_top[1] * 0.5
    hz = height * 0.5
    v = [
        bm.verts.new((-bx, -by, -hz)),
        bm.verts.new((bx, -by, -hz)),
        bm.verts.new((bx, by, -hz)),
        bm.verts.new((-bx, by, -hz)),
        bm.verts.new((-tx, -ty, hz)),
        bm.verts.new((tx, -ty, hz)),
        bm.verts.new((tx, ty, hz)),
        bm.verts.new((-tx, ty, hz)),
    ]
    bm.faces.new((v[0], v[3], v[2], v[1]))
    bm.faces.new((v[4], v[5], v[6], v[7]))
    for i in range(4):
        ni = (i + 1) % 4
        bm.faces.new((v[i], v[ni], v[4 + ni], v[4 + i]))
    if bevel > 0.0:
        bmesh.ops.bevel(
            bm,
            geom=list(bm.edges),
            offset=bevel,
            segments=1,
            affect="EDGES",
            clamp_overlap=True,
        )
    bmesh.ops.transform(bm, matrix=_baked_matrix(loc, rot), verts=bm.verts)
    return _finish_bmesh_obj(name, bm, mat)


def add_cyl(
    name: str,
    radius: float,
    depth: float,
    loc: tuple[float, float, float],
    rot: tuple[float, float, float] = (0.0, 90.0, 0.0),
    segs: int = 14,
    mat: bpy.types.Material | None = None,
    radius2: float | None = None,
) -> bpy.types.Object:
    """Create a cylinder/cone with transform baked directly into vertices (default axis +X)."""
    bm = bmesh.new()
    r2 = radius if radius2 is None else radius2
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=radius,
        radius2=r2,
        depth=depth,
    )
    bmesh.ops.transform(bm, matrix=_baked_matrix(loc, rot), verts=bm.verts)
    return _finish_bmesh_obj(name, bm, mat)


def add_tube_ring(
    name: str,
    outer_r: float,
    inner_r: float,
    depth: float,
    loc: tuple[float, float, float],
    rot: tuple[float, float, float] = (0.0, 90.0, 0.0),
    segs: int = 16,
    mat: bpy.types.Material | None = None,
) -> bpy.types.Object:
    """Create a real hollow ring/collar (zero floating caps, clean inner bore)."""
    bm = bmesh.new()
    hd = depth * 0.5
    outer_bot, outer_top, inner_bot, inner_top = [], [], [], []
    for i in range(segs):
        ang = 2.0 * math.pi * i / segs
        ca, sa = math.cos(ang), math.sin(ang)
        outer_bot.append(bm.verts.new((ca * outer_r, sa * outer_r, -hd)))
        outer_top.append(bm.verts.new((ca * outer_r, sa * outer_r, hd)))
        inner_bot.append(bm.verts.new((ca * inner_r, sa * inner_r, -hd)))
        inner_top.append(bm.verts.new((ca * inner_r, sa * inner_r, hd)))
    for i in range(segs):
        ni = (i + 1) % segs
        bm.faces.new((outer_bot[i], outer_bot[ni], outer_top[ni], outer_top[i]))
        bm.faces.new((inner_bot[ni], inner_bot[i], inner_top[i], inner_top[ni]))
        bm.faces.new((outer_top[i], outer_top[ni], inner_top[ni], inner_top[i]))
        bm.faces.new((inner_bot[i], inner_bot[ni], outer_bot[ni], outer_bot[i]))
    bmesh.ops.transform(bm, matrix=_baked_matrix(loc, rot), verts=bm.verts)
    return _finish_bmesh_obj(name, bm, mat)


def add_sphere(
    name: str,
    radius: float,
    loc: tuple[float, float, float],
    segs: int = 18,
    rings: int = 12,
    mat: bpy.types.Material | None = None,
) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    bmesh.ops.transform(bm, matrix=_baked_matrix(loc, (0.0, 0.0, 0.0)), verts=bm.verts)
    return _finish_bmesh_obj(name, bm, mat)


def add_swept_ribbon(
    name: str,
    sections: list[tuple[float, float, float, float, float]],
    mat: bpy.types.Material,
    bevel_edge: bool = False,
) -> bpy.types.Object:
    """Sweep a continuous watertight quad/hex strip along (x, z_top, z_bot, half_y_top, half_y_bot) rings.

    Guarantees zero disconnected or floating curved geometry for blades, magazines, and grips.
    """
    bm = bmesh.new()
    rings = []
    for x, zt, zb, hyt, hyb in sections:
        if bevel_edge:
            zm = (zt + zb) * 0.5
            hym = max(hyt, hyb)
            ring = [
                bm.verts.new((x, 0.0, zb)),
                bm.verts.new((x, hyb, zb + (zt - zb) * 0.18)),
                bm.verts.new((x, hym, zm)),
                bm.verts.new((x, hyt, zt)),
                bm.verts.new((x, -hyt, zt)),
                bm.verts.new((x, -hym, zm)),
                bm.verts.new((x, -hyb, zb + (zt - zb) * 0.18)),
            ]
        else:
            ring = [
                bm.verts.new((x, -hyb, zb)),
                bm.verts.new((x, hyb, zb)),
                bm.verts.new((x, hyt, zt)),
                bm.verts.new((x, -hyt, zt)),
            ]
        rings.append(ring)

    n = len(rings[0])
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(n):
            kn = (k + 1) % n
            bm.faces.new((a[k], a[kn], b[kn], b[k]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    return _finish_bmesh_obj(name, bm, mat)


def add_picatinny_rail(
    prefix: str,
    x_start: float,
    x_end: float,
    z_base: float,
    width: float,
    mat: bpy.types.Material,
    count: int = 7,
) -> list[bpy.types.Object]:
    length = abs(x_end - x_start)
    xc = (x_start + x_end) * 0.5
    parts = [add_box(f"{prefix}_base", (length, width, 0.008), (xc, 0.0, z_base), mat=mat, bevel=0.0015)]
    if count > 1:
        step = (length - 0.014) / (count - 1)
        for i in range(count):
            lx = min(x_start, x_end) + 0.007 + i * step
            parts.append(
                add_box(f"{prefix}_lug{i}", (step * 0.52, width * 1.06, 0.006), (lx, 0.0, z_base + 0.006), mat=mat, bevel=0.001)
            )
    return parts


def add_vent_row(
    prefix: str,
    x_start: float,
    x_end: float,
    y_half: float,
    z: float,
    count: int,
    slot_size: tuple[float, float, float],
    mat: bpy.types.Material,
    rot_y: float = 0.0,
) -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []
    if count <= 1:
        xs = [(x_start + x_end) * 0.5]
    else:
        step = (x_end - x_start) / (count - 1)
        xs = [x_start + i * step for i in range(count)]
    for i, x in enumerate(xs):
        for side in (-1.0, 1.0):
            parts.append(
                add_box(
                    f"{prefix}_{i}_{int(side)}",
                    slot_size,
                    (x, side * y_half, z),
                    rot=(0.0, rot_y, 0.0),
                    mat=mat,
                    bevel=0.0008,
                )
            )
    return parts


def add_bolt_pair(
    prefix: str,
    x: float,
    y_half: float,
    z: float,
    radius: float,
    mat: bpy.types.Material,
) -> list[bpy.types.Object]:
    return [
        add_cyl(f"{prefix}_L", radius, 0.008, (x, -y_half, z), rot=(90.0, 0.0, 0.0), segs=8, mat=mat),
        add_cyl(f"{prefix}_R", radius, 0.008, (x, y_half, z), rot=(90.0, 0.0, 0.0), segs=8, mat=mat),
    ]


def add_curved_ak_mag(
    prefix: str,
    origin: tuple[float, float, float],
    mat_body: bpy.types.Material,
    mat_accent: bpy.types.Material,
    mat_trim: bpy.types.Material,
) -> list[bpy.types.Object]:
    """Swept continuous curved AK banana magazine with floorplate & glowing ammo counter."""
    ox, oy, oz = origin
    bm = bmesh.new()
    w_x, w_y = 0.032, 0.0155
    steps = 7
    rings = []
    for i in range(steps + 1):
        t = i / steps
        ang = math.radians(38.0 * t)
        cx = ox + 0.078 * (1.0 - math.cos(ang)) * 1.48
        cz = oz - 0.220 * math.sin(ang) / math.sin(math.radians(38.0))
        dx = math.cos(ang) * w_x
        dz = math.sin(ang) * w_x
        rings.append((
            bm.verts.new((cx - dx, oy - w_y, cz + dz)),
            bm.verts.new((cx + dx, oy - w_y, cz - dz)),
            bm.verts.new((cx + dx, oy + w_y, cz - dz)),
            bm.verts.new((cx - dx, oy + w_y, cz + dz)),
        ))
    for i in range(steps):
        a, b = rings[i], rings[i + 1]
        for k in range(4):
            kn = (k + 1) % 4
            bm.faces.new((a[k], a[kn], b[kn], b[k]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    mag_obj = _finish_bmesh_obj(f"{prefix}_body", bm, mat_body)

    # Magazine floorplate + ribs + luminous ammo window (matched to forward-swept curvature)
    end_ang = math.radians(38.0)
    ex = ox + 0.078 * (1.0 - math.cos(end_ang)) * 1.48
    ez = oz - 0.220
    parts = [
        mag_obj,
        add_box(f"{prefix}_floorplate", (0.072, 0.036, 0.015), (ex + 0.002, oy, ez - 0.004), rot=(0.0, 36.0, 0.0), mat=mat_trim, bevel=0.002),
        add_box(f"{prefix}_window", (0.016, 0.034, 0.068), (ox + 0.024, oy, oz - 0.116), rot=(0.0, -17.0, 0.0), mat=mat_accent, bevel=0.0015),
        add_box(f"{prefix}_spine_rib", (0.012, 0.034, 0.092), (ox - 0.010, oy, oz - 0.090), rot=(0.0, -12.0, 0.0), mat=mat_trim, bevel=0.0015),
    ]
    return parts


def finalize_and_export(parts: list[bpy.types.Object], weapon_id: str) -> tuple[bpy.types.Object, Path, int, tuple[float, float, float]]:
    """Join baked-vertex parts, orient +X -> +Y (-Z in glTF/Roblox), apply transforms, UV & export GLB."""
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = weapon_id
    obj.rotation_mode = "XYZ"

    # WHY: Build convention is +X forward, +Z up. Rotating +90deg Z makes +Y forward in Blender,
    # which glTF export_yup=True maps directly to Roblox -Z forward, +Y up!
    obj.rotation_euler = Euler((0.0, 0.0, math.radians(90.0)), "XYZ")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")

    tri_count = len(obj.data.polygons)
    dims = (round(obj.dimensions.x, 3), round(obj.dimensions.y, 3), round(obj.dimensions.z, 3))
    if tri_count > 4000:
        raise RuntimeError(f"{weapon_id} exceeded 4000 tri budget: {tri_count} tris")

    out_path = OUT_WEAPONS / f"{weapon_id}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    return obj, out_path, tri_count, dims


# ============================================================================
# PRIMARY WEAPONS (4)
# ============================================================================

def build_akv_pulse():
    """1. AK-V Pulse — Iconic Holo-Sport AK Pulse Rifle (4-Layer Hard-Surface)."""
    pal = create_palette((0, 229, 255))
    parts: list[bpy.types.Object] = [
        # L1: PrimaryFrame
        add_box("Receiver", (0.31, 0.056, 0.088), (0.0, 0.0, 0.020), mat=pal["slate"], bevel=0.006),
        add_tapered_box("DustCover", (0.28, 0.050), (0.26, 0.036), 0.034, (-0.008, 0.0, 0.072), mat=pal["ivory"], bevel=0.004),
        add_box("MagwellCollar", (0.085, 0.048, 0.024), (0.092, 0.0, -0.024), mat=pal["gunmetal"], bevel=0.003),
        # L2: StructuralSubAssemblies (Handguard, Gas Tube, Fluted Barrel, Stock, Grip, Optic)
        add_box("LowerHandguard", (0.24, 0.054, 0.052), (0.255, 0.0, 0.016), mat=pal["ivory"], bevel=0.006),
        add_box("HandguardCore", (0.22, 0.058, 0.018), (0.255, 0.0, 0.010), mat=pal["slate_dark"], bevel=0.002),
        add_box("UpperGasShroud", (0.21, 0.036, 0.032), (0.240, 0.0, 0.058), mat=pal["slate"], bevel=0.005),
        add_cyl("Barrel", 0.0145, 0.25, (0.455, 0.0, 0.024), mat=pal["titanium"], segs=14),
        add_cyl("GasPistonTube", 0.011, 0.085, (0.375, 0.0, 0.056), mat=pal["gunmetal"], segs=10),
        add_box("GasBlock", (0.036, 0.028, 0.052), (0.405, 0.0, 0.042), mat=pal["slate"], bevel=0.003),
        add_box("FrontSightBase", (0.034, 0.022, 0.056), (0.515, 0.0, 0.052), mat=pal["slate"], bevel=0.003),
        add_tube_ring("FrontSightHood", 0.018, 0.013, 0.024, (0.515, 0.0, 0.082), segs=12, mat=pal["gunmetal"]),
        add_box("FrontSightPost", (0.006, 0.005, 0.018), (0.515, 0.0, 0.078), mat=pal["accent"], bevel=0.001),
        add_cyl("MuzzleBrake", 0.020, 0.068, (0.598, 0.0, 0.024), mat=pal["slate"], segs=12),
        add_tube_ring("MuzzleCrown", 0.022, 0.015, 0.012, (0.630, 0.0, 0.024), segs=12, mat=pal["accent"]),
        # Pistol Grip + Connected Trigger Guard + Curved Trigger + Mag Release
        add_box("PistolGrip", (0.052, 0.038, 0.138), (-0.108, 0.0, -0.074), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.056, 0.040, 0.014), (-0.130, 0.0, -0.140), rot=(0.0, 18.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("TriggerGuardBot", (0.095, 0.020, 0.009), (-0.035, 0.0, -0.056), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.011, 0.020, 0.040), (0.012, 0.0, -0.036), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.034), (-0.048, 0.0, -0.034), rot=(0.0, -20.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("MagPaddle", (0.014, 0.014, 0.026), (0.038, 0.0, -0.040), rot=(0.0, 15.0, 0.0), mat=pal["titanium"], bevel=0.0015),
        # Skeletonized Sport Stock + Cheek Riser + Ribbed Buttpad
        add_box("StockHinge", (0.028, 0.046, 0.074), (-0.158, 0.0, 0.016), mat=pal["gunmetal"], bevel=0.003),
        add_box("StockTop", (0.23, 0.034, 0.028), (-0.270, 0.0, 0.028), rot=(0.0, 2.0, 0.0), mat=pal["ivory"], bevel=0.004),
        add_box("StockCheekRiser", (0.12, 0.038, 0.016), (-0.265, 0.0, 0.046), rot=(0.0, 2.0, 0.0), mat=pal["slate"], bevel=0.003),
        add_box("StockStrutBot", (0.23, 0.026, 0.022), (-0.265, 0.0, -0.024), rot=(0.0, -10.0, 0.0), mat=pal["slate"], bevel=0.004),
        add_box("StockWeb", (0.022, 0.024, 0.068), (-0.315, 0.0, -0.006), mat=pal["gunmetal"], bevel=0.002),
        add_box("StockButtpad", (0.032, 0.042, 0.132), (-0.386, 0.0, -0.008), mat=pal["grip"], bevel=0.005),
        # Compact Reflex Holo Sight
        add_box("HoloBase", (0.088, 0.036, 0.016), (-0.012, 0.0, 0.106), mat=pal["gunmetal"], bevel=0.002),
        add_box("HoloHoodTop", (0.068, 0.042, 0.009), (-0.012, 0.0, 0.148), mat=pal["slate"], bevel=0.002),
        add_box("HoloHoodL", (0.068, 0.007, 0.038), (-0.012, -0.018, 0.130), mat=pal["slate"], bevel=0.0015),
        add_box("HoloHoodR", (0.068, 0.007, 0.038), (-0.012, 0.018, 0.130), mat=pal["slate"], bevel=0.0015),
        add_box("HoloLens", (0.006, 0.028, 0.028), (0.014, 0.0, 0.130), mat=pal["optic"], bevel=0.0005),
        # L3 & L4: Mechanical Joinery + Micro Details (Charging Handle, Selector, Side Accents, Cooling Vents, Pins)
        add_box("EjectionPort", (0.082, 0.006, 0.024), (0.035, 0.027, 0.048), mat=pal["titanium"], bevel=0.001),
        add_cyl("ChargingHandle", 0.007, 0.030, (0.056, 0.038, 0.044), rot=(90.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
        add_box("SelectorLever", (0.068, 0.007, 0.014), (-0.035, 0.030, 0.022), rot=(0.0, -8.0, 0.0), mat=pal["gunmetal"], bevel=0.001),
        add_box("SideAccentStrip", (0.24, 0.060, 0.010), (0.005, 0.0, 0.040), mat=pal["accent"], bevel=0.0015),
        add_box("GasTubeGlow", (0.16, 0.040, 0.009), (0.240, 0.0, 0.058), mat=pal["accent"], bevel=0.0015),
        add_box("MuzzlePortL", (0.016, 0.042, 0.010), (0.588, 0.0, 0.024), mat=pal["slate_dark"], bevel=0.001),
        add_box("MuzzlePortR", (0.016, 0.042, 0.010), (0.610, 0.0, 0.024), mat=pal["slate_dark"], bevel=0.001),
    ]
    parts.extend(add_picatinny_rail("AKRail", -0.095, 0.075, 0.092, 0.026, pal["titanium"], count=7))
    parts.extend(add_vent_row("HGVent", 0.175, 0.325, 0.028, 0.016, 4, (0.026, 0.006, 0.010), pal["slate_dark"]))
    parts.extend(add_vent_row("GasVent", 0.175, 0.305, 0.019, 0.064, 3, (0.022, 0.004, 0.007), pal["titanium"]))
    parts.extend(add_bolt_pair("RecPin1", -0.075, 0.028, 0.010, 0.005, pal["titanium"]))
    parts.extend(add_bolt_pair("RecPin2", 0.055, 0.028, 0.010, 0.005, pal["titanium"]))
    parts.extend(add_curved_ak_mag("AKMag", (0.092, 0.0, -0.026), pal["slate"], pal["accent"], pal["gunmetal"]))
    return finalize_and_export(parts, "akv_pulse")


def build_burst_vx():
    """2. Burst-VX — Sleek 3-Round Precision Bullpup Pulse Carbine."""
    pal = create_palette((56, 189, 248))
    parts: list[bpy.types.Object] = [
        # L1: PrimaryFrame (Compact Bullpup Monocoque Shell)
        add_box("MainChassis", (0.48, 0.058, 0.098), (-0.04, 0.0, 0.018), mat=pal["slate"], bevel=0.006),
        add_tapered_box("UpperShroud", (0.44, 0.054), (0.40, 0.038), 0.036, (-0.01, 0.0, 0.076), mat=pal["ivory"], bevel=0.005),
        add_box("RearButtstock", (0.11, 0.052, 0.122), (-0.30, 0.0, 0.006), mat=pal["slate"], bevel=0.006),
        add_box("ButtPad", (0.028, 0.050, 0.128), (-0.362, 0.0, 0.002), mat=pal["grip"], bevel=0.005),
        # L2: StructuralSubAssemblies (Bullpup Rear Mag, Forward Grip, Carry-Rail Bridge, Shrouded Barrel)
        add_box("BullpupMag", (0.068, 0.032, 0.155), (-0.185, 0.0, -0.088), rot=(0.0, -10.0, 0.0), mat=pal["gunmetal"], bevel=0.004),
        add_box("MagFloor", (0.074, 0.036, 0.016), (-0.172, 0.0, -0.164), rot=(0.0, -10.0, 0.0), mat=pal["accent"], bevel=0.002),
        add_box("PistolGrip", (0.050, 0.038, 0.128), (0.015, 0.0, -0.078), rot=(0.0, 16.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("TriggerGuard", (0.085, 0.022, 0.010), (0.078, 0.0, -0.056), mat=pal["slate"], bevel=0.002),
        add_box("TriggerGuardFront", (0.014, 0.024, 0.044), (0.120, 0.0, -0.034), mat=pal["slate"], bevel=0.002),
        add_box("Trigger", (0.009, 0.009, 0.030), (0.072, 0.0, -0.034), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("AngledForegrip", (0.105, 0.038, 0.042), (0.215, 0.0, -0.028), rot=(0.0, -16.0, 0.0), mat=pal["grip"], bevel=0.005),
        add_box("ForwardShroud", (0.19, 0.048, 0.062), (0.265, 0.0, 0.024), mat=pal["ivory"], bevel=0.006),
        add_cyl("MatchBarrel", 0.015, 0.16, (0.415, 0.0, 0.030), mat=pal["titanium"], segs=14),
        add_box("FlashHiderTop", (0.055, 0.010, 0.008), (0.505, 0.0, 0.044), mat=pal["gunmetal"], bevel=0.001),
        add_box("FlashHiderBot", (0.055, 0.010, 0.008), (0.505, 0.0, 0.016), mat=pal["gunmetal"], bevel=0.001),
        add_cyl("MuzzleCollar", 0.020, 0.022, (0.476, 0.0, 0.030), mat=pal["accent"], segs=12),
        # Integrated Bullpup Carry Bridge + 2x Prism Optic
        add_box("BridgePostRear", (0.038, 0.028, 0.042), (-0.150, 0.0, 0.108), mat=pal["gunmetal"], bevel=0.003),
        add_box("BridgePostFront", (0.038, 0.028, 0.042), (0.175, 0.0, 0.108), mat=pal["gunmetal"], bevel=0.003),
        add_box("CarryBridge", (0.37, 0.032, 0.016), (0.012, 0.0, 0.130), mat=pal["slate"], bevel=0.003),
        add_cyl("PrismOpticBody", 0.022, 0.115, (0.005, 0.0, 0.160), mat=pal["slate"], segs=14),
        add_cyl("PrismLensF", 0.018, 0.010, (0.062, 0.0, 0.160), mat=pal["optic"], segs=14),
        add_cyl("PrismLensR", 0.016, 0.010, (-0.052, 0.0, 0.160), mat=pal["glass"], segs=14),
        # L3 & L4: Joinery + Micro Details (Burst Status LEDs, Cooling Louvres, Cheek Panel, Pins)
        add_box("BurstGlowSide", (0.28, 0.062, 0.011), (-0.01, 0.0, 0.040), mat=pal["accent"], bevel=0.0015),
        add_box("BurstLED1", (0.012, 0.056, 0.008), (-0.215, 0.0, 0.052), mat=pal["accent"], bevel=0.001),
        add_box("BurstLED2", (0.012, 0.056, 0.008), (-0.195, 0.0, 0.052), mat=pal["accent"], bevel=0.001),
        add_box("BurstLED3", (0.012, 0.056, 0.008), (-0.175, 0.0, 0.052), mat=pal["accent"], bevel=0.001),
        add_box("CheekPad", (0.14, 0.052, 0.014), (-0.220, 0.0, 0.072), mat=pal["grip"], bevel=0.003),
    ]
    parts.extend(add_picatinny_rail("BurstRail", -0.14, 0.16, 0.141, 0.024, pal["titanium"], count=8))
    parts.extend(add_vent_row("BurstVent", 0.195, 0.330, 0.025, 0.032, 4, (0.022, 0.006, 0.012), pal["slate_dark"], rot_y=18.0))
    parts.extend(add_bolt_pair("BurstPin1", -0.11, 0.030, 0.010, 0.005, pal["titanium"]))
    parts.extend(add_bolt_pair("BurstPin2", 0.09, 0.030, 0.010, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "burst_vx")


def build_breach_12():
    """3. Breach-12 — Heavy Holo-Sport Tactical Pump Shotgun with Side-Saddle Shells."""
    pal = create_palette((255, 152, 32))
    parts: list[bpy.types.Object] = [
        # L1: PrimaryFrame
        add_box("Receiver", (0.29, 0.066, 0.096), (-0.01, 0.0, 0.022), mat=pal["slate"], bevel=0.007),
        add_box("TopVentShroud", (0.48, 0.050, 0.024), (0.16, 0.0, 0.076), mat=pal["ivory"], bevel=0.005),
        # L2: StructuralSubAssemblies (Heavy Barrel, Mag Tube, Ribbed Pump Forend, Breach Choke, Stock)
        add_cyl("HeavyBarrel", 0.021, 0.46, (0.35, 0.0, 0.044), mat=pal["titanium"], segs=14),
        add_cyl("MagTube", 0.0175, 0.42, (0.33, 0.0, 0.000), mat=pal["gunmetal"], segs=12),
        add_box("BarrelClamp", (0.032, 0.044, 0.072), (0.495, 0.0, 0.022), mat=pal["slate"], bevel=0.003),
        add_box("PumpForend", (0.19, 0.064, 0.056), (0.28, 0.0, -0.004), mat=pal["ivory"], bevel=0.007),
        add_box("PumpGlowBar", (0.13, 0.068, 0.011), (0.28, 0.0, -0.004), mat=pal["accent"], bevel=0.0015),
        add_box("ActionSlideBarL", (0.18, 0.006, 0.010), (0.17, -0.026, 0.000), mat=pal["titanium"], bevel=0.001),
        add_box("ActionSlideBarR", (0.18, 0.006, 0.010), (0.17, 0.026, 0.000), mat=pal["titanium"], bevel=0.001),
        add_box("BreachChoke", (0.062, 0.052, 0.060), (0.575, 0.0, 0.036), mat=pal["slate"], bevel=0.004),
        add_box("ChokeGlow", (0.014, 0.056, 0.056), (0.596, 0.0, 0.036), mat=pal["accent"], bevel=0.0015),
        # Tactical Stock + Grip + Trigger Guard
        add_box("StockBody", (0.26, 0.048, 0.090), (-0.26, 0.0, -0.008), rot=(0.0, 5.0, 0.0), mat=pal["slate"], bevel=0.007),
        add_box("StockCheek", (0.14, 0.050, 0.022), (-0.25, 0.0, 0.044), rot=(0.0, 5.0, 0.0), mat=pal["ivory_mid"], bevel=0.004),
        add_box("StockPad", (0.030, 0.050, 0.118), (-0.392, 0.0, -0.018), mat=pal["grip"], bevel=0.005),
        add_box("PistolGrip", (0.054, 0.042, 0.128), (-0.118, 0.0, -0.072), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("TriggerGuard", (0.088, 0.022, 0.010), (-0.048, 0.0, -0.054), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.010, 0.010, 0.030), (-0.058, 0.0, -0.032), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        # L3 & L4: Ghost-Ring Sight + Side-Saddle 4-Shell Rack + Pump Ribs + Heatshield Vents
        add_tube_ring("GhostRingRear", 0.016, 0.011, 0.018, (-0.085, 0.0, 0.104), segs=12, mat=pal["gunmetal"]),
        add_box("FrontSightBlade", (0.022, 0.012, 0.026), (0.565, 0.0, 0.076), mat=pal["accent"], bevel=0.0015),
        add_box("ShellRack", (0.145, 0.012, 0.036), (-0.015, -0.038, 0.028), mat=pal["gunmetal"], bevel=0.002),
        add_box("EjectionPort", (0.080, 0.008, 0.028), (0.025, 0.032, 0.034), mat=pal["titanium"], bevel=0.001),
    ]
    # 4 individual tactical energy shells clipped into the side saddle!
    for i in range(4):
        sx = -0.068 + i * 0.035
        parts.append(add_cyl(f"ShellBody_{i}", 0.0095, 0.054, (sx, -0.046, 0.032), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["accent"]))
        parts.append(add_cyl(f"ShellBrass_{i}", 0.0102, 0.016, (sx, -0.046, 0.006), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["amber_metal"]))
    parts.extend(add_vent_row("PumpRib", 0.215, 0.345, 0.033, -0.004, 5, (0.010, 0.006, 0.042), pal["slate_dark"]))
    parts.extend(add_vent_row("HeatVent", 0.155, 0.375, 0.026, 0.076, 6, (0.020, 0.005, 0.009), pal["slate_dark"]))
    parts.extend(add_bolt_pair("ShotgunPin", -0.045, 0.034, 0.005, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "breach_12")


def build_rail_x50():
    """4. Rail-X50 — Precision Electromagnetic Twin-Rail Sniper with Long Scope & Bipod."""
    pal = create_palette((54, 242, 154))
    parts: list[bpy.types.Object] = [
        # L1: PrimaryFrame
        add_box("ChassisCore", (0.44, 0.058, 0.088), (0.01, 0.0, 0.016), mat=pal["slate"], bevel=0.006),
        add_box("ChassisArmor", (0.38, 0.062, 0.056), (0.02, 0.0, 0.032), mat=pal["ivory"], bevel=0.006),
        # L2: Twin Electromagnetic Accelerator Rails + Plasma Core + Yoke Clamps + Muzzle Brake
        add_box("UpperRail", (0.56, 0.030, 0.022), (0.49, 0.0, 0.048), mat=pal["slate"], bevel=0.003),
        add_box("LowerRail", (0.56, 0.030, 0.022), (0.49, 0.0, 0.004), mat=pal["slate"], bevel=0.003),
        add_cyl("PlasmaCoreRod", 0.0095, 0.54, (0.48, 0.0, 0.026), mat=pal["accent"], segs=12),
        add_box("RailYoke1", (0.028, 0.044, 0.072), (0.29, 0.0, 0.026), mat=pal["titanium"], bevel=0.003),
        add_box("RailYoke2", (0.028, 0.044, 0.072), (0.48, 0.0, 0.026), mat=pal["titanium"], bevel=0.003),
        add_box("RailYoke3", (0.028, 0.044, 0.072), (0.66, 0.0, 0.026), mat=pal["titanium"], bevel=0.003),
        add_tapered_box("RailMuzzle", (0.075, 0.046), (0.068, 0.038), 0.068, (0.785, 0.0, 0.026), mat=pal["gunmetal"], bevel=0.003),
        add_box("MuzzleGlow", (0.012, 0.048, 0.066), (0.816, 0.0, 0.026), mat=pal["accent"], bevel=0.0015),
        # Precision Telescopic Optic (Tube, Sunshade Bell, Eyepiece, Dual Rings, Turrets, Lens)
        add_cyl("ScopeTube", 0.020, 0.25, (0.03, 0.0, 0.126), mat=pal["slate"], segs=14),
        add_cyl("ScopeBell", 0.031, 0.078, (0.185, 0.0, 0.126), mat=pal["gunmetal"], segs=14, radius2=0.022),
        add_cyl("ScopeEyepiece", 0.024, 0.055, (-0.115, 0.0, 0.126), mat=pal["gunmetal"], segs=14, radius2=0.021),
        add_cyl("ScopeFrontLens", 0.027, 0.008, (0.224, 0.0, 0.126), mat=pal["optic"], segs=14),
        add_cyl("ScopeTurretTop", 0.011, 0.022, (0.035, 0.0, 0.150), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_cyl("ScopeTurretSide", 0.010, 0.022, (0.035, 0.024, 0.126), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("ScopeMount1", (0.026, 0.038, 0.048), (-0.035, 0.0, 0.095), mat=pal["titanium"], bevel=0.002),
        add_box("ScopeMount2", (0.026, 0.038, 0.048), (0.095, 0.0, 0.095), mat=pal["titanium"], bevel=0.002),
        # Heavy Box Magazine, Precision Stock, Cheek Rest, Grip, Stowed Bipod
        add_box("BoxMag", (0.098, 0.036, 0.105), (0.095, 0.0, -0.075), mat=pal["slate"], bevel=0.004),
        add_box("MagStripe", (0.076, 0.040, 0.012), (0.095, 0.0, -0.098), mat=pal["accent"], bevel=0.0015),
        add_box("StockFrame", (0.28, 0.044, 0.092), (-0.31, 0.0, -0.006), mat=pal["slate"], bevel=0.006),
        add_box("CheekRest", (0.145, 0.048, 0.024), (-0.29, 0.0, 0.052), mat=pal["ivory"], bevel=0.005),
        add_box("Buttpad", (0.032, 0.046, 0.124), (-0.455, 0.0, -0.008), mat=pal["grip"], bevel=0.005),
        add_box("PistolGrip", (0.048, 0.038, 0.132), (-0.125, 0.0, -0.072), rot=(0.0, 16.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("TriggerGuard", (0.090, 0.020, 0.009), (-0.055, 0.0, -0.056), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.030), (-0.068, 0.0, -0.034), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        # Stowed Under-Rail Bipod Legs
        add_cyl("BipodLegL", 0.008, 0.19, (0.37, -0.030, -0.018), rot=(0.0, 90.0, 0.0), segs=8, mat=pal["titanium"]),
        add_cyl("BipodLegR", 0.008, 0.19, (0.37, 0.030, -0.018), rot=(0.0, 90.0, 0.0), segs=8, mat=pal["titanium"]),
        add_box("BoltHandle", (0.014, 0.044, 0.014), (-0.060, 0.042, 0.034), mat=pal["titanium"], bevel=0.002),
    ]
    parts.extend(add_picatinny_rail("RailTopPic", -0.13, 0.18, 0.066, 0.026, pal["gunmetal"], count=8))
    parts.extend(add_vent_row("RailFin", 0.34, 0.61, 0.016, 0.026, 6, (0.010, 0.010, 0.044), pal["gunmetal"]))
    parts.extend(add_bolt_pair("SniperPin", -0.02, 0.032, 0.010, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "rail_x50")


# ============================================================================
# SECONDARY WEAPONS (4)
# ============================================================================

def build_volt_19():
    """5. Volt-19 — Crisp Holo-Sport Tactical Sidearm with Underbarrel Laser & Micro Optic."""
    pal = create_palette((0, 229, 255))
    parts: list[bpy.types.Object] = [
        # L1: PrimaryFrame
        add_box("Slide", (0.24, 0.042, 0.048), (0.030, 0.0, 0.044), mat=pal["ivory"], bevel=0.005),
        add_box("LowerFrame", (0.22, 0.038, 0.030), (0.022, 0.0, 0.008), mat=pal["slate"], bevel=0.004),
        # L2: Barrel, Grip, Magwell, Micro Reflex Optic, Underbarrel Laser
        add_cyl("Barrel", 0.0115, 0.055, (0.158, 0.0, 0.042), mat=pal["titanium"], segs=12),
        add_box("EjectionPort", (0.052, 0.044, 0.018), (0.042, 0.0, 0.054), mat=pal["titanium"], bevel=0.0015),
        add_box("Grip", (0.056, 0.036, 0.126), (-0.062, 0.0, -0.060), rot=(0.0, 16.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("MagwellFlare", (0.062, 0.040, 0.014), (-0.078, 0.0, -0.118), rot=(0.0, 16.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("MagBase", (0.060, 0.036, 0.018), (-0.082, 0.0, -0.132), rot=(0.0, 16.0, 0.0), mat=pal["accent"], bevel=0.003),
        add_box("TriggerGuardBot", (0.068, 0.018, 0.008), (0.004, 0.0, -0.040), mat=pal["slate"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.034), (0.038, 0.0, -0.024), mat=pal["slate"], bevel=0.0015),
        add_box("Trigger", (0.008, 0.008, 0.028), (-0.008, 0.0, -0.022), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("LaserPod", (0.064, 0.030, 0.024), (0.095, 0.0, -0.016), mat=pal["gunmetal"], bevel=0.003),
        add_cyl("LaserEmitter", 0.007, 0.010, (0.128, 0.0, -0.016), mat=pal["accent"], segs=10),
        add_box("MicroDotFrame", (0.046, 0.030, 0.024), (-0.025, 0.0, 0.078), mat=pal["slate"], bevel=0.003),
        add_box("MicroDotLens", (0.006, 0.022, 0.016), (-0.006, 0.0, 0.080), mat=pal["optic"], bevel=0.0005),
        # L3 & L4: Slide Glow Strip, Front/Rear Serrations, Iron Sight, Takedown Pins
        add_box("SlideGlow", (0.165, 0.045, 0.008), (0.036, 0.0, 0.046), mat=pal["accent"], bevel=0.0015),
        add_box("FrontSight", (0.014, 0.008, 0.012), (0.136, 0.0, 0.072), mat=pal["accent"], bevel=0.001),
    ]
    parts.extend(add_vent_row("RearSerr", -0.075, -0.035, 0.0215, 0.044, 5, (0.004, 0.003, 0.028), pal["slate_dark"], rot_y=12.0))
    parts.extend(add_vent_row("FrontSerr", 0.088, 0.118, 0.0215, 0.044, 4, (0.004, 0.003, 0.024), pal["slate_dark"], rot_y=12.0))
    parts.extend(add_bolt_pair("VoltPin", 0.008, 0.019, 0.012, 0.004, pal["titanium"]))
    return finalize_and_export(parts, "volt_19")


def build_uzi_flux():
    """6. Uzi-Flux — Compact High-RPM Tactical Machine Pistol with Folding Brace."""
    pal = create_palette((255, 200, 32))
    parts: list[bpy.types.Object] = [
        # L1: PrimaryFrame
        add_box("UpperReceiver", (0.26, 0.056, 0.082), (0.015, 0.0, 0.034), mat=pal["slate"], bevel=0.006),
        add_box("TopCover", (0.24, 0.048, 0.022), (0.015, 0.0, 0.082), mat=pal["ivory"], bevel=0.004),
        add_box("LowerHousing", (0.16, 0.044, 0.034), (-0.015, 0.0, -0.018), mat=pal["gunmetal"], bevel=0.004),
        # L2: Barrel Nut, Shrouded Barrel, Vertical Center Grip + Extended Stick Mag + Wire Brace
        add_cyl("BarrelNut", 0.024, 0.028, (0.156, 0.0, 0.036), mat=pal["gunmetal"], segs=12),
        add_cyl("BarrelShroud", 0.017, 0.095, (0.205, 0.0, 0.036), mat=pal["titanium"], segs=12),
        add_tube_ring("MuzzleRing", 0.019, 0.013, 0.014, (0.252, 0.0, 0.036), segs=12, mat=pal["accent"]),
        add_box("CenterGrip", (0.056, 0.040, 0.128), (-0.015, 0.0, -0.076), rot=(0.0, 7.0, 0.0), mat=pal["grip"], bevel=0.005),
        add_box("ExtendedMag", (0.038, 0.028, 0.195), (-0.024, 0.0, -0.152), rot=(0.0, 7.0, 0.0), mat=pal["slate"], bevel=0.003),
        add_box("MagBumper", (0.044, 0.032, 0.022), (-0.036, 0.0, -0.248), rot=(0.0, 7.0, 0.0), mat=pal["accent"], bevel=0.003),
        add_box("MagStripe", (0.012, 0.031, 0.105), (-0.027, 0.0, -0.175), rot=(0.0, 7.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("ForeGripPanel", (0.095, 0.048, 0.040), (0.090, 0.0, -0.016), mat=pal["grip"], bevel=0.004),
        add_box("TriggerGuard", (0.068, 0.020, 0.009), (0.032, 0.0, -0.060), mat=pal["slate"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (0.024, 0.0, -0.040), rot=(0.0, -16.0, 0.0), mat=pal["accent"], bevel=0.001),
        # Compact Folding Stock Brace
        add_box("BraceHinge", (0.024, 0.042, 0.054), (-0.124, 0.0, 0.028), mat=pal["gunmetal"], bevel=0.003),
        add_cyl("BraceRodTop", 0.007, 0.145, (-0.195, 0.0, 0.046), mat=pal["titanium"], segs=8),
        add_cyl("BraceRodBot", 0.007, 0.145, (-0.195, 0.0, 0.008), mat=pal["titanium"], segs=8),
        add_box("BraceButt", (0.020, 0.034, 0.084), (-0.268, 0.0, 0.024), mat=pal["grip"], bevel=0.004),
        # L3 & L4: Top Cocking Knob, Protective Sight Ears, Energy Band, Cooling Channels
        add_cyl("TopCockKnob", 0.014, 0.018, (0.020, 0.0, 0.102), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("RearSightEarL", (0.024, 0.006, 0.024), (-0.090, -0.016, 0.102), mat=pal["slate"], bevel=0.001),
        add_box("RearSightEarR", (0.024, 0.006, 0.024), (-0.090, 0.016, 0.102), mat=pal["slate"], bevel=0.001),
        add_box("FrontSightEarL", (0.022, 0.006, 0.026), (0.118, -0.014, 0.102), mat=pal["slate"], bevel=0.001),
        add_box("FrontSightEarR", (0.022, 0.006, 0.026), (0.118, 0.014, 0.102), mat=pal["slate"], bevel=0.001),
        add_box("FrontSightDot", (0.007, 0.006, 0.014), (0.118, 0.0, 0.102), mat=pal["accent"], bevel=0.001),
        add_box("EnergyBand", (0.20, 0.060, 0.011), (0.015, 0.0, 0.044), mat=pal["accent"], bevel=0.0015),
    ]
    parts.extend(add_vent_row("UziChannel", -0.065, 0.095, 0.029, 0.022, 4, (0.028, 0.004, 0.012), pal["slate_dark"]))
    parts.extend(add_bolt_pair("UziPin", -0.06, 0.029, 0.056, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "uzi_flux")


def build_apex_revolver():
    """7. Apex-6 — Heavy Precision 6-Shooter Revolver with Fluted Cylinder & Vented Rib Barrel."""
    pal = create_palette((255, 84, 68))
    parts: list[bpy.types.Object] = [
        # L1: PrimaryFrame (Sculpted Top-Strap + Lower Frame around Cylinder Window)
        add_box("TopStrap", (0.135, 0.036, 0.020), (-0.015, 0.0, 0.072), mat=pal["slate"], bevel=0.003),
        add_box("RearBreech", (0.068, 0.042, 0.088), (-0.082, 0.0, 0.026), mat=pal["slate"], bevel=0.005),
        add_box("BottomFrame", (0.115, 0.036, 0.026), (-0.012, 0.0, -0.022), mat=pal["slate"], bevel=0.003),
        add_box("FrontFrame", (0.032, 0.042, 0.084), (0.058, 0.0, 0.028), mat=pal["slate"], bevel=0.004),
        # L2: 6-Chamber Rotating Fluted Cylinder + Heavy Vented Full-Underlug Barrel + Ergonomic Grip
        add_cyl("CylinderCore", 0.036, 0.076, (-0.005, 0.0, 0.028), mat=pal["titanium"], segs=18),
        add_cyl("CylinderPin", 0.008, 0.135, (0.015, 0.0, 0.028), mat=pal["gunmetal"], segs=10),
        # Heavy Barrel + Full Underlug + Top Vented Rib
        add_box("BarrelShroud", (0.215, 0.034, 0.058), (0.175, 0.0, 0.034), mat=pal["ivory"], bevel=0.004),
        add_box("BarrelTopRib", (0.215, 0.026, 0.016), (0.175, 0.0, 0.068), mat=pal["slate"], bevel=0.002),
        add_cyl("InnerBarrel", 0.014, 0.235, (0.180, 0.0, 0.046), mat=pal["titanium"], segs=14),
        add_cyl("UnderlugRod", 0.011, 0.195, (0.165, 0.0, 0.014), mat=pal["gunmetal"], segs=10),
        # Spurred Hammer, Trigger Guard, Curved Trigger, Swept Sport Grip
        add_box("Hammer", (0.036, 0.014, 0.040), (-0.116, 0.0, 0.064), rot=(0.0, 28.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("TriggerGuardBot", (0.064, 0.016, 0.008), (-0.040, 0.0, -0.056), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.016, 0.032), (-0.010, 0.0, -0.042), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.044, 0.0, -0.036), rot=(0.0, -20.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("GripUpper", (0.054, 0.038, 0.096), (-0.112, 0.0, -0.044), rot=(0.0, 22.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripLower", (0.060, 0.040, 0.078), (-0.138, 0.0, -0.102), rot=(0.0, 30.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripMedallion", (0.022, 0.043, 0.034), (-0.125, 0.0, -0.074), rot=(0.0, 26.0, 0.0), mat=pal["accent"], bevel=0.002),
        # L3 & L4: Barrel Accent Rail, Fiber Optic Front Ramp, Rear Adjustable Sight
        add_box("BarrelAccent", (0.185, 0.038, 0.008), (0.175, 0.0, 0.040), mat=pal["accent"], bevel=0.001),
        add_box("FrontRampSight", (0.026, 0.010, 0.018), (0.268, 0.0, 0.082), rot=(0.0, -14.0, 0.0), mat=pal["accent"], bevel=0.0015),
        add_box("RearNotchSight", (0.024, 0.024, 0.012), (-0.078, 0.0, 0.084), mat=pal["gunmetal"], bevel=0.0015),
    ]
    # 6 Cylinder Flutes + 6 Cartridge Rims at rear of cylinder!
    for i in range(6):
        ang = math.radians(i * 60.0 + 30.0)
        fy = math.cos(ang) * 0.034
        fz = 0.028 + math.sin(ang) * 0.034
        parts.append(add_cyl(f"CylFlute_{i}", 0.006, 0.056, (-0.004, fy, fz), mat=pal["slate_dark"], segs=8))
        ry = math.cos(ang) * 0.021
        rz = 0.028 + math.sin(ang) * 0.021
        parts.append(add_cyl(f"CartridgeRim_{i}", 0.0075, 0.008, (-0.044, ry, rz), mat=pal["amber_metal"], segs=8))
    # 4 Barrel Rib Vent Ports
    parts.extend(add_vent_row("RibVent", 0.095, 0.235, 0.014, 0.068, 4, (0.024, 0.008, 0.008), pal["slate_dark"]))
    parts.extend(add_bolt_pair("RevPin", -0.072, 0.022, 0.014, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "apex_revolver")


def build_ion_beam():
    """8. Ion-Beam — Futuristic Open-Emitter Continuous Plasma Sidearm."""
    pal = create_palette((0, 229, 255))
    parts: list[bpy.types.Object] = [
        # L1: PrimaryFrame
        add_box("MainBody", (0.22, 0.050, 0.074), (-0.01, 0.0, 0.032), mat=pal["slate"], bevel=0.006),
        add_tapered_box("UpperCowling", (0.20, 0.048), (0.18, 0.034), 0.026, (-0.01, 0.0, 0.078), mat=pal["ivory"], bevel=0.004),
        # L2: Open Dual-Prong Focusing Fork + Plasma Emitter Rings + Side Energy Battery Cell
        add_box("EmitterForkTop", (0.145, 0.034, 0.016), (0.160, 0.0, 0.062), mat=pal["ivory"], bevel=0.003),
        add_box("EmitterForkBot", (0.145, 0.034, 0.016), (0.160, 0.0, 0.014), mat=pal["slate"], bevel=0.003),
        add_cyl("PlasmaCoreEmitter", 0.011, 0.135, (0.155, 0.0, 0.038), mat=pal["accent"], segs=12),
        add_tube_ring("FocusRing1", 0.024, 0.016, 0.012, (0.135, 0.0, 0.038), segs=14, mat=pal["titanium"]),
        add_tube_ring("FocusRing2", 0.022, 0.015, 0.012, (0.185, 0.0, 0.038), segs=14, mat=pal["titanium"]),
        add_tube_ring("FocusRing3", 0.020, 0.013, 0.010, (0.226, 0.0, 0.038), segs=14, mat=pal["accent"]),
        # Exposed Glowing Energy Cell inside Mid Chassis
        add_cyl("EnergyBattery", 0.019, 0.095, (0.015, 0.0, 0.034), mat=pal["optic"], segs=14),
        add_cyl("BatteryCapF", 0.021, 0.014, (0.064, 0.0, 0.034), mat=pal["titanium"], segs=12),
        add_cyl("BatteryCapR", 0.021, 0.014, (-0.034, 0.0, 0.034), mat=pal["titanium"], segs=12),
        # Contoured Sport Grip + Knuckle Guard + Rear Charge Readout
        add_box("Grip", (0.054, 0.038, 0.128), (-0.074, 0.0, -0.056), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBackstrap", (0.016, 0.036, 0.118), (-0.098, 0.0, -0.052), rot=(0.0, 18.0, 0.0), mat=pal["ivory"], bevel=0.003),
        add_box("KnuckleGuard", (0.078, 0.020, 0.010), (-0.006, 0.0, -0.044), mat=pal["gunmetal"], bevel=0.002),
        add_box("KnuckleFront", (0.012, 0.020, 0.044), (0.032, 0.0, -0.022), mat=pal["gunmetal"], bevel=0.002),
        add_box("Trigger", (0.009, 0.009, 0.026), (-0.022, 0.0, -0.022), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("RearHoloScreen", (0.010, 0.032, 0.028), (-0.122, 0.0, 0.052), mat=pal["accent"], bevel=0.0015),
    ]
    # Dorsal Heat-Sink Cooling Fins
    for i in range(6):
        fx = -0.075 + i * 0.028
        parts.append(add_box(f"HeatFin_{i}", (0.010, 0.038, 0.014), (fx, 0.0, 0.094), mat=pal["titanium"], bevel=0.001))
    parts.extend(add_bolt_pair("IonPin", -0.065, 0.026, 0.026, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "ion_beam")


# ============================================================================
# MELEE WEAPONS (4)
# ============================================================================

def build_aero_katana():
    """9. Aero-Katana — Gently Curved Sport-Tech Energy Blade with Octagonal Tech-Tsuba."""
    pal = create_palette((0, 229, 255))
    # Continuous smoothly curved katana spine + luminous energy edge
    spine_sections: list[tuple[float, float, float, float, float]] = []
    edge_sections: list[tuple[float, float, float, float, float]] = []
    steps = 10
    for i in range(steps + 1):
        t = i / steps
        x = -0.015 + t * 0.72
        curve_z = 0.042 * (t ** 2.1)
        taper = 1.0 - 0.35 * (t ** 2.2)
        if i == steps:
            # Crisp Kissaki Tip
            spine_sections.append((x + 0.055, curve_z + 0.020, curve_z + 0.004, 0.002, 0.0015))
            edge_sections.append((x + 0.062, curve_z + 0.006, curve_z + 0.002, 0.0015, 0.001))
        else:
            spine_sections.append((x, curve_z + 0.019 * taper, curve_z - 0.003 * taper, 0.006 * taper, 0.005 * taper))
            edge_sections.append((x, curve_z - 0.002 * taper, curve_z - 0.016 * taper, 0.0042 * taper, 0.0015))

    parts: list[bpy.types.Object] = [
        # L1 & L2: Swept Blade Spine + Glowing Plasma Edge + Tang Collar (Habaki) + Hilt (Tsuka)
        add_swept_ribbon("BladeSpine", spine_sections, pal["slate"], bevel_edge=False),
        add_swept_ribbon("EnergyEdge", edge_sections, pal["accent"], bevel_edge=True),
        add_box("HabakiCollar", (0.036, 0.018, 0.038), (0.004, 0.0, 0.002), mat=pal["titanium"], bevel=0.002),
        # Sculpted Geometric Tech-Tsuba Handguard
        add_box("TsubaCore", (0.018, 0.068, 0.098), (-0.024, 0.0, 0.000), mat=pal["ivory"], bevel=0.005),
        add_box("TsubaInnerRing", (0.022, 0.048, 0.072), (-0.024, 0.0, 0.000), mat=pal["slate"], bevel=0.003),
        add_box("TsubaGlowTop", (0.024, 0.026, 0.010), (-0.024, 0.0, 0.036), mat=pal["accent"], bevel=0.0015),
        add_box("TsubaGlowBot", (0.024, 0.026, 0.010), (-0.024, 0.0, -0.036), mat=pal["accent"], bevel=0.0015),
        # Ergonomic Oval Hilt + Pommel Cap (Kashira) + Grip Diamonds + Mekugi Tang Pins
        add_box("HiltCore", (0.255, 0.026, 0.036), (-0.160, 0.0, 0.000), mat=pal["grip"], bevel=0.006),
        add_box("FuchiCollar", (0.024, 0.030, 0.040), (-0.046, 0.0, 0.000), mat=pal["titanium"], bevel=0.003),
        add_box("KashiraPommel", (0.030, 0.030, 0.040), (-0.295, 0.0, 0.000), mat=pal["titanium"], bevel=0.004),
        add_box("PommelAccent", (0.012, 0.032, 0.024), (-0.308, 0.0, 0.000), mat=pal["accent"], bevel=0.0015),
    ]
    # Tsuka-ito diamond wrap ribs along hilt
    for i in range(7):
        wx = -0.074 - i * 0.032
        parts.append(add_box(f"HiltWrap_{i}", (0.014, 0.030, 0.040), (wx, 0.0, 0.000), rot=(0.0, 24.0, 0.0), mat=pal["slate"], bevel=0.002))
    # Spine Tech Vent Notches
    for i in range(4):
        vx = 0.08 + i * 0.065
        parts.append(add_box(f"FullerVent_{i}", (0.038, 0.014, 0.006), (vx, 0.0, 0.008 + 0.004 * i), mat=pal["titanium"], bevel=0.001))
    parts.extend(add_bolt_pair("MekugiPin", -0.082, 0.014, 0.000, 0.004, pal["accent"]))
    return finalize_and_export(parts, "aero_katana")


def build_vortex_scythe():
    """10. Vortex-Scythe — Dual-Grip Carbon Polearm with 100% Continuous Swept Crescent Blade."""
    pal = create_palette((54, 242, 154))
    # Build 100% continuous watertight crescent scythe blade via swept bmesh rings!
    # Anchored solidly inside HeadMount at (0.45, 0, 0.015), sweeping down & backward cleanly.
    blade_spine_pts = [
        (0.455, 0.020, 0.056, 0.014),
        (0.468, -0.065, 0.064, 0.013),
        (0.445, -0.155, 0.060, 0.012),
        (0.395, -0.235, 0.052, 0.010),
        (0.320, -0.295, 0.040, 0.008),
        (0.228, -0.330, 0.026, 0.006),
        (0.132, -0.338, 0.010, 0.003),
    ]

    def build_crescent_mesh(name: str, pts: list[tuple[float, float, float, float]], outer: bool, mat: bpy.types.Material) -> bpy.types.Object:
        bm = bmesh.new()
        rings = []
        for idx, (cx, cz, width, hy) in enumerate(pts):
            # Tangent vector in XZ
            if idx == 0:
                tx, tz = pts[1][0] - cx, pts[1][1] - cz
            elif idx == len(pts) - 1:
                tx, tz = cx - pts[idx - 1][0], cz - pts[idx - 1][1]
            else:
                tx, tz = pts[idx + 1][0] - pts[idx - 1][0], pts[idx + 1][1] - pts[idx - 1][1]
            tlen = max(1e-5, math.hypot(tx, tz))
            # Normal pointing inward (towards shaft center / -X,+Z)
            nx, nz = tz / tlen, -tx / tlen
            if outer:
                # Spine strip: from outer back (+0.35*w) to mid (-0.30*w)
                x0, z0 = cx - nx * width * 0.45, cz - nz * width * 0.45
                x1, z1 = cx + nx * width * 0.25, cz + nz * width * 0.25
                rings.append((
                    bm.verts.new((x0, -hy, z0)),
                    bm.verts.new((x0, hy, z0)),
                    bm.verts.new((x1, hy * 0.85, z1)),
                    bm.verts.new((x1, -hy * 0.85, z1)),
                ))
            else:
                # Glowing Razor Inner Edge: overlaps spine cleanly (+0.18*w to +0.62*w razor tip)
                x0, z0 = cx + nx * width * 0.16, cz + nz * width * 0.16
                x1, z1 = cx + nx * width * 0.62, cz + nz * width * 0.62
                rings.append((
                    bm.verts.new((x0, -hy * 0.72, z0)),
                    bm.verts.new((x0, hy * 0.72, z0)),
                    bm.verts.new((x1, hy * 0.18, z1)),
                    bm.verts.new((x1, -hy * 0.18, z1)),
                ))
        for i in range(len(rings) - 1):
            a, b = rings[i], rings[i + 1]
            for k in range(4):
                kn = (k + 1) % 4
                bm.faces.new((a[k], a[kn], b[kn], b[k]))
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
        return _finish_bmesh_obj(name, bm, mat)

    parts: list[bpy.types.Object] = [
        # L1: Carbon Polearm Shaft + Dual Ergonomic Grips + Counterweight Spike
        add_cyl("CarbonShaft", 0.017, 0.94, (-0.01, 0.0, 0.0), mat=pal["slate"], segs=12),
        add_cyl("GripRear", 0.021, 0.15, (-0.26, 0.0, 0.0), mat=pal["grip"], segs=12),
        add_cyl("GripFront", 0.021, 0.15, (0.14, 0.0, 0.0), mat=pal["grip"], segs=12),
        add_cyl("PommelCollar", 0.022, 0.024, (-0.485, 0.0, 0.0), mat=pal["titanium"], segs=12),
        add_cyl("PommelSpike", 0.018, 0.070, (-0.530, 0.0, 0.0), mat=pal["accent"], segs=10, radius2=0.002),
        # L2: Bolted Scythe Head Clamp + Hydraulic Strut + Continuous Swept Crescent Blade
        add_box("HeadMount", (0.105, 0.044, 0.072), (0.450, 0.0, 0.016), mat=pal["ivory"], bevel=0.006),
        add_box("HeadBackFin", (0.072, 0.026, 0.036), (0.495, 0.0, 0.046), rot=(0.0, -24.0, 0.0), mat=pal["slate"], bevel=0.003),
        add_cyl("HydraulicBrace", 0.009, 0.180, (0.382, 0.0, -0.058), rot=(0.0, 134.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("ShaftBraceCollar", (0.036, 0.040, 0.040), (0.320, 0.0, 0.000), mat=pal["gunmetal"], bevel=0.003),
        build_crescent_mesh("CrescentSpine", blade_spine_pts, True, pal["slate"]),
        build_crescent_mesh("CrescentEnergyEdge", blade_spine_pts, False, pal["accent"]),
        # L3 & L4: Glowing Energy Rings on Shaft + Head Bolts + Tech Trim
        add_tube_ring("ShaftGlow1", 0.022, 0.017, 0.012, (-0.175, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_tube_ring("ShaftGlow2", 0.022, 0.017, 0.012, (0.225, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_box("HeadAccentStrip", (0.082, 0.048, 0.010), (0.450, 0.0, 0.022), mat=pal["accent"], bevel=0.0015),
    ]
    parts.extend(add_bolt_pair("ScythePivotBolt", 0.455, 0.024, 0.010, 0.008, pal["titanium"]))
    parts.extend(add_bolt_pair("ScytheBraceBolt", 0.320, 0.022, 0.000, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "vortex_scythe")


def build_shade_dagger():
    """11. Shade-Blade — Fast Tactical Karambit-Tanto Stealth Dagger with Finger Ring."""
    pal = create_palette((255, 84, 68))
    # Continuous aggressive sculpted tanto blade
    blade_spine = [
        (-0.010, 0.022, -0.004, 0.007, 0.006),
        (0.080, 0.024, -0.006, 0.0065, 0.0055),
        (0.175, 0.018, -0.008, 0.005, 0.004),
        (0.240, 0.004, -0.002, 0.002, 0.0015),
    ]
    blade_edge = [
        (-0.005, -0.003, -0.020, 0.0045, 0.0012),
        (0.080, -0.005, -0.024, 0.0045, 0.0012),
        (0.170, -0.007, -0.018, 0.0035, 0.0010),
        (0.244, 0.003, -0.002, 0.0015, 0.0008),
    ]
    parts: list[bpy.types.Object] = [
        # L1 & L2: Swept Tanto Spine + Coral Plasma Edge + Skeletonized Ergonomic Handle + Rear Finger Ring
        add_swept_ribbon("TantoSpine", blade_spine, pal["slate"], bevel_edge=False),
        add_swept_ribbon("TantoPlasmaEdge", blade_edge, pal["accent"], bevel_edge=True),
        add_box("BolsterGuard", (0.024, 0.026, 0.056), (-0.018, 0.0, -0.002), mat=pal["ivory"], bevel=0.003),
        add_box("GripFrame", (0.145, 0.024, 0.036), (-0.100, 0.0, -0.002), mat=pal["grip"], bevel=0.005),
        add_box("GripScale", (0.115, 0.028, 0.024), (-0.098, 0.0, -0.002), mat=pal["slate"], bevel=0.003),
        add_tube_ring("FingerRing", 0.026, 0.016, 0.016, (-0.192, 0.0, -0.004), rot=(90.0, 0.0, 0.0), segs=16, mat=pal["titanium"]),
        add_box("RingAccent", (0.014, 0.019, 0.014), (-0.214, 0.0, -0.004), mat=pal["accent"], bevel=0.0015),
        # L3 & L4: Fuller Groove, Thumb Jimping, Grip Fastener Bolts
        add_box("BladeFuller", (0.115, 0.015, 0.007), (0.075, 0.0, 0.008), mat=pal["titanium"], bevel=0.001),
        add_box("ThumbRamp", (0.036, 0.016, 0.012), (0.008, 0.0, 0.026), rot=(0.0, -18.0, 0.0), mat=pal["gunmetal"], bevel=0.0015),
    ]
    parts.extend(add_vent_row("BladeCutout", 0.035, 0.115, 0.007, 0.008, 3, (0.016, 0.004, 0.005), pal["accent"]))
    parts.extend(add_bolt_pair("DaggerBolt1", -0.060, 0.014, -0.002, 0.0045, pal["titanium"]))
    parts.extend(add_bolt_pair("DaggerBolt2", -0.135, 0.014, -0.002, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "shade_dagger")


def build_aegis_shield():
    """12. Aegis-Shield — Heavy Faceted Directional Holo-Barrier Ballistic Shield."""
    pal = create_palette((56, 189, 248))
    # Front armored face points toward +X (so after +90° Z export, front faces -Z forward in Roblox!)
    parts: list[bpy.types.Object] = [
        # L1: Main Faceted Armored Hull (Center Plate + Angled Wing Flanks)
        add_box("CenterHull", (0.032, 0.28, 0.56), (0.020, 0.0, 0.0), mat=pal["slate"], bevel=0.006),
        add_box("WingPlateL", (0.028, 0.125, 0.50), (-0.004, -0.185, 0.0), rot=(0.0, 0.0, -24.0), mat=pal["ivory"], bevel=0.005),
        add_box("WingPlateR", (0.028, 0.125, 0.50), (-0.004, 0.185, 0.0), rot=(0.0, 0.0, 24.0), mat=pal["ivory"], bevel=0.005),
        # L2: Upper Smoked Ballistic Viewport Frame + Armor Chest Plate + Rear Forearm Handle
        add_box("ViewportGlass", (0.022, 0.21, 0.115), (0.030, 0.0, 0.155), mat=pal["optic"], bevel=0.002),
        add_box("ViewportFrameTop", (0.038, 0.24, 0.024), (0.026, 0.0, 0.222), mat=pal["gunmetal"], bevel=0.003),
        add_box("ViewportFrameBot", (0.038, 0.24, 0.024), (0.026, 0.0, 0.088), mat=pal["gunmetal"], bevel=0.003),
        add_box("ViewportFrameL", (0.038, 0.024, 0.145), (0.026, -0.110, 0.155), mat=pal["gunmetal"], bevel=0.003),
        add_box("ViewportFrameR", (0.038, 0.024, 0.145), (0.026, 0.110, 0.155), mat=pal["gunmetal"], bevel=0.003),
        add_tapered_box("LowerBevelArmor", (0.044, 0.23), (0.040, 0.25), 0.28, (0.028, 0.0, -0.105), mat=pal["ivory"], bevel=0.005),
        # Rear Handle + Forearm Brace Straps
        add_box("RearSpine", (0.028, 0.12, 0.36), (-0.006, 0.0, 0.0), mat=pal["gunmetal"], bevel=0.003),
        add_cyl("GripHandle", 0.013, 0.125, (-0.058, 0.055, 0.010), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["grip"]),
        add_box("HandleBracketTop", (0.055, 0.022, 0.018), (-0.034, 0.055, 0.072), mat=pal["titanium"], bevel=0.002),
        add_box("HandleBracketBot", (0.055, 0.022, 0.018), (-0.034, 0.055, -0.052), mat=pal["titanium"], bevel=0.002),
        add_box("ArmPad", (0.024, 0.068, 0.155), (-0.026, -0.052, 0.000), mat=pal["grip"], bevel=0.004),
        # L3 & L4: Holo-Barrier Emitter Rails, Corner Bumper Caps, Tactical Flood Bars, Bolts
        add_box("HoloRailTop", (0.042, 0.26, 0.018), (0.026, 0.0, 0.268), mat=pal["accent"], bevel=0.002),
        add_box("HoloRailBot", (0.042, 0.24, 0.018), (0.026, 0.0, -0.262), mat=pal["accent"], bevel=0.002),
        add_box("HoloEdgeL", (0.034, 0.014, 0.42), (0.010, -0.236, 0.0), rot=(0.0, 0.0, -24.0), mat=pal["accent"], bevel=0.002),
        add_box("HoloEdgeR", (0.034, 0.014, 0.42), (0.010, 0.236, 0.0), rot=(0.0, 0.0, 24.0), mat=pal["accent"], bevel=0.002),
        add_box("CenterEmblem", (0.014, 0.062, 0.095), (0.048, 0.0, -0.085), mat=pal["accent"], bevel=0.002),
    ]
    # 6 Front Armor Bolts along the lower ballistic plate
    for sz in (-0.21, -0.10, 0.01):
        for sy in (-0.095, 0.095):
            parts.append(add_cyl(f"ShieldBolt_{sz}_{sy}", 0.007, 0.012, (0.048, sy, sz), mat=pal["titanium"], segs=8))
    return finalize_and_export(parts, "aegis_shield")


# ============================================================================
# UTILITY WEAPONS (4)
# ============================================================================

def build_pulse_orb():
    """13. Pulse-Orb — Kinetic Holo Impulse Sphere with Armored Meridian Ribs & Fuse Spoon."""
    pal = create_palette((0, 229, 255))
    parts: list[bpy.types.Object] = [
        # L1: Recessed Carbon Core + Upper/Lower Sport-White Armored Shells
        add_sphere("InnerCore", 0.062, (0.0, 0.0, 0.0), segs=18, rings=12, mat=pal["slate"]),
        add_cyl("UpperArmorCap", 0.060, 0.042, (0.0, 0.0, 0.032), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["ivory"], radius2=0.036),
        add_cyl("LowerArmorCap", 0.036, 0.042, (0.0, 0.0, -0.032), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["ivory"], radius2=0.060),
        # L2: Equatorial Luminous Pulse Ring + 4 Meridian Armor Straps + Top Fuse Assembly
        add_tube_ring("EquatorialGlow", 0.068, 0.056, 0.018, (0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=20, mat=pal["accent"]),
        add_cyl("FuseNeck", 0.026, 0.026, (0.0, 0.0, 0.064), rot=(0.0, 0.0, 0.0), segs=14, mat=pal["gunmetal"]),
        add_cyl("FuseHead", 0.020, 0.016, (0.0, 0.0, 0.082), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_box("SpoonTop", (0.050, 0.016, 0.010), (0.024, 0.0, 0.082), rot=(0.0, 14.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("SpoonArm", (0.010, 0.016, 0.072), (0.062, 0.0, 0.044), rot=(0.0, -18.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_tube_ring("SafetyPinRing", 0.018, 0.013, 0.005, (-0.032, 0.0, 0.074), rot=(90.0, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_cyl("BasePad", 0.034, 0.010, (0.0, 0.0, -0.062), rot=(0.0, 0.0, 0.0), segs=14, mat=pal["gunmetal"]),
    ]
    # 4 Armored Meridian Clamp Brackets around sphere
    for i in range(4):
        ang = i * 90.0 + 45.0
        rad = math.radians(ang)
        mx, my = math.cos(rad) * 0.056, math.sin(rad) * 0.056
        parts.append(add_box(f"MeridianRib_{i}", (0.014, 0.016, 0.084), (mx, my, 0.0), rot=(0.0, 0.0, ang), mat=pal["slate"], bevel=0.002))
    return finalize_and_export(parts, "pulse_orb")


def build_prism_smoke():
    """14. Prism-Smoke — Fluted Tactical Holo-Smoke Canister with Prism Chamber & Vent Nozzle."""
    pal = create_palette((148, 163, 184))
    cyan_accent = make_material(
        "Mat_PrismCyan",
        hex_rgba((56, 189, 248)),
        metallic=0.08,
        roughness=0.14,
        emission_rgba=hex_rgba((56, 189, 248)),
        emission_strength=3.0,
    )
    parts: list[bpy.types.Object] = [
        # L1: Core Cylindrical Canister + Armored Upper/Lower Bumper Collars
        add_cyl("CanisterBody", 0.040, 0.146, (0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["slate"]),
        add_cyl("TopCollar", 0.046, 0.024, (0.0, 0.0, 0.054), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["ivory"]),
        add_cyl("BottomCollar", 0.046, 0.024, (0.0, 0.0, -0.054), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["ivory"]),
        # L2: Recessed Prism Chamber + Perforated Vent Nozzle + Safety Lever + Pull Ring
        add_cyl("PrismChamber", 0.043, 0.036, (0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["glass"]),
        add_tube_ring("GlowBandTop", 0.045, 0.040, 0.008, (0.0, 0.0, 0.020), rot=(0.0, 0.0, 0.0), segs=16, mat=cyan_accent),
        add_tube_ring("GlowBandBot", 0.045, 0.040, 0.008, (0.0, 0.0, -0.020), rot=(0.0, 0.0, 0.0), segs=16, mat=cyan_accent),
        add_cyl("NozzleHead", 0.026, 0.030, (0.0, 0.0, 0.080), rot=(0.0, 0.0, 0.0), segs=14, mat=pal["titanium"]),
        add_box("LeverTop", (0.048, 0.014, 0.009), (0.026, 0.0, 0.090), rot=(0.0, 12.0, 0.0), mat=pal["gunmetal"], bevel=0.0015),
        add_box("LeverSide", (0.009, 0.014, 0.088), (0.052, 0.0, 0.042), mat=pal["gunmetal"], bevel=0.0015),
        add_tube_ring("PullRing", 0.017, 0.012, 0.005, (-0.032, 0.0, 0.080), rot=(90.0, 0.0, 0.0), segs=12, mat=pal["accent"]),
    ]
    # 6 Structural Vertical Flutes around canister
    for i in range(6):
        ang = i * 60.0
        rad = math.radians(ang)
        fx, fy = math.cos(rad) * 0.042, math.sin(rad) * 0.042
        parts.append(add_box(f"CanisterFlute_{i}", (0.008, 0.010, 0.096), (fx, fy, 0.0), rot=(0.0, 0.0, ang), mat=pal["gunmetal"], bevel=0.001))
    return finalize_and_export(parts, "prism_smoke")


def build_solar_pool():
    """15. Solar-Pool — VNG-Safe Holo-Thermal Lantern Emitter (Molotov Equivalent)."""
    pal = create_palette((255, 152, 32))
    parts: list[bpy.types.Object] = [
        # L1 & L2: Bright Glowing Solar-Amber Thermal Core inside Protective Titanium Cage
        add_cyl("ThermalCore", 0.036, 0.118, (0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["accent"]),
        add_cyl("InnerCoreBands", 0.038, 0.014, (0.0, 0.0, 0.032), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["slate"]),
        add_cyl("InnerCoreBandsB", 0.038, 0.014, (0.0, 0.0, -0.032), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["slate"]),
        add_cyl("BaseHeatSink", 0.048, 0.028, (0.0, 0.0, -0.068), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["slate"]),
        add_tube_ring("BaseHeatFin", 0.052, 0.044, 0.010, (0.0, 0.0, -0.068), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["titanium"]),
        add_cyl("TopCapBase", 0.048, 0.026, (0.0, 0.0, 0.068), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["ivory"]),
        add_cyl("IgniterTower", 0.024, 0.032, (0.0, 0.0, 0.094), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["slate"]),
        add_cyl("IgniterCoil", 0.018, 0.012, (0.0, 0.0, 0.112), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_tube_ring("CarryRing", 0.022, 0.016, 0.006, (0.0, 0.0, 0.128), rot=(90.0, 0.0, 0.0), segs=14, mat=pal["titanium"]),
        add_tube_ring("MidCageRing", 0.047, 0.041, 0.012, (0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["gunmetal"]),
    ]
    # 4 Protective Vertical Cage Struts + Bolts
    for i in range(4):
        ang = i * 90.0 + 45.0
        rad = math.radians(ang)
        cx, cy = math.cos(rad) * 0.045, math.sin(rad) * 0.045
        parts.append(add_box(f"CageStrut_{i}", (0.010, 0.012, 0.132), (cx, cy, 0.0), rot=(0.0, 0.0, ang), mat=pal["titanium"], bevel=0.0015))
    return finalize_and_export(parts, "solar_pool")


def build_grapple_hook():
    """16. Grapple-Hook — Kinetic Tether Launcher with Exposed Cable Winch Drum & 3-Prong Claw."""
    pal = create_palette((54, 242, 154))
    parts: list[bpy.types.Object] = [
        # L1: Primary Launcher Chassis + Sport-White Upper Shroud
        add_box("Chassis", (0.24, 0.056, 0.078), (0.0, 0.0, 0.034), mat=pal["slate"], bevel=0.006),
        add_box("UpperShroud", (0.22, 0.048, 0.028), (0.01, 0.0, 0.078), mat=pal["ivory"], bevel=0.005),
        # L2: Launch Barrel Tube + Side Motorized Winch Drum + Tether Coil + 3-Prong Mechanical Claw
        add_cyl("LaunchTube", 0.024, 0.135, (0.165, 0.0, 0.038), mat=pal["gunmetal"], segs=14),
        add_tube_ring("LaunchMuzzle", 0.028, 0.020, 0.016, (0.232, 0.0, 0.038), segs=14, mat=pal["accent"]),
        # Exposed Side Winch Drum (Mounted on +Y & -Y Spool Brackets)
        add_cyl("WinchDrum", 0.034, 0.076, (-0.010, 0.0, -0.004), rot=(90.0, 0.0, 0.0), segs=14, mat=pal["titanium"]),
        add_cyl("WinchFlangeL", 0.042, 0.010, (-0.010, -0.038, -0.004), rot=(90.0, 0.0, 0.0), segs=14, mat=pal["slate"]),
        add_cyl("WinchFlangeR", 0.042, 0.010, (-0.010, 0.038, -0.004), rot=(90.0, 0.0, 0.0), segs=14, mat=pal["slate"]),
        add_cyl("WinchAxle", 0.014, 0.096, (-0.010, 0.0, -0.004), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["accent"]),
        # Grappling Hook Head & 3 Protruding Articulated Prongs (welded solidly into HookCollar)
        add_cyl("HookShaft", 0.015, 0.095, (0.270, 0.0, 0.038), mat=pal["titanium"], segs=12),
        add_cyl("HookCollar", 0.022, 0.028, (0.305, 0.0, 0.038), mat=pal["slate"], segs=12),
        add_cyl("HookTip", 0.018, 0.042, (0.336, 0.0, 0.038), mat=pal["accent"], segs=12, radius2=0.003),
        # Ergonomic Pistol Grip + Trigger Guard + Rear Status Display
        add_box("Grip", (0.052, 0.038, 0.128), (-0.090, 0.0, -0.056), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("TriggerGuard", (0.068, 0.020, 0.009), (-0.024, 0.0, -0.046), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.040, 0.0, -0.026), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("RearStatusBar", (0.012, 0.034, 0.024), (-0.124, 0.0, 0.052), mat=pal["accent"], bevel=0.0015),
        add_box("SideAccent", (0.16, 0.060, 0.010), (0.015, 0.0, 0.056), mat=pal["accent"], bevel=0.0015),
    ]
    # 3 Continuous Welded Claw Prongs radiating from HookCollar at 120deg intervals (ZERO gaps!)
    for i in range(3):
        ang = math.radians(i * 120.0 + 30.0)
        dy, dz = math.cos(ang), math.sin(ang)
        # Radial strut welded directly into HookCollar (r=0.012 to r=0.046)
        bm = bmesh.new()
        # Local prong in XZ (X along shaft, Z radial outward), then rotated around X by ang
        p_pts = [
            (0.312, 0.010),
            (0.296, 0.048),
            (0.252, 0.052),
        ]
        # Build welded 2-segment solid claw arm + glowing barb
        for seg_idx, (x0, r0, x1, r1, mat_seg, thick) in enumerate([
            (0.308, 0.010, 0.288, 0.046, pal["ivory"], 0.007),
            (0.290, 0.044, 0.248, 0.048, pal["accent"], 0.006),
        ]):
            mx = (x0 + x1) * 0.5
            mr = (r0 + r1) * 0.5
            seg_len = math.hypot(x1 - x0, r1 - r0) + 0.008
            pitch = math.degrees(math.atan2(r1 - r0, x1 - x0))
            # Create box in local (X, Y=0, Z=radial) then rotate around X by (ang - pi/2)
            bm_s = bmesh.new()
            bmesh.ops.create_cube(bm_s, size=1.0)
            bmesh.ops.scale(bm_s, vec=Vector((seg_len, thick * 1.6, thick * 1.8)), verts=bm_s.verts)
            bmesh.ops.bevel(bm_s, geom=list(bm_s.edges), offset=0.0015, segments=1, affect="EDGES", clamp_overlap=True)
            m_local = Matrix.Translation(Vector((mx, 0.0, mr))) @ Euler((0.0, -math.radians(pitch), 0.0), "XYZ").to_matrix().to_4x4()
            m_rot_x = Matrix.Translation(Vector((0.0, 0.0, 0.038))) @ Euler((ang - math.pi * 0.5, 0.0, 0.0), "XYZ").to_matrix().to_4x4()
            bmesh.ops.transform(bm_s, matrix=m_rot_x @ m_local, verts=bm_s.verts)
            parts.append(_finish_bmesh_obj(f"Claw_{i}_{seg_idx}", bm_s, mat_seg))
        bm.free()
    parts.extend(add_bolt_pair("GrapplePin", 0.065, 0.030, 0.036, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "grapple_hook")


# ============================================================================
# STUDIO CYCLES LIGHTING & SHOWCASE RENDERER
# ============================================================================

def setup_cycles_studio(res_x: int = 1600, res_y: int = 900, samples: int = 28) -> bpy.types.Scene:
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
    scene.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Filmic"
    scene.view_settings.exposure = 0.25

    world = bpy.data.worlds.new("StudioWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg is not None:
        bg.inputs["Color"].default_value = hex_rgba((18, 24, 36))
        bg.inputs["Strength"].default_value = 0.85
    scene.world = world

    def add_area_light(name: str, loc: tuple[float, float, float], target: tuple[float, float, float], energy: float, size: float, color: tuple[float, float, float]) -> None:
        ldata = bpy.data.lights.new(name=name, type="AREA")
        ldata.energy = energy
        ldata.size = size
        ldata.color = color
        lobj = bpy.data.objects.new(name, ldata)
        bpy.context.collection.objects.link(lobj)
        lobj.location = Vector(loc)
        lobj.rotation_euler = (Vector(target) - lobj.location).to_track_quat("-Z", "Y").to_euler()

    # Crisp 3-Point Holo-Sport Product Lighting (Key, Cool Rim, Soft Fill)
    add_area_light("KeyLight", (3.2, -3.6, 3.0), (0.0, 0.0, 0.0), energy=420.0, size=2.4, color=(1.0, 0.97, 0.93))
    add_area_light("FillLight", (-3.5, -2.5, 1.4), (0.0, 0.0, 0.0), energy=150.0, size=3.0, color=(0.76, 0.88, 1.0))
    add_area_light("RimLight", (0.0, 3.2, 2.4), (0.0, 0.0, 0.0), energy=260.0, size=2.6, color=(0.68, 0.92, 1.0))
    return scene


def render_camera(scene: bpy.types.Scene, out_path: Path, cam_loc: tuple[float, float, float], look_at: tuple[float, float, float], lens: float = 48.0, ortho_scale: float | None = None) -> None:
    cam_data = bpy.data.cameras.new("StudioCam")
    if ortho_scale is not None:
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = ortho_scale
    else:
        cam_data.type = "PERSP"
        cam_data.lens = lens
    cam = bpy.data.objects.new("StudioCam", cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = Vector(cam_loc)
    cam.rotation_euler = (Vector(look_at) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)


def import_glb_centered(glb_path: Path, rot_z_deg: float, rot_x_deg: float, target_cell_span: float, cell_center: tuple[float, float, float]) -> bpy.types.Object:
    """Import GLB cleanly, force XYZ Euler rotation mode, center bounding box, and scale to cell."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    added = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in added if o.parent is None]

    # Create clean showcase parent empty so rotation & centering are 100% deterministic
    holder = bpy.data.objects.new(f"Holder_{glb_path.stem}", None)
    bpy.context.collection.objects.link(holder)
    holder.rotation_mode = "XYZ"

    for r in roots:
        r.parent = holder

    holder.rotation_euler = Euler((math.radians(rot_x_deg), 0.0, math.radians(rot_z_deg)), "XYZ")
    bpy.context.view_layer.update()

    # Compute world-space bounding box across all imported meshes
    min_v = Vector((1e9, 1e9, 1e9))
    max_v = Vector((-1e9, -1e9, -1e9))
    for o in added:
        if o.type == "MESH":
            for corner in o.bound_box:
                wc = o.matrix_world @ Vector(corner)
                min_v.x = min(min_v.x, wc.x)
                min_v.y = min(min_v.y, wc.y)
                min_v.z = min(min_v.z, wc.z)
                max_v.x = max(max_v.x, wc.x)
                max_v.y = max(max_v.y, wc.y)
                max_v.z = max(max_v.z, wc.z)

    span = max_v - min_v
    max_dim = max(span.x, span.z, 0.05)
    # Cap upscaling on small throwables so proportions stay believable while remaining super crisp
    scale_factor = min(2.35, target_cell_span / max_dim)
    holder.scale = Vector((scale_factor, scale_factor, scale_factor))
    bpy.context.view_layer.update()

    # Recompute center after scaling and translate cleanly into target grid cell
    min_v = Vector((1e9, 1e9, 1e9))
    max_v = Vector((-1e9, -1e9, -1e9))
    for o in added:
        if o.type == "MESH":
            for corner in o.bound_box:
                wc = o.matrix_world @ Vector(corner)
                min_v.x = min(min_v.x, wc.x)
                min_v.y = min(min_v.y, wc.y)
                min_v.z = min(min_v.z, wc.z)
                max_v.x = max(max_v.x, wc.x)
                max_v.y = max(max_v.y, wc.y)
                max_v.z = max(max_v.z, wc.z)
    current_center = (min_v + max_v) * 0.5
    holder.location += Vector(cell_center) - current_center
    bpy.context.view_layer.update()
    return holder


def main() -> None:
    builders = [
        # Row 1: Primary (4)
        ("akv_pulse", "AK-V Pulse", "Primary", build_akv_pulse),
        ("burst_vx", "Burst-VX", "Primary", build_burst_vx),
        ("breach_12", "Breach-12", "Primary", build_breach_12),
        ("rail_x50", "Rail-X50", "Primary", build_rail_x50),
        # Row 2: Secondary (4)
        ("volt_19", "Volt-19", "Secondary", build_volt_19),
        ("uzi_flux", "Uzi-Flux", "Secondary", build_uzi_flux),
        ("apex_revolver", "Apex-6", "Secondary", build_apex_revolver),
        ("ion_beam", "Ion-Beam", "Secondary", build_ion_beam),
        # Row 3: Melee (4)
        ("aero_katana", "Aero-Katana", "Melee", build_aero_katana),
        ("vortex_scythe", "Vortex-Scythe", "Melee", build_vortex_scythe),
        ("shade_dagger", "Shade-Blade", "Melee", build_shade_dagger),
        ("aegis_shield", "Aegis-Shield", "Melee", build_aegis_shield),
        # Row 4: Utility (4)
        ("pulse_orb", "Pulse-Orb", "Utility", build_pulse_orb),
        ("prism_smoke", "Prism-Smoke", "Utility", build_prism_smoke),
        ("solar_pool", "Solar-Pool", "Utility", build_solar_pool),
        ("grapple_hook", "Grapple-Hook", "Utility", build_grapple_hook),
    ]

    manifest_assets = []
    for wid, label, slot, fn in builders:
        clear_scene()
        obj, glb_path, tris, dims = fn()
        size_kb = round(glb_path.stat().st_size / 1024.0, 2)
        print(f"EXPORTED {wid:14s} [{slot:9s}]: {tris:4d} tris | {size_kb:6.2f} KB | dims={dims}")
        manifest_assets.append({
            "id": wid,
            "name": label,
            "slot": slot,
            "path": f"assets/weapons/{wid}.glb",
            "triangles": tris,
            "size_kb": size_kb,
            "dimensions_m": {"x": dims[0], "y": dims[1], "z": dims[2]},
            "orientation": "-Z forward, +Y up (glTF 2.0 / Roblox standard)",
            "license": "original-procedural",
            "generator": "Blender 5.3.0 (RISEVALS 4-Layer Hard-Surface)",
        })

        # Hero AK-V Pulse 2-angle studio renders (full clean side profile + dramatic 3/4 view)
        if wid == "akv_pulse":
            scene = setup_cycles_studio(res_x=1600, res_y=900, samples=32)
            # Object forward is +Y in Blender; camera on +X frames entire rifle buttpad-to-muzzle cleanly
            render_camera(scene, OUT_PREVIEWS / "akv_pulse_side.png", (1.76, 0.12, -0.02), (0.0, 0.12, -0.02), lens=50.0)
            render_camera(scene, OUT_PREVIEWS / "akv_pulse_34.png", (1.22, 0.92, 0.36), (0.0, 0.10, -0.02), lens=48.0)

    # Full 16-Weapon Clean Horizontal 4x4 Showcase Wall (Orthographic for zero perspective distortion!)
    clear_scene()
    scene = setup_cycles_studio(res_x=1920, res_y=1200, samples=28)
    cols = [-1.80, -0.60, 0.60, 1.80]
    rows = [1.05, 0.35, -0.35, -1.05]
    for idx, (wid, _label, _slot, _fn) in enumerate(builders):
        row = idx // 4
        col = idx % 4
        # Rotate -90deg Z so +Y forward maps to +X horizontal right across the wall!
        # Aegis-Shield rotated +142deg Z shows its heroic front armored viewport + side edge depth cleanly!
        rot_z = 142.0 if wid == "aegis_shield" else -90.0
        rot_x = 10.0 if wid in ("pulse_orb", "prism_smoke", "solar_pool") else 0.0
        if wid == "aegis_shield":
            target_span = 0.56
        elif wid in ("pulse_orb", "prism_smoke", "solar_pool"):
            target_span = 0.44
        else:
            target_span = 0.88
        import_glb_centered(OUT_WEAPONS / f"{wid}.glb", rot_z, rot_x, target_span, (cols[col], 0.0, rows[row]))

    render_camera(scene, OUT_PREVIEWS / "weapons_lineup.png", (0.0, -5.0, 0.0), (0.0, 0.0, 0.0), ortho_scale=4.95)

    # 2x2 Dramatic 3/4 Hero Showcase of Flagship New Weapons (rail_x50, apex_revolver, vortex_scythe, grapple_hook)
    clear_scene()
    scene = setup_cycles_studio(res_x=1600, res_y=1000, samples=32)
    hero_picks = [
        ("rail_x50", (-0.95, 0.0, 0.52), -68.0, 12.0, 1.28),
        ("apex_revolver", (0.95, 0.0, 0.52), -62.0, 10.0, 0.96),
        ("vortex_scythe", (-0.95, 0.0, -0.52), -76.0, 10.0, 1.25),
        ("grapple_hook", (0.95, 0.0, -0.52), -58.0, 12.0, 1.00),
    ]
    for wid, pos, rz, rx, span in hero_picks:
        import_glb_centered(OUT_WEAPONS / f"{wid}.glb", rz, rx, span, pos)
    render_camera(scene, OUT_PREVIEWS / "weapons_flagship_sheet.png", (0.0, -4.4, 0.06), (0.0, 0.0, 0.0), ortho_scale=3.45)

    manifest = {
        "schemaVersion": 2,
        "project": "RISEVALS",
        "weaponCount": len(manifest_assets),
        "maxTriangleBudget": 4000,
        "licensePolicy": "100% original procedural Holo-Sport 4-layer assets, VNG-safe, zero copyrighted third-party meshes",
        "assets": manifest_assets,
    }
    OUT_MANIFEST.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"MANIFEST WRITTEN ({len(manifest_assets)} assets): {OUT_MANIFEST}")


if __name__ == "__main__":
    main()
