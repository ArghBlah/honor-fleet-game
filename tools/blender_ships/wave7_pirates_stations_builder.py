"""
Wave 7 (Final Wave) — Pirates, Misc & Orbital Stations 10-Model 3D Roll-Sprite Builder
Headless Blender Cycles CPU builder generating 36-frame (10 deg step) longitudinal
roll sequences + 3/4 hero beauty shots for the final 10 models (42/52 -> 52/52):
  pirates/escort, pirates/cruiser, pirates/battlecruiser, pirates/station,
  misc/merchant, misc/platform,
  stations/depot, stations/fort, stations/shipyard, stations/station

Grounded in assets/ship_sprites/{pirates,misc,stations}/*.webp (zero brick/tile textures).

Usage:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender_ships/wave7_pirates_stations_builder.py [-- pirates_escort ...]
"""
import bpy
import bmesh
import math
import os
import sys
from mathutils import Vector, Euler

OUT_ROOT = "/tmp/wave7_renders"


# ---------------------------------------------------------------------------
# Scene, Lighting & Material Utilities (zero bricks/tiles)
# ---------------------------------------------------------------------------

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_render(res_x, res_y, samples=22):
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
    scene.view_settings.exposure = 0.22

    world = bpy.data.worlds.new("Wave7World")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Color"].default_value = (0.045, 0.052, 0.068, 1.0)
    bg.inputs["Strength"].default_value = 0.72
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])


def setup_lighting():
    key_data = bpy.data.lights.new("StarKey", type="SUN")
    key_data.energy = 4.3
    key_data.color = (1.0, 0.96, 0.90)
    key_data.angle = math.radians(3.0)
    key_obj = bpy.data.objects.new("StarKey", key_data)
    bpy.context.collection.objects.link(key_obj)
    key_obj.rotation_euler = Euler((math.radians(32), math.radians(26), math.radians(-38)), "XYZ")

    fill_data = bpy.data.lights.new("RimFill", type="SUN")
    fill_data.energy = 1.4
    fill_data.color = (0.68, 0.80, 0.98)
    fill_data.angle = math.radians(16.0)
    fill_obj = bpy.data.objects.new("RimFill", fill_data)
    bpy.context.collection.objects.link(fill_obj)
    fill_obj.rotation_euler = Euler((math.radians(-42), math.radians(-30), math.radians(140)), "XYZ")

    bot_data = bpy.data.lights.new("VentralFill", type="SUN")
    bot_data.energy = 0.95
    bot_data.color = (0.76, 0.82, 0.92)
    bot_data.angle = math.radians(22.0)
    bot_obj = bpy.data.objects.new("VentralFill", bot_data)
    bpy.context.collection.objects.link(bot_obj)
    bot_obj.rotation_euler = Euler((math.radians(150), math.radians(18), math.radians(30)), "XYZ")


def make_armor_mat(name, base_col, dark_col, metallic=0.62, roughness=0.40, noise_scale=8.0, bump_str=0.07):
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
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = noise_scale
    noise.inputs["Detail"].default_value = 6.0
    noise.inputs["Roughness"].default_value = 0.56
    nt.links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])

    mix_col = nt.nodes.new("ShaderNodeMix")
    mix_col.data_type = "RGBA"
    mix_col.inputs["A"].default_value = (*base_col, 1.0)
    mix_col.inputs["B"].default_value = (*dark_col, 1.0)
    nt.links.new(noise.outputs["Fac"], mix_col.inputs["Factor"])

    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.samples = 8
    ao.inputs["Distance"].default_value = 0.45
    nt.links.new(mix_col.outputs["Result"], ao.inputs["Color"])

    mix_ao = nt.nodes.new("ShaderNodeMix")
    mix_ao.data_type = "RGBA"
    mix_ao.blend_type = "MULTIPLY"
    mix_ao.inputs["Factor"].default_value = 0.58
    nt.links.new(mix_col.outputs["Result"], mix_ao.inputs["A"])
    nt.links.new(ao.outputs["Color"], mix_ao.inputs["B"])
    nt.links.new(mix_ao.outputs["Result"], bsdf.inputs["Base Color"])

    map_r = nt.nodes.new("ShaderNodeMapRange")
    map_r.inputs["To Min"].default_value = max(0.18, roughness - 0.10)
    map_r.inputs["To Max"].default_value = min(0.86, roughness + 0.14)
    nt.links.new(noise.outputs["Fac"], map_r.inputs["Value"])
    nt.links.new(map_r.outputs["Result"], bsdf.inputs["Roughness"])

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = bump_str
    bump.inputs["Distance"].default_value = 0.035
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
        # Pirate rusted scrap-steel, dried crimson warpaint, ochre hazard
        "pir_iron": make_armor_mat("W7_PirIron", (0.31, 0.30, 0.28), (0.18, 0.15, 0.13), 0.72, 0.50, 9.5, 0.09),
        "pir_rust": make_armor_mat("W7_PirRust", (0.38, 0.22, 0.14), (0.20, 0.11, 0.07), 0.48, 0.62, 11.0, 0.11),
        "pir_red": make_armor_mat("W7_PirRed", (0.46, 0.13, 0.10), (0.26, 0.07, 0.05), 0.35, 0.52, 8.5, 0.07),
        "hazard_ochre": make_armor_mat("W7_HazardOchre", (0.72, 0.52, 0.12), (0.46, 0.30, 0.06), 0.30, 0.48, 10.0, 0.05),
        "pir_bronze": make_armor_mat("W7_PirBronze", (0.42, 0.33, 0.24), (0.24, 0.18, 0.13), 0.68, 0.48, 9.0, 0.08),
        # Merchant commercial off-white, tan, container blue-grey
        "merch_white": make_armor_mat("W7_MerchWhite", (0.64, 0.62, 0.56), (0.46, 0.44, 0.39), 0.34, 0.48, 8.0, 0.06),
        "merch_tan": make_armor_mat("W7_MerchTan", (0.52, 0.44, 0.32), (0.34, 0.28, 0.20), 0.32, 0.54, 9.0, 0.07),
        "merch_blue": make_armor_mat("W7_MerchBlue", (0.30, 0.40, 0.48), (0.20, 0.28, 0.34), 0.40, 0.46, 9.0, 0.06),
        # Industrial orbital stations & missile platform steel
        "sta_steel": make_armor_mat("W7_StaSteel", (0.42, 0.46, 0.50), (0.28, 0.31, 0.35), 0.64, 0.38, 7.5, 0.06),
        "sta_light": make_armor_mat("W7_StaLight", (0.56, 0.60, 0.64), (0.42, 0.46, 0.50), 0.58, 0.34, 7.0, 0.05),
        "sta_dark": make_armor_mat("W7_StaDark", (0.22, 0.25, 0.28), (0.13, 0.15, 0.18), 0.74, 0.44, 10.5, 0.07),
        "dark_metal": make_armor_mat("W7_DarkMetal", (0.14, 0.15, 0.17), (0.08, 0.09, 0.10), 0.78, 0.44, 12.0, 0.07),
        # Emissives
        "glow_orange": make_emissive_mat("W7_GlowOrange", (1.0, 0.36, 0.08), strength=6.5),
        "glow_amber": make_emissive_mat("W7_GlowAmber", (1.0, 0.68, 0.22), strength=5.0),
        "glow_cyan": make_emissive_mat("W7_GlowCyan", (0.36, 0.90, 1.0), strength=6.5),
        "glow_green": make_emissive_mat("W7_GlowGreen", (0.24, 0.96, 0.48), strength=5.2),
    }


