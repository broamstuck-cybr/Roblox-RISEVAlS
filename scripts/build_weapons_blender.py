"""Build all 55 original AAA 4-layer Holo-Sport 3D weapon models for RISEVALS in Blender 5.3.

4-Layer Hard-Surface Decomposition per weapon:
  1. PrimaryFrame            (receivers, chassis, shafts, main bodies)
  2. StructuralSubAssemblies (barrels, handguards, stocks, magazines, optics, blades, claws)
  3. MechanicalJoinery       (Picatinny rails, barrel clamps, trigger guards, collars, mounts, brackets)
  4. SurfaceMicroDetails     (cooling vents, serrations, bolts, pins, sight posts, luminous trims)

Outputs:
  - assets/weapons/<weapon_id>.glb (55 glTF 2.0 files: Y-up, -Z forward in Roblox, scale=1,
    triangulated, UV-unwrapped, < 4,000 tris each)
  - assets/previews/akv_pulse_side.png, akv_pulse_34.png, weapons_lineup.png (4x4 core),
    weapons_lineup_part1.png (29 Primaries+Secondaries), weapons_lineup_part2.png (26 Melees+Utilities),
    weapons_flagship_sheet.png (2x2 Wave-6 hero close-up)
  - .studio/ASSET_MANIFEST.json (schemaVersion 4 manifest)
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
OUT_WEAPONS_FBX = PROJECT_ROOT / "assets" / "weapons_fbx"
OUT_PREVIEWS = PROJECT_ROOT / "assets" / "previews"
OUT_MANIFEST = PROJECT_ROOT / ".studio" / "ASSET_MANIFEST.json"

OUT_WEAPONS.mkdir(parents=True, exist_ok=True)
OUT_WEAPONS_FBX.mkdir(parents=True, exist_ok=True)
OUT_PREVIEWS.mkdir(parents=True, exist_ok=True)
OUT_MANIFEST.parent.mkdir(parents=True, exist_ok=True)

FLAGSHIP_FBX_IDS: set[str] = {
    "akv_pulse",
    "rail_x50",
    "breach_12",
    "volt_19",
    "aero_katana",
    "vortex_scythe",
    "nova_rpg",
    "titan_gatling",
    "hybrid_edge",
    "cryo_carbine",
    "quake_maul",
    "arc_bow",
}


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


def add_open_reflex(
    prefix: str,
    loc: tuple[float, float, float],
    pal: dict[str, bpy.types.Material],
    scale: float = 1.0,
) -> list[bpy.types.Object]:
    """Open-window Holo-Sport reflex sight (open front/rear window so luminous lens shines clearly)."""
    ox, oy, oz = loc
    s = scale
    return [
        add_box(f"{prefix}_Base", (0.064 * s, 0.032 * s, 0.010 * s), (ox, oy, oz), mat=pal["gunmetal"], bevel=0.0015 * s),
        add_box(f"{prefix}_WallL", (0.044 * s, 0.005 * s, 0.028 * s), (ox + 0.004 * s, oy - 0.014 * s, oz + 0.017 * s), mat=pal["slate"], bevel=0.001 * s),
        add_box(f"{prefix}_WallR", (0.044 * s, 0.005 * s, 0.028 * s), (ox + 0.004 * s, oy + 0.014 * s, oz + 0.017 * s), mat=pal["slate"], bevel=0.001 * s),
        add_box(f"{prefix}_Top", (0.046 * s, 0.034 * s, 0.005 * s), (ox + 0.004 * s, oy, oz + 0.032 * s), mat=pal["ivory"], bevel=0.001 * s),
        add_box(f"{prefix}_Lens", (0.004 * s, 0.022 * s, 0.020 * s), (ox + 0.012 * s, oy, oz + 0.017 * s), mat=pal["optic"], bevel=0.0005 * s),
        add_box(f"{prefix}_ReticleDot", (0.004 * s, 0.004 * s, 0.004 * s), (ox + 0.014 * s, oy, oz + 0.018 * s), mat=pal["accent"], bevel=0.0004 * s),
        add_cyl(f"{prefix}_Turret", 0.005 * s, 0.007 * s, (ox - 0.004 * s, oy + 0.018 * s, oz + 0.016 * s), rot=(90.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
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


def _classify_fbx_group(obj: bpy.types.Object) -> str:
    """Route a weapon sub-mesh deterministically into one of the 5 Principal Hard-Surface empty groups."""
    lname = obj.name.lower()
    mat_names = [m.name for m in obj.data.materials if m is not None]
    if any(m in ("Mat_HoloAccent", "Mat_OpticLens") for m in mat_names) or any(
        k in lname for k in ("glow", "accent", "led", "conduit", "lens", "reticle", "energy", "plasma", "crystal", "frost", "flame", "orb", "beacon")
    ):
        return "EmissionAccents"
    if any(k in lname for k in ("mag", "trigger", "charge", "bolthandle", "boltknob", "slide", "pump", "cylinder", "rotary", "drum", "cam", "arrow", "string", "hammer", "spade")):
        return "MovingParts"
    if any(k in lname for k in ("bolt", "pin", "rail", "clamp", "collar", "ring", "guard", "mount", "bracket", "sling", "lanyard", "hinge", "pivot", "stirrup", "spindle", "strut", "brace", "piston", "sleeve", "flange", "nut", "lug", "base")):
        return "Joinery_Bolts_Rivets"
    if any(k in lname for k in ("vent", "fin", "serr", "sight", "optic", "scope", "holo", "grip", "pad", "cheek", "shroud", "nozzle", "tip", "bead", "muzzle", "brake", "port", "turret", "ribbon", "wrap", "panel")):
        return "SurfaceGreebles"
    return "Chassis"


def _apply_weighted_normals(obj: bpy.types.Object, sharp_deg: float = 40.0) -> None:
    """Apply smooth shading with angle-based sharp edges + Weighted Normal modifier (0 added tris)."""
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.shade_smooth()
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    limit_rad = math.radians(sharp_deg)
    for edge in bm.edges:
        if len(edge.link_faces) == 2 and edge.calc_face_angle(0.0) > limit_rad:
            edge.smooth = False
    bm.to_mesh(obj.data)
    bm.free()
    wn = obj.modifiers.new(name="WeightedNormal", type="WEIGHTED_NORMAL")
    wn.keep_sharp = True
    bpy.ops.object.modifier_apply(modifier=wn.name)


def _export_flagship_fbx(parts: list[bpy.types.Object], weapon_id: str) -> Path:
    """Build non-joined hierarchical Empty assembly + Roblox Attachments & export Studio-ready FBX."""
    root = bpy.data.objects.new(f"{weapon_id}_Root", None)
    root.empty_display_type = "PLAIN_AXES"
    root.empty_display_size = 0.08
    bpy.context.collection.objects.link(root)

    group_names = ("Chassis", "MovingParts", "Joinery_Bolts_Rivets", "SurfaceGreebles", "EmissionAccents")
    groups: dict[str, bpy.types.Object] = {}
    for gname in group_names:
        emp = bpy.data.objects.new(gname, None)
        emp.empty_display_type = "PLAIN_AXES"
        emp.empty_display_size = 0.04
        emp.parent = root
        bpy.context.collection.objects.link(emp)
        groups[gname] = emp

    cloned_meshes: list[bpy.types.Object] = []
    min_v = Vector((1e9, 1e9, 1e9))
    max_v = Vector((-1e9, -1e9, -1e9))
    grip_center: Vector | None = None
    eject_center: Vector | None = None
    muzzle_z_sum = 0.0
    muzzle_z_cnt = 0

    for src in parts:
        clone = src.copy()
        clone.data = src.data.copy()
        clone.name = f"{src.name}_FBX"
        bpy.context.collection.objects.link(clone)
        clone.rotation_mode = "XYZ"
        clone.rotation_euler = Euler((0.0, 0.0, math.radians(90.0)), "XYZ")

        bpy.ops.object.select_all(action="DESELECT")
        clone.select_set(True)
        bpy.context.view_layer.objects.active = clone
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

        # Principal Hard-Surface modifier stack: Angle Bevel (2 segs) + Weighted Normals + Smart UV
        bev = clone.modifiers.new(name="Bevel", type="BEVEL")
        bev.width = 0.0009
        bev.segments = 2
        bev.limit_method = "ANGLE"
        bev.angle_limit = math.radians(38.0)
        bev.use_clamp_overlap = True
        bpy.ops.object.modifier_apply(modifier=bev.name)

        _apply_weighted_normals(clone, sharp_deg=40.0)

        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
        bpy.ops.object.mode_set(mode="OBJECT")

        grp_key = _classify_fbx_group(src)
        clone.parent = groups[grp_key]
        cloned_meshes.append(clone)

        # Gather tight world-space bounds & attachment reference centers (meters: 1 stud = 0.28m)
        bpy.context.view_layer.update()
        c_min = Vector((1e9, 1e9, 1e9))
        c_max = Vector((-1e9, -1e9, -1e9))
        for corner in clone.bound_box:
            wc = clone.matrix_world @ Vector(corner)
            min_v.x, min_v.y, min_v.z = min(min_v.x, wc.x), min(min_v.y, wc.y), min(min_v.z, wc.z)
            max_v.x, max_v.y, max_v.z = max(max_v.x, wc.x), max(max_v.y, wc.y), max(max_v.z, wc.z)
            c_min.x, c_min.y, c_min.z = min(c_min.x, wc.x), min(c_min.y, wc.y), min(c_min.z, wc.z)
            c_max.x, c_max.y, c_max.z = max(c_max.x, wc.x), max(c_max.y, wc.y), max(c_max.z, wc.z)
        c_mid = (c_min + c_max) * 0.5
        lname = src.name.lower()
        if grip_center is None and any(k in lname for k in ("grip", "hilt", "handle")) and "fore" not in lname and "carry" not in lname and "charge" not in lname:
            grip_center = c_mid.copy()
        if eject_center is None and any(k in lname for k in ("eject", "core", "chamber", "turbine", "orb")):
            eject_center = c_mid.copy()
        if any(k in lname for k in ("barrel", "muzzle", "nozzle", "tip", "broadhead", "blade", "warhead")):
            muzzle_z_sum += c_mid.z
            muzzle_z_cnt += 1

    bbox_center = (min_v + max_v) * 0.5
    bbox_span = max_v - min_v
    muzzle_z = (muzzle_z_sum / muzzle_z_cnt) if muzzle_z_cnt > 0 else bbox_center.z
    muzzle_pos = Vector((0.0, max_v.y, muzzle_z))
    grip_pos = grip_center if grip_center is not None else Vector((0.0, bbox_center.y - bbox_span.y * 0.12, min_v.z + bbox_span.z * 0.28))
    vfx_pos = eject_center if eject_center is not None else Vector((max_v.x * 0.75, bbox_center.y, muzzle_z))

    attachments: list[bpy.types.Object] = []
    for aname, aloc, adisp, asize, ascale in (
        ("MuzzlePoint", muzzle_pos, "PLAIN_AXES", 0.04, Vector((1.0, 1.0, 1.0))),
        ("GripAttachment", grip_pos, "PLAIN_AXES", 0.04, Vector((1.0, 1.0, 1.0))),
        ("VFX_Emitter", vfx_pos, "SPHERE", 0.03, Vector((1.0, 1.0, 1.0))),
        ("HitboxBounds", bbox_center, "CUBE", 0.5, Vector((max(bbox_span.x, 0.02), max(bbox_span.y, 0.02), max(bbox_span.z, 0.02)))),
    ):
        aobj = bpy.data.objects.new(aname, None)
        aobj.empty_display_type = adisp
        aobj.empty_display_size = asize
        aobj.location = aloc
        aobj.scale = ascale
        aobj.parent = root
        bpy.context.collection.objects.link(aobj)
        attachments.append(aobj)

    bpy.ops.object.select_all(action="DESELECT")
    all_fbx = [root] + list(groups.values()) + attachments + cloned_meshes
    for o in all_fbx:
        o.select_set(True)
    bpy.context.view_layer.objects.active = root

    fbx_path = OUT_WEAPONS_FBX / f"{weapon_id}.fbx"
    bpy.ops.export_scene.fbx(
        filepath=str(fbx_path),
        use_selection=True,
        object_types={"MESH", "EMPTY"},
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        bake_space_transform=False,
        mesh_smooth_type="FACE",
        use_mesh_modifiers=True,
    )

    for o in all_fbx:
        mesh_data = o.data if o.type == "MESH" else None
        bpy.data.objects.remove(o, do_unlink=True)
        if mesh_data is not None and mesh_data.users == 0:
            bpy.data.meshes.remove(mesh_data)
    return fbx_path


def finalize_and_export(parts: list[bpy.types.Object], weapon_id: str) -> tuple[bpy.types.Object, Path, int, tuple[float, float, float]]:
    """Export hierarchical FBX (12 flagships), then join, apply Bevel+WeightedNormal, UV & export GLB (<=3950 tris)."""
    if weapon_id in FLAGSHIP_FBX_IDS:
        _export_flagship_fbx(parts, weapon_id)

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

    # Apply subtle Angle Bevel modifier when evaluated triangulated geometry stays within <= 3,950 tris
    bev = obj.modifiers.new(name="PrincipalBevel", type="BEVEL")
    bev.width = 0.0008
    bev.segments = 1
    bev.limit_method = "ANGLE"
    bev.angle_limit = math.radians(52.0)
    bev.use_clamp_overlap = True
    depsgraph = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(depsgraph)
    eval_mesh = eval_obj.to_mesh()
    eval_tris = sum(max(1, len(poly.vertices) - 2) for poly in eval_mesh.polygons)
    eval_obj.to_mesh_clear()
    if eval_tris <= 3950:
        bpy.ops.object.modifier_apply(modifier=bev.name)
    else:
        obj.modifiers.remove(bev)

    # Principal Hard-Surface Weighted Normals shading on ALL 55 GLB weapons (0 added tris)
    _apply_weighted_normals(obj, sharp_deg=40.0)

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")

    tri_count = len(obj.data.polygons)
    dims = (round(obj.dimensions.x, 3), round(obj.dimensions.y, 3), round(obj.dimensions.z, 3))
    if tri_count > 3950:
        raise RuntimeError(f"{weapon_id} exceeded 3950 tri budget: {tri_count} tris")

    out_path = OUT_WEAPONS / f"{weapon_id}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_normals=True,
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
        add_cyl("ChargingKnob", 0.011, 0.012, (0.056, 0.053, 0.044), rot=(90.0, 0.0, 0.0), segs=8, mat=pal["accent"]),
        add_box("SelectorLever", (0.068, 0.007, 0.014), (-0.035, 0.030, 0.022), rot=(0.0, -8.0, 0.0), mat=pal["gunmetal"], bevel=0.001),
        add_box("RearSightBlock", (0.034, 0.034, 0.018), (0.118, 0.0, 0.082), mat=pal["gunmetal"], bevel=0.002),
        add_box("HoloTurret", (0.014, 0.010, 0.016), (-0.012, 0.024, 0.130), mat=pal["titanium"], bevel=0.001),
        add_box("HoloSunshadeTop", (0.020, 0.042, 0.008), (0.026, 0.0, 0.148), mat=pal["gunmetal"], bevel=0.0015),
        add_box("UnderRailConduit", (0.18, 0.020, 0.008), (0.255, 0.0, -0.014), mat=pal["accent"], bevel=0.001),
        add_box("SideAccentStrip", (0.24, 0.060, 0.010), (0.005, 0.0, 0.040), mat=pal["accent"], bevel=0.0015),
        add_box("GasTubeGlow", (0.16, 0.040, 0.009), (0.240, 0.0, 0.058), mat=pal["accent"], bevel=0.0015),
        add_box("MuzzlePortL", (0.016, 0.042, 0.010), (0.588, 0.0, 0.024), mat=pal["slate_dark"], bevel=0.001),
        add_box("MuzzlePortR", (0.016, 0.042, 0.010), (0.610, 0.0, 0.024), mat=pal["slate_dark"], bevel=0.001),
        add_tube_ring("StockSlingLoop", 0.012, 0.008, 0.008, (-0.345, -0.022, -0.022), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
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
        # Wave-6 Hero Details: Scope Rings + Turrets, Charging Handle, Ejection Port, Grip Cap, Mag Window, Sling Loop
        add_tube_ring("PrismRingF", 0.025, 0.021, 0.012, (0.036, 0.0, 0.160), segs=12, mat=pal["titanium"]),
        add_tube_ring("PrismRingR", 0.025, 0.021, 0.012, (-0.026, 0.0, 0.160), segs=12, mat=pal["titanium"]),
        add_cyl("PrismElevTurret", 0.007, 0.012, (0.005, 0.0, 0.184), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["gunmetal"]),
        add_cyl("PrismWindTurret", 0.007, 0.012, (0.005, 0.024, 0.160), rot=(90.0, 0.0, 0.0), segs=8, mat=pal["gunmetal"]),
        add_box("ChargeSlot", (0.078, 0.008, 0.012), (0.115, 0.030, 0.048), mat=pal["slate_dark"], bevel=0.001),
        add_box("ChargeHandle", (0.014, 0.032, 0.012), (0.135, 0.042, 0.048), mat=pal["titanium"], bevel=0.0015),
        add_box("EjectPort", (0.054, 0.008, 0.022), (-0.165, 0.030, 0.024), mat=pal["titanium"], bevel=0.0015),
        add_box("MagWindowGlow", (0.014, 0.036, 0.072), (-0.185, 0.0, -0.098), rot=(0.0, -10.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("GripBaseCap", (0.054, 0.040, 0.012), (-0.005, 0.0, -0.144), rot=(0.0, 16.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("UnderConduit", (0.145, 0.018, 0.008), (0.280, 0.0, -0.008), mat=pal["accent"], bevel=0.001),
        add_tube_ring("ButtSlingLoop", 0.012, 0.008, 0.008, (-0.315, -0.028, -0.028), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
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
        # L3 & L4: Ghost-Ring Sight + Micro Reflex + Side-Saddle 4-Shell Rack + Breaching Teeth + Heatshield Vents
        add_tube_ring("GhostRingRear", 0.016, 0.011, 0.018, (-0.085, 0.0, 0.104), segs=12, mat=pal["gunmetal"]),
        add_box("ReflexHousing", (0.058, 0.038, 0.032), (0.035, 0.0, 0.108), mat=pal["slate"], bevel=0.003),
        add_box("ReflexLens", (0.006, 0.026, 0.022), (0.058, 0.0, 0.110), mat=pal["optic"], bevel=0.0005),
        add_box("FrontSightBlade", (0.022, 0.012, 0.026), (0.565, 0.0, 0.076), mat=pal["accent"], bevel=0.0015),
        add_box("BreachToothTop", (0.018, 0.046, 0.010), (0.612, 0.0, 0.058), mat=pal["titanium"], bevel=0.001),
        add_box("BreachToothBot", (0.018, 0.046, 0.010), (0.612, 0.0, 0.014), mat=pal["titanium"], bevel=0.001),
        add_box("LoadingGate", (0.11, 0.034, 0.008), (0.015, 0.0, -0.026), mat=pal["titanium"], bevel=0.001),
        add_box("ReceiverConduit", (0.21, 0.070, 0.009), (-0.010, 0.0, 0.054), mat=pal["accent"], bevel=0.0015),
        add_box("ShellRack", (0.145, 0.012, 0.036), (-0.015, -0.038, 0.028), mat=pal["gunmetal"], bevel=0.002),
        add_box("EjectionPort", (0.080, 0.008, 0.028), (0.025, 0.032, 0.034), mat=pal["titanium"], bevel=0.001),
        add_cyl("BoltHandleShot", 0.007, 0.024, (0.042, 0.042, 0.034), rot=(90.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
    ]
    parts.extend(add_picatinny_rail("ShotgunRail", -0.065, 0.095, 0.088, 0.028, pal["titanium"], count=5))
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
        # Precision Telescopic Optic (Tube, Sunshade Bell, Eyepiece, Dual Rings, Turrets, Throw Lever, Dual Lenses)
        add_cyl("ScopeTube", 0.020, 0.25, (0.03, 0.0, 0.126), mat=pal["slate"], segs=14),
        add_cyl("ScopeBell", 0.031, 0.078, (0.185, 0.0, 0.126), mat=pal["gunmetal"], segs=14, radius2=0.022),
        add_cyl("ScopeEyepiece", 0.024, 0.055, (-0.115, 0.0, 0.126), mat=pal["gunmetal"], segs=14, radius2=0.021),
        add_cyl("ScopeFrontLens", 0.027, 0.008, (0.224, 0.0, 0.126), mat=pal["optic"], segs=14),
        add_cyl("ScopeRearLens", 0.020, 0.008, (-0.143, 0.0, 0.126), mat=pal["glass"], segs=12),
        add_cyl("ScopeTurretTop", 0.011, 0.022, (0.035, 0.0, 0.150), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_tube_ring("ScopeTurretGlow", 0.012, 0.009, 0.006, (0.035, 0.0, 0.158), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["accent"]),
        add_cyl("ScopeTurretSide", 0.010, 0.022, (0.035, 0.024, 0.126), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("ScopeThrowLever", (0.010, 0.008, 0.028), (-0.078, 0.016, 0.146), rot=(-28.0, 0.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("ScopeMount1", (0.026, 0.038, 0.048), (-0.035, 0.0, 0.095), mat=pal["titanium"], bevel=0.002),
        add_box("ScopeMount2", (0.026, 0.038, 0.048), (0.095, 0.0, 0.095), mat=pal["titanium"], bevel=0.002),
        # Heavy Box Magazine, Precision Stock, Cheek Rest, Grip, Stowed Bipod, Capacitor Conduits
        add_box("BoxMag", (0.098, 0.036, 0.105), (0.095, 0.0, -0.075), mat=pal["slate"], bevel=0.004),
        add_box("MagStripe", (0.076, 0.040, 0.012), (0.095, 0.0, -0.098), mat=pal["accent"], bevel=0.0015),
        add_box("ChassisConduit", (0.32, 0.066, 0.010), (0.02, 0.0, 0.044), mat=pal["accent"], bevel=0.0015),
        add_box("StockFrame", (0.28, 0.044, 0.092), (-0.31, 0.0, -0.006), mat=pal["slate"], bevel=0.006),
        add_box("CheekRest", (0.145, 0.048, 0.024), (-0.29, 0.0, 0.052), mat=pal["ivory"], bevel=0.005),
        add_cyl("CheekPost1", 0.006, 0.024, (-0.25, 0.0, 0.038), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
        add_cyl("CheekPost2", 0.006, 0.024, (-0.33, 0.0, 0.038), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
        add_box("Buttpad", (0.032, 0.046, 0.124), (-0.455, 0.0, -0.008), mat=pal["grip"], bevel=0.005),
        add_box("PistolGrip", (0.048, 0.038, 0.132), (-0.125, 0.0, -0.072), rot=(0.0, 16.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("TriggerGuard", (0.090, 0.020, 0.009), (-0.055, 0.0, -0.056), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.011, 0.020, 0.034), (-0.012, 0.0, -0.040), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.030), (-0.068, 0.0, -0.034), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        # Stowed Under-Rail Bipod Legs + Pivot Block + Rubber Feet
        add_box("BipodPivot", (0.042, 0.052, 0.024), (0.285, 0.0, -0.014), mat=pal["gunmetal"], bevel=0.002),
        add_cyl("BipodLegL", 0.008, 0.19, (0.37, -0.030, -0.018), rot=(0.0, 90.0, 0.0), segs=8, mat=pal["titanium"]),
        add_cyl("BipodLegR", 0.008, 0.19, (0.37, 0.030, -0.018), rot=(0.0, 90.0, 0.0), segs=8, mat=pal["titanium"]),
        add_cyl("BipodFootL", 0.012, 0.020, (0.468, -0.030, -0.018), rot=(0.0, 90.0, 0.0), segs=8, mat=pal["grip"]),
        add_cyl("BipodFootR", 0.012, 0.020, (0.468, 0.030, -0.018), rot=(0.0, 90.0, 0.0), segs=8, mat=pal["grip"]),
        add_box("BoltHandle", (0.014, 0.044, 0.014), (-0.060, 0.042, 0.034), mat=pal["titanium"], bevel=0.002),
        add_sphere("BoltKnob", 0.011, (-0.060, 0.066, 0.034), segs=8, rings=6, mat=pal["accent"]),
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
        # L3 & L4: Slide Glow Strip, Slide Stop, Mag Release, Beaver-Tail, Rear Striker Glow, Iron Sight, Lanyard Loop
        add_box("SlideGlow", (0.165, 0.045, 0.008), (0.036, 0.0, 0.046), mat=pal["accent"], bevel=0.0015),
        add_box("FrontSight", (0.014, 0.008, 0.012), (0.136, 0.0, 0.072), mat=pal["accent"], bevel=0.001),
        add_box("SlideStop", (0.032, 0.008, 0.010), (-0.012, -0.022, 0.018), mat=pal["titanium"], bevel=0.001),
        add_cyl("MagRelease", 0.006, 0.010, (-0.032, -0.020, -0.012), rot=(90.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
        add_box("BeaverTail", (0.028, 0.030, 0.014), (-0.096, 0.0, 0.014), rot=(0.0, 12.0, 0.0), mat=pal["slate"], bevel=0.002),
        add_box("StrikerGlow", (0.008, 0.026, 0.018), (-0.092, 0.0, 0.046), mat=pal["accent"], bevel=0.001),
        add_tube_ring("LanyardLoop", 0.009, 0.005, 0.006, (-0.108, 0.0, -0.126), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
    ]
    parts.extend(add_open_reflex("VoltDot", (-0.025, 0.0, 0.068), pal, scale=0.78))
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
        add_box("TriggerGuardFront", (0.010, 0.020, 0.040), (0.064, 0.0, -0.042), mat=pal["slate"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (0.024, 0.0, -0.040), rot=(0.0, -16.0, 0.0), mat=pal["accent"], bevel=0.001),
        # Compact Folding Stock Brace + Sling Swivel + Ejection Port + Under-Rail
        add_box("BraceHinge", (0.024, 0.042, 0.054), (-0.124, 0.0, 0.028), mat=pal["gunmetal"], bevel=0.003),
        add_cyl("BraceRodTop", 0.007, 0.145, (-0.195, 0.0, 0.046), mat=pal["titanium"], segs=8),
        add_cyl("BraceRodBot", 0.007, 0.145, (-0.195, 0.0, 0.008), mat=pal["titanium"], segs=8),
        add_box("BraceButt", (0.020, 0.034, 0.084), (-0.268, 0.0, 0.024), mat=pal["grip"], bevel=0.004),
        add_box("BraceButtRib", (0.010, 0.036, 0.064), (-0.276, 0.0, 0.024), mat=pal["accent"], bevel=0.0015),
        add_tube_ring("UziSlingSwivel", 0.011, 0.007, 0.007, (-0.126, -0.026, 0.006), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("EjectPort", (0.058, 0.008, 0.022), (0.048, 0.028, 0.048), mat=pal["titanium"], bevel=0.0015),
        add_box("CockSlot", (0.115, 0.012, 0.006), (0.020, 0.0, 0.094), mat=pal["slate_dark"], bevel=0.001),
        add_box("UnderRail", (0.088, 0.022, 0.010), (0.090, 0.0, -0.038), mat=pal["titanium"], bevel=0.0015),
        add_box("BarrelHeatVentL", (0.042, 0.005, 0.008), (0.205, -0.017, 0.036), mat=pal["slate_dark"], bevel=0.0008),
        add_box("BarrelHeatVentR", (0.042, 0.005, 0.008), (0.205, 0.017, 0.036), mat=pal["slate_dark"], bevel=0.0008),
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
        # L3 & L4: Barrel Accent Rail, Micro Reflex Optic, Compensator Ports, Cylinder Latch, Grip Cap
        add_box("BarrelAccent", (0.185, 0.038, 0.008), (0.175, 0.0, 0.040), mat=pal["accent"], bevel=0.001),
        add_box("UnderlugConduit", (0.165, 0.020, 0.007), (0.165, 0.0, 0.004), mat=pal["accent"], bevel=0.001),
        add_box("FrontRampSight", (0.026, 0.010, 0.018), (0.268, 0.0, 0.082), rot=(0.0, -14.0, 0.0), mat=pal["accent"], bevel=0.0015),
        add_box("RearNotchSight", (0.024, 0.024, 0.012), (-0.078, 0.0, 0.084), mat=pal["gunmetal"], bevel=0.0015),
        add_box("RevOpticBase", (0.056, 0.026, 0.010), (0.015, 0.0, 0.086), mat=pal["gunmetal"], bevel=0.0015),
        add_box("RevOpticHood", (0.044, 0.032, 0.024), (0.015, 0.0, 0.102), mat=pal["slate"], bevel=0.002),
        add_box("RevOpticLens", (0.005, 0.022, 0.016), (0.032, 0.0, 0.102), mat=pal["optic"], bevel=0.0005),
        add_box("CylinderLatch", (0.024, 0.008, 0.016), (-0.068, -0.024, 0.034), mat=pal["titanium"], bevel=0.001),
        add_cyl("CraneHinge", 0.009, 0.042, (0.052, 0.0, -0.010), mat=pal["titanium"], segs=8),
        add_box("GripBackstrap", (0.014, 0.036, 0.145), (-0.144, 0.0, -0.068), rot=(0.0, 26.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("GripButtCap", (0.064, 0.042, 0.014), (-0.156, 0.0, -0.140), rot=(0.0, 30.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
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
        # Wave-6 Hero Details: Twin Plasma Conduits, Micro Sight Blades, Grip Basecap + Lanyard, Under-Vent
        add_cyl("PlasmaConduitL", 0.0045, 0.165, (0.142, -0.022, 0.038), mat=pal["accent"], segs=8),
        add_cyl("PlasmaConduitR", 0.0045, 0.165, (0.142, 0.022, 0.038), mat=pal["accent"], segs=8),
        add_box("FrontSightPost", (0.016, 0.008, 0.014), (0.218, 0.0, 0.075), mat=pal["accent"], bevel=0.001),
        add_box("RearSightRailL", (0.026, 0.006, 0.014), (-0.088, -0.012, 0.098), mat=pal["slate"], bevel=0.001),
        add_box("RearSightRailR", (0.026, 0.006, 0.014), (-0.088, 0.012, 0.098), mat=pal["slate"], bevel=0.001),
        add_box("GripBaseCap", (0.058, 0.040, 0.012), (-0.094, 0.0, -0.120), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_tube_ring("IonLanyard", 0.009, 0.005, 0.006, (-0.118, 0.0, -0.118), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
    ]
    # Dorsal Heat-Sink Cooling Fins + Side Vents
    for i in range(6):
        fx = -0.075 + i * 0.028
        parts.append(add_box(f"HeatFin_{i}", (0.010, 0.038, 0.014), (fx, 0.0, 0.094), mat=pal["titanium"], bevel=0.001))
    parts.extend(add_vent_row("IonSideVent", -0.085, -0.015, 0.026, 0.048, 3, (0.018, 0.004, 0.008), pal["slate_dark"]))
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
        # Sculpted Geometric Tech-Tsuba Handguard + Twin Vent Wings
        add_box("TsubaCore", (0.018, 0.068, 0.098), (-0.024, 0.0, 0.000), mat=pal["ivory"], bevel=0.005),
        add_box("TsubaInnerRing", (0.022, 0.048, 0.072), (-0.024, 0.0, 0.000), mat=pal["slate"], bevel=0.003),
        add_box("TsubaWingT", (0.026, 0.036, 0.014), (-0.016, 0.0, 0.046), rot=(0.0, -18.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("TsubaWingB", (0.026, 0.036, 0.014), (-0.016, 0.0, -0.046), rot=(0.0, 18.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("TsubaGlowTop", (0.024, 0.026, 0.010), (-0.024, 0.0, 0.036), mat=pal["accent"], bevel=0.0015),
        add_box("TsubaGlowBot", (0.024, 0.026, 0.010), (-0.024, 0.0, -0.036), mat=pal["accent"], bevel=0.0015),
        # Ergonomic Oval Hilt + Pommel Cap (Kashira) + Grip Diamonds + Menuki + Mekugi Tang Pins
        add_box("HiltCore", (0.255, 0.026, 0.036), (-0.160, 0.0, 0.000), mat=pal["grip"], bevel=0.006),
        add_box("MenukiEmblem", (0.056, 0.034, 0.012), (-0.145, 0.0, 0.000), mat=pal["accent"], bevel=0.002),
        add_box("FuchiCollar", (0.024, 0.030, 0.040), (-0.046, 0.0, 0.000), mat=pal["titanium"], bevel=0.003),
        add_box("KashiraPommel", (0.030, 0.030, 0.040), (-0.295, 0.0, 0.000), mat=pal["titanium"], bevel=0.004),
        add_box("PommelAccent", (0.012, 0.032, 0.024), (-0.308, 0.0, 0.000), mat=pal["accent"], bevel=0.0015),
        add_tube_ring("PommelRing", 0.016, 0.010, 0.010, (-0.324, 0.0, 0.000), rot=(90.0, 0.0, 0.0), segs=12, mat=pal["gunmetal"]),
    ]
    # Tsuka-ito diamond wrap ribs along hilt
    for i in range(7):
        wx = -0.074 - i * 0.032
        parts.append(add_box(f"HiltWrap_{i}", (0.014, 0.030, 0.040), (wx, 0.0, 0.000), rot=(0.0, 24.0, 0.0), mat=pal["slate"], bevel=0.002))
    # Spine Tech Vent Notches + Glowing Conduit Nodes
    for i in range(4):
        vx = 0.08 + i * 0.065
        parts.append(add_box(f"FullerVent_{i}", (0.038, 0.014, 0.006), (vx, 0.0, 0.008 + 0.004 * i), mat=pal["titanium"], bevel=0.001))
        parts.append(add_box(f"ConduitNode_{i}", (0.018, 0.015, 0.004), (vx + 0.025, 0.0, 0.010 + 0.0045 * i), mat=pal["accent"], bevel=0.0008))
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
        add_box("HeadFinGlow", (0.048, 0.030, 0.009), (0.498, 0.0, 0.056), rot=(0.0, -24.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_cyl("HeadCoreTurbine", 0.022, 0.052, (0.450, 0.0, 0.018), rot=(90.0, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_cyl("HydraulicBrace", 0.009, 0.180, (0.382, 0.0, -0.058), rot=(0.0, 134.0, 0.0), segs=10, mat=pal["titanium"]),
        add_cyl("HydraulicSleeve", 0.015, 0.088, (0.360, 0.0, -0.036), rot=(0.0, 134.0, 0.0), segs=10, mat=pal["gunmetal"]),
        add_box("ShaftBraceCollar", (0.036, 0.040, 0.040), (0.320, 0.0, 0.000), mat=pal["gunmetal"], bevel=0.003),
        add_cyl("ShaftConduitTop", 0.005, 0.36, (0.24, 0.0, 0.018), mat=pal["accent"], segs=8),
        build_crescent_mesh("CrescentSpine", blade_spine_pts, True, pal["slate"]),
        build_crescent_mesh("CrescentEnergyEdge", blade_spine_pts, False, pal["accent"]),
        # L3 & L4: Glowing Energy Rings on Shaft + Head Bolts + Tech Vents
        add_tube_ring("ShaftGlow1", 0.022, 0.017, 0.012, (-0.175, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_tube_ring("ShaftGlow2", 0.022, 0.017, 0.012, (0.225, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_tube_ring("GripBand1", 0.023, 0.019, 0.010, (-0.31, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_tube_ring("GripBand2", 0.023, 0.019, 0.010, (0.19, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_box("HeadAccentStrip", (0.082, 0.048, 0.010), (0.450, 0.0, 0.022), mat=pal["accent"], bevel=0.0015),
    ]
    parts.extend(add_vent_row("HeadVent", 0.420, 0.476, 0.023, 0.038, 3, (0.012, 0.005, 0.008), pal["slate_dark"]))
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
        # Wave-6 Hero Details: Bolster Collar, Spine Conduit, Finger Grooves, Ring Guard Bezel
        add_box("BolsterGlow", (0.010, 0.028, 0.034), (-0.018, 0.0, -0.002), mat=pal["accent"], bevel=0.001),
        add_box("PommelBridge", (0.026, 0.020, 0.026), (-0.172, 0.0, -0.003), mat=pal["gunmetal"], bevel=0.002),
        add_box("SpineConduit", (0.155, 0.008, 0.004), (0.095, 0.0, 0.022), mat=pal["accent"], bevel=0.0008),
    ]
    for i in range(4):
        gx = -0.056 - i * 0.026
        parts.append(add_box(f"GripNotch_{i}", (0.010, 0.026, 0.008), (gx, 0.0, -0.020), mat=pal["gunmetal"], bevel=0.001))
        parts.append(add_box(f"ThumbJimp_{i}", (0.004, 0.018, 0.005), (-0.004 + i * 0.008, 0.0, 0.031 - i * 0.002), mat=pal["titanium"], bevel=0.0006))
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
        # Wave-6 Hero Details: Twin Tactical Flood Pods, Arm Strap Clamps, Corner Bumpers, Wing Gussets
        add_box("FloodPodL", (0.024, 0.028, 0.064), (0.038, -0.128, 0.155), mat=pal["slate"], bevel=0.002),
        add_box("FloodPodR", (0.024, 0.028, 0.064), (0.038, 0.128, 0.155), mat=pal["slate"], bevel=0.002),
        add_box("FloodLensL", (0.008, 0.018, 0.046), (0.049, -0.128, 0.155), mat=pal["accent"], bevel=0.001),
        add_box("FloodLensR", (0.008, 0.018, 0.046), (0.049, 0.128, 0.155), mat=pal["accent"], bevel=0.001),
        add_box("ArmStrapT", (0.032, 0.078, 0.020), (-0.028, -0.052, 0.045), mat=pal["titanium"], bevel=0.002),
        add_box("ArmStrapB", (0.032, 0.078, 0.020), (-0.028, -0.052, -0.045), mat=pal["titanium"], bevel=0.002),
        add_box("WingGussetL", (0.018, 0.088, 0.022), (0.014, -0.180, -0.140), rot=(0.0, 0.0, -24.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("WingGussetR", (0.018, 0.088, 0.022), (0.014, 0.180, -0.140), rot=(0.0, 0.0, 24.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("BottomSkid", (0.042, 0.20, 0.024), (0.022, 0.0, -0.278), mat=pal["gunmetal"], bevel=0.003),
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
        add_cyl("SafetyCotterPin", 0.004, 0.036, (-0.012, 0.0, 0.074), segs=8, mat=pal["titanium"]),
        add_cyl("SpoonHingePin", 0.004, 0.024, (0.018, 0.0, 0.078), rot=(90.0, 0.0, 0.0), segs=8, mat=pal["gunmetal"]),
        add_tube_ring("UpperTrimRing", 0.056, 0.048, 0.008, (0.0, 0.0, 0.042), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["titanium"]),
        add_tube_ring("LowerTrimRing", 0.056, 0.048, 0.008, (0.0, 0.0, -0.042), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["titanium"]),
        add_cyl("BasePad", 0.034, 0.010, (0.0, 0.0, -0.062), rot=(0.0, 0.0, 0.0), segs=14, mat=pal["gunmetal"]),
    ]
    # 4 Armored Meridian Clamp Brackets + 4 Sensor Nodes around sphere
    for i in range(4):
        ang = i * 90.0 + 45.0
        rad = math.radians(ang)
        mx, my = math.cos(rad) * 0.056, math.sin(rad) * 0.056
        parts.append(add_box(f"MeridianRib_{i}", (0.014, 0.016, 0.084), (mx, my, 0.0), rot=(0.0, 0.0, ang), mat=pal["slate"], bevel=0.002))
        sang = i * 90.0
        srad = math.radians(sang)
        parts.append(add_cyl(f"SensorNode_{i}", 0.007, 0.010, (math.cos(srad) * 0.065, math.sin(srad) * 0.065, 0.0), rot=(0.0, 90.0, sang), segs=8, mat=pal["titanium"]))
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
        add_cyl("PullCotterPin", 0.004, 0.036, (-0.012, 0.0, 0.080), segs=8, mat=pal["titanium"]),
        add_cyl("LeverHingePin", 0.004, 0.022, (0.016, 0.0, 0.088), rot=(90.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
        add_tube_ring("BaseBumper", 0.048, 0.038, 0.010, (0.0, 0.0, -0.070), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["gunmetal"]),
        add_box("StatusStrip", (0.010, 0.012, 0.038), (-0.043, 0.0, 0.0), mat=cyan_accent, bevel=0.001),
    ]
    # 6 Structural Vertical Flutes + 6 Top Emission Vent Ports around canister
    for i in range(6):
        ang = i * 60.0
        rad = math.radians(ang)
        fx, fy = math.cos(rad) * 0.042, math.sin(rad) * 0.042
        parts.append(add_box(f"CanisterFlute_{i}", (0.008, 0.010, 0.096), (fx, fy, 0.0), rot=(0.0, 0.0, ang), mat=pal["gunmetal"], bevel=0.001))
        parts.append(add_cyl(f"SmokeVentPort_{i}", 0.006, 0.012, (math.cos(rad) * 0.044, math.sin(rad) * 0.044, 0.056), rot=(0.0, 90.0, ang), segs=8, mat=pal["slate_dark"]))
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
        add_cyl("PressureDial", 0.012, 0.010, (0.048, 0.0, 0.068), rot=(0.0, 90.0, 0.0), segs=10, mat=pal["accent"]),
        add_box("IgniteGuard", (0.016, 0.032, 0.034), (-0.024, 0.0, 0.096), mat=pal["gunmetal"], bevel=0.002),
        add_tube_ring("TopCollarGlow", 0.049, 0.042, 0.008, (0.0, 0.0, 0.056), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["accent"]),
    ]
    # 4 Protective Vertical Cage Struts + Top/Bottom Anchor Bolt Bosses
    for i in range(4):
        ang = i * 90.0 + 45.0
        rad = math.radians(ang)
        cx, cy = math.cos(rad) * 0.045, math.sin(rad) * 0.045
        parts.append(add_box(f"CageStrut_{i}", (0.010, 0.012, 0.132), (cx, cy, 0.0), rot=(0.0, 0.0, ang), mat=pal["titanium"], bevel=0.0015))
        parts.append(add_cyl(f"CageBoltT_{i}", 0.006, 0.014, (math.cos(rad) * 0.048, math.sin(rad) * 0.048, 0.068), rot=(0.0, 90.0, ang), segs=8, mat=pal["gunmetal"]))
        parts.append(add_cyl(f"CageBoltB_{i}", 0.006, 0.014, (math.cos(rad) * 0.048, math.sin(rad) * 0.048, -0.068), rot=(0.0, 90.0, ang), segs=8, mat=pal["gunmetal"]))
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
        # Ergonomic Pistol Grip + Trigger Guard + Rear Status Display + Wave-6 Sight Ring, Cable Guide & Winch Crank
        add_box("Grip", (0.052, 0.038, 0.128), (-0.090, 0.0, -0.056), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.056, 0.040, 0.012), (-0.110, 0.0, -0.120), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_tube_ring("GrappleLanyard", 0.010, 0.006, 0.006, (-0.134, 0.0, -0.118), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("TriggerGuard", (0.068, 0.020, 0.009), (-0.024, 0.0, -0.046), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.020, 0.040), (0.010, 0.0, -0.028), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.040, 0.0, -0.026), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("RearStatusBar", (0.012, 0.034, 0.024), (-0.124, 0.0, 0.052), mat=pal["accent"], bevel=0.0015),
        add_box("SideAccent", (0.16, 0.060, 0.010), (0.015, 0.0, 0.056), mat=pal["accent"], bevel=0.0015),
        add_tube_ring("SightRing", 0.018, 0.013, 0.014, (0.045, 0.0, 0.112), segs=12, mat=pal["titanium"]),
        add_box("SightStem", (0.024, 0.016, 0.014), (0.045, 0.0, 0.096), mat=pal["gunmetal"], bevel=0.0015),
        add_box("CableGuide", (0.092, 0.018, 0.014), (0.125, 0.0, 0.010), mat=pal["titanium"], bevel=0.0015),
        add_box("WinchCrank", (0.032, 0.010, 0.010), (-0.024, 0.052, -0.004), mat=pal["titanium"], bevel=0.0015),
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
# WAVE 2 EXPANSION — 12 NEW PRIMARY WEAPONS (16 TOTAL)
# ============================================================================

def build_arc_bow():
    """17. Arc-Bow — Compound Recurve Photonic Bow with Cam Pulleys & Nocked Arrow."""
    pal = create_palette((54, 242, 154))
    # Swept upper & lower recurve limbs in XZ plane (forward = +X, bow plane = XZ)
    upper_limb = [
        (0.06, 0.14, 0.10, 0.014, 0.014),
        (0.05, 0.28, 0.24, 0.013, 0.013),
        (-0.02, 0.42, 0.39, 0.011, 0.011),
        (-0.11, 0.50, 0.48, 0.009, 0.009),
    ]
    lower_limb = [
        (0.06, -0.10, -0.14, 0.014, 0.014),
        (0.05, -0.24, -0.28, 0.013, 0.013),
        (-0.02, -0.39, -0.42, 0.011, 0.011),
        (-0.11, -0.48, -0.50, 0.009, 0.009),
    ]
    parts: list[bpy.types.Object] = [
        # L1: Sculpted Riser + Ergonomic Grip + Sight Window Bridge
        add_box("RiserCore", (0.046, 0.032, 0.27), (0.048, 0.0, 0.0), mat=pal["slate"], bevel=0.005),
        add_box("RiserArmor", (0.032, 0.036, 0.19), (0.064, 0.0, 0.01), mat=pal["ivory"], bevel=0.004),
        add_box("GripWrap", (0.044, 0.038, 0.105), (0.032, 0.0, -0.045), rot=(0.0, 12.0, 0.0), mat=pal["grip"], bevel=0.006),
        # L2: Upper & Lower Swept Carbon Limbs + Twin Cam Pulleys + Glowing Energy String
        add_swept_ribbon("UpperLimb", upper_limb, pal["slate"]),
        add_swept_ribbon("LowerLimb", lower_limb, pal["slate"]),
        add_cyl("UpperCam", 0.034, 0.016, (-0.115, 0.0, 0.488), rot=(90.0, 0.0, 0.0), segs=14, mat=pal["titanium"]),
        add_cyl("LowerCam", 0.034, 0.016, (-0.115, 0.0, -0.488), rot=(90.0, 0.0, 0.0), segs=14, mat=pal["titanium"]),
        add_cyl("UpperCamCore", 0.015, 0.020, (-0.115, 0.0, 0.488), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["accent"]),
        add_cyl("LowerCamCore", 0.015, 0.020, (-0.115, 0.0, -0.488), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["accent"]),
        add_cyl("HoloString", 0.0045, 0.96, (-0.132, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["accent"]),
        # Nocked Photonic Arrow + Broadhead + Fletching + Forward Stabilizer Rod
        add_cyl("ArrowShaft", 0.006, 0.56, (0.145, 0.0, 0.036), mat=pal["titanium"], segs=10),
        add_cyl("Broadhead", 0.016, 0.068, (0.455, 0.0, 0.036), mat=pal["accent"], segs=8, radius2=0.002),
        add_box("FletchTop", (0.062, 0.004, 0.022), (-0.085, 0.0, 0.048), mat=pal["accent"], bevel=0.0008),
        add_box("FletchBot", (0.062, 0.004, 0.022), (-0.085, 0.0, 0.024), mat=pal["accent"], bevel=0.0008),
        add_cyl("StabilizerRod", 0.010, 0.16, (0.145, 0.0, -0.075), mat=pal["gunmetal"], segs=10),
        add_cyl("StabilizerWeight", 0.018, 0.032, (0.232, 0.0, -0.075), mat=pal["ivory"], segs=12),
        add_cyl("StabilizerDamper", 0.016, 0.024, (0.258, 0.0, -0.075), mat=pal["grip"], segs=10),
        add_tube_ring("StabilizerRing", 0.020, 0.014, 0.008, (0.214, 0.0, -0.075), segs=12, mat=pal["accent"]),
        # L3 & L4: Sight Ring + Welded Sight Bracket Arm + Arrow Rest + Cable Guard + Limb Pockets + Peep Sight
        add_box("LimbPocketTop", (0.056, 0.038, 0.044), (0.056, 0.0, 0.135), mat=pal["gunmetal"], bevel=0.003),
        add_box("LimbPocketBot", (0.056, 0.038, 0.044), (0.056, 0.0, -0.135), mat=pal["gunmetal"], bevel=0.003),
        add_box("SightBracketArm", (0.068, 0.028, 0.014), (0.082, 0.012, 0.058), mat=pal["titanium"], bevel=0.0015),
        add_tube_ring("SightRing", 0.022, 0.016, 0.016, (0.106, 0.024, 0.058), segs=12, mat=pal["accent"]),
        add_box("SightPin", (0.006, 0.010, 0.012), (0.106, 0.024, 0.052), mat=pal["accent"], bevel=0.0008),
        add_box("ArrowRestFork", (0.038, 0.022, 0.018), (0.058, 0.0, 0.026), mat=pal["titanium"], bevel=0.0015),
        add_cyl("CableGuardRod", 0.006, 0.165, (-0.032, -0.020, -0.012), mat=pal["titanium"], segs=8),
        add_box("CableSlide", (0.024, 0.018, 0.020), (-0.112, -0.016, -0.012), mat=pal["gunmetal"], bevel=0.002),
        add_cyl("StringCable", 0.0035, 0.94, (-0.116, -0.012, 0.0), rot=(0.0, 0.0, 0.0), segs=6, mat=pal["titanium"]),
        add_tube_ring("PeepSight", 0.009, 0.005, 0.008, (-0.132, 0.0, 0.058), segs=10, mat=pal["titanium"]),
        add_box("LimbAccentTop", (0.014, 0.032, 0.125), (0.024, 0.0, 0.295), rot=(0.0, -20.0, 0.0), mat=pal["accent"], bevel=0.0015),
        add_box("LimbAccentBot", (0.014, 0.032, 0.125), (0.024, 0.0, -0.295), rot=(0.0, 20.0, 0.0), mat=pal["accent"], bevel=0.0015),
        add_box("ArrowNock", (0.022, 0.012, 0.012), (-0.128, 0.0, 0.036), mat=pal["accent"], bevel=0.001),
    ]
    parts.extend(add_bolt_pair("BowPocketBoltT", 0.058, 0.020, 0.135, 0.006, pal["titanium"]))
    parts.extend(add_bolt_pair("BowPocketBoltB", 0.058, 0.020, -0.135, 0.006, pal["titanium"]))
    parts.extend(add_vent_row("RiserCutout", 0.048, 0.048, 0.018, 0.078, 1, (0.024, 0.006, 0.036), pal["slate_dark"]))
    return finalize_and_export(parts, "arc_bow")


def build_bolt_xbow():
    """18. Bolt-XBow — Tactical Holo-Sport Crossbow with Horizontal Composite Prod Limbs."""
    pal = create_palette((56, 189, 248))
    parts: list[bpy.types.Object] = [
        # L1: Main Track Chassis + Cheek Stock + Pistol Grip
        add_box("TrackChassis", (0.52, 0.048, 0.064), (0.08, 0.0, 0.020), mat=pal["slate"], bevel=0.005),
        add_box("FlightRail", (0.48, 0.042, 0.018), (0.10, 0.0, 0.058), mat=pal["ivory"], bevel=0.003),
        add_box("StockBody", (0.24, 0.040, 0.082), (-0.27, 0.0, 0.002), mat=pal["slate"], bevel=0.006),
        add_box("ButtPad", (0.028, 0.044, 0.115), (-0.40, 0.0, -0.006), mat=pal["grip"], bevel=0.004),
        add_box("PistolGrip", (0.048, 0.036, 0.128), (-0.10, 0.0, -0.066), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("Foregrip", (0.12, 0.040, 0.036), (0.16, 0.0, -0.026), mat=pal["grip"], bevel=0.004),
        add_box("TriggerGuard", (0.075, 0.020, 0.009), (-0.03, 0.0, -0.052), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.020, 0.042), (0.008, 0.0, -0.032), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.042, 0.0, -0.030), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("GripBaseCap", (0.052, 0.038, 0.012), (-0.120, 0.0, -0.130), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("CheekRest", (0.135, 0.044, 0.018), (-0.265, 0.0, 0.046), mat=pal["ivory_mid"], bevel=0.003),
        add_tube_ring("XbowSlingLoop", 0.012, 0.008, 0.008, (-0.345, -0.024, -0.022), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        # L2: Horizontal Swept Prod Limbs (Left/Right in XY) + Cams + String + Loaded Bolt + Foot Stirrup
        add_box("LimbMount", (0.065, 0.095, 0.062), (0.34, 0.0, 0.034), mat=pal["gunmetal"], bevel=0.004),
        add_box("StirrupBridge", (0.055, 0.032, 0.020), (0.365, 0.0, 0.020), mat=pal["titanium"], bevel=0.002),
        add_box("ProdLimbL", (0.032, 0.26, 0.026), (0.285, -0.155, 0.038), rot=(0.0, 0.0, 26.0), mat=pal["ivory"], bevel=0.004),
        add_box("ProdLimbR", (0.032, 0.26, 0.026), (0.285, 0.155, 0.038), rot=(0.0, 0.0, -26.0), mat=pal["ivory"], bevel=0.004),
        add_cyl("StringStopL", 0.010, 0.068, (0.245, -0.034, 0.050), mat=pal["grip"], segs=8),
        add_cyl("StringStopR", 0.010, 0.068, (0.245, 0.034, 0.050), mat=pal["grip"], segs=8),
        add_cyl("CamL", 0.026, 0.018, (0.220, -0.275, 0.038), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_cyl("CamR", 0.026, 0.018, (0.220, 0.275, 0.038), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_cyl("CamCoreL", 0.010, 0.022, (0.220, -0.275, 0.038), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["accent"]),
        add_cyl("CamCoreR", 0.010, 0.022, (0.220, 0.275, 0.038), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["accent"]),
        add_cyl("BowStringL", 0.004, 0.30, (0.115, -0.140, 0.052), rot=(62.0, 0.0, 0.0), segs=6, mat=pal["accent"]),
        add_cyl("BowStringR", 0.004, 0.30, (0.115, 0.140, 0.052), rot=(-62.0, 0.0, 0.0), segs=6, mat=pal["accent"]),
        add_cyl("BoltShaft", 0.007, 0.42, (0.22, 0.0, 0.070), mat=pal["titanium"], segs=10),
        add_cyl("BoltHead", 0.016, 0.055, (0.455, 0.0, 0.070), mat=pal["accent"], segs=8, radius2=0.002),
        add_box("BoltRetainClip", (0.078, 0.014, 0.006), (0.08, 0.0, 0.084), rot=(0.0, 8.0, 0.0), mat=pal["titanium"], bevel=0.001),
        add_tube_ring("FootStirrup", 0.058, 0.048, 0.012, (0.405, 0.0, 0.020), rot=(0.0, 0.0, 0.0), segs=14, mat=pal["titanium"]),
        # L3 & L4: Optic Bridge + Red Dot Scope + Rings + Turrets + Glow Strips
        add_box("ScopeBridge", (0.16, 0.030, 0.016), (-0.05, 0.0, 0.098), mat=pal["gunmetal"], bevel=0.002),
        add_box("BridgePostF", (0.022, 0.028, 0.036), (0.015, 0.0, 0.078), mat=pal["gunmetal"], bevel=0.002),
        add_box("BridgePostR", (0.022, 0.028, 0.036), (-0.115, 0.0, 0.078), mat=pal["gunmetal"], bevel=0.002),
        add_cyl("CompactScope", 0.019, 0.13, (-0.04, 0.0, 0.124), mat=pal["slate"], segs=14),
        add_tube_ring("ScopeRingF", 0.023, 0.019, 0.012, (-0.005, 0.0, 0.124), segs=12, mat=pal["titanium"]),
        add_tube_ring("ScopeRingR", 0.023, 0.019, 0.012, (-0.075, 0.0, 0.124), segs=12, mat=pal["titanium"]),
        add_cyl("ScopeTurret", 0.006, 0.010, (-0.04, 0.0, 0.146), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["gunmetal"]),
        add_cyl("ScopeLens", 0.016, 0.008, (0.026, 0.0, 0.124), mat=pal["optic"], segs=12),
        add_cyl("ScopeOcular", 0.016, 0.008, (-0.106, 0.0, 0.124), mat=pal["glass"], segs=12),
        add_box("RailAccent", (0.34, 0.052, 0.010), (0.09, 0.0, 0.036), mat=pal["accent"], bevel=0.0015),
    ]
    parts.extend(add_picatinny_rail("XbowRail", -0.12, 0.02, 0.106, 0.022, pal["titanium"], count=5))
    parts.extend(add_vent_row("XbowVent", 0.04, 0.24, 0.025, 0.018, 4, (0.028, 0.004, 0.010), pal["slate_dark"]))
    parts.extend(add_bolt_pair("XbowPin", -0.06, 0.025, 0.016, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "bolt_xbow")


def build_hybrid_edge():
    """19. Hybrid-Edge — Tactical Carbine with Integrated Full-Length Underbarrel Plasma Bayonet."""
    pal = create_palette((255, 152, 32))
    bayonet_spine = [
        (0.10, -0.006, -0.036, 0.010, 0.008),
        (0.38, -0.008, -0.044, 0.009, 0.007),
        (0.62, -0.004, -0.038, 0.007, 0.005),
        (0.76, 0.010, -0.010, 0.003, 0.002),
    ]
    bayonet_edge = [
        (0.11, -0.034, -0.054, 0.006, 0.0015),
        (0.38, -0.042, -0.064, 0.006, 0.0015),
        (0.61, -0.036, -0.052, 0.005, 0.0012),
        (0.768, -0.008, -0.012, 0.002, 0.001),
    ]
    parts: list[bpy.types.Object] = [
        add_box("Receiver", (0.34, 0.056, 0.082), (-0.01, 0.0, 0.036), mat=pal["slate"], bevel=0.006),
        add_box("TopShroud", (0.44, 0.048, 0.032), (0.08, 0.0, 0.086), mat=pal["ivory"], bevel=0.005),
        add_cyl("Barrel", 0.015, 0.34, (0.38, 0.0, 0.052), mat=pal["titanium"], segs=14),
        add_cyl("MuzzleBrake", 0.021, 0.058, (0.565, 0.0, 0.052), mat=pal["gunmetal"], segs=12),
        # Integrated Full-Length Energy Bayonet Blade beneath barrel
        add_box("BladeHousing", (0.14, 0.040, 0.054), (0.16, 0.0, -0.010), mat=pal["gunmetal"], bevel=0.004),
        add_swept_ribbon("BayonetSpine", bayonet_spine, pal["slate"]),
        add_swept_ribbon("BayonetPlasmaEdge", bayonet_edge, pal["accent"], bevel_edge=True),
        add_box("BayonetClamp", (0.036, 0.036, 0.088), (0.42, 0.0, 0.018), mat=pal["titanium"], bevel=0.003),
        # Grip, Knuckle Guard, Trigger, Stock, Mag, Open Holo Sight + Wave-6 Charging Handle, Ejection Port & Bayonet Details
        add_box("Grip", (0.052, 0.038, 0.132), (-0.115, 0.0, -0.058), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.056, 0.040, 0.012), (-0.135, 0.0, -0.122), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("KnuckleGuard", (0.12, 0.022, 0.012), (-0.04, 0.0, -0.105), rot=(0.0, -14.0, 0.0), mat=pal["ivory"], bevel=0.002),
        add_box("KnuckleFrontPost", (0.012, 0.022, 0.072), (0.018, 0.0, -0.058), mat=pal["ivory"], bevel=0.002),
        add_box("Trigger", (0.009, 0.009, 0.030), (-0.048, 0.0, -0.024), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("Stock", (0.24, 0.042, 0.088), (-0.28, 0.0, 0.012), mat=pal["slate"], bevel=0.006),
        add_box("StockCheek", (0.14, 0.044, 0.018), (-0.27, 0.0, 0.058), mat=pal["ivory_mid"], bevel=0.003),
        add_tube_ring("HybSlingLoop", 0.012, 0.008, 0.008, (-0.345, -0.025, -0.018), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("ButtPad", (0.028, 0.044, 0.116), (-0.41, 0.0, 0.004), mat=pal["grip"], bevel=0.004),
        add_box("Mag", (0.064, 0.034, 0.110), (0.025, 0.0, -0.055), mat=pal["gunmetal"], bevel=0.003),
        add_box("MagFloorGlow", (0.068, 0.038, 0.014), (0.025, 0.0, -0.112), mat=pal["accent"], bevel=0.002),
        add_box("EjectPort", (0.058, 0.008, 0.022), (0.035, 0.029, 0.056), mat=pal["titanium"], bevel=0.0015),
        add_box("ChargeHandle", (0.014, 0.034, 0.012), (-0.035, 0.042, 0.056), mat=pal["titanium"], bevel=0.0015),
        add_box("MuzzlePortL", (0.014, 0.044, 0.010), (0.556, 0.0, 0.052), mat=pal["slate_dark"], bevel=0.001),
        add_box("MuzzlePortR", (0.014, 0.044, 0.010), (0.576, 0.0, 0.052), mat=pal["slate_dark"], bevel=0.001),
        add_box("BayonetFuller", (0.34, 0.018, 0.008), (0.36, 0.0, -0.024), mat=pal["accent"], bevel=0.001),
        add_box("FrontSightPost", (0.016, 0.010, 0.022), (0.285, 0.0, 0.112), mat=pal["accent"], bevel=0.0015),
        add_box("SideGlow", (0.28, 0.060, 0.011), (0.02, 0.0, 0.056), mat=pal["accent"], bevel=0.0015),
    ]
    parts.extend(add_open_reflex("HybReflex", (-0.01, 0.0, 0.112), pal, scale=1.0))
    parts.extend(add_picatinny_rail("HybRail", -0.11, 0.14, 0.106, 0.024, pal["titanium"], count=6))
    parts.extend(add_vent_row("HybShroudVent", 0.14, 0.27, 0.025, 0.086, 4, (0.020, 0.005, 0.010), pal["slate_dark"]))
    parts.extend(add_bolt_pair("HybBayoBolt", 0.42, 0.019, 0.018, 0.0055, pal["accent"]))
    parts.extend(add_bolt_pair("HybRecPin", -0.08, 0.029, 0.026, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "hybrid_edge")


def build_nova_rpg():
    """20. Nova-RPG — Kinetic Shoulder-Fired Plasma Launcher with Faceted Coral Warhead."""
    pal = create_palette((255, 84, 68))
    parts: list[bpy.types.Object] = [
        # L1: Main Cylindrical Launch Tube + Rear Flared Venturi Exhaust + Heat Shield
        add_cyl("LaunchTube", 0.042, 0.86, (-0.04, 0.0, 0.035), mat=pal["slate"], segs=16),
        add_cyl("HeatShield", 0.050, 0.34, (-0.06, 0.0, 0.035), mat=pal["ivory"], segs=16),
        add_cyl("RearVenturi", 0.042, 0.16, (-0.54, 0.0, 0.035), mat=pal["gunmetal"], segs=16, radius2=0.066),
        add_tube_ring("VenturiRim", 0.070, 0.058, 0.018, (-0.62, 0.0, 0.035), segs=16, mat=pal["titanium"]),
        add_tube_ring("FrontCollar", 0.054, 0.042, 0.036, (0.375, 0.0, 0.035), segs=16, mat=pal["titanium"]),
        # L2: Protruding Faceted Glowing Kinetic Plasma Warhead Nosecone
        add_cyl("WarheadNeck", 0.034, 0.09, (0.43, 0.0, 0.035), mat=pal["gunmetal"], segs=12),
        add_cyl("WarheadMid", 0.034, 0.10, (0.515, 0.0, 0.035), mat=pal["slate"], segs=12, radius2=0.068),
        add_cyl("WarheadCoreRing", 0.071, 0.028, (0.575, 0.0, 0.035), mat=pal["accent"], segs=12),
        add_cyl("WarheadCone", 0.068, 0.145, (0.655, 0.0, 0.035), mat=pal["ivory"], segs=12, radius2=0.014),
        add_cyl("WarheadTip", 0.015, 0.032, (0.738, 0.0, 0.035), mat=pal["accent"], segs=10, radius2=0.004),
        # Twin Pistol Grips + Triggers + Trigger Guards + Side Optical Rangefinder + Top Carry Bar + Sight Blades
        add_box("GripFront", (0.048, 0.036, 0.125), (0.12, 0.0, -0.058), rot=(0.0, 14.0, 0.0), mat=pal["grip"], bevel=0.005),
        add_box("GripRear", (0.048, 0.036, 0.125), (-0.10, 0.0, -0.058), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.005),
        add_box("GripCapFront", (0.052, 0.038, 0.012), (0.104, 0.0, -0.120), rot=(0.0, 14.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("GripCapRear", (0.052, 0.038, 0.012), (-0.120, 0.0, -0.120), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("TriggerGuardFrontBot", (0.064, 0.018, 0.009), (0.174, 0.0, -0.052), mat=pal["slate"], bevel=0.0015),
        add_box("TriggerGuardFrontPost", (0.010, 0.018, 0.042), (0.204, 0.0, -0.032), mat=pal["slate"], bevel=0.0015),
        add_box("TriggerFront", (0.009, 0.009, 0.028), (0.162, 0.0, -0.032), rot=(0.0, -16.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("TriggerGuardRearBot", (0.064, 0.018, 0.009), (-0.042, 0.0, -0.052), mat=pal["slate"], bevel=0.0015),
        add_box("TriggerGuardRearPost", (0.010, 0.018, 0.042), (-0.012, 0.0, -0.032), mat=pal["slate"], bevel=0.0015),
        add_box("TriggerRail", (0.28, 0.034, 0.026), (0.01, 0.0, -0.012), mat=pal["gunmetal"], bevel=0.003),
        add_box("OpticMount", (0.06, 0.056, 0.032), (0.08, -0.052, 0.056), mat=pal["titanium"], bevel=0.002),
        add_cyl("SideOptic", 0.020, 0.12, (0.08, -0.075, 0.072), mat=pal["slate"], segs=12),
        add_tube_ring("SideOpticRingF", 0.024, 0.020, 0.012, (0.112, -0.075, 0.072), segs=12, mat=pal["titanium"]),
        add_tube_ring("SideOpticRingR", 0.024, 0.020, 0.012, (0.048, -0.075, 0.072), segs=12, mat=pal["titanium"]),
        add_cyl("SideOpticTurret", 0.006, 0.010, (0.08, -0.075, 0.095), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["gunmetal"]),
        add_cyl("SideOpticLens", 0.017, 0.008, (0.142, -0.075, 0.072), mat=pal["optic"], segs=12),
        add_cyl("SideOpticOcular", 0.016, 0.008, (0.018, -0.075, 0.072), mat=pal["glass"], segs=12),
        add_box("TopHandle", (0.24, 0.024, 0.018), (0.02, 0.0, 0.118), mat=pal["gunmetal"], bevel=0.002),
        add_box("HandlePostF", (0.024, 0.024, 0.045), (0.12, 0.0, 0.095), mat=pal["gunmetal"], bevel=0.002),
        add_box("HandlePostR", (0.024, 0.024, 0.045), (-0.08, 0.0, 0.095), mat=pal["gunmetal"], bevel=0.002),
        add_box("FrontFlipSight", (0.014, 0.010, 0.028), (0.375, 0.0, 0.102), mat=pal["accent"], bevel=0.0015),
        add_tube_ring("TubeAccent1", 0.053, 0.048, 0.014, (0.07, 0.0, 0.035), segs=16, mat=pal["accent"]),
        add_tube_ring("TubeAccent2", 0.053, 0.048, 0.014, (-0.19, 0.0, 0.035), segs=16, mat=pal["accent"]),
        add_tube_ring("RPGSlingF", 0.013, 0.009, 0.008, (0.255, -0.046, 0.012), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_tube_ring("RPGSlingR", 0.013, 0.009, 0.008, (-0.325, -0.046, 0.012), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
    ]
    # 4 Warhead Stabilizing Fins welded solidly to WarheadNeck + Heatshield Vent Row
    for i in range(4):
        ang = math.radians(i * 90.0 + 45.0)
        parts.append(add_box(f"WarheadFin_{i}", (0.058, 0.008, 0.034), (0.435, math.cos(ang) * 0.044, 0.035 + math.sin(ang) * 0.044), rot=(math.degrees(ang), 0.0, 0.0), mat=pal["titanium"], bevel=0.0015))
    parts.extend(add_vent_row("RPGShieldVent", -0.15, 0.03, 0.050, 0.056, 4, (0.026, 0.006, 0.010), pal["slate_dark"]))
    return finalize_and_export(parts, "nova_rpg")


def build_lynx_smg():
    """21. Lynx-SMG — Hyper-Agile CQB PDW/SMG (Wildcat Equivalent) with Angled Mag & Wire Stock."""
    pal = create_palette((255, 200, 32))
    parts: list[bpy.types.Object] = [
        add_box("UpperRec", (0.34, 0.050, 0.068), (0.02, 0.0, 0.042), mat=pal["slate"], bevel=0.006),
        add_box("TopCap", (0.32, 0.042, 0.024), (0.02, 0.0, 0.084), mat=pal["ivory"], bevel=0.004),
        add_box("LowerHousing", (0.22, 0.044, 0.044), (0.06, 0.0, -0.008), mat=pal["gunmetal"], bevel=0.004),
        add_cyl("Barrel", 0.013, 0.14, (0.24, 0.0, 0.042), mat=pal["titanium"], segs=12),
        add_cyl("SuppressorTip", 0.020, 0.085, (0.32, 0.0, 0.042), mat=pal["slate"], segs=12),
        add_tube_ring("MuzzleAccent", 0.021, 0.015, 0.012, (0.362, 0.0, 0.042), segs=12, mat=pal["accent"]),
        add_box("PistolGrip", (0.048, 0.036, 0.125), (-0.085, 0.0, -0.058), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.005),
        add_box("GripBaseCap", (0.052, 0.038, 0.012), (-0.105, 0.0, -0.120), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("CantedMag", (0.042, 0.028, 0.175), (0.065, 0.0, -0.102), rot=(0.0, -16.0, 0.0), mat=pal["slate"], bevel=0.003),
        add_box("MagWindowGlow", (0.012, 0.031, 0.082), (0.068, 0.0, -0.108), rot=(0.0, -16.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("MagFloor", (0.048, 0.032, 0.018), (0.088, 0.0, -0.186), rot=(0.0, -16.0, 0.0), mat=pal["accent"], bevel=0.002),
        add_box("VertForegrip", (0.032, 0.030, 0.095), (0.155, 0.0, -0.065), mat=pal["grip"], bevel=0.004),
        add_box("ForegripStop", (0.038, 0.034, 0.012), (0.155, 0.0, -0.114), mat=pal["accent"], bevel=0.002),
        add_box("TriggerGuard", (0.072, 0.018, 0.009), (-0.015, 0.0, -0.048), mat=pal["slate"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.042), (0.020, 0.0, -0.028), mat=pal["slate"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.028, 0.0, -0.028), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("EjectPort", (0.056, 0.008, 0.022), (0.042, 0.026, 0.052), mat=pal["titanium"], bevel=0.0015),
        add_box("ChargeHandle", (0.014, 0.032, 0.012), (0.105, -0.036, 0.060), mat=pal["titanium"], bevel=0.0015),
        add_box("StockHingeBlock", (0.026, 0.044, 0.064), (-0.156, 0.0, 0.036), mat=pal["gunmetal"], bevel=0.003),
        # Telescoping Wire PDW Stock
        add_cyl("WireTop", 0.006, 0.20, (-0.23, 0.0, 0.056), mat=pal["titanium"], segs=8),
        add_cyl("WireBot", 0.006, 0.20, (-0.23, 0.0, 0.018), mat=pal["titanium"], segs=8),
        add_box("WirePad", (0.024, 0.038, 0.095), (-0.335, 0.0, 0.034), mat=pal["grip"], bevel=0.004),
        add_tube_ring("LynxSling", 0.011, 0.007, 0.007, (-0.160, -0.026, 0.012), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("GlowBand", (0.24, 0.054, 0.010), (0.02, 0.0, 0.050), mat=pal["accent"], bevel=0.0015),
    ]
    parts.extend(add_open_reflex("LynxReflex", (0.015, 0.0, 0.106), pal, scale=0.88))
    parts.extend(add_picatinny_rail("LynxRail", -0.10, 0.14, 0.100, 0.022, pal["titanium"], count=6))
    parts.extend(add_vent_row("LynxVent", 0.06, 0.16, 0.026, 0.028, 3, (0.020, 0.005, 0.010), pal["slate_dark"]))
    parts.extend(add_vent_row("LynxSuppVent", 0.295, 0.340, 0.019, 0.042, 3, (0.010, 0.004, 0.008), pal["slate_dark"]))
    parts.extend(add_bolt_pair("LynxRecPin", -0.075, 0.026, 0.032, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "lynx_smg")


def build_prism_rifle():
    """22. Prism-Rifle — Infinite-Ammo Photonic Ricochet Energy Rifle with Open Crystal Core."""
    pal = create_palette((0, 229, 255))
    parts: list[bpy.types.Object] = [
        add_box("RearReceiver", (0.28, 0.054, 0.088), (-0.09, 0.0, 0.024), mat=pal["slate"], bevel=0.006),
        add_box("UpperArch", (0.58, 0.042, 0.024), (0.14, 0.0, 0.082), mat=pal["ivory"], bevel=0.004),
        add_box("LowerSpine", (0.56, 0.044, 0.026), (0.15, 0.0, -0.016), mat=pal["slate"], bevel=0.004),
        # Open Photonic Chamber with Central Beam Rail + 3 Glowing Prism Emitter Cores (0 floating!)
        add_cyl("CoreBeamRail", 0.011, 0.39, (0.22, 0.0, 0.034), mat=pal["titanium"], segs=10),
        add_cyl("EmitterCore1", 0.022, 0.075, (0.10, 0.0, 0.034), mat=pal["accent"], segs=6),
        add_cyl("EmitterCore2", 0.022, 0.075, (0.22, 0.0, 0.034), mat=pal["optic"], segs=6),
        add_cyl("EmitterCore3", 0.022, 0.075, (0.34, 0.0, 0.034), mat=pal["accent"], segs=6),
        add_tube_ring("CoreRing1", 0.028, 0.022, 0.010, (0.10, 0.0, 0.034), segs=12, mat=pal["titanium"]),
        add_tube_ring("CoreRing2", 0.028, 0.022, 0.010, (0.22, 0.0, 0.034), segs=12, mat=pal["titanium"]),
        add_tube_ring("CoreRing3", 0.028, 0.022, 0.010, (0.34, 0.0, 0.034), segs=12, mat=pal["titanium"]),
        add_cyl("FocusBarrel", 0.018, 0.16, (0.50, 0.0, 0.034), mat=pal["titanium"], segs=12),
        add_tube_ring("PrismMuzzle", 0.030, 0.020, 0.022, (0.585, 0.0, 0.034), segs=8, mat=pal["accent"]),
        add_box("ChamberStrut1", (0.024, 0.052, 0.102), (0.16, 0.0, 0.034), mat=pal["titanium"], bevel=0.002),
        add_box("ChamberStrut2", (0.024, 0.052, 0.102), (0.28, 0.0, 0.034), mat=pal["titanium"], bevel=0.002),
        add_box("ChamberStrut3", (0.024, 0.052, 0.102), (0.41, 0.0, 0.034), mat=pal["ivory"], bevel=0.003),
        # Skeletal Energy Stock + Grip + Trigger + Open Holo Optic + Conduits
        add_box("Grip", (0.048, 0.036, 0.130), (-0.12, 0.0, -0.068), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.052, 0.038, 0.012), (-0.140, 0.0, -0.132), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("TriggerGuard", (0.074, 0.018, 0.009), (-0.050, 0.0, -0.058), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.042), (-0.014, 0.0, -0.038), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.062, 0.0, -0.036), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("StockTop", (0.24, 0.036, 0.028), (-0.31, 0.0, 0.046), mat=pal["ivory"], bevel=0.004),
        add_box("StockCheek", (0.14, 0.040, 0.014), (-0.31, 0.0, 0.064), mat=pal["grip"], bevel=0.003),
        add_box("StockBot", (0.24, 0.026, 0.022), (-0.30, 0.0, -0.018), rot=(0.0, -10.0, 0.0), mat=pal["slate"], bevel=0.003),
        add_box("ButtPad", (0.030, 0.042, 0.122), (-0.43, 0.0, 0.006), mat=pal["grip"], bevel=0.005),
        add_box("UpperConduit", (0.46, 0.046, 0.008), (0.18, 0.0, 0.084), mat=pal["accent"], bevel=0.001),
        add_box("LowerConduit", (0.42, 0.048, 0.008), (0.18, 0.0, -0.016), mat=pal["accent"], bevel=0.001),
        add_tube_ring("PrismSling", 0.012, 0.008, 0.008, (-0.385, -0.024, -0.032), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
    ]
    parts.extend(add_picatinny_rail("PrismRail", -0.14, 0.08, 0.098, 0.024, pal["titanium"], count=6))
    parts.extend(add_open_reflex("PrismOptic", (-0.04, 0.0, 0.106), pal, scale=1.05))
    parts.extend(add_vent_row("PrismRecVent", -0.18, -0.04, 0.028, 0.036, 4, (0.022, 0.005, 0.010), pal["slate_dark"]))
    parts.extend(add_bolt_pair("PrismPin", -0.10, 0.028, 0.004, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "prism_rifle")


def build_solar_stream():
    """23. Solar-Stream — VNG-Safe Holo-Thermal Plasma Stream Projector with Pressurized Cell Tank."""
    pal = create_palette((255, 152, 32))
    parts: list[bpy.types.Object] = [
        add_box("Chassis", (0.42, 0.072, 0.092), (-0.02, 0.0, 0.044), mat=pal["slate"], bevel=0.006),
        add_box("UpperCowling", (0.38, 0.064, 0.036), (-0.01, 0.0, 0.100), mat=pal["ivory"], bevel=0.005),
        # Pressurized Glowing Solar-Amber Fuel Cell slung cleanly under chassis
        add_cyl("ThermalTank", 0.042, 0.28, (0.08, 0.0, -0.042), mat=pal["accent"], segs=16),
        add_cyl("TankCapF", 0.045, 0.026, (0.225, 0.0, -0.042), mat=pal["gunmetal"], segs=14),
        add_cyl("TankCapR", 0.045, 0.026, (-0.065, 0.0, -0.042), mat=pal["gunmetal"], segs=14),
        add_tube_ring("TankClamp1", 0.047, 0.041, 0.016, (0.02, 0.0, -0.042), segs=14, mat=pal["titanium"]),
        add_tube_ring("TankClamp2", 0.047, 0.041, 0.016, (0.14, 0.0, -0.042), segs=14, mat=pal["titanium"]),
        add_box("TankCradle1", (0.020, 0.044, 0.032), (0.02, 0.0, -0.002), mat=pal["gunmetal"], bevel=0.002),
        add_box("TankCradle2", (0.020, 0.044, 0.032), (0.14, 0.0, -0.002), mat=pal["gunmetal"], bevel=0.002),
        add_cyl("FuelPipeL", 0.008, 0.14, (-0.068, -0.042, 0.002), rot=(0.0, 26.0, 0.0), segs=8, mat=pal["titanium"]),
        add_cyl("FuelPipeR", 0.008, 0.14, (-0.068, 0.042, 0.002), rot=(0.0, 26.0, 0.0), segs=8, mat=pal["titanium"]),
        add_cyl("PressureGauge", 0.018, 0.014, (-0.085, -0.038, 0.056), rot=(90.0, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_cyl("GaugeFace", 0.013, 0.006, (-0.085, -0.045, 0.056), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["accent"]),
        # Heat-Exchanger Barrel + Flared Emitter Nozzle + Pilot Igniter Prong + Welded Igniter Bracket
        add_cyl("HeatBarrel", 0.026, 0.34, (0.34, 0.0, 0.048), mat=pal["titanium"], segs=14),
        add_cyl("NozzleCone", 0.032, 0.095, (0.535, 0.0, 0.048), mat=pal["slate"], segs=14, radius2=0.044),
        add_tube_ring("NozzleGlow", 0.046, 0.036, 0.016, (0.585, 0.0, 0.048), segs=14, mat=pal["accent"]),
        add_box("PilotBracket", (0.022, 0.018, 0.052), (0.538, 0.0, 0.016), mat=pal["gunmetal"], bevel=0.002),
        add_box("PilotArm", (0.075, 0.012, 0.012), (0.57, 0.0, -0.002), mat=pal["titanium"], bevel=0.0015),
        add_sphere("PilotOrb", 0.014, (0.612, 0.0, 0.008), segs=10, rings=8, mat=pal["accent"]),
        # Rear Grip + Trigger + Guard + Overhead Carry/Control Handle + Sight Blade
        add_box("RearGrip", (0.052, 0.040, 0.132), (-0.16, 0.0, -0.055), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.056, 0.042, 0.012), (-0.180, 0.0, -0.118), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("TriggerGuard", (0.076, 0.020, 0.009), (-0.096, 0.0, -0.048), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.020, 0.044), (-0.058, 0.0, -0.028), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.110, 0.0, -0.026), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("TopLoopBar", (0.22, 0.028, 0.018), (0.04, 0.0, 0.155), mat=pal["gunmetal"], bevel=0.003),
        add_box("TopLoopGrip", (0.14, 0.032, 0.022), (0.04, 0.0, 0.155), mat=pal["grip"], bevel=0.003),
        add_box("LoopPostF", (0.024, 0.028, 0.044), (0.14, 0.0, 0.132), mat=pal["gunmetal"], bevel=0.002),
        add_box("LoopPostR", (0.024, 0.028, 0.044), (-0.06, 0.0, 0.132), mat=pal["gunmetal"], bevel=0.002),
        add_box("FrontSightBlade", (0.018, 0.010, 0.024), (0.14, 0.0, 0.172), mat=pal["accent"], bevel=0.0015),
        add_box("StockPad", (0.032, 0.056, 0.128), (-0.25, 0.0, 0.025), mat=pal["grip"], bevel=0.005),
        add_tube_ring("SolarSling", 0.013, 0.009, 0.008, (-0.21, -0.036, 0.008), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
    ]
    for i in range(4):
        parts.append(add_tube_ring(f"CoolFin_{i}", 0.036, 0.026, 0.010, (0.24 + i * 0.055, 0.0, 0.048), segs=12, mat=pal["gunmetal"]))
    parts.extend(add_vent_row("SolarChassisVent", -0.04, 0.13, 0.037, 0.054, 4, (0.026, 0.005, 0.012), pal["slate_dark"]))
    parts.extend(add_bolt_pair("SolarBolt", 0.14, 0.038, 0.022, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "solar_stream")


def build_arc_launcher():
    """24. Arc-Launcher — 6-Drum Revolving Grenade Launcher with Wide Bore & Ladder Sight."""
    pal = create_palette((255, 152, 32))
    parts: list[bpy.types.Object] = [
        # L1: Iconic 6-Chamber Rotating Drum Cylinder + Central Axle Spindle + Front/Rear Receiver Bulkheads
        add_cyl("DrumCore", 0.072, 0.145, (0.02, 0.0, 0.012), mat=pal["slate"], segs=18),
        add_cyl("DrumCenterAxle", 0.016, 0.24, (0.02, 0.0, 0.012), mat=pal["titanium"], segs=10),
        add_box("FrontBulkhead", (0.045, 0.074, 0.120), (0.112, 0.0, 0.024), mat=pal["ivory"], bevel=0.005),
        add_box("RearBulkhead", (0.068, 0.074, 0.124), (-0.085, 0.0, 0.024), mat=pal["slate"], bevel=0.005),
        add_box("TopBridge", (0.23, 0.044, 0.022), (0.02, 0.0, 0.094), mat=pal["ivory"], bevel=0.003),
        add_box("CraneLatch", (0.032, 0.010, 0.022), (-0.065, -0.039, 0.046), mat=pal["titanium"], bevel=0.0015),
        # L2: Wide-Bore Launcher Barrel + Vertical Foregrip + Stock + Grip + Trigger + Ladder Sight
        add_cyl("LauncherBarrel", 0.032, 0.29, (0.275, 0.0, 0.042), mat=pal["titanium"], segs=16),
        add_tube_ring("BarrelMuzzle", 0.038, 0.026, 0.024, (0.422, 0.0, 0.042), segs=16, mat=pal["accent"]),
        add_tube_ring("BarrelCollar", 0.038, 0.032, 0.018, (0.235, 0.0, 0.042), segs=14, mat=pal["gunmetal"]),
        add_box("UnderRail", (0.22, 0.036, 0.022), (0.24, 0.0, 0.002), mat=pal["gunmetal"], bevel=0.002),
        add_box("Foregrip", (0.036, 0.034, 0.105), (0.27, 0.0, -0.056), mat=pal["grip"], bevel=0.004),
        add_box("ForegripCap", (0.040, 0.038, 0.012), (0.27, 0.0, -0.110), mat=pal["accent"], bevel=0.002),
        add_box("PistolGrip", (0.050, 0.038, 0.130), (-0.118, 0.0, -0.066), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.054, 0.040, 0.012), (-0.138, 0.0, -0.130), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("TriggerGuard", (0.072, 0.020, 0.009), (-0.056, 0.0, -0.058), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.020, 0.044), (-0.020, 0.0, -0.038), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.068, 0.0, -0.036), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("StockTube", (0.22, 0.036, 0.036), (-0.23, 0.0, 0.042), mat=pal["gunmetal"], bevel=0.004),
        add_box("StockCheek", (0.14, 0.042, 0.016), (-0.23, 0.0, 0.066), mat=pal["ivory_mid"], bevel=0.003),
        add_box("ButtPad", (0.032, 0.046, 0.124), (-0.348, 0.0, 0.015), mat=pal["grip"], bevel=0.005),
        add_tube_ring("ArcSling", 0.012, 0.008, 0.008, (-0.310, -0.026, -0.018), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("RearApertureBase", (0.026, 0.028, 0.024), (-0.082, 0.0, 0.118), mat=pal["slate"], bevel=0.002),
        add_box("LadderSightL", (0.012, 0.006, 0.064), (0.11, -0.016, 0.132), mat=pal["titanium"], bevel=0.001),
        add_box("LadderSightR", (0.012, 0.006, 0.064), (0.11, 0.016, 0.132), mat=pal["titanium"], bevel=0.001),
        add_box("LadderRung", (0.010, 0.034, 0.008), (0.11, 0.0, 0.150), mat=pal["accent"], bevel=0.001),
        add_box("LadderRungLow", (0.010, 0.034, 0.006), (0.11, 0.0, 0.128), mat=pal["gunmetal"], bevel=0.001),
    ]
    # 6 Individual Glowing Orb Chambers seated visibly inside the drum!
    for i in range(6):
        ang = math.radians(i * 60.0 + 30.0)
        cy = math.cos(ang) * 0.046
        cz = 0.012 + math.sin(ang) * 0.046
        parts.append(add_cyl(f"DrumOrb_{i}", 0.020, 0.152, (0.02, cy, cz), mat=pal["accent"], segs=10))
    parts.extend(add_picatinny_rail("ArcTopRail", -0.06, 0.09, 0.107, 0.024, pal["titanium"], count=5))
    parts.extend(add_vent_row("ArcBarrelVent", 0.27, 0.37, 0.031, 0.042, 3, (0.022, 0.005, 0.012), pal["slate_dark"]))
    parts.extend(add_bolt_pair("ArcBulkheadPin", -0.085, 0.038, 0.038, 0.0055, pal["titanium"]))
    return finalize_and_export(parts, "arc_launcher")


def build_titan_gatling():
    """25. Titan-Gatling — Heavy 6-Barrel Rotary Minigun with Chainsaw Handle & Ammo Drum."""
    pal = create_palette((255, 84, 68))
    parts: list[bpy.types.Object] = [
        # L1: Heavy Motor Housing + Armored Ammo Feed Chute + Under-Slung Rotary Ammo Drum (0 floating!)
        add_cyl("MotorHousing", 0.072, 0.30, (-0.10, 0.0, 0.025), mat=pal["slate"], segs=16),
        add_box("HousingArmor", (0.26, 0.118, 0.092), (-0.09, 0.0, 0.068), mat=pal["ivory"], bevel=0.006),
        add_box("MotorConduitL", (0.22, 0.010, 0.012), (-0.09, -0.062, 0.076), mat=pal["accent"], bevel=0.0015),
        add_box("MotorConduitR", (0.22, 0.010, 0.012), (-0.09, 0.062, 0.076), mat=pal["accent"], bevel=0.0015),
        add_cyl("AmmoDrum", 0.078, 0.18, (-0.08, 0.0, -0.105), rot=(90.0, 0.0, 0.0), segs=16, mat=pal["gunmetal"]),
        add_cyl("DrumHub", 0.034, 0.195, (-0.08, 0.0, -0.105), rot=(90.0, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_box("AmmoFeedChute", (0.095, 0.074, 0.082), (-0.08, 0.0, -0.036), mat=pal["slate"], bevel=0.004),
        add_box("ChuteRibF", (0.016, 0.080, 0.064), (-0.042, 0.0, -0.036), mat=pal["titanium"], bevel=0.002),
        add_box("ChuteRibR", (0.016, 0.080, 0.064), (-0.118, 0.0, -0.036), mat=pal["titanium"], bevel=0.002),
        add_box("EjectChuteR", (0.064, 0.024, 0.036), (-0.06, 0.072, 0.018), mat=pal["gunmetal"], bevel=0.002),
        # L2: Overhead Chainsaw Carry Handle (welded solidly into HousingArmor & ClampDisc1) + Rear Spade Trigger Grip
        add_box("CarryBar", (0.28, 0.026, 0.022), (0.03, 0.0, 0.182), mat=pal["grip"], bevel=0.004),
        add_box("CarryPostF", (0.024, 0.026, 0.128), (0.16, 0.0, 0.122), mat=pal["titanium"], bevel=0.002),
        add_box("CarryPostR", (0.024, 0.026, 0.088), (-0.10, 0.0, 0.142), mat=pal["titanium"], bevel=0.002),
        add_tube_ring("CarrySightRing", 0.018, 0.013, 0.014, (0.16, 0.0, 0.208), segs=12, mat=pal["accent"]),
        add_box("RearHandle", (0.044, 0.040, 0.135), (-0.29, 0.0, 0.025), mat=pal["grip"], bevel=0.005),
        add_box("SpadeTrigger", (0.014, 0.022, 0.056), (-0.262, 0.0, 0.025), mat=pal["accent"], bevel=0.002),
        add_box("SpadeThumbBar", (0.022, 0.056, 0.012), (-0.286, 0.0, 0.098), mat=pal["titanium"], bevel=0.0015),
        add_box("HandleBracketTop", (0.075, 0.034, 0.020), (-0.255, 0.0, 0.084), mat=pal["gunmetal"], bevel=0.002),
        add_box("HandleBracketBot", (0.075, 0.034, 0.020), (-0.255, 0.0, -0.034), mat=pal["gunmetal"], bevel=0.002),
        # 3 Rotary Barrel Clamp Discs + Housing Collar Ring + Motor Rear Cap
        add_cyl("MotorRearCap", 0.058, 0.022, (-0.254, 0.0, 0.025), mat=pal["titanium"], segs=14),
        add_tube_ring("HousingFrontCollar", 0.076, 0.062, 0.022, (0.054, 0.0, 0.025), segs=16, mat=pal["titanium"]),
        add_cyl("ClampDisc1", 0.058, 0.024, (0.16, 0.0, 0.025), mat=pal["gunmetal"], segs=14),
        add_cyl("ClampDisc2", 0.058, 0.024, (0.38, 0.0, 0.025), mat=pal["ivory"], segs=14),
        add_cyl("ClampDisc3", 0.060, 0.028, (0.58, 0.0, 0.025), mat=pal["accent"], segs=14),
        add_cyl("CenterSpindle", 0.016, 0.62, (0.34, 0.0, 0.025), mat=pal["slate_dark"], segs=10),
    ]
    # 6 Individual Circularly Arranged Titanium Rotary Barrels + Muzzle Tips
    for i in range(6):
        ang = math.radians(i * 60.0)
        by = math.cos(ang) * 0.038
        bz = 0.025 + math.sin(ang) * 0.038
        parts.append(add_cyl(f"RotaryBarrel_{i}", 0.011, 0.62, (0.35, by, bz), mat=pal["titanium"], segs=8))
        parts.append(add_cyl(f"RotaryTip_{i}", 0.013, 0.026, (0.658, by, bz), mat=pal["gunmetal"], segs=8))
    parts.extend(add_vent_row("TitanMotorVent", -0.18, 0.00, 0.060, 0.050, 4, (0.026, 0.006, 0.012), pal["slate_dark"]))
    parts.extend(add_bolt_pair("TitanDrumBolt", -0.08, 0.042, -0.036, 0.006, pal["titanium"]))
    return finalize_and_export(parts, "titan_gatling")


def build_chroma_marker():
    """26. Chroma-Marker — Competitive Speedball Paintball Marker with Top Loader Hopper & HPA Tank."""
    pal = create_palette((54, 242, 154))
    parts: list[bpy.types.Object] = [
        # L1: Sleek Speedball Marker Tube + Lower Regulator Frame
        add_cyl("UpperTube", 0.022, 0.28, (0.02, 0.0, 0.048), mat=pal["slate"], segs=14),
        add_box("MarkerBody", (0.24, 0.038, 0.046), (0.00, 0.0, 0.016), mat=pal["ivory"], bevel=0.005),
        add_cyl("SpeedBarrel", 0.014, 0.34, (0.32, 0.0, 0.048), mat=pal["titanium"], segs=14),
        add_tube_ring("BarrelTip", 0.017, 0.012, 0.018, (0.49, 0.0, 0.048), segs=12, mat=pal["accent"]),
        # L2: Iconic Angled Top-Mounted Spherical Chroma-Gel Hopper Loader + Feedneck + Clamping Collar + Lid
        add_cyl("Feedneck", 0.018, 0.060, (0.08, 0.0, 0.088), rot=(0.0, -14.0, 0.0), segs=12, mat=pal["accent"]),
        add_tube_ring("FeedneckClamp", 0.023, 0.017, 0.014, (0.085, 0.0, 0.072), rot=(0.0, -14.0, 0.0), segs=12, mat=pal["titanium"]),
        add_sphere("HopperPod", 0.072, (0.055, 0.0, 0.165), segs=16, rings=10, mat=pal["slate"]),
        add_box("HopperNose", (0.095, 0.092, 0.078), (0.105, 0.0, 0.158), rot=(0.0, 12.0, 0.0), mat=pal["ivory"], bevel=0.008),
        add_box("HopperAccent", (0.115, 0.110, 0.014), (0.065, 0.0, 0.168), mat=pal["accent"], bevel=0.002),
        add_cyl("HopperLid", 0.036, 0.012, (0.030, 0.0, 0.232), rot=(0.0, -12.0, 0.0), segs=12, mat=pal["gunmetal"]),
        add_box("HopperLidHinge", (0.018, 0.024, 0.014), (-0.002, 0.0, 0.224), mat=pal["titanium"], bevel=0.002),
        add_box("HopperWindowL", (0.056, 0.008, 0.026), (0.068, -0.058, 0.180), mat=pal["optic"], bevel=0.0015),
        add_box("HopperWindowR", (0.056, 0.008, 0.026), (0.068, 0.058, 0.180), mat=pal["optic"], bevel=0.0015),
        # Rear HPA Compressed Air Tank Stock + Dual Grips + Double Trigger + Macroline Hose + Pressure Gauge
        add_box("PistolGrip", (0.046, 0.034, 0.125), (-0.075, 0.0, -0.056), rot=(0.0, 16.0, 0.0), mat=pal["grip"], bevel=0.005),
        add_box("TriggerGuard", (0.088, 0.018, 0.009), (-0.002, 0.0, -0.068), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.064), (0.042, 0.0, -0.038), mat=pal["gunmetal"], bevel=0.0015),
        add_box("DoubleTrigger", (0.010, 0.010, 0.052), (-0.020, 0.0, -0.036), rot=(0.0, -16.0, 0.0), mat=pal["accent"], bevel=0.0015),
        add_cyl("ForeRegulator", 0.016, 0.115, (0.105, 0.0, -0.052), rot=(0.0, -12.0, 0.0), segs=12, mat=pal["gunmetal"]),
        add_tube_ring("RegRing", 0.020, 0.016, 0.014, (0.100, 0.0, -0.026), rot=(0.0, -12.0, 0.0), segs=12, mat=pal["accent"]),
        add_cyl("MacroHose", 0.0055, 0.095, (0.070, 0.0, -0.108), rot=(0.0, 82.0, 0.0), segs=8, mat=pal["accent"]),
        add_box("BottomASA", (0.17, 0.028, 0.018), (0.00, 0.0, -0.114), mat=pal["titanium"], bevel=0.002),
        add_cyl("HPATank", 0.046, 0.22, (-0.23, 0.0, -0.098), mat=pal["slate"], segs=14),
        add_tube_ring("HPAGripBand", 0.049, 0.044, 0.028, (-0.25, 0.0, -0.098), segs=14, mat=pal["accent"]),
        add_sphere("HPAButt", 0.046, (-0.34, 0.0, -0.098), segs=14, rings=10, mat=pal["grip"]),
        add_cyl("HPANeck", 0.020, 0.055, (-0.10, 0.0, -0.106), mat=pal["titanium"], segs=12),
        add_cyl("HPAGauge", 0.014, 0.012, (-0.10, -0.022, -0.098), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["accent"]),
        add_cyl("BoltRearCap", 0.018, 0.018, (-0.128, 0.0, 0.048), mat=pal["accent"], segs=12),
    ]
    parts.extend(add_vent_row("MarkerPort", 0.34, 0.44, 0.014, 0.048, 4, (0.014, 0.004, 0.007), pal["slate_dark"]))
    parts.extend(add_bolt_pair("MarkerBolt", -0.04, 0.020, 0.018, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "chroma_marker")


def build_vortex_pulse():
    """27. Vortex-Pulse — Gravity Distortion Energy Scattergun with Suspended Singularity Ring."""
    pal = create_palette((139, 92, 246))
    parts: list[bpy.types.Object] = [
        add_box("RearChassis", (0.30, 0.068, 0.102), (-0.08, 0.0, 0.022), mat=pal["slate"], bevel=0.007),
        add_box("UpperDeck", (0.46, 0.056, 0.032), (0.12, 0.0, 0.086), mat=pal["ivory"], bevel=0.005),
        add_box("LowerDeck", (0.46, 0.056, 0.032), (0.12, 0.0, -0.034), mat=pal["slate"], bevel=0.005),
        # Open Gravity Core Chamber + Welded Emitter Spindles anchoring SingularityOrb & OrbitRing (0 floating!)
        add_cyl("CoreSpindleV", 0.008, 0.118, (0.18, 0.0, 0.026), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
        add_cyl("CoreSpindleX", 0.008, 0.22, (0.14, 0.0, 0.026), segs=8, mat=pal["gunmetal"]),
        add_sphere("SingularityOrb", 0.034, (0.18, 0.0, 0.026), segs=14, rings=10, mat=pal["accent"]),
        add_tube_ring("OrbitRing", 0.054, 0.044, 0.012, (0.18, 0.0, 0.026), rot=(28.0, 58.0, 0.0), segs=16, mat=pal["titanium"]),
        add_cyl("RingAnchorT", 0.007, 0.042, (0.18, 0.0, 0.068), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["accent"]),
        add_cyl("RingAnchorB", 0.007, 0.042, (0.18, 0.0, -0.016), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["accent"]),
        add_box("MuzzleLipTop", (0.14, 0.072, 0.028), (0.40, 0.0, 0.076), rot=(0.0, -10.0, 0.0), mat=pal["ivory"], bevel=0.004),
        add_box("MuzzleLipBot", (0.14, 0.072, 0.028), (0.40, 0.0, -0.024), rot=(0.0, 10.0, 0.0), mat=pal["ivory"], bevel=0.004),
        add_box("MuzzleGlow", (0.04, 0.068, 0.076), (0.44, 0.0, 0.026), mat=pal["accent"], bevel=0.002),
        add_box("SidePylonL", (0.032, 0.016, 0.110), (0.31, -0.036, 0.026), mat=pal["gunmetal"], bevel=0.002),
        add_box("SidePylonR", (0.032, 0.016, 0.110), (0.31, 0.036, 0.026), mat=pal["gunmetal"], bevel=0.002),
        add_box("DeckConduitL", (0.34, 0.008, 0.010), (0.14, -0.032, 0.086), mat=pal["accent"], bevel=0.001),
        add_box("DeckConduitR", (0.34, 0.008, 0.010), (0.14, 0.032, 0.086), mat=pal["accent"], bevel=0.001),
        add_box("Grip", (0.052, 0.040, 0.132), (-0.12, 0.0, -0.068), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.056, 0.042, 0.012), (-0.140, 0.0, -0.132), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("TriggerGuard", (0.076, 0.020, 0.009), (-0.055, 0.0, -0.062), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.020, 0.044), (-0.018, 0.0, -0.042), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.068, 0.0, -0.040), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("Stock", (0.22, 0.048, 0.104), (-0.31, 0.0, 0.005), mat=pal["slate"], bevel=0.006),
        add_box("StockCheek", (0.14, 0.050, 0.016), (-0.30, 0.0, 0.060), mat=pal["ivory_mid"], bevel=0.003),
        add_box("ButtPad", (0.030, 0.050, 0.126), (-0.43, 0.0, 0.002), mat=pal["grip"], bevel=0.004),
        add_tube_ring("VortexSling", 0.012, 0.008, 0.008, (-0.375, -0.028, -0.026), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("BatteryPod", (0.11, 0.046, 0.082), (-0.01, 0.0, -0.072), mat=pal["accent"], bevel=0.004),
        add_box("BatteryStrap", (0.022, 0.052, 0.088), (-0.01, 0.0, -0.072), mat=pal["titanium"], bevel=0.002),
    ]
    parts.extend(add_picatinny_rail("VortexRail", -0.14, 0.12, 0.106, 0.026, pal["titanium"], count=6))
    parts.extend(add_open_reflex("VortexSight", (-0.04, 0.0, 0.114), pal, scale=1.0))
    parts.extend(add_vent_row("VortexChassisVent", -0.18, -0.02, 0.036, 0.036, 4, (0.024, 0.005, 0.012), pal["slate_dark"]))
    parts.extend(add_bolt_pair("VortexPin", -0.10, 0.035, 0.006, 0.0055, pal["titanium"]))
    return finalize_and_export(parts, "vortex_pulse")


def build_cryo_carbine():
    """28. Cryo-Carbine — Permafrost Burst Carbine with Dual Frosted Cryo Coolant Tanks & Radiator Fins."""
    pal = create_palette((56, 189, 248))
    parts: list[bpy.types.Object] = [
        add_box("Receiver", (0.34, 0.056, 0.084), (0.0, 0.0, 0.024), mat=pal["ivory"], bevel=0.006),
        add_box("LowerCore", (0.32, 0.050, 0.042), (0.0, 0.0, -0.014), mat=pal["slate"], bevel=0.004),
        add_box("Shroud", (0.28, 0.052, 0.062), (0.29, 0.0, 0.030), mat=pal["ivory"], bevel=0.006),
        add_cyl("CryoBarrel", 0.016, 0.24, (0.49, 0.0, 0.034), mat=pal["titanium"], segs=14),
        add_cyl("FrostNozzle", 0.026, 0.068, (0.62, 0.0, 0.034), mat=pal["slate"], segs=12, radius2=0.034),
        add_tube_ring("FrostRing", 0.036, 0.028, 0.014, (0.654, 0.0, 0.034), segs=12, mat=pal["accent"]),
        # Twin Side-Mounted Glowing Cryo Coolant Canisters + Feeder Tubes into Receiver
        add_cyl("CryoTankL", 0.022, 0.22, (0.24, -0.042, 0.030), mat=pal["accent"], segs=12),
        add_cyl("CryoTankR", 0.022, 0.22, (0.24, 0.042, 0.030), mat=pal["accent"], segs=12),
        add_cyl("CryoFeederL", 0.009, 0.085, (0.11, -0.036, 0.030), rot=(0.0, 90.0, -14.0), segs=8, mat=pal["titanium"]),
        add_cyl("CryoFeederR", 0.009, 0.085, (0.11, 0.036, 0.030), rot=(0.0, 90.0, 14.0), segs=8, mat=pal["titanium"]),
        add_box("TankClampF", (0.024, 0.115, 0.046), (0.33, 0.0, 0.030), mat=pal["gunmetal"], bevel=0.002),
        add_box("TankClampR", (0.024, 0.115, 0.046), (0.15, 0.0, 0.030), mat=pal["gunmetal"], bevel=0.002),
        # Magazine, Grip, Trigger, Stock, Prism Scope + Rings + Turrets + Charging Handle
        add_box("CryoMag", (0.064, 0.034, 0.145), (0.09, 0.0, -0.088), rot=(0.0, -8.0, 0.0), mat=pal["slate"], bevel=0.004),
        add_box("MagFrostGlow", (0.020, 0.038, 0.082), (0.092, 0.0, -0.095), rot=(0.0, -8.0, 0.0), mat=pal["accent"], bevel=0.0015),
        add_box("MagFloorPlate", (0.070, 0.038, 0.014), (0.100, 0.0, -0.160), rot=(0.0, -8.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("Grip", (0.050, 0.038, 0.132), (-0.105, 0.0, -0.068), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.054, 0.040, 0.012), (-0.125, 0.0, -0.132), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("TriggerGuard", (0.078, 0.018, 0.009), (-0.038, 0.0, -0.058), mat=pal["slate"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.040), (0.002, 0.0, -0.038), mat=pal["slate"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.050, 0.0, -0.038), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("EjectPort", (0.056, 0.008, 0.022), (0.045, 0.029, 0.038), mat=pal["titanium"], bevel=0.0015),
        add_box("ChargeHandle", (0.014, 0.032, 0.012), (-0.035, 0.040, 0.042), mat=pal["titanium"], bevel=0.0015),
        add_box("Stock", (0.24, 0.042, 0.088), (-0.28, 0.0, 0.008), mat=pal["ivory"], bevel=0.006),
        add_box("StockCheek", (0.14, 0.044, 0.016), (-0.27, 0.0, 0.056), mat=pal["grip"], bevel=0.003),
        add_box("ButtPad", (0.030, 0.044, 0.118), (-0.41, 0.0, 0.002), mat=pal["grip"], bevel=0.004),
        add_tube_ring("CryoSling", 0.012, 0.008, 0.008, (-0.345, -0.025, -0.022), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("OpticMountF", (0.018, 0.026, 0.032), (0.036, 0.0, 0.084), mat=pal["titanium"], bevel=0.002),
        add_box("OpticMountR", (0.018, 0.026, 0.032), (-0.036, 0.0, 0.084), mat=pal["titanium"], bevel=0.002),
        add_cyl("CryoOptic", 0.022, 0.135, (0.00, 0.0, 0.106), mat=pal["slate"], segs=14),
        add_tube_ring("OpticRingF", 0.026, 0.022, 0.012, (0.036, 0.0, 0.106), segs=12, mat=pal["titanium"]),
        add_tube_ring("OpticRingR", 0.026, 0.022, 0.012, (-0.036, 0.0, 0.106), segs=12, mat=pal["titanium"]),
        add_cyl("OpticTurret", 0.007, 0.012, (0.00, 0.0, 0.130), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["gunmetal"]),
        add_cyl("OpticLens", 0.018, 0.008, (0.068, 0.0, 0.106), mat=pal["optic"], segs=12),
        add_cyl("OpticOcular", 0.016, 0.008, (-0.068, 0.0, 0.106), mat=pal["glass"], segs=12),
    ]
    for i in range(5):
        parts.append(add_box(f"RadiatorFin_{i}", (0.012, 0.044, 0.018), (0.18 + i * 0.048, 0.0, 0.070), mat=pal["titanium"], bevel=0.001))
    parts.extend(add_picatinny_rail("CryoRail", -0.14, 0.12, 0.070, 0.024, pal["titanium"], count=6))
    parts.extend(add_vent_row("CryoRecVent", -0.12, 0.02, 0.029, 0.016, 4, (0.020, 0.005, 0.010), pal["slate_dark"]))
    parts.extend(add_bolt_pair("CryoPin", -0.08, 0.029, -0.010, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "cryo_carbine")


# ============================================================================
# WAVE 2 EXPANSION — 8 NEW SECONDARY WEAPONS (12 TOTAL)
# ============================================================================

def build_twin_darts():
    """29. Twin-Darts — Paired Aerodynamic Photonic Kunai Throwing Darts."""
    pal = create_palette((54, 242, 154))
    parts: list[bpy.types.Object] = []
    for idx, (ox, oy, oz) in enumerate([(0.02, -0.028, 0.048), (-0.02, 0.028, -0.048)]):
        parts.extend([
            add_cyl(f"BladeConeF_{idx}", 0.022, 0.145, (ox + 0.105, oy, oz), mat=pal["accent"], segs=4, radius2=0.002),
            add_cyl(f"BladeConeR_{idx}", 0.014, 0.065, (ox + 0.005, oy, oz), mat=pal["slate"], segs=4, radius2=0.022),
            add_box(f"CenterSpine_{idx}", (0.16, 0.012, 0.012), (ox + 0.07, oy, oz), mat=pal["titanium"], bevel=0.0015),
            add_box(f"FullerGroove_{idx}", (0.088, 0.015, 0.006), (ox + 0.068, oy, oz), mat=pal["slate_dark"], bevel=0.0008),
            add_box(f"BolsterGuard_{idx}", (0.016, 0.022, 0.040), (ox - 0.026, oy, oz), mat=pal["ivory"], bevel=0.002),
            add_box(f"GuardGlow_{idx}", (0.008, 0.025, 0.020), (ox - 0.026, oy, oz), mat=pal["accent"], bevel=0.001),
            add_cyl(f"GripShaft_{idx}", 0.009, 0.115, (ox - 0.082, oy, oz), mat=pal["grip"], segs=10),
            add_tube_ring(f"WrapBand1_{idx}", 0.012, 0.009, 0.008, (ox - 0.056, oy, oz), segs=10, mat=pal["slate"]),
            add_tube_ring(f"WrapBand2_{idx}", 0.012, 0.009, 0.008, (ox - 0.084, oy, oz), segs=10, mat=pal["accent"]),
            add_tube_ring(f"WrapBand3_{idx}", 0.012, 0.009, 0.008, (ox - 0.112, oy, oz), segs=10, mat=pal["slate"]),
            add_box(f"RingBridge_{idx}", (0.018, 0.012, 0.014), (ox - 0.136, oy, oz), mat=pal["gunmetal"], bevel=0.0015),
            add_tube_ring(f"Ring_{idx}", 0.022, 0.014, 0.010, (ox - 0.155, oy, oz), rot=(90.0, 0.0, 0.0), segs=12, mat=pal["ivory"]),
            add_box(f"RingTip_{idx}", (0.010, 0.012, 0.010), (ox - 0.176, oy, oz), mat=pal["accent"], bevel=0.001),
        ])
    return finalize_and_export(parts, "twin_darts")


def build_ember_flare():
    """30. Ember-Flare — Break-Action Wide-Bore Holo-Thermal Flare Pistol."""
    pal = create_palette((255, 152, 32))
    parts: list[bpy.types.Object] = [
        add_cyl("FlareBarrel", 0.028, 0.19, (0.095, 0.0, 0.048), mat=pal["accent"], segs=16),
        add_cyl("BarrelBore", 0.020, 0.196, (0.095, 0.0, 0.048), mat=pal["slate_dark"], segs=14),
        add_tube_ring("MuzzleCrown", 0.032, 0.024, 0.016, (0.184, 0.0, 0.048), segs=16, mat=pal["titanium"]),
        add_tube_ring("BarrelCollar", 0.032, 0.027, 0.014, (0.026, 0.0, 0.048), segs=16, mat=pal["gunmetal"]),
        add_box("BreakHinge", (0.056, 0.048, 0.042), (0.015, 0.0, 0.006), mat=pal["gunmetal"], bevel=0.004),
        add_cyl("BreakHingePin", 0.007, 0.054, (0.024, 0.0, 0.006), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("BreechFrame", (0.095, 0.044, 0.072), (-0.045, 0.0, 0.028), mat=pal["slate"], bevel=0.005),
        add_box("BreakThumbLatch", (0.032, 0.018, 0.014), (-0.012, 0.0, 0.074), mat=pal["titanium"], bevel=0.002),
        add_box("TopRib", (0.18, 0.022, 0.016), (0.085, 0.0, 0.078), mat=pal["ivory"], bevel=0.002),
        add_box("RearNotchL", (0.018, 0.006, 0.012), (-0.045, -0.012, 0.070), mat=pal["gunmetal"], bevel=0.001),
        add_box("RearNotchR", (0.018, 0.006, 0.012), (-0.045, 0.012, 0.070), mat=pal["gunmetal"], bevel=0.001),
        add_box("FrontSight", (0.018, 0.010, 0.020), (0.172, 0.0, 0.094), mat=pal["ivory"], bevel=0.0015),
        add_box("FrontSightGlow", (0.008, 0.006, 0.008), (0.172, 0.0, 0.102), mat=pal["accent"], bevel=0.0008),
        add_box("Hammer", (0.028, 0.016, 0.032), (-0.095, 0.0, 0.068), rot=(0.0, 26.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("Grip", (0.058, 0.038, 0.125), (-0.075, 0.0, -0.055), rot=(0.0, 22.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripMedallion", (0.024, 0.042, 0.036), (-0.075, 0.0, -0.055), rot=(0.0, 22.0, 0.0), mat=pal["accent"], bevel=0.002),
        add_box("GripBaseCap", (0.062, 0.040, 0.014), (-0.098, 0.0, -0.116), rot=(0.0, 22.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_tube_ring("FlareLanyard", 0.010, 0.006, 0.006, (-0.122, 0.0, -0.114), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("TriggerGuard", (0.064, 0.018, 0.009), (-0.006, 0.0, -0.044), mat=pal["slate"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.038), (0.024, 0.0, -0.026), mat=pal["slate"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.026), (-0.018, 0.0, -0.024), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
    ]
    parts.extend(add_vent_row("FlareRibVent", 0.045, 0.145, 0.012, 0.078, 4, (0.016, 0.006, 0.007), pal["slate_dark"]))
    parts.extend(add_bolt_pair("FlareFramePin", -0.050, 0.023, 0.024, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "ember_flare")


def build_stub_12():
    """31. Stub-12 — Pocket Side-by-Side Double-Barrel Shorty Scattergun."""
    pal = create_palette((255, 152, 32))
    parts: list[bpy.types.Object] = [
        # Twin Side-by-Side Heavy Short Barrels + Bore Insets + Bead Sight + Under-Rib
        add_cyl("BarrelL", 0.020, 0.24, (0.12, -0.021, 0.044), mat=pal["titanium"], segs=14),
        add_cyl("BarrelR", 0.020, 0.24, (0.12, 0.021, 0.044), mat=pal["titanium"], segs=14),
        add_cyl("BoreL", 0.014, 0.014, (0.238, -0.021, 0.044), mat=pal["slate_dark"], segs=12),
        add_cyl("BoreR", 0.014, 0.014, (0.238, 0.021, 0.044), mat=pal["slate_dark"], segs=12),
        add_box("CenterRib", (0.23, 0.016, 0.018), (0.12, 0.0, 0.062), mat=pal["slate"], bevel=0.002),
        add_sphere("FrontBeadSight", 0.006, (0.228, 0.0, 0.074), segs=8, rings=6, mat=pal["accent"]),
        add_box("ForendWood", (0.145, 0.074, 0.038), (0.085, 0.0, 0.012), mat=pal["ivory"], bevel=0.006),
        add_box("ForendAccent", (0.095, 0.078, 0.010), (0.085, 0.0, 0.014), mat=pal["accent"], bevel=0.0015),
        add_box("BreechBlock", (0.115, 0.076, 0.068), (-0.045, 0.0, 0.032), mat=pal["slate"], bevel=0.006),
        add_box("BreechSidePlateL", (0.082, 0.006, 0.044), (-0.045, -0.039, 0.032), mat=pal["titanium"], bevel=0.0015),
        add_box("BreechSidePlateR", (0.082, 0.006, 0.044), (-0.045, 0.039, 0.032), mat=pal["titanium"], bevel=0.0015),
        add_box("BreakLever", (0.045, 0.016, 0.014), (-0.075, 0.0, 0.072), mat=pal["titanium"], bevel=0.002),
        add_box("HammerL", (0.024, 0.012, 0.030), (-0.095, -0.022, 0.066), rot=(0.0, 24.0, 0.0), mat=pal["gunmetal"], bevel=0.0015),
        add_box("HammerR", (0.024, 0.012, 0.030), (-0.095, 0.022, 0.066), rot=(0.0, 24.0, 0.0), mat=pal["gunmetal"], bevel=0.0015),
        add_box("SawedGrip", (0.066, 0.046, 0.132), (-0.135, 0.0, -0.040), rot=(0.0, 38.0, 0.0), mat=pal["grip"], bevel=0.008),
        add_box("GripCap", (0.068, 0.048, 0.016), (-0.175, 0.0, -0.092), rot=(0.0, 38.0, 0.0), mat=pal["accent"], bevel=0.003),
        add_tube_ring("StubLanyard", 0.011, 0.007, 0.006, (-0.194, 0.0, -0.108), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("TriggerGuard", (0.075, 0.022, 0.009), (-0.042, 0.0, -0.036), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.022, 0.038), (-0.006, 0.0, -0.018), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerFront", (0.008, 0.008, 0.026), (-0.036, -0.004, -0.018), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("TriggerRear", (0.008, 0.008, 0.026), (-0.054, 0.004, -0.018), rot=(0.0, -18.0, 0.0), mat=pal["titanium"], bevel=0.001),
        add_box("MuzzleGlow", (0.016, 0.084, 0.044), (0.232, 0.0, 0.044), mat=pal["accent"], bevel=0.002),
    ]
    parts.extend(add_vent_row("StubForeGroove", 0.042, 0.128, 0.038, 0.012, 4, (0.010, 0.004, 0.022), pal["slate_dark"]))
    parts.extend(add_bolt_pair("StubHingePin", 0.005, 0.039, 0.022, 0.006, pal["titanium"]))
    parts.extend(add_bolt_pair("StubLockPin", -0.062, 0.041, 0.034, 0.005, pal["accent"]))
    return finalize_and_export(parts, "stub_12")


def build_vector_spray():
    """32. Vector-5 — Compact 5-Burst Shield-Piercing Vector Machine Pistol."""
    pal = create_palette((0, 229, 255))
    parts: list[bpy.types.Object] = [
        add_box("UpperRec", (0.26, 0.048, 0.056), (0.02, 0.0, 0.052), mat=pal["ivory"], bevel=0.005),
        add_box("VectorHousing", (0.12, 0.046, 0.105), (0.065, 0.0, -0.010), rot=(0.0, -14.0, 0.0), mat=pal["slate"], bevel=0.005),
        add_box("ExtendedMag", (0.042, 0.028, 0.165), (0.088, 0.0, -0.105), rot=(0.0, -14.0, 0.0), mat=pal["gunmetal"], bevel=0.003),
        add_box("MagWindowGlow", (0.012, 0.031, 0.078), (0.090, 0.0, -0.108), rot=(0.0, -14.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("MagGlow", (0.046, 0.032, 0.018), (0.108, 0.0, -0.184), rot=(0.0, -14.0, 0.0), mat=pal["accent"], bevel=0.002),
        add_cyl("Barrel", 0.014, 0.085, (0.185, 0.0, 0.048), mat=pal["titanium"], segs=12),
        add_box("MuzzleComp", (0.044, 0.030, 0.034), (0.232, 0.0, 0.048), mat=pal["slate"], bevel=0.003),
        add_box("CompPort", (0.014, 0.034, 0.012), (0.234, 0.0, 0.048), mat=pal["accent"], bevel=0.001),
        add_box("EjectPort", (0.052, 0.008, 0.020), (0.052, 0.025, 0.058), mat=pal["titanium"], bevel=0.0015),
        add_box("ChargeHandle", (0.014, 0.028, 0.010), (0.085, -0.034, 0.058), mat=pal["titanium"], bevel=0.0015),
        add_box("Grip", (0.048, 0.036, 0.125), (-0.075, 0.0, -0.046), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.005),
        add_box("GripBaseCap", (0.052, 0.038, 0.012), (-0.095, 0.0, -0.108), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("TriggerGuard", (0.068, 0.018, 0.009), (-0.012, 0.0, -0.034), mat=pal["slate"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.042), (0.020, 0.0, -0.016), mat=pal["slate"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.028), (-0.024, 0.0, -0.014), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_tube_ring("VectorSling", 0.011, 0.007, 0.007, (-0.114, 0.0, 0.046), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("SideGlow", (0.18, 0.052, 0.010), (0.02, 0.0, 0.056), mat=pal["accent"], bevel=0.0015),
    ]
    parts.extend(add_picatinny_rail("VectorRail", -0.09, 0.12, 0.084, 0.024, pal["titanium"], count=6))
    parts.extend(add_open_reflex("VectorDot", (-0.01, 0.0, 0.092), pal, scale=0.84))
    parts.extend(add_vent_row("VectorVent", 0.035, 0.095, 0.024, -0.006, 3, (0.014, 0.005, 0.022), pal["slate_dark"], rot_y=-14.0))
    parts.extend(add_bolt_pair("VectorPin", -0.045, 0.025, 0.036, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "vector_spray")


def build_exo_blaster():
    """33. Exo-Blaster — Retro-Future Sport Plasma Ray-Blaster with Ribbed Finned Barrel."""
    pal = create_palette((0, 229, 255))
    parts: list[bpy.types.Object] = [
        add_cyl("BlasterBody", 0.034, 0.19, (-0.01, 0.0, 0.042), mat=pal["ivory"], segs=16),
        add_sphere("PlasmaDome", 0.038, (-0.01, 0.0, 0.068), segs=14, rings=10, mat=pal["accent"]),
        add_tube_ring("DomeCollar", 0.036, 0.028, 0.012, (-0.01, 0.0, 0.072), rot=(0.0, 0.0, 0.0), segs=14, mat=pal["titanium"]),
        add_box("DomeArch", (0.088, 0.010, 0.010), (-0.01, 0.0, 0.108), mat=pal["slate"], bevel=0.002),
        add_box("DomeArchPostF", (0.010, 0.010, 0.042), (0.030, 0.0, 0.090), mat=pal["slate"], bevel=0.0015),
        add_box("DomeArchPostR", (0.010, 0.010, 0.042), (-0.050, 0.0, 0.090), mat=pal["slate"], bevel=0.0015),
        add_cyl("BarrelCore", 0.016, 0.17, (0.145, 0.0, 0.042), mat=pal["slate"], segs=14),
        add_box("UnderConduit", (0.14, 0.012, 0.008), (0.145, 0.0, 0.022), mat=pal["accent"], bevel=0.001),
        add_cyl("EmitterDish", 0.032, 0.020, (0.228, 0.0, 0.042), mat=pal["titanium"], segs=14, radius2=0.018),
        add_sphere("EmitterTip", 0.014, (0.244, 0.0, 0.042), segs=10, rings=8, mat=pal["accent"]),
        add_box("Grip", (0.052, 0.036, 0.128), (-0.075, 0.0, -0.054), rot=(0.0, 22.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBackstrap", (0.014, 0.034, 0.118), (-0.098, 0.0, -0.050), rot=(0.0, 22.0, 0.0), mat=pal["ivory"], bevel=0.002),
        add_box("GripBaseCap", (0.056, 0.038, 0.012), (-0.098, 0.0, -0.114), rot=(0.0, 22.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("TriggerGuard", (0.066, 0.018, 0.009), (-0.010, 0.0, -0.040), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.052), (0.022, 0.0, -0.016), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.026), (-0.022, 0.0, -0.018), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("RearFin", (0.048, 0.012, 0.048), (-0.115, 0.0, 0.056), rot=(0.0, 22.0, 0.0), mat=pal["accent"], bevel=0.002),
        add_box("RearPowerBar", (0.010, 0.024, 0.028), (-0.106, 0.0, 0.036), mat=pal["optic"], bevel=0.001),
    ]
    for i, r in enumerate([0.030, 0.026, 0.022]):
        parts.append(add_tube_ring(f"RayFin_{i}", r, 0.016, 0.009, (0.105 + i * 0.038, 0.0, 0.042), segs=14, mat=pal["accent"]))
    parts.extend(add_vent_row("ExoBodyGill", -0.065, 0.045, 0.033, 0.036, 4, (0.016, 0.004, 0.012), pal["slate_dark"]))
    parts.extend(add_bolt_pair("ExoPin", -0.055, 0.034, 0.020, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "exo_blaster")


def build_kinetic_sling():
    """34. Kinetic-Sling — Tactical Holo-Sport Slingshot with Swept Y-Fork & Glowing Elastic Bands."""
    pal = create_palette((255, 200, 32))
    parts: list[bpy.types.Object] = [
        add_box("SlingGrip", (0.044, 0.036, 0.135), (0.0, 0.0, -0.065), rot=(0.0, 14.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripButtCap", (0.048, 0.040, 0.014), (-0.016, 0.0, -0.132), rot=(0.0, 14.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("GripInlay", (0.018, 0.040, 0.068), (-0.002, 0.0, -0.062), rot=(0.0, 14.0, 0.0), mat=pal["accent"], bevel=0.002),
        add_box("ForkBase", (0.048, 0.044, 0.042), (0.016, 0.0, 0.016), mat=pal["slate"], bevel=0.005),
        add_cyl("LaserSightPod", 0.010, 0.038, (0.046, 0.0, 0.016), mat=pal["gunmetal"], segs=10),
        add_cyl("LaserSightTip", 0.006, 0.008, (0.066, 0.0, 0.016), mat=pal["accent"], segs=8),
        add_box("ForkArmL", (0.028, 0.022, 0.135), (0.036, -0.048, 0.088), rot=(-28.0, -14.0, 0.0), mat=pal["titanium"], bevel=0.004),
        add_box("ForkArmR", (0.028, 0.022, 0.135), (0.036, 0.048, 0.088), rot=(28.0, -14.0, 0.0), mat=pal["titanium"], bevel=0.004),
        add_box("ForkRibL", (0.012, 0.026, 0.088), (0.036, -0.048, 0.088), rot=(-28.0, -14.0, 0.0), mat=pal["accent"], bevel=0.0015),
        add_box("ForkRibR", (0.012, 0.026, 0.088), (0.036, 0.048, 0.088), rot=(28.0, -14.0, 0.0), mat=pal["accent"], bevel=0.0015),
        add_cyl("TipCapL", 0.016, 0.024, (0.054, -0.082, 0.148), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["ivory"]),
        add_cyl("TipCapR", 0.016, 0.024, (0.054, 0.082, 0.148), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["ivory"]),
        add_box("SightPip", (0.010, 0.018, 0.010), (0.054, -0.062, 0.148), mat=pal["accent"], bevel=0.001),
        # Twin Glowing Elastic Kinetic Bands pulled back to sculpted leather-tech pouch cradling LoadedPellet
        add_cyl("BandL", 0.006, 0.165, (-0.018, -0.046, 0.144), rot=(0.0, 90.0, -26.0), segs=8, mat=pal["accent"]),
        add_cyl("BandR", 0.006, 0.165, (-0.018, 0.046, 0.144), rot=(0.0, 90.0, 26.0), segs=8, mat=pal["accent"]),
        add_box("PouchBack", (0.016, 0.046, 0.044), (-0.104, 0.0, 0.142), mat=pal["slate"], bevel=0.004),
        add_box("PouchTab", (0.024, 0.022, 0.018), (-0.118, 0.0, 0.142), mat=pal["grip"], bevel=0.002),
        add_sphere("LoadedPellet", 0.020, (-0.088, 0.0, 0.142), segs=12, rings=8, mat=pal["accent"]),
        # Solidly Bridged Wrist Brace Arms + Padded Forearm Cushion
        add_cyl("BraceArmL", 0.007, 0.125, (-0.052, -0.022, -0.105), mat=pal["titanium"], segs=8),
        add_cyl("BraceArmR", 0.007, 0.125, (-0.052, 0.022, -0.105), mat=pal["titanium"], segs=8),
        add_box("WristBrace", (0.095, 0.054, 0.018), (-0.102, 0.0, -0.105), mat=pal["slate"], bevel=0.003),
        add_box("WristCushion", (0.072, 0.050, 0.014), (-0.106, 0.0, -0.094), mat=pal["grip"], bevel=0.003),
    ]
    parts.extend(add_bolt_pair("SlingForkPin", 0.018, 0.024, 0.016, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "kinetic_sling")


def build_phase_warper():
    """35. Phase-Warper — Spatial Portal Device with Sculpted Carapace, Singularity Core & 3 Claws."""
    pal = create_palette((139, 92, 246))
    parts: list[bpy.types.Object] = [
        add_cyl("InnerChassis", 0.044, 0.28, (-0.01, 0.0, 0.036), mat=pal["slate"], segs=16),
        add_box("WhiteCarapace", (0.24, 0.105, 0.082), (-0.03, 0.0, 0.068), mat=pal["ivory"], bevel=0.010),
        add_cyl("PortalChamber", 0.036, 0.115, (0.12, 0.0, 0.036), mat=pal["accent"], segs=16),
        add_tube_ring("ChamberCollar", 0.046, 0.036, 0.014, (0.12, 0.0, 0.036), segs=16, mat=pal["gunmetal"]),
        add_tube_ring("ApertureRing", 0.048, 0.034, 0.022, (0.195, 0.0, 0.036), segs=16, mat=pal["titanium"]),
        add_cyl("SideConduitL", 0.006, 0.24, (0.075, -0.048, 0.036), mat=pal["accent"], segs=8),
        add_cyl("SideConduitR", 0.006, 0.24, (0.075, 0.048, 0.036), mat=pal["accent"], segs=8),
        add_box("Grip", (0.052, 0.038, 0.125), (-0.11, 0.0, -0.052), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.056, 0.040, 0.012), (-0.130, 0.0, -0.112), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("TriggerGuard", (0.070, 0.018, 0.009), (-0.045, 0.0, -0.044), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.044), (-0.010, 0.0, -0.024), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.026), (-0.058, 0.0, -0.022), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("TopSensor", (0.065, 0.036, 0.022), (-0.02, 0.0, 0.118), mat=pal["accent"], bevel=0.003),
        add_box("SensorHood", (0.074, 0.044, 0.010), (-0.02, 0.0, 0.130), mat=pal["slate"], bevel=0.002),
        add_box("RearHoloPanel", (0.012, 0.046, 0.032), (-0.152, 0.0, 0.068), mat=pal["optic"], bevel=0.002),
    ]
    # 3 Forward Converging Manipulator Claws + Glowing Tips welded cleanly to ApertureRing
    for i in range(3):
        ang = math.radians(i * 120.0 + 90.0)
        bm_c = bmesh.new()
        bmesh.ops.create_cube(bm_c, size=1.0)
        bmesh.ops.scale(bm_c, vec=Vector((0.105, 0.014, 0.014)), verts=bm_c.verts)
        bmesh.ops.bevel(bm_c, geom=list(bm_c.edges), offset=0.002, segments=1, affect="EDGES", clamp_overlap=True)
        m_loc = Matrix.Translation(Vector((0.224, 0.0, 0.042))) @ Euler((0.0, math.radians(12.0), 0.0), "XYZ").to_matrix().to_4x4()
        m_rot = Matrix.Translation(Vector((0.0, 0.0, 0.036))) @ Euler((ang - math.pi * 0.5, 0.0, 0.0), "XYZ").to_matrix().to_4x4()
        bmesh.ops.transform(bm_c, matrix=m_rot @ m_loc, verts=bm_c.verts)
        parts.append(_finish_bmesh_obj(f"PortalClaw_{i}", bm_c, pal["ivory"]))
        tip_pos = m_rot @ Vector((0.272, 0.0, 0.031))
        parts.append(add_sphere(f"ClawTip_{i}", 0.009, (tip_pos.x, tip_pos.y, tip_pos.z), segs=8, rings=6, mat=pal["accent"]))
    parts.extend(add_vent_row("WarperVent", -0.10, 0.04, 0.054, 0.072, 4, (0.022, 0.005, 0.012), pal["slate_dark"]))
    parts.extend(add_bolt_pair("WarperPin", -0.07, 0.054, 0.044, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "phase_warper")


def build_prism_cannon():
    """36. Prism-Cannon — 1-Shot Translucent Crystal Rail Pistol (Glass Cannon)."""
    pal = create_palette((224, 244, 255))
    parts: list[bpy.types.Object] = [
        add_cyl("CrystalBarrel", 0.026, 0.28, (0.11, 0.0, 0.048), mat=pal["optic"], segs=6),
        add_cyl("RadiantCore", 0.013, 0.295, (0.11, 0.0, 0.048), mat=pal["accent"], segs=8),
        add_box("CrystalFrame", (0.14, 0.044, 0.068), (-0.04, 0.0, 0.032), mat=pal["ivory"], bevel=0.006),
        add_box("FrameInlay", (0.095, 0.048, 0.012), (-0.04, 0.0, 0.042), mat=pal["accent"], bevel=0.0015),
        add_box("UpperRib", (0.26, 0.018, 0.012), (0.11, 0.0, 0.078), mat=pal["titanium"], bevel=0.002),
        add_box("LowerRib", (0.26, 0.018, 0.012), (0.11, 0.0, 0.018), mat=pal["titanium"], bevel=0.002),
        add_box("CrystalClamp1", (0.018, 0.056, 0.074), (0.08, 0.0, 0.048), mat=pal["gunmetal"], bevel=0.002),
        add_box("CrystalClamp2", (0.018, 0.056, 0.074), (0.18, 0.0, 0.048), mat=pal["gunmetal"], bevel=0.002),
        add_tube_ring("CrystalCrown", 0.032, 0.022, 0.016, (0.245, 0.0, 0.048), segs=6, mat=pal["accent"]),
        add_box("EnergyHammer", (0.030, 0.014, 0.032), (-0.118, 0.0, 0.064), rot=(0.0, 28.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("RearChargeBar", (0.010, 0.026, 0.028), (-0.112, 0.0, 0.032), mat=pal["accent"], bevel=0.001),
        add_box("Grip", (0.052, 0.036, 0.128), (-0.082, 0.0, -0.058), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.056, 0.038, 0.012), (-0.102, 0.0, -0.120), rot=(0.0, 18.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("TriggerGuard", (0.066, 0.018, 0.009), (-0.015, 0.0, -0.042), mat=pal["titanium"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.042), (0.018, 0.0, -0.022), mat=pal["titanium"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.026), (-0.028, 0.0, -0.022), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("FrontSightBlade", (0.016, 0.008, 0.016), (0.228, 0.0, 0.092), mat=pal["accent"], bevel=0.001),
    ]
    parts.extend(add_picatinny_rail("PrismCanRail", -0.08, 0.08, 0.086, 0.020, pal["gunmetal"], count=5))
    parts.extend(add_open_reflex("PrismCanDot", (-0.02, 0.0, 0.092), pal, scale=0.80))
    parts.extend(add_bolt_pair("PrismClampBolt1", 0.08, 0.029, 0.048, 0.0045, pal["accent"]))
    parts.extend(add_bolt_pair("PrismClampBolt2", 0.18, 0.029, 0.048, 0.0045, pal["accent"]))
    parts.extend(add_bolt_pair("PrismFramePin", -0.05, 0.023, 0.016, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "prism_cannon")


# ============================================================================
# WAVE 2 EXPANSION — 6 NEW MELEE WEAPONS (10 TOTAL)
# ============================================================================

def build_pulse_gauntlets():
    """37. Pulse-Fists — Paired Heavy Cyber-Sport Kinetic Power Gauntlets."""
    pal = create_palette((0, 229, 255))
    parts: list[bpy.types.Object] = []
    for idx, (ox, oy, oz) in enumerate([(0.06, -0.045, 0.035), (-0.06, 0.045, -0.035)]):
        parts.extend([
            add_box(f"FistCore_{idx}", (0.14, 0.105, 0.105), (ox + 0.02, oy, oz), mat=pal["slate"], bevel=0.014),
            add_box(f"ArmorShell_{idx}", (0.11, 0.112, 0.088), (ox + 0.04, oy, oz + 0.012), mat=pal["ivory"], bevel=0.010),
            add_box(f"KnuckleBar_{idx}", (0.032, 0.116, 0.068), (ox + 0.095, oy, oz + 0.005), mat=pal["accent"], bevel=0.005),
            add_box(f"ThumbArmor_{idx}", (0.072, 0.036, 0.044), (ox + 0.025, oy + (0.062 if idx == 0 else -0.062), oz - 0.018), rot=(0.0, 14.0, 0.0), mat=pal["titanium"], bevel=0.005),
            add_cyl(f"WristCuff_{idx}", 0.052, 0.095, (ox - 0.085, oy, oz), mat=pal["gunmetal"], segs=12),
            add_tube_ring(f"CuffGlow_{idx}", 0.056, 0.048, 0.014, (ox - 0.095, oy, oz), segs=12, mat=pal["accent"]),
            add_cyl(f"ShockPistonL_{idx}", 0.010, 0.105, (ox - 0.025, oy - 0.050, oz + 0.032), mat=pal["titanium"], segs=8),
            add_cyl(f"ShockPistonR_{idx}", 0.010, 0.105, (ox - 0.025, oy + 0.050, oz + 0.032), mat=pal["titanium"], segs=8),
            add_box(f"WristKeypad_{idx}", (0.042, 0.038, 0.012), (ox - 0.078, oy, oz + 0.052), mat=pal["optic"], bevel=0.002),
            add_box(f"DorsalFin_{idx}", (0.078, 0.016, 0.020), (ox + 0.025, oy, oz + 0.058), mat=pal["slate"], bevel=0.002),
        ])
        # 4 Articulated Titanium Knuckle Bumpers across front impact bar
        for k in range(4):
            ky = oy - 0.039 + k * 0.026
            parts.append(add_box(f"KnuckleCap_{idx}_{k}", (0.024, 0.020, 0.056), (ox + 0.110, ky, oz + 0.005), mat=pal["titanium"], bevel=0.003))
    return finalize_and_export(parts, "pulse_gauntlets")


def build_cleave_axe():
    """38. Cleave-Axe — Heavy Dual-Blade Holo-Sport Battle Axe."""
    pal = create_palette((255, 84, 68))
    parts: list[bpy.types.Object] = [
        add_cyl("AxeHaft", 0.019, 0.92, (-0.02, 0.0, 0.0), mat=pal["slate"], segs=12),
        add_cyl("GripRear", 0.023, 0.18, (-0.28, 0.0, 0.0), mat=pal["grip"], segs=12),
        add_cyl("GripMid", 0.023, 0.14, (0.04, 0.0, 0.0), mat=pal["grip"], segs=12),
        add_tube_ring("GripRing1", 0.025, 0.021, 0.010, (-0.20, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_tube_ring("GripRing2", 0.025, 0.021, 0.010, (-0.36, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_tube_ring("GripRing3", 0.025, 0.021, 0.010, (0.11, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_cyl("ShaftConduit", 0.005, 0.44, (0.12, 0.0, 0.021), mat=pal["accent"], segs=8),
        add_cyl("Pommel", 0.026, 0.038, (-0.49, 0.0, 0.0), mat=pal["titanium"], segs=12),
        add_cyl("PommelSpike", 0.018, 0.052, (-0.535, 0.0, 0.0), mat=pal["accent"], segs=8, radius2=0.003),
        add_box("HubCollarR", (0.032, 0.056, 0.068), (0.268, 0.0, 0.0), mat=pal["gunmetal"], bevel=0.003),
        add_box("HubCollarF", (0.026, 0.056, 0.064), (0.402, 0.0, 0.0), mat=pal["gunmetal"], bevel=0.003),
        add_box("AxeHub", (0.11, 0.050, 0.11), (0.34, 0.0, 0.0), mat=pal["ivory"], bevel=0.008),
        add_box("HubCoreGlow", (0.052, 0.056, 0.046), (0.34, 0.0, 0.0), mat=pal["accent"], bevel=0.003),
        add_cyl("SpearTip", 0.022, 0.085, (0.44, 0.0, 0.0), mat=pal["titanium"], segs=6, radius2=0.003),
    ]
    # Twin Symmetrical Opposing Crescent Axe Blades (+Z and -Z) + Fuller Ribs & Clamp Bolts
    for side in (-1.0, 1.0):
        parts.extend([
            add_tapered_box(
                f"BladeBody_{int(side)}",
                (0.11, 0.024),
                (0.22, 0.010),
                0.15,
                (0.34, 0.0, side * 0.125),
                rot=(0.0 if side > 0 else 180.0, 0.0, 0.0),
                mat=pal["slate"],
                bevel=0.003,
            ),
            add_box(f"BladeEdge_{int(side)}", (0.24, 0.008, 0.028), (0.34, 0.0, side * 0.205), mat=pal["accent"], bevel=0.002),
            add_box(f"BladeVent_{int(side)}", (0.08, 0.028, 0.022), (0.34, 0.0, side * 0.115), mat=pal["accent"], bevel=0.002),
            add_box(f"BladeRibF_{int(side)}", (0.016, 0.022, 0.105), (0.39, 0.0, side * 0.125), rot=(0.0, side * 14.0, 0.0), mat=pal["titanium"], bevel=0.002),
            add_box(f"BladeRibR_{int(side)}", (0.016, 0.022, 0.105), (0.29, 0.0, side * 0.125), rot=(0.0, -side * 14.0, 0.0), mat=pal["titanium"], bevel=0.002),
        ])
    parts.extend(add_bolt_pair("AxeBolt", 0.34, 0.026, 0.0, 0.009, pal["titanium"]))
    parts.extend(add_bolt_pair("AxeCollarBolt", 0.268, 0.029, 0.0, 0.0055, pal["titanium"]))
    return finalize_and_export(parts, "cleave_axe")


def build_rev_saw():
    """39. Rev-Saw — VNG-Safe Laser-Edge Kinetic Chainsaw with Wrap-Around Handle."""
    pal = create_palette((255, 152, 32))
    parts: list[bpy.types.Object] = [
        # L1: Chunky Motor Housing + Wrap-Around Safety Handle + Rear Grip
        add_box("MotorBody", (0.26, 0.125, 0.145), (-0.18, 0.0, 0.015), mat=pal["slate"], bevel=0.012),
        add_box("MotorTopCap", (0.22, 0.112, 0.042), (-0.18, 0.0, 0.095), mat=pal["ivory"], bevel=0.008),
        add_box("SafetyBarTop", (0.024, 0.155, 0.022), (-0.08, 0.0, 0.155), mat=pal["titanium"], bevel=0.003),
        add_box("SafetyPostL", (0.024, 0.020, 0.110), (-0.08, -0.072, 0.105), mat=pal["titanium"], bevel=0.003),
        add_box("SafetyPostR", (0.024, 0.020, 0.110), (-0.08, 0.072, 0.105), mat=pal["titanium"], bevel=0.003),
        add_box("RearHandleTop", (0.14, 0.036, 0.026), (-0.36, 0.0, 0.068), mat=pal["grip"], bevel=0.004),
        add_box("RearHandleBack", (0.028, 0.036, 0.125), (-0.42, 0.0, 0.012), mat=pal["grip"], bevel=0.004),
        add_box("RearHandleBot", (0.14, 0.036, 0.024), (-0.36, 0.0, -0.042), mat=pal["slate"], bevel=0.004),
        add_box("SawTrigger", (0.038, 0.014, 0.016), (-0.34, 0.0, 0.046), mat=pal["accent"], bevel=0.0015),
        add_box("ClutchCoverR", (0.125, 0.022, 0.105), (-0.11, 0.064, 0.012), mat=pal["gunmetal"], bevel=0.005),
        add_cyl("BarNut1", 0.010, 0.014, (-0.085, 0.078, 0.012), rot=(90.0, 0.0, 0.0), segs=6, mat=pal["titanium"]),
        add_cyl("BarNut2", 0.010, 0.014, (-0.135, 0.078, 0.012), rot=(90.0, 0.0, 0.0), segs=6, mat=pal["titanium"]),
        add_cyl("FuelCap", 0.018, 0.016, (-0.23, -0.065, -0.018), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["accent"]),
        add_box("ExhaustPort", (0.046, 0.020, 0.052), (-0.075, -0.066, 0.022), mat=pal["gunmetal"], bevel=0.003),
        add_box("EnergyGauge", (0.088, 0.010, 0.016), (-0.20, 0.064, 0.062), mat=pal["accent"], bevel=0.0015),
        add_box("BuckingSpikeT", (0.038, 0.010, 0.018), (-0.042, 0.026, 0.046), rot=(0.0, -18.0, 0.0), mat=pal["titanium"], bevel=0.001),
        add_box("BuckingSpikeB", (0.038, 0.010, 0.018), (-0.042, 0.026, -0.026), rot=(0.0, 18.0, 0.0), mat=pal["titanium"], bevel=0.001),
        # L2: Long Guide Bar + Glowing Amber Energy Saw-Edge + Laser Teeth
        add_box("GuideBar", (0.56, 0.022, 0.092), (0.21, 0.0, 0.010), mat=pal["titanium"], bevel=0.004),
        add_box("GuideSlot", (0.44, 0.026, 0.026), (0.21, 0.0, 0.010), mat=pal["slate_dark"], bevel=0.002),
        add_cyl("BarNose", 0.046, 0.022, (0.49, 0.0, 0.010), rot=(90.0, 0.0, 0.0), segs=14, mat=pal["titanium"]),
        add_cyl("NoseSprocket", 0.018, 0.028, (0.49, 0.0, 0.010), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["gunmetal"]),
        add_box("EnergyChainTop", (0.54, 0.014, 0.016), (0.21, 0.0, 0.060), mat=pal["accent"], bevel=0.002),
        add_box("EnergyChainBot", (0.54, 0.014, 0.016), (0.21, 0.0, -0.040), mat=pal["accent"], bevel=0.002),
        add_cyl("NoseGlow", 0.054, 0.014, (0.49, 0.0, 0.010), rot=(90.0, 0.0, 0.0), segs=14, mat=pal["accent"]),
    ]
    for i in range(8):
        tx = -0.02 + i * 0.065
        parts.append(add_box(f"SawToothT_{i}", (0.022, 0.016, 0.016), (tx, 0.0, 0.070), rot=(0.0, -25.0, 0.0), mat=pal["accent"], bevel=0.001))
        parts.append(add_box(f"SawToothB_{i}", (0.022, 0.016, 0.016), (tx, 0.0, -0.050), rot=(0.0, 25.0, 0.0), mat=pal["accent"], bevel=0.001))
    parts.extend(add_vent_row("SawMotorLouver", -0.25, -0.13, 0.064, 0.042, 4, (0.018, 0.005, 0.036), pal["slate_dark"]))
    return finalize_and_export(parts, "rev_saw")


def build_holo_trowel():
    """40. Holo-Trowel — Classic Builder Holo-Wall Projector Spade Trowel."""
    pal = create_palette((56, 189, 248))
    parts: list[bpy.types.Object] = [
        # Turned Ergonomic Grip + Collar Rings + Ferrule + Cranked Goose-Neck Tang + Gusset Rib
        add_cyl("Handle", 0.022, 0.16, (-0.16, 0.0, 0.045), mat=pal["grip"], segs=14),
        add_tube_ring("HandleRing1", 0.024, 0.020, 0.010, (-0.125, 0.0, 0.045), segs=14, mat=pal["accent"]),
        add_tube_ring("HandleRing2", 0.024, 0.020, 0.010, (-0.195, 0.0, 0.045), segs=14, mat=pal["slate"]),
        add_box("HandleChargeBar", (0.072, 0.008, 0.008), (-0.16, 0.0, 0.068), mat=pal["accent"], bevel=0.001),
        add_cyl("Ferrule", 0.024, 0.026, (-0.072, 0.0, 0.045), mat=pal["titanium"], segs=14),
        add_cyl("PommelCap", 0.024, 0.018, (-0.245, 0.0, 0.045), mat=pal["accent"], segs=12),
        add_tube_ring("TrowelLanyard", 0.013, 0.008, 0.006, (-0.264, 0.0, 0.045), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_cyl("TangHoriz", 0.010, 0.065, (-0.032, 0.0, 0.045), mat=pal["titanium"], segs=10),
        add_cyl("TangDrop", 0.010, 0.068, (-0.002, 0.0, 0.015), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_box("TangGusset", (0.044, 0.018, 0.022), (0.020, 0.0, -0.008), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        # Pointed Diamond Trowel Blade + Central Holo-Blueprint Emitter Core + Projector Ring & Trim Rails
        add_tapered_box("BladeBase", (0.14, 0.11), (0.02, 0.02), 0.24, (0.14, 0.0, -0.018), rot=(0.0, 90.0, 0.0), mat=pal["ivory"], bevel=0.002),
        add_box("BladeHeel", (0.055, 0.135, 0.014), (0.045, 0.0, -0.018), mat=pal["slate"], bevel=0.002),
        add_cyl("HoloEmitter", 0.022, 0.022, (0.075, 0.0, -0.004), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_tube_ring("EmitterCollar", 0.030, 0.022, 0.010, (0.075, 0.0, -0.002), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_box("BladeEdgeGlow", (0.20, 0.020, 0.018), (0.145, 0.0, -0.018), mat=pal["accent"], bevel=0.0015),
        add_box("BladeTrimL", (0.165, 0.008, 0.014), (0.135, -0.042, -0.018), rot=(0.0, 0.0, 17.0), mat=pal["titanium"], bevel=0.0015),
        add_box("BladeTrimR", (0.165, 0.008, 0.014), (0.135, 0.042, -0.018), rot=(0.0, 0.0, -17.0), mat=pal["titanium"], bevel=0.0015),
    ]
    parts.extend(add_bolt_pair("TrowelHeelBolt", 0.045, 0.046, -0.010, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "holo_trowel")


def build_lance_spear():
    """41. Lance-Spear — Long-Reach Photonic Javelin Polearm with Tri-Fin Plasma Spearhead."""
    pal = create_palette((54, 242, 154))
    parts: list[bpy.types.Object] = [
        add_cyl("SpearShaft", 0.016, 0.96, (-0.10, 0.0, 0.0), mat=pal["slate"], segs=12),
        add_cyl("ShaftConduitTop", 0.0045, 0.56, (0.08, 0.0, 0.018), mat=pal["accent"], segs=8),
        add_cyl("GripWrap1", 0.020, 0.18, (-0.28, 0.0, 0.0), mat=pal["grip"], segs=12),
        add_cyl("GripWrap2", 0.020, 0.18, (0.12, 0.0, 0.0), mat=pal["grip"], segs=12),
        add_tube_ring("GripBandA", 0.022, 0.018, 0.010, (-0.20, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_tube_ring("GripBandB", 0.022, 0.018, 0.010, (-0.36, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_tube_ring("GripBandC", 0.022, 0.018, 0.010, (0.04, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_cyl("ButtCollar", 0.022, 0.026, (-0.568, 0.0, 0.0), mat=pal["gunmetal"], segs=12),
        add_cyl("ButtSpike", 0.018, 0.075, (-0.61, 0.0, 0.0), mat=pal["titanium"], segs=8, radius2=0.003),
        # Aerodynamic Guard Collar + Twin Flanged Wing Blades + Elongated Diamond Plasma Spearhead
        add_cyl("GuardNeckCollar", 0.024, 0.028, (0.342, 0.0, 0.0), mat=pal["gunmetal"], segs=12),
        add_box("GuardHub", (0.075, 0.040, 0.068), (0.39, 0.0, 0.0), mat=pal["ivory"], bevel=0.005),
        add_box("GuardCoreGem", (0.036, 0.046, 0.028), (0.39, 0.0, 0.0), mat=pal["accent"], bevel=0.002),
        add_box("GuardWingT", (0.085, 0.016, 0.044), (0.41, 0.0, 0.042), rot=(0.0, -28.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("GuardWingB", (0.085, 0.016, 0.044), (0.41, 0.0, -0.042), rot=(0.0, 28.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("GuardWingGlowT", (0.062, 0.020, 0.008), (0.415, 0.0, 0.056), rot=(0.0, -28.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("GuardWingGlowB", (0.062, 0.020, 0.008), (0.415, 0.0, -0.056), rot=(0.0, 28.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_cyl("SpearBlade", 0.036, 0.34, (0.59, 0.0, 0.0), mat=pal["accent"], segs=4, radius2=0.002),
        add_box("SpearSpine", (0.24, 0.014, 0.024), (0.52, 0.0, 0.0), mat=pal["slate"], bevel=0.002),
        add_tube_ring("ShaftGlow", 0.021, 0.016, 0.014, (0.26, 0.0, 0.0), segs=12, mat=pal["accent"]),
    ]
    parts.extend(add_vent_row("SpearFuller", 0.45, 0.57, 0.008, 0.0, 3, (0.024, 0.004, 0.008), pal["titanium"]))
    parts.extend(add_bolt_pair("SpearGuardPin", 0.39, 0.022, 0.020, 0.0045, pal["titanium"]))
    parts.extend(add_bolt_pair("SpearGuardPinB", 0.39, 0.022, -0.020, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "lance_spear")


def build_quake_maul():
    """42. Quake-Maul — Colossal Kinetic Seismic Warhammer with Glowing Impact Plates."""
    pal = create_palette((255, 152, 32))
    parts: list[bpy.types.Object] = [
        add_cyl("MaulShaft", 0.022, 0.90, (-0.06, 0.0, 0.0), mat=pal["slate"], segs=12),
        add_cyl("MaulConduit", 0.006, 0.42, (0.10, 0.0, 0.024), mat=pal["accent"], segs=8),
        add_cyl("GripRear", 0.026, 0.22, (-0.28, 0.0, 0.0), mat=pal["grip"], segs=12),
        add_cyl("GripFront", 0.026, 0.16, (0.08, 0.0, 0.0), mat=pal["grip"], segs=12),
        add_tube_ring("MaulGripBand1", 0.029, 0.024, 0.012, (-0.18, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_tube_ring("MaulGripBand2", 0.029, 0.024, 0.012, (-0.38, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_tube_ring("MaulGripBand3", 0.029, 0.024, 0.012, (0.16, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_cyl("PommelCap", 0.030, 0.045, (-0.52, 0.0, 0.0), mat=pal["titanium"], segs=12),
        add_cyl("PommelSpike", 0.022, 0.056, (-0.568, 0.0, 0.0), mat=pal["accent"], segs=8, radius2=0.004),
        add_box("ShockCollar", (0.085, 0.068, 0.068), (0.31, 0.0, 0.0), mat=pal["gunmetal"], bevel=0.006),
        add_box("HeadTipCap", (0.032, 0.072, 0.088), (0.504, 0.0, 0.0), mat=pal["titanium"], bevel=0.005),
        # Massive Octagonal Beveled Sledgehammer Head + 4 Hydraulic Shock Pistons + Bolted Plates
        add_box("HammerCore", (0.165, 0.145, 0.34), (0.41, 0.0, 0.0), mat=pal["slate"], bevel=0.016),
        add_box("HammerArmor", (0.145, 0.155, 0.22), (0.41, 0.0, 0.0), mat=pal["ivory"], bevel=0.010),
        add_box("ImpactFaceTop", (0.155, 0.135, 0.036), (0.41, 0.0, 0.175), mat=pal["titanium"], bevel=0.006),
        add_box("ImpactFaceBot", (0.155, 0.135, 0.036), (0.41, 0.0, -0.175), mat=pal["titanium"], bevel=0.006),
        add_box("ImpactStudTop", (0.115, 0.095, 0.016), (0.41, 0.0, 0.196), mat=pal["gunmetal"], bevel=0.003),
        add_box("ImpactStudBot", (0.115, 0.095, 0.016), (0.41, 0.0, -0.196), mat=pal["gunmetal"], bevel=0.003),
        add_box("SeismicGlowTop", (0.170, 0.148, 0.022), (0.41, 0.0, 0.138), mat=pal["accent"], bevel=0.003),
        add_box("SeismicGlowBot", (0.170, 0.148, 0.022), (0.41, 0.0, -0.138), mat=pal["accent"], bevel=0.003),
        add_box("CenterCoreGlow", (0.055, 0.162, 0.085), (0.41, 0.0, 0.0), mat=pal["accent"], bevel=0.003),
    ]
    # 4 Hydraulic Kinetic Shock Pistons solidly bridging ShockCollar -> HammerCore Top & Bottom!
    for sy in (-0.042, 0.042):
        for sz in (-1.0, 1.0):
            parts.append(add_cyl(f"ShockPiston_{sy}_{int(sz)}", 0.011, 0.145, (0.315, sy, sz * 0.072), rot=(0.0, sz * 52.0, 0.0), segs=10, mat=pal["titanium"]))
            parts.append(add_cyl(f"ShockSleeve_{sy}_{int(sz)}", 0.016, 0.068, (0.340, sy, sz * 0.092), rot=(0.0, sz * 52.0, 0.0), segs=10, mat=pal["gunmetal"]))
    parts.extend(add_vent_row("MaulHeadVentT", 0.365, 0.455, 0.078, 0.078, 3, (0.022, 0.006, 0.014), pal["slate_dark"]))
    parts.extend(add_vent_row("MaulHeadVentB", 0.365, 0.455, 0.078, -0.078, 3, (0.022, 0.006, 0.014), pal["slate_dark"]))
    parts.extend(add_bolt_pair("MaulCollarBolt", 0.31, 0.036, 0.0, 0.007, pal["titanium"]))
    return finalize_and_export(parts, "quake_maul")


# ============================================================================
# WAVE 2 EXPANSION — 10 NEW UTILITY WEAPONS (14 TOTAL)
# ============================================================================

def build_prism_flash():
    """43. Prism-Flash — Perforated Optical Stun Flashbang Canister."""
    pal = create_palette((244, 249, 255))
    parts: list[bpy.types.Object] = [
        add_cyl("FlashCore", 0.034, 0.138, (0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["accent"]),
        add_cyl("OuterShellTop", 0.044, 0.044, (0.0, 0.0, 0.050), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["ivory"]),
        add_cyl("OuterShellBot", 0.044, 0.044, (0.0, 0.0, -0.050), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["ivory"]),
        add_tube_ring("DiffuserRing", 0.046, 0.036, 0.012, (0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["titanium"]),
        add_tube_ring("BaseBumperRing", 0.046, 0.036, 0.010, (0.0, 0.0, -0.072), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["gunmetal"]),
        add_cyl("FuseHead", 0.024, 0.028, (0.0, 0.0, 0.082), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_cyl("FuseStatusLED", 0.008, 0.010, (0.0, 0.0, 0.098), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["accent"]),
        add_box("SpoonTop", (0.048, 0.014, 0.009), (0.024, 0.0, 0.092), rot=(0.0, 12.0, 0.0), mat=pal["gunmetal"], bevel=0.0015),
        add_box("SpoonArm", (0.009, 0.014, 0.086), (0.050, 0.0, 0.044), mat=pal["gunmetal"], bevel=0.0015),
        add_cyl("SpoonHinge", 0.004, 0.022, (0.016, 0.0, 0.088), rot=(90.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
        add_cyl("PinCotter", 0.004, 0.034, (-0.012, 0.0, 0.082), segs=8, mat=pal["titanium"]),
        add_tube_ring("PinRing", 0.017, 0.012, 0.005, (-0.030, 0.0, 0.082), rot=(90.0, 0.0, 0.0), segs=12, mat=pal["slate"]),
    ]
    for i in range(6):
        ang = i * 60.0
        rad = math.radians(ang)
        cx, cy = math.cos(rad), math.sin(rad)
        parts.append(add_box(f"PortRib_{i}", (0.010, 0.014, 0.068), (cx * 0.041, cy * 0.041, 0.0), rot=(0.0, 0.0, ang), mat=pal["slate"], bevel=0.0015))
        parts.append(add_cyl(f"FlashVentT_{i}", 0.006, 0.012, (cx * 0.043, cy * 0.043, 0.050), rot=(0.0, 90.0, ang), segs=8, mat=pal["slate_dark"]))
        parts.append(add_cyl(f"FlashVentB_{i}", 0.006, 0.012, (cx * 0.043, cy * 0.043, -0.050), rot=(0.0, 90.0, ang), segs=8, mat=pal["slate_dark"]))
    return finalize_and_export(parts, "prism_flash")


def build_cryo_ray():
    """44. Cryo-Ray — Handheld Cryogenic Freeze Ray Projector Pistol."""
    pal = create_palette((56, 189, 248))
    parts: list[bpy.types.Object] = [
        add_box("Body", (0.20, 0.050, 0.066), (-0.01, 0.0, 0.032), mat=pal["ivory"], bevel=0.006),
        add_box("FrostGauge", (0.115, 0.054, 0.010), (-0.01, 0.0, 0.036), mat=pal["accent"], bevel=0.0015),
        add_cyl("CryoTank", 0.024, 0.145, (-0.01, 0.0, 0.084), mat=pal["accent"], segs=14),
        add_cyl("TankCapF", 0.026, 0.016, (0.066, 0.0, 0.084), mat=pal["gunmetal"], segs=12),
        add_cyl("TankCapR", 0.026, 0.016, (-0.086, 0.0, 0.084), mat=pal["gunmetal"], segs=12),
        add_tube_ring("TankBandF", 0.027, 0.023, 0.012, (0.032, 0.0, 0.084), segs=12, mat=pal["titanium"]),
        add_tube_ring("TankBandR", 0.027, 0.023, 0.012, (-0.052, 0.0, 0.084), segs=12, mat=pal["titanium"]),
        add_box("TankMountF", (0.018, 0.032, 0.024), (0.032, 0.0, 0.064), mat=pal["gunmetal"], bevel=0.002),
        add_box("TankMountR", (0.018, 0.032, 0.024), (-0.052, 0.0, 0.064), mat=pal["gunmetal"], bevel=0.002),
        add_cyl("BarrelTube", 0.018, 0.13, (0.14, 0.0, 0.036), mat=pal["slate"], segs=14),
        add_cyl("FrostDish", 0.018, 0.062, (0.225, 0.0, 0.036), mat=pal["titanium"], segs=14, radius2=0.044),
        add_tube_ring("DishGlow", 0.046, 0.036, 0.012, (0.258, 0.0, 0.036), segs=14, mat=pal["accent"]),
        add_cyl("EmitterCorePin", 0.008, 0.072, (0.236, 0.0, 0.036), mat=pal["accent"], segs=10, radius2=0.003),
        add_box("Grip", (0.050, 0.036, 0.125), (-0.072, 0.0, -0.052), rot=(0.0, 18.0, 0.0), mat=pal["grip"], bevel=0.006),
        add_box("GripBaseCap", (0.054, 0.038, 0.012), (-0.092, 0.0, -0.114), rot=(0.0, 18.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        add_box("TriggerGuard", (0.064, 0.018, 0.009), (-0.010, 0.0, -0.038), mat=pal["gunmetal"], bevel=0.0015),
        add_box("TriggerGuardFront", (0.010, 0.018, 0.040), (0.020, 0.0, -0.020), mat=pal["gunmetal"], bevel=0.0015),
        add_box("Trigger", (0.009, 0.009, 0.026), (-0.024, 0.0, -0.018), rot=(0.0, -18.0, 0.0), mat=pal["accent"], bevel=0.001),
        add_box("RearStatusPanel", (0.010, 0.032, 0.028), (-0.112, 0.0, 0.036), mat=pal["optic"], bevel=0.0015),
    ]
    for i in range(3):
        parts.append(add_tube_ring(f"CryoFin_{i}", 0.026, 0.018, 0.008, (0.110 + i * 0.028, 0.0, 0.036), segs=12, mat=pal["titanium"]))
    parts.extend(add_vent_row("CryoBodyVent", -0.065, 0.035, 0.026, 0.016, 3, (0.020, 0.004, 0.008), pal["slate_dark"]))
    parts.extend(add_bolt_pair("CryoRayPin", -0.055, 0.026, 0.042, 0.0045, pal["titanium"]))
    return finalize_and_export(parts, "cryo_ray")


def build_holo_dome():
    """45. Holo-Dome — Deployable Spherical Barrier Disc Emitter."""
    pal = create_palette((0, 229, 255))
    parts: list[bpy.types.Object] = [
        add_cyl("BaseDisc", 0.078, 0.034, (0.0, 0.0, -0.008), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["slate"]),
        add_cyl("BaseAnchorPad", 0.064, 0.010, (0.0, 0.0, -0.028), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["grip"]),
        add_cyl("UpperRing", 0.066, 0.022, (0.0, 0.0, 0.016), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["ivory"]),
        add_tube_ring("CrownBezel", 0.048, 0.038, 0.012, (0.0, 0.0, 0.028), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["titanium"]),
        add_sphere("LensDome", 0.040, (0.0, 0.0, 0.022), segs=16, rings=10, mat=pal["accent"]),
        add_tube_ring("OuterGlow", 0.082, 0.072, 0.010, (0.0, 0.0, -0.006), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["accent"]),
    ]
    for i in range(6):
        ang = i * 60.0
        rad = math.radians(ang)
        cx, cy = math.cos(rad), math.sin(rad)
        parts.append(add_box(f"PetalFin_{i}", (0.028, 0.018, 0.026), (cx * 0.068, cy * 0.068, 0.012), rot=(0.0, 0.0, ang), mat=pal["titanium"], bevel=0.002))
        parts.append(add_cyl(f"PetalBolt_{i}", 0.005, 0.010, (cx * 0.064, cy * 0.064, 0.026), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["gunmetal"]))
        parts.append(add_box(f"EmitterNode_{i}", (0.010, 0.012, 0.010), (cx * 0.080, cy * 0.080, 0.010), rot=(0.0, 0.0, ang), mat=pal["accent"], bevel=0.001))
    return finalize_and_export(parts, "holo_dome")


def build_bounce_pad():
    """46. Bounce-Pad — Portable Kinetic Launch Pad Disc with Spring Rings."""
    pal = create_palette((54, 242, 154))
    parts: list[bpy.types.Object] = [
        add_cyl("LowerPlate", 0.084, 0.018, (0.0, 0.0, -0.026), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["slate"]),
        add_cyl("BaseGripPad", 0.074, 0.008, (0.0, 0.0, -0.037), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["grip"]),
        add_cyl("UpperBouncePlate", 0.076, 0.018, (0.0, 0.0, 0.024), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["ivory"]),
        add_cyl("BounceGlowSurface", 0.058, 0.008, (0.0, 0.0, 0.036), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["accent"]),
        add_tube_ring("BounceInnerRing", 0.042, 0.032, 0.006, (0.0, 0.0, 0.040), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["slate"]),
        add_cyl("BounceCenterHub", 0.020, 0.010, (0.0, 0.0, 0.040), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_tube_ring("SpringCoil", 0.056, 0.044, 0.034, (0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=14, mat=pal["accent"]),
    ]
    for i in range(4):
        ang = i * 90.0 + 45.0
        rad = math.radians(ang)
        cx, cy = math.cos(rad), math.sin(rad)
        parts.append(add_box(f"ShockLeg_{i}", (0.022, 0.022, 0.050), (cx * 0.066, cy * 0.066, 0.0), rot=(0.0, 0.0, ang), mat=pal["titanium"], bevel=0.002))
        parts.append(add_cyl(f"ShockPistonSleeve_{i}", 0.014, 0.026, (cx * 0.066, cy * 0.066, -0.008), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["gunmetal"]))
        parts.append(add_box(f"PadBumper_{i}", (0.018, 0.024, 0.016), (cx * 0.082, cy * 0.082, -0.026), rot=(0.0, 0.0, ang), mat=pal["accent"], bevel=0.002))
    return finalize_and_export(parts, "bounce_pad")


def build_pulse_satchel():
    """47. Pulse-Satchel — Armored Remote C4 Kinetic Charge Pack with LED Keypad."""
    pal = create_palette((255, 84, 68))
    parts: list[bpy.types.Object] = [
        add_box("ChargeBlock", (0.145, 0.098, 0.056), (0.0, 0.0, 0.0), mat=pal["slate"], bevel=0.006),
        add_box("UpperPlate", (0.125, 0.082, 0.016), (0.0, 0.0, 0.032), mat=pal["ivory"], bevel=0.003),
        add_box("StrapL", (0.018, 0.104, 0.064), (-0.046, 0.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("StrapR", (0.018, 0.104, 0.064), (0.046, 0.0, 0.0), mat=pal["titanium"], bevel=0.002),
        add_box("StrapBuckleL", (0.022, 0.030, 0.012), (-0.046, 0.0, 0.038), mat=pal["gunmetal"], bevel=0.002),
        add_box("StrapBuckleR", (0.022, 0.030, 0.012), (0.046, 0.0, 0.038), mat=pal["gunmetal"], bevel=0.002),
        add_box("TimerScreen", (0.048, 0.038, 0.012), (-0.016, 0.014, 0.042), mat=pal["accent"], bevel=0.0015),
        add_box("ArmStatusBar", (0.078, 0.010, 0.008), (0.0, -0.050, 0.006), mat=pal["accent"], bevel=0.001),
        add_cyl("AntennaBase", 0.010, 0.020, (0.060, 0.026, 0.044), rot=(0.0, 0.0, 0.0), segs=10, mat=pal["gunmetal"]),
        add_cyl("AntennaRod", 0.004, 0.072, (0.060, 0.026, 0.082), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
        add_sphere("AntennaLED", 0.008, (0.060, 0.026, 0.118), segs=8, rings=6, mat=pal["accent"]),
    ]
    # 3x2 Tactile Detonator Keypad Buttons + 4 Armored Corner Bumpers
    for kx in range(3):
        for ky in range(2):
            parts.append(add_box(f"KeypadBtn_{kx}_{ky}", (0.010, 0.010, 0.008), (0.014 + kx * 0.014, -0.026 + ky * 0.016, 0.043), mat=pal["gunmetal"], bevel=0.001))
    for sx in (-0.068, 0.068):
        for sy in (-0.046, 0.046):
            parts.append(add_box(f"SatchelCorner_{sx}_{sy}", (0.018, 0.018, 0.060), (sx, sy, 0.0), mat=pal["gunmetal"], bevel=0.003))
    return finalize_and_export(parts, "pulse_satchel")


def build_pulse_horn():
    """48. Pulse-Horn — Sweeping Curved Overdrive Holo War Horn."""
    pal = create_palette((255, 200, 32))
    # Continuous curved widening horn tube via swept circular bmesh rings
    bm = bmesh.new()
    segs = 14
    steps = 10
    rings = []
    for i in range(steps + 1):
        t = i / steps
        ang = math.radians(-55.0 + 110.0 * t)
        cx = -0.10 + 0.24 * t
        cz = -0.02 + 0.095 * (t ** 1.7)
        rad = 0.014 + 0.064 * (t ** 2.1)
        # Tangent normal approximation in XZ
        tilt = math.radians(34.0 * t)
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            ly = math.cos(a) * rad
            lz = math.sin(a) * rad
            vx = cx - math.sin(tilt) * lz
            vz = cz + math.cos(tilt) * lz
            ring.append(bm.verts.new((vx, ly, vz)))
        rings.append(ring)
    for i in range(steps):
        a, b = rings[i], rings[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((a[s], a[sn], b[sn], b[s]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    horn_obj = _finish_bmesh_obj("HornBody", bm, pal["ivory"])

    parts: list[bpy.types.Object] = [
        horn_obj,
        add_cyl("Mouthpiece", 0.018, 0.036, (-0.115, 0.0, -0.022), mat=pal["titanium"], segs=12, radius2=0.013),
        add_tube_ring("MouthpieceLip", 0.022, 0.013, 0.008, (-0.132, 0.0, -0.022), segs=12, mat=pal["accent"]),
        add_tube_ring("HornBand1", 0.028, 0.020, 0.016, (-0.01, 0.0, -0.002), rot=(0.0, 78.0, 0.0), segs=14, mat=pal["slate"]),
        add_tube_ring("HornBand2", 0.048, 0.038, 0.018, (0.072, 0.0, 0.026), rot=(0.0, 66.0, 0.0), segs=14, mat=pal["accent"]),
        add_tube_ring("HornBandMid", 0.036, 0.028, 0.010, (0.032, 0.0, 0.010), rot=(0.0, 72.0, 0.0), segs=14, mat=pal["titanium"]),
        add_tube_ring("BellGlowRim", 0.082, 0.068, 0.018, (0.145, 0.0, 0.076), rot=(0.0, 56.0, 0.0), segs=16, mat=pal["accent"]),
        # Ergonomic Under-Slung Carry Handle + Guard Bar welded cleanly to HornBand1 & HornBand2 + Lanyard Ring
        add_box("HornGripBar", (0.095, 0.020, 0.020), (0.035, 0.0, -0.048), rot=(0.0, -18.0, 0.0), mat=pal["grip"], bevel=0.004),
        add_box("HornGripPostR", (0.016, 0.018, 0.052), (-0.008, 0.0, -0.032), mat=pal["gunmetal"], bevel=0.002),
        add_box("HornGripPostF", (0.016, 0.018, 0.066), (0.074, 0.0, -0.012), mat=pal["gunmetal"], bevel=0.002),
        add_tube_ring("HornLanyard", 0.013, 0.008, 0.006, (-0.065, 0.0, -0.034), rot=(90.0, 0.0, 0.0), segs=10, mat=pal["titanium"]),
        add_sphere("InnerResonator", 0.024, (0.122, 0.0, 0.062), segs=12, rings=8, mat=pal["accent"]),
    ]
    for i in range(4):
        ang = i * 90.0 + 45.0
        rad = math.radians(ang)
        parts.append(add_box(f"BellStrut_{i}", (0.046, 0.010, 0.012), (0.112, math.cos(rad) * 0.056, 0.052 + math.sin(rad) * 0.056), rot=(ang, -26.0, 0.0), mat=pal["titanium"], bevel=0.0015))
    return finalize_and_export(parts, "pulse_horn")


def build_nano_medkit():
    """49. Nano-Kit — Sleek Sport-Tech Nano-Repair Medical Case with Mint Cross."""
    pal = create_palette((54, 242, 154))
    parts: list[bpy.types.Object] = [
        add_box("MedCase", (0.155, 0.072, 0.125), (0.0, 0.0, 0.0), mat=pal["ivory"], bevel=0.012),
        add_box("EdgeBumper", (0.162, 0.026, 0.132), (0.0, 0.0, 0.0), mat=pal["slate"], bevel=0.005),
        add_box("HandleBar", (0.078, 0.018, 0.016), (0.0, 0.0, 0.088), mat=pal["titanium"], bevel=0.003),
        add_box("HandleGrip", (0.054, 0.022, 0.020), (0.0, 0.0, 0.088), mat=pal["grip"], bevel=0.004),
        add_box("HandlePostL", (0.016, 0.018, 0.028), (-0.034, 0.0, 0.072), mat=pal["titanium"], bevel=0.002),
        add_box("HandlePostR", (0.016, 0.018, 0.028), (0.034, 0.0, 0.072), mat=pal["titanium"], bevel=0.002),
        # Luminous Mint Cross Emblem + Framed Medallion Bezel on both front & back faces
        add_box("CrossBezel", (0.088, 0.075, 0.088), (0.0, 0.0, 0.0), mat=pal["slate"], bevel=0.006),
        add_box("CrossV", (0.024, 0.079, 0.072), (0.0, 0.0, 0.0), mat=pal["accent"], bevel=0.002),
        add_box("CrossH", (0.072, 0.079, 0.024), (0.0, 0.0, 0.0), mat=pal["accent"], bevel=0.002),
        add_box("ClaspL", (0.016, 0.042, 0.024), (-0.052, 0.0, 0.064), mat=pal["gunmetal"], bevel=0.002),
        add_box("ClaspR", (0.016, 0.042, 0.024), (0.052, 0.0, 0.064), mat=pal["gunmetal"], bevel=0.002),
        add_box("NanoChargeBar", (0.048, 0.014, 0.008), (0.0, 0.0, 0.066), mat=pal["accent"], bevel=0.001),
        add_box("HingeBotL", (0.022, 0.034, 0.014), (-0.046, 0.0, -0.064), mat=pal["titanium"], bevel=0.002),
        add_box("HingeBotR", (0.022, 0.034, 0.014), (0.046, 0.0, -0.064), mat=pal["titanium"], bevel=0.002),
    ]
    for sx in (-0.074, 0.074):
        for sz in (-0.058, 0.058):
            parts.append(add_box(f"MedCorner_{sx}_{sz}", (0.020, 0.076, 0.020), (sx, 0.0, sz), mat=pal["gunmetal"], bevel=0.004))
    parts.extend(add_bolt_pair("MedClaspRivetL", -0.052, 0.022, 0.064, 0.004, pal["titanium"]))
    parts.extend(add_bolt_pair("MedClaspRivetR", 0.052, 0.022, 0.064, 0.004, pal["titanium"]))
    return finalize_and_export(parts, "nano_medkit")


def build_phase_mine():
    """50. Phase-Mine — Iconic Glowing Subspace Tripmine inside Titanium Cage."""
    pal = create_palette((139, 92, 246))
    parts: list[bpy.types.Object] = [
        add_sphere("InnerCore", 0.044, (0.0, 0.0, 0.0), segs=14, rings=10, mat=pal["accent"]),
        add_box("CrystalCube", (0.105, 0.105, 0.105), (0.0, 0.0, 0.0), mat=pal["glass"], bevel=0.008),
        # 3 Orthogonal Core Stabilization Spindles bridging InnerCore solidly to outer cage!
        add_cyl("CoreAxisX", 0.007, 0.122, (0.0, 0.0, 0.0), rot=(0.0, 90.0, 0.0), segs=8, mat=pal["titanium"]),
        add_cyl("CoreAxisY", 0.007, 0.122, (0.0, 0.0, 0.0), rot=(90.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
        add_cyl("CoreAxisZ", 0.007, 0.122, (0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["titanium"]),
        # 6 Face Emitter Rings centered on each face
        add_tube_ring("FaceRingXp", 0.032, 0.024, 0.008, (0.056, 0.0, 0.0), rot=(0.0, 90.0, 0.0), segs=12, mat=pal["ivory"]),
        add_tube_ring("FaceRingXn", 0.032, 0.024, 0.008, (-0.056, 0.0, 0.0), rot=(0.0, 90.0, 0.0), segs=12, mat=pal["ivory"]),
        add_tube_ring("FaceRingYp", 0.032, 0.024, 0.008, (0.0, 0.056, 0.0), rot=(90.0, 0.0, 0.0), segs=12, mat=pal["ivory"]),
        add_tube_ring("FaceRingYn", 0.032, 0.024, 0.008, (0.0, -0.056, 0.0), rot=(90.0, 0.0, 0.0), segs=12, mat=pal["ivory"]),
        add_tube_ring("FaceRingZp", 0.032, 0.024, 0.008, (0.0, 0.0, 0.056), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["ivory"]),
        add_tube_ring("FaceRingZn", 0.032, 0.024, 0.008, (0.0, 0.0, -0.056), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["ivory"]),
    ]
    # 12 Titanium Cage Frame Bars + 8 Armored Corner Nodes with Luminous Emitter Tips
    d = 0.058
    for sx in (-d, d):
        for sy in (-d, d):
            parts.append(add_box(f"EdgeZ_{sx}_{sy}", (0.014, 0.014, 0.130), (sx, sy, 0.0), mat=pal["slate"], bevel=0.002))
            parts.append(add_box(f"EdgeX_{sx}_{sy}", (0.130, 0.014, 0.014), (0.0, sx, sy), mat=pal["slate"], bevel=0.002))
            parts.append(add_box(f"EdgeY_{sx}_{sy}", (0.014, 0.130, 0.014), (sx, 0.0, sy), mat=pal["slate"], bevel=0.002))
            for sz in (-d, d):
                parts.append(add_box(f"CornerCap_{sx}_{sy}_{sz}", (0.022, 0.022, 0.022), (sx, sy, sz), mat=pal["titanium"], bevel=0.004))
                parts.append(add_sphere(f"CornerLED_{sx}_{sy}_{sz}", 0.007, (sx * 1.05, sy * 1.05, sz * 1.05), segs=6, rings=4, mat=pal["accent"]))
    return finalize_and_export(parts, "phase_mine")


def build_recall_stone():
    """51. Recall-Orb — Spatial Warpstone Faceted Crystal cradled in Twin Gyro Rings."""
    pal = create_palette((139, 92, 246))
    parts: list[bpy.types.Object] = [
        # L1: Faceted Warpstone Crystal Core + Equatorial Belt Collar + Top/Bottom Finial Caps
        add_cyl("GemTop", 0.044, 0.072, (0.0, 0.0, 0.036), rot=(0.0, 0.0, 0.0), segs=6, mat=pal["accent"], radius2=0.003),
        add_cyl("GemBot", 0.003, 0.072, (0.0, 0.0, -0.036), rot=(0.0, 0.0, 0.0), segs=6, mat=pal["accent"], radius2=0.044),
        add_tube_ring("GemWaistBand", 0.048, 0.038, 0.012, (0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segs=6, mat=pal["slate"]),
        add_cyl("FinialCapT", 0.014, 0.016, (0.0, 0.0, 0.072), rot=(0.0, 0.0, 0.0), segs=6, mat=pal["titanium"]),
        add_cyl("FinialCapB", 0.014, 0.016, (0.0, 0.0, -0.072), rot=(0.0, 0.0, 0.0), segs=6, mat=pal["titanium"]),
        # L2 & L3: Twin Concentric Gyro Rings solidly gimbal-linked via Axle Spindles (0 floating rings!)
        add_tube_ring("GyroRingA", 0.072, 0.062, 0.012, (0.0, 0.0, 0.0), rot=(32.0, 24.0, 0.0), segs=18, mat=pal["titanium"]),
        add_tube_ring("GyroRingB", 0.084, 0.074, 0.012, (0.0, 0.0, 0.0), rot=(-38.0, -48.0, 0.0), segs=18, mat=pal["ivory"]),
        add_cyl("GimbalAxisInner", 0.0055, 0.132, (0.0, 0.0, 0.0), rot=(32.0, 114.0, 0.0), segs=8, mat=pal["gunmetal"]),
        add_cyl("GimbalAxisOuter", 0.0055, 0.156, (0.0, 0.0, 0.0), rot=(52.0, -48.0, 0.0), segs=8, mat=pal["gunmetal"]),
    ]
    # 4 Cardinal Emitter Clamp Nodes anchored onto outer ring plane + 2 inner ring pivots
    m_b = Euler((math.radians(-38.0), math.radians(-48.0), 0.0), "XYZ").to_matrix()
    for i in range(4):
        ang = math.radians(i * 90.0)
        p = m_b @ Vector((math.cos(ang) * 0.080, math.sin(ang) * 0.080, 0.0))
        parts.append(add_box(f"RuneNode_{i}", (0.014, 0.014, 0.014), (p.x, p.y, p.z), mat=pal["accent"], bevel=0.002))
    m_a = Euler((math.radians(32.0), math.radians(24.0), 0.0), "XYZ").to_matrix()
    for i in range(2):
        ang = math.radians(i * 180.0 + 90.0)
        p = m_a @ Vector((math.cos(ang) * 0.068, math.sin(ang) * 0.068, 0.0))
        parts.append(add_cyl(f"RingBridgePin_{i}", 0.006, 0.022, (p.x, p.y, p.z), rot=(32.0, 24.0, 0.0), segs=8, mat=pal["titanium"]))
    return finalize_and_export(parts, "recall_stone")


def build_chaos_dice():
    """52. Chaos-Dice — Free In-Match Chamfered Holo-Sport 6-Sided Energy Die."""
    pal = create_palette((250, 204, 21))
    parts: list[bpy.types.Object] = [
        add_box("DieCore", (0.118, 0.118, 0.118), (0.0, 0.0, 0.0), mat=pal["slate"], bevel=0.016),
        add_box("TrimX", (0.122, 0.084, 0.084), (0.0, 0.0, 0.0), mat=pal["ivory"], bevel=0.008),
        add_box("TrimY", (0.084, 0.122, 0.084), (0.0, 0.0, 0.0), mat=pal["ivory"], bevel=0.008),
        add_box("TrimZ", (0.084, 0.084, 0.122), (0.0, 0.0, 0.0), mat=pal["ivory"], bevel=0.008),
        add_box("FaceInsetX", (0.124, 0.068, 0.068), (0.0, 0.0, 0.0), mat=pal["slate_dark"], bevel=0.004),
        add_box("FaceInsetY", (0.068, 0.124, 0.068), (0.0, 0.0, 0.0), mat=pal["slate_dark"], bevel=0.004),
        add_box("FaceInsetZ", (0.068, 0.068, 0.124), (0.0, 0.0, 0.0), mat=pal["slate_dark"], bevel=0.004),
    ]
    # 8 Beveled Brushed-Titanium Corner Bumpers + Recessed Glowing Gold Pips on all 6 faces
    for sx in (-0.052, 0.052):
        for sy in (-0.052, 0.052):
            for sz in (-0.052, 0.052):
                parts.append(add_box(f"DieCorner_{sx}_{sy}_{sz}", (0.020, 0.020, 0.020), (sx, sy, sz), mat=pal["titanium"], bevel=0.004))
    parts.append(add_sphere("PipTop", 0.014, (0.0, 0.0, 0.063), segs=10, rings=6, mat=pal["accent"]))
    parts.append(add_sphere("PipBotA", 0.011, (-0.020, -0.020, -0.063), segs=8, rings=6, mat=pal["accent"]))
    parts.append(add_sphere("PipBotB", 0.011, (0.020, 0.020, -0.063), segs=8, rings=6, mat=pal["accent"]))
    for px in (-0.022, 0.022):
        for pz in (-0.022, 0.022):
            parts.append(add_sphere(f"PipSideYn_{px}_{pz}", 0.010, (px, -0.063, pz), segs=8, rings=6, mat=pal["accent"]))
            parts.append(add_sphere(f"PipSideYp_{px}_{pz}", 0.010, (px, 0.063, pz), segs=8, rings=6, mat=pal["accent"]))
            parts.append(add_sphere(f"PipSideXp_{px}_{pz}", 0.010, (0.063, px, pz), segs=8, rings=6, mat=pal["accent"]))
            parts.append(add_sphere(f"PipSideXn_{px}_{pz}", 0.010, (-0.063, px, pz), segs=8, rings=6, mat=pal["accent"]))
    parts.append(add_sphere("PipSideYn_C", 0.010, (0.0, -0.063, 0.0), segs=8, rings=6, mat=pal["accent"]))
    return finalize_and_export(parts, "chaos_dice")


# ============================================================================
# WAVE-4 FINAL 3 WIKI CONTRABAND / LTM WEAPONS (55/55 COMPLETE WIKI PARITY)
# ============================================================================

def build_scepter_nova():
    """53. Nova-Scepter — Holo-Sport Arcane Energy Caster Staff-Carbine with Gyro Emitter."""
    pal = create_palette((167, 139, 250))
    parts: list[bpy.types.Object] = [
        # L1: PrimaryFrame (Octagonal Carbon Staff Core + Ceramic Emitter Shroud + Counterbalance Pommel)
        add_cyl("StaffShaft", 0.019, 0.78, (-0.03, 0.0, 0.020), mat=pal["slate"], segs=8),
        add_box("EmitterShroud", (0.21, 0.068, 0.074), (0.26, 0.0, 0.022), mat=pal["ivory"], bevel=0.007),
        add_box("ShroudCore", (0.19, 0.072, 0.030), (0.26, 0.0, 0.022), mat=pal["slate_dark"], bevel=0.002),
        add_cyl("PommelCap", 0.028, 0.068, (-0.435, 0.0, 0.020), mat=pal["ivory"], segs=12, radius2=0.020),
        add_sphere("PommelOrb", 0.020, (-0.475, 0.0, 0.020), segs=12, rings=8, mat=pal["accent"]),
        # L2: StructuralSubAssemblies (Plasma Spindle, Faceted Nova Crystal Core, Gyro Rings, Ergonomic Grips)
        add_cyl("EmitterSpindle", 0.014, 0.14, (0.40, 0.0, 0.022), mat=pal["titanium"], segs=10),
        add_cyl("NovaCrystalF", 0.036, 0.058, (0.485, 0.0, 0.022), mat=pal["accent"], segs=6, radius2=0.004),
        add_cyl("NovaCrystalR", 0.004, 0.058, (0.427, 0.0, 0.022), mat=pal["accent"], segs=6, radius2=0.036),
        add_tube_ring("GyroRingInner", 0.068, 0.058, 0.012, (0.456, 0.0, 0.022), rot=(0.0, 90.0, 0.0), segs=18, mat=pal["titanium"]),
        add_tube_ring("GyroRingOuter", 0.084, 0.075, 0.010, (0.456, 0.0, 0.022), rot=(28.0, 90.0, 0.0), segs=18, mat=pal["accent"]),
        add_cyl("ForeGripWrap", 0.024, 0.145, (0.085, 0.0, 0.020), mat=pal["grip"], segs=12),
        add_cyl("RearGripWrap", 0.024, 0.145, (-0.235, 0.0, 0.020), mat=pal["grip"], segs=12),
        # L3: MechanicalJoinery (4 Crown Prongs solidly anchoring GyroRingInner + Sight Arch + Collars)
        add_cyl("CollarMid", 0.027, 0.034, (-0.075, 0.0, 0.020), mat=pal["gunmetal"], segs=12),
        add_cyl("CollarFront", 0.029, 0.028, (0.165, 0.0, 0.020), mat=pal["titanium"], segs=12),
        add_box("SightArchBase", (0.048, 0.040, 0.016), (0.21, 0.0, 0.066), mat=pal["gunmetal"], bevel=0.002),
        add_tube_ring("SightRing", 0.022, 0.016, 0.016, (0.21, 0.0, 0.090), segs=14, mat=pal["titanium"]),
        add_box("SightReticle", (0.005, 0.004, 0.014), (0.21, 0.0, 0.088), mat=pal["accent"], bevel=0.0005),
        # L4: SurfaceMicroDetails (Luminous Energy Conduits & Grip Trim Rings)
        add_box("TopConduit", (0.46, 0.010, 0.009), (-0.06, 0.0, 0.042), mat=pal["accent"], bevel=0.001),
        add_box("SideConduitL", (0.17, 0.006, 0.011), (0.26, -0.036, 0.022), mat=pal["accent"], bevel=0.001),
        add_box("SideConduitR", (0.17, 0.006, 0.011), (0.26, 0.036, 0.022), mat=pal["accent"], bevel=0.001),
        add_tube_ring("GripTrim1", 0.026, 0.021, 0.008, (0.012, 0.0, 0.020), segs=12, mat=pal["accent"]),
        add_tube_ring("GripTrim2", 0.026, 0.021, 0.008, (-0.308, 0.0, 0.020), segs=12, mat=pal["accent"]),
    ]
    # 4 Curved Crown Prongs + Radial Bridge Struts connecting Shroud -> GyroRingInner -> GyroRingOuter (0 floating parts!)
    for i in range(4):
        ang = math.radians(i * 90.0 + 45.0)
        cy, cz = math.cos(ang), math.sin(ang)
        parts.append(add_box(f"CrownProng_{i}", (0.16, 0.014, 0.014), (0.395, cy * 0.046, 0.022 + cz * 0.046), rot=(math.degrees(ang), 0.0, 0.0), mat=pal["titanium"], bevel=0.002))
        parts.append(add_cyl(f"GyroStrut_{i}", 0.006, 0.042, (0.456, cy * 0.062, 0.022 + cz * 0.062), rot=(90.0 - math.degrees(ang), 0.0, 0.0), segs=8, mat=pal["gunmetal"]))
    parts.extend(add_vent_row("ScepterVent", 0.19, 0.31, 0.035, 0.044, 3, (0.022, 0.005, 0.008), pal["slate_dark"]))
    parts.extend(add_bolt_pair("ScepterBolt", 0.21, 0.036, 0.010, 0.005, pal["titanium"]))
    return finalize_and_export(parts, "scepter_nova")


def build_shard_edge():
    """54. Shard-Edge — Faceted Holo-Crystal Backstab Dagger (Glast Shard, 150 Crit)."""
    pal = create_palette((186, 230, 253))
    # Continuous sculpted crystal blade spearhead + glowing internal prism edge
    blade_sections = [
        (-0.010, 0.030, -0.022, 0.010, 0.008),
        (0.080, 0.034, -0.026, 0.011, 0.007),
        (0.200, 0.030, -0.024, 0.009, 0.005),
        (0.320, 0.022, -0.016, 0.006, 0.003),
        (0.420, 0.006, -0.004, 0.002, 0.001),
    ]
    edge_sections = [
        (0.005, -0.014, -0.030, 0.005, 0.0015),
        (0.100, -0.016, -0.034, 0.005, 0.0015),
        (0.220, -0.014, -0.031, 0.004, 0.0012),
        (0.340, -0.008, -0.021, 0.003, 0.0010),
        (0.432, 0.002, -0.002, 0.0015, 0.0008),
    ]
    parts: list[bpy.types.Object] = [
        # L1: Faceted Translucent Crystal Blade + Tang Core
        add_swept_ribbon("CrystalBlade", blade_sections, pal["optic"], bevel_edge=True),
        add_swept_ribbon("CrystalEdge", edge_sections, pal["accent"], bevel_edge=True),
        add_box("PrismCoreSpine", (0.31, 0.010, 0.014), (0.165, 0.0, 0.004), mat=pal["accent"], bevel=0.002),
        add_box("TangCore", (0.21, 0.024, 0.036), (-0.115, 0.0, 0.002), mat=pal["slate"], bevel=0.004),
        # L2: Ergonomic Hilt Wrap + Swept Guard Fins + Pommel Crystal
        add_box("HiltGrip", (0.155, 0.028, 0.040), (-0.115, 0.0, 0.002), mat=pal["grip"], bevel=0.005),
        add_box("GuardFinTop", (0.032, 0.020, 0.068), (0.005, 0.0, 0.044), rot=(0.0, -24.0, 0.0), mat=pal["ivory"], bevel=0.003),
        add_box("GuardFinBot", (0.032, 0.020, 0.058), (0.005, 0.0, -0.038), rot=(0.0, 24.0, 0.0), mat=pal["ivory"], bevel=0.003),
        # L3: Twin Bolted Crystal Clamps + Pommel Collar + Faceted Pommel Shard
        add_box("ClampCollar1", (0.034, 0.032, 0.064), (0.012, 0.0, 0.004), mat=pal["titanium"], bevel=0.003),
        add_box("ClampCollar2", (0.026, 0.028, 0.056), (0.064, 0.0, 0.004), mat=pal["gunmetal"], bevel=0.002),
        add_box("PommelCollar", (0.024, 0.030, 0.042), (-0.222, 0.0, 0.002), mat=pal["titanium"], bevel=0.003),
        add_cyl("PommelCrystal", 0.020, 0.054, (-0.256, 0.0, 0.002), mat=pal["accent"], segs=6, radius2=0.003),
        # L4: Micro Accent Pips & Hilt Ribs
        add_box("GuardGlow", (0.016, 0.035, 0.014), (0.012, 0.0, 0.004), mat=pal["accent"], bevel=0.001),
    ]
    for i in range(4):
        rx = -0.058 - i * 0.036
        parts.append(add_box(f"ShardRib_{i}", (0.012, 0.031, 0.042), (rx, 0.0, 0.002), rot=(0.0, 18.0, 0.0), mat=pal["slate"], bevel=0.0015))
    parts.extend(add_bolt_pair("ShardClampPin1", 0.012, 0.017, 0.022, 0.004, pal["accent"]))
    parts.extend(add_bolt_pair("ShardClampPin2", 0.064, 0.015, 0.004, 0.0035, pal["titanium"]))
    return finalize_and_export(parts, "shard_edge")


def build_vital_elixir():
    """55. Vital-Elixir — VNG-Safe Faceted Holo-Sport Bio-Energy Recovery Flask."""
    pal = create_palette((54, 242, 154))
    parts: list[bpy.types.Object] = [
        # L1: Faceted Octagonal Containment Glass + Armored Base Cup + Ceramic Neck Collar
        add_cyl("FlaskGlass", 0.054, 0.132, (0.0, 0.0, 0.000), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["glass"]),
        add_cyl("BaseCup", 0.060, 0.042, (0.0, 0.0, -0.066), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["slate"]),
        add_cyl("NeckCollar", 0.040, 0.036, (0.0, 0.0, 0.074), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["ivory"], radius2=0.032),
        # L2: Luminous Mint Bio-Energy Core + Ergonomic Grip Band + Flip-Top Dispenser Valve
        add_cyl("ElixirCore", 0.040, 0.106, (0.0, 0.0, -0.004), rot=(0.0, 0.0, 0.0), segs=8, mat=pal["accent"]),
        add_cyl("GripBand", 0.062, 0.038, (0.0, 0.0, -0.044), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["grip"]),
        add_cyl("ValveCap", 0.032, 0.028, (0.0, 0.0, 0.102), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        add_box("FlipTrigger", (0.044, 0.018, 0.014), (0.022, 0.0, 0.114), rot=(0.0, -14.0, 0.0), mat=pal["gunmetal"], bevel=0.002),
        # L3: Protective Roll-Cage Mid Ring + Neck Seal + Bottom Stabilizer Flange
        add_tube_ring("MidCageRing", 0.062, 0.053, 0.012, (0.0, 0.0, 0.006), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["gunmetal"]),
        add_tube_ring("SealRing", 0.046, 0.036, 0.010, (0.0, 0.0, 0.058), rot=(0.0, 0.0, 0.0), segs=14, mat=pal["titanium"]),
        add_cyl("BaseFlange", 0.064, 0.010, (0.0, 0.0, -0.088), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["titanium"]),
        # L4: Luminous Meniscus Ring + Cap Pulse Ring + Dosage Gauge Bar
        add_tube_ring("MeniscusRing", 0.058, 0.048, 0.008, (0.0, 0.0, 0.032), rot=(0.0, 0.0, 0.0), segs=16, mat=pal["accent"]),
        add_tube_ring("CapPulse", 0.024, 0.016, 0.008, (0.0, 0.0, 0.118), rot=(0.0, 0.0, 0.0), segs=12, mat=pal["accent"]),
        add_box("DoseGauge", (0.010, 0.012, 0.072), (0.058, 0.0, 0.004), mat=pal["accent"], bevel=0.0015),
    ]
    # 4 Protective Vertical Brushed-Titanium Roll-Cage Struts solidly joining BaseCup -> NeckCollar
    for i in range(4):
        ang = math.radians(i * 90.0 + 45.0)
        parts.append(add_box(f"CageRib_{i}", (0.012, 0.012, 0.138), (math.cos(ang) * 0.057, math.sin(ang) * 0.057, 0.004), rot=(0.0, 0.0, math.degrees(ang)), mat=pal["titanium"], bevel=0.0015))
    return finalize_and_export(parts, "vital_elixir")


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


def render_grid_sheet(
    items: list[tuple[str, str, str, object]],
    out_path: Path,
    num_cols: int,
    num_rows: int,
    res_x: int,
    res_y: int,
    samples: int = 24,
) -> None:
    clear_scene()
    scene = setup_cycles_studio(res_x=res_x, res_y=res_y, samples=samples)
    cell_x = 1.15
    cell_z = 0.72
    x0 = -0.5 * (num_cols - 1) * cell_x
    z0 = 0.5 * (num_rows - 1) * cell_z

    compact_throwables = {
        "pulse_orb", "prism_smoke", "solar_pool", "prism_flash", "holo_dome",
        "bounce_pad", "pulse_satchel", "nano_medkit", "phase_mine", "recall_stone", "chaos_dice", "vital_elixir",
    }
    angled_front_34 = {"aegis_shield", "holo_dome", "bounce_pad", "pulse_satchel", "nano_medkit", "phase_mine", "recall_stone", "chaos_dice"}
    side_34 = {"bolt_xbow", "kinetic_sling", "pulse_gauntlets", "twin_darts", "holo_trowel", "vital_elixir"}

    for idx, (wid, _label, _slot, _fn) in enumerate(items):
        row = idx // num_cols
        col = idx % num_cols
        px = x0 + col * cell_x
        pz = z0 - row * cell_z

        if wid == "aegis_shield":
            rot_z, rot_x, span = 142.0, 0.0, 0.54
        elif wid == "vital_elixir":
            rot_z, rot_x, span = -56.0, 14.0, 0.44
        elif wid in angled_front_34:
            rot_z, rot_x, span = -52.0, 20.0, 0.44
        elif wid in side_34:
            rot_z, rot_x, span = -64.0, 18.0, 0.78
        elif wid in compact_throwables:
            rot_z, rot_x, span = -90.0, 10.0, 0.44
        elif wid == "arc_bow":
            rot_z, rot_x, span = -90.0, 0.0, 0.58
        else:
            rot_z, rot_x, span = -90.0, 0.0, 0.86

        import_glb_centered(OUT_WEAPONS / f"{wid}.glb", rot_z, rot_x, span, (px, 0.0, pz))

    ortho_w = num_cols * cell_x + 0.55
    render_camera(scene, out_path, (0.0, -5.2, 0.0), (0.0, 0.0, 0.0), ortho_scale=ortho_w)


def main() -> None:
    primaries = [
        ("akv_pulse", "AK-V Pulse", "Primary", build_akv_pulse),
        ("burst_vx", "Burst-VX", "Primary", build_burst_vx),
        ("breach_12", "Breach-12", "Primary", build_breach_12),
        ("rail_x50", "Rail-X50", "Primary", build_rail_x50),
        ("arc_bow", "Arc-Bow", "Primary", build_arc_bow),
        ("bolt_xbow", "Bolt-XBow", "Primary", build_bolt_xbow),
        ("hybrid_edge", "Hybrid-Edge", "Primary", build_hybrid_edge),
        ("nova_rpg", "Nova-RPG", "Primary", build_nova_rpg),
        ("lynx_smg", "Lynx-SMG", "Primary", build_lynx_smg),
        ("prism_rifle", "Prism-Rifle", "Primary", build_prism_rifle),
        ("solar_stream", "Solar-Stream", "Primary", build_solar_stream),
        ("arc_launcher", "Arc-Launcher", "Primary", build_arc_launcher),
        ("titan_gatling", "Titan-Gatling", "Primary", build_titan_gatling),
        ("chroma_marker", "Chroma-Marker", "Primary", build_chroma_marker),
        ("vortex_pulse", "Vortex-Pulse", "Primary", build_vortex_pulse),
        ("cryo_carbine", "Cryo-Carbine", "Primary", build_cryo_carbine),
        ("scepter_nova", "Nova-Scepter", "Primary", build_scepter_nova),
    ]
    secondaries = [
        ("volt_19", "Volt-19", "Secondary", build_volt_19),
        ("uzi_flux", "Uzi-Flux", "Secondary", build_uzi_flux),
        ("apex_revolver", "Apex-6", "Secondary", build_apex_revolver),
        ("ion_beam", "Ion-Beam", "Secondary", build_ion_beam),
        ("twin_darts", "Twin-Darts", "Secondary", build_twin_darts),
        ("ember_flare", "Ember-Flare", "Secondary", build_ember_flare),
        ("stub_12", "Stub-12", "Secondary", build_stub_12),
        ("vector_spray", "Vector-5", "Secondary", build_vector_spray),
        ("exo_blaster", "Exo-Blaster", "Secondary", build_exo_blaster),
        ("kinetic_sling", "Kinetic-Sling", "Secondary", build_kinetic_sling),
        ("phase_warper", "Phase-Warper", "Secondary", build_phase_warper),
        ("prism_cannon", "Prism-Cannon", "Secondary", build_prism_cannon),
    ]
    melees = [
        ("aero_katana", "Aero-Katana", "Melee", build_aero_katana),
        ("vortex_scythe", "Vortex-Scythe", "Melee", build_vortex_scythe),
        ("shade_dagger", "Shade-Blade", "Melee", build_shade_dagger),
        ("aegis_shield", "Aegis-Shield", "Melee", build_aegis_shield),
        ("pulse_gauntlets", "Pulse-Fists", "Melee", build_pulse_gauntlets),
        ("cleave_axe", "Cleave-Axe", "Melee", build_cleave_axe),
        ("rev_saw", "Rev-Saw", "Melee", build_rev_saw),
        ("holo_trowel", "Holo-Trowel", "Melee", build_holo_trowel),
        ("lance_spear", "Lance-Spear", "Melee", build_lance_spear),
        ("quake_maul", "Quake-Maul", "Melee", build_quake_maul),
        ("shard_edge", "Shard-Edge", "Melee", build_shard_edge),
    ]
    utilities = [
        ("pulse_orb", "Pulse-Orb", "Utility", build_pulse_orb),
        ("prism_smoke", "Prism-Smoke", "Utility", build_prism_smoke),
        ("solar_pool", "Solar-Pool", "Utility", build_solar_pool),
        ("grapple_hook", "Grapple-Hook", "Utility", build_grapple_hook),
        ("prism_flash", "Prism-Flash", "Utility", build_prism_flash),
        ("cryo_ray", "Cryo-Ray", "Utility", build_cryo_ray),
        ("holo_dome", "Holo-Dome", "Utility", build_holo_dome),
        ("bounce_pad", "Bounce-Pad", "Utility", build_bounce_pad),
        ("pulse_satchel", "Pulse-Satchel", "Utility", build_pulse_satchel),
        ("pulse_horn", "Pulse-Horn", "Utility", build_pulse_horn),
        ("nano_medkit", "Nano-Kit", "Utility", build_nano_medkit),
        ("phase_mine", "Phase-Mine", "Utility", build_phase_mine),
        ("recall_stone", "Recall-Orb", "Utility", build_recall_stone),
        ("chaos_dice", "Chaos-Dice", "Utility", build_chaos_dice),
        ("vital_elixir", "Vital-Elixir", "Utility", build_vital_elixir),
    ]

    builders = primaries + secondaries + melees + utilities
    core16 = primaries[:4] + secondaries[:4] + melees[:4] + utilities[:4]

    manifest_assets = []
    fbx_count = 0
    for wid, label, slot, fn in builders:
        clear_scene()
        _obj, glb_path, tris, dims = fn()
        size_kb = round(glb_path.stat().st_size / 1024.0, 2)
        fbx_path = OUT_WEAPONS_FBX / f"{wid}.fbx"
        fbx_info = ""
        entry: dict[str, object] = {
            "id": wid,
            "name": label,
            "slot": slot,
            "path": f"assets/weapons/{wid}.glb",
            "triangles": tris,
            "size_kb": size_kb,
            "dimensions_m": {"x": dims[0], "y": dims[1], "z": dims[2]},
            "orientation": "-Z forward, +Y up (glTF 2.0 / Roblox standard)",
            "license": "original-procedural",
            "generator": "Blender 5.3.0 (RISEVALS Principal Hard-Surface Pack: 55 GLB + 12 Hierarchical FBX)",
        }
        if fbx_path.exists():
            fbx_kb = round(fbx_path.stat().st_size / 1024.0, 2)
            entry["fbxPath"] = f"assets/weapons_fbx/{wid}.fbx"
            entry["fbxSizeKb"] = fbx_kb
            fbx_count += 1
            fbx_info = f" | FBX={fbx_kb:6.2f} KB"
        print(f"EXPORTED {wid:16s} [{slot:9s}]: {tris:4d} tris | {size_kb:6.2f} KB{fbx_info} | dims={dims}")
        manifest_assets.append(entry)

        # Always refresh Hero AK-V Pulse 2-angle studio renders with Principal Bevel + WeightedNormal shading
        if wid == "akv_pulse":
            scene = setup_cycles_studio(res_x=1600, res_y=900, samples=26)
            render_camera(scene, OUT_PREVIEWS / "akv_pulse_side.png", (1.76, 0.12, -0.02), (0.0, 0.12, -0.02), lens=50.0)
            render_camera(scene, OUT_PREVIEWS / "akv_pulse_34.png", (1.22, 0.92, 0.36), (0.0, 0.10, -0.02), lens=48.0)

    if os.environ.get("SKIP_FULL_GRIDS") != "1":
        # 1. Core 16 Flagship 4x4 Showcase Wall
        render_grid_sheet(core16, OUT_PREVIEWS / "weapons_lineup.png", 4, 4, 1920, 1200, samples=18)

        # 2. Part 1 Showcase Wall: ALL 29 Primaries (17) + Secondaries (12) in clean 6x5 grid
        render_grid_sheet(primaries + secondaries, OUT_PREVIEWS / "weapons_lineup_part1.png", 6, 5, 2160, 1440, samples=18)

        # 3. Part 2 Showcase Wall: ALL 26 Melees (11) + Utilities (15) in clean 7x4 grid
        render_grid_sheet(melees + utilities, OUT_PREVIEWS / "weapons_lineup_part2.png", 7, 4, 2240, 1180, samples=18)

    # 4. 2x2 Dramatic 3/4 Hero Showcase of 4 Flagship Hard-Surface Weapons
    clear_scene()
    scene = setup_cycles_studio(res_x=1600, res_y=1000, samples=26)
    hero_picks = [
        ("titan_gatling", (-0.95, 0.0, 0.52), -66.0, 12.0, 1.26),
        ("hybrid_edge", (0.95, 0.0, 0.52), -68.0, 10.0, 1.28),
        ("cryo_carbine", (-0.95, 0.0, -0.52), -68.0, 10.0, 1.28),
        ("quake_maul", (0.95, 0.0, -0.52), -64.0, 14.0, 1.26),
    ]
    for wid, pos, rz, rx, span in hero_picks:
        import_glb_centered(OUT_WEAPONS / f"{wid}.glb", rz, rx, span, pos)
    render_camera(scene, OUT_PREVIEWS / "weapons_flagship_sheet.png", (0.0, -4.4, 0.06), (0.0, 0.0, 0.0), ortho_scale=3.45)

    manifest = {
        "schemaVersion": 5,
        "project": "RISEVALS",
        "weaponCount": len(manifest_assets),
        "fbxFlagshipCount": fbx_count,
        "maxTriangleBudget": 4000,
        "licensePolicy": "100% original procedural Holo-Sport Principal Hard-Surface assets, VNG-safe, zero copyrighted third-party meshes",
        "assets": manifest_assets,
    }
    OUT_MANIFEST.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"MANIFEST WRITTEN ({len(manifest_assets)} GLBs + {fbx_count} FBXs): {OUT_MANIFEST}")


if __name__ == "__main__":
    main()
