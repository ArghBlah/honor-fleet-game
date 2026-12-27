"""
Wave 6 — Solarian League Navy (SLN) 7-Hull 3D Roll-Sprite Builder
Headless Blender Cycles CPU builder generating 36-frame (10 deg step) longitudinal
roll sequences + 3/4 hero beauty shots for all 7 SLN hull classes:
  escort, cruiser, battlecruiser, waller, podnought, clac, lac

Grounded in assets/ship_sprites/solarian/*.webp:
  - Brushed platinum-silver / pearl-titanium armor (zero brick/tile textures)
  - Rich royal cobalt-navy blue ceremonial racing stripes & hull bands
  - Opulent burnished gold / bronze trim, prow cowlings & beveled hammerhead caps
  - Crisp luminous sky-cyan / ice-blue impeller strips & cylindrical neck rings
  - Pearlescent white-silver & champagne-gold finish on CLAC (open central through-deck
    flight trench + twin cyan neck rings) and 3-ship swept-diamond Valkyrie LAC wing.

Usage:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender_ships/solarian_wave6_builder.py [-- escort cruiser ...]
"""
import bpy
import bmesh
import math
import os
import sys
from mathutils import Vector, Euler

OUT_ROOT = "/tmp/solarian_wave6_renders"


# ---------------------------------------------------------------------------
# Scene, Lighting & Material Utilities (zero bricks/tiles)
# ---------------------------------------------------------------------------

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_render(res_x, res_y, samples=24):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 3
    scene.cycles.transparent_max_bounces = 4
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "AgX"
    try:
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.20

    world = bpy.data.worlds.new("SolarianWorld")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Color"].default_value = (0.045, 0.055, 0.075, 1.0)
    bg.inputs["Strength"].default_value = 0.72
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])


def setup_lighting():
    # Crisp warm-white solar key from upper front-starboard
    key_data = bpy.data.lights.new("SolarKey", type="SUN")
    key_data.energy = 4.2
    key_data.color = (1.0, 0.97, 0.92)
    key_data.angle = math.radians(2.8)
    key_obj = bpy.data.objects.new("SolarKey", key_data)
    bpy.context.collection.objects.link(key_obj)
    key_obj.rotation_euler = Euler((math.radians(32), math.radians(26), math.radians(-38)), "XYZ")

    # Cool cerulean-silver rim fill from port-aft
    fill_data = bpy.data.lights.new("NebulaFill", type="SUN")
    fill_data.energy = 1.45
    fill_data.color = (0.68, 0.84, 1.0)
    fill_data.angle = math.radians(16.0)
    fill_obj = bpy.data.objects.new("NebulaFill", fill_data)
    bpy.context.collection.objects.link(fill_obj)
    fill_obj.rotation_euler = Euler((math.radians(-42), math.radians(-30), math.radians(140)), "XYZ")

    # Subtle ventral bounce so underside rolls read crisply
    bot_data = bpy.data.lights.new("VentralBounce", type="SUN")
    bot_data.energy = 0.95
    bot_data.color = (0.76, 0.86, 0.98)
    bot_data.angle = math.radians(22.0)
    bot_obj = bpy.data.objects.new("VentralBounce", bot_data)
    bpy.context.collection.objects.link(bot_obj)
    bot_obj.rotation_euler = Euler((math.radians(150), math.radians(18), math.radians(30)), "XYZ")


def make_armor_mat(name, base_col, dark_col, metallic=0.62, roughness=0.34, noise_scale=7.0, bump_str=0.055):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tex_coord = nt.nodes.new("ShaderNodeTexCoord")

    # Subtle organic brushed-metal variation (no bricks/tiles)
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = noise_scale
    noise.inputs["Detail"].default_value = 6.0
    noise.inputs["Roughness"].default_value = 0.52
    nt.links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])

    # Soft hull plate micro-relief via Voronoi
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "F1"
    vor.inputs["Scale"].default_value = noise_scale * 0.55
    vor.inputs["Randomness"].default_value = 0.12
    nt.links.new(tex_coord.outputs["Object"], vor.inputs["Vector"])

    mix_col = nt.nodes.new("ShaderNodeMix")
    mix_col.data_type = "RGBA"
    mix_col.inputs["A"].default_value = (*base_col, 1.0)
    mix_col.inputs["B"].default_value = (*dark_col, 1.0)
    nt.links.new(noise.outputs["Fac"], mix_col.inputs["Factor"])
    nt.links.new(mix_col.outputs["Result"], bsdf.inputs["Base Color"])

    # AO edge darkening for crisp armor crevices
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.samples = 8
    ao.inputs["Distance"].default_value = 0.45
    nt.links.new(mix_col.outputs["Result"], ao.inputs["Color"])

    mix_ao = nt.nodes.new("ShaderNodeMix")
    mix_ao.data_type = "RGBA"
    mix_ao.blend_type = "MULTIPLY"
    mix_ao.inputs["Factor"].default_value = 0.55
    nt.links.new(mix_col.outputs["Result"], mix_ao.inputs["A"])
    nt.links.new(ao.outputs["Color"], mix_ao.inputs["B"])
    nt.links.new(mix_ao.outputs["Result"], bsdf.inputs["Base Color"])

    # Slight roughness variation
    map_r = nt.nodes.new("ShaderNodeMapRange")
    map_r.inputs["To Min"].default_value = max(0.14, roughness - 0.08)
    map_r.inputs["To Max"].default_value = min(0.75, roughness + 0.10)
    nt.links.new(noise.outputs["Fac"], map_r.inputs["Value"])
    nt.links.new(map_r.outputs["Result"], bsdf.inputs["Roughness"])

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = bump_str
    bump.inputs["Distance"].default_value = 0.03
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_emissive_mat(name, color, strength=6.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1.0)
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def build_materials():
    return {
        # Core SLN platinum-silver / brushed titanium armor
        "hull_silver": make_armor_mat(
            "SLN_HullSilver", (0.58, 0.62, 0.67), (0.43, 0.47, 0.52),
            metallic=0.64, roughness=0.32, noise_scale=7.5, bump_str=0.05
        ),
        "hull_light": make_armor_mat(
            "SLN_HullLight", (0.70, 0.74, 0.79), (0.56, 0.60, 0.66),
            metallic=0.58, roughness=0.28, noise_scale=8.5, bump_str=0.04
        ),
        "hull_mid": make_armor_mat(
            "SLN_HullMid", (0.40, 0.44, 0.49), (0.28, 0.31, 0.36),
            metallic=0.68, roughness=0.38, noise_scale=9.0, bump_str=0.06
        ),
        # Pearlescent white-silver for SLN CLAC & LAC
        "pearl_white": make_armor_mat(
            "SLN_PearlWhite", (0.80, 0.84, 0.88), (0.66, 0.71, 0.77),
            metallic=0.42, roughness=0.24, noise_scale=6.5, bump_str=0.035
        ),
        "pearl_shade": make_armor_mat(
            "SLN_PearlShade", (0.58, 0.63, 0.69), (0.45, 0.50, 0.56),
            metallic=0.50, roughness=0.30, noise_scale=7.5, bump_str=0.04
        ),
        # Ceremonial royal cobalt-navy blue stripes
        "royal_blue": make_armor_mat(
            "SLN_RoyalBlue", (0.14, 0.25, 0.48), (0.09, 0.17, 0.35),
            metallic=0.45, roughness=0.34, noise_scale=8.0, bump_str=0.04
        ),
        # Opulent Solarian burnished bronze-gold trim
        "gold_trim": make_armor_mat(
            "SLN_GoldTrim", (0.68, 0.52, 0.26), (0.48, 0.35, 0.16),
            metallic=0.84, roughness=0.26, noise_scale=10.0, bump_str=0.035
        ),
        # Lighter champagne gold for CLAC/LAC filigree
        "gold_champagne": make_armor_mat(
            "SLN_GoldChampagne", (0.76, 0.64, 0.38), (0.58, 0.47, 0.25),
            metallic=0.82, roughness=0.24, noise_scale=10.0, bump_str=0.03
        ),
        # Dark gunmetal turrets, pod hatches & interior flight deck
        "dark_metal": make_armor_mat(
            "SLN_DarkMetal", (0.17, 0.19, 0.22), (0.10, 0.12, 0.14),
            metallic=0.76, roughness=0.42, noise_scale=12.0, bump_str=0.07
        ),
        "dark_deck": make_armor_mat(
            "SLN_DarkDeck", (0.14, 0.16, 0.20), (0.09, 0.11, 0.14),
            metallic=0.58, roughness=0.48, noise_scale=11.0, bump_str=0.05
        ),
        # Luminous sky-cyan / ice-blue impeller nodes & runway lights
        "impeller_cyan": make_emissive_mat("SLN_ImpellerCyan", (0.50, 0.90, 1.0), strength=6.2),
        "thruster_glow": make_emissive_mat("SLN_ThrusterGlow", (0.42, 0.82, 1.0), strength=5.0),
        "bay_cyan": make_emissive_mat("SLN_BayCyan", (0.48, 0.92, 1.0), strength=4.2),
    }