# ---------------------------------------------------------------------------
# Geometry Helpers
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


def add_box(root, name, loc, size, mat, rot=(0, 0, 0), bevel=0.02):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0], size[1], size[2])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finalize(obj, root, mat, bevel_width=bevel)


def add_cyl(root, name, loc, radius, depth, mat, rot=(0, 0, 0), verts=20, bevel=0.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return _finalize(obj, root, mat, bevel_width=bevel)


def add_cone(root, name, loc, r1, r2, depth, mat, rot=(0, 0, 0), verts=16):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return _finalize(obj, root, mat)


def add_sphere(root, name, loc, radius, mat, segs=20, rings=14):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    return _finalize(obj, root, mat)


def add_prism(root, name, xy_pts, z_half, mat, x_off=0.0, y_off=0.0, z_off=0.0, bevel=0.025):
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


def add_loft(root, name, sections, mat):
    mesh = bpy.data.meshes.new(name + "_Mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    rings = []
    for (x, hy, hz, ch) in sections:
        c_y = hy * (1.0 - ch)
        c_z = hz * (1.0 - ch)
        pts = [
            (x,  c_y,  hz), (x,  hy,  c_z), (x,  hy, -c_z), (x,  c_y, -hz),
            (x, -c_y, -hz), (x, -hy, -c_z), (x, -hy,  c_z), (x, -c_y,  hz),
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
    return _finalize(obj, root, mat)


def add_turret(root, name, loc, mat_base, mat_gun, scale=1.0, barrels=2, yaw=0.0, flip_z=False):
    s = scale
    zs = -1.0 if flip_z else 1.0
    add_cyl(root, name + "_Base", loc, 0.14 * s, 0.08 * s, mat_base, verts=12)
    add_box(root, name + "_House", (loc[0] - 0.02 * s, loc[1], loc[2] + zs * 0.06 * s),
            (0.22 * s, 0.16 * s, 0.08 * s), mat_base, rot=(0, 0, yaw), bevel=0.01 * s)
    offs = (-0.045 * s, 0.045 * s) if barrels == 2 else (-0.055 * s, 0.0, 0.055 * s) if barrels == 3 else (0.0,)
    ca, sa = math.cos(yaw), math.sin(yaw)
    for idx, bo in enumerate(offs):
        bx = loc[0] + ca * (0.17 * s) - sa * bo
        by = loc[1] + sa * (0.17 * s) + ca * bo
        bz = loc[2] + zs * 0.065 * s
        add_cyl(root, f"{name}_B{idx}", (bx, by, bz), 0.018 * s, 0.25 * s, mat_gun,
                rot=(0, math.radians(90), yaw), verts=8)


def add_thruster(root, name, x_stern, y, z, radius, length, mats, glow_key="glow_orange"):
    add_cone(root, name + "_Noz", (x_stern - length * 0.45, y, z),
             radius * 0.76, radius, length, mats["dark_metal"], rot=(0, math.radians(90), 0), verts=14)
    add_cyl(root, name + "_Glow", (x_stern - length * 0.90, y, z),
            radius * 0.56, 0.04, mats[glow_key], rot=(0, math.radians(90), 0), verts=12)


# ---------------------------------------------------------------------------
# 1. PIRATES ESCORT (Corsair Scrap-Raider)
# ---------------------------------------------------------------------------

def build_pirates_escort(root, mats):
    # Kitbashed skeletal scrap-metal spine with patched armor plates & exposed reactor coils
    add_box(root, "SpineCore", (-0.10, 0.0, 0.0), (4.10, 0.52, 0.36), mats["pir_iron"], bevel=0.02)
    # Welded mismatched armor patches along spine
    add_box(root, "PatchA", (-0.52,  0.04, 0.18), (0.82, 0.58, 0.12), mats["pir_rust"], rot=(0, 0, 0.06), bevel=0.015)
    add_box(root, "PatchB", ( 0.48, -0.04, 0.16), (0.94, 0.50, 0.11), mats["pir_red"], rot=(0, 0, -0.05), bevel=0.015)
    add_box(root, "PatchC", ( 0.15,  0.02, -0.18), (1.30, 0.54, 0.12), mats["pir_rust"], bevel=0.015)
    add_box(root, "HazardMid", (0.58, 0.0, 0.0), (0.28, 0.58, 0.40), mats["hazard_ochre"], rot=(0, 0, 0.25), bevel=0.01)

    # Asymmetric offset bridge box (port) + welded side turret sponson (stbd)
    add_box(root, "BridgeBox", (-0.52, 0.46, 0.12), (0.72, 0.42, 0.38), mats["pir_iron"], bevel=0.02)
    add_box(root, "SideSponson", (-0.52, -0.46, 0.0), (0.54, 0.40, 0.30), mats["dark_metal"], bevel=0.02)
    add_turret(root, "SideTur", (-0.52, -0.52, 0.14), mats["pir_iron"], mats["dark_metal"], scale=0.88, yaw=-math.radians(55))

    # Glowing orange exposed reactor coils fore & aft of midship
    for cx in (-1.08, 1.05):
        for ys in (-0.34, 0.34):
            add_cyl(root, f"Coil_{cx}_{ys}", (cx, ys, 0.0), 0.12, 0.36, mats["glow_orange"],
                    rot=(0, math.radians(90), 0), verts=14)

    # Spiked scrap-metal bow hammerhead with twin chase guns & strapped rocket rack
    bow_hh = [
        (1.26, -0.36), (1.62, -1.24), (2.06, -1.16), (2.28, -0.34),
        (2.28,  0.34), (2.06,  1.16), (1.62,  1.24), (1.26,  0.36),
    ]
    add_prism(root, "BowHH", bow_hh, 0.22, mats["pir_iron"], bevel=0.025)
    add_box(root, "BowPatch", (1.84, 0.58, 0.0), (0.48, 0.80, 0.46), mats["pir_rust"], bevel=0.015)
    for ys in (-0.82, 0.82):
        add_box(root, f"BowHaz_{ys}", (1.92, ys, 0.0), (0.24, 0.36, 0.48), mats["hazard_ochre"], rot=(0, 0, ys * 0.3), bevel=0.01)
        # Jagged ramming spikes on bow leading edge
        add_cone(root, f"Spike1_{ys}", (2.34, ys * 1.15, 0.0), 0.11, 0.01, 0.46, mats["pir_rust"],
                 rot=(0, math.radians(90), 0), verts=6)
    add_turret(root, "BowTur", (1.76, 0.0, 0.24), mats["pir_iron"], mats["dark_metal"], scale=0.86)
    # Strapped 3-tube rocket rack on stbd wing
    for ri in range(3):
        add_cyl(root, f"Rkt_{ri}", (1.58, -0.88 - ri * 0.11, 0.26), 0.045, 0.44, mats["pir_red"],
                rot=(0, math.radians(90), 0.18), verts=10)

    # 5 mismatched stern thruster pods
    for idx, (ty, rad, ln) in enumerate(((-0.78, 0.13, 0.28), (-0.42, 0.19, 0.34), (0.0, 0.15, 0.28),
                                         ( 0.42, 0.19, 0.34), ( 0.78, 0.13, 0.28))):
        add_box(root, f"EngBlock_{idx}", (-1.94, ty, 0.0), (0.78, rad * 1.9, rad * 1.7),
                mats["hazard_ochre"] if abs(ty) > 0.6 else mats["pir_iron"], bevel=0.02)
        add_thruster(root, f"Thr_{idx}", -2.32, ty, 0.0, rad, ln, mats, "glow_orange")


# ---------------------------------------------------------------------------
# 2. PIRATES CRUISER (Corsair Heavy Hammerhead Raider)
# ---------------------------------------------------------------------------

def build_pirates_cruiser(root, mats):
    sections = [
        (-2.55, 0.44, 0.28, 0.26),
        (-1.60, 0.52, 0.32, 0.26),
        (-0.55, 0.72, 0.38, 0.24),
        ( 0.45, 0.56, 0.32, 0.26),
        ( 1.65, 0.44, 0.28, 0.28),
        ( 2.55, 0.36, 0.24, 0.30),
    ]
    add_loft(root, "HullMain", sections, mats["pir_iron"])

    # Heavy rusted dorsal/ventral spine + red warpaint patches
    for zs in (1.0, -1.0):
        add_box(root, f"Spine_{zs}", (-0.50, 0.0, zs * 0.38), (2.40, 0.48, 0.14), mats["pir_rust"], bevel=0.03)
        add_box(root, f"Warpaint_{zs}", (-0.10, 0.0, zs * 0.33), (0.42, 1.46, 0.12), mats["pir_red"], bevel=0.015)

    # Broadside cheek sponsons
    add_prism(root, "MidCheeks", [
        (-1.05, -0.54), (-0.75, -0.88), (0.35, -0.88), (0.65, -0.52),
        ( 0.65,  0.52), ( 0.35,  0.88), (-0.75,  0.88), (-1.05,  0.54),
    ], 0.28, mats["pir_iron"], bevel=0.03)

    # Forward spiked hammerhead with full-span glowing fiery orange impeller strip
    fwd_hh = [
        (1.62, -0.44), (1.92, -1.32), (2.42, -1.24), (2.68, -0.36),
        (2.68,  0.36), (2.42,  1.24), (1.92,  1.32), (1.62,  0.44),
    ]
    add_prism(root, "FwdHH", fwd_hh, 0.25, mats["pir_iron"], bevel=0.03)
    add_box(root, "FwdImp", (2.10, 0.0, 0.0), (0.11, 2.58, 0.54), mats["glow_orange"], bevel=0.015)
    for ys in (-0.98, -0.66, 0.66, 0.98):
        add_cone(root, f"BowSpk_{ys}", (2.68, ys, 0.0), 0.08, 0.01, 0.30, mats["pir_rust"],
                 rot=(0, math.radians(90), 0), verts=6)
    add_box(root, "FwdRed", (2.34, 0.0, 0.0), (0.28, 2.20, 0.52), mats["pir_red"], bevel=0.012)

    # Aft blocky heavy hammerhead with glowing fiery orange impeller strip
    aft_hh = [
        (-2.58, -0.56), (-2.38, -1.26), (-1.78, -1.26), (-1.52, -0.50),
        (-1.52,  0.50), (-1.78,  1.26), (-2.38,  1.26), (-2.58,  0.56),
    ]
    add_prism(root, "AftHH", aft_hh, 0.27, mats["pir_iron"], bevel=0.03)
    add_box(root, "AftImp", (-2.08, 0.0, 0.0), (0.11, 2.46, 0.58), mats["glow_orange"], bevel=0.015)

    # Turrets
    add_turret(root, "TurAftD", (-1.76, 0.0, 0.42), mats["pir_rust"], mats["dark_metal"], scale=0.92)
    add_turret(root, "TurFwdD", ( 1.88, 0.0, 0.34), mats["pir_rust"], mats["dark_metal"], scale=0.92)
    add_turret(root, "TurMidV", (-0.30, 0.0, -0.44), mats["pir_rust"], mats["dark_metal"], scale=0.92, flip_z=True)

    # 4 stern thrusters
    for idx, (ty, rad) in enumerate(((-0.82, 0.16), (-0.28, 0.18), (0.28, 0.18), (0.82, 0.16))):
        add_thruster(root, f"Thr_{idx}", -2.58, ty, 0.0, rad, 0.30, mats, "glow_orange")


# ---------------------------------------------------------------------------
# 3. PIRATES BATTLECRUISER (Corsair Warlord Barbed-Wedge Dreadnought)
# ---------------------------------------------------------------------------

def build_pirates_battlecruiser(root, mats):
    # Aggressive jagged barbed-wedge raider with twin-fang prow & swept blade wings
    hull_pts = [
        (-2.68, -0.68), (-1.80, -0.82), (-1.05, -1.32), (-0.52, -1.16),
        (-0.20, -0.66), ( 0.36, -0.94), ( 0.72, -0.68), ( 1.44, -0.58),
        ( 1.68, -1.04), ( 2.86, -0.14), ( 2.86,  0.14), ( 1.68,  1.04),
        ( 1.44,  0.58), ( 0.72,  0.68), ( 0.36,  0.94), (-0.20,  0.66),
        (-0.52,  1.16), (-1.05,  1.32), (-1.80,  0.82), (-2.68,  0.68),
    ]
    add_prism(root, "WedgeHull", hull_pts, 0.28, mats["pir_iron"], bevel=0.03)

    # Raised armored bridge & dorsal/ventral keel
    for zs in (1.0, -1.0):
        add_box(root, f"BridgeCore_{zs}", (-0.85, 0.0, zs * 0.36), (1.36, 0.72, 0.24), mats["pir_rust"], bevel=0.035)
        add_box(root, f"FwdKeel_{zs}", ( 0.85, 0.0, zs * 0.32), (2.20, 0.44, 0.14), mats["pir_iron"], bevel=0.025)
        # Diagonal crimson warpaint stripes
        for wx in (-2.05, -0.85, 0.92, 1.98):
            add_box(root, f"RedPaint_{zs}_{wx}", (wx, 0.0, zs * 0.28), (0.34, 1.38 if abs(wx) < 1.5 else 0.98, 0.08),
                    mats["pir_red"], rot=(0, 0, 0.28), bevel=0.01)

    # Glowing amber-orange internal hull heat vents flanking bridge & forward spine
    for ys in (-0.42, 0.42):
        add_box(root, f"GlowMid_{ys}", (-0.36, ys, 0.0), (0.68, 0.08, 0.58), mats["glow_amber"], bevel=0.01)
        add_box(root, f"GlowFwd_{ys}", ( 0.82, ys * 0.72, 0.0), (0.76, 0.07, 0.56), mats["glow_amber"], bevel=0.01)

    # Twin-fang forward spikes
    for ys in (-0.36, 0.36):
        add_cone(root, f"Fang_{ys}", (2.94, ys, 0.0), 0.12, 0.01, 0.54, mats["pir_red"],
                 rot=(0, math.radians(90), 0), verts=6)

    # Heavy dorsal & ventral turrets
    add_turret(root, "TurMidD", (0.38, 0.0, 0.42), mats["pir_rust"], mats["dark_metal"], scale=0.95)
    add_turret(root, "TurFwdD", (1.76, 0.0, 0.40), mats["pir_rust"], mats["dark_metal"], scale=0.90)
    add_turret(root, "TurMidV", (0.38, 0.0, -0.42), mats["pir_rust"], mats["dark_metal"], scale=0.95, flip_z=True)
    for ys in (1.0, -1.0):
        add_turret(root, f"WingTur_{ys}", (0.36, ys * 0.68, 0.30), mats["pir_iron"], mats["dark_metal"],
                   scale=0.80, yaw=ys * math.radians(40))

    # 3 heavy stern thrusters
    for idx, (ty, rad) in enumerate(((-0.46, 0.19), (0.0, 0.22), (0.46, 0.19))):
        add_thruster(root, f"Thr_{idx}", -2.68, ty, 0.0, rad, 0.34, mats, "glow_orange")


# ---------------------------------------------------------------------------
# 4. PIRATES STATION (8-Spoke Armored Ring Bastion — 256x256)
# ---------------------------------------------------------------------------

def build_pirates_station(root, mats):
    # Central octagonal command hub with 8 warm amber hangar bays
    add_cyl(root, "HubCore", (0, 0, 0), 0.82, 0.56, mats["pir_bronze"], verts=8, bevel=0.03)
    add_cyl(root, "HubCap", (0, 0, 0), 0.42, 0.72, mats["pir_iron"], verts=8, bevel=0.025)
    for i in range(8):
        ang = i * (math.pi / 4.0)
        ca, sa = math.cos(ang), math.sin(ang)
        # Warm amber glowing hangar bay window (dorsal & ventral)
        add_box(root, f"HubBay_{i}", (ca * 0.64, sa * 0.64, 0.0), (0.28, 0.22, 0.60),
                mats["glow_amber"], rot=(0, 0, ang), bevel=0.01)
        # 8 girder spokes connecting hub to outer ring
        add_box(root, f"Spoke_{i}", (ca * 1.24, sa * 1.24, 0.0), (0.94, 0.20, 0.24),
                mats["pir_iron"], rot=(0, 0, ang), bevel=0.015)
        # 8 armored outer ring junction bastions + radial heavy turrets
        add_box(root, f"RingBastion_{i}", (ca * 1.72, sa * 1.72, 0.0), (0.36, 0.34, 0.38),
                mats["pir_bronze"], rot=(0, 0, ang), bevel=0.02)
        add_turret(root, f"RingTur_{i}", (ca * 1.88, sa * 1.88, 0.16),
                   mats["pir_iron"], mats["dark_metal"], scale=0.72, barrels=3, yaw=ang)

    # 16 armored ring segments forming the wheel perimeter
    for i in range(16):
        ang = (i + 0.5) * (math.pi / 8.0)
        ca, sa = math.cos(ang), math.sin(ang)
        add_box(root, f"RingSeg_{i}", (ca * 1.72, sa * 1.72, 0.0), (0.26, 0.52, 0.30),
                mats["pir_iron"] if i % 2 == 0 else mats["pir_rust"], rot=(0, 0, ang), bevel=0.02)
        if i % 2 == 1:
            add_box(root, f"RingHaz_{i}", (ca * 1.72, sa * 1.72, 0.0), (0.28, 0.14, 0.32),
                    mats["hazard_ochre"], rot=(0, 0, ang), bevel=0.008)


# ---------------------------------------------------------------------------
# 5. MISC MERCHANT (Commercial Bulk Container Freighter / Q-Ship)
# ---------------------------------------------------------------------------

def build_merchant(root, mats):
    # Exposed central structural spine truss
    add_box(root, "TrussSpine", (0.0, 0.0, 0.0), (3.80, 0.44, 0.40), mats["sta_dark"], bevel=0.02)

    # Forward & aft cargo bulkhead frames + 4 cross-gantry ribs
    for rx in (-1.28, -0.64, 0.00, 0.64, 1.28):
        add_box(root, f"Rib_{rx:.2f}", (rx, 0.0, 0.0), (0.14, 1.66, 0.72), mats["merch_white"], bevel=0.02)

    # Stacked multi-colored commercial shipping containers (dorsal & ventral bays)
    pal = [mats["merch_white"], mats["merch_tan"], mats["merch_blue"], mats["sta_light"], mats["merch_tan"], mats["merch_white"]]
    c_idx = 0
    for bx in (-0.96, -0.32, 0.32, 0.96):
        for ys in (-0.56, 0.56):
            for zs in (-0.18, 0.18):
                add_box(root, f"Cont_{c_idx}", (bx, ys, zs), (0.50, 0.46, 0.32),
                        pal[c_idx % len(pal)], bevel=0.015)
                c_idx += 1

    # Blocky commercial forward hammerhead bridge
    fwd_hh = [
        (1.48, -0.44), (1.92, -1.24), (2.28, -1.20), (2.52, -0.36),
        (2.52,  0.36), (2.28,  1.20), (1.92,  1.24), (1.48,  0.44),
    ]
    add_prism(root, "FwdBridgeHH", fwd_hh, 0.30, mats["merch_white"], bevel=0.03)
    add_box(root, "BridgeTower", (2.06, 0.0, 0.36), (0.72, 0.46, 0.22), mats["merch_white"], bevel=0.025)
    add_box(root, "BridgeWindows", (2.36, 0.0, 0.40), (0.14, 0.34, 0.10), mats["dark_metal"], bevel=0.01)

    # Chunky 5-engine aft commercial drive block
    add_box(root, "AftDriveBlock", (-1.94, 0.0, 0.0), (1.06, 1.68, 0.62), mats["merch_white"], bevel=0.035)
    for ys in (-0.64, 0.64):
        add_box(root, f"AftStripe_{ys}", (-1.94, ys, 0.0), (0.86, 0.28, 0.64), mats["merch_blue"], bevel=0.015)
    for idx, (ty, rad) in enumerate(((-0.74, 0.16), (-0.38, 0.19), (0.0, 0.20), (0.38, 0.19), (0.74, 0.16))):
        add_thruster(root, f"Thr_{idx}", -2.48, ty, 0.0, rad, 0.32, mats, "glow_amber")


# ---------------------------------------------------------------------------
# 6. MISC PLATFORM (Hexagonal Orbital Missile Platform — 256x256)
# ---------------------------------------------------------------------------

def build_platform(root, mats):
    # Sleek armored hexagonal automated defense satellite with 6x (3x3) missile bays
    add_cyl(root, "HexBody", (0, 0, 0), 1.72, 0.54, mats["sta_dark"], verts=6, bevel=0.04)
    add_cyl(root, "InnerHex", (0, 0, 0), 0.72, 0.72, mats["sta_steel"], verts=6, bevel=0.03)
    add_sphere(root, "CenterDome", (0, 0, 0.36), 0.26, mats["sta_light"])
    add_sphere(root, "CenterDomeV", (0, 0, -0.36), 0.26, mats["sta_light"])

    for i in range(6):
        ang = i * (math.pi / 3.0)
        ca, sa = math.cos(ang), math.sin(ang)
        # 6 armored radial ribs with glowing cyan telemetry strips
        add_box(root, f"Rib_{i}", (ca * 1.12, sa * 1.12, 0.0), (1.10, 0.26, 0.62),
                mats["sta_steel"], rot=(0, 0, ang), bevel=0.02)
        add_box(root, f"CyanStrip_{i}", (ca * 1.16, sa * 1.16, 0.0), (0.58, 0.07, 0.66),
                mats["glow_cyan"], rot=(0, 0, ang), bevel=0.008)

        # 6 recessed 3x3 missile tube clusters between ribs (dorsal & ventral)
        ang_mid = ang + math.pi / 6.0
        cm, sm = math.cos(ang_mid), math.sin(ang_mid)
        add_box(root, f"BayRecess_{i}", (cm * 1.16, sm * 1.16, 0.0), (0.56, 0.56, 0.58),
                mats["dark_metal"], rot=(0, 0, ang_mid), bevel=0.015)
        for gx in (-0.14, 0.0, 0.14):
            for gy in (-0.14, 0.0, 0.14):
                px = cm * 1.16 + cm * gx - sm * gy
                py = sm * 1.16 + sm * gx + cm * gy
                add_box(root, f"Tube_{i}_{gx:.1f}_{gy:.1f}", (px, py, 0.0), (0.10, 0.10, 0.62),
                        mats["sta_steel"], rot=(0, 0, ang_mid), bevel=0.008)

        # Perimeter dish antenna on each flat face
        add_cone(root, f"Dish_{i}", (cm * 1.72, sm * 1.72, 0.0), 0.16, 0.03, 0.14, mats["sta_light"],
                 rot=(0, math.radians(90), ang_mid), verts=12)


# ---------------------------------------------------------------------------
# 7. STATIONS DEPOT (Orbital Supply Depot — 256x256)
# ---------------------------------------------------------------------------

def build_station_depot(root, mats):
    # Central octagonal industrial logistics hub
    add_cyl(root, "DepotHub", (0, 0, 0), 0.96, 0.52, mats["sta_steel"], verts=8, bevel=0.035)
    add_cyl(root, "DepotCore", (0, 0, 0), 0.38, 0.72, mats["sta_light"], verts=8, bevel=0.025)

    # 4 cardinal docking piers with green/amber docking beacons
    for i in range(4):
        ang = i * (math.pi / 2.0)
        ca, sa = math.cos(ang), math.sin(ang)
        add_box(root, f"Pier_{i}", (ca * 1.44, sa * 1.44, 0.0), (1.16, 0.30, 0.26),
                mats["sta_steel"], rot=(0, 0, ang), bevel=0.02)
        add_box(root, f"PierTip_{i}", (ca * 1.96, sa * 1.96, 0.0), (0.18, 0.36, 0.28),
                mats["sta_light"], rot=(0, 0, ang), bevel=0.015)
        for side in (-0.17, 0.17):
            bx = ca * 1.82 - sa * side
            by = sa * 1.82 + ca * side
            add_box(root, f"BeaconG_{i}_{side}", (bx, by, 0.0), (0.09, 0.06, 0.30),
                    mats["glow_green"], rot=(0, 0, ang), bevel=0.006)
        # Container rack clusters flanking each pier
        for side in (-0.42, 0.42):
            rx = ca * 1.12 - sa * side
            ry = sa * 1.12 + ca * side
            add_box(root, f"Rack_{i}_{side}", (rx, ry, 0.0), (0.42, 0.36, 0.34),
                    mats["merch_tan"] if side > 0 else mats["merch_blue"], rot=(0, 0, ang), bevel=0.015)

    # 4 huge spherical propellant storage tanks at the diagonals
    for i in range(4):
        ang = i * (math.pi / 2.0) + math.pi / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        add_box(root, f"TankPipe_{i}", (ca * 1.04, sa * 1.04, 0.0), (0.64, 0.14, 0.14),
                mats["sta_dark"], rot=(0, 0, ang), bevel=0.01)
        add_sphere(root, f"PropTank_{i}", (ca * 1.46, sa * 1.46, 0.0), 0.44, mats["sta_light"])
        add_cyl(root, f"TankRing_{i}", (ca * 1.46, sa * 1.46, 0.0), 0.46, 0.08, mats["sta_dark"], verts=20)


# ---------------------------------------------------------------------------
# 8. STATIONS FORT (8-Pointed Armored Battle Fortress — 256x256)
# ---------------------------------------------------------------------------

def build_station_fort(root, mats):
    # Heavy 8-pointed armored star-fortress with blazing cyan core reactor ring
    add_cyl(root, "FortBase", (0, 0, 0), 1.42, 0.56, mats["sta_dark"], verts=8, bevel=0.04)
    add_cyl(root, "FortMid", (0, 0, 0), 0.96, 0.68, mats["sta_steel"], verts=8, bevel=0.03)
    # Blazing cyan circular core reactor ring (dorsal & ventral)
    add_cyl(root, "CoreGlow", (0, 0, 0), 0.52, 0.74, mats["glow_cyan"], verts=24)
    add_cyl(root, "CoreHub", (0, 0, 0), 0.22, 0.80, mats["sta_light"], verts=16)

    for i in range(8):
        ang = i * (math.pi / 4.0)
        ca, sa = math.cos(ang), math.sin(ang)
        # 8 protruding heavy armored missile casemate bastions
        add_box(root, f"Bastion_{i}", (ca * 1.48, sa * 1.48, 0.0), (0.88, 0.56, 0.48),
                mats["sta_steel"], rot=(0, 0, ang), bevel=0.03)
        add_box(root, f"Casemate_{i}", (ca * 1.56, sa * 1.56, 0.0), (0.42, 0.34, 0.52),
                mats["dark_metal"], rot=(0, 0, ang), bevel=0.015)
        # 8 heavy twin-barrel graser turrets between bastions
        ang_mid = ang + math.pi / 8.0
        cm, sm = math.cos(ang_mid), math.sin(ang_mid)
        add_turret(root, f"FortTurD_{i}", (cm * 1.08, sm * 1.08, 0.34),
                   mats["sta_light"], mats["dark_metal"], scale=0.82, barrels=2, yaw=ang_mid)
        add_turret(root, f"FortTurV_{i}", (cm * 1.08, sm * 1.08, -0.34),
                   mats["sta_light"], mats["dark_metal"], scale=0.82, barrels=2, yaw=ang_mid, flip_z=True)
        add_box(root, f"VentCyan_{i}", (cm * 1.32, sm * 1.32, 0.0), (0.20, 0.14, 0.56),
                mats["glow_cyan"], rot=(0, 0, ang_mid), bevel=0.008)


# ---------------------------------------------------------------------------
# 9. STATIONS SHIPYARD (Dual-Bay Orbital Slipway Drydock — 256x256)
# ---------------------------------------------------------------------------

def build_station_shipyard(root, mats):
    # Dual-bay rectangular industrial space-frame drydock (vertical long axis Y matching 2D sprite)
    # 3 longitudinal main truss walls (left, center divider, right)
    for wx in (-1.22, 0.0, 1.22):
        add_box(root, f"LongWall_{wx}", (wx, 0.0, 0.0), (0.24, 3.60, 0.66), mats["sta_dark"], bevel=0.02)
        add_box(root, f"LongCap_{wx}", (wx, 0.0, 0.0), (0.28, 3.50, 0.22), mats["sta_steel"], bevel=0.015)
    # 2 end cap cross-walls (top & bottom)
    for wy in (-1.72, 1.72):
        add_box(root, f"EndWall_{wy}", (0.0, wy, 0.0), (2.68, 0.26, 0.66), mats["sta_dark"], bevel=0.02)
        for cx in (-1.22, 1.22):
            add_box(root, f"CornerHaz_{wy}_{cx}", (cx, wy, 0.0), (0.30, 0.30, 0.68), mats["hazard_ochre"], bevel=0.015)

    # Twin slipway floor decks (recessed inside the frame) with cyan worklights & yellow crane rails
    for sx in (-0.61, 0.61):
        add_box(root, f"SlipDeck_{sx}", (sx, 0.0, 0.0), (0.96, 3.22, 0.16), mats["sta_steel"], bevel=0.015)
        for rx in (-0.28, 0.28):
            add_box(root, f"DeckRail_{sx}_{rx}", (sx + rx, 0.0, 0.0), (0.06, 3.10, 0.20), mats["hazard_ochre"], bevel=0.006)
        for ly in (-1.15, -0.58, 0.0, 0.58, 1.15):
            for lx in (-0.40, 0.40):
                add_box(root, f"WorkLight_{sx}_{ly}_{lx}", (sx + lx, ly, 0.0), (0.05, 0.20, 0.22),
                        mats["glow_cyan"], bevel=0.004)

    # 4 overhead traveling gantry cranes spanning the twin slipways
    for idx, (cx, cy) in enumerate(((-0.61, 0.72), (-0.61, -1.10), (0.61, 1.06), (0.61, -0.34))):
        add_box(root, f"GantryD_{idx}", (cx, cy, 0.34), (1.18, 0.26, 0.16), mats["sta_light"], bevel=0.015)
        add_box(root, f"GantryV_{idx}", (cx, cy, -0.34), (1.18, 0.26, 0.16), mats["sta_light"], bevel=0.015)
        add_box(root, f"CraneCab_{idx}", (cx + 0.12, cy, 0.34), (0.24, 0.30, 0.22), mats["hazard_ochre"], bevel=0.012)


# ---------------------------------------------------------------------------
# 10. STATIONS STATION (Hexagonal Orbital Command Station — 256x256)
# ---------------------------------------------------------------------------

def build_station_command(root, mats):
    # Tiered armored hexagonal orbital station with 4 diagonal docking arms & comms masts
    add_cyl(root, "HexTier1", (0, 0, 0), 1.32, 0.52, mats["sta_steel"], verts=6, bevel=0.04)
    add_cyl(root, "HexTier2", (0, 0, 0), 0.88, 0.74, mats["sta_light"], verts=6, bevel=0.035)
    add_cyl(root, "HexTier3", (0, 0, 0), 0.44, 0.92, mats["sta_dark"], verts=6, bevel=0.03)

    # 4 diagonal heavy docking arms with warm amber window bays
    for ang_deg in (30, 150, 210, 330):
        ang = math.radians(ang_deg)
        ca, sa = math.cos(ang), math.sin(ang)
        add_box(root, f"DockArm_{ang_deg}", (ca * 1.56, sa * 1.56, 0.0), (1.18, 0.48, 0.36),
                mats["sta_steel"], rot=(0, 0, ang), bevel=0.025)
        add_box(root, f"DockSlot_{ang_deg}", (ca * 2.08, sa * 2.08, 0.0), (0.26, 0.28, 0.28),
                mats["dark_metal"], rot=(0, 0, ang), bevel=0.012)
        for side in (-0.22, 0.22):
            wx = ca * 1.54 - sa * side
            wy = sa * 1.54 + ca * side
            add_box(root, f"DockWin_{ang_deg}_{side}", (wx, wy, 0.0), (0.46, 0.06, 0.40),
                    mats["glow_amber"], rot=(0, 0, ang), bevel=0.006)

    # North & south comms antenna arrays + cyan beacon domes
    for ys in (-1.0, 1.0):
        for ax, ln in ((-0.26, 0.52), (0.0, 0.78), (0.28, 0.46)):
            add_cyl(root, f"Mast_{ys}_{ax}", (ax, ys * (1.22 + ln * 0.45), 0.0), 0.032, ln, mats["sta_light"],
                    rot=(math.radians(90), 0, 0), verts=10)
        add_sphere(root, f"BeaconC_{ys}", (-0.54, ys * 1.24, 0.0), 0.09, mats["glow_cyan"])


# ---------------------------------------------------------------------------
# Camera & Render Loop
# ---------------------------------------------------------------------------

def render_model(key, rel_dir, tier_name, builder_fn, res_x, res_y, ortho_scale):
    clear_scene()
    setup_render(res_x, res_y, samples=22)
    setup_lighting()
    mats = build_materials()

    root = bpy.data.objects.new(f"W7_{key}_Root", None)
    bpy.context.collection.objects.link(root)
    builder_fn(root, mats)

    cam_data = bpy.data.cameras.new("Cam")
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    bpy.context.scene.camera = cam_obj

    tdir = os.path.join(OUT_ROOT, key)
    os.makedirs(tdir, exist_ok=True)

    # 1. 3/4 Hero beauty shot
    bpy.context.scene.render.resolution_x = 512
    bpy.context.scene.render.resolution_y = 320
    cam_data.type = "PERSP"
    cam_data.lens = 58.0
    dist = ortho_scale * 1.18
    cam_obj.location = Vector((dist * 0.62, -dist * 0.72, dist * 0.56))
    direction = Vector((0.0, 0.0, 0.0)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    root.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
    bpy.context.scene.render.filepath = os.path.join(tdir, "hero.png")
    bpy.ops.render.render(write_still=True)

    # 2. 36-frame orthographic top-down longitudinal roll (0..350 deg)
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

    print(f"WAVE7_RENDERED: {key} -> {rel_dir}/{tier_name} ({res_x}x{res_y} x36)", flush=True)


MODELS = [
    ("pirates_escort",        "pirates",  "escort",        build_pirates_escort,        320, 128, 6.75),
    ("pirates_cruiser",       "pirates",  "cruiser",       build_pirates_cruiser,       320, 128, 7.20),
    ("pirates_battlecruiser", "pirates",  "battlecruiser", build_pirates_battlecruiser, 320, 128, 7.20),
    ("pirates_station",       "pirates",  "station",       build_pirates_station,       256, 256, 4.65),
    ("misc_merchant",         "misc",     "merchant",      build_merchant,              320, 128, 6.85),
    ("misc_platform",         "misc",     "platform",      build_platform,              256, 256, 4.25),
    ("stations_depot",        "stations", "depot",         build_station_depot,         256, 256, 4.60),
    ("stations_fort",         "stations", "fort",          build_station_fort,          256, 256, 4.45),
    ("stations_shipyard",     "stations", "shipyard",      build_station_shipyard,      256, 256, 4.35),
    ("stations_station",      "stations", "station",       build_station_command,       256, 256, 4.75),
]


def main():
    selected = None
    if "--" in sys.argv:
        idx = sys.argv.index("--")
        args = [a.strip().lower() for a in sys.argv[idx + 1:] if a.strip()]
        if args:
            selected = set(args)

    for (key, rel_dir, tier_name, fn, rx, ry, oscale) in MODELS:
        if selected is not None and key not in selected:
            continue
        render_model(key, rel_dir, tier_name, fn, rx, ry, oscale)
    print("WAVE7_ALL_RENDERS_COMPLETE", flush=True)


if __name__ == "__main__":
    main()
