"""Shared sculpted Honorverse 3D hull geometry kit, 55/45 PBR livery system, and glTF (.glb) exporter.

Designed for real-time rendering in Godot 4.8 Forward+ Metal via Ship3DLayer:
- Ship local axes (exported with export_yup=False so Blender axes match Godot 1:1):
    +X = bow (forward), -X = stern (aft)
    +Y = port, -Y = starboard
    +Z = dorsal (camera-facing at 0 deg roll), -Z = ventral
- Final exported model is centered at origin and normalized so total X length == 1.0.
- All materials use glTF-native Principled BSDF (metallic, roughness, emission) so they
  render identically in Godot without relying on Blender-only procedural shader nodes.
"""

import math
import os
import bpy
import bmesh
from mathutils import Matrix, Vector


# ---------- 55/45 Paint PBR Material Palette ----------

def _srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _hex_rgba(hex_str, alpha=1.0):
    h = hex_str.lstrip("#")
    r = _srgb_to_linear(int(h[0:2], 16) / 255.0)
    g = _srgb_to_linear(int(h[2:4], 16) / 255.0)
    b = _srgb_to_linear(int(h[4:6], 16) / 255.0)
    return (r, g, b, alpha)


def make_pbr_mat(name, hex_color, metallic=0.35, roughness=0.38, emit_hex=None, emit_strength=0.0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if bsdf is None:
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = _hex_rgba(hex_color)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emit_hex and emit_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = _hex_rgba(emit_hex)
            bsdf.inputs["Emission Strength"].default_value = emit_strength
        elif "Emission" in bsdf.inputs:
            bsdf.inputs["Emission"].default_value = _hex_rgba(emit_hex)
    return mat


def build_rmn_palette():
    """Royal Manticoran Navy high-contrast 55/45 livery palette."""
    return build_faction_palette("manticore")


def build_faction_palette(faction_key):
    """Returns a glTF-native high-contrast ~55% paint / ~45% whitespace PBR palette per faction.

    Material naming convention (audited by finalize_and_export_glb):
    - '*Paint*' -> counts toward colored livery paint (~55% +/- 10%)
    - '*White*' / '*Pearl*' -> counts toward light hull plating / whitespace (~45% +/- 10%)
    - everything else -> recessed gunmetal, metallic trim, emissive impeller/bridge accents
    """
    specs = {
        "manticore": {
            "prefix": "RMN",
            "paint_primary":   ("#1F5E48", 0.36, 0.35),
            "paint_secondary": ("#143D32", 0.46, 0.32),
            "paint_accent":    ("#2D7A5E", 0.32, 0.34),
            "hull_white":      ("#DDE2E8", 0.22, 0.36),
            "hull_pearl":      ("#BFC8D2", 0.28, 0.40),
            "gunmetal":        ("#252D36", 0.78, 0.42),
            "gold":            ("#D9A93E", 0.88, 0.24),
            "emit_impeller":   ("#56E0FF", "#4AE0FF", 2.6),
            "emit_bridge":     ("#FFD26A", "#FFCC55", 2.4),
            "emit_thruster":   ("#66C8FF", "#55C2FF", 2.0),
        },
        "haven": {
            "prefix": "RHN",
            "paint_primary":   ("#8C2626", 0.34, 0.42),  # Republican Crimson Red
            "paint_secondary": ("#4A2024", 0.48, 0.44),  # Dark Oxide-Crimson armor belt
            "paint_accent":    ("#B33A2E", 0.30, 0.38),  # Bright Revolutionary Vermilion
            "hull_white":      ("#CFD3D8", 0.28, 0.44),  # Cast Industrial Light-Steel
            "hull_pearl":      ("#AEB4BC", 0.34, 0.46),  # Weathered Battleship Grey
            "gunmetal":        ("#26282E", 0.80, 0.44),
            "gold":            ("#C88E3C", 0.82, 0.30),  # Industrial Brass trim
            "emit_impeller":   ("#FF8C2B", "#FF7B1C", 2.8),  # Fiery Orange-Amber impeller coils
            "emit_bridge":     ("#FFE08A", "#FFD266", 2.3),
            "emit_thruster":   ("#FF9940", "#FF8826", 2.2),
        },
        "andermani": {
            "prefix": "IAN",
            "paint_primary":   ("#2B3D54", 0.52, 0.32),  # Imperial Prussian Steel-Blue
            "paint_secondary": ("#6E1F2A", 0.42, 0.34),  # Imperial Burgundy-Crimson accent armor
            "paint_accent":    ("#3E5878", 0.48, 0.30),  # Bright Steel-Slate
            "hull_white":      ("#D8DEE6", 0.32, 0.32),  # Brushed Silver-White Titanium
            "hull_pearl":      ("#B8C2CE", 0.38, 0.36),  # Cool Imperial Silver
            "gunmetal":        ("#1F252E", 0.82, 0.38),
            "gold":            ("#D4A642", 0.90, 0.22),  # Burnished Imperial Brass-Gold
            "emit_impeller":   ("#68E4FF", "#58DCFF", 2.6),  # Ice-Cyan impeller rings
            "emit_bridge":     ("#FFC85C", "#FFB840", 2.5),  # Warm Amber bridge/CLAC bays
            "emit_thruster":   ("#78D4FF", "#66C8FF", 2.0),
        },
        "silesia": {
            "prefix": "SCN",
            "paint_primary":   ("#4E5B3C", 0.34, 0.46),  # Frontier Olive-Drab
            "paint_secondary": ("#38402C", 0.44, 0.48),  # Deep Khaki-Gunmetal
            "paint_accent":    ("#6A784C", 0.30, 0.44),  # Weathered Moss-Olive
            "hull_white":      ("#D6D2C4", 0.24, 0.46),  # Warm Weathered Bone-Grey
            "hull_pearl":      ("#B8B4A4", 0.30, 0.48),  # Dusty Khaki-Grey
            "gunmetal":        ("#292B26", 0.76, 0.46),
            "gold":            ("#D89E28", 0.65, 0.34),  # Ochre-Yellow hazard & bronze trim
            "emit_impeller":   ("#5CE8B8", "#48E0AC", 2.6),  # Seafoam-Mint impeller drums
            "emit_bridge":     ("#FFCC55", "#FFBE3B", 2.3),
            "emit_thruster":   ("#FF9E38", "#FF8820", 2.5),  # Glowing amber-orange twin stern bells (intro painting)
        },
        "grayson": {
            "prefix": "GSN",
            "paint_primary":   ("#244A78", 0.40, 0.34),  # Grayson Cerulean-Navy Blue
            "paint_secondary": ("#183254", 0.50, 0.34),  # Deep Steadholder Navy
            "paint_accent":    ("#34669E", 0.36, 0.32),  # Bright Sky-Navy
            "hull_white":      ("#DFE6EE", 0.24, 0.34),  # Bright Cool-White Armor
            "hull_pearl":      ("#C2CDD9", 0.30, 0.38),  # Slate-Silver Plating
            "gunmetal":        ("#232B36", 0.78, 0.40),
            "gold":            ("#CFA044", 0.86, 0.26),  # Antique Brass-Gold
            "emit_impeller":   ("#8CE8FF", "#76E0FF", 2.6),  # Pale Ice-Blue impeller strips
            "emit_bridge":     ("#FFD670", "#FFC954", 2.4),
            "emit_thruster":   ("#80D4FF", "#6AC8FF", 2.1),
        },
        "solarian": {
            "prefix": "SLN",
            "paint_primary":   ("#1E3E8C", 0.42, 0.30),  # Royal Solarian Cobalt-Blue
            "paint_secondary": ("#142960", 0.52, 0.30),  # Deep League Ultramarine
            "paint_accent":    ("#2F58B8", 0.38, 0.28),  # Ceremonial Azure
            "hull_white":      ("#E6EAF0", 0.32, 0.28),  # Gleaming Platinum-White Titanium
            "hull_pearl":      ("#CCD3DE", 0.38, 0.32),  # Pearlescent Silver
            "gunmetal":        ("#252B38", 0.80, 0.36),
            "gold":            ("#DFB458", 0.92, 0.20),  # Champagne Bronze-Gold
            "emit_impeller":   ("#5CEEFF", "#48E6FF", 2.8),  # Bright Aqua-Cyan impellers
            "emit_bridge":     ("#FFE088", "#FFD56A", 2.5),
            "emit_thruster":   ("#72E4FF", "#5CD8FF", 2.2),
        },
        "pirates": {
            "prefix": "PIR",
            "paint_primary":   ("#7A3820", 0.38, 0.52),  # Burnt Corsair Rust-Red
            "paint_secondary": ("#383330", 0.50, 0.50),  # Scorched Charcoal-Iron
            "paint_accent":    ("#9E4B26", 0.34, 0.48),  # Salvage Copper-Rust
            "hull_white":      ("#C8C4BC", 0.28, 0.50),  # Scarred Salvage Light-Grey
            "hull_pearl":      ("#A6A29A", 0.34, 0.52),  # Weathered Patch-Plate Grey
            "gunmetal":        ("#242220", 0.80, 0.48),
            "gold":            ("#E0A824", 0.55, 0.38),  # Hazard Yellow-Ochre
            "emit_impeller":   ("#FF7A24", "#FF6610", 2.7),  # Hot Amber-Orange coils
            "emit_bridge":     ("#FFB840", "#FFA428", 2.2),
            "emit_thruster":   ("#FF8830", "#FF7018", 2.2),
        },
        "merchant": {
            "prefix": "MER",
            "paint_primary":   ("#2C6470", 0.32, 0.44),  # Commercial Teal-Blue
            "paint_secondary": ("#9E5E24", 0.30, 0.46),  # Cargo Ochre-Orange
            "paint_accent":    ("#3D7D8C", 0.28, 0.42),  # Shipping Container Teal
            "hull_white":      ("#DCE0E4", 0.22, 0.42),  # Commercial White Hull
            "hull_pearl":      ("#BFC5CC", 0.28, 0.46),  # Industrial Hull Grey
            "gunmetal":        ("#2B3036", 0.76, 0.46),
            "gold":            ("#D8A638", 0.70, 0.34),  # Safety Stripe Gold
            "emit_impeller":   ("#66D8FF", "#50CCFF", 2.3),
            "emit_bridge":     ("#FFE08A", "#FFD260", 2.4),
            "emit_thruster":   ("#78C8FF", "#60BAFF", 2.0),
        },
        "station": {
            "prefix": "STA",
            "paint_primary":   ("#2A5268", 0.42, 0.38),  # Admiralty Orbital Slate-Teal
            "paint_secondary": ("#1D384A", 0.50, 0.38),  # Deep Armor Bastion Blue
            "paint_accent":    ("#3A6E88", 0.38, 0.36),  # Dockyard Bay Blue
            "hull_white":      ("#DCE2E8", 0.26, 0.36),  # Orbital Titanium-White
            "hull_pearl":      ("#BCC6D0", 0.32, 0.40),  # Structural Alloy Grey
            "gunmetal":        ("#242B34", 0.80, 0.42),
            "gold":            ("#D8A842", 0.86, 0.26),  # Admiralty Trim Gold
            "emit_impeller":   ("#5CE4FF", "#48DCFF", 2.6),
            "emit_bridge":     ("#FFD468", "#FFC648", 2.6),
            "emit_thruster":   ("#66D0FF", "#50C2FF", 2.2),
        },
    }
    s = specs.get(faction_key, specs["manticore"])
    p = s["prefix"]
    return {
        "paint_primary":   make_pbr_mat(f"{p}_Paint_Primary",   *s["paint_primary"]),
        "paint_secondary": make_pbr_mat(f"{p}_Paint_Secondary", *s["paint_secondary"]),
        "paint_accent":    make_pbr_mat(f"{p}_Paint_Accent",    *s["paint_accent"]),
        "hull_white":      make_pbr_mat(f"{p}_Hull_White",      *s["hull_white"]),
        "hull_pearl":      make_pbr_mat(f"{p}_Hull_Pearl",      *s["hull_pearl"]),
        "gunmetal":        make_pbr_mat(f"{p}_Gunmetal",        *s["gunmetal"]),
        "gold":            make_pbr_mat(f"{p}_Gold",            *s["gold"]),
        "emit_impeller":   make_pbr_mat(f"{p}_Emit_Impeller",   s["emit_impeller"][0], metallic=0.1, roughness=0.2, emit_hex=s["emit_impeller"][1], emit_strength=s["emit_impeller"][2]),
        "emit_bridge":     make_pbr_mat(f"{p}_Emit_Bridge",     s["emit_bridge"][0],   metallic=0.1, roughness=0.2, emit_hex=s["emit_bridge"][1],   emit_strength=s["emit_bridge"][2]),
        "emit_thruster":   make_pbr_mat(f"{p}_Emit_Thruster",   s["emit_thruster"][0], metallic=0.1, roughness=0.2, emit_hex=s["emit_thruster"][1], emit_strength=s["emit_thruster"][2]),
    }


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


# ---------- Sculpted Multi-Station Lofted Geometry Primitives ----------

def chamfered_ring_profile(n_sides=12, ry=1.0, rz=0.72, chine_flat=0.18, dorsal_ridge=0.0):
    """Returns a closed list of (y, z) points for a sleek faceted naval hull cross-section.

    Unlike a plain cylinder or boxy cube, this produces a sculpted octagonal/dodecagonal
    warship cross-section with crisp armored chines and subtle dorsal/ventral keel ridges.
    """
    pts = []
    for i in range(n_sides):
        ang = (2.0 * math.pi * i) / n_sides
        cy = math.cos(ang)
        cz = math.sin(ang)
        # Subtle superellipse shaping for armored naval facets (n=2.4 gives sleek chamfered flanks)
        sy = math.copysign(abs(cy) ** 0.86, cy) * ry
        sz = math.copysign(abs(cz) ** 0.88, cz) * rz
        # Slight armored chine tuck along the equator
        if abs(cz) < chine_flat:
            sy *= 1.03
        # Optional dorsal/ventral keel spine ridge
        if dorsal_ridge > 0.0 and abs(cy) < 0.25:
            sz += math.copysign(dorsal_ridge * (1.0 - abs(cy) / 0.25), cz)
        pts.append((sy, sz))
    return pts


def create_lofted_mesh(name, stations, mat_slots, cap_ends=True, smooth_angle_deg=32.0):
    """Builds a sculpted multi-station lofted hull mesh with per-band & per-angle material assignment.

    stations: list of dicts:
      {
        "x": float,
        "profile": list of (y, z) tuples (same length for every station),
        "band_mat": str (default material key for faces starting at this station),
        "dorsal_mat": str (optional override for top/bottom faces |z| dominant),
        "flank_mat": str (optional override for port/starboard faces |y| dominant),
        "chine_mat": str (optional override for diagonal armor chines),
        "ridge_mat": str (optional override for narrow dorsal/ventral centerline),
      }
    mat_slots: dict mapping mat_key -> bpy.types.Material
    """
    bm = bmesh.new()
    rings = []
    n_pts = len(stations[0]["profile"])
    for st in stations:
        x = float(st["x"])
        ring = [bm.verts.new((x, float(y), float(z))) for (y, z) in st["profile"]]
        rings.append(ring)

    mat_keys = list(mat_slots.keys())
    key_to_idx = {k: i for i, k in enumerate(mat_keys)}

    def _pick_mat_idx(st, y_mid, z_mid, ry_max, rz_max):
        ny = abs(y_mid) / max(1e-5, ry_max)
        nz = abs(z_mid) / max(1e-5, rz_max)
        if st.get("ridge_mat") and ny < 0.24 and nz > 0.72:
            return key_to_idx[st["ridge_mat"]]
        if st.get("dorsal_mat") and nz > ny * 1.15:
            return key_to_idx[st["dorsal_mat"]]
        if st.get("flank_mat") and ny > nz * 1.20:
            return key_to_idx[st["flank_mat"]]
        if st.get("chine_mat") and abs(ny - nz) <= 0.35:
            return key_to_idx[st["chine_mat"]]
        return key_to_idx[st.get("band_mat", mat_keys[0])]

    for si in range(len(rings) - 1):
        r0 = rings[si]
        r1 = rings[si + 1]
        st = stations[si]
        prof0 = st["profile"]
        ry_max = max(abs(p[0]) for p in prof0) or 1.0
        rz_max = max(abs(p[1]) for p in prof0) or 1.0
        for pi in range(n_pts):
            pj = (pi + 1) % n_pts
            # Outward winding for +X progression
            v0, v1, v2, v3 = r0[pi], r1[pi], r1[pj], r0[pj]
            try:
                f = bm.faces.new((v0, v1, v2, v3))
            except ValueError:
                continue
            y_mid = 0.25 * (v0.co.y + v1.co.y + v2.co.y + v3.co.y)
            z_mid = 0.25 * (v0.co.z + v1.co.z + v2.co.z + v3.co.z)
            f.material_index = _pick_mat_idx(st, y_mid, z_mid, ry_max, rz_max)

    if cap_ends and len(rings) >= 2:
        # Aft cap (-X) and Fore cap (+X)
        try:
            f_aft = bm.faces.new(list(reversed(rings[0])))
            f_aft.material_index = key_to_idx[stations[0].get("cap_mat", stations[0].get("band_mat", mat_keys[0]))]
        except ValueError:
            pass
        try:
            f_fore = bm.faces.new(list(rings[-1]))
            f_fore.material_index = key_to_idx[stations[-1].get("cap_mat", stations[-1].get("band_mat", mat_keys[0]))]
        except ValueError:
            pass

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    for k in mat_keys:
        mesh.materials.append(mat_slots[k])

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    _apply_crisp_shading(obj, smooth_angle_deg)
    return obj


def create_beveled_armor_module(name, center, size, mat_top, mat_side, mat_slots,
                                bevel_width=0.018, taper_top=0.82, taper_bow=0.86,
                                rot_euler=(0.0, 0.0, 0.0)):
    """Creates a sleek, tapered, chamfered naval armor module (citadel tier, casemate, hatch, fin).

    Never a raw Duplo cube: always tapered in both Z and X with clean 45-degree beveled armor edges.
    size = (lx, ly, lz)
    """
    bm = bmesh.new()
    hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
    # Bottom ring (z = -hz)
    b0 = bm.verts.new((-hx, -hy, -hz))
    b1 = bm.verts.new((hx, -hy * taper_bow, -hz))
    b2 = bm.verts.new((hx, hy * taper_bow, -hz))
    b3 = bm.verts.new((-hx, hy, -hz))
    # Top ring (z = +hz), tapered inward for angled naval glacis
    tx = hx * (0.5 + 0.5 * taper_top)
    ty = hy * taper_top
    t0 = bm.verts.new((-tx, -ty, hz))
    t1 = bm.verts.new((tx, -ty * taper_bow, hz))
    t2 = bm.verts.new((tx, ty * taper_bow, hz))
    t3 = bm.verts.new((-tx, ty, hz))

    bm.faces.new((b0, b3, b2, b1))  # bottom
    bm.faces.new((t0, t1, t2, t3))  # top
    bm.faces.new((b0, b1, t1, t0))  # starboard
    bm.faces.new((b1, b2, t2, t1))  # bow glacis
    bm.faces.new((b2, b3, t3, t2))  # port
    bm.faces.new((b3, b0, t0, t3))  # stern
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    if bevel_width > 0.0:
        max_b = min(hx, hy, hz) * 0.35
        bw = min(bevel_width, max_b)
        bmesh.ops.bevel(
            bm,
            geom=list(bm.edges),
            offset=bw,
            segments=1,
            profile=0.5,
            affect='EDGES',
            clamp_overlap=True,
        )

    mat_keys = list(mat_slots.keys())
    key_to_idx = {k: i for i, k in enumerate(mat_keys)}
    idx_top = key_to_idx[mat_top]
    idx_side = key_to_idx[mat_side]
    for f in bm.faces:
        if abs(f.normal.z) > 0.65:
            f.material_index = idx_top
        else:
            f.material_index = idx_side

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for k in mat_keys:
        mesh.materials.append(mat_slots[k])

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(center)
    obj.rotation_euler = rot_euler
    bpy.context.collection.objects.link(obj)
    _apply_crisp_shading(obj, 30.0)
    return obj


def create_recessed_impeller_ring(name, x_center, width, ry, rz, mat_slots,
                                  ring_mat="emit_impeller", cowling_mat="gunmetal", n_sides=16):
    """Creates a crisp recessed impeller emitter channel with flanking armored cowling lips."""
    hw = width * 0.5
    lip = width * 0.24
    stations = [
        {"x": x_center - hw - lip, "profile": chamfered_ring_profile(n_sides, ry * 1.03, rz * 1.03), "band_mat": cowling_mat},
        {"x": x_center - hw, "profile": chamfered_ring_profile(n_sides, ry * 0.96, rz * 0.96), "band_mat": ring_mat},
        {"x": x_center + hw, "profile": chamfered_ring_profile(n_sides, ry * 0.96, rz * 0.96), "band_mat": cowling_mat},
        {"x": x_center + hw + lip, "profile": chamfered_ring_profile(n_sides, ry * 1.03, rz * 1.03), "band_mat": cowling_mat},
    ]
    return create_lofted_mesh(name, stations, mat_slots, cap_ends=False, smooth_angle_deg=35.0)


def create_swept_fin(name, x0, x1, y_base, z_base, span_y, span_z, thickness,
                     mat_key, mat_slots, mirror_y=False, mirror_z=False):
    """Creates a sleek swept aerospace stabilizer or sensor fin."""
    objs = []
    y_signs = (-1.0, 1.0) if mirror_y else (1.0,)
    z_signs = (-1.0, 1.0) if mirror_z else (1.0,)
    mat_keys = list(mat_slots.keys())
    m_idx = mat_keys.index(mat_key)
    for ys in y_signs:
        for zs in z_signs:
            bm = bmesh.new()
            ht = thickness * 0.5
            # Root chord
            r_aft = Vector((x0, y_base * ys, z_base * zs))
            r_fwd = Vector((x1, y_base * ys, z_base * zs))
            # Swept tip chord
            sweep_x = (x1 - x0) * 0.35
            t_aft = Vector((x0 - sweep_x * 0.4, (y_base + span_y) * ys, (z_base + span_z) * zs))
            t_fwd = Vector((x1 - sweep_x, (y_base + span_y) * ys, (z_base + span_z) * zs))
            # Thickness direction perpendicular to fin plane
            fin_vec = (t_fwd - r_fwd).normalized()
            normal = Vector((1.0, 0.0, 0.0)).cross(fin_vec)
            if normal.length < 1e-4:
                normal = Vector((0.0, 1.0, 0.0))
            else:
                normal.normalize()
            v0 = bm.verts.new(r_aft + normal * ht)
            v1 = bm.verts.new(r_fwd + normal * ht)
            v2 = bm.verts.new(t_fwd + normal * (ht * 0.45))
            v3 = bm.verts.new(t_aft + normal * (ht * 0.45))
            v4 = bm.verts.new(r_aft - normal * ht)
            v5 = bm.verts.new(r_fwd - normal * ht)
            v6 = bm.verts.new(t_fwd - normal * (ht * 0.45))
            v7 = bm.verts.new(t_aft - normal * (ht * 0.45))
            bm.faces.new((v0, v1, v2, v3))
            bm.faces.new((v7, v6, v5, v4))
            bm.faces.new((v0, v4, v5, v1))
            bm.faces.new((v1, v5, v6, v2))
            bm.faces.new((v2, v6, v7, v3))
            bm.faces.new((v3, v7, v4, v0))
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            for f in bm.faces:
                f.material_index = m_idx
            mesh = bpy.data.meshes.new(f"{name}_{int(ys)}_{int(zs)}")
            bm.to_mesh(mesh)
            bm.free()
            for k in mat_keys:
                mesh.materials.append(mat_slots[k])
            obj = bpy.data.objects.new(f"{name}_{int(ys)}_{int(zs)}", mesh)
            bpy.context.collection.objects.link(obj)
            _apply_crisp_shading(obj, 28.0)
            objs.append(obj)
    return objs


def create_turret_barbette(name, pos, radius, height, mat_body, mat_barrel, mat_slots,
                           dir_vec=(0.0, 1.0, 0.0), twin=True):
    """Creates a compact low-profile beveled turret barbette with twin energy barrels."""
    mat_keys = list(mat_slots.keys())
    idx_body = mat_keys.index(mat_body)
    idx_barrel = mat_keys.index(mat_barrel)
    bm = bmesh.new()
    # Octagonal low-profile armored dome
    n = 8
    r_bot = []
    r_top = []
    for i in range(n):
        a = (2.0 * math.pi * i) / n
        r_bot.append(bm.verts.new((math.cos(a) * radius, math.sin(a) * radius, 0.0)))
        r_top.append(bm.verts.new((math.cos(a) * radius * 0.72, math.sin(a) * radius * 0.72, height)))
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((r_bot[i], r_bot[j], r_top[j], r_top[i]))
        f.material_index = idx_body
    f_top = bm.faces.new(r_top)
    f_top.material_index = idx_body

    # Twin barrels pointing along dir_vec
    d = Vector(dir_vec).normalized()
    up = Vector((0.0, 0.0, 1.0))
    side = d.cross(up)
    if side.length < 1e-4:
        side = Vector((1.0, 0.0, 0.0))
    else:
        side.normalize()
    offsets = (-radius * 0.28, radius * 0.28) if twin else (0.0,)
    blen = radius * 1.45
    brad = radius * 0.14
    for off in offsets:
        base_c = side * off + Vector((0.0, 0.0, height * 0.55))
        tip_c = base_c + d * blen
        b_ring = []
        t_ring = []
        for k in range(6):
            ang = (2.0 * math.pi * k) / 6
            rad_v = side * (math.cos(ang) * brad) + up * (math.sin(ang) * brad)
            b_ring.append(bm.verts.new(base_c + rad_v))
            t_ring.append(bm.verts.new(tip_c + rad_v * 0.75))
        for k in range(6):
            kn = (k + 1) % 6
            fb = bm.faces.new((b_ring[k], t_ring[k], t_ring[kn], b_ring[kn]))
            fb.material_index = idx_barrel

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for k in mat_keys:
        mesh.materials.append(mat_slots[k])
    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(pos)
    bpy.context.collection.objects.link(obj)
    _apply_crisp_shading(obj, 30.0)
    return obj


def create_thruster_pod_cluster(name, x_rear, length, pod_radius, offsets_yz,
                                mat_body, mat_glow, mat_slots, n_sides=10):
    """Creates a cluster of cylindrical/faceted stern thruster pods with recessed glowing bells."""
    objs = []
    for idx, (oy, oz) in enumerate(offsets_yz):
        stations = [
            {"x": x_rear - length, "profile": chamfered_ring_profile(n_sides, pod_radius * 0.92, pod_radius * 0.92, 0.12), "band_mat": "gunmetal", "cap_mat": mat_glow},
            {"x": x_rear - length * 0.84, "profile": chamfered_ring_profile(n_sides, pod_radius * 1.04, pod_radius * 1.04, 0.14), "band_mat": "gunmetal"},
            {"x": x_rear - length * 0.65, "profile": chamfered_ring_profile(n_sides, pod_radius * 1.00, pod_radius * 1.00, 0.14), "band_mat": mat_body},
            {"x": x_rear - length * 0.15, "profile": chamfered_ring_profile(n_sides, pod_radius * 0.96, pod_radius * 0.96, 0.14), "band_mat": mat_body},
            {"x": x_rear, "profile": chamfered_ring_profile(n_sides, pod_radius * 0.78, pod_radius * 0.78, 0.12), "band_mat": mat_body},
        ]
        for st in stations:
            st["profile"] = [(y + oy, z + oz) for (y, z) in st["profile"]]
        pod = create_lofted_mesh(f"{name}_{idx}", stations, mat_slots, cap_ends=True, smooth_angle_deg=32.0)
        objs.append(pod)
    return objs


def create_open_annular_shroud(name, x_center, width, outer_ry, outer_rz, thickness,
                               mat_ring, mat_trim, mat_glow, mat_slots, n_seg=16):
    """Creates the iconic Andermani open circular/oval stern impeller shroud + 4 radial struts."""
    objs = []
    chord_scale = 1.08
    for i in range(n_seg):
        a0 = (2.0 * math.pi * i) / n_seg
        a1 = (2.0 * math.pi * (i + 1)) / n_seg
        am = 0.5 * (a0 + a1)
        p0 = Vector((0.0, math.cos(a0) * outer_ry, math.sin(a0) * outer_rz))
        p1 = Vector((0.0, math.cos(a1) * outer_ry, math.sin(a1) * outer_rz))
        chord = (p1 - p0).length * chord_scale
        cy = math.cos(am) * outer_ry
        cz = math.sin(am) * outer_rz
        tang = (p1 - p0).normalized()
        rot_x = math.atan2(tang.z, tang.y)
        seg = create_beveled_armor_module(
            f"{name}_Seg_{i}",
            center=(x_center, cy, cz),
            size=(width, chord, thickness),
            mat_top=mat_ring, mat_side=mat_trim, mat_slots=mat_slots,
            bevel_width=min(0.018, thickness * 0.22), taper_top=0.88, taper_bow=0.96,
            rot_euler=(rot_x, 0.0, 0.0),
        )
        objs.append(seg)
        in_y = math.cos(am) * (outer_ry - thickness * 0.55)
        in_z = math.sin(am) * (outer_rz - thickness * 0.55)
        glow = create_beveled_armor_module(
            f"{name}_Glow_{i}",
            center=(x_center, in_y, in_z),
            size=(width * 0.48, chord * 0.96, thickness * 0.24),
            mat_top=mat_glow, mat_side=mat_glow, mat_slots=mat_slots,
            bevel_width=0.004, taper_top=0.95, taper_bow=1.0,
            rot_euler=(rot_x, 0.0, 0.0),
        )
        objs.append(glow)

    for ang_deg in (0, 90, 180, 270):
        rad = math.radians(ang_deg)
        span = outer_ry if ang_deg in (0, 180) else outer_rz
        sy = math.cos(rad) * (span * 0.55)
        sz = math.sin(rad) * (span * 0.55)
        strut = create_beveled_armor_module(
            f"{name}_Strut_{ang_deg}",
            center=(x_center, sy, sz),
            size=(width * 0.62, span * 0.72, thickness * 0.42),
            mat_top=mat_trim, mat_side="gunmetal", mat_slots=mat_slots,
            bevel_width=0.010, taper_top=0.84, taper_bow=0.90,
            rot_euler=(rad, 0.0, 0.0),
        )
        objs.append(strut)
    return objs


def create_aft_conning_tower(name, x_center, z_base, scale, mat_main, mat_trim, mat_white,
                             mat_slots, style="naval_island"):
    """Creates a stepped aft-dorsal naval conning tower / bridge island with twin masts."""
    objs = []
    if style == "industrial_tower":
        h1, h2, h3 = 0.24 * scale, 0.22 * scale, 0.14 * scale
        objs.append(create_beveled_armor_module(
            f"{name}_Base", (x_center, 0.0, z_base + h1 * 0.5),
            (1.18 * scale, 0.62 * scale, h1), mat_white, mat_main, mat_slots,
            bevel_width=0.022, taper_top=0.82, taper_bow=0.84,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Mid", (x_center + 0.06 * scale, 0.0, z_base + h1 + h2 * 0.45),
            (0.76 * scale, 0.48 * scale, h2), mat_main, mat_trim, mat_slots,
            bevel_width=0.018, taper_top=0.80, taper_bow=0.82,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Bridge", (x_center + 0.12 * scale, 0.0, z_base + h1 + h2 + h3 * 0.38),
            (0.48 * scale, 0.44 * scale, h3), mat_trim, mat_main, mat_slots,
            bevel_width=0.012, taper_top=0.84, taper_bow=0.86,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Viewport", (x_center + 0.34 * scale, 0.0, z_base + h1 + h2 + h3 * 0.40),
            (0.10 * scale, 0.34 * scale, 0.055 * scale), "emit_bridge", "emit_bridge", mat_slots,
            bevel_width=0.004, taper_top=0.92, taper_bow=0.90,
        ))
        top_z = z_base + h1 + h2 + h3 * 0.82
        objs.append(create_beveled_armor_module(
            f"{name}_Rangefinder", (x_center + 0.08 * scale, 0.0, top_z + 0.05 * scale),
            (0.10 * scale, 0.56 * scale, 0.055 * scale), "gunmetal", "gold", mat_slots,
            bevel_width=0.006, taper_top=0.86, taper_bow=0.90,
        ))
        for mi, mx in enumerate((-0.14 * scale, 0.06 * scale)):
            mh = (0.34 if mi == 0 else 0.24) * scale
            objs.append(create_beveled_armor_module(
                f"{name}_Mast_{mi}", (x_center + mx, 0.0, top_z + mh * 0.5),
                (0.055 * scale, 0.055 * scale, mh), "gunmetal", "gunmetal", mat_slots,
                bevel_width=0.005, taper_top=0.55, taper_bow=0.80,
            ))
    elif style == "imperial_sloped":
        h1, h2 = 0.18 * scale, 0.14 * scale
        objs.append(create_beveled_armor_module(
            f"{name}_Base", (x_center, 0.0, z_base + h1 * 0.48),
            (1.42 * scale, 0.56 * scale, h1), mat_white, mat_main, mat_slots,
            bevel_width=0.022, taper_top=0.72, taper_bow=0.68,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Bridge", (x_center + 0.14 * scale, 0.0, z_base + h1 + h2 * 0.42),
            (0.74 * scale, 0.36 * scale, h2), mat_main, mat_trim, mat_slots,
            bevel_width=0.014, taper_top=0.70, taper_bow=0.66,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Viewport", (x_center + 0.46 * scale, 0.0, z_base + h1 + h2 * 0.45),
            (0.11 * scale, 0.24 * scale, 0.048 * scale), "emit_bridge", "emit_bridge", mat_slots,
            bevel_width=0.004, taper_top=0.90, taper_bow=0.85,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_GoldCrest", (x_center + 0.08 * scale, 0.0, z_base + h1 + h2 * 0.92),
            (0.48 * scale, 0.10 * scale, 0.032 * scale), "gold", "gold", mat_slots,
            bevel_width=0.004, taper_top=0.80, taper_bow=0.80,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Mast", (x_center - 0.18 * scale, 0.0, z_base + h1 + h2 + 0.14 * scale),
            (0.06 * scale, 0.05 * scale, 0.30 * scale), "gunmetal", "gold", mat_slots,
            bevel_width=0.005, taper_top=0.52, taper_bow=0.75,
        ))
    elif style == "frontier_stepped":
        h1, h2 = 0.22 * scale, 0.16 * scale
        objs.append(create_beveled_armor_module(
            f"{name}_Base", (x_center, 0.0, z_base + h1 * 0.48),
            (1.12 * scale, 0.58 * scale, h1), mat_trim, mat_main, mat_slots,
            bevel_width=0.020, taper_top=0.78, taper_bow=0.76,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Bridge", (x_center + 0.10 * scale, 0.0, z_base + h1 + h2 * 0.44),
            (0.62 * scale, 0.40 * scale, h2), "gunmetal", mat_trim, mat_slots,
            bevel_width=0.014, taper_top=0.76, taper_bow=0.74,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Viewport", (x_center + 0.36 * scale, 0.0, z_base + h1 + h2 * 0.46),
            (0.10 * scale, 0.28 * scale, 0.050 * scale), "emit_bridge", "emit_bridge", mat_slots,
            bevel_width=0.004, taper_top=0.90, taper_bow=0.85,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_SensorMast", (x_center - 0.16 * scale, 0.10 * scale, z_base + h1 + h2 + 0.18 * scale),
            (0.07 * scale, 0.07 * scale, 0.38 * scale), "gunmetal", "gold", mat_slots,
            bevel_width=0.006, taper_top=0.55, taper_bow=0.78,
        ))
    else:
        h1, h2, h3 = 0.22 * scale, 0.18 * scale, 0.12 * scale
        objs.append(create_beveled_armor_module(
            f"{name}_Base", (x_center, 0.0, z_base + h1 * 0.48),
            (1.24 * scale, 0.56 * scale, h1), mat_white, mat_main, mat_slots,
            bevel_width=0.022, taper_top=0.74, taper_bow=0.70,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Mid", (x_center + 0.08 * scale, 0.0, z_base + h1 + h2 * 0.44),
            (0.78 * scale, 0.40 * scale, h2), mat_main, mat_trim, mat_slots,
            bevel_width=0.016, taper_top=0.72, taper_bow=0.68,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Crown", (x_center + 0.14 * scale, 0.0, z_base + h1 + h2 + h3 * 0.36),
            (0.46 * scale, 0.30 * scale, h3), mat_white, mat_main, mat_slots,
            bevel_width=0.012, taper_top=0.72, taper_bow=0.66,
        ))
        objs.append(create_beveled_armor_module(
            f"{name}_Viewport", (x_center + 0.36 * scale, 0.0, z_base + h1 + h2 + h3 * 0.36),
            (0.11 * scale, 0.24 * scale, 0.052 * scale), "emit_bridge", "emit_bridge", mat_slots,
            bevel_width=0.004, taper_top=0.90, taper_bow=0.85,
        ))
        top_z = z_base + h1 + h2 + h3 * 0.80
        objs.append(create_beveled_armor_module(
            f"{name}_GoldCrest", (x_center + 0.04 * scale, 0.0, top_z + 0.025 * scale),
            (0.40 * scale, 0.10 * scale, 0.036 * scale), "gold", "gold", mat_slots,
            bevel_width=0.005, taper_top=0.80, taper_bow=0.80,
        ))
        for mi, mx in enumerate((-0.18 * scale, 0.02 * scale)):
            mh = (0.34 if mi == 0 else 0.24) * scale
            objs.append(create_beveled_armor_module(
                f"{name}_Mast_{mi}", (x_center + mx, 0.0, top_z + mh * 0.5),
                (0.05 * scale, 0.045 * scale, mh), "gunmetal", "gold", mat_slots,
                bevel_width=0.004, taper_top=0.50, taper_bow=0.76,
            ))
    return objs


def create_gold_prow_medallion(name, x_center, z_top, rx, ry, thickness,
                               mat_gold, mat_trim, mat_slots):
    """Creates an ornate beveled octagonal/diamond gold-brass prow medallion (Manticore intro cue)."""
    objs = []
    objs.append(create_beveled_armor_module(
        f"{name}_Bezel",
        center=(x_center, 0.0, z_top + thickness * 0.45),
        size=(rx * 1.45, ry * 1.45, thickness),
        mat_top=mat_gold, mat_side=mat_trim, mat_slots=mat_slots,
        bevel_width=min(0.015, thickness * 0.30), taper_top=0.78, taper_bow=1.0,
        rot_euler=(0.0, 0.0, math.radians(45.0)),
    ))
    objs.append(create_beveled_armor_module(
        f"{name}_Boss",
        center=(x_center, 0.0, z_top + thickness * 1.05),
        size=(rx * 0.72, ry * 0.72, thickness * 0.55),
        mat_top=mat_trim, mat_side=mat_gold, mat_slots=mat_slots,
        bevel_width=min(0.010, thickness * 0.25), taper_top=0.72, taper_bow=1.0,
        rot_euler=(0.0, 0.0, math.radians(45.0)),
    ))
    return objs


def create_trapezoidal_wing_sponson(name, x_aft, x_fwd, y_root, y_tip, z_center, thickness,
                                    mat_top, mat_side, mat_slots, mirror_y=True):
    """Creates swept-back armored trapezoidal mid-hull wing sponsons (Silesia intro painting cue)."""
    objs = []
    y_signs = (-1.0, 1.0) if mirror_y else (1.0,)
    mat_keys = list(mat_slots.keys())
    idx_top = mat_keys.index(mat_top)
    idx_side = mat_keys.index(mat_side)
    for ys in y_signs:
        bm = bmesh.new()
        ht = thickness * 0.5
        ht_tip = thickness * 0.34
        chord = x_fwd - x_aft
        tip_fwd = x_fwd - chord * 0.36
        tip_aft = x_aft - chord * 0.14
        b0 = bm.verts.new((x_aft,   ys * y_root, z_center - ht))
        b1 = bm.verts.new((x_fwd,   ys * y_root, z_center - ht))
        b2 = bm.verts.new((tip_fwd, ys * y_tip,  z_center - ht_tip))
        b3 = bm.verts.new((tip_aft, ys * y_tip,  z_center - ht_tip))
        t0 = bm.verts.new((x_aft + 0.06,   ys * y_root, z_center + ht))
        t1 = bm.verts.new((x_fwd - 0.08,   ys * y_root, z_center + ht))
        t2 = bm.verts.new((tip_fwd - 0.06, ys * y_tip,  z_center + ht_tip))
        t3 = bm.verts.new((tip_aft + 0.05, ys * y_tip,  z_center + ht_tip))

        bm.faces.new((b0, b3, b2, b1))
        bm.faces.new((t0, t1, t2, t3))
        bm.faces.new((b0, b1, t1, t0))
        bm.faces.new((b1, b2, t2, t1))
        bm.faces.new((b2, b3, t3, t2))
        bm.faces.new((b3, b0, t0, t3))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.bevel(
            bm, geom=list(bm.edges), offset=min(0.025, thickness * 0.18),
            segments=1, profile=0.5, affect='EDGES', clamp_overlap=True,
        )
        for f in bm.faces:
            f.material_index = idx_top if abs(f.normal.z) > 0.55 else idx_side
        mesh = bpy.data.meshes.new(f"{name}_{int(ys)}")
        bm.to_mesh(mesh)
        bm.free()
        for k in mat_keys:
            mesh.materials.append(mat_slots[k])
        obj = bpy.data.objects.new(f"{name}_{int(ys)}", mesh)
        bpy.context.collection.objects.link(obj)
        _apply_crisp_shading(obj, 30.0)
        objs.append(obj)
    return objs


def _apply_crisp_shading(obj, angle_deg=32.0):
    """Applies smooth shading with crisp hard edges at armor creases (Blender 5.x compatible)."""
    mesh = obj.data
    if not isinstance(mesh, bpy.types.Mesh):
        return
    # Set all polygons smooth, then split sharp edges with EdgeSplit modifier on export
    for poly in mesh.polygons:
        poly.use_smooth = True
    mod = obj.modifiers.new(name="EdgeSplit", type='EDGE_SPLIT')
    mod.split_angle = math.radians(angle_deg)
    mod.use_edge_angle = True
    mod.use_edge_sharp = True


# ---------- Normalization, Paint-Ratio Audit & glTF Export ----------

def finalize_and_export_glb(filepath, ship_name="Ship"):
    """Joins all mesh objects, centers & normalizes X length to 1.0, audits paint ratio, and exports .glb."""
    mesh_objs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    if not mesh_objs:
        raise RuntimeError("No mesh objects to export!")

    # Apply modifiers cleanly via depsgraph before joining
    bpy.ops.object.select_all(action='DESELECT')
    for o in mesh_objs:
        bpy.context.view_layer.objects.active = o
        for mod in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)

    for o in mesh_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = mesh_objs[0]
    if len(mesh_objs) > 1:
        bpy.ops.object.join()

    ship_obj = bpy.context.view_layer.objects.active
    ship_obj.name = ship_name

    # Apply transforms so all vertices are in world space
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Center bounding box at origin and normalize total X length to exactly 1.0
    xs = [v.co.x for v in ship_obj.data.vertices]
    ys = [v.co.y for v in ship_obj.data.vertices]
    zs = [v.co.z for v in ship_obj.data.vertices]
    cx = 0.5 * (min(xs) + max(xs))
    cy = 0.5 * (min(ys) + max(ys))
    cz = 0.5 * (min(zs) + max(zs))
    x_span = max(xs) - min(xs)
    scale = 1.0 / max(1e-5, x_span)

    for v in ship_obj.data.vertices:
        v.co.x = (v.co.x - cx) * scale
        v.co.y = (v.co.y - cy) * scale
        v.co.z = (v.co.z - cz) * scale
    ship_obj.data.update()

    # Audit Paint vs. Whitespace ratio by actual surface area (weighted toward dorsal/flank visibility)
    paint_area = 0.0
    white_area = 0.0
    mech_area = 0.0
    mats = ship_obj.data.materials
    for poly in ship_obj.data.polygons:
        m = mats[poly.material_index] if poly.material_index < len(mats) else None
        mname = m.name if m else ""
        a = poly.area
        if "Paint" in mname:
            paint_area += a
        elif "White" in mname or "Pearl" in mname:
            white_area += a
        else:
            mech_area += a

    pw_total = max(1e-6, paint_area + white_area)
    total_all = max(1e-6, paint_area + white_area + mech_area)
    paint_pct = 100.0 * paint_area / pw_total
    white_pct = 100.0 * white_area / pw_total
    mech_pct = 100.0 * mech_area / total_all
    tri_count = sum(len(p.vertices) - 2 for p in ship_obj.data.polygons)

    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    # Standard glTF 2.0 Y-up export (+X bow, +Y dorsal, -Z port / +Z starboard)
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format='GLB',
        export_yup=True,
        export_apply=True,
        export_normals=True,
        export_materials='EXPORT',
        use_selection=True,
    )

    print(
        f"[hull_kit] Exported {ship_name} -> {filepath} | "
        f"tris={tri_count} | paint/white={paint_pct:.1f}%/{white_pct:.1f}% | mech/accent={mech_pct:.1f}%"
    )
    return {
        "tris": tri_count,
        "paint_pct": paint_pct,
        "white_pct": white_pct,
        "mech_pct": mech_pct,
    }