# ---------------------------------------------------------------------------
# Geometry Helpers (all parented to `root` Empty for clean X-axis roll)
# ---------------------------------------------------------------------------

def _assign_mat(obj, mat):
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)


def _finalize(obj, root, mat, bevel_width=0.0, bevel_segs=2):
    obj.parent = root
    _assign_mat(obj, mat)
    if bevel_width > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel_width
        mod.segments = bevel_segs
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(32)
    return obj


def add_box(root, name, loc, size, mat, rot=(0, 0, 0), bevel=0.025):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0], size[1], size[2])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finalize(obj, root, mat, bevel_width=bevel)


def add_cyl(root, name, loc, radius, depth, mat, rot=(0, 0, 0), verts=24, bevel=0.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return _finalize(obj, root, mat, bevel_width=bevel)


def add_cone(root, name, loc, r1, r2, depth, mat, rot=(0, 0, 0), verts=20):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return _finalize(obj, root, mat, bevel_width=0.0)


def add_prism(root, name, xy_pts, z_half, mat, x_off=0.0, y_off=0.0, z_off=0.0, bevel=0.03):
    """Extruded symmetric polygon in XY from -z_half to +z_half."""
    mesh = bpy.data.meshes.new(name + "_Mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    bot = [bm.verts.new((x + x_off, y + y_off, z_off - z_half)) for (x, y) in xy_pts]
    top = [bm.verts.new((x + x_off, y + y_off, z_off + z_half)) for (x, y) in xy_pts]
    bm.faces.new(list(reversed(bot)))
    bm.faces.new(top)
    n = len(xy_pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([bot[i], bot[j], top[j], top[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return _finalize(obj, root, mat, bevel_width=bevel)


def add_loft(root, name, sections, mat, bevel=0.0):
    """
    Create a smooth closed hull from a list of (x, half_y, half_z, chamfer) octagonal sections.
    """
    mesh = bpy.data.meshes.new(name + "_Mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()

    rings = []
    for (x, hy, hz, ch) in sections:
        c_y = hy * (1.0 - ch)
        c_z = hz * (1.0 - ch)
        pts = [
            (x,  c_y,  hz),
            (x,  hy,   c_z),
            (x,  hy,  -c_z),
            (x,  c_y, -hz),
            (x, -c_y, -hz),
            (x, -hy,  -c_z),
            (x, -hy,   c_z),
            (x, -c_y,  hz),
        ]
        rings.append([bm.verts.new(p) for p in pts])

    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(8):
            kn = (k + 1) % 8
            bm.faces.new([r0[k], r0[kn], r1[kn], r1[k]])

    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return _finalize(obj, root, mat, bevel_width=bevel)


def add_turret(root, name, loc, mat_base, mat_gun, scale=1.0, barrels=2, yaw=0.0, flip_z=False):
    """Compact twin/triple-barrel naval turret."""
    s = scale
    z_sign = -1.0 if flip_z else 1.0
    add_cyl(root, name + "_Base", loc, 0.14 * s, 0.08 * s, mat_base, verts=14)
    add_box(root, name + "_House", (loc[0] - 0.02 * s, loc[1], loc[2] + z_sign * 0.06 * s),
            (0.22 * s, 0.17 * s, 0.08 * s), mat_base, rot=(0, 0, yaw), bevel=0.012 * s)
    if barrels == 2:
        offs = (-0.045 * s, 0.045 * s)
    elif barrels == 3:
        offs = (-0.055 * s, 0.0, 0.055 * s)
    else:
        offs = (0.0,)
    ca, sa = math.cos(yaw), math.sin(yaw)
    for idx, bo in enumerate(offs):
        bx = loc[0] + ca * (0.17 * s) - sa * bo
        by = loc[1] + sa * (0.17 * s) + ca * bo
        bz = loc[2] + z_sign * 0.065 * s
        add_cyl(
            root, f"{name}_B{idx}", (bx, by, bz),
            0.017 * s, 0.24 * s, mat_gun,
            rot=(0, math.radians(90), yaw), verts=10
        )


def add_thruster_bell(root, name, x_stern, y, z, radius, length, mats):
    """Stern fusion/impeller thruster nozzle with glowing core."""
    add_cone(
        root, name + "_Noz", (x_stern - length * 0.45, y, z),
        radius * 0.78, radius, length, mats["dark_metal"],
        rot=(0, math.radians(90), 0), verts=16
    )
    add_cyl(
        root, name + "_Collar", (x_stern + length * 0.05, y, z),
        radius * 0.88, length * 0.28, mats["gold_trim"],
        rot=(0, math.radians(90), 0), verts=16
    )
    add_cyl(
        root, name + "_Glow", (x_stern - length * 0.92, y, z),
        radius * 0.60, 0.04, mats["thruster_glow"],
        rot=(0, math.radians(90), 0), verts=14
    )


def add_symmetry_box(root, name, x, y, z, size, mat, bevel=0.02):
    add_box(root, name + "_P", (x,  y, z), size, mat, bevel=bevel)
    if abs(y) > 1e-4:
        add_box(root, name + "_S", (x, -y, z), size, mat, bevel=bevel)


# ---------------------------------------------------------------------------
# 1. SLN ESCORT (DD / FF — Broadsword / Defender)
# ---------------------------------------------------------------------------

def build_escort(root, mats):
    # Sleek silver-titanium fuselage with flared fore & aft trapezoidal hammerheads
    sections = [
        (-2.35, 0.34, 0.22, 0.30),
        (-1.85, 0.42, 0.27, 0.28),
        (-1.25, 0.56, 0.33, 0.26),
        (-0.20, 0.58, 0.35, 0.26),
        ( 0.85, 0.52, 0.31, 0.26),
        ( 1.75, 0.42, 0.26, 0.28),
        ( 2.48, 0.32, 0.21, 0.32),
    ]
    add_loft(root, "HullMain", sections, mats["hull_silver"])

    # Raised dorsal & ventral spine armor
    for zs in (1.0, -1.0):
        add_box(root, f"SpineAft_{zs}", (-0.85, 0.0, zs * 0.36), (1.35, 0.44, 0.12), mats["hull_light"], bevel=0.03)
        add_box(root, f"SpineFwd_{zs}", ( 0.45, 0.0, zs * 0.33), (1.25, 0.36, 0.10), mats["hull_light"], bevel=0.025)
        # Ceremonial bronze-gold dorsal prow shield
        add_prism(root, f"GoldProw_{zs}", [
            (1.45, -0.22), (2.38, -0.14), (2.42, 0.14), (1.45, 0.22)
        ], 0.06, mats["gold_trim"], z_off=zs * 0.29, bevel=0.015)

    # Royal blue transverse bands
    for bx in (-1.35, -0.82, 0.38, 1.02, 1.18):
        add_box(root, f"BlueBand_{bx:.2f}", (bx, 0.0, 0.0), (0.09, 1.18, 0.72), mats["royal_blue"], bevel=0.01)
    add_box(root, "GoldRingAft", (-0.88, 0.0, 0.0), (0.05, 1.19, 0.73), mats["gold_trim"], bevel=0.008)

    # Forward trapezoidal hammerhead (wider, swept)
    fwd_hh = [
        (1.48, -0.45), (1.88, -1.16), (2.30, -1.16), (2.52, -0.42),
        (2.52,  0.42), (2.30,  1.16), (1.88,  1.16), (1.48,  0.45),
    ]
    add_prism(root, "FwdHH", fwd_hh, 0.24, mats["hull_silver"], bevel=0.035)
    # Gold outer wing caps & leading edge bevel on forward hammerhead
    for ys in (1.0, -1.0):
        add_box(root, f"FwdGoldCap_{ys}", (2.08, ys * 1.14, 0.0), (0.48, 0.12, 0.50), mats["gold_trim"], bevel=0.02)
        add_box(root, f"FwdGoldLead_{ys}", (2.36, ys * 0.78, 0.0), (0.14, 0.68, 0.44), mats["gold_trim"],
                rot=(0, 0, ys * math.radians(-22)), bevel=0.015)
    # Full-span ice-cyan impeller bar across forward hammerhead
    add_box(root, "FwdImpeller", (2.06, 0.0, 0.0), (0.10, 2.26, 0.53), mats["impeller_cyan"], bevel=0.015)

    # Aft trapezoidal hammerhead
    aft_hh = [
        (-2.42, -0.42), (-2.24, -1.04), (-1.86, -1.04), (-1.52, -0.42),
        (-1.52,  0.42), (-1.86,  1.04), (-2.24,  1.04), (-2.42,  0.42),
    ]
    add_prism(root, "AftHH", aft_hh, 0.22, mats["hull_silver"], bevel=0.03)
    for ys in (1.0, -1.0):
        add_box(root, f"AftGoldCap_{ys}", (-2.04, ys * 1.02, 0.0), (0.44, 0.11, 0.46), mats["gold_trim"], bevel=0.02)
    add_box(root, "AftImpeller", (-2.06, 0.0, 0.0), (0.10, 2.02, 0.49), mats["impeller_cyan"], bevel=0.015)

    # Midship 5-cell missile hatch rows (port & stbd, dorsal & ventral)
    for zs in (1.0, -1.0):
        for ys in (1.0, -1.0):
            for i in range(5):
                add_box(root, f"MslCell_{zs}_{ys}_{i}", (0.34 + i * 0.13, ys * 0.34, zs * 0.34),
                        (0.085, 0.11, 0.05), mats["dark_metal"], bevel=0.008)

    # Bridge citadel + centerline & broadside turrets
    add_box(root, "Bridge", (-0.68, 0.0, 0.44), (0.34, 0.28, 0.14), mats["hull_light"], bevel=0.02)
    add_turret(root, "TurMidD", (-0.28, 0.0, 0.43), mats["hull_mid"], mats["dark_metal"], scale=0.85)
    add_turret(root, "TurFwdD", ( 1.28, 0.0, 0.34), mats["hull_mid"], mats["dark_metal"], scale=0.78)
    add_turret(root, "TurMidV", (-0.28, 0.0, -0.43), mats["hull_mid"], mats["dark_metal"], scale=0.85, flip_z=True)
    for bx in (-0.30, 0.12):
        add_turret(root, f"SideTurP_{bx}", (bx,  0.60, 0.06), mats["hull_mid"], mats["dark_metal"], scale=0.75, yaw=math.radians(90))
        add_turret(root, f"SideTurS_{bx}", (bx, -0.60, 0.06), mats["hull_mid"], mats["dark_metal"], scale=0.75, yaw=math.radians(-90))

    # Twin heavy stern thruster pods
    for ys in (-0.34, 0.34):
        add_box(root, f"SternPod_{ys}", (-2.12, ys, 0.0), (0.72, 0.30, 0.28), mats["hull_mid"], bevel=0.03)
        add_thruster_bell(root, f"Thr_{ys}", -2.48, ys, 0.0, 0.17, 0.32, mats)


# ---------------------------------------------------------------------------
# 2. SLN CRUISER (CL / CA — Nevada / Indefatigable)
# ---------------------------------------------------------------------------

def build_cruiser(root, mats):
    # Sleek elongated spine with gold/royal-blue flanks, curved crescent bow & twin aft outrigger nacelles
    sections = [
        (-2.55, 0.36, 0.24, 0.28),
        (-1.80, 0.46, 0.30, 0.26),
        (-0.95, 0.62, 0.36, 0.26),
        ( 0.85, 0.58, 0.34, 0.26),
        ( 1.85, 0.44, 0.28, 0.28),
        ( 2.68, 0.34, 0.22, 0.30),
    ]
    add_loft(root, "HullMain", sections, mats["hull_silver"])

    # Dorsal & ventral stepped centerline spine with burnished gold trim
    for zs in (1.0, -1.0):
        add_box(root, f"SpineMain_{zs}", (0.05, 0.0, zs * 0.37), (2.75, 0.44, 0.12), mats["hull_light"], bevel=0.03)
        add_box(root, f"SpineGold_{zs}", (-0.55, 0.0, zs * 0.34), (1.35, 0.56, 0.09), mats["gold_trim"], bevel=0.02)
        add_box(root, f"BlueFlankP_{zs}", (0.15,  0.54, zs * 0.28), (2.45, 0.10, 0.14), mats["royal_blue"], bevel=0.015)
        add_box(root, f"BlueFlankS_{zs}", (0.15, -0.54, zs * 0.28), (2.45, 0.10, 0.14), mats["royal_blue"], bevel=0.015)

    # Mid-aft flared weapon bastion
    add_prism(root, "AftBastion", [
        (-1.35, -0.46), (-1.05, -0.82), (-0.65, -0.82), (-0.42, -0.56),
        (-0.42,  0.56), (-0.65,  0.82), (-1.05,  0.82), (-1.35,  0.46),
    ], 0.28, mats["hull_light"], bevel=0.03)
    for ys in (1.0, -1.0):
        add_turret(root, f"BastionTur_{ys}", (-0.88, ys * 0.72, 0.18), mats["hull_mid"], mats["dark_metal"],
                   scale=0.68, yaw=ys * math.radians(35))

    # Midship 2x6 heavy armored missile/sensor bays (port & stbd)
    for ys in (1.0, -1.0):
        for i in range(6):
            bx = -0.35 + i * 0.26
            add_box(root, f"BayFrame_{ys}_{i}", (bx, ys * 0.66, 0.0), (0.20, 0.22, 0.46), mats["gold_trim"], bevel=0.015)
            add_box(root, f"BayHatch_{ys}_{i}", (bx, ys * 0.67, 0.0), (0.14, 0.18, 0.48), mats["hull_mid"], bevel=0.01)

    # Iconic curved crescent forward hammerhead with sweeping arched cyan impeller strip & gold bezel
    crescent_pts = []
    n_arc = 14
    for i in range(n_arc + 1):
        t = -1.0 + 2.0 * (i / n_arc)
        ang = t * math.radians(66)
        x_out = 1.98 + 0.84 * math.cos(ang)
        y_out = 1.48 * math.sin(ang)
        crescent_pts.append((x_out, y_out))
    for i in range(n_arc, -1, -1):
        t = -1.0 + 2.0 * (i / n_arc)
        ang = t * math.radians(66)
        x_in = 1.72 + 0.54 * math.cos(ang)
        y_in = 1.24 * math.sin(ang)
        crescent_pts.append((x_in, y_in))
    add_prism(root, "FwdCrescent", crescent_pts, 0.25, mats["hull_silver"], bevel=0.03)

    # Gold outer rim & arched cyan impeller strip along crescent bow
    for i in range(n_arc):
        t = -1.0 + 2.0 * ((i + 0.5) / n_arc)
        ang = t * math.radians(64)
        gx = 1.95 + 0.80 * math.cos(ang)
        gy = 1.44 * math.sin(ang)
        add_box(root, f"CrescGold_{i}", (gx, gy, 0.0), (0.14, 0.24, 0.52), mats["gold_trim"],
                rot=(0, 0, -ang * 0.55), bevel=0.012)
        cx = 1.88 + 0.68 * math.cos(ang)
        cy = 1.32 * math.sin(ang)
        add_box(root, f"CrescCyan_{i}", (cx, cy, 0.0), (0.07, 0.22, 0.54), mats["impeller_cyan"],
                rot=(0, 0, -ang * 0.55), bevel=0.01)

    # Crescent tip impeller pods
    for ys in (1.0, -1.0):
        add_cyl(root, f"FwdTipPod_{ys}", (2.18, ys * 1.34, 0.0), 0.16, 0.44, mats["royal_blue"],
                rot=(0, math.radians(90), 0), verts=16)
        add_cyl(root, f"FwdTipCap_{ys}", (2.40, ys * 1.34, 0.0), 0.14, 0.10, mats["gold_trim"],
                rot=(0, math.radians(90), 0), verts=16)

    # Aft twin cylindrical outrigger thruster nacelles connected by swept struts
    for ys in (1.0, -1.0):
        add_box(root, f"AftStrut_{ys}", (-2.14, ys * 0.78, 0.0), (0.48, 0.86, 0.34), mats["hull_silver"], bevel=0.025)
        add_box(root, f"AftStrutGold_{ys}", (-2.14, ys * 0.78, 0.0), (0.50, 0.78, 0.36), mats["gold_trim"], bevel=0.015)
        add_cyl(root, f"AftNacelle_{ys}", (-2.12, ys * 1.24, 0.0), 0.25, 0.92, mats["hull_light"],
                rot=(0, math.radians(90), 0), verts=20)
        add_cyl(root, f"AftNacGoldF_{ys}", (-1.70, ys * 1.24, 0.0), 0.26, 0.10, mats["gold_trim"],
                rot=(0, math.radians(90), 0), verts=20)
        add_cyl(root, f"AftNacBlue_{ys}", (-1.62, ys * 1.24, 0.0), 0.24, 0.08, mats["royal_blue"],
                rot=(0, math.radians(90), 0), verts=20)
        add_box(root, f"AftImpStrip_{ys}", (-2.18, ys * 0.96, 0.0), (0.09, 1.02, 0.52), mats["impeller_cyan"], bevel=0.012)
        add_thruster_bell(root, f"OutThr_{ys}", -2.58, ys * 1.24, 0.0, 0.19, 0.28, mats)
        add_thruster_bell(root, f"MidThr_{ys}", -2.50, ys * 0.72, 0.0, 0.13, 0.24, mats)

    # Twin centerline stern thrusters
    for ys in (-0.28, 0.28):
        add_thruster_bell(root, f"CoreThr_{ys}", -2.62, ys, 0.0, 0.16, 0.30, mats)

    # 4 dorsal centerline turrets + 2 ventral
    for idx, tx in enumerate((-1.95, -0.82, 0.24, 1.08, 2.28)):
        sc = 0.72 if idx in (0, 4) else 0.95
        add_turret(root, f"TurD_{idx}", (tx, 0.0, 0.44 if idx not in (0, 4) else 0.32),
                   mats["hull_mid"], mats["dark_metal"], scale=sc)
    for idx, tx in enumerate((-0.82, 0.24, 1.08)):
        add_turret(root, f"TurV_{idx}", (tx, 0.0, -0.44), mats["hull_mid"], mats["dark_metal"], scale=0.92, flip_z=True)


# ---------------------------------------------------------------------------
# 3. SLN BATTLECRUISER (BC — Sovereign / Des Moines)
# ---------------------------------------------------------------------------

def build_battlecruiser(root, mats):
    # Long, regal twin-hammerhead battlecruiser with royal blue racing stripes & gold hull rails
    sections = [
        (-2.85, 0.38, 0.24, 0.28),
        (-2.10, 0.48, 0.30, 0.26),
        (-1.10, 0.64, 0.36, 0.26),
        ( 0.80, 0.56, 0.33, 0.26),
        ( 1.95, 0.44, 0.28, 0.28),
        ( 2.95, 0.32, 0.22, 0.30),
    ]
    add_loft(root, "HullMain", sections, mats["hull_silver"])

    # Ceremonial royal-blue longitudinal racing stripe + gold border rails (dorsal & ventral)
    for zs in (1.0, -1.0):
        add_box(root, f"CenterBlue_{zs}", (0.15, 0.0, zs * 0.36), (4.60, 0.14, 0.07), mats["royal_blue"], bevel=0.01)
        add_box(root, f"SpineRailP_{zs}", (0.15,  0.22, zs * 0.37), (3.80, 0.06, 0.07), mats["gold_trim"], bevel=0.008)
        add_box(root, f"SpineRailS_{zs}", (0.15, -0.22, zs * 0.37), (3.80, 0.06, 0.07), mats["gold_trim"], bevel=0.008)
        add_box(root, f"FlankGoldP_{zs}", (0.05,  0.54, zs * 0.28), (2.40, 0.08, 0.12), mats["gold_trim"], bevel=0.01)
        add_box(root, f"FlankGoldS_{zs}", (0.05, -0.54, zs * 0.28), (2.40, 0.08, 0.12), mats["gold_trim"], bevel=0.01)

    # Forward swept trapezoidal hammerhead
    fwd_hh = [
        (1.88, -0.44), (2.28, -1.32), (2.68, -1.28), (2.96, -0.48),
        (2.96,  0.48), (2.68,  1.28), (2.28,  1.32), (1.88,  0.44),
    ]
    add_prism(root, "FwdHH", fwd_hh, 0.24, mats["hull_silver"], bevel=0.03)
    for ys in (1.0, -1.0):
        add_box(root, f"FwdBlue_{ys}", (2.45, ys * 0.88, 0.0), (0.62, 0.14, 0.50), mats["royal_blue"], bevel=0.01)
        add_box(root, f"FwdGoldTip_{ys}", (2.48, ys * 1.30, 0.0), (0.44, 0.10, 0.50), mats["gold_trim"], bevel=0.015)
        add_box(root, f"FwdImp_{ys}", (2.52, ys * 0.66, 0.0), (0.10, 1.32, 0.53), mats["impeller_cyan"],
                rot=(0, 0, ys * math.radians(-10)), bevel=0.012)

    # Aft swept trapezoidal hammerhead
    aft_hh = [
        (-2.88, -0.46), (-2.64, -1.24), (-2.24, -1.24), (-1.86, -0.44),
        (-1.86,  0.44), (-2.24,  1.24), (-2.64,  1.24), (-2.88,  0.46),
    ]
    add_prism(root, "AftHH", aft_hh, 0.24, mats["hull_silver"], bevel=0.03)
    for ys in (1.0, -1.0):
        add_box(root, f"AftBlue_{ys}", (-2.42, ys * 0.82, 0.0), (0.58, 0.14, 0.50), mats["royal_blue"], bevel=0.01)
        add_box(root, f"AftGoldTip_{ys}", (-2.44, ys * 1.22, 0.0), (0.44, 0.10, 0.50), mats["gold_trim"], bevel=0.015)
        add_box(root, f"AftImp_{ys}", (-2.46, ys * 0.62, 0.0), (0.10, 1.24, 0.53), mats["impeller_cyan"],
                rot=(0, 0, ys * math.radians(10)), bevel=0.012)

    # Mid-aft raised bridge & radiator bastion
    add_box(root, "BridgeBase", (-1.12, 0.0, 0.0), (0.76, 1.42, 0.64), mats["hull_light"], bevel=0.03)
    add_box(root, "BridgeGold", (-1.12, 0.0, 0.0), (0.80, 1.46, 0.42), mats["gold_trim"], bevel=0.02)

    # Midship 2x5 vertical battery bays (port & stbd)
    for ys in (1.0, -1.0):
        for i in range(5):
            bx = -0.52 + i * 0.30
            add_box(root, f"VLS_{ys}_{i}", (bx, ys * 0.64, 0.0), (0.22, 0.22, 0.52), mats["dark_metal"], bevel=0.012)
            add_box(root, f"VLSGold_{ys}_{i}", (bx + 0.14, ys * 0.64, 0.0), (0.04, 0.24, 0.54), mats["gold_trim"], bevel=0.006)

    # 6 dorsal centerline turrets + 4 ventral
    for idx, tx in enumerate((-1.78, -1.26, -0.15, 0.24, 0.62, 1.00)):
        add_turret(root, f"TurD_{idx}", (tx, 0.0, 0.42), mats["hull_mid"], mats["dark_metal"], scale=0.82)
    for idx, tx in enumerate((-0.15, 0.24, 0.62, 1.00)):
        add_turret(root, f"TurV_{idx}", (tx, 0.0, -0.42), mats["hull_mid"], mats["dark_metal"], scale=0.82, flip_z=True)

    # 7-bell fanned stern thruster bank
    for idx, (ty, rad) in enumerate(((-0.92, 0.11), (-0.60, 0.14), (-0.30, 0.16), (0.0, 0.17),
                                     ( 0.30, 0.16), ( 0.60, 0.14), ( 0.92, 0.11))):
        tx = -2.86 + abs(ty) * 0.18
        add_thruster_bell(root, f"Thr_{idx}", tx, ty, 0.0, rad, 0.26, mats)


# ---------------------------------------------------------------------------
# 4. SLN WALLER (DN / SD — Sovereign SD / Frontier)
# ---------------------------------------------------------------------------

def build_waller(root, mats):
    # Massive broad-shouldered ceremonial superdreadnought with huge twin hammerheads & broadside sponsons
    sections = [
        (-2.85, 0.52, 0.32, 0.26),
        (-1.80, 0.62, 0.38, 0.24),
        (-0.85, 0.80, 0.44, 0.24),
        ( 0.95, 0.76, 0.42, 0.24),
        ( 1.95, 0.58, 0.36, 0.26),
        ( 2.95, 0.46, 0.30, 0.28),
    ]
    add_loft(root, "HullMain", sections, mats["hull_silver"])

    # Heavy stepped dorsal & ventral armored citadel spine
    for zs in (1.0, -1.0):
        add_box(root, f"CitadelAft_{zs}", (-0.75, 0.0, zs * 0.46), (1.75, 0.54, 0.18), mats["hull_light"], bevel=0.035)
        add_box(root, f"CitadelFwd_{zs}", ( 1.05, 0.0, zs * 0.42), (1.65, 0.46, 0.14), mats["hull_light"], bevel=0.03)
        add_box(root, f"CitGoldAft_{zs}", (-0.75, 0.0, zs * 0.43), (1.82, 0.60, 0.08), mats["gold_trim"], bevel=0.015)
        add_box(root, f"CitGoldFwd_{zs}", ( 1.05, 0.0, zs * 0.39), (1.72, 0.52, 0.08), mats["gold_trim"], bevel=0.015)

    # Huge swept-bevel forward hammerhead
    fwd_hh = [
        (1.68, -0.58), (2.06, -1.52), (2.56, -1.48), (2.98, -0.68),
        (2.98,  0.68), (2.56,  1.48), (2.06,  1.52), (1.68,  0.58),
    ]
    add_prism(root, "FwdHH", fwd_hh, 0.30, mats["hull_silver"], bevel=0.04)
    for ys in (1.0, -1.0):
        add_box(root, f"FwdBlue1_{ys}", (2.34, ys * 0.96, 0.0), (0.86, 0.16, 0.62), mats["royal_blue"], bevel=0.012)
        add_box(root, f"FwdBlue2_{ys}", (2.34, ys * 0.72, 0.0), (0.82, 0.09, 0.62), mats["royal_blue"], bevel=0.01)
        add_box(root, f"FwdGoldCap_{ys}", (2.32, ys * 1.50, 0.0), (0.56, 0.11, 0.62), mats["gold_trim"], bevel=0.018)
        add_box(root, f"FwdImp_{ys}", (2.28, ys * 0.78, 0.0), (0.11, 1.52, 0.65), mats["impeller_cyan"],
                rot=(0, 0, ys * math.radians(-8)), bevel=0.015)

    # Huge swept-bevel aft hammerhead
    aft_hh = [
        (-2.88, -0.64), (-2.60, -1.42), (-2.12, -1.42), (-1.70, -0.58),
        (-1.70,  0.58), (-2.12,  1.42), (-2.60,  1.42), (-2.88,  0.64),
    ]
    add_prism(root, "AftHH", aft_hh, 0.29, mats["hull_silver"], bevel=0.04)
    for ys in (1.0, -1.0):
        add_box(root, f"AftBlue_{ys}", (-2.34, ys * 0.92, 0.0), (0.78, 0.16, 0.60), mats["royal_blue"], bevel=0.012)
        add_box(root, f"AftGoldCap_{ys}", (-2.36, ys * 1.40, 0.0), (0.54, 0.11, 0.60), mats["gold_trim"], bevel=0.018)
        add_box(root, f"AftImp_{ys}", (-2.30, ys * 0.72, 0.0), (0.11, 1.42, 0.63), mats["impeller_cyan"],
                rot=(0, 0, ys * math.radians(8)), bevel=0.015)

    # Twin heavy broadside graser turret sponsons per flank + 2x5 missile bays
    for ys in (1.0, -1.0):
        for sx in (-0.86, 0.62):
            add_box(root, f"Sponson_{ys}_{sx}", (sx, ys * 0.84, 0.0), (0.42, 0.32, 0.56), mats["hull_light"], bevel=0.025)
            add_turret(root, f"SponTur_{ys}_{sx}", (sx, ys * 0.94, 0.18), mats["hull_mid"], mats["dark_metal"],
                       scale=0.95, barrels=2, yaw=0.0)
        for i in range(5):
            bx = -0.50 + i * 0.22
            add_box(root, f"WallBay_{ys}_{i}", (bx, ys * 0.78, 0.0), (0.16, 0.20, 0.54), mats["dark_metal"], bevel=0.01)

    # Heavy centerline spinal turret mounts
    add_turret(root, "SpinalAftD", (-1.05, 0.0, 0.56), mats["hull_mid"], mats["dark_metal"], scale=1.05)
    add_turret(root, "SpinalFwdD", ( 0.95, 0.0, 0.50), mats["hull_mid"], mats["dark_metal"], scale=1.05)
    add_turret(root, "SpinalAftV", (-1.05, 0.0, -0.56), mats["hull_mid"], mats["dark_metal"], scale=1.05, flip_z=True)
    add_turret(root, "SpinalFwdV", ( 0.95, 0.0, -0.50), mats["hull_mid"], mats["dark_metal"], scale=1.05, flip_z=True)

    # 8-bell stern thruster row
    for idx, ty in enumerate((-1.10, -0.78, -0.46, -0.15, 0.15, 0.46, 0.78, 1.10)):
        tx = -2.86 + abs(ty) * 0.16
        add_thruster_bell(root, f"Thr_{idx}", tx, ty, 0.0, 0.145, 0.26, mats)


# ---------------------------------------------------------------------------
# 5. SLN PODNOUGHT (SD(P) — Sovereign SD(P) / Indomitable)
# ---------------------------------------------------------------------------

def build_podnought(root, mats):
    # Colossal heavy double-hammerhead SD(P) with 2x10 dense recessed pod bays & royal-blue keel
    sections = [
        (-2.85, 0.58, 0.36, 0.24),
        (-1.70, 0.76, 0.44, 0.22),
        ( 0.00, 0.92, 0.48, 0.22),
        ( 1.70, 0.76, 0.44, 0.22),
        ( 2.88, 0.58, 0.36, 0.24),
    ]
    add_loft(root, "HullMain", sections, mats["hull_silver"])

    # Heavy central armored keel spine with royal-blue stripe & gold frame
    for zs in (1.0, -1.0):
        add_box(root, f"KeelSpine_{zs}", (0.0, 0.0, zs * 0.48), (4.60, 0.52, 0.16), mats["hull_light"], bevel=0.03)
        add_box(root, f"KeelBlue_{zs}", (0.0, 0.0, zs * 0.56), (4.50, 0.16, 0.04), mats["royal_blue"], bevel=0.008)
        add_box(root, f"KeelGoldA_{zs}", (-1.92, 0.0, zs * 0.50), (0.84, 0.62, 0.12), mats["gold_trim"], bevel=0.02)
        add_box(root, f"KeelGoldF_{zs}", ( 1.92, 0.0, zs * 0.50), (0.84, 0.62, 0.12), mats["gold_trim"], bevel=0.02)

    # Central heavy broadside turret bastion dividing the pod bays
    add_box(root, "CenterBastion", (0.0, 0.0, 0.0), (0.48, 2.04, 0.86), mats["hull_light"], bevel=0.03)
    add_box(root, "CenterGold", (0.0, 0.0, 0.0), (0.52, 2.08, 0.52), mats["gold_trim"], bevel=0.02)
    for ys in (1.0, -1.0):
        add_turret(root, f"MidBastTurD_{ys}", (0.0, ys * 0.94, 0.44), mats["hull_mid"], mats["dark_metal"],
                   scale=0.92, barrels=3, yaw=ys * math.radians(90))
        add_turret(root, f"MidBastTurV_{ys}", (0.0, ys * 0.94, -0.44), mats["hull_mid"], mats["dark_metal"],
                   scale=0.92, barrels=3, yaw=ys * math.radians(90), flip_z=True)

    # 2x10 dense recessed pod bay hatches (two blocks of 5 per flank, dorsal & ventral)
    for zs in (1.0, -1.0):
        for ys in (1.0, -1.0):
            for bx in (-1.28, -1.02, -0.76, -0.50, -0.34, 0.34, 0.50, 0.76, 1.02, 1.28):
                add_box(root, f"PodBay_{zs}_{ys}_{bx:.2f}", (bx, ys * 0.58, zs * 0.45),
                        (0.18, 0.48, 0.08), mats["dark_metal"], bevel=0.01)
            # Flanking broadside heavy turrets (6 per side)
            for tx in (-1.22, -0.84, -0.48, 0.48, 0.84, 1.22):
                add_turret(root, f"BroadTur_{zs}_{ys}_{tx:.2f}", (tx, ys * 0.92, zs * 0.38),
                           mats["hull_mid"], mats["dark_metal"], scale=0.74, barrels=2,
                           yaw=ys * math.radians(90), flip_z=(zs < 0))

    # Royal-blue transverse collar bands bracketing the pod section
    for bx in (-1.52, 1.52):
        add_box(root, f"CollarBlue_{bx}", (bx, 0.0, 0.0), (0.20, 1.88, 0.90), mats["royal_blue"], bevel=0.015)
        add_box(root, f"CollarGold_{bx}", (bx, 0.0, 0.0), (0.24, 1.90, 0.46), mats["gold_trim"], bevel=0.012)

    # Massive square-beveled forward hammerhead
    fwd_hh = [
        (1.78, -0.76), (2.06, -1.62), (2.68, -1.62), (2.98, -0.72),
        (2.98,  0.72), (2.68,  1.62), (2.06,  1.62), (1.78,  0.76),
    ]
    add_prism(root, "FwdHH", fwd_hh, 0.34, mats["hull_silver"], bevel=0.04)
    for ys in (1.0, -1.0):
        add_box(root, f"FwdGoldFrame_{ys}", (2.38, ys * 1.60, 0.0), (0.66, 0.12, 0.70), mats["gold_trim"], bevel=0.02)
        add_box(root, f"FwdBlueBand_{ys}", (2.34, ys * 1.14, 0.0), (0.20, 0.90, 0.70), mats["royal_blue"], bevel=0.012)
        # Luminous cyan bevel strips along forward angled face + wing tip
        add_box(root, f"FwdImpFace_{ys}", (2.82, ys * 1.16, 0.0), (0.11, 0.78, 0.66), mats["impeller_cyan"],
                rot=(0, 0, ys * math.radians(-18)), bevel=0.012)
        add_box(root, f"FwdImpTip_{ys}", (2.38, ys * 1.66, 0.0), (0.34, 0.08, 0.56), mats["impeller_cyan"], bevel=0.01)

    # Massive square-beveled aft hammerhead
    aft_hh = [
        (-2.88, -0.72), (-2.64, -1.58), (-2.04, -1.58), (-1.78, -0.76),
        (-1.78,  0.76), (-2.04,  1.58), (-2.64,  1.58), (-2.88,  0.72),
    ]
    add_prism(root, "AftHH", aft_hh, 0.33, mats["hull_silver"], bevel=0.04)
    for ys in (1.0, -1.0):
        add_box(root, f"AftGoldFrame_{ys}", (-2.34, ys * 1.56, 0.0), (0.64, 0.12, 0.68), mats["gold_trim"], bevel=0.02)
        add_box(root, f"AftBlueBand_{ys}", (-2.32, ys * 1.10, 0.0), (0.20, 0.88, 0.68), mats["royal_blue"], bevel=0.012)
        add_box(root, f"AftImpTip_{ys}", (-2.34, ys * 1.62, 0.0), (0.34, 0.08, 0.54), mats["impeller_cyan"], bevel=0.01)

    # 9-bell stern thruster bank
    for idx, ty in enumerate((-1.28, -0.96, -0.64, -0.32, 0.0, 0.32, 0.64, 0.96, 1.28)):
        tx = -2.86 + abs(ty) * 0.12
        add_thruster_bell(root, f"Thr_{idx}", tx, ty, 0.0, 0.145, 0.26, mats)


# ---------------------------------------------------------------------------
# 6. SLN LAC CARRIER (CLAC — Aegis / Invincible)
# ---------------------------------------------------------------------------

def build_clac(root, mats):
    # Gleaming pearlescent white-silver carrier with twin glowing cyan neck rings,
    # curved gull-wing fore/aft hammerheads & a cavernous central open through-deck trench
    # Build port & starboard main hull pontoons flanking the open central flight trench
    for ys in (1.0, -1.0):
        pontoon = [
            (-1.92, ys * 0.28), (-1.38, ys * 0.72), (0.10, ys * 0.74),
            ( 0.55, ys * 0.62), ( 1.42, ys * 0.56), (1.92, ys * 0.28),
            ( 1.92, ys * 0.18), ( 1.40, ys * 0.24), (-1.40, ys * 0.24), (-1.92, ys * 0.18),
        ]
        # Ensure CCW winding
        if ys < 0:
            pontoon = list(reversed(pontoon))
        add_prism(root, f"Pontoon_{ys}", pontoon, 0.34, mats["pearl_white"], bevel=0.035)
        # Champagne-gold longitudinal trim stripe
        add_box(root, f"GoldRail_{ys}", (0.0, ys * 0.44, 0.0), (2.75, 0.06, 0.70), mats["gold_champagne"], bevel=0.01)
        # Flanking heavy PD/graser battery clusters
        for tx in (-0.98, -0.64, -0.30, 0.58, 0.88):
            add_turret(root, f"ClacTurD_{ys}_{tx:.2f}", (tx, ys * 0.52, 0.36),
                       mats["pearl_shade"], mats["dark_metal"], scale=0.68, yaw=ys * math.radians(90))
            add_turret(root, f"ClacTurV_{ys}_{tx:.2f}", (tx, ys * 0.52, -0.36),
                       mats["pearl_shade"], mats["dark_metal"], scale=0.68, yaw=ys * math.radians(90), flip_z=True)

    # Central recessed flight deck core (recessed both dorsal & ventral so trench reads at 0° and 180°)
    add_box(root, "FlightDeckCore", (0.0, 0.0, 0.0), (3.10, 0.58, 0.36), mats["dark_deck"], bevel=0.02)
    # Twin launch catapult rails + cyan runway lights on dorsal & ventral deck faces
    for zs in (1.0, -1.0):
        for ry in (-0.11, 0.11):
            add_box(root, f"CatRail_{zs}_{ry:.2f}", (0.0, ry, zs * 0.19), (2.65, 0.045, 0.04), mats["pearl_shade"], bevel=0.006)
        for lx in (-1.15, -0.75, -0.35, 0.35, 0.75, 1.15):
            for ly in (-0.21, 0.21):
                add_box(root, f"RunLight_{zs}_{lx:.2f}_{ly:.2f}", (lx, ly, zs * 0.19),
                        (0.08, 0.035, 0.03), mats["bay_cyan"], bevel=0.004)
    # Central cross-deck control bridge spanning the middle of the trench
    add_box(root, "MidCrossDeck", (0.0, 0.0, 0.0), (0.44, 0.56, 0.44), mats["pearl_shade"], bevel=0.02)

    # Twin huge glowing ice-cyan cylindrical impeller neck rings (fore & aft)
    for nx in (-2.04, 2.04):
        add_cyl(root, f"NeckRing_{nx}", (nx, 0.0, 0.0), 0.42, 0.18, mats["impeller_cyan"],
                rot=(0, math.radians(90), 0), verts=28)
        add_cyl(root, f"NeckCollarIn_{nx}", (nx - (0.12 if nx > 0 else -0.12), 0.0, 0.0), 0.44, 0.06, mats["gold_champagne"],
                rot=(0, math.radians(90), 0), verts=28)
        add_cyl(root, f"NeckCollarOut_{nx}", (nx + (0.12 if nx > 0 else -0.12), 0.0, 0.0), 0.44, 0.06, mats["gold_champagne"],
                rot=(0, math.radians(90), 0), verts=28)

    # Curved gull-wing fore & aft pearlescent hammerheads
    for xs in (1.0, -1.0):
        hh = [
            (xs * 2.16, -0.38), (xs * 2.46, -1.24), (xs * 2.86, -1.20),
            (xs * 3.04, -0.34), (xs * 3.04,  0.34), (xs * 2.86,  1.20),
            (xs * 2.46,  1.24), (xs * 2.16,  0.38),
        ]
        if xs < 0:
            hh = list(reversed(hh))
        add_prism(root, f"GullHH_{xs}", hh, 0.25, mats["pearl_white"], bevel=0.04)
        # Champagne-gold nose/tail cap & outer wing trim
        add_box(root, f"GullCap_{xs}", (xs * 2.74, 0.0, 0.0), (0.46, 0.44, 0.52), mats["pearl_shade"], bevel=0.03)
        for ys in (1.0, -1.0):
            add_box(root, f"GullGold_{xs}_{ys}", (xs * 2.78, ys * 0.88, 0.0), (0.12, 0.72, 0.52),
                    mats["gold_champagne"], rot=(0, 0, xs * ys * math.radians(-16)), bevel=0.015)


# ---------------------------------------------------------------------------
# 7. SLN LAC SQUADRON (Valkyrie / Starhawk 3-Ship Swept-Diamond Wing)
# ---------------------------------------------------------------------------

def _build_single_sln_lac(root, prefix, offset, mats, scale=1.0):
    ox, oy, oz = offset
    s = scale

    # Sleek pearlescent white-silver swept-diamond body
    wing_pts = [
        (-0.88 * s, -0.34 * s),
        (-0.62 * s, -0.44 * s),
        (-0.34 * s, -1.04 * s),
        (-0.14 * s, -1.04 * s),
        ( 0.42 * s, -0.36 * s),
        ( 1.06 * s, -0.06 * s),
        ( 1.06 * s,  0.06 * s),
        ( 0.42 * s,  0.36 * s),
        (-0.14 * s,  1.04 * s),
        (-0.34 * s,  1.04 * s),
        (-0.62 * s,  0.44 * s),
        (-0.88 * s,  0.34 * s),
    ]
    add_prism(root, f"{prefix}_Wing", wing_pts, 0.13 * s, mats["pearl_white"],
              x_off=ox, y_off=oy, z_off=oz, bevel=0.025 * s)

    # Raised central fuselage spine + nose graser housing
    add_box(root, f"{prefix}_Spine", (ox + 0.04 * s, oy, oz),
            (1.48 * s, 0.34 * s, 0.34 * s), mats["pearl_shade"], bevel=0.03 * s)
    add_box(root, f"{prefix}_NoseGun", (ox + 0.76 * s, oy, oz),
            (0.32 * s, 0.14 * s, 0.24 * s), mats["dark_metal"], bevel=0.015 * s)
    add_box(root, f"{prefix}_NoseGold", (ox + 0.72 * s, oy, oz),
            (0.38 * s, 0.20 * s, 0.26 * s), mats["gold_champagne"], bevel=0.012 * s)

    # Champagne-gold leading-edge chevrons & dorsal cockpit collar
    for ys in (1.0, -1.0):
        add_box(root, f"{prefix}_GoldEdge_{ys}", (ox + 0.12 * s, oy + ys * 0.64 * s, oz),
                (0.76 * s, 0.08 * s, 0.28 * s), mats["gold_champagne"],
                rot=(0, 0, ys * math.radians(-48)), bevel=0.01 * s)
        # Twin dorsal/ventral wing-root missile blisters
        add_box(root, f"{prefix}_Pod_{ys}", (ox - 0.34 * s, oy + ys * 0.36 * s, oz),
                (0.54 * s, 0.22 * s, 0.34 * s), mats["pearl_shade"], bevel=0.02 * s)
        add_box(root, f"{prefix}_PodMouth_{ys}", (ox - 0.06 * s, oy + ys * 0.36 * s, oz),
                (0.10 * s, 0.18 * s, 0.26 * s), mats["dark_metal"], bevel=0.008 * s)

    # Wide glowing sky-cyan stern thruster bar
    add_box(root, f"{prefix}_SternFrame", (ox - 0.88 * s, oy, oz),
            (0.14 * s, 0.56 * s, 0.24 * s), mats["dark_metal"], bevel=0.015 * s)
    add_box(root, f"{prefix}_SternGlow", (ox - 0.96 * s, oy, oz),
            (0.06 * s, 0.48 * s, 0.16 * s), mats["impeller_cyan"], bevel=0.008 * s)


def build_lac(root, mats):
    # Tight 3-ship V-formation of Valkyrie swept-diamond SLN heavy LACs
    _build_single_sln_lac(root, "Lead",  ( 0.58,  0.00,  0.00), mats, scale=0.86)
    _build_single_sln_lac(root, "WingP", (-0.52,  1.06,  0.10), mats, scale=0.82)
    _build_single_sln_lac(root, "WingS", (-0.52, -1.06, -0.10), mats, scale=0.82)


# ---------------------------------------------------------------------------
# Camera & Render Loop
# ---------------------------------------------------------------------------

def render_tier(tier_name, builder_fn, res_x, res_y, ortho_scale):
    clear_scene()
    setup_render(res_x, res_y, samples=22)
    setup_lighting()
    mats = build_materials()

    root = bpy.data.objects.new(f"SLN_{tier_name}_Root", None)
    bpy.context.collection.objects.link(root)
    builder_fn(root, mats)

    cam_data = bpy.data.cameras.new("Cam")
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    bpy.context.scene.camera = cam_obj

    tdir = os.path.join(OUT_ROOT, tier_name)
    os.makedirs(tdir, exist_ok=True)

    # 1. 3/4 Hero beauty render
    bpy.context.scene.render.resolution_x = 512
    bpy.context.scene.render.resolution_y = 320
    cam_data.type = "PERSP"
    cam_data.lens = 58.0
    dist = ortho_scale * 1.16
    cam_obj.location = Vector((dist * 0.64, -dist * 0.72, dist * 0.52))
    direction = Vector((0.0, 0.0, 0.0)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    root.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
    bpy.context.scene.render.filepath = os.path.join(tdir, "hero.png")
    bpy.ops.render.render(write_still=True)

    # 2. 36-frame orthographic top-down longitudinal roll (0..350 deg, bow +X)
    bpy.context.scene.render.resolution_x = res_x
    bpy.context.scene.render.resolution_y = res_y
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_obj.location = Vector((0.0, 0.0, 12.0))
    cam_obj.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")

    for idx in range(36):
        deg = idx * 10
        root.rotation_euler = Euler((math.radians(deg), 0.0, 0.0), "XYZ")
        bpy.context.scene.render.filepath = os.path.join(tdir, f"roll_{idx:02d}_{deg:03d}deg.png")
        bpy.ops.render.render(write_still=True)

    print(f"WAVE6_RENDERED: {tier_name} ({res_x}x{res_y} x36)", flush=True)


TIERS = [
    ("escort",        build_escort,        320, 128, 6.20),
    ("cruiser",       build_cruiser,       320, 128, 7.60),
    ("battlecruiser", build_battlecruiser, 320, 128, 7.20),
    ("waller",        build_waller,        320, 128, 8.20),
    ("podnought",     build_podnought,     320, 128, 8.70),
    ("clac",          build_clac,          320, 128, 7.10),
    ("lac",           build_lac,           256, 256, 4.45),
]


def main():
    selected = None
    if "--" in sys.argv:
        idx = sys.argv.index("--")
        args = [a.strip().lower() for a in sys.argv[idx + 1:] if a.strip()]
        if args:
            selected = set(args)

    for (name, fn, rx, ry, oscale) in TIERS:
        if selected is not None and name not in selected:
            continue
        render_tier(name, fn, rx, ry, oscale)
    print("WAVE6_ALL_RENDERS_COMPLETE", flush=True)


if __name__ == "__main__":
    main()
